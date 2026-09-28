# Senior review (W4 round 1) — CU-110-opshin-example-pool-validator × karda

**VERDICT: REVISE** — **a6_confirmed: true** (accepted-pending-route is available once the two
one-line corrections below are applied; the surface/legality, honesty, provenance and
parse-evidence classes pass as-is, and the policy body itself is correct and must not be
weakened to satisfy the route).

- unit_id: CU-110-opshin-example-pool-validator
- language: karda
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-110-opshin-example-pool-validator/CU-110-opshin-example-pool-validator.karda
- artifact sha256 (verified this session): 7a605359832537f6c463db2531012ab4a6079ea2f2bb801d797b41d2b0e2699a (matches the ask)
- corpus source: repositories/OpShin/opshin/870817746fec/examples/smart_contracts/pool_validator.py under the corpus checkout; sha256 verified this session: 8fa5826aaffb55c75c89bab3c638e48bc0a1c06047630914099054bfe62241c7 (matches the ask, SOURCE.md:9, artifact :6); read IN FULL (131 lines)
- reviewer: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution after the Kimi allowance was exhausted (CLAUDE.md); date 2026-09-28; campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified real: `git rev-parse --verify 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f^{commit}` → 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f); W4 review round 1 (campaign plan T-21)
- rubric: lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md (six classes, verdict law)
- style authorities: sections/karda.md (KRD-01..KRD-19), test/family/locked_fc01/family_vesting_claim.karda (read in full; sha256 verified = ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153, the style-guide pin), PHASE8-DESIGN-ACTIONS.html (sha256 verified = 454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4, the style-guide pin; LD-K3 / frozen-extension / Boolean-semantics regions read), examples/family/contracts/ FC00–FC07 (pre-lock per KRD-01)
- bias control: the translator self-report was neither requested nor seen; SOURCE.md/LIMITATIONS.md claims were audited against reality and none was credited as proof

## Findings (blocking, both repairable — exact corrections for the fresh revise lane)

**F1 — Net-acceptance-relation direction word inverted (class-1 recording error / KRD-17
direction; artifact banner and LIMITATIONS.md karda section).**
- Artifact `CU-110-...karda:94-97`: "Net acceptance relation: **strictly weaker** than the
  source -- the artifact admits no spend, while the source admits invariant-satisfying swap,
  deposit-liquidity, and withdraw-liquidity spends over a pool UTxO holding exactly one pool
  NFT."
- LIMITATIONS.md karda section, line 67: "Posture fail-closed: poolLogic returns 0b, admits
  no spend — **strictly weaker** than the source, which admits invariant-satisfying
  swap/deposit/withdraw spends; purpose preserved (KRD-17 rung b)."
- A constant-`0b` policy that admits nothing is the **strictly stronger** acceptance relation
  (its acceptance set is empty — a subset of every acceptance set the source has; the loss is
  liveness only, safety is preserved). The campaign convention is uniform in that direction
  and this artifact inverts it:
  - accepted prior-wave karda precedents with the identical 0b posture: CU-013 karda
    (w3-r1 ACCEPT; artifact :78 and LIMITATIONS.md:70 "net acceptance **strictly stronger**
    than source (…; artifact accepts nothing)"), CU-016 karda (w3-r1 REVISE → w3-r2 ACCEPT;
    artifact :67-68 and LIMITATIONS.md:65 "**strictly stronger** - this artifact rejects
    every transaction (KRD-17(b) fail-closed)"). CU-019 karda (pilot-r1 ACCEPT) established
    the same 0b posture with no contrary wording.
  - same-wave adjudications: CU-055 × karda (w4-r1 ACCEPT) explicitly credits the
    "strictly stronger — the artifact rejects every spend" sentence as "true of a
    constant-`0b` policy" (reviews/w4-r1/CU-055-cardano-options-karda/REVIEW.md:86-89), and
    the sibling review CU-056 × karda (w4-r1 REVISE, F1) corrected the identical inversion:
    "A policy that admits nothing is the **strictly stronger** acceptance relation (its
    acceptance set is empty; the loss is liveness only)"
    (reviews/w4-r1/CU-056-cardano-swaps-karda/REVIEW.md:20-24).
  - KRD-17: every LIMITATIONS language section must state the net acceptance relation with
    its direction; a direction word saying the opposite of the stated facts misdescribes the
    security posture (a scanning reader would conclude fail-open / safety loss where the
    truth is fail-closed / liveness loss).
