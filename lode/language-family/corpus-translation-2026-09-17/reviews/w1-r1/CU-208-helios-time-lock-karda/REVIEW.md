# Senior review (W1 round 1) — CU-208-helios-time-lock × karda

**VERDICT: ACCEPT** — **a6_confirmed: true**. Zero blocking findings in all six
rubric classes. Record as `accepted-pending-route` (rubric §5, HARNESS.md
§Surface-baseline caveat): every locked-surface form the artifact uses is
sanctioned by the locked fixture / Phase 8 authority / style guide, and the
pre-lock route's rejection is reproduced below and logged in VERIFICATION.md.
Six non-blocking observations are recorded in §7; none requires an artifact
change.

## Reviewer identity

- Model: qwen3.8-max (`qwen-alibaba-model-studio-intl`), fresh context,
  reasoning xhigh. Dispatched as an independent senior reviewer; not the
  authoring lane (author lane `w1-cc-0208-karda`, reviewer field `queued` —
  artifact line 12).
- Identity date pinned by the dispatching ask: 2026-09-22. The review session
  itself ran on 2026-09-23 (host clock; the W1 authoring commit 6697c680e is
  dated Wed Sep 23 13:03:14 2026 +0900).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f. Branch:
  integration/corpus-idiomatic-translation-20260917 (not switched).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md`
  (sha256 cf881b7a…6cc45, verified this session). Bias control honored: the
  translator's self-report was never requested or reconstructed; SOURCE.md,
  LIMITATIONS.md, VERIFICATION.md were treated as controller-assembled claims
  and audited, never credited as proof.

## 0. Materials and hash verification (all run this session)

```
$ shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.karda
767ae4325e2157e16bd4a878dc2ea3cba30456016337ce7e116380860d907f06  …CU-208-helios-time-lock.karda
$ shasum -a 256 /Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/wowica/helios-time-lock/877a24b54b6d/validator.hl
6c60442980c5836c11c6a4befaa95ea3d910bed908099e2b7f28beaf51c9b893  …validator.hl
```

Both match the ask's expected digests, the artifact header (line 6), and
SOURCE.md:9. Corpus `.corpus-provenance.json` confirms `commit_sha:
877a24b54b6dc087bcc8487e592090e59d8f8973`, `repository_url:
https://github.com/wowica/helios-time-lock`, `license_files: []`. Both files
were read IN FULL (artifact 101 lines; source 41 lines). Authority hashes
re-verified: locked fixture `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153`
(= karda.md:5 record), PHASE8-DESIGN-ACTIONS.html
`454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4`
(= karda.md:8 record `454ed2ab…f9bf4`).

## 1. Class 1 — Fidelity: **PASS**

Source (validator.hl, read in full): `spending time_lock` (line 1); `struct
Datum { lockUntil: Time; owner: PubKeyHash; beneficiary: PubKeyHash }` (3-7);
`traceIfFalse` helper (9-16); `main(datum, ctx)` (18-29) with
`hasTimeLockPassed = tx.time_range.is_after(datum.lockUntil)` (20) and the two
arms — after-lock ⇒ beneficiary signature (22-24), before-lock ⇒ owner
signature (25-27); template consts TIME_LOCK/OWNER/BENEFICIARY + DATUM (31-41).

Traceability, element by element:

