open OUnit2

module Plan = Cabol_cardalog.Fc05_claim_plan
module Cps = Cabol_cardalog.Fc05_claim_cps
module S = Cabol_cardalog.Syntax
module Checked = Cabol_cardalog.Checked
module P = Cabol_cardalog.Planner
module R = Cabol_cardalog.Reference_executor
module CR = Cabol_cardalog.Cardano_relations
module FC = Cabol_cardalog.Fact_catalog
module E = Cabol_backend.Eval_reference
module F = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast

let get_plan () =
  match Plan.build () with
  | Ok plan -> plan
  | Error error -> assert_failure (Plan.format_error error)

let get_compiled () =
  match Cps.compile (get_plan ()) with
  | Ok compiled -> compiled
  | Error error -> assert_failure (Cps.format_error error)

let reject label candidate =
  match Plan.validate_and_rebuild candidate with
  | Ok _ -> assert_failure (label ^ " was accepted")
  | Error error ->
      assert_equal Plan.canonical_filename error.span.start_pos.filename;
      assert_bool (label ^ " was not C5-located") (error.code = "CLOG-E2758")

let find_predicate (plan : Plan.candidate) name =
  match List.find_opt
      (fun (predicate : P.predicate_plan) -> predicate.name = name)
      plan.analysis.planner.predicates with
  | Some predicate -> predicate
  | None -> assert_failure ("missing predicate plan " ^ name)

let test_language_and_reference _ =
  let plan = get_plan () in
  let syntax =
    match S.parse ~filename:Plan.canonical_filename Plan.canonical_source with
    | Ok syntax -> syntax
    | Error error -> assert_failure (S.format_error error)
  in
  assert_equal Plan.canonical_source (S.pretty syntax);
  let checked =
    match Checked.check_declarative_program syntax with
    | Ok checked -> checked
    | Error error -> assert_failure (Checked.format_error error)
  in
  assert_equal plan.checked_program checked;
  let analysis =
    match CR.analyze_source ~filename:Plan.canonical_filename
      ~bounds:[ { P.predicate = "tx_signatory"; maximum = Z.of_int 8 };
                { predicate = "beneficiary"; maximum = Z.one };
                { predicate = "tx_validity_lower"; maximum = Z.one };
                { predicate = "tx_output"; maximum = Z.of_int 8 };
                { predicate = "fc05_claim"; maximum = Z.one } ]
      ~signatories:[ Cabol_kernel.Types.Pub_key_hash.of_string "other";
                     Cabol_kernel.Types.Pub_key_hash.of_string "ben" ]
      ~validity_lower:(Z.of_int 100)
      ~outputs:[ (Cabol_kernel.Types.Pub_key_hash.of_string "other", Z.of_int 9);
                 (Cabol_kernel.Types.Pub_key_hash.of_string "ben", Z.of_int 2);
                 (Cabol_kernel.Types.Pub_key_hash.of_string "ben", Z.of_int 3) ]
      Plan.canonical_source with
    | Ok analysis -> analysis
    | Error error -> assert_failure (CR.format_error error)
  in
  assert_equal plan.analysis analysis;
  (match R.execute analysis with
   | Ok reference -> assert_equal plan.reference reference
   | Error error -> assert_failure (R.format_error error));
  assert_equal Plan.canonical_filename plan.filename;
  assert_equal Plan.canonical_source plan.source;
  assert_equal
    [ "tx_signatory"; "beneficiary"; "tx_validity_lower"; "tx_output"; "fc05_claim" ]
    [ plan.tx_signatory.name; plan.beneficiary.name; plan.tx_validity_lower.name;
      plan.tx_output.name; plan.fc05_claim.name ];
  List.iter
    (fun (declaration : Checked.declaration) ->
      assert_equal Checked.Set declaration.multiplicity)
    [ plan.tx_signatory; plan.beneficiary; plan.tx_validity_lower;
      plan.tx_output; plan.fc05_claim ];
  let assert_signature (declaration : Checked.declaration) expected_type expected_mode
      expected_determinism =
    assert_equal expected_determinism declaration.determinism;
    match declaration.arguments with
    | [ argument ] ->
        assert_equal expected_type argument.typ;
        assert_equal expected_mode argument.mode
    | _ -> assert_failure ("unexpected signature for " ^ declaration.name)
  in
  assert_signature plan.tx_signatory (Checked.Named "payment_key_hash")
    Checked.Out Checked.Nondet;
  assert_signature plan.beneficiary (Checked.Named "payment_key_hash")
    Checked.In Checked.Semidet;
  assert_signature plan.tx_validity_lower Checked.Integer Checked.Out Checked.Semidet;
  (match plan.tx_output.arguments with
   | [ first; second ] ->
       assert_equal (Checked.Named "payment_key_hash") first.typ;
       assert_equal Checked.Out first.mode;
       assert_equal Checked.Integer second.typ;
       assert_equal Checked.Out second.mode
   | _ -> assert_failure "unexpected tx_output signature");
  (match plan.fc05_claim.arguments with
   | [ first; second ] ->
       assert_equal Checked.Integer first.typ;
       assert_equal Checked.Out first.mode;
       assert_equal Checked.Integer second.typ;
       assert_equal Checked.Out second.mode
   | _ -> assert_failure "unexpected fc05_claim signature");
  assert_equal [ "beneficiary"; "tx_signatory"; "tx_output"; "<comparison>";
                 "tx_validity_lower"; "<comparison>" ]
    (List.map (fun (goal : Checked.goal) -> goal.atom.predicate) plan.source_goals);
  assert_equal [ (1, "tx_signatory"); (0, "beneficiary"); (2, "tx_output");
                 (3, "<comparison>"); (4, "tx_validity_lower"); (5, "<comparison>") ]
    (List.map (fun (goal : P.scheduled_goal) ->
       goal.source_index, goal.goal.atom.predicate) plan.rule_plan.goals);
  assert_equal [ []; [ "Ben" ]; [ "Ben" ]; [ "Ben"; "Paid" ]; [ "Ben"; "Paid" ];
                 [ "Ben"; "Lower"; "Paid" ] ]
    (List.map (fun (goal : P.scheduled_goal) -> goal.binding_before)
       plan.rule_plan.goals);
  assert_equal [ [ "Ben" ]; [ "Ben" ]; [ "Ben"; "Paid" ]; [ "Ben"; "Paid" ];
                 [ "Ben"; "Lower"; "Paid" ]; [ "Ben"; "Lower"; "Paid" ] ]
    (List.map (fun (goal : P.scheduled_goal) -> goal.binding_after)
       plan.rule_plan.goals);
  assert_equal "ben" plan.beneficiary_atom;
  assert_equal (Z.of_int 5) plan.minimum;
  assert_equal (Z.of_int 100) plan.deadline;
  assert_equal (Z.of_int 8) plan.max_outputs;
  List.iter
    (fun (name, bound, source_count, admitted) ->
      let predicate = find_predicate plan name in
      assert_equal ~printer:Z.to_string bound predicate.finite_bound;
      assert_equal ~printer:Z.to_string source_count predicate.source_occurrence_count;
      assert_equal ~printer:Z.to_string admitted predicate.admitted_count)
    [ ("tx_signatory", Z.of_int 8, Z.zero, Z.zero);
      ("beneficiary", Z.one, Z.one, Z.one);
      ("tx_validity_lower", Z.one, Z.zero, Z.zero);
      ("tx_output", Z.of_int 8, Z.zero, Z.zero);
      ("fc05_claim", Z.one, Z.zero, Z.zero) ];
  assert_equal [ "other"; "ben" ]
    (List.map (fun (row : CR.external_row) ->
       match row.value with
       | FC.Named { atom; _ } -> atom
       | FC.Integer _ | FC.String _ -> "")
       plan.analysis.signatories.rows);
  assert_equal 2 (List.length plan.matched_outputs);
  (match plan.paid_sum.operation with
   | P.Sum { value_column = 1; value_name = "Amount"; _ } ->
       assert_equal (Z.of_int 8) plan.paid_sum.finite_bound
   | P.Sum _ | P.Count -> assert_failure "wrong Sum evidence");
  assert_equal 1 (List.length plan.reference.aggregate_checks);
  assert_bool "all comparisons passed"
    (List.for_all (fun (check : R.comparison_check) -> check.passed)
       plan.reference.comparison_checks);
  assert_bool "all calls passed"
    (List.for_all (fun (check : R.call_check) -> check.passed) plan.reference.call_checks);
  match plan.final_proof with
  | R.Rule_application { predicate; goals; _ } ->
      assert_equal "fc05_claim" predicate;
      (match goals with
       | [ signer; fact; aggregate; payout; validity; validity_comparison ] ->
           assert_equal "tx_signatory" signer.predicate;
           assert_equal "beneficiary" fact.predicate;
           assert_equal "tx_output" aggregate.predicate;
           assert_equal "<comparison>" payout.predicate;
           assert_equal "tx_validity_lower" validity.predicate;
           assert_equal "<comparison>" validity_comparison.predicate;
           assert_bool "aggregate witness retained"
             (Option.is_some aggregate.count_observation);
           assert_bool "payout comparison retained"
             (Option.is_some payout.comparison_observation);
           assert_bool "validity comparison retained"
             (Option.is_some validity_comparison.comparison_observation);
           (match signer.proof with
            | R.External_signatory { fixture_index; _ } ->
                assert_equal Z.one fixture_index
            | R.Source_fact _ | R.External_typed _ | R.Negative_absence _
            | R.Rule_application _ | R.Computed_sum _ | R.Validity_strict_before _ ->
                assert_failure "signer provenance changed");
           (match fact.proof with
            | R.Source_fact { span; _ } ->
                assert_equal plan.spans.beneficiary_fact span
            | R.External_signatory _ | R.External_typed _ | R.Negative_absence _
            | R.Rule_application _ | R.Computed_sum _ | R.Validity_strict_before _ ->
                assert_failure "fact provenance changed");
           (match validity.proof with
            | R.External_typed { fixture_index; _ } ->
                assert_equal Z.zero fixture_index
            | R.Source_fact _ | R.External_signatory _ | R.Negative_absence _
            | R.Rule_application _ | R.Computed_sum _ | R.Validity_strict_before _ ->
                assert_failure "validity provenance changed")
       | _ -> assert_failure "final proof does not contain six witnesses")
  | R.Source_fact _ | R.External_signatory _ | R.External_typed _
  | R.Negative_absence _ | R.Computed_sum _ | R.Validity_strict_before _ ->
      assert_failure "final proof is not a six-goal rule application"

