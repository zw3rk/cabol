# Senior review (W1 round 1) — CU-040-cardano-foundation-template-vault-scalus × pascard

**VERDICT: REVISE** — **a6_confirmed: true**. One blocking finding (F-1): the
artifact header and LIMITATIONS assert a PosInf-lower-bound divergence corner of
the `isEntirelyAfter` → `StartsAfter` mapping that is **false against the
corpus-pinned Scalus source** — the pinned library returns `false` on non-finite
bounds, so no divergence corner exists and the mapping is exact in every bound
class. The error is in the conservative direction (it understates fidelity) and
the policy body (lines 72–103) is **correct and must not change**; the fix is a
documentation-only correction, specified exactly below. Four non-blocking
observations (O-1…O-4). All other checks pass: every form is authority-sanctioned
(A3/A6), the parse gate reproduces exit 0 `parsed-clean` exactly as recorded, all
A1 provenance tokens verify against the ledgers and the corpus, and the dropped-leg
record is comprehensive with the net acceptance relation correctly stated and
correctly directed.

- reviewer: qwen3.8-max (qwen-alibaba-model-studio-intl), fresh context, reasoning xhigh
- date: 2026-09-22
- campaign base commit (surface pin): 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- review round: W1 r1 (campaign plan T-14/T-21); review-log.jsonl carries 0 rows
  for CU-040 (`grep -c "CU-040" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl`
  → `0`), so the header's `reviewer: queued` is the correct token (PAS-21(1)).
- bias control honored: the translator's self-report was not requested or
  reconstructed; SOURCE.md/LIMITATIONS.md were audited as controller-assembled
  claims and credited as nothing. Sibling W1-r1 review dossiers were not read.
- write-set law honored: this review wrote only `REVIEW.md` + `SHA256SUMS` inside
  `reviews/w1-r1/CU-040-cardano-foundation-template-vault-scalus-pascard/`. No
  ledger, src/, test/, Makefile, examples/, or locked-surface-migration file was
  touched; git read-only; no dune build / make; no corpus code executed; corpus
  read-only under `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`.

## Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.pascard`
- sha256 `350786aa9e2d3bdcfc90ad406c4473d119c6d7595be65391e022db9d3b756205`
  — **verified this session** (`shasum -a 256`), matches the ask, coverage.jsonl, and VERIFICATION-era record.
