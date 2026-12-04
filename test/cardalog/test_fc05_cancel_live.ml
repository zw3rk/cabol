open OUnit2

module Plan = Cabol_cardalog.Fc05_cancel_plan
module Cps = Cabol_cardalog.Fc05_cancel_cps
module S = Cabol_cardalog.Syntax
module Checked = Cabol_cardalog.Checked
module P = Cabol_cardalog.Planner
module R = Cabol_cardalog.Reference_executor
module CR = Cabol_cardalog.Cardano_relations
module FC = Cabol_cardalog.Fact_catalog
module U = Cabol_uplc.Uplc_ast
module E = Cabol_backend.Eval_reference
module F = Cabol_kernel.Sc_fixture

let get_plan () =
  match Plan.build () with
  | Ok plan -> plan
  | Error error -> assert_failure (Plan.format_error error)

let get_compiled () =
  match Cps.compile (get_plan ()) with
  | Ok compiled -> compiled
  | Error error -> assert_failure (Cps.format_error error)

let reject label candidate =
  match Plan.validate candidate with
  | Ok () -> assert_failure (label ^ " was accepted")
  | Error error ->
      assert_bool (label ^ " was not a located C4j error")
        (String.length error.code = 10
         && String.sub error.code 0 9 = "CLOG-E274"
         && error.span.start_pos.filename = Plan.canonical_filename)

let reject_at label expected_span candidate =
  match Plan.validate candidate with
  | Ok () -> assert_failure (label ^ " was accepted")
  | Error error ->
      assert_equal ~msg:(label ^ " span") expected_span error.span;
      assert_equal Plan.canonical_filename error.span.start_pos.filename

let predicate plan name =
  match
    List.find_opt
      (fun (item : P.predicate_plan) -> item.name = name)
      plan.Plan.analysis.planner.predicates
  with
  | Some item -> item
  | None -> assert_failure ("missing predicate plan " ^ name)

let assert_signature (declaration : Checked.declaration) expected_type expected_mode =
  match declaration.Checked.arguments with
  | [ (argument : Checked.declaration_argument) ] ->
      assert_equal expected_type argument.typ;
      assert_equal expected_mode argument.mode
  | _ -> assert_failure ("unexpected signature for " ^ declaration.name)