let test_forgery_matrix _ =
  let plan = get_plan () in
  reject "source" { plan with source = plan.source ^ "\n" };
  reject "filename" { plan with filename = "attacker.clog" };
  reject "bound" { plan with bounds = { plan.bounds with tx_output = Z.of_int 7 } };
  reject "signatory bound" { plan with bounds =
    { plan.bounds with tx_signatory = Z.of_int 7 } };
  reject "beneficiary bound" { plan with bounds =
    { plan.bounds with beneficiary = Z.of_int 2 } };
  reject "validity bound" { plan with bounds =
    { plan.bounds with tx_validity_lower = Z.of_int 2 } };
  reject "claim bound" { plan with bounds =
    { plan.bounds with fc05_claim = Z.of_int 2 } };
  reject "declaration" { plan with beneficiary =
    { plan.beneficiary with name = "attacker" } };
  reject "fact atom" { plan with beneficiary_fact =
    { plan.beneficiary_fact with predicate = "other" } };
  reject "source goals" { plan with source_goals = [] };
  reject "rule head" { plan with rule_plan =
    { plan.rule_plan with head =
      { plan.rule_plan.head with predicate = "other" } } };
  reject "rule schedule" { plan with rule_plan =
    { plan.rule_plan with goals = [] } };
  reject "schedule" { plan with signer_goal =
    { plan.signer_goal with source_index = 0 } };
  reject "bindings" { plan with signer_goal =
    { plan.signer_goal with binding_after = [] } };
  reject "aggregate selector" { plan with paid_sum =
    { plan.paid_sum with operation =
      (match plan.paid_sum.operation with
       | P.Sum sum -> P.Sum { sum with value_column = 0 }
       | P.Count -> P.Count) } };
  reject "aggregate predicate-plan identity" { plan with paid_sum =
    { plan.paid_sum with predicate_plan_identity = "forged" } };
  reject "aggregate filter" { plan with paid_sum_goal =
    { plan.paid_sum_goal with goal =
      { plan.paid_sum_goal.goal with atom =
        { plan.paid_sum_goal.goal.atom with
          arguments =
            (match plan.paid_sum_goal.goal.atom.arguments with
             | first :: rest ->
                 { first with source = S.Atom "other" } :: rest
             | [] -> []) } } } };
  reject "aggregate bound" { plan with paid_sum =
    { plan.paid_sum with finite_bound = Z.of_int 7 } };
  reject "aggregate evidence span" { plan with paid_sum =
    { plan.paid_sum with aggregate_span =
      { plan.paid_sum.aggregate_span with end_pos =
        { plan.paid_sum.aggregate_span.end_pos with column = 1 } } } };
  reject "aggregate span" { plan with spans =
    { plan.spans with sum =
      { plan.spans.sum with start_pos =
        { plan.spans.sum.start_pos with line = 900 } } } };
  reject "comparison" { plan with minimum = Z.of_int 6 };
  reject "deadline" { plan with deadline = Z.of_int 101 };
  reject "output cap" { plan with max_outputs = Z.of_int 7 };
  reject "payout evidence" { plan with payout_comparison =
    { plan.payout_comparison with right =
      { plan.payout_comparison.right with source = S.Integer_literal (Z.of_int 6) } } };
  reject "external signer" { plan with external_signer =
    { plan.external_signer with origin =
      { plan.external_signer.origin with fixture_index = Z.zero } } };
  reject "output origin" { plan with matched_outputs =
    List.map (fun (row : CR.typed_external_row) -> { row with origin =
      { row.origin with fixture_index = Z.of_int 7 } }) plan.matched_outputs };
  reject "validity origin" { plan with validity_row =
    { plan.validity_row with origin =
      { plan.validity_row.origin with fixture_index = Z.one } } };
  let forged_reference =
    { plan.reference with relations =
      List.map (fun (relation : R.relation) ->
        if relation.declaration.name <> "beneficiary" then relation
        else
          { relation with rows =
            List.map (fun (row : R.row) -> { row with proof = R.External_signatory
              { row_id = row.id; fixture_index = Z.zero } }) relation.rows })
        plan.reference.relations }
  in
  reject "fact provenance" { plan with reference = forged_reference };
  reject "final row" { plan with final_row = { plan.final_row with values = [] } };
  reject "final proof" { plan with final_proof = R.Source_fact
    { predicate = "beneficiary"; row_id = "forged"; span = plan.spans.beneficiary_fact } };
  let forged_span =
    { S.start_pos = { filename = "attacker.clog"; line = 900; column = 700 };
      end_pos = { filename = "attacker.clog"; line = 900; column = 701 } }
  in
  (match Plan.validate_and_rebuild
     { plan with filename = "attacker.clog";
       spans = { plan.spans with finish = forged_span } } with
   | Ok _ -> assert_failure "forged location accepted"
   | Error error ->
       assert_equal Plan.canonical_filename error.span.start_pos.filename;
       assert_equal plan.spans.finish error.span);
  assert_equal "ben" (get_plan ()).beneficiary_atom