- Not a REJECT trigger: the operative facts in the same sentences ("admits no spend", "fails
  closed", "0b", "KRD-17 rung b") are true and unambiguous; fidelity is not overstated, no
  limitation is missing, no verification datum is fabricated.
- **Correction (revise lane):** in the artifact banner (lines 94-97) and in LIMITATIONS.md
  karda line 67, replace "strictly weaker" with "strictly stronger" and keep the existing
  explanatory clauses. Suggested banner sentence: "Net acceptance relation: strictly stronger
  than the source -- the artifact admits no spend (empty acceptance set, liveness loss
  only), while the source admits invariant-satisfying swap, deposit-liquidity, and
  withdraw-liquidity spends over a pool UTxO holding exactly one pool NFT."

**F2 — Fee-direction gloss on check_swap contradicts the formula it annotates (class-1
recording error in the artifact banner).**
- Artifact `CU-110-...karda:62-63`: "… where get_diff(new, old) is new - old clamped at 0
  (29-33): **balance decreases are fee-penalized, increases are not**."
- The source's get_diff (pool_validator.py:29-33) returns max(0, new−old) — the *increase* —
  and check_swap (pool_validator.py:46-48) subtracts get_diff(…) * fee_num inside each
  factor: `new_a * fee_den - get_diff(new_a, old_a) * fee_num`. The fee term is therefore
  non-zero exactly when the reserve **increased** (the deposited amount is credited net of
  the fee: with fee_den=1000 and fee_num=swap_fee, an increase of Δ is counted at Δ·(1000−swap_fee)/1000),
  while a **decrease** contributes zero fee term (the clamp zeroes it). The gloss states the
  opposite. Verified against the source read this session.
- The formula itself is recorded exactly and correctly twice (artifact :59-63 header and
  :131-135 policy comments, argument mapping swap_fee→fee_num, in_a/in_b→old_a/old_b,
  out_a/out_b→new_a/new_b all correct), so no policy operator is missing or altered — but the
  banner is the unit's pinned record of the source's economics (the CU-056 × karda w4-r1 F2
  standard: a recorded description contradicting the source's actual semantics is a
  fidelity-of-record error), and this clause inverts the recorded formula's meaning.
- Not a REJECT trigger: the recorded formula and clamp are faithful; the inverted clause is
  an interpretive gloss on them; no acceptance behavior and no LIMITATIONS claim depends on
  it.
- **Correction (revise lane):** artifact line 63, replace "balance decreases are
  fee-penalized, increases are not" with the inverted-and-precise wording, e.g. "balance
  increases are fee-penalized, decreases are not: the factor subtracts get_diff · swap_fee
  exactly when the reserve grew, and the clamp zeroes the term on a decrease." (Single
  occurrence; the policy-comment restatement at :131-135 carries no direction gloss and needs
  no change.)

## Non-blocking observations (no correction required; recorded for the revise lane's option)

- O-1 — Imprecise citation "scalar + (CU-039:9)" (artifact :84). The attested scalar infix
  `+` in an accepted karda artifact is at CU-039 karda :88
  (`require["too early";tx[`validity;`from]>(datum`waitTime)+datum`lockTime];`), sanctioned by
  the CU-039 × karda w1-r1 ACCEPT (O-4 pinned that confirmation). I could not locate any
  "corpus code record" document to which ":9" might point (searched the campaign tree and the
  corpus checkout; the string "CU-039:9" occurs nowhere else). The substantive claim is true
  and independently verified this session: my scan of every `examples/corpus-idiomatic/**/**.karda`
  code line found scalar `+` attested (CU-039:88) and **no** scalar `*` or binary `-` in any
  artifact — so "scalar multiplication and subtraction unattested" is accurate.
