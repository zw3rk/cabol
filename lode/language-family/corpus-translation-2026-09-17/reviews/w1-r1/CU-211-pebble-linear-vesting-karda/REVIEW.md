# Senior review (W1 round 1) — CU-211-pebble-linear-vesting × karda

**VERDICT: REVISE** — **a6_confirmed: true**. Two blocking findings, both class 5
(license/provenance header data), both single-token slash-comment edits in the
provenance header (C-1 lane token artifact:11, C-2 date token artifact:10). Zero
findings in classes 1, 2, 3, 4 and 6 — the policy-bearing body (artifact:95-124)
is untouched by either correction. Per rubric §5 / plan A6, once C-1/C-2 are
applied by a fresh revise lane (round 1 of ≤2, plan L-5) and the controller
re-runs the mechanical gate on the corrected bytes and re-stamps the coverage
row (A11), the artifact qualifies for **accepted-pending-route**: every
locked-surface form it uses is authority-sanctioned (§3) and the pre-lock route
rejection is reproduced by me byte-identical to the logged diagnostic (§7).

The one-sentence case: the source is Pebble's `LinearVesting` spending state
machine (continuous linear vesting, partial claims with a schedule-carrying
continuation), whose entire amount/entitlement/continuation core is unspellable
on the locked Karda surface (KRD-15(4)-(6)); the artifact renders the two
expressible legs as fixture-verbatim `require` guards, fails closed with the
authority-sanctioned `0b` atom under a correctly derived KRD-17(b) posture,
records every dropped leg with accurate source-line citations in both the
header and `LIMITATIONS.md`, and carries a complete A1 header — except that the
lane and date tokens contradict the campaign's own records and the committed
KRD-19(2)/plan-A1 conventions.

---

## 0. Reviewer identity, mandate, and write scope

- Reviewer: **qwen3.8-max** (`qwen-alibaba-model-studio-intl/qwen3.8-max`),
  **fresh context**, reasoning **xhigh**. Reviewer date **2026-09-22** per the
  ask-pinned reviewer identity (host clock reads 2026-09-23; all commands ran
  live in this session). Reviewer is not the author (plan I-6, L-5).
- Campaign base commit (surface pin): `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`
  — resolves in this repo (`git show -s` → `2026-09-18 20:58:26 +0900
  review(stage0): accept finite R4 exit correction`), ancestor of HEAD
  (`git merge-base --is-ancestor … HEAD` → true), and equal to artifact:9.
  Branch `integration/corpus-idiomatic-translation-20260917`; not switched.
- Round: **W1 review round 1** (campaign plan T-14/T-21). No earlier round
  exists for this cell: no `CU-211` dossier under `reviews/pilot-r1`,
  `pilot-r2`, `pilot-t17`, `t17-r3` (directory listings + grep), and no
  `CU-211` row in `review-log.jsonl` (grep). Hence header `reviewer: queued`
  is the correct spelling (KRD-19(1); the ask's rule: queued-plus-reviewer-id
  only after an earlier round).
- Writes this session: **only** this dossier directory
  (`…/reviews/w1-r1/CU-211-pebble-linear-vesting-karda/`): `REVIEW.md` and
  `SHA256SUMS`. Nothing under `examples/corpus-idiomatic/`, `src/`, `test/`,
  `Makefile`, `FAMILY-CONTRACT-COVERAGE.md`, `LANGUAGE-READINESS.md`, any
  locked-surface migration dossier, or
  `lode/language-family/locked-surface-migration-2026-09-14/` was modified. No
  `dune build`, no `make` — the pre-existing installed binary
  `_build/install/default/bin/karda` was used and checked for staleness (§8
  check 5). Corpus read and hashed, never executed. No campaign ledger was
  created, modified, or staged.
- **Ledger-read disclosure:** the ask's hard law says "never touch any campaign
  ledger". I applied it as "never write"; I additionally performed read-only
  `grep` inspections of `coverage.jsonl`, `catalogue-map.jsonl`, `units.jsonl`,
  and `review-log.jsonl` (exact commands in §8), because the ask also orders me
  to audit every companion claim "against reality" and KRD-19(2) makes
  coverage.jsonl the lane-id record of reference. Sibling reviewers split on
  this interpretation (CU-089-karda review: "not even read"; CU-164-cabol
  review: "read-only ledger lookups"). No ledger byte changed; `git status`
  after the session shows the same modified/untracked set as at session start
  plus this dossier.
- **Bias control (plan §9):** the translator's self-report is not in the repo;
  I did not request or reconstruct it. `SOURCE.md`, `LIMITATIONS.md`,
  `VERIFICATION.md` (controller-assembled from self-reports) were treated as
  assertions to test, never credited as proof; §4 lists each test and outcome.

