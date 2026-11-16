(** GEN-1: public compile_auto lowers conjunctive family-policy from
    structure, not from the FC01/FC05 English binding catalog.

    − signer+paid / signer-only with creds/hits/payout_ok (not
      credentials/matches/paid_ok) compile and eval.
    − renaming claim_ok / beneficiary_signed is not the difference between
      UPLC and KARD-E2213 when the primitive graph is the same.
    + existing FC01/FC05 examples still compile.
    + well-typed [x: 1; require x >= 1] still fail-closes KARD-E2213. *)

open OUnit2
open Cabol_backend
open Cabol_karda

let contains text needle =
  let rec find i =
    i + String.length needle <= String.length text
    && (String.sub text i (String.length needle) = needle || find (i + 1))
  in
  find 0

let compile_auto ~path src =
  if !Surface.retirement_enabled then (

    try Ok (Surface.compile_auto ~path src) with
    | Invalid_argument message -> Error message

  (* FAM-1: the non-locked routes are retired — Surface.compile_auto now
     refuses these sources with KARD-SURFACE-RETIRED instead of compiling.
     The shape phrase pins which retired surface the source drove. *)
  ) else (

    try Ok (Surface.compile_auto ~path src) with
    | Invalid_argument message -> Error message
  )

let assert_retired ~label ~path ~shape ?fc01_specialization ?fc05_specialization
    src =
  if !Surface.retirement_enabled then
    match
      (try
         Ok
           (Surface.compile_auto ~path ?fc01_specialization
              ?fc05_specialization src)
       with Invalid_argument message -> Error message)
    with
    | Ok _ -> assert_failure (label ^ ": retired route must not compile")
    | Error message ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains message "KARD-SURFACE-RETIRED");
        assert_bool
          (label ^ ": expected " ^ shape ^ " retirement, got: " ^ message)
          (contains message shape)
  else
    (* Retirement OFF: the older route runs as on main — it compiles, or
       refuses with its legacy diagnostic, but never retires. *)
    (match
       (try
          Ok
            (Surface.compile_auto ~path ?fc01_specialization
               ?fc05_specialization src)
        with Invalid_argument message -> Error message)
     with
    | Ok _ -> ()
    | Error message ->
        assert_bool
          (label
         ^ ": older route must refuse with its legacy diagnostic (not retirement) with retirement OFF, got: "
          ^ message)
          (not (contains message "KARD-SURFACE-RETIRED")))

let catalog_names =
  [ "credentials"; "matches"; "paid_ok"; "claim_ok"; "beneficiary_signed" ]

let uses_catalog_name src =
  List.exists (fun name -> contains src (name ^ ":")) catalog_names

(** Same signer+paid primitive graph as the FC05 claim example, with
    catalog names replaced. *)
let renamed_signer_paid =
  "creds: credential' tx`outputs`address\n\
   hits: creds = \"ben\"\n\
   chosen: tx`outputs`value where hits\n\
   summed: +/ chosen\n\
   lovelace_sum: lovelace' summed\n\
   payout_ok: lovelace_sum >= 40\n\
   keys: [\"ben\"]\n\
   approved: keys in tx`signatories\n\
   bits: int' approved\n\
   total: +/ bits\n\
   signer_ok: total >= 1\n\
   unlocked: tx`validity`from >= 1000\n\
   ok: signer_ok & unlocked & payout_ok\n\
   require[\"renamed claim\"] ok\n"

let catalog_signer_paid =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = \"ben\"\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_ok: paid_lovelace >= 40\n\
   authorized: [\"ben\"]\n\
   signed: authorized in tx`signatories\n\
   flags: int' signed\n\
   count: +/ flags\n\
   signer_ok: count >= 1\n\
   unlocked: tx`validity`from >= 1000\n\
   ok: signer_ok & unlocked & paid_ok\n\
   require[\"FC05 claim\"] ok\n"

let renamed_signer_only =
  "keys: [\"ben\"]\n\
   approved: keys in tx`signatories\n\
   bits: int' approved\n\
   total: +/ bits\n\
   enough_votes: total >= 1\n\
   require[\"renamed signer\"] enough_votes\n"

