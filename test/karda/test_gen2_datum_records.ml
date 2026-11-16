(** GEN-2: Constr 0 field index is first unique [datum.<name>] in the
    program, not a compiler table of English vault names.

    − [datum.owner] in signatories + [tx.validity.from >= datum.unlock]
      compiles (not KARD-E2213, not "must be beneficiary") and evals Constr 0
      [ownerBytes; unlockInt].
    + existing [datum.beneficiary] / [datum.deadline] still compiles; first-use
      stays 0/1.
    − [datum.missing] (a projection the checker/lowerer cannot bind) still
      fail-closes. No artifacts. Not silently field 0. *)

open OUnit2
open Cabol_karda

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

let contains text needle =
  if !Surface.retirement_enabled then (

    let rec find i =
      i + String.length needle <= String.length text
      && (String.sub text i (String.length needle) = needle || find (i + 1))
    in
    find 0
  ) else (

    let rec find i =
      i + String.length needle <= String.length text
      && (String.sub text i (String.length needle) = needle || find (i + 1))
    in
    find 0
  )


(** FAM-1: every non-locked route is retired. A retired source raises
    Invalid_argument whose message carries the KARD-SURFACE-RETIRED refusal
    naming the retired shape and the locked forward surface. *)
let assert_retired ~label src =
  match compile_auto ~path:label src with
  | Ok _ -> assert_failure (label ^ ": retired source must not compile")
  | Error message ->
      assert_bool
        (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
        (contains message "KARD-SURFACE-RETIRED");
      assert_bool
        (label ^ ": retirement names the retired shape, got: " ^ message)
        (contains message "canonical array route")

let parse src =
  match Syntax.parse src with
  | Ok program -> program
  | Error error -> assert_failure (Syntax.string_of_parse_error error)

let owner_unlock_source =
  "owner: datum`owner in tx`signatories\n\
   unlocked: tx`validity`from >= datum`unlock\n\
   ok: owner & unlocked\n\
   require[\"box claim failed\"] ok\n"

let beneficiary_deadline_source =
  "signed: datum`beneficiary in tx`signatories\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   ok: signed & unlocked\n\
   require[\"vesting claim failed\"] ok"

let missing_source =
  "owner: datum`owner in tx`signatories\n\
   unlocked: tx`validity`from >= datum`unlock\n\
   held: datum`missing\n\
   ok: owner & unlocked & held\n\
   require[\"box claim failed\"] ok\n"

let missing_standalone =
  "held: datum`missing\n\
   require[\"x\"] held\n"

let string_of_opt = function
  | None -> "none"
  | Some s -> s

let string_of_fields fields = String.concat "," fields

let test_owner_unlock_recognised _ =
  match Family_policy.recognise (parse owner_unlock_source) with
  | None ->
      assert_failure "family_policy must recognise datum.owner / datum.unlock"
  | Some legs ->
      assert_equal ~msg:"signer field" ~printer:string_of_opt (Some "owner")
        legs.Family_policy.signer_datum_field;
      assert_equal ~msg:"validity field" ~printer:string_of_opt (Some "unlock")
        legs.Family_policy.validity_datum_field;
      assert_equal ~msg:"first-use Constr 0 order" ~printer:string_of_fields
        [ "owner"; "unlock" ] legs.Family_policy.datum_fields;
      assert_equal ~printer:(String.concat ",") [] legs.Family_policy.authorized;
      assert_equal None legs.Family_policy.deadline

module Eval = Cabol_backend.Eval_reference

module Fixture = Cabol_kernel.Sc_fixture

let artifacts_of ~label = function
  | Error message -> assert_failure (label ^ ": compile_auto refused: " ^ message)
  | Ok (outcome : Cabol_backend.Compile.compile_outcome) -> (
      match outcome.artifacts with
      | Some arts ->
          assert_bool (label ^ ": no Error diagnostics")
            (not (Cabol_backend.Diagnostic.has_error outcome.diagnostics));
          arts
      | None ->
          assert_failure
            (label ^ ": no artifacts: "
            ^ String.concat "; "
                (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics)))

let box_context ~owner ~unlock ~signatories ~validity_lower =
  Fixture.to_script_context_data ~signatories ~validity_lower
    (Fixture.Spending
       { tx_id = "tx"; out_index = 0; redeemer_int = 0;
         deadline_posix_ms = unlock; lovelace_have = 0; lovelace_need = 0;
         datum_beneficiary = owner })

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

let test_owner_unlock_compiles_and_evals _ =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"test/karda/gen2-owner-unlock.karda" owner_unlock_source
  ) else (

    let outcome =
      compile_auto ~path:"test/karda/gen2-owner-unlock.karda" owner_unlock_source
    in
    (match outcome with
     | Error message ->
         assert_bool
           ("must not be KARD-E2213 (unsupported family shape): " ^ message)
           (not (contains message "KARD-E2213"));
         assert_bool
           ("must not require the English name beneficiary: " ^ message)
           (not (contains message "must be beneficiary")
           && not (contains message "datum beneficiary"));
         assert_failure ("owner/unlock source refused: " ^ message)
     | Ok compiled ->
         let text =
           String.concat "; "
             (List.map Cabol_backend.Diagnostic.to_string compiled.diagnostics)
         in
         assert_bool ("must not be KARD-E2213: " ^ text)
           (not (contains text "KARD-E2213"));
         assert_bool ("must not require beneficiary: " ^ text)
           (not (contains text "must be beneficiary")));
    let arts = artifacts_of ~label:"gen2-owner-unlock" outcome in
    (match arts.source_map_v3 with
     | Some map ->
         assert_bool "source map names the owner field" (contains map "owner");
         assert_bool "source map names the unlock field" (contains map "unlock");
         assert_bool "source map must not say vault beneficiary"
           (not (contains map "vault beneficiary"))
     | None -> ());
    assert_accept ~label:"matching signer + validity_lower >= unlock" arts
      (box_context ~owner:"alice" ~unlock:1000 ~signatories:[ "alice" ]
         ~validity_lower:2000);
    assert_reject ~label:"wrong signer" arts
      (box_context ~owner:"alice" ~unlock:1000 ~signatories:[ "bob" ]
         ~validity_lower:2000);
    assert_reject ~label:"early time" arts
      (box_context ~owner:"alice" ~unlock:1000 ~signatories:[ "alice" ]
         ~validity_lower:999);
    assert_accept ~label:"another owner, same artifact" arts
      (box_context ~owner:"carol" ~unlock:50 ~signatories:[ "carol" ]
         ~validity_lower:50)
  )


