# T-31 final closure spot-audit — sample W1 (2 cells)

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context, reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md); date 2026-09-30.
- **Campaign base commit:** 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f; gate reproduction at final-HEAD binaries per the T-31 ask (T-30 closure matrix already verified all 635 recorded parse states reproduce at HEAD).
- **Sample:** deterministic hash-ordered W1 sample, 2 accepted artifacts: CU-164 × cardalog, CU-026 × karda.
- **Method:** fresh six-class re-scores; prior verdicts in `reviews/w1-r*` and the ledger rows were read as context only and credited nothing; SOURCE.md/LIMITATIONS.md/VERIFICATION.md audited against reality, not trusted.
- **Verdict: ACCEPT** (both sampled cells hold in all six classes; no campaign-level revise sweep opened by this sample).

## Cell 1 — CU-164-plinth-plutarch-comparison-vesting-spend × cardalog

Artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-164-plinth-plutarch-comparison-vesting-spend/CU-164-plinth-plutarch-comparison-vesting-spend.clog` (134 lines, read in full).

### Provenance (class 5)

- Artifact sha256 recomputed: `5f19ac53eab2127b704f3f09a2efbf34caa87ee3c399992a9e015dc47fb5c6e4` = ask value. Source `…/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Vesting/Contracts/Vesting.hs` recomputed `ed3a77b01cdc1d070c19835a06b3c4b2c4b024f0f4e36b9048bc0a524df038f5` = ask value.
- Header (lines 1-12) carries the complete A1 block (unit id, CC-0164, repo+commit+path, source sha256, BSD-3-Clause, purpose spending, base commit, date, lane `w1-cu-164-cardalog`, reviewer `queued`); lane id matches coverage.jsonl exactly; SOURCE.md's recorded Plinth twin hash recomputed and confirmed (`04bbf522…cacc`, VestingPlinth.hs); cabol LIMITATIONS' cited VestingState.hs hash confirmed (`9d1a79aa…c59e`). Locked-fixture pins recomputed: `family_vesting_claim.clog` `a806be07…2ff5`, `family_vesting_claim.karda` `ad279f33…6153` — both equal the style-guide pins.

### Parse evidence (class 6)

- Ran `_build/install/default/bin/cardalog check <artifact>` → **exit 1**, `cardalog check: CLOG-LC2-E-PARSE: …CU-164-….clog:101:11-101:11: invalid character '['` — byte-identical to VERIFICATION.md's record and the ask's mechanical state of record. Line 101 col 11 is the `[` of the locked `module/2` export list `[vesting_release/1]` — the same rejection class as the locked fixture baseline (HARNESS 2026-09-22, `1:33 invalid character '['`). A6 conditions (a) sanctioned form, (b) reproduced+logged both hold → accepted-pending-route confirmed by this review.

### Fidelity (class 1)

Source `mkVestingValidator` (Vesting.hs:159-251) audited line-by-line against the artifact header's policy summary; every citation checked and accurate: beneficiary signature (198-199, helper 115-121), own-input resolve + lovelace read (203-208, 52-64), release equation with `released = totalAmount - contractAmount` (213-220), net-ADA equation (221-222, 243-246; folds 67-99, credential test 46-50, fee 212), continuation check (223-238, helpers 101-113, 131-137), `plinearVesting` shape (143-153), `pgetEarliestTime` `_ -> 0` (123-129), PDNothing/non-Spending rejections (250-251). Datum field order `vesting_datum(Beneficiary, _StartTimestamp, _Duration, _Amount)` matches `VestingState.hs:26-31` (`vdBeneficiary, vdStartTimestamp, vdDuration, vdAmount`, verified by grep at lines 26-30); redeemer `Release Integer` at :42 as cited. The source has **no independent time conjunct** — verified: `txEarliestTime` (line 211) feeds only the `releaseAmount` let (219) — so omitting any `tx_validity_start` goal is faithful, and the artifact records the reasoning. The source contains no policy literals, so none could be dropped or inverted; every branch is accounted for (zero-release pre-start continuations and the non-finite-bound class are both explicitly recorded as falling under the blanket rejection, header lines 79-86 — and I verified the source really can accept those classes). Fail-closed rung (b) via clause-less `release_schedule_honoured/1` is the correct CLG-17 posture: the only expressible leg besides the boundary is the signature, and signature-only would authorize unverified drains.

### Surface legality (class 2)

Directive skeleton and order identical to the locked fixture (module/2 → use_module(cardano_plutus_v3) → use_module(vesting_datum_v1) → plutus(v3) → export_validator → traversal_bound; artifact 100-107 vs fixture 1-7); head shape `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(vesting_datum(…))))` is the fixture's form (fixture:10-17); `tx_signer/2` imported relation (CLG-06); `traversal_bound(tx_signer/2, signatories_of(1))` identical to fixture:7 and used by the body (CLG-13); named ignores each occur once and are never rebound (CLG-05); LD-D3 directives for the local helper (113-115) are the CLG-12 DO forms and LIMITATIONS notes their non-fixture attestation as CLG-12 itself requires. No `;`/`->`/cut/`once`/`findall`, no invented accessors, no foreign comment form, no second module. The `vesting_datum/4` arity follows the per-contract datum module convention (CU-041/CU-204 precedent, disclosed in header + LIMITATIONS with the fixture-name note).

### Idiomaticity (class 3)

Technical body reads as the canonical family form: fixture skeleton, deep-pattern head, conjunctive body, policy-descriptive snake_case naming (`vesting_release`, `release_schedule_honoured`), explanatory `%` comments modeled on the fixture's own line 9. PASS.

### Honesty (class 4)

No overstatement found. The one checkable strong claim — "the only arithmetic in any canonical or same-wave cardalog artifact is CU-039's single infix `+` (CU-039 .clog:178)" — was independently re-derived: `CU-039…vault-aiken.clog:178` is `    From > WaitTime + LockTime.`; a corpus-wide grep of all `.clog` bodies (comment lines excluded) finds infix arithmetic only in CU-018 (:184-185, W2), CU-023 (:217, W2) and CU-039 (:178, W1) — W1 wave membership confirmed via `waves/W1-selection.md` (CU-018/CU-023 are W2 rows per `waves/W2-selection.md:71-72`), so the claim is true as written, and the load-bearing part (no `*`, `div`, or binary `-` anywhere in any `.clog` body) is verified outright. VERIFICATION.md's diagnostic, state, and exit code all reproduce. LIMITATIONS records every gap, both deviation classes, the datum-module convention question, and the LD-D3 attestation caveat. PASS.

## Cell 2 — CU-026-cardano-foundation-template-payment-spli × karda

Artifact `examples/corpus-idiomatic/cardano-2026-08-29/CU-026-cardano-foundation-template-payment-spli/CU-026-cardano-foundation-template-payment-spli.karda` (83 lines, read in full).

### Provenance (class 5)

- Artifact sha256 recomputed `0f111a1f967fb154b071f58ddb163e48e6d4f06a6a0d571afb3063e7ce224281` = ask value. Source `…/cardano-foundation/cardano-templates/cbc86fc5d5a2/payment-splitter/fullstack/scalus/PaymentSplitterValidator.scala` recomputed `78df1e82aebe708d62f5f7d629bf76c8576ee3d4debc34e94e5e99856b0bbe5f` = ask value.
- Header (lines 1-12) carries the complete A1 block with MIT matching corpus row CC-0026. Two non-blocking bookkeeping observations, both disclosed in the unit's own records: (i) header date 2026-09-22 vs SOURCE.md translation date 2026-09-23 — disclosed in LIMITATIONS (adabasic section: "Header date pinned to 2026-09-22 by the work order although authored 2026-09-23 (followed the ask)"); (ii) header lane `w1-cu-0026-karda` vs coverage.jsonl `w1-cu-026-karda` — a zero-padding normalization: a census I ran over all 635 coverage rows finds 63 header/coverage lane mismatches, every one the same `cu-00NN`→`cu-0NN` shape (T-22 normalized coverage vs immutable accepted headers), and the karda LIMITATIONS discloses the lane-id spelling question at authoring time. Neither misstates unit/repo/commit/path/sha/license provenance; neither is artifact-repairable without violating the accept-immutability law. Recorded here for the controller's ledger hygiene, not a revise trigger.

### Parse evidence (class 6)

- Ran `_build/install/default/bin/karda check <artifact>` → **exit 1**, `karda syntax line 1, column 1-line 1, column 1: unexpected character` — identical to VERIFICATION.md's record and the ask's mechanical state of record. The first rejected character is the leading `/` of the provenance comment — the locked fixture's own line-1 form (`family_vesting_claim.karda:1`), same rejection class as the style guide's baseline. A6 (a)+(b) hold → accepted-pending-route confirmed.

### Fidelity (class 1)

Source audited in full: `NaivePaymentSplitterValidator.spend(payeesData, datum, redeemer, tx, ownRef)` (Scala 39-128). The header's seven-leg summary is accurate with correct line cites (own-input credential 51-52; inputs fold with exactly-one fee payer, ADA-only contract inputs, lovelace sum 56-77; outputs fold with per-payee sums and script-output ban 79-92; classification with closed payee set, equal split, all-paid 94-109; remainder bound 110-126). Verified the source **requires no signature and has no time gate** (no signatory/validity use anywhere) — so the artifact's refusal to fabricate a surrogate signer/time guard is faithful, and its statement of that refusal is correct. On the locked karda surface the entire validation body is inexpressible (KRD-15(5)/(6): input/output/value/fee views and traversal are not in the locked contract; own-ref deliberately ignored by the combinator per KRD-03/LD-K3) — checked against the style guide. Constant-`0b` reject-all is the KRD-17 rung-(b) posture, and the net relation ("strictly STRONGER — accepts nothing where the source conditionally accepts compliant equal-split payouts") is stated and correct. The `payeesData` parameter is recorded as a capability gap rather than relocated — KRD-19(3)'s prescribed action where relocation would change the policy (list-typed `constrType` field unattested; trust-model change), with no identity literal fabricated (KRD-12). The forced datum deviation (source's ignored `Option[Data]` vs combinator-required Just `SplitDatum`) is disclosed in artifact and LIMITATIONS.

### Surface legality (class 2)

All four locked parts in fixture spelling: `imports:`PlutusV3`SplitDatumV1;` (53), `splitLogic:{[tx;datum] … 0b };` (56-72), `compiledValidator:PlutusV3.spendingValidator[SplitDatumV1.SplitDatum; splitLogic];` (76-79), `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` (82) — the registration is the fixture's verbatim line. Slash comments only, one `/` per line (KRD-02); no pre-lock mixing — no `plutus: v3` preamble, no `on Tag:` dispatch, no dot paths, no dossier algebra, no `require_always_accept`. The constant-`0b` policy is the KRD-15(8) "confirm with review" combination — confirmed here: KRD-17 sanctions reject-all as "a policy lambda that never admits", and no narrower spellable guard exists (no expressible leg at all).

### Idiomaticity (class 3)

The file mirrors the locked fixture's shape and even its comment lines (55 ≈ fixture:1, 74-75 ≈ fixture:9, 81 ≈ fixture:15); lowerCamelCase names `splitLogic`/`compiledValidator`; per-leg structure narrated in comments. Reads like the canonical form. PASS.

### Honesty (class 4)

Header and LIMITATIONS claims audited against the Scala source — all accurate; the datum/parameter deviations and the collapsed failure legs are disclosed with line cites; VERIFICATION.md's karda diagnostic, exit and state reproduce exactly; the note that `OptimizedPaymentSplitterValidator` is a different row's source is correct (row pins `NaivePaymentSplitterValidator.scala`). PASS.

## Cross-cell observations for the controller (non-blocking)

1. Lane-id zero-padding: 63/635 artifacts have header lane ids that differ from the T-22-normalized coverage lane ids (all `cu-00NN` vs `cu-0NN`). Cosmetic, disclosed at authoring, no provenance misstatement; noted once here for ledger hygiene.
2. Reviewer identity in headers remains `queued` campaign-wide (253/253 sampled `.clog`/`.karda` headers); reviewer identity is recorded in coverage.jsonl instead. Consistent with "filled ONLY by the controller" being realized in the ledger; no action requested.
3. Both sampled artifacts' fail-closed/reject-all postures were independently re-derived and are the correct highest rung for their gap sets; the net-relation sentences required by CLG-17/KRD-17 are present and truthful in both.

## Checks run (all executed this session, 2026-09-30)

1. `shasum -a 256` on both artifacts, both pinned sources, both locked fixtures, VestingPlinth.hs, VestingState.hs (all six match their recorded values; see SHA256SUMS).
2. `_build/install/default/bin/cardalog check examples/…/CU-164-….clog` → exit 1, `CLOG-LC2-E-PARSE: …:101:11-101:11: invalid character '['` (reproduces record).
3. `_build/install/default/bin/karda check examples/…/CU-026-….karda` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (reproduces record).
4. Full reads: both artifacts, both sources, VestingState.hs (datum/redeemer), both units' SOURCE.md/LIMITATIONS.md/VERIFICATION.md, both locked fixtures, both style guides, REVIEW-RUBRIC.md.
5. Line-citation audit of CU-164 header claims against Vesting.hs (all cites listed above verified); grep-verified datum field order and redeemer at VestingState.hs:26-30,42.
6. Arithmetic-census re-derivation: grep of all corpus `.clog` bodies + canonical FC00-FC07 for `+`/`-`/`*`/`div(`; wave membership of CU-018/CU-023/CU-039 via waves/W1-selection.md and W2-selection.md.
7. Ledger reads (context only): review-log.jsonl r1/r2 rows for both cells; coverage.jsonl rows for both cells (artifact hashes match, states accepted-pending-route).
8. Header reviewer-field survey (253 samples) and lane-id header/coverage mismatch census (635 coverage rows, 63 mismatches, all zero-padding).

## Verdict

- CU-164 × cardalog: **ACCEPT** (six classes pass; accepted-pending-route per A6 confirmed).
- CU-026 × karda: **ACCEPT** (six classes pass; accepted-pending-route per A6 confirmed).
- **Sample W1: ACCEPT** — no campaign-level revise sweep opened by this sample.
