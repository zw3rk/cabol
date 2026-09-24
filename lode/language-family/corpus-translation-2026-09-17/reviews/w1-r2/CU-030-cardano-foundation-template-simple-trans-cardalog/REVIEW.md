# REVIEW — CU-030-cardano-foundation-template-simple-trans × cardalog (W1 round 2, FINAL re-review)

**VERDICT: ACCEPT** — **a6_confirmed: true** → controller records **accepted-pending-route**
(route `check` rejects: exit 1, `parse-rejected-route-prelock`, reproduced §7; the rejection
is the fixture-attested module export-list bracket, HARNESS.md:74 baseline).
Both round-1 blocking corrections (R-1, R-2) verified applied **byte-exactly** against the
round-1 dossier's pinned bytes (§2); `git diff 6697c680e…HEAD` shows the revise touched
nothing else in the artifact or in the cardalog records (§2.4). All six rubric classes pass
with zero blocking findings (§3–§7). Carried controller-side non-blocking notes N-1/N-2
persist unchanged (§8) per their round-1 dispositions; the revise lane was correctly barred
from touching them.

## 0. Reviewer identity and scope — and the orphaned round-2 dossier on this path

- Reviewer: **GLM-5.3-Flash** (`account:zai-individual-coding-plan/GLM-5.3-Flash`, the
  session model), fresh context — **interim round-2 reviewer per the user's 2026-09-23
  directive** while the qwen3.8-max quota is exhausted (resets 2026-10-04). Reviewer never
  the author or revise lane (plan L-5/I-6). Identity date pinned by the ask: 2026-09-22;
  honesty note: this session executed 2026-09-24 local.
- Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — matches
  `campaign.lock.json:7` (re-read this session). Repo HEAD at review time:
  `fccd5ef18fd99835c4a56497da0551b9ca217d13` (`git rev-parse HEAD`), branch
  `integration/corpus-idiomatic-translation-20260917` — the revise commit "corpus-idiomatic:
  W1 revise round 1 (L-5) — 50 artifacts corrected per reviewer dossiers, gates re-run".
  Worktree clean for every tree this review reads (`git status --porcelain` on the unit
  dir: no output).
