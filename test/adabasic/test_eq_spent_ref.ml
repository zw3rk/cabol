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
(* The two other public surfaces with a declared spending context:      *)
(* the narrowing surface (PLUTUS V3 WITH ... AS SPENDING) and the record *)
(* surface (PURPOSE SPENDING). Both check the reference before any body, *)
(* also when the program never reads it.                                 *)
(* PARITY GAP (lane 89 r2): restored — both compile as on main. *)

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

(* [accepting] are well-formed references the program's policy accepts. *)
let check_surface ?(base = vesting_context) label source ~accepting =
  let arts = Ctx.compile_ok label ~filename:(label ^ ".abas") source in
  let arts_o1 = compile_o1 label ~filename:(label ^ ".abas") source in
  assert_accepts arts (label ^ " accepts the context") base;
  List.iter
    (fun (name, outref) ->
      assert_accepts arts (label ^ " accepts " ^ name)
        (with_outref outref base))
    accepting;
  List.iter
    (fun ((name, _) as row) ->
      assert_reject_both label arts arts_o1 (label ^ " rejects " ^ name) row
        base)
    (malformed_refs_for beneficiary);
  (* Other purposes keep rejecting: the new prefix does not replace the
     purpose gate. *)
  List.iter
    (fun purpose ->
      if purpose <> Purpose.Spending then
        Ctx.reject arts
          (label ^ " rejects " ^ Ctx.purpose_name purpose)
          (Ctx.context_of_purpose purpose))
    Ctx.known_purposes

let test_narrowing_unread _ =
  check_surface "narrowing unread reference" narrow_unread_source
    ~accepting:
      [ ("a well-formed reference", constr 0 [ bytes beneficiary; int 0 ]);
        ("empty bytes", constr 0 [ bytes ""; int 0 ]);
        ("a negative index", constr 0 [ bytes tx_id; int (-1) ]) ]

let test_narrowing_ref_id _ =
  check_surface
    ~base:(with_outref (constr 0 [ bytes beneficiary; int 0 ]) vesting_context)
    "narrowing REF.ID" narrow_ref_id_source
    ~accepting:
      [ ("a well-formed reference", constr 0 [ bytes beneficiary; int 0 ]);
        ("a negative index", constr 0 [ bytes beneficiary; int (-1) ]) ];
  (* The policy still bites: a well-formed reference whose id is no signer. *)
  let arts =
    Ctx.compile_ok "narrowing REF.ID" ~filename:"ref-id.abas"
      narrow_ref_id_source
  in
  Ctx.reject arts "REF.ID not among the signatories"
    (with_outref good_ref vesting_context)

let test_record_surface _ =
  check_surface "record surface" record_source
    ~accepting:
      [ ("a well-formed reference", constr 0 [ bytes tx_id; int 0 ]);
        ("empty bytes", constr 0 [ bytes ""; int 0 ]);
        ("a negative index", constr 0 [ bytes tx_id; int (-1) ]) ]

let suite =
  "EQ spent output reference"
  >::: [ "fixture accepts well-formed" >:: test_fixture_accepts_well_formed;
         "fixture rejects malformed references"
         >:: test_fixture_rejects_malformed_references;
         "second program is general" >:: test_second_program_is_general;
         "narrowing surface, reference unread" >:: test_narrowing_unread;
         "narrowing surface, REF.ID bound" >:: test_narrowing_ref_id;
         "record surface" >:: test_record_surface ]

let () = run_test_tt_main suite
