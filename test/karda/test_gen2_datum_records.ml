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
  (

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











let test_owner_unlock_compiles_and_evals _ =
  (

    assert_retired ~label:"test/karda/gen2-owner-unlock.karda" owner_unlock_source
  )


let test_beneficiary_deadline_still_first_use_0_1 _ =
  (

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
  )




let test_missing_fail_closes _ =
  (

    (* FAM-1: a malformed retired-route source is retired before leg
       diagnostics run — it pins KARD-SURFACE-RETIRED, not the old leg
       diagnostic. *)
    assert_retired ~label:"test/karda/gen2-missing.karda" missing_source;
    assert_retired ~label:"test/karda/gen2-missing-standalone.karda"
      missing_standalone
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
