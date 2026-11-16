(** MZK-R (S7): full-support release gate readiness inventory.

    Three parts (MUS-R6 item 3):

    - {!slices}: S2–S6 closure status with commit/gate evidence per slice
      (sourced from lode/MIDNIGHT_NEXT.md).
    - {!gates}: the S7 gate components (full baseline guard, official
      tool-required suites, Compact/direct comparison fixtures) with
      current state and blockers.
    - {!state_data}: the exact content lode/STATE.md must record,
      assembled as data for controller transcription.

    Every prerequisite is Green (evidence), Blocked (named blocker +
    owner), or Controller (controller-owned closeout item); zero
    unknowns. Machine-checkable facts (artifact names, golden shape
    families, tool versions, guard wiring) are pinned live by the
    MZK-R test. *)

type status = Green | Blocked | Controller

type slice = {
  id : string;
  title : string;
  status : status;
  evidence : string;
}

type gate = {
  id : string;
  title : string;
  status : status;
  blocker : string option;
  owner : string option;
  evidence : string;
}

type state_datum = {
  key : string;
  values : string list;
}

let status_name = function
  | Green -> "green"
  | Blocked -> "blocked"
  | Controller -> "controller"

let slices =
  [
    {
      id = "s2-mzk-j";
      title = "S2 replay/verifier schema freeze (MZK-J)";
      status = Green;
      evidence =
        "Closed e39afa3f2 (docs): freeze fixtures + semantic equality \
         matrix (fe8ff093a), digest binding completeness (d79c7c456), \
         frozen phase/code pins (156ecc247).";
    };
    {
      id = "s3-mzk-u";
      title = "S3 lexer/parser strictness (MZK-U)";
      status = Green;
      evidence =
        "Closed per lode/MIDNIGHT_NEXT.md S3 (lexer keyword table, \
         strict parse); strictness live-pinned by the mzk-p-source-parser \
         golden (CABOL-SYNTAX-ERROR exact replay).";
    };
    {
      id = "s4-mzk-i";
      title = "S4 strict IR admission (MZK-I)";
      status = Green;
      evidence =
        "Closed per lode/MIDNIGHT_NEXT.md S4 (strict IR admission, \
         call-site migrations frozen); lowerer diagnostics live-pinned \
         (MIDNIGHT-UNSTRING-001 golden exact replay). BE-009 make/CI \
         wiring anchor not relocated in-tree; see R6 open questions.";
    };
    {
      id = "s5-mzk-k";
      title = "S5 map membership (MZK-K)";
      status = Green;
      evidence =
        "Decision ABSENT filed 753a8e21e (no official map membership \
         schema upstream); blocked state pinned 34f71c784; upstream-watch \
         in lode/MIDNIGHT_NEXT.md S5 §3. Enrolled transcript-bound reads ARE lowered \
         (Oct 2026 MRE: C1-C5/C7/C8 Map<Bytes<32>, Uint<64>> plus C1 \
         Map<Bytes<32>, Field> insert-unit/present-read/insert-present-read \
         (c1-map-bytes32-field-v1: MAP-DATA-INSERT update_registry plus MAP-DATA-READ \
         insert_and_read_registry [insert5-read4, Field] and read_registry [read4, Field] \
         enrolled in proof_adapter) and witness-guarded c3-map-guarded-bytes32-field-v1 \
         (GET-LOCAL-WITNESS + bboard:pk: persistent_hash + key guard, \
         guarded-insert-unit, guarded-present-read, guarded-insert-present-read \
         plus unguarded helpers) across ZKIR v2 and v3; \
         arithmetic RMW credit/debit/transfer stay Uint<64>-specific; \
         dynamic arbitrary key-absence/member() predicate branching and \
         nested/arbitrary maps stay out of scope. Outcome recorded as known gap, \
         not a blocker.";
    };
    {
      id = "s6-mzk-n";
      title = "S6 machine failure schema (MZK-N)";
      status = Green;
      evidence =
        "Closed 7368cbe06 (docs): 10 R5 commits, 9-surface inventory, 31 \
         MZK-N tests; gate green after 'official direct external proof \
         tool lifecycle' rerun (1290s, exit 0).";
    };
    {
      id = "s6-mzk-o";
      title = "S6 lowerer-shape inventory (MZK-O)";
      status = Green;
      evidence =
        "Closed ddcedb385 (docs): generic fallbacks eliminated, S2/S3 \
         DEFER-NAMED preconditions pinned; unlowered guard wired into \
         make + CI (88bba6f2c).";
    };
    {
      id = "s6-mzk-p";
      title = "S6 generated property replay broadening (MZK-P)";
      status = Green;
      evidence =
        "This round: gap inventory + closure pin (e828ad8d7), ABI \
         value/output legs (df3c555c1), standalone exact-replay legs + 9 \
         goldens (0a07e1ecf); NEEDS-PROPERTY prescriptions recorded for \
         map read-modify scenarios + shrink integration. R10 Item 1 \
         (P1): map-state model + generated-model-map-read-modify legs \
         ship read-after-write/missing-key coverage (read-modify output \
         promotion still blocked, MZK-K-adjacent). R10 Item 2 (P2): \
         input-level integer/bytes shrinkers + runner wiring behind \
         --shrink-limit ship with generated-model-input-shrinkers legs.";
    };
    {
      id = "s6-mzk-q";
      title = "S6 target evolution buffer (MZK-Q)";
      status = Green;
      evidence =
        "Target evolution buffer: ledger-v8/ZKIR v2 remains the default; \
         ledger-v9/ZKIR v3 (--ir-major 3, v3 JSON + .bzkir, profile \
         test/midnight_product/fixtures/profile-v9-zkir-v3.json) is implemented \
         opt-in per lode/CURRENT-LIMITATIONS.md §3; evolution beyond v9/v3 stays \
         out of scope, recorded as known gap.";
    };
  ]

