# RESIDUAL-CLOSURE 2026-10-05 — Lane K1 report (karda KARD-E2832 ×17)

Branch `family/k1-res01` (worktree `cabol-k1-res01`), base = the R0
baseline HEAD `c28eeb4ee`. Work order:
`work-orders/WO-K1.md`; laws: `work-orders/COMMON-LAWS.md`. Date of
record: 2026-10-07.

## Summary

All 17 rows are terminal **recorded-gap**: each artifact's `KARD-E2832`
refusal is CORRECT under the register, and no row is artifact drift.
Every artifact is a deliberate KRD-17 no-export posture — a
library-only module (8 rows) or a source whose only endpoints are
non-spending/non-rewarding purposes or multiple purposes (9 rows) — and
the register itself forbids checking such artifacts green (KRD-22
DON'T: "a KRD-17 no-export posture refuses `KARD-E2832` — it records
the gap in LIMITATIONS, it does not check green"). No artifact byte was
changed; the refusal is the deliverable, now sharpened and
regression-pinned.

Zero `accepted` rows: the class card's drift arm ("rewrite the artifact
to the locked four-part shape") has no instance in this lane — checked
per row against its own provenance header, source-path narrative, and
net-relation note (details below). Wiring a sanctioned combinator into
any of these 17 would fabricate an entry, a required-Just datum, or a
purpose the source does not declare — the exact forced-flip the work
order prohibits.

## Per-row verdict (17/17 recorded-gap)

Blocking form / law / unblocking stage per row (full text in
`K1-dispositions.json`, mirrored into each unit's LIMITATIONS.md under
"karda — R1 K1 residual disposition"):

| unit | class | blocking form (sharpened) | unblocks at |
|------|-------|---------------------------|-------------|
| CU-052 | whole-body minting | minting has no combinator (KRD-15(2) amendment post-KRD-23); a spendingValidator would swap the source's purpose + fabricate a required-Just datum | R3 purposes |
| CU-060 | certifying+rewarding | two endpoints; certifying has no combinator (KRD-15(2)); KRD-05 exactly-one; withdraw body needs signature/message/ledger machinery | R3 purposes + multi-entry form |
| CU-083 | library-only | source declares no endpoint; the four-part form requires exactly one combinator + export (KRD-03/KRD-05) | queued controller decision (library-module form) |
| CU-084 | library + minting coordination | coordination endpoint is the MINTING purpose whose body (mint_validator callback) is not in the file; KRD-17 names CU-084 karda as the no-export DO | R3 purposes |
| CU-085 | library-only | same class as CU-083 | queued controller decision (library-module form) |
| CU-087 | library-only (consumer spending validators; callbacks+fold helpers) | no [tx;datum] body exists in this file to wire | queued controller decision + higher-order callbacks |
| CU-088 | library-only (consumer spend+mint validators) | same, plus KRD-15(4)/(5)/(6) machinery in the helpers | queued controller decision + R3 purposes (consumer side) |
| CU-089 | library-only | same class as CU-083 | queued controller decision (library-module form) |
| CU-115 | tri-purpose script | one body serves Minting+Spending+Rewarding: KRD-05 exactly-one; spending arm unfaithful (byte-string datum fields beyond attested constrType vocabulary; both legs need unsanctioned mint/input ledger views) — empty body would be the forbidden fail-open posture (KRD-17) | R3 purposes + ledger views + multi-entry form |
| CU-160 | spending+2×rewarding | three endpoints; spending base is datum-blind (fabricates required-Just datum, KRD-15(3)) and its single leg needs withdrawals view + redeemer-tag dispatch | ledger views + redeemer dispatch + multi-entry form |
| CU-161 | two rewarding endpoints | decision legs read the tx WITHDRAWALS — no sanctioned view (KRD-23's own DON'T) — plus redeemer dispatch (KRD-15(4)), traversals, recursion algebra, scalar disjunction; KRD-05 exactly-one. Header's "no locked combinator" predates KRD-23 (2026-10-03); posture unchanged under the current register | withdrawals view (queued ledger-view extension) + redeemer dispatch + multi-entry form |
| CU-162 | proposing | no proposing combinator (KRD-15(2) amendment) | R3 purposes |
| CU-166 | certifying | no certifying combinator (KRD-15(2) amendment) | R3 purposes |
| CU-167 | voting | no voting combinator (KRD-15(2) amendment) | R3 purposes |
| CU-226 | mint/spend/withdraw tri-purpose | no minting combinator + KRD-05 exactly-one; the spending leg is a withdrawal-coupling check needing the unsanctioned withdrawals view | R3 purposes + withdrawals view + multi-entry form |
| CU-228 | library-only | same class as CU-083 | queued controller decision (library-module form) |
| CU-229 | library-only | same class as CU-083 | queued controller decision (library-module form) |

Evidence basis per row: the artifact's own provenance header (`purpose:`
line), its source-path narrative, and its net-acceptance note, read in
this lane (e.g. CU-084's header at lines 26-33: "the fixture's
four-part validator skeleton has no counterpart and nothing is
exported. A spendingValidator registration would fabricate an entry and
a required datum the source does not have"; CU-115's mapping block
rejecting the spending arm "as unfaithful, not merely unhelpful";
CU-161's two rewarding endpoints with withdrawals-only decision legs).
Checker law read at `src/karda/locked_surface.ml:1463-1482` (the
four-part shape check; `code_module_form` at line 124) and
`src/karda/locked_surface.ml:1636-1647` (the no-export refusal's own
wording: "a no-export posture records the gap in LIMITATIONS, it does
not check green"). Register rows read at
`lode/language-family/corpus-translation-2026-09-17/sections/karda.md`
(KRD-03, KRD-05, KRD-17, KRD-22 DON'T, KRD-23 + the KRD-15(2)
amendment).

## Semantics table (new surface forms)

None. This lane shipped no grammar, checker, or lowering change — the
refusals are the sanctioned behavior, so the additive-only law holds
trivially (`git diff c28eeb4ee..HEAD -- src/` is empty). Value-level
tests for new surface are therefore not applicable; the lane's test is
a real-behavior posture pin (below), not a structural smoke.

## Test evidence

1. **Posture pin (new, this lane)** —
   `test/karda/test_k1_no_export_postures.ml` + stanza in
   `test/karda/dune` (17 per-file `%{dep:...}` deps; the test reruns
   when any row artifact changes). Each case reads the REAL corpus
   artifact and asserts the route refuses with `KARD-E2832` and the
   module-form wording "applies none"; a flip to compile-clean fails
   the suite and forces the disposition to be re-recorded. Command and
   output:

   ```
   $ DUNE_CACHE=enabled direnv exec . dune build -j 1 @test/karda/runtest
   .................
   Ran: 17 tests in: 0.04 seconds.
   OK          (exit 0)
   ```

2. **Route confirmation (before, on the R0 base, all 17)** —
   `DUNE_CACHE=enabled direnv exec . dune exec karda -- check <artifact>`
   exits 1 for every row with exactly:
   `KARD-E2832 line 1, column 1-line 1, column 1: the locked module form
   applies a purpose combinator (KRD-03): name:PlutusV3.spendingValidator[Module.Type;
   policy]; or name:PlutusV3.rewardingValidator[Module.Type; policy]; — this
   artifact applies none`. After the lane's edits the artifacts are
   byte-unchanged (`git diff` touches no `.karda` file), so the after
   route state is identical; the posture pin re-proves it through
   `Surface.compile_auto` (the route `karda check` drives).

3. **Route sweep** — `python3 scripts/test/family/route_sweep.py
   --langs karda` →
   `sweep: 154 rows  HOLD 154  IMPROVE 0  REGRESS 0`, exit 0. My rows
   stay HOLD (they were HOLD at base; recorded-gap rows keep their
   refusal); **0 REGRESS** — the lane gate passes.

4. **Full serialized suite** —
   `DUNE_CACHE=enabled direnv exec . dune test -j 1 > /tmp/k1-fulltest.log`
   → `DUNE TEST EXIT: 1` (expected: the base failures are part of the
   record). Signature comparison against
   `lode/language-family/residual-closure-2026-10-05/base-test-failures.txt`:
   17 base signatures, 17 run signatures, **NEW: none;
   no-longer-failing: none** (all 17 reproduce:
   a4g-fc05-residual:12; adabasic-installed-api:{0,1,8}; constant
   provenance:{6,7}; CPS producer seams:{0,1,10,11,12,13};
   flagship-envelope:5; lsp_compile_helper:5;
   pascard-pc03-installed-api:0; test_blaster_theorem_keywords:2;
   threshold-v2:15). One rerun discriminates flakes: the karda runtest
   alias re-run immediately after exited 0 with nothing to redo.

## Fixture pin check

Before (2026-10-07, lane start) and after (lane end) — identical, and
all five routes exit 0 at both points (`cabol/pascard/adabasic parse`,
`karda/cardalog check`):

```
e04afa5e91d1e66e781e3b6f588be2c016ccb6d3d200a26ff8819cce0e379e3c  family_vesting_claim.cabol
3a8ae2ce608285e078186f722703d84f5b3813cf6949f19decf8d6513ba36196  family_vesting_claim.pascard
964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9  family_vesting_claim.abas
ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153  family_vesting_claim.karda
a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5  family_vesting_claim.clog
```

## Commits

1. `1b4c878c8` — the 17-row posture pin (test + stanza; 17/17 green).
2. `76f9a506d` — per-unit ledger sharpening (34 files, +391/−0;
   LIMITATIONS "karda — R1 K1 residual disposition" + VERIFICATION
   "## R1 K1 provenance"; zero `.karda` bytes changed).
3. (this commit) — report + dispositions.

## Uncertainties / findings for the controller

- **Stale in-artifact register citations.** Several artifact comment
  blocks predate KRD-23 (2026-10-03) and still cite the PHASE8 freeze
  list "only spendingValidator" / "no locked combinator" (CU-052:20-21,
  CU-060 header, CU-115:29-31, CU-160:22-25, CU-161:80-84,
  CU-226 header). The conclusions stand under the current register
  (verified per row above — none becomes statable with
  `rewardingValidator` in the picture), and lane K1 deliberately left
  artifact bytes untouched for serial-merge safety, recording the
  current register state in the unit LIMITATIONS sections instead. If
  the controller wants the in-artifact comments refreshed, that is a
  follow-up lane pass on these same 17 rows (the posture pin will keep
  guarding them).
- **The recorded-gap ceiling for library rows.** The 8 library-only
  rows cannot reach `accepted` under any purpose-combinator stage —
  their unblocking condition is a REGISTER decision (a sanctioned
  no-endpoint module kind), not an R2/R3 surface addition. Recorded as
  such in the per-row notes ("queued controller decision").
- **Net-relation sentence placement.** Two artifacts (CU-084, CU-089)
  carry no in-artifact net-acceptance sentence; for those rows the net
  relation lives in the (register-required) LIMITATIONS sections, now
  sharpened by this lane.

## REGISTER PROPOSAL (verbatim-ready; controller owns numbering — drafted as the next KRD)

**KRD-24 — The library-only module posture.** A source module that
declares NO on-chain endpoint (a pattern/utility library: no validator,
no policy, no script purpose of any kind) translates as pure
helper-lambda records only: no `imports:` line is fabricated for it, no
purpose combinator is applied, and no `exportValidator` registration is
written. The route's `KARD-E2832` refusal of such an artifact is the
SANCTIONED RECORD of the posture, not a lane failure: KRD-17's
no-export rung records the gap in the unit's LIMITATIONS — for a
library the net relation is "deploys nothing; accepts nothing and
rejects nothing; neither weaker nor stronger, the source defines no
endpoint" — and the posture is regression-pinned by a test asserting
the refusal.

DO (the library shape; helpers as records, no endpoint):

```
/ purpose: none (library module -- no validator or script purpose in source)
transferScopeCovers:{[proofNodeIndices;ownRegistryNodeIdx]
  coveredCount:+/ownRegistryNodeIdx=proofNodeIndices;
  coveredCount>=1
 };
```

DON'T: fabricate a purpose combinator for a library (a
`spendingValidator` registration invents an entry and a required-Just
datum the source does not declare — the CU-084/CU-160 ground); state
"none" by surrogate (a threshold or membership over live context data
teaches a condition where the source states none — KRD-10's DON'T); or
read this rule as license to weaken the four-part law for
endpoint-bearing modules — `KARD-E2832` remains the law for any
artifact whose SOURCE declares an endpoint this surface can state: a
no-export posture on a statable endpoint records a gap, it never checks
green.
