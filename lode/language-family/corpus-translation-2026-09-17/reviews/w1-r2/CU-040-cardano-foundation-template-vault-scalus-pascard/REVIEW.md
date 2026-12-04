# Senior review (W1 round 2, FINAL) — CU-040-cardano-foundation-template-vault-scalus × pascard

**VERDICT: ACCEPT** — **a6_confirmed: true**. All five round-1 F-1 corrections
are applied exactly as specified; the diff against the round-1 pinned bytes
touches nothing but the directed documentation (the policy body is
byte-identical to the artifact round 1 verified in detail, and re-verified
independently here). The six rubric classes pass on fresh evidence; no new
defect was introduced by the revise pass.

- reviewer: GLM-5.3-Flash (Z.AI individual coding plan, the session model),
  fresh context, interim review provider per the user's 2026-09-23 directive
  (qwen3.8-max quota exhausted until 2026-10-04; same review laws, reviewer
  identity recorded per dossier)
- date: 2026-09-24 (round-2 re-review session)
- campaign base commit (surface pin): 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f
- review round: W1 r2 (campaign plan T-21/L-5, FINAL revise round) after
  controller-applied r1 corrections; round-1 dossier:
  `reviews/w1-r1/CU-040-cardano-foundation-template-vault-scalus-pascard/REVIEW.md`
  (REVISE, one blocking finding F-1, four non-blocking observations)
- **Dossier provenance note (disclosure).** This dossier path already held a
  completed r2 `REVIEW.md` + `SHA256SUMS` (mtime 2026-09-24 00:10/00:11) whose
  header attributed itself to qwen3.8-max. The controller dispatched THIS
  review with the GLM-5.3-Flash identity for the same path; per the 2026-09-23
  directive, dossiers from this window name GLM-5.3-Flash, not Qwen. I read the
  first 60 lines of the prior file only to establish what it was before
  replacing it; its verdict line read ACCEPT / a6_confirmed true. **No content
  of the prior file is used as evidence below** — every check, hash, diff, and
  reading in this dossier was executed in this session (and the checks were
  complete before the prior file was opened). Sibling unit/language review
  dossiers were not read at all.
- bias control honored: the translator's self-report was not requested or
  reconstructed; SOURCE.md/LIMITATIONS.md/VERIFICATION.md were audited as
  controller-assembled claims and credited as proof of nothing.
- write-set law honored: this review wrote only `REVIEW.md` + `SHA256SUMS`
  inside `reviews/w1-r2/CU-040-cardano-foundation-template-vault-scalus-pascard/`
  (replacing the prior same-slot files, per the disclosure above). No ledger
  (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md), no src/, test/, Makefile, examples/,
  FAMILY-CONTRACT-COVERAGE.md, LANGUAGE-READINESS.md, and no
  locked-surface-migration file was touched; git read-only; no dune build /
  make; no corpus code executed; corpus read-only under
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29`.

## Artifact under review

- `examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.pascard`
- sha256 `6306b103ae0ad81a218e72d8cf9c31b52ba4efc8e40f6d920df2cad23dcfb1d0`
  — **verified this session** (`shasum -a 256`), matches the ask and the
  refreshed coverage row (`coverage.jsonl:105`).
- Round-1 pinned bytes: `350786aa9e2d3bdcfc90ad406c4473d119c6d7595be65391e022db9d3b756205`
  (r1 dossier SHA256SUMS row 1), recovered from git history at `9b33b9e12`.
- Corpus source of record:
  `/Users/angerman/Projects/zw3rk/cabol-sc-example-body/cardano-smart-contract-corpus-2026-08-29/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vault/fullstack/VaultValidator.scala`
  — sha256 `95e48a9f8c63f2e09538e59eee4bb6e1b7faf3464dd3f5fd0987fe13da7994bc`
  **verified this session**, matches ask/SOURCE.md. Read in full (257 lines).

## Round-1 correction verification (F-1, applied-exact check)

`git show 9b33b9e12:examples/…/CU-040-….pascard | shasum -a 256` →
`350786aa…` (exact match to the r1 pin). `diff -u` of those bytes against the
revised artifact — **one hunk, header comment only**:

```
@@ -22,10 +22,15 @@
     StartsAfter: the helper reads only the validity lower bound and
     demands it strictly past the threshold (corpus Plinth twin: closed t
     needs threshold < t, open t gives t + 1 ms), the strict reading per
