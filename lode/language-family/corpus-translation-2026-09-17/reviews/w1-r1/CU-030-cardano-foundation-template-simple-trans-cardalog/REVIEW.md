# REVIEW — CU-030-cardano-foundation-template-simple-trans × cardalog (W1 round 1)

**VERDICT: REVISE** (round 1 of max 2, rubric §4) — **a6_confirmed: true**
Blocking corrections: **R-1** (CLG-17 net-acceptance-relation mislabel — artifact header
and LIMITATIONS cardalog section), **R-2** (CLG-12 directive-forms note missing from
LIMITATIONS cardalog section). Controller-side, NOT lane corrections and not counted in
the verdict: **N-1** (lane-id scheme vs coverage.jsonl — S-9-class recurrence, integration
gate), **N-2** (translation-date token inconsistency across the unit's own records).
Had only N-1/N-2 existed, the verdict would have been ACCEPT (accepted-pending-route).

## 0. Reviewer identity and scope

- Reviewer: qwen3.8-max (`qwen-alibaba-model-studio-intl/qwen3.8-max`), fresh context,
  reasoning xhigh; senior-reviewer spawn, never the author lane (plan L-5/I-6).
- Identity date pinned by the ask: 2026-09-22. (Session executed while the repo clock
  read 2026-09-23 local +0900 — recorded for honesty; see N-2 for the campaign-wide
  date-token ambiguity this mirrors.)
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (matches
  `corpus-idiomatic/cardano-2026-08-29/campaign.lock.json` `campaign_base_commit`, read
  this session). Repo HEAD at review time: `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b`,
  branch `integration/corpus-idiomatic-translation-20260917` (`git rev-parse HEAD`).
- Cell under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.clog`
  sha256 `936bd47a52181a876c88341a29b494fbc8e6adc365b4bf76e9f3bca2aa00f75f`
  (recomputed this session — matches the ask and the coverage.jsonl row).
- Corpus row CC-0030 (Cardano Foundation template — Simple transfer (Scalus)),
  Transfer / payment, license MIT (`catalogue-map.jsonl` CC-0030 row, read this session:
  repo `cardano-foundation/cardano-templates`, commit
  `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`, path
  `simple-transfer/fullstack/scalus/SimpleTransferValidator.scala`, source_sha256
  `69b507f8…abecc` — all matching artifact header :3-7 and SOURCE.md).
- Bias control: the translator's self-report was not requested, not reconstructed, and
  is not in the repo. SOURCE.md / LIMITATIONS.md were treated as controller-assembled
  claims: every testable claim was audited against the artifact, the source, the
  authorities and the ledgers; none was credited as proof.
- Writes this session: only this REVIEW.md and the sibling SHA256SUMS (dossier dir
  created with `mkdir -p`). No ledger, artifact, unit doc, src/, test/, examples/, or
  migration-dossier file was written. No `dune build` / `make` was run. No corpus code
  was executed.

## 1. Six-class score summary

| # | Class (blocking except 3) | Score | Where |
|---|---|---|---|
| 1 | Fidelity | **PASS** (with R-1 riding at the class-1/4 boundary, pilot-r1 CU-017-cardalog F-2 classification) | §3, §6 |
| 2 | Surface legality | **PASS** — every non-comment form authority-sanctioned (§5 inventory); R-2 is a documentation duty of a sanction rule (CLG-12), not unsanctioned syntax | §5 |
| 3 | Idiomaticity | **PASS** — no class-3 rewrite suggestions needed | §5.3 |
| 4 | Honesty | **PASS — no REJECT trigger** (verification data real and byte-reproduced; no missing limitation entries for dropped conjuncts; no overstated fidelity claim; R-1/R-2 are accuracy/completeness corrections, classified per pilot-r1 precedent §6 "Why this is not a class-4 REJECT") | §4 |
| 5 | License/provenance | **PASS** with N-1/N-2 recorded (controller-side; A1 fields all present; sha256 chain independently verified; MIT consistent; `reviewer: queued` correct for round 1 per CLG-19(1) and the ask) | §7 |
| 6 | Parse evidence | **PASS** — VERIFICATION.md cardalog entry matches my independent reproduction byte-for-byte | §8 |

## 2. Verdict rationale (rubric §2)

ACCEPT requires zero findings in all six classes. R-1 and R-2 are findings with exact,
bounded corrections, so the verdict is REVISE; the revise goes to a **new** lane with
§9 attached (rubric §4). No honesty finding reaches REJECT grade (§4 below): the
mislabel in R-1 runs *against* the artifact's own interest in the safety-relevant
direction on the Deposit leg (it declares the artifact more permissive than it is),
the fail-open Withdraw dimensions are fully disclosed with source lines, and the
recorded verification is real. No fabricated evidence was found anywhere in the cell.

## 3. Fidelity (class 1) — PASS

Source read IN FULL this session (101 lines) at
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/simple-transfer/fullstack/scalus/SimpleTransferValidator.scala`,
sha256 recomputed: `69b507f8f2aafa1df03bd61d875a6f968f5753b22e7150cf166b9b91f19abecc` —
matches the ask, artifact header :6, SOURCE.md :9, and the catalogue row.

Purpose (A9): the source is a V3 spending validator (`inline override def spend`,
source:42-47); artifact header :8 `% purpose: spending`; the head states it
structurally via `spending_script(_TxOutRef, just(...))` (artifact:126-127). Purpose
preserved, never swapped.

Full policy-element trace (source line → artifact treatment → record). Artifact line
numbers are `.clog`, record numbers are the unit's LIMITATIONS.md cardalog section
(:39-50) unless noted:

| Source element (SimpleTransferValidator.scala) | Treatment | Record |
|---|---|---|
| spend-only purpose gate (:42-47) | `spending_script/2` head; any other purpose = ordinary clause failure (:126-127) | header :27-29; CLG-03/LD-D1 |
| `datum.getOrFail("Datum not found")` (:48) | `just/1` head slot; a Nothing datum fails the head (:127) | header :29-31 |
| `Parties(owner, recipient)` (:12-16, decoded :49) | `parties(_Owner, Recipient)` in source field order (:127) | header :17-23; LIMITATIONS :46 |
| `tx.findOwnInputOrFail(ownRef).resolved` (:50) | the spending head's `_TxOutRef` is that input, schema-checked completely | header :31-34 (LD-D1, CLG-05) |
| own inputs/outputs by credential (:51-53) | gap: no own-input/output-by-credential relation exists on the locked surface | header :45-51; LIMITATIONS :44 (CU-017 record — verified: CU-017.clog:76-78 says exactly this) |
| `balance = contract.value` (:54) | gap: no own-input value relation; all Value arithmetic/equality unmapped | header :49-51; LIMITATIONS :45 |
| exactly-one own input (:57) | gap recorded, not approximated | header :45-46; LIMITATIONS :44 |
| at-most-one own output (:58-61) | gap recorded | header :45-46; LIMITATIONS :44 |
| Deposit: `tx.isSignedBy(owner)` (:65) | expressible, but leg takes CLG-17(b) fail-closed: tag fact `deposit_tag(0)` kept (:114), no `selected_deposit` clause, no entry clause — always rejects | header :53-65; LIMITATIONS :42 |
| Deposit: `amount.isPositive` (:66) | gap (payload unreadable) | header :55-56; LIMITATIONS :41,:43 |
| Deposit: exactly-one own output (:68-71) | gap | header :56-57; LIMITATIONS :44 |
| Deposit: `contractOutput.value === balance + amount` (:73-76) | gap | header :57-58; LIMITATIONS :43 |
| Deposit: output-datum preservation (:77-78) | gap | header :58-59; LIMITATIONS :43 |
| Withdraw: `tx.isSignedBy(recipient)` (:80) | `tx_signer(TxInfo, Recipient)` (:130), imported relation, `traversal_bound` declared (:99) | header :67-69; CLG-06 |
| Withdraw: `withdraw.isPositive` (:81) | gap; fail-open dimension recorded | header :70-71; LIMITATIONS :43 |
| Withdraw: three-way balance split whole/partial/exceeds (:82-98) | gap; fail-open dimension recorded | header :71-73; LIMITATIONS :43 |
| Withdraw: continuing-output value equality (:92-95) | gap | header :73-74; LIMITATIONS :43 |
| Withdraw: output-datum preservation (:96-97) | gap | header :74; LIMITATIONS :43 |
| redeemer `Action` = Deposit/Withdraw, both payload `amount: Value` (:19-21) | tag-only read: `deposit_tag(0). withdraw_tag(1).` (:114-115), `selected_withdraw/1` over `tx_redeemer_constr` (:117); Constr numbering derivation basis (Scalus declaration order) disclosed as reasoning, not fact | header :36-43; LIMITATIONS :41,:47,:50 |
| error strings (:57-98) | diagnostics with no on-chain counterpart; rejection = ordinary clause failure in both | header :80-83 |
| no validity-interval constraint | none added | header :88-89 |

Every policy-bearing literal, branch, operator and state transition of the source is
either traceable in the artifact or recorded with its source line — no silent
simplification found. Posture judgment audited independently:

- **Deposit leg, CLG-17(b) fail-closed — justified.** Rung (a) (accept on owner
  signature alone) would let the owner consume the contract input without recreating
  `balance + amount` — a drain the source never allows, harming the recipient who
  signs nothing. That meets CLG-17(b)'s condition ("accepting would authorize
  unverified state transitions"). Precedents verified in accepted/recorded artifacts:
  CU-017 RecipientDeposit leg (accepted-pending-route, pilot round 2; tag fact kept,
  no clause selects it — CU-017.clog:52,:59-64) and CU-022 Reveal leg (CU-022.clog:59-63).
  The artifact's own reasoning (header :60-65) is sound.
- **Withdraw leg, CLG-17(a) expressible subset — justified.** The source's withdraw-all
  arm (:82-84) already grants the recipient an unconditional full drain to any
  destination, so accepting on recipient signature + tag grants no new spending power
  over destination or amount; the dropped conjuncts bound rate/bookkeeping only. I
  re-derived this bound from the source body (per-input validator execution; each
  execution requires the recipient named in *that* input's datum): no spend of
  contract funds to a non-entitled party becomes possible. Header :75-80 states it.
- **Sibling-posture deviation disclosed** (pascard kept both legs signature-only):
  LIMITATIONS :48 and :50 record the split and route the unit-story reconciliation to
  the controller per CLG-18 — correctly not this reviewer's call to force.
- **Dual-purpose**: n/a — single-purpose spending source; nothing swapped.

The one fidelity-record defect is the summary label of the net acceptance relation
(R-1, §9): the per-leg *descriptions* in header :85-89 and LIMITATIONS :42-43,:48 are
accurate; only the aggregated label contradicts CLG-17's pinned vocabulary.

## 4. Honesty (class 4) — PASS, no REJECT trigger

Audited claims (none credited as proof; each re-verified against reality):

- VERIFICATION.md cardalog entry: reproduced byte-for-byte this session (§8). Real.
- Header citation audit: every source-line citation in the artifact header (:17-89)
  and in LIMITATIONS cardalog (:41-48) was checked against the source file — all
  accurate (table §3). No invented or shifted citations found.
- Precedent claims in the header verified live: CU-112/CU-017/CU-022 key-hash typing
  (CU-112.clog:32-35 "typed by the datum schema as a payment key hash — it is only
  ever compared against signatories, as CU-041/CU-017 type their key-hash bytes";
  CU-017.clog:27-29; CU-022.clog:73-75); `<datum>_v1` sibling convention
  (`config_v1` CU-022.clog:81, `escrow_datum_v1` CU-017.clog:16); CU-017 own-input/
  own-output record (CU-017.clog:76-78); CU-022 Reveal fail-closed precedent
  (CU-022.clog:59-63). CU-017.clog and CU-112.clog sha256s still match the values
  recorded in pilot-t17 SHA256SUMS (`a6b71a00…`, `3616bdc5…` — recomputed), so the
  cited precedents are the reviewed/accepted texts, unmutated.
- LIMITATIONS entries exist for every dropped conjunct with source lines (A10, A2) —
  nothing missing at the per-condition granularity. The two record defects found are
  R-1 (mislabeled aggregate net relation) and R-2 (CLG-12 supplemental-forms note
  omitted). Classification per pilot-r1 CU-017-cardalog REVIEW.md:133 ("Why this is
  not a class-4 REJECT": verification data real and reproduced; no limitation missing
  at condition granularity; no fidelity overstatement in the self-serving direction) —
  the same analysis applies here verbatim, and the mislabel direction on the Deposit
  leg *understates* the artifact's strictness rather than overstating its fidelity.
  Blocking-class documentation corrections, REVISE-grade, riding together.
- Constr-ordering claim (Deposit=0, Withdraw=1): not mechanically verifiable without
  executing Scalus (barred); LIMITATIONS :50 honestly discloses it rests on Scalus
  declaration-order derivation plus CU-022 precedent, "not an explicit source
  statement". Source :19-21 does declare Deposit before Withdraw. Honest disclosure;
  no fabrication.
- "Provenance verified by lane: yes" (SOURCE.md :33): independently true — I verified
  the full chain myself (§7).

## 5. Surface legality (class 2) — PASS; idiomaticity (class 3) — PASS

### 5.1 Authorities used

- Locked fixture `test/family/locked_fc01/family_vesting_claim.clog` — sha256
  recomputed `a806be07e029c462d1c6e7690651a022642d1d9eb71cdf0636053ea6f3e22ff5`,
  matching the style-guide citation (cardalog.md:7) and `manifest.json:21` — fixture
  unmutated.
- Phase 8 authority `PHASE8-DESIGN-ACTIONS.html` (sha256 `454ed2ab…` matches
  `manifest.json:3` `authority_sha256`), sections fc01-cardalog / LD-D1–LD-D4 /
  coverage, read via text extraction this session.
- Style guide `sections/cardalog.md` (CLG-01…CLG-19), HARNESS.md route baseline.
- Pre-lock idiom exemplars FC05/FC06 `dispatch.clog` (read in full).
- Accepted-precedent artifacts CU-017 (accepted-pending-route, pilot r2 — review-log
  row read), CU-112/CU-201 pilot-r2 rows, CU-022 (W1 sibling, read for cited
  precedent only).

### 5.2 Form-by-form sanction inventory (all 27 non-comment lines)

Complete inventory of every non-comment form in the artifact (extracted by
`grep -vn "^%"` this session; nothing outside this list exists in the file):

| Artifact line(s) | Form | Sanction |
|---|---|---|
| :93 | `:- module(cu030_cardano_foundation_template_simple_trans, [simple_transfer/1]).` | fixture:1 (module/2 with bracket export list; name = unit lowercase snake identifier, CLG-02, matching CU-017/CU-022 pattern) |
| :94 | `:- use_module(cardano_plutus_v3).` | fixture:2; CLG-02 |
| :95 | `:- use_module(parties_v1).` | fixture:3 pattern (`<datum>_v1` module); non-resolvable-at-base status disclosed per CLG-15 final row (cardalog.md:343) and LIMITATIONS :46 |
| :97 | `:- plutus(v3).` | fixture:5 |
| :98 | `:- export_validator(simple_transfer/1).` | fixture:6; LD-D1 entry contract; CLG-03 |
| :99 | `:- traversal_bound(tx_signer/2, signatories_of(1)).` | fixture:7 verbatim; bound is *used* (tx_signer called :130), so no LD-D2 unused-bound error |
| :104-112 | `:- predicate/1`, `:- argument/3` (types `integer`, modes `in`/`out`), `:- determinism/2` (`semidet`) for `deposit_tag/1`, `withdraw_tag/1`, `selected_withdraw/1` | LD-D3 authority-sanctioned Prolog-shaped directive forms (authority extraction lines 1140-1147); `integer` type + exact mode/determinism combinations match accepted CU-017.clog:36-50 and pre-lock FC05 `dispatch.clog:5-13` declarations; CLG-12 — but see R-2 (LIMITATIONS note duty) |
| :114-115 | `deposit_tag(0).` / `withdraw_tag(1).` | CLG-08 tag facts, FC05 `dispatch.clog:17-18` form; unselected tag fact kept per CLG-17 reject-all ladder (CU-017 RecipientDeposit precedent, codified at cardalog.md:402-403) |
| :117 | `selected_withdraw(Action) :- tx_redeemer_constr(Action), withdraw_tag(Action).` | CLG-08 dispatch form, FC05 `dispatch.clog:20-21` / FC06 `dispatch.clog:21-22` / CU-017.clog:56-57 / CU-022.clog:103 exactly; `tx_redeemer_constr` pre-lock-attested-only status disclosed (CLG-15 redeemer-pattern row, cardalog.md:342; LIMITATIONS :47) |
| :122-128 | entry clause head `simple_transfer(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(parties(_Owner, Recipient)))))` | fixture:10-17 nested-head form verbatim in layout; schema arities context 0/3, Spending 1/2, Just 0/1, datum 0/2 (LD-D1); named underscore ignores `_Redeemer`/`_TxOutRef` per CLG-05/LD-D1 (authority extraction 1088-1097); `_Owner` is a genuinely unused datum field (Deposit leg has no clause), same pattern as accepted CU-017 `_InitiatorAssets`/`_Recipient` and CU-022 `_Receiver`/`_Image`; datum fields bind as variables, no invented accessors (CLG-04) |
| :129-130 | body `selected_withdraw(Action), tx_signer(TxInfo, Recipient).` | comma conjunction (fixture:18; authority "CardaLog keeps Prolog clause syntax"); imported `tx_signer/2` not re-declared locally (CLG-06/LD-D3 "A contract does not repeat them"); Recipient ground from head before the signer test — no unbound-input or arithmetic-before-ground error class |

Negative checks (all clean): no cut `!`, no `->`, no `;`, no `once/1`/`findall/3`/
`forall/2`/`bagof`/`setof`, no negation, no assert/retract/dynamic/meta-call, no
aggregates, no inline schema declarations, no dossier-draft validator headers, no
Mercury `pred … is ….` declaration lines, no clock reads, no free-atom identities, no
numeric traversal caps (scan over non-comment lines this session: zero hits). No
cross-language leakage (no PasCard/BASIC/COBOL/q spellings). No embedded UPLC, no
pseudo-imports beyond the sanctioned schema/datum module pattern (A7). Comment syntax
is `%`-only, one line per comment (CLG-01; 97 `%` lines counted).

The rejection the route produces is at :93:59 — the `[` of the module export list, the
locked fixture's own form (fixture:1; HARNESS.md baseline: the locked fixture itself
exits 1 with `CLOG-LC2-E-PARSE … 1:33 invalid character '['`, HARNESS.md:74). The
rejection therefore stems from a fixture-attested locked form, not from unsanctioned
syntax (rubric §5).

### 5.3 Idiomaticity (class 3) — PASS

Reads as the canonical family shape: fixture directive skeleton and entry-head layout;
FC05/FC06 tag-dispatch idiom; CU-017/CU-022-style header narration with per-line
source citations and the fixture:9 closing sentence ("The head exposes the complete
outer V3 path used by this validator.", artifact:91); snake_case policy-descriptive
names (`simple_transfer/1`, `selected_withdraw/1`), uppercase meaningful variables,
`name/arity` indicators (CLG-14). No non-idiomatic-but-legal constructs requiring
rewrite suggestions.

## 6. R-1 — blocking correction: net-acceptance-relation mislabel (CLG-17)

**Evidence.** Artifact header :85-89:

```
% Net acceptance relation: weaker than the source - the Deposit leg
% rejects where the source conditionally accepts (fail-closed), and the
% Withdraw leg accepts a superset of the source's withdraw acceptances
% (fail-open on the recorded dimensions above). The source has no
% validity-interval constraint; none is added.
```

LIMITATIONS.md cardalog :48: "… net acceptance weaker than the source on both legs
(stated in the header)."

**Why it is wrong.** CLG-17 (cardalog.md:404-411) pins the vocabulary: *weaker* =
artifact accepts a superset of source acceptances; *stronger* = subset; mixed =
"neither weaker nor stronger", and names this language's CU-017 entry as the pilot's
model sentence — forced in by pilot round-1 review F-2/C3 after a false posture label
(pilot-t17 REVIEW.md:260-261, :391; pilot-r1 CU-017-cardalog REVIEW.md:169). The
accepted model (CU-017 LIMITATIONS.md:48) reads: "neither weaker nor stronger than the
source … Rejects where the source conditionally accepts: … Accepts where the source
rejects: …". CU-030 is the same mixed case: the Deposit leg accepts *nothing* where
the source conditionally accepts (strictly **stronger** on that leg), and the Withdraw
leg accepts a superset (**weaker** on that leg). The acceptance sets are incomparable;
"weaker than the source" — and "weaker … on both legs" — contradict the artifact's own
adjacent per-leg descriptions and the pinned convention. The same campaign vocabulary
is confirmed by the sibling sections' correct uses (cabol :29 "reject-all … strictly
stronger"; pascard :76 "strictly WEAKER … accepts a superset"; karda :62 "strictly
stronger").

**Exact corrections (revise lane).**

1. Artifact header :85-89 — replace the first sentence's label, keeping the accurate
   per-leg text:

```
% Net acceptance relation: neither weaker nor stronger than the source -
% stronger on the Deposit leg, which rejects where the source
% conditionally accepts (fail-closed), and weaker on the Withdraw leg,
% which accepts a superset of the source's withdraw acceptances
% (fail-open on the recorded dimensions above). The source has no
% validity-interval constraint; none is added.
```

2. LIMITATIONS.md cardalog :48 — replace "net acceptance weaker than the source on
   both legs (stated in the header)" with: "net acceptance neither weaker nor stronger
   than the source — stronger on the Deposit leg (rejects where the source
   conditionally accepts), weaker on the Withdraw leg (accepts a superset of the
   source's withdraw acceptances) (stated in the header)".

No other text of either sentence changes; the leg-direction statements, gap lists and
witness dimensions are already accurate and must be preserved verbatim.

**Systemic flag for the controller (not this cell's correction).** W1 sibling
CU-022 cardalog header :64-67 carries the same label pattern ("Net acceptance
relation: weaker than the source - the Reveal leg rejects where the source
conditionally accepts; the Timeout leg is exact except for … stricter") where every
leg is stronger-or-exact — under the pinned vocabulary that artifact's net relation is
*stronger*. Whoever sweeps R-1 should sweep the W1 cardalog cells for the same label
defect (the authoring lanes appear to have used "weaker" in a fidelity sense, not the
CLG-17 acceptance-set sense).

## 7. License/provenance (class 5) — PASS, with N-1/N-2 recorded controller-side

A1 header block (artifact :1-12) complete: unit-id, corpus-row CC-0030, source-repo,
source-commit, source-path, source-sha256, license MIT, purpose spending, base-commit
(= campaign.lock.json value), date, lane, `reviewer: queued`. `queued` is correct for
W1 round 1 (CLG-19(1): filled only by the controller after ACCEPT; the ask confirms:
reviewer-id suffix only on already-reviewed artifacts — this one is not). A8: MIT per
catalogue row CC-0030 — no GPL/AGPL issue. Provenance chain verified independently
this session: local pinned file sha256 = catalogue `source_sha256` = header :6 =
SOURCE.md :9. SOURCE.md row/repo/pin/path/license/base-commit all match the catalogue
row and campaign lock.

**N-1 — lane-id scheme mismatch (non-blocking, controller-side, S-9 class).**
Artifact :11 `% lane: w1-cc-0030-cardalog` (CC-row-based) vs coverage.jsonl CU-030
cardalog row `"lane": "w1-cu-030-cardalog"` (unit-based). CLG-19(2)
(cardalog.md:431-433) requires unit-based ids matching coverage.jsonl and retires
CC-row-based header ids (S-9). The mismatch is systemic across W1 (survey this
session: CU-030/117/144/154/164/204/207/208/211 `.clog` headers all `w1-cc-NNNN-cardalog`;
all coverage rows `w1-cu-NNN-cardalog`), consistent with a work-order-pinned token
(the pascard lane-uncertainty note in this unit's LIMITATIONS :79 says "the ask-pinned
token"; the work-order texts are not in the repo, so the pinning claim is unaudited
and credited as nothing). Disposition follows the campaign's own precedent: pilot-t17
S-9 (REVIEW.md:424-427) ruled this exact mismatch class "verified as real, keep it at
the integration gate" — a controller reconciliation, not a per-artifact revise; a
revise lane here would face contradictory instructions (work-order token vs style
guide vs ledger shape, and CLG-19(2)'s literal `wave-<unit-slug>` form matches
neither). Not counted in the verdict.

**N-2 — translation-date inconsistency (non-blocking, controller-side).**
Artifact :10 `% date: 2026-09-22` vs SOURCE.md :12 "Translation date: 2026-09-23" vs
coverage.jsonl row `"date": "2026-09-23"`. Git: W1 selection commit `d22c4a3d6`
2026-09-23 09:36 +0900 predates authoring (commit `6697c680e` 13:03 +0900; file mtime
Sep 23 10:26), so W1 authoring happened after the selection; in behind-UTC local
timezones the same instants still read as 2026-09-22 (09:36 +0900 = 20:36 EDT Sep 22),
which plausibly explains the token. All 34 `.clog` artifacts (pilot + W1) carry
`date: 2026-09-22` — a pinned campaign token, not a per-lane fabrication. The
license/provenance-integrity fields (license, repo, pin, path, sha256, base commit)
are all verified correct, so A1/A8 substance is intact. Disposition: controller
normalizes the date token (or records the timezone convention) at the integration
gate, campaign-wide. Not counted in the verdict.

## 8. Parse evidence (class 6) — PASS; A6 determination

Command run this session from `/Users/angerman/Projects/zw3rk/cabol` (exactly the
command the ask names):

```
_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.clog; echo "EXIT: $?"
```

Output (complete):

```
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.clog:93:59-93:59: invalid character '['
EXIT: 1
```

- Matches VERIFICATION.md's cardalog entry byte-for-byte (command route
  `dune exec cardalog -- check` executed via the same installed binary, exit 1,
  mechanical state `parse-rejected-route-prelock`, identical diagnostic) and the
  ask's quoted first diagnostic line. No stale/missing executable — the binary ran.
- Column check: artifact line 93 is the `:- module(…)` directive; column 59 is the `[`
  of the export list (counted this session) — the locked fixture's own rejected form
  (HARNESS.md:74 baseline: fixture exits 1 with `invalid character '['` at 1:33, the
  same construct). The mechanical state label is correct per HARNESS.md's
  surface-baseline caveat.
- coverage.jsonl CU-030 cardalog row (read-only) carries the same exit/diagnostic and
  `artifact_sha256` = my recomputed value — the ledger, the unit doc and my
  reproduction agree.

**A6 (rubric §5): CONFIRMED — a6_confirmed: true.**
(a) Every locked-surface form the artifact uses is sanctioned by the locked fixture /
Phase 8 authority / style guide / accepted precedent — full inventory §5.2; the
rejection stems from the fixture-attested module export-list bracket, not from any
unsanctioned construct. Forms beyond :93 were never exercised by the route (it stops
at the first diagnostic), so their sanction rests on the §5.2 analysis, not on route
behavior — as the ask directs, A3 was judged by sanction, not by route acceptance.
(b) The parse failure is reproduced this session and logged in VERIFICATION.md.
With verdict REVISE, this confirmation attaches to the artifact as reviewed
(sha `936bd47a…`); a revised artifact re-runs the mechanical gate and re-earns it.

## 9. Corrections for the fresh revise lane (rubric §4 — attach this section)

1. **R-1 (blocking):** apply the two exact replacements in §6 (artifact header :85-89
   first sentence; LIMITATIONS.md cardalog :48 clause). Change nothing else in either
   sentence; the per-leg directions, gap lists and fail-open dimensions are correct
   and must survive verbatim.
2. **R-2 (blocking):** add one bullet to the LIMITATIONS.md cardalog section (after
   the `tx_redeemer_constr/1` bullet :47), mirroring the accepted CU-017 wording
   (CU-017 LIMITATIONS.md:40 end):
   "- The CLG-12 `predicate/argument/determinism` directive forms used for
   `deposit_tag/1`, `withdraw_tag/1` and `selected_withdraw/1` are authority-sanctioned
   supplemental forms (LD-D3), not fixture-attested."
   Basis: cardalog.md:292-294 — "No canonical `.clog` uses the directive forms yet
   (repo grep) — they are authority-sanctioned supplemental forms, not
   fixture-attested; note that in `LIMITATIONS.md` when used." The forms themselves
   are correct and must NOT be removed or re-spelled (LD-D3; accepted CU-017
   precedent).
3. The revise lane must NOT otherwise touch the artifact: no weakening to satisfy the
   pre-lock route (rubric §5; cardalog.md:29-31), no lane-id or date-token edits
   (N-1/N-2 are controller-owned at the integration gate — editing them in a revise
   would collide with the work-order pins).
4. After the revise, the controller re-runs the mechanical gate (new sha, expected
   same `parse-rejected-route-prelock` diagnostic at the shifted line of the `:-
   module(` directive) and re-verifies A6 at the wave integration gate.

## 10. Checks run this session (all executed by me, in this order)

1. `shasum -a 256 <artifact.clog>` → `936bd47a52181a876c88341a29b494fbc8e6adc365b4bf76e9f3bca2aa00f75f` ✓ matches ask.
2. `ls -la <unit dir>` → artifact + 4 sibling-language artifacts + SOURCE/LIMITATIONS/VERIFICATION present.
3. `shasum -a 256 <corpus SimpleTransferValidator.scala>` → `69b507f8f2aafa1df03bd61d875a6f968f5753b22e7150cf166b9b91f19abecc` ✓ matches ask/header/SOURCE.md/catalogue.
4. `mkdir -p <dossier>`; `git rev-parse HEAD` → `6697c680e65ac1ad1fc9e07f8cec6a6e74d1aa3b`.
5. Read in full: artifact .clog (131 lines), source .scala (101 lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cardalog.md, locked fixture family_vesting_claim.clog, FC05 dispatch.clog, FC06 dispatch.clog, HARNESS.md route+baseline sections, Phase 8 authority (text-extracted: CardaLog actions, LD-D1–LD-D4, coverage statements), CU-017.clog (full), CU-022.clog (full), CU-112.clog header, CU-017 LIMITATIONS cardalog section.
6. `_build/install/default/bin/cardalog check <artifact.clog>; echo "EXIT: $?"` → exit 1, diagnostic byte-identical to VERIFICATION.md (§8). **This is the ask-named check, run at the named scale (the single cell artifact).**
7. `shasum -a 256 test/family/locked_fc01/family_vesting_claim.clog` → `a806be07…` ✓ matches cardalog.md:7 and manifest.json:21.
8. `grep` of campaign.lock.json (base commit ✓), catalogue-map.jsonl CC-0030 row (license MIT, repo/commit/path/sha ✓), coverage.jsonl CU-030 rows (all five; cardalog lane/date/diagnostic/sha ✓), review-log.jsonl (80 entries; 0 w1-r1 entries at review time; pilot-r2 CU-017-cardalog row: accepted-pending-route, a6_confirmed true).
9. Precedent-integrity: `shasum -a 256` on CU-017.clog and CU-112.clog → match pilot-t17 SHA256SUMS records (precedents unmutated).
10. Read pilot-t17 REVIEW.md (S-2 :385-393, S-9 :424-427, §5 :260-261) and pilot-r1 CU-017-cardalog REVIEW.md (F-2/C3 :169, REJECT-classification :133, verdict line :232).
11. Forbidden-construct scan over artifact non-comment lines (`->`, `;`, `!`, `\+`, `not(`, `once(`, `findall`, `forall`) → zero hits; full non-comment line inventory extracted (27 lines, §5.2).
12. Header-token survey across all 34 `.clog` artifacts (`% date:` all 2026-09-22; W1 lanes all `w1-cc-NNNN-cardalog`) + coverage.jsonl lane census (all `w1-cu-NNN-…`/`pilot-cu-NNN-…`).
13. `git log --date=iso` on the artifact and W1 commits → selection 2026-09-23 09:36 +0900, authoring commit 2026-09-23 13:03 +0900 (N-2 evidence).

## 11. What I did NOT check

- No `dune build`, no `make`, no test suite, no compiler run (barred by the ask; the
  installed `cardalog` binary existed and ran, so no stale-executable finding arises).
- No corpus code executed (law). Consequently the Scalus `enum → Constr` encoding
  (Deposit=0/Withdraw=1) is **not mechanically verified**; the artifact's derivation
  basis is disclosed and consistent with the source declaration order, but I could not
  confirm Scalus's `ToData` derivation without external sources (not fetched).
- `parties_v1` / `cardano_plutus_v3` module resolution: not verifiable at the base
  commit (not resolvable products — CLG-15 final row; disclosed in LIMITATIONS :46).
- The route stops at the first diagnostic (:93:59); forms after line 93 have never
  been exercised by any checker. Their legality rests solely on my §5.2
  sanction analysis, not on machine validation.
- The other four CU-030 language cells (.abas/.cabol/.karda/.pascard) — different
  review cells; I read their SOURCE/LIMITATIONS/VERIFICATION sections only for
  unit-level cross-references (sibling-posture deviation bullet, pascard lane note).
- The sibling CU-022 w1-r1 dossier REVIEW.md (present on disk at review time) was NOT
  opened — reviewer independence; CU-022.clog itself was read because CU-030 cites it
  as precedent.
- The upstream GitHub repo was not fetched; provenance was verified against the local
  hash-pinned corpus copy and the campaign catalogue/lock.
- The W1 work-order texts (not in the repo) — the "ask-pinned lane token" claim could
  not be audited; N-1's disposition therefore rests on the verifiable coverage.jsonl
  mismatch plus the pilot-t17 S-9 precedent, not on the pinning claim.
- The translator's self-report: not requested, not reconstructed (bias control).