let gates =
  [
    {
      id = "g-baseline-guard";
      title = "S7 full baseline guard";
      status = Green;
      blocker = None;
      owner = None;
      evidence =
        "scripts/test/midnight_unlowered_guard.sh PASS (29 sources, no \
         retired tokens); make test-midnight-unlowered-guard \
         (Makefile:243); CI step (.github/workflows/ci.yml:26).";
    };
    {
      id = "g-tool-suites";
      title = "S7 official tool-required suites";
      status = Green;
      blocker = None;
      owner = None;
      evidence =
        "2026-09-29 audited execution (R12 Item 1, dossier \
         zkir-real-tool-audit-2026-09-29): zkir 2.1.0 binary sha256 \
         ad0ab522f9f513614f21544043e55f3c17d3a8c9c6de667ffad102e64b0f702a; \
         serializer mock-compile exit 0 (k=13, rows=2024), promoted \
         text d7f8d21a38f4533bfc3a0305730d9efd4bedbba770af8e188561d3ea51deedf6; \
         proof-tool compile exit 0, bzkir \
         915bab14373d456f43ea6196618bf3a6d5220b7df76133b72569fe5b78e3ab66, \
         prover \
         45695a20d2bb7d85843329cb9050e198b7f4670ac537ae573338f340fc71951d, \
         verifier \
         873cd0a65dc702459417a9fee908b4267d18f14725fd7a078e3b91cdda6be1e5; \
         runner prove-and-verify exit 0 (R12 Item 4 Route A in-process \
         adapter 0.7.0, dossier zkir-proof-runner-adapter-2026-09-29), \
         audit exit 0, officialZkir:true promotion-decided. R5 Q4 \
         SUFFICIENT basis unchanged for toolchain tests (fake scripts); \
         all evidence rows flipped (runner row carries adapter binary + \
         return-value digests).";
    };
    {
      id = "g-comparison-fixtures";
      title = "S7 Compact/direct comparison fixtures";
      status = Green;
      blocker = None;
      owner = None;
      evidence =
        "MUS-R12 Item 3: 12-file managed-reference family \
         (privacy_bulletin_board/\
         managed-reference-compact-0.31.1-ledger-8.0.2/, compactc 0.31.1 / \
         language 0.23.0 / ledger-8.0.2; dossier \
         lode/critical-review/zkir-compact-toolchain-2026-09-29/\
         EVIDENCE.md); wired test executes the advisory comparison to a \
         real byte-mismatch (not waiting-for-managed-zkir-reference). \
         Advisory-to-required flip remains a controller decision.";
    };
    {
      id = "g-state-transcription";
      title = "S7 lode/STATE.md transcription";
      status = Green;
      blocker = None;
      owner = None;
      evidence =
        "Controller closeout transcription landed as 71cc3858e \
         (docs(midnight): S7 STATE.md transcription — R12/R13 executed \
         truth): matrix 11G/0B/1C -> all-Green, known gaps re-stated to \
         post-R12 truth, audited tool instances recorded (zkir 2.1.0 \
         rebuilt + audit byte-identical, Route A proof-runner adapter \
         0.7.0, compactc 0.31.1 advisory comparison fixtures).";
    };
  ]

