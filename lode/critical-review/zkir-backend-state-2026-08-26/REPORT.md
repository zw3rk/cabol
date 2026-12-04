# CABOL Midnight/ZKIR Backend — Current State Report

**Date:** 2026-08-26.
**Method:** background explore-agent dossier (`keen-indigo-lynx`, tree state
2026-08-23), preserved verbatim per the preserve-reviews rule. Spot-checked
against HEAD before filing: backend modes enum
(`src/midnight/backend.ml:18-22`), trust-boundary evidence rows
(`src/midnight/official_external_contract.ml:95-125`), advisory comparison
gate (`backend.ml:1474-1476`).

**Companion plan:** `lode/MIDNIGHT_NEXT.md`.

**Research scope:** `src/midnight/*`, pipeline wiring (`src/cabol.ml`,
`src/cli_args.ml`, `src/batch_compile.ml`, `src/parser/parser.mly`,
`src/validation/validator.ml`), LSP surface (`src/lsp/compile_helper.{ml,mli}`,
`src/lsp/README.md`), `examples/midnight/**`, tests (`test/test_midnight.ml`,
`Makefile`, goldens, property suites), and `lode/` documentation.

---

## 1. WHAT IT IS

The Midnight backend is CABOL's **second compilation target**, declared in source as `COMPILER-TARGET. MIDNIGHT-ZKIR-V1.` and parsed alongside `CARDANO-UPLC-V3` (`src/parser/parser.mly:196-208`). `PLUTUS-UPLC-V3` is deliberately *not* an alias and produces a targeted diagnostic (`parser.mly:201-203`). Unlike the Cardano path, it does **not** go through CPS→UPLC; it lowers the CABOL AST to a CABOL-owned Midnight IR, then to Compact source plus a family of ZKIR-oriented analysis/handoff artifacts (`lode/SUBSTRATE_OVERVIEW.md:31`, `lode/ARCHITECTURE.md:53-64`, `247`).

**Relationship to Midnight artifacts.** ZKIR is Midnight's zero-knowledge intermediate representation; `.zkir` is its textual form, `.bzkir` the binary circuit, with `.prover`/`.verifier` keys produced by proof-artifact generation. CABOL's split of ownership is recorded in machine-readable form ("hybrid-cabol-text-serializer-delegated-proof-artifacts", `src/midnight/backend.ml:364-490`):

| Owner | Artifacts |
|---|---|
| **CABOL always** | `contract.midnight-ir.json` (IR + source spans), `contract.compact` (Compact source, pragma `>= 0.23`, `src/midnight/compact_gen.ml:4-10`), `contract.midnight-abi.json` (`cabol-midnight-abi-v1`, schema 3 — `backend.ml:23-27`; contains `contractInterface`, `inputAdapterContract`, `proofPlan`), the full experimental direct-ZKIR handoff tree, comparison JSON, `contract.midnight-artifacts.json` manifest, `contract.proof-artifacts.json`, `contract.midnight-proof-runner-replay.json`, `diagnostics.json` |
| **Compact toolchain (optional, current production default)** | `compiler/contract-info.json`, `contract/index.{js,d.ts,js.map}`, `zkir/*.zkir|.bzkir`, `keys/*.prover|.verifier` — required-artifact set enforced in `required_artifact_problems` (`backend.ml:1858-1878`), run only when `compact`/`compactc` exist (`16158-16167`) |
| **Official Midnight tools (gated/delegated)** | binary `.bzkir` + keys via a pinned external `zkir` command (`CABOL_MIDNIGHT_OFFICIAL_PROOF_TOOL*` env contracts, `backend.ml:178-219, 5624`); prove/verify via `midnight-proof-runner` (`prove-and-verify` command template) |

The pinned upstream contract is stable **ledger-v8 / `@midnight-ntwrk/ledger-v8` 8.0.3 / `midnight-zkir` crate 2.1.0 / IrSource JSON v2.1 / instruction set `ir-source-v2.1`**, with binaries `zkir` (serializer/proof tool) and `midnight-proof-runner` (`src/midnight/official_external_contract.ml:1-37`). Ledger-v9 / ZKIR 2.2.0 (node 2.0.0-alpha.1) is recorded as *observed-not-selected* pre-release with an explicit "do-not-retarget-without-explicit-slice" policy (`official_external_contract.ml:32-37, 164-180`). Evidence rows honestly carry `publicExecutionEvidenceStatus: pending-audited-real-tool-contract`, and the proof-runner row is `public-runner-contract-evidence-unavailable`, `not-release-eligible-without-audited-runner-evidence`, `test-harness-only` (`official_external_contract.ml:45-153`).

