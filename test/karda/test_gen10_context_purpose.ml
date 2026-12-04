(** GEN-10: one-line [purpose:] header on the canonical array surface.

    Karda minting is inferred from mint/authority legs (GEN-5/7).
    [require_always_accept] without a header is Spending always-accept.
    GEN-10 adds a small purpose spelling, not a flagship name:

    {[
    purpose: certifying
    require_always_accept["ok"]
    ]}

    Values are the six Plutus V3 purposes. Unknown purpose fail-closes
    located. [fc00] / [purpose: fc05] are not purposes.

    − certifying always-accept compiles and purpose-gates.
    + proposing (and minting + mint-exactly-one) still compile.
    + GEN-5 minted/ok and GEN-7 nested spent still compile.
    − mixed spending signer + authority fail-closes.
    − [purpose: spending] + mint still fail-closes (must not drop a leg).
    − tautology still KARD-E2213; unknown [purpose: wat] errors. *)

open OUnit2
open Cabol_backend
open Cabol_karda

module Eval = Eval_reference
module Fixture = Cabol_kernel.Sc_fixture
module Purpose = Cabol_kernel.Script_context

let compile_auto ~path src =
  try Ok (Surface.compile_auto ~path src) with
  | Invalid_argument message -> Error message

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
  [ "fc00"; "fc04"; "fc05"; "oneshot"; "one-shot"; "nft"; "fc04_"; "fc05_" ]

let uses_catalog_name src =
  let lower = String.lowercase_ascii src in
  List.exists (fun needle -> contains lower needle) catalog_needles

let assert_no_catalog ~label src =
  (

    assert_bool
      (label ^ ": source must not use FC00/FC04/FC05 catalog names as purpose")
      (not (uses_catalog_name src))
  )


(** FAM-1: every non-locked Karda route is retired. A retired source must not
    compile: [compile_auto] raises [Invalid_argument] whose message carries
    the KARD-SURFACE-RETIRED refusal naming the retired shape and the locked
    forward surface. *)
let assert_retired ?shape ~path src =
  (

    match compile_auto ~path src with
    | Ok _ -> assert_failure (path ^ ": retired route must not compile")
    | Error message ->
        assert_bool (path ^ ": expected KARD-SURFACE-RETIRED, got: " ^ message)
          (contains message "KARD-SURFACE-RETIRED");
        (match shape with
        | None -> ()
        | Some phrase ->
            assert_bool
              (path ^ ": retirement names the retired shape (" ^ phrase ^ "): "
             ^ message)
              (contains message phrase))
  )

let authority_txid_hex = String.make 64 '1'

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

let always_accept_source ~purpose message =
  Printf.sprintf "purpose: %s\nrequire_always_accept[\"%s\"]\n" purpose message

let gen5_nested_mint =
  "minted: (+/ tx`mint`quantity) = 1\n\
   ok: minted\n\
   require[\"mint\"] ok\n"

let gen7_nested_spent =
  "spent: |/ (tx`inputs`txid = \"" ^ authority_txid_hex
  ^ "\" & tx`inputs`index = 0)\n\
     ok: spent\n\
     require[\"auth\"] ok\n"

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

let purpose_minting_exactly_one =
  "purpose: minting\n" ^ gen5_nested_mint

let purpose_spending_plus_mint =
  "purpose: spending\n" ^ gen5_nested_mint

let assert_always_recognised ~label src =
  match Family_policy.recognise (parse src) with
  | None ->
      assert_failure (label ^ ": family_policy must recognise always-accept")
  | Some legs ->
      assert_bool (label ^ ": always-accept") legs.Family_policy.always;
      assert_bool (label ^ ": not mint-one") (not legs.Family_policy.mints_one);
      assert_equal ~msg:(label ^ ": no authority") None
        legs.Family_policy.authority

module U = Cabol_uplc.Uplc_ast

module Pv3 = Cabol_common.Plutus_v3

module Arts = Backend_artifacts



















(* Lane 48r3 B2/B3: the shared payload gate proves ledger ProposalProcedure
   shapes (Constr 0 [deposit:int, Credential, GovernanceAction]). The old
   2-field dummy is not ledger-buildable and must reject. *)













let compile_purpose_always ~label ~purpose_kw selected =
  (

    let src = always_accept_source ~purpose:purpose_kw "ok" in
    assert_no_catalog ~label src;
    assert_always_recognised ~label src;
    (match Syntax.declared_purpose (parse src) with
     | Some (declared, _) ->
         assert_bool
           (label ^ ": parsed purpose is " ^ purpose_kw)
           (Purpose.purpose_equal declared selected)
     | None -> assert_failure (label ^ ": purpose header must parse"));
    (* FAM-1: the [purpose:] header is retired; the purpose now comes from the
       combinator on the locked surface. *)
    assert_retired ~shape:"purpose: header is retired" ~path:label src

  (* − purpose: certifying + require_always_accept compiles; matching
     Certifying accepts; Spending (and every other purpose) rejects. *)
  )

