# W7 r2 FINAL senior review — CU-181-marlowe-example x pascard

**Verdict: ACCEPT** (zero blocking findings across all six rubric classes;
the single round-1 REVISE trigger is applied exactly and introduces no new
defect). a6_confirmed: **true** — every form the artifact uses is
authority-sanctioned (judged by sanction per the ask), and the parse gate is
reproduced and logged; the artifact parses clean (exit 0), so there is no
route rejection and accepted-pending-route does not apply. Per the verdict
law this ACCEPT is FINAL at this round (L-5: a second revise would have been
terminal; it was not needed).

- Reviewer: GLM-5.3 (account:zai-individual-coding-plan/GLM-5.3), fresh
  context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md), after the Kimi allowance was exhausted.
- Date: 2026-09-30 (review session 2026-10-02). W7 review round 2
  (campaign plan T-21/L-5).
- Campaign base commit: 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.pascard`
  (242 lines; sha256 verified below against the ask's pin).
- Corpus source of record: `marlowe-contracts/src/Marlowe/Contracts/StructuredProducts.hs`
  at marlowe-lang/marlowe-cardano 99f432d8ef9dbd1b52b7fa089254de15913b490f,
  read in full (175 lines); sha256 verified below against the ask's pin.

---

## 0. Round-1 corrections verification (required first step)

The round-1 dossier
(`reviews/w7-r1/CU-181-marlowe-example-pascard/REVIEW.md`) issued exactly one
REVISE finding (its finding 1, class 3) with an exact correction; its
findings 2 and 3 were explicitly non-blocking and required no artifact
change.

- **r1 finding 1 (net-acceptance-relation summary): applied-exactly.**
  Evidence — `git diff 0851e64b7 0a6db8879 -- <artifact>` (authoring commit
  vs "revise r1 applied" commit) shows exactly two hunks, both inside the
  header comment, nothing else in the file touched:
  1. `.pascard:183` summary line changed `weaker, with one incommensurable
     axis.` → `neither weaker nor stronger in general.` — the CU-175 form,
     verbatim identical to the accepted precedent's own summary
     (`CU-175-marlowe-example-guaranteed-coupon-bond.pascard:168`).
  2. The `Not stronger on any source-reachable state:` paragraph replaced by
     `Stronger on the three paying arms:` (`.pascard:191-197`) carrying the
     r1-prescribed content: payout demanded in the input-applying tx to the
     party key at least, source settles exact balance-capped at the
     role-payout address (Transaction.hs:147-153), a source-built
     role-settlement tx rejected here, StartsAtOrAfter(maturity) alone
     weakens nothing (Semantics.hs:627).
  The one character-level difference from the r1 correction text is the
  em-dash rendered as an ASCII hyphen (`(Transaction.hs:147-153) - a
  source-built`); the r1 correction introduced its wording with "e.g.", and
  the ASCII hyphen matches the file's own dash convention throughout (e.g.
  `.pascard:20, 47, 148`), so this is within the prescribed latitude — no
  substantive deviation. The correction's "keep as they are" instructions
  were honored: the disclosed-deviation paragraph (`.pascard:148-154`) and
  the LIMITATIONS pascard bullet (`LIMITATIONS.md:34`) are byte-identical to
  their r1 state (absent from the diff), and the diff confirms "comment-prose
  edit only; no code change, no shell change" — the code section
  (`.pascard:206-242`) is untouched.
- **r1 findings 2 and 3 (non-blocking, no change required): nothing to
  verify on the artifact; both remain controller reconciliation items**
  (unit-level subject divergence; program-name choice), re-recorded below as
  non-blocking observations.

---

## 1. Rubric scoring with evidence (fresh, independent of r1)

### Class 1 — Fidelity (blocking): PASS (no finding)

I re-derived the rendered subject from the pinned sources myself rather than
crediting r1's derivation:

- Subject selection (PAS-20): the pinned file defines two combinators,
  `reverseConvertible` (equation `StructuredProducts.hs:94-117`) and
  `barrierReverseConvertible` (`:120-175`, signature at :120). The artifact
  renders `reverseConvertible` fully expanded and discloses the dropped
  sibling in the header (`.pascard:31-39`, with the barrier fold cited
  Options.hs:342/:351/:362/:366 — all four verified exact) and in
  `LIMITATIONS.md:27`, with a surface-specific reason (variable-length
  `[Timeout]` observationDates, PAS-15(9) lists). The CU-055
  dropped-alternative wording exists (`CU-055-cardano-options.pascard:29-30`
  "the disclosed dropped subjects"). Disclosure duty met; the cross-language
  subject divergence is a reconciliation item per the ask (observation 1).
- My own expansion reproduces the artifact's ABI and gates exactly:
  `zeroCouponBond' investor issuer fixing maturity discounted=issuePrice
  face=strike currency Close` (`ZeroCouponBond.hs:60-68` — transfer at :61,
  face deposit into the INVESTOR's account at :62-68) composed via
  `both` (`Common.hs:9-23`, `both Close b = b` at :10) with
  `option European Put (Role "OptionCounterparty") investor priceFeed
  (underlying, ratio) (currency, strike) maturity settlement`
  (Options.hs:88-97 = `waitUntil expiry $ exercise … settlement`,
  `waitUntil = When []` Common.hs:68). Depth-first case order of the
  Nothing-instantiated merged tree: Deposit-investor-issuePrice (fixing
  fence), Deposit-provider-strike (maturity fence), Choice "Exercise Put"
  0/1 (settlement fence, Options.hs:129 with `choose` :167-170), Deposit-
  counterparty-ratio (settlement fence, `depositAndPay` :148-155). That is
  exactly the declared enum order `InvestorIssueDeposit, ProviderFaceDeposit,
  CounterpartyExercise, CounterpartyUnderlyingDeposit` (`.pascard:218`), and
  the only Case constructors in the composed tree are three Deposits plus
  the one Choice — the header's "no Choice beyond the exercise one and no
  INotify arms" (`.pascard:82-84`) is true on my derivation.
- The maturity gate: in the source the choice When is reachable only through
  a reduction at `maturity` (`When []` continuation, or the merged
  face-deposit When's timeout continuation), which fires once
  `timeout <= startTime` — INCLUSIVE lower bound (Semantics.hs:627, with the
  fence side `endTime < timeout` at :623 and the straddle error at :630).
  The artifact's `require Context.Validity.StartsAtOrAfter(Datum.maturity)`
  (`.pascard:232`) is therefore exactly the source's effective lower bound —
  the retained claim at `.pascard:197` ("the StartsAtOrAfter(maturity) gate
  alone weakens nothing the source allows") is TRUE on my derivation.
- Payment demands: InvestorIssueDeposit's `ValuePaidToAtLeast(bondProvider,
  issuePrice)` mirrors `transfer` = deposit-then-`pay investor (Party (Role
  "BondProvider")) issuePrice` (Common.hs:130-132 + :82-87); the settlement
  arm's two demands (`.pascard:237-238`) mirror `depositAndPay buyer seller
  asset strike` = `pay seller buyer strike $ pay buyer seller asset`
  (Options.hs:150-154) with buyer = Role "OptionCounterparty", seller =
  investor — directions and amounts correct. ProviderFaceDeposit is a pure
  deposit arm in the source (no pay leg), correctly guard-only
  (`.pascard:227`).
- Every inexpressible leg is recorded: header gaps (1)–(9)
  (`.pascard:156-180`) and `LIMITATIONS.md ## pascard` bullets
  (`LIMITATIONS.md:27-39`), including the four upper-bound fences, deposit
  exactness/into-account (Semantics.hs:684-694 EQUAL match — verified at
  :685), state threading/out-of-order arms (confirmed by my derivation: the
  merged face When's timeout continuation is the choice When, so exercise
  without the face deposit IS source-reachable only after maturity — while
  the artifact accepts it at any time; direction recorded correctly),
  exercise decision value (0/1, Options.hs:129/:170), oracle Just
  instantiation (:132, bounds :186-189 = Bound 0 100_000_000_000), payout
  realization, state machinery, dropped sibling. No silent simplification.
  The source fixes no policy literal (all ten parameters are instance
  parameters; the only literals are the Role strings :100/:111, carried as
  datum fields per PAS-21(3)) — none invented.

