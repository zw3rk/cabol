(** GEN-7: enrolled [|/] authority-spent without an FC04 catalog.

    Karda has no purpose keyword. [family_policy_impl.authority_spent]
    already matches [|/ (tx.inputs.txid = t & tx.inputs.index = i)]. This
    suite proves user binding names and that an authority-only minting
    program compiles — no [fc04], [oneshot], or [nft] names.

    − nested [spent] then [ok: spent] compiles to the minting residual;
      matching authority input accepts, missing input / spending purpose
      reject.
    + direct [require["auth"] |/ (...)] still compiles.
    + GEN-5 minted/ok still compiles.
    − mixed spending signer + authority fail-closes (must not drop
      authority). Tautology still KARD-E2213. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module Fixture = Cabol_kernel.Sc_fixture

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


(** FAM-1: the sources below drive the retired canonical array route, so
    each now refuses with KARD-SURFACE-RETIRED. *)
let assert_retired ~label src =
  if !Surface.retirement_enabled then
    match compile_auto ~path:label src with
    | Ok _ -> assert_failure (label ^ ": retired route must not compile")
    | Error message ->
        assert_bool (label ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains message "KARD-SURFACE-RETIRED");
        assert_bool
          (label ^ ": expected canonical-array phrase, got: " ^ message)
          (contains message "retired canonical array route")
  else
    (* Retirement OFF: the older route runs as on main — it compiles, or
       refuses with its legacy diagnostic, but never retires. *)
    (match compile_auto ~path:label src with
    | Ok _ -> ()
    | Error message ->
        assert_bool
          (label
         ^ ": older route must refuse with its legacy diagnostic (not retirement) with retirement OFF, got: "
          ^ message)
          (not (contains message "KARD-SURFACE-RETIRED")))

let parse src =
  match Syntax.parse src with
  | Ok program -> program
  | Error error -> assert_failure (Syntax.string_of_parse_error error)

let catalog_needles = [ "fc04"; "oneshot"; "one-shot"; "nft"; "fc04_" ]

let uses_catalog_name src =
  if !Surface.retirement_enabled then (

    let lower = String.lowercase_ascii src in
    List.exists (fun needle -> contains lower needle) catalog_needles
  ) else (

    let lower = String.lowercase_ascii src in
    List.exists (fun needle -> contains lower needle) catalog_needles
  )


let assert_no_catalog ~label src =
  if !Surface.retirement_enabled then (

    assert_bool
      (label ^ ": source must not use FC04 catalog names")
      (not (uses_catalog_name src))
  ) else (

    assert_bool
      (label ^ ": source must not use FC04 catalog names")
      (not (uses_catalog_name src))
  )


let authority_txid_hex = String.make 64 '1'

(** FAM-1 note: the decoded-txid fixture is gone with the retired
    compile-and-eval vectors; the hex literal stays in the sources. *)

let nested_spent_source =
  "spent: |/ (tx`inputs`txid = \"" ^ authority_txid_hex
  ^ "\" & tx`inputs`index = 0)\n\
     ok: spent\n\
     require[\"auth\"] ok\n"

let direct_spent_source =
  "require[\"auth\"] |/ (tx`inputs`txid = \"" ^ authority_txid_hex
  ^ "\" & tx`inputs`index = 0)\n"

let gen5_nested_mint =
  "minted: (+/ tx`mint`quantity) = 1\n\
   ok: minted\n\
   require[\"mint\"] ok\n"

let mixed_spending_authority =
  "keys: [\"ben\"]\n\
   approved: keys in tx`signatories\n\
   bits: int' approved\n\
   total: +/ bits\n\
   signer_ok: total >= 1\n\
   spent: |/ (tx`inputs`txid = \"" ^ authority_txid_hex
  ^ "\" & tx`inputs`index = 0)\n\
     ok: signer_ok & spent\n\
     require[\"mixed\"] ok\n"

let tautology_source = "x: 1\nrequire[\"t\"] x >= 1\n"

let spending ?(signatories = []) ?(output_addrs = []) ?(validity_lower = 0) ()
    =
  Fixture.to_script_context_data ~signatories ~output_addrs ~validity_lower
    (Fixture.c01_accept_fixture ())

(** FAM-1 note: the eval fixtures and residual assertions that drove the
    retired compile-and-eval vectors are gone; the sources above are what
    the refusal assertions pin. *)

let assert_authority_only ~label src =
  match Family_policy.recognise (parse src) with
  | None ->
      assert_failure
        (label ^ ": family_policy must recognise |/ authority-spent")
  | Some legs ->
      (match legs.Family_policy.authority with
       | Some (txid, index, _) ->
           assert_equal ~msg:(label ^ ": authority TxId") authority_txid_hex
             txid;
           assert_equal ~msg:(label ^ ": authority index") 0 index
       | None -> assert_failure (label ^ ": authority leg required"));
      assert_bool (label ^ ": not mint-one") (not legs.Family_policy.mints_one);
      assert_equal ~msg:(label ^ ": no authorized set") []
        legs.Family_policy.authorized;
      assert_equal ~msg:(label ^ ": no sha256") None legs.Family_policy.sha256;
      assert_bool (label ^ ": not always-accept")
        (not legs.Family_policy.always)

let eval arts ctx = Eval.evaluate_validator_with_data arts ctx

let assert_reject ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected reject, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_failure outcome)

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