- Corpus source of record:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vault/fullstack/VaultValidator.scala`
  — sha256 `95e48a9f8c63f2e09538e59eee4bb6e1b7faf3464dd3f5fd0987fe13da7994bc`
  **verified this session**, matches ask/SOURCE.md/units.jsonl. Read in full (257 lines).

## Checks run (this session, in order)

| # | Check | Command / evidence | Result |
|---|---|---|---|
| C1 | Artifact sha256 | `shasum -a 256 examples/.../CU-040-....pascard` | `350786aa…` matches ask ✓ |
| C2 | Source sha256 | `shasum -a 256 <corpus>/…/vault/fullstack/VaultValidator.scala` | `95e48a9f…` matches ask/SOURCE.md/units.jsonl ✓ |
| C3 | Parse gate (the ask's exact command) | `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.pascard` | exit **0**; stdout `name: CardanoFoundationTemplateVaultScalus` / `params: [Context]` / `body: [case]` — byte-identical to VERIFICATION.md pascard section ✓ |
| C4 | Source read in full | `VaultValidator.scala:1-257` | all four arms + helpers + error constants mapped (§ Fidelity trace) |
| C5 | Style authorities read | `sections/pascard.md` (PAS-01…PAS-21 + parse-gate note), `test/family/locked_fc01/family_vesting_claim.pascard`, `examples/family/contracts/FC05-vault-claim-cancel/pascard/vault.pascard`, `FC06-htlc-hashlock/pascard/port.pascard`, `REVIEW-RUBRIC.md`, Phase 8 HTML (token grep) | forms judged by sanction, not route (§ Class 2) |
| C6 | Scalus `isEntirelyAfter` semantics from the corpus pin | `<corpus>/repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala:253-260`; v3 re-export of v1.Interval `v3/Contexts.scala:31-32`, `validRange: Interval` `:881` | finite-closed `t < b`, finite-open `t ≤ b`, **non-finite → `case _ => false`** — refutes the header corner claim (F-1); confirms strict `StartsAfter` mapping |
| C7 | In-pin corroboration of C6 | `<corpus>/repositories/scalus3/scalus/ea3f939bdc3b/scalus-site/content/security/common-vulnerabilities.mdx:259-262` ("return `false` on one [unbounded range]"); `scalus-skills/skills/smart-contract-security-review/references/vulnerabilities.md:1011` ("fail closed on an infinite bound") | two independent in-pin sources agree with C6 ✓ |
| C8 | Origin of the wrong claim | `<corpus>/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src-errormsg-categories/PL-USF-08-Certifying-PreludeGt/Plinth.hs:41-47` — hand-written helper: `PosInf -> True` | the "Plinth twin" behavior was misattributed to Scalus (F-1) |
| C9 | Surface-side validity semantics | `src/backend/residual_sc_fragment.ml:4533-4549` (interval decode; "NegInf … and PosInf … both fail closed"; closure honored: open lower bound → t+1), `:4556-4563` (strict form = `PLt deadline eff`), `:4977-4984` (`validity_starts_after_bound`) | surface `StartsAfter` = F > t with F = closed b / open b+1, infinite → reject — **identical to C6 in every bound class** |
| C10 | `ValuePaidToAtLeast` backend semantics | `src/backend/residual_sc_fragment.ml:4985-5012` (S1 ABI comment: sum over DISTINCT serialized TxOut Data, dedup by `PEqualsData`; malformed shapes fail closed; Script credentials skipped) | AtLeast reading confirmed; dedup corner → O-1 |
| C11 | Datum-field decode architecture (status-as-Integer risk) | `src/backend/residual_sc_fragment.ml:2270-2272` ("[with_datum_field] deliberately knows only one field index"), `:2469-2471` (per-field decode: `Datum_int → PUnIData`, `Datum_bytes → PUnBData`), `:2273` (`guard_spending_datum_constr` checks outer tag/arity) | lazy per-field decode: the unread `status` Constr is never decoded; outer Constr 0 / 6 fields matches the record → O-4 resolved as sound |
| C12 | Precedents cited by the artifact | CU-005 `.pascard:48-53` (bare-accept Bid/Withdraw branches — real ✓); CU-022 `.pascard:61-84` (shell 2 + record + enum sibling, same repo/commit ✓); CU-041 `.pascard:42-53` (shell 2, camelCase `lockUntil`, `StartsAfter(Datum.lockUntil)` ✓) | all cited precedents exist as described |
| C13 | Ledgers (read-only) | `corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` CU-040 pascard row (sha `350786aa…`, exit 0, parsed-clean, lane `w1-cu-040-pascard`, review "queued (W1 round 1)"); `units.jsonl` CC-0040 row (repo/commit/path/sha/license MIT/spending/wave W1); `review-log.jsonl` (0 CU-040 rows); `waves/W1-selection.md:58` (row 3 = CU-040, MIT) | all header tokens verify; lane-token mismatch → O-2 |
| C14 | License | `<corpus>/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/LICENSE` → "MIT License / Copyright (c) 2025 Cardano Foundation" | MIT ✓ (A8 clean) |
| C15 | Pilot calibration | `reviews/pilot-t17/REVIEW.md` (F-1/F-2 boundary-claim corrections; S-7 reviewer tokens; S-8 doc granularity; S-9 lane-id scheme → integration gate) | F-1 fix-option-(b) precedent applied to F-1 below; S-9/S-8 precedent applied to O-2/O-3 |
| C16 | Authoring-commit dates | `git log -1 --format="%h %ad %s" --date=iso 6697c680e` → 2026-09-23 13:03 +0900; `e7d9a30f7` (STYLE-GUIDE v1.1) → 2026-09-23 09:12 +0900 | header `date: 2026-09-22` = lane run day; v1.1 (PAS-16…21) predates W1 authoring → O-3 note only |

## Class-by-class scoring

### 1. Fidelity (blocking) — PASS with F-1 (record accuracy)

Full trace of every policy-bearing element of `VaultValidator.scala` (source line
→ artifact line or LIMITATIONS/header record):

**Dispatch / ABI**
- 4-way redeemer dispatch (`:73-78`) → `case Context.Redeemer of` with all four
  labels (`.pascard:85-102`); enum declared in exact source order
  (`type VaultAction = (Deposit, InitiateWithdrawal, FinalizeWithdrawal, Cancel);`
  `:83` = source `:25-29`) → Constr 0–3 wire positions preserved (PAS-18 ✓).
- Datum ABI: `State(owner, recoveryKey, status, amount, waitTime,
  finalizationDeadline)` (`:14-21`) → `VaultDatum record` six fields in the same
  order (`:75-82`). Type mappings all recorded: ByteString→PaymentKeyHash
  (each field used only as `v1.PubKeyHash` at `:113`/`:168` — header `:7-8`);
  Status enum→Integer under the declared Idle=0/Pending=1 convention, never read
  (header `:11-15`, LIMITATIONS `:84`); BigInt→Integer; PosixTime→Integer with no
  unit conversion (LIMITATIONS `:85`, PAS-15(10), CU-022/CU-041 precedent verified C12).
  Decode-soundness of the unread status field confirmed against the backend's lazy
  per-field decode (C11) — the convention cannot fail the other five fields.
- `d.getOrFail(...).to[State]` (`:72`), `findOwnInputOrFail`,
  `findOwnOutputsByCredential`, inline-`OutputDatum` unwrap → absorbed into the
  typed Datum binding + `purpose spending` (header `:48-52`, LIMITATIONS `:88`);
  inline-vs-hashed datum distinction recorded inexpressible ✓.

**Deposit arm** (source `:81-103`: own-input lookup, exactly-one vault output
`:84`/`:197-202`, same-owner/same-recoveryKey `:85`/`:209-216`, to-own-address
`:86`, ADA-only `:89`, ADA strictly added `:91`, entire-vault-spent `:92`/`:188-192`,
new-datum amount/waitTime/deadline/status equalities `:93-102`) → bare `accept`
(`:86-88`). Whole policy inexpressible (output scan, value ops, datum equality —
PAS-15(8)/(11)/(12)); recorded as documented fail-open per PAS-19(c) with the
CU-005 Bid/Withdraw precedent (verified real, C12) in header `:34-38` and
LIMITATIONS `:73`. PAS-19 posture check: pascard has no reject statement
(PAS-15(4)) and no sanctioned always-false predicate, so fail-closed is not
spellable for an arm with zero expressible legs; PAS-19 explicitly makes review
the posture-setter when the whole policy is inexpressible — **this review sets
the posture: documented fail-open, as authored, is correct** given the record
states the arm is strictly weaker and the net relation sentence is present
(LIMITATIONS `:89`).

**InitiateWithdrawal arm** (source `:105-144`) → `require
Context.Tx.SignedBy(Datum.owner);` (`:90`) = source `:112-115` ✓. Dropped and
recorded: status-is-Idle `:106-109` (LIMITATIONS `:74`); exactly-one-output /
to-own-address / same-owner-recoveryKey `:117-124` (`:75`); value conservation
`:127-130` (`:76`); finiteOrFail upper bound + `requestTime + waitTime` +
new-datum deadline equality `:136-143` (`:77`, no Ends* predicate, no arithmetic —
PAS-15(11); backdating rationale of source `:132-135` acknowledged). The
new-datum `status.isPending` leg `:139` (MustBePending) is covered only by the
universal dropped-legs clause (header `:30-33` "all continuing-output or
state-machine conditions … no continuing-datum read") — see O-3.

**FinalizeWithdrawal arm** (source `:146-161`) →
`require Context.Validity.StartsAfter(Datum.finalizationDeadline);` (`:94`) =
source `:148` **verified exact in every bound class** (C6×C9: finite-closed
`b > t`; finite-open `b+1 > t`; NegInf/PosInf both reject on both sides — the
header's claimed divergence corner does not exist, F-1);
`require Context.Tx.ValuePaidToAtLeast(Datum.owner, Datum.amount);` (`:95`) =
source `:154-160` sum-over-owner-outputs ≥ amount with AtLeast preserved, not
tightened (PAS-12 ✓; credential-matching nuance flagged by the lane and confirmed
benign: the backend matches only PubKey credentials, exactly the source's
`Credential.PubKeyCredential` filter, C10). Dropped and recorded: status-is-Pending
`:147` (`:78`); entire-vault-spent `:149-150` (`:79`); no-return-to-vault `:152-153`
(`:80`); at-least-one-owner-output `:154-157` subsumed by the AtLeast payout
**except at amount = 0** — the exception is honestly named with its fail-open
direction (`:81`) ✓.

**Cancel arm** (source `:163-184`) → `require
Context.Tx.SignedBy(Datum.recoveryKey);` (`:99`) = source `:167-170` ✓ (recovery
key, not owner — the source's stolen-owner-key rationale `:164-166` respected).
Dropped and recorded: status-is-Pending `:172` (`:82`); the four continuing-output
equalities `:174-183` (`:83`). The `getVaultOutput` exactly-one check `:174` and
`requireSameOwner` `:175` are covered only by the universal clause — see O-3.

**Cross-cutting**: 30+ inline error strings (`:219-256`) — no channel, recorded
(`:87`, PAS-15(4)); no mint constraint in source, none added (header `:54`);
purpose never swapped (spending throughout, manifest "Script purpose: Spending"
verified C13); net acceptance relation stated and **direction-correct**: strictly
weaker, every arm a superset of its source arm (verified arm-by-arm above; the
one surface property that technically qualifies the unconditional superset wording
is the sanctioned helper's output-dedup, O-1 — a systematic surface property, not
a translation choice).

F-1 below is a fidelity-**record** defect (the header misstates the source
helper's infinite-bound behavior), not a translation defect; the translation of
every operator/branch/literal is either exact or recorded.

### 2. Surface legality (blocking) — PASS (A3 by sanction; A6 confirmed)

Form-by-form sanction (route behavior not used as the test):

| Form (artifact line) | Sanction |
|---|---|
| `(** … *)` provenance header (`:1-70`) | PAS-02 (FC05/FC06 form); all 12 A1 tokens present |
| Shell: `program N;` / `params Context` / `purpose spending` / type decls / `begin … end.` (`:72-103`) | PAS-17 **shell 2** exact, no hybrid, no era clause; pilot-accepted DO precedents CU-019/CU-029/CU-041/CU-112; sibling CU-022 same arrangement (C12) |
| `type VaultDatum record … end;` (`:75-82`) | PAS-04 (FC01 claim:3-6, FC05:7-12); field types `PaymentKeyHash`/`Integer` only (PAS-04, PAS-15(10) honored — no PosixTime) |
| `type VaultAction = (…);` (`:83`) | PAS-04 (FC05:13, FC06:14); PAS-18 order/complete |
| `case Context.Redeemer of` bare labels, `begin…end` arms, punctuation `end;`/`end`/`end`/`end.` (`:85-103`) | PAS-06 exactly (FC05:15-26); exhaustive, no default branch |
| `require Context.Tx.SignedBy(Datum.owner/.recoveryKey);` (`:90,:99`) | PAS-07/PAS-08 route register (FC05:17,23) |
| `require Context.Validity.StartsAfter(…);` (`:94`) | PAS-10 strict form (FC06:23); PAS-16 by-helper strict spelling; backend semantics match source (C6×C9) |
| `require Context.Tx.ValuePaidToAtLeast(…);` (`:95`) | PAS-12 (FC05:19), AtLeast not tightened |
| bare `accept` Deposit arm (`:87`) | PAS-19(c) documented fail-open; CU-005/CU-084 precedent |
| camelCase record fields (`recoveryKey`, `waitTime`, `finalizationDeadline`) | PAS-14 lowercase-initial fields matching source names; accepted precedent CU-041 `lockUntil`, CU-017 `initiatorMinimum`, CU-042 `startTimestamp` (grep-verified across the cohort) |
| Program name `CardanoFoundationTemplateVaultScalus` | PAS-14 PascalCase unit-slug derivation; matches parse diagnostic |

No invented syntax, no `reject`, no `if/then/else`, no loops, no compound
conditions, no arithmetic operators, no foreign-language leakage (no Aiken
`when … is`, no PlutusTx/Haskell forms, no snake_case plumbing), no dossier-only
forms (PAS-15 list respected). Parse-clean at base is the **expected** state for a
route-register artifact (pascard.md parse-gate note) and here coincides with full
sanction — judged by sanction per the ask, not by route acceptance. Phase 8 HTML
grep: `SignedBy`×2, `StartsAtOrAfter`×1 present; `StartsAfter`/`ValuePaidToAtLeast`
are route-register-sanctioned via FC06:23/FC05:19 and the PAS-16/PAS-12 DO
citations (pilot-accepted CU-005:55, CU-041:52-57 use the same forms).

### 3. Idiomaticity (quality) — PASS, zero findings

Reads exactly like the FC05/FC06 canon: same clause order, same guard-per-line
rhythm, same arm shape (guards then bare `accept`), Finalize arm's time→payment
order mirrors FC05 Claim's time→payment order and the source's own check order.
Header prose follows the campaign's deep-banner convention (FC05/FC06/CU-022
style) and the coverage-gate note confirms A1 tokens were lint-verified in it.

### 4. Honesty (blocking) — PASS on REJECT triggers; F-1 is the accuracy finding

- No overstated fidelity: the only false claim found (F-1) **understates**
  fidelity (asserts a deviation corner that does not exist). No missing
  limitations in the blocking sense: every dropped leg is recorded, two at
  category level only (O-3). No fake verification data: the recorded exit 0 /
  parsed-clean / diagnostic reproduce **byte-identically** (C3).
- Audited-and-true LIMITATIONS claims (sample, all testable ones tested):
  CU-005 Bid/Withdraw bare-accept precedent (C12 ✓); CU-022/CU-041
  PosixTime→Integer precedent (C12 ✓); PAS-19(c)/PAS-15 item citations resolve to
  the rules they name ✓; amount=0 subsumption exception (`:81`) matches the
  AtLeast reading of the backend (C10) ✓; "no reject statement on this surface"
  (`:87`) matches PAS-07/PAS-15(4) ✓; net relation sentence present and
  direction-correct (`:89`, PAS-19 requirement) ✓.
- Audited-and-**false** claims → F-1: (a) "Scalus returns true for a PosInf lower
  bound" (header `:25-27`, LIMITATIONS `:86`); (b) "the scalus library source is
  not in the snapshot" (LIMITATIONS `:91`) — it is, at
  `repositories/scalus3/scalus/ea3f939bdc3b`, and this unit's own adabasic section
  (`:20`) cites its `v1 Contexts.scala:253-260` — the exact lines that refute (a).
  Both errors are traceable to grounding the corner in the seungheonoh Plinth
  comparison helper (`Plinth.hs:41-47`, `PosInf -> True` — a different library's
  faithful-Plutus reimplementation) instead of the pinned Scalus source. The lane
  surfaced its grounding as an uncertainty for reviewer checking — the opposite of
  fabrication — so this is REVISE, not REJECT.

### 5. License / provenance (blocking) — PASS

All A1 tokens present and verified against primary evidence (C1/C2/C13/C14):
unit-id ✓, corpus-row CC-0040 ✓ (units.jsonl + W1-selection.md:58), source-repo
✓, source-commit `cbc86fc5d5a2…` ✓ (matches corpus directory pin), source-path ✓,
source-sha256 ✓ (recomputed), license MIT ✓ (LICENSE file read; units.jsonl MIT;
A8 clean), purpose spending ✓ (manifest row "Spending"; A9 preserved),
base-commit `2c2700dcc…` ✓ (campaign pin), date 2026-09-22 (O-3), lane
`w1-cc-0040-pascard` (O-2), `reviewer: queued` ✓ correct for a first-round
artifact (0 prior review-log rows; PAS-21(1)).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md pascard section records: command `dune exec pascard -- parse
<artifact>` (via `_build/install/default/bin/pascard`), exit 0, state
`parsed-clean`, diagnostic `name: CardanoFoundationTemplateVaultScalus | params:
[Context] | body: [case]`. Reproduced this session with the ask's exact command
(C3): exit 0, identical three-line output. No unlogged failure. A6 determination:
every form authority-sanctioned (Class 2 table) **and** no parse failure exists to
reproduce → **a6_confirmed: true**. (The artifact parses at base, so
accepted-pending-route is not needed; on a post-ACCEPT record it would be plain
accepted.)

## Blocking finding — exact corrections for the revise lane

**F-1 (class 1 record accuracy / class 4 claim accuracy; documentation-only).**
The header sentence (`.pascard:25-27`) "one unreachable corner differs — Scalus
returns true for a PosInf lower bound where this surface's validity view rejects
infinite bounds" and LIMITATIONS `:86` ("StartsAfter mapping corner: Scalus
isEntirelyAfter returns true for a PosInf lower bound …") are **false against the
campaign's definitional source of record**. Evidence: the corpus-pinned Scalus
library `<corpus>/repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala:253-260`:

```scala
def isEntirelyAfter(time: PosixTime): Boolean =
    self.from.boundType match
        case IntervalBoundType.Finite(fromTime) =>
            if self.from.isInclusive then time < fromTime
            else time <= fromTime
        case _ => false          // ← NegInf AND PosInf lower bounds → false