let test_language_authority _ =
  let plan = get_plan () in
  (match S.parse ~filename:Plan.canonical_filename Plan.canonical_source with
   | Error error -> assert_failure (S.format_error error)
   | Ok syntax -> assert_equal Plan.canonical_source (S.pretty syntax));
  assert_equal Plan.canonical_filename plan.filename;
  assert_equal [ "tx_signatory"; "custodian"; "fc05_cancel" ]
    [ plan.tx_signatory.name; plan.custodian.name; plan.fc05_cancel.name ];
  assert_equal Checked.Nondet plan.tx_signatory.determinism;
  assert_equal Checked.Semidet plan.custodian.determinism;
  assert_equal Checked.Semidet plan.fc05_cancel.determinism;
  assert_signature plan.tx_signatory (Checked.Named "payment_key_hash") Checked.Out;
  assert_signature plan.custodian (Checked.Named "payment_key_hash") Checked.In;
  assert_signature plan.fc05_cancel (Checked.Named "payment_key_hash") Checked.Out;
  List.iter
    (fun (declaration : Cabol_cardalog.Checked.declaration) ->
      assert_equal Checked.Set declaration.multiplicity)
    [ plan.tx_signatory; plan.custodian; plan.fc05_cancel ];
  assert_equal [ "custodian"; "tx_signatory" ]
    (List.map (fun (goal : Cabol_cardalog.Checked.goal) -> goal.atom.predicate)
       plan.source_goals);
  assert_equal [ (1, "tx_signatory"); (0, "custodian") ]
    (List.map
       (fun (goal : P.scheduled_goal) -> goal.source_index, goal.goal.atom.predicate)
       plan.rule_plan.goals);
  (match plan.rule_plan.goals with
   | [ signer; custodian ] ->
       assert_equal [] signer.binding_before;
       assert_equal [ "Pkh" ] signer.binding_after;
       assert_equal [ "Pkh" ] custodian.binding_before;
       assert_equal [ "Pkh" ] custodian.binding_after
   | _ -> assert_failure "expected exactly two scheduled goals");
  List.iter
    (fun (name, bound, source_count, admitted) ->
      let item = predicate plan name in
      assert_equal ~printer:Z.to_string bound item.finite_bound;
      assert_equal ~printer:Z.to_string source_count item.source_occurrence_count;
  assert_equal ~printer:Z.to_string admitted item.admitted_count)
    [ ("tx_signatory", Z.of_int 8, Z.zero, Z.zero);
      ("custodian", Z.one, Z.one, Z.one);
      ("fc05_cancel", Z.one, Z.zero, Z.zero) ];
  assert_equal Plan.custodian_key plan.custodian_authority;
  (match
     List.find_opt
       (fun (relation : R.relation) -> relation.declaration.name = "custodian")
       plan.reference.relations
   with
   | Some { rows = [ row ]; _ } ->
       assert_equal
         [ FC.Named { type_name = "payment_key_hash"; atom = Plan.custodian_key } ] row.values;
       (match row.proof with
        | R.Source_fact { predicate; row_id; span } ->
            assert_equal "custodian" predicate;
            assert_bool "source fact row id is non-empty" (String.length row_id > 0);
            assert_equal plan.spans.fact span
        | _ -> assert_failure "custodian row is not Source_fact")
   | _ -> assert_failure "expected one custodian reference row");
  (match plan.analysis.signatories.rows with
   | [ other; cust ] ->
       assert_equal (Z.of_int 1) cust.origin.fixture_index;
       assert_equal
         (FC.Named { type_name = "payment_key_hash"; atom = Plan.custodian_key })
         cust.value;
       assert_equal (Z.zero) other.origin.fixture_index
   | _ -> assert_failure "expected ordered other,cust signer fixture");
  (match plan.custodian_fact.arguments with
   | [ term ] ->
       assert_equal (Cabol_cardalog.Checked.Named "payment_key_hash") term.typ;
       assert_equal (S.String_literal Plan.custodian_hex) term.source
   | _ -> assert_failure "custodian fact is not exact");
  (match plan.final_row.proof with
   | R.Rule_application { predicate; rule_span; goals } ->
       assert_equal "fc05_cancel" predicate;
       assert_equal plan.spans.rule rule_span;
       (match goals with
        | [ signer; fact ] ->
            assert_equal 0 signer.scheduled_index;
            assert_equal 1 signer.source_index;
            assert_equal "tx_signatory" signer.predicate;
            (match signer.proof with
             | R.External_signatory { fixture_index; _ } ->
                 assert_equal (Z.of_int 1) fixture_index
             | _ -> assert_failure "signer proof is not external");
            assert_equal 1 fact.scheduled_index;
            assert_equal 0 fact.source_index;
            assert_equal "custodian" fact.predicate;
            (match fact.proof with
             | R.Source_fact { predicate; span; _ } ->
                 assert_equal "custodian" predicate;
                 assert_equal plan.spans.fact span
             | _ -> assert_failure "fact proof is not Source_fact")
        | _ -> assert_failure "final proof does not retain both goal witnesses")
   | _ -> assert_failure "final row is not a rule application");
  assert_equal [ plan.final_row ]
    (List.concat_map
       (fun (relation : R.relation) ->
         if relation.declaration.name = "fc05_cancel" then relation.rows else [])
       plan.reference.relations);
  assert_bool "all observed calls pass"
    (List.for_all (fun (check : R.call_check) -> check.passed)
       plan.reference.call_checks)

