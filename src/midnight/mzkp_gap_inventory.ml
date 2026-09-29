(** MZK-P (S6 §3): generated-property-replay broadening gap inventory.

    One row per S6 §3 bullet. Each bullet carries exactly one
    classification:

    - Shipped: the broadening already exists at HEAD with pin evidence
      (the pin names a registered test).
    - Implementable: achievable as test_midnight.ml-driven generated legs
      in the R2 item-6 pattern (real fake-harness compile → replay →
      machine-field assertions by JSON path), plus small additive
      Replay_file arms where the generator is the gap.
    - Needs_property: genuinely requires test/property edits
      (Generated_model scenarios/shrinkers, renderer, property legs);
      the row records the out-of-ACL prescription instead of a
      workaround.

    Ledger evidence: lode/MIDNIGHT_ZKIR_TARGET_DESIGN.md row 10
    (MZK-P shipped + remaining vectors) and §R requirements ledger. *)

type bullet =
  | Abi_values
  | Map_read_modify
  | Standalone_replay
  | Shrink

type classification = Shipped | Implementable | Needs_property

type entry = {
  id : string;
  bullet : bullet;
  finding : string;
  shipped_evidence : string;
  classification : classification;
  pin : string option;
  prescription : string option;
}

let bullet_name = function
  | Abi_values -> "abi-driven-value-output-generation"
  | Map_read_modify -> "map-read-modify-scenarios"
  | Standalone_replay -> "standalone-replay"
  | Shrink -> "shrink-integration"

let bullets = [ Abi_values; Map_read_modify; Standalone_replay; Shrink ]

let entries =
  [
    {
      id = "mzk-p-abi-values";
      bullet = Abi_values;
      finding =
        "ABI-driven replay value generation covers bytes/uint/field/map \
         boundaries; boolean/vector/unit boundaries have no generator \
         arm. Proof-output value constructors cover bytes/integer only.";
      shipped_evidence =
        "Replay_file.replay_value_for_abi_boundary \
         (replay_file.ml:replay_value_for_abi_boundary) drives \
         bytes/uint/field/map from ABI boundaries incl. \
         duplicate-map-key/selected-value mutations; \
         proof_output_replay_value_bytes_hex/integer feed generated \
         proof-output construction; consumed by \
         test_generated_properties.ml (map shapes, ABI preflights).";
      classification = Implementable;
      pin = None;
      prescription = None;
    };
    {
      id = "mzk-p-map-read-modify";
      bullet = Map_read_modify;
      finding =
        "Map write scenarios cover assign×boundary-combos plus \
         add/subtract read-modify blocked preflights; broader \
         read-modify families (further boundary combos, conditional \
         and multi-key writes, evidence-bound old values) need new \
         model scenarios, and read-modify output promotion stays \
         blocked (blocked-map-output-semantics-not-lowered).";
      shipped_evidence =
        "R10 Item 1 (commit subject 'feat(midnight): MZK-P R10 Item 1 \
         map read-modify-write under property (P1)'): \
         Generated_model map-state model (map_state_empty/set/get/run, \
         deterministic key/value streams, per-case 7-op sequences, \
         validate_map_state_trace) riding \
         generated_map_write_proof_output_cases boundary kinds; \
         generated-model-map-read-modify property legs assert \
         read-after-write equality, missing-key absent/no-op, and \
         producer cross-checks (hit replays valid, miss fails with \
         official-proof-runner-replay-map-lookup-key-not-found).";
      classification = Shipped;
      pin = Some "generated-model-map-read-modify";
      prescription = None;
    };
    {
      id = "mzk-p-standalone-replay";
      bullet = Standalone_replay;
      finding =
        "Standalone replay (replay_path + cabol replay) validates 5 \
         artifact formats with exact-replay runners for all 7 \
         invalid-profile payloadKinds, but test_midnight.ml has zero \
         exact-replay legs: the runners are exercised only from \
         test/property files.";
      shipped_evidence =
        "Replay_file.replay_path dispatches Generated_invalid_profile, \
         Proof_runner_wrapper/raw, Direct_comparison_wrapper/raw \
         (replay_file.ml:classify); payloadKind dispatch covers \
         source/scenario/map-abi-contract/map-proof-spoof/ \
         map-lookup-fail-closed/map-proof-output/direct-emitter \
         (replay_file.ml:4110-4176); property side writes + replays \
         files (test_generated_properties.ml:17798/22365); \
         test_midnight.ml replay_path pins cover counts/schema only.";
      classification = Implementable;
      pin = None;
      prescription = None;
    };
    {
      id = "mzk-p-shrink";
      bullet = Shrink;
      finding =
        "R10 minimal contract ships input-level integer/bytes shrinking \
         (candidates toward 0/empty, greedy minimization preserving the \
         failing predicate) wired into the generated-property runner \
         failure path behind --shrink-limit with minimized-counterexample \
         reporting; per-payload-family structural minimizers for the 6 \
         identity families (program, map-abi-contract, map-proof-spoof, \
         map-lookup-fail-closed, map-proof-output, direct-emitter) and \
         minimized-failure disk replay remain beyond the minimal contract.";
      shipped_evidence =
        "R10 Item 2 (commit subject 'feat(midnight): MZK-P R10 Item 2 \
         shrink integration (P2)'): Generated_model \
         shrink_integer/bytes_hex/integer_text_candidates + \
         minimize_scenario_value/minimize_invalid_profile_case; runner \
         minimize_case_on_failure/run_case_with_minimize_on_failure in \
         the invalid-families/invalid-shrinkers loops; \
         generated-model-input-shrinkers property legs (candidates, \
         minimizer, cases, wiring); GENERATED-PROPERTY-MINIMIZED \
         reporting with redacted private inputs.";
      classification = Shipped;
      pin = Some "generated-model-input-shrinkers";
      prescription = None;
    };
  ]

let find id = List.find_opt (fun entry -> String.equal entry.id id) entries

let bullets_covered =
  List.sort_uniq compare (List.map (fun entry -> entry.bullet) entries)

let unclassified =
  List.filter (fun bullet -> not (List.mem bullet bullets_covered)) bullets

let shipped_without_pin =
  List.filter
    (fun entry -> entry.classification = Shipped && entry.pin = None)
    entries

let needs_property_without_prescription =
  List.filter
    (fun entry ->
      entry.classification = Needs_property && entry.prescription = None)
    entries