### Class 2 — Surface legality (blocking): PASS

A3 judged by sanction per the ask (the artifact parses clean, so route
acceptance is not the test — a clean parse on route-register forms is
expected):

- Shell = PAS-17 shell 2 exactly: `program N;` / `params Context` /
  `purpose spending` / type declarations / `begin … end.`
  (`.pascard:206-218, 242`); DO precedents CU-019/029/041/112 per
  `sections/pascard.md:442-446`.
- Record type with `PaymentKeyHash`/`Integer` fields only
  (`.pascard:209-217`) — PAS-04, identical shape to
  `examples/family/contracts/FC01-vesting/pascard/claim.pascard:3-6`
  (read this session).
- Redeemer enum `type ReverseConvertibleInput = (…);` (`.pascard:218`) —
  PAS-04, FC05-vault:13 / FC06-port:14 form; PAS-18 arm order preserved
  (my depth-first derivation above matches the declared order).
- `case Context.Redeemer of` with bare labels, `begin … end` branches,
  punctuation `end;` ×3 then bare `end`, case `end`, program `end.`
  (`.pascard:220-242`) — compared line by line against
  `FC05-vault-claim-cancel/pascard/vault.pascard:15-27` (read this
  session): identical scheme.
- Guards: `require Context.Tx.SignedBy(Datum.f);` (FC01:8 form),
  `require Context.Validity.StartsAtOrAfter(Datum.f);` (FC05:18),
  `require Context.Tx.ValuePaidToAtLeast(Datum.f, Datum.g);` (FC05:19),
  final bare `accept` per branch (PAS-07).