let decode_hex hex =
  match Residual_line_dsl.decode_hex hex with
  | Some bytes -> Bytes.to_string bytes
  | None -> assert_failure ("bad hex " ^ hex)

let authority_txid = decode_hex authority_txid_hex

let policy = "deadbeef"

let minting ~entries ~input_refs =
  Fixture.to_script_context_data
    ~mint:(Fixture.data_mint_value entries)
    ~input_refs
    (Fixture.Minting
       {
         currency_symbol = policy;
         redeemer_int = 0;
         lovelace_have = 0;
         lovelace_need = 0;
       })

let matching_authority =
  minting ~entries:[ (policy, [ ("tok", 1) ]) ]
    ~input_refs:[ (authority_txid, 0) ]

let matching_authority_zero_mint =
  minting ~entries:[] ~input_refs:[ (authority_txid, 0) ]

let missing_authority =
  minting ~entries:[ (policy, [ ("tok", 1) ]) ] ~input_refs:[]

let wrong_index =
  minting ~entries:[ (policy, [ ("tok", 1) ]) ]
    ~input_refs:[ (authority_txid, 1) ]

let wrong_txid =
  minting ~entries:[ (policy, [ ("tok", 1) ]) ]
    ~input_refs:[ (decode_hex (String.make 64 '2'), 0) ]

let assert_accept ~label arts ctx =
  let outcome = eval arts ctx in
  assert_bool
    (Printf.sprintf "%s: expected accept, got %s" label
       (Eval.string_of_outcome outcome))
    (Eval.is_unit_success outcome)

let assert_minting_residual ~label arts =
  (match arts.Backend_artifacts.residual_mode with
   | Some Backend_artifacts.Residual -> ()
   | Some mode ->
       assert_failure
         (label ^ ": residual_mode is "
         ^ Backend_artifacts.string_of_residual_mode mode)
   | None -> assert_failure (label ^ ": residual_mode is missing"));
  assert_bool
    (label ^ ": UPLC must embed the 64-hex authority TxId")
    (contains arts.Backend_artifacts.uplc_text authority_txid_hex);
  assert_bool
    (label ^ ": UPLC must walk ScriptContext Constr data")
    (contains arts.Backend_artifacts.uplc_text "unConstrData")

let compile_authority_and_eval ~label src =
  assert_no_catalog ~label src;
  assert_authority_only ~label src;
  let arts = artifacts_of ~label (compile_auto ~path:label src) in
  assert_minting_residual ~label arts;
  assert_accept ~label:(label ^ ": matching authority input") arts
    matching_authority;
  assert_accept
    ~label:(label ^ ": matching authority still accepts with zero mint")
    arts matching_authority_zero_mint;
  assert_reject ~label:(label ^ ": missing authority input") arts
    missing_authority;
  assert_reject ~label:(label ^ ": wrong authority index") arts wrong_index;
  assert_reject ~label:(label ^ ": wrong authority txid") arts wrong_txid;
  assert_reject ~label:(label ^ ": spending purpose") arts
    (spending ~signatories:[ "ben" ] ());
  arts

let test_nested_ok_spent_compiles_and_evals _ =
  if !Surface.retirement_enabled then (

    assert_no_catalog ~label:"gen7-nested-ok" nested_spent_source;
    assert_authority_only ~label:"gen7-nested-ok" nested_spent_source;
    assert_retired ~label:"test/karda/gen7-nested-ok-spent.karda"
      nested_spent_source
  ) else (

    let _arts =
      compile_authority_and_eval ~label:"test/karda/gen7-nested-ok-spent.karda"
        nested_spent_source
    in
    ()
  )


let test_direct_any_require_still_compiles _ =
  if !Surface.retirement_enabled then (

    assert_no_catalog ~label:"gen7-direct" direct_spent_source;
    assert_authority_only ~label:"gen7-direct" direct_spent_source;
    assert_retired ~label:"test/karda/gen7-direct-spent.karda"
      direct_spent_source
  ) else (

    let _arts =
      compile_authority_and_eval ~label:"test/karda/gen7-direct-spent.karda"
        direct_spent_source
    in
    ()
  )


let one_token_no_inputs =
  minting ~entries:[ (policy, [ ("tok", 1) ]) ] ~input_refs:[]

