# T-31 final closure spot-audit — sample W2 (deterministic hash-ordered)

- **Reviewer:** GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution
  (CLAUDE.md). Reviewer is not any artifact's author lane.
- **Date:** 2026-09-30. Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
- **Task:** T-31 Stage-4 closure spot-audit of two accepted W2 artifacts. Fresh six-class
  re-scores; the earlier ACCEPT verdicts carry no credit. Unit docs (SOURCE.md /
  LIMITATIONS.md / VERIFICATION.md) were audited as controller-assembled records, not
  taken as proof.
- **Leg verdict: ACCEPT** — both sampled cells hold in all six rubric classes.

## Cells

| Cell | Artifact | Recorded state |
|---|---|---|
| CU-008-cardano-foundation-template-bet-scalus × cabol | `examples/corpus-idiomatic/cardano-2026-08-29/CU-008-cardano-foundation-template-bet-scalus/CU-008-cardano-foundation-template-bet-scalus.cabol` | parse-rejected-route-prelock |
| CU-012-cardano-foundation-template-crowdfund-sc × karda | `examples/corpus-idiomatic/cardano-2026-08-29/CU-012-cardano-foundation-template-crowdfund-sc/CU-012-cardano-foundation-template-crowdfund-sc.karda` | parse-rejected-route-prelock |

---

## 1. CU-008 × cabol (Bet / wager, BettingValidator.scala, MIT)

### 1.1 Provenance (class 5)

- `shasum -a 256` on the artifact → `ac44909c…1b21f3`, exactly the pinned value.
- `shasum -a 256` on
  `…/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/bet/fullstack/scalus/BettingValidator.scala`
  → `1f4d9ab4…0a7322`, exactly the pinned source of record. Pinned commit `cbc86fc5…`,
  path `bet/fullstack/scalus/BettingValidator.scala`, license MIT — all match corpus row
  CC-0008 and the header block (`.cabol:1-12`).
- Header A1 block complete: unit-id, corpus-row, repo, commit, path, sha, license,
  purpose (`spending+minting`), base-commit, date, lane (`w2-cu-008-cabol` — matches the
  coverage.jsonl row), reviewer `queued` (the correct final state per CBL-30(1): the
  controller records the reviewer in the ledgers, and the artifact is hash-pinned).
- No `SCRIPT-PURPOSE.` sentence on the tagged LINKAGE, per CBL-04/LD-C3; purpose stated
  in the banner ✓.

### 1.2 Mechanical gate (class 6)

