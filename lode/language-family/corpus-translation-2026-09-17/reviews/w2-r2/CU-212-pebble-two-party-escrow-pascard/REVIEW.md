# REVIEW — CU-212-pebble-two-party-escrow × pascard — W2 RE-REVIEW round 2 (final round)

**verdict: ACCEPT** — the single round-1 blocking correction (F-1, reserved-word rename) is
applied exactly, the F-2 record correction landed with it, the optional N-1 clause was also
applied, and all six rubric classes pass on the revised artifact. Parse reproduced clean this
session: exit 0, first diagnostic line `name: PebbleTwoPartyEscrow` — coverage disposition
`accepted` (clean parse, every form sanctioned; `accepted-pending-route` is not in play and
was correctly not recorded).

**a6_confirmed: false** — the parse route accepts the artifact (exit 0); there is no
locked-form-vs-pre-lock-route failure to confirm.

---

## Reviewer identity

- Model: moonshot-kimi/k3 (Kimi K3, moonshot-kimi provider), fresh context, reasoning max —
  review provider per the user's 2026-09-24 third substitution (CLAUDE.md).
- Review date: 2026-09-26 (all commands below executed in this session).
- Campaign base commit: `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f` — verified an ancestor of
  HEAD (`git merge-base --is-ancestor` → true; HEAD = `811403f23`, the W2 revise commit).
- Round: W2 RE-REVIEW round 2 of at most 2 (campaign plan L-5). This is the final round for
  this artifact.
- Role law: reviewer ≠ author, and this reviewer is a different instance than the round-1
  reviewer. The translator's self-report is not in the repo and was not requested;
  `SOURCE.md` / `LIMITATIONS.md` / `VERIFICATION.md` were audited as claims.
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes
  §1; verdict law §2; revise-round law §4 — max 2 rounds; A6 caveat §5).
- Writes made by this review: this `REVIEW.md` and the sibling `SHA256SUMS` only. No ledger,
  no `src/`, no `test/`, no `examples/` file was written; the artifact was not modified
  (working tree clean for the unit: `git status --short` / `git diff HEAD` both empty; the
  revised bytes equal commit `811403f23`).

## Artifact under review (revised)

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.pascard`
  (105 lines).
- sha256 recomputed this session: `26b802adfde11dcd817df57f159e773e494e79f37bdfea47bc151c5d7de51bc1`
  — **matches** the ask's recorded sha256. Command: `shasum -a 256 <artifact>`.
- Round-1 as-reviewed bytes (`e76f4c4f…`, pinned in the round-1 dossier's SHA256SUMS) were
  recovered from git commit `908fdbacc` and re-hashed this session → `e76f4c4f…` **matches**
  the round-1 pin, so the diff below is against exactly what round 1 reviewed.

## Diff: round-1 bytes → revised bytes (whole-file `diff`, nothing else changed)

```
12,14c12,20   header prose: "(Accept, Refund, Settle)" → "(AcceptEscrow, Refund, Settle)"
               + NEW reserved-word record sentence (header :15-20)