let state_data =
  [
    {
      key = "supported-source-shapes";
      values =
        [
          "golden:disclosed_scalar_ledger_write";
          "golden:field_public_return";
          "golden:ledger_group_leaf_read";
          "golden:ledger_read_abi";
          "golden:map_data_insert";
          "golden:map_data_read";
          "golden:map_insert_abi";
          "golden:map_insert_twice";
          "golden:map_read_js";
          "golden:privacy_bulletin_board";
          "golden:pure_hash_commitment";
          "golden:r7_dyn_if_defer";
          "golden:r7_dyn_until";
          "golden:r7_dyn_varying";
          "golden:r7_inspect_replacing";
          "golden:r7_inspect_tally";
          "golden:scalar_public_return";
          "golden:vector_boundary";
          "blocked:map-lookup-selected-value-membership (MZK-K ABSENT; \
           enrolled transcript-bound reads for C1-C5/C7/C8 Uint64 + C1 Field \
           insert-unit/present-read/insert-present-read (c1-map-bytes32-field-v1 incl. \
           MAP-DATA-READ proof_adapter rows) and witness-guarded \
           c3-map-guarded-bytes32-field-v1 ARE lowered Oct 2026 MRE across ZKIR v2 and v3)";
          "blocked:map read-modify output promotion \
           (blocked-map-output-semantics-not-lowered; arithmetic RMW credit/debit/transfer \
           and multi-key/cross-cell value transfers stay Uint<64>-specific; Field has no \
           ordered non-negative balance subtraction)";
          "deferred:S5-undeclared-length-of (DEFER-NAMED)";
        ];
    };
    {
      key = "commands";
      values =
        [
          "cabol compile [--midnight-summary-json] FILE (COMPILER-TARGET. \
           MIDNIGHT-ZKIR-V1)";
          "cabol replay [--replay-json] PATH (invalid-profile / \
           proof-runner / direct-comparison artifacts)";
        ];
    };
    {
      key = "artifact-names";
      values =
        [
          "contract.midnight-ir.json";
          "contract.midnight-abi.json";
          "contract.compact";
          "contract.direct-zkir-plan.json";
          "contract.direct-zkir-draft.json";
          "contract.direct-zkir-wire-program.json";
          "contract.direct-zkir-encoder-input.json";
          "contract.direct-zkir-official-emitter.json";
          "contract.direct-zkir-official-emitter.map.json";
          "contract.direct-zkir-official-text.json";
          "contract.direct-zkir-raw-preview.json";
          "contract.direct-zkir-raw-encoder.json";
          "contract.direct-zkir-raw-text.json";
          "contract.direct-zkir-comparison.json";
          "contract.proof-artifacts.json";
          "contract.midnight-artifacts.json";
        ];
    };
    {
      key = "tool-versions";
      values =
        [
          "ledger:@midnight-ntwrk/ledger-v8@8.0.3";
          "ledger-ref:ledger-8:b3551952593f44e82308ca4802bfb849453ea199";
          "zkir-crate:midnight-zkir@2.1.0";
          "serializer-contract:midnight-zkir-ir-json-v2";
          "serializer-contract-version:midnight-zkir-2.1.0-ledger-8-b355195";
          "proof-tool-contract:midnight-zkir-proof-artifact-compile-v1";
          "proof-runner-contract:midnight-zkir-proof-runner-replay-v1";
          "proof-contract-version:ledger-v8-8.0.3-zkir-2.1.0";
          "serializer-binary:zkir";
          "proof-tool-binary:zkir";
          "proof-runner-binary:midnight-proof-runner";
          "ir-source-format:serde-json-ir-source-v2-generic";
          "instruction-set:ir-source-v2.1";
          "opt-in:ledger-v9@9.1.0.1 + zkir-3.0.0/3.1.0 (--ir-major 3, v3 JSON + .bzkir)";
          "opt-in:ir-source-format-v3:serde-json-ir-source-v3-generic";
          "opt-in:instruction-set-v3:ir-source-v3";
        ];
    };
    {
      key = "verification-commands";
      values =
        [
          "dune build --build-dir=_build_midnight -j 1 \
           test/test_midnight.exe src/cabol.exe";
          "_build_midnight/default/test/test_midnight.exe (sequential \
           OUnit; 'official direct external proof tool lifecycle' needs \
           ~1300s, no shorter timeout)";
          "bash scripts/test/midnight_unlowered_guard.sh";
          "_build_midnight/default/src/cabol.exe replay \
           test/golden/midnight/mzk_p_replay/<family>.json";
          "make test-midnight-unlowered-guard";
        ];
    };
    {
      key = "known-gaps";
      values =
        [
          "MZK-K ABSENT: no official map membership schema upstream \
           (blocked-state pinned, upstream-watch filed); enrolled transcript-bound \
           reads ARE lowered (Oct 2026 MRE: C1-C5/C7/C8 Uint64 + C1 Field \
           insert-unit/present-read/insert-present-read (c1-map-bytes32-field-v1 incl. \
           MAP-DATA-READ insert_and_read_registry [insert5-read4, Field] and read_registry \
           [read4, Field] enrolled in proof_adapter) and witness-guarded \
           c3-map-guarded-bytes32-field-v1 across ZKIR v2 and v3); arithmetic RMW \
           credit/debit/transfer and multi-key/cross-cell transfers stay Uint<64>-specific \
           (Field has no ordered non-negative balance subtraction); member()/arbitrary \
           key-absence/nested maps stay out of scope";
          "S6 target evolution buffer: ledger-v8/ZKIR v2 default; ledger-v9/ZKIR v3 \
           (--ir-major 3, v3 JSON + .bzkir + ledger-v9 profile) implemented opt-in \
           (MZK-Q CLI/LSP closed R8 + aa838abc9); evolution beyond v9/v3 deferred";
          "Scalar USAGE DATA lowers to Field (public input, identity<Field>, \
           GOBACK RETURNING, disclosed scalar writes incl. C1 Field map values); \
           raw-data ledger scalar/witness boundaries outside enrolled shapes stay \
           fail-closed at the product JS codec unless canonical Field is used";
          "official proof-runner gate: audited-executed 2026-09-29 \
           via Route A in-process adapter 0.7.0 (audit exit 0, \
           officialZkir:true); serializer/proof-tool audited-executed \
           2026-09-29";
          "Compact/direct comparison fixtures landed advisory \
           (compactc 0.31.1 managed references; comparison executes to \
           byte-mismatch-present; required-flip is controller-owned)";
        ];
    };
  ]

let find_slice id =
  List.find_opt (fun (slice : slice) -> String.equal slice.id id) slices

let find_gate id = List.find_opt (fun (gate : gate) -> String.equal gate.id id) gates

let find_datum key =
  List.find_opt (fun (datum : state_datum) -> String.equal datum.key key) state_data

let slices_missing_evidence =
  List.filter
    (fun (slice : slice) -> String.trim slice.evidence = "")
    slices

let gates_missing_evidence =
  List.filter (fun (gate : gate) -> String.trim gate.evidence = "") gates

let blocked_without_owner =
  List.filter
    (fun gate ->
      gate.status = Blocked
      && (gate.blocker = None || gate.owner = None))
    gates

let controller_without_owner =
  List.filter
    (fun gate -> gate.status = Controller && gate.owner = None)
    gates