Every artifact self-describes honesty flags: `officialZkir: false` and `rawZkirEmitted: false` unless the *entire* official chain succeeds — serializer promotion + proof-tool lifecycle + proof-runner prove-and-verify + digest binding (`backend.ml:16337-16351`).

---

## 2. ARCHITECTURE / PIPELINE

### 2.1 Library layout

One dune library `cabol.midnight`, 19 modules (`src/midnight/dune:1-24`):

| Module | Size | Role |
|---|---|---|
| `midnight_ir.ml` | 13,729 ln | CABOL-owned IR: `storage_class = Working/Ledger/Witness/Linkage`, statements `Assign/MapInsert/If/Reject/HostCall/Display/Return/ExitCircuit` (`midnight_ir.ml:3-181`), lowering, diagnostics, JSON |
| `compact_gen.ml` | 506 ln | Compact renderer (`render` at `compact_gen.ml:490`) |
| `direct_zkir_plan.ml` | 3,569 ln | Per-circuit eligibility planning (`to_yojson`/`render` `3522-3569`) |
| `direct_zkir_boundary.ml` | 1,653 ln | Proof-boundary metadata: ledger reads/writes, witness callbacks (`to_yojson` `1614-1650`) |
| `direct_zkir_draft.ml` | 634 ln | Draft instruction stream (`613-634`) |
| `direct_zkir_wire_program.ml` | 545 ln | Validated internal wire program (`492-545`) |
| `direct_zkir_encoder_input.ml` | ~700 ln | Normalized encoder-input handoff (`620-675`) |
| `direct_zkir_emit.ml` | 12,798 ln | Typed official-direct emitter model (`1715-1756`), emitter source map (`1883-1912`), official-text AST/candidate (`12430-12552`), IrSource JSON v2.1 candidate writer, serializer-pin contract (`11912`) |
| `direct_zkir_raw_preview.ml` | ~1,020 ln | Experimental raw preview text + map/program sidecars (`920-1018`) |
| `direct_zkir_raw_encoder.ml` | 562 ln | Experimental raw-encoder handoff (`485-562`) |
| `direct_zkir_raw_text.ml` | ~640 ln | Experimental raw text candidate (`485-603`) |
| `direct_zkir_raw_artifact.ml` | 1,321 ln | Packaged `.zkir.experimental` raw artifacts (`1188-1321`; suffix at line 44) |
| `direct_zkir_comparison.ml` | 2,395 ln | Direct-vs-managed reference comparison, digest integrity (`1972-2091`) |
| `backend.ml` | 16,426 ln | Orchestration: modes, official tool/runner contracts & pins, manifest, proof index, replay artifact |
| `input_adapter.ml` | 841 ln | Boundary value validation; failure phases `Input_adapter`/`Proof_setup` (`input_adapter.ml:12-21`) |
| `replay_file.ml` | 5,541 ln | Standalone `cabol replay` validation engine (`summary` at `replay_file.ml:5493-5523`; dispatched from `src/cabol.ml:594-596`) |
| `field_policy.ml` | 79 ln | BLS12-381 scalar field modulus/max, range policy `compact-v1-scalar-field` (`field_policy.ml:3-15`) |
| `official_external_contract.ml` | 243 ln | External contract decision + evidence rows |
| `cli_summary.ml` | 176 ln | `--midnight-summary-json` projection |

### 2.2 Stage flow per compile

CLI dispatch: `cabol compile` reads the target from source (`Ast.MidnightZkirV1` → `compile_midnight_file`, `src/batch_compile.ml:207-208`), writes to `<output>.midnight/` (`batch_compile.ml:15-16`), warns `MIDNIGHT-SOURCEMAP-SKIP` because `--source-map` is Cardano-UPLC-only (`batch_compile.ml:168`), errors `MIDNIGHT-SUMMARY-001` if `--midnight-summary-json` is used on a non-Midnight target (`210-212`).

Core orchestration `Backend.compile_to_directory` (`backend.ml:16405-16423`) → frontend diagnostics → `Midnight_ir.lower_program` → `compile_ir_to_directory` (`15986-16403`):