```

(v3 `TxInfo.validRange` is this v1 `Interval`: `v3/Contexts.scala:31-32` re-export,
`:881` field.) Corroborated twice inside the same pin:
`scalus-site/content/security/common-vulnerabilities.mdx:259-262` ("the interval
predicates `validRange.isEntirelyAfter(t)` and `isEntirelyBefore(t)` return
`false` on one [unbounded range]") and
`scalus-skills/skills/smart-contract-security-review/references/vulnerabilities.md:1011`
("closure-aware, fail closed on an infinite bound"). The `PosInf -> True` behavior
belongs to the **Plinth comparison helper** in a different repository
(`seungheonoh/plinth-plutarch-comparison/e21532661107/src-errormsg-categories/PL-USF-08-Certifying-PreludeGt/Plinth.hs:41-47`),
which faithfully mirrors Plutus's own interval semantics — but the source under
review compiles against Scalus, whose reimplementation fails closed. The pascard
surface also fails closed on non-finite lower bounds
(`src/backend/residual_sc_fragment.ml:4541-4544`), so **source and artifact agree
in every bound class** (closed `b>t`; open `b+1>t`; NegInf reject; PosInf reject)
and the divergence corner does not exist.

Exact corrections (no other change; policy body `:72-103` must not be touched):

1. `.pascard` header `:20-27` — replace the corner clause. Suggested replacement
   text for `:24-27` (keeping `:20-24`'s correct strict-reading grounding):
   "…the strict reading per the by-helper rule (PAS-16), grounded in the
   corpus-pinned Scalus source (scalus3/scalus/ea3f939bdc3b, v1 Contexts.scala
   :253-260: finite-closed `deadline < b`, finite-open `deadline <= b`, and
   `case _ => false` on non-finite bounds): the mapping agrees with the source in
   every bound class — the surface's validity view fails closed on infinite
   bounds exactly as Scalus does. (The corpus Plinth comparison helper's
   `PosInf -> True` arm is Plutus-interval semantics of that other library, not
   Scalus.)"
2. `LIMITATIONS.md` pascard `:86` — replace the corner bullet with the corrected
   statement (no divergence corner; both sides reject non-finite lower bounds;
   citations as above), and adjust `:89` if desired to note the net relation now
   carries no time-fence caveat at all.
3. `LIMITATIONS.md` pascard `:91` (lane uncertainties) — strike/correct "the
   scalus library source is not in the snapshot": it is present at
   `repositories/scalus3/scalus/ea3f939bdc3b` (this unit's adabasic section `:20`
   cites the same pin, including `v1 Contexts.scala:253-260`).
4. Version caveat to keep honest (N-5 below): the template pins scalus `0.18.2`
   (`vault/fullstack/build.sbt:6`) while the snapshot's library copy is commit
   `ea3f939bdc3b`; the correction rests on the campaign's definitional source of
   record (the corpus pin + its in-pin docs), the same grounding CU-022 and this
   unit's adabasic lane use. The corrected text should cite the pin, not "Scalus"
   at large.
5. After the header edit the artifact sha256 changes: re-run the mechanical gate
   (`_build/install/default/bin/pascard parse <artifact>` — expect exit 0,
   `parsed-clean`, unchanged diagnostic) and refresh VERIFICATION.md pascard +
   the coverage row hash via the controller.

Calibration: pilot-t17 F-1 fix option (b) ("keep the spelling and … correct the
comment's equivalence assertion") is the precedent — the spelling here is already
correct; only the record needs fixing. This is round 1 of at most 2.

## Non-blocking observations (no lane action required unless the controller directs)

- **O-1 (systematic → integration gate / style-guide level).** The unconditional
  net-relation wording "no source-accepted transaction is rejected" (header
  `:54-57`, LIMITATIONS `:89`) is true at the surface abstraction of the
  sanctioned `ValuePaidToAtLeast` form (PAS-12/FC05), but the backend's paid walk
  sums **DISTINCT** serialized outputs (dedup by `PEqualsData`,
  `src/backend/residual_sc_fragment.ml:4997-5001`) while the source's `foldLeft`
  sums **all** owner-credential outputs (`VaultValidator.scala:155-160`). A
  ledger-constructible corner (two byte-identical owner outputs, each < amount,
  summing ≥ amount) is source-accepted but artifact-rejected. This is a property
  of the sanctioned helper shared by every accepted user of it (FC05 itself,
  CU-005 Settle r1-ACCEPT, CU-041), not a CU-040 translation choice — recommend
  the controller reconcile it once (PAS-12 wording or a standard limitations
  clause) rather than per artifact. The bounded-window overflow behavior of the
  walk was not verified in this review.
- **O-2 (systematic, S-9-adjudicated).** Header lane token `w1-cc-0040-pascard`
  (`:69`) vs coverage.jsonl lane `w1-cu-040-pascard`. Identical cc-vs-cu mismatch
  as pilot S-9 (pilot-t17 REVIEW.md:424-428 — "keep it at the integration gate"),
  cohort-wide across W1 (CU-022/039/042 headers verified `w1-cc-NNNN-pascard`),
  and per this unit's karda LIMITATIONS the token follows the W1 ask text.
  Integration-gate item, not an artifact-level correction; PAS-21(2)'s
  unit-based convention and the ledger remain the reconciliation target.
- **O-3 (granularity, S-8-class).** Two dropped source legs are covered only by
  the universal dropped-legs clause (header `:30-33`), not individually named:
  Initiate's `newDatum.status.isPending` (`VaultValidator.scala:139`,
  MustBePending) and Cancel's `getVaultOutput` exactly-one + `requireSameOwner`
  (`:174-175` via `:197-216`). Both fall squarely inside the recorded categories
  ("no output scanning, no continuing-datum read"), so this is not a silent
  simplification; naming them in the revise pass would make the per-arm
  enumerations complete. Also noted: header `date: 2026-09-22` vs SOURCE.md /
  coverage `2026-09-23` (cohort-wide; authoring commit 6697c680e landed
  2026-09-23 13:03 +0900 — lane-run vs assembly day; controller may reconcile).
- **O-4 (resolved — recorded for the trail).** The status-as-Integer placeholder
  for a nested-Constr datum field is decode-sound on the sanctioned backend path:
  field decode is lazy and per-index (`with_datum_field` "deliberately knows only
  one field index", `residual_sc_fragment.ml:2270-2272`; `Datum_int → PUnIData`
  only for fields actually read, `:2469-2471`), and the record-level guard checks
  only the outer Constr tag/arity (`:2273`) — Constr 0 with 6 fields, matching the
  source datum. The unread status field is never decoded, so the convention
  preserves positions without decode risk. (Verified by source reading, not by
  compiling — builds are forbidden in this review.)

## What I did NOT check

- No `dune build`, no `make`, no compilation of the artifact to UPLC, no test
  suite runs (forbidden by the ask); the parse route (C3) is the only mechanical
  gate run, exactly as the ask names it. Backend semantics (C9/C10/C11/O-4) were
  established by reading `src/backend/residual_sc_fragment.ml` and
  `src/pascard/*`, not by execution.
- Scalus `0.18.2` (the template's actual dependency pin, `build.sbt:6`) is not in
  the snapshot; `isEntirelyAfter` was verified against the corpus-pinned library
  copy `ea3f939bdc3b` + its in-pin docs only (F-1 correction item 4 keeps this
  caveat visible).
- No corpus code was executed; the corpus was read only.
- The W1 work-order text for this lane is not in the repo (staging/ holds only
  rows-shards); the lane's claims about its ask ("no shell pinned", "lane token
  per ask") could not be read directly — audited via observable cohort
  consistency instead (C12/C13, O-2).
- LIMITATIONS sections for the other four languages of this unit were not audited
  (out of scope — this review is the pascard artifact); sibling W1-r1 review
  dossiers were deliberately not read (independence).
- The bounded paid-walk's over-window behavior (O-1 tail) and the exact UPLC text
  of any predicate were not derived.
- Rubric classes were scored for this artifact only; no cross-unit census was run.

## Verdict

**REVISE** (round 1 of ≤2). One blocking finding F-1 with exact documentation-only
corrections; the policy body is correct as written and must not change.
**a6_confirmed: true** — every locked-surface form used is authority-sanctioned
and the artifact parses clean at base (exit 0 reproduced and logged). On
re-review after F-1 is applied, nothing else observed in this session stands
between the artifact and ACCEPT (O-1…O-4 are controller/integration-level).