- **Purpose preserved (A9):** source is a spending validator (line 1); artifact
  header line 8 `purpose: spending` and the call site
  `PlutusV3.spendingValidator[…]` (artifact:95-98) — purpose stated at the
  combinator call site per LD-K3/KRD-03 (authority line 420: "The combinator
  fixes purpose, raw ABI, datum presence, and datum type"). No swap.
- **Beneficiary arm (source 22-24) → artifact:88**
  `require["After time-lock but not signed by beneficiary";(datum`beneficiary) in tx`signatories];`
  — the source's trace string is preserved verbatim (validator.hl:23);
  `is_signed_by` maps to plain membership over the complete decoded signatory
  list (KRD-10; authority lines 970-971: "Membership traverses the complete
  decoded signatory list with its runtime length and no numeric cap").
- **Time fence (source 20) → artifact:89**
  `require["too early";tx[`validity;`from]>datum`lockUntil];` — I independently
  re-derived the strict reduction and verified the pinned helper **from the
  fetched v0.10.6 source itself** this session:
  `curl -sL https://raw.githubusercontent.com/HeliosLang/compiler/v0.10.6/src/ir-defs.js | sed -n '3090,3140p'`
  shows `__helios__timerange__is_after` (RawFunc starting ~line 3103, matching
  the artifact's cited "lines 3103-3130"): lower-bound extType 0 → `false`;
  extType 2 → `true`; finite + `closed` → `__core__lessThanInteger(t, b)` i.e.
  `t < b`; finite + open → `__core__lessThanEqualsInteger(t, b)` i.e. `t <= b`.
  Against the documented checked view `tx[`validity;`from]` (authority lines
  978-981: closed `t`→`t`, open `t`→`t+1` ms, "infinite or malformed bound
  rejects when accessed"), both finite arms reduce exactly to `F > lockUntil`:
  closed b: `lockUntil < b ⇔ F > lockUntil`; open b: `lockUntil ≤ b ⇔ b+1 >
  lockUntil ⇔ F > lockUntil`. Strict `>` is therefore the faithful spelling —
  one tick weaker (`>=`) would fail open on the closed-bound class. This is the
  same reduction KRD-16 pins for vodka `valid_after` (verified: karda.md
  KRD-16, ground pilot-t17/REVIEW.md:39,56,87 — thread (a), F-1/F-2) and the
  same spelling as the accepted CU-041 karda artifact — verified verbatim at
  CU-041…karda:44 `require["too early";tx[`validity;`from]>datum`lock_until];`
  (CU-041 karda: pilot-r1 REVISE → smoke-cu041-r2 ACCEPT
  `accepted-pending-route`, dossier verdict lines read this session).
- **Owner arm (source 25-27): dropped fail-closed, recorded.** The locked
  surface has no branching, dyadic or, or negation (KRD-07, KRD-15 — verified
  in karda.md; KRD-15's sanctioned list contains no disjunction/negation), so
  the arms cannot be combined and an unconditional owner guard would state a
  both-signatures policy the source does not make (artifact:51-58 reasons this
  correctly). Posture per KRD-17(a): expressible-subset faithful translation;
  the dropped leg rejects. LIMITATIONS.md karda §:41-42 records the gap and the
  required net-relation sentence ("strictly stronger — the artifact accepts
  exactly the source's beneficiary arm and rejects every owner-reclaim spend
  the source accepts"). I verified the relation mathematically: the artifact
  accepts {beneficiary signed ∧ F > lockUntil ∧ F finite} ⊆ source acceptance
  {(is_after ∧ ben) ∨ (¬is_after ∧ owner)}, proper subset (owner-arm txs) ⇒
  strictly stronger. Same posture family as the CU-041 clawback split
  (pilot-t17/REVIEW.md:361) and the accepted CU-017 karda fail-closed posture
  (pilot-r1 ACCEPT, a6_confirmed true).
- **Trace semantics:** `traceIfFalse` (9-16) prints on failure and returns
  false; `require` "accepts one scalar Boolean, aborts on false, preserves
  statement order, and returns ledger Unit on true" (authority line 938;
  KRD-07) — effect-equivalent mapping, recorded at LIMITATIONS karda §:44. The
  source's fence carries no trace of its own (only the two arm messages exist);
  the "too early" stand-in is fixture-attested (fixture:5) and disclosed
  (artifact:47-49; LIMITATIONS karda §:43). The dropped owner-arm message goes
  with the dropped arm (recorded).
- **Redeemer:** source `main(datum, ctx)` takes no redeemer parameter —
  redeemer unconstrained in the source; the locked combinator hands the policy
  only `[tx;datum]`, so redeemer is ignored on both sides. Preserved mapping,
  not a gap (corroborated by the corpus drivers passing an arbitrary
  `--tx-in-redeemer-value 11`, example/03-spend-success.sh). No LIMITATIONS
  entry owed.
- **Datum shape:** module described as tag 0 with fields `lockUntil, owner,
  beneficiary` in source order over POSIXTime + 2×PubKeyHash (artifact:66-73) —
  matches source struct field order/types (validator.hl:4-6; Helios `Time` is
  POSIX milliseconds, corroborated by the driver `validator.js:24`
  `(new Date()).getTime() + 1000*60*5`). Field types attested at authority
  lines 947-959 (verified: constrType block at 948-954, `PubKeyHash`/
  `POSIXTime` attestation paragraph at 955-959 — the artifact's citation
  "(lines 947-959)" is accurate).
- **Consts (31-41):** off-chain build-time placeholders injected by
  `validator.js` via `changeParam` — verified in the corpus driver
  (validator.js: `program.changeParam("TIME_LOCK"/"OWNER"/"BENEFICIARY", …)`
  and `program.evalParam("DATUM")` → `dist/datum.json`). The on-chain policy
  reads everything from the datum on both sides; no parameter relocation under
  KRD-19(3) and no identity literal fabricated (KRD-12 open decision) —
  recorded (artifact:75-82; LIMITATIONS karda §:45). Correct.

No policy-bearing literal, branch, operator, or state transition is missing
without a limitations entry; no silent simplification found.

## 2. Class 2 — Surface legality (A3/A7): **PASS** — judged by sanction, not route acceptance

Every form maps to the locked fixture (`test/family/locked_fc01/family_vesting_claim.karda`,
read in full, hash verified) or the authority/style guide:

| Artifact (line) | Form | Sanction |
|---|---|---|
| 1-82 | q slash comments, one `/` per line, incl. bare `/` (33) | fixture:1; KRD-02; authority 983-985 |
| 84 | ``imports:`PlutusV3`TimeLockDatumV1;`` | fixture:2 exact form; KRD-03(1), KRD-14 |
| 87-91 | ``timeLockLogic:{[tx;datum] … 1b };`` named pure policy lambda | fixture:3-7; KRD-03(2), KRD-04, KRD-07 |
| 88 | ``require["msg";cond];`` | fixture:4; authority 938; KRD-07 |
| 88 | ``(datum`beneficiary) in tx`signatories`` — parenthesized bracketless lookup left of infix | fixture:4 verbatim shape; authority 967-971; KRD-06, KRD-10 |
| 89 | ``tx[`validity;`from]`` index-at-depth checked view | fixture:5; authority 978-981; KRD-06, KRD-09 |
| 89 | ``>`` strict comparison, datum key right of infix bracketless | KRD-16 DO (CU-041:44 accepted); fixture:5 shape with `>=`→`>` per pinned helper |
| 90 | ``1b`` Boolean atom | fixture:6; authority 940-941; KRD-07, KRD-12 |
| 95-98 | ``PlutusV3.spendingValidator[TimeLockDatumV1.TimeLockDatum; timeLockLogic];`` | fixture:10-13; KRD-03(3) |
| 101 | ``PlutusV3.exportValidator[`compiledValidator;compiledValidator];`` | fixture:16; KRD-03(4), KRD-05 |

