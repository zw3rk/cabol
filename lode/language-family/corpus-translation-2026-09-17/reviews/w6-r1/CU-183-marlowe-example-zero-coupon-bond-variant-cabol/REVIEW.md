# REVIEW — CU-183-marlowe-example-zero-coupon-bond-variant x cabol (W6 round 1, campaign plan T-21)

**VERDICT: ACCEPT** — zero blocking findings in any of the six rubric classes.
**a6_confirmed: true.** Recommended coverage state: **accepted-pending-route**
(the pre-lock route rejects at the artifact's first locked-surface form,
`.cabol:351:36` — the `01 SCRIPT-CONTEXT USAGE DATA TAG 0.` line, which is
byte-identical to the locked fixture LOCK's own line 10 and takes the same
rejection class LOCK itself takes (`Unknown keyword '0'`); the failure is
reproduced and logged this session — §6 — and every surface form the artifact
uses is authority-sanctioned — §2). Remaining notes are non-blocking
observations (O-1..O-5); none consumes a revise round.

Reviewer identity: **GLM-5.3** (`account:zai-individual-coding-plan/GLM-5.3`),
fresh context, reasoning max — review provider per the user's 2026-09-28
fourth substitution direction (CLAUDE.md), after the Kimi allowance was
exhausted. Review date 2026-09-30; campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W6 review round 1 (campaign plan
T-21). Reviewer is not the author lane (lane `w6-cu-0183-cabol`); no
translator self-report was requested, reconstructed, or consulted (bias
control, plan §9) — the unit companions (SOURCE.md / LIMITATIONS.md /
VERIFICATION.md) were audited as claims, never credited as proof.

Artifact reviewed (pinned bytes):
`examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.cabol`
— sha256 re-computed this session:
`1d61343b319827af1df10fa569409ef09618fab9bb00099a31c3fa40bdee8b23` — matches
the review ask's pin (731 lines, read in full).

Source of record (read IN FULL this session, 204 lines):
`/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/marlowe-lang/marlowe-cardano/99f432d8ef9d/marlowe-cli/test/inline/role-based/cli/zero-coupon-bond-delayed-timeout.yaml`
— sha256 re-computed this session:
`0c35e640030c169cdbba9276e763bc204a6cda57afdbd72b62f0c274572dec1f` — matches
the ask's expected pin. Corpus row CC-0183, license Apache-2.0 (A8: permissive
source, no GPL/AGPL decision needed; header carries the identifier —
`.cabol:7`).

W6 track framing (per the ask): the corpus source is a Marlowe contract
definition (a marlowe-cli scenario whose `Initialize.source:` block, yaml
35-87, embeds the contract), not a raw Plutus validator. Fidelity is judged
against the pinned Marlowe V1 semantics the artifact cites, read at the row
pin this session, and against the unit's declared subject selection.

---

## 1. Fidelity (blocking) — PASS

Every policy-bearing literal, branch, operator, and state transition of the
source's contract tree (yaml 36-87) is traceable in the artifact:

- **Principal 50000000** (yaml 40 `deposits: 50000000`) → `WS-PRINCIPAL PIC
  S9(18) USAGE COMP-5 VALUE 50000000.` (`.cabol:292`), enforced at
  `.cabol:513-515` (`WS-D0-QTY IS NOT EQUAL TO WS-PRINCIPAL`).
- **Interest 3000000 and the AddValue fold** (yaml 61-63 `add: 50000000` /
  `and: 3000000`) → `WS-INTEREST ... VALUE 3000000.` (`.cabol:293`) and
  `WS-REPAY ... VALUE 53000000.` (`.cabol:294`), enforced at `.cabol:651-653`.
  The fold claim is real: `evalValue ... AddValue lhs rhs -> eval lhs + eval
  rhs` at pinned `Semantics.hs:471` (read this session).
- **Role parties** (yaml 39, 55, 60, 80 — all four spot-checked exact) →
  `WS-LENDER-ROLE PIC X(15) VALUE "LenderRoleToken"` / `WS-BORROWER-ROLE
  PIC X(17) VALUE "BorrowerRoleToken"` (`.cabol:297-298`); widths are the
  exact string lengths (15 and 17 chars — verified by count), compared
  like-for-like via `FUNCTION EQUALS-BYTES` in both deposit arms
  (`.cabol:471-515, 609-653`). The Marlowe encodings are correct: pinned
  `Semantics/Types.hs:122-126` `data Party = Address ... | Role TokenName`
  → `WHEN CONSTR 1 (WS-D0-ROLE)` = Role, `WHEN CONSTR 0 (WS-D0-DISCARD)` =
  Address (rejects); `Types.hs:170` `data Token = Token CurrencySymbol
  TokenName` → `WHEN CONSTR 0 (WS-D0-POL, WS-D0-NAME)` (`.cabol:499-512`).
