# Midnight/ZKIR — next work backlog

**As of:** 2026-08-26
**Context:** state report in
`lode/critical-review/zkir-backend-state-2026-08-26/REPORT.md`; authoritative
execution checklist is `lode/MIDNIGHT_ZKIR_TARGET_DESIGN.md`
("Authoritative Open TODO At HEAD", rows 0–12). This file mirrors those rows
into an ordered, reasoned backlog; the design doc remains authoritative on
scope and done-when.

## Standing rules (every slice)

1. **Baseline guard before and after each slice** (design-doc row 0):
   `dune exec test/test_midnight.exe`,
   `dune exec test/lsp/test_compile_helper.exe`,
   `dune exec test/property/test_compiler_properties.exe`,
   `dune exec test/property/test_generated_properties.exe`,
   `dune build @all`, `git diff --check`.
2. **Fail-closed unless done-when holds by executable evidence.** A validated
   `.zkir` text candidate, a delegated `.bzkir`/key set, and a verified
   proof-runner replay are three separate claims; never merge them.
3. **No broadening raw ZKIR emission until the Phase-1 ABI freeze packet is
   reviewed** (`MIDNIGHT_ZKIR_TARGET_DESIGN.md:1285-1290`).

---

## S1 — Hygiene & reconciliation (do first, cheap, protects everything)

**Why:** two divergent Midnight heads are a silent work-loss risk — the
"richest Midnight stack" reportedly lives on `feature/midnight-zkir-field-vector-index`
at `…/cabol-midnight-zkir-current` (`SUBSTRATE_OVERVIEW.md:401-416`), while a
dirty `cabol-midnight-zkir` sibling "has nothing portable"
(`GAPS.md:2398-2404`). Separately, `GAPS.md` currently lists **zero** open
Midnight items, so standard gap triage cannot see any of this work.

**Tasks**
1. Diff `feature/midnight-zkir-field-vector-index` against HEAD; inventory
   unique commits/artifacts (proof adapter, Rust pieces); port what is real,
   explicitly discard the rest; record the decision in a short dossier under
   `lode/critical-review/`; archive/delete the stale siblings.
2. Mirror open design-doc rows 1–12 into `lode/GAPS.md` as HIGH/MEDIUM items,
   each citing its MZK row.
3. Minimal docs split of `MIDNIGHT_ZKIR_TARGET_DESIGN.md`: add a spec-only
   table of contents separating normative spec from dated journals (full split
   can wait until S6).

**Done when:** no unexplained divergent Midnight heads; every open MZK row is
visible from `lode/GAPS.md`.

---

## S2 — Real official-tool audit run (MZK-F/I/J, row 1) — biggest unlock

**Why:** this is the single gate between today's fail-closed posture and any
`officialZkir: true` claim. All pin/command contracts, promotion, replay, and
coverage gating already exist and are fake-lifecycle-tested
(`backend.ml:1988-2939`, `test/test_midnight.ml:62439-62460`); evidence rows
honestly stay `pending-audited-real-tool-contract`
(`official_external_contract.ml:95-153`). Executing against the real tools
converts pending evidence to executed evidence and validates that the IrSource
v2.1 writer is byte-correct against the actual serializer instead of fake
harnesses.

**Tasks**
1. Obtain/build pinned binaries matching the selected contract: `zkir` from
   `midnight-zkir` crate 2.1.0 at the ledger-v8 ref, plus
   `midnight-proof-runner`; record source URI/ref/digests.
2. Serializer path end-to-end on already-promoted shapes: pass
   `--midnight-official-serializer-pin`, run external validation
   (`--version` probe + per-candidate `mock-compile`), promote to
   `direct-zkir/official/<circuit>.zkir` + map.
3. Proof-tool lifecycle: run the pinned `zkir compile` template to produce
   `.bzkir`/`.prover`/`.verifier`; confirm pin binding accepts it.
4. Proof runner: generate replay inputs for the promoted subset (pure hash,
   scalar branch-return family, scalar/byte ledger reads, qualified group
   leaf) and run `prove-and-verify`; confirm coverage-gated promotion for
   multi-circuit contracts.
5. Flip `selectedContractEvidence` rows to executed-with-digests; keep the
   ledger-v9 do-not-retarget policy intact.
6. Add a Makefile target reproducing the chain behind an env gate (tools are
   not hermetic), so default builds stay green but the audit path is one
   command; wire into CI only if/when CI exists.

**Done when:** promoted subset reaches `officialZkir:true` /
`rawZkirEmitted:true` via real tools reproducibly; the proof-runner row loses
`test-harness-only` status — or records precisely why upstream blocks that.

