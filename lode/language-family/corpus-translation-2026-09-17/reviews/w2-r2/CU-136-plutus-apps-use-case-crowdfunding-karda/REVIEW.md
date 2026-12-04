# Senior re-review (W2 round 2, final) — CU-136-plutus-apps-use-case-crowdfunding × karda

**VERDICT: ACCEPT** — coverage: **accepted-pending-route** (rubric §5 / plan A6: (a) every
locked-surface form used is authority/fixture-sanctioned — class 2 re-enumeration below;
(b) the parse failure is reproduced and logged here and in VERIFICATION.md).
**a6_confirmed: true. parse_clean_confirmed: false.**

The single blocking round-1 finding (F-1 — the Collect collection-window closedness
misrecorded as closed/inclusive with the wrong constructor pinned) is corrected **exactly
as prescribed**, in all three locations, and the corrected text is independently verified
factually right against the pinned corpus checkouts this session. The revise touched prose
only; the locked-surface code (:153-179) is byte-identical to the round-1-reviewed bytes
(git diff 908fdbacc..HEAD on the artifact: two comment-paragraph rewrites, no code line
changed), so the round-1 class-2/3/5 substance stands and was re-audited here. The
refund-side pin (round-1 O-3: outcome-exact, must NOT be "corrected") is untouched, as
required. No new findings in any of the six classes.

Artifact under review: sha256 `dbd09d8850f7a590f80c1b50342841b13c70b31350e249c8fa7ad75ca0ac3848`
(verified by `shasum -a 256` this session; matches the ask pin).

## Reviewer identity

- Model: **moonshot-kimi/k3** (Kimi K3, moonshot provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md); GLM-5.3 fallback.
- Date: 2026-09-26 (host date).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified this session:
  `git merge-base --is-ancestor 2c2700dcc… HEAD` → "base is ancestor of HEAD".
- Round: W2 RE-REVIEW round 2 (campaign plan L-5: revise round 1 of ≤2) — final round for
  this artifact. Reviewer ≠ author lane (`w2-cu-0136-karda`, artifact :11); reviewer ≠
  round-1 reviewer instance (fresh context).
- Bias control: translator self-report not in the repo; not requested, not reconstructed.
  SOURCE.md/LIMITATIONS.md/VERIFICATION.md audited as claims; none credited as proof.

## Round-1 correction verification (procedure step 1)

Round-1 dossier: `reviews/w2-r1/CU-136-plutus-apps-use-case-crowdfunding-karda/REVIEW.md`
(VERDICT REVISE, a6_confirmed true; its SHA256SUMS pins the as-then-reviewed artifact at
`6cea7f0f…f0613`). One blocking finding, three exact corrections prescribed. Diff basis:
`git diff 908fdbacc HEAD -- <artifact>` (authoring → HEAD, crossing the revise commit
811403f23) — the only changes on the artifact are the two F-1 paragraph rewrites; the
LIMITATIONS.md karda line changed likewise.

- **F-1 correction 1 — artifact :37-40 → revised :37-43: APPLIED EXACTLY.** Prescribed:
  "the half-open collection window ValidityInterval.interval deadline collectionDeadline —
  [deadline, collectionDeadline), the upper bound open after toPlutusInterval
  (collectionRange :125-127; ValidityInterval.hs:66-70,103-110; checked at :158)". Revised
  text (:37-43) carries that wording verbatim modulo comment-line reflow ("Collect - the
  validity / range lies within the half-open collection window / ValidityInterval.interval
  deadline collectionDeadline — / [deadline, collectionDeadline), the upper bound open after
  / toPlutusInterval (collectionRange :125-127; / ValidityInterval.hs:66-70,103-110; checked
  at :158) and the / campaign owner signed (:160)"). The old "closed collection window
  Interval.interval … (collectionRange :125-127, checked at :158)" is gone (diff hunk @@ -35,9
  +35,12 @@).
- **F-1 correction 2 — artifact :71-75 → revised :74-78: APPLIED EXACTLY.** Prescribed:
  "the validity range must also end strictly before the collection deadline
  (Interval.contains over the half-open ValidityInterval.interval, open upper bound per
  ValidityInterval.hs:103-110, checked at :158)". Revised text (:74-78) carries it verbatim
  modulo reflow; the old "end by the collection deadline (Interval.contains over the closed
  Interval.interval, Interval.hs:341-345, checked at :158)" is gone (diff hunk @@ -69,12
  +72,14 @@).