- O-2 — Imprecise citation "prelude.py:81-83" for the datum-hash branch (artifact :72-73).
  `resolve_datum_unsafe` is at prelude.py:77-92 (cited correctly at artifact :70); the
  datum-hash branch is prelude.py:83-84 (`if isinstance(attached_datum, SomeOutputDatumHash):`
  at 83, `res = tx_info.datums[attached_datum.datum_hash]` at 84), not 81-83. `own_spent_utxo`
  at prelude.py:111-122 is cited exactly right (artifact :32-33, :68). Substantive claims all
  true (verified by reading prelude.py this session).
- O-3 — The find_own_output scan's own faulting nuance (an output lacking the pool-NFT
  policy id entirely raises at pool_validator.py:19 before the ==1 test, so the scan is not
  total over symbol-less outputs) is disclosed for the sibling cardalog lane
  (LIMITATIONS.md:88) but only generically for karda (artifact :43-45 discloses strict
  subscripts for the token_a/token_b probes at :76-80). Immaterial here: every traversal is
  recorded inexpressible (KRD-15(5)) and the whole policy rejects everything; nothing can be
  silently simplified by a constant-`0b` body.

## Class-by-class result

1. **Fidelity — FAIL (repairable):** F1 and F2. Otherwise complete: every policy-bearing
   element of the source is traceable in the artifact or LIMITATIONS — redeemer constants
   0/1/2 (:13-15 → artifact :25-26), fee_den=1000 (:36 → :27, :134), the exact check_swap
   formula with argument mapping and the get_diff clamp (:29-48 → :59-63, :131-135),
   quantity_of double-default-0 vs quantity_of_asset strict-subscript faulting (:18-26 →
   :43-45, :47-50), find_own_output first-match + "Missing own output" (:51-56 → :22-24,
   :118-120), Spending-purpose assert mapped to the combinator (:62-65 → :30-33), 6-component
   datum in source order (:68-71 → :17-21, :99-110), mint read
   [lp_token][pool_nft.name] (:74 → :47-50, :135), NFT==1 on the input (:98 → :17-18),
   NoScriptHash (:99-100 → :38-39), inline-datum requirement (:82-88 → :38-40), the five
   datum-continuity equalities with minted_lp_tokens correctly NOT among them (:101-105 →
   :41-43), deposit arm (:107-112 → :51-53), withdraw arm (:113-118 → :54-56), swap arm
   (:119-128 → :57-59), "Invalid redeemer" (:129-130 → :64), no validator parameter / no
   signer check (:59 → :27-28). Purpose preserved (spending, never swapped). Posture: KRD-17
   rung (b) fail-closed with a sound no-common-conjunct argument — the three arms' additional
   obligations are genuinely disjoint beyond the shared prefix (verified against :107-130),
   so a redeemer-blind surrogate would state a rule the source does not make.
