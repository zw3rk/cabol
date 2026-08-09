open OUnit2

module P = Cabol_cardalog.Fc05_dispatch_plan
module C = Cabol_cardalog.Fc05_dispatch_cps
module S = Cabol_cardalog.Syntax
module K = Cabol_cardalog.Checked
module R = Cabol_cardalog.Reference_executor
module CR = Cabol_cardalog.Cardano_relations
module FC = Cabol_cardalog.Fact_catalog
module E = Cabol_backend.Eval_reference
module U = Cabol_uplc.Uplc_ast
module F = Cabol_kernel.Sc_fixture

let get_plan () =
  match P.build () with
  | Ok plan -> plan
  | Error error -> assert_failure (P.format_error error)

let get_compiled () =
  match C.compile (get_plan ()) with
  | Ok compiled -> compiled
  | Error error -> assert_failure (C.format_error error)

let contains haystack needle =
  try ignore (Str.search_forward (Str.regexp_string needle) haystack 0); true
  with Not_found -> false

let encoded_name text =
  let buffer = Buffer.create (String.length text * 3) in
  String.iter (fun c -> Buffer.add_string buffer (Printf.sprintf "x%02x" (Char.code c))) text;
  Buffer.contents buffer

let generated_name_count locs role =
  List.length
    (List.filter (fun name -> contains name (encoded_name role)) locs.use_site_names)

let stable_names locs expected =
  List.filter (fun (name, _) -> List.mem name expected) locs.loc_map
  |> List.map fst

let count haystack needle =
  let regexp = Str.regexp_string needle in
  let rec loop at total =
    try
      let next = Str.search_forward regexp haystack at in
      loop (next + String.length needle) (total + 1)
    with Not_found -> total
  in
  loop 0 0

let find_predicate (plan : P.candidate) name =
  match List.find_opt
      (fun (predicate : Cabol_cardalog.Planner.predicate_plan) -> predicate.name = name)
      plan.claim.analysis.planner.predicates with
  | Some predicate -> predicate
  | None -> assert_failure ("missing predicate plan " ^ name)

let reject label candidate =
  match P.validate_and_rebuild candidate with
  | Ok _ -> assert_failure (label ^ " was accepted")
  | Error error ->
      assert_equal P.canonical_filename error.span.start_pos.filename

