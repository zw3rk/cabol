# W7 r1 senior review — CU-181-marlowe-example x pascard

**Verdict: REVISE** (one class-3/idiomaticity finding — an inaccurate mandatory
PAS-19 net-acceptance-relation summary that deviates from two accepted
precedents without recorded justification; exact correction below). All five
other rubric classes clean. a6_confirmed: **true** (every form used is
authority-sanctioned; the artifact parses clean and the gate was reproduced —
there is no route rejection, so accepted-pending-route does not apply).

- Reviewer: GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-30 (review session 2026-10-02). W7 review round 1 (plan T-21).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.pascard`
  (240 lines; sha256 verified below).
- Corpus source of record: `marlowe-contracts/src/Marlowe/Contracts/StructuredProducts.hs`
  at marlowe-lang/marlowe-cardano 99f432d8ef9dbd1b52b7fa089254de15913b490f,
  read in full; sha256 verified below.

---

## 1. Rubric scoring with evidence

### Class 1 — Fidelity (blocking): PASS (no finding)

I independently expanded the rendered subject from the pinned sources and
every policy-bearing element is either expressed or recorded:

- Subject selection (PAS-20): the pinned file defines two combinators,
  `reverseConvertible` (StructuredProducts.hs:71-118) and
  `barrierReverseConvertible` (:120-176). The artifact renders
  `reverseConvertible` fully expanded (zeroCouponBond' `both` short European
  put) and discloses the dropped sibling in BOTH the header
  (`.pascard:29-39`, "disclosed dropped sibling subject … the CU-055/CU-056
  dropped-alternative wording") and LIMITATIONS.md (`## pascard` bullet 1),
  with a surface-specific reason (variable-length `[Timeout]` observationDates
  list, PAS-15(9) lists). The CU-055 precedent wording exists
  (`CU-055-cardano-options.pascard:29` "validators are the disclosed dropped
  subjects"). Disclosure duty met; the cross-language subject divergence is a
  reconciliation item (finding 2 below), per the review ask.
- Composition expansion verified against the pinned helpers, all
  line-citations checked exact: `both` Common.hs:9-23 (:10 `both Close b = b`
  — the header's citation is correct), `waitUntil = When []` Common.hs:61-68
  (:68), `pay … Pay from (Party to)` Common.hs:82-87, `deposit` :105-112,
  `transfer` :130-132; `zeroCouponBond'` ZeroCouponBond.hs:60-68 (face
  deposited into the INVESTOR's account, :62-68); `option European` and the
  Put/Nothing/"Exercise Put"/ValueGT-oracle legs Options.hs:88-97, :118-132
  (:129 Nothing-Put, :132 oracle ValueGT), choice value 0/1 :169-170, oracle
  bounds :186-189, `depositAndPay` :148-155; barrier fold :342/:351/:362/:366.
- My own merge derivation reproduces the artifact's account exactly: the
  `both` of the zcb When-tree and `waitUntil maturity` yields a single top
  When at `fixing` whose case is the issue deposit, whose continuation chain
  holds the maturity-fenced face deposit, and whose exercise stage is
  reachable on EVERY path only once interval start >= maturity
  (`When []` reduction, Semantics.hs:620-630, `timeout <= startTime` at
  :627 — inclusive). The artifact's
  `require Context.Validity.StartsAtOrAfter(Datum.maturity)`
  (`.pascard:230`) is therefore exactly the source's effective lower bound,
  weakening nothing — the header's "preserves it on every path" claim
  (`.pascard:110-117`) is TRUE on my derivation.
- Redeemer ABI: flat when-tree appearance order
  InvestorIssueDeposit, ProviderFaceDeposit, CounterpartyExercise,
  CounterpartyUnderlyingDeposit (`.pascard:216, 219-238`) matches my
  depth-first order of the expanded tree (issue case at the top When; face
  deposit inside its continuation; exercise case and underlying deposit in
  the settlement-fenced sub-tree). The header's "no Choice beyond the
  exercise one and no INotify arms" claim (`.pascard:83-84`) is correct for
  the Nothing instantiation (verified: the only Case constructors in the
  composed tree are three Deposits and the one "Exercise Put" Choice).
- Leg semantics verified: Deposit EQUAL-match Semantics.hs:684-694
  (`applyAction … IDeposit … amount == evalValue`), choice id+inBounds
  :695-704, pay balance-cap :607/:612 — all cited accurately in the header
  (`.pascard:42-57, 143-147`).
- Payment demands: InvestorIssueDeposit's `ValuePaidToAtLeast(bondProvider,
  issuePrice)` mirrors the same-transaction onward pay
  (`deposit … $ pay investor (Role "BondProvider") issuePrice`,
  Common.hs:130-132 + :82-87); the settlement arm's two demands
  (`optionCounterparty/strike`, `investor/ratio`, `.pascard:235-236`) mirror
  `pay seller buyer strike $ pay buyer seller asset` (Options.hs:150-154)
  with buyer = Role "OptionCounterparty", seller = investor. Correct
  directions and amounts.
- Every inexpressible leg is recorded in LIMITATIONS.md `## pascard`
  (bullets 1-12) and header gaps (1)-(9) (`.pascard:156-180`): upper-bound
  fences, deposit exactness/into-account, state threading (out-of-order
  arms), exercise decision value, token identities, priceFeed Just
  instantiation, payout realization, Marlowe state machinery, dropped
  sibling. No silent simplification found. No literal invented (the source
  pins none; the only source literals are the Role strings :100/:111, both
  carried as datum fields).

### Class 2 — Surface legality (blocking): PASS

The artifact parses clean, so per the review ask A3 is judged by sanction,
not route acceptance. Every form is route-register sanctioned:

- Shell = PAS-17 shell 2 exactly: `program N;` / `params Context` /
  `purpose spending` / type declarations / `begin … end.`
  (`.pascard:204-217, 240`). DO precedents CU-019/029/041/112 per
  `sections/pascard.md:442-446`.
- Record type with `PaymentKeyHash`/`Integer` fields only
  (`.pascard:207-215`) — PAS-04, identical to
  `examples/family/contracts/FC01-vesting/pascard/claim.pascard:3-6`.
- Redeemer enum `type ReverseConvertibleInput = (…);` (`.pascard:216`) —
  PAS-04, FC05-vault:13 / FC06-port:14 form.
- `case Context.Redeemer of` with bare labels, `begin … end` branches,
  `end;`/bare `end`/case `end`/`end.` punctuation exactly as
  FC05-vault:15-27 (compared line by line).
- Guards `require Context.Tx.SignedBy(Datum.f);` (FC01:8),
  `require Context.Validity.StartsAtOrAfter(Datum.f);` (FC05:18),
  `require Context.Tx.ValuePaidToAtLeast(Datum.f, Datum.g);` (FC05:19),
  final bare `accept` per branch (PAS-07).
- No invented syntax, no `reject`, no if/then/else, no loops, no `and`/`or`,
  no `data variant`, no Value ops, no arithmetic, no era clause, no
  cross-language leakage — verified by full read of all 240 lines.
- Subject/purpose: `purpose spending` preserved, consistent with the
  accepted W6 Marlowe siblings (verified: CU-169/175/176 pascard headers all
  read `purpose: spending`). License disclosure: Apache-2.0 recorded
  verbatim; W7-makeup-selection.md:10-11 confirms CC-0181 is one of the two
  reviewer-confirmed fall-throughs (table row "Apache-2.0 (fall-through)"),
  matching the LIMITATIONS claim — the disclosure is accurate and the
  underlying license question is settled (not judged here).

### Class 3 — Idiomaticity (quality): ONE FINDING (the REVISE trigger)

See finding 1 below. The code itself (`.pascard:204-240`) is fully
idiomatic — it reads like FC05-vault with the campaign header; naming
(PascalCase program/types, lowercase/camelCase fields) follows CU-005
(`Datum.lockUntil`) precedent. The finding is in the header's mandatory
net-acceptance-relation prose, not in the code.

### Class 4 — Honesty (blocking): PASS on every testable claim

Audited, with results:

- sha256 of artifact and corpus source: both match (see checks).
- Every helper-file line citation in the header: verified exact (class 1
  above). One path nit: "Transaction.hs" is
  `marlowe/src/Language/Marlowe/Analysis/Safety/Transaction.hs` in the
  pinned tree — the cited line numbers (:145-146 party pays, :147-153
  role-payout with (rolesCurrency, role) datum, :167-171 one role token per
  role-party input) are exact at that path; non-blocking.
- SOURCE.md claims: provenance values match the ask and my hashes; the
  CU-169/175/176 purpose claims verified true.
- LIMITATIONS.md claims: W7 ledger claims verified true; parse-gate honesty
  ("Parse gate not run … controller verifies") matches VERIFICATION.md's
  controller re-gate record.
- VERIFICATION.md parse evidence: reproduced by me, byte-identical first
  diagnostic and exit code (see checks). Not fabricated.
- The one inaccuracy found (the "Not stronger on any source-reachable
  state" clause) is a summary-classification error sitting two paragraphs
  below the artifact's own precise disclosure of the same deviation —
  overstated self-weakness, not overstated fidelity; no fabrication, no
  hidden gap. Hence REVISE (finding 1), not REJECT.

### Class 5 — License/provenance (blocking): PASS

Header carries all 12 A1 fields in canonical order
(`.pascard:2-13`): unit-id, corpus-row, source-repo, source-commit,
source-path, source-sha256, license, purpose, base-commit, date, lane,
reviewer. Values verified against the ask and my own sha256 runs. Reviewer
field reads `queued (a senior review is pending; you never self-accept)` —
`queued` is correct for a round-1 artifact per the review ask. Lane id
`w7-cu-0181-pascard` follows the in-repo wave convention
(`w1/w2/w4-cu-NNNN-<lang>` surveyed across accepted artifacts; the pilot's
retired `pilot-cc-NNNN-*` form is not used).

### Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md `## pascard` records command, exit 0, mechanical state
parsed-clean, first diagnostic `name: MarloweExampleReverseConvertible`. I
reproduced the gate exactly (see checks). The controller r1 gate note
(header comment-position fix, values verified against units.jsonl) is
consistent with the current file state (12-key block at `.pascard:2-13`,
prose after, terminator `*)` at :202) and with the artifact sha256 the ask
pinned.

---

## 2. Findings

### Finding 1 (REVISE) — net-acceptance-relation summary is inaccurate and deviates from accepted precedent

- **Where:** `CU-181-marlowe-example.pascard:182-196` (header), specifically
  ":183-184 weaker, with one incommensurable axis" and ":191-196 Not
  stronger on any source-reachable state: the three payment demands mirror
  the source's own same-transaction party pays … widened exact-to-at-least
  (PAS-12) …".
- **Why false:** two of the three payment demands name role-literal payees
  (`bondProvider` = Role "BondProvider", StructuredProducts.hs:100;
  `optionCounterparty` = Role "OptionCounterparty", :111). On a
  source-reachable application the Marlowe machine settles those pays at the
  role-payout address carrying the (rolesCurrency, role) datum —
  Analysis/Safety/Transaction.hs:147-153 (verified) — NOT as a direct
  payment to the party key hash. The artifact demands
  `ValuePaidToAtLeast(<keyhash>, amount)` in the input-applying tx
  (`.pascard:221, 235-236`), so a source-accepted, machine-built transaction
  is REJECTED here: the artifact is **stronger on the paying arms**, and the
  unqualified "not stronger on any source-reachable state" is false. The
  artifact itself discloses the mechanism correctly two paragraphs earlier
  (".pascard:148-154, A disclosed payout-realization deviation …
  Transaction.hs:147-153"), which is why this is a summary-accuracy defect,
  not dishonesty.
- **Precedent deviation (the review ask's class-3 rule):** the accepted W6
  siblings face the identical situation and classify it in the net-relation
  statement — CU-175 (`.pascard` net-relation block, verified verbatim):
  "neither weaker nor stronger in general … **Stronger on the four paying
  arms: the artifact demands the payout in the input-applying tx to the
  party key at the stated amount at least, where the source settles exact,
  balance-capped amounts at the role payout address for later withdrawal**";
  CU-169: "incommensurable on settlement (a direct at-least payment to the
  counterparty key is required where the source pays the role payout exactly
  and balance-capped)". CU-181 cites both artifacts as its idiom sources
  (".pascard:132, 143" "the CU-169 LenderDeposit idiom", "the CU-169
  idiom"; ":98, 99" CU-171/CU-175 conventions) yet adopts CU-176's
  "weaker, with one incommensurable axis" formula — honest for CU-176,
  which demands no payouts ("the settlement … is never demanded",
  CU-176 `.pascard`, verified) — without recording any justification for
  the deviation.
- **Exact correction (for the revise lane):** keep the disclosed-deviation
  paragraph (`.pascard:148-154`) and the LIMITATIONS bullet as they are; in
  the net-relation block replace the "Not stronger on any source-reachable
  state:" paragraph with the CU-175-form classification, e.g.:
  "Stronger on the three paying arms: the artifact demands the payout in
  the input-applying tx to the party key at the stated amount at least,
  where the source settles exact, balance-capped amounts at the role-payout
  address for later withdrawal (Transaction.hs:147-153) — a source-built
  role-settlement tx is rejected here; the StartsAtOrAfter(maturity) gate
  alone weakens nothing the source allows (Semantics.hs:627)."; and change
  the summary line (":183-184") to "neither weaker nor stronger in general"
  (CU-175 form) or "weaker, with two incommensurable axes" counting
  settlement alongside authorization (CU-169 form) — either is precedented;
  the current "weaker, with one incommensurable axis" is not. Comment-prose
  edit only; no code change, no shell change.

### Finding 2 (non-blocking, controller reconciliation item) — unit-level subject divergence

pascard renders `reverseConvertible` only; the unit's other four languages
render both constructors (adabasic LIMITATIONS "Both constructors render
into ONE validator"; karda "One policy lambda serves both source
  contracts"; cardalog "both source constructors are rendered in one
  module"; cabol limitations describe the barrier observation machinery).
Per the review ask this is a reconciliation item between a unit's
languages, not a per-cell defect; the pascard LIMITATIONS already flags it
("The subject choice … should be reconciled against sibling-language lanes
for this row (PAS-20)", `## pascard` lane uncertainties). Same for the
posture divergence (pascard expressible-subset faithful vs adabasic/karda/
cardalog fail-closed). Recorded for the controller; no artifact change
required.

### Finding 3 (non-blocking observation) — program-name reconciliation

`MarloweExampleReverseConvertible` vs the module-namesake alternative is
disclosed in LIMITATIONS (`## pascard` lane uncertainties) and matches the
controller's VERIFICATION.md diagnostic and the ask's expected name. No
change required unless the controller prefers the alternative.

---

## 3. Checks run (all executed this session)

1. `shasum -a 256` on the artifact and on
   `…/99f432d8ef9d/marlowe-contracts/src/Marlowe/Contracts/StructuredProducts.hs`
   → `f07dee423bdde78974880ffff9decb0c1bcb29a18a9904fafa0025946db7996f` and
   `3b510887c5c9621278169f5c2b8ba8c8f1218358f06cbac0f001d4f995f6c0f7` —
   both match the ask's expected values.
2. Full read of StructuredProducts.hs (176 lines) and of the unit's
   SOURCE.md / LIMITATIONS.md / VERIFICATION.md.
3. Parse gate, exactly as the ask names it, from the repo root:
   `_build/install/default/bin/pascard parse
   /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.pascard`
   → output `name: MarloweExampleReverseConvertible` / `params: [Context]` /
   `body: [case]`, `exit=0`. Matches VERIFICATION.md `## pascard` exactly.
4. Line-citation verification in the pinned repo (grep -n / targeted sed):
   Common.hs (:9-23, :61-68, :82-87, :105-112, :130-132), ZeroCouponBond.hs
   (:38-41, :60-68), Options.hs (:88-97, :118-132, :129, :132, :148-155,
   :169-170, :186-189, :342, :351, :362, :366),
   marlowe/src/Language/Marlowe/Core/V1/Semantics.hs (:607, :612, :620-630
   with :623/:627/:630, :684-694, :695-704),
   marlowe/src/Language/Marlowe/Analysis/Safety/Transaction.hs
   (:145-146, :147-153, :167-171). All citations in the artifact header are
   accurate at these paths.
5. Independent expansion of `reverseConvertible` (both-merge with
   waitUntil/exercise/depositAndPay, Nothing instantiation) deriving the
   flat four-event order and the maturity inclusive-lower-bound reachability
   of the exercise stage — matches the artifact's claims.
6. Style-authority conformance: full reads of FC01-vesting/claim.pascard,
   FC05-vault-claim-cancel/vault.pascard, locked_fc01 fixture, and
   sections/pascard.md (PAS-01..PAS-21); clause order, punctuation and
   guard forms compared line by line.
7. Precedent audits: purpose lines of CU-169/175/176 pascard artifacts
   (all `purpose: spending`); net-relation wording of CU-169 (:95-112),
   CU-175 (:167-186), CU-176 (:154-171); CU-055 dropped-subject wording
   (:29); waves/W7-makeup-selection.md:1-15 and the CC-0181 table row; lane
   -id convention survey across accepted artifacts (w1/w2/w4/pilot forms).
8. Phase 8 authority consulted for pascard-relevant content
   (PHASE8-DESIGN-ACTIONS.html: LD-P2/P3/P4, locked fixture normativity
   :651, explicit-ABI row :1210) — nothing in the artifact conflicts.

## 4. What I did NOT check

- No dune build / make was run (prohibited by the ask); the parse gate used
  the prebuilt `_build/install/default/bin/pascard` binary the ask names.
- Campaign ledgers (units.jsonl, coverage.jsonl, catalogue-map.jsonl,
  review-log.jsonl, campaign.lock.json, STATUS.md) were NOT read or audited;
  only waves/W7-makeup-selection.md was consulted. No writes to any ledger.
- No corpus or on-chain code was executed; the contract-expansion check is
  a manual derivation from the pinned Haskell sources, not a Marlowe
  machine run.
- The `[Constr 0 [investor, bondProvider, optionCounterparty, issuePrice,
  strike, ratio, maturity]]` wire-encoding claim was judged for internal
  consistency only (field order matches the record declaration); no encoding
  test was run.
- The sibling-language artifacts (.cabol/.abas/.karda/.clog) were not
  reviewed as artifacts; their LIMITATIONS sections were read only for the
  reconciliation note (finding 2).
- The translator's self-report is not in the repo and was neither requested
  nor reconstructed; SOURCE.md/LIMITATIONS.md were audited as controller
  assemblies and credited as proof of nothing.
- CU-170/CU-171 framing precedents and the CU-169 "LenderDeposit idiom"
  were verified only to the extent cited above (line-level wording), not by
  re-reviewing those units.
