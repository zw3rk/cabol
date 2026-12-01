(* MZK-N (S6 §1): inventory of every failure class across the nine
   machine-failure surfaces (compile, input-adapter, proof-setup,
   proof-generation, verifier-reject, emitter-unsupported, external-tool,
   stale-artifact, comparison).

   A row is one failure class: failures sharing one trigger mechanism and
   one machine path (stable code + structured fields assertable by JSON
   path, phase/code/status vocabulary from the frozen contract). Rows are
   NOT per-code: defensive-only codes (branches unreachable via public
   entry points) are folded into their family's row and covered by the
   family's path-level pin, with the exact behaviorally-pinned set named
   in the evidence.

   Status:
   - Covered: machine path exists and an existing registered pin asserts
     it (pin cited by test name; grep evidence in the R5 report).
   - Pin_added: machine path exists; a pin is added this round (pin is a
     registered OUnit test name; the closure test cross-checks Pin_added
     rows against tests registered through the MZK-N helper).
   - Gap: no machine path. A Gap row must name an out-of-ACL owner; the
     closure test rejects in-ACL gaps. *)

type surface =
  | Compile
  | Input_adapter
  | Proof_setup
  | Proof_generation
  | Verifier_reject
  | Emitter_unsupported
  | External_tool
  | Stale_artifact
  | Comparison

type status = Covered | Pin_added | Gap

type entry = {
  id : string;
  surface : surface;
  failure : string;
  codes : string list;
  json_path : string;
  status : status;
  pin : string option;
  gap_owner : string option;
  evidence : string;
}

