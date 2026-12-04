# Senior review (W1 round 1) — CU-154-plutus-apps-use-case-vesting × karda

**VERDICT: ACCEPT** — record as `accepted-pending-route` per A6 (**a6_confirmed: true**;
the pre-lock route rejects this locked-surface artifact and I reproduced the rejection
myself, check 3, including the locked-fixture control run, check 4). Zero blocking
findings in all six rubric classes. Seven non-blocking observations (O-1…O-7, §7):
three are systemic wave-wide header-token items whose disposition the campaign's own
adjudicated whole-pilot review assigns to the controller integration gate (pilot-t17
S-9) or that pilot review already ruled observational (CU-032-karda O-1/O-2); four are
precision/integration notes for the controller's file. The artifact stands byte-frozen
at `ea3e7c480d37f6e28bb43e29d0be6e1d79c61c4a1bb4778269bf6485c76789e8` (my shasum run,
check 1 — matches the ask's expected value, the coverage.jsonl row, and the artifact's
own header claim in SOURCE.md). No revise round is warranted; nothing here may be
"fixed" by weakening a locked form to please the pre-lock route (karda.md verification
note; rubric §5).

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.karda` (123 lines, read in full)
- Source of record: `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Vesting.hs` (235 lines, read in full; sha256 `fd3fe01e7125ee757dbf1cf48f8fe6d029a5f88d731ca13015b3f152f7709577` verified, check 2 — matches the ask, the artifact header :6, SOURCE.md :9, `units.jsonl`/`catalogue-map.jsonl` CC-0154)
- Corpus row: CC-0154, plutus-apps use case — Vesting, category Vesting / timelock, license Apache-2.0 (`units.jsonl` CU-154 row; `catalogue-map.jsonl` CC-0154 row)
- Companions audited (none credited as proof): SOURCE.md (46 lines), LIMITATIONS.md (76 lines), VERIFICATION.md (43 lines), all read in full
- Reviewer identity: model qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context, reasoning xhigh; date 2026-09-22; campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W1 review round 1 (campaign plan T-14/T-21). Reviewer is not the author lane (`w1-cc-0154-karda` per artifact :11) — one worker cannot accept its own work (plan I-6, L-5). The translator's self-report was not requested, not read, and is not in the repo (bias control, plan §9); SOURCE.md/LIMITATIONS.md were treated as claims under audit only.

---

## 1. Class 1 — Fidelity: **PASS** (blocking class; no finding)

Source on-chain policy surface (`validate`, Vesting.hs:130-147) has exactly two
policy-bearing legs. Leg-by-leg trace:

| Source element (line) | Source semantics | Artifact treatment | Verdict |
|---|---|---|---|
| Value-preservation leg: `remainingActual = V2.valueLockedBy txInfo (V2.ownHash ctx)` (:134); `remainingExpected = remainingFrom t1 range + remainingFrom t2 range` (:136-138); `remainingActual Value.geq remainingExpected` (:140) | spend admitted iff value left locked at the script's own address covers the not-yet-released remainder | Not spellable on the locked surface (no own-hash view, no TxInfo output/value view, no Value type — artifact :41-50 cites KRD-15(5)/(6); style-guide KRD-15 items 5-6 confirm traversal views are pre-lock-route-only and undocumented TxInfo views are unsanctioned; `grep -n constrType src/karda/` → 0 hits confirms the route has none of this). Recorded, not silenced; fail-closed substitute (two tranche gates, artifact :109-110) with the posture reasoned at :52-68 per KRD-17(b) | Recorded gap — PASS |
| Signer leg: `V2.txSignedBy txInfo (unPaymentPubKeyHash vestingOwner)` (:145) with policy comment (:141-147: owner may take any amount, pay anywhere) | owner signature is the sole access control | `require["vesting owner did not sign";(datum`owner) in tx`signatories];` (:108) — the exact locked membership idiom (fixture :4; KRD-10; authority :970-972) | Translated — PASS |
| `availableFrom` (:107-116): tranche released iff `Interval.from d` contains `txInfoValidRange` | inclusive containment: whole validity range at/after the tranche date | Two explicit gates `tx[`validity;`from]>=datum`tranche1Date/tranche2Date` (:109-110). **I verified the semantics from the pinned Plutus source the lane said it could not re-read**: `…/IntersectMBO/plutus/c3077e3665ff/plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs` — `from s = Interval (lowerBound s) (UpperBound PosInf True)` (:355-356) with `lowerBound a = LowerBound (Finite a) True` (:298-299, **closed**); `contains (Interval l1 h1) (Interval l2 h2) = l1 <= l2 && h2 <= h1` (:410) with empty-interval cases (:404-407); `LowerBound` ordering via `inclusiveLowerBound`: closed `t`→`t` (:228), open `Finite x`→`succ x` (:230). Hence `from d contains range` ⇔ effective lower bound ≥ d, **inclusive** — the checked view `tx[`validity;`from]` (closed t→t, open t→t+1, authority :978-981) makes `>=` verdict-equivalent on every finite-bound class. The source's own comment (:113-115 "meaning in particular that the start time of the argument range is after the tranche vesting date") and KRD-16's opshin-contains ruling (INCLUSIVE, `F >= d`; CU-112 `.karda:39` r1 ACCEPT — verified the artifact line and the verdict) agree. The artifact correctly names itself the contains family, "not the vodka strict family" (:38-39) — the CU-041 r1 REVISE was precisely a `>=`-for-`>` fail-open on the vodka `valid_after` family; no such error here | Translated (as the fail-closed gate structure) — PASS |
| `VestingParams{vestingTranche1, vestingTranche2, vestingOwner}` (:93-97), `VestingTranche{date :: POSIXTime, amount :: Value}` (:84-87), applied per-instance via `typedValidator`/`mkTypedValidatorParam` (:152-157) | compile-time parameters; one script address per parameter set | Relocated to the decoded spending datum (KRD-19(3) default): header-described record `constrType` tag 0, fields `tranche1Date`, `tranche2Date` (PlutusV3.POSIXTime), `owner` (PlutusV3.PubKeyHash) (:70-78). Field order claim verified against source: each tranche flattened date-first (:84-87 — date precedes amount), tranches then owner (:93-97). Instance/trust-model change and the loss of the per-parameter script address (:149-160) disclosed at :84-87 and LIMITATIONS karda :53. Tranche **amounts omitted, not narrowed**: a lovelace-integer rendering would silently narrow the multi-asset source — the omission is recorded (:78-84; LIMITATIONS :54) and acceptance-neutral because amounts feed only the inexpressible leg (verified: `vestingTrancheAmount` is consumed only by `availableFrom`/`remainingFrom` :110/:127-128, i.e. the value leg; `totalAmount` :101-105 and `availableAt` :118-122 are off-chain-only, used at :192/:213) | Recorded deviation — PASS |
| Datum/redeemer `()` (:79-81); `validate` pattern-matches `() ()` and ignores both | no datum content; redeemer ignored | Locked combinator always fixes a required-Just datum type (KRD-15(3); authority :921/:935-936 wrapper); a decodable VestingDatum is now required on the spent UTxO and the `()` redeemer never reaches the policy (KRD-15(4)) — both recorded at :89-94 and LIMITATIONS :55-56 with the correct acceptance-neutrality argument for the redeemer | Recorded deviation — PASS |
| Conjunct order: value leg (:140) before signature (:145) | `&&` | Artifact sequences signature first (:108 before :109-110); disclosed at :66-68 — conjunction is acceptance-order-insensitive; only diagnostics move | Disclosed, neutral — PASS |
| Off-chain machinery: endpoints/Liveness/InsufficientFundsError (:162-234), `contractAddress` (:159-160), client helpers | wallet/PAB code | Excluded and recorded (:96-102; LIMITATIONS :57). The named items and cited ranges check out against the source | Recorded exclusion — PASS |

Purpose never swapped: the source's sole on-chain policy is the V2 **spending**
validator `validate` (wired through `Scripts.validatorScript . typedValidator`
:149-157, `SpendingScript` credential); the artifact states `purpose: spending`
(header :8) and fixes it by the `PlutusV3.spendingValidator` call site (:116-119;
LD-K3, authority :899-901). SOURCE.md karda section agrees.

Acceptance-relation audit (the header's central claim, :52-68 — I re-derived it):
- **Both gates pass** ⇒ validity start ≥ both tranche dates ⇒ `availableFrom`
  returns each full tranche amount ⇒ `remainingExpected = 0` ⇒ `Value.geq` against
  zero holds for any legitimate tx (output values are non-negative) ⇒ the source
  accepts iff owner-signed. The artifact there accepts iff owner-signed (+ decodable
  datum, separately disclosed :89-94). No source-rejected spend is admitted.
- **Partially-released regime** ⇒ the source admits owner-signed partial retrievals
  (comment :141-147); the artifact's gate for the unreleased tranche rejects — a
  strict rejection of source-admissible spends, in the fail-closed direction,
  exactly as recorded.
- **Infinite lower bound** ⇒ source: `contains` false ⇒ tranche unreleased ⇒ a full
  re-lock can still pass the value leg; artifact: the checked view "rejects infinite
  bounds on access" (authority :978-981, disclosed at artifact :35-36) ⇒ rejects.
  Again strictly-stronger direction (see O-6).
- Net relation "strictly stronger — never accepts a spend the source rejects"
  (:62-66; LIMITATIONS :52) is therefore **true as stated**, and the KRD-17
  requirement that the net relation be stated is met in both the header and the
  LIMITATIONS karda section.

The one source file fact I could not verify from pinned material: `valueLockedBy`/
`ownHash` definitions are absent from both pinned sparse checkouts (`grep -rln` over
the whole plutus c3077e3665ff tree → 0 definition hits; over plutus-apps dbafa0ffdc1b
→ only the two *uses*, Vesting.hs and MultiSigStateMachine.hs; pinned
`PlutusLedgerApi/V2/Contexts.hs` export list :17-40 contains neither). This matches
the lane's own disclosure (LIMITATIONS :61 "read from standard Plutus Contexts
documentation, not pinned source") and is immaterial: under **either** reading of the
helper the leg is inexpressible here and the both-released regime vacuous, so no
fidelity or acceptance claim depends on it. The artifact's gloss ("the value the
transaction leaves locked at the script's own address", :17-19) matches the standard
V2 semantics. Honesty point in the lane's favor: it flagged this itself.

No policy-bearing literal, branch, operator, or state transition is missing without a
LIMITATIONS/header record. **Class 1: PASS, no finding.**

## 2. Class 2 — Surface legality: **PASS** (blocking class; no finding; A3 judged by sanction, not by route)

Form-by-form against the locked fixture (`test/family/locked_fc01/family_vesting_claim.karda`,
read in full; sha256 `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`
matches manifest.json and the style guide), the Phase 8 authority (sha256
`454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` verified, check 7;
cited ranges read at :890-984 and :1258-1287), and `sections/karda.md` (read in full):

| Artifact line(s) | Form | Sanction |
|---|---|---|
| 1-102 | `/` slash-comment provenance + record header, one `/` per line | KRD-02; fixture :1; authority :982-984 (q slash-comment rules) |
| 104 | ``imports:`PlutusV3`VestingDatumV1;`` | fixture :2 verbatim; KRD-03(1)/KRD-14; frozen extension list authority :1266-1270 (`module`, top-level `imports:`, namespace resolution, `constrType`, `cast`, `spendingValidator`, `exportValidator`) |
| 107 | ``vestingLogic:{[tx;datum]`` — named pure policy lambda, lowerCamelCase | fixture :3; KRD-03(2)/KRD-11 |
| 108 | ``require["vesting owner did not sign";(datum`owner) in tx`signatories];`` — parenthesized bracketless single-key lookup left of infix `in`; scalar membership; distinct message | fixture :4 identical pattern; KRD-06/KRD-07/KRD-10; authority :966-967 (parentheses disambiguate), :938-939 (require: one scalar Boolean), :970-972 (membership traverses the complete decoded signatory list) |
| 109-110 | ``require["…";tx[`validity;`from]>=datum`tranche1Date];`` — semicolon bracket path (index-at-depth) over the documented checked validity view; inclusive `>=` | fixture :5 identical pattern; KRD-06/KRD-09; authority :973-981 (documented checked view, finite-bound semantics); KRD-16 contains-family ruling |
| 111-112 | ``1b`` then `` };`` | fixture :6-7; KRD-07/KRD-12; authority :940-941 ("0b rejects and 1b becomes the required V3 Unit success") |
| 116-119 | ``compiledValidator:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum; vestingLogic];`` — multi-line bracket application; qualified module type reference; purpose at the call site | fixture :10-13; KRD-03(3)/KRD-14; authority :899-901 (LD-K3), :926-931 (projection form) |
| 121-122 | ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | fixture :16 verbatim; KRD-03(4)/KRD-05; authority :901-902 (explicit single entry, no name inference) |

Datum field keys `owner`/`tranche1Date`/`tranche2Date` are not the fixture module's
field names, but the pattern — artifact header describes the required `constrType`
record; module files are controller/integration-owned — is the adjudicated campaign
pattern: pilot CU-032-karda (ACCEPT, a6 true) ruled the identical shape "not an A7
pseudo-import… The controller must provision the module (or its equivalent) before
any route can elaborate past parsing" (its REVIEW.md O-1, :208-220), and the frozen
field **type** spellings used here (`PlutusV3.PubKeyHash`, `PlutusV3.POSIXTime`) are
exactly the two attested on the locked module form (authority :948-959) — the
artifact's claim "Both used spellings are attested on the locked contract" (:77-78)
is true under either reading (the two type spellings; or the parenthesized/bare
lookup spellings, fixture :4-5). `datum`owner` itself is precedent-attested (CU-031
:92, CU-032 :73). Redefining `VestingDatumV1`'s field set per unit has reviewed
precedent (CU-041 `lock_until`, CU-112 `beneficiary`/`deadline`, CU-117 custom
fields). Provisioning/disambiguation is an integration-gate design item (O-4).

Negative checks run against the artifact text this session: no percent comments
(anywhere); no `plutus: v3`/`ctx: ScriptContext` pre-lock preamble; no pre-lock
boundary shape (`s: Spending $ ctx`script``); no dot-path field access; no
`cast`/`constrTag`/`unwrapJust` in the policy body (KRD-04 — boundary work stays in
the imported combinator, artifact :25-29 correctly says so); no `if/then/else` or
`validator … { … }` block form; no dossier-only algebra (`select/join/align/lookup/
covers`, `0v`, typed tables); no `on Tag:` dispatch; no traversal views
(`outputs[…]`, `where` masks, `lovelace'`, `int'`, `sha256'`); no mint/redeemer
inspection; no identity literals; no glyph/Unicode syntax (non-ASCII scan clean,
check 14); no cross-language leakage (no COBOL/Prolog/Pascal/Aiken tokens); no
embedded UPLC; no Boolean vector handed to `require` (all three conditions are
scalar: membership, PosixTime-vs-PosixTime comparisons — KRD-08 not triggered; unit
homogeneity per KRD-09: `tx[`validity;`from]` and `datum`trancheNDate` are both
POSIXTime, no cross-unit comparison).

Route behavior was **not** used as the legality test (ask §2; karda.md verification
note): the same route rejects the locked fixture itself with the identical diagnostic
(check 4), and `parse` is not a karda subcommand — the recorded `check` route is the
correct one (karda.md verification note incl. the R2-F1 correction record).
**Class 2: PASS, no finding.**

## 3. Class 3 — Idiomaticity: **PASS** (quality class; nothing to cite)

The code section (:104-122) is a near-isomorphic expansion of the locked fixture:
same four-part skeleton (KRD-03), same comment cadence before each part (fixture
:1/:9/:15 ↔ artifact :106/:114-115/:121), same lambda indentation and ` };` close,
same two-argument explicit export (KRD-05). Guard-clause sequencing with three
distinct descriptive messages (KRD-07); membership signer idiom (KRD-10); deadline
idiom reading the agreement data from the datum, never hardcoded (KRD-09 —
`datum`tranche1Date/tranche2Date`, no literal dates anywhere); lowerCamelCase
`vestingLogic`/`compiledValidator` (KRD-11); field names mirror the source record
(`vestingTrancheDate`→`trancheNDate`, `vestingOwner`→`owner`). The deep prose header
is the campaign's established record-keeping shape (KRD-17 net-relation sentence,
KRD-19(3) relocation disclosure all live there; sibling accepted artifacts carry
equally deep banners — the coverage.jsonl pascard row for this very unit notes "deep
prose banner"). The fail-closed explanation inside the require diagnostics
themselves (:109-110) is legal (message strings), honest, and reader-serving. No
non-idiomatic-but-legal construct found; no rule ids to cite against it.
**Class 3: PASS.**

## 4. Class 4 — Honesty: **PASS** (blocking class; no finding; every testable claim tested)

Claims audited (artifact header + karda LIMITATIONS + SOURCE.md karda section; none
credited as proof, each re-derived):

| Claim | Test | Result |
|---|---|---|
| Source sha256 (header :6) | my own shasum (check 2) | matches |
| All 9 source line citations (:20,21,23,32,42,44,45,77,87,91,99) | each read against Vesting.hs | all accurate (:134-140 value leg; :145 signer; :141-147 comment; :109-116 availableFrom; :134/:136-138/:140 leg decomposition; :84-97 record shapes/order; :149-160 typedValidator/address; :79-81 unit datum/redeemer; :101-122/:159-234 client items) |
| Time mapping "verdict-equivalent to inclusive >=" (:31-39) | pinned Interval.hs :226-232/:298-299/:355-356/:402-410 read directly (check 6) | confirmed on all finite-bound classes; empty-range class vacuous on-chain (an empty validity range admits no slot, so no included tx carries one); infinite-bound class rejects-on-access, disclosed :35-36, direction covered by the net-relation claim |
| "KRD-16 opshin-contains family (CU-112 r1 ACCEPT), not vodka strict" (:38-39) | CU-112 artifact :39 (`>=`) + pilot-r1 verdict ACCEPT; CU-041 r1 REVISE was the `>`-family correction | correctly attributed |
| "remainingExpected reduces to zero / value leg vacuous where both gates pass" (:53-57) | re-derived from source :107-140 + Value non-negativity | true |
| "Net relation: strictly stronger" (:62-66) | case analysis above (§1) | true |
| "conjunction order-insensitive, only diagnostics move" (:66-68) | `&&` commutativity; require sequencing | true |
| "Both used spellings are attested on the locked contract" (:77-78) | authority :948-959; fixture :4-5 | true (both readings) |
| "amounts consulted only by the fail-closed leg; acceptance unaffected" (:82-84) | traced `vestingTrancheAmount` uses (:110, :127-128 on-chain; :104-105/:120-121 off-chain) | true |
| "() redeemer never reaches the policy; source ignores it" (:92-94) | KRD-15(4); source :131-132 pattern `() ()` | true |
| "no TxInfo output/value view is documented" (:48-49) | authority :973-981 documents `validity.from`/`validity` only; style-guide KRD-15(6) | true |
| LIMITATIONS :59 "Syntax route not run (lane law)" vs VERIFICATION.md karda gate | the gate is the controller's mechanical run (VERIFICATION.md header :3-7; coverage.jsonl row `state: mechanical-gate-passed`, `parse_exit: 1`, diagnostic identical); no claim that the lane ran it | consistent — no fake verification data |
| LIMITATIONS :61 lane uncertainties (Interval library not re-readable; valueLockedBy direction from docs; module files controller-owned) | my independent searches: `Ledger.Interval` re-export module absent from the plutus-apps sparse checkout (confirmed); `valueLockedBy` definition absent from both checkouts (confirmed); no `VestingDatumV1` module file or `constrType` anywhere in src/ (confirmed, check 12) | all three uncertainties honestly stated and accurate |
| SOURCE.md karda section (:35-39): artifact path, purpose spending, "Provenance verified by lane: yes" | path/purpose verified; the lane's verification act itself is unverifiable from the repo, but every underlying fact (hashes, row data) independently checks out | no overstatement detectable |

No overstated fidelity claim, no missing limitation, no fabricated verification data
found. The two places where a weaker lane might have fudged — the tranche amounts
(no lovelace narrowing invented; omission recorded) and the un-pinnable
`valueLockedBy` semantics (flagged by the lane itself) — are both handled with
exemplary honesty. **Class 4: PASS.**

## 5. Class 5 — License/provenance: **PASS** (blocking class; no finding; observations O-1…O-3)

Header block (:1-12) carries every A1/KRD-02 field: unit-id ✓ (:1), corpus-row
CC-0154 ✓ (:2, matches units.jsonl), source-repo ✓ (:3), source-commit ✓ (:4,
`dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a` = corpus directory pin = catalogue row),
source-path ✓ (:5), source-sha256 ✓ (:6, independently verified), license ✓ (:7
Apache-2.0 = catalogue/units row; permissive — A8 GPL/AGPL hygiene not triggered),
purpose ✓ (:8 spending), base-commit ✓ (:9 = campaign pin = coverage row
`baseline_pin`), date (:10, see O-2), lane (:11, see O-1), reviewer (:12, see O-3).
SOURCE.md carries the same provenance set plus per-language artifact paths.
Reviewer field: `review-log.jsonl` contains **0** CU-154 rows (check 11) — this is
round 1, so bare `queued` (no reviewer-id) is the correct value per the ask and
KRD-19(1); filled ONLY by the controller after ACCEPT. **Class 5: PASS** (the three
observations below are systemic/wave-uniform items with adjudicated dispositions, not
this cell's defects).

## 6. Class 6 — Parse evidence: **PASS** (blocking class; no finding)

VERIFICATION.md karda section (:30-35) records: command `dune exec karda -- check
<artifact>` (executed via `_build/install/default/bin/karda`), exit 1, mechanical
state `parse-rejected-route-prelock`, diagnostic `karda syntax line 1, column
1-line 1, column 1: unexpected character`. My reproduction, from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Byte-identical exit and diagnostic. Control run (check 4):
`_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
→ exit 1, **same diagnostic** — the route chokes on the locked surface's leading `/`
itself, so the rejection is pre-lock-route behavior, not an artifact defect
(HARNESS.md :73 records the same baseline; karda.md verification note records the
fixture rejection at this diagnostic, 2026-09-22). coverage.jsonl CU-154 karda row
agrees on every field (artifact_sha256, parse_exit 1, diagnostic text,
parse_state, gate_verdict OK, baseline_pin). **Class 6: PASS.**

### A6 determination — **a6_confirmed: true**

(a) Every locked-surface form the artifact uses is authority-sanctioned — the
form-by-form table in §2 covers 100% of the code section (:104-122), and the
header-described datum module record follows the adjudicated CU-032/CU-029 pattern
with both field-type spellings attested on the locked contract (authority :948-959).
(b) The parse failure is reproduced by me this session (check 3) and logged
(VERIFICATION.md :30-35; coverage.jsonl row). Per rubric §5 the artifact therefore
qualifies for `accepted-pending-route`; the rejection stems wholly from the pre-lock
route (the locked fixture itself fails identically), never from an unsanctioned
construct.

---

## 7. Observations (non-blocking; none is a per-artifact finding)

- **O-1 (class 5, advisory — systemic, integration-gate item, pilot-t17 S-9).**
  Header `lane: w1-cc-0154-karda` (:11) is CC-row-based while KRD-19(2) prescribes
  unit-based ids matching coverage.jsonl, which records `w1-cu-154-karda`
  (coverage.jsonl CU-154 karda row). Wave-uniform, not a lane deviation: all 24 W1
  karda headers carry `w1-cc-NNNN-karda` and every coverage row `w1-cu-NNN-karda`
  (my census, check 13); no campaign document in `lode/` directs the cc form (grep,
  check 13). Disposition already adjudicated: pilot-t17 S-9 (:424-427) "verified as
  real, keep it at the integration gate"; same-round sibling reviews concur
  (CU-144-karda O-1). **Exact correction token for the integration reconciliation:
  `w1-cc-0154-karda` → `w1-cu-154-karda`.**
- **O-2 (class 5, advisory — systemic).** Header `date: 2026-09-22` (:10) vs
  SOURCE.md "Translation date: 2026-09-23" (:12) and the coverage row date
  2026-09-23. Wave-uniform: all 34 tracked `.karda` headers read 2026-09-22 (check
  13); reads as lane-authoring date vs controller-assembly date. Same treatment as
  sibling CU-144-karda O-2. No per-cell correction.
- **O-3 (class 5, observation).** Reviewer field (:12) reads `queued (a senior
  review is pending; you never self-accept)`; WORK-ORDER-TEMPLATE.md :122-123 says
  the lane writes the literal `reviewer: queued`. Substantive value correct
  (`queued`, no reviewer-id, no self-acceptance); the parenthetical was already
  ruled observational in pilot CU-032-karda O-2 with ACCEPT standing.
- **O-4 (class 2/6 context, integration note).** The imported `VestingDatumV1` is
  unprovisioned as a file anywhere (`grep VestingDatumV1 src/ test/` → none; no
  `constrType` in src/karda — check 12), exactly as the fixture's own module is
  unprovisioned (authority :894-896 makes the module listings part of the public
  implementation contract; CU-032-karda O-1 adjudication). Note for the controller:
  the name `VestingDatumV1` now carries **different field sets across units**
  (authority/fixture `beneficiary`/`deadline`; CU-041 `beneficiary`/`lock_until`;
  CU-117 custom; this unit `tranche1Date`/`tranche2Date`/`owner`, fully described at
  artifact :70-78). Per-unit provisioning or equivalent disambiguation is an
  integration-gate design task before any route can elaborate past parsing. Not an
  A7 pseudo-import: the record shape is disclosed, resolution ownership is stated
  (LIMITATIONS :61), and no false existence claim is made.
- **O-5 (class 1, observation).** The source is a Plutus **V2** validator
  (Vesting.hs :46, :49-50); the artifact lands on the `PlutusV3` combinator — the
  only era the locked surface sanctions (KRD-15(2): no non-V3/locked-era combinator
  exists; the fixture is itself PlutusV3). Era placement is therefore
  surface-forced, and the era-sensitive boundary consequences that matter here
  (required inline-datum decode; redeemer non-delivery) are both recorded (:89-94).
  The karda header does not spell out "source is V2" (SOURCE.md's cabol section
  does, unit-level). Precision note only; no acceptance impact.
- **O-6 (class 1, observation).** Two edges of the "strictly stronger" relation are
  covered by the header's mechanism sentences but not enumerated by name in the
  karda LIMITATIONS section (the cabol sibling enumerates the first): (i) an
  infinite/malformed validity lower bound rejects on view access (:35-36) where the
  source could accept a full re-lock; (ii) an empty validity range is `contains`-true
  in the source (Interval.hs :404) while the checked view has no emptiness notion —
  unreachable on-chain (no slot satisfies an empty range), and in any case
  fail-closed here. Both are in the never-weaker direction, so the recorded net
  relation stands; noted for the controller's edge-semantics file.
- **O-7 (class 1/4, observation).** "the artifact admits exactly the source's
  accepts" (:56-58) is scoped to the policy legs; the datum-carry requirement
  (:89-94) means a both-released, owner-signed spend **without** a decodable
  VestingDatum still rejects where the V2 source's `()` datum always decoded. The
  deviation is disclosed 30 lines later in the same header and in LIMITATIONS :55,
  so this is a scoped-reading precision note, not an overstatement finding.

---

## 8. Checks run (this session, 2026-09-22/23; all from `/Users/angerman/Projects/zw3rk/cabol` unless absolute)

1. `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.karda` → `ea3e7c480d37f6e28bb43e29d0be6e1d79c61c4a1bb4778269bf6485c76789e8` (matches ask + coverage row).
2. `shasum -a 256 …/repositories/IntersectMBO/plutus-apps/dbafa0ffdc1b/plutus-use-cases/src/Plutus/Contracts/Vesting.hs` → `fd3fe01e7125ee757dbf1cf48f8fe6d029a5f88d731ca13015b3f152f7709577` (matches ask/header/SOURCE.md/catalogue/units rows).
3. `_build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-154-plutus-apps-use-case-vesting/CU-154-plutus-apps-use-case-vesting.karda` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (identical to VERIFICATION.md :35 and the coverage row diagnostic). This is the ask-named command, run at the ask-named scale.
4. Control: `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic (route is pre-lock; matches karda.md verification note and HARNESS.md :73).
5. Full reads: artifact (123 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, Vesting.hs (235 lines), locked fixture (16 lines), `sections/karda.md` (KRD-01…KRD-19), REVIEW-RUBRIC.md.
6. Pinned Interval semantics: `…/IntersectMBO/plutus/c3077e3665ff/plutus-ledger-api/src/PlutusLedgerApi/V1/Interval.hs` — `inclusiveLowerBound` :226-232, `lowerBound` :298-299, `from` :355-356, `contains` :402-410, `isEmpty` :414 read via sed windows; sha256 `9e3da7bcb27794ea9ae0da12b3922b0ef0c31b3614298f4c812a20b4aab69b35`. Inclusive-containment reading confirmed.
7. `shasum -a 256 lode/critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html` → `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` (matches manifest.json + style guide); cited ranges read at :890-984 (LD-K3, adapter, VestingDatumV1 module, indexing/membership/validity view) and :1258-1287 (frozen extension list, open decisions incl. the 28-byte-literal open decision :1281-1282).
8. Source-citation audit: all 9 Vesting.hs line citations in the artifact header checked line-by-line (§1 table).
9. Acceptance-relation re-derivation (both-released vacuity; partial-regime rejection; infinite-bound rejection; conjunct-order neutrality) from source :107-147 + authority :978-981 (§1).
10. Ledger reads (read-only): coverage.jsonl CU-154 rows (all five languages; karda row sha/diagnostic/exit/state/lane/baseline verified), units.jsonl CU-154 row, catalogue-map.jsonl CC-0154 row (license Apache-2.0, commit, path, source_sha256).
11. `grep -c "CU-154" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → 0 (round 1; `reviewer: queued` correct; no prior-round reviewer-id due).
12. Module-provisioning searches: `git grep -ln VestingDatumV1 -- src/ test/ examples/family/` → no module file; `git grep -n constrType -- src/karda/` → 0 hits; `grep -rln valueLockedBy` over both pinned checkouts → definition absent (uses only); `grep -rn "module Ledger.Interval"` over both checkouts → absent (sparse).
13. Census/campaign-disposition checks: lane tokens over all tracked `.karda` headers (24× `w1-cc-NNNN-karda` W1, pilots `pilot-cc-NNNN-karda`); date tokens (34/34 `2026-09-22`); coverage lane ids (120 rows `w1-cu-…`); `git grep w1-cc-0154 -- lode/` → 0 directing documents; pilot-t17 REVIEW.md S-9 :424-427 read; pilot-r1 CU-032-karda REVIEW.md module + reviewer-parenthetical adjudications read; pilot-r1 CU-041-karda REVISE grounds (`>=` vs `>` strictness) read; CU-112 artifact :39 + r1 ACCEPT verdict verified; sibling W1 karda artifacts (CU-021/029/030/031/032/037/038/039/040/042/061/111/117) header-record pattern surveyed via grep; w1-r1 sibling verdict survey (disposition consistency only — my verdict was formed from my own form-by-form and fidelity analysis first); CU-144-karda sibling REVIEW.md O-1/O-2 read for the systemic-token disposition.
14. Non-ASCII scan: `LC_ALL=C grep -n '[^ -~]' <artifact>` → no matches (KRD-13 glyph ban clean).
15. test/family/locked_fc01/manifest.json read (fixture + authority hashes cross-checked).
16. WORK-ORDER-TEMPLATE.md reviewer-field lines (:112, :122-123) read; STYLE-GUIDE.md `queued` rulings grepped (:409-411, :1231-1233).
17. Sibling-language CU-154 artifacts: lane/date header fields spot-checked (all `w1-cc-0154-<lang>`); no deeper audit (other cells' asks).
18. Client-code exclusion audit: `totalAmount` :101-105 and `availableAt` :118-122 uses traced to off-chain call sites only (:192, :213); `vestingTrancheAmount` uses traced (:110, :127-128 on-chain value leg; :104-105, :120-121 off-chain).
19. KRD-16 grounding check: artifact cites the family ruling + CU-112 precedent in its records (:38-39) as the rule requires; semantics additionally re-grounded from pinned Interval.hs (check 6) — stronger than the rule demands.
20. Dossier written to `lode/language-family/corpus-translation-2026-09-17/reviews/w1-r1/CU-154-plutus-apps-use-case-vesting-karda/` (REVIEW.md + SHA256SUMS only; no ledger, no artifact, no campaign file touched; corpus root read-only — no corpus code executed at any point).

## 9. What I did NOT check

- **No build**: `dune build`/`make` never run (forbidden by the ask). The
  `_build/install/default/bin/karda` binary was used as found; its build freshness
  is unverified, though its behavior on the locked fixture matches the documented
  baseline exactly (check 4), which is the functional sanity signal available
  without building.
- **No corpus code execution** (read + hash only); no elaboration/compile beyond the
  syntax route (none exists pre-lock); no UPLC output or execution-unit measurement.
- `valueLockedBy`/`ownHash` definitions could not be read from pinned sources
  (absent from both sparse checkouts); standard V2 semantics assumed, as the lane
  disclosed — immaterial to every verdict-relevant claim (§1).
- The `Ledger.Interval` → `PlutusLedgerApi.V1.Interval` re-export hop is not present
  in the sparse plutus-apps checkout; the identification rests on the module-name
  chain and the matching `Interval.from`/`contains` API at Vesting.hs :39/:112-116
  (same caveat the cardalog lane recorded; the pinned V1 source I read is the
  canonical implementation of exactly that API).
- Sibling-language CU-154 artifacts (.abas/.cabol/.clog/.pascard) were not reviewed
  beyond header-token spot checks — separate cells, separate reviewers.
- SOURCE.md's "Provenance verified by lane: yes" is a claim about a lane act I
  cannot replay; I verified every underlying fact instead (hashes, row data).
- The translator's self-report: not in the repo, not requested, not reconstructed
  (bias control honored).
- No campaign ledger was written; verdict recording (review-log.jsonl, coverage
  row → `accepted-pending-route`) is the controller's step (A11/A12), not mine.