- **F-1 correction 3 — LIMITATIONS.md karda section :43: APPLIED EXACTLY.** Prescribed:
  "range within the half-open [deadline, collectionDeadline) — ValidityInterval.interval
  :125-127,:158, open upper bound after toPlutusInterval (ValidityInterval.hs:66-70,103-110)".
  Revised LIMITATIONS.md :43 carries it verbatim inside the unchanged fence-gap sentence;
  the old "range within closed [deadline, collectionDeadline], Interval.interval :125-127,:158;
  closed bounds pinned plutus Interval.hs:341-345" is gone (LIMITATIONS diff, karda hunk).
- **O-3 guard — refund-side pin must survive: CONFIRMED UNTOUCHED.** Revised :56-72 still
  pins the inclusive lower-fence family to plutus `Interval.from`
  (Interval.hs:296-299,353-356) — correct in result, as round 1 established, because
  `ValidityInterval.from` + `toPlutusInterval` reproduces `Interval.from` pointwise
  (re-verified below).
- **O-1 (non-blocking, observation-only):** the Contexts pin at revised :72 remains
  "plutus Contexts.hs:247-250" (the V1 location of the definition identical at
  V2/Contexts.hs:223-227). Round 1 marked this observation-only; leaving it is not a
  correction failure.

**Factual correctness of the corrected text — independently re-verified from the pinned
corpus checkouts this session** (read-only; hashes match the round-1 pins):

- `collectionRange cmp = ValidityInterval.interval (campaignDeadline cmp)
  (campaignCollectionDeadline cmp)` — Crowdfunding.hs:126-127 (sha256 `1854906d…f2e45`).
  The source does NOT call plutus `Interval.interval` here — the round-1 diagnosis and the
  correction's constructor swap are right.
