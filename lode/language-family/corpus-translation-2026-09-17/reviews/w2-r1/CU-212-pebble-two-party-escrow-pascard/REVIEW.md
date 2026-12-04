# REVIEW — CU-212-pebble-two-party-escrow × pascard — W2 round 1

**verdict: REVISE** (one blocking class-2 finding; exact corrections in §"Corrections")
**a6_confirmed: false** — the reproduced parse failure does **not** stem from a locked-surface
form rejected by a pre-lock route; it stems from a reserved-word identifier (`Accept`) that no
route sharing the current lexer can accept (rubric §5: "Never credit an artifact whose rejection
stems from an unsanctioned construct"). W1-r1 CU-038 × pascard F-1/F-1b is the on-point
precedent and its disposition is followed here.
**Disposition after correction:** re-run the mechanical gate; expected state `parsed-clean`,
exit 0 (verified this session by pipe experiment, §F-1). `accepted-pending-route` is **not**
available for this artifact and must not be recorded for it.

Everything else in the artifact is in order: fidelity is fully traced with no silent
simplification, every testable honesty claim verified, provenance is complete and correct
(one systemic minor date note), idiomaticity matches the FC05/FC06 register exactly, and the
VERIFICATION.md record is byte-accurate. The single blocking defect is a one-token rename.

---

## Reviewer identity

- Model: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md).
- Review date: 2026-09-22 (as pinned by the review ask; all commands below were executed in
  this session on 2026-09-26 host time).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` (surface-baseline pin, per
  the ask; not independently re-resolved beyond `git log` visibility of the branch state).
- Role law: reviewer ≠ author. The translator's self-report is not in the repo; it was not
  requested and not reconstructed. `SOURCE.md` / `LIMITATIONS.md` were treated as
  controller-assembled claims: every testable claim was audited (§Claims audited) and none was
  credited as proof.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes
  §1; verdict law §2; A6 surface-baseline caveat §5).
- Writes made by this review: this `REVIEW.md` and the sibling `SHA256SUMS` only. No ledger,
  no `src/`, no `test/`, no `examples/` file was written; the artifact's sha256 was recomputed
  after every pipe experiment and is unchanged (`e76f4c4f…`, verified twice).

## Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.pascard`
  (99 lines).
- sha256 recomputed this session: `e76f4c4ffeb8a7c3f014527550f669a9f9d6cbc4cfcbfe59f72b44674d722688`
  — **matches** the ask. Command: `shasum -a 256 <artifact>`.
- Register: **route register**, PAS-17 shell 1 / clauseless (`program` :72 / `params Context`
  :73 / `type EscrowDatum record … end;` :74-79 / `type EscrowAction = (…);` :80 /
  `begin … end.` :81-99). No era clause, no `purpose` clause, no `uses` — purpose lives in the
  provenance header (`purpose: spending`, :66), exactly per shell 1.

## Corpus source of record

- `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/HarmonicLabs/pebble/9f1ee2edb7d8/examples/two-party-escrow/src/index.pebble`,
  **read in full** (96 lines).
- sha256 recomputed: `01a193dfab103dc5a3f11e7a5e1a56fcd000136a0abc71ddb83ec99fada99dff` —
  **matches** the ask, `SOURCE.md:9`, and artifact header `:64`. Command: `shasum -a 256 <source>`.
- Corpus row CC-0212 verified against
  `catalogue/tables/contract_catalogue.jsonl:212`: "Pebble two-party escrow", use case Escrow,
  Script purpose Spending, repo HarmonicLabs/pebble.
- License verified at the pin (A8):
  `licenses/HarmonicLabs/pebble/9f1ee2edb7d8/LICENSE` → "Apache License, Version 2.0, January
  2004". No GPL/AGPL involvement.
- Off-chain driver `…/examples/two-party-escrow/offchain/escrow.ts` **read in full** (176
  lines) — every ABI claim the artifact grounds in it was checked line-by-line (§Claims audited).

## Claims audited (bias control: nothing credited as proof)

Every source-line citation below was checked against `index.pebble` / `escrow.ts` this session.

