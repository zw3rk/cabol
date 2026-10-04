# Senior review — W7 round 1 — CU-062-payment-subscription × karda

- **Verdict: ACCEPT** (accepted-pending-route per A6: a6_confirmed = true and the
  pre-lock route rejects, failure reproduced and logged below)
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md); date
  2026-09-30; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  (verified present: `git cat-file -t` → commit); W7 review round 1 (campaign plan
  T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.karda`
- **Corpus source of record:**
  `repositories/Anastasia-Labs/payment-subscription/b3bbba982d20/validators/payment-multi-validator.ak`
  under `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/`

## Six scored classes

### 1. Fidelity (blocking) — PASS

Source of record read in full (150 lines); sha256 verified by me:
`af07f756dcfe0f4ff3714eb3175421bcc70d40c27af49e71ad42dd031aacdd15` — matches the
ask, the artifact header (`.karda:6`) and SOURCE.md:10. The source is a
dispatch-only parameterized validator `payment(service_policy_id, account_policy_id)`
(`payment-multi-validator.ak:13`) whose policy bodies live in the same pinned tree's
lib files — the artifact's framing of these as "sibling facts only, off-surface"
(`.karda:28-34`) is the campaign's helper-citation convention, so I audited the
sibling files too. **Every sibling line-citation in the header and LIMITATIONS was
verified by reading the files in full** (I read `validation.ak` 687 lines,
`payment-multi-validator/utils.ak` 104, `common/types.ak` 125, `common/utils.ak` 19,
`cip68.ak`):

| Claim in artifact / LIMITATIONS | Verified against |
|---|---|
| mint endpoint 14-46, spend 48-144, `else(_) { fail }` 146-148, `expect Some(datum)` :54 | `payment-multi-validator.ak` read — all exact |
| `validate_initial_subscription` validation.ak:96-211; subscriber token 109-110+130-139; payment output 112-118+148-149; service ref input 120-128+141-146 | read — all exact |
| `payment_tokenname = "subscription"` validation.ak:22; mint exactly `[("subscription",1)]` 199-200; terminate `[("subscription",-1)]` 214-220 | read — all exact |
| value fold `check_correct`/`check_correct_tell` 34-48; fee `num_intervals * service_fee`, one own-policy "subscription" token, ada, any-other-policy rejects, count 2 (ada fee) / 3 otherwise 158-197 | read — matches validation.ak:167-197 exactly |
| datum-vs-service: `subscription_start >= tx_time_upperbound` (validation.ak:150, 24-27); `subscription_end - subscription_start == num_intervals * interval_length`; `original_subscription_end == subscription_end`; installments fold lands on `subscription_start` (utils.ak:17-35, fn 4-42) | read — all exact (utils.ak:17-20, 21-35) |
| CIP-68 user token name = prefix_222 concatenated before ref name minus its prefix bytes (common/utils.ak:4-18) | read — `convert_ref_tn_to_user` = `concat(prefix_222, drop(x, 4))`, cip68.ak `prefix_222 = #"000de140"`, `prefix_length = 4`; the artifact's "'222' user prefix" is the source's own constant name |
| Spend arms: Extend 223-312 (Penalty rejects :310), MerchantWithdraw 315-480 (strict `claimable_at < current_time` :424-434; fee falls by at most the withdrawn sum :435-436; Penalty arm burns :451-478), Unsubscribe 483-604 (branch selector `original_subscription_end <= current_time` :551-553; burn :555-567; penalty continuation :568-599; Penalty rejects :602), SubscriberWithdraw 607-686 (either-variant token names :619-638; inactive service :673; burn :675-676) | read — all exact |
| Extend relock quantity 1 (validation.ak:66-72); fee rises by at least `additional_intervals * service_fee` (utils.ak:51, 76-77) | read — 66-72 is the `k == payment_policy` branch's `token == payment_tokenname && amount == 1`; utils.ak:51 `input_sane`, 76-77 `additional_amount >= additional_intervals * service_fee` |
| own_policy recovery from spent input's credential at validation.ak:243, 339, 522, 653 | read — all four `expect Script(own_policy)` lines exact |
| Types: `Installment` 32-35, `PaymentDatum` 37-44, `PaymentValidatorDatum` two-constructor sum 51-54 (Payment first = tag 0 by declaration order), `InitSubscripton` sic 56-61, `TerminateSubscription` :62, `SpendPayment` four-constructor 65-90 | read — all exact, including the source's own misspelling preserved in citation |
| Arms contradict redeemer-blind (burn −1 vs relock +1; fee falls vs rises); time fences arm-specific (none for Extend/SubscriberWithdraw — signatures carry no `validity_range`; strict < for MerchantWithdraw; inclusive <= only as Unsubscribe's branch selector) | read — signatures at 223-233 and 607-617 confirm no validity_range for Extend/SubscriberWithdraw; the rest as cited |

The one leg that would spell on this surface — Unsubscribe's
`datum`original_subscription_end <= tx[`validity;`from]` — is withheld with recorded
reasoning I independently confirm sound: it is a redeemer-conditional branch selector
(validation.ak:552-555), the locked policy ABI is redeemer-blind `[tx;datum]`
(fixture:3, KRD-04), and stated unconditionally it would (a) admit post-end
transactions of *any* redeemer without the other conjuncts — a fail-open surrogate
authorizing unverified state transitions, which KRD-17(b) forbids — and (b) veto
source-accepted early penalty-unsubscribes and every other arm's early spends. The
pascard sibling lane reached the identical judgment independently
(LIMITATIONS.md:29). Withholding it is the CU-094 no-surrogate law correctly
applied, not a missing leg.

Net acceptance relation (header :139-145, LIMITATIONS.md:78): body is the literal
`0b` (`.karda:235`), so spending rejects every transaction — "strictly stronger"
is accurate; minting has no entry, "no acceptance domain to compare" — accurate
(KRD-17's mandatory net-relation sentence present).

**Non-blocking observation (fidelity):** the header's init-arm census
(`.karda:50-79`) enumerates six of the seven conjuncts of
`validate_initial_subscription`'s final `and` block (validation.ak:202-210); the
`is_active?` conjunct (validation.ak:205) is not named for the INIT arm — it is
carried for the spend arms ("an active ServiceDatum" `.karda:202`, "active service"
`.karda:208-209`, "the service is inactive" `.karda:228-229`). Not blocking: the
mint endpoint renders nothing by recorded design (KRD-15(2) no-entry posture), the
leg's unexpressibility is covered by the recorded ServiceDatum-reach gap
(LIMITATIONS.md:68, "Another utxo's inline datum … unexpressible"), no rendered
policy is wrong, and no fidelity is overstated (the header claims only "Every leg
below is kept as its contract", `.karda:47-48`). Same treatment as the w4-r1
CU-142 non-blocking observation. A one-word future comment fix ("and the service
is active") would complete the census; not worth a revise round.

### 2. Surface legality (blocking) — PASS

I extracted the artifact's entire non-comment code surface (`grep -v '^\s*/'`,
dropping blanks) — exactly nine lines:

```
imports:`PlutusV3`PaymentValidatorDatumV1;
paymentLogic:{[tx;datum]
  0b
 };
compiledValidator:PlutusV3.spendingValidator[
  PaymentValidatorDatumV1.PaymentValidatorDatum;
  paymentLogic
 ];
PlutusV3.exportValidator[`compiledValidator;compiledValidator];
```

This is precisely the four locked parts of KRD-03 in fixture order
(`test/family/locked_fc01/family_vesting_claim.karda:1-16`), with the lambda
parameters `[tx;datum]` verbatim from the fixture:3. A pre-lock/foreign vocabulary
sweep over the code lines (`%`, `plutus: v3`, `on Tag`, `ctx`, `sha256'`, `where`,
dossier algebra `select`/`join`/`lookup[`/`covers`/`0v`, `SIGNER-COUNT`,
`require_always`) matched nothing (grep exit 1) — such tokens appear only inside
slash-comment prose as source citations. Comments are q slash form throughout
(KRD-02); percent comments, which the canonical FC01 example itself still uses
(`examples/family/contracts/FC01-vesting/karda/claim.karda:1`), are absent —
correct one-layer targeting (KRD-01).

Judgment calls, all sanctioned:

- **Constant `0b` body**: KRD-15(8) flags the constant-Boolean unconditional policy
  as "not attested in any locked source — confirm with review." **I confirm it for
  this artifact.** Every acceptance leg of every arm is redeemer-dispatched
  (KRD-15(4)/(6)), index-addressed traversal (KRD-15(5)), other-UTxO inline datum
  (KRD-15(3)/(5)), value/mint inspection (KRD-15(5)/(6)), credential construction
  (KRD-15(5)), or list-fold arithmetic — and the arms contradict outright
  (burn −1 vs relock +1; fee falls vs rises), so no sound unconditional policy
  exists; KRD-17(b) fail-closed degenerates to the constant Boolean. Accepted
  precedent is identical and abundant: 74 prior karda artifacts carry a constant
  `0b` body, including CU-142 (`.karda:181`) and CU-149 (`.karda:171`), both
  accepted in earlier waves.
- **Mint endpoint: no entry, nothing exported for it**: verified against the Phase 8
  authority — the frozen extension list is exactly `module`, `imports:`,
  `constrType`, `cast`, `spendingValidator`, `exportValidator`
  (PHASE8-DESIGN-ACTIONS.html, "Karda:" action item: "Freeze `module`, top-level
  `imports:`, … `spendingValidator`, and `exportValidator` contracts"); no minting
  combinator exists (KRD-15(2)), and registering a `spendingValidator` for a mint
  purpose would swap the purpose. This is the accepted CU-095/CU-084 disposition
  (CU-095 karda `.karda:106-107` states the identical reasoning; CU-084, CU-052,
  CU-053, CU-083, CU-085, CU-087, CU-089, CU-113 karda carry no `exportValidator`
  at all — verified by grep).
- **Imported, not declared, datum module**: `imports:`PlutusV3`PaymentValidatorDatumV1;`
  matches the fixture, which likewise imports `VestingDatumV1` without declaring it
  (grep: no `VestingDatumV1` module file exists anywhere in-tree either). This is
  the campaign-wide convention — every prior karda artifact's `imports:` line
  follows `<Name>V1` with no inline `module` declaration (40+ distinct modules
  counted). `PaymentValidatorDatumV1` exists nowhere in-tree (grep over examples/,
  test/, src/, lode/ — no hits outside this unit) and the artifact discloses exactly
  that, honestly (LIMITATIONS.md:83, "assumed resolvable from the installed module
  set like the fixture's VestingDatumV1 … I could not verify the installed set").
- **Subject/purpose disclosure (KRD-18)**: dual-purpose source; the karda surface can
  state only spending, so the choice is forced, not arbitrary, and the dropped
  minting purpose is disclosed in the header (`.karda:36-48`) with its full leg
  census. The header's purpose field `minting and spending (dual-purpose validator;
  both endpoints authored in the source file)` records the dual honestly. Unit-level
  posture divergence (cabol renders the minting entry; pascard/adabasic/cardalog
  spending-family postures) is a **controller reconciliation item per the ask and
  KRD-18, not a per-cell defect** — each lane's disclosure is individually complete
  (cabol's own LIMITATIONS.md:23 flags the sibling disagreement for the controller).

### 3. Idiomaticity (quality) — PASS

Structurally line-for-line the accepted prior-wave family shape (CU-142/CU-149
karda, the closest fail-closed siblings): A1 provenance header → license caveat →
source framing → per-endpoint mapping with per-leg source citations → gap census →
posture → net acceptance relation → datum-module paragraph → validator-parameters
paragraph → off-chain disclosure → A6 note → the four locked parts. `paymentLogic`
is lowerCamelCase (KRD-11, fixture's `claimLogic` pattern); `compiledValidator`
reuses the fixture binding name; the posture rung is cited in-artifact
(`.karda:137`, "Posture (KRD-17(b)): fail closed"); the net-relation sentence is
present (KRD-17's mandatory wording). The canonical FC00–FC07 karda examples are
pre-lock artifacts (`%` headers, no combinator — verified in FC01) — KRD-01 makes
the locked fixture the idiomatic bar, and this artifact meets it.

Non-blocking idiomaticity observations:

1. Lane id `w7-cu-0062-karda` (`.karda:11`) vs KRD-19(2)'s `wave-<unit-slug>-karda`
   spelling. All 27 W7 karda lanes use `w7-cu-NNNN-karda`, as W1–W6 used
   `wN-cu-NNNN-karda` — a campaign-wide wave convention, not an artifact-specific
   deviation (same note as the w4-r1 CU-142 review). No revise warranted; for the
   controller's style-guide reconciliation.
2. The 190-line mapping comment is far denser than the 16-line fixture, but the
   density is the recorded no-surrogate mapping the fail-closed posture requires
   (every leg kept as contract, per leg with citations) and matches the accepted
   CU-142/CU-149 precedent exactly.

### 4. Honesty (blocking) — PASS

Every claim I could test held; none overstated; no missing material limitation; no
fake verification data. Specifics beyond class 1:

- Every sibling line-citation in header and LIMITATIONS verified against the files
  read in full (table in class 1) — all accurate, including the preserved source
  misspelling `InitSubscripton` (types.ak:57) and the four-way own-policy recovery
  cites.
- License disclosure verified end-to-end: the pinned snapshot's
  `.corpus-provenance.json` carries `license_files: []`; no license file exists
  anywhere in the pinned tree (find over the repo — zero hits); the user ruling is
  real and where the header says it is (`waves/W7-makeup-selection.md:44` — table
  row 62, "CU-062-payment-subscription … promoted 2026-09-23"). The header records
  Apache-2.0 "exactly as the user license ruling states … the corpus stayed
  read-only" (`.karda:14-18`) — accurate; the repo's own `aiken.toml` separately
  declares `license = "Apache-2.0"` (corroboration the artifact does not even claim,
  so no overstatement).
- The datum-module paragraph does not overstate the mirror: it discloses the
  single-tag constrType as a forced deviation from the source's two-constructor
  sum, that the module "owns" the Payment/Penalty distinction, that the policy
  reads no datum field, and that only PubKeyHash/POSIXTime field spellings are
  attested (`.karda:147-166`; LIMITATIONS.md:72-73).
- Validator-parameters paragraph (`.karda:168-181`): the non-relocation reasoning
  (relocation would reshape the source datum and buy no enforceable check; no
  placeholder literal exists per KRD-12) matches KRD-19(3)'s recorded-gap
  alternative and is honestly framed as "a recorded instance and trust-model gap".
- LIMITATIONS.md:83 candidly flags what could not be verified (module resolvability,
  the purpose ordering convention) and that the lane did not run the syntax route.
  One attribution tension, immaterial and not a defect: LIMITATIONS.md:81 says the
  check route "was not run by this lane", while VERIFICATION.md:37 records the run
  "executed via `_build/install/default/bin/karda`, snapshot copy" (unit-level
  mechanical record). The recorded gate data is genuine — I reproduced exit 1 and
  the diagnostic byte-for-byte (class 6) — so there is no fabrication; only the
  executing party differs between the two records.
- SOURCE.md karda section mirrors the header's data (path, purpose, provenance
  verified) — consistent with what I verified.

### 5. License/provenance (blocking) — PASS

Header carries the complete A1 block: unit-id CU-062-payment-subscription
(`.karda:1`), corpus-row CC-0062 (:2), repo Anastasia-Labs/payment-subscription
(:3), pin b3bbba982d20610189c58cdddd39ef6e3554ee47 (:4), path
validators/payment-multi-validator.ak (:5), source sha256 (:6, verified by me),
license Apache-2.0 (:7) with the W7 ruling caveat verbatim-disclosed (:14-18),
purpose (:8), base-commit 2c2700dcc… (:9, verified present via `git cat-file -t`
→ commit), date 2026-09-30 (:10), lane w7-cu-0062-karda (:11), reviewer `queued`
(:12) — correct for a round-1 artifact (the queued-plus-reviewer-id form is only
for artifacts already through an earlier round; the parenthetical caveat matches
the accepted CU-094/095/142/149 precedent verbatim). SOURCE.md mirrors the same
data. No GPL/AGPL question arises (A8): the ruling value is permissive and its
non-corpus-verified provenance is the disclosed point.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md records the karda mechanical gate (command
`dune exec karda -- check <artifact>` via `_build/install/default/bin/karda`,
snapshot copy; exit 1; mechanical state parse-rejected-route-prelock; first
diagnostic line). I reproduced it myself, with the exact command the ask names,
from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-062-payment-subscription/CU-062-payment-subscription.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Exit 1, diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected
character` — identical to VERIFICATION.md:40 and to the style guide's verification
note. I additionally ran the same command on the locked fixture
(`test/family/locked_fc01/family_vesting_claim.karda`): exit 1, the identical
diagnostic — confirming the rejection is the pre-lock route rejecting the locked
q-surface at line 1 column 1 (the leading `/`), not any artifact-specific
construct. A5/A6 satisfied.

## A6 determination

**a6_confirmed = true.** (a) Every locked-surface form the artifact uses is
authority-sanctioned: slash comments (KRD-02), the four-part skeleton (KRD-03),
the `[tx;datum]` policy ABI (KRD-04, fixture:3), two-arg `exportValidator`
registration (KRD-05), imported datum module referenced qualified (KRD-14,
campaign-wide `<Name>V1` convention), Boolean atom result (KRD-07/KRD-12) with the
constant-`0b` degenerate combination confirmed by this review per KRD-15(8) and
the KRD-17(b) reject-all posture plus 74 accepted prior-wave precedents; no
unsanctioned construct appears in the nine-line code surface. (b) The parse
failure is reproduced and logged (above, and in VERIFICATION.md), and matches the
locked fixture's own baseline failure exactly.

## Checks run (all executed in this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact>` → `bd9438940d7108581306885ff4d1484c14fe73a815163a549240dcb4b8c13483` (matches the ask).
2. `shasum -a 256 <corpus source>` → `af07f756dcfe0f4ff3714eb3175421bcc70d40c27af49e71ad42dd031aacdd15` (matches ask, artifact header :6, SOURCE.md:10).
3. Read the corpus source `payment-multi-validator.ak` in full (150 lines).
4. Read the artifact, SOURCE.md, LIMITATIONS.md, VERIFICATION.md in full.
5. Read in full: `lib/payment-subscription/payment-multi-validator/validation.ak` (687 lines), `payment-multi-validator/utils.ak` (104), `common/types.ak` (125), `common/utils.ak` (19), `common/cip68.ak`; every sibling line-citation audited (class-1 table).
6. `cat .corpus-provenance.json` → `license_files: []`; `find` over the pinned repo for license/COPYING files → zero hits; `cat aiken.toml` → `license = "Apache-2.0"`.
7. `sed -n '1,60p' waves/W7-makeup-selection.md` → line 44 is the CU-062 row, "promoted 2026-09-23".
8. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic reproduced verbatim (identical to VERIFICATION.md:40).
9. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic (baseline parity).
10. Non-comment code-surface extraction (nine lines, quoted in class 2) and pre-lock/foreign vocabulary sweep over it → zero matches.
11. `grep -rn "PaymentValidatorDatumV1"` over examples/, test/, src/, lode/ → no hits outside this unit; `grep -rln "VestingDatumV1"` → only the locked_fc01 fixture.
12. `git cat-file -t 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` → commit.
13. Precedent reads: CU-142/CU-149/CU-094/CU-095/CU-084 karda artifacts (posture, reviewer line, module import form); lane-id census (`grep -h "^/ lane:"` over all karda artifacts → 27 `w7-`, all earlier waves `wN-cu-NNNN-karda`); 74 artifacts with constant `0b` body; 8 with no `exportValidator`; the w4-r1 CU-142 karda review dossier for calibration.
14. Read REVIEW-RUBRIC.md, sections/karda.md, the locked fixture, the FC01-vesting karda canonical example, and the Phase 8 authority's Karda action item (frozen extension list).

## What I did NOT check

- I did not build anything (`dune build`/`make` forbidden); the parse gate used the
  existing `_build/install/default/bin/karda` binary as-is.
- I did not read or rely on any campaign ledger (campaign.lock.json,
  catalogue-map.jsonl, units.jsonl, coverage.jsonl, review-log.jsonl, STATUS.md) —
  hard law. Prior-wave acceptance of CU-142/CU-149/CU-094/CU-095/CU-084 rests on
  the ask's own framing of earlier waves as accepted precedent context plus my
  direct reads of those artifacts.
- I did not review the unit's four sibling-language artifacts beyond the
  SOURCE.md/LIMITATIONS.md excerpts the controller assembled — out of scope for
  this per-artifact review; the cross-language posture spread (cabol minting vs
  karda/pascard/adabasic/cardalog spending-family) is flagged for the controller's
  per-unit reconciliation (KRD-18), per the ask's instruction that such divergence
  is a reconciliation item, not a per-cell defect.
- I could not verify the actual field spelling of the `PaymentValidatorDatumV1`
  module — no such module exists in-tree at this pin; the artifact itself
  discloses the spelling as nominal pending the integration gate (the fixture's
  own `VestingDatumV1` is in the same position), and I audited that disclosure
  (honest) rather than the unverifiable module content.
- I did not execute the artifact's semantics — no locked-surface checker exists on
  the route at this base pin; that is exactly the accepted-pending-route posture
  being conferred.
- I did not independently confirm the 2026-09-23 user license ruling itself (the
  ask states the user settled the license question on 2026-09-30 and directs
  judging the disclosure only); I verified every corpus-side fact the disclosure
  rests on (empty license record, no license file, selection-record row).