let context ~signatories ~outputs ~lower =
  F.to_script_context_data ~signatories ~output_addrs:outputs ~validity_lower:lower
    (F.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = lower; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = "ben" })

let output address lovelace = address, lovelace

let live_context ~signers outputs lower =
  context ~signatories:signers ~outputs ~lower

let wrong_validity_tag data =
  match data with
  | U.Constr (context_tag, [ U.Constr (txinfo_tag, fields); redeemer; script_info ]) ->
      (match List.nth_opt fields 7 with
       | Some (U.Constr (range_tag, range_fields)) when Z.equal range_tag Z.zero ->
           U.Constr
             (context_tag,
              [ U.Constr
                  (txinfo_tag,
                   List.mapi
                     (fun index field ->
                       if index = 7 then U.Constr (Z.one, range_fields) else field)
                     fields);
                redeemer; script_info ])
       | Some (U.Constr _) -> assert_failure "validity range has unexpected teaching tag"
       | Some _ -> assert_failure "validity field is not a Constr"
       | None -> assert_failure "fixture is missing the validity field")
  | _ -> assert_failure "fixture is not a ScriptContext with TxInfo"

let append_malformed_trailing_signer ~authorized data =
  match data with
  | U.Constr (context_tag, [ U.Constr (txinfo_tag, fields); redeemer; script_info ]) ->
      (match List.nth_opt fields 8 with
       | Some (U.DataList (U.B first :: _)) ->
           if not (Bytes.equal first (Bytes.of_string authorized)) then
             assert_failure "fixture does not begin with the authorized signer";
           let fields =
             List.mapi
               (fun index field ->
                 if index = 8 then U.DataList [ U.B first; U.I Z.zero ] else field)
               fields
           in
           U.Constr
             (context_tag, [ U.Constr (txinfo_tag, fields); redeemer; script_info ])
       | Some (U.DataList _) ->
           assert_failure "fixture signer list does not begin with bytes Data"
       | Some _ -> assert_failure "fixture signatories field is not a Data list"
       | None -> assert_failure "fixture is missing the signatories field")
  | _ -> assert_failure "fixture is not a ScriptContext with TxInfo"