| Claim (artifact header / LIMITATIONS §pascard) | Verdict |
|---|---|
| params buyer/seller/price applied as plain UPLC constants in declaration order (`index.pebble:33-35`, `escrow.ts:6-8`) | **TRUE** — `index.pebble:33-35` three `param` decls; `escrow.ts:6-8` header comment + `:37-38` `loadContract(FLAT, [buyer, seller, price])` |
| one-state datum `Escrow = Constr 0 [deadline]` (`index.pebble:37-39`, `escrow.ts:42-43`) | **TRUE** — `state Escrow { deadline: int; … }` :37-90; `escrow.ts:42-43` `new DataConstr(0, [new DataI(deadlineMs)])` |
| redeemer ABI accept=Constr 0 / refund=Constr 1 / settle=Constr 2; recover shares Constr 0, reached only when the datum does not parse (`escrow.ts:12-17,45-47`) | **TRUE** — verbatim in the driver header comment :12-17 and the factories :45-47; no Constr 3 exists anywhere in the driver |
| accept required-signer = seller (`index.pebble:45`) → `require Context.Tx.SignedBy(Datum.seller)` (artifact :84) | **TRUE**, kept |
| accept seller payment ≥ price over first seller-paying output (`index.pebble:61-64`) → `ValuePaidToAtLeast(Datum.seller, Datum.price)` (artifact :85), find-first divergence recorded | **TRUE** — source `:61` is `tx.outputs.find(o => …)` (first match) and `:64` `>= this.price`; the divergence is recorded in header :39-42 and LIMITATIONS §pascard bullet 5 |
| accept upper-bound leg `Finite{to.boundary}`, `txLatest <= deadline` (`index.pebble:49-50`) dropped — no upper-bound Validity predicate on this surface | **TRUE** — leg exists at :49-50; census run this session: `grep -oh "Validity\.[A-Za-z]*"` over all 12 FC examples + all 58 corpus pascard artifacts → `StartsAfter` ×26, `StartsAtOrAfter` ×20, **nothing else**. No silent simplification |
| accept one-input-by-payment-credential guard (`index.pebble:54-56`) dropped (PAS-15(6)) | **TRUE** — leg exists; no input filter/count form exists in either register; recorded |
| accept InlineDatum TxOutRef payment pin (`index.pebble:66-69`) dropped | **TRUE** — leg exists; no output-datum inspection form in either register; recorded |
| refund buyer signature (`index.pebble:76`) → artifact :89 | **TRUE**, kept |
| refund strict raw lower bound `Finite{from.boundary}`, `n > deadline` (`index.pebble:80-81`) → `StartsAfter(Datum.deadline)` (artifact :90); raw-vs-effective one-tick fail-open recorded | **TRUE** — :80-81 read the raw `n` with strict `>`; `preludeTypesSrc.ts:220-233` confirms `ExtendedInteger = NegInf/Finite{n}/PosInf` and `IntervalBoundary{boundary, isInclusive}` (isInclusive a separate field the destructure ignores); strictness preserved per PAS-10/PAS-16; the open-bound `n == deadline` one-tick class is recorded in header :44-51 and LIMITATIONS bullet 6 with the CU-211 precedent, which exists and says what the lane claims (`CU-211-pebble-linear-vesting/LIMITATIONS.md:72,76`) |
| settle both signatures, any split, any time (`index.pebble:85-89`) → artifact :94-95 | **TRUE**, both legs kept |
| recover (`index.pebble:95`) given no fourth constructor; malformed datums reject at the typed decode → artifact stronger on the malformed-datum + Constr 0 class | **TRUE** — source `spend recover() {}` :95 is the contract-level fallback; driver confirms it shares Constr 0 and dispatches only on unparseable state (`escrow.ts:16-17`); the artifact declares exactly three constructors, so the wire ABI is preserved (PAS-18) and the direction (stronger) is correctly stated |
| params relocated into the datum, deadline kept at position 0 (PAS-21(3)); instance/trust-model change vs source counterparty-proof-by-address (`index.pebble:17-19`) | **TRUE** — source comment :17-19 documents params-not-datum deliberately; artifact record :74-79 keeps `deadline` first, appends buyer/seller/price in source param order; disclosed in header :18-24 and LIMITATIONS bullet 1 |
| offchain builders buildDeposit/buildAccept/buildRefund/buildSettle (`escrow.ts:59-175`) not translated (no procedures-as-effects) | **TRUE** — functions exist at :59, :86, :124, :153; PAS-15(14) forbids the form; recorded in LIMITATIONS bullet 8 |
| net acceptance relation: neither weaker nor stronger; accept strictly weaker, refund equal but for the one-tick class, settle equal, malformed-datum + Constr 0 stronger | **CONSISTENT** with the kept/dropped legs as traced above; stated (not machine-checked), and the lane says so (`LIMITATIONS.md:74`) |