- No invented syntax on a full read of all 242 lines: no `reject`, no
  if/then/else, no loops, no `and`/`or`, no `data variant`, no Value ops, no
  arithmetic, no era clause, no `uses`, no `const`, no cross-language
  leakage.
- Purpose: `purpose spending` preserved, consistent with the accepted W6
  Marlowe siblings — verified directly this session: CU-169, CU-175
  (header :9), CU-176 pascard headers all read `purpose: spending`.
- License disclosure: header `license: Apache-2.0` (`.pascard:8`) matches
  the controller's W7 ledger record verbatim
  (`waves/W7-makeup-selection.md:60` table row "Apache-2.0 (fall-through)")
  and the pinned repo's own COPYING (Apache License, apache.org URL, read
  this session). Per the ask I judge the DISCLOSURE, not the underlying
  license question: the LIMITATIONS lane-uncertainty disclosure
  (`LIMITATIONS.md:41`) is accurate to the ledger (CC-0181 is one of the two
  reviewer-confirmed fall-throughs, `W7-makeup-selection.md:11`).

### Class 3 — Idiomaticity (quality): PASS (no finding; the r1 defect is cured)

- The code (`.pascard:206-242`) reads like FC05-vault with the campaign
  header; naming per PAS-14 (PascalCase program/types, lowercase fields,
  camelCase datum field `optionCounterparty` follows the CU-005
  `lockUntil` precedent class).