let test_certifying_always_accept_purpose_gate _ =
  (

    let _arts =
      compile_purpose_always ~label:"test/karda/gen10-certifying.karda"
        ~purpose_kw:"certifying" Purpose.Certifying
    in
    ()

  (* + purpose: proposing (and voting/rewarding) same. *)
  )

let test_proposing_always_accept_purpose_gate _ =
  (

    let _arts =
      compile_purpose_always ~label:"test/karda/gen10-proposing.karda"
        ~purpose_kw:"proposing" Purpose.Proposing
    in
    ()
  )


let test_voting_always_accept_purpose_gate _ =
  (

    let _arts =
      compile_purpose_always ~label:"test/karda/gen10-voting.karda"
        ~purpose_kw:"voting" Purpose.Voting
    in
    ()
  )


let test_rewarding_always_accept_purpose_gate _ =
  (

    let _arts =
      compile_purpose_always ~label:"test/karda/gen10-rewarding.karda"
        ~purpose_kw:"rewarding" Purpose.Rewarding
    in
    ()

  (* Headerless require_always_accept stays Spending always-accept. *)
  )

let test_headerless_always_accept_stays_spending _ =
  (

    let src = "require_always_accept[\"ok\"]\n" in
    assert_no_catalog ~label:"gen10-headerless" src;
    assert_always_recognised ~label:"gen10-headerless" src;
    assert_equal None (Syntax.declared_purpose (parse src));
    (* FAM-1: the headerless canonical array surface is retired. *)
    assert_retired ~shape:"retired canonical array route"
      ~path:"test/karda/gen10-headerless.karda" src

  (* purpose: spending + always-accept is the same Spending gate. *)
  )

let test_explicit_spending_always_accept _ =
  (

    let _arts =
      compile_purpose_always ~label:"test/karda/gen10-spending.karda"
        ~purpose_kw:"spending" Purpose.Spending
    in
    ()

  (* + purpose: minting + mint-exactly-one still compiles (GEN-5). *)
  )





let test_purpose_minting_exactly_one_compiles _ =
  (

    assert_no_catalog ~label:"gen10-mint-header" purpose_minting_exactly_one;
    (match Family_policy.recognise (parse purpose_minting_exactly_one) with
     | None -> assert_failure "purpose: minting + mint-one must be recognised"
     | Some legs ->
         assert_bool "mints_one" legs.Family_policy.mints_one;
         assert_bool "not always-accept" (not legs.Family_policy.always));
    (* FAM-1: the [purpose:] header retires before the mint leg runs. *)
    assert_retired ~shape:"purpose: header is retired"
      ~path:"test/karda/gen10-minting-exactly-one.karda" purpose_minting_exactly_one

  (* + GEN-5 minted/ok still compiles (no header; inference). *)
  )

let test_gen5_minted_ok_still_compiles _ =
  (

    assert_no_catalog ~label:"gen10-gen5" gen5_nested_mint;
    (match Family_policy.recognise (parse gen5_nested_mint) with
     | None -> assert_failure "GEN-5 minted/ok must still be recognised"
     | Some legs ->
         assert_bool "GEN-5 minted/ok is mint-one" legs.Family_policy.mints_one;
         assert_equal None (Syntax.declared_purpose (parse gen5_nested_mint)));
    (* FAM-1: GEN-5 minted/ok is retired with the canonical array route. *)
    assert_retired ~shape:"retired canonical array route"
      ~path:"test/karda/gen10-gen5-minted-ok.karda" gen5_nested_mint

  (* + GEN-7 nested spent still compiles (no header; inference). *)
  )







let test_gen7_nested_spent_still_compiles _ =
  (

    assert_no_catalog ~label:"gen10-gen7" gen7_nested_spent;
    (match Family_policy.recognise (parse gen7_nested_spent) with
     | None -> assert_failure "GEN-7 nested spent must still be recognised"
     | Some legs -> (
         match legs.Family_policy.authority with
         | Some (txid, index, _) ->
             assert_equal authority_txid_hex txid;
             assert_equal 0 index
         | None -> assert_failure "authority leg required"));
    (* FAM-1: GEN-7 nested spent is retired with the canonical array route. *)
    assert_retired ~shape:"retired canonical array route"
      ~path:"test/karda/gen10-gen7-nested-spent.karda" gen7_nested_spent

  (* − mixed spending signer + authority fail-closes (GEN-7). *)
  )

let test_mixed_spending_authority_fail_closes _ =
  (

    assert_no_catalog ~label:"gen10-mixed-auth" mixed_spending_authority;
    assert_equal
      ~msg:"mixed signer+authority is not a family minting-only shape" None
      (Family_policy.recognise (parse mixed_spending_authority));
    match
      compile_auto ~path:"test/karda/gen10-mixed-spending-authority.karda"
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
            assert_reject ~label:"mixed must not ignore authority" arts
              (spending ~signatories:[ "ben" ] ());
            assert_failure
              "mixed spending+authority must fail-close rather than compile \
               a spending residual that ignores authority")

  (* − purpose: spending + mint-exactly-one fail-closes (must not drop a leg). *)
  )