(** Five bindings so [classify_coarse] hints Fc03, but the unused decoy
    stops exact FC03 recognition. Family-policy structure still owns the
    signer threshold in the require. *)
let coarse_fc03_false_positive_signer =
  "keys: [\"ben\"]\n\
   approved: keys in tx`signatories\n\
   bits: int' approved\n\
   total: +/ bits\n\
   decoy: 1\n\
   require[\"renamed signer\"] total >= 1\n"

let catalog_datum_vesting =
  "beneficiary_signed: datum`beneficiary in tx`signatories\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: beneficiary_signed & unlocked\n\
   require[\"vesting claim failed\"] claim_ok\n"

let renamed_datum_vesting =
  "held: datum`beneficiary in tx`signatories\n\
   ready: tx`validity`from >= datum`deadline\n\
   ok: held & ready\n\
   require[\"vesting claim failed\"] ok\n"

let well_typed_unsupported = "x: 1\nrequire[\"positive\"] x >= 1\n"

let public_fc01_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: paid_enough & unlocked\n\
   require[\"vesting claim failed\"] claim_ok"

let public_fc05_source =
  "credentials: credential' tx`outputs`address\n\
   matches: credentials = datum`beneficiary\n\
   selected: tx`outputs`value where matches\n\
   paid: +/ selected\n\
   paid_lovelace: lovelace' paid\n\
   beneficiary_signed: datum`beneficiary in tx`signatories\n\
   custodian_signed: datum`custodian in tx`signatories\n\
   paid_enough: paid_lovelace >= datum`amount\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   claim_ok: beneficiary_signed & unlocked & paid_enough\n\
   claim_action: redeemer`action = \"CLAIM\"\n\
   cancel_action: redeemer`action = \"CANCEL\"\n\
   claim_selected: claim_action & claim_ok\n\
   cancel_selected: cancel_action & custodian_signed\n\
   authorized: claim_selected | cancel_selected\n\
   require[\"vault action unauthorized\"] authorized"

let public_fc01_specialization =
  { Fc01_live.beneficiary =
      Cabol_kernel.Types.Pub_key_hash.of_string "fc01-target";
    minimum = Z.of_int 5;
    deadline = Z.of_int 10 }

let public_fc05_specialization =
  { Fc05_live.beneficiary =
      Cabol_kernel.Types.Pub_key_hash.of_string "fc05-target";
    custodian = Cabol_kernel.Types.Pub_key_hash.of_string "fc05-custodian";
    minimum = Z.of_int 5;
    deadline = Z.of_int 10 }

module Eval = Eval_reference

module Fixture = Cabol_kernel.Sc_fixture

let artifacts_of ~label = function
  | Error message -> assert_failure (label ^ ": compile_auto refused: " ^ message)
  | Ok (outcome : Compile.compile_outcome) -> (
      match outcome.artifacts with
      | Some arts ->
          assert_bool (label ^ ": no Error diagnostics")
            (not (Diagnostic.has_error outcome.diagnostics));
          arts
      | None ->
          assert_failure
            (label ^ ": no artifacts: "
            ^ String.concat "; "
                (List.map Diagnostic.to_string outcome.diagnostics)))

let spending ?(signatories = []) ?(output_addrs = []) ?(validity_lower = 0) ()
    =
  Fixture.to_script_context_data ~signatories ~output_addrs ~validity_lower
    (Fixture.c01_accept_fixture ())

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

let assert_accept ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected accept, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_unit_success outcome)

let assert_reject ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected reject, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_failure outcome)

(** Same signer+paid primitive graph as the FC05 claim example, with
    catalog names replaced. *)