- Cell under review:
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.clog`
  sha256 `c0f607195e75cdfcc29cf1bccbd19c5814cfd615f39efe94cd89a142f273ca59` — recomputed
  this session, matches the ask and the coverage.jsonl row.
- **Orphaned-dossier disposition (round-2 specific).** The designated dossier directory
  already contained a complete REVIEW.md + SHA256SUMS naming reviewer **qwen3.8-max**,
  timestamped 2026-09-23 23:08–23:09 — fallout of the W1 round-2 run interrupted mid-flight
  by the Qwen quota exhaustion. That dossier was **never integrated**: `review-log.jsonl`
  contains **zero** `w1-r2` rows (grep this session), and its own verdict row is nowhere in
  the ledger. Per the 2026-09-23 directive, dossiers from the current window must name
  GLM-5.3-Flash; my mandate assigns me this unit and this directory; my write law permits
  only REVIEW.md + SHA256SUMS here, so the orphaned files cannot be archived elsewhere.
  Before replacing them I recorded their hashes: orphaned REVIEW.md
  `b33599005f9c0065b535b5bea92f7db620be84ac77269e471f229dd9e4a53806`, orphaned SHA256SUMS
  `7c59e2becce2231a0642d325ec04003af0abf7e1f11d8845d18fa46cd936f382` (its verdict:
  ACCEPT / a6_confirmed true). **That dossier was credited as nothing in this review**: I
  read it only to establish the provenance situation, and every judgment below is
  re-derived from the round-1 dossier, the artifact, the source, the authorities, and my
  own command runs.
- Corpus row CC-0030 (Cardano Foundation template — Simple transfer (Scalus)), Transfer /
  payment, license MIT — `catalogue-map.jsonl` CC-0030 row re-read this session: repo
  `cardano-foundation/cardano-templates`, commit `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`,
  path `simple-transfer/fullstack/scalus/SimpleTransferValidator.scala`, source_sha256
  `69b507f8…abecc` — all matching artifact header :2-7 and SOURCE.md :3-10.
- Bias control: the translator's self-report was not requested, not reconstructed, and is
  not in the repo. SOURCE.md / LIMITATIONS.md / VERIFICATION.md were treated as
  controller-assembled claims: every testable claim was audited against the artifact, the
  corpus source, the authorities, the ledgers, and my own gate run; none was credited as
  proof.
- Writes this session: only this REVIEW.md and the sibling SHA256SUMS (directory existed
  with the orphaned files, replaced per §0). No ledger, artifact, unit doc, src/, test/,
  examples/, or migration-dossier file was written. No `dune build` / `make` was run. No
  corpus code was executed.

## 1. Six-class score summary

| # | Class (blocking except 3) | Score | Where |
|---|---|---|---|
| 1 | Fidelity | **PASS** — full policy-element trace re-derived against the 101-line source; corrected net-relation label now agrees with the per-leg facts and CLG-17 vocabulary | §3 |
| 2 | Surface legality | **PASS** — all 27 non-comment forms sanctioned (locked fixture / LD-D1–D3 / CLG rules / accepted precedent); zero forbidden constructs; R-2 note now discharges CLG-12's documentation duty | §5 |
| 3 | Idiomaticity | **PASS** — canonical family shape; corrected sentence matches the CLG-17 model-sentence idiom | §5.3 |
| 4 | Honesty | **PASS** — regenerated VERIFICATION.md data byte-reproduced by my own run; every audited claim true; no fabrication anywhere | §4 |
| 5 | License/provenance | **PASS** — A1 header complete, sha chain independently verified, MIT; `reviewer: queued` correct per CLG-19(1) and the repo-wide census (§6); N-1/N-2 persist as controller-owned integration-gate notes | §6 |
| 6 | Parse evidence | **PASS** — my reproduction is byte-identical to VERIFICATION.md and the ask's quoted diagnostic; coverage row agrees | §7 |

## 2. Round-1 correction verification (ask duty: FIRST verify, then re-score)

Method: the round-1 dossier pins the reviewed bytes by sha
(`936bd47a52181a876c88341a29b494fbc8e6adc365b4bf76e9f3bca2aa00f75f`, round-1 SHA256SUMS:12).
`git show 6697c680e:<artifact> | shasum -a 256` returns exactly that sha (run this session),
so the git object at the round-1 review HEAD *is* the pinned bytes, and
`git diff 6697c680e HEAD -- <unit dir>` shows the complete controller-applied revise.
Worktree is clean for the unit dir, so current bytes = revise-commit bytes. Companion pins
verified the same way: LIMITATIONS `c851ef7a…` and VERIFICATION `419f92ea…` at 6697c680e
match round-1 SHA256SUMS:16-17; SOURCE.md `ae88d16d…` unchanged between both commits and
now.

### 2.1 R-1.1 — artifact header net-relation sentence: APPLIED BYTE-EXACTLY

`git diff 6697c680e HEAD` shows a **single hunk** in the .clog: old :85-89 ("Net acceptance
relation: weaker than the source - the Deposit leg rejects where…") replaced by new :85-90.
I extracted current :85-90 (`sed -n '85,90p'`) and `diff`ed against the round-1 §6
prescribed block written verbatim to a temp file: **zero differences** ("R-1.1 BYTE-EXACT
MATCH"). The sentence now reads:

```
% Net acceptance relation: neither weaker nor stronger than the source -
% stronger on the Deposit leg, which rejects where the source
% conditionally accepts (fail-closed), and weaker on the Withdraw leg,
% which accepts a superset of the source's withdraw acceptances
% (fail-open on the recorded dimensions above). The source has no
% validity-interval constraint; none is added.
```

— exactly the prescription, with the accurate per-leg text, gap lists and fail-open
dimensions preserved verbatim as round-1 §9.1 demanded. File grew 130→131 newline-terminated
lines (`wc -l` on both revisions); comment lines 97→98 (grep `^%` on both).

### 2.2 R-1.2 — LIMITATIONS.md cardalog net-acceptance clause: APPLIED EXACTLY

`grep -n "net acceptance" LIMITATIONS.md` finds the prescribed replacement at :49: "…net
acceptance neither weaker nor stronger than the source — stronger on the Deposit leg
(rejects where the source conditionally accepts), weaker on the Withdraw leg (accepts a
superset of the source's withdraw acceptances) (stated in the header)." The unchanged
prefix ("Deviation vs sibling pascard lane (both-legs signature-only): cardalog splits
postures per CLG-17;") is still factually accurate: the sibling .pascard — itself revised
in fccd5ef18 — still expresses both signer gates (`CU-030….pascard:15-16` "Expressed
policy: Deposit requires the owner signature, Withdraw requires the recipient signature";
`case Context.Redeemer of Deposit: require Context.Tx.SignedBy(Datum.owner); Withdraw: …
SignedBy(Datum.recipient)` at :57-63).

### 2.3 R-2 — CLG-12 directive-forms note: APPLIED BYTE-EXACTLY, correct placement

LIMITATIONS.md:48 is the new bullet; `sed -n '48p'` diffed against the round-1 §9.2
prescribed text: **zero differences** ("R-2 BYTE-EXACT MATCH"): "- The CLG-12
`predicate/argument/determinism` directive forms used for `deposit_tag/1`,
`withdraw_tag/1` and `selected_withdraw/1` are authority-sanctioned supplemental forms
(LD-D3), not fixture-attested." Placed immediately after the `tx_redeemer_constr/1` bullet
(:47), exactly as prescribed. The note is factually true: the forms exist at artifact
:105-113; the locked fixture (20 lines, read in full this session) contains no
`:- predicate/argument/determinism` line; LD-D3 sanctions them (authority extraction:
":- predicate(tx_signer_candidate/2). / :- argument(…) / :- determinism(…)",
extraction lines 1141-1148). The forms themselves were correctly NOT removed or re-spelled
(round-1 §9.2 prohibition honored).

### 2.4 Nothing else touched in this cell (round-1 §9.3 prohibitions honored)

- `.clog`: one hunk only (git diff); no lane-id (:11), date-token (:10), or `reviewer:`
  (:12) edits; header :1-84 and :91-131 byte-identical apart from the +1 shift; file ends
  `…tx_signer(TxInfo, Recipient).\n`.
- LIMITATIONS.md cardalog section: exactly the two changes above (git diff hunks);
  bullets :41-47 and the lane-uncertainties paragraph :51 unchanged.
- The same commit also edits this shared unit doc's **adabasic and pascard sections** and
  the sibling `.abas`/`.pascard` artifacts — those are those cells' own round-1 revise
  lanes (e.g. the adabasic posture revision says "revised per W1 round-1 review F-1");
  outside this cell's scope and not scored here.
- Controller-side follow-through (round-1 §9.4): VERIFICATION.md regenerated — date line
  now "2026-09-23 (regenerated after W1 revise round 1)" and the cardalog diagnostic
  shifted 93:59 → **94:59** (git diff confirms both edits); coverage.jsonl CU-030 cardalog
  row now carries `artifact_sha256 c0f60719…`, the 94:59 diagnostic, `parse_exit 1`,
  `parse_state parse-rejected-route-prelock`, `gate_verdict OK`,
  `state mechanical-gate-passed`, `review "REVISE (W1 round 1) — corrections applied;
  round-2 re-review queued"`, `revision "w1-r1-revise (2026-09-23)"` (row re-read this
  session).

