open OUnit2
module S = Cabol_spada.Spada
module D = Cabol_backend.Diagnostic

let read_file path = In_channel.with_open_bin path In_channel.input_all

let resolve rel =
  let candidates =
    [ "../../examples/" ^ rel; "examples/" ^ rel;
      "_build/default/examples/" ^ rel ]
  in
  match List.find_opt Sys.file_exists candidates with
  | Some p -> p
  | None -> List.hd candidates

let diag_text ds = String.concat "\n" (List.map D.to_string ds)

let flow_errors source =
  let ds = S.flow_source ~path:"flow.ada" source in
  List.filter (fun d -> d.D.severity = D.Error) ds

let expect_code code source =
  let ds = flow_errors source in
  assert_bool ("expected " ^ code ^ " got: " ^ diag_text ds)
    (List.exists (fun d -> d.D.code = code) ds)

let expect_clean source =
  let ds = flow_errors source in
  assert_bool ("expected clean flow: " ^ diag_text ds) (ds = [])

let vesting_template ~post ~global ~depends ~decls ~body =
  "package T is\n"
  ^ "   type Datum_T is record\n"
  ^ "      Beneficiary : Pub_Key_Hash;\n"
  ^ "      Deadline    : Posix_Time;\n"
  ^ "   end record with Plutus_Tag => 0;\n"
  ^ "   function Validate (Datum : in Datum_T; Redeemer : in Opaque_Data)\n"
  ^ "     return Boolean\n"
  ^ "     with Post => (" ^ post ^ "),\n"
  ^ "          Global => (Input => (" ^ global ^ ")),\n"
  ^ "          Depends => (" ^ depends ^ "),\n"
  ^ "          Validator_Entry => (Purpose => Spending);\n"
  ^ "end T;\n"
  ^ "package body T is\n"
  ^ "   function Validate (Datum : in Datum_T; Redeemer : in Opaque_Data)\n"
  ^ "     return Boolean is\n"
  ^ decls ^ "\n"
  ^ "   begin\n" ^ body ^ "\n"
  ^ "   end Validate;\n"
  ^ "end T;\n"

let good_post = "if Validate'Result then Signed_By (Datum.Beneficiary) else True"
let good_body =
  "      if not Signed_By (Datum.Beneficiary) then\n      return False;\n      end if;\n      return Starts_After (Datum.Deadline);"

let test_examples_pass _ctx =
  List.iter
    (fun rel ->
      let path = resolve rel in
      let ds = S.flow_source ~path (read_file path) in
      assert_bool ("expected clean flow for " ^ rel ^ ": " ^ diag_text ds)
        (not (D.has_error ds)))
    [ "spada/vesting.ada"; "spada/escrow.ada"; "spada/treasury_split.ada";
      "spada/mint_policy.ada"; "hydra_doom/payout_invariants.ada" ]

let test_missing_signatory _ctx =
  (* Depends claims Tx_Signatories but the body never reads it *)
  let src =
    vesting_template ~post:good_post
      ~global:"Tx_Validity_Range"
      ~depends:"Validate'Result => (Datum, Tx_Signatories, Tx_Validity_Range), null => Redeemer"
      ~decls:""
      ~body:"      return Starts_After (Datum.Deadline);"
  in
  expect_code "SPADA-E-FLOW-DEPENDS" src

let test_unused_global _ctx =
  let src =
    vesting_template ~post:good_post
      ~global:"Tx_Signatories, Tx_Validity_Range, Tx_Mint"
      ~depends:"Validate'Result => (Datum, Tx_Signatories, Tx_Validity_Range), null => Redeemer"
      ~decls:"" ~body:good_body
  in
  expect_code "SPADA-E-FLOW-GLOBAL" src

let test_dead_store _ctx =
  let src =
    vesting_template ~post:"True"
      ~global:"Tx_Outputs"
      ~depends:"Validate'Result => (Datum, Tx_Outputs), null => Redeemer"
      ~decls:"      Paid : Lovelace;"
      ~body:"      Paid := Paid_To (Datum.Beneficiary);\n      return True;"
  in
  expect_code "SPADA-E-FLOW-DEPENDS" src

let test_early_return_pc_negative _ctx =
  (* Depends omits the signatory read that control-depends the final
     return on the early-exit guard *)
  let src =
    vesting_template ~post:good_post
      ~global:"Tx_Signatories, Tx_Validity_Range"
      ~depends:"Validate'Result => (Datum, Tx_Validity_Range), null => Redeemer"
      ~decls:"" ~body:good_body
  in
  expect_code "SPADA-E-FLOW-DEPENDS" src