let test_same_compiled_artifact_live_matrix _ =
  let compiled = get_compiled () in
  let positive = live_context ~signers:[ "other"; "ben" ]
      [ output "other" 9; output "ben" 2; output "ben" 3 ] 100 in
  let authorized_first_malformed_later =
    append_malformed_trailing_signer ~authorized:"ben"
      (live_context ~signers:[ "ben" ] [ output "ben" 2; output "ben" 3 ] 100)
  in
  let cases =
    [ ("positive", positive, true);
      ("missing signer",
       live_context ~signers:[ "other" ] [ output "ben" 2; output "ben" 3 ] 100, false);
      ("underpay",
       live_context ~signers:[ "ben" ] [ output "ben" 2; output "ben" 2 ] 100, false);
      ("wrong recipient",
       live_context ~signers:[ "ben" ] [ output "other" 9 ] 100, false);
      ("early validity",
       live_context ~signers:[ "ben" ] [ output "ben" 2; output "ben" 3 ] 99, false);
      ("wrong validity-range tag",
       wrong_validity_tag positive, false);
      ("equality validity",
       live_context ~signers:[ "ben" ] [ output "ben" 2; output "ben" 3 ] 100, true);
      ("authorized-first malformed-later signer", authorized_first_malformed_later, true);
      (* S1: byte-identical outputs dedup (Set semantics), so the
         in-bounds rows are pairwise distinct to sum past the minimum. *)
      ("eight outputs",
       live_context ~signers:[ "ben" ]
         [ output "ben" 1; output "ben" 2; output "ben" 3; output "ben" 4;
           output "ben" 5; output "ben" 6; output "ben" 7; output "ben" 8 ] 100, true);
      ("ninth output",
       live_context ~signers:[ "ben" ]
         [ output "ben" 1; output "ben" 2; output "ben" 3; output "ben" 4;
           output "ben" 5; output "ben" 6; output "ben" 7; output "ben" 8;
           output "other" 9 ] 100, false);
      ("eight signers needed last",
       live_context
         ~signers:[ "s1"; "s2"; "s3"; "s4"; "s5"; "s6"; "s7"; "ben" ]
         [ output "ben" 2; output "ben" 3 ] 100, true);
      ("nine signers needed last",
       live_context
         ~signers:[ "s1"; "s2"; "s3"; "s4"; "s5"; "s6"; "s7"; "s8"; "ben" ]
         [ output "ben" 2; output "ben" 3 ] 100, false) ]
  in
  List.iter
    (fun (label, data, expected) ->
      assert_equal ~msg:label expected (E.is_unit_success (Cps.evaluate compiled data)))
    cases;
  let again = get_compiled () in
  assert_equal (Cps.artifacts compiled).uplc_text (Cps.artifacts again).uplc_text;
  assert_equal (Cps.artifacts compiled).compact_uplc (Cps.artifacts again).compact_uplc;
  assert_equal (Cps.artifacts compiled).source_map (Cps.artifacts again).source_map;
  assert_equal (Cps.program_text compiled) (Cps.program_text again);
  assert_equal (Cps.metrics compiled).build_fingerprint
    (Cps.metrics again).build_fingerprint;
  let locs = match Cps.source_map_locs compiled with
    | Some locs -> locs | None -> assert_failure "no first source-map locs"
  in
  let again_locs = match Cps.source_map_locs again with
    | Some locs -> locs | None -> assert_failure "no second source-map locs"
  in
  assert_equal locs.output_file again_locs.output_file;
  assert_equal locs.use_site_names again_locs.use_site_names;
  assert_equal locs.use_locs again_locs.use_locs;
  assert_equal locs.loc_map again_locs.loc_map;
  assert_equal Cps.c5_scope "cardalog-c5-fc05-claim-live";
  assert_equal (List.map fst locs.loc_map) (List.map fst again_locs.loc_map)

let contains haystack needle =
  try ignore (Str.search_forward (Str.regexp_string needle) haystack 0); true
  with Not_found -> false

let a4g_name (scope, stable_site, role, ordinal) =
  let buffer = Buffer.create (String.length scope * 3) in
  let encode text =
    String.iter
      (fun c ->
        Buffer.add_string buffer (Printf.sprintf "x%02x" (Char.code c)))
      text
  in
  encode scope;
  let scope = Buffer.contents buffer in
  Buffer.clear buffer;
  encode stable_site;
  let stable_site = Buffer.contents buffer in
  Buffer.clear buffer;
  encode role;
  let role = Buffer.contents buffer in
  "a4g_" ^ scope ^ "_" ^ stable_site ^ "_" ^ role ^ "_"
  ^ string_of_int ordinal

let expected_use_names scope rows =
  List.map
    (fun (stable_site, role, ordinal) ->
      a4g_name (scope, stable_site, role, ordinal))
    rows

let assert_s01_validity_roles scope
    (locs : Cabol_backend.Backend_input.source_map_locs) =
  assert_equal (List.map fst locs.use_locs) locs.use_site_names;
  let generated role = a4g_name (scope, "c5_claim_validity", role, 0) in
  List.iter
    (fun role ->
      let name = generated role in
      assert_bool ("retired validity value role remains: " ^ name)
        (not (List.mem name locs.use_site_names)))
    [ "validity_lower_data"; "validity_lower"; "validity_compare" ];
  List.iter
    (fun role ->
      let name = generated role in
      assert_bool ("validity continuation role is missing: " ^ name)
        (List.mem name locs.use_site_names))
    [ "validity_lower_data_k"; "validity_lower_k"; "validity_compare_k" ]

let stable_names (locs : Cabol_backend.Backend_input.source_map_locs) =
  List.filter (fun (name, _) -> not (List.mem name locs.use_site_names)) locs.loc_map
  |> List.map fst