let test_renamed_signer_paid_compiles_and_evals _ =
  if !Surface.retirement_enabled then (

    assert_bool "renamed source must not use the FC01/FC05 catalog names"
      (not (uses_catalog_name renamed_signer_paid));
    (match Family_policy.recognise
             (match Syntax.parse renamed_signer_paid with
              | Ok program -> program
              | Error error ->
                  assert_failure (Syntax.string_of_parse_error error))
     with
     | None ->
         assert_failure "family_policy must recognise renamed signer+paid structure"
     | Some legs ->
         assert_equal ~printer:(String.concat ",") [ "ben" ] legs.authorized;
         assert_equal (Some 1000) legs.deadline;
         assert_equal (Some ("ben", 40)) legs.paid);
    (* FAM-1: the evaluation below is retired with the canonical route. *)
    assert_retired ~label:"gen1-renamed-signer-paid"
      ~path:"test/karda/gen1-renamed-signer-paid.karda"
      ~shape:"retired canonical array route" renamed_signer_paid
  ) else (

    assert_bool "renamed source must not use the FC01/FC05 catalog names"
      (not (uses_catalog_name renamed_signer_paid));
    (match Family_policy.recognise
             (match Syntax.parse renamed_signer_paid with
              | Ok program -> program
              | Error error ->
                  assert_failure (Syntax.string_of_parse_error error))
     with
     | None ->
         assert_failure "family_policy must recognise renamed signer+paid structure"
     | Some legs ->
         assert_equal ~printer:(String.concat ",") [ "ben" ] legs.authorized;
         assert_equal (Some 1000) legs.deadline;
         assert_equal (Some ("ben", 40)) legs.paid);
    let arts =
      artifacts_of ~label:"gen1-renamed-signer-paid"
        (compile_auto ~path:"test/karda/gen1-renamed-signer-paid.karda"
           renamed_signer_paid)
    in
    assert_accept ~label:"ben signed + 40 lovelace after deadline" arts
      (spending ~signatories:[ "ben" ] ~output_addrs:[ ("ben", 40) ]
         ~validity_lower:1000 ());
    assert_reject ~label:"missing signer" arts
      (spending ~signatories:[ "other" ] ~output_addrs:[ ("ben", 40) ]
         ~validity_lower:1000 ());
    assert_reject ~label:"underpayment" arts
      (spending ~signatories:[ "ben" ] ~output_addrs:[ ("ben", 1) ]
         ~validity_lower:1000 ());
    assert_reject ~label:"too early" arts
      (spending ~signatories:[ "ben" ] ~output_addrs:[ ("ben", 40) ]
         ~validity_lower:999 ())
  )


let test_renamed_signer_only_compiles_and_evals _ =
  if !Surface.retirement_enabled then (

    assert_bool "renamed signer-only must not use the catalog names"
      (not (uses_catalog_name renamed_signer_only));
    (* FAM-1: the evaluation below is retired with the canonical route. *)
    assert_retired ~label:"gen1-renamed-signer-only"
      ~path:"test/karda/gen1-renamed-signer-only.karda"
      ~shape:"retired canonical array route" renamed_signer_only
  ) else (

    assert_bool "renamed signer-only must not use the catalog names"
      (not (uses_catalog_name renamed_signer_only));
    let arts =
      artifacts_of ~label:"gen1-renamed-signer-only"
        (compile_auto ~path:"test/karda/gen1-renamed-signer-only.karda"
           renamed_signer_only)
    in
    assert_accept ~label:"ben signed" arts
      (spending ~signatories:[ "ben" ] ());
    assert_reject ~label:"unsigned" arts
      (spending ~signatories:[ "other" ] ())
  )