let test_beneficiary_deadline_still_first_use_0_1 _ =
  if !Surface.retirement_enabled then (

    match Family_policy.recognise (parse beneficiary_deadline_source) with
    | None ->
        assert_failure "family_policy must still recognise beneficiary/deadline"
    | Some legs ->
        assert_equal ~msg:"signer field" ~printer:string_of_opt
          (Some "beneficiary") legs.Family_policy.signer_datum_field;
        assert_equal ~msg:"validity field" ~printer:string_of_opt
          (Some "deadline") legs.Family_policy.validity_datum_field;
        assert_equal ~msg:"first-use stays 0/1" ~printer:string_of_fields
          [ "beneficiary"; "deadline" ] legs.Family_policy.datum_fields;
    assert_retired ~label:"test/karda/gen2-beneficiary-deadline.karda"
      beneficiary_deadline_source
  ) else (

    match Family_policy.recognise (parse beneficiary_deadline_source) with
    | None ->
        assert_failure "family_policy must still recognise beneficiary/deadline"
    | Some legs ->
        assert_equal ~msg:"signer field" ~printer:string_of_opt
          (Some "beneficiary") legs.Family_policy.signer_datum_field;
        assert_equal ~msg:"validity field" ~printer:string_of_opt
          (Some "deadline") legs.Family_policy.validity_datum_field;
        assert_equal ~msg:"first-use stays 0/1" ~printer:string_of_fields
          [ "beneficiary"; "deadline" ] legs.Family_policy.datum_fields;
    let arts =
      artifacts_of ~label:"gen2-beneficiary-deadline"
        (compile_auto ~path:"test/karda/gen2-beneficiary-deadline.karda"
           beneficiary_deadline_source)
    in
    assert_accept ~label:"ben signed after deadline" arts
      (box_context ~owner:"ben" ~unlock:1000 ~signatories:[ "ben" ]
         ~validity_lower:2000);
    assert_reject ~label:"unsigned beneficiary" arts
      (box_context ~owner:"ben" ~unlock:1000 ~signatories:[ "other" ]
         ~validity_lower:2000);
    assert_reject ~label:"too early for deadline" arts
      (box_context ~owner:"ben" ~unlock:5000 ~signatories:[ "ben" ]
         ~validity_lower:2000)
  )


let no_artifacts ~label = function
  | Error message ->
      assert_bool
        (label ^ ": must not silently compile (got error, ok): " ^ message)
        true;
      message
  | Ok (outcome : Cabol_backend.Compile.compile_outcome) -> (
      match outcome.artifacts with
      | Some _ ->
          assert_failure
            (label ^ ": datum.missing must not produce artifacts (not field 0)")
      | None ->
          let text =
            String.concat "; "
              (List.map Cabol_backend.Diagnostic.to_string outcome.diagnostics)
          in
          assert_bool (label ^ ": expected a diagnostic") (text <> "");
          text)

let test_missing_fail_closes _ =
  if !Surface.retirement_enabled then (

    (* FAM-1: a malformed retired-route source is retired before leg
       diagnostics run — it pins KARD-SURFACE-RETIRED, not the old leg
       diagnostic. *)
    assert_retired ~label:"test/karda/gen2-missing.karda" missing_source;
    assert_retired ~label:"test/karda/gen2-missing-standalone.karda"
      missing_standalone
  ) else (

    let text =
      no_artifacts ~label:"gen2-missing-conjunct"
        (compile_auto ~path:"test/karda/gen2-missing.karda" missing_source)
    in
    assert_bool
      ("missing conjunct fail-closed: " ^ text)
      (contains text "KARD-E2001" || contains text "KARD-E2213"
      || contains text "datum.missing" || contains text "datum`missing");
    let standalone =
      no_artifacts ~label:"gen2-missing-standalone"
        (compile_auto ~path:"test/karda/gen2-missing-standalone.karda"
           missing_standalone)
    in
    assert_bool
      ("standalone datum.missing fail-closed: " ^ standalone)
      (contains standalone "KARD-E2001" || contains standalone "KARD-E2213"
      || contains standalone "datum.missing")
  )


let suite =
  "karda_gen2_datum_records"
  >::: [
         "owner/unlock recognised as first-use 0/1"
         >:: test_owner_unlock_recognised;
         "owner/unlock compiles and evals"
         >:: test_owner_unlock_compiles_and_evals;
         "beneficiary/deadline still first-use 0/1"
         >:: test_beneficiary_deadline_still_first_use_0_1;
         "datum.missing fail-closes" >:: test_missing_fail_closes;
       ]

let () = run_test_tt_main suite