```
COMPILER-TARGET. MIDNIGHT-ZKIR-V1. source
 → parser + target-specific validation   (src/validation/validator.ml:358-429)
 → Midnight_ir.lower_program             [CABOL-owned IR]
 → Compact_gen.render                    → contract.compact
 → midnight_abi                          → contract.midnight-abi.json (+proofPlan)
 → Direct_zkir_plan/Boundary/Draft/Wire_program/Encoder_input
 → Direct_zkir_emit (typed model, emitter map, official text, IrSource candidates)
 → Direct_zkir_raw_preview/Raw_encoder/Raw_text/Raw_artifact (+per-circuit sidecars)
 → toolchain step (mode-dependent; backend.ml:16158-16167):
     Compact_managed_zkir        → invoke compact/compactc if present
     Experimental_direct_handoff → no invocation (report-only, 15163-15165)
     Official_direct_zkir        → serializer/proof-tool/proof-runner gates
 → Direct_zkir_comparison                → contract.direct-zkir-comparison.json
 → provisional proof index if replay requested (16299-16317)
 → contract.midnight-proof-runner-replay.json (16368-16374)
 → contract.midnight-artifacts.json + diagnostics.json
```

All 13 top-level direct-ZKIR artifacts and expected contents are enumerated for digest self-checks in `direct_zkir_artifact_expected_contents` (`backend.ml:842-859`); each written file records byte length + MD5/SHA-256 digest and `matchesExpectedContentDigest` (`artifact_status_with_expected_json`, `backend.ml:789-809`).

### 2.3 Backend modes

`Compact_managed_zkir | Experimental_direct_handoff | Official_direct_zkir` (`backend.ml:18-22`); default `compact-managed-zkir` (`228`). `official-direct-zkir` is listed as **unavailable** by default: `effective_backend_mode` returns `None` (`239-242`), and the mode-policy message states it "is declared as a future backend mode but is unavailable until CABOL owns official ZKIR emission, binary/key generation, and ABI validation end to end" (`backend.ml:530-534`). It becomes selectable only after a compile proves the whole chain (`backend_mode_*_for_compile`, `244-263`).

### 2.4 The official-direct gate chain (fail-closed)

1. **Serializer pin intake** — `--midnight-official-serializer-pin` / env (`src/cli_args.ml:136-141, 243-251`); pin shapes validated against the selected crate/IrSource/instruction-set versions (`cabol-official-zkir-serializer-pin` formats, `direct_zkir_emit.ml:276-601`).
2. **Candidate-input preflight** — digests, byte/line counts, source-map line consecutiveness, IrSource v2.1 JSON shape (`major/minor = 2/1`, `do_communications_commitment: true`, `backend.ml:3375-3417`); explicitly asserts `externalValidationImplemented == false` and `readyForOfficialZkir == false` remain honest (`3530-3542`).
3. **External serializer validation** — configured `zkir` binary, version probe + `mock-compile` per candidate (`cabol-official-irsource-external-validation`, `backend.ml:4145`).
4. **Promotion** — validated candidates copied to `direct-zkir/official/<circuit>.zkir` + `.zkir.map.json` (`official_direct_artifact_path`, `backend.ml:1948-1950`); pre-existing/stale outputs never trusted (`1457-1464`, staleness summary format at `6978`).
5. **Proof tool lifecycle** — strict command-contract pins: version probe must name the declared binary, compile command must contain `compile` + placeholders `<official-zkir-text> <official-zkir-source-map> <contract.midnight-abi.json> <binary-zkir-output> <prover-key-output> <verifier-key-output>` (`backend.ml:2565-2617`); verified pins must match the selected contract name/version/authority/source URI/ref/digest (`2622-2666`).
6. **Proof runner** — analogous pins for `prove-and-verify` with `<replay-input.json>`/`<proof-output.json>`/`<verification-output.json>` placeholders (`2765-2816`); legacy boolean "verified" env flag reported but not trusted (`backend.ml:434-437`); multi-circuit contracts enforce a fail-closed **replay coverage gate** (a single-circuit verified success cannot promote contract-wide official success — test `single-circuit bulletin board verified official replay is coverage gated`, `test/test_midnight.ml:62449-62450`).
7. **Promotion decision** — `official_direct_success` requires every gate green (`backend.ml:16337-16351`); readiness JSON reports staged blockers `blocked-before-binary-key-lifecycle` → `blocked-before-proof-runner-trusted-success` → `blocked-before-official-backend-promotion` → `promoted-official-direct-zkir` (`15440-15476`).