let test_coarse_fc03_false_positive_still_compiles _ =
  if !Surface.retirement_enabled then (

    assert_bool "coarse-FP signer must not use the catalog names"
      (not (uses_catalog_name coarse_fc03_false_positive_signer));
    let program =
      match Syntax.parse coarse_fc03_false_positive_signer with
      | Ok program -> program
      | Error error -> assert_failure (Syntax.string_of_parse_error error)
    in
    (match Family_policy.recognise program with
     | None ->
         assert_failure "family_policy must recognise the signer threshold"
     | Some legs ->
         assert_equal ~printer:(String.concat ",") [ "ben" ] legs.authorized;
         assert_equal 1 legs.threshold);
    (* FAM-1: the evaluation below is retired with the canonical route. *)
    assert_retired ~label:"gen1-coarse-fc03-fp"
      ~path:"test/karda/gen1-coarse-fc03-fp.karda"
      ~shape:"retired canonical array route" coarse_fc03_false_positive_signer

  (* FAM-1: renaming no longer selects between UPLC and KARD-E2213 — the
     canonical route is retired, so both spellings refuse identically. *)
  ) else (

    assert_bool "coarse-FP signer must not use the catalog names"
      (not (uses_catalog_name coarse_fc03_false_positive_signer));
    let program =
      match Syntax.parse coarse_fc03_false_positive_signer with
      | Ok program -> program
      | Error error -> assert_failure (Syntax.string_of_parse_error error)
    in
    (match Family_policy.recognise program with
     | None ->
         assert_failure "family_policy must recognise the signer threshold"
     | Some legs ->
         assert_equal ~printer:(String.concat ",") [ "ben" ] legs.authorized;
         assert_equal 1 legs.threshold);
    let arts =
      artifacts_of ~label:"gen1-coarse-fc03-fp"
        (compile_auto ~path:"test/karda/gen1-coarse-fc03-fp.karda"
           coarse_fc03_false_positive_signer)
    in
    assert_accept ~label:"ben signed (coarse FC03 miss)" arts
      (spending ~signatories:[ "ben" ] ());
    assert_reject ~label:"unsigned (coarse FC03 miss)" arts
      (spending ~signatories:[ "other" ] ())
  )

let compile_outcome_kind ~path src =
  match compile_auto ~path src with
  | Ok outcome when Option.is_some outcome.artifacts
       && not (Diagnostic.has_error outcome.diagnostics) ->
      `Uplc
  | Ok outcome ->
      let text =
        String.concat "; " (List.map Diagnostic.to_string outcome.diagnostics)
      in
      if contains text "KARD-E2213" then `E2213 else `Other text
  | Error message ->
      if contains message "KARD-E2213" then `E2213 else `Other message

let string_of_kind = function
  | `Uplc -> "UPLC"
  | `E2213 -> "KARD-E2213"
  | `Other text -> "other:" ^ text

let test_renaming_claim_ok_is_not_the_compile_difference _ =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"gen1-catalog-vesting"
      ~path:"test/karda/gen1-catalog-vesting.karda"
      ~shape:"retired canonical array route" catalog_datum_vesting;
    assert_retired ~label:"gen1-renamed-vesting"
      ~path:"test/karda/gen1-renamed-vesting.karda"
      ~shape:"retired canonical array route" renamed_datum_vesting;
    assert_retired ~label:"gen1-catalog-signer-paid"
      ~path:"test/karda/gen1-catalog-signer-paid.karda"
      ~shape:"retired canonical array route" catalog_signer_paid;
    assert_retired ~label:"gen1-renamed-signer-paid-2"
      ~path:"test/karda/gen1-renamed-signer-paid.karda"
      ~shape:"retired canonical array route" renamed_signer_paid
  ) else (

    let catalog =
      compile_outcome_kind ~path:"test/karda/gen1-catalog-vesting.karda"
        catalog_datum_vesting
    in
    let renamed =
      compile_outcome_kind ~path:"test/karda/gen1-renamed-vesting.karda"
        renamed_datum_vesting
    in
    assert_equal ~printer:string_of_kind catalog renamed;
    assert_equal ~printer:string_of_kind `Uplc catalog;
    let paid_catalog =
      compile_outcome_kind ~path:"test/karda/gen1-catalog-signer-paid.karda"
        catalog_signer_paid
    in
    let paid_renamed =
      compile_outcome_kind ~path:"test/karda/gen1-renamed-signer-paid.karda"
        renamed_signer_paid
    in
    assert_equal ~printer:string_of_kind paid_catalog paid_renamed;
    assert_equal ~printer:string_of_kind `Uplc paid_catalog
  )