let entries =
  [
    {
      id = "compile-ir-diagnostics";
      surface = Compile;
      failure =
        "Midnight IR validation failures (Error/Warning diagnostics) across \
         all lowering rules";
      codes =
        [
          "MIDNIGHT-ARRAY-001";
          "MIDNIGHT-DISCLOSURE-002";
          "MIDNIGHT-PERFORM-003";
          "MIDNIGHT-SEARCH-002";
          "MIDNIGHT-SIZE-002";
          "MIDNIGHT-STRING-002";
          "MIDNIGHT-UNSTRING-001";
        ];
      json_path =
        "diagnostics.json: diagnostics[] (severity/code/message/location) + \
         machineDiagnostics[] (target/backendMode/phase/failurePhase/layer/severity/code/sourceLocation/location/redactionStatus/humanMessage)";
      status = Pin_added;
      pin = Some "mzk-n diagnostics machine rows + code probes";
      gap_owner = None;
      evidence =
        "Machine path: diagnostic_machine_rows (backend.ml) maps every \
         Warning/Error diagnostic to a uniform row; phase via \
         diagnostic_machine_phase. Previously: codes asserted structurally \
         (assert_has_diagnostic) but machineDiagnostics rows never pinned \
         (zero midnight-diagnostics hits in suite); the 7 listed codes had \
         zero pins anywhere (suite + goldens + examples sweep 2026-09-28). \
         Pin asserts rows by JSON path + one probe program per code.";
    };
    {
      id = "compile-backend-mode";
      surface = Compile;
      failure =
        "official-direct-zkir backend requested but gate chain fails \
         (Lane X item 4: mode is selectable; fail-closed is per-compile)";
      codes =
        [
          "MIDNIGHT-BACKEND-OFFICIAL-DIRECT-FAILED";
          "MIDNIGHT-BACKEND-OFFICIAL-DIRECT-AVAILABILITY";
          "MIDNIGHT-BACKEND-OFFICIAL-DIRECT-ZKIR";
        ];
      json_path =
        "diagnostics.json machineDiagnostics[] (phase=configuration) + \
         manifest backendModeStatus";
      status = Covered;
      pin = Some "backend-mode promotion pins (Lane X item 4)";
      gap_owner = None;
      evidence =
        "MIDNIGHT-BACKEND-OFFICIAL-DIRECT-FAILED pinned (Error, \
         machine-row phase=configuration); \
         MIDNIGHT-BACKEND-OFFICIAL-DIRECT-AVAILABILITY and \
         MIDNIGHT-BACKEND-OFFICIAL-DIRECT-ZKIR are Info diagnostics \
         (not failures; excluded from machine rows by severity filter). \
         Retired: MIDNIGHT-BACKEND-MODE-UNAVAILABLE.";
    };
    {
      id = "compile-target-001";
      surface = Compile;
      failure = "wrong compiler target document";
      codes = [ "MIDNIGHT-TARGET-001" ];
      json_path = "diagnostics.json diagnostics[] + machineDiagnostics[]";
      status = Covered;
      pin = Some "target-001 pins (pre-existing, 5x)";
      gap_owner = None;
      evidence = "Pinned 5x in suite (structural code assertions).";
    };
    {
      id = "compile-cli-output-serializer-pin";
      surface = Compile;
      failure =
        "CLI rejects bad output dir / unreadable serializer pin file before \
         Backend runs";
      codes = [ "MIDNIGHT-OUTPUT-001"; "MIDNIGHT-SERIALIZER-PIN-001" ];
      json_path = "(none: stderr prose + exit 1 only)";
      status = Gap;
      pin = None;
      gap_owner = Some "src/cabol.ml compile_midnight_command (out of ACL)";
      evidence =
        "Codes exist as bracketed stderr tokens with exit 1 \
         (src/cabol.ml); no JSON artifact carries them and no test invokes \
         the CLI binary (zero cabol.exe refs in suite). Prescription in \
         R5 report Item 3.";
    };
    {
      id = "compile-parse-error";
      surface = Compile;
      failure = "source fails to parse (all parse-error shapes)";
      codes = [ "(parser diagnostic_code option)" ];
      json_path = "(none on the midnight path: CLI/LSP prose)";
      status = Gap;
      pin = None;
      gap_owner = Some "src/parser + src/cabol.ml (out of ACL)";
      evidence =
        "parse_error carries filename/line/column/diagnostic_code \
         option/message (src/parser/parse.mli); midnight CLI prints prose \
         via format_error. Prescription in R5 report Item 3.";
    };
    {
      id = "compile-cli-summary";
      surface = Compile;
      failure =
        "CLI --summary-json output incl. corrupt-manifest fallback \
         (manifestParseStatus invalid-json)";
      codes = [ "manifestParseStatus=invalid-json + forwarded fields" ];
      json_path =
        "stdout JSON: format/target/contract/backendMode/machine paths; \
         fallback: manifestParseStatus/manifestParseError";
      status = Pin_added;
      pin = Some "mzk-n cli summary machine paths";
      gap_owner = None;
      evidence =
        "Cli_summary.summary_json (cli_summary.ml) forwards manifest \
         machine fields; corrupt-manifest branch has status+error fields. \
         Previously 2 suite refs, neither asserting the invalid-json \
         branch. Pin asserts both branches by JSON path.";
    };
    {
      id = "input-adapter-validation";
      surface = Input_adapter;
      failure =
        "entry-argument / ledger-snapshot / witness-return boundary \
         validation (type/size/range/count/duplicate)";
      codes =
        [
          "MIDNIGHT-INPUT-001";
          "MIDNIGHT-INPUT-002";
          "MIDNIGHT-INPUT-003";
          "MIDNIGHT-INPUT-004";
        ];
      json_path =
        "phased_diagnostic_to_yojson rows (phase/diagnostics) + manifest \
         replayInputValidation failures";
      status = Covered;
      pin = Some "input validation pins (pre-existing, 10/8/15/11x)";
      gap_owner = None;
      evidence =
        "All four codes pinned incl. phase JSON \
         (proof-setup row) and redaction negatives.";
    };
    {
      id = "input-adapter-witness-003";
      surface = Input_adapter;
      failure = "witness callback not found in the Midnight ABI";
      codes = [ "MIDNIGHT-WITNESS-003" ];
      json_path =
        "phased_diagnostic_to_yojson rows (phase=proof-setup) + diagnostics";
      status = Pin_added;
      pin = Some "mzk-n witness-003 pin";
      gap_owner = None;
      evidence =
        "Constructed by missing_witness_error (input_adapter.ml:775-778) \
         via witness boundary rows; zero pins anywhere. Machine path is \
         the phased-diagnostic row. Pin validates an unknown callback.";
    };
    {
      id = "input-adapter-replay-core";
      surface = Input_adapter;
      failure =
        "replay input validation: missing/out-of-range/wrong-width \
         scalars, vector count, duplicate map keys, boundary mismatch";
      codes =
        [
          "official-proof-runner-replay-missing-integer";
          "official-proof-runner-replay-missing-boolean";
          "official-proof-runner-replay-missing-bytes-hex";
          "official-proof-runner-replay-integer-out-of-range";
          "official-proof-runner-replay-vector-count-mismatch";
          "official-proof-runner-replay-bytes-wrong-exact-width";
          "official-proof-runner-replay-duplicate-map-key (adapter)";
          "official-proof-runner-replay-duplicate-map-key (replay)";
        ];
      json_path =
        "contract.midnight-proof-runner-replay.json \
         machineDiagnostics[] (phase/layer/code/location.section/name) + \
         manifest failurePhase/failures";
      status = Covered;
      pin = Some "replay core pins incl. R4 map pins (pre-existing)";
      gap_owner = None;
      evidence =
        "Composite code:phase:section:name failures resolve through \
         replay_validation_machine_diagnostics (backend.ml:8633); each \
         listed code pinned 5-15x incl. JSON-path machine-row pins.";
    };
    {
      id = "input-adapter-replay-file";
      surface = Input_adapter;
      failure = "replay input file missing or empty";
      codes =
        [
          "official-proof-runner-replay-input-file-missing";
          "official-proof-runner-replay-input-file-empty";
        ];
      json_path =
        "replay artifact machineDiagnostics[] + status \
         proof-runner-replay-input-validation-failed";
      status = Pin_added;
      pin = Some "mzk-n replay file missing/empty pins";
      gap_owner = None;
      evidence =
        "Constructed backend.ml:10439/10444 with full machine rows; zero \
         pins. Pin drives both via replay validation entry points.";
    };
    {
      id = "input-adapter-replay-shape";
      surface = Input_adapter;
      failure =
        "replay bundle/row/vector/bytes/map-entry shape failures \
         (not-array, missing sections, row-not-object, element-invalid, \
         hex malformed, entry invalid)";
      codes =
        [
          "official-proof-runner-replay-bundle-replays-missing";
          "official-proof-runner-replay-bundle-replays-not-array";
          "official-proof-runner-replay-bundle-replays-empty";
          "official-proof-runner-replay-bundle-row-not-object";
          "official-proof-runner-replay-row-missing-name";
          "official-proof-runner-replay-row-invalid-name-field";
          "official-proof-runner-replay-vector-boundary-missing";
          "official-proof-runner-replay-vector-elements-invalid";
          "official-proof-runner-replay-missing-vector-elements";
          "official-proof-runner-replay-bytes-hex-invalid";
          "official-proof-runner-replay-bytes-hex-odd-length";
          "official-proof-runner-replay-map-entries-invalid";
          "official-proof-runner-replay-map-entry-invalid";
          "official-proof-runner-replay-missing-map-key";
          "official-proof-runner-replay-missing-map-value";
        ];
      json_path =
        "replay artifact machineDiagnostics[] \
         (phase/layer/code/location.section/name)";
      status = Pin_added;
      pin = Some "mzk-n replay shape pins";
      gap_owner = None;
      evidence =
        "All resolve through replay_validation_machine_diagnostics; the \
         listed codes had zero pins. Pin set drives each via crafted \
         replay JSON (exact pinned set verified by the passing pins; any \
         code that proves undrivable via public entry points is named in \
         the R5 report, not silently dropped).";
    };
    {
      id = "input-adapter-replay-identity";
      surface = Input_adapter;
      failure =
        "replay identity mismatches (target/contract/backend-mode/bundle \
         version/ABI contract) + ambiguous payloads + duplicate circuits";
      codes =
        [
          "official-proof-runner-replay-target-mismatch";
          "official-proof-runner-replay-contract-mismatch";
          "official-proof-runner-replay-backend-mode-mismatch";
          "official-proof-runner-replay-bundle-target-mismatch";
          "official-proof-runner-replay-bundle-backend-mode-mismatch";
          "official-proof-runner-replay-bundle-version-mismatch";
          "official-proof-runner-replay-abi-contract-missing";
          "official-proof-runner-replay-ambiguous-value-payload";
          "official-proof-runner-replay-duplicate-covered-circuit";
        ];
      json_path =
        "replay artifact machineDiagnostics[] + manifest failurePhase";
      status = Pin_added;
      pin = Some "mzk-n replay identity pins (1b)";
      gap_owner = None;
      evidence =
        "Same machine path as replay-shape. All pinned in R5 1b except \
         duplicate-covered-circuit, which appears only in the \
         proof_runner_prefixed_failure_kinds classification table \
         (backend.ml:13058) and is never constructed.";
    };
    {
      id = "input-adapter-replay-map-selected";
      surface = Input_adapter;
      failure =
        "replay map-lookup selected-entry validation (boundary \
         missing/not-found/unmaterialized/unfingerprintable, \
         value/key invalid, snapshot missing, material mismatch)";
      codes =
        [
          "official-proof-runner-replay-map-boundary-missing";
          "official-proof-runner-replay-map-lookup-boundary-not-found";
          "official-proof-runner-replay-map-lookup-snapshot-not-found";
          "official-proof-runner-replay-map-lookup-selected-key-boundary-missing";
          "official-proof-runner-replay-map-lookup-selected-key-not-found";
          "official-proof-runner-replay-map-lookup-selected-key-not-materialized";
          "official-proof-runner-replay-map-lookup-selected-key-unfingerprintable";
          "official-proof-runner-replay-map-lookup-selected-value-missing";
          "official-proof-runner-replay-map-lookup-selected-entry-invalid";
          "official-proof-runner-replay-map-lookup-selected-entry-material-mismatch";
        ];
      json_path =
        "replay artifact machineDiagnostics[] + manifest \
         failurePhase/failures";
      status = Pin_added;
      pin = Some "mzk-n replay map-selected pins (1b)";
      gap_owner = None;
      evidence =
        "Same machine path; R4 pinned the duplicate-key and \
         boundary-mismatch neighbors, R5 1b the rest except three \
         unreachable arms (see REPORT): selected-key-unfingerprintable \
         (valid ABI key kinds always fingerprint; fits-check implies \
         normalization), selected-value-missing (map validation \
         requires value; matching gated on zero map failures), \
         selected-entry-invalid (matcher only returns Assoc rows).";
    };
    {
      id = "proof-setup-lifecycle-core";
      surface = Proof_setup;
      failure =
        "proof-tool lifecycle: missing/empty/stale outputs, version probe \
         failure, nonzero exits";
      codes =
        [
          "official-proof-tool-missing-output";
          "official-proof-tool-empty-output";
          "official-proof-tool-stale-output";
          "official-proof-tool-version-probe-failed";
          "official-proof-tool-version-probe-nonzero-exit";
        ];
      json_path =
        "contract.proof-artifacts.json machineStatus/machineDiagnostics[] \
         + toolVersionProbeStatus/toolInvocationStatus";
      status = Covered;
      pin = Some "fake-tool lifecycle pins (pre-existing)";
      gap_owner = None;
      evidence =
        "Pinned via make_lifecycle fake tools (version_exit_code 42 / \
         invocation_exit_code 7 / stale markers).";
    };
    {
      id = "proof-setup-lifecycle-rest";
      surface = Proof_setup;
      failure =
        "proof-tool lifecycle remainder: input preflight, invocation, \
         output validation, empty probes, pin verification, \
         text-promotion gating, availability";
      codes =
        [
          "official-proof-tool-missing-input:<path>";
          "official-proof-tool-empty-input:<path>";
          "official-proof-tool-missing-or-empty-input (classification-table only; never constructed)";
          "delegated-official-proof-tool-input-preflight-failed (generationStrategy)";
          "official-proof-tool-invocation-failed";
          "delegated-official-proof-tool-output-validation-failed (generationStrategy)";
          "official-proof-tool-version-probe-empty-output";
          "delegated-official-proof-tool-invalid-contract-pin (generationStrategy)";
          "official-proof-tool-contract-pin-not-verified";
          "official-proof-tool-official-text-not-promoted";
          "delegated-official-proof-tool-unavailable-after-text-promotion (generationStrategy)";
          "official-proof-tool-not-configured";
          "official-proof-tool-unavailable";
        ];
      json_path =
        "lifecycle{status/generationStrategy/failures[]} + \
         contract.proof-artifacts.json machineStatus (phase/code/status)";
      status = Pin_added;
      pin =
        Some
          "mzk-n proof-tool lifecycle + probe/invoke + not-promoted (1c) + \
           strategies (1h)";
      gap_owner = None;
      evidence =
        "R5-Item-1 correction: the four preflight/invalid/output/ \
         unavailable codes exist only with the delegated- prefix as \
         generationStrategy values (backend.ml:5949/5975/5999/6224); \
         missing-or-empty-input appears only in the \
         proof_runner_prefixed_failure_kinds classification table \
         (backend.ml:13063) and is never constructed. All reachable \
         codes + strategies pinned by JSON path (1c lifecycle legs; \
         1h strategy legs).";
    };
    {
      id = "proof-setup-serializer";
      surface = Proof_setup;
      failure =
        "serializer lifecycle: candidate inputs, invocation, output, pin, \
         validation command, version probes";
      codes =
        [
          "fake-official-serializer-candidate-input-validation-failed (defensive, undrivable)";
          "fake-official-serializer-candidate-inputs-invalid";
          "fake-official-serializer-invocation-failed (defensive, undrivable)";
          "fake-official-serializer-missing-output:<path>";
          "fake-official-serializer-empty-output:<path>";
          "official-serializer-pin-not-verified";
          "fake-official-serializer-validation-command-failed (defensive, undrivable)";
          "fake-official-serializer-validation-command-nonzero-exit";
          "fake-official-serializer-version-probe-empty-output";
          "fake-official-serializer-version-probe-failed (defensive, undrivable)";
          "fake-official-serializer-version-probe-nonzero-exit";
          "fake-official-serializer-version-incompatible";
          "official-serializer-tool-unavailable";
        ];
      json_path =
        "manifest officialDirectSerializerToolContract{} + \
         fakeSerializerLifecycle{status/failures[]/versionProbeStatus/invocationStatus} \
         + candidateInputValidationStatus + blockers[]";
      status = Pin_added;
      pin =
        Some
          "mzk-n serializer text gating + blocked candidates + fake-lifecycle \
           cases (pre-existing nonzero/incompatible/missing/empty/tool pins)";
      gap_owner = None;
      evidence =
        "R5-Item-1 correction: the harness constructs fake- prefixed \
         codes (backend.ml:3700-3786), not the unprefixed spellings \
         first listed. Pinned: version-probe-nonzero-exit, \
         version-incompatible, invocation-nonzero-exit, missing-output, \
         empty-output, validation-command-nonzero-exit (pre-existing \
         fake-lifecycle cases); version-probe-empty-output + \
         candidate-inputs-invalid + pin-not-verified (R5 1h). The \
         four bare -failed codes sit behind exhaustive-match \
         fallthrough arms (| _ ->) whose enumerated statuses cover \
         every value the status computation produces; no public \
         entry point reaches them (undrivable, see REPORT).";
    };
    {
      id = "proof-generation-lifecycle-core";
      surface = Proof_generation;
      failure =
        "prove-and-verify lifecycle: validation-before-invocation \
         ordering, invoked/succeeded flags, replay-input-validation-failed";
      codes =
        [
          "proof-runner-replay-input-validation-failed";
          "not_run (Error)";
        ];
      json_path =
        "replay artifact status + proofRunnerInvoked/proofGenerationInvoked \
         + machineDiagnostics[]";
      status = Covered;
      pin = Some "R4 ordering pin + lifecycle pins (pre-existing)";
      gap_owner = None;
      evidence =
        "R4 pin 3 + lifecycle tests assert ordering structurally and the \
         invoked=false gate.";
    };
    {
      id = "proof-generation-runner-output";
      surface = Proof_generation;
      failure =
        "runner output validation: empty proof output, ledger-write rows, \
         map outputs, return value, write-event ids, semantic digest, \
         artifact index, readiness, staleness, availability";
      codes =
        [
          "official-proof-runner-empty-proof-output";
          "official-proof-runner-output-ledger-writes-missing";
          "official-proof-runner-output-ledger-writes-not-array";
          "official-proof-runner-output-map-ledger-writes-not-array";
          "official-proof-runner-output-missing-map-key";
          "official-proof-runner-output-missing-map-value";
          "official-proof-runner-output-missing-map-ledger-write";
          "official-proof-runner-output-return-value-not-object";
          "official-proof-runner-output-row-invalid-write-event-id";
          "official-proof-runner-output-row-missing-write-event-id";
          "official-proof-runner-output-semantic-value-digest-unavailable";
          "official-proof-runner-proof-artifact-index-not-written";
          "official-proof-runner-proof-artifacts-not-ready";
          "official-proof-runner-stale-output";
          "official-proof-runner-unavailable";
        ];
      json_path =
        "replay/proof artifact machine fields + verification outputs";
      status = Pin_added;
      pin = Some "mzk-n runner output shapes + runner lifecycle (1g)";
      gap_owner = None;
      evidence =
        "All 15 pinned by JSON path in R5 1g: 10 output-shape codes \
         via proof_output_validation_json (status + failures[]), 5 \
         lifecycle codes via official_proof_runner_contract_result \
         (status + failures[] + invoked flags). Digest-unavailable \
         needs an unfingerprinted boundary kind (value-validation \
         fallthrough [] + fingerprint None).";
    };
    {
      id = "verifier-reject";
      surface = Verifier_reject;
      failure =
        "verifier verdicts: rejected / schema-invalid / contract-rejected \
         / not-run (accepted is the success leg)";
      codes =
        [
          "official-proof-runner-verifier-rejected";
          "status=rejected/schema-invalid/contract-rejected/not-run";
        ];
      json_path =
        "verification output status + verifierResult machine rows \
         (verifier_result_statuses freeze)";
      status = Covered;
      pin = Some "verifier status pins (pre-existing)";
      gap_owner = None;
      evidence =
        "official-proof-runner-verifier-rejected pinned 5x \
         (backend.ml:10907/10920/12644 verdict mapping); statuses are the \
         frozen v1 vocabulary.";
    };
    {
      id = "emitter-map-blocked";
      surface = Emitter_unsupported;
      failure =
        "map source forms outside the explicitly enrolled one-cell C1 subset";
      codes =
        [
          "MIDNIGHT-PRODUCT-INPUT";
          "executor-invalid";
          "map-transcript-shape-unsupported";
          "map-enrollment-missing";
          "map-program-mismatch";
          "map-claim-mismatch";
          "map-replay-failed";
        ];
      json_path =
        "product diagnostics (MIDNIGHT-PRODUCT-INPUT); executor metadata "
        ^ "diagnostics (executor-invalid); private audit response status/error "
        ^ "code; source readiness, artifact readiness, proof status, and chain "
        ^ "outcome remain distinct";
      status = Covered;
      pin =
        Some
          "Current exact-opt-in C1 admission/refusal controls; historical R4 pins retained";
      gap_owner = None;
      evidence =
        "The supported native C1 shape is one enrolled Bytes32-key/Uint64-value "
        ^ "cell with public read, or same-key insert then read, and requires "
        ^ "CABOL_MIDNIGHT_MAP_READS=1. Unsupported source/shape, multiple "
        ^ "cells, and raw Data remain refused. This row does not claim public "
        ^ "proof qualification or chain execution. The former R4 blocked-state "
        ^ "description is historical (introduced at "
        ^ "2d732d6a44b0ea6512bed8c0f0f61fc3f577453c); its sealed report and "
        ^ "pins are unchanged.";
    };
    {
      id = "emitter-wire-blockers";
      surface = Emitter_unsupported;
      failure =
        "emitter wire-shape blockers: binary-op/branch/bytes/concat/ \
         conditional/constant/literal/crypto/data/field/function/includes/ \
         uint/vector/wire/memory/return/public/ledger/witness families \
         (246-code defensive family)";
      codes =
        [
          "official-irsource-* (246-code family)";
          "official-wire-opcode-unknown";
          "official-wire-reference-unresolved";
          "official-wire-role-unknown";
          "official-wire-source-kind-unknown";
          "official-return-wire-missing";
          "official-return-wire-unresolved";
          "official-public-input-role-mismatch";
          "official-public-input-wire-unresolved";
          "official-vector-element-type-mismatch";
          "official-ledger-read-wire-unresolved";
          "official-ledger-write-wire-unresolved";
          "official-witness-callback-argument-wire-unresolved";
          "official-witness-callback-return-wire-unresolved";
          "official-witness-storage-wire-unresolved";
        ];
      json_path =
        "emitter JSON blockers[] + ir_source_ready=false + \
         candidateBlockedCircuitCount";
      status = Pin_added;
      pin =
        Some
          "mzk-n emitter blocker guard (1h) + wire validation codes (1i)";
      gap_owner = None;
      evidence =
        "Reachably-triggered members (uint-arithmetic, branch-arm, \
         bytes-concat-alignment, data-constr, crypto-helper, \
         function-call, cond-type, const-type/width, field-range, \
         includes-call, ...) already pinned individually 1-9x each. The \
         remainder are defensive fallthroughs (| None -> Error, \
         match-fallthrough) on shapes upstream validation precludes; no \
         public entry point produces them. R5 1h guard sweeps 11 \
         corpus programs (9 goldens + map-lookup + bulletin inline): \
         every emitted blocker is a whitespace-free stable token under \
         a known family prefix (official-irsource/wire/return/ \
         public-input/vector/ledger/witness-); row Ready=false iff \
         blockers non-empty; internalShapeReady tracks Ready; \
         candidateBlocked/Ready/Circuit + ir-source ready counts \
         resolve to the row flags. R5 1i additionally pins every \
         listed wire/shape code individually via circuit_validation_json \
         (issueReasons[] + per-issue reason/category/field) and \
         structural_blockers (return-wire-missing).";
    };
    {
      id = "emitter-dependency-cycle";
      surface = Emitter_unsupported;
      failure =
        "IrSource instructions mutually waiting on unbound wires at the \
         lowering fixpoint (genuine dependency cycle)";
      codes =
        [
          "official-irsource-dependency-cycle";
          "MIDNIGHT-DIRECT-OFFICIAL-IRSOURCE-DEPENDENCY-CYCLE";
        ];
      json_path = "emitter JSON blockers[] + ir_source_ready=false";
      status = Pin_added;
      pin = Some "R9 dependency cycle two-node";
      gap_owner = None;
      evidence =
        "R9: Tarjan SCC over the witnessed-wait graph (edge X->Y iff \
         X's last attempt read an output wire of Y while unbound and \
         it is still unbound); on-cycle members get the cycle token \
         instead of the legacy wire-memory-unbound fallback. Pin \
         drives a synthetic two-node cycle end to end (exact blocker \
         + attempt/skip counts); self-loop, acyclic-legacy and \
         reverse-chain-linear-attempts legs in the same R9 group; \
         machine code via diagnostic_code_of_unsupported_reason.";
    };
    {
      id = "emitter-text-promotion";
      surface = Emitter_unsupported;
      failure =
        "official-text promotion gating: candidate/AST not ready, text \
         not promoted, promotion failed";
      codes =
        [
          "official-text-candidate-not-ready";
          "official-text-ast-not-ready";
          "not-run-official-text-not-promoted (status; contains official-text-not-promoted)";
          "official-text-promotion-failed (status + invocationStatus)";
          "official-proof-tool-official-text-not-promoted";
        ];
      json_path =
        "readiness{status/blockers[]} + serializer \
         contract{status/invocationStatus} + proof-tool lifecycle \
         {status/failures[]} + proof-artifacts machineStatus";
      status = Pin_added;
      pin =
        Some
          "mzk-n serializer text gating (candidate/ast/promotion-failed) + \
           proof-tool not-promoted (1c)";
      gap_owner = None;
      evidence =
        "Constructed backend.ml:4799/4827 (serializer status), \
         5925/5932 (proof-tool not-run + failure), 15582/15585 \
         (readiness blockers). All five pinned by JSON path in R5 \
         (1c not-promoted pair; 1h candidate/ast/promotion-failed). \
         official-text-not-promoted has no standalone construction \
         site; it is pinned as the status substring \
         not-run-official-text-not-promoted.";
    };
    {
      id = "external-tool-discovery-probe";
      surface = External_tool;
      failure =
        "tool discovery + version probes (missing/not-configured/failed/ \
         succeeded/command-contract)";
      codes =
        [
          "tool-missing";
          "tool-not-configured";
          "version-probe-succeeded";
          "version-probe-failed";
          "version-probe-command-required";
        ];
      json_path =
        "toolDiscoveryStatus/toolVersionProbeStatus/toolContractStatus + \
         machine fields";
      status = Covered;
      pin = Some "discovery/probe pins (pre-existing, 9-16x)";
      gap_owner = None;
      evidence = "Each status pinned 9-16x via real + fake tool configs.";
    };
    {
      id = "external-tool-toolchain";
      surface = External_tool;
      failure =
        "Compact toolchain report: success/failed/skipped/missing + \
         phase mapping (external-tool)";
      codes =
        [
          "MIDNIGHT-TOOLCHAIN-COMPACT";
          "MIDNIGHT-TOOLCHAIN-COMPACTC";
          "MIDNIGHT-TOOLCHAIN-FAILED";
          "MIDNIGHT-TOOLCHAIN-SKIPPED";
          "MIDNIGHT-TOOLCHAIN-MISSING";
        ];
      json_path =
        "toolchain manifest status + diagnostics.json machineDiagnostics[] \
         (phase=external-tool)";
      status = Pin_added;
      pin = Some "mzk-n toolchain missing pin";
      gap_owner = None;
      evidence =
        "COMPACT/COMPACTC/FAILED/SKIPPED pinned; MISSING (Warning, \
         backend.ml:15278, reachable with no compact on PATH) had zero \
         pins. Pin drives run_toolchain hermetically (empty PATH + \
         blanked env) and asserts status + machine phase.";
    };
    {
      id = "stale-artifact";
      surface = Stale_artifact;
      failure =
        "stale-artifact detection: per-artifact freshness rows, family \
         summaries, stale-present machine diagnostics blocking promotion";
      codes =
        [
          "stale-official-artifacts-present";
          "stale-official-proof-artifact";
          "freshnessStatus/confirmedStale/potentiallyStale rows";
        ];
      json_path =
        "artifactStalenessSummary families[]/rows[] + proof artifact \
         machineDiagnostics[] (phase=artifact-lifecycle)";
      status = Covered;
      pin = Some "staleness pins (pre-existing)";
      gap_owner = None;
      evidence =
        "stale-official-artifacts-present 5x, \
         stale-official-proof-artifact 2x; family freshness rows pinned \
         via stale-fixture compiles.";
    };
    {
      id = "comparison-terminal-states";
      surface = Comparison;
      failure =
        "comparison terminal states: skipped + 8 readiness blocks + 3 \
         integrity blocks + byte/runtime unavailability + missing \
         references + byte mismatch";
      codes =
        [
          "MIDNIGHT-COMPARISON-SKIPPED-INELIGIBLE";
          "MIDNIGHT-COMPARISON-DRAFT-NOT-READY";
          "MIDNIGHT-COMPARISON-WIRE-PROGRAM-NOT-READY";
          "MIDNIGHT-COMPARISON-RAW-PREVIEW-NOT-READY";
          "MIDNIGHT-COMPARISON-RAW-ENCODER-NOT-READY";
          "MIDNIGHT-COMPARISON-RAW-TEXT-CANDIDATE-NOT-READY";
          "MIDNIGHT-COMPARISON-RAW-ARTIFACT-NOT-READY";
          "MIDNIGHT-COMPARISON-DIRECT-SIDECAR-INTEGRITY";
          "MIDNIGHT-COMPARISON-DIRECT-PAYLOAD-DIGEST-INTEGRITY";
          "MIDNIGHT-COMPARISON-DIRECT-SOURCE-REF-INTEGRITY";
          "MIDNIGHT-COMPARISON-BYTE-UNAVAILABLE";
          "MIDNIGHT-COMPARISON-RUNTIME-UNAVAILABLE";
          "MIDNIGHT-COMPARISON-MANAGED-ZKIR-REFERENCE-MISSING";
          "MIDNIGHT-COMPARISON-MANAGED-RUNTIME-REFERENCE-MISSING";
          "MIDNIGHT-COMPARISON-BYTE-MISMATCH";
        ];
      json_path =
        "contract.direct-zkir-comparison.json rows: comparisonState/ \
         comparisonResult/comparisonKind/machineDiagnostics[] \
         (phase=comparison, code, location digests) + summary counts";
      status = Pin_added;
      pin = Some "mzk-n comparison terminal states (1f)";
      gap_owner = None;
      evidence =
        "Machine path comparison_machine_diagnostics maps every terminal \
         state to a code (comparison.ml:536). Previously pinned via \
         render: BYTE-MISMATCH 3x, MANAGED-ZKIR-REFERENCE-MISSING 2x, \
         MANAGED-RUNTIME-REFERENCE-MISSING 1x. R5 1f pins all 15 \
         (state,result)->code rows + the 2 quiet success pairs by \
         JSON path (target/backendMode/phase/layer/code/location/ \
         redactionStatus/humanMessage).";
    };
    {
      id = "comparison-summary-counts";
      surface = Comparison;
      failure =
        "comparison summary aggregation (top status + availability/match/ \
         release-eligibility counts)";
      codes =
        [
          "byteComparisonAvailableCount/MatchCount/MismatchCount";
          "releaseEligible/Ineligible counts";
        ];
      json_path = "comparison JSON summary count fields + top status";
      status = Covered;
      pin = Some "comparison count pins (pre-existing)";
      gap_owner = None;
      evidence =
        "Count fields pinned in byte-match/mismatch tests (substring on \
         serialized JSON count fields).";
    };
  ]

let surfaces =
  [
    Compile;
    Input_adapter;
    Proof_setup;
    Proof_generation;
    Verifier_reject;
    Emitter_unsupported;
    External_tool;
    Stale_artifact;
    Comparison;
  ]

let surface_name = function
  | Compile -> "compile"
  | Input_adapter -> "input-adapter"
  | Proof_setup -> "proof-setup"
  | Proof_generation -> "proof-generation"
  | Verifier_reject -> "verifier-reject"
  | Emitter_unsupported -> "emitter-unsupported"
  | External_tool -> "external-tool"
  | Stale_artifact -> "stale-artifact"
  | Comparison -> "comparison"

let find id = List.find_opt (fun entry -> String.equal entry.id id) entries

let in_acl_gaps =
  List.filter
    (fun entry ->
      match entry.status with Gap -> entry.gap_owner = None | _ -> false)
    entries

let pin_added_without_pin =
  List.filter
    (fun entry ->
      match (entry.status, entry.pin) with
      | Pin_added, None -> true
      | _ -> false)
    entries