### 2.5 Comparison vs managed references

`Direct_zkir_comparison.to_yojson_from_artifacts` cross-checks the direct chain against Compact-generated managed ZKIR (from `--midnight-managed-reference-root` or the toolchain manifest), verifying per-circuit payload digests across preview/encoder/text/artifact sidecars and `sourceInstructionRef` integrity (`direct_zkir_comparison.ml:1972-2091`; readiness predicate `direct_handoff_ready` in `backend.ml:1003-1013`). In the shipped example the result is honest: `"status": "waiting-for-managed-zkir-reference"`, `managedReferenceProvenance: "managed-reference-unavailable-or-untrusted"`, `managedReferenceReleaseEligible: false` (`examples/midnight/privacy_bulletin_board.midnight/contract.direct-zkir-comparison.json:5, 51-59`). The whole gate is currently **advisory**: `"promotionGateMode": "advisory-until-public-compact-comparison-is-required-v1"`, `enforcedForOfficialSuccess: false` (`backend.ml:1473-1476`).

### 2.6 CLI / LSP surfaces

- Flags: `--midnight-backend`, `--midnight-summary-json`, `--midnight-managed-reference-root DIR`, `--midnight-official-serializer-pin FILE` (`cli_args.ml:219-251`); separate `replay` subcommand with `--replay-input`/`--replay-json` restricted to it (`225-239, 297-300`).
- LSP: `Compile_helper.compile_to_midnight` returns the full in-memory artifact bundle without invoking Compact or writing files (`src/lsp/compile_helper.mli:9-73`; implementation previews in `compile_helper.ml`, e.g. `midnight_preview_summary_json` at 517+, disabled-toolchain manifest at 70-76, sentinel output dir `__cabol_lsp_midnight_preview_no_artifacts__` at 79-81). Command `cabol.compileToMidnight` is advertised and wired to a code lens "Show generated Midnight" for Midnight documents (`src/lsp/cabol_lsp_server.ml:379, 986-987, 1057-1105`); `backendMode` is pinned to `experimental-direct-handoff` for previews (`src/lsp/README.md:27`). Cross-target misuse is rejected with targeted messages (`compile_helper.ml:65-68`).

---

## 3. LANGUAGE SURFACE (Midnight-only)

Parsed in `parser.mly`; enforced per-target in `validator.ml`.

**Required target:** `CONFIGURATION SECTION` must carry `COMPILER-TARGET.` — missing it fails with both canonical spellings (`parser.mly:185-194`).

**Midnight-only constructs** (rejected under `CARDANO-UPLC-V3` with TARGET001–TARGET004/TARGET007/TARGET008/TARGET018, `validator.ml:363-392`):
- `LEDGER-STORAGE SECTION` / `WITNESS-STORAGE SECTION` data divisions (`parser.mly:320-328`).
- `ENTRY-POINT name [USING args].` procedure entries (`parser.mly:1518`) — Midnight requires ≥1 (`TARGET005`, `validator.ml:394-396`); USING args must be declared in LINKAGE SECTION (`TARGET014`, `350-354`), duplicates diagnosed (`TARGET015/017`, `334-349, 340-348`).
- Types: `OCTET-VECTOR LENGTH N` (sugar for `PIC X(N) USAGE IS OCTET-VECTOR`), misspelling `OCTET-ECTOR` gets a suggestion diagnostic, not an alias (`parser.mly:440-445`); `ZK-FIELD-ELEMENT` / `COMPUTATIONAL-X` (sugar for `PIC 9(78) USAGE IS COMPUTATIONAL-X`) (`parser.mly:447, 461-463, 521-523`); `PIC BOOLEAN` (`is_midnight_boolean_picture`, `validator.ml:33, 372-375`). Mixing domains (`OCTET-VECTOR … USAGE IS ZK-FIELD-ELEMENT`) is a typed error per the design contract (`lode/MIDNIGHT_ZKIR_TARGET_DESIGN.md:120, 241`).
- Disclosure writes: `MOVE src TO dst WITH DISCLOSURE` (`parser.mly:1704`), alias `DISCLOSE src TO dst`; the reversed draft form `DISCLOSE dst FROM src` is a parse diagnostic with fix-it, never repaired by operand swapping (`parser.mly:1712`); arithmetic disclosure variants (`ADD/SUBTRACT ... WITH DISCLOSURE`, `MOVE CORRESPONDING ... WITH DISCLOSURE`) count as Midnight-only (`validator.ml:257-263`).
- `REJECT-TRANSACTION [BECAUSE reason] CODE "code"` — structured rejection; bare Cardano `REJECT` is refused under Midnight (`parser.mly:1904`; `validator.ml:295-297`).
- `FUNCTION PERSISTENT-HASH(...)` intrinsic expression; `CALL "PERSISTENT-HASH"`/`CALL PERSISTENT-HASH` is `TARGET016` with fix-it (`validator.ml:308-311, 426-428`).
- `EXIT-CIRCUIT`, `GOBACK RETURNING x` semantics, `EXIT PERFORM` loop exits (lowering covered by tests, `test/test_midnight.ml` suite).

