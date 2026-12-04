# VERDICT: REVISE — CU-210-helios-escrow × cardalog (W2 round 1)

- **reviewer:** moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning
  max — review provider per the user's 2026-09-24 third substitution (CLAUDE.md). Review
  executed **2026-09-26** (host date; the dispatch's identity block carried the boilerplate
  date 2026-09-22 — recorded here so provenance is not misstated). First review round for this
  cell: no `CU-210-helios-escrow-cardalog` dossier existed in `reviews/w2-r1/` before this one
  (my `ls` of the reviews tree), so the artifact's `reviewer: queued` token is correct per
  CLG-19(1) and the dispatch's reviewer-field rule.
- **campaign base commit (surface pin):** `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — my
  `git merge-base --is-ancestor 2c2700dcc… HEAD` → ancestor=yes; HEAD is
  `908fdbacc72c54f25a4438a6d71754546eabaf98` (my `git rev-parse HEAD`), branch
  `integration/corpus-idiomatic-translation-20260917`. The unit directory is clean at HEAD
  (my `git status --porcelain -- examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/`
  → empty).
- **artifact under review:**
  `examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.clog`
  (349 lines), sha256 `180febfac7d35eb9a8608d076b8b7eabdfcfb21841588645edafc8b3fbd3eb3a` —
  **verified by my own `shasum -a 256` this session**; equals the dispatch value and the
  controller ledger row (`corpus-idiomatic/cardano-2026-08-29/coverage.jsonl`, read-only).
- **corpus source of record:** row CC-0210 (Helios escrow, Escrow, Spending — catalogue
  `contract_catalogue.csv:211`), repo `PiotrNap/escrow-smart-contract` @
  `e037ac7ea8543eae147bdcb7aedf35d3350062a7`, path `src/Escrow/helios/EscrowContract.hl`
  (135 lines, **read in full**), sha256
  `446be0e8d4fe57858d08f580576e81a002746d45efcf5d15aef7c1e54ca01f65` — verified by my own
  `shasum -a 256`; equals the dispatch value, the artifact header `:6`, and SOURCE.md:9.
  Corpus read and hashed only, never executed.
- **license:** BSD-3-Clause — verified against the repo's own
  `repositories/PiotrNap/escrow-smart-contract/e037ac7ea854/LICENSE` (clauses 1–3 present,
  incl. the non-endorsement clause; warranty disclaimer tail). No GPL/AGPL concern (A8).
- **verdict: REVISE** — four findings, all mechanical, one pass:
  - **F-1 (class 2, blocking):** `treasury/1` declared mode `in` (`:176`) but its only call
    site (`:346`) passes `TreasuryKey` **unbound** — a producer call; LD-D3 rejects unbound
    input. Identical defect adjudicated same-wave at CU-138-cardalog (w2-r1 F-1) and
    CU-123-cardalog (w2-r1).
  - **F-2 (class 5, blocking):** header `% lane: w2-cu-0210-cardalog` (`:11`) contradicts the
    controller's coverage ledger (`"lane": "w2-cu-210-cardalog"`). Same finding as CU-123
    w2-r1; the mismatch is wave-wide (all 24 W2 cardalog headers carry the zero-padded form,
    the ledger carries unpadded) — controller consistency item, corrected per artifact.
  - **F-3 (class 5, blocking):** header `% date: 2026-09-24` (`:10`) contradicts SOURCE.md:12,
    VERIFICATION.md:3 and the ledger (all `2026-09-26`). Same finding as CU-138 w2-r1 F-2 and
    CU-123 w2-r1; likewise wave-wide.
  - **F-4 (class 1, blocking):** the header's per-fence divergence note (`:71-75`) misstates
    the **release fence** direction on the open-lower-bound class: it claims "guard 1 and the
    release fence one tick stricter", but `From > ReleaseDate` under the t→t+1 normalization is
    one tick **looser** than the source's `now > releaseDate` (numeric verification §4.4;
    guard 1 *is* one tick stricter, the in-window left edge *is* one tick looser — those two
    directions are stated correctly). LIMITATIONS.md:48 defers to the header for per-fence
    direction, so the misstatement propagates.
- **a6_confirmed: true** — the route rejection stems from the sanctioned locked `module/2`
  export-list form (`:143:32`, the `[`), byte-identically reproduced and logged
  (VERIFICATION.md:25-28; my own run, §6); the locked fixture itself is rejected by the same
  route at 1:33 with the same error class (my own run). Every locked-surface form the artifact
  uses is authority-sanctioned (§3). The F-1 mode defect is a declaration-vs-use mismatch the
  pre-lock *parse* stage never reaches; it does not taint the A6 determination (same reasoning
  as the sibling CU-138 w2-r1 dossier, which set a6_confirmed true with the identical F-1).
  On application of C-1..C-4 this artifact should be recorded **accepted-pending-route**
  (rubric §5; plan A6).
- **zero findings** in class 3 (idiomaticity), class 4 (honesty — F-4 was weighed for class 4
  and assigned to class 1; reasoning in §4.4), class 6 (parse evidence). Class 1 carries F-4
  only; class 2 carries F-1 only; class 5 carries F-2/F-3.

---

## 1. Scope and method

One artifact, one fresh context, rubric `REVIEW-RUBRIC.md` six classes. Bias control (plan
§9): the translator's self-report is not in the repo and was not requested; SOURCE.md and
LIMITATIONS.md were treated as controller-assembled claims and **every testable claim was
re-derived against primary evidence** (the pinned source, the artifact, the ledger, the route,
the repo LICENSE). Nothing in them was credited as proof. The companion `.abas/.cabol/.karda/
.pascard` artifacts in the unit directory are other cells — not read, not scored.

## 2. Provenance and header audit (class 5)

Artifact header `:1-12` vs controller records (coverage.jsonl row for this cell, read-only;
SOURCE.md; VERIFICATION.md):

| field | artifact header | controller/ledger record | verdict |
|---|---|---|---|
| unit-id | `CU-210-helios-escrow` | `"unit_id": "CU-210-helios-escrow"` | ✓ |
| corpus-row | `CC-0210` | catalogue row CC-0210 (csv:211) | ✓ |
| source-repo | `PiotrNap/escrow-smart-contract` | catalogue Primary URL | ✓ |
| source-commit | `e037ac7ea854…` | dispatch pin; local snapshot dir `…/e037ac7ea854/` | ✓ |
| source-path | `src/Escrow/helios/EscrowContract.hl` | exists at that path; hashed | ✓ |
| source-sha256 | `446be0e8…ca01f65` | my `shasum -a 256` of the pinned file | ✓ equal |
| license | `BSD-3-Clause` | repo LICENSE (3 clauses, read) | ✓ |
| purpose | `spending` | source line 1 `spending escrow_contract`; catalogue "Spending" | ✓ |
| base-commit | `2c2700dcc…` | ledger `"baseline_pin"`; dispatch; ancestor of HEAD | ✓ |
| **date** | **`2026-09-24`** | **SOURCE.md:12 / VERIFICATION.md:3 / ledger: `2026-09-26`** | **✗ F-3** |
| **lane** | **`w2-cu-0210-cardalog`** | **ledger `"lane": "w2-cu-210-cardalog"`** | **✗ F-2** |
| reviewer | `queued` | first round (no prior dossier) | ✓ CLG-19(1) |

F-2/F-3 are wave-wide systematic (my survey: all 24 W2 cardalog artifact headers carry
`% lane: w2-cu-0NNN-cardalog` and `% date: 2026-09-24`; all 24 W2 cardalog ledger rows carry
`w2-cu-NNN-cardalog` and `2026-09-26`). Same-wave adjudication treated the identical
contradictions as class-5 REVISE findings (CU-123 w2-r1: "the header lane id and date
contradict the controller's own ledger and the unit's SOURCE.md"; CU-138 w2-r1 F-2). Consistency
requires the same here. Exact corrections in §5 (C-2, C-3).

## 3. Surface legality audit (class 2, A3/A7)

Every form in the artifact body (`:143-348`), by sanction:

- `:- module(cu210_helios_escrow, [escrow_contract/1]).` (:143) — locked fixture:1 form;
  module name = unit snake identifier (CLG-02, CLG-14). ✓
- `:- use_module(cardano_plutus_v3).` / `:- use_module(escrow_contract_datum_v1).` (:144-145) —
  fixture:2-3; datum-module naming follows the fixture's `vesting_datum_v1` and the source
  validator name; pending-route per CLG-15 row "product schema modules", disclosed
  (LIMITATIONS.md:47). ✓
- `:- plutus(v3).`, `:- export_validator(escrow_contract/1).`,
  `:- traversal_bound(tx_signer/2, signatories_of(1)).` (:147-149) — fixture:5-7. ✓
- LD-D3 directive declarations `:- predicate/argument/determinism` (:157-209) — authority-
  sanctioned supplemental forms (LD-D3, CLG-12); header `:137-138` notes their use. ✓ — **with
  one mode defect, F-1 below.**
- Tag facts `cancel_tag(0). complete_tag(1). recycle_tag(2).` (:213-215) and dispatch clauses
  `selected_*(Action) :- tx_redeemer_constr(Action), *_tag(Action).` (:217-219) — the FC05
  idiom (CLG-08; `FC05-vault-claim-cancel/cardalog/dispatch.clog:17-21`);
  `tx_redeemer_constr` is pre-lock attested (FC05/FC06), pending-route, disclosed
  (LIMITATIONS.md:47). ✓
- Constant facts (:223-227): `treasury(pkh('acae…34f5'))` — LD-D4 typed payment-key constant,
  **exact 56-hex match** with source line 32 (my comparison script, §6 check 4);
  `beta_tester_policy_hash("4811…aa24")` — plain 56-hex string fact, **exact match** with
  source line 35, **no call site** (my grep: the atom occurs only at `:179,180,224` — the
  declaration and the fact; never called), the CU-019/CLG-19(3) disclosed-constant convention,
  no fabricated literal, correctly not typed `pkh/1` (it is a minting-policy hash);
  `min_service_fee_percent(3)`, `min_service_fee_lovelace(3000000)`,
  `one_year_duration_ms(31536000000)` — match source lines 38-39 and the fold of line 72
  (1000·60·60·24·365 = 31536000000, my arithmetic check). ✓
- Five policy clauses (:234-348): fixture-sanctioned head pattern
  `script_context(TxInfo, _Redeemer, spending_script(_TxOutRef, just(escrow_contract_datum(…))))`
  (CLG-03/CLG-04; fixture:10-17); imported `tx_signer/2`, `tx_validity_start/2` (CLG-06/07);
  integer comparisons `CancelWindowEnd > From`, `From >= CancelWindowStart`,
  `CancelWindowStart > From`, `From > ReleaseDate` — all after their variables are ground
  (head datum fields + `tx_validity_start` precede every comparison; CLG-07's grounding rule,
  my line-by-line check); named ignores all distinct within each head (CLG-05, my per-clause
  check: `_Beneficiary/_Benefactor/_ReleaseDate/_CancelFee/_CancelWindowStart/
  _CancelWindowEnd/_CreatedAt/_PaymentTokens/_Redeemer/_TxOutRef` never repeat inside one
  head).
- Clauseless carriers (`cancel_input_value_returned/2`, `cancel_fee_paid/3`,
  `complete_proceeds_paid/2`, `treasury_fee_paid/1`, `recycle_after_one_year/2`): declared,
  never defined — semidet is consistent with zero solutions (LD-D3 false-determinism rule not
  triggered: 0 ≤ 1). Campaign precedent verified, not just cited: the same-wave same-category
  CU-138 cardalog artifact uses the identical carrier framing (its `:50-53,:136,:173`) and its
  w2-r1 review recorded zero class-1 findings on it. ✓
- **Forbidden-form sweep (my greps, §6 check 5):** no `->`, `;`, `!`, `once`, `findall`,
  `forall`, `bagof`, `setof`, `not(`, `\+`, `assert`, `retract`, `call(`, `=..`; no Mercury
  `pred … :: … is …` declarations; no q brackets outside the locked `module/2` export list;
  no BASIC/COBOL/Pascal spill; no embedded UPLC; no pseudo-imports (A7). ✓
- Comments are `%`-only (CLG-01). ✓

**F-1 (class 2, blocking) — `treasury/1` mode declaration contradicts its use.** Declaration
`:175-177`: `:- predicate(treasury/1). / :- argument(treasury/1, 1, payment_key_hash, in). /
:- determinism(treasury/1, semidet).` Sole call site: clause 5 (recycle), `:345-348`:
```
selected_recycle(Action),
treasury(TreasuryKey),        % :346 — TreasuryKey occurs nowhere earlier:
tx_signer(TxInfo, TreasuryKey),
recycle_after_one_year(TxInfo, CreatedAt).
```
`TreasuryKey` does not appear in the clause head (`:331-344`); `:346` is its first occurrence
(my grep: `TreasuryKey` occurs only at `:346-347`). The call is a **producer** — it
instantiates the key from the constant fact for `tx_signer/2` to consume. LD-D3: "The checker
validates both declarations. It rejects unbound input …". The header's justification
(`:153-154`, "Constant facts consume their value: in and semidet (the LD-D4
treasury/required_signer shape)") cites the wrong LD-D4 shape: `required_signer/2` is the
in/in *test*, but the sanctioned use of a `pkh/1` constant fact is LD-D4's
`allow(Tx, Key) :- beneficiary(Key), tx_signer(Tx, Key).` — `beneficiary(Key)` with `Key`
unbound, i.e. **out**. Identical defect adjudicated same-wave: CU-138-cardalog w2-r1 F-1
("`escrow_deadline/1` declared mode `in` but both call sites use it as a producer") and
CU-123-cardalog w2-r1 (`auction_end_time/1`) — both class-2 REVISE. The four other constant
facts (`beta_tester_policy_hash/1`, `min_service_fee_percent/1`,
`min_service_fee_lovelace/1`, `one_year_duration_ms/1`) carry the same declared-`in` shape but
have **no call sites** (my grep), so no unbound-input violation exists for them today;
correction of `treasury/1` is the mandatory part (C-1).

## 4. Fidelity audit (class 1, A2/A9) and honesty cross-audit (class 4)

Purpose: source is single-purpose `spending escrow_contract` (line 1); all five artifact
clause heads carry `spending_script(…)` — purpose preserved, never swapped (A9). ✓

Guard-by-guard map (source lines → artifact), every policy-bearing item accounted for:

| source | policy item | artifact | status |
|---|---|---|---|
| :5-14 | 8-field Datum, source order | `escrow_contract_datum/8` in every head, fields in order | ✓ spelled |
| :21-30 | Redeemer enum, decl. order ⇒ Cancel=0/Complete=1/Recycle=2 | tag facts :213-215 + FC05 dispatch :217-219 | ✓ spelled (index claim grounded in pinned Helios `EnumStatement.js`; grounding limit disclosed — §7) |
| :32-33 | TREASURY_PKH 56-hex | `treasury(pkh('…'))` :223, exact match | ✓ spelled |
| :35-36 | BETA_TESTER_MPH 56-hex | `beta_tester_policy_hash("…")` :224, exact match, no call site, disclosed | ✓ recorded |
| :38-39 | fee constants 3 / 3_000_000 | :225-226 integer facts | ✓ spelled |
| :41-49 | `getServiceFeeAmnt`, incl. `3/100 = 0` ⇒ `payout * 0` else arm | carried by `treasury_fee_paid/1`; quirk disclosed at :115-118 "preserved as written, not silently fixed (A2)" | ✓ recorded, not fixed |
| :51-53,:71 | beta-tester input scan | inside the fee carrier + no-call-site constant; disclosed | ✓ recorded |
| :70 | `now = tx.time_range.start` | `tx_validity_start(TxInfo, From)`; ±1 ms open-class divergence disclosed (:70-75) — **see F-4** | ✓/✗ |
| :72 | one year = 31 536 000 000 ms | :227 folded constant, value verified | ✓ spelled |
| :78,:86 | `TimeRange::new(cws,cwe).contains(now)` inclusive both ends | in-window: `From >= CancelWindowStart` (+ guard 1 upper); out-of-window: `CancelWindowStart > From` | ✓ spelled (semantics grounded in pinned compiler, disclosed) |
| :79-82 | find escrow input by txId+utxoIdx | inside `cancel_input_value_returned/2` carrier; payload-carrying disclosed :48-53 | ✓ recorded |
| :84 | guard 1 `cancelWindowEnd > now` (strict) | `CancelWindowEnd > From` in clauses 1-3 | ✓ spelled |
| :87 | benefactor-signed in-window cancel | clause 1 `tx_signer(TxInfo, Benefactor)` | ✓ spelled |
| :88,:91,:93-97 | cancel-fee percent + 2 000 000 floor + return-all (guards 2-4) | carriers `cancel_input_value_returned/2`, `cancel_fee_paid/3`; 2M floor disclosed :88-90 | ✓ recorded |
| :98-99 | beneficiary-signed in-window cancel (guard 5) | clause 2 `tx_signer(TxInfo, Beneficiary)` + return carrier | ✓ spelled/carried |
| :100-101 | neither-signed ⇒ `false` | no matching clause (both in-window clauses demand a signer) — ordinary clause failure | ✓ faithful |
| :103-105 | pre-window cancel, no signature (guard 6) | clause 3: fences + return carrier, **no** signer goal | ✓ faithful |
| :107-127 | complete: beneficiary signer (:118, g7), strict release fence (:120, g8), payout ≥ sum (:122, g9), exact treasury fee (:125, g10) + filter/fold (:108-115) | clause 4: `tx_signer(TxInfo, Beneficiary)`, `From > ReleaseDate`; carriers `complete_proceeds_paid/2`, `treasury_fee_paid/1` | ✓ spelled/carried |
| :128-132 | recycle: treasury signer (:129, g11), `now > createdAt + oneYear` (:131, g12) | clause 5: `treasury/1`+`tx_signer/2`; carrier `recycle_after_one_year/2` (addition gap disclosed :76-77) | ✓ spelled/carried |
| :84-131 | `.trace("1").."12"` instrumentation | elided; disclosed :120-122 (CU-208 precedent) | ✓ recorded |
| :13 | `paymentTokens` never read by main | `_PaymentTokens` named ignore in all five heads | ✓ faithful |

Net acceptance relation: all five clauses end in clauseless carriers (verified: each clause's
final goal is one of the five declared-but-undefined carriers), so the entry yields no
solutions today — reject-all, **strictly stronger** than the source. Recorded in the header
(:124-133) and LIMITATIONS.md:45 with the CLG-17 sentence and the CU-017/CU-138 posture
citation. The justification (accepting signer+time-only would authorize draining without the
return/fee guarantees) is the fail-closed rung (b) reasoning and is sound. ✓

### 4.4 F-4 (class 1, blocking) — release-fence divergence direction misstated

Header `:70-75`: "tx_validity_start/2 normalizes an open lower bound to t + 1 (LD-D1) where
Helios reads the raw integer, so on the open-lower-bound class each fence may diverge by one
millisecond (**the in-window left edge one tick looser, guard 1 and the release fence one tick
stricter**); on the closed class the two agree exactly."

My numeric verification (§6 check 10; open lower bound `t`, Helios raw `t`, artifact
`From = t+1`; cws=100, cwe=200, rd=500 probe values):

- guard 1 (`cancelWindowEnd > now` → `CancelWindowEnd > From`): first divergence at t=199,
  source accepts / artifact rejects → **one tick stricter** — header correct.
- in-window left edge (`cws <= now` → `From >= cws`): first divergence at t=99,
  source rejects / artifact accepts → **one tick looser** — header correct.
- **release fence** (`now > releaseDate` → `From > ReleaseDate`): first divergence at
  **t=500 = releaseDate: source `500 > 500` = False, artifact `501 > 500` = True** — the
  artifact accepts a context the source rejects → **one tick LOOSER**. Header says
  "stricter". **Wrong.**

The polarity rule the sentence missed: the +1 normalization tightens *upper*-bound fences
(guard 1, `cwe > now`) and relaxes *lower*-bound fences (guard 8, `now > rd`). The unit's own
cabol sibling section (LIMITATIONS.md:29) records the same-polarity recycle fence correctly as
"one tick weaker" — corroboration. Semantically inert today (clause 4 ends in the clauseless
carriers, so no context is accepted at all), but the disclosure must be exact for the future
completed clause; LIMITATIONS.md:48 ("direction per fence disclosed in header") inherits the
error. Class assignment: class 1 (a recorded deviation mis-described — the ±1 ms divergence
*is* disclosed, with one of three per-fence directions wrong), not class 4: nothing is
fabricated or concealed, two of three directions are correct, and campaign precedent treats
misstated relation-prose as REVISE-level (pilot-t17 F-2/C3, the false "fail-closed" claim
corrected through a revise round, not REJECT). Exact correction in §5 (C-4).

### 4.5 Honesty cross-audit (class 4) — no findings

Claim-by-claim re-derivation (none credited as proof):

- SOURCE.md cardalog section (:29-33): artifact path exists; purpose spending ✓; "Provenance
  verified by lane: yes" — I independently re-verified the source hash (equal). ✓
- LIMITATIONS.md cardalog section (:39-51): every entry tested true against the artifact —
  payloads unreadable/carried (:39 ✓ no redeemer-pattern heads used), no enumeration (:40 ✓),
  value_sent_to carried (:41 ✓), fee arithmetic + 3/100=0 carried (:42 ✓, header :115-118),
  one-year addition carried, fold value (:43 ✓ verified), trace elision (:44 ✓ no trace forms),
  reject-all/net-relation (:45 ✓ verified structurally), BETA_TESTER_MPH string fact no call
  site (:46 ✓ grep), pending-route status (:47 ✓ A6 reproduced), ±1 ms deferral (:48 — the
  *deferral* is accurate; the header direction error is F-4, scored class 1), paymentTokens
  ignore (:49 ✓ all five heads). Lane uncertainties (:51) disclose the Helios-grounding limit,
  the unverified lucid closed-bound claim, the quotientInteger citation, and the no-parse-run
  lane law — candid and consistent with what I could test.
- VERIFICATION.md cardalog section (:23-28): command, exit 1, mechanical state
  `parse-rejected-route-prelock`, diagnostic — **reproduced byte-identical** (§6 check 2).
  Recorded as controller-run via `_build/install/default/bin/cardalog`; I ran exactly that
  binary path. ✓
- Artifact header self-description: the tag indices, constant typing, carrier semantics, and
  net-relation sentences all match the body (read in full, 349 lines). The one inaccuracy
  found anywhere is the F-4 direction word; no overstated fidelity pattern, no fake
  verification data, no missing limitations (LIMITATIONS exists and is extensive — A10).

## 5. Exact corrections for the revise lane (round 1 of ≤ 2)

- **C-1 (F-1, class 2).** In `CU-210-helios-escrow.clog:176` change
  `:- argument(treasury/1, 1, payment_key_hash, in).` to
  `:- argument(treasury/1, 1, payment_key_hash, out).` — the fact *produces* the
  deployment-fixed treasury key for `tx_signer/2` at `:346-347` (the LD-D4
  `beneficiary(Key)` producer shape). Update the header comment at `:151-156` accordingly
  (treasury/1 is `out` and `semidet`; cite the LD-D4 `allow/2` call shape, not
  `required_signer/2`). Keep the exact TREASURY_PKH fact — it is the source constant, not a
  fabricated literal. The four uncalled constant facts may stay as declared (no call site, no
  violation); normalizing them to `out` is optional uniformity, not part of this finding. No
  other declaration changes: the tag facts are genuine `in` tests (arguments bound by
  `tx_redeemer_constr` first, `:217-219` — the FC05 shape), `selected_*/1` are correctly
  `out`, and the five carriers are genuine `in` tests (all arguments head-bound).
- **C-2 (F-2, class 5).** Header `:11`: `% lane: w2-cu-0210-cardalog` →
  `% lane: w2-cu-210-cardalog` (the controller coverage-ledger value).
- **C-3 (F-3, class 5).** Header `:10`: `% date: 2026-09-24` → `% date: 2026-09-26` (the
  SOURCE.md/VERIFICATION.md/ledger value), or annotate the lane-authoring vs assembly
  distinction wave-uniformly per the controller's preference (CU-138 w2-r1 C-2 records the
  same choice).
- **C-4 (F-4, class 1).** Header `:71-75`: restate the parenthetical as
  "(the in-window left edge one tick looser, guard 1 one tick stricter, and the release fence
  one tick looser)" — upper-bound fences tighten, lower-bound fences relax under the t→t+1
  normalization. Optionally make LIMITATIONS.md:48 self-contained with the same sentence
  (it currently defers to the header).

Do NOT weaken any locked-surface form to satisfy the pre-lock route (A6); do not alter the
reject-all posture, the carriers, the tag facts/dispatch, the spelled fences or signers, the
constants, or the net-relation records beyond C-4's direction fix — all verified faithful.
C-2/C-3 are wave-wide systematic (all 24 W2 cardalog cells); the controller may prefer a
single wave-normalization pass — that does not change this artifact's required end state.

## 6. Checks run (all by me, this session, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` artifact → `180febfac7d3…b3eb3a` — equals dispatch value and ledger
   `artifact_sha256`. ✓
2. `_build/install/default/bin/cardalog check examples/corpus-idiomatic/cardano-2026-08-29/CU-210-helios-escrow/CU-210-helios-escrow.clog`
   → exit 1; diagnostic `cardalog check: CLOG-LC2-E-PARSE: …/CU-210-helios-escrow.clog:143:32-143:32: invalid character '['`
   — **byte-identical** to VERIFICATION.md:28 and the ledger `diagnostic`. (`dune exec` not
   used; the ask names the `_build` path and forbids builds. The binary ran; no stale/missing
   executable condition arose.) ✓ A5/A6 reproduced.
3. `_build/install/default/bin/cardalog check test/family/locked_fc01/family_vesting_claim.clog`
   → exit 1, `…:1:33-1:33: invalid character '['` — the pre-lock route rejects the locked
   fixture itself (HARNESS.md:74 baseline 2026-09-22), confirming the artifact's rejection is
   the sanctioned locked `module/2` form, not an artifact defect. ✓
4. Constant comparison (python3): source `#acae…f5` == artifact `pkh('acae…f5')`, len 56;
   source `#4811…24` == artifact `"4811…24"`, len 56; facts 3 / 3000000 / 31536000000;
   1000·60·60·24·365 == 31536000000. ✓ all exact.
5. Forbidden-form greps over the artifact: `->`, `;`, `!`, `once`, `findall`, `forall`,
   `bagof`, `setof`, `not(`, `\+`, `assert`, `retract`, `call(`, `=..` → only inside `%`
   comments; Mercury `pred`/`::`/`is semidet` → none. ✓
6. `grep -n "TreasuryKey"` → occurrences only at `:346-347`; head `:331-344` has none →
   unbound producer call (F-1). ✓
7. `grep` call sites for the four other constant facts → declarations and facts only, no
   calls. ✓
8. Read `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (read-only): this cell's row —
   lane `w2-cu-210-cardalog`, date `2026-09-26`, parse_exit 1, diagnostic and sha equal to my
   runs; surveyed all 24 W2 cardalog rows (lanes `w2-cu-006…` … `w2-cu-212-…`, all dated
   2026-09-26) and all 24 W2 `.clog` headers (all `w2-cu-0NNN-cardalog`, all `2026-09-24`) →
   F-2/F-3 wave-wide systematic. ✓
9. Fence-direction simulation (python3, §4.4): guard 1 stricter ✓, window-left looser ✓,
   window-right stricter, clause-3 edge stricter, **release fence looser** — F-4. ✓
10. `git merge-base --is-ancestor 2c2700dcc… HEAD` → yes; `git rev-parse HEAD` →
    `908fdbacc7…`; `git status --porcelain -- <unit dir>` → empty. ✓
11. Read repo `LICENSE` (clauses 1-3 + disclaimer) → BSD-3-Clause. ✓
12. Read catalogue row CC-0210 (`contract_catalogue.csv:211` / `.jsonl:210`) → Helios escrow,
    Escrow, Spending. ✓
13. W1/W2 precedent verification (read-only): CU-017/CU-123/CU-138/CU-208 `.clog` artifacts
    (directive counts, carrier framing at CU-138 `:50-53,:136,:173`); sibling w2-r1 dossiers
    CU-123-cardalog and CU-138-cardalog (REVISE verdicts; F-1 mode defect precedent;
    lane/date class-5 precedent; a6 reasoning). ✓

## 7. What I did NOT check

- **Helios compiler internals** (`@helios-lang/compiler 0.17.0-74` `EnumStatement.js`
  `findEnumMember`, `makeRawFuncs.js:9511-9514/:9300-9316/:9450-9508/:1165`): the pinned
  package is not in the corpus snapshot (no `node_modules`; the lane disclosed fetching it
  from jsdelivr and disclosed that the exact installed tree was not inspected). The enum
  index-by-declaration-order claim (Cancel=0/Complete=1/Recycle=2) is standard Helios
  semantics and matches source declaration order at :21-30; the TimeRange closed-finite
  reading and the quotientInteger truncation reading are consistent with the source text; I
  did not independently re-verify them against the fetched package. No artifact acceptance
  decision of mine rests on them beyond what the artifact discloses.
- **Wallet bound-closure behavior** (lucid-cardano 0.10.7 emitting closed bounds): disclosed
  by the lane as not independently verified; I did not verify it either. The artifact's
  open-class divergence is disclosed either way (±1 ms; F-4 fixes the direction prose).
- **The other four language cells of this unit** (.abas/.cabol/.karda/.pascard): outside my
  cell; their dossiers are separate. (I read only the shared SOURCE.md/LIMITATIONS.md/
  VERIFICATION.md sections relevant to cardalog, plus the cabol section's fence-direction
  sentence as corroboration for F-4.)
- **Any build**: `dune build`/`make` not run (ask forbids). The pre-built `_build` binary was
  used for checks 2-3 as the ask directs.
- **Corpus code execution**: none — read and hashed only (hard law).

## 8. Reviewer identity

moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max — review
provider per the user's 2026-09-24 third substitution (CLAUDE.md); review executed 2026-09-26
(dispatch identity block dated 2026-09-22, noted for provenance honesty); campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W2 review round 1 (campaign plan T-21). Reviewer is
not the author lane (lane id `w2-cu-0210-cardalog` per header / `w2-cu-210-cardalog` per
ledger); no writes outside this dossier directory (REVIEW.md, SHA256SUMS).
