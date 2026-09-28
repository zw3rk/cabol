# Senior review (W4 round 2 — FINAL) — CU-110-opshin-example-pool-validator × karda

**VERDICT: ACCEPT** (accepted-pending-route: a6_confirmed = true and the route rejects the
locked surface) — FINAL at this round per L-5.

- unit_id: CU-110-opshin-example-pool-validator
- language: karda
- artifact: examples/corpus-idiomatic/cardano-2026-08-29/CU-110-opshin-example-pool-validator/CU-110-opshin-example-pool-validator.karda
- artifact sha256 (verified this session): 0f5369f93839a3a088720d0020ec79df19072388a53e9daf699360e40b2e3774 (matches the ask; differs from the round-1 bytes 7a605359…2699a, as expected after the revise)
- corpus source: repositories/OpShin/opshin/870817746fec/examples/smart_contracts/pool_validator.py under the corpus checkout; sha256 verified this session: 8fa5826aaffb55c75c89bab3c638e48bc0a1c06047630914099054bfe62241c7 (matches the ask, SOURCE.md:9, artifact :6); read IN FULL (131 lines)
- reviewer: model GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution after the Kimi allowance was exhausted (CLAUDE.md); date 2026-09-28 (as directed by the review ask); campaign base commit 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (verified real: `git rev-parse --verify 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f^{commit}` → 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f); W4 review round 2 (campaign plan T-21/L-5)
- rubric: lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md (six classes, verdict law, §5 surface-baseline caveat)
- round-1 dossier read: reviews/w4-r1/CU-110-opshin-example-pool-validator-karda/REVIEW.md (REVISE, two findings F1/F2, three non-blocking observations O-1..O-3)
- style authorities: sections/karda.md (KRD-01..KRD-19), test/family/locked_fc01/family_vesting_claim.karda (read IN FULL this session; sha256 verified = ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153, the style-guide pin), PHASE8-DESIGN-ACTIONS.html (sha256 verified = 454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4, the style-guide pin; Karda-actions / LD-K1/K2/K3 and frozen-extension regions read this session), examples/family/contracts/ FC00–FC07 (pre-lock per KRD-01)
- bias control: the translator self-report was neither requested nor seen; SOURCE.md/LIMITATIONS.md claims audited against reality and none credited as proof
- same-round precedent: reviews/w4-r2/CU-056-cardano-swaps-karda/REVIEW.md (ACCEPT accepted-pending-route; the sibling that carried the identical round-1 F1 direction inversion)

## Round-1 corrections — verification on the current bytes

- **F1 — applied-exactly.** Artifact banner now reads "Net acceptance relation: strictly
  stronger than the source -- the artifact admits no spend (empty acceptance set, liveness
  loss only), while the source admits invariant-satisfying swap, deposit-liquidity, and
  withdraw-liquidity spends over a pool UTxO holding exactly one pool NFT."
  (artifact :96-100) — the exact suggested sentence, direction word corrected, explanatory
  clauses kept. LIMITATIONS.md karda line 67 now reads "…admits no spend — strictly stronger
  than the source, which admits invariant-satisfying swap/deposit/withdraw spends; purpose
  preserved (KRD-17 rung b)." — same single-word fix, clauses kept. Verified true against the
  source this session: a constant-`0b` policy has an empty acceptance set (a subset of every
  acceptance set the source has) — strictly stronger; liveness loss only, safety preserved.
- **F2 — applied-exactly.** Artifact :62-65 now reads "…where get_diff(new, old) is new -
  old clamped at 0 (29-33): balance increases are fee-penalized, decreases are not: the
  factor subtracts get_diff(new, old) * swap_fee exactly when the reserve grew, and the clamp
  zeroes the term on a decrease." Verified true against the source this session:
  pool_validator.py:29-33 returns max(0, new−old) and :46-48 subtracts get_diff · fee_num
  inside each factor, so the fee term is non-zero exactly when the reserve increased. The
  round-1 suggestion was prefixed "e.g."; the applied wording spells "get_diff(new, old) *
  swap_fee" instead of "get_diff · swap_fee" — same substance, faithful in-file adaptation.
  Single occurrence; the policy-comment restatement (:134-138) still carries no direction
  gloss, as round-1 required.
