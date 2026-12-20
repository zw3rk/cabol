open OUnit2
module S = Cabol_spada.Spada
module D = Cabol_backend.Diagnostic
module IR = Cabol_backend.Cardano_ir

let read_file path = In_channel.with_open_bin path In_channel.input_all

let resolve rel =
  let candidates =
    [ "../../examples/" ^ rel; "examples/" ^ rel;
      "_build/default/examples/" ^ rel ]
  in
  match List.find_opt Sys.file_exists candidates with
  | Some p -> p
  | None -> List.hd candidates

let example rel =
  let path = resolve rel in
  (path, read_file path)

let examples =
  [ example "spada/vesting.ada";
    example "spada/escrow.ada";
    example "spada/treasury_split.ada";
    example "spada/mint_policy.ada";
    example "hydra_doom/payout_invariants.ada" ]

let diag_text ds = String.concat "\n" (List.map D.to_string ds)

let checked_of (path, source) =
  let ds, ck = S.check_source ~path source in
  (match ck with
   | None -> assert_failure ("no checked program: " ^ diag_text ds)
   | Some ck ->
       assert_bool ("expected clean check for " ^ path ^ ": " ^ diag_text ds)
         (not (D.has_error ds));
       ck)

let wire ck name =
  match S.wire_ty ck name with
  | Some w -> w
  | None -> assert_failure ("no wire type for " ^ name)

let test_examples_check _ctx =
  List.iter (fun e -> ignore (checked_of e)) examples

let trec name tag arity fields : IR.ty =
  IR.TRecord { name; constr_tag = tag; arity; fields }

let tvar name arms : IR.ty = IR.TVariant { name; arms }

let arm (tag : int) (nm : string) (fields : (string * IR.ty) list) : IR.variant_arm =
  { arm_tag = tag; arm_name = nm; arm_fields = fields }

let test_wire_parity _ctx =
  let vesting = checked_of (List.nth examples 0) in
  assert_equal
    (trec "Vesting_Datum" 0 IR.Exact_arity
       [ ("Beneficiary", IR.THash28); ("Deadline", IR.TPosixTime) ])
    (wire vesting "Vesting_Datum");
  assert_equal IR.TOpaqueData (wire vesting "Opaque_Data");
  let escrow = checked_of (List.nth examples 1) in
  assert_equal
    (trec "Escrow_Datum" 0 IR.Exact_arity
       [ ("Buyer", IR.THash28); ("Seller", IR.THash28); ("Price", IR.TInt) ])
    (wire escrow "Escrow_Datum");
  assert_equal
    (tvar "Escrow_Action" [ arm 0 "Release" []; arm 1 "Refund" [] ])
    (wire escrow "Escrow_Action");
  let treasury = checked_of (List.nth examples 2) in
  assert_equal
    (tvar "Treasury_Redeemer"
       [ arm 0 "Release" [ ("Fee_Bps", IR.TInt) ];
         arm 1 "Refund" [ ("Deadline", IR.TPosixTime) ] ])
    (wire treasury "Treasury_Redeemer");
  let hydra = checked_of (List.nth examples 4) in
  let state_wire =
    tvar "Match_State"
      (List.mapi (fun i n -> arm i n [])
         [ "Lobby"; "Ready"; "Active"; "Disputed"; "Settled"; "Aborted" ])
  in
  assert_equal state_wire (wire hydra "Match_State");
  assert_equal
    (trec "Match_Datum" 0 IR.Exact_arity
       [ ("Match_Id", IR.TBytes); ("Wad_Hash", IR.TBytes);
         ("Player1", IR.THash28); ("Player2", IR.THash28);
         ("Pot_Lovelace", IR.TInt); ("State", state_wire);
         ("Last_Gametic", IR.TInt); ("Last_Mem_Hash", IR.TBytes) ])
    (wire hydra "Match_Datum");
  assert_equal
    (tvar "Settlement_Redeemer"
       [ arm 0 "Start_Match" [ ("Wad_Hash", IR.TBytes) ];
         arm 1 "Submit_Checkpoint"
           [ ("New_Gametic", IR.TInt); ("New_Mem_Hash", IR.TBytes) ];
         arm 2 "Settle_Winner"
           [ ("Winner_Pkh", IR.THash28); ("Winner_Payout", IR.TInt);
             ("Fee_Payout", IR.TInt) ];
         arm 3 "Abort_Refund" [] ])
    (wire hydra "Settlement_Redeemer")

let pkg ~spec ~body_decls ~body =
  "package T is\n" ^ spec ^ "\nend T;\n"
  ^ "package body T is\n" ^ body_decls ^ "\n" ^ body ^ "\nend T;\n"