**Cardano-only constructs rejected under Midnight** (`validator.ml:393-429`): BLASTER SECTION (TARGET006), SCRIPT-PURPOSE (TARGET009), ON-CHAIN-IO SELECT (TARGET010), validator paragraphs (TARGET011 — "use ENTRY-POINT definitions"), Blockchain usages like PKH/Lovelace (TARGET012), `VALIDATE`, `ASSERT`, `INSPECT ... FOR ANY ASSET` (TARGET013 with per-statement guidance, e.g. use ledger MAP-OF lookups instead).

**Bounded loops/unrolling:** static `PERFORM VARYING`/`PERFORM UNTIL` fully unrolled when bounds are compile-time; public-runtime bounds lower as bounded dynamic unrolls with snapshot FROM/BY, `BY = 0` rejection, active guards, and an unroll limit diagnostic (`lode/STATE.md:163-166`; tests "perform varying zero step is diagnostic", "perform varying unroll limit is diagnostic", `test/test_midnight.ml:63587-63590`).

**Maps:** `MAP-OF BYTESTRING|INTEGER|DATA` lowers to Compact `Map<K,V>`; `MAP-NAME(KEY)` lookup; disclosed insert and integer read-modify-write; ledger maps are the only mutable map storage; linkage maps are read-only inputs; working/witness `MAP-OF` declarations remain diagnostics (`lode/STATE.md:158-168`).

**Privacy/taint checking:** witness-derived values are private-tainted; `DISPLAY` of witness-tainted data, private-condition ledger writes/displays/exits controlling public continuation, and private evaluate/search flows are all diagnostics (extensive negative tests, `test/test_midnight.ml:63159-63231`).

---

## 4. MATURITY ASSESSMENT (per stage/artifact)

