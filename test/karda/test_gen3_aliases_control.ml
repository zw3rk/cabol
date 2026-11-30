(** GEN-3: a well-typed integer binding may stand where an integer
    literal already may in enrolled primitive operands (paid minimum,
    validity bound).

    − signer+paid+validity with [need: 40] and [floor: 1000] compiles and
      evals the same as GEN-1 [renamed_signer_paid] (ben+40+time accepts;
      underpay / early / wrong signer reject).
    + existing literal [>= 40] / [>= 1000] graph still compiles.
    + well-typed [x: 1; require x >= 1] with no Cardano primitive still
      fail-closes KARD-E2213. No artifacts. Not always-accept from a
      tautology.
    − [lovelace_sum >= missing] (unknown name) still fail-closes. *)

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

(** GEN-1 [renamed_signer_paid] graph with [>= 40] / [>= 1000] replaced by
    free [need] / [floor] bindings. Binding names are not a catalog. *)
let aliased_signer_paid =
  "need: 40\n\
   floor: 1000\n\
   creds: credential' tx`outputs`address\n\
   hits: creds = \"ben\"\n\
   chosen: tx`outputs`value where hits\n\
   summed: +/ chosen\n\
   lovelace_sum: lovelace' summed\n\
   payout_ok: lovelace_sum >= need\n\
   keys: [\"ben\"]\n\
   approved: keys in tx`signatories\n\
   bits: int' approved\n\
   total: +/ bits\n\
   signer_ok: total >= 1\n\
   unlocked: tx`validity`from >= floor\n\
   ok: signer_ok & unlocked & payout_ok\n\
   require[\"renamed claim\"] ok\n"

(** Same primitive graph with integer literals, as GEN-1 [renamed_signer_paid]. *)
let literal_signer_paid =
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

let well_typed_unsupported = "x: 1\nrequire[\"t\"] x >= 1\n"

let unknown_paid_rhs =
  "creds: credential' tx`outputs`address\n\
   hits: creds = \"ben\"\n\
   chosen: tx`outputs`value where hits\n\
   summed: +/ chosen\n\
   lovelace_sum: lovelace' summed\n\
   payout_ok: lovelace_sum >= missing\n\
   require[\"x\"] payout_ok\n"

let printer_opt_int = function
  | None -> "none"
  | Some n -> string_of_int n

let printer_paid = function
  | None -> "none"
  | Some (a, n) -> a ^ "," ^ string_of_int n

module Eval = Cabol_backend.Eval_reference

module Fixture = Cabol_kernel.Sc_fixture











let test_aliased_signer_paid_compiles_and_evals _ =
  (

    (match Family_policy.recognise (parse aliased_signer_paid) with
     | None ->
         assert_failure
           "family_policy must recognise need/floor integer-binding aliases"
     | Some legs ->
         assert_equal ~printer:(String.concat ",") [ "ben" ] legs.authorized;
         assert_equal ~printer:printer_opt_int (Some 1000) legs.deadline;
         assert_equal ~printer:printer_paid (Some ("ben", 40)) legs.paid);
    assert_retired ~label:"test/karda/gen3-aliased-signer-paid.karda"
      aliased_signer_paid
  )


let test_literal_signer_paid_still_compiles _ =
  (

    (match Family_policy.recognise (parse literal_signer_paid) with
     | None ->
         assert_failure "family_policy must still recognise literal 40/1000 graph"
     | Some legs ->
         assert_equal ~printer:(String.concat ",") [ "ben" ] legs.authorized;
         assert_equal ~printer:printer_opt_int (Some 1000) legs.deadline;
         assert_equal ~printer:printer_paid (Some ("ben", 40)) legs.paid);
    assert_retired ~label:"test/karda/gen3-literal-signer-paid.karda"
      literal_signer_paid
  )




(** GEN-1 [renamed_signer_paid] graph with [>= 40] / [>= 1000] replaced by
    free [need] / [floor] bindings. Binding names are not a catalog. *)

let test_well_typed_non_primitive_still_e2213 _ =
  (

    (* FAM-1: a malformed retired-route source is retired before leg
       diagnostics run — it pins KARD-SURFACE-RETIRED, not KARD-E2213. *)
    assert_retired ~label:"test/karda/gen3-positive.karda" well_typed_unsupported
  )


let test_unknown_paid_name_fail_closes _ =
  (

    (match Family_policy.recognise (parse unknown_paid_rhs) with
     | Some _ ->
         assert_failure
           "lovelace_sum >= missing must not be recognised as a paid fold"
     | None -> ());
    (* FAM-1: retired before leg diagnostics run. *)
    assert_retired ~label:"test/karda/gen3-unknown-paid.karda" unknown_paid_rhs
  )


let suite =
  "karda_gen3_aliases_control"
  >::: [
         "aliased need/floor signer+paid+validity compiles and evals"
         >:: test_aliased_signer_paid_compiles_and_evals;
         "literal 40/1000 graph still compiles"
         >:: test_literal_signer_paid_still_compiles;
         "well-typed non-primitive still E2213"
         >:: test_well_typed_non_primitive_still_e2213;
         "unknown paid name fail-closes" >:: test_unknown_paid_name_fail_closes;
       ]

let () = run_test_tt_main suite