let test_source_checker_planner_and_tags _ =
  let plan = get_plan () in
  let syntax =
    match S.parse ~filename:P.canonical_filename P.canonical_source with
    | Ok syntax -> syntax
    | Error error -> assert_failure (S.format_error error)
  in
  assert_equal P.canonical_source (S.pretty syntax);
  let checked =
    match K.check_declarative_program syntax with
    | Ok checked -> checked
    | Error error -> assert_failure (K.format_error error)
  in
  assert_equal checked plan.checked_program;
  assert_equal 10 (List.length checked);
  assert_equal [ "tx_signatory"; "tx_redeemer_int"; "claim_tag"; "cancel_tag";
                 "selected_claim"; "selected_cancel" ]
    [ plan.tx_signatory.name; plan.tx_redeemer_int.name; plan.claim_tag_decl.name;
      plan.cancel_tag_decl.name; plan.selected_claim.name; plan.selected_cancel.name ];
  List.iter
    (fun (declaration : K.declaration) -> assert_equal K.Set declaration.multiplicity)
    [ plan.tx_signatory; plan.tx_redeemer_int; plan.claim_tag_decl;
      plan.cancel_tag_decl; plan.selected_claim; plan.selected_cancel ];
  (match plan.claim_tag_fact.arguments, plan.cancel_tag_fact.arguments with
   | [ claim ], [ cancel ] ->
       assert_equal K.Integer claim.typ;
       assert_equal K.Integer cancel.typ;
       assert_equal (S.Integer_literal Z.zero) claim.source;
       assert_equal (S.Integer_literal Z.one) cancel.source
   | _ -> assert_failure "tag facts are not unary integers");
  assert_equal Z.zero plan.claim_tag;
  assert_equal Z.one plan.cancel_tag;
  assert_bool "tag values are distinct" (not (Z.equal plan.claim_tag plan.cancel_tag));
  List.iter
    (fun (name, bound, source_count, admitted) ->
      let predicate = find_predicate plan name in
      assert_equal ~printer:Z.to_string bound predicate.finite_bound;
      assert_equal ~printer:Z.to_string source_count predicate.source_occurrence_count;
      assert_equal ~printer:Z.to_string admitted predicate.admitted_count;
      assert_equal K.Set predicate.multiplicity;
      assert_equal Cabol_cardalog.Planner.Acyclic predicate.recursion)
    [ ("tx_signatory", Z.of_int 8, Z.zero, Z.zero);
      ("tx_redeemer_int", Z.one, Z.zero, Z.zero);
      ("claim_tag", Z.one, Z.one, Z.one);
      ("cancel_tag", Z.one, Z.one, Z.one);
      ("selected_claim", Z.one, Z.zero, Z.zero);
      ("selected_cancel", Z.one, Z.zero, Z.zero) ];
  let assert_schedule (association : P.association) expected =
    assert_equal expected
      (List.map (fun (goal : Cabol_cardalog.Planner.scheduled_goal) ->
         goal.source_index, goal.goal.atom.predicate, goal.binding_before,
         goal.binding_after) association.rule_plan.goals)
  in
  assert_schedule plan.claim [ (0, "tx_redeemer_int", [], [ "Action" ]);
                               (1, "claim_tag", [ "Action" ], [ "Action" ]) ];
  assert_schedule plan.cancel [ (0, "tx_redeemer_int", [], [ "Action" ]);
                               (1, "cancel_tag", [ "Action" ], [ "Action" ]) ]

let check_association (association : P.association) selected opposite tag
    (fact_span : S.span) fact_pred =
    assert_equal 1 (List.length association.final_row.values);
    assert_equal [ FC.Integer tag ] association.final_row.values;
    assert_equal 1 (List.length association.redeemer_row.values);
    assert_equal [ FC.Integer tag ] association.redeemer_row.values;
    let selected_rows =
      List.find (fun (relation : R.relation) -> relation.declaration.name = selected)
        association.reference.relations
    in
    assert_equal 1 (List.length selected_rows.rows);
    let other_rows =
      List.find (fun (relation : R.relation) -> relation.declaration.name = opposite)
        association.reference.relations
    in
    assert_equal [] other_rows.rows;
  match association.final_proof with
  | R.Rule_application { predicate; goals; _ } ->
      assert_equal selected predicate;
      assert_equal 2 (List.length goals);
      (match goals with
       | [ external_witness; source ] ->
           (match external_witness.proof with
            | R.External_typed { relation; row_id; fixture_index } ->
                assert_equal "tx_redeemer_int" relation;
                assert_equal association.redeemer_row.id row_id;
                assert_equal Z.zero fixture_index
            | _ -> assert_failure "redeemer witness is not External_typed");
           (match source.proof with
            | R.Source_fact { predicate; row_id; span } ->
                assert_equal fact_pred predicate;
                assert_equal source.row_id row_id;
                assert_equal fact_span span
            | _ -> assert_failure "tag witness is not Source_fact")
       | _ -> assert_failure "dispatch proof does not have two goals")
  | _ -> assert_failure "dispatch final proof is not a rule application"

let test_reference_association _ =
  let plan = get_plan () in
  check_association plan.claim "selected_claim" "selected_cancel" plan.claim_tag
    plan.spans.claim_fact "claim_tag";
  check_association plan.cancel "selected_cancel" "selected_claim" plan.cancel_tag
    plan.spans.cancel_fact "cancel_tag";
  assert_equal plan.checked_program plan.claim.analysis.checked_program;
  assert_equal plan.checked_program plan.cancel.analysis.checked_program;
  assert_bool "claim has typed redeemer row"
    (List.exists (fun (row : CR.typed_external_row) -> row.id = plan.claim.redeemer_row.id)
       plan.claim.analysis.redeemer_int.rows)