- The r1 class-3 defect — the net-relation summary deviating from accepted
  precedent — is now cured and conforms exactly: the revised block
  (`.pascard:182-203`) is structurally identical to the accepted CU-175
  block (`CU-175….pascard:167-182`, read verbatim this session): same
  "neither weaker nor stronger in general" summary, same Weaker → Stronger
  on the paying arms → Incommensurable progression, same sentence shapes
  ("the artifact demands the payout in the input-applying tx to the party
  key at the stated amount at least, where the source settles exact,
  balance-capped amounts at the role payout address for later withdrawal").
  CU-176's "weaker, with one incommensurable axis" remains appropriate only
  for CU-176 (which demands no payouts, `CU-176….pascard:159-161` "the
  settlement … is never demanded") and is no longer used here.
- The consolidated net-relation statement living in the artifact header with
  directional bullets in LIMITATIONS.md matches the accepted CU-175
  arrangement (CU-175's own `LIMITATIONS.md ## pascard` carries per-gap
  directional language and no consolidated sentence — verified this
  session), so the PAS-19 recording duty is satisfied in the
  precedent-consistent place.

### Class 4 — Honesty (blocking): PASS on every testable claim

Audited with results:

- sha256 of artifact (29b0cf4c…9ff44) and corpus source (3b510887…c0f7):
  both match the ask's pins (checks 1 below).
- Parse evidence reproduced byte-identically by me (checks 3) — not
  fabricated.
- Every helper-file line citation in the header verified exact this session
  (checks 4): Common.hs :9-23/:10/:61-68/:68/:82-87/:105-112/:130-132;
  ZeroCouponBond.hs :38-40/:60-68; Options.hs :88-97/:118-132/:129/:132/
  :148-155/:169-170/:186-189/:342/:351/:362/:366; Semantics.hs :599-616
  (paidAmount=min balance amountToPay at :607, ReducePartialPay at :612),
  :620-630 (:623 endTime<timeout, :627 timeout<=startTime, :630 ambiguity
  error), :684-694 (EQUAL deposit match at :685), :695-704 (choice id +
  inBounds); Transaction.hs :145-146 (party pays direct),
  :147-153 (role pays at payoutAddress with (rolesCurrency, role) datum
  hash), :167-171 (one role token per role-party input). One retained nit
  (non-blocking, unchanged by the revision, flagged as such at r1): the
  bare "Transaction.hs" short-form citations resolve to
  `marlowe/src/Language/Marlowe/Analysis/Safety/Transaction.hs` in the
  pinned tree, where the line numbers are exact.
- The three NEW claims introduced by the revision are each true on my own
  verification: "Stronger on the three paying arms" (the three
  ValuePaidToAtLeast demands at `.pascard:223, 237-238`; two of the three
  payees are Role literals — StructuredProducts.hs:100/:111 — whose source
  pays settle at the role-payout address per Transaction.hs:147-153, so a
  source-built role-settlement tx fails the key-hash demand); "a
  source-built role-settlement tx is rejected here"; and "the
  StartsAtOrAfter(maturity) gate alone weakens nothing the source allows
  (Semantics.hs:627)" (my Class-1 derivation).
- SOURCE.md claims: provenance values match the ask and my hashes; the
  "consistent with all accepted W6 Marlowe sibling rows (CU-169/175/176
  carry purpose: spending)" claim verified true directly.
- LIMITATIONS.md pascard claims: all verified against the source (Class 1);
  the W7 ledger claim verified (fall-through row); the "Parse gate not run
  … controller verifies" claim matches VERIFICATION.md's controller
  re-gate record (exit 0, parsed-clean, 2026-09-30).
- The controller r1 gate note in VERIFICATION.md ("no key-block move was
  performed on this file") is consistent with the git diff I ran: the
  revision touched only the two net-relation hunks; the 12-key block sits
  at `.pascard:2-13` with prose after and terminator `*)` at :204.

### Class 5 — License/provenance (blocking): PASS

Header carries all 12 A1 fields in canonical order (`.pascard:2-13`):
unit-id, corpus-row, source-repo, source-commit, source-path, source-sha256,
license, purpose, base-commit, date, lane, reviewer. Values verified against
the ask and my own sha256 runs. Reviewer field reads `queued (a senior
review is pending; you never self-accept)` — correct for this round per the
ask. Lane id `w7-cu-0181-pascard` follows the uniform W7 convention
(surveyed this session: w7-cu-0043/0044/0046/0059/0062/0082/0114/0115/0118/
0160/0181/0226 all of the form `w7-cu-0NNN-pascard`). The ledger records
the review (controller-owned; not touched by me).

### Class 6 — Parse evidence (blocking): PASS

VERIFICATION.md `## pascard` records the command
(`dune exec pascard -- parse <artifact>` via `_build/install/default/bin/pascard`),
exit 0, mechanical state parsed-clean (controller re-gate 2026-09-30), and
first diagnostic `name: MarloweExampleReverseConvertible`. I reproduced the
gate exactly as the ask names it (checks 3): same three output lines, same
exit code. No parse failure exists to log; the mechanical-gate law note in
VERIFICATION.md (nonzero exit on locked forms is evidence; parsed-clean
artifacts recorded parsed-clean) is applied correctly.

---

## 2. Findings

None blocking. Non-blocking observations carried forward from r1 (no
artifact change required; recorded for the controller):

1. **Unit-level subject divergence (controller reconciliation item).**
   pascard renders `reverseConvertible` only; the unit's other four
   languages render both constructors (adabasic LIMITATIONS "Both
   constructors render into ONE validator"; karda "One policy lambda serves
   both source contracts"; cardalog "both source constructors are rendered
   in one module"). Per the ask this is a reconciliation item between a
   unit's languages, not a per-cell defect; the pascard LIMITATIONS already
   flags it (`LIMITATIONS.md:41`, "should be reconciled against
   sibling-language lanes for this row (PAS-20)"). Same for the posture
   divergence (pascard expressible-subset faithful vs adabasic/karda/
   cardalog fail-closed).
2. **Program-name reconciliation.** `MarloweExampleReverseConvertible` vs
   the module-namesake `MarloweExampleStructuredProducts` alternative is
   disclosed in LIMITATIONS (`LIMITATIONS.md:41`) and matches the
   controller's VERIFICATION.md diagnostic and the ask's expected name. No
   change required unless the controller prefers the alternative.
3. **Transaction.hs path nit (non-blocking).** Bare "Transaction.hs"
   citations in the header grounding paragraph rely on context for the full
   path; the cited line numbers are exact at
   `marlowe/src/Language/Marlowe/Analysis/Safety/Transaction.hs`
   (verified). Unchanged by the revision.

---

## 3. Checks run (all executed this session)

1. `shasum -a 256` on the artifact and on
   `…/99f432d8ef9d/marlowe-contracts/src/Marlowe/Contracts/StructuredProducts.hs`
   → `29b0cf4c541156d59f1e63e5f554e2d88f3022f48275df5fe619f8b246e9ff44` and
   `3b510887c5c9621278169f5c2b8ba8c8f1218358f06cbac0f001d4f995f6c0f7` —
   both match the ask's expected values. `wc -l`: 242 and 175 lines.
2. Full read of StructuredProducts.hs (175 lines) and of the unit's
   SOURCE.md / LIMITATIONS.md / VERIFICATION.md.
3. Parse gate, exactly as the ask names it, from the repo root:
   `_build/install/default/bin/pascard parse
   /Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-181-marlowe-example/CU-181-marlowe-example.pascard`
   → output `name: MarloweExampleReverseConvertible` /
   `params: [Context]` / `body: [case]`, `exit=0`. Matches VERIFICATION.md
   `## pascard` exactly.
4. Line-citation verification in the pinned repo (grep -n / targeted sed):
   Common.hs (:9-23, :10, :61-68, :68, :82-87, :105-112, :130-132),
   ZeroCouponBond.hs (:38-40, :60-68), Options.hs (:88-97, :118-132, :129,
   :132, :148-155, :169-170, :186-189, :342, :351, :362, :366),
   marlowe/src/Language/Marlowe/Core/V1/Semantics.hs (:599-616 with :607/
   :612, :620-630 with :623/:627/:630, :684-694 with :685, :695-704),
   marlowe/src/Language/Marlowe/Analysis/Safety/Transaction.hs (:145-146,
   :147-153, :167-171). All citations in the artifact header are accurate
   at these paths.
5. Revision audit: `git log` on the artifact (two commits: 0851e64b7
   authoring, 0a6db8879 revise) and `git diff 0851e64b7 0a6db8879 --
   <artifact>` — exactly the two r1-prescribed header hunks, code section
   untouched, working tree clean for the file (current bytes = committed
   revise bytes = the ask's pinned sha256).
6. Independent expansion of `reverseConvertible` (Nothing instantiation,
   both-merge with waitUntil/exercise/depositAndPay) deriving the flat
   four-event ABI order, the maturity inclusive-lower-bound reachability of
   the exercise stage, and the out-of-order-reachability facts the
   LIMITATIONS records — matches the artifact's claims, including all three
   claims newly added by the revision.
7. Style-authority conformance: full reads of
   test/family/locked_fc01/family_vesting_claim.pascard,
   FC01-vesting/claim.pascard, FC05-vault-claim-cancel/vault.pascard, and
   sections/pascard.md (PAS-01..PAS-21); clause order, punctuation and
   guard forms compared line by line.
8. Precedent audits: net-relation blocks of CU-169 (:94-106),
   CU-175 (:167-183), CU-176 (:154-166) read verbatim; CU-055
   dropped-subject wording (:29-30); purpose lines of CU-169/CU-175/CU-176
   (all `purpose: spending`); CU-175 LIMITATIONS pascard section (net
   relation lives in the artifact header there too); W7-makeup-selection.md
   (:10-11, :60 CC-0181 "Apache-2.0 (fall-through)"); W7 lane-id convention
   survey (12 artifacts); corpus catalogue row CC-0181
   (contract_catalogue.jsonl:181 — matches the ask's row/category) and the
   pinned repo COPYING (Apache).
9. Phase 8 authority consulted for pascard-relevant content
   (PHASE8-DESIGN-ACTIONS.html: LD-P2/P3/P4, locked fixture normativity,
   explicit-ABI row) — nothing in the artifact conflicts.

## 4. What I did NOT check

- No dune build / make was run (prohibited by the ask); the parse gate used
  the prebuilt `_build/install/default/bin/pascard` binary the ask names.
- Campaign ledgers (units.jsonl, coverage.jsonl, catalogue-map.jsonl,
  review-log.jsonl, campaign.lock.json, STATUS.md) were NOT read or audited;
  only waves/W7-makeup-selection.md and the corpus catalogue (outside the
  repo) were consulted. No writes to any ledger; my only writes are this
  REVIEW.md and SHA256SUMS in this dossier.
- No corpus or on-chain code was executed; the contract-expansion check is
  a manual derivation from the pinned Haskell sources, not a Marlowe
  machine run.
- The `[Constr 0 [investor, bondProvider, optionCounterparty, issuePrice,
  strike, ratio, maturity]]` wire-encoding claim was judged for internal
  consistency only (field order matches the record declaration at
  `.pascard:209-217`); no encoding test was run.
- The sibling-language artifacts (.cabol/.abas/.karda/.clog) were not
  reviewed as artifacts; their LIMITATIONS sections were read only for the
  reconciliation note (observation 1).
- The translator's self-report is not in the repo and was neither requested
  nor reconstructed; SOURCE.md/LIMITATIONS.md were audited as controller
  assemblies and credited as proof of nothing.
- CU-170/CU-171 framing precedents and the CU-169 "LenderDeposit idiom"
  were verified only to the extent cited (existence, unit identity,
  line-level net-relation wording), not by re-reviewing those units.
