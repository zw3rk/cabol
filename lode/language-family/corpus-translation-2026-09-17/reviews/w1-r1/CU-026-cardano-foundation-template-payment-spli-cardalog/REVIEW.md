# VERDICT: ACCEPT (record as accepted-pending-route; A6 confirmed) — CU-026-cardano-foundation-template-payment-spli × cardalog

- reviewer: qwen3.8-max (qwen-alibaba-model-studio-intl), fresh context, reasoning xhigh
- date: 2026-09-22 (identity date per the dispatch ask; session executed 2026-09-23)
- campaign base commit (surface pin): 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f (exists in this
  repo: `git cat-file -t 2c2700dc…` → `commit`, dated Fri Sep 18 20:58:26 2026 +0900)
- repo HEAD at review time: 6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b, branch
  `integration/corpus-idiomatic-translation-20260917`
- review round: W1 r1 (campaign plan T-14/T-21); rubric
  `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
- artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-026-cardano-foundation-template-payment-spli/CU-026-cardano-foundation-template-payment-spli.clog`
  sha256 `b6a9184730962b003b7aa6affa11a3596ca7e5411152137ccdec5c320ce556c9` — recomputed this
  session, matches the ask's expected value
- write-set law honored: this review wrote only `REVIEW.md` + `SHA256SUMS` inside
  `reviews/w1-r1/CU-026-cardano-foundation-template-payment-spli-cardalog/`. No ledger
  (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl,
  STATUS.md) was read or touched; no src/, test/, Makefile, examples/ file was modified; the
  artifact and its unit companions were read only; no corpus code executed; corpus root read-only;
  git read-only; no dune build / make was run.
- bias control honored: the translator's self-report was not requested or reconstructed.
  SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as claims to audit, not as proof.
  Other W1 reviewers' dossiers under `reviews/w1-r1/` were deliberately not read (independence).

## 0. Verdict summary

Zero blocking findings in all six rubric classes. The artifact is a clauseless fail-closed
(CLG-17(b) reject-all) locked-surface translation of a policy whose every acceptance leg is
verifiably inexpressible on the locked surface; the parse rejection is the pre-lock route
rejecting the locked fixture's own `module/2` bracket form, reproduced byte-identically and
logged. **A6 confirmed → record as accepted-pending-route** (rubric §5). Eight advisory
observations (O-1…O-8) are recorded below; none requires an artifact change, and O-2/O-3/O-4
are referred to the controller as campaign-level reconciliation items.

## 1. Scope actually covered this session

- Artifact `.clog` read in full (119 lines); pinned corpus source
  `…/cbc86fc5d5a2/payment-splitter/fullstack/scalus/PaymentSplitterValidator.scala` read IN FULL
  (129 lines) and sha256-verified.
- Unit companions read: SOURCE.md, LIMITATIONS.md (all five language sections), VERIFICATION.md.
- Style authorities read: `sections/cardalog.md` (CLG-01…CLG-19, v1.1), locked fixture
  `test/family/locked_fc01/family_vesting_claim.clog` (sha256 recomputed
  `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`, matches the style guide's
  claim at `sections/cardalog.md:7`), Phase 8 authority LD-D1/LD-D2/LD-D3 sections
  (`PHASE8-DESIGN-ACTIONS.html:765-835`), FC05 `dispatch.clog:20-24`, FC06 `port.clog`,
  `WORK-ORDER-TEMPLATE.md` header spec (:95-126), `HARNESS.md` baseline rows, `waves/W1-selection.md:40-80`.
- Precedent artifacts read/grepped: CU-025 `.clog` (sibling, full read), CU-019 `.clog` (full
  read), CU-017 `.clog` (grep :31,:59-63,:72), CU-022 `.clog`+LIMITATIONS (grep :25,:42).
- Corpus metadata read (read-only): `catalogue/tables/contract_catalogue.{csv,jsonl}` row
  CC-0026, `manifest/contracts.jsonl` row CC-0026, snapshot `LICENSE`, scalus directory listing,
  `OptimizedPaymentSplitterValidator.scala` (first 60 lines + structure grep + sha256).
- Mechanical gates run: `cardalog check` on the artifact and on the locked fixture (commands and
  full outputs in §4 and §9).

## 2. Class 1 — Fidelity (blocking): PASS

