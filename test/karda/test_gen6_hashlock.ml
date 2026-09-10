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
    − sha256' + validity fail-closes KARD-E2216 (must not drop a leg). *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module Fixture = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

let artifacts_of ~label = function
  | Error message ->
      assert_failure (label ^ ": compile_auto refused: " ^ message)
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

let contains text needle =
  let rec find i =
    i + String.length needle <= String.length text
    && (String.sub text i (String.length needle) = needle || find (i + 1))
  in
  find 0

let parse src =
  match Syntax.parse src with
  | Ok program -> program
  | Error error -> assert_failure (Syntax.string_of_parse_error error)

let catalog_needles =
  [ "fc06"; "htlc"; "hashlock"; "buyer"; "seller"; "fc06_" ]

let uses_catalog_name src =
  let lower = String.lowercase_ascii src in
  List.exists (fun needle -> contains lower needle) catalog_needles

let assert_no_catalog ~label src =
  assert_bool
    (label ^ ": source must not use FC06 catalog names")
    (not (uses_catalog_name src))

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

let spending ?(signatories = []) ?(output_addrs = []) ?(validity_lower = 0) ()
    =
  Fixture.to_script_context_data ~signatories ~output_addrs ~validity_lower
    (Fixture.c01_accept_fixture ())

let with_redeemer_bytes ctx payload =
  match ctx with
  | U.Constr (tag, txinfo :: _redeemer :: script_info :: rest) ->
      U.Constr (tag, txinfo :: U.B payload :: script_info :: rest)
  | _ ->
      assert_failure
        "expected ScriptContext Constr [TxInfo; Redeemer; ScriptInfo]"

let spending_preimage ?(signatories = []) ?(validity_lower = 0) message =
  with_redeemer_bytes
    (spending ~signatories ~validity_lower ())
    (Bytes.of_string message)

let policy = "deadbeef"