- **Revision-diff verification:** `git diff 1d64bddea 2059ebb15 -- <unit dir>` (run this
  session) shows the ONLY changes to the unit are (a) the F1 fix in the artifact banner and
  LIMITATIONS.md karda line 67, (b) the F2 rewrite in the artifact banner, (c) the VERIFICATION.md
  karda mechanical-state annotation "(re-gated post w4-r1-revise 2026-09-28)", and (d) one
  incidental blank line before LIMITATIONS.md's "## cardalog" heading. `git diff 2059ebb15 --
  <unit dir>` → 0 lines and `git status --porcelain -- <unit dir>` → empty: the working-tree
  bytes under review are exactly the committed revise bytes. No other content was touched; the
  revision introduced no new defect.
- **O-1/O-2/O-3 (round-1 non-blocking, no correction required):** persist unchanged
  ("CU-039:9" pointer at artifact :86, "prelude.py:81-83" at artifact :74 and LIMITATIONS.md:69,
  the karda-side generic strict-subscript disclosure). Their substantive claims were re-verified
  true this session (checks 6 and 7). Per round-1's explicit ruling these are prose citation
  nits, not defects; they do not block acceptance.

## Class-by-class result (scored afresh, fresh eyes)

1. **Fidelity — PASS.** Full trace re-performed against the source read IN FULL this session;
   every policy-bearing element is traceable in the artifact or LIMITATIONS, none silently
   simplified, none inverted: redeemer constants 0/1/2 (:13-15 → artifact :25-26),
   fee_den=1000 (:36 → :27, :134, :137), the exact check_swap formula twice with correct
   argument mapping swap_fee→fee_num, in_a/in_b→old_a/old_b, out_a/out_b→new_a/new_b
   (:39-48 → :59-63 header, :134-138 policy comments), the get_diff clamp (:29-33 → :62, :137),
   the corrected fee-direction gloss (:63-65, now true — see F2), quantity_of double-default-0
   vs quantity_of_asset strict-subscript faulting (:18-26 → :43-50), find_own_output
   first-match + "Missing own output" (:51-56 → :22-24, :122-123), Spending-purpose assert
   mapped to the combinator with "Invalid purpose" (:62-65 → :30-33), 6-component datum in
   source order (:68-71 → :17-21, :102-113), mint read [lp_token][pool_nft.name] with
   "the LP asset name is the pool NFT's name" (:74 → :47-50, :138), NFT==1 on the input
   (:98 → :17-18, :121-122), NoScriptHash (:99-100 → :38-39, :124), inline-datum requirement
   "Missing inline output datum" (:82-88 → :38-40, :124-125), the five datum-continuity
   equalities with minted_lp_tokens correctly NOT among them (:101-105 → :40-43, :125-126),
   deposit arm (:107-112 → :51-53, :127-129), withdraw arm (:113-118 → :54-56, :130-132),
   swap arm (:119-128 → :57-59, :133-138), "Invalid redeemer" (:129-130 → :66), no validator
   parameter / no signer check (:59 → :27-28). Purpose preserved (spending, never swapped).
   Posture: KRD-17 rung (b) fail-closed with a sound no-common-conjunct argument — re-verified
   against :107-130 that the three arms' obligations are genuinely disjoint beyond the shared
   prefix, so a redeemer-blind surrogate would state a rule the source does not make. The net
   acceptance relation is now recorded in the correct direction (F1 fix).
2. **Surface legality — PASS.** Every form sanctioned: slash comments one `/` per line
   (KRD-02; authority "preserve q slash comments"), `imports:`PlutusV3`PoolDatumV1;`
   (byte-shape of fixture:2; KRD-03(1)/KRD-14; named-but-unbuilt module = the adjudicated
   CU-019 convention, pilot-r1 ACCEPT O-6/O-7), `poolLogic:{[tx;datum] … 0b };` (KRD-03(2)/
   KRD-07; authority "0b rejects and 1b becomes the required V3 Unit success"; unused lambda
   parameters conform to the LD-K3 `[TxInfo; Datum] -> Bool` type contract), the multi-line
   `compiledValidator:PlutusV3.spendingValidator[PoolDatumV1.PoolDatum; poolLogic];`
   (byte-shape of fixture:10-13; KRD-03(3)), `PlutusV3.exportValidator[`compiledValidator;
   compiledValidator];` (fixture:16; KRD-05). No percent comments, no `plutus: v3` preamble,
   no `on Tag:` dispatch, no dossier algebra (KRD-13), no Unicode glyphs (`LC_ALL=C grep -c
   '[^ -~]'` → 0; tabs 0), one layer only (KRD-01), no cross-language leakage, nothing outside
   the frozen module/imports:/constrType/cast/spendingValidator/exportValidator extension list
   (authority region read this session). Minting teaching forms not used (no
   MintsExactlyOne/AuthoritySpent anywhere in the file).
3. **Idiomaticity — PASS.** The file reads like the locked fixture and the accepted
   same-posture artifacts — lowerCamelCase `poolLogic`/`compiledValidator` (KRD-11), the
   four-part skeleton in fixture order (KRD-03), comments-inside-lambda matching the accepted
   CU-019/CU-016/CU-056 shapes, the datum-module banner with "declared for datum-shape
   fidelity only" matching the adjudicated CU-019/CU-103/CU-144 convention, datum fields in
   true source order, lane id `w4-cu-0110-karda` (KRD-19(2) unit-based form) and reviewer
   `queued (…)` — correct for an unaccepted artifact at this round per KRD-19(1) and the ask.
   The persistent O-1/O-2 citation nits are prose imprecision, not idiom breaks (round-1
   adjudication, unchanged).
4. **Honesty — PASS.** Every testable claim audited true this session: both sha256 pins
   re-verified (check 1); the parse gate reproduced byte-identically with the exact command
   the ask names (check 8) — this also corroborates VERIFICATION.md's new "(re-gated post
   w4-r1-revise 2026-09-28)" annotation; "admits no spend" true of the `0b` body; the
   unattested-arithmetic claim re-verified by a fresh sweep (check 6: scalar `*` zero hits,
   arithmetic binary `-` zero candidates, scalar `+` exactly one attestation at CU-039 karda
   :88); prelude.py citations substantively true (resolve_datum_unsafe :77-90, datum-hash
   branch :83-84, own_spent_utxo :111-119 — read this session); every karda LIMITATIONS gap
   entry verified against the source (redeemer dispatch, mint view, traversals, output-datum/
   reference-script reads, datum-continuity asserts, arithmetic unattestation, datum-module
   spelling gaps, resolve_datum_unsafe nuance, no-surrogate justification); the revision diff
   is exactly the two corrections plus the re-gate annotation (check 4) — nothing was weakened
   or added beyond the review's corrections. No overstated fidelity, no missing limitation, no
   fabricated verification data.