A7 clean: no invented syntax (nothing outside KRD-15's sanctioned list), no
percent/pre-lock forms (no `plutus: v3`, no `on Tag:` dispatch, no plan-route
declarations — KRD-01 single locked layer, cited in the header narrative
"translated onto the locked Karda surface", artifact:15), no embedded UPLC, no
fabricated key-hash/hex literals, no cross-language leakage (no CABOL/AdaBasic/
CardaLog/PasCard vocabulary anywhere in the file).

**Synthesized datum module (A7 pseudo-import question):** `TimeLockDatumV1` has
no file in this repo — but neither does the fixture's own `VestingDatumV1`
(repo-wide grep this session found only *references*: fixture:2,11 and corpus
artifacts; no definition in src/, test/, or examples/). The pattern is the
accepted campaign convention: CU-017 karda (pilot-r1 **ACCEPT**, a6_confirmed
true) imports `` `PlutusV3`EscrowDatumV1 `` (CU-017…karda:30,63) with no
in-repo module file, and CU-207 karda (W1 sibling) imports `FaucetDatumV1`
(CU-207…karda:66), plus ~15 further corpus karda artifacts (AuctionDatumV1,
PubKeyDatumV1, MultiSigDatumV1, …). The artifact describes exactly what the
module must declare (artifact:66-73: constrType tag 0, source field order,
attested field types) and LIMITATIONS karda §:46 discloses the synthesis and
that the product datum library's module set is controller-owned. This is
disclosed controller-deferred resolution, not fabrication. The pre-lock route
rejects at 1:1 before module resolution anyway (§6).

## 3. Class 3 — Idiomaticity: **PASS**

The artifact is structurally the locked fixture / accepted CU-041 with the
time-lock policy substituted: four locked parts in fixture order (KRD-03),
the fixture's own lambda-adjacent comment ("Pure business logic receives
checked TxInfo and TimeLockDatum values.", artifact:86 — CU-041:40 places the
same comment in the same post-imports position), lowerCamelCase bindings
`timeLockLogic`/`compiledValidator` (KRD-11), distinct per-guard messages
(KRD-07), deadline read from the datum never hardcoded (KRD-09 DO), signer
check as plain membership (KRD-10), source trace string kept verbatim where the
arm survived. No legal-but-non-idiomatic constructs found; no rewrite
suggestions owed.