let minting ~entries =
  Fixture.to_script_context_data
    ~mint:(Fixture.data_mint_value entries)
    (Fixture.Minting
       {
         currency_symbol = policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let one_token = minting ~entries:[ (policy, [ ("tok", 1) ]) ]
let zero_mint = minting ~entries:[]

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

let assert_sha256_residual ~label arts =
  (match arts.Backend_artifacts.residual_mode with
   | Some Backend_artifacts.Residual -> ()
   | Some mode ->
       assert_failure
         (label ^ ": residual_mode is "
         ^ Backend_artifacts.string_of_residual_mode mode)
   | None -> assert_failure (label ^ ": residual_mode is missing"));
  assert_bool
    (label ^ ": UPLC must hash the redeemer (sha2_256)")
    (contains arts.Backend_artifacts.uplc_text "sha2_256")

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

let compile_hashlock_and_eval ~label src digest =
  assert_no_catalog ~label src;
  assert_sha256_only ~label src digest;
  let arts = artifacts_of ~label (compile_auto ~path:label src) in
  assert_sha256_residual ~label arts;
  assert_accept ~label:(label ^ ": matching preimage") arts
    (spending_preimage secret);
  assert_reject ~label:(label ^ ": wrong message") arts
    (spending_preimage "password");
  assert_reject ~label:(label ^ ": empty preimage") arts (spending_preimage "");
  assert_reject ~label:(label ^ ": hex digest supplied as preimage") arts
    (spending_preimage digest);
  assert_reject ~label:(label ^ ": raw digest supplied as preimage") arts
    (with_redeemer_bytes (spending ())
       (Cabol_common.Sha256.sha256_bytes (Bytes.of_string secret)));
  assert_reject ~label:(label ^ ": spending integer redeemer") arts
    (spending ());
  assert_reject ~label:(label ^ ": minting purpose") arts one_token;
  arts

let test_known_secret_digest _ =
  assert_equal ~printer:(fun s -> s) secret_digest (digest_of secret);
  assert_equal ~printer:string_of_int 64 (String.length secret_digest)

let test_nested_ok_digest_compiles_and_evals _ =
  let src = nested_digest_source secret_digest in
  let _arts =
    compile_hashlock_and_eval ~label:"test/karda/gen6-nested-ok-digest.karda"
      src secret_digest
  in
  ()

let test_direct_sha256_equality_still_compiles _ =
  let src = direct_digest_source secret_digest in
  let _arts =
    compile_hashlock_and_eval ~label:"test/karda/gen6-direct-sha256.karda" src
      secret_digest
  in
  ()

let test_gen5_minted_ok_still_compiles _ =
  assert_no_catalog ~label:"gen6-gen5-mint" gen5_nested_mint;
  (match Family_policy.recognise (parse gen5_nested_mint) with
   | None -> assert_failure "GEN-5 minted/ok must still be recognised"
   | Some legs ->
       assert_bool "GEN-5 minted/ok is mint-one" legs.Family_policy.mints_one;
       assert_equal None legs.Family_policy.sha256);
  let arts =
    artifacts_of ~label:"gen6-gen5-minted-ok"
      (compile_auto ~path:"test/karda/gen6-gen5-minted-ok.karda"
         gen5_nested_mint)
  in
  assert_bool "GEN-5 mint residual still walks mint Value"
    (contains arts.Backend_artifacts.uplc_text "unMapData");
  assert_accept ~label:"one-token mint" arts one_token;
  assert_reject ~label:"zero mint" arts zero_mint;
  assert_reject ~label:"spending purpose" arts
    (spending ~signatories:[ "ben" ] ())

let test_malformed_hex_fail_closes _ =
  let refuse ~label hex =
    match
      compile_auto ~path:("test/karda/gen6-malformed-" ^ label ^ ".karda")
        (malformed_hex_source hex)
    with
    | Ok _ -> assert_failure (label ^ ": malformed hex must fail closed")
    | Error message ->
        assert_bool
          (label ^ ": expected KARD-E2215, got: " ^ message)
          (contains message "KARD-E2215");
        assert_bool (label ^ ": names the offending digest")
          (contains message hex)
  in
  refuse ~label:"non-hex" "zzzzzzzzzzzzzzzzzzzzzzzzzzzzzzzz";
  refuse ~label:"odd" "abc";
  refuse ~label:"short" "deadbeef"

let test_tautology_still_e2213 _ =
  match
    compile_auto ~path:"test/karda/gen6-tautology.karda" tautology_source
  with
  | Ok _ -> assert_failure "well-typed x >= 1 must fail closed"
  | Error message ->
      assert_bool ("library expected KARD-E2213, got: " ^ message)
        (contains message "KARD-E2213");
      assert_bool "library keeps the canonical unsupported message"
        (contains message
           "canonical lowering through Surface.compile_auto is not yet supported")

let test_sha256_plus_validity_fail_closes_e2216 _ =
  let src = mixed_sha256_validity secret_digest in
  assert_no_catalog ~label:"gen6-mixed-validity" src;
  (match Family_policy.recognise (parse src) with
   | None ->
       assert_failure
         "sha256' + validity must be recognised so lowering can refuse \
          (KARD-E2216) rather than drop a leg"
   | Some legs ->
       assert_bool "mixed shape keeps the sha256 leg"
         (legs.Family_policy.sha256 <> None);
       assert_equal ~msg:"mixed shape keeps the validity leg" (Some 1000)
         legs.Family_policy.deadline);
  match
    compile_auto ~path:"test/karda/gen6-sha256-validity.karda" src
  with
  | Error message ->
      assert_bool
        ("mixed sha256+validity must not be generic E2213, got: " ^ message)
        (not
           (contains message
              "canonical lowering through Surface.compile_auto is not yet \
               supported"));
      assert_bool
        ("mixed sha256+validity expected KARD-E2216 / validity bound, got: "
        ^ message)
        (contains message "KARD-E2216"
         || contains message "validity bound is not yet lowered")
  | Ok (outcome : Compile.compile_outcome) -> (
      match outcome.artifacts with
      | None ->
          assert_bool "mixed sha256+validity refused with a diagnostic"
            (Diagnostic.has_error outcome.diagnostics);
          let text =
            String.concat "; "
              (List.map Diagnostic.to_string outcome.diagnostics)
          in
          assert_bool
            ("mixed sha256+validity diagnostic should be E2216, got: " ^ text)
            (contains text "KARD-E2216"
             || contains text "validity bound is not yet lowered")
      | Some arts ->
          assert_reject ~label:"must not ignore validity" arts
            (spending_preimage ~validity_lower:0 secret);
          assert_failure
            "sha256' + validity must fail-close rather than compile a \
             hashlock that drops the validity leg")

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
         "sha256' + validity fail-closes KARD-E2216"
         >:: test_sha256_plus_validity_fail_closes_e2216;
       ]

let () = run_test_tt_main suite