let test_gen5_minted_ok_still_compiles _ =
  if !Surface.retirement_enabled then (

    assert_no_catalog ~label:"gen7-gen5-mint" gen5_nested_mint;
    (match Family_policy.recognise (parse gen5_nested_mint) with
     | None -> assert_failure "GEN-5 minted/ok must still be recognised"
     | Some legs ->
         assert_bool "GEN-5 minted/ok is mint-one" legs.Family_policy.mints_one;
         assert_equal None legs.Family_policy.authority);
    assert_retired ~label:"test/karda/gen7-gen5-minted-ok.karda"
      gen5_nested_mint
  ) else (

    assert_no_catalog ~label:"gen7-gen5-mint" gen5_nested_mint;
    (match Family_policy.recognise (parse gen5_nested_mint) with
     | None -> assert_failure "GEN-5 minted/ok must still be recognised"
     | Some legs ->
         assert_bool "GEN-5 minted/ok is mint-one" legs.Family_policy.mints_one;
         assert_equal None legs.Family_policy.authority);
    let arts =
      artifacts_of ~label:"gen7-gen5-minted-ok"
        (compile_auto ~path:"test/karda/gen7-gen5-minted-ok.karda"
           gen5_nested_mint)
    in
    assert_bool "GEN-5 mint residual still walks mint Value"
      (contains arts.Backend_artifacts.uplc_text "unMapData");
    assert_accept ~label:"one-token mint" arts one_token_no_inputs;
    assert_reject ~label:"zero mint" arts
      (minting ~entries:[] ~input_refs:[]);
    assert_reject ~label:"spending purpose" arts
      (spending ~signatories:[ "ben" ] ())
  )


let test_mixed_spending_authority_fail_closes _ =
  if !Surface.retirement_enabled then (

    assert_no_catalog ~label:"gen7-mixed" mixed_spending_authority;
    assert_equal
      ~msg:"mixed signer+authority is not a family minting-only shape" None
      (Family_policy.recognise (parse mixed_spending_authority));
    match
      compile_auto ~path:"test/karda/gen7-mixed-spending-authority.karda"
        mixed_spending_authority
    with
    | Error message ->
        assert_bool
          ("mixed spending+authority must fail closed, got: " ^ message)
          (message <> "")
    | Ok (outcome : Compile.compile_outcome) -> (
        match outcome.artifacts with
        | None ->
            assert_bool "mixed spending+authority refused with a diagnostic"
              (Diagnostic.has_error outcome.diagnostics)
        | Some arts ->
            (* Must not be a spending residual that dropped the authority
               leg: a signed spending context with no matching input must
               not accept. *)
            assert_reject ~label:"mixed must not ignore authority" arts
              (spending ~signatories:[ "ben" ] ());
            assert_failure
              "mixed spending+authority must fail-close rather than compile \
               a spending residual that ignores authority")
  ) else (

    assert_no_catalog ~label:"gen7-mixed" mixed_spending_authority;
    assert_equal
      ~msg:"mixed signer+authority is not a family minting-only shape" None
      (Family_policy.recognise (parse mixed_spending_authority));
    match
      compile_auto ~path:"test/karda/gen7-mixed-spending-authority.karda"
        mixed_spending_authority
    with
    | Error message ->
        assert_bool
          ("mixed spending+authority must fail closed, got: " ^ message)
          (message <> "")
    | Ok (outcome : Compile.compile_outcome) -> (
        match outcome.artifacts with
        | None ->
            assert_bool "mixed spending+authority refused with a diagnostic"
              (Diagnostic.has_error outcome.diagnostics)
        | Some arts ->
            (* Must not be a spending residual that dropped the authority
               leg: a signed spending context with no matching input must
               not accept. *)
            assert_reject ~label:"mixed must not ignore authority" arts
              (spending ~signatories:[ "ben" ] ());
            assert_failure
              "mixed spending+authority must fail-close rather than compile \
               a spending residual that ignores authority")
  )


let test_tautology_still_e2213 _ =
  if !Surface.retirement_enabled then (

    assert_retired ~label:"test/karda/gen7-tautology.karda" tautology_source
  ) else (

    match
      compile_auto ~path:"test/karda/gen7-tautology.karda" tautology_source
    with
    | Ok _ -> assert_failure "well-typed x >= 1 must fail closed"
    | Error message ->
        assert_bool ("library expected KARD-E2213, got: " ^ message)
          (contains message "KARD-E2213");
        assert_bool "library keeps the canonical unsupported message"
          (contains message
             "canonical lowering through Surface.compile_auto is not yet supported")
  )


let suite =
  "karda_gen7_purposes"
  >::: [
         "nested ok: spent compiles and evals"
         >:: test_nested_ok_spent_compiles_and_evals;
         "direct |/ require still compiles"
         >:: test_direct_any_require_still_compiles;
         "GEN-5 minted/ok still compiles" >:: test_gen5_minted_ok_still_compiles;
         "mixed spending+authority fail-closes"
         >:: test_mixed_spending_authority_fail_closes;
         "tautology still KARD-E2213" >:: test_tautology_still_e2213;
       ]

let () = run_test_tt_main suite
