# Senior review (W2 round 1) — CU-018-cardano-foundation-template-escrow-scalu × pascard

**VERDICT: REVISE** — **a6_confirmed: true**. One blocking class-1 (fidelity)
finding (F-1): the Pay arm's `sellerOutputs.nonEmpty` leg of the source
(`EscrowValidator.scala:127-130`) is dropped in the artifact but recorded
**nowhere** — not in the artifact header's dropped-legs sentence, not in
`LIMITATIONS.md`. The correction is documentation-only; the policy body
(artifact lines 56–82) is correct and must not change. Two non-blocking
observations (O-1, O-2). All other classes pass: every form is
authority-sanctioned (A3), the parse gate reproduces exit 0 `parsed-clean`
exactly as recorded (A5), all provenance fields verify against the corpus
manifest and pinned repo (A1/A8), and every other testable SOURCE.md /
LIMITATIONS.md / VERIFICATION.md claim checks out.

**Reviewer:** moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh
context, reasoning max — review provider per the user's 2026-09-24 third
substitution (CLAUDE.md). Review date: 2026-09-26 (the dispatch ask's
identity block carried the literal `date 2026-09-22`, a W1-template value;
the review actually ran 2026-09-26). Campaign base commit
`2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. Round: W2-r1 (plan T-21).
Reviewer is not the author lane (`w2-cu-0018-pascard`).

Reviewed bytes are pinned in `SHA256SUMS` (artifact
`7c26d478…53fad98`, source `0f01f2ac…f66ca1a` — both recomputed this
session and matching the expected values).

---

## F-1 (class 1, fidelity, blocking) — Pay's seller-outputs-nonEmpty leg dropped without a limitations entry

**Source:** `EscrowValidator.scala:127-130` —

```scala
require(
  sellerOutputs.nonEmpty,
  "Seller outputs must not be empty"
)
```

a policy-bearing `require` branch of the Pay arm (`handlePay`,
`EscrowValidator.scala:112-148`). The artifact's Pay arm
(`CU-018-cardano-foundation-template-escrow-scalu.pascard:72-75`) keeps only
`require Context.Tx.SignedBy(Datum.buyer);` — every other Pay leg is
dropped. Dropping is the correct posture for this surface (no output
scanning, PAS-15(6); the recorded net relation "strictly weaker" stays
true), but each dropped leg must have an entry (rubric class 1: "any
policy-bearing literal, branch, or operator in the source that is missing,
altered, or inverted in the translation without a limitations entry →
REVISE/REJECT").

**Evidence the entry is missing:**

- Artifact header dropped-legs sentence (`.pascard:16-30`) records for Pay:
  "its **buyer-outputs-nonEmpty** leg, and its seller payout of exactly
  escrowAmount + initializationAmount" and the fully-funded precondition —
  the seller-outputs-nonEmpty leg is absent.
- `LIMITATIONS.md:72` (pascard section): "Pay **buyer-outputs-nonEmpty**
  and Refund seller-outputs-nonEmpty dropped: no output-existence predicate
  (Refund's paid-buyer nonEmpty subsumed by AtLeast except at escrowAmount =
  0)" — again Pay's seller-outputs-nonEmpty is absent. (The sibling legs
  ARE recorded: Refund seller-nonEmpty explicitly, Refund buyer-nonEmpty as
  subsumed, Pay buyer-nonEmpty explicitly.)

**No subsumption covers it.** The Refund buyer-nonEmpty subsumption
reasoning (an AtLeast payout of escrowAmount > 0 implies a buyer output)
cannot apply to Pay's seller-nonEmpty: the artifact's Pay arm keeps no
seller-payout leg at all (the `=== escrowAmount + initializationAmount`
payout, source :142-147, is itself a recorded drop). So the leg is a
genuine unrecorded drop, not a covered one.

**Exact correction (documentation-only; policy body unchanged):**

1. Artifact header, dropped-legs sentence: extend the Pay clause to read
   "…; Pay's contractBalance === escrowAmount + initializationAmount
   fully-funded precondition, its seller-outputs-nonEmpty leg
   (EscrowValidator.scala:127-130), its buyer-outputs-nonEmpty leg, and its
   seller payout of exactly escrowAmount + initializationAmount; …".
2. `LIMITATIONS.md` pascard section: extend the existing "Pay
   buyer-outputs-nonEmpty and Refund seller-outputs-nonEmpty dropped" entry
   to also record Pay's seller-outputs-nonEmpty (:127-130) — no
   output-existence predicate on this surface — noting explicitly that,
   unlike Refund's buyer-nonEmpty, it is NOT subsumed (the artifact's Pay
   arm keeps no seller-payout leg), so the drop weakens the Pay arm beyond
   the zero-amount corner.

Per the verdict law this goes to a fresh revise lane (round 1 of ≤ 2).

---

## Class-by-class detail

### 1. Fidelity (blocking) — one finding (F-1); everything else traceable

Leg-by-leg trace against the source (read in full this session; sha256
`0f01f2ac…f66ca1a` recomputed and matching SOURCE.md and the artifact
header):

- **Boundary (source :45-57):** `datum.getOrFail("Datum not found")` (:51),
  `receivedData.to[Config]` (:52), `redeemer.to[Action]` (:53),
  `findOwnInputOrFail`/`contractAddress`/`contractInputs`/`contractBalance`
  (:54-57) — absorption into the typed `Datum` binding and the `purpose
  spending` clause is recorded (header :10-11); the per-arm balance uses of
  `contractBalance` are recorded per arm. OK.
- **Deposit (source :69-110):** buyer signature (:76-79) KEPT
  (`.pascard:69`); exactly-one-contract-output (:85), exactly-one-buyer-output
  (:88), `contractBalance === initializationAmount` (:90-93), contract-output
  sum `=== escrowAmount + initializationAmount` (:95-100), inline-datum
  preservation (:102-109) — all five recorded dropped (header :19-26;
  LIMITATIONS.md:67-74), the output sum correctly NOT mapped to
  `ValuePaidToAtLeast` ("a computed balance … the CU-042 precedent" —
  precedent verified, see below). OK.
- **Pay (source :112-148):** buyer signature (:137-140) KEPT
  (`.pascard:73`); fully-funded precondition (:117-120) recorded;
  buyer-outputs-nonEmpty (:132-135) recorded; seller payout
  `=== escrowAmount + initializationAmount` (:142-147) recorded;
  **seller-outputs-nonEmpty (:127-130) NOT recorded → F-1.**
- **Refund (source :150-184):** seller signature (:175-178) KEPT
  (`.pascard:77`); buyer payout `getAdaFromOutputs(buyerOutputs) ===
  escrowAmount` (:180-183) mapped to
  `require Context.Tx.ValuePaidToAtLeast(Datum.buyer, Datum.escrowAmount);`
  (`.pascard:78`) with the ===→AtLeast loosening recorded (header :13-16,
  LIMITATIONS.md:73) — the weakening direction is sound (`===x ⇒ >=x`), the
  zero-amount corner is disclosed, and the mapping follows the accepted
  CU-040 Finalize precedent (verified below); fully-funded precondition
  (:155-158) and seller-outputs-nonEmpty (:165-168) recorded;
  buyer-outputs-nonEmpty (:170-173) recorded as subsumed (header :28-30) —
  the subsumption reasoning is sound for escrowAmount > 0 and hedged at 0.
  OK.
- **Datum ABI:** `Config` is a single-case class deriving `ToData` (source
  :14-20) → Constr 0, fields in declaration order seller, buyer,
  escrowAmount, initializationAmount; the artifact record (`.pascard:59-64`)
  preserves the order; `PubKeyHash → PaymentKeyHash`, `Lovelace → Integer`
  recorded per PAS-15(10) (header :8-9, LIMITATIONS.md:78). OK.
- **Redeemer ABI:** `enum Action` declaration order Deposit, Pay, Refund
  (source :28-31) → Constr 0/1/2; artifact `type EscrowAction = (Deposit,
  Pay, Refund);` (`.pascard:65`) preserves order per PAS-18; exhaustive
  `case`, no reordering, no dropped constructor. OK.
- **Purpose:** source is a `Validator.spend` (source :45-50) → `purpose
  spending` (`.pascard:58`, header field). Never swapped. OK (A9).
- **Error strings:** header claims "18 inline error strings" (header :34-36);
  counted in the source: exactly 18 string literals in `require`/`fail`/
  `getOrFail` positions (:51, :78, :85, :88, :92, :99, :106, :108, :119,
  :129, :134, :139, :146, :157, :167, :172, :177, :182). Exact. OK.
- **No validity-interval constraint** in the source (verified — no
  `validRange`/`interval` reference anywhere in the file); none added
  (header :36-37). OK.
- **Net relation** ("strictly weaker — every arm accepts a superset of its
  source arm relation, and no source-accepted transaction is rejected;
  every accepting path still requires a datum-party signature", header
  :37-41): verified per arm — each artifact arm's conditions are a strict
  subset of its source arm's conditions (Refund's payout loosened ===→AtLeast
  is still a superset of the source's equality), and every artifact arm
  still guards with `SignedBy` on a datum party (buyer/buyer/seller). The
  claim is TRUE and remains true after F-1 is fixed (F-1 is an accounting
  omission, not a posture error). OK (PAS-19 rung (a), recorded).

### 2. Surface legality (blocking) — pass (A3 by sanction, not route acceptance)

Every form in the artifact is sanctioned by the route register +
PAS-17 shell 2 (the pre-lock route parses this register, so the exit-0
parse is consistent; sanction judged independently of it):

- File shell: `program CardanoFoundationTemplateEscrowScalu;` / `params
  Context` / `purpose spending` / type declarations / `begin … end.` —
  exactly PAS-17 shell 2 ("params-before-purpose, no era clause"); no `uses`,
  no `plutus v3`, no typed params, no hybridization (PAS-17 DON'T). Same
  arrangement as the accepted W1 precedent CU-040 (`.pascard:77-88`; W1-r2
  verdict ACCEPT, `reviews/w1-r2/CU-040-…-pascard/REVIEW.md`).
- `type EscrowDatum record … end;` with `PaymentKeyHash`/`Integer` fields —
  PAS-04 DO (FC05 `vault.pascard:3-8`, FC01 `claim.pascard:3-6`); no
  dossier-only type forms (PAS-15(3)/(9)/(10)).
- `type EscrowAction = (Deposit, Pay, Refund);` — PAS-04 DO (FC05:13,
  FC06:14).
- `case Context.Redeemer of` with bare constructor labels, `begin … end`
  branches, punctuation exactly per PAS-06 (non-final `end;`, final bare
  `end`, bare `end` closing the case, `end.` closing the program) — matches
  FC05:15-26 byte-structure; exhaustive, no `otherwise` (PAS-06 DON'T).
- `require Context.Tx.SignedBy(Datum.<field>);` — PAS-08 route register
  (FC01 `claim.pascard:8`).
- `require Context.Tx.ValuePaidToAtLeast(Datum.buyer, Datum.escrowAmount);`
  — PAS-12 DO (FC05:19), datum-sourced recipient and minimum, AtLeast
  semantics preserved (not tightened).
- Final bare `accept` with no semicolon per branch — PAS-07.
- Provenance `(** … *)` header — PAS-02 with the A1 field set; Pascal
  comment form, no foreign comment syntax.
- No invented syntax, no cross-language leakage, no embedded UPLC, no
  pseudo-imports (A7). Naming per PAS-14 (PascalCase program/type names,
  lowercase-led record fields; the camelCase `escrowAmount`/
  `initializationAmount` preserve source field names exactly as the accepted
  CU-040's `recoveryKey`/`finalizationDeadline` do).

### 3. Idiomaticity (quality) — pass, no findings

Reads as the canonical FC05 shape ported to this unit: one `case` over the
redeemer enum, one `require` guard per line, datum-field operands, role
structure Deposit/Pay/Refund in source order. Identical register and layout
to the accepted CU-040. No PAS rule violated; nothing non-idiomatic-but-
legal observed.

### 4. Honesty (blocking) — pass

Every testable companion claim audited against reality (bias control: no
translator self-report consulted; SOURCE.md/LIMITATIONS.md claims credited
only where independently verified):

- Source sha256, repo, pin, path: recomputed `shasum -a 256` on
  `…/cbc86fc5d5a2/escrow/fullstack/scalus/EscrowValidator.scala` →
  `0f01f2ac…f66ca1a` (matches header :48 and SOURCE.md :9); manifest row
  CC-0018 (`manifest/contracts.jsonl`) names this contract "Spending";
  `manifest/contract-files.jsonl` pins repo commit
  `cbc86fc5d5a25daece94666a9e6f1c48368c1c72`. OK.
- "Utils.getAdaFromInputs/getAdaFromOutputs … not defined in the pinned
  repo — usage-only there, see the twin vesting validator" (header :31-34):
  verified — `grep -rn "object Utils\|def getAdaFrom"` over the pinned repo
  tree `…/cbc86fc5d5a2/` → no match (exit 1); `grep -rn "getAdaFrom"` →
  call sites only: `EscrowValidator.scala:57,96,143,181` and the twin
  `VestingValidator.scala:88-89`. OK.
- "18 inline error strings" — exact (count above). OK.
- CU-040 precedent ("route register shell 2 … the CU-040 vault-scalus
  precedent"; "the CU-040 Finalize payout form"): CU-040 pascard artifact
  uses the identical shell and
  `require Context.Tx.ValuePaidToAtLeast(Datum.owner, Datum.amount);`
  (CU-040 `.pascard:100`); W1-r2 dossier records **VERDICT: ACCEPT**,
  a6_confirmed true (`reviews/w1-r2/CU-040-cardano-foundation-template-
  vault-scalus-pascard/REVIEW.md`). OK.
- CU-042 precedent ("ValuePaidToAtLeast is not used for a computed
  balance"): CU-042 pascard header states "ValuePaidToAtLeast is AtLeast
  with a datum constant, so it is not used" for the exact computed balance
  adaOut == requested + adaIn - fee (CU-042 `.pascard:26-29`). OK.
- VERIFICATION.md pascard gate record — reproduced exactly (see class 6).
  OK.
- F-1 (above) is an omission in an otherwise exhaustive record; the
  recorded net relation remains true, so it is a completeness defect
  (class 1), not an overstatement (class 4). No REJECT grounds.

### 5. License/provenance (blocking) — pass (A1 complete; A8 clean)

Artifact header fields (`.pascard:43-54`): unit-id, corpus-row CC-0018,
source-repo, source-commit `cbc86fc5…`, source-path, source-sha256
(verified), license MIT (verified: pinned repo `LICENSE` reads "MIT
License … Copyright (c) 2025 Cardano Foundation"), purpose: spending,
base-commit `2c2700dcc…` (matches the campaign base in HARNESS.md :4),
date `2026-09-24`, lane `w2-cu-0018-pascard` (matches the campaign lane
convention — census of all 21 corpus pascard artifact headers:
`{pilot,w1,w2}-cu-<row>-pascard`), reviewer: `queued` — correct per
PAS-21(1) for an artifact not yet through review. SOURCE.md pascard section
matches (purpose spending, artifact path).

### 6. Parse evidence (blocking) — pass (A5 reproduced)

VERIFICATION.md (:39-42) records: command `dune exec pascard -- parse
<artifact>` (executed via `_build/install/default/bin/pascard`), exit 0,
mechanical state `parsed-clean`, diagnostic `name:
CardanoFoundationTemplateEscrowScalu | params: [Context] | body: [case]`.

Reproduced this session from `/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-018-cardano-foundation-template-escrow-scalu/CU-018-cardano-foundation-template-escrow-scalu.pascard
name: CardanoFoundationTemplateEscrowScalu
params: [Context]
body: [case]
EXIT=0
```

Identical exit and diagnostic; first diagnostic line `name:
CardanoFoundationTemplateEscrowScalu` matches the mechanical-gate
expectation. No build was run (none needed; the installed executable
existed and executed).

**A6 determination: confirmed.** Every form the artifact uses is
authority-sanctioned (class-2 enumeration above), and there is no parse
failure to log — the route accepts (exit 0), reproduced and recorded. The
artifact is **parsed-clean** (not merely accepted-pending-route); per
VERIFICATION.md's own mechanical-state law its A3 sanction is the
reviewer's call, and this reviewer confirms all forms sanctioned.

## Non-blocking observations

- **O-1 (class 5 nit, controller-side):** `SOURCE.md:12` "Translation date:
  2026-09-26" disagrees with the artifact header `date: 2026-09-24`
  (`.pascard:52`); all five sibling CU-018 artifact headers carry
  2026-09-24 (grep over the unit directory), and `VERIFICATION.md:3`'s gate
  date 2026-09-26 matches the W2 authoring commit `908fdbacc` (2026-09-26).
  Header dates are self-consistent across the unit, so this is a SOURCE.md
  field nit, not an artifact defect; the controller may tidy it at
  integration. Not blocking.
- **O-2 (lane uncertainty, acknowledged):** LIMITATIONS.md pascard "Lane
  uncertainties" #2 discloses that the route's `ValuePaidToAtLeast`
  aggregation semantics (sum vs single output) is not spelled in the
  evidence and was used per the accepted CU-040 precedent. The disclosure
  is honest and the precedent is accepted; the ===→AtLeast direction is the
  conservative weakening either way. No action.

## Checks run (this session)

1. `shasum -a 256` on the artifact and the corpus source →
   `7c26d478…53fad98` / `0f01f2ac…f66ca1a` — both match the expected values.
2. Read in full: the artifact (82 lines); `EscrowValidator.scala` (185
   lines); `SOURCE.md`; `LIMITATIONS.md`; `VERIFICATION.md`;
   `REVIEW-RUBRIC.md`; `sections/pascard.md` (PAS-01…PAS-21);
   `test/family/locked_fc01/family_vesting_claim.pascard`; FC01-claim,
   FC05-vault, FC06-port, FC07-port pascard examples; CU-040 pascard
   artifact; Phase 8 authority (pascard-relevant sections via text
   extraction — it locks the FC01 fixture and the checked-cast boundary;
   the artifact uses none of those locked-register forms).
3. `grep -rn "object Utils\|def getAdaFrom"` and `grep -rn "getAdaFrom"`
   over the pinned repo `…/cbc86fc5d5a2/` — no definitions; call sites at
   `EscrowValidator.scala:57,96,143,181`, `VestingValidator.scala:88-89`.
4. Corpus manifest rows: `grep CC-0018 manifest/contracts.jsonl` (purpose
   Spending, repo + URL) and `manifest/contract-files.jsonl` (commit pin);
   pinned repo `LICENSE` head → MIT.
5. CU-040 precedent acceptance:
   `reviews/w1-r2/CU-040-…-pascard/REVIEW.md` head → VERDICT: ACCEPT,
   a6_confirmed true. CU-042 computed-balance precedent: CU-042
   `.pascard:26-29`.
6. Parse gate reproduction (command and output above) → exit 0, diagnostic
   identical to VERIFICATION.md.
7. Lane-id convention census: `grep -h "^    lane:"` over all corpus
   pascard artifacts → uniform `{wave}-cu-<row>-pascard`.
8. Date cross-check: `grep date:` over the unit's five artifacts (all
   2026-09-24) vs SOURCE.md/VERIFICATION.md (2026-09-26); `git log` on the
   unit directory → authored in commit `908fdbacc` dated 2026-09-26.

## Not checked

- The sibling four languages' CU-018 artifacts (out of scope — per-artifact
  review).
- The locked-fixture route rejection baseline (not needed: this artifact is
  route-register and parses clean; HARNESS.md :64-74 baseline evidence
  taken as the recorded campaign fact, not re-run).
- Execution semantics of `ValuePaidToAtLeast` in the compiler backend
  (route behavior is not the legality test; the lane's uncertainty is
  recorded as O-2).
- `dune build` / `make` — forbidden by the ask and not needed (the
  installed `_build/install/default/bin/pascard` existed and ran).
