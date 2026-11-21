open OUnit2
open Cabol_backend
open Cabol_karda

module S = Karda.Syntax
module I = Array_ir
module F3 = Fc03_residual
module Types = Cabol_kernel.Types

let fc01_source =
  "  out_creds : credential' (tx`outputs`address)\n\
   beneficiary_matches: out_creds = datum`beneficiary\n\
   matching_values : tx`outputs`value where (beneficiary_matches)\n\
   value_sum: +/ matching_values\n\
   sum_lovelace : lovelace' value_sum\n\
   amount_reached: sum_lovelace >= datum`amount\n\
   deadline_reached : tx`validity`from >= datum`deadline\n\
   claim_predicate: amount_reached & deadline_reached\n\
   require[\"renamed claim message\"] claim_predicate"

let fc03_source =
  "  voters : [\"alice\"; \"bob\"; \"carol\"]\n\
   approved : voters in (tx`signatories)\n\
   vote_bits: int' (approved)\n\
   total_votes : +/ vote_bits\n\
   minimum_votes: total_votes >= (2)\n\
   require[\"renamed signer message\"] minimum_votes"

let fc05_source =
  "  out_creds: credential' (tx`outputs`address)\n\
   beneficiary_matches: out_creds = datum`beneficiary\n\
   matching_values: tx`outputs`value where beneficiary_matches\n\
   value_sum: +/ matching_values\n\
   sum_lovelace: lovelace' value_sum\n\
   beneficiary_signed: datum`beneficiary in tx`signatories\n\
   custodian_signed: datum`custodian in (tx`signatories)\n\
   amount_reached: sum_lovelace >= datum`amount\n\
   deadline_reached: tx`validity`from >= datum`deadline\n\
   claim_predicate: beneficiary_signed & deadline_reached & amount_reached\n\
   claim_action_check: redeemer`action = \"CLAIM\"\n\
   cancel_action_check: redeemer`action = \"CANCEL\"\n\
   claim_branch: claim_action_check & claim_predicate\n\
   cancel_branch: cancel_action_check & custodian_signed\n\
   authorization: claim_branch | cancel_branch\n\
   require[\"renamed vault message\"] authorization"

let fc01_reordered_source =
  "claim_predicate: amount_reached & deadline_reached\n\
   amount_reached: sum_lovelace >= datum`amount\n\
   out_creds: credential' (tx`outputs`address)\n\
   deadline_reached : tx`validity`from >= datum`deadline\n\
   beneficiary_matches: out_creds = datum`beneficiary\n\
   sum_lovelace : lovelace' value_sum\n\
   matching_values : tx`outputs`value where (beneficiary_matches)\n\
   value_sum: +/ matching_values\n\
   require[\"renamed claim message\"] claim_predicate"

let fc03_reordered_source =
  "minimum_votes: total_votes >= (2)\n\
   total_votes : +/ vote_bits\n\
   voters : [\"alice\"; \"bob\"; \"carol\"]\n\
   approved : voters in (tx`signatories)\n\
   vote_bits: int' (approved)\n\
   require[\"renamed signer message\"] minimum_votes"

let fc05_reordered_source =
  "authorization: claim_selected | cancel_selected\n\
   claim_action_check: redeemer`action = \"CLAIM\"\n\
   claim_predicate: beneficiary_signed & deadline_reached & amount_reached\n\
   amount_reached: sum_lovelace >= datum`amount\n\
   deadline_reached: tx`validity`from >= datum`deadline\n\
   beneficiary_signed: datum`beneficiary in tx`signatories\n\
   cancel_action_check: redeemer`action = \"CANCEL\"\n\
   custodian_signed: datum`custodian in (tx`signatories)\n\
   sum_lovelace: lovelace' value_sum\n\
   value_sum: +/ matching_values\n\
   matching_values: tx`outputs`value where beneficiary_matches\n\
   beneficiary_matches: out_creds = datum`beneficiary\n\
   out_creds: credential' (tx`outputs`address)\n\
   claim_selected: claim_action_check & claim_predicate\n\
   cancel_selected: cancel_action_check & custodian_signed\n\
   require[\"renamed vault message\"] authorization"

let fc01_specialization =
  { Fc01_live.beneficiary = Types.Pub_key_hash.of_string "fc01-target";
    minimum = Z.of_int 5;
    deadline = Z.of_int 10 }

let fc05_specialization =
  { Fc05_live.beneficiary = Types.Pub_key_hash.of_string "fc05-target";
    custodian = Types.Pub_key_hash.of_string "fc05-custodian";
    minimum = Z.of_int 5;
    deadline = Z.of_int 10 }

let compile_result source route =
  try
    match route with
    | `Fc01 ->
        Ok
          (Surface.compile_auto ~path:"test/karda/k1b-fc01.karda"
             ~fc01_specialization source)
    | `Fc03 ->
        Ok
          (Surface.compile_auto ~path:"test/karda/k1b-fc03.karda" source)
    | `Fc05 ->
        Ok
          (Surface.compile_auto ~path:"test/karda/k1b-fc05.karda"
             ~fc05_specialization source)
  with Invalid_argument message -> Error message

let contains_sub ~sub value =
  let length = String.length sub in
  let limit = String.length value - length in
  let rec loop index =
    index <= limit && (String.sub value index length = sub || loop (index + 1))
  in
  length = 0 || loop 0

(* FAM-1: the canonical array route is retired — every source through
   Surface.compile_auto now refuses with KARD-SURFACE-RETIRED instead of
   producing an artifact. *)
let retired_path = function
  | `Fc01 -> "test/karda/k1b-fc01.karda"
  | `Fc03 -> "test/karda/k1b-fc03.karda"
  | `Fc05 -> "test/karda/k1b-fc05.karda"