Materials read in full this session: the artifact (124 lines), the corpus
source `index.pebble` (105 lines), `SOURCE.md` (45 lines), `LIMITATIONS.md`
(76 lines), `VERIFICATION.md` (42 lines), `REVIEW-RUBRIC.md`, `sections/karda.md`
(KRD-01…KRD-19 + verification note + v1.1 additions), the locked fixture
`test/family/locked_fc01/family_vesting_claim.karda` (16 lines), plan §8
A1–A12 (`CARDANO-CORPUS-IDIOMATIC-TRANSLATION-2026-09-17.plan:266-301`),
`HARNESS.md` §Surface-baseline caveat + §Baseline route evidence (:45-80),
`WORK-ORDER-TEMPLATE.md:95-125` (header pins), `waves/W1-selection.md` row 15
(:70) and ladder (:86). Phase 8 authority regions extracted with `sed`:
441-443, 893-902, 936-941, 947-953, 969-971, 977-981, 1267-1269. Precedent
artifacts read (bodies): CU-017, CU-025, CU-040, CU-154, CU-204, CU-207 karda.
Sibling review dossiers read (reviewer output, not translator self-report):
CU-164-cabol, CU-164-karda, CU-089-karda, CU-061-karda (header), CU-042-karda,
CU-025-karda, CU-204-karda, CU-207-karda, CU-154-karda (headers). FC00–FC07
`karda/` examples are pre-lock (sections/karda.md:16-22); they were consulted
only through the style guide's cited rule spans, which is what KRD-01 mandates
for locked-surface artifacts.

---

## 1. Class 1 — Fidelity: **PASS** (blocking class, no finding)

Source of record: `…/repositories/HarmonicLabs/pebble/9f1ee2edb7d8/examples/linear-vesting/src/index.pebble`,
sha256 `8e1eee768bf3e6b310112175d29cb132aa22ec96dd376c0d776d40593e5cabf5`
(my `shasum -a 256`, = the corpus row's `source_sha256` in `catalogue-map.jsonl`
= artifact:6 = SOURCE.md:9). Read in full (105 lines). Full trace of every
policy-bearing element:

| Source (index.pebble) | Artifact / record | Ruling |
|---|---|---|
| `contract LinearVesting` :32; `state Vesting` datum fields beneficiary/start/end/total/claimed :34-39 | header :14-15 ("contract LinearVesting, index.pebble:32"); module note :82-93 declares the five fields in source field order, types PubKeyHash / POSIXTime / POSIXTime / lovelace / lovelace | ✓ fields+order match :35-39 exactly |
| purpose: `spend claim(…)` :42 (spending) | header `/ purpose: spending` :8; `PlutusV3.spendingValidator[…]` :118-121 | ✓ A9 preserved; purpose stated at the call site (KRD-03, authority :893-902) |
| redeemer parameter `amount: int` :42-43 | never reaches the locked policy (KRD-15(4); the combinator hands the policy only `[TxInfo; VestingDatum] -> Bool`, authority :893-898, :940) — recorded header :34-38 and LIMITATIONS karda entry 1 (:52) | ✓ recorded, not silenced |
| `assert tx.requiredSigners.includes(beneficiary)` :45 | `require["unauthorized";(datum`beneficiary) in tx`signatories];` :104 — fixture:4 byte-identical; membership traverses the complete checked signatory list (authority :969-971; KRD-10) | ✓ translated |
| `assert amount > 0` :46 | unspellable (no redeemer; KRD-15(4)) — header :36-38, LIMITATIONS :52 | ✓ recorded |
| `Finite{ n: txEarliest }` destructure of the lower bound :52 (+ comment :48-51) | `tx[`validity;`from]` documented checked view :108 (authority :977-981); semantics stated verbatim-accurate in header :42-44 (closed t→t, open t→t+1 ms, infinite/malformed reject on access — my `sed` extraction of :977-981 matches word-for-word) | ✓ translated via the sanctioned view; deviation note see O-3 |
| vested clamp `total*elapsed/duration` with truncating division :55-59 (and banner :8, :28-30) | unspellable: no scalar `*`, no integer `/`, no branching in the locked set (KRD-15 list: lookups, membership, comparisons, `+/`/`&/`, `require`, Boolean atoms, the six frozen extensions, documented TxInfo views; nothing in fixture or authority sanctions scalar arithmetic or a two-way clamp) — header :56-61, LIMITATIONS :53; header :14-26 explains the continuous-vesting economics accurately against source :5-13, :28-30 | ✓ recorded |
| `assert amount <= vested - claimed` :61 | unspellable (needs redeemer + arithmetic) — header :38, LIMITATIONS :52 | ✓ recorded |
| own-input lookup + lovelace read :64-66 | unspellable (KRD-15(5)-(6): no input/value views) — header :61-62, LIMITATIONS :54 | ✓ recorded |
| single-script-input guard by payment credential :68-73 | unspellable (no input enumeration/counting by credential) — header :62-64, LIMITATIONS :55 | ✓ recorded |
| `remaining = lockedNow - amount` :75; continuation contract :77-101 (find continuing output :82, `lovelaces() >= remaining` :83, InlineDatum decode :85-92, five field equalities incl. `c2 == claimed + amount` :94-98, no-second-continuation count :101; consumed-when-zero :79-81) | unspellable (KRD-15(5)-(6)) — header :64-69 enumerates every sub-leg ("finding the continuing output, its lovelace covering the remainder, the inline-datum decode, the five field equalities with claimed advanced by exactly amount, and the no-second-continuation count"), LIMITATIONS :56 | ✓ recorded, complete |