let fn_spec name params ret aspects =
  "   function " ^ name ^ " (" ^ params ^ ") return " ^ ret
  ^ (match aspects with [] -> "" | xs -> " with " ^ String.concat ", " xs)
  ^ ";\n"

let validate_fn params body =
  "   function Validate (" ^ params ^ ") return Boolean is\n"
  ^ "   begin\n" ^ body ^ "\n   end Validate;\n"

let expect_code code source =
  let ds, _ = S.check_source ~path:"neg.ada" source in
  assert_bool ("expected " ^ code ^ " got: " ^ diag_text ds)
    (List.exists (fun d -> d.D.code = code && d.D.severity = D.Error) ds)

let expect_ok source =
  let ds, _ = S.check_source ~path:"pos.ada" source in
  assert_bool ("expected clean: " ^ diag_text ds) (not (D.has_error ds))

let test_nominal_mix _ctx =
  let src =
    pkg
      ~spec:(fn_spec "Validate" "A : in Lovelace; B : in Posix_Time" "Boolean"
               [ "Validator_Entry => (Purpose => Spending)" ])
      ~body_decls:""
      ~body:(validate_fn "A : in Lovelace; B : in Posix_Time"
               "      return A + B > 0;")
  in
  expect_code "SPADA-E-TYPE-MIX" src

let test_conversion_ok _ctx =
  let src =
    pkg
      ~spec:(fn_spec "Validate" "X : in Integer" "Boolean"
               [ "Validator_Entry => (Purpose => Spending)" ])
      ~body_decls:
        (fn_spec "To_Lovelace" "X : in Integer" "Lovelace" []
         ^ "   function To_Lovelace (X : in Integer) return Lovelace is\n"
         ^ "   begin\n      return Lovelace (X);\n   end To_Lovelace;\n")
      ~body:(validate_fn "X : in Integer"
               "      return To_Lovelace (X) >= 0;")
  in
  (* To_Lovelace declared in body_decls lands in package body items;
     use a cleaner single-function variant instead *)
  ignore src;
  let src2 =
    pkg
      ~spec:(fn_spec "Validate" "X : in Integer" "Boolean"
               [ "Validator_Entry => (Purpose => Spending)" ])
      ~body_decls:""
      ~body:(validate_fn "X : in Integer"
               "      return Lovelace (X) >= 0;")
  in
  expect_ok src2

let test_nonexhaustive _ctx =
  let src =
    pkg
      ~spec:("   type E is (A, B);\n"
             ^ fn_spec "Validate" "X : in E" "Boolean"
                 [ "Validator_Entry => (Purpose => Spending)" ])
      ~body_decls:""
      ~body:(validate_fn "X : in E"
               "      case X is\n         when A =>\n            return True;\n      end case;\n      return False;")
  in
  expect_code "SPADA-E-EXHAUST" src

let test_open_variant _ctx =
  let src =
    pkg
      ~spec:("   type E is (A, B);\n"
             ^ "   type R (K : E) is record\n      case K is\n"
             ^ "         when A =>\n            X : Integer;\n"
             ^ "         when B =>\n            null;\n      end case;\n"
             ^ "   end record with Plutus_Arity => Open;\n"
             ^ fn_spec "Validate" "X : in Integer" "Boolean"
                 [ "Validator_Entry => (Purpose => Spending)" ])
      ~body_decls:""
      ~body:(validate_fn "X : in Integer" "      return True;")
  in
  expect_code "SPADA-E-OPEN-VARIANT" src

let test_result_old _ctx =
  let src =
    pkg
      ~spec:(fn_spec "Validate" "X : in Integer" "Boolean"
               [ "Validator_Entry => (Purpose => Spending)";
                 "Post => (Validate'Result or else Result'Old = 0)" ])
      ~body_decls:""
      ~body:(validate_fn "X : in Integer" "      return True;")
  in
  expect_code "SPADA-E-OLD-RESULT" src

let test_ghost_call _ctx =
  let src =
    pkg
      ~spec:("   function G (X : in Integer) return Boolean with Ghost => True;\n"
             ^ fn_spec "Validate" "X : in Integer" "Boolean"
                 [ "Validator_Entry => (Purpose => Spending)" ])
      ~body_decls:
        ("   function G (X : in Integer) return Boolean is\n"
         ^ "   begin\n      return X > 0;\n   end G;\n")
      ~body:(validate_fn "X : in Integer" "      return G (X);")
  in
  expect_code "SPADA-E-GHOST-CALL" src