2. **Surface legality — PASS:** every form is sanctioned — slash comments (KRD-02; authority
   "preserve q slash comments"), `imports:`PlutusV3`PoolDatumV1;` (fixture:2 byte-shape;
   KRD-03(1)/KRD-14; named-but-unbuilt module = adjudicated CU-019 convention, pilot-r1
   ACCEPT §7 O-6/O-7), `poolLogic:{[tx;datum] … 0b };` (KRD-03(2)/KRD-07; authority "0b
   rejects and 1b becomes the required V3 Unit success"; unused lambda parameters confirmed
   by the LD-K3 type contract, CU-019 review C-3), the multi-line
   `PlutusV3.spendingValidator[PoolDatumV1.PoolDatum; poolLogic];` (fixture:10-13
   byte-shape; KRD-03(3)), `PlutusV3.exportValidator[`compiledValidator;compiledValidator];`
   (fixture:16; KRD-05). No percent comments, no `plutus: v3` preamble, no `on Tag:`
   dispatch, no dossier algebra (KRD-13), no Unicode glyphs (non-ASCII byte count 0), one
   layer only (KRD-01), no cross-language leakage, nothing outside the frozen
   module/imports:/constrType/cast/spendingValidator/exportValidator extension list
   (authority ~:1267-1269, read this session).
3. **Idiomaticity — PASS:** the file reads like the locked fixture and the accepted
   same-posture artifacts — lowerCamelCase `poolLogic`/`compiledValidator` (KRD-11), the
   four-part skeleton in fixture order (KRD-03), comments-inside-lambda matching the
   accepted CU-019/CU-016 shapes, the datum-module banner with "declared for datum-shape
   fidelity only" matching the adjudicated CU-019/CU-103/CU-144 convention, datum fields
   listed in true source order (no CU-056-F2-type error), lane id `w4-cu-0110-karda` and
   reviewer `queued (…)` matching the campaign's W2–W4 header convention (verified across
   all karda artifacts). O-1/O-2 citation nits noted above are prose imprecision, not
   idiom breaks.
4. **Honesty — PASS:** every testable claim audited true — both sha256 pins re-verified;
   the parse gate reproduced byte-identically (see checks); "admits no spend" true of the
   0b body; every karda LIMITATIONS gap entry verified against the source (redeemer
   dispatch, mint view, traversals, output-datum/reference-script reads, datum-continuity
   asserts, the arithmetic attestation, the datum-module spelling gaps, the
   resolve_datum_unsafe datum-hash nuance, the no-surrogate justification); no overstated
   fidelity, no missing limitation, no fabricated verification data. F1/F2 are direction/
   gloss errors adjacent to true operative facts, not dishonesty.
5. **License/provenance — PASS:** the artifact header carries unit-id, corpus-row CC-0110,
   repo OpShin/opshin, pin 870817746fecf13ac7d0bdea99ff3f35702c38ae, path
   examples/smart_contracts/pool_validator.py, source sha256, license MIT (verified against
   licenses/OpShin/opshin/870817746fec/LICENSE.txt in the corpus checkout — MIT grant text),
   base commit (verified real), date 2026-09-28, lane, and reviewer `queued` — correct for a
   first-round artifact (KRD-19(1)). SOURCE.md's karda section matches the artifact (purpose:
   spending; catalogue row CC-0110 confirms Pool / shared state, Spending).
6. **Parse evidence — PASS:** VERIFICATION.md karda entry records the route command, exit 1,
   mechanical state parse-rejected-route-prelock, and first diagnostic "karda syntax line 1,
   column 1-line 1, column 1: unexpected character" — reproduced this session byte-identically
   (check 7). The identical rejection on the locked fixture itself (check 8) confirms the
   failure is the pre-lock route rejecting the sanctioned locked surface (line 1 column 1 is
   the `/` comment), i.e. A6 evidence, not a defect.

## A6 determination

**a6_confirmed: true.** (a) Every locked-surface form the artifact uses is sanctioned by the
locked fixture (byte-shapes compared), the Phase 8 authority (LD-K3 combinator contract,
frozen extension list, 0b/1b semantics — regions read this session, sha256 pin verified) and
the style guide (KRD-01..KRD-19); the constant-`0b` posture is the adjudicated CU-019/CU-013/
CU-016 reject-all convention (KRD-17 rung b). (b) The parse failure is reproduced and logged
(VERIFICATION.md + checks 7-8 below). The route must not be pleased by rewriting into
pre-lock spelling (HARNESS.md §Surface-baseline caveat).

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact> <corpus source>` → artifact
   7a605359832537f6c463db2531012ab4a6079ea2f2bb801d797b41d2b0e2699a (matches ask), source
   8fa5826aaffb55c75c89bab3c638e48bc0a1c06047630914099054bfe62241c7 (matches ask). PASS.
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` →
   ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153 (matches style-guide
   pin). PASS.
3. `shasum -a 256 lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
   → 454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4 (matches style-guide
   pin). PASS.
4. `git rev-parse --verify 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f^{commit}` →
   2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. PASS.
5. Read pool_validator.py IN FULL (131 lines) and prelude.py regions :70-125; grep-verified
   `def resolve_datum_unsafe` at prelude.py:77, hash branch at :83-84, `def own_spent_utxo`
   at :111. PASS (two citation-pointer nits recorded as O-1/O-2).
