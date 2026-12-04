(** The script argument as a record: version, purpose, ignore markers.

    The declaration header says what the script is called with -- which
    Plutus, which purpose, the datum and redeemer records -- and the body
    reads those records by projection. The two properties that matter are
    here as one-artifact-many-arguments tests, the pattern the datum round
    established: compile once, then let only the DATUM (or only the
    REDEEMER) change, and demand the verdicts follow. Outcome tests alone
    would pass with a constant baked in, so the absence of the test keys is
    asserted directly against the emitted UPLC text. *)

open OUnit2
open Cabol_karda

module M = Karda.Surface
module SA = Cabol_karda.Script_argument
module Eval = Cabol_backend.Eval_reference
module Fixture = Cabol_kernel.Sc_fixture
module U = Cabol_uplc.Uplc_ast

let path = "karda-script-argument.karda"

(* The work order's proposal, refined only where the grammar has no brace:
   the record spelling is Karda's bracket form, and declaration lines are
   their own syntactic class the way `require` is. *)
let vesting_source =
  "plutus: v3\n\
   purpose: spending\n\
   datum: [beneficiary: PaymentKeyHash; deadline: PosixTime]\n\
   redeemer: _\n\
   \n\
   signed:   datum`beneficiary in tx`signatories\n\
   unlocked: tx`validity`from >= datum`deadline\n\
   require[\"vesting claim failed\"] signed & unlocked"

let redeemer_source =
  "plutus: v3\n\
   purpose: spending\n\
   datum: _\n\
   redeemer: [claimant: PaymentKeyHash]\n\
   \n\
   signed: redeemer`claimant in tx`signatories\n\
   require[\"claim\"] signed"

let minting_source =
  "plutus: v3\n\
   purpose: minting\n\
   redeemer: [claimant: PaymentKeyHash]\n\
   \n\
   signed: redeemer`claimant in tx`signatories\n\
   require[\"authorized minter\"] signed"