**Source-of-record identity.** `shasum -a 256` on the pinned local source returned
`78df1e82aebe708d62f5f7d629bf76c8576ee3d4debc34e94e5e99856b0bbe5f` — equal to the ask's
expected value, SOURCE.md:9, and artifact header line 6. Repo/commit/path in the header (lines
3-5) equal the ask's source-of-record and the W1-selection pin (`waves/W1-selection.md:76`).

**Leg-by-leg trace.** The artifact header's policy map (lines 14-51) was checked line-by-line
against the Scala source. Every cited span is exact: spend signature 36-45 (object at 37,
`inline override def spend` 39-45); payee decode 47-49; own-input credential 51-52; input fold
56-73 with fee-payer uniqueness 59-62 (`fail("Already found a fee payer")` at 62), contract-input
ADA-only 67-70 (`require(input.resolved.value.withoutLovelace.isZero, …)`), lovelace accumulation
71, foreign-input reject 72; fee-payer presence 75-77; output fold 79-92 with script-output ban
85-87 and per-payee AssocMap accumulation 84, 88-91; payee-set fold 94-107 with closed-set
membership 98, change special-case 99-100, exact-split equality 105; all-paid census 109; split
arms 110-126 with remainder bound 113-119 and rationale comment 120-126; unused datum/redeemer
signature positions 41-42. The header's "floor division of the contract inputs over the payee
count" characterization of the remainder check is mathematically correct: when every non-change
payee receives exactly `split`, `eqSumValue = sumOutput − payeeSumWithChange + split = nPayed·split`
(source 114), so `0 ≤ sumContractInputs − nPayed·split < nPayed` ⇔ `split = ⌊sumContractInputs/nPayed⌋`.

**Purpose never swapped (A9).** Source defines only `spend` (a `DataParameterizedValidator`,
source 37-45; no other purpose method in the file); catalogue row says "Script purpose:
Spending"; header line 8 `% purpose: spending`; header lines 99-103 record that every purpose
rejects via the clauseless entry.

**No silent simplification; posture is the correct ladder rung.** Every leg of the acceptance
conjunction requires at least one construct that does not exist on the locked surface, which I
verified independently rather than crediting the lane's claim:
- (a),(b) + the `sumContractInputs` term of (f) read transaction inputs: repo-wide grep over all
  `*.clog` for input-reading relation names (`tx_input|tx_inputs|input_credential|find_own_input|own_input|tx_spent|tx_out_ref`) returned **zero matches** (§9 check 5).
- lovelace-only value inspection (`withoutLovelace.isZero`, source 67-70): the canonical-directory
  relation census (§9 check 6) contains no value/token relation of any kind.
- (c)-(e) need the parameterized payee set (no validator-parameter construct — CLG-19.3 itself
  records this), universals and negation over output credentials (CLG-15: negation unattested;
  the locked ordinary-form list in CLG-08 excludes `forall/2` etc.), and per-payee aggregation
  equality (only `count/2`/`sum/3` attested, and only pre-lock — CLG-11 caveat).
- (f) needs arithmetic construction over computed aggregates: no `is/2`-style evaluation form
  appears anywhere in the locked form list or the canonical census; CLG-07 attests only ground
  comparisons.
Because every candidate clause head would accept spends the source rejects (no leg's bound is
ground or parameter-free), no nontrivial expressible subset of the acceptance condition exists —
CLG-17 rung (a) is empty and rung (b) fail-closed is forced: "an unconstrained spending shell
would accept exactly the skims the closed-set and equal-split rules exist to prevent" (artifact
lines 69-72). Reject-all with export is one of the two CLG-17 permitted whole-policy postures
("reject-all as the entry relation … and no satisfying clause"); the CU-017 precedent cited by
CLG-17 is real (`CU-017….clog:59-63` "keeps no clause … it has its tag fact but no clause
selects it"). The absence of a tag-fact ladder here is source-faithful: the source's redeemer is
raw `Data`, never read (verified: `datum`/`redeemer` occur only at source lines 41-42), so
inventing tag facts would fabricate a redeemer schema. LD-D1 (Phase 8 :771-800) confirms
"maps a solution to acceptance and no solution to rejection" and "requires semidet behavior" —
a zero-clause predicate has no solutions and is trivially semidet, so the header's
"(LD-D1: no solution rejects; semidet holds trivially)" (lines 74-75) is an accurate reading.

**Net acceptance relation** (required by CLG-17): stated in the artifact (lines 75-78) and in
LIMITATIONS.md:33 — "strictly STRONGER than the source — every spend the source conditionally
accepts is rejected here, and nothing the source rejects is accepted." True: the artifact's
acceptance set is empty and the source's is nonempty (compliant equal-split payouts pass
source 56-126).