| Stage / artifact | Verdict | Evidence |
|---|---|---|
| Target parsing + validation rules | **Production-quality (within scope)** | Precise codes TARGET001–TARGET018 with actionable messages (`validator.ml:358-429`); dedicated parse tests (`test/test_features.ml:131-341`) |
| Midnight IR + lowering | **Solid / product-grade for supported shapes** | 13.7k-line module; golden ABI/IR fixtures pass ("bulletin board matches golden", "pure hash commitment matches golden", "ledger read ABI matches golden", "map insert ABI matches golden", `test/test_midnight.ml:62964-62971`; `test/golden/midnight/*`) |
| Compact source generation | **Solid**, but toolchain optional | `MIDNIGHT-TOOLCHAIN-MISSING` is only a warning; the checked-in example was regenerated **without** compact on PATH (`examples/midnight/privacy_bulletin_board.midnight/diagnostics.json:3-14`) |
| Direct-ZKIR handoff chain (plan/boundary/draft/wire/encoder-input/raw-preview/raw-encoder/raw-text/raw-artifact) | **Experimental research preview** | Every artifact self-labels: `artifactKind: "cabol-experimental-*"` and messages "This is not official Midnight ZKIR…" (`direct_zkir_boundary.ml:1647-1649`, `direct_zkir_wire_program.ml:538-540`, `direct_zkir_raw_preview.ml:977`, `direct_zkir_raw_encoder.ml:538-541`, `direct_zkir_raw_text.ml:635-636`, `direct_zkir_raw_artifact.ml:1269-1277`); stage string `experimental-raw-artifact` (`backend.ml:1204`) |
| Official emitter model + emitter map | **Typed-model scaffolding only** | `officialEmitterAvailable: false`, `officialEmissionReady: false`, blocker `official-format-unimplemented` (`direct_zkir_emit.ml:1730-1738, 1711`); map preserves refs with `futureZkirLine/Column: null` (`1835-1836, 1901`) |
| Official-text candidate (.zkir.candidate + .map.json) | **Validator-gated candidate** | Header `official-zkir=false / official-format-finalized=false` (`examples/.../post_message.zkir.candidate:1-4`); message "candidates are not official Midnight ZKIR" (`direct_zkir_emit.ml:12549-12551`) |
| IrSource JSON v2.1 candidate (`.ir-source-v2.zkir`) | **First writer slices done; externally unvalidated** | Real op stream (`constrain_bits`, `declare_pub_input`, `pi_skip`, `persistent_hash`, `assert`, `output` — example file lines 1-57); validation intentionally asserts `externalValidationImplemented:false` (`backend.ml:3530-3542`) |
| Official serializer/proof-tool/proof-runner integration | **Contract-complete, execution-unaudited (fake-lifecycle tested)** | Full pin schemas + failure vocabularies (`backend.ml:1988-2939`); fake tool/runner lifecycle tests cover missing/empty/stale/incompatible-version/nonzero-exit, all fail-closed (`test/test_midnight.ml:62439-62460`); selected evidence stays `pending-audited-real-tool-contract` (`official_external_contract.ml:46-59`) |
| Managed-reference comparison | **Working but advisory-only** | `enforcedForOfficialSuccess: false`, `promotionGateMode: advisory-…` (`backend.ml:1471-1476`); example shows `waiting-for-managed-zkir-reference` |
| Input adapter / boundary validation | **Strong** | Phased `input-adapter`/`proof-setup` diagnostics, redaction of private payloads, exact-width checks, map/vector/group handling (`input_adapter.ml:1-70`; tests `test/test_midnight.ml:62988-63030`) |
| Replay validation (`cabol replay`) | **Strong, property-backed** | Machine-checked schema fields phase/layer/code/locationKind (`replay_file.ml:220-227`), exact/generic replay classes, redaction assertions `privatePayloadsRedacted:true` (`replay_file.ml:4129-4130`); Makefile property matrix (`Makefile:99-120`) |
| LSP preview | **Done (in-memory)**; editor UI wiring pending | `src/lsp/README.md:27` (capability DONE) vs `103-116` (VSCode-side wiring listed as follow-up) |
| Example regeneration | **Current, but toolchain-less** | Artifact tree fully populated and internally consistent (`contract.midnight-artifacts.json:1-33` shows `officialZkir:false`, `unavailableModes:["official-direct-zkir"]`; comparison shows untrusted provenance) |

---

## 5. GAPS / MISSING WORK

From the authoritative checklist (`lode/MIDNIGHT_ZKIR_TARGET_DESIGN.md:1144-1488`, esp. "Authoritative Open TODO At HEAD" `1407+`), `lode/ROADMAP.md:1707-1818`, `lode/SESSION-2026-07-01.md:225-252`, and code:

1. **No audited real-tool execution.** Serializer/proof-tool/proof-runner pins validate shape/provenance only — `trustBoundary: "pin-validation-only-until-audited-tool-evidence"` (`official_external_contract.ml:97-98, 121-122, 147-148`); the runner row is explicitly `test-harness-only`. No default tool discovery / tool-required policy exists yet (open item MZK-F/G, design doc `1185-1191`).
2. **Official text serialization not finalized.** `officialFormatFinalized: false` everywhere; `officialSerializerImplemented`, `officialIrSourceJsonExternalValidationImplemented` remain false-by-construction (`backend.ml:3530-3542`; `direct_zkir_emit.ml:12502-12507`).
3. **Map lookup official promotion blocked.** Candidate path refuses to scalarize `MAP-OF`, emits `mapLookupEvidenceLowering` rows with blockers, binds commitments — but "deliberately does not promote map lookup circuits yet. Add real membership proof lowering next." (design doc `1240-1254`; fail-closed summary `direct_zkir_emit.ml:12661-12676`).
4. **Witness/private-input promotion (MZK-M) and ledger-write promotion (MZK-L) partial**; bulletin-board post/clear flows validated per-entry and as a versioned bundle, but release readiness needs audited Compact/direct comparison beyond the fake harness (design doc `1255-1267`).