let expected_claim_use_site_names =
  expected_use_names "cardalog-c5-fc05-claim-live"
    [
      ("c5_claim_signer", "signer_null_k", 0);
      ("c5_claim_signer", "signer_is_nil", 0);
      ("c5_claim_signer", "signer_head_k", 0);
      ("c5_claim_signer", "signer_head", 0);
      ("c5_claim_signer", "signer_unb_k", 0);
      ("c5_claim_signer", "signer_bytes", 0);
      ("c5_claim_signer", "signer_equals_k", 0);
      ("c5_claim_signer", "signer_equal", 0);
      ("c5_claim_signer", "signer_tail_k", 0);
      ("c5_claim_signer", "signer_tail", 0);
      ("c5_claim_signer", "signer_self", 0);
      ("c5_claim_signer", "signer_xs", 0);
      ("c5_claim_signer", "signer_loop", 0);
      ("c5_claim_signer", "signer_list_k", 0);
      ("c5_claim_signer", "signer_list", 0);
      ("c5_claim_signer", "signer_bound_null_k", 0);
      ("c5_claim_signer", "signer_bound_is_nil", 0);
      ("c5_claim_signer", "signer_bound_tail_k", 0);
      ("c5_claim_signer", "signer_bound_tail", 0);
      ("c5_claim_signer", "signer_bound_self", 0);
      ("c5_claim_signer", "signer_bound_xs", 0);
      ("c5_claim_signer", "signer_bound_loop", 0);
      ("c5_claim_signer", "signer_bound_list_k", 0);
      ("c5_claim_signer", "signer_bound_list", 0);
      ("c5_claim_signer", "signer_remaining", 0);
      ("c5_claim_signer", "signer_remaining2", 0);
      ("c5_claim_signer", "signer_decrement_k", 0);
      ("c5_claim_signer", "signer_overflow_bound_k", 0);
      ("c5_claim_signer", "signer_overflow_bound", 0);
      (* S1 ABI migration: the paid walk allocates through
         allocate_bounded_value_paid_names (enrolled O=8 bound). *)
      ("c5_claim_paid_threshold", "paid_outputs_list_k", 0);
      ("c5_claim_paid_threshold", "paid_outputs_list", 0);
      ("c5_claim_paid_sum", "paid_sum_identity", 0);
      ("c5_claim_paid_threshold", "paid_threshold_k", 0);
      ("c5_claim_paid_threshold", "paid_threshold_acc", 0);
      ("c5_claim_paid_threshold", "paid_threshold_result", 0);
      ("c5_claim_paid_threshold", "paid_threshold_ok", 0);
      ("c5_claim_paid_loop", "paid_loop", 0);
      ("c5_claim_paid_loop", "paid_loop_self", 0);
      ("c5_claim_paid_loop", "paid_loop_xs", 0);
      ("c5_claim_paid_loop", "paid_loop_acc", 0);
      ("c5_claim_paid_loop", "paid_loop_seen", 0);
      ("c5_claim_paid_loop", "paid_loop_null_k", 0);
      ("c5_claim_paid_loop", "paid_loop_is_nil", 0);
      ("c5_claim_paid_loop", "paid_loop_remaining", 0);
      ("c5_claim_paid_overflow", "paid_overflow_bound_k", 0);
      ("c5_claim_paid_overflow", "paid_overflow_bound", 0);
      ("c5_claim_paid_loop", "paid_loop_decrement_k", 0);
      ("c5_claim_paid_loop", "paid_loop_remaining2", 0);
      ("c5_claim_paid_loop", "paid_seen_init_k", 0);
      ("c5_claim_paid_loop", "paid_seen_init", 0);
      ("c5_claim_paid_sum", "paid_state_k", 0);
      ("c5_claim_paid_sum", "paid_next_acc_k", 0);
      ("c5_claim_paid_sum", "paid_next_acc", 0);
      ("c5_claim_paid_sum", "paid_next_seen", 0);
      ("c5_claim_paid_loop", "paid_loop_tail_k", 0);
      ("c5_claim_paid_loop", "paid_loop_tail", 0);
      ("c5_claim_output_projection", "paid_projection_head_k", 0);
      ("c5_claim_output_projection", "paid_projection_head", 0);
      ("c5_claim_output_projection", "paid_projection_txout_pair_k", 0);
      ("c5_claim_output_projection", "paid_projection_txout_pair", 0);
      (* S1 validation: the fail-closed tag checks add the txout/addr tag
         pairs and the cred_script (Constr 1) test after cred_tag_ok. *)
      ("c5_claim_output_projection", "paid_projection_txout_tag_k", 0);
      ("c5_claim_output_projection", "paid_projection_txout_tag", 0);
      ("c5_claim_output_projection", "paid_projection_txout_tag_ok_k", 0);
      ("c5_claim_output_projection", "paid_projection_txout_tag_ok", 0);
      ("c5_claim_output_projection", "paid_projection_txout_fields_k", 0);
      ("c5_claim_output_projection", "paid_projection_txout_fields", 0);
      ("c5_claim_output_projection", "paid_projection_addr_data_k", 0);
      ("c5_claim_output_projection", "paid_projection_addr_data", 0);
      ("c5_claim_output_projection", "paid_projection_after_addr_k", 0);
      ("c5_claim_output_projection", "paid_projection_after_addr", 0);
      ("c5_claim_output_projection", "paid_projection_value_data_k", 0);
      ("c5_claim_output_projection", "paid_projection_value_data", 0);
      ("c5_claim_output_projection", "paid_projection_addr_pair_k", 0);
      ("c5_claim_output_projection", "paid_projection_addr_pair", 0);
      ("c5_claim_output_projection", "paid_projection_addr_tag_k", 0);
      ("c5_claim_output_projection", "paid_projection_addr_tag", 0);
      ("c5_claim_output_projection", "paid_projection_addr_tag_ok_k", 0);
      ("c5_claim_output_projection", "paid_projection_addr_tag_ok", 0);
      ("c5_claim_output_projection", "paid_projection_addr_fields_k", 0);
      ("c5_claim_output_projection", "paid_projection_addr_fields", 0);
      ("c5_claim_output_projection", "paid_projection_cred_data_k", 0);
      ("c5_claim_output_projection", "paid_projection_cred_data", 0);
      ("c5_claim_output_projection", "paid_projection_cred_pair_k", 0);
      ("c5_claim_output_projection", "paid_projection_cred_pair", 0);
      ("c5_claim_output_projection", "paid_projection_cred_tag_k", 0);
      ("c5_claim_output_projection", "paid_projection_cred_tag", 0);
      ("c5_claim_beneficiary_filter", "paid_cred_tag_ok_k", 0);
      ("c5_claim_beneficiary_filter", "paid_cred_tag_ok", 0);
      ("c5_claim_beneficiary_filter", "paid_cred_script_k", 0);
      ("c5_claim_beneficiary_filter", "paid_cred_script", 0);
      ("c5_claim_output_projection", "paid_projection_cred_fields_k", 0);
      ("c5_claim_output_projection", "paid_projection_cred_fields", 0);
      ("c5_claim_output_projection", "paid_projection_pkh_data_k", 0);
      ("c5_claim_output_projection", "paid_projection_pkh_data", 0);
      ("c5_claim_output_projection", "paid_projection_pkh_k", 0);
      ("c5_claim_output_projection", "paid_projection_pkh", 0);
      ("c5_claim_beneficiary_filter", "paid_filter_equals_k", 0);
      ("c5_claim_beneficiary_filter", "paid_filter_matches", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_loop", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_self", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_xs", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_null_k", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_nil", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_head_k", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_head", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_eq_k", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_eq", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_tail_k", 0);
      ("c5_claim_beneficiary_filter", "paid_dup_tail", 0);
      ("c5_claim_beneficiary_filter", "paid_seen_cons_k", 0);
      ("c5_claim_beneficiary_filter", "paid_seen_cons", 0);
      ("c5_claim_paid_sum", "paid_value_outer_k", 0);
      ("c5_claim_paid_sum", "paid_value_outer", 0);
      ("c5_claim_paid_sum", "paid_value_sym_loop", 0);
      ("c5_claim_paid_sum", "paid_value_sym_self", 0);
      ("c5_claim_paid_sum", "paid_value_sym_xs", 0);
      ("c5_claim_paid_sum", "paid_value_sym_acc", 0);
      ("c5_claim_paid_sum", "paid_value_sym_null_k", 0);
      ("c5_claim_paid_sum", "paid_value_sym_nil", 0);
      ("c5_claim_paid_sum", "paid_value_sym_head_k", 0);
      ("c5_claim_paid_sum", "paid_value_sym_head", 0);
      ("c5_claim_paid_sum", "paid_value_outer_tail_k", 0);
      ("c5_claim_paid_sum", "paid_value_outer_tail", 0);
      ("c5_claim_paid_sum", "paid_value_sym_data_k", 0);
      ("c5_claim_paid_sum", "paid_value_sym_data", 0);
      ("c5_claim_paid_sum", "paid_value_inner_map_k", 0);
      ("c5_claim_paid_sum", "paid_value_inner_map", 0);
      ("c5_claim_paid_sum", "paid_value_sym_k", 0);
      ("c5_claim_paid_sum", "paid_value_sym", 0);
      ("c5_claim_paid_sum", "paid_value_sym_ok_k", 0);
      ("c5_claim_paid_sum", "paid_value_sym_ok", 0);
      ("c5_claim_paid_sum", "paid_value_inner_k", 0);
      ("c5_claim_paid_sum", "paid_value_inner", 0);
      ("c5_claim_paid_sum", "paid_value_tn_loop", 0);
      ("c5_claim_paid_sum", "paid_value_tn_self", 0);
      ("c5_claim_paid_sum", "paid_value_tn_xs", 0);
      ("c5_claim_paid_sum", "paid_value_tn_acc", 0);
      ("c5_claim_paid_sum", "paid_value_tn_null_k", 0);
      ("c5_claim_paid_sum", "paid_value_tn_nil", 0);
      ("c5_claim_paid_sum", "paid_value_tn_head_k", 0);
      ("c5_claim_paid_sum", "paid_value_tn_head", 0);
      ("c5_claim_paid_sum", "paid_value_inner_tail_k", 0);
      ("c5_claim_paid_sum", "paid_value_inner_tail", 0);
      ("c5_claim_paid_sum", "paid_value_tn_data_k", 0);
      ("c5_claim_paid_sum", "paid_value_tn_data", 0);
      ("c5_claim_paid_sum", "paid_value_qty_data_k", 0);
      ("c5_claim_paid_sum", "paid_value_qty_data", 0);
      ("c5_claim_paid_sum", "paid_value_tn_k", 0);
      ("c5_claim_paid_sum", "paid_value_tn", 0);
      ("c5_claim_paid_sum", "paid_value_tn_ok_k", 0);
      ("c5_claim_paid_sum", "paid_value_tn_ok", 0);
      ("c5_claim_paid_sum", "paid_value_qty_k", 0);
      ("c5_claim_paid_sum", "paid_value_qty", 0);
      ("c5_claim_paid_sum", "paid_value_inner_add_k", 0);
      ("c5_claim_paid_sum", "paid_value_inner_acc2", 0);
      ("c5_claim_paid_sum", "paid_value_inner_resume_k", 0);
      ("c5_claim_paid_sum", "paid_value_inner_total", 0);
      ("c5_claim_paid_sum", "paid_value_outer_add_k", 0);
      ("c5_claim_paid_sum", "paid_value_outer_acc2", 0);
      ("c5_claim_paid_sum", "paid_value_total_k", 0);
      ("c5_claim_paid_sum", "paid_value_total", 0);
      ("c5_claim_paid_sum", "paid_sum_add_k", 0);
      ("c5_claim_paid_sum", "paid_sum_acc2", 0);
      ("c5_claim_validity", "validity_range_unconstr_k", 0);
      ("c5_claim_validity", "validity_range_pair", 0);
      ("c5_claim_validity", "validity_range_tag_k", 0);
      ("c5_claim_validity", "validity_range_tag", 0);
      ("c5_claim_validity", "validity_range_tag_equals_k", 0);
      ("c5_claim_validity", "validity_range_tag_equals", 0);
      ("c5_claim_validity", "validity_range_fields_k", 0);
      ("c5_claim_validity", "validity_range_fields", 0);
      ("c5_claim_validity", "validity_lower_data_k", 0);
      ("c5_claim_validity", "validity_lower_k", 0);
      ("c5_claim_validity", "validity_compare_k", 0);
      ("c5_claim_signer", "context_unconstr_k", 0);
      ("c5_claim_signer", "context_pair", 0);
      ("c5_claim_signer", "context_tag_k", 0);
      ("c5_claim_signer", "context_tag", 0);
      ("c5_claim_signer", "context_tag_equals_k", 0);
      ("c5_claim_signer", "context_tag_equals", 0);
      ("c5_claim_signer", "context_fields_k", 0);
      ("c5_claim_signer", "context_fields", 0);
      ("c5_claim_signer", "shape_script_context_tail_k", 1);
      ("c5_claim_signer", "shape_script_context_tail", 1);
      ("c5_claim_signer", "shape_script_context_tail_k", 2);
      ("c5_claim_signer", "shape_script_context_tail", 2);
      ("c5_claim_signer", "shape_script_context_tail_k", 3);
      ("c5_claim_signer", "shape_script_context_tail", 3);
      ("c5_claim_signer", "shape_script_context_null_k", 0);
      ("c5_claim_signer", "shape_script_context_is_null", 0);
      ("c5_claim_signer", "txinfo_head_k", 0);
      ("c5_claim_signer", "txinfo", 0);
      ("c5_claim_signer", "redeemer_head_k", 0);
      ("c5_claim_signer", "redeemer", 0);
      ("c5_claim_signer", "txinfo_unconstr_k", 0);
      ("c5_claim_signer", "txinfo_pair", 0);
      ("c5_claim_signer", "txinfo_tag_k", 0);
      ("c5_claim_signer", "txinfo_tag", 0);
      ("c5_claim_signer", "txinfo_tag_equals_k", 0);
      ("c5_claim_signer", "txinfo_tag_equals", 0);
      ("c5_claim_signer", "txinfo_fields_k", 0);
      ("c5_claim_signer", "txinfo_fields", 0);
      ("c5_claim_signer", "shape_txinfo_tail_k", 1);
      ("c5_claim_signer", "shape_txinfo_tail", 1);
      ("c5_claim_signer", "shape_txinfo_tail_k", 2);
      ("c5_claim_signer", "shape_txinfo_tail", 2);
      ("c5_claim_signer", "shape_txinfo_tail_k", 3);
      ("c5_claim_signer", "shape_txinfo_tail", 3);
      ("c5_claim_signer", "shape_txinfo_tail_k", 4);
      ("c5_claim_signer", "shape_txinfo_tail", 4);
      ("c5_claim_signer", "shape_txinfo_tail_k", 5);
      ("c5_claim_signer", "shape_txinfo_tail", 5);
      ("c5_claim_signer", "shape_txinfo_tail_k", 6);
      ("c5_claim_signer", "shape_txinfo_tail", 6);
      ("c5_claim_signer", "shape_txinfo_tail_k", 7);
      ("c5_claim_signer", "shape_txinfo_tail", 7);
      ("c5_claim_signer", "shape_txinfo_tail_k", 8);
      ("c5_claim_signer", "shape_txinfo_tail", 8);
      ("c5_claim_signer", "shape_txinfo_tail_k", 9);
      ("c5_claim_signer", "shape_txinfo_tail", 9);
      ("c5_claim_signer", "shape_txinfo_tail_k", 10);
      ("c5_claim_signer", "shape_txinfo_tail", 10);
      ("c5_claim_signer", "shape_txinfo_tail_k", 11);
      ("c5_claim_signer", "shape_txinfo_tail", 11);
      ("c5_claim_signer", "shape_txinfo_tail_k", 12);
      ("c5_claim_signer", "shape_txinfo_tail", 12);
      ("c5_claim_signer", "shape_txinfo_tail_k", 13);
      ("c5_claim_signer", "shape_txinfo_tail", 13);
      ("c5_claim_signer", "shape_txinfo_tail_k", 14);
      ("c5_claim_signer", "shape_txinfo_tail", 14);
      ("c5_claim_signer", "shape_txinfo_tail_k", 15);
      ("c5_claim_signer", "shape_txinfo_tail", 15);
      ("c5_claim_signer", "shape_txinfo_tail_k", 16);
      ("c5_claim_signer", "shape_txinfo_tail", 16);
      ("c5_claim_signer", "shape_txinfo_null_k", 0);
      ("c5_claim_signer", "shape_txinfo_is_null", 0);
      ("c5_claim_signer", "outputs_head_k", 0);
      ("c5_claim_signer", "outputs", 0);
      ("c5_claim_signer", "valid_range_head_k", 0);
      ("c5_claim_signer", "valid_range", 0);
      ("c5_claim_signer", "signatories_head_k", 0);
      ("c5_claim_signer", "signatories", 0)
    ]