- **Deposit equality operator** — all four equality legs of `applyAction`
  (account, party, token, quantity==evalValue) are spelled per arm; pinned
  `Semantics.hs` window 681-696 read this session confirms exactly those four
  conjuncts (`accId1 == accId2 && party1 == party2 && tok1 == tok2 && amount
  == evalValue env state val`).
- **The variant's defining difference — `relative: 240` at both timeout
  nodes** (yaml 83, 86 — both verified): there is no absolute constant in
  this source, and the artifact does not fabricate one. The deadline is
  relocated into the state datum (`Constr 0/1 [minTime, deadline]`,
  `.cabol:404, 424`) with a carry leg pinning it across the state transition
  (`.cablo:564-568`). The one-deadline-for-both-nodes premise is true at the
  pin: `rewriteTimeouts (Now n) ... A.rewriteBottomUp` turns each
  `{"relative": 240}` into `n + 240s` in ms (`duration * 1_000_000`
  microseconds — `ParametrizedMarloweJSON.hs:152-158`, the `let diff` line at
  :157), and `doRewriteParametrizedMarloweJSON` captures ONE `n <- now` per
  whole-tree decode (`ParametrizedMarloweJSON.hs:315-320`, the single
  `rewriteParametrizedMarloweJSON ... n json` call at :223) — read this
  session. The relocation is disclosed as a CBL-30(3) instance/trust-model
  note (`.cabol:81-105`) and recorded in LIMITATIONS.md ("The datum-shape
  divergence from CU-169 ([minTime, deadline] vs [minTime]) is the
  source-driven relocation").
- **Fence semantics** — the deposit fence is the strict `endTime < timeout`
  leg of the When reduction (pinned `Semantics.hs:620-630` read this session:
  `endTime < timeout -> NotReduced`; `timeout <= startTime ->` timeout
  continuation; else `AmbiguousTimeIntervalReductionError`), spelled
  `IF WS-TO IS NOT LESS THAN WS-DEADLINE / REJECT` (`.cabol:461-463,
  600-602`). The close fence is `timeout <= startTime` with the trimmed
  `startTime = max(low, minTime)` of `fixInterval` (pinned
  `Semantics.hs:445-461`: `newLow = max low curMinTime`; `IntervalInPastError`
  when `high < curMinTime`), spelled as two legs rejecting only when BOTH
  `WS-FROM < WS-DEADLINE` and `WS-MIN-TIME < WS-DEADLINE`
  (`.cabol:696-700, 719-723`) — algebraically `deadline <= max(from,
  minTime)`, i.e. exactly the source's close reduction, with the ambiguous
  span (both legs true, `to >= deadline`) rejecting as the source errors. The
  IntervalInPastError preamble (`IF WS-TO IS LESS THAN WS-MIN-TIME / REJECT`,
  `.cabol:406-409, 426-429`) covers `endTime < minTime`. The pre-timeout
  close rejection is the source's own `TEUselessTransaction` (pinned
  `Semantics.hs:821-822` read this session: `if not reduced && (notClose
  contract || ...) then Error TEUselessTransaction`) — exactly what the
  scenario's `ShouldFail` step (yaml 162-170) asserts, and the post-`Sleep
  240` close (yaml 173-175, 177-186) accepts.
- **Payment mapping** — Pay to Party (Role) leaving the contract value
  unchanged is real: pinned `Semantics.hs:576-581` `giveMoney` (`Party _ ->
  accounts` unchanged, `ReduceWithPayment (Payment ...)`), and the pinned CLI
  pays Party (Role) to the role-payout validator with datum `(rolesCurrency,
  role)` (`Run.hs:763, 777-782` read this session). The lender arm's
  conservation leg (`.cabol:575-583`) and the borrower/close arms' count-zero
  legs (`.cabol:672-676, 705-709, 724-728`, with empty-account `refundOne` at
  pinned `Semantics.hs:594-598`) follow.
- **Role authorization** — the value-spent role-token probe is grounded:
  pinned `Run.hs:1069-1075` ("Extract the roles needed to authorize the
  inputs" / `IDeposit _ (Role role) _ _ -> role : roles inputs`) and the
  `singleton (mtRolesCurrency ...) role 1` output (in the :1088-1095 window)
  — read this session.
- **State transitions** — the two-When tree's transitions are all spelled:
  Constr 0 state + Constr 0 input → lender-deposit arm; Constr 1 + Constr 1 →
  borrower arm; cross-arm inputs rejected with distinct literals
  (`.cabol:416-419, 436-439`); Constr 2 (the disclosed model encoding of the
  empty-input reduction — pinned `applyAllInputs` with `[]` at
  `Semantics.hs:758-795`, the `[] -> ApplyAllSuccess` arm at 776-782) closes
  from either state. The redeemer-tag and state-datum encodings are honestly
  labelled "this model's, not the source's" (`.cabol:129-132, 107-136`).

No silent simplification found: the two inexpressible legs (payout delivery
to the role-payout validator; the continuation state tag) are fail-closed
AND recorded (LIMITATIONS.md cabol section, entries 1-2; banner
`.cabol:206-230`); the multi-input collapse, instance-blind probes, ADA-only
conservation, and VALUE-SPACES placeholders are all recorded (entries 3-5).

**A9 purpose:** spending, preserved — subject selection (the Initialize
`source:` contract is the on-chain subject; CreateWallet/Mint/AutoRun/
Prepare/CheckBalance/Withdraw are scenario plumbing) follows CBL-29 and is
disclosed in the banner (`.cabol:49-79`) with the dropped alternative named.
The pinned validator-blob fact is true (`Scripts.hs:9-10`:
`marloweValidator = $(readPlutusScript "scripts/marlowe-semantics.plutus")`
— read this session), so rendering policy from the pinned reference
semantics module is the right move for this track.

## 2. Surface legality (blocking) — PASS

Judged by sanction, not by route acceptance (per the ask). The route rejects
at the FIRST locked form (line 351) and never sees the rest, so every form
was checked against authorities:

- **Locked LINKAGE verbatim from LOCK** (`test/family/locked_fc01/
  family_vesting_claim.cabol`, read in full this session): `01 SCRIPT-CONTEXT
  USAGE DATA TAG 0.` (LOCK:10 = `.cabol:351`), `02 TX-INFO ... TAG 0`
  (LOCK:11), `03 FILLER USAGE DATA. *> …` (LOCK:12-29 pattern =
  `.cabol:353-369`), `03 TIME-RANGE USAGE POSIX-TIME-RANGE.` (LOCK:19 =
  `.cabol:360`), `02 REDEEMER USAGE DATA.` (LOCK:31 = `.cabol:373`),
  `02 SPENDING-INFO USAGE DATA TAG 1.` / `03 SPENDING-REF USAGE DATA TAG 0.`
  / `04 TX-ID PIC X(32) USAGE BYTE-STRING.` / `04 TX-INDEX USAGE INTEGER.`
  (LOCK:34-37 = `.cabol:375-378`). Column layout compared byte-exact with
  `cat -A`: identical leading-space hierarchy (7/10/13).
- **`USAGE DATA OPTIONAL` without TAG** (`.cabol:383`) — the sum-type datum
  spelling, sanctioned by the accepted CU-142 precedent
  (`CU-142-…cabol:268`, w4-r1 ACCEPT observed in
  `reviews/w4-r1/CU-142-…-cabol/REVIEW.md`) and commented as the CU-017/CU-142
  spelling in the artifact itself (`.cabol:379-382`).
- **`EVALUATE MATCHING`** — grammar-shipped (AGENTS-documented surface);
  nested inside WHEN branches and applied to WORKING-STORAGE bind targets is
  the accepted CU-142 spelling (`CU-142:280-298, 424-426`); two-field binds
  are FC05-canonical (CBL-15, `FC05:68-88` `WHEN CONSTR 0 (TL-OWNER-PK,
  TL-UNLOCK-TIME)`); empty binds `WHEN CONSTR 2 ()` are accepted precedent
  (`CU-142:309`; also CU-005/CU-006/CU-008/CU-146 and others outside W6).
  Every EVALUATE MATCHING in the artifact carries WHEN OTHER (checked at
  `.cabol:403-446, 410-423, 430-443, 471-484, 485-498, 499-512, 609-622,
  623-636, 637-650`).
- **CALL spellings** — all eight (`tx-valid-from`, `tx-valid-to`,
  `value-spent-of-asset`, `count-tx-inputs-at-script`,
  `count-tx-outputs-at-script`, `read-output-datum-field-int`,
  `sum-input-value-at-script`, `sum-output-value-at-script`) exist in the
  compiler at the base pin (grep of `src/cps/transform_v3_helpers.ml`,
  `src/cps/transform_context.ml`, `src/cps/transform.ml` — all 8 hit) and in
  20+ accepted corpus artifacts across W1-W5 (e.g. CU-035 pilot
  `:176-178`, CU-008:266-270, CU-146:310-312). Bare-literal CALL operands
  (`USING WS-OWN-HASH 0`) match CU-008:266-270 and CU-213:481-483.
- **`FUNCTION EQUALS-BYTES`** — in the GRAMMAR §6 catalogue
  (`docs/CABOL - Formal Grammar Specification.md:210`) and implemented
  (`src/cps/transform_expr.ml:1150`); `IF NOT FUNCTION EQUALS-BYTES(…)`
  matches accepted CU-142:360-415 spelling.
- **`VALUE x""` hex-empty literals** (`.cabol:306-307`) — accepted precedent
  (CU-142:192-193 and 8+ W1-W5 artifacts).
- **CBL-04** — no `SCRIPT-PURPOSE.` on the tagged LINKAGE (correct per the
  locked rule; purpose stated in the header banner `.cabol:8`).
- **CBL-01/02/05/06/07/20/21/22/23/24** — four divisions in order, fixed
  columns (audited mechanically then byte-compared to LOCK),
  `COMPILER-TARGET. CARDANO-UPLC-V3.`, named verb-shaped paragraphs, ACCEPT
  last (`.cabol:447`) with distinct reason literals on every rejection,
  contract id derived from the unit id, `WS-` scratch prefixes, exemplar PIC
  conventions (`X(28)` for hashes, `S9(18) COMP-5` for times/amounts),
  column-7 comment banners, single self-contained file — no COPY/import/
  embedded UPLC/host-language code (A7). No invented syntax found; no
  cross-language leakage found.

## 3. Idiomaticity (quality) — PASS

The artifact reads like the canonical state-machine family: numbered
policy-step comments in source order, per-branch distinct REJECT literals,
banner-documented datum/redeemer encodings, CU-142/CU-169 composition. The
deadline fence via `CALL "tx-valid-from"/"tx-valid-to"` probes rather than
`VALIDATE TIME-RANGE` is the established CU-089/CU-136 deadline idiom (the
cited units themselves use it; 23 corpus artifacts including W1-W5 rows
CU-027/040/089/123/135/136/138/212/225/227) and is the right spelling here,
since the deadline arrives as a bound integer datum field rather than a
LINKAGE-typed range field. No CBL-nn violations to cite.

## 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md / LIMITATIONS.md / the artifact banner was
audited; none overstated, none fabricated:

- **All ~20 pinned-source citations verified this session** (ranges listed
  in §1): several exact to the line — `evalValue` AddValue at
  `Semantics.hs:471`; When reduction at `:620-630`; `applyAllInputs` at
  `:758-795` with the `[]` arm at `:776-782`; `TEUselessTransaction` at
  `:821-822`; `type AccountId = Party` at `Semantics/Types.hs:140`;
  TimeInterval "inclusive of both endpoints" at `:154-155`; `IDeposit
  AccountId Party Token Integer` at `:338`; FromJSON field order
  into_account/input_from_party/of_token/that_deposits at `:352-356`;
  `rewriteTimeouts` at `ParametrizedMarloweJSON.hs:152-158` with the µs
  multiply at `:157`; the single whole-tree rewrite call at `:223`; the
  precompiled blob at `Scripts.hs:9-10`; roles extraction at
  `Run.hs:1069-1075`; role-payout address/datum at `Run.hs:763, 777-782`.
  Two trivial drifts (O-1 below) are ±1-3 lines with identical substance.
- **yaml line cites spot-checked exact**: 1, 21-27, 35-87, 36-87, 39/55/60/
  80, 40, 41-43/48-50/64-66/73-75, 58-81, 61-63, 82-84, 83, 85-87, 86, 144,
  162-170, 173-175, 177-186 — all match the read file.
- **LIMITATIONS.md cabol section matches reality** — each of its six entries
  corresponds to an actual artifact fact (keyed fail-closed legs
  `.cabol:588, 681`; unprobeable tag gap disclosed `.cabol:212-220`;
  census narrowing `.cabol:529-535`; ADA-only `.cabol:239-242, 575-583`;
  placeholders `.cabol:300-302`; no-parse-run lane note consistent with
  controller-run VERIFICATION.md).
- **Net acceptance relation stated per CBL-28** (`.cabol:244-266`) and
  correct on my own analysis: deposit arms enforce the expressible prefix
  decision-for-decision then reject (strictly stronger, accepting nothing);
  close arms decision-exact (fence algebra above); the "as shipped"
  placeholder behaviour claims (role probe reads 0 → deposit legs reject;
  close count-zero leg reads 0 and passes) are internally consistent with
  the leg order in the paragraphs (leg 3 rejects before leg 4's
  "STATE INPUT NOT FOUND", exactly as the banner words it,
  `.cabol:196-202`).
- **VERIFICATION.md parse record reproduced exactly** — see §6.
- SOURCE.md's "Model follows accepted sibling CU-169" was checked: CU-169
  cabol's w6-r1 dossier carries `VERDICT: ACCEPT (accepted-pending-route …)`
  (observed this session), so the claim is accurate as of this review.

## 5. License / provenance (blocking) — PASS

Header block complete and correct (A1): unit-id (`.cabol:1`), corpus-row
CC-0183 (`:2`), repo (`:3`), pin `99f432d…` (`:4`), path (`:5`), source
sha256 `0c35e64…` (`:6`, verified by me), license Apache-2.0 (`:7`), purpose
spending (`:8`), base commit `2c2700dcc…` (`:9`, matches the campaign pin),
date 2026-09-30 (`:10`), lane `w6-cu-0183-cabol` (`:11`), reviewer `queued`
(`:12`) — correct for a first-round artifact per the ask (the
`queued`-plus-reviewer-id form is for artifacts already through an earlier
round). Lane id follows the wave-dominant unit-based convention (see O-3).
CBL-30(1) respected: no self-filled reviewer token.

## 6. Parse evidence (blocking) — PASS; A6 determination

Reproduced myself, from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/cabol parse \
  examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.cabol
```