let test_candidate_forgery_matrix _ =
  let plan = get_plan () in
  reject "source" { plan with source = plan.source ^ "\n" };
  reject "filename" { plan with filename = "attacker.clog" };
  reject "span"
    { plan with
      spans = { plan.spans with rule = { plan.spans.rule with start_pos =
        { plan.spans.rule.start_pos with line = 900 } } } };
  reject "bound"
    { plan with bounds = { plan.bounds with custodian = Z.of_int 2 } };
  reject "planner rule"
    { plan with
      analysis = { plan.analysis with planner =
        { plan.analysis.planner with rules = [] } } };
  reject "scheduled source index"
    { plan with signer_goal = { plan.signer_goal with source_index = 0 } };
  reject "binding transition"
    { plan with signer_goal = { plan.signer_goal with binding_after = [] } };
  reject "declaration"
    { plan with custodian = { plan.custodian with name = "other" } };
  let forged_fact =
    match plan.custodian_fact.arguments with
    | [ term ] ->
        { plan.custodian_fact with
          arguments = [ { term with source = S.Atom "other" } ] }
    | _ -> assert_failure "canonical fact is not unary"
  in
  reject "fact atom"
    { plan with custodian_fact = forged_fact };
  reject "signer external origin"
    { plan with
      analysis = { plan.analysis with signatories =
        { plan.analysis.signatories with rows =
          List.map (fun (row : CR.external_row) -> { row with origin =
            { row.origin with fixture_index = Z.zero } })
            plan.analysis.signatories.rows } } };
  reject "final row"
    { plan with final_row = { plan.final_row with values = [] } };
  reject "final proof"
    { plan with final_proof = R.Source_fact
        { predicate = "custodian"; row_id = "forged"; span = plan.spans.fact } };
  let forged_reference =
    { plan.reference with
      relations =
        List.map
          (fun (relation : R.relation) ->
            if relation.declaration.name <> "custodian" then relation
            else
              match relation.rows with
              | [ row ] ->
                  { relation with
                    rows =
                      [ { row with
                          proof = R.Source_fact
                            { predicate = "custodian";
                              row_id = "forged-source-row";
                              span = plan.spans.fact } } ] }
              | _ -> relation)
          plan.reference.relations }
  in
  let forged_source_proof = { plan with reference = forged_reference } in
  assert_equal plan.final_proof forged_source_proof.final_proof;
  reject_at "source row provenance" plan.spans.rule forged_source_proof;
  reject "extracted custodian" { plan with custodian_authority = "other" }

let context signatories =
  F.to_script_context_data ~signatories
    (F.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = 0; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = "cust" })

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

let test_same_live_artifact _ =
  let compiled = get_compiled () in
  let artifacts = Cps.artifacts compiled in
  let authorized_first_malformed_later =
    append_malformed_trailing_signer ~authorized:Plan.custodian_key (context [ Plan.custodian_key ])
  in
  List.iter
    (fun (signatories, expected) ->
      assert_equal expected
        (E.is_unit_success (Cps.evaluate compiled (context signatories))))
    [ ([ "other"; Plan.custodian_key ], true); ([ "other" ], false); ([], false);
      ([ "other"; "another"; Plan.custodian_key ], true) ];
  assert_equal true
    (E.is_unit_success (Cps.evaluate compiled authorized_first_malformed_later));
  let again = get_compiled () in
  let repeated = Cps.artifacts again in
  assert_equal artifacts.uplc_text repeated.uplc_text;
  assert_equal artifacts.compact_uplc repeated.compact_uplc;
  assert_equal artifacts.source_map repeated.source_map;
  assert_equal artifacts.build_fingerprint repeated.build_fingerprint;
  assert_equal (Cps.program_text compiled) (Cps.program_text again);
  assert_equal (Cps.source_map_locs compiled) (Cps.source_map_locs again)

let contains haystack needle =
  try ignore (Str.search_forward (Str.regexp_string needle) haystack 0); true
  with Not_found -> false

let expected_loc (span : S.span) : Cabol_common.Ast.loc =
  { filename = span.start_pos.filename; line_start = span.start_pos.line;
    line_end = span.end_pos.line; col_start = max 0 (span.start_pos.column - 1);
    col_end = max 0 (span.end_pos.column - 1) }

