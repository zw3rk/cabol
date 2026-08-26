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

**2026-08-26 progress (partial):** bullets 1/2/4 of the packet verified
compliant at HEAD; bullet 5 declared but fixture-pinning pending. Bullet 3:
all nine positive golden families now exist and are frozen (five added
2026-08-26: scalar return, Field return, group-leaf read, disclosed scalar
write, vector boundary; opt-in regeneration via
`CABOL_MIDNIGHT_ABI_GOLDEN_WRITE=1`). **Freeze still withheld** — remaining:
malformed variants per family, then dated sign-off. Full compliance matrix:
`lode/critical-review/zkir-abi-freeze-review-2026-08-26/REVIEW.md`.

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
2. **MZK-O:** inventory every remaining lowerer shape (maps, bounded dynamic
   loops, dynamic string/table/search, branch/state merges, private control
   flow, nested exits) and implement, v1-reject, or defer behind a named
   diagnostic; official emission keeps no unexplained generic fallback.
3. **MZK-P:** broaden generated property replay — ABI-driven value/output
   generation, broader map read-modify scenarios, standalone replay, shrink
   integration.
4. **MZK-Q:** CLI summaries + LSP preview navigation for official artifacts
   (text, `.bzkir`, keys, maps, ABI, proof index, replay, stale state);
   VSCode-side wiring for `cabol.compileToMidnight` views
   (`src/lsp/README.md:103-116`); decide whether Midnight needs a dedicated
   `--source-map` (spans currently live in `contract.midnight-ir.json`).

---

## S7 — Full-support release gate (MZK-R)

Only after S2–S6 are green: full baseline guard plus official tool-required
suites plus Compact/direct comparison fixtures. `lode/STATE.md` then records
exact supported source shapes, commands, artifact names, tool versions,
verification commands, and known gaps. Only then does the design-doc checklist
demote to a maintenance checklist.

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