Minor granularity note (O-6): the `getOrFail("No change output")` leg at source:113 is not named
as a separate leg in the header list, though it is inside the cited span 113-119 and its value
`payeeSumWithChange` appears in the quoted formula; the whole-condition LIMITATIONS entry covers
it. Documentation granularity only, not a fidelity break.

## 3. Class 2 — Surface legality (blocking): PASS

The file's entire non-comment content is four directives (verified: grep for non-`%` non-blank
lines returns exactly lines 109, 110, 112, 113 — §9 check 12):

| line | form | sanction |
|---|---|---|
| 109 | `:- module(cu026_cardano_foundation_template_payment_spli, [split_payment/1]).` | byte-locked fixture:1 same shape (`:- module(family_vesting_claim, [claim/1]).`); CLG-02 (module first, name = unit lowercase snake identifier — matches unit slug); CLG-14 naming |
| 110 | `:- use_module(cardano_plutus_v3).` | fixture:2; CLG-02 |
| 112 | `:- plutus(v3).` | fixture:5; CLG-02 order |
| 113 | `:- export_validator(split_payment/1).` | fixture:6; CLG-03 (only `export_validator/1` makes an entry; name is policy-descriptive) |

- Comments are percent-only (CLG-01); the `[` characters inside comments (lines 89, 92, quoting
  Scala `Option[Data]`) are prose source citations, not syntax — the route lexer skipped them and
  flagged only the directive bracket (§9 check 3/4 diagnostics).
- No datum-module import: sanctioned. The source datum is untyped `Option[Data]` (source:41,
  never consulted); importing `payment_splitter_datum_v1` would fabricate a schema the source
  does not declare (A7 no pseudo-imports; reasoning recorded at artifact lines 90-95 and
  LIMITATIONS.md:40 as a disclosed deviation from the CU-025 file shape). CLG-02's skeleton
  includes the datum module slot only where a datum schema exists (fixture:3 has a typed datum).
- No `traversal_bound/2`: correct, not an omission — `tx_signer/2` is never called because the
  source has no signature or time leg (verified by grep: no `SignedBy|signator|validity|deadline|time`
  in the Scala file — §9 check 7), and LD-D2 (Phase 8 :801-812) makes "unknown, duplicate,
  **unused**, or contradictory bounds … located errors" (artifact lines 95-97 cite this correctly).
- Zero clauses for the exported entry: sanctioned reject-all posture (CLG-17, quoted above);
  LD-D1 clause failure *is* the rejection path (CLG-03).
- No invented syntax, no cross-language leakage (no PasCard/BASIC/COBOL/q forms), no embedded
  UPLC, no second module, no `:- purpose/1`-style invented directives, no Mercury declarations.
  The header's technical vocabulary (`payeesData`, `sumContractInputs`, …) appears only inside
  `%` prose citing the source.
- The pre-lock route's rejection of line 109's `[` is **evidence, not a defect**: the byte-locked
  fixture itself fails the same route with the same diagnostic class at its own bracket
  (§9 check 4: `family_vesting_claim.clog:1:33-1:33: invalid character '['`, exit 1), matching
  the recorded HARNESS.md:74 baseline. Per rubric §2 class-2 instruction, A3 was judged by
  sanction (fixture/Phase 8/style guide), not by route acceptance.

## 4. Class 6 — Parse evidence (blocking): PASS — gate reproduced

My run (from `/Users/angerman/Projects/zw3rk/cabol`, this session):

```
$ _build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-026-cardano-foundation-template-payment-spli/CU-026-cardano-foundation-template-payment-spli.clog
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-026-cardano-foundation-template-payment-spli/CU-026-cardano-foundation-template-payment-spli.clog:109:59-109:59: invalid character '['
EXIT=1
```

Byte-identical to VERIFICATION.md:28 (command, exit 1, mechanical state
`parse-rejected-route-prelock`, first diagnostic). Column arithmetic independently confirmed: on
line 109 the `[` is character 59 (`:- module(` = cols 1-10, 46-char module name = 11-56, `,` 57,
space 58, `[` 59). VERIFICATION.md also records the mechanical-state law correctly (nonzero exit
on locked forms is recorded evidence; pending-route status is conferred only by senior review).