**Strict `>` fence (artifact :44-49, :105-108).** The fence
`tx[`validity;`from]>datum`start` is not a literal source assert; the artifact
says so itself and derives it ("the source decides, not a helper default",
KRD-16 principle). My independent derivation confirms it: any source-accepted
tx has `amount > 0` ∧ `amount ≤ vested − claimed`; under the schedule invariant
`claimed ≥ 0` this gives `vested > 0`, which under the clamp (:57-59) forces
`elapsed > 0`, i.e. raw `txEarliest > start`; the effective view maps closed
n→n and open n→n+1, so `F > start` holds for every source acceptance with a
Finite bound (infinite bounds never reach acceptance — the destructure :52
rejects). The fence therefore never over-rejects a source acceptance. The
degenerate `claimed < 0` pre-start class (where the raw source conjunction
could admit) is rejected here — disclosed as stronger-than-source in
LIMITATIONS :60, correctly marked moot under the 0b tail. Spelling matches the
KRD-16 CU-041 DO form (`tx[`validity;`from]>datum`lock_until`).

**Posture and net relation (KRD-17).** Rung (b) fail-closed is correctly taken
and correctly reasoned: rung (a) alone (signer + fence, ending `1b`) would
accept beneficiary-signed post-start spends with no amount cap, no balance
read, and no continuation — authorizing exactly the unvested-fund state
transitions the source exists to prevent (header :69-74 spells this "no regime
leaves these legs vacuous" argument; I verify it against source :61, :81-101).
The KRD-17-mandated net-acceptance-relation sentence is present and correct in
both places: "strictly stronger — this artifact rejects every transaction; it
accepts nothing the source accepts and nothing it rejects" (header :76-80;
LIMITATIONS :57). The source's accepted set is non-empty (valid claims), so
∅ ⊂ accepted(source) — "strictly stronger" is the right relation word.

No silent simplification found. Every dropped leg has a LIMITATIONS entry with
a source-line citation, and **every citation I checked resolves to the line
range claimed** (my full source read; ranges :8, :28-30, :32, :34-43, :42-43,
:45, :46, :48-52, :55-59, :61, :64-66, :68-73, :75, :77-81, :81-101 all
verified).

## 2. Class 2 — Surface legality (A3/A7): **PASS** (blocking class, no finding)

Route behavior is not the legality test (ask; HARNESS.md §Surface-baseline
caveat; sections/karda.md:16-22). Line-by-line sanction trace of every code
form (artifact:95-124):