let test_candidate_forgery_matrix _ =
  let plan = get_plan () in
  reject "source" { plan with source = plan.source ^ "\n" };
  reject "filename" { plan with filename = "attacker.clog" };
  reject "bounds" { plan with bounds = { plan.bounds with claim_tag = Z.of_int 2 } };
  reject "claim tag" { plan with claim_tag = Z.one };
  reject "cancel tag" { plan with cancel_tag = Z.zero };
  reject "equal tags" { plan with claim_tag = plan.cancel_tag };
  reject "swapped tags" { plan with claim_tag = Z.one; cancel_tag = Z.zero };
  reject "checked program" { plan with checked_program = [] };
  reject "claim fact" { plan with claim_tag_fact = { plan.claim_tag_fact with predicate = "x" } };
  reject "cancel fact" { plan with cancel_tag_fact = { plan.cancel_tag_fact with predicate = "x" } };
  reject "claim analysis" { plan with claim = { plan.claim with analysis = plan.cancel.analysis } };
  reject "cancel analysis" { plan with cancel = { plan.cancel with analysis = plan.claim.analysis } };
  reject "claim reference" { plan with claim = { plan.claim with reference = plan.cancel.reference } };
  reject "cancel reference" { plan with cancel = { plan.cancel with reference = plan.claim.reference } };
  reject "claim schedule" { plan with claim = { plan.claim with rule_plan =
    { plan.claim.rule_plan with goals = [] } } };
  reject "cancel proof" { plan with cancel = { plan.cancel with final_proof =
    R.Source_fact { predicate = "cancel_tag"; row_id = "forged"; span = plan.spans.cancel_fact } } };
  reject "claim candidate" { plan with claim_plan =
    { plan.claim_plan with beneficiary_atom = "attacker" } };
  reject "cancel candidate" { plan with cancel_plan =
    { plan.cancel_plan with custodian_authority = "attacker" } };
  reject "association" { plan with claim = { plan.claim with final_row = plan.cancel.final_row } };
  reject "branch swap" { plan with claim = plan.cancel; cancel = plan.claim };
  let forged = { plan with spans = { plan.spans with dispatch =
    { plan.spans.dispatch with start_pos =
      { plan.spans.dispatch.start_pos with filename = "attacker.clog" } } } } in
  reject "span" forged

let expected_loc (span : S.span) =
  { Cabol_common.Ast.filename = span.start_pos.filename; line_start = span.start_pos.line;
    line_end = span.end_pos.line; col_start = max 0 (span.start_pos.column - 1);
    col_end = max 0 (span.end_pos.column - 1) }