Output (first diagnostic line, verbatim):

```
error: [CABOL-SYNTAX-ERROR] /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-183-marlowe-example-zero-coupon-bond-variant/CU-183-marlowe-example-zero-coupon-bond-variant.cabol:351:36
```

then `Error: Unknown keyword '0'` pointing at `351 | 01 SCRIPT-CONTEXT
USAGE DATA TAG 0.` — **exit 1**. This matches VERIFICATION.md's recorded
gate (command form `dune exec cabol -- parse <artifact>` via the same
installed binary, exit 1, mechanical state parse-rejected-route-prelock,
first diagnostic line identical up to the 80-char truncation the ask itself
quotes). The rejected line is LOCK:10 verbatim — a sanctioned locked form —
so per the A6 rubric clause the failure is evidence, not a defect.

**a6_confirmed: true** — (a) every locked-surface form the artifact uses is
authority-sanctioned (LOCK verbatim, FC05/CBL-15, GRAMMAR §6, and the
accepted CU-142/CU-008/CU-035/CU-146 precedents cited in §2), and (b) the
parse failure is reproduced and logged above and in VERIFICATION.md. The
artifact must NOT be weakened to satisfy the pre-lock route.

---

## Non-blocking observations (no revise round consumed)

- **O-1 (citation drift, ±1-3 lines):** banner cites IntervalInPastError at
  `Semantics.hs:460`; the line sits at :459 in the pinned file. Banner cites
  the singleton role-token output at `Run.hs:1095`; it sits at :1092 (window
  1088-1095). Both neighborhood-exact with identical substance — noting for
  the record only.