## 3. Fidelity (class 1) — PASS

Corpus source read IN FULL this session (101 lines) at the pinned path; sha256 recomputed
`69b507f8f2aafa1df03bd61d875a6f968f5753b22e7150cf166b9b91f19abecc` — matches the ask,
header :6, SOURCE.md:9, and the catalogue row. I re-derived the policy-element trace
independently of both prior dossiers:

- Purpose gate `spend` (source :42-47) → `spending_script/2` head at artifact :127; any
  other purpose = head-match failure (LD-D1: "A head mismatch is ordinary clause failure").
  Purpose never swapped (header :8 `% purpose: spending`).
- `datum.getOrFail("Datum not found")` (:48) → `just/1` head slot :128; Nothing datum fails
  the head.
- `Parties(owner, recipient)` (:12-16, decoded :49) → `parties(_Owner, Recipient)` :128 in
  source field order.
- `findOwnInputOrFail(ownRef).resolved` (:50) → the head's `_TxOutRef`, schema-checked
  completely (LD-D1/CLG-05).
- Counts :56-61 and `balance = contract.value` (:54) → recorded gaps, never silenced
  (LIMITATIONS :44-45; header :45-51).
- Deposit arm :64-78 → CLG-17(b) fail-closed: tag fact `deposit_tag(0).` :115 kept, **no
  clause selects it**, no entry clause for Constr 0 → always rejects (header :53-65;
  LIMITATIONS :42). Every dropped Deposit conjunct recorded with its source line: positivity
  :66, exactly-one-own-output :68-71, `value === balance + amount` :73-76, datum
  preservation :77-78 (header :55-59; LIMITATIONS :41-45).