let test_retained_branches_and_artifact _ =
  let plan = get_plan () in
  let claim_one =
    match Cabol_cardalog.Fc05_claim_cps.compile plan.claim_plan with
    | Ok value -> value
    | Error error -> assert_failure (Cabol_cardalog.Fc05_claim_cps.format_error error)
  in
  let claim_two =
    match Cabol_cardalog.Fc05_claim_cps.compile plan.claim_plan with
    | Ok value -> value
    | Error error -> assert_failure (Cabol_cardalog.Fc05_claim_cps.format_error error)
  in
  assert_equal (Cabol_cardalog.Fc05_claim_cps.artifacts claim_one).uplc_text
    (Cabol_cardalog.Fc05_claim_cps.artifacts claim_two).uplc_text;
  assert_equal (Cabol_cardalog.Fc05_claim_cps.artifacts claim_one).source_map
    (Cabol_cardalog.Fc05_claim_cps.artifacts claim_two).source_map;
  let cancel_one =
    match Cabol_cardalog.Fc05_cancel_cps.compile plan.cancel_plan with
    | Ok value -> value
    | Error error -> assert_failure (Cabol_cardalog.Fc05_cancel_cps.format_error error)
  in
  let cancel_two =
    match Cabol_cardalog.Fc05_cancel_cps.compile plan.cancel_plan with
    | Ok value -> value
    | Error error -> assert_failure (Cabol_cardalog.Fc05_cancel_cps.format_error error)
  in
  assert_equal (Cabol_cardalog.Fc05_cancel_cps.artifacts cancel_one).uplc_text
    (Cabol_cardalog.Fc05_cancel_cps.artifacts cancel_two).uplc_text;
  let claim_locs =
    match Cabol_cardalog.Fc05_claim_cps.source_map_locs claim_one with
    | Some locs -> locs
    | None -> assert_failure "missing standalone Claim source-map locations"
  in
  let cancel_locs =
    match Cabol_cardalog.Fc05_cancel_cps.source_map_locs cancel_one with
    | Some locs -> locs
    | None -> assert_failure "missing standalone Cancel source-map locations"
  in
  assert_equal 1
    (generated_name_count claim_locs "context_unconstr_k");
  assert_equal 1
    (generated_name_count cancel_locs "context_unconstr_k");
  let compiled = get_compiled () in
  let metadata = C.metadata compiled in
  assert_equal "CardaLog-C6b-FC05-dispatch-live" metadata.program_name;
  assert_equal [ "ctx" ] metadata.program_params;
  assert_equal
    [ (plan.filename, Some plan.source);
      (plan.claim_plan.filename, Some plan.claim_plan.source);
      (plan.cancel_plan.filename, Some plan.cancel_plan.source) ] metadata.source_files;
  assert_equal (Some Cabol_kernel.Script_context.Spending) metadata.purpose;
  assert_bool "No_fields" metadata.no_fields;
  assert_equal (Some Cabol_backend.Backend_artifacts.Residual) metadata.residual_mode;
  let artifacts = C.artifacts compiled in
  assert_bool "map is nonempty" (artifacts.source_map <> "");
  assert_bool "map has mappings" (not (contains artifacts.source_map "\"mappings\": \"\""));
  let locs = match C.source_map_locs compiled with
    | Some locs -> locs
    | None -> assert_failure "missing source map locations"
  in
  assert_equal "fc05_dispatch_live.uplc" locs.output_file;
  List.iter
    (fun (name, span) -> assert_equal (Some (expected_loc span)) (List.assoc_opt name locs.loc_map))
    [ ("c6b_redeemer_projection", plan.spans.projection);
      ("c6b_claim_branch", plan.spans.claim_branch);
      ("c6b_cancel_branch", plan.spans.cancel_branch);
      ("c6b_dispatch", plan.spans.dispatch);
      ("c5_claim_signer", plan.claim_plan.spans.signer);
      ("c5_claim_paid_loop", plan.claim_plan.spans.paid_loop);
      ("c5_claim_validity", plan.claim_plan.spans.validity);
      ("c4j_cancel_signer", plan.cancel_plan.spans.signer_goal) ];
  assert_bool "generated use sites" (locs.use_site_names <> []);
  assert_bool "generated use locations" (locs.use_locs <> []);
  assert_equal (List.map fst locs.use_locs) locs.use_site_names;
  assert_equal 1 (generated_name_count locs "context_unconstr_k");
  assert_equal 0 (generated_name_count locs "redeemer_context_unconstr_k");
  assert_equal
    [ "c6b_redeemer_projection"; "c6b_claim_branch"; "c6b_cancel_branch";
      "c6b_dispatch"; "c5_claim_signer"; "c5_claim_paid_loop";
      "c5_claim_output_projection"; "c5_claim_beneficiary_filter";
      "c5_claim_paid_sum"; "c5_claim_paid_threshold";
      "c5_claim_paid_overflow"; "c5_claim_validity"; "c5_claim_finish";
      "c4j_cancel_signer"; "c4j_finish" ]
    (stable_names locs
       [ "c6b_redeemer_projection"; "c6b_claim_branch"; "c6b_cancel_branch";
         "c6b_dispatch"; "c5_claim_signer"; "c5_claim_paid_loop";
         "c5_claim_output_projection"; "c5_claim_beneficiary_filter";
         "c5_claim_paid_sum"; "c5_claim_paid_threshold";
         "c5_claim_paid_overflow"; "c5_claim_validity"; "c5_claim_finish";
         "c4j_cancel_signer"; "c4j_finish" ]);
  let lower = String.lowercase_ascii artifacts.uplc_text in
  List.iter (fun needle -> assert_bool ("missing " ^ needle) (contains lower needle))
    [ "unconstrdata"; "headlist"; "taillist"; "unidata"; "equalsinteger";
      "ifthenelse"; "equalsbytestring"; "lessthanequalsinteger" ];
  (* Shared ScriptContext shape guards add equality checks; retain the two
     dispatch-tag comparisons as a lower-bound invariant. *)
  assert_bool "dispatch has both tag comparisons"
    (count lower "(builtin equalsinteger)" >= 2);
  assert_bool "no CPS TSelect" (not (contains (C.program_text compiled) "TSelect"));
  assert_bool "no UPLC tselect" (not (contains lower "tselect"))