let test_alias_index_assign _ctx =
  let src =
    pkg
      ~spec:("   type Arr is array (Integer) of Integer;\n"
             ^ fn_spec "Validate" "X : in Integer" "Boolean"
                 [ "Validator_Entry => (Purpose => Spending)" ])
      ~body_decls:""
      ~body:("   function Validate (X : in Integer) return Boolean is\n"
             ^ "      A : Arr;\n"
             ^ "   begin\n      A (X) := 1;\n      return True;\n   end Validate;\n")
  in
  expect_code "SPADA-E-REFUSE" src

let test_alias_index_actual _ctx =
  let src =
    pkg
      ~spec:("   type Arr is array (Integer) of Integer;\n"
             ^ "   procedure P (V : out Integer);\n"
             ^ fn_spec "Validate" "X : in Integer" "Boolean"
                 [ "Validator_Entry => (Purpose => Spending)" ])
      ~body_decls:
        ("   procedure P (V : out Integer) is\n"
         ^ "   begin\n      V := 1;\n   end P;\n")
      ~body:("   function Validate (X : in Integer) return Boolean is\n"
             ^ "      A : Arr;\n"
             ^ "   begin\n      P (A (X));\n      return True;\n   end Validate;\n")
  in
  expect_code "SPADA-E-ALIAS-INDEX" src

let test_discriminant_mutation _ctx =
  let src =
    pkg
      ~spec:("   type E is (A, B);\n"
             ^ "   type R (K : E) is record\n      case K is\n"
             ^ "         when A =>\n            X : Integer;\n"
             ^ "         when B =>\n            null;\n      end case;\n"
             ^ "   end record;\n"
             ^ fn_spec "Validate" "X : in Integer" "Boolean"
                 [ "Validator_Entry => (Purpose => Spending)" ])
      ~body_decls:""
      ~body:("   function Validate (X : in Integer) return Boolean is\n"
             ^ "      V : R := R'(K => A, X => 1);\n"
             ^ "   begin\n      V.K := B;\n      return True;\n   end Validate;\n")
  in
  expect_code "SPADA-E-REFUSE" src

let test_bad_purpose _ctx =
  let src =
    pkg
      ~spec:(fn_spec "Validate" "X : in Integer" "Boolean"
               [ "Validator_Entry => (Purpose => Bogus)" ])
      ~body_decls:""
      ~body:(validate_fn "X : in Integer" "      return True;")
  in
  expect_code "SPADA-E-PURPOSE" src

let test_qualified_agg_ok _ctx =
  let src =
    pkg
      ~spec:("   type E is (A, B);\n"
             ^ "   type R (K : E) is record\n      case K is\n"
             ^ "         when A =>\n            X : Integer;\n"
             ^ "         when B =>\n            null;\n      end case;\n"
             ^ "   end record;\n"
             ^ fn_spec "Validate" "V : in R" "Boolean"
                 [ "Validator_Entry => (Purpose => Spending)" ])
      ~body_decls:""
      ~body:("   function Validate (V : in R) return Boolean is\n"
             ^ "      W : R := R'(K => B);\n"
             ^ "   begin\n      return W.K = B;\n   end Validate;\n")
  in
  expect_ok src

let test_three_way_apply _ctx =
  (* conversion Lovelace(X), call Paid_To(...), indexing A(I) all clean *)
  let src =
    pkg
      ~spec:("   type Arr is array (Integer) of Lovelace;\n"
             ^ fn_spec "Validate" "X : in Integer; Who : in Pub_Key_Hash" "Boolean"
                 [ "Validator_Entry => (Purpose => Spending)" ])
      ~body_decls:""
      ~body:("   function Validate (X : in Integer; Who : in Pub_Key_Hash) return Boolean is\n"
             ^ "      A : Arr;\n"
             ^ "   begin\n      return A (X) = Lovelace (X) and then Paid_To (Who) >= 0;\n"
             ^ "   end Validate;\n")
  in
  expect_ok src

let suite =
  "SPADA check"
  >::: [ "all 5 contracts check" >:: test_examples_check;
         "wire parity (shootout + hydra schema)" >:: test_wire_parity;
         "nominal mix refused" >:: test_nominal_mix;
         "explicit conversion ok" >:: test_conversion_ok;
         "non-exhaustive case" >:: test_nonexhaustive;
         "Open on variant" >:: test_open_variant;
         "Result'Old refused" >:: test_result_old;
         "ghost call in exec" >:: test_ghost_call;
         "indexed assignment refused" >:: test_alias_index_assign;
         "indexed out actual refused" >:: test_alias_index_actual;
         "discriminant mutation refused" >:: test_discriminant_mutation;
         "bad purpose" >:: test_bad_purpose;
         "qualified aggregate ok" >:: test_qualified_agg_ok;
         "3-way apply resolution" >:: test_three_way_apply ]

let () = run_test_tt_main suite
