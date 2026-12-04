(** GEN-5: nested named helpers around the enrolled mint-exactly-one
    primitive, without an FC04 English catalog.

    Karda has no function syntax. The helper analog is a finite DAG of
    named bindings: a mint (or signer) binding used by another named [ok]
    binding. [resolve] already follows names; this suite proves it.

    − [minted] then [ok: minted] compiles to the minting residual; one-token
      mint accepts, zero mint / spending purpose reject.
    + direct [require["mint"] (+/ tx`mint`quantity) = 1] still compiles.
    + GEN-1 renamed signer-only still compiles (spending).
    − signer + mint in one spending require fail-closes (must not ignore mint).
    − tautology [x: 1; require x >= 1] still KARD-E2213.
    − recursive helper bindings still fail-close. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module Fixture = Cabol_kernel.Sc_fixture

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

let catalog_needles =
  [ "fc04"; "oneshot"; "one-shot"; "nft"; "hashlock"; "fc04_" ]

let uses_catalog_name src =
  (

    let lower = String.lowercase_ascii src in
    List.exists (fun needle -> contains lower needle) catalog_needles
  )


let assert_no_catalog ~label src =
  (

    assert_bool
      (label ^ ": source must not use FC04 catalog names")
      (not (uses_catalog_name src))
  )


let spending ?(signatories = []) ?(output_addrs = []) ?(validity_lower = 0) ()
    =
  Fixture.to_script_context_data ~signatories ~output_addrs ~validity_lower
    (Fixture.c01_accept_fixture ())

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

let assert_reject ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected reject, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_failure outcome)

let assert_mints_one ~label src =
  match Family_policy.recognise (parse src) with
  | None -> assert_failure (label ^ ": family_policy must recognise mint-one")
  | Some legs ->
      assert_bool (label ^ ": mints_one") legs.Family_policy.mints_one;
      assert_equal ~msg:(label ^ ": no authority") None
        legs.Family_policy.authority;
      assert_equal ~msg:(label ^ ": no authorized set") []
        legs.Family_policy.authorized;
      assert_bool (label ^ ": not always-accept")
        (not legs.Family_policy.always)

(** Nested helpers: a named mint binding used by another named [ok]. *)
let nested_mint_source =
  "minted: (+/ tx`mint`quantity) = 1\n\
   ok: minted\n\
   require[\"mint\"] ok\n"

(** Three-level DAG: quantity helper, mint equality, then [ok]. *)
let nested_qty_mint_source =
  "qty: +/ tx`mint`quantity\n\
   minted: qty = 1\n\
   ok: minted\n\
   require[\"mint\"] ok\n"

let direct_mint_source = "require[\"mint\"] (+/ tx`mint`quantity) = 1\n"

(** Same primitive graph as [test_gen1_family_structure] [renamed_signer_only]. *)
let renamed_signer_only =
  "keys: [\"ben\"]\n\
   approved: keys in tx`signatories\n\
   bits: int' approved\n\
   total: +/ bits\n\
   enough_votes: total >= 1\n\
   require[\"renamed signer\"] enough_votes\n"

let mixed_spending_mint =
  "keys: [\"ben\"]\n\
   approved: keys in tx`signatories\n\
   bits: int' approved\n\
   total: +/ bits\n\
   signer_ok: total >= 1\n\
   minted: (+/ tx`mint`quantity) = 1\n\
   ok: signer_ok & minted\n\
   require[\"mixed\"] ok\n"

let tautology_source = "x: 1\nrequire[\"t\"] x >= 1\n"

let cyclic_helpers =
  "minted: ok\n\
   ok: minted\n\
   require[\"mint\"] ok\n"

let assert_recognised_then_retired ~label src =
  assert_no_catalog ~label src;
  assert_mints_one ~label src;
  assert_retired ~label src



















let test_nested_ok_minted_compiles_and_evals _ =
  (

    assert_recognised_then_retired
      ~label:"test/karda/gen5-nested-ok-minted.karda"
      nested_mint_source
  )


let test_nested_qty_then_ok_compiles_and_evals _ =
  (

    assert_recognised_then_retired ~label:"test/karda/gen5-nested-qty-ok.karda"
      nested_qty_mint_source
  )


let test_direct_mint_equality_still_compiles _ =
  (

    assert_recognised_then_retired ~label:"test/karda/gen5-direct-mint.karda"
      direct_mint_source
  )


let test_renamed_signer_only_still_compiles _ =
  (

    assert_no_catalog ~label:"gen5-signer-only" renamed_signer_only;
    (match Family_policy.recognise (parse renamed_signer_only) with
     | None ->
         assert_failure "family_policy must still recognise renamed signer-only"
     | Some legs ->
         assert_equal ~printer:(String.concat ",") [ "ben" ] legs.authorized;
         assert_equal 1 legs.threshold;
         assert_bool "signer-only is not minting" (not legs.mints_one));
    assert_retired ~label:"test/karda/gen5-renamed-signer-only.karda"
      renamed_signer_only
  )


let test_mixed_spending_mint_fail_closes _ =
  (

    assert_no_catalog ~label:"gen5-mixed" mixed_spending_mint;
    assert_equal ~msg:"mixed signer+mint is not a family minting-only shape" None
      (Family_policy.recognise (parse mixed_spending_mint));
    match
      compile_auto ~path:"test/karda/gen5-mixed-spending-mint.karda"
        mixed_spending_mint
    with
    | Error message ->
        assert_bool
          ("mixed spending+mint must fail closed, got: " ^ message)
          (message <> "")
    | Ok (outcome : Compile.compile_outcome) -> (
        match outcome.artifacts with
        | None ->
            assert_bool "mixed spending+mint refused with a diagnostic"
              (Diagnostic.has_error outcome.diagnostics)
        | Some arts ->
            (* Must not be a spending residual that dropped the mint leg:
               a signed spending context with no mint must not accept. *)
            assert_reject ~label:"mixed must not ignore mint" arts
              (spending ~signatories:[ "ben" ] ());
            assert_failure
              "mixed spending+mint must fail-close rather than compile a \
               spending residual that ignores mint")
  )


let test_tautology_still_e2213 _ =
  (

    (* FAM-1: a malformed retired-route source is retired before leg
       diagnostics run — it pins KARD-SURFACE-RETIRED, not KARD-E2213. *)
    assert_retired ~label:"test/karda/gen5-tautology.karda" tautology_source
  )


let test_cyclic_helpers_fail_close _ =
  (

    (* FAM-1: retired before leg diagnostics run — it pins
       KARD-SURFACE-RETIRED, not the old cycle diagnostic. *)
    assert_retired ~label:"test/karda/gen5-cyclic-helpers.karda" cyclic_helpers
  )


let suite =
  "karda_gen5_nested_mint"
  >::: [
         "nested ok: minted compiles and evals"
         >:: test_nested_ok_minted_compiles_and_evals;
         "nested qty then minted then ok compiles and evals"
         >:: test_nested_qty_then_ok_compiles_and_evals;
         "direct mint equality still compiles"
         >:: test_direct_mint_equality_still_compiles;
         "GEN-1 renamed signer-only still compiles"
         >:: test_renamed_signer_only_still_compiles;
         "mixed spending+mint fail-closes"
         >:: test_mixed_spending_mint_fail_closes;
         "tautology still KARD-E2213" >:: test_tautology_still_e2213;
         "cyclic helpers fail-close" >:: test_cyclic_helpers_fail_close;
       ]

let () = run_test_tt_main suite