- Withdraw arm :79-98 → `tx_signer(TxInfo, Recipient)` :131 + tag dispatch :118; dropped
  conjuncts recorded with source lines :81, :82-98, :92-95, :96-97 (header :67-80;
  LIMITATIONS :43).
- Redemer enum :19-21 → tag-only read :115-118; the Constr-ordering derivation basis
  (Scalus declaration order) honestly disclosed as reasoning, not fact (LIMITATIONS :51;
  header :36-38).
- Error strings :57-98 → no on-chain counterpart; ordinary clause failure (header :80-83).
- No validity-interval constraint anywhere in the source (verified by full read) → none
  added (header :89-90).

Posture re-judged independently and **confirmed**: (b) fail-closed for Deposit is right —
accepting on the owner signature alone would let the owner consume the input without
recreating `balance + amount` (an unverified state transition; the affected recipient signs
nothing), spelled in the sanctioned reject-all ladder form (CLG-17, cardalog.md:400-403;
CU-022 Reveal precedent re-verified live in the **revised** CU-022.clog :93-95: "keeps its
tag fact but has no selected_reveal clause… it always rejects"). (a) expressible-subset for
Withdraw is right: the source's withdraw-all arm (:82-84) already grants the recipient an
unconditional full drain to any destination, so accepting on recipient signature + tag
grants no new spending power over destination or amount; the dropped conjuncts bound
rate/bookkeeping only (header :75-80). The corrected net label matches the re-derived
behavior: Deposit acceptance = ∅ (strictly stronger on that leg), Withdraw acceptance ⊇
source's (weaker on that leg) → incomparable → "neither weaker nor stronger" — CLG-17's
pinned vocabulary (cardalog.md:404-411), model sentence per the CU-017 entry. Sibling
posture deviation remains disclosed and routed to the controller per CLG-18 (LIMITATIONS
:49, :51). No silent simplification found; no fidelity finding.

## 4. Honesty (class 4) — PASS, no REJECT trigger

- VERIFICATION.md cardalog entry (:25-28): my independent run (§7) is byte-identical
  (route, exit 1, mechanical state, diagnostic incl. the shifted 94:59 span). Real,
  regenerated data — the regeneration is independently corroborated by the git diff
  (93:59 → 94:59 in the revise commit), exactly the +1-line shift round-1 §9.4 predicted.
- The round-1 mislabel (the only self-serving-direction risk) is corrected; the corrected
  sentence is verifiable against the clause structure itself (§3). Per-leg descriptions,
  gap lists and fail-open dimensions unchanged and accurate.
- LIMITATIONS entries exist for every dropped conjunct with source lines (A2/A10); the
  CLG-12 supplemental-forms note now exists (R-2), matching the rule's duty
  (cardalog.md:291-293: "note that in `LIMITATIONS.md` when used").
- Citation audit: every header citation spot-checked or fully re-checked against the
  source — all accurate (§3). Precedent citations re-verified live: CU-017 `escrow_datum_v1`
  (CU-017.clog:16) and own-input/own-output record (:77); CU-112 key-hash typing
  (CU-112.clog:33); CU-022 `config_v1` (:87) and Reveal fail-closed structure (:93-95) —
  CU-022 was itself revised in fccd5ef18, and the structures this artifact cites survive
  that revise (re-verified in the revised bytes). CU-017/CU-112 shas match the round-1
  records (`a6b71a00…`, `3616bdc5…` recomputed) — cited precedents unmutated.
- Constr-ordering claim (Deposit=0, Withdraw=1): honestly disclosed as Scalus
  declaration-order derivation "not an explicit source statement" (LIMITATIONS :51);
  source :19-21 does declare Deposit before Withdraw. Not mechanically verifiable without
  executing Scalus (barred); honest, not fabricated.
- "Provenance verified by lane: yes" (SOURCE.md:33): independently true — full chain
  re-verified this session (§6).

## 5. Surface legality (class 2) — PASS; idiomaticity (class 3) — PASS

### 5.1 Authorities used (all re-hashed this session; see SHA256SUMS)

Locked fixture `test/family/locked_fc01/family_vesting_claim.clog` (`a806be07…` =
cardalog.md:7 — unmutated, 20 lines read in full); Phase 8 authority
`PHASE8-DESIGN-ACTIONS.html` (`454ed2ab…`; ordinary-form list extraction 514-519, LD-D1
1057-1098, LD-D2 1099-1120, LD-D3 1121-1175 — extracted this session via python
html.parser); style guide `sections/cardalog.md` CLG-01…CLG-19 (`f1a90c6b…`); HARNESS.md
route table (:19-31) + surface-baseline caveat (:45-62) + baseline evidence (:64-79);
FC05/FC06 `dispatch.clog` read in full (pre-lock idiom exemplars; FC05 actual sha
`192c3b9f…b33464f98…` — see N-3); accepted precedents CU-017/CU-112 (unmutated) and
revised CU-022.

### 5.2 Form-by-form sanction inventory (all 27 non-comment forms, re-extracted this session)

| Artifact line(s) | Form | Sanction |
|---|---|---|
| :94 | `:- module(cu030_cardano_foundation_template_simple_trans, [simple_transfer/1]).` | fixture:1 (module/2 + bracket export list; name = unit lowercase snake identifier, CLG-02) |
| :95 | `:- use_module(cardano_plutus_v3).` | fixture:2; CLG-02; unresolved-at-base disclosed (CLG-15 final row; LIMITATIONS :46) |
| :96 | `:- use_module(parties_v1).` | fixture:3 `<datum>_v1` pattern; same disclosure (LIMITATIONS :46) |
| :98 | `:- plutus(v3).` | fixture:5 |
| :99 | `:- export_validator(simple_transfer/1).` | fixture:6; LD-D1 entry contract; CLG-03 |
| :100 | `:- traversal_bound(tx_signer/2, signatories_of(1)).` | fixture:7 verbatim; bound is used (tx_signer called :131) → no LD-D2 unused-bound error |
| :105-113 | `:- predicate/1`, `:- argument/3` (type `integer`, modes in/in/out), `:- determinism/2` (semidet) for `deposit_tag/1`, `withdraw_tag/1`, `selected_withdraw/1` | LD-D3 authority-sanctioned Prolog-shaped directives (extraction 1141-1148); tag tests in/semidet ("a signer test… is in and semidet", extraction 1149-1152), dispatcher out/semidet — same combinations as CU-017/CU-022 revised; CLG-12 documentation duty now discharged (LIMITATIONS :48) |
| :115-116 | `deposit_tag(0).` / `withdraw_tag(1).` | CLG-08 tag facts, FC05 dispatch.clog:17-18 form; unselected `deposit_tag` kept per the CLG-17 reject-all ladder (cardalog.md:400-403; CU-022 revised :93-95 precedent) |
| :118 | `selected_withdraw(Action) :- tx_redeemer_constr(Action), withdraw_tag(Action).` | CLG-08 dispatch, FC05 :20-21 / FC06 :21-22 exact idiom; `tx_redeemer_constr` pre-lock-attested-only status disclosed (CLG-15 redeemer-pattern row, cardalog.md:342; LIMITATIONS :47) |
| :123-129 | entry head `simple_transfer(script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(parties(_Owner, Recipient)))))` | fixture:10-17 layout; schema arities context 0/3, Spending 1/2, Just 0/1 (LD-D1 extraction 1075-1077); named underscore ignores per CLG-05/LD-D1 (extraction 1089-1098); `_Owner` genuinely unused (Deposit leg clauseless); datum fields bind as variables, no invented accessors (CLG-04) |
| :130-131 | body `selected_withdraw(Action), tx_signer(TxInfo, Recipient).` | comma conjunction (fixture:18; ordinary-form list extraction 514-519); imported `tx_signer/2` not re-declared locally (LD-D3 extraction 1161-1168 "A contract does not repeat them"); TxInfo and Recipient ground from the head before the signer test |

Negative checks (all re-run this session): scan of non-comment lines for `->`, `;`, `!`,
`\+`, `not(`, `once(`, `findall`, `forall`, `bagof`, `setof`, `assert`, `retract`,
`dynamic`, `call(`, `=..`, `/*`, `#`, Mercury `pred ` lines, clock reads, `nth0`,
accessor inventions, and PasCard/BASIC/COBOL spellings (`PIC `, `DIM `,
`PaymentKeyHash(`) → **ZERO HITS**. Comment syntax `%`-only: 98 `^%` lines, zero `%` on
any non-comment line (CLG-01). No embedded UPLC, no pseudo-imports beyond the sanctioned
schema/datum-module pattern (A7). No numeric traversal caps, no inline schema
declarations, no dossier-draft validator headers.

The route's rejection is at :94:59 — verified by `sed -n '94p' … | cut -c59` → `[`, the
module export-list bracket: the locked fixture's own form (fixture:1), which the pre-lock
route rejects in the fixture itself (`CLOG-LC2-E-PARSE … 1:33 invalid character '['`,
HARNESS.md:74). The rejection therefore stems from a fixture-attested locked form, not
from unsanctioned syntax (rubric §5). Forms after :94 were never exercised by the route
(it stops at the first diagnostic); their sanction rests on the §5.2 analysis — A3 judged
by sanction, not route acceptance, as the ask directs.

### 5.3 Idiomaticity (class 3) — PASS

Canonical family shape end-to-end: fixture directive skeleton and entry-head layout;
FC05/FC06 tag-dispatch idiom; CU-017/CU-022-style header narration with per-line source
citations and the fixture:9 closing sentence (:92); snake_case policy-descriptive names
(`simple_transfer/1`, `selected_withdraw/1`), meaningful uppercase variables, `name/arity`
indicators (CLG-14). The corrected net-relation sentence reads in the CLG-17
model-sentence idiom. No non-idiomatic-but-legal constructs; no class-3 rewrite
suggestions.

## 6. License/provenance (class 5) — PASS

A1 header block (artifact :1-12) complete and correct: unit-id, corpus-row CC-0030,
source-repo, source-commit, source-path, source-sha256, license MIT, purpose spending,
base-commit (= campaign.lock.json:7), date, lane, reviewer. Provenance chain
independently re-verified this session: local pinned file sha256 = catalogue
`source_sha256` (catalogue-map.jsonl CC-0030) = header :6 = SOURCE.md:9. MIT — no GPL/AGPL
issue (A8). SOURCE.md row/repo/pin/path/license/base-commit all match catalogue and lock.

`reviewer: queued` (:12) is **correct**: CLG-19(1) (cardalog.md:428-430) pins the field as
lane-written `queued`, "filled ONLY by the controller … after ACCEPT; never self-fill".
Round 1 ended REVISE, so the controller never filled it, and the revise lane was barred
from touching it; ACCEPT for this cell is the outcome of *this* round, so no reviewer id
may legitimately appear yet. Repo-wide census this session: all 34 `.clog` artifacts carry
bare `queued` variants (25 bare, 8 with the "you never self-accept" parenthetical, 1
shorter parenthetical) — including artifacts already through earlier review rounds
(CU-017, CU-022, CU-112); the controller's fill-in happens at the wave integration gate.
The ask's class-5 clause ("queued-plus-reviewer-id only on artifacts already through an
earlier review round") is read against CLG-19(1) and that uniform practice: a reviewer-id
suffix would only be controller-written at integration, never lane-written — its absence
here is the pinned convention, not missing header data.

**N-1 (carried, controller-side, not counted):** header :11 `% lane:
w1-cc-0030-cardalog` vs coverage.jsonl `"lane": "w1-cu-030-cardalog"` — CLG-19(2)
unit-based scheme; systemic across W1; the revise lane was correctly barred from editing
it (round-1 §9.3); pilot-t17 S-9 precedent ("keep it at the integration gate") stands;
controller reconciliation at the integration gate remains the fix path.

**N-2 (carried, controller-side, not counted):** header :10 `% date: 2026-09-22` vs
SOURCE.md:12 / coverage.jsonl `"date": "2026-09-23"` — campaign-wide pinned token (all 34
`.clog` artifacts read 2026-09-22 in the round-1 census); the license/provenance-integrity
fields (license, repo, pin, path, sha256, base commit) are all verified correct, so A1/A8
substance is intact; controller normalizes campaign-wide at the integration gate.

## 7. Parse evidence (class 6) — PASS; A6 determination

Command run this session from `/Users/angerman/Projects/zw3rk/cabol` (exactly the
ask-named command, at the named scale — the single cell artifact):

```
_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.clog; echo "EXIT: $?"
```

Output (complete):

```
cardalog check: CLOG-LC2-E-PARSE: examples/corpus-idiomatic/cardano-2026-08-29/CU-030-cardano-foundation-template-simple-trans/CU-030-cardano-foundation-template-simple-trans.clog:94:59-94:59: invalid character '['
EXIT: 1
```

- Byte-identical to VERIFICATION.md's cardalog diagnostic (:28), to the ask's quoted first
  diagnostic line, and to the coverage.jsonl row's `diagnostic` field. Exit 1, mechanical
  state `parse-rejected-route-prelock` — the correct label per HARNESS.md:45-62. No
  stale/missing executable: the installed binary ran.
- Column check: `sed -n '94p' | cut -c59` → `[`; line 94 is the `:- module(…)` directive
  (131-line file, the +1 shift from round-1's :93, exactly as round-1 §9.4 predicted).
- coverage.jsonl CU-030 cardalog row agrees on every field (sha `c0f60719…`, exit 1,
  state, diagnostic, `gate_verdict OK`, `revision w1-r1-revise (2026-09-23)`).

**A6 (rubric §5): CONFIRMED — a6_confirmed: true.** (a) Every locked-surface form the
artifact uses is sanctioned by the locked fixture / Phase 8 authority / style guide /
accepted precedent (full inventory §5.2), and the rejection stems from the fixture-
attested module export-list bracket, not from any unsanctioned construct. (b) The parse
failure is reproduced by me this session and logged in VERIFICATION.md. This confirmation
attaches to the revised artifact sha `c0f60719…`. Disposition: **accepted-pending-route**
(route rejects; A6 confirmed), re-verifiable at the wave integration gate per HARNESS.md.

## 8. Non-blocking observations (record; no correction demanded)

- **N-1 / N-2** — carried controller-side notes (§6). Not counted in the verdict
  (round-1 dispositions; revise lane correctly barred from touching them).
- **N-3** — round-1 dossier SHA256SUMS:28 records FC05 `dispatch.clog` as
  `192c3b9f404f18802de9b37464f98…`; the actual bytes (recomputed this session) are
  `192c3b9f404f18802de9b33464f98…` — a one-character transcription typo in the *round-1
  dossier record*. The file itself is unmutated (worktree clean; not in the revise diff),
  so the precedent integrity round 1 asserted holds; nothing in this cell is affected.
  Recorded here because I cannot write into the w1-r1 dossier.
- **N-4** — the orphaned qwen3.8-max round-2 dossier that occupied this directory
  (provenance, hashes, and disposition in §0). Its verdict (ACCEPT / a6_confirmed true)
  happens to agree with mine, but per bias control it contributed nothing to this
  re-derivation; the ledger shows it was never integrated. Controller may want a
  one-line note in the wave ledger that round-2 dossiers on this path were re-produced
  under the 2026-09-23 GLM interim directive.
- **N-5** — the systemic round-1 flag (sweep W1 cardalog cells for the "weaker"-mislabel)
  was acted on for the one cell this artifact cites: CU-022's revised header now carries a
  corrected net-relation statement, and the CU-022 structures CU-030 cites (Reveal
  fail-closed :93-95, `config_v1` :87) survive that revise — CU-030's citations remain
  accurate against the revised precedent.

## 9. Checks run this session (all executed by me, in this order)

1. `shasum -a 256` artifact → `c0f60719…` ✓ (matches ask); `shasum -a 256` corpus
   `SimpleTransferValidator.scala` → `69b507f8…abecc` ✓ (matches ask/header/SOURCE.md/
   catalogue); `git rev-parse HEAD` → `fccd5ef18…`; `git log --oneline -3`.
2. `git show 6697c680e:<artifact|LIMITATIONS|VERIFICATION|SOURCE> | shasum -a 256` →
   `936bd47a…`/`c851ef7a…`/`419f92ea…`/`ae88d16d…` — all match round-1 SHA256SUMS pins
   (round-1 bytes recovered from git; SOURCE.md unchanged).
3. `git diff 6697c680e HEAD --stat -- <unit dir>` + full diff read (.clog single hunk;
   LIMITATIONS cardalog-section edits; VERIFICATION regeneration; sibling-lane edits to
   adabasic/pascard sections noted as out of scope); `git status --porcelain <unit dir>` →
   clean.
4. Byte-exact correction diffs: `sed -n '85,90p'` vs round-1 §6 prescribed block →
   "R-1.1 BYTE-EXACT MATCH"; `sed -n '48p'` vs round-1 §9.2 prescribed bullet → "R-2
   BYTE-EXACT MATCH"; `grep -n "net acceptance"` :49 exact clause → R-1.2 verified.
5. Read in full: revised artifact .clog (131 lines), source .scala (101 lines), SOURCE.md,
   LIMITATIONS.md, VERIFICATION.md, REVIEW-RUBRIC.md, sections/cardalog.md (CLG-01…
   CLG-19), locked fixture (20 lines), FC05 dispatch.clog (24 lines), FC06 dispatch.clog
   (25 lines), HARNESS.md, round-1 dossier REVIEW.md + SHA256SUMS.
6. Phase 8 authority text-extraction (python html.parser): ordinary-form list 514-519,
   LD-D1 1057-1098, LD-D2 1099-1120, LD-D3 1121-1175.
7. **`_build/install/default/bin/cardalog check <artifact>; echo "EXIT: $?"` → exit 1,
   diagnostic byte-identical to VERIFICATION.md/ask/coverage (§7). This is the ask-named
   check, run at the named scale.**
8. `sed -n '94p' | cut -c59` → `[`; `wc -l` 130→131; comment-line counts 97→98 (`grep -c
   '^%'` on both revisions); non-comment inventory (27 substantive forms + 6 blanks);
   comment purity (no stray `%`); negative-construct scan (30 patterns → zero hits).
9. Ledger greps (read-only): coverage.jsonl CU-030 cardalog row (all fields); catalogue-
   map.jsonl CC-0030 row; campaign.lock.json:7; review-log.jsonl w1-r1 CU-030-cardalog
   row (REVISE, a6 true, qwen3.8-max) + `grep -c w1-r2` → 0.
10. Precedent checks: grep CU-022 revised (`config_v1` :87, Reveal fail-closed :93-95),
    CU-017 (:16, :77), CU-112 (:33); `shasum -a 256` CU-017 `a6b71a00…` ✓ and CU-112
    `3616bdc5…` ✓ (match round-1 records — unmutated); CU-022 current sha `00166010…`
    (legitimately revised); sibling .pascard :15-16/:57-63 (both-legs signature-only).
11. Reviewer-field census across all 34 `.clog` artifacts (bare `queued` variants only).
12. `shasum -a 256` authorities + ledgers + round-1 dossier (for SHA256SUMS); hashed the
    orphaned w1-r2 dossier files before replacing them (§0/N-4).

## 10. What I did NOT check

- No `dune build`, no `make`, no test suite, no compiler run (barred by the ask; the
  installed `cardalog` binary existed and ran, so no stale-executable finding arises).
- No corpus code executed (law). Consequently the Scalus `enum → Constr` encoding
  (Deposit=0/Withdraw=1) is **not mechanically verified**; the disclosure rests on
  declaration order (source :19-21, re-read) plus honest LIMITATIONS :51 wording.
- `parties_v1` / `cardano_plutus_v3` module resolution: not verifiable at the base commit
  (CLG-15 final row; disclosed LIMITATIONS :46).
- The route stops at the first diagnostic (:94:59); forms after line 94 have never been
  exercised by any checker — their legality rests solely on the §5.2 sanction analysis.
- The other four CU-030 language cells (.abas/.cabol/.karda/.pascard): different review
  cells; their revise diffs appeared in the unit-directory diff and their
  LIMITATIONS/VERIFICATION sections were read for cross-reference checks only — not
  scored.
- Other units' w1-r1 dossiers (reviewer independence), except the cited CU-022 artifact
  bytes, read because CU-030 cites CU-022 as precedent and CU-022 was itself revised.
- Upstream GitHub not fetched; provenance verified against the local hash-pinned corpus
  copy and the campaign catalogue/lock.
- The W1 work-order texts (not in the repo): the "ask-pinned lane token" claim behind N-1
  remains unaudited; N-1's disposition rests on the verifiable coverage.jsonl mismatch and
  the pilot-t17 S-9 precedent, as in round 1.
- The translator's self-report: not requested, not reconstructed (bias control).