5. **License/provenance — PASS.** The artifact header carries unit-id, corpus-row CC-0110,
   repo OpShin/opshin, pin 870817746fecf13ac7d0bdea99ff3f35702c38ae, path
   examples/smart_contracts/pool_validator.py, source sha256, license MIT (re-verified against
   licenses/OpShin/opshin/870817746fec/LICENSE.txt in the corpus checkout — MIT grant text,
   "Copyright (c) 2022 Niels Mündler"), base commit (verified real), date 2026-09-28, lane,
   reviewer queued-plus-prose — correct for this round per the ask. SOURCE.md's karda section
   matches the artifact (purpose spending; artifact path). Catalogue row CC-0110
   (catalogue/tables/contract_catalogue.csv:111) confirms "OpShin example — Pool validator",
   category "Pool / shared state", script purpose "Spending".
6. **Parse evidence — PASS.** VERIFICATION.md karda entry records the route command
   (`dune exec karda -- check <artifact>`, executed via _build/install/default/bin/karda),
   exit 1, mechanical state parse-rejected-route-prelock (re-gated post w4-r1-revise
   2026-09-28), and first diagnostic "karda syntax line 1, column 1-line 1, column 1:
   unexpected character" — reproduced this session byte-identically (check 8). The identical
   rejection on the locked fixture itself (check 9) confirms the failure is the pre-lock route
   rejecting the sanctioned locked surface (line 1 column 1 is the `/` comment), i.e. A6
   evidence, not a defect.

## A6 determination

**a6_confirmed: true.** (a) Every locked-surface form the artifact uses is sanctioned by the
locked fixture (byte-shapes compared this session), the Phase 8 authority (LD-K3 combinator
contract, frozen extension list, 0b/1b semantics — regions read this session, sha256 pin
verified) and the style guide (KRD-01..KRD-19); the constant-`0b` posture is the adjudicated
CU-019/CU-013/CU-016 reject-all convention (KRD-17 rung b), and the same-round precedent
CU-056 × karda w4-r2 ACCEPT confirms it. (b) The parse failure is reproduced and logged
(VERIFICATION.md + checks 8-9). The route must not be pleased by rewriting into pre-lock
spelling (HARNESS.md §Surface-baseline caveat).

## Checks run (this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact> <corpus source>` → artifact
   0f5369f93839a3a088720d0020ec79df19072388a53e9daf699360e40b2e3774 (matches ask), source
   8fa5826aaffb55c75c89bab3c638e48bc0a1c06047630914099054bfe62241c7 (matches ask). PASS.
2. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.karda` →
   ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153 (matches style-guide
   pin). PASS.
3. `shasum -a 256 lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`
   → 454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4 (matches style-guide
   pin); `git rev-parse --verify 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f^{commit}` →
   2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. PASS.
4. `git diff 1d64bddea 2059ebb15 -- <unit dir>` (revision diff) and `git diff 2059ebb15 --
   <unit dir>` + `git status --porcelain -- <unit dir>` (working tree = committed revise
   bytes, 0 lines): the revision is exactly F1 + F2 + the VERIFICATION.md re-gate annotation
   + one blank line. PASS.
5. Read pool_validator.py IN FULL (131 lines) and prelude.py regions :70-125: `def
   resolve_datum_unsafe` at :77, datum-hash branch at :83-84, `def own_spent_utxo` at :111.
   PASS (O-2/O-1 pointer nits as adjudicated in round 1; substance true).
6. Scalar-arithmetic attestation sweep over every corpus `.karda` non-comment line: scalar
   `*` — zero hits; arithmetic binary `-` — zero candidates (only prose hyphens inside
   require-message strings); scalar `+` — exactly one attestation, CU-039 karda :88
   `(datum`waitTime)+datum`lockTime`; the `+/`/`&/` reductions present in several artifacts
   (CU-061:116, CU-084:58, CU-088:154/263, CU-144:88). Supports the artifact's
   unattested-arithmetic claim. PASS.
7. `LC_ALL=C grep -c '[^ -~]' <artifact>` → 0 (no non-ASCII glyphs; KRD-13); tab count 0. PASS.
8. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-110-opshin-example-pool-validator/CU-110-opshin-example-pool-validator.karda`
   → stdout `karda syntax line 1, column 1-line 1, column 1: unexpected character`, **exit
   1** — matches VERIFICATION.md karda (exit 1, same first diagnostic, mechanical state
   parse-rejected-route-prelock, re-gated post w4-r1-revise). PASS.
9. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → identical diagnostic, exit 1 — the route baseline rejects the locked fixture the same
   way; the artifact's rejection is the sanctioned-surface rejection. PASS.
10. License: MIT grant text verified at licenses/OpShin/opshin/870817746fec/LICENSE.txt in the
    corpus checkout; catalogue row CC-0110 (catalogue/tables/contract_catalogue.csv:111 /
    .jsonl:110) matches unit identity, category "Pool / shared state", script purpose
    "Spending". PASS.
11. Precedent reads (read-only): round-1 dossier (REVISE findings/corrections), same-round
    w4-r2 sibling reviews/w4-r2/CU-056-cardano-swaps-karda/REVIEW.md (ACCEPT
    accepted-pending-route — identical F1-family correction verified applied there), accepted
    prior-wave karda 0b-posture artifacts CU-013/CU-016/CU-019 and CU-039:88 scalar-`+`
    attestation (cited by round 1; CU-039 re-read directly this session). PASS.

## What I did NOT check

- No dune build / make was run (forbidden by the ask); the karda binary pre-existed
  (`_build/install/default/bin/karda`). I did not verify the binary was built at the campaign
  base commit — only that its behavior matches the recorded baseline (check 9).
- The other four languages of this unit (cabol/pascard/adabasic/cardalog) — out of scope for
  this review; cross-language posture reconciliation is the controller's (the LIMITATIONS
  disclose the differing postures per language; all five sections state their net acceptance
  relation).
- SOURCE.md's "90/90 provenance_ok" whole-wave claim — controller-assembled; I verified only
  the karda slice (sha256, header fields, purpose, license, catalogue row).
- opshin's compiled CBOR datum encoding (TupleType, type_impls.py:1042) — the karda
  LIMITATIONS explicitly disclaim any such claim ("shape fidelity disclosed only"), so there
  is no claim to audit.
- No static type-check of the policy — impossible at the base commit (adapter modules
  unauthored; route pre-lock); rests on the LD-K3 type contract per the CU-019 adjudication.
- The campaign ledgers are not present in the working tree; the review will be recorded by
  the controller per A12 (I did not and may not touch them).
- Whether the PoolDatumV1 module will eventually exist in the installed module set —
  adjudicated CU-019 convention (named-but-unbuilt module), out of scope for artifact review.

## Verdict law application

Both round-1 corrections applied exactly; the revision diff touches nothing else; the six
classes all pass on a fresh full scoring; a6_confirmed is true with the parse failure
reproduced and logged → **ACCEPT as accepted-pending-route**, FINAL at this round (L-5: this
was the second and final revise round; no REVISE is available and none is needed — the
residual O-1/O-2 prose citation-pointer imprecisions were explicitly adjudicated non-blocking
in round 1, were not part of the corrections, and their substantive claims are independently
verified true this session).