**A6 determination: CONFIRMED (true).** (a) Every locked-surface form the artifact uses is
authority-sanctioned (§3 table: all four directives are fixture forms; the clauseless entry is
CLG-17-sanctioned; the bracket at 109:59 is the fixture's own line-1 form); (b) the parse failure
is reproduced by my own run and logged in VERIFICATION.md. The rejection stems from the locked
`module/2` export-list bracket — a sanctioned construct — not from any unsanctioned form, so the
artifact qualifies as **accepted-pending-route** (rubric §5) and must not be weakened to the old
register to satisfy today's route.

## 5. Class 4 — Honesty (blocking): PASS

Every testable claim in the cardalog portions of the companions and the artifact header was
audited against reality; none is credited as proof, and none failed:

- "No attested relation reads inputs" (header 55-56; LIMITATIONS:34) — verified true by my own
  repo-wide grep (§9 check 5). Census-completeness nit recorded as O-1 (advisory; the omitted
  relations are signer-side and do not affect any conclusion).
- "tx_output/2 + sum/3 … pre-lock pending-route (CLG-11 caveat)" (LIMITATIONS:36) — CLG-11 caveat
  text confirmed; `sum(tx_output(Ben, Amount), Amount, Paid)` confirmed at FC05
  `dispatch.clog:22` (§9 check 11).
- "only ground comparisons attested (CLG-07)" (LIMITATIONS:38) — CLG-07 confirmed ("compare once,
  with both sides ground"; unground arithmetic is a located checker error).
- "payeesData parameter unrepresentable (CLG-19.3); datum relocation declined …; no deployment
  relation … (CU-019 factory_marker_policy treatment); no hex fabricated" (LIMITATIONS:39;
  header 80-86) — CLG-19.3 confirmed; CU-019 precedent confirmed by full read: its fully-gapped
  marker parameter has "no cardalog call site here; both parameters are recorded limitations"
  (CU-019 `.clog` header), while its *expressible* owner parameter does get the clauseless
  deployment relation `factory_owner/1`. CU-026's situation (all consumers gapped → no relation,
  no fabricated hex, disclosed) matches that treatment exactly. Neither CLG-19.3 DON'T applies
  (no invented `pkh/1` literal, no unbound free atom).
- "no datum module imported … deviation from sibling CU-025's file shape, forced by the source"
  (LIMITATIONS:40) — CU-025 `.clog` confirmed to import `payment_splitter_datum_v1` because the
  aiken source declares a typed `Datum{owner}`; CU-026's source declares none (source:41
  `Option[Data]`, body never touches it). The deviation is real, forced, and disclosed.
- "fail(...) diagnostic strings … dropped (CU-022 precedent)" (LIMITATIONS:41) — CU-022
  LIMITATIONS:42 confirmed: "Source error strings … are off-chain diagnostics with no on-chain
  counterpart … the failing check rejects in both."
- "No signer/time policy in source → NO traversal_bound declared (LD-D2)" (LIMITATIONS:42) —
  source grep confirmed (§9 check 7); LD-D2 confirmed (§3, §4 above).
- "sibling CU-025 … likewise fail-closed" (header 77-78) — CU-025 `.clog` read in full: clauseless
  `split_payment/1`, same posture sentence. True.