let context ~redeemer_int ~signatories ~outputs ~lower =
  F.to_script_context_data ~signatories ~output_addrs:outputs ~validity_lower:lower
    (F.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int; deadline_posix_ms = lower;
         lovelace_have = 0; lovelace_need = 0; datum_beneficiary = "ben" })

let replace_nth index replacement values =
  let rec loop current = function
    | [] -> []
    | _ :: rest when current = index -> replacement :: rest
    | value :: rest -> value :: loop (current + 1) rest
  in
  loop 0 values

let malformed_redeemer data =
  match data with
  | U.Constr (tag, [ txinfo; _redeemer; script_info ]) ->
      U.Constr (tag, [ txinfo; U.B (Bytes.of_string "not-an-integer"); script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext"

let malformed_txinfo_field field value data =
  match data with
  | U.Constr (ctx_tag, [ U.Constr (tx_tag, fields); redeemer; script_info ]) ->
      U.Constr (ctx_tag,
        [ U.Constr (tx_tag, replace_nth field value fields); redeemer; script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext with TxInfo"

let malformed_context_tag data =
  match data with
  | U.Constr (_tag, fields) -> U.Constr (Z.one, fields)
  | _ -> assert_failure "fixture is not a ScriptContext"

let malformed_txinfo_tag data =
  match data with
  | U.Constr (ctx_tag, [ U.Constr (_tag, fields); redeemer; script_info ]) ->
      U.Constr (ctx_tag, [ U.Constr (Z.one, fields); redeemer; script_info ])
  | _ -> assert_failure "fixture is not a ScriptContext with TxInfo"

let malformed_outer_fields extra data =
  match data with
  | U.Constr (ctx_tag, [ txinfo; redeemer; script_info ]) when extra > 0 ->
      U.Constr (ctx_tag, [ txinfo; redeemer; script_info; U.I Z.zero ])
  | U.Constr (ctx_tag, [ txinfo; redeemer; _script_info ]) when extra < 0 ->
      U.Constr (ctx_tag, [ txinfo; redeemer ])
  | _ -> assert_failure "fixture is not a ScriptContext with three fields"

let assert_result compiled label data expected =
  assert_equal ~msg:label expected (E.is_unit_success (C.evaluate compiled data))

let test_runtime_matrix _ =
  let compiled = get_compiled () in
  let claim_ok = context ~redeemer_int:0 ~signatories:[ "ben" ]
      ~outputs:[ "ben", 2; "ben", 3 ] ~lower:100 in
  let cancel_ok = context ~redeemer_int:1 ~signatories:[ "cust" ]
      ~outputs:[ "other", 9 ] ~lower:0 in
  assert_result compiled "claim accepts C5 case" claim_ok true;
  assert_result compiled "cancel accepts C4j case" cancel_ok true;
  assert_result compiled "unknown integer rejects"
    (context ~redeemer_int:7 ~signatories:[ "ben" ] ~outputs:[] ~lower:100) false;
  assert_result compiled "malformed redeemer rejects" (malformed_redeemer claim_ok) false;
  assert_result compiled "wrong ScriptContext tag rejects"
    (malformed_context_tag claim_ok) false;
  assert_result compiled "wrong TxInfo tag rejects"
    (malformed_txinfo_tag claim_ok) false;
  assert_result compiled "extra outer ScriptContext field rejects"
    (malformed_outer_fields 1 claim_ok) false;
  assert_result compiled "missing outer ScriptContext field rejects"
    (malformed_outer_fields (-1) claim_ok) false;
  assert_result compiled "claim missing signer rejects"
    (context ~redeemer_int:0 ~signatories:[] ~outputs:[ "ben", 2; "ben", 3 ] ~lower:100) false;
  assert_result compiled "claim low payout rejects"
    (context ~redeemer_int:0 ~signatories:[ "ben" ] ~outputs:[ "ben", 2 ] ~lower:100) false;
  assert_result compiled "claim early validity rejects"
    (context ~redeemer_int:0 ~signatories:[ "ben" ] ~outputs:[ "ben", 2; "ben", 3 ] ~lower:99) false;
  assert_result compiled "claim malformed signer tail rejects"
    (malformed_txinfo_field 8 (U.DataList [ U.B (Bytes.of_string "ben"); U.I Z.zero ]) claim_ok) false;
  assert_result compiled "claim malformed output rejects"
    (malformed_txinfo_field 2 (U.DataList [ U.I Z.zero ]) claim_ok) false;
  assert_result compiled "claim malformed validity rejects"
    (malformed_txinfo_field 7 (U.I Z.zero) claim_ok) false;
  assert_result compiled "claim ninth signer rejects"
    (context ~redeemer_int:0
       ~signatories:[ "ben"; "s1"; "s2"; "s3"; "s4"; "s5"; "s6"; "s7"; "s8" ]
       ~outputs:[ "ben", 2; "ben", 3 ] ~lower:100) false;
  assert_result compiled "cancel missing custodian rejects"
    (context ~redeemer_int:1 ~signatories:[] ~outputs:[] ~lower:0) false;
  assert_result compiled "cancel ninth signer rejects"
    (context ~redeemer_int:1
       ~signatories:[ "cust"; "s1"; "s2"; "s3"; "s4"; "s5"; "s6"; "s7"; "s8" ]
       ~outputs:[] ~lower:0) false;
  let nine_outputs = List.init 9 (fun _ -> "ben", 1) in
  assert_result compiled "cancel is lazy over over-bound claim outputs"
    (context ~redeemer_int:1 ~signatories:[ "cust" ] ~outputs:nine_outputs ~lower:0) true;
  assert_result compiled "cancel is lazy over malformed claim outputs"
    (malformed_txinfo_field 2 (U.I Z.zero) cancel_ok) true;
  assert_result compiled "cancel is lazy over malformed validity"
    (malformed_txinfo_field 7 (U.I Z.zero) cancel_ok) true;
  assert_result compiled "claim is lazy over missing custodian"
    (context ~redeemer_int:0 ~signatories:[ "ben" ] ~outputs:[ "ben", 2; "ben", 3 ] ~lower:100) true

let data_text data =
  Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data data
  |> fun text ->
  List.fold_left
    (fun text (lower, upper) -> Str.global_replace (Str.regexp_string lower) upper text)
    text
    [ ("(constr", "(Constr"); ("(list", "(List"); ("(map", "(Map");
      ("(i", "(I"); ("(b", "(B") ]

let test_determinism_sizes_cost_and_explain _ =
  let compiled = get_compiled () in
  let repeated = get_compiled () in
  let first = C.artifacts compiled and second = C.artifacts repeated in
  assert_equal first.uplc_text second.uplc_text;
  assert_equal first.compact_uplc second.compact_uplc;
  assert_equal first.source_map second.source_map;
  assert_equal first.build_fingerprint second.build_fingerprint;
  assert_equal (C.program_text compiled) (C.program_text repeated);
  let sizes = C.metrics compiled in
  Printf.printf "C6b size tuple: pretty=%d compact=%d flat=" sizes.pretty_bytes sizes.compact_bytes;
  let serialized = C.serialization compiled in
  (match serialized.flat_bytes, serialized.double_cbor_bytes with
   | Some flat, Some cbor ->
       Printf.printf "%d double-cbor=%d map=%d\n%!" flat cbor sizes.source_map_bytes;
       assert_bool "flat positive" (flat > 0);
       assert_bool "double-cbor positive" (cbor > 0);
       assert_bool "double-cbor wraps flat" (cbor >= flat)
   | None, None ->
       Printf.printf "unavailable double-cbor=unavailable map=%d\n%!" sizes.source_map_bytes;
       assert_bool "honest unavailable only without pluc" (not (Cabol_cardalog.Relcore.pluc_on_path ()))
   | _ -> assert_failure "serialization availability is inconsistent");
  assert_bool "pretty ceiling" (sizes.pretty_bytes < 250000);
  assert_bool "compact ceiling" (sizes.compact_bytes < 140000);
  assert_bool "map ceiling" (sizes.source_map_bytes < 100000);
  let explanation = P.explain (C.plan compiled) in
  List.iter (fun needle -> assert_bool ("explain missing " ^ needle) (contains explanation needle))
    [ "finite typed CardaLog"; "live=ScriptContext field 1"; "no general ledger";
      "no general ScriptContext"; "no unbounded-resolution"; "no Prolog";
      "no general-ADT"; "fixtures are reference evidence" ];
  if Cabol_cardalog.Relcore.pluc_on_path () then begin
    let claim_cost = C.pluc_cost ~apply:(data_text (context ~redeemer_int:0
      ~signatories:[ "ben" ] ~outputs:[ "ben", 2; "ben", 3 ] ~lower:100)) compiled in
    let cancel_cost = C.pluc_cost ~apply:(data_text (context ~redeemer_int:1
      ~signatories:[ "cust" ] ~outputs:[] ~lower:0)) compiled in
    let assert_cost label = function
      | Ok { Cabol_cardalog.Relcore.cpu = Some cpu; mem = Some mem } ->
          Printf.printf "C6b %s PluC cost: cpu=%d mem=%d\n%!" label cpu mem;
          assert_bool (label ^ " cpu positive") (cpu > 0);
          assert_bool (label ^ " memory positive") (mem > 0)
      | Ok _ -> assert_failure (label ^ " PluC cost missing axis")
      | Error error -> assert_failure (label ^ " PluC cost failed: " ^ error)
    in
    assert_cost "Claim" claim_cost;
    assert_cost "Cancel" cancel_cost
  end else Printf.printf "C6b PluC costs: skipped (pluc absent)\n%!"

let suite =
  "fc05_dispatch_live" >::: [
    "source checker planner tags" >:: test_source_checker_planner_and_tags;
    "reference association" >:: test_reference_association;
    "candidate forgery matrix" >:: test_candidate_forgery_matrix;
    "retained branches artifact" >:: test_retained_branches_and_artifact;
    "runtime matrix" >:: test_runtime_matrix;
    "determinism sizes cost explain" >:: test_determinism_sizes_cost_and_explain ]

let () = run_test_tt_main suite