- **O-2 (scope cite):** banner "operations (yaml 3-160)" — the yaml's
  operation list actually runs to line 202; the remainder (188-202, final
  CheckBalances) is covered by the scenario note's "the balances and wallet
  plumbing around them" sentence. Cosmetic.
- **O-3 (lane-id convention, controller note):** `w6-cu-0183-cabol` uses the
  short wave-dominant form (10 W6 cabol artifacts, incl. CU-169/175…
  CU-175 actually uses the long form; the split is 10 short vs 5 long in
  W6) while CBL-30(2)'s literal template is `wave-<unit-slug>-cabol`. Both
  forms are unit-based (the pilot CC-row form is what was retired) and the
  short form matches the CU-169 family this artifact models. Recorded for
  the controller's convention reconciliation; no artifact change requested.
- **O-4 (understatement, in the artifact's favour):** the banner bounds the
  close-fence exactness claim to "source-reachable states … minTime strictly
  below the deadline", but the two-leg fence is algebraically equivalent to
  `deadline <= max(from, minTime)` on ALL datums, not just reachable ones
  (and on unreachable `minTime >= deadline` datums the source's own
  `timeout <= startTime` close reduction also fires). The recorded claim is
  weaker than the truth, never stronger.
- **O-5 (controller reconciliation, already self-flagged):** the
  datum-shape divergence from CU-169 (`[minTime, deadline]` vs `[minTime]`)
  is the source-driven relocation and is disclosed in the banner and
  LIMITATIONS.md; LIMITATIONS.md itself asks the controller to reconcile the
  other CU-183 languages to the same datum shape (CBL-29 unit-consistency).
  That reconciliation is cross-language controller work, outside this
  cabol-only review.

## Checks run (all this session, at the stated paths)

1. `shasum -a 256` on the artifact → `1d61343b…dee8b23` (matches ask pin).
2. `shasum -a 256` on the corpus source yaml → `0c35e640…dec1f` (matches
   expected pin).
3. Read the corpus source yaml IN FULL (204 lines).
4. Read the artifact IN FULL (731 lines); read CU-169 sibling IN FULL (643
   lines); read LOCK IN FULL (56 lines).
5. Parse gate reproduction (§6): installed-binary `cabol parse`, exit 1,
   diagnostic captured.
6. `grep` of `src/` for all eight CALL spellings (all present in
   `src/cps/*.ml`); `grep` for `EQUALS-BYTES` in `docs/` + `src/`
   (`docs/CABOL - Formal Grammar Specification.md:210`,
   `src/cps/transform_expr.ml:1150`).
7. Precedent greps over `examples/corpus-idiomatic/cardano-2026-08-29/`
   (127 cabol artifacts): lane-header census; `WHEN CONSTR n ()` census;
   `CALL "tx-valid-to"` census (23); `VALUE x""` census; bare-literal CALL
   operands (CU-008:266-270, CU-213:481-483); `value-spent-of-asset` /
   `read-output-datum-field-int` / `sum-*-value-at-script` users; CU-142
   shapes (`EVALUATE MATCHING WS-*` :424-426, `USAGE DATA OPTIONAL` :268,
   `WHEN CONSTR 2 ()` :309, `NOT FUNCTION EQUALS-BYTES` :360+,
   `VALUE x""` :192-193).
8. Pinned-repo reads (read-only, no corpus code executed):
   `Semantics.hs` (418-475, 574-632, 681-696, 756-800, 815-826),
   `Core/V1/Semantics/Types.hs` (120-126, 136-158, 170, 330-360),
   `ParametrizedMarloweJSON.hs` (148-170, 208-225, 310-330),
   `CLI Run.hs` (758-786, 1065-1098), `Scripts.hs` (1-20).
9. Column audit of the artifact (awk leading-space census) + byte-exact
   `cat -A` comparison of the LINKAGE block against LOCK.
10. Observed verdict context: `reviews/w4-r1/CU-142-…-cabol/REVIEW.md`
    (ACCEPT, a6_confirmed) and `reviews/w6-r1/CU-169-…-cabol/REVIEW.md`
    (ACCEPT, accepted-pending-route).

## What I did NOT check

- The other four language artifacts of unit CU-183 (pascard / adabasic /
  karda / cardalog) and VERIFICATION.md's non-cabol entries — out of scope
  for this cabol-only ask.
- The compiler's internal transform behaviour behind the banner's
  PIC-selects-the-unwrap claim (`.cabol:275-278`) — not traced in `src/`;
  moot for these literals because the PIC widths are the exact source-string
  lengths (15/17) and both sides of each `EQUALS-BYTES` share the width, and
  the identical composition was accepted for CU-142 (w4-r1) and CU-169
  (w6-r1).
- Any `dune build` / `make` (prohibited by the ask). The installed
  `_build/install/default/bin/cabol` binary was present and functional for
  the parse gate; no staleness error occurred.
- Execution of any corpus code (prohibited) — all corpus-repo interaction
  was file reading.
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl,
  coverage.jsonl, review-log.jsonl, STATUS.md) — read-only where glanced,
  never written; recording the verdict is the controller's A11/A12 step.