5. **ABI v1 freeze packet not yet formally reviewed/frozen** — "Do not broaden raw ZKIR emission again until this packet is reviewed" (design doc `1285-1290`); breaking changes require schema bump + synchronized fixtures (`76-82`).
6. **Unsupported-shape diagnostics still being closed (MZK-N/O):** maps, bounded dynamic loops, dynamic string/table/search shapes, branch/state merge semantics, nested exits (design doc `1268-1272`). Several branch-merge cases already fail closed in tests (`branch working assignment cross merge`, `multi-target … stays path sensitive`, `test/test_midnight.ml:62784-62963`).
7. **Working-storage/witness `MAP-OF` declarations remain diagnostics** until local/default values and private map ABI semantics are specified (`lode/STATE.md:167-168`).
8. **Comparison gate not enforcing:** `enforcedForOfficialSuccess: false` — public Compact comparison isn't yet a requirement (`backend.ml:1473-1476`).
9. **No Midnight `--source-map`**; spans live in `contract.midnight-ir.json` only (`batch_compile.ml:166-169`; `lode/ARCHITECTURE.md:172`).
10. **Divergent sibling worktrees:** the "richest Midnight stack (proof adapter, Rust …)" lives on `feature/midnight-zkir-field-vector-index` at `…/cabol-midnight-zkir-current`, diverged from HEAD (`lode/SUBSTRATE_OVERVIEW.md:401-416, 487-491`); GAPS notes the dirty `cabol-midnight-zkir` sibling has nothing portable (`lode/GAPS.md:2398-2404`). Reconciliation risk is real.
11. **Docs hygiene:** `lode/DEBT.md:115-122` records that the Midnight narrative regrew to ~10k lines before being condensed into `STATE.md` — the 15,350-line design doc still mixes spec with dated journals.
12. **LSP/editor gap:** VSCode-side wiring of `cabol.compileToMidnight` views not implemented (`src/lsp/README.md:103-116`).
13. Note: `lode/GAPS.md` itself tracks essentially **no** open Midnight items — all remaining work lives in the design-doc checklists, so a reader of GAPS alone would wrongly assume completeness.

---

## 6. RECOMMENDATIONS (as issued by the review)

1. **P0 — Audit real official tools.** Stand up the actual `zkir` (2.1.0, ledger-v8 ref) and `midnight-proof-runner` against the already-implemented pin/command contracts; flip `pending-audited-real-tool-contract` rows to executed evidence; add a CI job that runs the official-direct path end-to-end (this is the single gate between today's fail-closed posture and `officialZkir: true` claims).
2. **P0 — Freeze ABI v1.** Run the Phase-1 review packet (`MIDNIGHT_ZKIR_TARGET_DESIGN.md:1285-1323`) to sign-off: positive + malformed golden fixtures per boundary family already largely exist (`test/golden/midnight/`); add the missing negative manifest fixtures and declare schema 3 frozen.
3. **P1 — True map membership proof lowering** (design doc row MZK-K continuation, `1240-1254`): convert `mapLookupEvidenceLowering` rows into official IrSource commitment/membership assertions; keep fail-closed.
4. **P1 — Broaden closed-semantics IrSource writer coverage** (pure-public opcodes, branch-return families) while keeping `externalValidationImplemented:false` until the real serializer validates.
5. **P1 — Reconcile divergent Midnight worktrees**: diff `feature/midnight-zkir-field-vector-index` against HEAD; port or explicitly discard, then delete/archive the siblings to end the two-heads situation (`SUBSTRATE_OVERVIEW.md:422`).
6. **P2 — Enforce the comparison gate** once public Compact reference artifacts can be produced reproducibly in CI (`advisory-until-public-compact-comparison-is-required-v1` → enforced).
7. **P2 — Finish MZK-L/MZK-M** (disclosed ledger-write + witness/private-input promotion with Compact comparison fixtures), then MZK-N/O diagnostics closure.
8. **P3 — Tooling polish:** default tool-discovery/tool-required policy option; VSCode wiring for `cabol.compileToMidnight`; consider splitting the 15k-line design doc into spec + archived journal; mirror the design-doc open checklist into `lode/GAPS.md` so the standard gap triage sees Midnight work.

---

*End of preserved report. Execution plan: `lode/MIDNIGHT_NEXT.md`.*





