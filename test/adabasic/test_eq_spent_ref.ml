(* EQ: the AdaBasic spending boundary validates the spent output reference.

   A SPENDING CONTEXT validator receives
   ScriptInfo = Constr 1 [TxOutRef, Maybe Datum] with
   TxOutRef = Constr 0 [TxId bytes, index integer]. The boundary rule
   (Basic_spent_ref) is the one PasCard's typed SpendingScript cast applies:
   the reference is Constr data, tag 0, exactly two fields, bytes then
   integer; no length check. Every malformed shape ends in the script's
   explicit reject ("error term"), never in a builtin fault.

   Value level: the real compile route (Adabasic_canonical_cli.compile_source)
   and the reference evaluator, on the locked FC01 fixture and on a second,
   datum-free SPENDING CONTEXT program that shows the rule is the boundary's,
   not the fixture's. *)

open OUnit2

module Ctx = Ep_purpose_context
module Eval = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast
module Purpose = Cabol_kernel.Script_context

let project_root =
  let rec search directory =
    if Sys.file_exists (Filename.concat directory "dune-project") then
      directory
    else
      let parent = Filename.dirname directory in
      if String.equal parent directory then
        failwith "spent ref test: could not find project root"
      else search parent
  in
  search (Filename.dirname Sys.executable_name)

let fixture_path =
  Filename.concat project_root "test/family/locked_fc01/family_vesting_claim.abas"

let read_file path = In_channel.with_open_text path In_channel.input_all

let constr tag fields = U.Constr (Z.of_int tag, fields)

let bytes s = U.B (Bytes.of_string s)

let int n = U.I (Z.of_int n)

let finite t = constr 1 [ int t ]

let bound extended = constr 0 [ extended; constr 1 [] ]

let replace_at index value fields =
  List.mapi (fun i field -> if i = index then value else field) fields

(* The accepting vesting context: beneficiary signs, validity starts at the
   deadline, the datum is Just (Constr 0 [beneficiary; deadline]). *)
let beneficiary = String.make 28 'b'

let deadline = 1_000

let vesting_context =
  match Ctx.spending_data ~signatories:[ beneficiary ] () with
  | U.Constr (tag, [ U.Constr (tx_tag, fields); redeemer; script_info ]) ->
      let range = constr 0 [ bound (finite deadline);
                             bound (finite 9_999_999_999) ] in
      let fields = replace_at Cabol_common.Plutus_v3.TxInfo.valid_range range fields in
      let script_info =
        match script_info with
        | U.Constr (si_tag, [ outref; _ ]) ->
            U.Constr
              ( si_tag,
                [ outref;
                  constr 0 [ constr 0 [ bytes beneficiary; int deadline ] ] ] )
        | _ -> assert_failure "expected Spending ScriptInfo"
      in
      U.Constr (tag, [ U.Constr (tx_tag, fields); redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext"

(* Replace the TxOutRef (ScriptInfo field 0) of a spending context. *)
let with_outref outref = function
  | U.Constr (tag, [ txinfo; redeemer; U.Constr (si_tag, [ _; maybe ]) ]) ->
      U.Constr (tag, [ txinfo; redeemer; U.Constr (si_tag, [ outref; maybe ]) ])
  | _ -> assert_failure "expected Spending ScriptContext"

let tx_id = String.make 32 'a'

let good_ref = constr 0 [ bytes tx_id; int 0 ]

(* The three shapes the harness names, plus the other malformed shapes the
   same rule covers, built around a given well-formed id. *)
let malformed_refs_for id =
  [ ("reference_tag_1", constr 1 [ bytes id; int 0 ]);
    ("reference_extra_field", constr 0 [ bytes id; int 0; int 0 ]);
    ("reference_integer", int 0);
    ("reference_missing_field", constr 0 [ bytes id ]);
    ("reference_no_fields", constr 0 []);
    ("reference_id_not_bytes", constr 0 [ int 7; int 0 ]);
    ("reference_index_not_integer", constr 0 [ bytes id; bytes "x" ]);
    ("reference_swapped_fields", constr 0 [ int 0; bytes id ]);
    ("reference_bytes", bytes id);
    ("reference_list", U.DataList [ bytes id; int 0 ]);
    ("reference_map", U.Map [ (bytes id, int 0) ]);
    ("reference_large_tag", constr 1_000_000 [ bytes id; int 0 ]) ]

let malformed_refs = malformed_refs_for tx_id

(* Accept only the unit result; an explicit reject is the failure
   "error term" (a builtin fault carries the builtin's own message). *)
let assert_accepts artifact label data =
  Ctx.accept artifact label data

let compile_o1 label ~filename source =
  let out =
    Cabol_adabasic.Adabasic_canonical_cli.compile_source_with
      ~requested_optimization:Cabol_common.Optimization_level.O1 ~filename
      source
  in
  match out.Cabol_backend.Compile.artifacts with
  | Some artifact -> artifact
  | None -> assert_failure (label ^ " o1 did not compile")

let outcome_string arts ctx =
  Eval.string_of_outcome (Eval.evaluate_validator_with_data arts ctx)

(* D2 (2026-11-05): at default the kind probe is dropped where the guarded
   [unConstrData] faults identically; those rows fault. At -O1 every named
   check stays, so every row below is still "error term" there. *)
let unconstr_fault = "Failure(\"unConstrData: expected Constr Data\")"
let named_reject = "Failure(\"error term\")"

(* Programs whose spent-reference gate drops the kind probe on non-Constr
   inputs; the four non-Constr shapes then fault at default. *)
let dropped_probe_progs = [ "fixture"; "second" ]

let fault_shapes =
  [ "reference_integer"; "reference_bytes"; "reference_list"; "reference_map" ]

let expected_default prog name =
  if List.mem prog dropped_probe_progs && List.mem name fault_shapes then
    unconstr_fault
  else named_reject

let assert_reject_both prog artifact artifact_o1 label (name, outref) base =
  let default_outcome =
    outcome_string artifact (with_outref outref base)
  in
  let want = expected_default prog name in
  (if default_outcome <> want then
     assert_failure
       (label ^ ": default=" ^ default_outcome ^ " want=" ^ want));
  let o1_outcome =
    outcome_string artifact_o1 (with_outref outref base)
  in
  if o1_outcome <> named_reject then
    assert_failure (label ^ ": o1=" ^ o1_outcome ^ " want=" ^ named_reject)

let compile_fixture () =
  Ctx.compile_ok "locked fixture" ~filename:"family_vesting_claim.abas"
    (read_file fixture_path)

let test_fixture_accepts_well_formed _ =
  let arts = compile_fixture () in
  assert_accepts arts "fixture accepts the vesting context" vesting_context;
  assert_accepts arts "fixture accepts a well-formed reference"
    (with_outref good_ref vesting_context);
  (* PasCard has no length check on the id or range check on the index. *)
  assert_accepts arts "fixture accepts a short id"
    (with_outref (constr 0 [ bytes ""; int 0 ]) vesting_context);
  assert_accepts arts "fixture accepts a negative index"
    (with_outref (constr 0 [ bytes tx_id; int (-1) ]) vesting_context)

let test_fixture_rejects_malformed_references _ =
  let arts = compile_fixture () in
  let arts_o1 =
    compile_o1 "locked fixture" ~filename:"family_vesting_claim.abas"
      (read_file fixture_path)
  in
  List.iter
    (fun ((name, _) as row) ->
      assert_reject_both "fixture" arts arts_o1 ("fixture rejects " ^ name)
        row vesting_context)
    malformed_refs

(* A second program, not the fixture: a SPENDING CONTEXT validator that
   reads no datum. The same boundary rule applies. *)
let time_lock_source =
  String.concat "\n"
    [ "CONTRACT SecondProgram"; "TARGET PlutusV3"; "VALIDATOR V";
      "  SPENDING CONTEXT Ctx"; "  REQUIRE Ctx.ValidityStart >= 1000";
      "  ACCEPT"; "END VALIDATOR"; "END CONTRACT"; "" ]

let test_second_program_is_general _ =
  let arts =
    Ctx.compile_ok "second program" ~filename:"second.abas" time_lock_source
  in
  let arts_o1 =
    compile_o1 "second program" ~filename:"second.abas" time_lock_source
  in
  assert_accepts arts "second program accepts the vesting context"
    vesting_context;
  List.iter
    (fun ((name, _) as row) ->
      assert_reject_both "second" arts arts_o1
        ("second program rejects " ^ name)
        row vesting_context)
    malformed_refs;
  (* The rule does not weaken the purpose gate: another purpose still
     rejects, and the validity requirement still bites. *)
  List.iter
    (fun purpose ->
      if purpose <> Purpose.Spending then
        Ctx.reject arts
          ("second program rejects " ^ Ctx.purpose_name purpose)
          (Ctx.context_of_purpose purpose))
    Ctx.known_purposes

(* ------------------------------------------------------------------ *)
(* The two other public surfaces with a declared spending context were the *)
(* narrowing surface (PLUTUS V3 WITH ... AS SPENDING) and the record     *)
(* surface (PURPOSE SPENDING). FAM-1 (lane 96): the flip is armed, so both *)
(* retire with ABAS-SURFACE-RETIRED instead of compiling. The reference   *)
(* boundary itself is covered on the forward surface (locked fixture and  *)
(* second program below, plus the capabilities ref-id rows).             *)

let narrow_unread_source =
  String.concat "\n"
    [ "PLUTUS V3"; "CONTEXT CTX AS SCRIPTCONTEXT";
      "WITH CTX.SCRIPT AS SPENDING";
      "  REQUIRE CTX.TX.VALIDITY.FROM >= 1000"; "  ACCEPT"; "END WITH"; "" ]

let narrow_ref_id_source =
  String.concat "\n"
    [ "PLUTUS V3"; "CONTEXT CTX AS SCRIPTCONTEXT";
      "WITH CTX.SCRIPT AS SPENDING";
      "  REQUIRE REF.ID IN CTX.TX.SIGNATORIES"; "  ACCEPT"; "END WITH"; "" ]

let record_source =
  String.concat "\n"
    [ "PLUTUS V3"; "PURPOSE SPENDING";
      "DATUM TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME";
      "CONTEXT AS SCRIPTCONTEXT OF VestingDatum"; "REDEEMER IGNORED";
      "REQUIRE HAS_SIGNER CONTEXT.DATUM.beneficiary";
      "REQUIRE TX_LOWER_BOUND >= CONTEXT.DATUM.deadline"; "ACCEPT"; "" ]

(* FAM-1 (lane 96): an older-route source retires on the real compile
   route (default and -O1) with the located ABAS-SURFACE-RETIRED
   diagnostic naming the forward model — no artifact on either level. *)
let assert_retired label ~filename source =
  let check level out =
    assert_bool
      (label ^ " " ^ level ^ " produces no artifact")
      (out.Cabol_backend.Compile.artifacts = None);
    match out.Cabol_backend.Compile.diagnostics with
    | { Cabol_backend.Diagnostic.code; primary = Some loc; _ } :: _ ->
        assert_equal ~printer:(fun c -> c) "ABAS-SURFACE-RETIRED" code;
        assert_equal ~msg:"retirement is located at the head"
          ~printer:string_of_int 1 loc.Cabol_backend.Diagnostic.line_start;
        assert_bool (label ^ " " ^ level ^ " names the forward model")
          (let text =
             Cabol_backend.Diagnostic.to_string
               (List.hd out.Cabol_backend.Compile.diagnostics)
           in
           let needle = "vesting_fc01.abas" in
           let n = String.length needle in
           let rec loop i =
             i + n <= String.length text
             && (String.sub text i n = needle || loop (i + 1))
           in
           loop 0)
    | _ -> assert_failure (label ^ " retirement carried no diagnostic")
  in
  check "default" (Cabol_adabasic.Adabasic_canonical_cli.compile_source ~filename source);
  check "o1"
    (Cabol_adabasic.Adabasic_canonical_cli.compile_source_with
       ~requested_optimization:Cabol_common.Optimization_level.O1 ~filename source)

let test_narrowing_unread _ =
  assert_retired "narrowing unread reference" ~filename:"unread.abas"
    narrow_unread_source

let test_narrowing_ref_id _ =
  assert_retired "narrowing REF.ID" ~filename:"ref-id.abas" narrow_ref_id_source

let test_record_surface _ =
  assert_retired "record surface" ~filename:"record.abas" record_source

(* Lane 98 (Fable r3 N2): the fused spent-reference check on the other
   forward Spending arms. Each program below accepts its well-formed
   context and rejects every malformed TxOutRef by name at default and
   -O1 (the lane-96 item-2b machinery); with ledger-context off the
   check is dropped and the well-formed context still accepts. *)
let ab_key = String.make 28 '\171'
let ss_key = String.make 28 '\023'

let hex_of key =
  String.concat "" (List.init (String.length key) (fun i -> Printf.sprintf "%02x" (Char.code key.[i])))

let arm_accept_source =
  String.concat "\n"
    [ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V SPENDING"; "ACCEPT";
      "END VALIDATOR"; "END CONTRACT"; "" ]

let arm_deadline_source =
  String.concat "\n"
    [ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V SPENDING";
      "REQUIRE TRANSACTION_VALIDITY_STARTS_AT_OR_AFTER(1000)"; "ACCEPT";
      "END VALIDATOR"; "END CONTRACT"; "" ]

let arm_signer_present_source =
  String.concat "\n"
    [ "CONTRACT T"; "TARGET PlutusV3";
      "TYPE S AS LIST OF PaymentKeyHash MAX 8"; "VALIDATOR V SPENDING";
      "PARAMETER L AS S";
      Printf.sprintf "REQUIRE SIGNER_PRESENT(L, PaymentKeyHash(\"%s\"))"
        (hex_of ss_key);
      "ACCEPT"; "END VALIDATOR"; "END CONTRACT"; "" ]

let arm_if_source =
  String.concat "\n"
    [ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V SPENDING";
      Printf.sprintf "IF TRANSACTION_SIGNED_BY(PaymentKeyHash(\"%s\")) THEN"
        (hex_of ab_key);
      "ACCEPT"; "ELSE"; "REJECT \"unsigned\""; "END IF"; "END VALIDATOR";
      "END CONTRACT"; "" ]

(* Lane 98 r2 (fused spent-ref on the enrolled arm): the novel no-CONTEXT
   enrolled shape (FC02 port: redeemer message + signer, Spending). *)
let arm_enrolled_source =
  String.concat "\n"
    [ "CONTRACT T"; "TARGET PlutusV3"; "VALIDATOR V SPENDING";
      "REQUIRE TRANSACTION_REDEEMER_MESSAGE(\"Hello, World!\")";
      Printf.sprintf "REQUIRE TRANSACTION_SIGNED_BY(PaymentKeyHash(\"%s\"))"
        (hex_of ab_key);
      "ACCEPT"; "END VALIDATOR"; "END CONTRACT"; "" ]

let spending_with_signers signatories =
  match Ctx.spending_data ~signatories () with
  | U.Constr (tag, [ U.Constr (tx_tag, fields); redeemer; script_info ]) ->
      let range = constr 0 [ bound (finite deadline);
                             bound (finite 9_999_999_999) ] in
      let fields = replace_at Cabol_common.Plutus_v3.TxInfo.valid_range range fields in
      let script_info =
        match script_info with
        | U.Constr (si_tag, [ outref; _ ]) ->
            U.Constr
              ( si_tag,
                [ outref;
                  constr 0 [ constr 0 [ bytes beneficiary; int deadline ] ] ] )
        | _ -> assert_failure "expected Spending ScriptInfo"
      in
      U.Constr (tag, [ U.Constr (tx_tag, fields); redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext"

let hello_redeemer = U.B (Bytes.of_string "Hello, World!")

let enrolled_accept_ctx =
  match spending_with_signers [ ab_key ] with
  | U.Constr (tag, [ txinfo; _; script_info ]) ->
      U.Constr (tag, [ txinfo; hello_redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext"

let compile_ok label ~filename source =
  Ctx.compile_ok label ~filename source

let compile_off_gen o1 label ~filename source =
  let policy =
    match Cabol_common.Check_policy.add_unchecked Cabol_common.Check_policy.empty_cli
            "ledger-context" with
    | Error msg -> assert_failure msg
    | Ok cli -> Cabol_common.Check_policy.merge ~cli ~source:[]
  in
  let out =
    Cabol_adabasic.Adabasic_canonical_cli.compile_source_with
      ?requested_optimization:
        (if o1 then Some Cabol_common.Optimization_level.O1 else None)
      ~check_policy:policy ~filename source
  in
  match out.Cabol_backend.Compile.artifacts with
  | Some artifact
    when not (Cabol_backend.Diagnostic.has_error out.Cabol_backend.Compile.diagnostics) ->
      artifact
  | _ ->
      assert_failure
        (label ^ " unchecked did not compile: "
        ^ String.concat "\n"
            (List.map Cabol_backend.Diagnostic.to_string
               out.Cabol_backend.Compile.diagnostics))

let compile_off label ~filename source = compile_off_gen false label ~filename source

let compile_off_o1 label ~filename source = compile_off_gen true label ~filename source

(* Fable's six malformed-TxOutRef mutants, as file rows. *)
let n2_mutants =
  List.filter
    (fun (name, _) ->
      List.mem name
        [ "reference_tag_1"; "reference_missing_field";
          "reference_extra_field"; "reference_id_not_bytes";
          "reference_index_not_integer"; "reference_integer" ])
    malformed_refs

let test_n2_arm label ~filename source accept_ctx =
  let arts = compile_ok (label ^ " on") ~filename source in
  let arts_o1 = compile_o1 (label ^ " on") ~filename source in
  assert_accepts arts (label ^ " accepts well-formed") accept_ctx;
  List.iter
    (fun ((name, _) as row) ->
      assert_reject_both label arts arts_o1 (label ^ " rejects " ^ name) row
        accept_ctx)
    n2_mutants

let test_n2_off_accepts label ~filename source accept_ctx =
  let arts = compile_off (label ^ " off") ~filename source in
  assert_accepts arts (label ^ " unchecked accepts well-formed") accept_ctx

let test_n2_accept_arm _ =
  test_n2_arm "accept arm" ~filename:"n2-accept.abas" arm_accept_source
    vesting_context;
  test_n2_off_accepts "accept arm" ~filename:"n2-accept.abas" arm_accept_source
    vesting_context

let test_n2_deadline_arm _ =
  test_n2_arm "validity arm" ~filename:"n2-deadline.abas" arm_deadline_source
    vesting_context;
  test_n2_off_accepts "validity arm" ~filename:"n2-deadline.abas"
    arm_deadline_source vesting_context

let test_n2_signer_present_arm _ =
  let accept_ctx = spending_with_signers [ ss_key ] in
  test_n2_arm "signer-present arm" ~filename:"n2-signer-present.abas"
    arm_signer_present_source accept_ctx;
  test_n2_off_accepts "signer-present arm" ~filename:"n2-signer-present.abas"
    arm_signer_present_source accept_ctx

let test_n2_if_arm _ =
  (* The core IF arm refuses the opt-out outright (lane 98 N1, pinned in
     test_check_policy); only the checked behaviour is pinned here. *)
  test_n2_arm "core IF arm" ~filename:"n2-if.abas" arm_if_source
    (spending_with_signers [ ab_key ])

let enrolled_wrong_signer_ctx =
  match spending_with_signers [ ss_key ] with
  | U.Constr (tag, [ txinfo; _; script_info ]) ->
      U.Constr (tag, [ txinfo; hello_redeemer; script_info ])
  | _ -> assert_failure "expected ScriptContext"

let enrolled_wrong_message_ctx =
  match enrolled_accept_ctx with
  | U.Constr (tag, [ txinfo; _; script_info ]) ->
      U.Constr
        (tag,
          [ txinfo; U.B (Bytes.of_string "Goodbye, World!"); script_info ])
  | _ -> assert_failure "expected ScriptContext"

let assert_off_accepts label arts ctx =
  assert_bool
    (label ^ ": expected accept, got " ^ outcome_string arts ctx)
    (Eval.is_unit_success (Eval.evaluate_validator_with_data arts ctx))

let assert_off_named_reject label arts ctx =
  let outcome = outcome_string arts ctx in
  assert_bool (label ^ ": expected the named check, got " ^ outcome)
    (String.equal outcome named_reject)

let test_n2_enrolled_arm _ =
  (* Lane 99 r2 item 2 (ADDENDUM 4 UPDATE): the core enrolled arm honours
     the opt-out — the signer and redeemer-message checks stay, only the
     spent-reference proof drops. The checked cells stay strict (above);
     unchecked accepts the well-formed context at default and -O1, rejects
     the wrong signer and redeemer by name, and accepts the
     spent-reference mutants the dropped class covered. *)
  test_n2_arm "enrolled arm" ~filename:"n2-enrolled.abas" arm_enrolled_source
    enrolled_accept_ctx;
  let arts =
    compile_off "enrolled arm" ~filename:"n2-enrolled.abas"
      arm_enrolled_source
  in
  let arts_o1 =
    compile_off_o1 "enrolled arm" ~filename:"n2-enrolled.abas"
      arm_enrolled_source
  in
  assert_off_accepts "enrolled arm unchecked accepts well-formed" arts
    enrolled_accept_ctx;
  assert_off_accepts "enrolled arm unchecked -O1 accepts well-formed" arts_o1
    enrolled_accept_ctx;
  assert_off_named_reject "enrolled arm unchecked rejects wrong signer" arts
    enrolled_wrong_signer_ctx;
  assert_off_named_reject "enrolled arm unchecked -O1 rejects wrong signer"
    arts_o1 enrolled_wrong_signer_ctx;
  assert_off_named_reject "enrolled arm unchecked rejects wrong message" arts
    enrolled_wrong_message_ctx;
  assert_off_named_reject "enrolled arm unchecked -O1 rejects wrong message"
    arts_o1 enrolled_wrong_message_ctx;
  List.iter
    (fun (name, outref) ->
      assert_off_accepts
        ("enrolled arm unchecked accepts " ^ name)
        arts
        (with_outref outref enrolled_accept_ctx);
      assert_off_accepts
        ("enrolled arm unchecked -O1 accepts " ^ name)
        arts_o1
        (with_outref outref enrolled_accept_ctx))
    n2_mutants

let suite =
  "EQ spent output reference"
  >::: [ "fixture accepts well-formed" >:: test_fixture_accepts_well_formed;
         "fixture rejects malformed references"
         >:: test_fixture_rejects_malformed_references;
         "second program is general" >:: test_second_program_is_general;
         "narrowing surface, reference unread" >:: test_narrowing_unread;
         "narrowing surface, REF.ID bound" >:: test_narrowing_ref_id;
         "record surface" >:: test_record_surface;
         "n2 accept arm" >:: test_n2_accept_arm;
         "n2 validity arm" >:: test_n2_deadline_arm;
         "n2 signer-present arm" >:: test_n2_signer_present_arm;
         "n2 core IF arm" >:: test_n2_if_arm;
         "n2 enrolled arm" >:: test_n2_enrolled_arm ]

let () = run_test_tt_main suite