- "route not run by this lane (forbidden), controller verifies" (LIMITATIONS:43) — consistent
  with lane law (WORK-ORDER-TEMPLATE.md:127 "No compiler, parser, backend, test, or route
  changes"; HARNESS.md: lanes do not run builds) and with the fact that VERIFICATION.md is
  controller-assembled.
- No overstated fidelity anywhere: the artifact claims **strictly less** acceptance than the
  source, and that claim is true. No fake verification data: the recorded gate output is exactly
  what I reproduced. Lane-uncertainty paragraphs disclose the posture-precedent reliance, the
  reviewer-re-judgable no-datum-module choice, and the lane-id scheme conflict — the opposite of
  overstatement.

REJECT is not triggered; no class-4 finding.

## 6. Class 5 — License/provenance (blocking): PASS

Header carries all twelve fields in the template order (WORK-ORDER-TEMPLATE.md:100-113): unit-id,
corpus-row CC-0026, source-repo, source-commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`,
source-path, source-sha256 (recomputed ✓), license MIT, purpose spending, base-commit
`2c2700dc…` (exists ✓; equals the template's stated current pin), date, lane, reviewer.

- License: corpus snapshot LICENSE = "MIT License / Copyright (c) 2025 Cardano Foundation" (§9
  check 8); catalogue row CC-0026 and W1-selection row 21 both say MIT. No GPL/AGPL issue (A8).
- Reviewer field reads `queued (…)` — correct for a round-1 artifact per the ask (queued-plus-
  reviewer-id is only for artifacts already through an earlier round); no self-fill (CLG-19.1).
  Token-form nit at O-5.
- Row/category/provenance cross-checks: catalogue row CC-0026 ("Cardano Foundation template —
  Payment splitter (Scalus)", "Payment splitting / royalties", "Spending") matches the ask's row
  data and SOURCE.md. Date/lane nits at O-3/O-4.

## 7. Class 3 — Idiomaticity (quality): PASS

- Reads as a locked-surface file: fixture directive skeleton and order; percent-comment header
  modeled per CLG-01; snake_case module/predicate names; `name/arity` indicators; uppercase-free
  body (no variables needed); entry named after the policy (`split_payment/1`, same entry name as
  the CU-025 sibling for the same template — unit-consistent); module name = unit slug.
- The long narrative provenance/rationale header matches the accepted campaign population
  (CU-025, CU-019 read this session have the same shape) and carries the CLG-17-required posture
  and net-relation sentences in the pilot's model wording.
- No legal-but-non-idiomatic constructs found; no rewrite suggestions required.

## 8. Advisory observations (non-blocking; no artifact change demanded)

- **O-1 census completeness (artifact lines 55-59).** The header's "repo-wide census" enumeration
  omits pre-lock signer-side relations that exist in canonical sources: `tx_signed_by/1`
  (`examples/family/contracts/FC06-htlc-hashlock/cardalog/port.clog:3`), `signatories/2` +
  `member/2` (CLG-06 cites FC01 `claim.clog:8`), `count/2` (CLG-11 cites FC03 `port.clog:13`;
  `sum/3` is mentioned separately at artifact lines 63-65). My canonical-directory census (§9
  check 6) lists all of them. None reads inputs or values, so every conclusion the census
  supports in this artifact is independently verified true; future lanes should enumerate the
  signer-side pre-lock forms as well when claiming a census.
- **O-2 CAMPAIGN-LEVEL RECONCILIATION (controller): selection rationale vs pin.**
  `waves/W1-selection.md:76` rationale says "per its row note translate the optimized variant and
  record the naive O(N²) one as variant", but (i) the corpus catalogue row CC-0026 has
  `"Notes": null` (`catalogue/tables/contract_catalogue.jsonl:26`; also empty in the csv), so no
  catalogue row note backs that instruction; (ii) the selection's own source column and the unit
  pin name `payment-splitter/fullstack/scalus/PaymentSplitterValidator.scala`, which contains
  ONLY `NaivePaymentSplitterValidator` (read in full; sha `78df1e82…` matches the pin); (iii)
  `OptimizedPaymentSplitterValidator.scala` exists in the same corpus directory, unpinned
  (sha256 `17ac4f6cef54afe25c2d023bc404d52c4c1327c35842e0ec80eeb3559f4e3dc2`, also a
  `DataParameterizedValidator` with `spend`, using the `StakeValidator` pattern); (iv) my ask's
  source of record is the pinned naive file. The artifact followed the pin, disclosed the choice
  ("naive Scalus variant", header line 14; lane uncertainty: "The optimized stake-validator
  sibling … is NOT this unit's pinned source"), and all five languages of the unit rendered the
  naive variant, so the unit tells one policy story (CLG-18 consistency satisfied). A lane cannot
  follow the rationale text without breaking the A1 provenance law (header source-path/sha must
  equal the pin) and the work-order law that lanes never fetch anything. This is not an artifact
  defect; the controller should reconcile the W1-selection rationale text (or the pin) at unit
  level and record the decision. If the optimized variant were re-selected, that is a unit-wide
  re-pin, not a revise of this artifact.
- **O-3 lane id scheme.** `% lane: w1-cc-0026-cardalog` is CC-row-based; CLG-19.2 (v1.1,
  in force since commit e7d9a30f7, before W1 authoring 6697c680e) spells unit-based
  `wave-<unit-slug>-cardalog`. The lane disclosed the conflict ("Lane id written as the ask
  mandates … despite CLG-19.2's wave- scheme", LIMITATIONS:45) and the sibling CU-025 carries the
  identical form, i.e. this is a W1-wide work-order convention conflicting with the style guide —
  controller reconciliation across the wave, not an artifact-local fix. Not scored as wrong
  header data: the field correctly identifies lane, row and language.
- **O-4 date fields.** Header `% date: 2026-09-22` vs SOURCE.md:12 "Translation date:
  2026-09-23". The adabasic lane records the work order pinned 2026-09-22 "although authored
  2026-09-23"; CU-025 also carries 2026-09-22. Cosmetic cross-document inconsistency for the
  controller; the artifact followed its work order.
- **O-5 reviewer token form.** Field reads `queued (a senior review is pending; you never
  self-accept)`; the template says the lane writes "the literal `reviewer: queued`"
  (WORK-ORDER-TEMPLATE.md:122-123). The token is present, no reviewer id is self-filled, the
  CU-026 cabol lane records the string as verbatim from its ask, and siblings carry the identical
  string. Cosmetic; controller may normalize wave-wide.
- **O-6 "No change output" leg granularity** — see §2 (source:113 `getOrFail` leg folded into the
  113-119 citation rather than named). Documentation granularity only.
- **O-7 checker binary age.** `_build/default/src/cardalog/cardalog_main.exe` mtime Sep 14 08:45
  predates the base commit date (Sep 18). The command reported nothing missing or stale, and my
  outputs are byte-identical to both the HARNESS.md:74 baseline (recorded 2026-09-22 at the base
  commit) and VERIFICATION.md (2026-09-23), i.e. no behavioral staleness; per the ask I did not
  build. Recorded as an observation, not a defect.
- **O-8 A6-status phrasing.** Header lines 105-107 state "This locked-form artifact is
  accepted-pending-route (A6)" although that status is conferred only by senior review
  (VERIFICATION.md:6-7); the same sentence defers verification ("the controller verifies the
  route"), and this review now confers the status, so the end state is consistent. Cosmetic note
  for future lanes: phrase as "expected accepted-pending-route, pending senior review".

## 9. Checks run (this session; commands and material outputs)

1. `shasum -a 256 <pinned source> <artifact>` → `78df1e82aebe…` (source, = expected) and
   `b6a9184730962b003b7aa6affa11a3596ca7e5411152137ccdec5c320ce556c9` (artifact, = ask's value).
2. Read in full: pinned `PaymentSplitterValidator.scala` (129 lines); artifact `.clog` (119
   lines); CU-025 `.clog`; CU-019 `.clog`; locked fixture; `sections/cardalog.md`;
   `REVIEW-RUBRIC.md`; SOURCE.md; LIMITATIONS.md; VERIFICATION.md;
   `PHASE8-DESIGN-ACTIONS.html:765-835` (LD-D1/LD-D2/LD-D3); `WORK-ORDER-TEMPLATE.md:95-126`;
   `waves/W1-selection.md:40-80`; FC05 `dispatch.clog:20-24`; FC06 `port.clog` (cat).
3. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-026-cardano-foundation-template-payment-spli/CU-026-cardano-foundation-template-payment-spli.clog`
   → `cardalog check: CLOG-LC2-E-PARSE: …clog:109:59-109:59: invalid character '['`, `EXIT=1`
   (byte-identical to VERIFICATION.md:28).
4. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → `cardalog check: CLOG-LC2-E-PARSE: test/family/locked_fc01/family_vesting_claim.clog:1:33-1:33: invalid character '['`, `EXIT=1` (= HARNESS.md:74 baseline).
5. Repo-wide grep over all `*.clog` for input-reading relation names
   (`tx_input|tx_inputs|input_credential|find_own_input|own_input|tx_spent|tx_out_ref`) → zero
   matches.
6. Relation census greps: repo-wide (`tx_*|sha256_eq|signatories|count|sum`) and canonical-only
   (`examples/family` + `test/family`) — canonical results: tx_signatory 20, tx_validity_lower 6,
   tx_redeemer_constr 6, tx_output 4, signatories 3, member 3, tx_validity_strict_after 2,
   tx_redeemer_message 2, sum 2, sha256_eq 2, tx_validity_start 1, tx_signer 1, tx_signed_by 1,
   count 1; extra forms (`tx_lower_bound`, `tx_paid_to`, `tx_signer_count`) confined to
   `examples/cardalog/legacy/*` and `_build*` mirrors, not canonical FC dirs.
7. Grep pinned Scala source for `datum|redeemer|SignedBy|signator|validity|deadline|time` → only
   lines 41 (`datum: Option[Data],`) and 42 (`redeemer: Data,`): body consults neither; no
   signer/time leg anywhere in the file.
8. Corpus snapshot `LICENSE` → "MIT License / Copyright (c) 2025 Cardano Foundation";
   `catalogue/tables/contract_catalogue.jsonl:26` + `manifest/contracts.jsonl` row CC-0026 →
   purpose Spending, category "Payment splitting / royalties", `"Notes": null`.
9. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` → `a806be07e029…` (=
   style-guide claim `sections/cardalog.md:7`).
10. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → `commit`; `git log -1` on it →
    Fri Sep 18 20:58:26 2026 +0900; `git rev-parse HEAD` → `6697c680e…`.
11. Precedent greps/reads: CU-017 `.clog:31,59-63,72` (RecipientDeposit leg: "tag fact … no
    clause selects it"; net-relation sentence); CU-022 `.clog:25` + LIMITATIONS:42 (diagnostic
    strings precedent); FC05 `dispatch.clog:22` (`sum(tx_output(Ben, Amount), Amount, Paid), Paid
    >= Minimum`); FC03 `port.clog:13` cited via style guide (count/2).
12. Comment-purity grep on the artifact: non-comment non-blank lines = exactly {109, 110, 112,
    113}; `\[/\*|#|//` grep → no foreign comment markers; bracket occurrences = lines 89, 92
    (inside `%` prose) and 109 (fixture-form directive).
13. `OptimizedPaymentSplitterValidator.scala`: `shasum -a 256` → `17ac4f6cef54…`; structure grep
    → `object OptimizedPaymentSplitterValidator extends DataParameterizedValidator` (:71),
    `inline override def spend` (:81), `StakeValidator.spendMinimal` (:102); first 60 lines read.
14. Directory/file listings: unit dir (5 artifacts + 3 companions), corpus `payment-splitter/`
    and `payment-splitter/fullstack/scalus/` contents, `reviews/w1-r1/` (sibling dossiers listed
    but NOT read), own dossier dir created empty before writing.

## 10. What I did NOT check

- No `dune build` / `make` (forbidden by the ask); the installed `cardalog` binary was used
  as-found; I did not verify the `dune exec cardalog -- check …` wrapper spelling in
  VERIFICATION.md:25 by running dune — I ran the binary path my ask named and matched the
  recorded diagnostic byte-for-byte.
- No compile/plan/run semantics: at the base commit the product schema modules do not resolve
  (CLG-15 last row), so nothing beyond the syntax route is executable; the reject-all runtime
  behavior is argued from LD-D1/authority text, not observed on chain.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md) were not read (hard law). Consequences: CLG-19.2's "matching
  coverage.jsonl" could not be checked against the ledger, and the "row note" behind
  W1-selection's rationale (O-2) could not be located in any ledger; the filled W1 work order for
  this lane is not in the repo, so the lane's "the ask mandates" statements (lane id, date,
  reviewer token) are taken as plausible-from-siblings, corroborated by CU-025's identical
  strings, not ledger-verified.
- The other four languages' artifacts of this unit were not scored (per-artifact review scope);
  their LIMITATIONS sections were read only to check unit-level story consistency (they are
  consistent: all five render the naive variant; karda LIMITATIONS:54 records the optimized
  validator as "not this row's source").
- Other W1 reviewers' dossiers under `reviews/w1-r1/` were not read (independence); the
  translator self-report was not sought (bias control).
- Corpus code was never executed (read-only greps/hashes only).

## 11. Disposition

**ACCEPT** — zero blocking findings in all six classes; **a6_confirmed = true**; record as
**accepted-pending-route** per rubric §5 (locked-surface forms all sanctioned; route rejection
reproduced and logged). Controller actions requested: reconcile O-2 (selection rationale vs pin
for CU-026, unit-level, all five languages), and the wave-wide convention nits O-3/O-4/O-5.
No revise lane is needed for this artifact.
