# Senior review — CU-230-scalus-bilinear-accumulators × cardalog (W5 round 1)

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed = true and the
pre-lock `check` route rejects the locked-surface module form — reproduced and
logged below, and already recorded in the unit's VERIFICATION.md).

- Reviewer: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution direction (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-29. Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Campaign plan T-21, W5 review round 1. Rubric: six scored classes of
  `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.clog`
  (sha256 `a068e00faaaa89f1c5e22152550826eb778b3151446593e602767f5cf8299e08`,
  verified by me, check C1).
- Source of record: `…/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/accumulator/G1Accumulator.scala`
  (sha256 `ea97d820140c78bd1bafdf86a68ca73886af934809f345f2574afedae4495db8`,
  verified by me, check C2; read in full, 79 lines).

## Six rubric classes

### 1. Fidelity (blocking) — PASS

The pinned source is a pure `@Compile` library object (G1Accumulator.scala:17-18)
with two Boolean pairing-verification functions and **zero policy literals**
(all inputs are caller parameters; the CRS is ceremony data, :10-15). Every
policy-bearing construct of the source is itemized as a capability gap in the
artifact header (.clog:66-102) and in LIMITATIONS.md §cardalog:

- pairing builtins `bls12_381_millerLoop` (:42-43, :73-74, :76),
  `bls12_381_finalVerify` (:44, :77), `bls12_381_mulMlResult` (:75) and Poly's
  `bls12_381_G2_scalarMul`/`bls12_381_G2_add` (Poly.scala:68, 70) — my
  independent sweep of every `.clog` code line in the campaign tree (check C5)
  finds **zero** occurrences of bls/miller/pairing/final_verify/finalverify/
  scalar/mulMl, so the no-spelling claim holds;
- curve-element parameter types G1Element/G2Element (:36-39, :66-70) — zero
  G1/G2 tokens in campaign code lines (check C5);
- CRS head `setup !! 0` (:41, :72) — zero `!!` occurrences (check C5), and the
  only index/nth-shaped hits are `plinth` module-name substrings and CU-087's
  `output_index_tag/1` facts, exactly as the header states (.clog:88-89);
- the (G2Element, G1Element) proof tuple with `._1/._2` projection (:61, :70,
  :73-74) — no tuple/projection form exists in the surface (CLG-15; sweep);
- `Poly.getG2Commitment`/`getFinalPoly` foldLeft recursion with `List.map2`
  and coefficient arithmetic (Poly.scala:26-31, 62-71 — read and hash-verified
  by me, check C3; every line cite checks out) — higher-order folds and
  unrestricted recursion are excluded (CLG-15).

Nothing expressible was dropped, so no silent simplification exists (A2/A9).
Purpose is not swapped: the header records `none` and explicitly refuses the
spending-head instantiation on the no-purpose-swap rule (.clog:116-121), citing
the pinned consumer `SetBenchAccValidator.scala` only as grounding — I read
that consumer in full and its cites are accurate (`@Compile`/`spend/4` at
:16-23, `require(G1Accumulator.verifyMembership(crs, acc, List(action.element),
proof), "Membership proof failed")` at :35-38, continuing-output update
:40-50).

Posture adjudication (CLG-17): whole-policy inexpressible → rung (b)
reject-all, a clause-less `export_validator(verify_accumulator/1)`. That is
the correct rung: documented fail-open is reserved for no-op-ish source legs,
and a pairing gate is the opposite (the pinned consumer authorizes a
withdrawal on exactly this gate, SetBench :35-50). The net acceptance
relation is stated in the mandatory direction (.clog:134-142: strictly
stronger than the source; must not be deployed in the source's place) and
repeated in LIMITATIONS.md §cardalog. The same-repo precedent CU-228 (same
clause-less shape, same refusal of the bare-accept shell, header records the
identical sibling split — verified by grep, check C8) and the CU-095/CU-104/
CU-108 whole-policy precedents (all clause-less, check C7) make this the
cardalog family's established whole-policy posture, not an invention.

### 2. Surface legality (blocking) — PASS

Every code form in the artifact is sanctioned:

- `:- module(cu230_scalus_bilinear_accumulators, [verify_accumulator/1]).`
  (.clog:186) — locked fixture `test/family/locked_fc01/family_vesting_claim.clog:1`;
- `:- use_module(cardano_plutus_v3).` (.clog:187) — fixture:2. No datum module,
  correctly: the library declares no datum schema, the CU-227/CU-228 precedent
  shape (both verified datum-less, check C7);
- `:- plutus(v3).` (.clog:189) — fixture:5;
- `:- export_validator(verify_accumulator/1).` (.clog:190) — fixture:6;
- clause-less body — sanctioned by CLG-17 reject-all and by the accepted,
  coverage-registered CU-104/CU-108/CU-227/CU-228 artifacts, which carry the
  identical four-directive code shape (check C7);
- no `traversal_bound` — correct, no clause enumerates anything; unused bounds
  are located errors (LD-D2/CLG-13), and the precedents likewise omit it;
- comments are percent-only (CLG-01); my grep over the comment-stripped code
  lines (check C9) finds no `/*`, `#`, `->`, `;`, `!`, if-then-else,
  findall/forall, no foreign family spelling, no cross-language leakage; file
  is ASCII-only with no tabs.

Route behavior is not the legality test: the artifact's parse rejection
(check C11) is on the `[` of the module export list — the same rejection class
the byte-locked fixture itself suffers on today's route
(HARNESS.md:74 "cardalog `check` — exit 1, `CLOG-LC2-E-PARSE … invalid
character '[''"). Evidence, not a defect (rubric §5 / A6).

### 3. Idiomaticity (quality) — PASS (two advisory notes)

The artifact reads like the canonical family shape: locked directive skeleton
in locked order (CLG-02), provenance block first (CLG-01), policy-descriptive
snake_case names `cu230_scalus_bilinear_accumulators` /
`verify_accumulator/1` with no name-driven semantics claimed (CLG-14), no
fabricated constants — CLG-10/CLG-19.3 respected by recording that no G1/G2/
BigInt literal form exists and none was invented (.clog:143-154). Layout and
header length match the same-repo W5 precedent CU-228. The FC00–FC07 files
are pre-lock strata consulted for idiom only, per the style guide's two-strata
rule; the locked fixture is the skeleton authority and is followed.

Advisory (non-blocking) notes, recorded for the controller:

- **F1 — lane id template tension.** Header lane is `w5-cu-0230-cardalog`
  (.clog:11). CLG-19.2's literal template reads `wave-<unit-slug>-cardalog`,
  but every accepted non-pilot cardalog artifact is registered in
  coverage.jsonl under the `w<wave>-cu-<nnnn>-cardalog` form (w3-cu-0095,
  w3-cu-0227, w5-cu-0228, w5-cu-0229 — check C10), i.e. the artifact matches
  the ledger convention the same rule defers to ("matching coverage.jsonl");
  the guide's template text is the stale side. The pascard sibling is the
  outlier with `wave-cu-0230-pascard`. No change demanded of this artifact;
  the controller may want to align the guide text or the pascard token.
- **F2 — "Shape (63 lines …)" (.clog:24).** The file is 79 lines; 63 is the
  span of the `@Compile` object (:17-79). Derivable but ambiguous as phrased;
  advisory only.

### 4. Honesty (blocking) — PASS (one advisory accuracy note)

Every testable claim I audited reproduced:

- source and Poly.scala sha256s (checks C2, C3); every source line cite
  (:8-15, :17-18, :22, :25, :35-45, :36-39, :41-44, :49-50, :55, :61, :65-78,
  :66-70, :72-77) checks against my own read of the 79-line file;
- the "110 .clog artifacts" sweep (zero bls/miller/pairing/scalar/mulMl, zero
  G1/G2, zero `!!`, nth/index hits are name substrings + CU-087's
  `output_index_tag/1`, all carry export_validator) — reproduced on today's
  tree, which has grown to 114 artifacts with the substantive claims intact
  (check C5); LIMITATIONS.md §cardalog already discloses the count as a tree
  sweep, not an acceptance census;
- the units.jsonl CC-0230 quote is verbatim (check C6): "Pairing checks must
  map onto exposed BLS12-381 builtins; expect capability-gap records for
  languages without pairing support" and the off-chain prover scope-out;
- the pascard sibling really renders the clauseless bare-accept shell with
  purpose token `none` (check C9b), as the header's CLG-18 divergence
  disclosure states;
- CU-228's header really records the identical sibling split (check C8).

Advisory (non-blocking) accuracy note:

- **F3 — stale sibling-presence claim.** .clog:158-160 states "the unit's
  adabasic/karda artifacts are not yet present in the unit directory (checked
  this session)". At the artifact's final mtime (12:28) both existed
  (`…​.abas` 12:17, `…​.karda` 12:25; `ls -la` of the unit directory). The
  claim was plausibly true when checked earlier in a concurrent-lane session
  and went stale on save; the controller-assembled LIMITATIONS.md (13:19)
  already reconciles all five siblings. It is not an overstated fidelity
  claim, a missing limitation, or fabricated verification data, so it is not a
  class-4 REJECT trigger — recorded here so the controller's reconciliation
  note supersedes it.

### 5. License/provenance (blocking) — PASS

Header block complete (.clog:1-12): unit-id, corpus-row CC-0230, source-repo
scalus3/scalus, pinned commit ea3f939b…, source-path, source-sha256 (verified),
license Apache-2.0 (permissive — no GPL/AGPL hygiene issue, A8), purpose,
base-commit 2c2700d…, date 2026-09-29, lane, reviewer `queued`. `queued` is
correct: this is the artifact's first review round, so the
queued-plus-reviewer-id form does not apply yet (CLG-19.1). SOURCE.md mirrors
the same provenance fields for the cardalog lane.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md §cardalog records command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic
`cardalog check: CLOG-LC2-E-PARSE: …/CU-230-scalus-bilinear-accumulators.clog:186:47-`.
I reproduced the gate myself (check C11): exit 1 with
`CLOG-LC2-E-PARSE: …clog:186:47-186:47: invalid character '['`. Column 47 of
line 186 is the `[` opening the module export list — the locked fixture's own
form, rejected by the pre-lock route exactly as HARNESS.md:74 records for the
fixture itself. Reproduced and logged ⇒ A6 satisfied.

## A6 determination

a6_confirmed = **true**: every locked-surface form the artifact uses
(module/2 with export list, `use_module(cardano_plutus_v3)`, `plutus(v3)`,
`export_validator/1`, percent comments, clause-less reject-all per CLG-17 and
the CU-104/108/227/228 precedents) is authority-sanctioned, and the parse
failure is reproduced (C11) and logged (VERIFICATION.md + this dossier).

## Checks run (exact commands and outcomes)

- **C1** `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.clog`
  → `a068e00faaaa89f1c5e22152550826eb778b3151446593e602767f5cf8299e08` (matches the ask).
- **C2** same on the pinned `G1Accumulator.scala` →
  `ea97d820140c78bd1bafdf86a68ca73886af934809f345f2574afedae4495db8` (matches).
- **C3** same on `accumulator/Poly.scala` →
  `2714df4822c75e93c17207bcf2f7816f4fd5f3b6c0bdbfc32a1e5a7bcf8404a3` (matches the header's claim, .clog:41).
- **C4** Read in full: `G1Accumulator.scala` (79 lines), `Poly.scala` (72),
  `SetBenchAccValidator.scala` (53), the artifact `.clog` (201 lines),
  SOURCE.md, LIMITATIONS.md, VERIFICATION.md, the style guide
  `sections/cardalog.md`, the locked fixture, REVIEW-RUBRIC.md.
- **C5** Campaign sweep, from `examples/corpus-idiomatic/`:
  `find . -name "*.clog" | wc -l` → **114**;
  `find . -name "*.clog" -print0 | xargs -0 sed 's/%.*//' | grep -inE "bls|miller|pairing|final_verify|finalverify|scalar|mulml"` → **0 hits**;
  same pipeline `grep -cE "G1|G2"` → **0**; `grep -cF '!!'` → **0**;
  `grep -l "export_validator` over all 114 → **114/114**;
  `grep -inE "index|nth"` over code lines → only `plinth`-containing module
  names and CU-087's `output_index_tag/1` directive block.
- **C6** `grep -n "CC-0230" corpus-idiomatic/cardano-2026-08-29/units.jsonl` →
  row printed; the artifact's quotes are verbatim from `notes`/`reason`.
- **C7** Comment-stripped code of precedents CU-017, CU-095, CU-104, CU-108,
  CU-227, CU-228, CU-084, CU-085, CU-086, CU-087 dumped: CU-104/CU-108/CU-227/
  CU-228 are exactly the four-directive clause-less shape; CU-084–087 are the
  accept-every-spending-context shells the artifact refuses; CU-017 is the
  tag-fact-ladder reject-all.
- **C8** `grep -n "sibling\|pascard\|bare-accept\|reject-all" …/CU-228…clog`
  → CU-228's header records the same posture split (reject-all cardalog,
  bare-accept refused, karda no-export sibling reading).
- **C9** Comment-stripped artifact code lines grepped for
  `/\*|#|->|;|!|if|findall|forall` → none; `LC_ALL=C grep -n '[^ -~]'` on the
  artifact → no hits (ASCII-only, tab-free).
  **C9b** pascard sibling body read: `program ScalusBilinearAccumulators;
  params Context begin accept end.` with `purpose: none` — as disclosed.
- **C10** coverage.jsonl lane fields for CU-095/227/228/229 (+CU-230-era
  units) → `w3-cu-0095-cardalog`, `w3-cu-0227-cardalog`,
  `w5-cu-0228-cardalog`, `w5-cu-0229-cardalog` (ledger convention).
- **C11** Parse gate, run from `/Users/angerman/Projects/zw3rk/cabol`:
  `_build/install/default/bin/cardalog check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-230-scalus-bilinear-accumulators/CU-230-scalus-bilinear-accumulators.clog`
  → output `cardalog check: CLOG-LC2-E-PARSE: …CU-230-scalus-bilinear-accumulators.clog:186:47-186:47: invalid character '['`,
  **exit 1** — matches VERIFICATION.md's recorded diagnostic.
- **C12** HARNESS.md grep → :74 records the locked fixture itself failing
  `check` with `invalid character '['` (route-baseline corroboration).
- **C13** mtimes of the unit directory (`ls -la`): `.pascard` 12:15, `.abas`
  12:17, `.karda` 12:25, `.clog` 12:28, `.cabol` 12:38, companions 13:19
  (basis of advisory F3).

## What I did NOT check

- I did not re-read all eight FC00–FC07 cardalog files end-to-end; I relied on
  the style guide's verbatim distillation of them (CLG-01…CLG-15 quotes with
  line cites), the byte-locked fixture (read in full), and the
  coverage-registered precedents, plus a spot-read of
  `FC04-nft-mint-one-shot/cardalog/port.clog` (pre-lock stratum, idiom only).
- I did not verify the historical count "110" at the lane's sweep time; I
  re-ran the sweep on today's 114-artifact superset (a superset re-proof of
  the zero-hit claims; the 110/110 export_validator claim reads 114/114 today).
- I did not run `dune build`/`make` (forbidden); `_build/install/default/bin/cardalog`
  existed and ran as-is. Whether that binary is current against HEAD sources
  is outside this review; its diagnostic matches VERIFICATION.md's recorded
  run and the HARNESS baseline, so the evidence is internally consistent.
- I did not read `G2Accumulator.scala` (not this unit's pinned source; the
  artifact records it as untranslated and the registry names it a distinct
  row-sibling — existence confirmed by `ls` of the package only).
- I did not adjudicate the unit-wide pascard-vs-cardalog posture split
  (controller business per CLG-18; both sides are disclosed in their own
  headers; this review judges only the cardalog posture, which is the correct
  rung for this language per CLG-17).
- I did not review the four sibling artifacts of CU-230 (separate per-artifact
  reviews); SOURCE.md's per-language purpose lines for them were spot-checked
  only against the pascard artifact's own header.
- I could not determine when in the lane's session the "not yet present"
  sibling check was made (F3); mtimes bound only the stale-at-write fact.

## Findings summary

- F1 (advisory, controller): lane id `w5-cu-0230-cardalog` vs CLG-19.2's
  literal `wave-<unit-slug>-cardalog` template — ledger-conformant, guide text
  stale; pascard sibling is the outlier. No artifact change demanded.
- F2 (advisory): "Shape (63 lines …)" phrasing (file is 79 lines; 63 = the
  `@Compile` object span :17-79). No artifact change demanded.
- F3 (advisory, accuracy): stale "adabasic/karda artifacts are not yet
  present" note (.clog:158-160), false at final write per mtimes; superseded
  by the controller's LIMITATIONS.md reconciliation. No artifact change
  demanded; recorded so the reconciliation is visible.

No blocking findings in any of the six classes. Verdict: **ACCEPT**
(record as accepted-pending-route per A6: sanctioned locked forms, route
rejection reproduced and logged).