let test_well_typed_non_primitive_still_e2213 _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: retired with the canonical route — the source now refuses. *)
    assert_retired ~label:"gen1-positive"
      ~path:"test/karda/gen1-positive.karda"
      ~shape:"retired canonical array route" well_typed_unsupported
  ) else (

    match compile_auto ~path:"test/karda/gen1-positive.karda" well_typed_unsupported
    with
    | Ok _ -> assert_failure "well-typed x >= 1 must fail closed"
    | Error message ->
        assert_bool ("expected KARD-E2213, got: " ^ message)
          (contains message "KARD-E2213");
        assert_bool "keeps the canonical unsupported message"
          (contains message
             "canonical lowering through Surface.compile_auto is not yet supported")
  )


let read_file path =
  let ic = open_in path in
  Fun.protect ~finally:(fun () -> close_in_noerr ic) (fun () ->
      really_input_string ic (in_channel_length ic))

let port_path rel =
  let from_cwd = Filename.concat (Sys.getcwd ()) rel in
  if Sys.file_exists from_cwd then from_cwd
  else
    let from_exe =
      Filename.concat
        (Filename.dirname Sys.argv.(0))
        (Filename.concat "../../../../" rel)
    in
    if Sys.file_exists from_exe then from_exe else rel

let test_existing_fc01_fc05_examples_compile _ =
  if !Surface.retirement_enabled then (

    (* The FC01 fixtures are the locked module form: they still compile. *)
    let compile_file ~label rel =
      let path = port_path rel in
      assert_bool (label ^ " exists at " ^ path) (Sys.file_exists path);
      match compile_auto ~path (read_file path) with
      | Error message -> assert_failure (label ^ ": locked route refused: " ^ message)
      | Ok (outcome : Compile.compile_outcome) -> (
          match outcome.artifacts with
          | Some _ ->
              assert_bool (label ^ ": no Error diagnostics")
                (not (Diagnostic.has_error outcome.diagnostics))
          | None ->
              assert_failure
                (label ^ ": no artifacts: "
                ^ String.concat "; "
                    (List.map Diagnostic.to_string outcome.diagnostics)))
    in
    compile_file ~label:"FC01 port"
      "examples/family/contracts/FC01-vesting/karda/port.karda";
    compile_file ~label:"FC01 claim"
      "examples/family/contracts/FC01-vesting/karda/claim.karda";
    (* FAM-1 item 5: FC05 claim/port + shared_paid_to are locked rewrites
       (item 4), so they compile like the FC01 fixtures above. The genuinely
       retired shapes are pinned by the public-source cases below. *)
    compile_file ~label:"FC05 claim"
      "examples/family/contracts/FC05-vault-claim-cancel/karda/claim.karda";
    compile_file ~label:"FC05 port"
      "examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda";
    compile_file ~label:"shared paid-to" "examples/karda/shared_paid_to.karda";
    assert_retired ~label:"public FC01" ~path:"test/karda/gen1-public-fc01.karda"
      ~shape:"retired canonical array route"
      ~fc01_specialization:public_fc01_specialization public_fc01_source;
    assert_retired ~label:"public FC05" ~path:"test/karda/gen1-public-fc05.karda"
      ~shape:"retired canonical array route"
      ~fc05_specialization:public_fc05_specialization public_fc05_source
  ) else (

    let compile_file ~label rel =
      let path = port_path rel in
      assert_bool (label ^ " exists at " ^ path) (Sys.file_exists path);
      ignore
        (artifacts_of ~label (compile_auto ~path (read_file path)))
    in
    compile_file ~label:"FC01 port"
      "examples/family/contracts/FC01-vesting/karda/port.karda";
    compile_file ~label:"FC01 claim"
      "examples/family/contracts/FC01-vesting/karda/claim.karda";
    compile_file ~label:"FC05 claim"
      "examples/family/contracts/FC05-vault-claim-cancel/karda/claim.karda";
    compile_file ~label:"FC05 port"
      "examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda";
    compile_file ~label:"shared paid-to" "examples/karda/shared_paid_to.karda";
    let fc01 =
      try
        Ok
          (Surface.compile_auto ~path:"test/karda/gen1-public-fc01.karda"
             ~fc01_specialization:public_fc01_specialization public_fc01_source)
      with Invalid_argument message -> Error message
    in
    ignore (artifacts_of ~label:"public FC01" fc01);
    let fc05 =
      try
        Ok
          (Surface.compile_auto ~path:"test/karda/gen1-public-fc05.karda"
             ~fc05_specialization:public_fc05_specialization public_fc05_source)
      with Invalid_argument message -> Error message
    in
    ignore (artifacts_of ~label:"public FC05" fc05)
  )