- Ran `_build/install/default/bin/cabol parse <artifact>` → **exit 1**, first diagnostic
  `<artifact>:179:36: Syntax error` on the `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line —
  byte-identical location to the recorded state of record and to VERIFICATION.md's cabol
  entry.
- A6(a) confirmed twice over: the rejected line is the locked fixture's own form
  (`test/family/locked_fc01/family_vesting_claim.cabol:10`), and running the same route
  on the locked fixture reproduces the identical rejection (`exit 1`, `Unknown keyword
  '0'` at `10:36`) — the rejection is a property of the pre-lock route, not of an
  unsanctioned construct. A6(b) confirmed: the failure is logged in VERIFICATION.md and
  reproduced by me.
- VERIFICATION.md records all five unit languages with command, exit, state, first
  diagnostic; the pinned baseline `2c2700dcc…` and the A5/A6 law are stated.

### 1.3 Fidelity (class 1) — leg-by-leg against BettingValidator.scala

Translated and verified against source line numbers (all banner/LIMITATIONS citations
spot-checked against the source read; all accurate):

- Inline-datum-required shape (:84-89) → `IF CONFIG-DATUM IS NOT OMITTED … ELSE REJECT
  "INITIAL BET DATUM MUST BE INLINE"` (artifact:240,435), with the inline-vs-hashed
  coarsening disclosed (LIMITATIONS cabol §inline-vs-hashed).
- Join: single continuing script output (:97-108) → `count-tx-outputs-at-script == 1`;
  player2 empty sentinel (:109-112) → `data-equals(PLAYER-2, x"")`; joiner signature
  (:127-130) → field-1 read + `VALIDATE SIGNATURE OF WS-JOINER`; unchanged player1 /
  oracle / expiration (:131-138, :151-154) → field reads + `FUNCTION EQUALS-BYTES` /
  int compare; self-bet and oracle-conflict inequalities (:139-146) → `data-equals == 1`
  rejects; exact doubling (:147-150) → `sum-input/sum-output-value-at-script` +
  `COMPUTE … * 2`; join-before-expiration fence (:155-158) → `IS BEFORE` on EXPIRATION,
  backed by the enforced newExpiration pin. AnnounceWinner: payout idx >= 0 (:162-165);
  winner ∈ {player1, player2} (:168-171) via OR-flag; joined guard (:172-175); oracle
  signature (:185-188); strict post-expiry fence (:189-192); payout proxy (below).
  Timeout: post-expiry fence (:203-206); exactly-one-bet-input (:215-218) → input
  census; refund floors (:226-242) → `value-paid-to-pubkey >= floor`, full pot unjoined
  / stake = pot/2 each joined (truncated division, matching Scala BigInt `/`).
- Disclosed gaps, each recorded with source cites in banner and LIMITATIONS cabol
  section: bet-token identity/presence/burn legs (V002 :113-121, V005 :193-199,
  V003/V011 burn :219-225 — the per-(policy,name) probes cannot enumerate the
  source-chosen token name, betTokenName :244-248); full address equality incl. staking
  credential (V016 :122-126); AnnounceWinner indexed payout shape and `>= bet-value`
  floor, replaced by the disclosed `value-paid-to-pubkey(winner) > 0` proxy (CU-007
  precedent); the whole mint arm (multipurpose source, one TAG 1 LINKAGE — mint
  invocations reject at the boundary decode); TIMEOUT signer OR tightened fail-closed
  to player1 (CBL-28(b) posture, banner reasoning given); JOIN doubling computed over
  the aggregate of script inputs (stronger, disclosed).
- Net-acceptance-relation sentence present (banner:113-128; LIMITATIONS cabol final
  entry) and logically consistent with the legs — I independently checked the two
  non-trivial directions: extra script inputs only tighten the doubling requirement
  (OUT = 2·Σᵢᵿ > 2·v_own ⇔ source), and an unresolved `WS-OWN-HASH` placeholder makes
  JOIN/TIMEOUT censuses read 0 → fail closed.
- Time-fence strictness independently verified: read the vendored Scalus source
  (`repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/
  cardano/onchain/plutus/v1/Contexts.scala:253-267`) — `isEntirelyAfter`: closed lower
  bound accepts iff `time < from`, open iff `time <= from` (⇔ effective bound > t);
  `isEntirelyBefore` mirror on the upper bound; non-finite → false. The cited lines and
  semantics match the banner exactly; `IS AFTER`/`IS BEFORE` are the correct spellings.

### 1.4 Surface legality (class 2)

- Locked tagged LINKAGE shape is the locked fixture's own (SCRIPT-CONTEXT/TX-INFO TAG 0,
  FILLER + `*>`, TIME-RANGE POSIX-TIME-RANGE, SIGNATORY PAYMENT-KEY-HASH OCCURS DYNAMIC,
  SPENDING-INFO TAG 1, OPTIONAL datum) — LOCK:9-43.
- All eight CALL spellings exist in the shipped probe dispatch table at the base pin —
  verified via `git show 2c2700dcc…:src/cps/transform.ml` (table lines 3570-3601:
  value-paid-to-pubkey, count-tx-inputs/outputs-at-script, sum-input/output-value-at-
  script, read-output-datum-field-int/-bytes, data-equals) and at HEAD; operand arity
  matches the implementations (e.g. `value_paid_to_pubkey` at transform.ml:2777-2796
  takes (pkh, policy, name) + RETURNING; `read_output_datum_field_bytes` at :3370-3389
  takes (script-hash, integer-literal index)).
- `FUNCTION EQUALS-BYTES(…)` is in the grammar's intrinsic catalogue
  (`docs/CABOL - Formal Grammar Specification.md:210`) with FUNCTION syntax at :169/:202
  and FC05 attestation (`FC05-vault-claim-cancel/cabol/ref.cabol:78`).
- `COMPUTE` grammar-sanctioned (:143); `VALIDATE TIME-RANGE IS ( AFTER | BEFORE )`
  grammar-sanctioned (:150); `EVALUATE MATCHING … WHEN CONSTR n (binds)` is FC05's
  locked pattern (:69-83), and the zero-field `WHEN CONSTR n ()` spelling is a
  campaign-established convention (66 accepted corpus artifacts, e.g. CU-005/CU-006/
  CU-007).
- `PIC X(28) VALUE SPACES` own-hash placeholder is the CBL-30(3) disclosed form;
  `VALUE x""` is the CU-040 idiom as claimed (verified in
  `CU-040-…-vault-scalus.cabol:155-158`, same WS-ADA group shape).
- No imports, no embedded UPLC, no host-language code (A7); single self-contained file
  (CBL-24).

### 1.5 Idiomaticity (class 3)

Reads like the canonical set: provenance + datum-shape banner (FC05 style), numbered
policy steps before PROCEDURE (FC04 style), `WS-` scratch groups (CBL-21), verb-noun
paragraph `VALIDATE-BET.` (CBL-20), distinct REJECT reason literals (CBL-07), qualified
`OF` access (CBL-12), ACCEPT as the last statement of the accepting branch (LOCK shape).
No findings.

### 1.6 Honesty (class 4)

Every banner claim I could ground was grounded and held: the base-pin probe-table claim
(true, verified), the CU-040 idiom citation (true), the vendored-Scalus line citation
(true, exact), the fail-closed placeholder behavior (consistent with probe semantics),
the net-relation directions (checked). LIMITATIONS.md carries explicit w2-r1
self-corrections ("replaces the earlier 'no output introspection' record, which was
false at the base pin") — the record corrects itself against reality rather than
overstating. No overstatement, no missing limitation, no fabricated verification data.
Clean.

**CU-008 × cabol: zero blocking findings. ACCEPT stands.**

---

## 2. CU-012 × karda (Crowdfunding, Crowdfunding.scala, MIT)

### 2.1 Provenance (class 5)

- `shasum -a 256` on the artifact → `e66fadb4…bfc42e`, exactly the pinned value.
- `shasum -a 256` on `…/cbc86fc5d5a2/crowdfund/fullstack/scalus/Crowdfunding.scala` →
  `b5e1b0d1…155b1`, exactly the pinned source of record. License MIT matches corpus row
  CC-0012 (the Scala file's blueprint objects self-describe Apache-2.0 at :794/:811, but
  the corpus row's MIT is the unit license of record — correctly used in the header).
- Header A1 block complete; lane `w2-cu-012-karda` matches the coverage.jsonl row;
  purpose token `spending/minting` matches the controller-reconciled karda row in
  SOURCE.md. Reviewer token carries a lane parenthetical — see note N-2.

### 2.2 Mechanical gate (class 6)

- Ran `_build/install/default/bin/karda check <artifact>` → **exit 1**,
  `karda syntax line 1, column 1-line 1, column 1: unexpected character` — identical to
  the recorded state of record and VERIFICATION.md's karda entry.
- A6(a) confirmed: the rejection point (1:1) is the locked layer's slash-comment form —
  `family_vesting_claim.karda:1` — and running the same route on the locked fixture
  reproduces the identical diagnostic (exit 1, same message), matching the style guide's
  Verification note. A6(b) confirmed: logged in VERIFICATION.md, reproduced by me.

### 2.3 Fidelity (class 1)

- The locked combinator fixes purpose, raw ABI, datum presence and type, and passes no
  redeemer, so Action dispatch is inexpressible (KRD-15(4)); the artifact states the
  Withdraw settlement path's three expressible conjuncts in source order with the
  source's own message strings: strict post-deadline (:443-446), goal reached
  (:449-452), recipient signs (:455-458). All three line cites verified against the
  source read.
- Every other leg is a recorded gap with accurate line citations (spot-checked
  :263-264, :294/:333, :266-274, :296-307, :367-431, :461-505, :523-526, :544-548,
  :551-578, :60-64, :153-244, :674-766, :768-776): mint halves kept as contract prose
  with no minting entry exported (KRD-15(2), CU-084/CU-201 disposition); input/output/
  value/mint traversals dropped (KRD-15(5)/(6)); donation-UTxO spends reject on the
  required-Just CampaignDatum decode (KRD-15(3)).
- Datum shape: constrType tag 0, six fields in source order (:33-41) — matches the
  source's CampaignDatum field order exactly; the unattested integer/policy-id field
  spellings are assigned to the datum module per the adjudicated CU-019/CU-144
  convention and recorded in LIMITATIONS.
- The net-acceptance-relation claim is logically sound — I verified the two exclusivity
  arguments independently: a source-accepted Donate requires effective upper bound <
  deadline while the artifact requires effective lower bound > deadline (contradiction
  for any nonempty interval), and Reclaim requires totalSum < goal against the artifact's
  `>=` (mutually exclusive); the weaker direction (admission under any redeemer,
  unconstrained payouts/burns/continuation) is exactly the KRD-15(5)/(6) remainder.
- Strict `>` spelling independently verified against the vendored Scalus source
  (Contexts.scala:253-259; same read as §1.3): over the `tx[`validity;`from]` effective
  lower-bound view (closed→t, open→t+1 ms, KRD-09) every finite arm of isEntirelyAfter
  reduces to `F > t`. Correct.

### 2.4 Surface legality (class 2)

The artifact is token-for-token on the locked layer: slash-comment header (KRD-02);
`imports:`PlutusV3`CampaignDatumV1;` (KRD-03/KRD-14 — the fixture's own
`VestingDatumV1` import likewise resolves from the installed module set, not in-tree;
disclosed in header and LIMITATIONS); `crowdfundLogic:{[tx;datum] … 1b };` with three
distinct-message `require` guards (KRD-03/KRD-07); symbol-key lookups with the
paren-before-infix convention (`(datum`totalSum)>=datum`goal`, `(datum`recipient) in
tx`signatories`) and the documented index-at-depth view `tx[`validity;`from]`
(KRD-06/KRD-09); `spendingValidator` + `exportValidator` pair with explicit entry
selection (KRD-03/KRD-05); lowerCamelCase names (KRD-11); no minting combinator
fabricated, no dossier algebra, no pre-lock preamble mixing (KRD-01/KRD-13). The
datum-vs-datum comparison (totalSum >= goal) uses only sanctioned comparisons over two
checked datum fields — LIMITATIONS flags it as novel and invites reviewer confirmation;
I confirm it sanctioned (no traversal, no new construct).

### 2.5 Idiomaticity (class 3)

Structural clone of the locked fixture's five-part shape with the guard ladder in place
of the fixture's two requires; comments interleaved per-leg like sibling accepted
artifacts (CU-026). Reads like `family_vesting_claim.karda`. No findings.

### 2.6 Honesty (class 4)

The header's mapping and net-relation paragraphs are precise and line-accurate; the
LIMITATIONS karda section explicitly discloses what the lane did not independently
verify ("I did not independently read Scalus Interval sources") while relying on the
CU-008 adjudicated pin — and my independent read of the vendored Scalus confirms the
pin is correct. No overstatement; limitations complete (mint halves, dispatch, fences,
traversals, identity literals, module spellings, donation-UTxO class, net relation).
VERIFICATION.md data matches my reproduction. Clean.

**CU-012 × karda: zero blocking findings. ACCEPT stands.**

---

## 3. Non-blocking observations (recorded for the controller; no revise round demanded)

- **N-1 (both cells) — header date field vs controller records.** Both artifacts carry
  `date: 2026-09-24` (the W2 lane authoring date) while SOURCE.md and coverage.jsonl say
  2026-09-26 (the r1-revision/review finalization date). Within each unit the siblings
  split: adabasic/pascard were corrected to 09-26 by their round-2 reviewers (CU-008
  adabasic F-1/F-2), cabol/karda/cardalog retain 09-24. Campaign-wide the authoring-date
  reading dominates (111 artifacts at 2026-09-24, 158 at 2026-09-22 vs 9 at 09-26), and
  the revise rounds are separately recorded in LIMITATIONS/coverage, so the field is not
  fabricated or missing — but the unit-internal inconsistency is a normalization
  candidate for the controller, not an artifact defect.
- **N-2 (CU-012) — reviewer token spelling.** `queued (a senior review is pending; you
  never self-accept)` instead of bare `queued` (KRD-19(1)). The CU-022 form, already
  acknowledged in campaign records; conveys queued, no self-acceptance. Cosmetic.
- **N-3 (both cells) — purpose-token separator.** `spending+minting` (CU-008 cabol) vs
  `spending/minting` (CU-012 karda) across the campaign; both match their units'
  controller-reconciled SOURCE.md rows. Cosmetic.

## 4. Checks run (this review, this session)

1. `shasum -a 256` — artifact ×2, corpus source ×2 (all four match the pins).
2. `_build/install/default/bin/cabol parse <CU-008 artifact>` → exit 1, 179:36 (matches
   record).
3. `_build/install/default/bin/karda check <CU-012 artifact>` → exit 1, line 1 col 1
   unexpected character (matches record).
4. Same two routes on the locked fixtures (`test/family/locked_fc01/
   family_vesting_claim.{cabol,karda}`) → identical rejections at the same construct
   class (cabol 10:36 `Unknown keyword '0'`; karda 1:1 unexpected character) — A6 route
   property confirmed.
5. `git show 2c2700dcc…:src/cps/transform.ml | grep` — all 8 CALL probe spellings present
   in the base-pin dispatch table (and at HEAD).
6. Greps of the grammar spec (EQUALS-BYTES :210, FUNCTION :169/:202, COMPUTE :143,
   TIME-RANGE IS (AFTER|BEFORE) :150), the FC00-FC07 set (FC05 EVALUATE MATCHING /
   FUNCTION usage), LOCK fixtures, CU-040 (VALUE x"" idiom), corpus-wide `WHEN CONSTR n
   ()` convention (66 artifacts).
7. Read of the vendored Scalus `Contexts.scala:240-270` (interval semantics) at
  `repositories/scalus3/scalus/ea3f939bdc3b/…` in the read-only corpus.
8. Reads of both units' SOURCE.md / LIMITATIONS.md / VERIFICATION.md, both style guides
   (sections/cabol.md, sections/karda.md), REVIEW-RUBRIC.md, coverage.jsonl and
   review-log.jsonl rows for both cells (prior verdicts treated as context only).

No writes outside this dossier. No corpus code executed (source files only read). No
builds or makes run; both gate binaries were present and current at HEAD.