No overstated fidelity claim, no missing limitation, no fabricated verification data found.
Class 4 (honesty): **clean**.

## Findings

## F-1 — class 2 (surface legality), **BLOCKING**: `Accept` is a reserved word, so the action enum cannot parse on any route

**Artifact lines**

- `:80` `type EscrowAction = (Accept, Refund, Settle);`
- `:83` `  Accept: begin`

**Reproduced gate** (the check the ask names, run from `/Users/angerman/Projects/zw3rk/cabol`):

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.pascard
examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.pascard:80:22: error: [PASC-P5-E010] expected an action constructor
EXIT=1
```

Byte-identical to `VERIFICATION.md:42`. Column 22 is the `A` of `Accept`.

**Root cause (read, not guessed)**

- `src/pascard/lexer.mll:29` — the keyword table contains `("accept", ACCEPT);`.
- `src/pascard/lexer.mll:109-112` — `ident_or_kw s = match Hashtbl.find_opt keywords
  (String.lowercase_ascii s) …`: identifier lookup is **case-insensitive**, so `Accept`,
  `ACCEPT` and `accept` all lex as the `ACCEPT` token.
- `src/pascard/lexer.mll:127,180` — the general identifier rule `alpha alnum* as id {
  ident_or_kw id }` sits in `token_mode v2`, the single lexer rule serving **both** modes:
  the pre-lock route and any route built on this lexer. This is not a pre-lock-only gap.
- `ACCEPT` is a live keyword of the language (the terminal policy statement, e.g. artifact
  :86/:91/:96; fixture `family_vesting_claim.pascard:19`).
- Diagnostic site: `src/pascard/surface_bridge.ml:80-90` — `v2_take_ident` accepts only
  `Parser.IDENT _` or `Parser.REDEEMER`; the `ACCEPT` token is neither, so
  `v2_parse_action`'s constructor read (`surface_bridge.ml:317`,
  `~what:"an action constructor"`) fails with `[PASC-P5-E010]`.

So the rejected form is **not** a locked-surface form the pre-lock route cannot yet read. It
is an identifier the language reserves. No authority sanctions it: PAS-04/PAS-06 sanction the
enum *form* (`type HashlockAction = (Claim, Refund);`, FC06 `port.pascard:14`; FC05
`vault.pascard:13`), and PAS-14 sanctions PascalCase constructor names — none sanctions a
reserved word as an identifier, and the locked fixture contains no such form.

**Precedent (controlling):** W1-r1 CU-038 × pascard F-1
(`reviews/w1-r1/CU-038-cardano-foundation-template-upgradable-p-pascard/REVIEW.md:56-113`) —
identical defect (`Call` colliding with keyword `call`), identical diagnostic
(`PASC-P5-E010` at the constructor), identical root-cause chain through `lexer.mll:109-112`
and `surface_bridge.ml`, ruled class-2 BLOCKING with A6 inapplicable. The revise lane applied
the prescribed rename (`Call` → `Invoke`, position preserved); the accepted artifact now reads
`type ProxyAction = (Invoke, Upgrade);` (CU-038 `.pascard:66`) and its gate records
`exit: 0`, `mechanical state: parsed-clean` (CU-038 `VERIFICATION.md`, pascard section).

**Systematic scope** — census of every action-enum declaration in all 58 corpus pascard
artifacts (`grep -h "^type.*=.*(" …/CU-*.pascard`) against the keyword table: `Accept` here
is the **only** reserved-word collision in the wave (CU-038's `Call` was renamed pre-W2). The
defect is isolated to this artifact, not wave-wide.

**Isolation experiments** (pipes only — no file was written anywhere; the artifact on disk is
unchanged, sha256 recomputed `e76f4c4f…` after the runs):

```
$ _build/install/default/bin/pascard parse /dev/stdin < <artifact>            # control
/dev/stdin:80:22: error: [PASC-P5-E010] expected an action constructor      EXIT=1

