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
let beneficiary = "ben"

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
   same rule covers. *)
let malformed_refs =
  [ ("reference_tag_1", constr 1 [ bytes tx_id; int 0 ]);
    ("reference_extra_field", constr 0 [ bytes tx_id; int 0; int 0 ]);
    ("reference_integer", int 0);
    ("reference_missing_field", constr 0 [ bytes tx_id ]);
    ("reference_no_fields", constr 0 []);
    ("reference_id_not_bytes", constr 0 [ int 7; int 0 ]);
    ("reference_index_not_integer", constr 0 [ bytes tx_id; bytes "x" ]);
    ("reference_swapped_fields", constr 0 [ int 0; bytes tx_id ]);
    ("reference_bytes", bytes tx_id);
    ("reference_list", U.DataList [ bytes tx_id; int 0 ]) ]

(* Accept only the unit result; an explicit reject is the failure
   "error term" (a builtin fault carries the builtin's own message). *)
let assert_accepts artifact label data =
  Ctx.accept artifact label data

let assert_explicit_reject artifact label data =
  match Eval.evaluate_validator_with_data artifact data with
  | Eval.Failure "error term" -> ()
  | Eval.Failure message ->
      assert_failure
        (label ^ ": rejected by a fault, not an explicit check: " ^ message)
  | Eval.Unsupported message ->
      assert_failure (label ^ " unsupported: " ^ message)
  | Eval.Success _ -> assert_failure (label ^ " unexpectedly accepted")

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
  List.iter
    (fun (name, outref) ->
      assert_explicit_reject arts ("fixture rejects " ^ name)
        (with_outref outref vesting_context))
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
  assert_accepts arts "second program accepts the vesting context"
    vesting_context;
  List.iter
    (fun (name, outref) ->
      assert_explicit_reject arts ("second program rejects " ^ name)
        (with_outref outref vesting_context))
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

let suite =
  "EQ spent output reference"
  >::: [ "fixture accepts well-formed" >:: test_fixture_accepts_well_formed;
         "fixture rejects malformed references"
         >:: test_fixture_rejects_malformed_references;
         "second program is general" >:: test_second_program_is_general ]

let () = run_test_tt_main suite