let test_prefix_aliasing _ctx =
  let src =
    "package T is\n"
    ^ "   type Rec is record\n      X : Integer;\n      Y : Integer;\n   end record with Plutus_Tag => 0;\n"
    ^ "   procedure Take (P : out Rec; Q : in Integer);\n"
    ^ "   function Validate (Datum : in Rec) return Boolean\n"
    ^ "     with Global => (Input => (Tx_Signatories)),\n"
    ^ "          Depends => (Validate'Result => (Datum, Tx_Signatories)),\n"
    ^ "          Validator_Entry => (Purpose => Spending);\n"
    ^ "end T;\n"
    ^ "package body T is\n"
    ^ "   procedure Take (P : out Rec; Q : in Integer) is\n      Z : Rec;\n"
    ^ "   begin\n      P := Z;\n   end Take;\n"
    ^ "   function Validate (Datum : in Rec) return Boolean is\n      R : Rec;\n"
    ^ "   begin\n      Take (R, R.X);\n      return Signed_By (Hex (\"00\")) or else Datum.X = R.X;\n"
    ^ "   end Validate;\n"
    ^ "end T;\n"
  in
  (* the flow error is the aliasing diagnostic; checker diagnostics
     (e.g. Hex length vs Pub_Key_Hash=28) may also appear *)
  let ds = flow_errors src in
  assert_bool ("expected SPADA-E-ALIAS got: " ^ diag_text ds)
    (List.exists (fun d -> d.D.code = "SPADA-E-ALIAS") ds)

let test_indexed_out_actual _ctx =
  let src =
    "package T is\n"
    ^ "   type Arr_T is array (Integer) of Integer;\n"
    ^ "   procedure P (V : out Integer);\n"
    ^ "   function Validate (Datum : in Integer) return Boolean\n"
    ^ "     with Global => (Input => (Tx_Signatories)),\n"
    ^ "          Depends => (Validate'Result => (Datum, Tx_Signatories)),\n"
    ^ "          Validator_Entry => (Purpose => Spending);\n"
    ^ "end T;\n"
    ^ "package body T is\n"
    ^ "   procedure P (V : out Integer) is\n   begin\n      V := 1;\n   end P;\n"
    ^ "   function Validate (Datum : in Integer) return Boolean is\n      A : Arr_T;\n"
    ^ "   begin\n      P (A (Datum));\n      P (A (Datum));\n      return Signed_By (Hex (\"000102030405060708090a0b0c0d0e0f101112131415161718191a1b\")) and then Datum >= 0;\n"
    ^ "   end Validate;\n"
    ^ "end T;\n"
  in
  expect_code "SPADA-E-ALIAS-INDEX" src

let test_uninitialized_join _ctx =
  let src =
    "package T is\n"
    ^ "   function Validate (Datum : in Integer) return Boolean\n"
    ^ "     with Global => (Input => (Tx_Signatories)),\n"
    ^ "          Depends => (Validate'Result => (Datum, Tx_Signatories)),\n"
    ^ "          Validator_Entry => (Purpose => Spending);\n"
    ^ "end T;\n"
    ^ "package body T is\n"
    ^ "   function Validate (Datum : in Integer) return Boolean is\n      X : Integer;\n"
    ^ "   begin\n"
    ^ "      if Datum > 0 then\n         X := 1;\n"
    ^ "      elsif Datum < 0 then\n         null;\n"
    ^ "      else\n         X := 3;\n"
    ^ "      end if;\n"
    ^ "      return X >= 0;\n"
    ^ "   end Validate;\n"
    ^ "end T;\n"
  in
  expect_code "SPADA-E-FLOW-UNINIT" src

let test_contract_only_read _ctx =
  (* Tx_Mint is read only in Post; claiming it in Depends is dead *)
  let src =
    vesting_template
      ~post:"if Validate'Result then Value_Of (Own_Policy, Hex (\"544b4e\")) = 1 else True"
      ~global:"Tx_Signatories, Tx_Validity_Range"
      ~depends:"Validate'Result => (Datum, Tx_Signatories, Tx_Validity_Range, Tx_Mint), null => Redeemer"
      ~decls:"" ~body:good_body
  in
  expect_code "SPADA-E-FLOW-DEPENDS" src

let test_null_but_read _ctx =
  let src =
    vesting_template ~post:good_post
      ~global:"Tx_Signatories, Tx_Validity_Range"
      ~depends:"Validate'Result => (Datum, Tx_Signatories, Tx_Validity_Range), null => Redeemer"
      ~decls:""
      ~body:(good_body ^ "\n      -- Redeemer read below via Starts_After stays clean without it")
  in
  (* same as good vesting: null is correct here *)
  expect_clean src;
  let src2 =
    vesting_template ~post:good_post
      ~global:"Tx_Signatories, Tx_Validity_Range"
      ~depends:"Validate'Result => (Datum, Tx_Signatories, Tx_Validity_Range), null => Redeemer"
      ~decls:""
      ~body:"      if Redeemer = Datum.Beneficiary then\n         return False;\n      end if;\n      return Signed_By (Datum.Beneficiary);"
  in
  let ds = flow_errors src2 in
  assert_bool ("expected FLOW-DEPENDS got: " ^ diag_text ds)
    (List.exists (fun d -> d.D.code = "SPADA-E-FLOW-DEPENDS") ds)

let suite =
  "SPADA flow"
  >::: [ "all 5 contracts pass flow" >:: test_examples_pass;
         "(a) missing signatory read" >:: test_missing_signatory;
         "(b) unused Tx_Mint in Global" >:: test_unused_global;
         "(c) dead store" >:: test_dead_store;
         "(d) early-return pc dependence" >:: test_early_return_pc_negative;
         "(e) in out vs in prefix aliasing" >:: test_prefix_aliasing;
         "(f) indexed out actual" >:: test_indexed_out_actual;
         "(g) uninitialized elsif join" >:: test_uninitialized_join;
         "(h) contract-only read" >:: test_contract_only_read;
         "null but read" >:: test_null_but_read ]

let () = run_test_tt_main suite