6. Scalar-`*`/`-` attestation sweep over every `examples/corpus-idiomatic/*/**.karda` code
   line (awk filter excluding comment lines): zero hits for scalar `*` or binary `-`;
   scalar `+` present at CU-039:88. Supports the artifact's unattested-arithmetic claim. PASS.
7. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-110-opshin-example-pool-validator/CU-110-opshin-example-pool-validator.karda`
   → stdout `karda syntax line 1, column 1-line 1, column 1: unexpected character`, **exit
   1** — matches VERIFICATION.md karda (exit 1, same first diagnostic, mechanical state
   parse-rejected-route-prelock). PASS.
8. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → identical diagnostic, exit 1 — the route baseline rejects the locked fixture the same
   way; the artifact's rejection is the sanctioned-surface rejection. PASS.
9. `LC_ALL=C grep -c '[^ -~]' <artifact>` → 0 (no non-ASCII glyphs; KRD-13); tab count 0. PASS.
10. Precedent reads (read-only): reviews/pilot-r1/CU-019-…-karda/REVIEW.md (ACCEPT,
    a6_confirmed true; 0b posture confirmation C-1, module convention O-6/O-7, unused-params
    C-3), reviews/w3-r1/CU-013-…-karda/REVIEW.md (ACCEPT), reviews/w3-r1 + w3-r2/CU-016-…-karda
    (REVISE → ACCEPT), reviews/w1-r1/CU-039-…-karda/REVIEW.md (ACCEPT; scalar `+` pinned at
    :88, O-4), reviews/w4-r1/CU-055-…-karda/REVIEW.md (ACCEPT; "strictly stronger" wording
    credited :86-89), reviews/w4-r1/CU-056-…-karda/REVIEW.md (REVISE; F1 identical direction
    inversion, F2 datum-order standard), CU-103 sibling artifact (same repo/commit/conventions,
    review pending). PASS.
11. License: MIT grant text verified at
    licenses/OpShin/opshin/870817746fec/LICENSE.txt in the corpus checkout; catalogue row
    CC-0110 (contract_catalogue.csv:111 / .jsonl:110) matches unit identity, category
    "Pool / shared state", script purpose "Spending". PASS.

## What I did NOT check

- No dune build / make was run (forbidden by the ask); the karda binary pre-existed
  (`_build/install/default/bin/karda` → src/karda/karda_main.exe, symlink dated Sep 28). I did
  not verify the binary was built at the campaign base commit — only that its behavior
  matches the recorded baseline (check 8).
- The other four languages of this unit (cabol/pascard/adabasic/cardalog) — out of scope for
  this review; cross-language posture reconciliation is the controller's (the LIMITATIONS
  disclose the differing postures per language).
- SOURCE.md's "90/90 provenance_ok" whole-wave claim — controller-assembled; I verified only
  the karda slice (sha256, header fields, purpose, license).
- opshin's compiled CBOR datum encoding (TupleType, type_impls.py:1042) — the karda
  LIMITATIONS explicitly disclaims any such claim ("shape fidelity disclosed only"), so there
  is no claim to audit.
- No static type-check of the policy — impossible at the base commit (adapter modules
  unauthored; route pre-lock); rests on the LD-K3 type contract per the CU-019 adjudication.
- The campaign ledgers (review-log.jsonl, coverage.jsonl, units.jsonl) are not present in the
  working tree (find over lode/language-family returned none); precedent verdicts were taken
  from the review dossiers themselves, cited above. Not touched (read-only law respected).

## Verdict law application

Two repairable class-1 recording errors (F1 direction word, F2 fee gloss) → **REVISE** with
exact corrections, to a fresh revise lane (plan L-5; round 1 of at most 2). Not REJECT: no
honesty-class breach — the operative facts adjacent to both errors are true and no evidence
is fabricated. On a clean revise, this artifact is an ACCEPT candidate as
accepted-pending-route (a6_confirmed true).