let expected_loc (span : S.span) =
  { Cabol_common.Ast.filename = span.start_pos.filename;
    line_start = span.start_pos.line; line_end = span.end_pos.line;
    col_start = max 0 (span.start_pos.column - 1);
    col_end = max 0 (span.end_pos.column - 1) }

let test_anti_theater_maps_and_metadata _ =
  let compiled = get_compiled () in
  let plan = Cps.plan compiled in
  let artifacts = Cps.artifacts compiled in
  let uplc = String.lowercase_ascii artifacts.uplc_text in
  List.iter
    (fun needle -> assert_bool ("missing live operation " ^ needle) (contains uplc needle))
    [ "equalsbytestring"; "addinteger"; "lessthanequalsinteger"; "headlist";
      "taillist"; "nulllist"; "ifthenelse"; "unconstrdata"; "unlistdata";
      "unbdata"; "unidata" ];
  assert_bool "fixture other is not embedded" (not (contains uplc "#6f74686572"));
  assert_bool "beneficiary is embedded" (contains uplc "#62656e");
  let metadata = Cps.metadata compiled in
  assert_equal "CardaLog-C5-FC05-claim-live" metadata.program_name;
  assert_equal [ "ctx" ] metadata.program_params;
  assert_equal [ (Plan.canonical_filename, Some Plan.canonical_source) ]
    metadata.source_files;
  assert_equal "cardalog" metadata.language_id;
  assert_equal "0.0.0" metadata.language_version;
  assert_equal (Some Cabol_kernel.Script_context.Spending) metadata.purpose;
  assert_bool "No_fields" metadata.no_fields;
  let locs = match Cps.source_map_locs compiled with
    | Some locs -> locs | None -> assert_failure "no source map locs"
  in
  assert_equal "fc05_claim_live.uplc" locs.output_file;
  List.iter
    (fun (name, span) ->
      match List.assoc_opt name locs.loc_map with
      | Some loc -> assert_equal (expected_loc span) loc
      | None -> assert_failure ("missing source-map site " ^ name))
    [ ("c5_claim_signer", plan.spans.signer);
      ("c5_claim_paid_loop", plan.spans.paid_loop);
      ("c5_claim_output_projection", plan.spans.projection);
      ("c5_claim_beneficiary_filter", plan.spans.filter);
      ("c5_claim_paid_sum", plan.spans.sum);
      ("c5_claim_paid_threshold", plan.spans.payout_threshold);
      ("c5_claim_paid_overflow", plan.spans.overflow);
      ("c5_claim_validity", plan.spans.validity);
      ("c5_claim_finish", plan.spans.finish) ];
  let validity_names =
    expected_use_names "cardalog-c5-fc05-claim-live"
      [ ("c5_claim_validity", "validity_range_tag_k", 0);
        ("c5_claim_validity", "validity_range_tag", 0);
        ("c5_claim_validity", "validity_range_tag_equals_k", 0);
        ("c5_claim_validity", "validity_range_tag_equals", 0) ]
  in
  List.iter
    (fun name ->
      let expected = Some (expected_loc plan.spans.validity) in
      assert_equal expected (List.assoc_opt name locs.use_locs);
      assert_equal expected (List.assoc_opt name locs.loc_map))
    validity_names;
  assert_bool "nonempty map" (artifacts.source_map <> "");
  assert_bool "map names canonical file" (contains artifacts.source_map Plan.canonical_filename);
  assert_bool "source map mappings are nonempty"
    (not (contains artifacts.source_map "\"mappings\": \"\""));
  assert_bool "source map has deterministic C5 generated scope"
    (contains artifacts.source_map "x63x61x72x64x61x6cx6fx67x2dx63x35");
  assert_bool "C5 generated use-site names are nonempty"
    (locs.use_site_names <> []);
  assert_equal (List.map fst locs.use_locs) locs.use_site_names;
  assert_equal expected_claim_use_site_names locs.use_site_names;
  assert_s01_validity_roles "cardalog-c5-fc05-claim-live" locs;
  assert_equal
    [ "c5_claim_signer"; "c5_claim_paid_loop"; "c5_claim_output_projection";
      "c5_claim_beneficiary_filter"; "c5_claim_paid_sum";
      "c5_claim_paid_threshold"; "c5_claim_paid_overflow";
      "c5_claim_validity"; "c5_claim_finish" ]
    (stable_names locs);
  let again = get_compiled () in
  let again_locs =
    match Cps.source_map_locs again with
    | Some locs -> locs
    | None -> assert_failure "repeat compile lost source-map locs"
  in
  assert_equal locs.use_site_names again_locs.use_site_names;
  assert_equal locs.use_locs again_locs.use_locs;
  assert_equal locs.loc_map again_locs.loc_map