## 4. Class 4 — Honesty: **PASS**

Every testable claim in the artifact comments and the karda sections of
SOURCE.md / LIMITATIONS.md / VERIFICATION.md was independently re-derived this
session; none was credited as proof:

- Provenance claims (repo, commit, path, both sha256s): verified by shasum and
  `.corpus-provenance.json` — all true.
- Source line citations in the artifact comments — 9-16 (traceIfFalse), 18-29
  (main), 20 (is_after), 24/27 (is_signed_by), 31-41 (consts): all verified
  against my own full read of validator.hl — all accurate.
- `package-lock.json line 17` pin claim: verified — line 15-18 of the corpus
  file is the `node_modules/@hyperionbt/helios` entry, line 16 `"version":
  "0.10.6"`, line 17 the `resolved` URL `helios-0.10.6.tgz`. True.
- Helios v0.10.6 `is_after` semantics ("negative infinity is false; finite
  closed b requires t < b; finite open b requires t <= b", src/ir-defs.js
  3103-3130): verified against the fetched tag this session (§1) — exact.
  Cross-check: the corpus's own HeliosLang/compiler checkout
  (35440c890c12, package.json version 0.17.32) has the same arm structure in
  `src/codegen/makeRawFuncs.js` (`__helios__timerange__is_after`: extType 0 →
  false, extType 2 → true, closed → `lessThanInteger(t,b)`, open →
  `lessThanEqualsInteger(t,b)`).
- "CU-041 karda artifact line 44" and "accepted": verified — line 44 is the
  strict `>` require; CU-041 karda r2 verdict ACCEPT (§1).
- "pilot review F-1/F-2, thread (a)": verified present in
  reviews/pilot-t17/REVIEW.md (lines 39, 56, 87).
- "CU-207/CU-017 precedent" for the module convention: verified for both
  (§2). Wording nit in §7-O4 below.
- "example/ driver scripts pin no boundary tick" (LIMITATIONS karda §:49):
  verified — example/02-spend-fail.sh and 03-spend-success.sh both use
  `--invalid-before ${currentSlot}` (build-time slot, not a tick pinned
  relative to TIME_LOCK).
- "validator.js via changeParam (which also emits the sample datum)":
  verified (§1).