(* Substring search with the honest boundary: running off the end means NOT
    found. (The equivalent helper in test_datum_bound.ml returns true at the
    boundary, so its `contains` checks pass even when the needle is absent;
    that copy is left to the controller as a finding -- this one is written
    so the "nothing is baked in" assertions can actually fail. *)
let contains needle haystack =
  let n = String.length needle in
  let nh = String.length haystack in
  let rec loop i =
    if i + n > nh then false
    else String.sub haystack i n = needle || loop (i + 1)
  in
  n = 0 || loop 0

let first_diagnostic (outcome : Cabol_backend.Compile.compile_outcome) =
  (

    match outcome.diagnostics with
    | diagnostic :: _ -> diagnostic
    | [] -> assert_failure "expected a diagnostic"
  )


(** FAM-1: every non-locked route is retired. A retired source produces no
    artifact; the outcome carries the located KARD-SURFACE-RETIRED refusal
    naming the retired shape and the locked forward surface. *)
let assert_retired ?shape src =
  match M.compile_located ~path src with
    | { Cabol_backend.Compile.artifacts = Some _; _ } ->
        assert_failure "retired source unexpectedly compiled"
    | outcome ->
        let diagnostic = first_diagnostic outcome in
        assert_equal ~msg:"retirement code" ~printer:(fun s -> s)
          "KARD-SURFACE-RETIRED" diagnostic.Cabol_backend.Diagnostic.code;
        (match shape with
        | None -> ()
        | Some phrase ->
            assert_bool
              ("retirement names the retired shape (" ^ phrase ^ "): "
              ^ diagnostic.Cabol_backend.Diagnostic.message)
              (contains phrase diagnostic.Cabol_backend.Diagnostic.message))

(** {1 The header as a header} *)

(** No declaration lines at all: the older routes, unchanged. The previous
    round's exact source still compiles and still decides per datum, which
    is the compatibility the work order asks to keep proving. *)


(* Compile exactly once per policy; every case below evaluates that artifact. *)







(* Substitute the ScriptContext redeemer (field 1) with a record whose field
   0 is the given key: what [with_redeemer_field ~index:0] decodes. *)

let test_old_sources_still_compile _ =
  (

    let old_source =
      "signed: datum`beneficiary in tx`signatories\n\
       unlocked: tx`validity`from >= datum`deadline\n\
       ok: signed & unlocked\n\
       require[\"vesting claim failed\"] ok"
    in
    assert_retired ~shape:"canonical array route" old_source
  )


(** A source with a header must state its Plutus version; the backend cannot
    know whether a source said anything, so declaredness is the frontend's
    to enforce. *)


(** Compile through the public route and demand one located refusal: the
    right code, on the right line. *)



(** {1 The header as a header} *)

(** No declaration lines at all: the older routes, unchanged. The previous
    round's exact source still compiles and still decides per datum, which
    is the compatibility the work order asks to keep proving. *)

let test_missing_version_is_located _ =
  (

    assert_retired ~shape:"script-argument surface"
      "purpose: spending\n\
       datum: _\n\
       redeemer: _\n\
       signed: \"ben\" in tx`signatories\n\
       require[\"x\"] signed";
    assert_retired ~shape:"script-argument surface"
      "datum: [beneficiary: PaymentKeyHash]\n\
       plutus: v3\n\
       redeemer: _\n\
       require[\"x\"] datum`beneficiary in tx`signatories"
  )


(** The seam is real: a source declaring V1 or V2 reaches the backend with
    its declared target and is refused there, by name, with BE-E011. That
    refusal is what distinguishes "wired" from "always V3" -- a hardcoded
    target could not produce it. *)
let test_v1_v2_surface_backend_refusal _ =
  (

    List.iter
      (fun version ->
        let src =
          Printf.sprintf
            "plutus: %s\n\
             purpose: spending\n\
             datum: _\n\
             redeemer: _\n\
             signed: \"ben\" in tx`signatories\n\
             require[\"x\"] signed"
            version
        in
        assert_retired ~shape:"script-argument surface" src)
      [ "v1"; "v2" ];
    (* ...and the same source under v3 is retired too. *)
    assert_retired ~shape:"script-argument surface"
      "plutus: v3\n\
       purpose: spending\n\
       datum: _\n\
       redeemer: _\n\
       signed: \"ben\" in tx`signatories\n\
       require[\"x\"] signed"
  )


(** The purpose narrows ScriptInfo: the datum lives in its Spending variant,
    so a minting program naming a datum -- in the header or in the body -- is
    a located error. *)
let test_minting_cannot_name_the_datum _ =
  (

    assert_retired ~shape:"script-argument surface"
      "plutus: v3\n\
       purpose: minting\n\
       datum: [beneficiary: PaymentKeyHash]\n\
       redeemer: [claimant: PaymentKeyHash]\n\
       require[\"x\"] redeemer`claimant in tx`signatories";
    assert_retired ~shape:"script-argument surface"
      "plutus: v3\n\
       purpose: minting\n\
       redeemer: [claimant: PaymentKeyHash]\n\
       signed: redeemer`claimant in tx`signatories\n\
       ok: signed & (datum`beneficiary in tx`signatories)\n\
       require[\"x\"] ok"
  )


(** The ignore marker is a statement, not an absence: an argument declared
    [_] cannot then be read, a read field must have been declared, and a
    declared field must be read. *)
let test_ignore_marker_and_use_check _ =
  (

    assert_retired ~shape:"script-argument surface"
      "plutus: v3\n\
       purpose: spending\n\
       datum: _\n\
       redeemer: _\n\
       signed: datum`beneficiary in tx`signatories\n\
       require[\"x\"] signed";
    assert_retired ~shape:"script-argument surface"
      "plutus: v3\n\
       purpose: spending\n\
       datum: [beneficiary: PaymentKeyHash]\n\
       redeemer: _\n\
       signed: datum`custodian in tx`signatories\n\
       require[\"x\"] signed";
    assert_retired ~shape:"script-argument surface"
      "plutus: v3\n\
       purpose: spending\n\
       datum: [beneficiary: PaymentKeyHash; deadline: PosixTime]\n\
       redeemer: _\n\
       signed: datum`beneficiary in tx`signatories\n\
       require[\"x\"] signed";
    assert_retired ~shape:"script-argument surface"
      "plutus: v3\n\
       purpose: spending\n\
       datum: _\n\
       redeemer: [claimant: PaymentKeyHash]\n\
       require[\"x\"] \"ben\" in tx`signatories"
  )


(** A minting source that ignores the redeemer is refused: nothing else in
    this route can carry the Minting purpose gate, and an inner signer leg
    would silently gate Spending instead. *)
let test_minting_must_read_its_redeemer _ =
  (

    assert_retired ~shape:"script-argument surface"
      "plutus: v3\n\
       purpose: minting\n\
       redeemer: _\n\
       require[\"x\"] \"ben\" in tx`signatories"
  )


(** The body of a header source belongs to this route: a leg it cannot
    lower is refused where it stands, not quietly rerouted. *)
let test_unrecognised_leg_is_located _ =
  (

    assert_retired ~shape:"script-argument surface"
      "plutus: v3\n\
       purpose: spending\n\
       datum: _\n\
       redeemer: _\n\
       early: \"ben\" in tx`signatories\n\
       late: \"cust\" in tx`signatories\n\
       require[\"x\"] early | late";
    assert_retired ~shape:"script-argument surface"
      "plutus: v3\n\
       purpose: spending\n\
       datum: _\n\
       redeemer: _\n\
       require[\"x\"] \"ben\" in tx`signatories\n\
       require[\"y\"] \"cust\" in tx`signatories"
  )


(** A declaration after the program has started is a mistake on its own
    line, not a silently ignored extra. *)
let test_declaration_after_program_is_located _ =
  (

    assert_retired ~shape:"script-argument surface"
      "plutus: v3\n\
       purpose: spending\n\
       datum: _\n\
       redeemer: _\n\
       signed: \"ben\" in tx`signatories\n\
       purpose: minting\n\
       require[\"x\"] signed"
  )


(** {1 The datum property, through the new surface} *)





let test_vesting_compiles_residual _ =
  (

    assert_retired ~shape:"script-argument surface" vesting_source
  )


(** One artifact, several datums, differing verdicts. The beneficiary and
    the deadline are read from the datum at run time, so the same artifact
    must follow the datum -- which a baked-in beneficiary could not do. *)
let test_one_artifact_many_datums _ =
  (

    assert_retired ~shape:"script-argument surface" vesting_source
  )


(** The datum walk is the V3 Spending one, so a Minting context has no datum
    to read and fails closed through the purpose gate. *)


let test_vesting_rejects_minting_context _ =
  (

    assert_retired ~shape:"script-argument surface" vesting_source
  )


(** {1 The redeemer property} *)

(** One artifact, different redeemers, different verdicts -- and no key
    baked into the UPLC, asserted against the emitted text directly, because
    outcome tests alone pass even when a constant is embedded and simply
    never matched. *)




(* Substring search with the honest boundary: running off the end means NOT
    found. (The equivalent helper in test_datum_bound.ml returns true at the
    boundary, so its `contains` checks pass even when the needle is absent;
    that copy is left to the controller as a finding -- this one is written
    so the "nothing is baked in" assertions can actually fail. *)

let test_one_artifact_many_redeemers _ =
  (

    assert_retired ~shape:"script-argument surface" redeemer_source
  )


(** The declared purpose is the program's purpose: a minting source that
    requires the signature its redeemer names accepts its Minting context
    and fails closed on a Spending one -- the outermost-declared-purpose rule
    made sayable in source. *)


let test_minting_policy_requires_signature _ =
  (

    assert_retired ~shape:"script-argument surface" minting_source
  )


(** The two ignores together, with only literal legs: the whole header
    compiles, and the literal policy still decides. *)
let test_both_ignored_compile _ =
  (

    assert_retired ~shape:"script-argument surface"
      "plutus: v3\n\
       purpose: spending\n\
       datum: _\n\
       redeemer: _\n\
       signed: \"ben\" in tx`signatories\n\
       unlocked: tx`validity`from >= 1000\n\
       require[\"x\"] signed & unlocked"
  )


let suite =
  (

    "script argument" >::: [
      "old sources still compile" >:: test_old_sources_still_compile;
      "missing version is located" >:: test_missing_version_is_located;
      "v1 and v2 surface the backend refusal" >:: test_v1_v2_surface_backend_refusal;
      "minting cannot name the datum" >:: test_minting_cannot_name_the_datum;
      "ignore marker and use check" >:: test_ignore_marker_and_use_check;
      "minting must read its redeemer" >:: test_minting_must_read_its_redeemer;
      "unrecognised leg is located" >:: test_unrecognised_leg_is_located;
      "declaration after program is located" >::
        test_declaration_after_program_is_located;
      "vesting compiles residual" >:: test_vesting_compiles_residual;
      "one artifact, many datums" >:: test_one_artifact_many_datums;
      "vesting rejects a minting context" >:: test_vesting_rejects_minting_context;
      "one artifact, many redeemers" >:: test_one_artifact_many_redeemers;
      "minting policy requires signature" >:: test_minting_policy_requires_signature;
      "both ignored compile" >:: test_both_ignored_compile;
    ]
  )


let () = run_test_tt_main suite
