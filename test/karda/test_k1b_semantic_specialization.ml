open OUnit2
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
let test_round_trip_and_surface_selection _ =
  (

    List.iter
      (fun (source, route) ->
        test_parse_serialize_parse source;
        assert_retired source route)
      [ (fc01_source, `Fc01); (fc03_source, `Fc03); (fc05_source, `Fc05) ]
  )


let test_reordered_semantic_positives _ =
  (

    List.iter
      (fun (source, route) -> assert_retired source route)
      [ (fc01_reordered_source, `Fc01);
        (fc03_reordered_source, `Fc03);
        (fc05_reordered_source, `Fc05) ];
    (* FAM-1: the live residual is retired — the reordered FC03 source now
       refuses at [lower_source] with KARD-SURFACE-RETIRED instead of
       producing an extractable plan. *)
    (match
       Fc03_live.lower_source ~path:"test/karda/k1b-fc03-reordered.karda"
         ~guard_id:"karda-public-fc03" ~maximum:(Z.of_int 8)
         fc03_reordered_source
     with
     | Ok _ -> assert_failure "reordered FC03 must refuse the retired route"
     | Error error ->
         assert_equal "KARD-SURFACE-RETIRED" error.Karda.Typed.code)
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

let assert_live_retired ~label f =
  match f () with
  | Ok _ -> assert_failure (label ^ ": retired route must refuse")
  | Error error ->
      assert_equal "KARD-SURFACE-RETIRED" error.Karda.Typed.code

let test_direct_live_provenance _ =
  assert_live_retired ~label:"FC01 live lower_source" (fun () ->
      Fc01_live.lower_source ~path:"test/karda/k1b-fc01.karda"
        ~guard_id:"karda-public-fc01" ~maximum:(Z.of_int 8)
        ~specialization:fc01_specialization fc01_source);
  assert_live_retired ~label:"FC03 live lower_source" (fun () ->
      Fc03_live.lower_source ~path:"test/karda/k1b-fc03.karda"
        ~guard_id:"karda-public-fc03" ~maximum:(Z.of_int 8) fc03_source);
  assert_live_retired ~label:"FC05 live lower_source" (fun () ->
      Fc05_live.lower_source ~path:"test/karda/k1b-fc05.karda"
        ~output_guard_id:"karda-public-fc05-outputs"
        ~signer_guard_id:"karda-public-fc05-signers" ~output_maximum:(Z.of_int 8)
        ~signer_maximum:(Z.of_int 8) ~specialization:fc05_specialization
        fc05_source)

module Eval = Cabol_backend.Eval_reference

module U = Cabol_uplc.Uplc_ast











let test_reference_accept_reject_each_live_residual _ =
  (

    assert_retired fc01_source `Fc01;
    assert_retired fc03_source `Fc03;
    assert_retired fc05_source `Fc05
  )


let assert_fail_closed label source route =
  (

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
  )


let test_semantic_negatives_fail_closed _ =
  (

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
  (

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