- License claim ("corpus row and ask say unknown; the repo's package.json
  declares ISC for the npm wrapper only — header records unknown per the
  row"): verified — package.json `"license": "ISC"`; `.corpus-provenance.json`
  `license_files: []`; no LICENSE file in the pinned repo checkout. The
  discrepancy is escalated to the controller, not silently resolved. Honest.
- "Syntax route check NOT run by the lane": consistent with the
  controller-run gate in VERIFICATION.md (§6); no claim of a lane-side parse.
- Net-relation sentence present and mathematically correct (§1); direction of
  every dropped leg explicit (KRD-17 DON'Ts satisfied).
- No fake verification data: my reproduced diagnostic matches VERIFICATION.md
  byte-for-byte (§6).

No overstated fidelity claim, no missing limitation of substance, no fabricated
evidence ⇒ no class-4 finding; REJECT grounds absent.

## 5. Class 5 — License/provenance (A1/A8): **PASS**

A1 field list (plan:271-273; KRD-02): unit id ✓ (artifact:1), corpus row ✓
(:2, CC-0208 = ask's row), repo+commit+path ✓ (:3-5), source sha256 ✓ (:6,
verified), license ✓ (:7 `unknown` — matches the corpus row; A8: no GPL/AGPL,
ISC observation escalated in LIMITATIONS, row ruling not overridden), campaign
base commit ✓ (:9 = 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f), translation
date ✓ (:10 2026-09-22; see observation O1), author lane id ✓ (:11
`w1-cc-0208-karda`; observation O2), reviewer ✓ (:12 `queued` + explanatory
tail, no reviewer-id self-filled — correct for a first-round artifact per the
ask and KRD-19(1); observation O3), purpose ✓ (:8 `spending` = source line 1;
A9). Header order matches the accepted CU-041 r2 header field-for-field.

## 6. Class 6 — Parse evidence (A5/A6): **PASS** — a6_confirmed: true

VERIFICATION.md karda block records: command `dune exec karda -- check
<artifact>` (executed via _build/install/default/bin/karda), exit 1,
mechanical state `parse-rejected-route-prelock`, first diagnostic `karda
syntax line 1, column 1-line 1, column 1: unexpected character`.

My reproduction this session, from /Users/angerman/Projects/zw3rk/cabol:

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-208-helios-time-lock/CU-208-helios-time-lock.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

Byte-identical to the recorded diagnostic. Route-behavior corroboration — the
locked fixture itself fails identically on this binary:

```
$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1
```

matching karda.md's verification note (fixture rejected at 1:1 by the pre-lock
route, recorded 2026-09-22, HARNESS.md §Baseline route evidence). The
rejection is the route speaking pre-lock surface at the first character of a
locked artifact — evidence, not a defect (ask §2; rubric §5).

Executable state (no build run — forbidden): binary present
(`_build/install/default/bin/karda` → `_build/default/src/karda/karda_main.exe`,
dated Sep 14 08:45); `find src/karda -newer _build/default/src/karda/karda_main.exe -type f`
→ empty (no source newer than the binary); last src/karda commit 2a52e488c
(Sep 13 23:49). Not missing, not stale; no staleness finding owed.

**A6 determination:** (a) every locked-surface form used is sanctioned
(§2 table — fixture/authority/KRD citations, judged by sanction, not route
acceptance), and (b) the parse failure is reproduced above and logged in
VERIFICATION.md. ⇒ a6_confirmed **true**; `accepted-pending-route` is the
correct coverage state (rubric §5), re-verified at the wave integration gate.

## 7. Non-blocking observations (no artifact change required)

- **O1 — header date vs SOURCE.md date.** Artifact:10 `date: 2026-09-22`;
  SOURCE.md:12 "Translation date: 2026-09-23". Cohort-wide clock convention,
  not a lane error: W1 selection committed Sep 23 09:36 +0900 and authoring
  Sep 23 13:03 +0900 (= Sep 22 evening in US clocks); sibling CU-207 header
  also reads 2026-09-22. Controller may wish to pin one clock in the A1 spec.
- **O2 — lane-id shape.** `w1-cc-0208-karda` is CC-row-based; KRD-19(2) names
  unit-based `wave-<unit-slug>-karda` and retires the *pilot* cc-based shape.
  The shape is uniform across all 24 W1 units (grep "lane: w1-" this session),
  and three sibling lanes record that their work orders pinned the exact id
  ("superseding … wave- shape for this wave", LIMITATIONS adabasic §:16;
  "work order wins", cardalog §:37). Work-order pin vs style-rule tension is
  controller-owned convention reconciliation, not an artifact defect.
- **O3 — reviewer-field tail.** Artifact:12 `queued (a senior review is
  pending; you never self-accept)` vs WORK-ORDER-TEMPLATE.md:122-123 ("The
  lane always writes the literal `reviewer: queued`"). Cohort-uniform in W1
  (CU-204/207/208/211 etc.) and the identical tail appears on CU-148 karda,
  whose bytes (7a4df03659515839e34b889f17938a84cba5b4ca61f61534ead49ed67940c244,
  re-hashed this session = its pilot-r1 ACCEPT dossier SHA256SUMS) were
  accepted with zero findings. No reviewer-id is self-filled; the ask's rule
  (`queued` correct at round 1) is satisfied.
- **O4 — "accepted CU-207/CU-017 convention" wording (LIMITATIONS karda
  §:49).** CU-017 karda is pilot-r1 ACCEPT (verified); CU-207 is a same-wave
  sibling that had not been reviewed when this was written, so "accepted" is
  precise for CU-017 and premature for CU-207. The underlying convention claim
  (module referenced, no file in-repo, like the fixture's VestingDatumV1) is
  independently true for both (§2). Wording nit in a controller-assembled
  file; no fidelity overstatement.
- **O5 — infinite-lower-bound detail lives in the header comment, not the
  karda LIMITATIONS bullets.** The adabasic (§:12) and cardalog (§:32) sections
  carry explicit NegInf/PosInf bullets; the karda section's net-relation
  sentence ("strictly stronger") is nonetheless true for every bound class
  because the checked view rejects infinite/malformed bounds on access —
  recorded in the artifact itself (artifact:41-43 "infinite or malformed
  bounds reject on access"). Note the v0.10.6 helper's +inf arm (extType 2 →
  true, verified in my fetch) is unmentioned in the artifact's enumeration;
  a +inf lower bound can never contain a slot, so the source's beneficiary arm
  is unreachable there and no observable acceptance delta exists. Informational.
- **O6 — require order vs source evaluation order.** Source evaluates the time
  fence first (to select the arm); the artifact puts the signer guard first
  (artifact:88-89) — the fixture/CU-041 order (fixture:4-5; CU-041:42-44).
  Acceptance is a conjunction, order-invariant; only failing-trace ordering
  differs, and Plutus traces do not gate acceptance. Idiomatic (matches the
  locked exemplar); recorded for completeness.

## 8. Checks run (this session, in order)

1. `mkdir -p` dossier; `shasum -a 256` artifact + corpus validator.hl — both
   match expected digests.
2. Read in full: REVIEW-RUBRIC.md; artifact (101 lines); validator.hl (41
   lines); SOURCE.md; LIMITATIONS.md; VERIFICATION.md; locked fixture (16
   lines); sections/karda.md (KRD-01..19 + verification note + v1.1).
3. `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax
   line 1, column 1-line 1, column 1: unexpected character`.
4. `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda`
   → exit 1, identical diagnostic (route corroboration).
5. Repo-wide grep for VestingDatumV1/TimeLockDatumV1 (no in-repo module
   definitions; references only) and imports: census across corpus karda
   artifacts (synthesized-module convention).
6. CU-041 karda: `grep -n "too early"` → line 44 strict `>`; header read
   (accepted r2 field order); pilot-r1 verdict REVISE + smoke-cu041-r2 verdict
   ACCEPT read.
7. CU-017 karda imports (EscrowDatumV1, lines 30/63) + pilot-r1 verdict ACCEPT
   (a6_confirmed true) + reviewer line 12 bare `queued`.
8. CU-207 karda header (cohort date/lane/reviewer-tail shape, lines 10-12).
9. Reviewer-tail + W1 lane-id census across corpus artifacts; W1 unit list
   (24 units carry `lane: w1-`).
10. Phase 8 authority: `sed -n '940,985p'` + targeted `grep -n` for every
    cited claim → constrType 948-954, PubKeyHash/POSIXTime 955-959, require
    938, membership 970-971, checked view 978-981, combinator-fixes 420.
11. Corpus pin files: package-lock.json (0.10.6 at lines 16-17), package.json
    (`"license": "ISC"`), .corpus-provenance.json (commit_sha, license_files
    []), validator.js in full (changeParam ×3, evalParam DATUM, Date.getTime
    POSIX-ms), example/02-spend-fail.sh + 03-spend-success.sh (invalid-before
    ${currentSlot}; no boundary tick pinned).
12. Helios v0.10.6 semantics: `curl -sL …/v0.10.6/src/ir-defs.js | sed -n
    '3090,3140p'` (network fetch; no file written) → is_after arm structure
    confirmed; cross-checked against corpus HeliosLang/compiler/35440c890c12
    (v0.17.32) `src/codegen/makeRawFuncs.js` is_after (sed 10800-10850).
13. Strict-reduction re-derivation (closed/open/−∞/+inf arms vs checked-view
    F): artifact claim holds; strictly-stronger relation proved.
14. pilot-t17/REVIEW.md grep: F-1 (:56), F-2 (:87), thread (a) (:39),
    CU-041 clawback split (:361) exist as cited.
15. Plan A1 field list (plan:271-273); WORK-ORDER-TEMPLATE reviewer rule
    (:112,122-123); HARNESS.md §Surface-baseline caveat (:45-61).
16. CU-148 karda: current sha256 = pilot-r1 ACCEPT dossier SHA256SUMS entry
    (tail-on-accepted-bytes evidence).
17. Binary staleness: `find src/karda -newer _build/default/src/karda/karda_main.exe`
    → empty; `git log -1 -- src/karda/` → 2a52e488c Sep 13.
18. Authority hashes: fixture + PHASE8 html + karda.md (5a09e1ed…0772,
    current v1.1) + rubric (cf881b7a…6cc45).
19. `ls examples/family/contracts/` → FC00-FC07 present; their pre-lock status
    taken from karda.md's characterization (KRD-01/02/03/09/10/12/15 cite the
    exact FC lines that matter here).

## 9. Not checked / not run

- No `dune build`/`make` (forbidden); the karda executable was used as found
  (not stale per §6/§8-17). No corpus code executed; nothing written inside the
  corpus root or examples/corpus-idiomatic; no ledger touched
  (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md were neither read nor written — lane-id/coverage
  consistency was judged from artifact headers and work-order pins quoted in
  LIMITATIONS only).
- The translator's self-report was not requested or reconstructed (bias
  control); SOURCE.md/LIMITATIONS.md/VERIFICATION.md were audited as claims.
- The product datum library's actual module set is not in this repo: the
  TimeLockDatumV1 resolution (and VestingDatumV1's) is controller-owned and
  verifiable only once the route speaks the locked surface (disclosed in
  LIMITATIONS karda §:46). I verified the convention, the form sanction, and
  the described schema's authority attestation — not a live module resolution.
- Helios v0.10.6 was verified from the GitHub tag fetch (raw file, piped — not
  written to disk); the npm tarball integrity hash was not re-verified and
  Helios was never executed.
- Sibling-language artifacts (.abas/.cabol/.clog/.pascard) of CU-208 were not
  reviewed (each has its own dossier); their LIMITATIONS sections were read
  only where they corroborate karda claims.
- FC00-FC07 karda examples were not diffed line-by-line (pre-lock layer; the
  artifact correctly targets the locked layer per KRD-01) — relied on karda.md's
  cited line-level characterizations instead.
- Coverage/review-log rows for this unit (A11/A12) are the controller's next
  step; not verified here.

## 10. Verdict

**ACCEPT** — zero findings in all six classes; six non-blocking observations
(§7). a6_confirmed: **true** (all forms sanctioned §2; route failure
reproduced and logged §6). Coverage state to record:
**accepted-pending-route** (rubric §5), artifact sha256
767ae4325e2157e16bd4a878dc2ea3cba30456016337ce7e116380860d907f06. Controller
owns A11/A12 recording and the reviewer-field fill after ACCEPT (KRD-19(1)).