-    the by-helper rule (PAS-16); one unreachable corner differs — Scalus
-    returns true for a PosInf lower bound where this surface's validity
-    view rejects infinite bounds. The owner payout maps the source sum
-    over outputs to the owner credential of lovelace >= datum.amount to
+    the by-helper rule (PAS-16), grounded in the corpus-pinned Scalus
+    source (scalus3/scalus/ea3f939bdc3b, v1 Contexts.scala :253-260:
+    finite-closed deadline < b, finite-open deadline <= b, and
+    case _ => false on non-finite bounds): the mapping agrees with the
+    source in every bound class — the surface's validity view fails
+    closed on infinite bounds exactly as Scalus does. (The corpus Plinth
+    comparison helper's PosInf -> True arm is Plutus-interval semantics
+    of that other library, not Scalus.) The owner payout maps the source
+    sum over outputs to the owner credential of lovelace >= datum.amount to
```

- **F-1 item 1** (header corner clause → suggested replacement): **applied
  verbatim** — character-for-character the text round 1 specified; the policy
  body is byte-identical. The retained `:20-24` strict-reading grounding is
  correct: re-verified against
  `<corpus>/repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src-errormsg-categories/PL-USF-08-Certifying-PreludeGt/Plinth.hs:41-47`
  (`inclusive then threshold < t … exclusive then threshold <= t`, i.e. an
  open bound admits `threshold + 1 ms`) and against the backend's
  effective-endpoint reading (`src/backend/residual_sc_fragment.ml:4530-4548`:
  "a strict (open) lower bound t means the interval starts at t+1, so the
  deadline comparison uses t+1").
- **F-1 item 2** (`LIMITATIONS.md` corner bullet → corrected statement; net
  relation adjusted): **applied** — old `:86` bullet replaced by current
  `LIMITATIONS.md:94` ("StartsAfter mapping (W1 r1 corrected — no divergence
  corner)…") citing the pin, the four bound classes, the Plinth misattribution
  origin, both in-pin corroborations, and the version caveat; `:97` (old
  `:89`) adds "the relation carries no time-fence caveat at all".
- **F-1 item 3** (strike/correct "the scalus library source is not in the
  snapshot"): **applied** at `LIMITATIONS.md:99` ("…the earlier claim that the
  scalus library source was not in the snapshot, which motivated the removed
  PosInf corner, was wrong and is corrected in W1 r1"). The library **is**
  present — this session I read files under
  `<corpus>/repositories/scalus3/scalus/ea3f939bdc3b/`.
- **F-1 item 4** (version caveat, cite the pin): **applied** — `:94` tail:
  "the template pins scalus 0.18.2 (vault/fullstack/build.sbt:6) while the
  snapshot library copy is ea3f939bdc3b — the mapping is grounded in the
  campaign's corpus pin". Verified: `build.sbt` contains
  `val scalusVersion = "0.18.2"`.
- **F-1 item 5** (re-run the gate, refresh VERIFICATION.md + coverage hash):
  **applied** — `VERIFICATION.md:3` reads "2026-09-23 (regenerated after W1
  revise round 1)"; the coverage row now carries `artifact_sha256: 6306b103…`,
  `revision: w1-r1-revise (2026-09-23)`, `review: REVISE (W1 round 1) —
  corrections applied; round-2 re-review queued`, exit 0 / parsed-clean.

SOURCE.md is byte-unchanged from round 1 (sha `03ff3ea9…` matches the r1
SHA256SUMS row) — correct: nothing in it was implicated by F-1.

## Checks run (this session, in order)

| # | Check | Command / evidence | Result |
|---|---|---|---|
| C1 | Artifact sha256 | `shasum -a 256 examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.pascard` | `6306b103ae0ad81a218e72d8cf9c31b52ba4efc8e40f6d920df2cad23dcfb1d0` — matches the ask ✓ |
| C2 | Source sha256 | `shasum -a 256 <corpus>/repositories/cardano-foundation/cardano-templates/cbc86fc5d5a2/vault/fullstack/VaultValidator.scala` | `95e48a9f8c63f2e09538e59eee4bb6e1b7faf3464dd3f5fd0987fe13da7994bc` — matches ask/SOURCE.md ✓ |
| C3 | Round-1 pinned bytes recovered + diffed | `git show 9b33b9e12:examples/…pascard` → sha256 `350786aa…` (= r1 SHA256SUMS); `diff -u` r1 vs revised | one hunk, header-only, F-1 item 1 verbatim; body byte-identical ✓ |
| C4 | **Parse gate (the ask's exact command)** | `_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-040-cardano-foundation-template-vault-scalus/CU-040-cardano-foundation-template-vault-scalus.pascard` from the repo root | **exit 0**; stdout `name: CardanoFoundationTemplateVaultScalus` / `params: [Context]` / `body: [case]` — byte-identical to VERIFICATION.md's pascard section; first diagnostic line matches the ask's expectation ✓ |
| C5 | Source read in full | `VaultValidator.scala:1-257` | four arms (`:81-103` deposit, `:105-144` initiate, `:146-161` finalize, `:163-184` cancel), helpers `:188-216`, error constants `:219-256` — all mapped (§ Class 1) |
| C6 | Round-1-blocking claims re-verified at the pin | sed of `<corpus>/repositories/scalus3/scalus/ea3f939bdc3b/scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/v1/Contexts.scala:253-260` | `isEntirelyAfter`: Finite inclusive → `time < fromTime`; Finite exclusive → `time <= fromTime`; `case _ => false` — exactly as the corrected header/LIMITATIONS state ✓ |
| C7 | v3→v1 interval re-export | v3 `Contexts.scala` head (`export … v1.Interval` …) + `validRange: Interval` field | the source's `tx.validRange.isEntirelyAfter` is the C6 helper ✓ |
| C8 | In-pin corroboration | `scalus-site/content/security/common-vulnerabilities.mdx` ("the interval predicates `validRange.isEntirelyAfter(t)` and `isEntirelyBefore(t)` return `false` on one [unbounded range]"); `scalus-skills/skills/smart-contract-security-review/references/vulnerabilities.md` ("closure-aware, fail closed on an infinite bound") | both present as cited ✓ |
| C9 | Plinth misattribution origin | `Plinth.hs:41-47` | `PosInf -> True` present — correctly attributed in the revised record as the other library's Plutus-interval helper ✓ |
| C10 | Surface validity/payout semantics | `src/backend/residual_sc_fragment.ml:4530-4548` (NegInf/PosInf both fail closed; open lower bound → t+1), `:4977-4984` (`validity_starts_after_bound` = strict `PLt` on the effective endpoint), `:4985-5012` (paid walk: DISTINCT serialized outputs, PubKey-credential match, malformed shapes fail closed) | surface agrees with Scalus in every bound class — "the mapping agrees with the source in every bound class" is TRUE ✓; payout AtLeast reading confirmed |
| C11 | Companion diffs vs r1 | `git show 9b33b9e12:…LIMITATIONS.md` / `…VERIFICATION.md` diffed against current | LIMITATIONS: exactly the three F-1 pascard-section corrections (cabol/cardalog sections also changed — sibling languages' revise lanes, out of scope); VERIFICATION: date line + cabol/cardalog diagnostics refreshed; pascard section unchanged except regeneration ✓ |
| C12 | Coverage row (read-only) | `grep -n "CU-040" corpus-idiomatic/cardano-2026-08-29/coverage.jsonl` (pascard row, line 105) | `6306b103…`, exit 0, parsed-clean, `revision: w1-r1-revise (2026-09-23)`, review `…round-2 re-review queued` ✓ |
| C13 | Style authorities | `sections/pascard.md` (PAS-01…PAS-21, read in full); `test/family/locked_fc01/family_vesting_claim.pascard` (read in full; sha `3a8ae2ce…` = r1 pin); FC05 `vault.pascard` (read; sha `3e1a3032…`); FC06 `port.pascard` (read; sha `81d00a66…`); Phase 8 HTML grep → `SignedBy`×2, `StartsAtOrAfter`×1 (`StartsAfter`/`ValuePaidToAtLeast` sanctioned via route register FC06:23/FC05:19 + PAS-10/PAS-12/PAS-16) | every artifact form sanctioned (§ Class 2) ✓ |
| C14 | License | `<corpus>/…/cbc86fc5d5a2/LICENSE` head | "MIT License / Copyright (c) 2025 Cardano Foundation" ✓ (A8 clean) |
| C15 | Review-log context (read-only) | `grep -c "CU-040" corpus-idiomatic/cardano-2026-08-29/review-log.jsonl` → `5` | round-1 verdicts recorded; artifact `reviewer: queued` remains the correct token per PAS-21(1) (the controller fills it only after ACCEPT, which has not yet occurred) ✓ |
| C16 | Error-string census | counted the `inline val` constants in `VaultValidator.scala:219-256` | 29 constants — header/LIMITATIONS say "30+", overcounting by one (observation O-3, trivial) |

## Class-by-class scoring

### 1. Fidelity (blocking) — PASS

Re-traced independently against the full source this session (source line →
artifact line or record):

- **Dispatch/ABI**: 4-way redeemer match (`:73-78`) → `case Context.Redeemer of`
  with all four labels in source constructor order (`.pascard:88,:90-107`;
  `type VaultAction = (Deposit, InitiateWithdrawal, FinalizeWithdrawal, Cancel);`
  = source `:25-29`; PAS-18 wire positions 0-3 preserved). Datum
  `State(owner, recoveryKey, status, amount, waitTime, finalizationDeadline)`
  (`:14-22`) → six-field `VaultDatum record` in the same order
  (`.pascard:80-87`); type mappings (ByteString→PaymentKeyHash per the only
  uses `:113`/`:168`; BigInt→Integer; PosixTime→Integer with no unit
  conversion; Status enum→Integer under declared Idle=0/Pending=1, never read)
  all recorded in header `:5-15` + LIMITATIONS `:92-93`.
- **Deposit** (`:81-103`; entire policy: own-input/exactly-one-output
  `:84`,`:197-202`; same-owner `:85`,`:209-216`; to-own-address `:86`;
  ADA-only `:89`; ADA strictly added `:91`; entire-vault-spent `:92`,`:188-192`;
  four new-datum equalities `:93-102`) → bare `accept` (`.pascard:91-93`),
  documented fail-open per PAS-19(c) with the net relation stated (header
  `:34-42`, LIMITATIONS `:81`). Posture per round-1 adjudication, unchanged:
  with zero expressible legs, fail-closed is not spellable (no reject
  statement, PAS-15(4)); documented fail-open + explicit strictly-weaker
  record is correct.
- **InitiateWithdrawal** (`:105-144`) → `require
  Context.Tx.SignedBy(Datum.owner);` (`.pascard:95`) = source `:112-115`
  exact. Dropped and recorded: status-is-Idle `:106-109`; output-structure and
  value legs `:117-130`; derived-deadline legs `:136-143` (LIMITATIONS
  `:82-85`).
- **FinalizeWithdrawal** (`:146-161`) →
  `require Context.Validity.StartsAfter(Datum.finalizationDeadline);`
  (`.pascard:99`) = source `:148` — **verified exact in every bound class this
  session** (C6×C10: finite-closed `b > t`; finite-open `b+1 > t`; NegInf and
  PosInf both reject on both sides);
  `require Context.Tx.ValuePaidToAtLeast(Datum.owner, Datum.amount);`
  (`.pascard:100`) = source `:154-160` (sum over owner-credential outputs ≥
  amount; AtLeast preserved, not tightened; PubKey-credential matching
  consistent on both sides, C10). Dropped and recorded: status-is-Pending
  `:147`; spend-entire-vault `:149-150`; no-return-to-vault `:152-153`;
  at-least-one-owner-output `:155-157` subsumed **except at amount = 0**,
  honestly named with its fail-open direction (LIMITATIONS `:86-89`).
- **Cancel** (`:163-184`) → `require Context.Tx.SignedBy(Datum.recoveryKey);`
  (`.pascard:104`) = source `:167-170` exact (recovery key, not owner — source
  rationale `:164-166` respected). Dropped and recorded: status-is-Pending
  `:172`; the four continuing-output equalities `:177-183` (LIMITATIONS
  `:90-91`).
- **Cross-cutting**: 29 inline error constants (`:219-256`) have no channel —
  recorded (header `:56-57`, LIMITATIONS `:95`; count nuance → O-3); no mint
  constraint in source, none added (header `:58`); purpose never swapped
  (spending throughout; SOURCE.md/coverage agree); net acceptance relation
  stated and direction-correct — strictly weaker, every arm a superset of its
  source arm, no source-accepted tx rejected (header `:59-62`, LIMITATIONS
  `:97`; the systematic `ValuePaidToAtLeast` output-dedup corner remains
  round-1 O-1, an integration-gate property of the sanctioned helper, not a
  translation choice).

Every policy-bearing literal, branch, operator, and state transition of the
source is either present in the artifact or recorded in header/LIMITATIONS. No
silent simplification.

### 2. Surface legality (blocking) — PASS (A3 by sanction; A6 confirmed)

Re-judged form-by-form against the three authorities this session:

| Form (artifact line) | Sanction |
|---|---|
| `(** … *)` provenance header, all 12 A1 tokens (`:1-75`) | PAS-02 (FC06:1-4 form; campaign A1 fields) |
| Shell 2: `program N;` / `params Context` / `purpose spending` / type decls / `begin … end.` (`:77-108`) | PAS-17(2) exact — no era clause, no hybrid; DO precedents CU-019/CU-029/CU-041/CU-112 cited in the rule |
| `type VaultDatum record … end;` (`:80-87`) | PAS-04 (FC05:7-12, read this session); field types `PaymentKeyHash`/`Integer` only (PAS-15(10) honored — no `PosixTime`) |
| `type VaultAction = (…);` (`:88`) | PAS-04 (FC05:13, FC06:14); PAS-18 order/complete |
| `case Context.Redeemer of` bare labels, `begin…end` arms, `end;`/`end`/`end`/`end.` punctuation (`:90-107`) | PAS-06 (FC05:15-26) |
| `require Context.Tx.SignedBy(Datum.owner/.recoveryKey);` (`:95,:104`) | PAS-08; Phase 8 HTML `SignedBy`×2 |
| `require Context.Validity.StartsAfter(…);` (`:99`) | PAS-10 strict form (FC06:23, read this session); PAS-16 by-helper grounding with pin citation |
| `require Context.Tx.ValuePaidToAtLeast(…);` (`:100`) | PAS-12 (FC05:19, read this session); AtLeast not tightened |
| bare `accept` Deposit arm (`:92`) | PAS-19(c); PAS-07 guard-then-accept shape |
| camelCase fields, PascalCase program/type names | PAS-14 (matches the source identifiers) |

No invented syntax, no `reject`, no `if/then/else`, no loops, no compound
conditions, no arithmetic, no cross-language leakage, no PAS-15 dossier-only
form. The artifact parses clean at base (C4) — the expected state for a
route-register artifact (pascard.md parse-gate note); judged by sanction, not
by route acceptance.

### 3. Idiomaticity (quality) — PASS, zero findings

Reads like the FC05/FC06 canon read this session: identical clause order, one
guard per line, guards-then-bare-`accept` arm shape; the Finalize arm's
time-fence→payment order mirrors FC05 Claim (`FC05:18-19`) and the source's
own check order; enum/record declarations mirror FC05:7-13 exactly. Header
prose follows the campaign's deep-banner convention. No rewrite suggestions.

### 4. Honesty (blocking) — PASS

- **The round-1 false claims are gone and the replacements are true** — every
  claim in the revised corner-clause tested first-hand: Scalus pin semantics
  (C6), v3 re-export (C7), both in-pin corroborations (C8), Plinth attribution
  (C9), surface agreement in every bound class (C10), version caveat `0.18.2`
  (`build.sbt`). The record now asserts *agreement* (full fence fidelity) — an
  easy claim to get wrong, and it is right.
- No overstated fidelity found: the net-relation sentence ("strictly weaker…
  no source-accepted transaction is rejected", header `:59-62`) is
  direction-correct, with the known systematic helper-dedup caveat carried at
  the integration gate (round-1 O-1).
- No missing limitations: every dropped leg is individually recorded
  (LIMITATIONS `:81-91`); nothing dropped silently.
- No fake verification data: VERIFICATION.md pascard gate reproduced
  byte-identically (C4); the file is honestly marked "regenerated after W1
  revise round 1"; the coverage row matches observed reality.
- Trivial imprecision (non-blocking, O-3): "30+ inline error strings" (header
  `:56-57`, LIMITATIONS `:95`) — the source declares 29 (`:219-256`). The
  claim's substance — no message channel exists (PAS-15(4)) — is exactly true
  either way.

### 5. License / provenance (blocking) — PASS

All A1 tokens present in the header and verified against primary evidence:
unit-id ✓; corpus-row CC-0040 ✓; source-repo/commit/path ✓ (corpus directory
pin `cbc86fc5d5a2`); source-sha256 ✓ (recomputed, C2); license MIT ✓ (LICENSE
read, C14); purpose spending ✓ (SOURCE.md; A9 preserved); base-commit
`2c2700dcc…` ✓ (campaign pin); date 2026-09-22 (lane-run day vs SOURCE.md
assembly day 2026-09-23 — round-1 O-3, cohort-wide, controller-level); lane
`w1-cc-0040-pascard` vs coverage `w1-cu-040-pascard` (round-1 O-2,
S-9-adjudicated to the integration gate; not an artifact-level correction;
adjudication unchanged); `reviewer: queued` ✓ correct per PAS-21(1) — the
controller fills it only after ACCEPT, which has not yet occurred (C15).

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md pascard section (`:37-42`) records the command
`dune exec pascard -- parse <artifact>` (via `_build/install/default/bin/pascard`),
exit 0, state parsed-clean, diagnostic `name: CardanoFoundationTemplateVaultScalus
| params: [Context] | body: [case]`, under the header "regenerated after W1
revise round 1". Reproduced this session with the ask's exact command (C4):
exit 0, identical three-line output, first diagnostic line
`name: CardanoFoundationTemplateVaultScalus` as the ask requires. No unlogged
failure. **A6 determination: a6_confirmed = true** — every locked-surface form
the artifact uses is authority-sanctioned (Class 2 table) and no parse failure
exists to reproduce (the artifact parses at base, so on ACCEPT the controller
records plain accepted/parse clean, not accepted-pending-route).

## Non-blocking observations (carried / new; no lane action required)

- **O-1 (carried from r1; systematic → integration gate).** `ValuePaidToAtLeast`
  sums DISTINCT serialized outputs (backend dedup by `PEqualsData`,
  `src/backend/residual_sc_fragment.ml:4985-5012` S1 comment) while the source
  `foldLeft` sums all owner outputs (`VaultValidator.scala:158-160`). Property
  of the sanctioned helper shared by FC05 and every accepted user of it; the
  controller reconciles at PAS-12/style-guide level once.
- **O-2 (carried from r1; S-9-adjudicated).** Header lane token
  `w1-cc-0040-pascard` (`.pascard:74`) vs coverage `w1-cu-040-pascard`;
  PAS-21(2)'s unit-based convention remains the reconciliation target at the
  integration gate.
- **O-3 (new, trivial).** "30+ inline error strings" (header `:56-57`,
  LIMITATIONS `:95`): the source declares 29 error constants
  (`VaultValidator.scala:219-256`, counted this session). Substance
  unaffected; fix opportunistically if the controller touches the record
  anyway.
- **O-4 (carried from r1).** Header `date: 2026-09-22` vs SOURCE.md/coverage
  `2026-09-23` (lane-run vs assembly day; cohort-wide; controller may
  reconcile).

## What I did NOT check

- No `dune build`, no `make`, no compilation to UPLC, no test suites (forbidden
  by the ask); the parse route (C4) is the only mechanical gate run, exactly as
  the ask names it. Backend semantics were established by reading
  `src/backend/residual_sc_fragment.ml`, not by execution.
- Scalus `0.18.2` (the template's actual dependency) is not in the snapshot;
  `isEntirelyAfter` was verified against the corpus-pinned library copy
  `ea3f939bdc3b` + its in-pin docs only — the same grounding the corrected
  record states (its version caveat is honest).
- The cabol/cardalog/karda/adabasic sections of the unit's shared
  LIMITATIONS.md/VERIFICATION.md changed in the revise pass; those belong to
  the sibling-language artifacts and their own round-2 reviews — out of scope
  here (I verified only that the pascard-section changes are exactly F-1
  items 2-4 and that SOURCE.md is byte-unchanged).
- Sibling review dossiers (w1-r1 and w1-r2, other units/languages) were not
  read (independence). The prior same-slot r2 file disclosed above was read
  only to establish what it was before replacement; none of its content is
  cited here.
- The W1 work-order text for this lane is not in the repo; the lane-uncertainty
  claim "the ask pinned no shell" could not be checked against the ask itself —
  immaterial: PAS-17(2) is sanctioned on its own terms and round 1 accepted
  the same shell.
- The bounded paid-walk's over-window behavior and the exact UPLC text of any
  predicate were not derived.
- No corpus code executed; corpus read-only.

## Verdict

**ACCEPT** (round 2 of ≤2, FINAL). All round-1 corrections applied exactly;
the six classes pass on fresh evidence; a6_confirmed = true (artifact parses
clean at base — controller records accepted/parse clean, no pending-route
needed). Remaining observations O-1…O-4 are controller/integration-level and
block nothing.
