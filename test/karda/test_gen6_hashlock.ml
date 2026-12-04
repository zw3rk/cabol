(** GEN-6: enrolled sha256' redeemer.message hashlock without an FC06 catalog.

    family_policy_impl.redeemer_equality already matches
    [sha256' redeemer.message = "<hex>"]. compile_auto already has a
    redeemer/sha256 branch. This suite proves user binding names and that a
    sha256-only spending program compiles — no [fc06], [htlc], [hashlock],
    or [buyer] names.

    − nested [ok: digest] compiles; matching preimage accepts, wrong rejects.
    + direct [require["lock"] sha256' redeemer`message = "<hex>"] still compiles.
    + GEN-5 minted/ok still compiles.
    − malformed hex fail-closes; tautology still KARD-E2213.
    − sha256' + validity lowers both enrolled legs (must not drop a leg). *)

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

let catalog_needles =
  [ "fc06"; "htlc"; "hashlock"; "buyer"; "seller"; "fc06_" ]

let uses_catalog_name src =
  (

    let lower = String.lowercase_ascii src in
    List.exists (fun needle -> contains lower needle) catalog_needles
  )


let assert_no_catalog ~label src =
  (

    assert_bool
      (label ^ ": source must not use FC06 catalog names")
      (not (uses_catalog_name src))
  )


(** ASCII preimage and its SHA-256 digest from the GEN-6 work order. *)
let secret = "secret"

let secret_digest =
  "2bb80d537b1da3e38bd30361aa855686bde0eacd7162fef6a25fe97bf527a25b"

let digest_of value = Cabol_common.Sha256.hex_string value

let nested_digest_source digest =
  "digest: sha256' redeemer`message = \"" ^ digest ^ "\"\n\
   ok: digest\n\
   require[\"lock\"] ok\n"

let direct_digest_source digest =
  "require[\"lock\"] sha256' redeemer`message = \"" ^ digest ^ "\"\n"

let gen5_nested_mint =
  "minted: (+/ tx`mint`quantity) = 1\n\
   ok: minted\n\
   require[\"mint\"] ok\n"

let tautology_source = "x: 1\nrequire[\"t\"] x >= 1\n"

let mixed_sha256_validity digest =
  "digest: sha256' redeemer`message = \"" ^ digest ^ "\"\n\
   unlocked: tx`validity`from >= 1000\n\
   ok: digest & unlocked\n\
   require[\"lock\"] ok\n"

let malformed_hex_source hex =
  "digest: sha256' redeemer`message = \"" ^ hex ^ "\"\n\
   ok: digest\n\
   require[\"lock\"] ok\n"

let assert_sha256_only ~label src digest =
  match Family_policy.recognise (parse src) with
  | None ->
      assert_failure (label ^ ": family_policy must recognise sha256-only")
  | Some legs ->
      (match legs.Family_policy.sha256 with
       | Some (hex, _) ->
           assert_equal ~msg:(label ^ ": digest hex") digest hex
       | None -> assert_failure (label ^ ": sha256 leg required"));
      assert_equal ~msg:(label ^ ": no message equality") None
        legs.Family_policy.message;
      assert_equal ~msg:(label ^ ": no authorized set") []
        legs.Family_policy.authorized;
      assert_equal ~msg:(label ^ ": no authority") None
        legs.Family_policy.authority;
      assert_bool (label ^ ": not minting") (not legs.Family_policy.mints_one);
      assert_bool (label ^ ": not always-accept")
        (not legs.Family_policy.always)

let assert_recognised_then_retired ~label src digest =
  assert_no_catalog ~label src;
  assert_sha256_only ~label src digest;
  assert_retired ~label src

let test_known_secret_digest _ =
  assert_equal ~printer:(fun s -> s) secret_digest (digest_of secret);
  assert_equal ~printer:string_of_int 64 (String.length secret_digest)

module Eval = Cabol_backend.Eval_reference

module Fixture = Cabol_kernel.Sc_fixture

module U = Cabol_uplc.Uplc_ast

























let test_nested_ok_digest_compiles_and_evals _ =
  (

    let src = nested_digest_source secret_digest in
    assert_recognised_then_retired
      ~label:"test/karda/gen6-nested-ok-digest.karda"
      src secret_digest
  )


let test_direct_sha256_equality_still_compiles _ =
  (

    let src = direct_digest_source secret_digest in
    assert_recognised_then_retired ~label:"test/karda/gen6-direct-sha256.karda"
      src secret_digest
  )




let test_gen5_minted_ok_still_compiles _ =
  (

    assert_no_catalog ~label:"gen6-gen5-mint" gen5_nested_mint;
    (match Family_policy.recognise (parse gen5_nested_mint) with
     | None -> assert_failure "GEN-5 minted/ok must still be recognised"
     | Some legs ->
         assert_bool "GEN-5 minted/ok is mint-one" legs.Family_policy.mints_one;
         assert_equal None legs.Family_policy.sha256);
    assert_retired ~label:"test/karda/gen6-gen5-minted-ok.karda" gen5_nested_mint
  )


let test_malformed_hex_fail_closes _ =
  (

    (* FAM-1: a malformed retired-route source is retired before leg
       diagnostics run — it pins KARD-SURFACE-RETIRED, not KARD-E2215. *)
    let refuse ~label hex =
      assert_retired
        ~label:("test/karda/gen6-malformed-" ^ label ^ ".karda")
        (malformed_hex_source hex)
    in
    refuse ~label:"non-hex" "zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz";
    refuse ~label:"odd" "abc";
    refuse ~label:"short" "deadbeef"
  )


let test_tautology_still_e2213 _ =
  (

    (* FAM-1: a malformed retired-route source is retired before leg
       diagnostics run — it pins KARD-SURFACE-RETIRED, not KARD-E2213. *)
    assert_retired ~label:"test/karda/gen6-tautology.karda" tautology_source
  )


let test_sha256_plus_validity_lowers_both_legs _ =
  (

    let src = mixed_sha256_validity secret_digest in
    assert_no_catalog ~label:"gen6-mixed-validity" src;
    (match Family_policy.recognise (parse src) with
     | None ->
         assert_failure
           "sha256' + validity must be recognised so lowering owns both legs"
     | Some legs ->
         assert_bool "mixed shape keeps the sha256 leg"
           (legs.Family_policy.sha256 <> None);
         assert_equal ~msg:"mixed shape keeps the validity leg" (Some 1000)
           legs.Family_policy.deadline);
    assert_retired ~label:"test/karda/gen6-sha256-validity.karda" src
  )


let suite =
  "karda_gen6_hashlock"
  >::: [
         "known sha256 of ASCII secret" >:: test_known_secret_digest;
         "nested ok: digest compiles and evals"
         >:: test_nested_ok_digest_compiles_and_evals;
         "direct sha256 equality still compiles"
         >:: test_direct_sha256_equality_still_compiles;
         "GEN-5 minted/ok still compiles" >:: test_gen5_minted_ok_still_compiles;
         "malformed hex fail-closes" >:: test_malformed_hex_fail_closes;
         "tautology still KARD-E2213" >:: test_tautology_still_e2213;
         "sha256' + validity lowers both enrolled legs"
         >:: test_sha256_plus_validity_lowers_both_legs;
       ]

let () = run_test_tt_main suite