$ perl -pe 's/\bAccept\b/AcceptEscrow/g if $. == 80 || $. == 83' <artifact> | _build/install/default/bin/pascard parse /dev/stdin
name: PebbleTwoPartyEscrow
params: [Context]
body: [case]                                                                  EXIT=0
```

Exit 0 also proves the rest of the file resolves on the current route: the record, all four
typed fields, `Datum.*` access against the single declared record, both `SignedBy` legs,
`ValuePaidToAtLeast`, `StartsAfter`, and the `case` punctuation.

**Correction (exact, verified):** rename the constructor in **both** places, keeping it in
**first** position so Constr 0 keeps the accept policy (PAS-18: "enum order, not spelling,
carries the wire position"):

- `:80` → `type EscrowAction = (AcceptEscrow, Refund, Settle);`
- `:83` → `  AcceptEscrow: begin`

`AcceptEscrow` is verified to lex as IDENT and to parse the whole file clean (above). Any
other non-colliding PascalCase spelling is equally acceptable to this review provided it
stays in position 0. Add one record line to the header and to `LIMITATIONS.md` §pascard: the
source endpoint `accept` (`index.pebble:41`) cannot be spelled on this surface because
`accept` is a reserved word of the PasCard lexer (`src/pascard/lexer.mll:29`, matched
case-insensitively at `:109-112`); it is rendered `AcceptEscrow` in declaration position 0,
so the wire ABI (accept = Constr 0, refund = Constr 1, settle = Constr 2, recover sharing
Constr 0 per `escrow.ts:12-17`) is unchanged.

## F-2 — class 6 (parse evidence), correction to the record that must land with F-1

`VERIFICATION.md:41-42` (pascard section) labels the state `parse-rejected-route-prelock`.
The command, exit code 1, and diagnostic are **accurate** — reproduced byte-identical above —
so there is no honesty defect in the record. But the cause classification invites the wrong
disposition: this is a route-register shell-1 artifact whose sole blocker is a reserved-word
identifier, and after F-1's one-token rename it parses clean at the same baseline pin
(exit 0, demonstrated above). Consequences (CU-038 F-1b precedent,
`reviews/w1-r1/CU-038-…-pascard/REVIEW.md:115-122`):

1. the A6 / `accepted-pending-route` disposition of rubric §5 is inapplicable — there is no
   locked form awaiting a route;
2. after the revise lane lands F-1, the gate must be re-run and the state recorded
   `parsed-clean`, exit 0.

## F-3 — class 5 (license/provenance), minor, non-blocking: header translation date disagrees with the unit's `SOURCE.md`

- Artifact `:68` — `date: 2026-09-24`.
- `SOURCE.md:12` — `**Translation date:** 2026-09-26`; `VERIFICATION.md:3` — `date:
  2026-09-26 (W2 authoring gate)`; the artifact file enters git in commit `908fdbacc` dated
  2026-09-26 (`git log --follow --format="%h %ad %s" --date=short -- <artifact>`).
- Systemic: measured this session across W2 units — CU-205, CU-210 and CU-212 all show
  header `2026-09-24` vs `SOURCE.md` `2026-09-26` (CU-211 shows 2026-09-22 vs 2026-09-23).
  Same shape as W1-r1 CU-038 F-3 (`reviews/w1-r1/CU-038-…-pascard/REVIEW.md:135-141`), which
  was judged non-blocking with the controller pinning one convention wave-wide.

Non-blocking on its own (every substantive provenance field verified correct — row id, repo,
pin, path, source sha256, license, base commit, lane, reviewer `queued`). If the lane's
authoring date governs, `SOURCE.md:12` is the file to correct (controller-owned — this
reviewer cannot and did not touch it); if the wave/gate date governs, artifact `:68` becomes
`date: 2026-09-26`. Recommend the controller pin one convention wave-wide.

## N-1 — observation, non-blocking: recover-unreachability wording vs the adabasic sibling

LIMITATIONS §pascard bullet 7 records that malformed datums reject at the typed decode, so
recover is unreachable (stronger). The composition "a source-shaped one-field `Constr 0
[deadline]` datum is malformed under the relocated four-field schema, so no arm — recover
included — fires on source-shaped deposits" is derivable from bullets 1 + 7 but not stated in
one sentence; the adabasic sibling states it explicitly (`LIMITATIONS.md:13`). One clause in
bullet 7 would make the pascard record as explicit as its sibling's. Not a silence — the
schema extension and the decode rejection are both disclosed.

## N-2 — observation, non-blocking: provenance banner length

The header spans :1-70 (58 prose lines + the A1 token block). W1-r1 CU-038 F-4 flagged a
98-line banner as a quality note against an accepted-pilot range of 29-46 lines. This banner
is shorter, and every line I audited is load-bearing (per-leg dispositions and the net
acceptance relation, which PAS-19 requires in the record); a trim is optional, not requested.

---

## Corrections (consolidated, for the fresh revise lane)

1. **F-1 (blocking, class 2):** rename `Accept` → `AcceptEscrow` (or any non-colliding
   PascalCase spelling) at artifact `:80` and `:83`, **keeping declaration position 0**; add
   the reserved-word record line to the header and `LIMITATIONS.md` §pascard as specified in
   F-1. Wire ABI unchanged (accept=0, refund=1, settle=2, recover shares 0).
2. **F-2 (lands with F-1, class 6):** re-run
   `_build/install/default/bin/pascard parse <artifact>` at the baseline pin; record exit 0
   and mechanical state `parsed-clean` in `VERIFICATION.md` (replacing
   `parse-rejected-route-prelock`, which described the pre-correction state). Do **not**
   record `accepted-pending-route` for this artifact.
3. **F-3 (minor, class 5):** settle the header-vs-`SOURCE.md` translation-date convention
   with the controller (wave-wide; not this lane's unilateral call).
4. **N-1 (optional):** one clause in LIMITATIONS §pascard bullet 7 making the
   source-shaped-datum rejection explicit.

## Checks run (all in this session, from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256 <artifact>` → `e76f4c4f…` **matches** the ask (run twice; unchanged after
   all experiments).