let assert_retired source route =
  let path = retired_path route in
  match compile_result source route with
  | Ok _ -> assert_failure (path ^ ": retired route must not compile")
  | Error message ->
      assert_bool (path ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
        (contains_sub ~sub:"KARD-SURFACE-RETIRED" message);
      assert_bool
        (path ^ ": expected canonical-array retirement, got: " ^ message)
        (contains_sub ~sub:"retired canonical array route" message)

let test_parse_serialize_parse source =
  match S.parse source with
  | Error error -> assert_failure (S.string_of_parse_error error)
  | Ok program ->
      let serialized = S.serialize program in
      (match S.parse serialized with
       | Error error -> assert_failure (S.string_of_parse_error error)
       | Ok reparsed -> assert_equal serialized (S.serialize reparsed))

(* FAM-1: the same sources now refuse through the retired canonical array
   route; the parse/serialize round-trip above still pins the surface
   selection. *)
let artifact source route =
  match compile_result source route with
  | Error message -> assert_failure message
  | Ok outcome ->
      (* Datum-bound live FC01/FC05: specialization is probe-only. Error
         diagnostics must be absent, and no KARD-W baking warning may remain. *)
      assert_bool "specialized surface has no Error diagnostics"
        (not (List.exists (fun d -> d.Diagnostic.severity = Diagnostic.Error)
                outcome.diagnostics));
      (match route with
       | `Fc01 | `Fc05 ->
           assert_bool "datum-bound live route carries no KARD-W baking warning"
             (not
                (List.exists
                   (fun d ->
                      String.length d.Diagnostic.code >= 8
                      && String.sub d.Diagnostic.code 0 8 = "KARD-W24")
                   outcome.diagnostics))
       | `Fc03 ->
           assert_equal ~msg:"FC03 route has no diagnostics" []
             outcome.diagnostics);
      (match outcome.artifacts with
       | Some artifact -> artifact
       | None -> assert_failure "specialized surface emitted no artifact")

let test_round_trip_and_surface_selection _ =
  if !Surface.retirement_enabled then (

    List.iter
      (fun (source, route) ->
        test_parse_serialize_parse source;
        assert_retired source route)
      [ (fc01_source, `Fc01); (fc03_source, `Fc03); (fc05_source, `Fc05) ]
  ) else (

    List.iter
      (fun (source, route) ->
        test_parse_serialize_parse source;
        let artifact = artifact source route in
        assert_equal (Some Backend_artifacts.Residual) artifact.residual_mode;
        assert_bool "selected source map is nonempty"
          (match artifact.source_map_v3 with Some value -> value <> "" | None -> false))
      [ (fc01_source, `Fc01); (fc03_source, `Fc03); (fc05_source, `Fc05) ]
  )


let test_reordered_semantic_positives _ =
  if !Surface.retirement_enabled then (

    List.iter
      (fun (source, route) -> assert_retired source route)
      [ (fc01_reordered_source, `Fc01);
        (fc03_reordered_source, `Fc03);
        (fc05_reordered_source, `Fc05) ];
    let expected_span =
      match S.parse fc03_reordered_source with
      | Error error -> assert_failure (S.string_of_parse_error error)
      | Ok [] -> assert_failure "reordered FC03 unexpectedly parsed as empty"
      | Ok ((first : S.statement S.located) :: rest) ->
          List.fold_left
            (fun _ (statement : S.statement S.located) ->
              { S.start_pos = first.S.span.start_pos;
                end_pos = statement.S.span.end_pos })
            first.S.span rest
    in
    let plan =
      match
        Fc03_live.lower_source ~path:"test/karda/k1b-fc03-reordered.karda"
          ~guard_id:"karda-public-fc03" ~maximum:(Z.of_int 8)
          fc03_reordered_source
      with
      | Ok plan -> plan
      | Error error -> assert_failure (Fc03_live.string_of_error error)
    in
    let extracted =
      match
        F3.extract ~guard_id:"karda-public-fc03"
          ~guard_source:"tx.signatories length" ~maximum:(Z.of_int 8)
          (Fc03_live.array_plan plan)
      with
      | Ok extracted -> extracted
      | Error error -> assert_failure (Karda.Typed.string_of_error error)
    in
    assert_equal expected_span (F3.source_span extracted)
  ) else (

    List.iter
      (fun (source, route) ->
        let artifact = artifact source route in
        assert_equal (Some Backend_artifacts.Residual) artifact.residual_mode)
      [ (fc01_reordered_source, `Fc01);
        (fc03_reordered_source, `Fc03);
        (fc05_reordered_source, `Fc05) ];
    let expected_span =
      match S.parse fc03_reordered_source with
      | Error error -> assert_failure (S.string_of_parse_error error)
      | Ok [] -> assert_failure "reordered FC03 unexpectedly parsed as empty"
      | Ok ((first : S.statement S.located) :: rest) ->
          List.fold_left
            (fun _ (statement : S.statement S.located) ->
              { S.start_pos = first.S.span.start_pos;
                end_pos = statement.S.span.end_pos })
            first.S.span rest
    in
    let plan =
      match
        Fc03_live.lower_source ~path:"test/karda/k1b-fc03-reordered.karda"
          ~guard_id:"karda-public-fc03" ~maximum:(Z.of_int 8)
          fc03_reordered_source
      with
      | Ok plan -> plan
      | Error error -> assert_failure (Fc03_live.string_of_error error)
    in
    let extracted =
      match
        F3.extract ~guard_id:"karda-public-fc03"
          ~guard_source:"tx.signatories length" ~maximum:(Z.of_int 8)
          (Fc03_live.array_plan plan)
      with
      | Ok extracted -> extracted
      | Error error -> assert_failure (Karda.Typed.string_of_error error)
    in
    assert_equal expected_span (F3.source_span extracted)
  )


let test_empty_fc03_message_keeps_routing _ =
  let program =
    match S.parse fc03_source with
    | Error error -> assert_failure (S.string_of_parse_error error)
    | Ok program ->
        List.map
          (fun statement ->
            match statement.S.node with
            | S.Require require ->
                { statement with
                  node =
                    S.Require
                      { require with
                        message = { require.S.message with node = "" } } }
            | S.Purpose _ | S.Params _ | S.Binding _
            | S.Require_always_accept _ -> statement)
          program
  in
  assert_equal `Fc03 (Surface.canonical_route program)

let operation_names plan =
  List.map
    (fun operation ->
      match I.node operation with
      | I.Let (name, _) -> name
      | I.Require _ -> "require"
      | _ -> assert_failure "unexpected flagship operation")
    (I.operations plan)

let assert_original_source_and_canonical_plan source names actual_source plan =
  assert_equal source actual_source;
  assert_equal names (operation_names plan)

let assert_original_input source path (input : Backend_input.t) =
  match input.source_files with
  | [ { path = actual_path; content = Some actual_source } ] ->
      assert_equal path actual_path;
      assert_equal source actual_source
  | _ -> assert_failure "live input lost the caller source file"

let assert_original_map path (input : Backend_input.t) =
  match input.Backend_input.source_map_locs with
  | Some locations ->
      assert_bool "live source-map locations retain caller path"
        (List.exists
           (fun (_, location) -> String.equal location.Cabol_common.Ast.filename path)
           locations.loc_map)
  | None -> assert_failure "live input lost source-map locations"

let checked_binding_names checked =
  List.filter_map
    (function
     | Karda.Typed.Checked_binding binding ->
         Some binding.source_binding.node.name.node
     | Karda.Typed.Checked_require _
     | Karda.Typed.Checked_require_always_accept _
     | Karda.Typed.Checked_params _ -> None)
    checked

let checked_binding_values checked =
  List.filter_map
    (function
     | Karda.Typed.Checked_binding binding -> Some binding.source_binding.node.value
     | Karda.Typed.Checked_require _
     | Karda.Typed.Checked_require_always_accept _
     | Karda.Typed.Checked_params _ -> None)
    checked

let parsed_binding_values source =
  match S.parse source with
  | Error error -> assert_failure (S.string_of_parse_error error)
  | Ok program ->
      List.filter_map
        (fun statement ->
          match statement.S.node with
          | S.Binding binding -> Some binding.S.value
          | S.Purpose _ | S.Params _ | S.Require _
          | S.Require_always_accept _ -> None)
        program

let test_direct_live_provenance _ =
  if !Surface.retirement_enabled then (

    let fc01_plan =
      match
        Fc01_live.lower_source ~path:"test/karda/k1b-fc01.karda"
          ~guard_id:"karda-public-fc01" ~maximum:(Z.of_int 8)
          ~specialization:fc01_specialization fc01_source
      with
      | Ok plan -> plan
      | Error error -> assert_failure (Fc01_live.string_of_error error)
    in
    assert_original_source_and_canonical_plan fc01_source
      [ "credentials"; "matches"; "selected"; "paid"; "paid_lovelace";
        "paid_enough"; "unlocked"; "claim_ok"; "require" ]
      (Fc01_live.source fc01_plan)
      (Fc01_live.array_plan fc01_plan);
    assert_equal
      [ "out_creds"; "beneficiary_matches"; "matching_values"; "value_sum";
        "sum_lovelace"; "amount_reached"; "deadline_reached";
        "claim_predicate" ]
      (checked_binding_names (Fc01_live.checked_program fc01_plan));
    assert_equal (parsed_binding_values fc01_source)
      (checked_binding_values (Fc01_live.checked_program fc01_plan));
    (match Fc01_live.compile fc01_plan with
     | Error error -> assert_failure (Fc01_live.string_of_error error)
     | Ok compiled ->
         assert_equal "karda-fc01-live"
           (Fc01_live.cps_program compiled).name;
         assert_original_input fc01_source "test/karda/k1b-fc01.karda"
           (Fc01_live.input compiled);
         assert_original_map "test/karda/k1b-fc01.karda"
           (Fc01_live.input compiled);
         assert_equal (Some Backend_artifacts.Residual)
           (Fc01_live.artifact compiled).residual_mode);
    let fc03_plan =
      match
        Fc03_live.lower_source ~path:"test/karda/k1b-fc03.karda"
          ~guard_id:"karda-public-fc03" ~maximum:(Z.of_int 8) fc03_source
      with
      | Ok plan -> plan
      | Error error -> assert_failure (Fc03_live.string_of_error error)
    in
    assert_original_source_and_canonical_plan fc03_source
      [ "authorized"; "signed"; "votes"; "count"; "enough"; "require" ]
      (Fc03_live.source fc03_plan)
      (Fc03_live.array_plan fc03_plan);
    assert_equal
      [ "voters"; "approved"; "vote_bits"; "total_votes"; "minimum_votes" ]
      (checked_binding_names (Fc03_live.checked_program fc03_plan));
    assert_equal (parsed_binding_values fc03_source)
      (checked_binding_values (Fc03_live.checked_program fc03_plan));
    (match Fc03_live.compile fc03_plan with
     | Error error -> assert_failure (Fc03_live.string_of_error error)
     | Ok compiled ->
         assert_equal "karda-fc03-live"
           (Fc03_live.cps_program compiled).name;
         assert_original_input fc03_source "test/karda/k1b-fc03.karda"
           (Fc03_live.input compiled);
         assert_original_map "test/karda/k1b-fc03.karda"
           (Fc03_live.input compiled);
         assert_equal (Some Backend_artifacts.Residual)
           (Fc03_live.artifact compiled).residual_mode);
    let fc05_plan =
      match
        Fc05_live.lower_source ~path:"test/karda/k1b-fc05.karda"
          ~output_guard_id:"karda-public-fc05-outputs"
          ~signer_guard_id:"karda-public-fc05-signers" ~output_maximum:(Z.of_int 8)
          ~signer_maximum:(Z.of_int 8) ~specialization:fc05_specialization fc05_source
      with
      | Ok plan -> plan
      | Error error -> assert_failure (Fc05_live.string_of_error error)
    in
    assert_original_source_and_canonical_plan fc05_source
      [ "credentials"; "matches"; "selected"; "paid"; "paid_lovelace";
        "beneficiary_signed"; "custodian_signed"; "paid_enough"; "unlocked";
        "claim_ok"; "claim_action"; "cancel_action"; "claim_selected";
        "cancel_selected"; "authorized"; "require" ]
      (Fc05_live.source fc05_plan)
      (Fc05_live.array_plan fc05_plan);
    assert_equal
      [ "out_creds"; "beneficiary_matches"; "matching_values"; "value_sum";
        "sum_lovelace"; "beneficiary_signed"; "custodian_signed";
        "amount_reached"; "deadline_reached"; "claim_predicate";
        "claim_action_check"; "cancel_action_check"; "claim_branch";
        "cancel_branch"; "authorization" ]
      (checked_binding_names (Fc05_live.checked_program fc05_plan));
    assert_equal (parsed_binding_values fc05_source)
      (checked_binding_values (Fc05_live.checked_program fc05_plan));
    (match Fc05_live.compile fc05_plan with
     | Error error -> assert_failure (Fc05_live.string_of_error error)
     | Ok compiled ->
         assert_equal "karda-fc05-live"
           (Fc05_live.cps_program compiled).name;
         assert_original_input fc05_source "test/karda/k1b-fc05.karda"
           (Fc05_live.input compiled);
         assert_original_map "test/karda/k1b-fc05.karda"
           (Fc05_live.input compiled);
         assert_equal (Some Backend_artifacts.Residual)
           (Fc05_live.artifact compiled).residual_mode)

  (* FAM-1: the live residuals are retired — the same sources now refuse
     with KARD-SURFACE-RETIRED instead of evaluating accept/reject. *)
  ) else (

    let fc01_plan =
      match
        Fc01_live.lower_source ~path:"test/karda/k1b-fc01.karda"
          ~guard_id:"karda-public-fc01" ~maximum:(Z.of_int 8)
          ~specialization:fc01_specialization fc01_source
      with
      | Ok plan -> plan
      | Error error -> assert_failure (Fc01_live.string_of_error error)
    in
    assert_original_source_and_canonical_plan fc01_source
      [ "credentials"; "matches"; "selected"; "paid"; "paid_lovelace";
        "paid_enough"; "unlocked"; "claim_ok"; "require" ]
      (Fc01_live.source fc01_plan)
      (Fc01_live.array_plan fc01_plan);
    assert_equal
      [ "out_creds"; "beneficiary_matches"; "matching_values"; "value_sum";
        "sum_lovelace"; "amount_reached"; "deadline_reached";
        "claim_predicate" ]
      (checked_binding_names (Fc01_live.checked_program fc01_plan));
    assert_equal (parsed_binding_values fc01_source)
      (checked_binding_values (Fc01_live.checked_program fc01_plan));
    (match Fc01_live.compile fc01_plan with
     | Error error -> assert_failure (Fc01_live.string_of_error error)
     | Ok compiled ->
         assert_equal "karda-fc01-live"
           (Fc01_live.cps_program compiled).name;
         assert_original_input fc01_source "test/karda/k1b-fc01.karda"
           (Fc01_live.input compiled);
         assert_original_map "test/karda/k1b-fc01.karda"
           (Fc01_live.input compiled);
         assert_equal (Some Backend_artifacts.Residual)
           (Fc01_live.artifact compiled).residual_mode);
    let fc03_plan =
      match
        Fc03_live.lower_source ~path:"test/karda/k1b-fc03.karda"
          ~guard_id:"karda-public-fc03" ~maximum:(Z.of_int 8) fc03_source
      with
      | Ok plan -> plan
      | Error error -> assert_failure (Fc03_live.string_of_error error)
    in
    assert_original_source_and_canonical_plan fc03_source
      [ "authorized"; "signed"; "votes"; "count"; "enough"; "require" ]
      (Fc03_live.source fc03_plan)
      (Fc03_live.array_plan fc03_plan);
    assert_equal
      [ "voters"; "approved"; "vote_bits"; "total_votes"; "minimum_votes" ]
      (checked_binding_names (Fc03_live.checked_program fc03_plan));
    assert_equal (parsed_binding_values fc03_source)
      (checked_binding_values (Fc03_live.checked_program fc03_plan));
    (match Fc03_live.compile fc03_plan with
     | Error error -> assert_failure (Fc03_live.string_of_error error)
     | Ok compiled ->
         assert_equal "karda-fc03-live"
           (Fc03_live.cps_program compiled).name;
         assert_original_input fc03_source "test/karda/k1b-fc03.karda"
           (Fc03_live.input compiled);
         assert_original_map "test/karda/k1b-fc03.karda"
           (Fc03_live.input compiled);
         assert_equal (Some Backend_artifacts.Residual)
           (Fc03_live.artifact compiled).residual_mode);
    let fc05_plan =
      match
        Fc05_live.lower_source ~path:"test/karda/k1b-fc05.karda"
          ~output_guard_id:"karda-public-fc05-outputs"
          ~signer_guard_id:"karda-public-fc05-signers" ~output_maximum:(Z.of_int 8)
          ~signer_maximum:(Z.of_int 8) ~specialization:fc05_specialization fc05_source
      with
      | Ok plan -> plan
      | Error error -> assert_failure (Fc05_live.string_of_error error)
    in
    assert_original_source_and_canonical_plan fc05_source
      [ "credentials"; "matches"; "selected"; "paid"; "paid_lovelace";
        "beneficiary_signed"; "custodian_signed"; "paid_enough"; "unlocked";
        "claim_ok"; "claim_action"; "cancel_action"; "claim_selected";
        "cancel_selected"; "authorized"; "require" ]
      (Fc05_live.source fc05_plan)
      (Fc05_live.array_plan fc05_plan);
    assert_equal
      [ "out_creds"; "beneficiary_matches"; "matching_values"; "value_sum";
        "sum_lovelace"; "beneficiary_signed"; "custodian_signed";
        "amount_reached"; "deadline_reached"; "claim_predicate";
        "claim_action_check"; "cancel_action_check"; "claim_branch";
        "cancel_branch"; "authorization" ]
      (checked_binding_names (Fc05_live.checked_program fc05_plan));
    assert_equal (parsed_binding_values fc05_source)
      (checked_binding_values (Fc05_live.checked_program fc05_plan));
    (match Fc05_live.compile fc05_plan with
     | Error error -> assert_failure (Fc05_live.string_of_error error)
     | Ok compiled ->
         assert_equal "karda-fc05-live"
           (Fc05_live.cps_program compiled).name;
         assert_original_input fc05_source "test/karda/k1b-fc05.karda"
           (Fc05_live.input compiled);
         assert_original_map "test/karda/k1b-fc05.karda"
           (Fc05_live.input compiled);
         assert_equal (Some Backend_artifacts.Residual)
           (Fc05_live.artifact compiled).residual_mode)

  (* ScriptInfo Spending with a Just datum: the live residuals read the
     deadline (and FC05 the signer keys) from the datum, so every evaluation
     context carries the specialization's datum. FC01's teaching datum is
     [Constr 0 [B beneficiary; I amount; I deadline]]; FC05's is
     [Constr 0 [B beneficiary; B custodian; I amount; I deadline]]. *)
  )

module Eval = Cabol_backend.Eval_reference

module U = Cabol_uplc.Uplc_ast

let spending_with_datum datum =
  U.Constr
    (Z.one,
     [ U.Constr (Z.zero, [ U.B (Bytes.of_string "s02-fixture"); U.I Z.zero ]);
       U.Constr (Z.zero, [ datum ]) ])

let fc01_datum () =
  U.Constr
    (Z.zero,
     [ U.B (Bytes.of_string "fc01-target"); U.I (Z.of_int 5);
       U.I (Z.of_int 10) ])

let fc05_datum () =
  U.Constr
    (Z.zero,
     [ U.B (Bytes.of_string "fc05-target");
       U.B (Bytes.of_string "fc05-custodian"); U.I (Z.of_int 5);
       U.I (Z.of_int 10) ])

let fc01_context outputs validity_lower =
  let empty = U.DataList [] in
  let output_data =
    U.DataList
      (List.map
         (fun (address, lovelace) ->
           Cabol_kernel.Sc_fixture.data_teaching_txout ~address ~lovelace ())
         outputs)
  in
  let valid =
    Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:validity_lower ()
  in
  let txinfo =
    U.Constr
      (Z.zero,
       [ empty; empty; output_data; U.I Z.zero; empty; empty; empty; valid;
         empty; empty; empty; empty; empty; empty; empty; empty ])
  in
  U.Constr (Z.zero, [ txinfo; U.I Z.zero; spending_with_datum (fc01_datum ()) ])

let fc05_context ~action_tag ~outputs ~signers ~validity_lower =
  let empty = U.DataList [] in
  let valid =
    Cabol_kernel.Sc_fixture.data_teaching_valid_range ~lower:validity_lower ()
  in
  let txinfo =
    U.Constr
      (Z.zero,
       [ empty; empty; U.DataList outputs; empty; empty; empty; empty; valid;
         U.DataList signers; empty; empty; empty; empty; empty; empty; empty ])
  in
  U.Constr (Z.zero, [ txinfo; action_tag; spending_with_datum (fc05_datum ()) ])

let test_reference_accept_reject_each_live_residual _ =
  if !Surface.retirement_enabled then (

    assert_retired fc01_source `Fc01;
    assert_retired fc03_source `Fc03;
    assert_retired fc05_source `Fc05
  ) else (

    let fc01 = artifact fc01_source `Fc01 in
    assert_bool "FC01 reference accept"
      (Eval.is_unit_success
         (Eval.evaluate_validator_with_data fc01
            (fc01_context [ ("fc01-target", 5) ] 10)));
    assert_bool "FC01 reference reject"
      (Eval.is_failure
         (Eval.evaluate_validator_with_data fc01
            (fc01_context [ ("fc01-target", 4) ] 10)));
    let fc03 = artifact fc03_source `Fc03 in
    let fixture = Cabol_kernel.Sc_fixture.c01_accept_fixture () in
    let fc03_context signers =
      Cabol_kernel.Sc_fixture.to_script_context_data ~signatories:signers fixture
    in
    assert_bool "FC03 reference accept"
      (Eval.is_unit_success
         (Eval.evaluate_validator_with_data fc03 (fc03_context [ "alice"; "bob" ])));
    assert_bool "FC03 reference reject"
      (Eval.is_failure
         (Eval.evaluate_validator_with_data fc03 (fc03_context [ "alice" ])));
    let fc05 = artifact fc05_source `Fc05 in
    let target = Types.Pub_key_hash.to_string fc05_specialization.beneficiary in
    let custodian = Types.Pub_key_hash.to_string fc05_specialization.custodian in
    let output = Cabol_kernel.Sc_fixture.data_teaching_txout ~address:target ~lovelace:5 () in
    let signer value = U.B (Bytes.of_string value) in
    assert_bool "FC05 reference accept"
      (Eval.is_unit_success
         (Eval.evaluate_validator_with_data fc05
            (fc05_context ~action_tag:(U.I Z.one) ~outputs:[ output ]
               ~signers:[ signer target ] ~validity_lower:10)));
    assert_bool "FC05 reference reject"
      (Eval.is_failure
         (Eval.evaluate_validator_with_data fc05
            (fc05_context ~action_tag:(U.I Z.one) ~outputs:[ output ]
               ~signers:[ signer custodian ] ~validity_lower:10)))
  )


let assert_fail_closed label source route =
  if !Surface.retirement_enabled then (

    (* G2 (class 5, DEBT-DEFECTS-4): legacy refusal strings name the source
       file ([path ^ ":" ^ ...]); strip this test's own path before checking
       the exact diagnostic code. *)
    let path =
      match route with
      | `Fc01 -> "test/karda/k1b-fc01.karda"
      | `Fc03 -> "test/karda/k1b-fc03.karda"
      | `Fc05 -> "test/karda/k1b-fc05.karda"
    in
    let strip_prefix message =
      let prefix = path ^ ":" in
      if
        String.length message >= String.length prefix
        && String.sub message 0 (String.length prefix) = prefix
      then
        String.sub message (String.length prefix)
          (String.length message - String.length prefix)
      else message
    in
    (* FAM-1: every source through Surface.compile_auto now refuses with
       KARD-SURFACE-RETIRED — the retirement is the fail-closed verdict. *)
    match compile_result source route with
    | Ok _ -> assert_failure (label ^ ": retired route must not compile")
    | Error message ->
        assert_bool
          (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains_sub ~sub:"KARD-SURFACE-RETIRED" (strip_prefix message));
        assert_bool
          (label ^ ": expected canonical-array retirement, got: " ^ message)
          (contains_sub ~sub:"retired canonical array route"
             (strip_prefix message))
  ) else (

    (* G2 (class 5, DEBT-DEFECTS-4): legacy refusal strings name the source
       file ([path ^ ":" ^ ...]); strip this test's own path before checking
       the exact diagnostic code. *)
    let path =
      match route with
      | `Fc01 -> "test/karda/k1b-fc01.karda"
      | `Fc03 -> "test/karda/k1b-fc03.karda"
      | `Fc05 -> "test/karda/k1b-fc05.karda"
    in
    let strip_prefix message =
      let prefix = path ^ ":" in
      if
        String.length message >= String.length prefix
        && String.sub message 0 (String.length prefix) = prefix
      then
        String.sub message (String.length prefix)
          (String.length message - String.length prefix)
      else message
    in
    match compile_result source route with
    | Ok outcome ->
        (match outcome.artifacts with
         | Some _ -> assert_failure (label ^ ": flagship artifact emitted")
         | None -> assert_bool (label ^ ": diagnostics missing") (outcome.diagnostics <> []))
    | Error message ->
        assert_bool (label ^ ": missing semantic diagnostic: " ^ message)
          (String.starts_with ~prefix:"KARD-E" (strip_prefix message))
  )


let test_semantic_negatives_fail_closed _ =
  if !Surface.retirement_enabled then (

    let fc01_wrong_projection =
      String.concat "\n"
        [ "out_creds: credential' tx`outputs`address";
          "beneficiary_matches: out_creds = datum`beneficiary";
          "matching_values: tx`outputs`address where beneficiary_matches";
          "value_sum: +/ matching_values"; "sum_lovelace: lovelace' value_sum";
          "amount_reached: sum_lovelace >= datum`amount";
          "deadline_reached: tx`validity`from >= datum`deadline";
          "claim_predicate: amount_reached & deadline_reached";
          "require[\"changed policy\"] claim_predicate" ]
    in
    let fc01_wrong_terminal =
      String.concat "\n"
        [ "out_creds: credential' tx`outputs`address";
          "beneficiary_matches: out_creds = datum`beneficiary";
          "matching_values: tx`outputs`value where beneficiary_matches";
          "value_sum: +/ matching_values"; "sum_lovelace: lovelace' value_sum";
          "amount_reached: sum_lovelace >= datum`amount";
          "deadline_reached: tx`validity`from >= datum`deadline";
          "claim_predicate: amount_reached & deadline_reached";
          "require[\"changed policy\"] amount_reached" ]
    in
    assert_fail_closed "FC01 wrong projection" fc01_wrong_projection `Fc01;
    assert_fail_closed "FC01 wrong terminal dependency" fc01_wrong_terminal `Fc01;
    let fc03_wrong_projection =
      String.concat "\n"
        [ "voters: [\"alice\"; \"bob\"]";
          "approved: voters in tx`outputs`address"; "vote_bits: int' approved";
          "total_votes: +/ vote_bits"; "minimum_votes: total_votes >= 2";
          "require[\"changed policy\"] minimum_votes" ]
    in
    let fc03_wrong_dependency =
      String.concat "\n"
        [ "voters: [\"alice\"; \"bob\"]";
          "approved: voters in tx`signatories"; "vote_bits: int' approved";
          "total_votes: +/ approved"; "minimum_votes: total_votes >= 2";
          "require[\"changed policy\"] minimum_votes" ]
    in
    assert_fail_closed "FC03 wrong signer projection" fc03_wrong_projection `Fc03;
    assert_fail_closed "FC03 wrong threshold dependency" fc03_wrong_dependency `Fc03;
    let fc05_swapped_actions =
      String.concat "\n"
        [ "out_creds: credential' tx`outputs`address";
          "beneficiary_matches: out_creds = datum`beneficiary";
          "matching_values: tx`outputs`value where beneficiary_matches";
          "value_sum: +/ matching_values"; "sum_lovelace: lovelace' value_sum";
          "beneficiary_signed: datum`beneficiary in tx`signatories";
          "custodian_signed: datum`custodian in tx`signatories";
          "amount_reached: sum_lovelace >= datum`amount";
          "deadline_reached: tx`validity`from >= datum`deadline";
          "claim_predicate: beneficiary_signed & deadline_reached & amount_reached";
          "claim_action_check: redeemer`action = \"CANCEL\"";
          "cancel_action_check: redeemer`action = \"CLAIM\"";
          "claim_branch: claim_action_check & claim_predicate";
          "cancel_branch: cancel_action_check & custodian_signed";
          "authorization: claim_branch | cancel_branch";
          "require[\"changed policy\"] authorization" ]
    in
    let fc05_wrong_authorization =
      String.concat "\n"
        [ "out_creds: credential' tx`outputs`address";
          "beneficiary_matches: out_creds = datum`beneficiary";
          "matching_values: tx`outputs`value where beneficiary_matches";
          "value_sum: +/ matching_values"; "sum_lovelace: lovelace' value_sum";
          "beneficiary_signed: datum`beneficiary in tx`signatories";
          "custodian_signed: datum`custodian in tx`signatories";
          "amount_reached: sum_lovelace >= datum`amount";
          "deadline_reached: tx`validity`from >= datum`deadline";
          "claim_predicate: beneficiary_signed & deadline_reached & amount_reached";
          "claim_action_check: redeemer`action = \"CLAIM\"";
          "cancel_action_check: redeemer`action = \"CANCEL\"";
          "claim_branch: claim_action_check & claim_predicate";
          "cancel_branch: cancel_action_check & custodian_signed";
          "authorization: claim_branch & cancel_branch";
          "require[\"changed policy\"] authorization" ]
    in
    assert_fail_closed "FC05 swapped action literals" fc05_swapped_actions `Fc05;
    assert_fail_closed "FC05 wrong authorization dependency" fc05_wrong_authorization `Fc05
  ) else (

    let fc01_wrong_projection =
      String.concat "\n"
        [ "out_creds: credential' tx`outputs`address";
          "beneficiary_matches: out_creds = datum`beneficiary";
          "matching_values: tx`outputs`address where beneficiary_matches";
          "value_sum: +/ matching_values"; "sum_lovelace: lovelace' value_sum";
          "amount_reached: sum_lovelace >= datum`amount";
          "deadline_reached: tx`validity`from >= datum`deadline";
          "claim_predicate: amount_reached & deadline_reached";
          "require[\"changed policy\"] claim_predicate" ]
    in
    let fc01_wrong_terminal =
      String.concat "\n"
        [ "out_creds: credential' tx`outputs`address";
          "beneficiary_matches: out_creds = datum`beneficiary";
          "matching_values: tx`outputs`value where beneficiary_matches";
          "value_sum: +/ matching_values"; "sum_lovelace: lovelace' value_sum";
          "amount_reached: sum_lovelace >= datum`amount";
          "deadline_reached: tx`validity`from >= datum`deadline";
          "claim_predicate: amount_reached & deadline_reached";
          "require[\"changed policy\"] amount_reached" ]
    in
    assert_fail_closed "FC01 wrong projection" fc01_wrong_projection `Fc01;
    assert_fail_closed "FC01 wrong terminal dependency" fc01_wrong_terminal `Fc01;
    let fc03_wrong_projection =
      String.concat "\n"
        [ "voters: [\"alice\"; \"bob\"]";
          "approved: voters in tx`outputs`address"; "vote_bits: int' approved";
          "total_votes: +/ vote_bits"; "minimum_votes: total_votes >= 2";
          "require[\"changed policy\"] minimum_votes" ]
    in
    let fc03_wrong_dependency =
      String.concat "\n"
        [ "voters: [\"alice\"; \"bob\"]";
          "approved: voters in tx`signatories"; "vote_bits: int' approved";
          "total_votes: +/ approved"; "minimum_votes: total_votes >= 2";
          "require[\"changed policy\"] minimum_votes" ]
    in
    assert_fail_closed "FC03 wrong signer projection" fc03_wrong_projection `Fc03;
    assert_fail_closed "FC03 wrong threshold dependency" fc03_wrong_dependency `Fc03;
    let fc05_swapped_actions =
      String.concat "\n"
        [ "out_creds: credential' tx`outputs`address";
          "beneficiary_matches: out_creds = datum`beneficiary";
          "matching_values: tx`outputs`value where beneficiary_matches";
          "value_sum: +/ matching_values"; "sum_lovelace: lovelace' value_sum";
          "beneficiary_signed: datum`beneficiary in tx`signatories";
          "custodian_signed: datum`custodian in tx`signatories";
          "amount_reached: sum_lovelace >= datum`amount";
          "deadline_reached: tx`validity`from >= datum`deadline";
          "claim_predicate: beneficiary_signed & deadline_reached & amount_reached";
          "claim_action_check: redeemer`action = \"CANCEL\"";
          "cancel_action_check: redeemer`action = \"CLAIM\"";
          "claim_branch: claim_action_check & claim_predicate";
          "cancel_branch: cancel_action_check & custodian_signed";
          "authorization: claim_branch | cancel_branch";
          "require[\"changed policy\"] authorization" ]
    in
    let fc05_wrong_authorization =
      String.concat "\n"
        [ "out_creds: credential' tx`outputs`address";
          "beneficiary_matches: out_creds = datum`beneficiary";
          "matching_values: tx`outputs`value where beneficiary_matches";
          "value_sum: +/ matching_values"; "sum_lovelace: lovelace' value_sum";
          "beneficiary_signed: datum`beneficiary in tx`signatories";
          "custodian_signed: datum`custodian in tx`signatories";
          "amount_reached: sum_lovelace >= datum`amount";
          "deadline_reached: tx`validity`from >= datum`deadline";
          "claim_predicate: beneficiary_signed & deadline_reached & amount_reached";
          "claim_action_check: redeemer`action = \"CLAIM\"";
          "cancel_action_check: redeemer`action = \"CANCEL\"";
          "claim_branch: claim_action_check & claim_predicate";
          "cancel_branch: cancel_action_check & custodian_signed";
          "authorization: claim_branch & cancel_branch";
          "require[\"changed policy\"] authorization" ]
    in
    assert_fail_closed "FC05 swapped action literals" fc05_swapped_actions `Fc05;
    assert_fail_closed "FC05 wrong authorization dependency" fc05_wrong_authorization `Fc05
  )


let test_canonical_and_ordinary_default_behavior _ =
  if !Surface.retirement_enabled then (

    let canonical_fc03 =
      "authorized: [\"alice\"; \"bob\"]\nsigned: authorized in tx`signatories\n\
       votes: int' signed\ncount: +/ votes\nenough: count >= 1\n\
       require[\"canonical\"] enough"
    in
    let canonical_fc01 =
      "credentials: credential' tx`outputs`address\nmatches: credentials = datum`beneficiary\n\
       selected: tx`outputs`value where matches\npaid: +/ selected\n\
       paid_lovelace: lovelace' paid\npaid_enough: paid_lovelace >= datum`amount\n\
       unlocked: tx`validity`from >= datum`deadline\nclaim_ok: paid_enough & unlocked\n\
       require[\"canonical\"] claim_ok"
    in
    let canonical_fc05 =
      String.concat "\n"
        [ "credentials: credential' tx`outputs`address";
          "matches: credentials = datum`beneficiary";
          "selected: tx`outputs`value where matches"; "paid: +/ selected";
          "paid_lovelace: lovelace' paid";
          "beneficiary_signed: datum`beneficiary in tx`signatories";
          "custodian_signed: datum`custodian in tx`signatories";
          "paid_enough: paid_lovelace >= datum`amount";
          "unlocked: tx`validity`from >= datum`deadline";
          "claim_ok: beneficiary_signed & unlocked & paid_enough";
          "claim_action: redeemer`action = \"CLAIM\"";
          "cancel_action: redeemer`action = \"CANCEL\"";
          "claim_selected: claim_action & claim_ok";
          "cancel_selected: cancel_action & custodian_signed";
          "authorized: claim_selected | cancel_selected";
          "require[\"canonical\"] authorized" ]
    in
    assert_retired canonical_fc03 `Fc03;
    assert_retired canonical_fc01 `Fc01;
    assert_retired canonical_fc05 `Fc05;
    assert_fail_closed "ordinary well-typed program" "x: 1\nrequire[\"positive\"] x >= 1" `Fc03
  ) else (

    let canonical_fc03 =
      "authorized: [\"alice\"; \"bob\"]\nsigned: authorized in tx`signatories\n\
       votes: int' signed\ncount: +/ votes\nenough: count >= 1\n\
       require[\"canonical\"] enough"
    in
    let canonical_fc01 =
      "credentials: credential' tx`outputs`address\nmatches: credentials = datum`beneficiary\n\
       selected: tx`outputs`value where matches\npaid: +/ selected\n\
       paid_lovelace: lovelace' paid\npaid_enough: paid_lovelace >= datum`amount\n\
       unlocked: tx`validity`from >= datum`deadline\nclaim_ok: paid_enough & unlocked\n\
       require[\"canonical\"] claim_ok"
    in
    let canonical_fc05 =
      String.concat "\n"
        [ "credentials: credential' tx`outputs`address";
          "matches: credentials = datum`beneficiary";
          "selected: tx`outputs`value where matches"; "paid: +/ selected";
          "paid_lovelace: lovelace' paid";
          "beneficiary_signed: datum`beneficiary in tx`signatories";
          "custodian_signed: datum`custodian in tx`signatories";
          "paid_enough: paid_lovelace >= datum`amount";
          "unlocked: tx`validity`from >= datum`deadline";
          "claim_ok: beneficiary_signed & unlocked & paid_enough";
          "claim_action: redeemer`action = \"CLAIM\"";
          "cancel_action: redeemer`action = \"CANCEL\"";
          "claim_selected: claim_action & claim_ok";
          "cancel_selected: cancel_action & custodian_signed";
          "authorized: claim_selected | cancel_selected";
          "require[\"canonical\"] authorized" ]
    in
    ignore (artifact canonical_fc03 `Fc03);
    ignore (artifact canonical_fc01 `Fc01);
    ignore (artifact canonical_fc05 `Fc05);
    assert_fail_closed "ordinary well-typed program" "x: 1\nrequire[\"positive\"] x >= 1" `Fc03
  )


let () =
  run_test_tt_main
    ("k1b-semantic-specialization" >::: [
       "semantic positives round-trip and select live residual"
       >:: test_round_trip_and_surface_selection;
       "reordered semantic positives select live residual"
       >:: test_reordered_semantic_positives;
       "empty FC03 message keeps semantic routing"
       >:: test_empty_fc03_message_keeps_routing;
       "semantic positives retain source and canonical live plan"
       >:: test_direct_live_provenance;
       "semantic positives evaluate accept and reject"
       >:: test_reference_accept_reject_each_live_residual;
       "semantic policy negatives fail closed"
       >:: test_semantic_negatives_fail_closed;
       "canonical and ordinary routing behavior"
       >:: test_canonical_and_ordinary_default_behavior ])