**2026-08-26 progress (resolved for serializer+proof-tool gates):** the
contract drift was fixed the same day — pinned template is now
`zkir compile <official-zkir-text> <prover-key-output> <verifier-key-output>`
with template-substituted invocation and retired-placeholder validation.
Real-tool re-run: proof-tool lifecycle `external-proof-artifacts-generated`,
all three delegated artifacts **trusted**, readiness advanced to
`blocked-before-proof-runner-configuration` (runner remains externally
blocked upstream). Evidence:
`lode/critical-review/zkir-real-tool-audit-2026-08-26/EVIDENCE.md`.
Next: watch for a public auditable `midnight-proof-runner`; until then no
further gate on this chain can flip.

**2026-09-29 progress (MUS-R12 Items 1-2):** `zkir` 2.1.0 rebuilt from
the pinned tree (same derivation store path; binary bytes differ by
embedded build paths only — benign, verified) and the audit re-run at
HEAD: serializer + proof-tool gates PASS with all artifact digests
byte-identical to 2026-08-26; runner still blocked (no upstream
binary). `selectedContractEvidence` serializer + proof-tool rows
flipped to `executed-with-digests-2026-09-29` with full digests
(`official_external_contract.ml` per-row statuses; runner row keeps
pending verbatim). Evidence:
`lode/critical-review/zkir-real-tool-audit-2026-09-29/EVIDENCE.md`.
Next: Item 3 (Compact pin) + Item 4 (proof-server adapter).

**2026-09-29 progress (MUS-R12 Item 4 — ROUTE A):** the runner leg
executes for real via a new in-process adapter
(`src/midnight_audit/proof_adapter/`, 0.7.0, superseding the archived
0.6.x branch adapter): it resolves the promoted artifacts from the
proof index (digest-verified + certified digests), derives the commit
preimage from the v1 replay input through pinned-crate encodings,
proves in-process against the k13 SRS params, and verifies explicitly
against the derived statement with the static k≤14 verifier params.
Full audit: **exit 0, `officialZkir:true`** (promotion-decided, not
hardcoded; first honest true). The container route (Route B) was
analyzed with evidence — the commit preimage is fully constructible
(no tx-context gap for this pure circuit) — but superseded: it needs
the identical local machinery plus container/network/server trust, a
strictly larger TCB for zero transparency gain. The pulled
`proof-server:8.0.3` image (manifest + arm64 digests verified) stays
recorded in the dossier. Runner evidence row flipped to
`executed-with-digests-2026-09-29` (adapter binary + deterministic
return-value digests); `g-tool-suites` flips Blocked→Green. Evidence:
`lode/critical-review/zkir-proof-runner-adapter-2026-09-29/EVIDENCE.md`.

**Risks:** real serializer may reject candidate bytes → fix the writer under
closed semantics only (never widen by guessing). Runner availability may lag →
record as blocked-on-upstream, not blocked-on-us.

---

## S3 — ABI v1 freeze review (Phase-1 packet, design doc 1285–1323)

**Why:** the design doc forbids broadening raw ZKIR emission until the packet
is reviewed; CABOL is unreleased so the freeze may break sketches, but must be
explicit and machine-checkable. Freezing before S5 prevents re-golden churn on
every later promotion slice.

**Tasks**
1. Walk each packet bullet (interface shape, manifest/sidecar field agreement,
   golden fixtures, error fields, compatibility rules) against the current
   `cabol-midnight-abi-v1` schema 3 sidecars.
2. Add the missing malformed/negative manifest fixtures per boundary family
   (`test/golden/midnight/` already covers most positives).
3. Declare schema 3 frozen with a dated sign-off note in the design doc;
   record the migration policy (additive field / version bump / explicit
   migration note only).

**Done when:** packet reviewed, all fixtures green, freeze recorded.

**2026-08-26 progress (RESOLVED):** all five packet bullets verified; the
fixture matrix was completed the same day — nine positive golden families
AND nine malformed `replay.malformed.json` fixtures pinned to stable
`official-proof-runner-replay-*:<phase>:<section>:<boundary>` machine
failures. **ABI v1 (`cabol-midnight-abi-v1` schema 3) freeze signed off
2026-08-26** in the design doc. Matrix:
`lode/critical-review/zkir-abi-freeze-review-2026-08-26/REVIEW.md`.
S4 (replay/verifier schema finalization) is the next open slice.

---

## S4 — Replay + verifier output schema finalization (MZK-J, row 3)

**Why:** every later promotion path (map MZK-K, writes MZK-L, witness MZK-M)
consumes these schemas. Freezing now — while the consumer count and fixture
count are still small — avoids repeated breaking churn later. Row 3's
done-when is purely machine-checkable, so this closes cleanly.