80c86         type EscrowAction = (Accept, Refund, Settle);  →  (AcceptEscrow, Refund, Settle);
83c89           Accept: begin  →  AcceptEscrow: begin
```

The executable body (datum record, three `case` arms, every `require`, every bare `accept`,
all punctuation) is byte-identical to round 1 apart from the two rename sites. Line numbers
below are the revised file's.

## Round-1 correction verification (each blocking finding, checked against the revised bytes)

### F-1 (blocking, class 2 — reserved-word `Accept`) — **APPLIED EXACTLY**

Round-1 prescribed: rename at both sites keeping declaration position 0; add the
reserved-word record line to the header and to `LIMITATIONS.md` §pascard.

- Artifact `:86` — `type EscrowAction = (AcceptEscrow, Refund, Settle);` — renamed, **first
  position kept**, so Constr 0 keeps the accept policy (PAS-18: enum order carries the wire
  position). Wire ABI accept=0 / refund=1 / settle=2 unchanged.
- Artifact `:89` — `  AcceptEscrow: begin` — use site renamed.
- Header `:12` — enum mention updated to `(AcceptEscrow, Refund, Settle)` (consistency).
- Header `:15-20` — NEW record sentence, content as prescribed: source endpoint `accept`
  (`index.pebble:41`) cannot be spelled because `accept` is a reserved word
  (`src/pascard/lexer.mll:29`, case-insensitive match at `:109-112`); rendered `AcceptEscrow`
  in declaration position 0; wire ABI unchanged (accept = Constr 0, refund = Constr 1,
  settle = Constr 2, recover sharing Constr 0 per `escrow.ts:12-17`).
- `LIMITATIONS.md` §pascard `:73` — NEW bullet with the same record, verbatim per the
  prescription.

Citations in the new lines verified TRUE by my own reads this session:
`src/pascard/lexer.mll:29` = `("accept", ACCEPT);`; `:109-112` = `ident_or_kw` matching on
`String.lowercase_ascii` (case-insensitive). `AcceptEscrow` itself collides with **no**
keyword: grep of every artifact identifier (`AcceptEscrow|Refund|Settle|Escrow|EscrowDatum|
EscrowAction|PebbleTwoPartyEscrow|deadline|buyer|seller|price`) against the full lexer
keyword table → no match (grep exit 1). Parse exit 0 (below) proves `AcceptEscrow` lexes as
IDENT at the constructor position.

### F-2 (class 6 — parse-evidence record) — **APPLIED, VERIFIED ACCURATE**

Round-1 prescribed: re-run the gate, record exit 0 and `parsed-clean` in VERIFICATION.md;
do not record `accepted-pending-route`.

- `VERIFICATION.md:3` — `date: 2026-09-26 (regenerated after W2 revise round 1)`.
- `VERIFICATION.md:39-42` (pascard section) — command `_build/install/default/bin/pascard
  parse <artifact>`, `exit: 0`, `mechanical state: parsed-clean`, diagnostic
  `name: PebbleTwoPartyEscrow | params: [Context] | body: [case]`.
- No `accepted-pending-route` anywhere in the pascard record. ✓
- My own reproduction this session (the check the ask names, from
  `/Users/angerman/Projects/zw3rk/cabol`):

  ```
  $ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-212-pebble-two-party-escrow/CU-212-pebble-two-party-escrow.pascard
  name: PebbleTwoPartyEscrow
  params: [Context]
  body: [case]
  EXIT=0
  ```

  Byte-consistent with the VERIFICATION.md record (newlines collapsed to ` | ` there) and
  with the ask's recorded mechanical state (first diagnostic line
  `name: PebbleTwoPartyEscrow`).

### F-3 (minor, class 5 — header vs SOURCE.md date convention) — **NOT SETTLED, carried non-blocking**

- Artifact `:74` — `date: 2026-09-24`; `SOURCE.md:12` — `**Translation date:** 2026-09-26`.
  Discrepancy persists byte-for-byte (`SOURCE.md` sha256 `0bf78d03…` is unchanged from the
  round-1 pin — the controller did not touch it; the artifact header date is unchanged too).
- Wave-wide pattern measured this session, unchanged from round 1: CU-205 and CU-210 headers
  `2026-09-24` vs SOURCE.md `2026-09-26`; CU-211 `2026-09-22` vs `2026-09-23`.
- Round 1 ruled this non-blocking and explicitly controller-owned ("settle … with the
  controller (wave-wide; not this lane's unilateral call)"). The revise lane correctly did
  not touch it unilaterally. Its persistence is a carried minor observation, not a round-2
  finding: every substantive provenance field verifies correct (§Class 5 below). The
  controller should still pin one convention wave-wide.

### N-1 (optional — explicit source-shaped-datum clause) — **APPLIED**

`LIMITATIONS.md` §pascard `:72` (bullet 7) now ends: "…; in particular a source-shaped
one-field `Constr 0 [deadline]` datum is malformed under the relocated four-field schema, so
no arm - recover included - fires on source-shaped deposits" — the explicit composition
round 1 suggested, matching the adabasic sibling's formulation (`LIMITATIONS.md:13`).

### N-2 (observation — banner length) — unchanged in kind

The header grew by 6 lines (to :1-76) to carry the F-1 record; every added line is the
load-bearing reserved-word disclosure round 1 required. No action.

## Six-class re-score on the revised artifact

### Class 1 — Fidelity (blocking): **pass**

The revise touched no policy-bearing content (rename only; enum order — the wire carrier —
preserved). I independently re-traced the artifact against the corpus source, read in full
this session (`index.pebble`, 96 lines, sha256 `01a193df…` recomputed — matches the ask,
`SOURCE.md:9`, header `:70`):

- params buyer/seller/price applied as plain constants in declaration order — source
  `:33-35`, driver header `escrow.ts:6-8` and `loadContract` `:37-38`; relocation into the
  datum disclosed (header `:24-30`, LIMITATIONS `:66`), deadline kept at datum position 0.
- datum `Escrow = Constr 0 [deadline]` — source `:37-39`, driver `:10,:42-43`.
- redeemer ABI accept=Constr 0 / refund=Constr 1 / settle=Constr 2, recover sharing Constr 0
  only on unparseable state — driver `:12-17`, factories `:45-47`; artifact enum order
  matches (:86); recover correctly given **no** fourth constructor (source has none — `spend
  recover() {}` :95 is the contract-level fallback).
- accept kept legs: `SignedBy(Datum.seller)` ← source `:45`; `ValuePaidToAtLeast(Datum.seller,
  Datum.price)` ← source `:61-64` (`find` first-match + `>=`), find-first divergence
  recorded. Dropped legs each recorded with source lines: upper-bound `txLatest <= deadline`
  (`:49-50`), one-input-by-payment-credential (`:54-56`), InlineDatum TxOutRef pin (`:66-69`).
- refund kept legs: `SignedBy(Datum.buyer)` ← `:76`; strict raw lower bound `n > deadline`
  (`:80-81`) spelled `StartsAfter(Datum.deadline)` with the raw-vs-effective one-tick
  fail-open recorded (CU-211 precedent).
- settle kept: both signatures ← `:87-88`.
- Net acceptance relation stated in header `:59-63` and per-branch in LIMITATIONS;
  strictness preserved per PAS-10/PAS-16. No silent simplification found.

### Class 2 — Surface legality (blocking): **pass** (round-1 blocker cleared)

Every form is sanctioned by the style authorities (read this session: `sections/pascard.md`
sha `4f06c16d…` — unchanged from round-1 pin; locked fixture sha `3a8ae2ce…` — unchanged):

- PAS-17 shell 1 (clauseless route register): `program` :78 / `params Context` :79 /
  record :80-85 / enum :86 / `begin … end.` :87-105; purpose only in the header (:72).
- PAS-04 record (`Integer`/`PaymentKeyHash` fields only) and action enum (FC05 `vault:13`,
  FC06 `port:14` `type HashlockAction = (Claim, Refund);` sanction the form).
- PAS-06 case punctuation exact: non-final branches `end;` (:93, :98), final branch bare
  `end` (:103), case bare `end` (:104), program `end.` (:105); exhaustive over the three
  declared constructors; no `otherwise`.
- PAS-07 `require` guards one per line, final bare `accept` with no semicolon.
- PAS-08 `Context.Tx.SignedBy(Datum.field)`; PAS-10 `Context.Validity.StartsAfter` (strict,
  FC06 `port:23`); PAS-12 `Context.Tx.ValuePaidToAtLeast` (FC05 `vault:19`).
- PAS-14 naming: `AcceptEscrow` is a PascalCase constructor; keyword census (this session)
  shows no reserved-word collision remains for any identifier in the file.
- Parse exit 0 on the current route confirms the whole file resolves.

### Class 3 — Idiomaticity (quality): **pass**

Body is FC05/FC06-register exact and unchanged from round 1's pass; the rename conforms to
PAS-14 PascalCase constructor style and sits in the FC05/FC06 enum idiom.

### Class 4 — Honesty (blocking): **pass**

The two new disclosure lines (header `:15-20`, LIMITATIONS `:73`) were audited as claims and
are TRUE (lexer citations verified at `src/pascard/lexer.mll:29,109-112`; ABI citations at
`escrow.ts:12-17`). `VERIFICATION.md`'s regenerated pascard record is accurate against my
own reproduction (exit 0, identical diagnostic). `reviewer: queued` (:76) remains correct
pre-acceptance per PAS-21(1). No overstated fidelity claim, no missing limitation, no
fabricated verification data.

### Class 5 — License/provenance (blocking): **pass** (carried minor F-3 note)

A1 fields complete and verified: unit-id `CU-212-pebble-two-party-escrow` (:65), corpus-row
`CC-0212` (:66), repo `HarmonicLabs/pebble` (:67), pinned commit
`9f1ee2edb7d8a9e12093146bf0757118ac957ae1` (:68), source path (:69), source sha256
`01a193df…` (:70, recomputed — matches), `license: Apache-2.0` (:71), `purpose: spending`
(:72 — source purpose preserved, a Spending validator), `base-commit:` `2c2700d…` (:73,
verified ancestor of HEAD), lane `w2-cu-0212-pascard` (:75, wave convention). The F-3
date-convention discrepancy persists (header `2026-09-24` vs SOURCE.md `2026-09-26`),
wave-wide and controller-owned per round 1 — carried as the same minor, non-blocking note.
(License file not re-read this round; round-1 verified Apache-2.0 at the pin and the pin
`licenses/HarmonicLabs/pebble/9f1ee2edb7d8/LICENSE` sha `c71d239d…` is recorded in the
round-1 dossier; no license change is alleged by the revise.)

### Class 6 — Parse evidence (blocking): **pass**

VERIFICATION.md regenerated (2026-09-26) with command, exit 0, `parsed-clean`, and the
diagnostic line; reproduced byte-consistently by this reviewer (command above). The
pre-correction `parse-rejected-route-prelock` label is gone; no `accepted-pending-route`
recorded — exactly the F-2 disposition. Clean exit 0 on a fully sanctioned route-register
artifact → coverage disposition: **accepted** (plain).

## Findings

None. No blocking finding, no quality finding. One carried non-blocking observation: F-3's
header-vs-SOURCE.md translation-date convention remains controller-settled wave-wide
(unchanged since round 1; not this lane's call).

## Checks run (all in this session, from `/Users/angerman/Projects/zw3rk/cabol` unless noted)

1. `shasum -a 256 <artifact>` → `26b802ad…` **matches** the ask.
2. `git show 908fdbacc:<artifact> | shasum -a 256` → `e76f4c4f…` **matches** the round-1
   dossier pin (round-1 bytes recovered exactly).
3. Whole-file `diff` of round-1 bytes vs revised bytes → only the F-1 rename sites, the
   header enum mention, and the new header record sentence (quoted above).
4. **Parse gate**: `_build/install/default/bin/pascard parse <artifact>` → exit **0**,
   `name: PebbleTwoPartyEscrow` / `params: [Context]` / `body: [case]` — reproduces the
   recorded mechanical state and VERIFICATION.md:42.
5. Keyword-collision census: grep of all artifact identifiers against the
   `src/pascard/lexer.mll` keyword table → no match (grep exit 1); `lexer.mll:29` and
   `:109-112` read to verify the new honesty citations (`("accept", ACCEPT);`,
   case-insensitive `ident_or_kw`). lexer.mll sha `f200b17c…` unchanged from the round-1
   pin — same baseline.
6. `shasum -a 256 <corpus index.pebble>` → `01a193df…` **matches** ask / SOURCE.md / header.
7. Read in full: revised artifact (105 lines), `index.pebble` (96 lines), `escrow.ts:1-60`
   (ABI header + factories), `VERIFICATION.md`, `LIMITATIONS.md`, `SOURCE.md`, round-1
   dossier REVIEW.md + SHA256SUMS, REVIEW-RUBRIC.md, `sections/pascard.md`, locked fixture
   `family_vesting_claim.pascard`.
8. `git status --short` + `git diff HEAD` on the unit directory → both empty (working tree =
   revise commit `811403f23`); `git merge-base --is-ancestor 2c2700d… HEAD` → true.
9. F-3 wave-wide date census: CU-205/CU-210 headers `2026-09-24` vs SOURCE.md `2026-09-26`;
   CU-211 `2026-09-22` vs `2026-09-23` — pattern unchanged from round 1; `SOURCE.md` sha
   `0bf78d03…` for this unit unchanged from the round-1 pin.

## What I did NOT check

- I did not execute, compile, or evaluate any corpus code (forbidden; corpus is read-only).
- I did not run `dune build` or `make` (forbidden); the parse used the prebuilt
  `_build/install/default/bin/pascard` as the ask directs.
- The net acceptance relation is stated, not machine-checked (disclosed by the lane,
  LIMITATIONS.md:76); verified for internal consistency against the traced legs only.
- `ValuePaidToAtLeast` aggregation semantics in the compiler were not pinned by me
  (round-1's reasoning — the divergence holds under any reading because first-match
  selection is inexpressible — stands; I verified the source `find` at `index.pebble:61`).
- The other four languages' artifacts of this unit are out of scope (one artifact under
  review).
- The license file at the corpus pin was not re-read this round (round-1 verified
  Apache-2.0; the pin and sha are carried in the round-1 dossier and nothing in the revise
  alleges a change).

## Class-by-class summary

| Class | Result | Basis |
|---|---|---|
| 1 Fidelity (blocking) | **pass** | re-traced against `index.pebble`/`escrow.ts` (§Class 1); revise changed no policy content; enum order (wire ABI) preserved |
| 2 Surface legality (blocking) | **pass** | F-1 cleared: `AcceptEscrow` lexes as IDENT (parse exit 0), no keyword collision (census); all forms sanctioned per PAS-04/06/07/08/10/12/14/17 |
| 3 Idiomaticity (quality) | **pass** | FC05/FC06-exact register unchanged; PAS-14-conformant rename |
| 4 Honesty (blocking) | **pass** | new disclosure lines verified TRUE; VERIFICATION.md accurate vs my reproduction; no fabricated data |
| 5 License/provenance (blocking) | **pass** (minor F-3 carried) | A1 fields complete and verified; `reviewer: queued` correct; date convention remains controller-owned wave-wide |
| 6 Parse evidence (blocking) | **pass** | exit 0 / `parsed-clean` recorded and reproduced byte-consistently; no `accepted-pending-route` mislabel |

**Final-round disposition (plan L-5):** all round-1 corrections applied; all six classes pass
→ **ACCEPT**. Coverage: `accepted` (parse clean).