let test_unknown_redeemer_action_stays_fail_closed _ =
  if !Surface.retirement_enabled then (

    (* Family two-arm dispatch with a non-CLAIM/CANCEL label must refuse rather
       than mapping the user label onto Constr tag 0. *)
    let src =
      "keys: [\"ben\"]\n\
       approved: keys in tx`signatories\n\
       bits: int' approved\n\
       total: +/ bits\n\
       claim_guard: total >= 1\n\
       go: redeemer`action = \"GO\"\n\
       stop: redeemer`action = \"STOP\"\n\
       claim_branch: go & claim_guard\n\
       cancel_keys: [\"cust\"]\n\
       cancel_approved: cancel_keys in tx`signatories\n\
       cancel_bits: int' cancel_approved\n\
       cancel_total: +/ cancel_bits\n\
       cancel_guard: cancel_total >= 1\n\
       cancel_branch: stop & cancel_guard\n\
       ok: claim_branch | cancel_branch\n\
       require[\"x\"] ok\n"
    in
    (* FAM-1: retired with the canonical route — the source now refuses. *)
    assert_retired ~label:"gen1-unknown-action"
      ~path:"test/karda/gen1-unknown-action.karda"
      ~shape:"retired canonical array route" src
  ) else (

    (* Family two-arm dispatch with a non-CLAIM/CANCEL label must refuse rather
       than mapping the user label onto Constr tag 0. *)
    let src =
      "keys: [\"ben\"]\n\
       approved: keys in tx`signatories\n\
       bits: int' approved\n\
       total: +/ bits\n\
       claim_guard: total >= 1\n\
       go: redeemer`action = \"GO\"\n\
       stop: redeemer`action = \"STOP\"\n\
       claim_branch: go & claim_guard\n\
       cancel_keys: [\"cust\"]\n\
       cancel_approved: cancel_keys in tx`signatories\n\
       cancel_bits: int' cancel_approved\n\
       cancel_total: +/ cancel_bits\n\
       cancel_guard: cancel_total >= 1\n\
       cancel_branch: stop & cancel_guard\n\
       ok: claim_branch | cancel_branch\n\
       require[\"x\"] ok\n"
    in
    match compile_auto ~path:"test/karda/gen1-unknown-action.karda" src with
    | Ok outcome when Option.is_some outcome.artifacts
         && not (Diagnostic.has_error outcome.diagnostics) ->
        assert_failure "unknown GO/STOP labels must not compile to a tag-0 residual"
    | Ok outcome ->
        let text =
          String.concat "; " (List.map Diagnostic.to_string outcome.diagnostics)
        in
        assert_bool ("fail-closed diagnostic: " ^ text)
          (contains text "KARD-E2217" || contains text "KARD-E2418"
          || contains text "KARD-E2213")
    | Error message ->
        assert_bool ("fail-closed message: " ^ message)
          (contains message "KARD-E2217" || contains message "KARD-E2418"
          || contains message "KARD-E2213")
  )


let suite =
  "karda_gen1_family_structure"
  >::: [
         "renamed signer+paid compiles and evals"
         >:: test_renamed_signer_paid_compiles_and_evals;
         "renamed signer-only compiles and evals"
         >:: test_renamed_signer_only_compiles_and_evals;
         "coarse FC03 false-positive still compiles"
         >:: test_coarse_fc03_false_positive_still_compiles;
         "renaming claim_ok is not UPLC vs E2213"
         >:: test_renaming_claim_ok_is_not_the_compile_difference;
         "well-typed non-primitive still E2213"
         >:: test_well_typed_non_primitive_still_e2213;
         "existing FC01/FC05 examples compile"
         >:: test_existing_fc01_fc05_examples_compile;
         "unknown redeemer action stays fail-closed"
         >:: test_unknown_redeemer_action_stays_fail_closed;
       ]

let () = run_test_tt_main suite