**Tasks:** finalize versioned replay JSON fields for public inputs, ledger
snapshots, witness returns, proof artifacts, command summaries, proof output,
verifier output, runner status, digests, redaction. Close the remaining
machine phase/code failures for stale ABI/proof-index digests, wrong circuit,
malformed command outputs, missing success flags, schema-valid verifier
rejection, untrusted success, malformed witness returns, malformed ledger-write
proof outputs. Extend generated mutation coverage to any new fields.

**2026-09-28 progress (RESOLVED — MZK-J-01):** freeze packet landed across
six commits (`d9b3c880c` … `156ecc247`), all replay/verifier schemas frozen
at v1 with additive-only evolution:

- CABOL-authority frozen contract in
  `src/midnight/official_external_contract.ml`: replay-input (+bundle)
  format/version, required fields/sections, digest fields, verifier-result
  statuses/success fields, replay-artifact + command-summary formats,
  semantic-digest algorithm + match statuses, digest-binding
  algorithm/fields, and a `replay_schema_freeze_json` inventory; a pinning
  test locks emitters and validators to the same constants plus
  wrong-format/version rejection.
- `digestBinding` now binds the provisional proof-index digest
  (`proofArtifactIndexDigest`) with exact missing-field tracking and
  extended `bindingScope`; a named runner hook records
  `runner-format-unpinned` — byte-level verification against the real
  runner's proof format stays RUNNER-BLOCKED until the runner format pins
  (R-final replaces the hook body; not invented).
- 20 freeze fixtures under `test/golden/midnight/replay_schema_freeze/`:
  3 positives, 10 malformed negatives each pinned by machine
  status/phase/code (stale ABI/proof-index digests, wrong/missing circuit,
  witness return, malformed proof/verification outputs, malformed ledger
  write, missing success flag, schema-valid rejection), untrusted-success
  resolution via replay, and a 7-fixture semantic-equality matrix (hex
  case/prefix, leading-zero decimals, reordered map entries match;
  distinct values and reordered vectors mismatch with the stable code).
  Semantic equality for proof outputs verified DONE-ALREADY in the
  validator by execution — production expected-value derivation from IR
  (IR carries shapes, not values) is recorded as a DESIGN FOLLOW-UP, not
  a freeze item.
- Generated-bundle leg: a verified-path bundle compiled through the real
  fake harness is replayed and asserted against the frozen machine
  phase/code/outcome/gate/promotion/verifier/digest fields by JSON path.
  Property-suite replay legs (`test/property`) audited — they already
  assert machine fields by JSON path; no edit needed.

Verification: isolated `dune build -j 1` clean; full suite **616 tests OK
(2189s)**; focused giant lifecycle with the binding change OK (1969s);
property acceptance (seed 0xCAB0, count 59) schema/replay-file/`cabol
replay` legs all exit 0. Implementer report:
`implementer/midnight-r2/REPORT.md` (worktree record). Schema stays v1
throughout. S5 §3 (MZK-K) and S6 §2 (MZK-O) are the next open slices.

---

## S5 — Semantics broadening under frozen contracts

Ordered by dependency and evidence risk:

1. **Independent real-Compact semantic comparison for the disclosed-write
   subset** (MZK-L.1 tail). Why first: comparison is part of promotion
   evidence whenever the direct path claims user-visible semantics, yet the
   gate is advisory-only today (`backend.ml:1474-1476`) and the shipped
   example honestly reports `waiting-for-managed-zkir-reference`. Requires
   producing managed Compact reference artifacts reproducibly (compact on
   PATH in the audit target), then flipping advisory→required once stable.

   **2026-09-29 progress (FIXTURES LANDED, ADVISORY — MZK-L.1 tail):**
   MUS-R12 Item 3 committed the 12-file managed-reference family
   (`test/golden/midnight/privacy_bulletin_board/
   managed-reference-compact-0.31.1-ledger-8.0.2/`: compiler/contract-info.json,
   contract/index.js|.d.ts|.map, zkir/*.zkir|.bzkir, keys/*.prover|.verifier
   for post_message + clear_message), produced by compactc 0.31.1 (language
   0.23.0, ledger-8.0.2, runtime 0.16.0) from the CABOL-emitted `.compact`
   (byte-identical to the suite-pinned `contract.compact.golden`); dossier
   `lode/critical-review/zkir-compact-toolchain-2026-09-29/EVIDENCE.md`.
   The wired test executes the comparison against the fixtures to a real
   per-circuit byte-mismatch (experimental direct artifacts vs real Compact
   output), not `waiting-for-managed-zkir-reference`. The gate STAYS
   advisory (`enforcedForOfficialSuccess:false`); the advisory→required
   flip is a later controller decision. The dispatched 0.30.0 pin was
   rejected by design (language 0.22.0 < CABOL's `>= 0.23` requirement);
   controller ratified 0.31.1 (same ledger-8.0.2 line). S7 implication:
   `g-comparison-fixtures` flips Blocked→Green; S7 itself stays open on
   `g-tool-suites` + STATE.md transcription.
2. **MZK-M completion:** promote remaining witness callback rows and the
   `clear_message` authorization assertion to private proof semantics; keep
   proof-setup validation local and replay redacted; bundled two-circuit
   promotion already exists and stays coverage-gated.
3. **Map membership decision point (MZK-K):** first investigate whether an
   official map root/path membership schema or instruction exists upstream in
   the checked ledger-v8 sources. The design doc's own critical review warns
   there is none today (`:1472-1479`) — CABOL must not invent a private map
   proof contract and call it official. If absent: keep promotion blocked
   behind named diagnostics and file an upstream-watch item. If present:
   lower membership/non-membership plus selected-value binding into IrSource,
   keeping duplicate-key and boundary rejection fail-closed before
   proof-runner invocation.

   **2026-09-28 progress (DECISION TAKEN — ABSENT):** evidence-complete
   upstream audit of the pinned tree (`midnightntwrk/midnight-ledger` @
   `b3551952593f44e82308ca4802bfb849453ea199`, fetched 2026-09-28, 1178
   files, crate `midnight-zkir` 2.1.0 confirmed; bundle
   `implementer/midnight-r4/upstream/` + `AUDIT.md`, rerunnable grep set).
   The 26-variant `Instruction` enum (`zkir/src/ir.rs:204-444`, fully read)
   has no map/Merkle/membership/non-membership/proof-path/root-binding
   operation; zero vocabulary hits in `zkir/`, `zkir-v3`,
   `zkir-precompiles`, `zkir-wasm` (even out-of-pin zkir-v3's enum has
   none). Merkle machinery exists only outside circuits (transient-crypto
   offchain lib, onchain-VM `Member` state op / `BoundedMerkleTree`,
   ledger UTXO/nullifier construction checks) — none is an in-circuit
   IrSource binding, so none qualifies. **Decision: ABSENT.** No lowering
   implemented; promotion stays blocked. Blocked state verified at HEAD
   across 15 map surfaces (audit table in
   `implementer/midnight-r4/REPORT.md`: every lookup adds ≥2 semantic
   blockers → `ir_source_ready=false`; `membershipProofBound` /
   `selectedValueMembershipBindingBound` hardcoded false; duplicate-key
   rejection fail-closed at boundary (`MIDNIGHT-INPUT-004`), replay
   adapter, and proof-output layers; validation precedes runner invocation
   structurally; no whole-map scalarization path exists — a lookup lowers
   to exactly one `map.lookup(key)` instruction) and pinned by 5 new
   registered tests (`34f71c784`, suite 633 → 638 OK, 1848s). **Upstream-
   watch record (filed):** watch `midnight-ledger` `zkir/` (and `zkir-v3/`
   upon any retarget decision) for new `Instruction` variants or
   proof-witness schemas binding (map-root, key, value) or proving
   non-membership in-circuit; offchain Merkle use and onchain-VM state ops
   do not qualify. Rerun procedure: `implementer/midnight-r4/AUDIT.md`
   §Rerun. Decision-flip condition: such an instruction/schema lands in a
   pinned tree — then MZK-K moves to a controller-designed lowering round.
   Until then the named blockers and the
   `fail-closed-until-official-map-membership-semantics` policy stand.
4. **Closed-semantics IrSource broadening (row 2):** one operation at a time,
   only where IrSource semantics are explicit; keep
   `externalValidationImplemented:false` per shape until the real serializer
   validates it (S2 infrastructure makes that a cheap per-op check).

---

## S6 — Diagnostics closure + workflow (MZK-N/O/P/Q)

1. **MZK-N:** one machine failure schema across the remaining surfaces —
   compile, input-adapter, proof-setup, proof-generation, verifier-reject,
   emitter-unsupported, external-tool, stale-artifact, comparison. CLI/LSP/
   manifests/replay/properties must assert structured fields without scraping
   prose.

   **2026-09-29 progress (RESOLVED — MZK-N):** row-per-failure-class
   inventory (`src/midnight/failure_surface_inventory.ml`, OUnit-pinned
   closure) across 9 surfaces / 23 rows, closed over 10 commits
   (`2d732d6a4` … `825564517`). 14 rows PIN-ADDED this round (30 failure
   pins across diagnostics/CLI/toolchain/IR codes, replay
   file/bundle/shape/identity/map, proof-tool lifecycle, serializer
   candidate inputs, IR-source promotion statuses, all 15 comparison
   terminal-state rows, runner output-shape + lifecycle codes,
   serializer/text/strategy/emitter gating, wire-validation codes); 7
   rows COVERED pre-existing; undrivable codes recorded with reachability
   proofs (exhaustive-match fallthroughs, classification-table-only rows,
   fingerprint-gated map paths). The only 2 GAPs are out-of-ACL with
   controller prescriptions: **G1** CLI pre-check tokens
   (`MIDNIGHT-OUTPUT-001`/`MIDNIGHT-SERIALIZER-PIN-001`/
   `MIDNIGHT-SUMMARY-001` — add a CLI integration test asserting exit 1 +
   token, `src/cabol.ml`), **G2** parse errors (carry `[diagnostic_code]`
   into `Parse.print_error` + CLI test), **G3** LSP `errors[]` leg (extend
   `compile_error_json` with structured code/file/line/column; stops two
   prose-scraping tests). G4 property legs and G5 dispatch scripts
   audited NONE-FOUND (already structured / nonexistent); G6 Makefile/CI
   wiring of `midnight_unlowered_guard.sh` prescribed (one make target +
   one CI step). G1–G3 + G6 are controller closeout items. Open-question
   dispositions (controller): family-row guard-only coverage for unlisted
   defensive fallthroughs ACCEPTED; `MIDNIGHT-SUMMARY-001` folded into G1;
   classification-table-only entries KEPT as documented-never-constructed;
   real-tool pin via contract calls SUFFICIENT (fail-closed by design
   pending audited runner evidence). Gate: two suite runs 669 tried / 0
   errors / 0 failures; the pre-existing group-22 lifecycle test timed
   out under host load 120–265 (observed progressing, poll-sleep bound)
   and was preserved INCONCLUSIVE per resource-control law; controller
   rerun after contention dropped (load ~35–60): **OK in 1290s, exit 0**
   — gate fully green. Report: `implementer/midnight-r5/REPORT.md`.
2. **MZK-O:** inventory every remaining lowerer shape (maps, bounded dynamic
   loops, dynamic string/table/search, branch/state merges, private control
   flow, nested exits) and implement, v1-reject, or defer behind a named
   diagnostic; official emission keeps no unexplained generic fallback.

   **2026-09-28 progress (RESOLVED — MZK-O):** machine-checkable inventory
   (`src/midnight/lowerer_shape_inventory.ml`, OUnit-pinned: every shape
   exactly one closed action, zero unknown) across five commits
   (`722d56eba` … `cabe84572`). 10 shapes classified by 19 probe programs +
   corpus sweep: **S1/S4/S5** (undeclared reference in value positions,
   condition positions, `LENGTH OF`) now fail closed with
   `MIDNIGHT-UNDECLARED-001` via a whole-program source walk (exit 1,
   toolchain skipped — was exit 0 + silent generics); **S2/S3** (dynamic
   loop temps, inspect temps) stay DEFER-NAMED behind the plan-level named
   code `MIDNIGHT-DIRECT-UNSUPPORTED-COMPACT-EXPRESSION-SHAPE` +
   `emitterBlockedCircuits` (preconditions pinned; full temp wiring through
   the plan/draft/wire/encoder pipeline is a designed feature round, not a
   gap fix); **SITE-1** (`draft.unsupported.<op>`) proved unreachable
   (single plan writer, 8 static op literals, all matched — guard-pinned);
   **SITE-2..5** generic producer strings replaced with fixed tokens
   (`draft.expr.unlowered`, `wire.unlowered`, `encode.unlowered`,
   `unlowered`) carrying the displaced value in pre-existing adjacent
   fields. `scripts/test/midnight_unlowered_guard.sh` sweeps 29 sources
   and fails on any retired token; guard also pinned in-suite. Mid-round
   false positive (`IF FLAG` on declared boolean data) caught by the suite
   and fixed to either-namespace matching. Full gate: **633 tests OK
   (1561s)**; lifecycle OK (1595s, slow not hung — 1s tool-poll
   granularity). Report: `implementer/midnight-r3/REPORT.md`. Note: a
   same-named draft WO file in that directory was never dispatched and is
   annotated SUPERSEDED; the live dispatch governed. CI wiring of the
   guard script deferred to closeout (suite pin already enforces it).

   **2026-09-29 progress (S2/S3 WIRED — MZK-O R7 feature round):** the
   designed temp-wiring round landed across 8 commits (`07a04f04f`,
   `c52a8ff59`, `82bcd93a7`, `9c9dd08d2`, `15fde4ba0`, `04dc10580`,
   `3fcf7f43f`, `aa3b2111e`). **S2 perform temps IMPLEMENTED:** synthetic
   temps registered with exact Compact types (`LoopTemp` kind,
   `env.loop_temps`, additive `ir.synthetic_values`); plan declares them
   (per-IR tables cache — rebuild-per-lookup was quadratic); emit
   indexes wire/instruction tables + memoizes dependency walks (was
   cubic — dynamic VARYING never finished, now exit 0 ~108s).
   `r7_dyn_until` / `r7_dyn_varying` lower end-to-end (blocked=[],
   zero codes). **S3 inspect temps IMPLEMENTED:** trigger found
   (dynamic-needle INSPECT with scan positions > 8; R3 probes stayed
   ≤4); `r7_inspect_tally` (12 count temps) / `r7_inspect_replacing`
   (12 repl temps, exact descending widths) lower clean. **S2
   `__dynamic_*_condition_*` subshape stays DEFER-NAMED** (controller-
   authorized split): two stacked root causes profiled —
   parenthesized-atom operands (classifier fix verified then reverted,
   producer shape is Compact-pinned) and IrSource retry-loop
   convergence (~6 instructions drained/pass over ~8600 ≈ 19 min;
   needs topological/worklist lowering — architecture follow-up,
   controller-owned). Inventory: 2 `Implemented` rows added, dyn-if
   row narrowed with split evidence; 5 `golden:r7_*` projection
   families; guard PASS (39 sources). Full gate: **698 tests, 697
   pass, 0 errors, 0 failures, 1 INCONCLUSIVE** (group-27 lifecycle
   600s timeout; controller solo rerun per convention). Report:
   `implementer/midnight-r7/REPORT.md`.
   **2026-09-29 progress (S2/S3 CONVERGENCE COMPLETE — MZK-O R9):**
   commits `04b3cc6e0` (dependency-driven worklist replaces the
   rescan-everything retry loop — per-wire fact epochs, fail-closed
   Tarjan-SCC cycle code `official-irsource-dependency-cycle`,
   byte-identical by construction, 9/9 goldens), `add786f41` (paren-atom
   strip-and-retry re-applied inside the decl/synthetic atomic lookups —
   the R7 fix that was blocked only by the retry loop; producer/Compact
   byte-identical), `68390be16` (dyn-if/EVALUATE/MATCHING enablement —
   exactly one golden flipped deferral→positive; S2 dynamic-loop-temps
   row → Implemented; SITE legs retargeted to undeclared witnesses),
   `fb1c010dd` (S3-twin full-emit: both 512-prelude inspect twins
   converge — tally 27,176 instrs/437s CPU, replacing 32,808/445s, zero
   blockers; enablers: indexed `wire_by_id_tables` (first-wins, 41
   sites) + linear `duplicate_strings`, both semantics-preserving; too
   slow for the 600s in-suite budget → CLI evidence, plan-level legs
   kept). Perf budgets hold: dynif 206s CPU < 300s cap; dyn-until
   end-to-end 41% faster (24.3s→14.3s). Full gate: **708 tests, 707
   pass + 1 INCONCLUSIVE** (lifecycle 600s in-suite; controller solo
   rerun OK in **1249s** — Ran: 708, OK, Skip: 707). Convention note
   (controller, root-caused this round): OUnit2 enforces per-test
   deadlines (Short=600s) **only under worker-based runners**; the solo
   rerun convention is `OUNIT_RUNNER=sequential` (the default runner
   runs in-process and cannot interrupt a test mid-call — a `processes`
   rerun kills the lifecycle at 600s and reports a spurious failure).
   Scaling debt recorded: `lode/DEBT.md` DEBT-MID-EMIT1/2
   (`instruction_by_id` quadratic, worklist skip-check). Report:
   `implementer/midnight-r9/REPORT.md`.
3. **MZK-P:** broaden generated property replay — ABI-driven value/output
   generation, broader map read-modify scenarios, standalone replay, shrink
   integration.
   **2026-09-29 progress (RESOLVED with named deferrals — MZK-P):** R6
   commits `e828ad8d7` (gap inventory), `df3c555c1` (ABI legs in
   `replay_file.ml/.mli`), `0a07e1ecf` (standalone exact-replay legs + 9
   goldens under `test/golden/midnight/mzk_p_replay/`), `0b4ac8eeb`
   (readiness inventory). **ABI-driven boundary values DONE:**
   `Replay_file.replay_value_for_abi_boundary` plus wrong-domain positive
   legs. **Standalone exact-replay DONE:** `replay_path` legs replay
   committed artifacts byte-exactly, 9 goldens pinned. **P1 (broader map
   read-modify-write under property)** and **P2 (shrink integration)**
   DEFERRED with written prescriptions: both need a map-state model /
   shrinker in the property harness — surfaces that do not exist at HEAD;
   owner recorded as property-harness owner (controller to assign). Suite:
   685 tests, 684 pass, 0 errors, 0 failures, 1 INCONCLUSIVE (group-26
   lifecycle, 600s OUnit timeout at load ~51; controller rerun per R5
   convention). Report: `implementer/midnight-r6/REPORT.md`.
   **2026-09-29 progress (P1/P2 SHIPPED — MZK-P R10, deferrals closed):**
   commits `d438fdb83` (hygiene: stale MZK-Q known-gaps string
   disambiguated to the S6 target-evolution buffer; numeric OUnit group
   references converted to the name-based lifecycle path),
   `a3af3e423` (P1: Generated_model map-state model — normalized assoc
   state, deterministic key/value streams per boundary kind, per-case
   7-op sequences, independent-rederivation validator — plus
   `generated-model-map-read-modify` property legs asserting
   read-after-write equality and missing-key absent/no-op, producer
   cross-checked; mzk-p-map-read-modify NEEDS-PROPERTY→Shipped),
   `4c0e3dd9a` (P2: integer/bytes shrinkers — dichotomy toward 0,
   doubling prefixes toward empty, greedy predicate-preserving
   minimizer — wired into the invalid-families/shrinkers failure path
   behind `--shrink-limit` (default 0 = byte-identical existing runs);
   failures emit GENERATED-PROPERTY-MINIMIZED before propagating;
   mzk-p-shrink NEEDS-PROPERTY→Shipped; the 6 identity payload families
   enumerated as beyond the minimal contract). Read-modify output
   promotion stays blocked (MZK-K-adjacent). Full gate: **708 tests,
   707 pass + 1 INCONCLUSIVE** (lifecycle 600s in-suite; controller
   solo rerun OK in 1288s — Ran: 708, OK, Skip: 707);
   machine-tokens PASS (6 legs); unlowered guard PASS (39 sources);
   property `--all --count 19` EXIT=0 with both new properties green.
   Surfaced and recorded pre-existing defect (R11): replay-schema
   iteration-19 `digestBinding.missingDigestFields` at --count 24
   (lode/GAPS.md, `bccd8aa79`). Report:
   `implementer/midnight-r10/REPORT.md`.
   **2026-09-29 progress (PRE-EXISTING DEFECT FIXED — MZK-P R11):**
   commit `892b9b899` root-causes and fixes the R10-surfaced
   replay-schema `digestBinding.missingDigestFields` iteration-19
   failure (lode/GAPS.md entry now RESOLVED). Diagnosis before fix
   (controller-reviewed): harness-side stale prediction predating the
   MZK-J-01 schema freeze — `Static_readiness` (scenario index 0)
   supplies no replay input, so the producer contractually reports 4
   missing digest fields incl. `proofArtifactIndexDigest`; the harness
   kept the pre-MZK-J-01 3-field list. Producer correct, zero
   producer/golden/pin moves, universal exact-match assertion at full
   strength. Regression pin executes `Static_readiness` explicitly as
   a seed/count-independent preamble (negative control bites).
   Evidence: replay-schema count 24 at seeds 51984 + 51888 EXIT=0;
   `--property all` count 19 (50 ok) and count 24 (60 ok, zero
   residual). Full gate: **708 tests, 707 pass + 1 INCONCLUSIVE**
   (lifecycle; controller solo rerun OK in 1450s — Ran: 708, OK, Skip: 707; 1449.67s under load ~50, wall-inflated). Follow-up recorded in
   lode/ROADMAP.md: rotating-seed/sharded property CI leg (most of
   the 119-scenario rotation is uncovered by standard windows).
   Report: `implementer/midnight-r11/REPORT.md`.
4. **MZK-Q:** CLI summaries + LSP preview navigation for official artifacts
   (text, `.bzkir`, keys, maps, ABI, proof index, replay, stale state);
   VSCode-side wiring for `cabol.compileToMidnight` views
   (`src/lsp/README.md:103-116`); decide whether Midnight needs a dedicated
   `--source-map` (spans currently live in `contract.midnight-ir.json`).

   **2026-09-29 progress (MIDNIGHT-OWNED HALF DONE — MZK-Q R8):** commits
   `99f8f44cb` (cli_summary broadening: artifact_navigation gains the full
   direct-ZKIR family + midnight-ir/compact/official-text/zkir/keys
   directories, live sha256 statuses, manifest handoff projection +
   per-circuit candidate statuses + `officialProofCircuitArtifacts` —
   additive v1), `d9e45e8f4` (stale-state truthfulness: absent vs
   present-empty `proofCircuits` distinguished; live remove/corrupt leg),
   `2abec5576` (navigation pins: 16 paths + 13 live statuses;
   `MIDNIGHT-SUMMARY-001` CLI leg; machine-tokens script leg 6 — PASS,
   6 legs), `da8c11bf5` (lifecycle group→31 string fix). **Source-map
   DECISION (controller): NO dedicated Midnight `--source-map`** — VLQ
   fits single-text artifacts; Midnight's ~20 JSON artifacts join
   name-keyed rows (circuit/wireId/valueName/expressionId, now
   machine-navigated) to IR spans; the emitter-lineMappings gap closes
   LSP-side by reading `contract.midnight-ir.json` directly (option b).
   `MIDNIGHT-SOURCEMAP-SKIP` stands. Gate: **702 tests, 702 pass**
   (group-31 lifecycle 600s INCONCLUSIVE in-suite; controller solo
   rerun per convention OK in 1286s — Ran: 702, OK, Skip: 701,
   EXIT=0). Report: `implementer/midnight-r8/REPORT.md`.

   **2026-09-29 MZK-Q DONE (controller half landed):** commit `aa838abc9`
   adds `editors/vscode/src/midnightView.ts` (+ extension.ts wiring,
   package.json commands/menus/configuration), a faithful mirror of
   `uplcView.ts` for the Midnight target: `cabol.showGeneratedMidnight`
   opens the midnight-ir JSON beside the source via
   `workspace/executeCommand cabol.compileToMidnight`;
   `cabol.showGeneratedMidnightArtifact` quick-picks any of the ~26
   returned artifacts (ABI, preview summary, proof plan, every
   direct-ZKIR stage, machine diagnostics; multi-file sets rendered as
   banner-separated virtual documents) — the client-side counterpart of
   the R8 `artifactNavigation` block. Click-through implements option
   (b): no VLQ; the view scans midnight-ir JSON text for `"location"`
   objects and treats each as a navigation segment under the same
   closest-preceding lookup rule as the UPLC source map (span lines
   1-based / columns 0-based, verified against goldens; extraction
   smoke-tested on `contract.midnight-ir.json.golden`: 28 spans,
   nondecreasing gen order, exact offset math). IR→source sync always
   on; source→IR opt-in via `cabol.midnightView.sourceToMidnightSync`;
   hover shows file:line:col + source line; save/close/rename
   lifecycle mirrors the UPLC view; a client-side
   `cabol.compileToMidnight` forwarder makes the server's
   Show-generated-Midnight code lens resolve. Verified: `tsc -p .`
   clean, `out/midnightView.js` emitted. **MZK-Q is fully closed**
   (both halves). Hygiene queued for a mus round: the
   `mzkr_readiness_inventory.ml` matrix string still reads "MZK-Q
   deferred: needs v3/ledger-8" — stale, flip to the R8+aa838abc9
   evidence; plus name-based OUnit group references to end the
   per-round group-index drift.

---

## S7 — Full-support release gate (MZK-R)

Only after S2–S6 are green: full baseline guard plus official tool-required
suites plus Compact/direct comparison fixtures. `lode/STATE.md` then records
exact supported source shapes, commands, artifact names, tool versions,
verification commands, and known gaps. Only then does the design-doc checklist
demote to a maintenance checklist.

**2026-09-29 progress (READINESS INVENTORIED — MZK-R):** machine-checkable
matrix `src/midnight/mzkr_readiness_inventory.ml` (pinned in-suite, zero
unknowns, 12 GREEN / 6 BLOCKED / 5 CONTROLLER rows): all S2–S6 slices GREEN
with commit/gate evidence; baseline guard and tool-required suite rows
GREEN; **comparison fixtures BLOCKED** (S5 §1 MZK-L.1 tail — gated on
managed-zkir reference toolchain availability, owner controller);
**STATE.md transcription CONTROLLER** (the matrix carries the data:
supported shapes, commands, artifact names, tool versions, verification
commands, known gaps). S7 itself does NOT close until the BLOCKED row
resolves; the STATE.md transcription is part of controller closeout.

---

## Explicitly not-now (do not reopen casually)

- **ledger-v9 / ZKIR 2.2.0 retarget** — recorded observed-not-selected;
  policy forbids retargeting without an explicit slice
  (`official_external_contract.ml:32-37`).
- **Working/witness `MAP-OF` declarations** — need local/default-value and
  private map ABI semantics specified first (`STATE.md:167-168`).
- **Whole-group `GOBACK RETURNING`** — `MIDNIGHT-GROUP-001` by design until
  the ABI defines group returns.
- **Forbidden compatibility moves** — `PLUTUS-UPLC-V3` alias, reversed
  disclosure repair by operand swap, byte/scalar reinterpretation, raw map
  scalarization (packet compatibility expectations).

## Suggested immediate order

| # | Slice | Effort | Unlocks |
|---|---|---|---|
| 1 | S1 hygiene/reconciliation | ~half day | everything; kills two-head risk |
| 2 | S2 real-tool audit | medium | first honest `officialZkir:true`; per-op validation for S5 |
| 3 | S3 ABI freeze review | small | permission to broaden (S5) |
| 4 | S4 schema freeze | medium | stable base for MZK-K/L/M promotion |
| 5+ | S5 → S6 → S7 | large | semantics, diagnostics, release gate |

*Preserved review dossier: `lode/critical-review/zkir-backend-state-2026-08-26/`.*