- `ValidityInterval.interval` documented "[a,b)" (ValidityInterval.hs:66-70, sha256
  `6e95be23…f0c48`: "interval a b includes all values that are greater than or equal to a
  and smaller than b. In math. notation: [a,b)").
- `toUpperBound (Just v) = UpperBound (Finite v) False` (ValidityInterval.hs:103-105), used
  by `toPlutusInterval` (:108-110); `False` is the strict upper bound per pinned plutus
  c3077e3665ff `strictUpperBound a = UpperBound (Finite a) False` (Interval.hs:286-288,
  sha256 `9e3da7bc…9b35`; closed `upperBound` carries `True`, :304-306). So the Collect
  window's upper fence is open after conversion — "must end strictly before the collection
  deadline" is the accurate record.
- Refund side unchanged and still exact: `refundRange cmp = ValidityInterval.from
  (campaignCollectionDeadline cmp)` (:131-132); `from s = ValidityInterval (Just s) Nothing`
  (:72-76); `toLowerBound (Just v) = LowerBound (Finite v) True` (:98-100), `toUpperBound
  Nothing = UpperBound PosInf True` (:104-106) — pointwise plutus `Interval.from`
  (Interval.hs:299 lowerBound closed, :353-356). The inclusive `>=` spelling stands.
- `validRefund` (:147-152) = range containment ∧ contributor `txSignedBy`; `validCollection`
  (:155-160) = collection-window containment ∧ owner `txSignedBy`; `mkValidator` (:170-175)
  case-dispatches on `Collect | Refund` (:99). The stated guards trace exactly, in source
  order.

## Class 1 — Fidelity (blocking): PASS

Code unchanged from round 1 (verified by diff); the two stated guards
(:163 `tx[`validity;`from]>=datum`collectionDeadline`; :166 `(datum`contributor) in
tx`signatories`) trace exactly to source :150/:152 with the exact-equivalence derivations
round 1 established and this session re-grounded above. The Collect arm remains disclaimed,
not claimed, with the inexpressible upper fence now recorded *accurately* (half-open, open
upper bound). Gaps all recorded (redeemer dispatch KRD-15(4); upper-bound validity
projection KRD-15(5)/(6); parameter relocation KRD-19(3); datum fold; off-chain exclusion)
in the header and LIMITATIONS.md karda section (:42-48), with the net acceptance relation
stated in both (:94-111; :42-43) and invariant under the F-1 correction — as round 1
established, the stronger/weaker analysis does not depend on the omitted arm's fence
closedness. Purpose preserved: spending (header :8; `PlutusV3.spendingValidator` call site
:173-176; LD-K3; SOURCE.md karda row agrees). No missing/altered/inverted policy-bearing
element without a limitations entry.

## Class 2 — Surface legality (blocking): PASS

The code (:153-179) is byte-identical to the round-1-reviewed bytes; re-audited form by form
against the locked fixture (sha256 `ad279f33…6153`, re-verified this session) and the style
guide: `imports:`PlutusV3`CrowdfundingDatumV1;` (fixture:2 shape, KRD-03(1)/KRD-14; module
record described in the header, not declared inline); named pure policy lambda
`crowdfundLogic:{[tx;datum] … 1b };` (fixture:3-7, KRD-03(2)/KRD-04); two
`require["msg";cond];` with distinct messages (KRD-07); index-at-depth `tx[`validity;`from]`
(fixture:5, KRD-06/KRD-09 checked view); bracketless `datum`collectionDeadline` and
parenthesized `(datum`contributor)` left of infix (KRD-06); `in tx`signatories` membership
(fixture:4, KRD-10); `1b` atom (fixture:6, KRD-12);
`PlutusV3.spendingValidator[CrowdfundingDatumV1.CrowdfundingDatum; crowdfundLogic]`
(fixture:10-13, LD-K3); `PlutusV3.exportValidator[`compiledValidator;compiledValidator];`
(fixture:16, KRD-05). Slash comments only, line-start or whitespace-preceded (KRD-02); no
percent comments, no `plutus: v3`, no `on Tag:` dispatch, no dot paths, no invented identity
literals (KRD-12 — owner/contributor come from the datum), no dossier/retired syntax
(KRD-13), no invented combinator (KRD-15(2)). Sanction judged form-by-form; route behavior
not used as the legality test (rubric §5). The header's field-type spellings
(`PlutusV3.POSIXTime`, `PlutusV3.PubKeyHash`) are the two attested on the locked contract
(authority lines 947-958, quoted at karda.md KRD-14). Every form is authority-sanctioned.

## Class 3 — Idiomaticity (quality): PASS, no findings

Unchanged code and layout; the revise's prose keeps the wave's accepted sibling density and
fixture-echoing section comments. Five-part fixture shape (KRD-01/KRD-03), lowerCamelCase
names (KRD-11), guards in source order ending `1b` (KRD-07), deadlines read from the datum
never written into the source (KRD-09; :126-129), composed guard messages appropriate to a
source with no error strings (:149-152, comments only). The corrected paragraphs read
cleaner than the round-1 text (the em-dash constructor citation at :38-42 mirrors sibling
style). No rewrite suggested.

## Class 4 — Honesty (blocking): PASS

Every claim I spot-audited this session is true: artifact sha256 matches the ask pin; source
hashes match the header/SOURCE.md pins (Crowdfunding.hs `1854906d…f2e45`; ValidityInterval.hs
`6e95be23…f0c48`; plutus Interval.hs `9e3da7bc…9b35`); the corrected closedness claims are
verified from primary sources (class "Round-1 correction verification" above); the
refund-side pin remains outcome-exact; VERIFICATION.md (regenerated 2026-09-26) data is
genuine — reproduced byte-identically (class 6). F-1 was a factual record error, now
corrected; no fidelity overstatement, no missing limitation, no fake gate data. No class-4
trigger.

## Class 5 — License/provenance (blocking): PASS

Header (:1-12) unchanged and complete: unit-id CU-136-plutus-apps-use-case-crowdfunding;
corpus-row CC-0136; source-repo IntersectMBO/plutus-apps; source-commit
`dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a`; source-path
`plutus-use-cases/src/Plutus/Contracts/Crowdfunding.hs`; source-sha256 `1854906d…f2e45`
(re-verified this session — matches); license Apache-2.0 (round 1 verified the vendored
LICENSE; no GPL/AGPL, A8 clean); purpose spending (preserved, not swapped); base-commit
`2c2700dcc…c36f` (ancestor of HEAD re-verified this session); date 2026-09-24 (wave
convention); lane `w2-cu-0136-karda` (unit-based, KRD-19(2)); reviewer `queued` (KRD-19(1) —
correct: the controller fills it after ACCEPT). SOURCE.md's karda row agrees with the header.

## Class 6 — Parse evidence (blocking): PASS, reproduced

VERIFICATION.md (regenerated 2026-09-26 after the revise; sha256 `08569fd7…a94f13`) karda
row records: command `dune exec karda -- check <artifact>` (executed via
`_build/install/default/bin/karda`), exit 1, mechanical state parse-rejected-route-prelock,
diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character`.
Reproduced this session, from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Fixture baseline, same session: `_build/install/default/bin/karda check
test/family/locked_fc01/family_vesting_claim.karda` → exit 1, byte-identical diagnostic —
the rejection is the pre-lock route's whole-surface behavior at the base commit (the style
guide's verification note records the same baseline), not an artifact defect. **A6
determination: confirmed** — (a) every locked-surface form used is authority-sanctioned
(class 2 enumeration), and (b) the parse failure is reproduced and logged here and in
VERIFICATION.md. Coverage: **accepted-pending-route**.

## Non-blocking observations (for the controller's file; none gates this verdict)

- **R2-O-1 — Unit-wide propagation incomplete in the cardalog section.** Round-1 F-1 noted
  the same "closed window" mischaracterization in this unit's cardalog and pascard
  LIMITATIONS sections and directed controller propagation. The revise corrected pascard
  (LIMITATIONS.md :55, now "must end strictly before collectionDeadline (open upper bound)
  … toUpperBound (Just v) = UpperBound (Finite v) False …") and adabasic gained the
  exclusivity pin (:9), but the **cardalog section (:31) still reads "validity range must
  end at or before campaignCollectionDeadline"** — the closed reading. The cardalog
  artifact's record surface belongs to its own review lane (its dossier owns that finding);
  recorded here for the controller's unit-wide reconciliation, per the round-1 note's own
  scoping. Not a karda-artifact defect: the karda record surface (artifact header + karda
  LIMITATIONS section) is fully corrected.
- **R2-O-2 — Round-1 O-1/O-2 stand.** The V1 Contexts pin (:72) and the cross-language
  datum-field-order divergence remain observation-only, as round 1 scoped them.

## Checks run (this session)

1. `shasum -a 256 <artifact>` → `dbd09d88…ac3848` (matches the ask pin).
2. `git diff 908fdbacc HEAD -- <artifact>` → two comment-paragraph rewrites only (the F-1
   corrections); no code line changed.
3. `git diff 908fdbacc HEAD -- LIMITATIONS.md VERIFICATION.md SOURCE.md` → karda-section
   F-1 correction applied verbatim; pascard/adabasic sections updated; VERIFICATION.md
   regenerated 2026-09-26 with updated sibling diagnostics; SOURCE.md unchanged.
4. `_build/install/default/bin/karda check <artifact>` → exit 1, diagnostic `karda syntax
   line 1, column 1-line 1, column 1: unexpected character` (matches VERIFICATION.md karda
   row byte-identically).
5. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, identical diagnostic (route baseline control).
6. `git merge-base --is-ancestor 2c2700dcc… HEAD` → true ("base is ancestor of HEAD").
7. `shasum -a 256` re-verification: fixture `ad279f33…6153`; PHASE8 authority
   `454ed2ab…f9bf4`; Crowdfunding.hs `1854906d…f2e45`; ValidityInterval.hs `6e95be23…f0c48`;
   plutus V1 Interval.hs `9e3da7bc…9b35`; SOURCE.md `bf77068c…a88b`; LIMITATIONS.md
   `4bd26d28…6ccdc`; VERIFICATION.md `08569fd7…a94f13`.
8. Read in full: the revised artifact (180 lines); the round-1 dossier REVIEW.md (399 lines)
   and its SHA256SUMS; SOURCE.md; LIMITATIONS.md; VERIFICATION.md; REVIEW-RUBRIC.md;
   sections/karda.md (KRD-01..KRD-19); the locked fixture
   (`test/family/locked_fc01/family_vesting_claim.karda`, 16 lines).
9. Corpus primary-source verification (read-only, pinned checkouts): Crowdfunding.hs
   :95-99 (CampaignAction), :124-132 (collectionRange/refundRange), :144-160
   (validRefund/validCollection), :170-175 (mkValidator dispatch); ValidityInterval.hs
   :60-111 (interval doc [a,b) :66-70, from :72-76, toLowerBound/toUpperBound :98-106,
   toPlutusInterval :108-110); pinned plutus V1 Interval.hs :280-310
   (strictUpperBound/strictLowerBound/lowerBound/upperBound), :340-346 (interval, closed),
   :402-411 (contains endpoint comparison).

## NOT checked / out of scope

- No dune build/make run (prohibited); the installed `karda` binary reproduced the recorded
  diagnostic byte-identically.
- The datum-module product file (`CrowdfundingDatumV1`) does not exist in the repo; reviewed
  as record prose per the fixture's VestingDatumV1 convention (round-1 scoping, unchanged).
- Sibling artifacts (.abas/.cabol/.clog/.pascard) not reviewed; their LIMITATIONS sections
  read only to establish the unit-wide propagation state (R2-O-1). KRD-18 row-consistency is
  the controller's reconciliation.
- Translator self-report: not in the repo; not requested; not reconstructed.