let test_association_sizes_and_cost _ =
  let compiled = get_compiled () in
  let metrics = Cps.metrics compiled in
  Printf.printf "C5 sizes: pretty=%d compact=%d map=%d\n%!"
    metrics.pretty_bytes metrics.compact_bytes metrics.source_map_bytes;
  (* Strict Bool closure check on the shared lower walk: measured pretty
     150,976. The cap is that measured value. The growth comes from the
     strict Bool closure check. *)
  assert_bool "pretty ceiling" (metrics.pretty_bytes <= 150_976);
  (* S1 ABI migration: rebased for the real-shape paid walk (measured
     C5 sizes 117,072 / 65,374 / 34,592). *)
  assert_bool "compact ceiling" (metrics.compact_bytes <= 82_000);
  assert_bool "map ceiling" (metrics.source_map_bytes <= 120000);
  let plan = Cps.plan compiled in
  (match Cps.compile { plan with beneficiary_atom = "attacker" } with
   | Ok _ -> assert_failure "forged associated plan compiled"
   | Error _ -> ());
  assert_equal "ben" (Cps.plan compiled).beneficiary_atom;
  if not (Cabol_cardalog.Relcore.pluc_on_path ()) then
    Printf.printf "C5 pluc cost: skipped (pluc absent)\n%!"
  else
    let data = live_context ~signers:[ "ben" ] [ output "ben" 2; output "ben" 3 ] 100 in
    let apply =
      Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data data
      |> fun text ->
         List.fold_left
           (fun text (lower, upper) ->
             Str.global_replace (Str.regexp_string lower) upper text)
           text
           [ ("(constr", "(Constr"); ("(list", "(List"); ("(map", "(Map");
             ("(i", "(I"); ("(b", "(B") ]
    in
    match Cps.pluc_cost ~apply compiled with
    | Ok { Cabol_cardalog.Relcore.cpu = Some cpu; mem = Some mem } ->
        Printf.printf "C5 pluc cost: cpu=%d mem=%d\n%!" cpu mem;
        assert_bool "cpu positive" (cpu > 0);
        assert_bool "memory positive" (mem > 0)
    | Ok _ -> assert_failure "pluc cost missing cpu/memory"
    | Error message -> assert_failure ("pluc cost failed: " ^ message)

let suite =
  "fc05_claim_live" >::: [
    "language and reference" >:: test_language_and_reference;
    "forgery matrix" >:: test_forgery_matrix;
    "same compiled artifact live matrix" >:: test_same_compiled_artifact_live_matrix;
    "anti theater maps metadata" >:: test_anti_theater_maps_and_metadata;
    "association sizes cost" >:: test_association_sizes_and_cost ]

let () = run_test_tt_main suite