2. `shasum -a 256 <corpus index.pebble>` → `01a193df…` **matches** the ask / SOURCE.md /
   header.
3. Read in full: `index.pebble` (96 lines), `offchain/escrow.ts` (176 lines), artifact (99
   lines), `SOURCE.md`, `LIMITATIONS.md`, `VERIFICATION.md`, `REVIEW-RUBRIC.md`,
   `sections/pascard.md`, locked fixture, FC05 `vault.pascard`, FC06 `port.pascard`, FC01
   `claim.pascard`, W1-r1 CU-038 dossier (precedent), CU-211 `LIMITATIONS.md` (precedent).
4. **A6 gate**: `_build/install/default/bin/pascard parse <artifact>` → exit **1**,
   diagnostic `…:80:22: error: [PASC-P5-E010] expected an action constructor` — byte-identical
   to `VERIFICATION.md:42`.
5. Root cause read: `src/pascard/lexer.mll:29` (keyword `accept`), `:109-112`
   (case-insensitive `ident_or_kw`), `:127,180` (single `token_mode v2` rule, both modes);
   `src/pascard/surface_bridge.ml:74-90` (`v2_take_ident` accepts only IDENT/REDEEMER),
   `:317` (`~what:"an action constructor"`).
6. Isolation: control parse via `/dev/stdin` → same failure at 80:22; rename pipe
   (`perl -pe 's/\bAccept\b/AcceptEscrow/g if $. == 80 || $. == 83'`) → exit **0**,
   `name: PebbleTwoPartyEscrow / params: [Context] / body: [case]`. No file written.
7. Validity-predicate census: `grep -oh "Validity\.[A-Za-z]*"` over
   `examples/family/contracts/*/pascard/*.pascard` + all corpus `*.pascard` →
   `StartsAfter` ×26, `StartsAtOrAfter` ×20, nothing else (upper-bound-gap claim **TRUE**).