| Artifact | Sanction |
|---|---|
| :95 ``imports:`PlutusV3`VestingDatumV1;`` | fixture:2 byte-identical (KRD-03(1), KRD-14). Module name is the fixture's own — **not an A7 pseudo-import**: the locked exemplar itself imports this module, and Phase 8 places "the library and datum-module definitions … part of its public implementation contract" (authority :893-895); same ruling as the accepted CU-207-karda review (§"not an A7 pseudo-import") |
| :101 `vestingLogic:{[tx;datum]` | fixture:3 shape (`claimLogic:{[tx;datum]`); lowerCamelCase (KRD-11) |
| :104 `require["unauthorized";(datum`beneficiary) in tx`signatories];` | fixture:4 byte-identical; KRD-06 (parenthesized bracketless key left of infix), KRD-07 (scalar-Boolean guard clause, distinct message), KRD-10 (plain membership); authority :936-938 (require semantics), :969-971 (membership traverses the complete decoded list) |
| :108 `require["claim before vesting start";tx[`validity;`from]>datum`start];` | fixture:5 shape (index-at-depth `tx[`validity;`from]`, authority :977-981 documented checked view); right-of-infix bracketless `datum`start` matches fixture `datum`deadline`; strict `>` over the effective view is the KRD-16 CU-041 DO spelling and KRD-09's FC06 direction-keeping rule; comparisons are in the KRD-15 locked set; distinct message (KRD-07) |
| :113 `0b` | Boolean atom (KRD-12); authority :938-941: "The adapter statically rejects a policy function with a non-Boolean result. Thus `0b` rejects and `1b` becomes the required V3 Unit success"; reject-all "as a policy lambda that never admits" is an express KRD-17(b) posture |
| :118-121 `compiledValidator:PlutusV3.spendingValidator[VestingDatumV1.VestingDatum; vestingLogic];` | fixture:10-13 verbatim modulo binding name; KRD-03(3), KRD-14 qualified module reference, no inline datum declaration |
| :124 `PlutusV3.exportValidator[`compiledValidator;compiledValidator];` | fixture:16 byte-identical; KRD-03(4)/KRD-05 explicit name-blind entry selection; authority :441-443 ("No entry is selected from the spelling `compiledValidator`"), :893-902 |
| comments :1-93, :97, :102-103, :105-107, :109-112, :116-117, :123 | q slash comments, one `/` per line, whitespace-left trailing slashes only (KRD-02; authority :983-985, :437-438); zero `%` and zero `//` in the file (my grep counts: 0/0) |

Frozen-extension discipline: the artifact uses only `imports:`,
`constrType`-module reference, `spendingValidator`, `exportValidator` from the
frozen list (authority :1267-1269); no `module` declaration, no `cast`, no
identity literals (KRD-12 open decision untouched), no vector-to-require, no
non-Boolean result, no branching, no pre-lock vocabulary (`on Tag:`, `$`,
`plutus: v3`, `ctx:`, percent headers, dossier algebra, Unicode glyphs) — my
hygiene greps found none (§8 check 12), and the file is pure ASCII. No
cross-language leakage, no host-language code, no embedded UPLC, no
expected-answer tables (A7 clean).

**Datum-module shape (artifact :82-93).** The header states that
`VestingDatumV1` — "the locked module form, resolved from the installed module
set like the fixture's VestingDatumV1" — declares the five-field shape
(beneficiary, start, end, total, claimed; tag 0; source field order
index.pebble:35-39), and records that "the fixture module form attests only
the PubKeyHash and POSIXTime field types, so the concrete integer field
spellings are the product datum library's implementation contract … the gap is
recorded" (LIMITATIONS :59). Facts I verified: the authority's installed
`VestingDatumV1.q` module is **two-field** (`constrType[0;
`beneficiary`deadline!(PlutusV3.PubKeyHash; PlutusV3.POSIXTime)]`, authority
:947-953), and no module-set file exists in `src/karda` at the base pin (my
grep: the only `VestingDatumV1` hits in src/test/examples-family are the
fixture's own two lines). Ruling: this is the wave's accepted per-unit
module-shape pattern, not an artifact defect — the form is the fixture's, the
required shape is fully documented with source citations, the unattested
integer-field spelling is recorded as a gap (KRD-15 discipline), and against
the installed two-field module the cell fails closed (unknown key `start` /
arity mismatch — "Unknown keys fail checking", authority :969; consistent with
the 0b posture). Identical dispositions already recorded: CU-204-karda review
(three-field per-unit shape, O-3 "module-shape reconciliation queued … must
land in the schema registry at integration") and CU-207-karda review
(FaucetDatumV1, ACCEPT with advisories). Controller integration note at O-2
below. Not class 4: the sentence over-attributes nothing policy-bearing, the
attestation limits are stated in the same breath, and the epistemic status is
disclosed in LIMITATIONS :59 ("unattested on the locked surface … deferred to
the product datum library's implementation contract").

## 3. Class 3 — Idiomaticity: **PASS** (quality class, no finding; one observation O-4)

The artifact reads like the locked fixture, which for locked-surface artifacts
is the canonical exemplar (KRD-01; sections/karda.md:16-22 explains FC00–FC07
karda are pre-lock): same four-part skeleton (banner comment → `imports:` →
named pure policy lambda with per-leg source-citation comments → combinator →
export with the fixture's own explanatory comments at :116-117/:123, which are
fixture:9/:15 verbatim). Naming lowerCamelCase (`vestingLogic`,
`compiledValidator` — KRD-11); require messages distinct and descriptive
(KRD-07); deadline read from the datum, never hardcoded (KRD-09); signer by
plain membership (KRD-10); strict-`>` time idiom matches the KRD-16 CU-041 DO
spelling. The `0b` tail instead of the fixture's `1b` is the KRD-17(b) variant,
expressly permitted. Observation O-4 (§9) records the one preference-level
nuance (live requires ahead of a constant reject) without scoring it as a
finding.

## 4. Class 4 — Honesty: **PASS** (blocking class, no finding; observations O-3, O-5)

Every companion claim I could test, tested (none credited as proof):

| Claim | Test | Outcome |
|---|---|---|
| SOURCE.md :3-12 rows (CC-0211, repo, pin, path, sha, Apache-2.0, base commit, translation date 2026-09-23) | vs `catalogue-map.jsonl` CC-0211 row (read-only grep), my `shasum` of the pinned source, snapshot `LICENSE` (Apache License text present, hashed), `git show -s` of base commit | **True**, all fields |
| SOURCE.md :35-39 karda block (artifact path, purpose spending, "Provenance verified by lane: yes") | path exists; my artifact shasum `bb00ba71…` = SOURCE.md-implied = coverage row `artifact_sha256`; purpose = source :42 `spend claim` | **True** (the "verified by lane" act itself is historical — see §10) |
| LIMITATIONS karda entries 1-10 (:52-61) | each against source lines (full read) and authorities (KRD-15 list, authority :893-902, :947-953, :969-981) | **True**, citations accurate; entry 7's characterization qualified by O-3 |
| LIMITATIONS :57 net relation "strictly stronger — accepts nothing the source accepts and nothing it rejects" | my independent derivation (§1) | **True** |
| LIMITATIONS :61 "Syntax route not run (ask prohibits parsers/compilers; controller verifies)" | VERIFICATION.md :30-35 records the controller-run gate; my reproduction matches it byte-identical | **True**, consistent |
| LIMITATIONS :63 uncertainty "Fail-closed spelled as bare 0b result following the accepted CU-207/CU-017/CU-025/CU-040 precedents" | bare `0b` tails verified: CU-207:92, CU-017:57, CU-025:66, CU-040:90. Acceptance status at authoring time: only CU-017 was accepted (pilot-r1, `review-log.jsonl`); CU-207/025/040 are same-wave siblings whose w1-r1 ACCEPT verdicts issued concurrently with this review round | **Substance true; "accepted" modifier premature for 3 of 4 at writing time** — observation O-5, not a class-4 trigger |
| LIMITATIONS :63 "pebble's boundary type encoding was not independently verified" | I verified it this session: `packages/pebble/src/compiler/tir/program/stdScope/prelude/preludeTypesSrc.ts:220-229` — `ExtendedInteger { NegInf{} | Finite{n:int} | PosInf{} }`, `IntervalBoundary { boundary, isInclusive }` | Disclosure **honest**; consequence at O-3 |
| VERIFICATION.md karda (:30-35): command via `_build/install/default/bin/karda`, exit 1, state parse-rejected-route-prelock, diagnostic `karda syntax line 1, column 1-line 1, column 1: unexpected character` | my own run (§7) | **True — byte-identical reproduction**; not fake data |
| Header self-description (:14-93 mapping narrative) | against source + authorities line by line (§1, §2) | **True**, including its own deviation and gap disclosures |

No overstated fidelity claim (the artifact claims *less* acceptance than the
source — strictly stronger rejection — and says so), no missing limitation
found, no fabricated verification data. **No REJECT trigger.**

## 5. Class 5 — License/provenance: **FAIL — two blocking findings (C-1, C-2)**

Header field-by-field (artifact :1-12, template order per
`WORK-ORDER-TEMPLATE.md:100-112`, all twelve keys present):

| Field | Value | Ruling |
|---|---|---|
| `unit-id` :1 | `CU-211-pebble-linear-vesting` | ✓ = ask = directory = catalogue/units row |
| `corpus-row` :2 | `CC-0211` | ✓ = ask = `catalogue-map.jsonl` row `contract_id` |
| `source-repo` :3 | `HarmonicLabs/pebble` | ✓ = catalogue row |
| `source-commit` :4 | `9f1ee2edb7d8a9e12093146bf0757118ac957ae1` | ✓ = catalogue row = snapshot directory name prefix `9f1ee2edb7d8` |
| `source-path` :5 | `examples/linear-vesting/src/index.pebble` | ✓ file exists at that path under the pin (my read + shasum) |
| `source-sha256` :6 | `8e1eee76…cabf5` | ✓ = my `shasum -a 256` = catalogue `source_sha256` = ask |
| `license` :7 | `Apache-2.0` | ✓ = ask = catalogue row = snapshot `LICENSE` ("Apache License", hashed `c71d239d…`); A8 clean (no GPL/AGPL) |
| `purpose` :8 | `spending` | ✓ = source :42 `spend claim`; A9 preserved |
| `base-commit` :9 | `2c2700dcc…c36f` | ✓ = ask; resolves; ancestor of HEAD; = coverage row `baseline_pin` |
| `date` :10 | `2026-09-22` | ✗ **C-2** |
| `lane` :11 | `w1-cc-0211-karda` | ✗ **C-1** |
| `reviewer` :12 | `queued (a senior review is pending; you never self-accept)` | ✓ `queued` for a first-round artifact (KRD-19(1); the ask's rule); parenthetical = the accepted CU-029 pilot variant, wave-wide — observation O-1, no cell action |

### C-1 (class 5, blocking) — header lane id is CC-row-based and does not match the campaign's lane record

`CU-211-pebble-linear-vesting.karda:11` reads `/ lane: w1-cc-0211-karda`.
**Correction: replace with `/ lane: w1-cu-211-karda`.**

Authority: **KRD-19(2)** (`sections/karda.md` v1.1, committed `e7d9a30f7`
**2026-09-23 09:12:00 +0900** — before W1 authoring `6697c680e` **13:03:14
+0900**, both `git show -s` verified this session): "Lane ids are unit-based,
`wave-<unit-slug>-karda`, **matching coverage.jsonl**; the pilot's CC-row-based
`pilot-cc-NNNN-karda` header ids are retired (S-9)." Plan A1 (plan:271-273)
requires the *author lane id*. The campaign's lane record for this exact
artifact — `coverage.jsonl:149` (my read-only grep, §0 disclosure) — reads
`"lane": "w1-cu-211-karda"`. The header's `w1-cc-0211-karda` is CC-row-based
and disagrees. Wave context (disposition, not waiver): all W1 karda headers
carry the same `w1-cc-NNNN-karda` shape (my spot check: CU-001/021/022/025/026/
030/031/037/038/039/040), i.e. the token was wave-supplied; identical blocking
calls were made in `reviews/w1-r1/CU-061-…-karda` (F-1), `CU-089-…-karda`
(C-1), and `CU-164-…-cabol` (F-1, which verified this very unit's cabol sibling
carries `w1-cc-0211-cabol` vs coverage `w1-cu-211-cabol`). The ACCEPT-side
siblings (CU-042 O-1, CU-025 O-2, CU-164-karda O-3) treated it as a
controller-side wave-wide item — the split is recorded at O-6 for uniform
controller reconciliation.

### C-2 (class 5, blocking) — header date contradicts every campaign record of this artifact's translation date

`CU-211-pebble-linear-vesting.karda:10` reads `/ date: 2026-09-22`.
**Correction: replace with `/ date: 2026-09-23`.**

Authority: plan **A1** (:271-273) defines the field as the **translation
date**. It cannot be 2026-09-22, from evidence I verified myself this session:
the W1 wave did not exist before 2026-09-23 — the selection commit `d22c4a3d6`
is dated **2026-09-23 09:36:35 +0900** (`git show -s`), the style-guide v1.1
the header's conventions rest on was committed **2026-09-23 09:12:00 +0900**
(`e7d9a30f7`), and the artifact landed **2026-09-23 13:03:14 +0900**
(`6697c680e`). The campaign's own records for this field agree against the
header: `SOURCE.md:12` "**Translation date:** 2026-09-23" and `coverage.jsonl:149`
`"date": "2026-09-23"`. A timezone reading does not rescue the token: whatever
local clock a lane used, A1 gives the field one meaning and the campaign
records it once — an artifact header that contradicts the wave's own selection
timestamp and its two ledger companions is wrong header data. Identical facts
and call as CU-061 F-2 / CU-089 C-2; the ACCEPT-side charitable reading
(CU-164-karda O-2 "work-order-supplied … controller-level reconciliation") is
recorded at O-6.

**Both corrections are single-token comment-line edits on lines 10-11; the
file stays 124 lines, line 1 remains `/`, no policy byte changes, and the
logged line-1 parse diagnostic stays representative — but the controller must
re-run the mechanical gate on the corrected bytes and re-stamp coverage.jsonl
with the new artifact sha256 (A11).**

## 6. Class 6 — Parse evidence (A5/A6): **PASS** (blocking class, no finding)

VERIFICATION.md karda section (:30-35) records: command `dune exec karda --
check <artifact>` (executed via `_build/install/default/bin/karda`), exit **1**,
mechanical state **parse-rejected-route-prelock**, first diagnostic line
`karda syntax line 1, column 1-line 1, column 1: unexpected character` — the
exact state and diagnostic the ask names. My reproduction (§7, check 3): exit 1,
diagnostic **byte-identical**. Control run (check 4): the locked fixture itself
rejects with the identical diagnostic on the same binary — the rejection is the
pre-lock route's behavior toward the locked surface in general, exactly as
`HARNESS.md` §Baseline route evidence (:64-79) records for karda `check`
("exit 1, `karda syntax line 1, column 1: unexpected character`"), not an
artifact-specific defect. `check` is the correct route (`parse` is not a karda
subcommand — sections/karda.md verification note, :239-252). The coverage row
(:149) agrees with VERIFICATION.md on exit/diagnostic/state/sha. Failure logged
✓, reproduced ✓ → A5/A6 evidence complete.

**A6 determination — a6_confirmed: true.** (a) Every locked-surface form the
artifact uses is sanctioned by the locked fixture / Phase 8 authority / style
guide (§2 table, line by line; no unsanctioned construct anywhere — the
rejection does not stem from any artifact-specific form); (b) the parse failure
is reproduced by me and logged in VERIFICATION.md (§6). Rubric §5's two
conditions are both met; the artifact must **not** be weakened toward pre-lock
spelling to please the route (HARNESS.md :60-62).

## 7. Route reproduction (exact commands, this session, repo root `/Users/angerman/Projects/zw3rk/cabol`)

```
$ _build/install/default/bin/karda check examples/corpus-idiomatic/cardano-2026-08-29/CU-211-pebble-linear-vesting/CU-211-pebble-linear-vesting.karda
karda syntax line 1, column 1-line 1, column 1: unexpected character
EXIT=1

$ _build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda   # control
karda syntax line 1, column 1-line 1, column 1: unexpected character
FIXTURE_EXIT=1
```

Binary staleness check (no build run — ask's hard law): `_build/install/default/bin/karda`
→ symlink to `_build/default/src/karda/karda_main.exe`, exe mtime **Sep 14
08:45**; `git log -3 2c2700dcc… -- src/karda/` shows the last src/karda change
at-or-before the base pin is `2a52e488c` **2026-09-13 23:49:28 +0900** — the
binary post-dates every src/karda change in the pinned surface, so it is the
base-commit route, not a stale one. No missing/stale-executable finding arises.

## 8. Checks run (all executed in this session, in order)

1. `shasum -a 256` artifact + pinned corpus source → `bb00ba71d4801465eea614a5a098bccf773d7100ec58a848d0fb9b3c5aad0d4d` (= ask = coverage:149 `artifact_sha256`) and `8e1eee768bf3e6b310112175d29cb132aa22ec96dd376c0d776d40593e5cabf5` (= ask = catalogue row = artifact:6).
2. Full reads: artifact (124 lines), `index.pebble` (105 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/karda.md, locked fixture (16 lines), plan:260-305 (A1–A12), HARNESS.md:45-85, WORK-ORDER-TEMPLATE.md:95-125, W1-selection.md rows for CU-211 (:70, :86).
3. Parse gate: `_build/install/default/bin/karda check <artifact>` → exit 1, `karda syntax line 1, column 1-line 1, column 1: unexpected character` (byte-identical to VERIFICATION.md:35).
4. Control: `_build/install/default/bin/karda check test/family/locked_fc01/family_vesting_claim.karda` → exit 1, identical diagnostic.
5. Staleness: `ls -la` exe (Sep 14 08:45) + `git log -3 2c2700dcc… -- src/karda/` (last change `2a52e488c` Sep 13 23:49) → binary current for the pin.
6. `shasum -a 256` fixture → `ad279f33bf5df5fa4a8fd97e477d08b38c028fd400b7d17f97465d5a5d0b6153` = sections/karda.md:5 pin; `shasum -a 256` PHASE8-DESIGN-ACTIONS.html → `454ed2ab4878ebf5e6edb1e73569b82c27a71d0da2e6f287bc6e60cc370f9bf4` = sections/karda.md:8 `454ed2ab…f9bf4`.
7. Authority extractions (`sed -n` at 441-443, 893-902, 936-946, 947-953, 969-971, 977-981, 1267-1269): entry-selection rule, combinator ownership/purpose-at-call-site, require + 0b/1b semantics, installed two-field VestingDatumV1 module, unknown-key rejection + membership completeness, effective-validity-view semantics, frozen extension list — all as the artifact/style guide characterize them.
8. Git timeline: `git show -s` on `e7d9a30f7` (2026-09-23 09:12 +0900), `d22c4a3d6` (2026-09-23 09:36:35 +0900), `6697c680e` (2026-09-23 13:03:14 +0900), `2c2700dcc` (2026-09-18 20:58:26 +0900); `git merge-base --is-ancestor 2c2700dcc HEAD` → true; `git branch --show-current` → integration branch, not switched.
9. Read-only ledger greps (§0 disclosure): `coverage.jsonl` CU-211 rows (karda row :149 — lane `w1-cu-211-karda`, date 2026-09-23, sha/exit/diagnostic/state match VERIFICATION.md, review "queued (W1 round 1)"); `catalogue-map.jsonl`/`units.jsonl` CC-0211 rows (repo/commit/path/sha/license Apache-2.0/category/unit_id all match SOURCE.md); `review-log.jsonl` (no CU-211 row → round 1; pilot karda verdicts incl. `pilot-r1-CU-017…-karda ACCEPT`).
10. Precedent artifact reads: CU-207 karda (:45-52, :66, :69-92 — module-form sentence, bare `0b` :92), CU-017 karda (:26, :40-57 — bare `0b` :57), CU-025 karda (:50-66 — bare `0b` :66), CU-040 karda (:75-90 — bare `0b` :90), CU-154 karda (:108-111 — requires + `1b`), CU-204 karda (:50-70 — per-unit module-shape note), CU-164 karda (requires + trailing `0b`, per its review's :109/:116 citations); corpus-wide grep: only CU-164 and CU-211 combine `require[` with a bare `0b` tail.
11. Sibling review dossiers read: CU-164-cabol (F-1 lane finding + CU-211 cabol sibling token verified there), CU-089-karda (C-1/C-2 rulings; reliance note), CU-061-karda (header), CU-042-karda (O-1/O-2), CU-025-karda (O-1 reviewer token; check 23 — no filled W1 work order in repo), CU-204-karda (O-3 module reconciliation), CU-207-karda (A7 ruling), CU-154-karda + CU-164-karda (O-1 moot-dead-code ruling "not worth a revise cycle"; O-2/O-3 token observations; its :130 cites CU-211 karda:113 as in-wave `0b` precedent).
12. Hygiene greps on the artifact: `%` count 0; `//` count 0; non-ASCII (LC_ALL=C) none; pre-lock vocabulary (`on Tag:`, `plutus: v3`, `ctx:`, `$`, `select…by`, `0v`) none; `wc -l` = 124.
13. Pebble boundary encoding: `preludeTypesSrc.ts:220-234` in the pinned snapshot — `ExtendedInteger{NegInf|Finite{n}|PosInf}`, `IntervalBoundary{boundary,isInclusive}` (basis for O-3).
14. Snapshot `LICENSE` read (Apache License text; hashed for SHA256SUMS).
15. Fidelity derivations done by hand (§1): strict-`>` entailment under `claimed ≥ 0`; rung-(a)-alone unsoundness; net-relation direction; every artifact/LIMITATIONS source-line citation resolved against my full source read.

## 9. Non-blocking observations (no correction required; controller awareness)

- **O-1 — reviewer-token parenthetical.** Artifact:12 `queued (a senior review is pending; you never self-accept)` deviates from WORK-ORDER-TEMPLATE.md:122-123's literal `reviewer: queued` but matches the accepted CU-029 pilot variant and the wave-wide practice; CU-025-karda review O-1 disposition (controller reconciliation item, no cell action) adopted. Round-1 correctness unaffected (KRD-19(1); the ask's rule).
- **O-2 — module-shape reconciliation queued (integration).** The unit's five-field `VestingDatumV1` shape (artifact :82-93; fields beneficiary/start/end/total/claimed, tag 0, source order) must land in the schema registry at integration; the installed authority module is two-field (authority :947-953). Against the installed module the cell fails closed (unknown-key/arity rejection, authority :969) — consistent with the 0b posture, no unsound window. Same controller note as CU-204-karda O-3. Suggestion: a CU-204-style explicit divergence flag ("this unit's shape …") in the header sentence would state the delta as crisply as the sibling does; not required — the gap is already recorded (LIMITATIONS :59, header :89-93).
- **O-3 — open-bound deviation note rests on the source comment, not the type encoding (record-accuracy; moot for policy).** Artifact :50-54 and LIMITATIONS :58 record a deviation under which "the source rejects" open lower bounds while the locked view reads them at t+1. The lane disclosed it took this from the source's own comment (index.pebble:49-51, which glosses "open lower bound" as `-inf`) without verifying pebble's encoding (LIMITATIONS :63). I verified the encoding (`preludeTypesSrc.ts:220-229`): the `Finite{n}` destructure rejects only ±Inf; an *open finite* bound (`isInclusive=false`, `Finite{n}`) destructures fine and the source reads the raw `n`, ignoring `isInclusive`. So precisely: infinite bounds — source rejects, locked view rejects on access (artifact :42-44 says so) — no deviation; open finite bounds — source reads raw n, locked view reads n+1 — a 1 ms normalization difference, not a reject/read asymmetry. Either way the whole discussion is moot under the 0b tail (the artifact says so twice) and the recorded direction is conservative (over-disclosure). Suggested corrected sentence for the controller's integration-gate record pass (not a revise-lane requirement): replace "the source's comment states its destructure also rejects an OPEN lower bound … a class the source rejects and this leg would read" with "the source's comment (:49-51) states its destructure rejects open lower bounds; pebble's encoding (preludeTypesSrc.ts:220-229) shows the Finite destructure rejects only infinite bounds and reads an open finite bound's raw n ignoring isInclusive, while the locked view normalizes open t→t+1 — a 1 ms reading difference, moot under the fail-closed posture". The cardalog sibling's LIMITATIONS entry 7 carries the same characterization — wave-wide reconciliation item.
- **O-4 — live requires ahead of a constant reject.** The two requires (:104, :108) cannot alter acceptance (the :113 `0b` rejects everything); they document the expressible subset in executable form and give located reject messages. The accepted bare-`0b` precedents (CU-017/207/025/040) carry no requires; the only other requires+`0b` karda artifact in the corpus is CU-164, whose review ruled the identical dead-code nuance "wholly moot under the trailing `0b`. Not worth a revise cycle" (CU-164-karda O-1) and cited this artifact's :113 as in-wave precedent. The adabasic sibling's contrary house rule ("a REQUIRE before an unconditional REJECT is dead code and would dress reject-all up as partial policy") is an ABA-lane styling choice, not a karda rule, and the dressing risk is absent here: the header states three times that every spend is rejected (:76-80, :97-100, :109-113). No finding; recorded because the lane itself flagged the preference (LIMITATIONS :63).
- **O-5 — premature "accepted" precedent modifier.** LIMITATIONS :63 calls CU-207/CU-025/CU-040 "accepted" precedents; at W1 authoring time only CU-017 was accepted (pilot-r1). The substantive claim (those artifacts spell fail-closed as a bare `0b`) is true (verified :92/:66/:90), and all three have since been ACCEPTed in this same w1-r1 round, so the record is now corroborated; the 0b spelling is independently sanctioned by authority :938-941 and KRD-17(b) regardless. Not a class-4 trigger: no fidelity inflation, no fake verification data, no missing limitation.
- **O-6 — wave-wide token split (disposition context for C-1/C-2).** All 24 W1 units' headers carry the same `w1-cc-NNNN-<lang>` / `2026-09-22` tokens while coverage.jsonl carries `w1-cu-NNN-<lang>` / `2026-09-23`; the no-filled-work-order fact (CU-025 review check 23; my grep for `w1-cc-0211` outside artifacts/reviews → no hits) means the "ask pinned the tokens" mitigation is not verifiable in-repo. w1-r1 sibling reviews are split: REVISE-side CU-061 (F-1/F-2), CU-089 (C-1/C-2), CU-164-cabol (F-1); ACCEPT-side CU-025/CU-030/CU-042/CU-117/CU-144/CU-204/CU-207 (observations). I side with the REVISE disposition because rubric §2 makes ACCEPT require zero findings in all six classes, class 5 is defined as "missing or wrong header data", and both tokens are objectively contradicted by the committed authority (KRD-19(2), plan A1) and the campaign's own records which I verified directly. To avoid burning 24 per-artifact revise rounds on one systemic token defect, the controller may prefer a single wave-wide header-correction pass (same two-token edit everywhere, gate re-run, coverage re-stamp) — that is a controller scheduling choice; this cell's corrections stand as written.

## 10. What I did NOT check (honest scope limits)

- **UPLC compilation / runtime behavior.** No post-lock karda compiler exists at the base pin; `0b`-rejects semantics are taken from the authority text (:938-941) and the combinator contract, not from execution. Nothing was compiled or run beyond the two `karda check` invocations (§7).
- **"Provenance verified by lane: yes"** (SOURCE.md:39) — a historical lane act, not retro-verifiable; consistent with my independent hash verification, credited no further.
- **The filled W1 work order** — not in the repo; claims that it pinned the lane/date/reviewer tokens (LIMITATIONS cardalog :46, sibling reviews) could not be tested against the document itself.
- **`campaign.lock.json`** — not read (base pin corroborated by the ask, the coverage row, and WORK-ORDER-TEMPLATE.md:117-119 instead).
- **The other four language siblings of this unit** (.abas/.cabol/.clog/.pascard) — out of scope except where cited as cross-references; their reviews are separate cells.
- **Pebble off-chain drivers / other pebble packages** beyond `preludeTypesSrc.ts:220-234` — the on-chain source of record is `index.pebble` alone (catalogue row), and the datum tag/field grounding comes from the source's own `state Vesting` declaration (:34-39), not from off-chain code.
- **Post-review controller actions** (gate re-run on corrected bytes, coverage re-stamp, review-log entry, wave-wide reconciliation) — flagged in C-1/C-2/O-6, not performable from this seat.
- No `dune build` / `make` was run at any point (ask hard law); no corpus code was executed; no file outside this dossier was written.

## 11. Verdict block

- **verdict: REVISE** (rubric §2: class-5 findings exist; C-1/C-2 are exact single-token corrections with cited authority; round 1 of ≤2 — the revise goes to a **fresh** lane with these notes attached, original lane never resumed, plan L-5).
- **a6_confirmed: true** (§6: every locked-surface form authority-sanctioned, §2 table; parse failure reproduced by me and logged, §7/§6; rubric §5 conditions (a)+(b) both met).
- On corrected records the artifact is **accepted-pending-route** quality: fidelity (§1), surface legality (§2), idiomaticity (§3), honesty (§4) and parse evidence (§6) carry zero findings; the two corrections change no policy byte.
- Controller recording path after the revise round verifies: coverage state `accepted-pending-route` (A11), verdict + review id in `review-log.jsonl` (A12), re-run mechanical gate on corrected bytes, re-stamp artifact sha256.