let test_purpose_spending_plus_mint_fail_closes _ =
  (

    assert_no_catalog ~label:"gen10-spend-mint" purpose_spending_plus_mint;
    match
      compile_auto ~path:"test/karda/gen10-purpose-spending-mint.karda"
        purpose_spending_plus_mint
    with
    | Error message ->
        assert_bool
          ("purpose: spending + mint must fail closed, got: " ^ message)
          (contains message "KARD-E2216" || message <> "")
    | Ok (outcome : Compile.compile_outcome) -> (
        match outcome.artifacts with
        | None ->
            assert_bool "purpose: spending + mint refused with a diagnostic"
              (Diagnostic.has_error outcome.diagnostics)
        | Some arts ->
            assert_reject ~label:"must not drop mint under spending purpose" arts
              (spending ~signatories:[ "ben" ] ());
            assert_failure
              "purpose: spending + mint must fail-close rather than compile \
               a spending residual that ignores mint")

  (* − tautology still fails closed. FAM-1: the retired canonical array route is
     refused before the KARD-E2213 leg diagnostic runs. *)
  )

let test_tautology_still_e2213 _ =
  (

    assert_retired ~shape:"retired canonical array route"
      ~path:"test/karda/gen10-tautology.karda" tautology_source
  )


let test_tautology_with_purpose_still_e2213 _ =
  (

    let src = "purpose: certifying\n" ^ tautology_source in
    (* FAM-1: the [purpose:] header retires before the tautology leg runs. *)
    assert_retired ~shape:"purpose: header is retired"
      ~path:"test/karda/gen10-tautology-purpose.karda" src

  (* − unknown purpose: wat errors located. fc00 / fc05 are not purposes. *)
  )

let assert_unknown_purpose src =
  match Syntax.parse src with
  | Ok _ -> assert_failure ("unknown purpose must not parse: " ^ src)
  | Error error ->
      let text = Syntax.string_of_parse_error error in
      assert_bool ("unknown purpose names the token: " ^ text)
        (contains text "unknown purpose" || contains text "purpose must be");
      assert_bool ("unknown purpose is located: " ^ text)
        (contains text "line 1")

let test_unknown_purpose_wat _ = assert_unknown_purpose "purpose: wat\n"

let test_unknown_purpose_fc00 _ = assert_unknown_purpose "purpose: fc00\n"

let test_unknown_purpose_fc05 _ = assert_unknown_purpose "purpose: fc05\n"

let test_purpose_header_roundtrip _ =
  let src = always_accept_source ~purpose:"certifying" "ok" in
  match Syntax.format_source src with
  | Error error -> assert_failure (Syntax.string_of_parse_error error)
  | Ok formatted ->
      assert_equal ~printer:(fun s -> s)
        "purpose: certifying\nrequire_always_accept[\"ok\"]" formatted

let suite =
  "karda_gen10_context_purpose"
  >::: [
         "certifying always-accept purpose-gates"
         >:: test_certifying_always_accept_purpose_gate;
         "proposing always-accept purpose-gates"
         >:: test_proposing_always_accept_purpose_gate;
         "voting always-accept purpose-gates"
         >:: test_voting_always_accept_purpose_gate;
         "rewarding always-accept purpose-gates"
         >:: test_rewarding_always_accept_purpose_gate;
         "headerless always-accept stays Spending"
         >:: test_headerless_always_accept_stays_spending;
         "purpose: spending always-accept"
         >:: test_explicit_spending_always_accept;
         "purpose: minting + mint-exactly-one compiles"
         >:: test_purpose_minting_exactly_one_compiles;
         "GEN-5 minted/ok still compiles"
         >:: test_gen5_minted_ok_still_compiles;
         "GEN-7 nested spent still compiles"
         >:: test_gen7_nested_spent_still_compiles;
         "mixed spending+authority fail-closes"
         >:: test_mixed_spending_authority_fail_closes;
         "purpose: spending + mint fail-closes"
         >:: test_purpose_spending_plus_mint_fail_closes;
         "tautology still KARD-E2213" >:: test_tautology_still_e2213;
         "purpose + tautology still KARD-E2213"
         >:: test_tautology_with_purpose_still_e2213;
         "unknown purpose: wat" >:: test_unknown_purpose_wat;
         "unknown purpose: fc00" >:: test_unknown_purpose_fc00;
         "unknown purpose: fc05" >:: test_unknown_purpose_fc05;
         "purpose header round-trips" >:: test_purpose_header_roundtrip;
       ]

let () = run_test_tt_main suite