let test_anti_theater_map_and_sizes _ =
  let compiled = get_compiled () in
  let plan = Cps.plan compiled in
  let artifacts = Cps.artifacts compiled in
  let lower = String.lowercase_ascii artifacts.uplc_text in
  (* PV11: residual conditionals compile to UPLC 1.1.0 case ("(case", not
     bare "case", which also occurs in choose_data_case binders). *)
  List.iter (fun needle -> assert_bool ("missing " ^ needle) (contains lower needle))
    [ "unconstrdata"; "headlist"; "taillist"; "nulllist"; "unlistdata";
      "unbdata"; "equalsbytestring"; "(case" ];
  assert_bool "other fixture is not embedded" (not (contains lower "#6f74686572"));
  assert_bool "another fixture is not embedded" (not (contains lower "#616e6f74686572"));
  assert_bool "cust credential is embedded" (contains lower "#63757374");
  let metadata = Cps.metadata compiled in
  assert_equal "CardaLog-C4j-FC05-cancel-live" metadata.program_name;
  assert_equal [ "ctx" ] metadata.program_params;
  assert_equal [ (plan.filename, Some plan.source) ] metadata.source_files;
  assert_equal "cardalog" metadata.language_id;
  assert_equal "0.0.0" metadata.language_version;
  assert_equal (Some Cabol_kernel.Script_context.Spending) metadata.purpose;
  assert_bool "No_fields metadata" metadata.no_fields;
  assert_bool "source map is non-empty" (artifacts.source_map <> "");
  assert_bool "source map has mappings"
    (not (contains artifacts.source_map "\"mappings\": \"\""));
  assert_bool "source map names source" (contains artifacts.source_map plan.filename);
  let locs =
    match Cps.source_map_locs compiled with
    | Some locs -> locs
    | None -> assert_failure "source map locations were not retained"
  in
  assert_equal "fc05_cancel_live.uplc" locs.output_file;
  List.iter
    (fun (name, span) ->
      assert_equal (Some (expected_loc span)) (List.assoc_opt name locs.loc_map))
    [ ("c4j_finish", plan.spans.head); ("c4j_cancel_signer", plan.spans.signer_goal) ];
  let metrics = Cps.metrics compiled in
  Printf.printf "C4j sizes: pretty=%d compact=%d source-map=%d\n%!"
    metrics.pretty_bytes metrics.compact_bytes metrics.source_map_bytes;
  assert_bool "pretty ceiling" (metrics.pretty_bytes <= 60000);
  assert_bool "compact ceiling" (metrics.compact_bytes <= 30000);
  assert_bool "source-map ceiling" (metrics.source_map_bytes <= 60000)

let test_pluc_cost_when_available _ =
  if not (Cabol_cardalog.Relcore.pluc_on_path ()) then
    Printf.printf "C4j pluc cost: skipped (pluc absent)\n%!"
  else
    let compiled = get_compiled () in
    let serialized =
      Format.asprintf "(con data %a)" Cabol_uplc.Uplc_pp.pp_data
        (context [ "other"; Plan.custodian_key ])
    in
    let serialized =
      List.fold_left
        (fun text (lower, upper) ->
          Str.global_replace (Str.regexp_string lower) upper text)
        serialized
        [ ("(constr", "(Constr"); ("(list", "(List"); ("(map", "(Map");
          ("(i", "(I"); ("(b", "(B") ]
    in
    match Cps.pluc_cost ~apply:serialized compiled with
    | Error message -> assert_failure ("pluc cost failed: " ^ message)
    | Ok { Cabol_cardalog.Relcore.cpu = Some cpu; mem = Some mem } ->
        Printf.printf "C4j pluc cost: cpu=%d mem=%d\n%!" cpu mem;
        assert_bool "cpu positive" (cpu > 0);
        assert_bool "memory positive" (mem > 0)
    | Ok cost ->
        assert_failure
          ("missing pluc axes: " ^ Cabol_cardalog.Relcore.string_of_pluc_cost cost)

let suite =
  "fc05_cancel_live" >::: [
    "language authority" >:: test_language_authority;
    "candidate forgery matrix" >:: test_candidate_forgery_matrix;
    "same live artifact" >:: test_same_live_artifact;
    "anti-theater map sizes" >:: test_anti_theater_map_and_sizes;
    "pluc cost" >:: test_pluc_cost_when_available ]

let () = run_test_tt_main suite