8. Action-enum census: all `^type .* = (…);` declarations across 58 corpus pascard artifacts
   — `Accept` is the only reserved-word collision in the wave.
9. `preludeTypesSrc.ts:220-233` read — `ExtendedInteger`/`IntervalBoundary` shapes confirm
   the raw-`n`-vs-`isInclusive` claim.
10. License: `licenses/HarmonicLabs/pebble/9f1ee2edb7d8/LICENSE` → Apache License 2.0.
11. Catalogue row: `contract_catalogue.jsonl:212` CC-0212 = Pebble two-party escrow, Escrow,
    Spending, HarmonicLabs/pebble.
12. Lane-id census: all 10 pilot + 24 W1 + 24 W2 pascard headers use `wave-cu-NNNN-pascard`
    — artifact's `lane: w2-cu-0212-pascard` (:69) matches the wave convention and the
    W1-r1-settled ledger form.
13. Date-pattern census: CU-205/CU-210/CU-212 headers `2026-09-24` vs SOURCE.md `2026-09-26`
    (systemic); `git log --follow` on the artifact → added in `908fdbacc`, 2026-09-26.
14. Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`) surveyed for the locked PasCard
    surface: FC01-pascard locked fixture at :302-329 (checked-cast register — not used by
    this artifact, which is route-register; both registers sanctioned by `sections/pascard.md`
    "Evidence registers").

## What I did NOT check

- I did not execute, compile, or evaluate any corpus code (forbidden; corpus is read-only).
- I did not run `dune build` or `make` (forbidden); the parse route used the prebuilt
  `_build/install/default/bin/pascard` as the ask directs.
- The net acceptance relation is stated, not machine-checked (the lane discloses this,
  `LIMITATIONS.md:74`); I verified its internal consistency against the traced legs only.
- `ValuePaidToAtLeast` aggregation semantics in the compiler (first-match vs
  total-per-recipient) were not pinned by me; the lane records the divergence holds under any
  reading because first-match selection is inexpressible (`LIMITATIONS.md:74`) — I verified
  the source's `find` at `index.pebble:61` and accept the reasoning.
- The claim that malformed/infinite lower bounds reject via the checked-bound evaluation
  (header :50-51) was not executed; it is consistent with the surface's checked-bound design
  and is disclosed as unexecuted by the lane.
- The other four languages' artifacts of this unit are out of scope (one artifact under
  review); their LIMITATIONS entries were read only as cross-check context.
- `coverage.jsonl` / `units.jsonl` rows for this unit were not located under
  `lode/language-family/corpus-translation-2026-09-17/` at review time (only `HARNESS.md`,
  `REVIEW-RUBRIC.md`, `reviews/`, `sections/`, `STYLE-GUIDE.md`, `waves/`,
  `WORK-ORDER-TEMPLATE.md` present); lane-convention checks were done against artifact
  headers wave-wide instead.

## Class-by-class summary

| Class | Result | Basis |
|---|---|---|
| 1 Fidelity (blocking) | **pass** | every policy-bearing leg traced (§Claims audited); all drops recorded with source lines; purpose (spending) preserved; no silent simplification |
| 2 Surface legality (blocking) | **FAIL — F-1** | `Accept` is a reserved word (`lexer.mll:29,109-112,180`); unsanctioned by fixture/Phase 8/style guide; CU-038 F-1 precedent |
| 3 Idiomaticity (quality) | **pass** | FC05/FC06-exact shell 1, punctuation per PAS-06, one `require` per line, bare final `accept`, PAS-14 naming throughout (modulo F-1's identifier) |
| 4 Honesty (blocking) | **pass** | all testable claims TRUE (13/13 in §Claims audited); lane uncertainties disclosed as unexecuted; no fake verification data |
| 5 License/provenance (blocking) | **pass** (minor F-3) | A1 fields complete and verified; Apache-2.0 confirmed at the pin; `reviewer: queued` correct for round 1; date-convention note is systemic |
| 6 Parse evidence (blocking) | **pass as logged; F-2 correction lands with F-1** | VERIFICATION.md byte-accurate and reproduced; the `parse-rejected-route-prelock` label must become `parsed-clean` after the rename — A6 pending-route inapplicable |
