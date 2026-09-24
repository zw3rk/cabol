# VERDICT: ACCEPT — CU-204-vesting × pascard (W1 RE-REVIEW round 2, FINAL; T-21/L-5)

**a6_confirmed: true.** Every locked-surface form the artifact uses is
authority-sanctioned (§3), and the mechanical gate exits 0 (`parsed-clean`,
first diagnostic line `name: Vesting`) — reproduced byte-identically this
session (§6). There is no parse failure to log; the A6 "reproduced and logged
failure" leg is vacuously satisfied. The controller records this artifact as
**accepted** (parse clean; no accepted-pending-route qualification).

**ACCEPT:** both round-1 blocking corrections (w1-r1 dossier §6 F-1/F-2) are
applied exactly, the corrections' new factual claims are independently
re-verified TRUE against the pinned repo (§2), both round-1 advisories (A-1/
A-2) are applied, every round-1 ground rule is honored (policy code block
byte-identical, `lane:`/`date:` tokens untouched, parse gate re-recorded), and
all six rubric classes pass on the corrected record. No class-4 honesty
trigger fires.

---

## 1. Reviewer identity, bias control, and dossier provenance

- Reviewer: model **GLM-5.3-Flash** (Z.AI individual coding plan, the session
  model), **fresh context**, W1 RE-REVIEW round 2 (FINAL revise round, plan
  T-21/L-5); campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`.
  Interim reviewer per the user's 2026-09-23 directive while the qwen3.8-max
  quota is exhausted (resets 2026-10-04). Ask-stated mandate date pin
  2026-09-22; this review executed 2026-09-24. The round-1 review of this
  artifact was qwen3.8-max (recorded in `review-log.jsonl` and the w1-r1
  dossier — the two identities are never conflated here).
- **Dossier provenance note (disclosed for the controller):** this directory
  already contained a REVIEW.md + SHA256SUMS written ~01:14–01:15 (before my
  `mkdir -p`), a complete round-2 dossier naming **qwen3.8-max, date
  2026-09-22** as reviewer — a product of the interrupted round-2 run, not of
  this session. I read it in full after my own verification was complete. It
  is **replaced** by this dossier: this window's reviews must name
  GLM-5.3-Flash (never misstate reviewer provenance). My verdict happens to
  agree with the replaced file's on every material point, but nothing herein
  is credited from it; every claim below rests on a check I ran myself this
  session.
- I am not the author lane (header `.pascard:65` `lane: w1-cc-0204-pascard`)
  nor the revise lane; reviewer never the author (plan I-6, L-5).
- The translator's self-report is not in the repo; not requested, not
  reconstructed. SOURCE.md / LIMITATIONS.md / VERIFICATION.md treated as
  controller-assembled claims under audit — every testable one was tested this
  session; none credited as proof. This includes LIMITATIONS:63's
  "Revise round 1 … prose-only; the policy code block is byte-identical
  (diff-verified)" — verified by my own diff, not credited.
- The round-1 dossier (`reviews/w1-r1/CU-204-vesting-pascard/`) is the
  correction mandate for this round; its factual assertions were re-verified
  from the primary files, not inherited (§2).

## 2. Round-1 corrections audit (round-2 primary duty) — ALL APPLIED EXACTLY

Round-1 pinned bytes: the four unit files at W1 authoring commit `6697c680e`
hash exactly to the w1-r1 dossier's SHA256SUMS pins (my `git show
6697c680e:<file> | shasum -a 256` → `718cba…` / `519eeb…` / `00258a…` /
`48bdf0…`). The revise landed in `fccd5ef18`; the worktree for this unit is
clean against it (`git status --porcelain` + `git diff HEAD` on the unit dir →
empty). Change scope (`git diff --stat 6697c680e HEAD -- <unit dir>`): exactly
three files — artifact, LIMITATIONS.md, VERIFICATION.md; SOURCE.md
byte-unchanged.

- **F-1 (blocking) — APPLIED (the w1-r1 §6 prescribed text, verbatim in
  substance).** Artifact header :21-27 now reads: "The repo's own tx builders
  set wall-clock validity windows unrelated to the datum deadline
  (pages/index.tsx:384-385 Claim / :471-472 Cancel: validFrom(now − 5 min),
  validTo(now + 2 h), written as closed-finite bounds by the vendored
  helios.js toValidTimeRangeData, :32715-32727); pages/api/vesting.ts only
  serves the source file and src/deploy-vesting.js only computes the validator
  hash. The deadline-boundary ground is therefore the on-chain comparisons
  alone." Every factual component re-verified this session against the pin:
  `grep -n` over `pages/index.tsx` → `ConstrData(1, [])` :367 (Claim) and
  `ConstrData(0, [])` :454 (Cancel) redeemers; `validFrom`/`validTo` at
  :384-385 (Claim) and :471-472 (Cancel); both windows computed from
  `new Date().getTime()` − 5 min / + 2 h (:380-382, :467-469) — wall-clock,
  datum-deadline-independent; `src/helios.js` `toValidTimeRangeData` at :32715
  writes each set bound finite (`ConstrData(1, [IntData(slotToTime(…))])`)
  with the closed flag hard-coded `new ConstrData(1, []), // true` (:32719
  lower, :32724 upper); `pages/api/vesting.ts` (15 lines, read IN FULL) only
  reads and serves `contracts/vesting.hl`; `src/deploy-vesting.js` (14 lines,
  read IN FULL) only compiles and writes hash/address/serialized files — no
  tx-building, no boundary semantics (see M-1, §7, on the "only computes the
  validator hash" shorthand). All TRUE.
- **F-2 (blocking) — APPLIED (the w1-r1 §6 prescribed text).** LIMITATIONS:63
  now reads: "…the internals ARE vendored in the pinned repo
  (`vesting/src/helios.js`) — `__helios__timerange__start` =
  field_0(field_0(field_0(self))) at :27327-27330, `__helios__common__field_0`
  = headList(fields) at :24717-24720 (fails on a NegInf lower bound, so the
  source rejects non-finite starts), and `toValidTimeRangeData` at
  :32715-32727 hard-codes the closed flag.…" Re-verified in the vendored file:
  `add(new RawFunc("__helios__timerange__start",` at :27326 with the triple
  `__helios__common__field_0` chain :27327-27330 (my sed read);
  `__helios__common__field_0` = `__core__headList(__helios__common__fields(self))`
  :24716-24720; a NegInf bound is fieldless (`ConstrData(0, [])` per
  :32717/:32722), so `headList` on empty fields fails — the recorded
  inference is sound. The round-1 internal contradiction is gone (the unit's
  cabol section, LIMITATIONS:27 item 4, now agrees with the pascard section).
- **A-1 (advisory) — APPLIED.** Header :38-41: "The Claim arm is exact on
  every ledger-reachable bound class (NegInf and closed-finite); the synthetic
  open-finite class diverges one tick weaker, as recorded by the sibling
  languages." Mirrored at LIMITATIONS:57. The sibling-recordings claim is
  TRUE: karda section :46 and cardalog section :34 both record the one-tick
  open-lower-bound class (my reads).
- **A-2 (advisory) — APPLIED.** LIMITATIONS:63 now reads "CU-039's CANCEL arm
  is a sibling W1 shape precedent; the accepted policy-less-arm precedent is
  the pilot's CU-005 `Withdraw` arm (PAS-18 DO)" — the w1-r1 §7 rewording.
- **Ground rules honored.** (a) Policy code block byte-identical: `diff` of
  round-1 `tail -n +63` vs current `tail -n +68` → empty (round-1 :63-84 ==
  current :68-89; the header grew exactly +5 lines, all inside the provenance
  comment; `git diff` shows no code hunk). (b) `lane: w1-cc-0204-pascard`
  (:65) and `date: 2026-09-22` (:64) untouched. (c) Parse gate re-run and
  re-recorded: VERIFICATION.md:3 "(regenerated after W1 revise round 1)";
  pascard block :37-42 records exit 0 / `parsed-clean` /
  `name: Vesting | params: [Context] | body: [case]` — matches my reproduction
  byte-for-byte (§6). Whether the revise lane literally re-executed the gate is
  not git-visible (identical output leaves no diff); the testable claim —
  recorded output = real output — holds.

## 3. Surface legality (blocking) — PASS

The policy block (:68-89) is byte-identical to the block round 1 sanctioned;
I re-anchored the sanctions myself:

| Form (current line) | Sanction (read this session) |
|---|---|
| `(** … *)` provenance banner (:1-66) | PAS-02; FC05 `vault.pascard:1-3` / FC06 `port.pascard:1-4` header form; campaign A1 fields in the same comment |
| `program Vesting;` / `params Context` / `purpose spending` / type decls / `begin…end.` (:68-77, :89) | PAS-17 **shell 2** exactly (params-before-purpose, no era clause) |
| `type VestingDatum record … end;` (:71-75), field types PaymentKeyHash/Integer only | PAS-04; FC01 `claim.pascard:3-6` (my read) |
| `type VestingAction = (Cancel, Claim);` (:76) | PAS-04; FC05 `vault.pascard:13`, FC06 `port.pascard:14` (my reads) |
| `case Context.Redeemer of`, bare labels, `begin…end` branches, punctuation `end;`/`end`/`end`/`end.` (:78-88) | PAS-06; pattern identical to FC05 `vault.pascard:15-26` (my read); exhaustive over both constructors, no default branch |
| `require …;` + final bare `accept` (:80-81, :84-86) | PAS-07; FC01 `claim.pascard:8-10` (my read) |
| `Context.Tx.SignedBy(Datum.x)` (:80, :85) | PAS-08 route register; FC01-claim:8, FC05:17/23, FC06:19/24 |
| `Context.Validity.StartsAfter(Datum.deadline)` (:84) | PAS-10 strict form; byte-identical to FC06 `port.pascard:23` (my read); PAS-16 by-helper rule |
| implicit single-datum `Datum.x` access | PAS-05 route register; FC01-claim:8 |

Register census (my greps over all `examples/family/contracts/*/pascard/` +
locked fixture): validity vocabulary only `StartsAtOrAfter` (5×) /
`StartsAfter` (1×); before-form grep (`StartsBefore|EndsBefore|EarlierThan|ValidBefore`)
→ 0 hits. No invented syntax; no cross-language leakage (Phase 8 authority,
my extraction: "No cross-language leakage. Shared semantics do not create
shared source syntax." — Helios/Pascal talk appears only as prose inside the
provenance comment); no `reject`, no `not`/`and`/`or`, no if/then, no
arithmetic, no `PosixTime`, no era clause, no `uses`, no free identifiers.
Route behavior is not the legality test; the clean parse is the expected
PAS-17 outcome for a route-register shell.

## 4. Fidelity (blocking) — PASS

Source of record read IN FULL this session (`cat`/Read, 35 lines) and
hash-verified: `vesting/contracts/vesting.hl` sha256 `035686d8…` = the
mandate's expected hash = header :60 = SOURCE.md:9. Element trace against the
byte-identical code block:

| Source element (vesting.hl) | Artifact | Verdict |
|---|---|---|
| `spending vesting` (:1) | `purpose spending` (:70) + header `purpose: spending` (:62) | ✓ never swapped (PAS-03) |
| Datum creator/beneficiary/deadline (:3-7), order | record fields in source order (:72-74) | ✓ |
| `PubKeyHash` → `PaymentKeyHash` (:4-5) | (:72-73); recorded header :50-51, LIMITATIONS:59 | ✓ sanctioned vocabulary (PAS-04) |
| `Time` (POSIX) → `Integer` (:6) | (:74); recorded :51-52 (PAS-15(10)), no unit conversion | ✓ |
| `enum Redeemer {Cancel, Claim}` (:9-12) | `(Cancel, Claim)` (:76), both kept in source order — wire 0/1 preserved (PAS-18); corroborated by the pin's own drivers: `ConstrData(1,[])`=:367 Claim, `ConstrData(0,[])`=:454 Cancel (my read) | ✓ |
| `now = tx.time_range.start` (:16) | validity lower-bound helpers; grounded in the vendored internals (LIMITATIONS:63, corrected) | ✓ |
| Cancel fence `now < deadline` (:21, strict) | DROPPED as recorded real gap (header :29-36; LIMITATIONS:56); census confirms no before-form, `not` barred (PAS-15(11)) | ✓ honestly recorded |
| Cancel signer `is_signed_by(creator)` (:24) | `require Context.Tx.SignedBy(Datum.creator);` (:80) | ✓ PAS-19 rung (a) |
| Claim fence `now > deadline` (:28, strict) | `require Context.Validity.StartsAfter(Datum.deadline);` (:84) | ✓ strict preserved (PAS-10/16) |
| Claim signer `is_signed_by(beneficiary)` (:31) | (:85) | ✓ |
| fence→signer source order (:28→:31) | Claim arm :84-85 | ✓ |
| `.trace("VS1: ".."VS4: ")` (:21,24,28,31) | dropped, recorded (header :46-47; LIMITATIONS:60) — non-policy debug wrappers | ✓ |
| no value/output/mint constraint in source | none added (header :53) | ✓ |

Boundary classes (grounded in my vendored-compiler reads): closed-finite lower
bound b (the class the pin's own builders emit via the hard-coded closed flag)
→ source ⇔ `b > deadline`, `StartsAfter` ⇔ `b > deadline` — exact, including
`b == deadline` where both reject; NegInf → both reject (`headList` fails);
synthetic open-finite → one-tick divergence, weaker direction only, now
recorded (A-1). Net relation "strictly weaker … nothing the source accepts is
rejected here" (header :38-44; LIMITATIONS:57) — accurate and properly
scoped. No silent simplification; purpose never swapped.

## 5. Idiomaticity (quality) — PASS; Honesty (blocking) — PASS

- **Idiomaticity:** reads exactly like the FC05/FC06 case-dispatch exemplars
  (all read in full this session): branches in declared enum order, one
  condition per `require` line, fence→signer order in Claim matching source
  trace order and FC06's Refund arm; PascalCase program `Vesting` from the
  unit slug (PAS-14; the route diagnostic `name: Vesting` confirms), PascalCase
  types (`VestingDatum`/`VestingAction` — the FC05 `RecoveryAction` house
  pattern), lowercase fields/keywords, two-space indent, no trailing
  semicolon on the final `accept`. No non-idiomatic-but-legal construct to
  cite; no rule-id findings.
- **Honesty:** every testable claim in the corrected records re-verified fresh
  this session and TRUE: both sha256 values; every header vesting.hl citation
  (:1, :3-7, :9-12, :16, :21, :24, :28, :31 — exact against my full read);
  header :16-20 driver citations verbatim at the cited lines (meshjs
  `vesting.ts:217` "…invalidBefore strictly after lockShortSlot", :219
  `lockShortSlot + 1`; pycardano `vesting.py:452` "Requires validity_start >
  lock_until slot and beneficiary's signature", :474 "validity_start must be
  strictly after lock_until_slot (valid_after check)") and correctly attributed
  to the corpus's cardano-foundation drivers, not the lley154 pin; the F-1
  window/closed-flag/"only" claims (§2); the F-2 vendored-internals claims
  (§2); the sibling one-tick recordings (karda :46 / cardalog :34); "at start
  == deadline neither arm accepts" (LIMITATIONS:63 — true: both source
  operators and `StartsAfter` are strict); the PAS rule references
  (PAS-15(4)/(10)/(11), PAS-16, PAS-17, PAS-18, PAS-19 — all exist in
  `sections/pascard.md`, read in full, and say what the records claim); the
  A1 field values (§8). Posture "strictly weaker" is conservative and
  accurate — no overstatement; no missing material limitation (Cancel fence,
  trace wrappers, type renames, Integer deadline, one-tick class, gate
  ownership all recorded); no fabricated verification data (parse diagnostic
  reproduced byte-identically). No class-4 trigger fires.

## 6. Parse evidence (blocking) — PASS (reproduced)

My reproduction, run from `/Users/angerman/Projects/zw3rk/cabol` this session:

```
$ _build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-204-vesting/CU-204-vesting.pascard
name: Vesting
params: [Context]
body: [case]
EXIT=0
```

Byte-identical to VERIFICATION.md:42's recorded diagnostic, exit 0,
`parsed-clean`; first diagnostic line `name: Vesting` as the mandate expects.
Baseline-pin fidelity: `git cat-file -t 2c2700dcc…` → commit; `git diff --stat
2c2700dcc…HEAD -- src/pascard` → empty (route identical at pin and HEAD);
`_build/default/src/pascard/pascard_main.exe` mtime Sep 14 08:44 postdates the
last `src/pascard` commit `2a52e488c` (2026-09-13 23:49) — binary not stale;
no build/dune/make run (mandate). Coverage row agrees (`parse_exit: 0`,
`parse_state: parsed-clean`, `gate_verdict: OK`, `diagnostic: "name: Vesting"`;
`artifact_sha256` already updated to this revised artifact's `975a862b…`;
`review: "REVISE (W1 round 1) — corrections applied; round-2 re-review
queued"`). "Parse gate not run by this lane" (LIMITATIONS:61) is consistent
with lane law; the controller's gate ran and I reproduced it. No unlogged
failure exists.

## 7. Non-blocking observations (controller-routed; no round consumed)

- **M-1 (observation, no action).** Header :25-26 "src/deploy-vesting.js only
  computes the validator hash" is a shorthand: the script also writes the
  serialized program and the hash/address files (my full read: three
  `writeTextFile` calls). The phrasing is the round-1 reviewer's own F-1
  prescribed text applied verbatim; the material claim — no tx-building or
  deadline-boundary semantics in either helper file — is true. No correction
  warranted in the final round for a prescribed-text shorthand whose substance
  is accurate.
- **O-1 (controller-owned, unchanged from round 1).** Lane token header :65
  `w1-cc-0204-pascard` (CC-row-based) vs coverage row `w1-cu-204-pascard` vs
  PAS-21(2)'s `wave-<unit-slug>-pascard`. The revise lane was barred from
  touching it; wave integration-gate reconciliation. Not an artifact defect.
- **O-2 (controller-owned, unchanged).** Date split: header :64 `2026-09-22`
  (wave-wide pin) vs SOURCE.md:12 / coverage `"date": "2026-09-23"`. Same
  integration-gate item.
- **O-3 (controller-owned, OUTSTANDING from round 1).** The false driver claim
  still stands in this unit LIMITATIONS.md's **adabasic** section (:13 "The
  pinned repo's off-chain tx builder sets no validity range"; :18 "no
  time/valid/range/slot/deadline matches in vesting/pages/api/vesting.ts or
  components") — contradicted by `pages/index.tsx:384-385,471-472` (my read).
  Round 1 routed the five-language unit sweep to the controller; the revise
  commit `fccd5ef18` touched only the pascard section of this file (my diff).
  It is a sibling language's record, not this artifact's — the pascard records
  are now accurate — but the controller should close the sweep before wave
  integration.
- **Reviewer field end-state.** Header :66 reads
  `reviewer: queued (a senior review is pending; you never self-accept)` —
  correct at this lifecycle point per PAS-21(1) (my read: the field "is
  written `queued` by lanes and filled ONLY by the controller … after ACCEPT …
  never self-fill"): round 1 issued REVISE, not ACCEPT, so no fill was due and
  the revise lane was right not to self-fill. My census: all 34 W1 pascard
  artifacts' `reviewer:` fields are bare `queued` variants, zero reviewer-ids
  (`grep -h 'reviewer:' … | sort | uniq -c` → 8× full-form, 23× `queued *)`,
  1× `queued`, 2× `queued *)`); independently, `git show fccd5ef18` matched 11
  revised pascard files with ZERO reviewer-field changes and
  `f7948f224` (verdict integration) touched only the ledgers (0 artifact
  files). The round-1 reviewer id is recorded where it belongs at this stage:
  `review-log.jsonl` CU-204 pascard row (REVISE, reviewer_model
  `qwen-alibaba-model-studio-intl/qwen3.8-max (xhigh, fresh context)` — my
  extraction). On ACCEPT integration the controller fills :66 per PAS-21(1)/
  A11-A12.

## 8. License/provenance (blocking) — PASS

Header A1 fields (:55-66), each verified this session: unit-id
`CU-204-vesting` ✓ (directory + ledgers); corpus-row `CC-0204` ✓; source-repo
`lley154/helios-examples` ✓; source-commit `186166e1a8df…` ✓ (pinned checkout
dir); source-path ✓ (file exists, read in full, hashed); source-sha256 ✓
(recomputed); license `MIT` ✓ (pin's own `LICENSE`, `head -3`: "MIT License /
Copyright (c) 2023 Context Solutions Inc."; permissive, no A8 concern);
purpose `spending` ✓ (vesting.hl:1); base-commit `2c2700dcc…` ✓
(`git cat-file -t` → commit; = coverage `baseline_pin`); `date: 2026-09-22` /
`lane: w1-cc-0204-pascard` — unchanged wave-pinned tokens (O-1/O-2);
`reviewer: queued …` — correct (§7). SOURCE.md byte-unchanged; its values
(row id, repo, pin, path, sha256, license, base commit, date, per-language
artifact paths, purpose) all verified against the corpus and ledgers;
"Provenance verified by lane: yes" credited with nothing. Class: pass.

## 9. Checks run (this session, in order)

1. `mkdir -p` dossier (found a stale pre-existing dossier from the interrupted
   run — see §1; read in full, then replaced).
2. `shasum -a 256` artifact → `975a862b…` = the mandate's pin; same on
   `vesting.hl` → `035686d8…` = expected.
3. Round-1 dossier REVIEW.md + SHA256SUMS read; all four round-1-pinned unit
   files re-hashed at `6697c680e` → byte-match the pins.
4. Diffs `6697c680e → worktree/HEAD`: artifact (two header hunks only),
   LIMITATIONS (pascard section), VERIFICATION (date line); SOURCE.md empty
   diff; `git status --porcelain` unit dir clean; code-block byte-identity
   diff (round1 :63-84 == current :68-89) → empty; `wc -l` 84 → 89 (+5 header
   lines).
5. **Parse gate reproduction** (command + output in §6) → exit 0, three
   diagnostic lines byte-identical to VERIFICATION.md:42.
6. Baseline pin: `git cat-file -t 2c2700dcc…` → commit; `git diff --stat
   2c2700dcc…HEAD -- src/pascard` → empty; exe mtime vs `2a52e488c` → not
   stale. No build run.
7. vesting.hl read IN FULL; locked fixture `family_vesting_claim.pascard`,
   FC01 claim, FC05 vault, FC06 port read in full; style guide
   `sections/pascard.md` read in full (PAS-01…PAS-21); REVIEW-RUBRIC.md read
   in full; Phase 8 authority pascard/locked sections extracted.
8. Pinned-repo reads (read-only): `pages/index.tsx` validity/redeemer grep -n
   (:243, :367, :380-385, :454, :467-472); `src/helios.js` :24715-24722 /
   :27325-27332 / :32713-32729; `pages/api/vesting.ts` FULL (15 lines);
   `src/deploy-vesting.js` FULL (14 lines); `LICENSE` head -3 (MIT).
9. Corpus cardano-foundation drivers: `meshjs/vesting.ts:214-221` and
   `pycardano/vesting.py:450-455,472-476` — cited passages verbatim-confirmed.
10. Sibling one-tick recordings: karda LIMITATIONS:46, cardalog :34 (present).
11. Ledgers (READ-ONLY): coverage.jsonl CU-204 pascard row (full JSON — new
    artifact hash, parsed-clean, round-2-queued note); review-log.jsonl CU-204
    rows ×5 (pascard round-1 = REVISE, qwen3.8-max — my python extraction).
12. Reviewer-field evidence: 34-header grep census (all bare `queued`
    variants); wave-wide commit-diff census on `fccd5ef18` (pathspec
    sanity-checked: 11 pascard files matched; 0 reviewer lines changed) and
    `f7948f224` (ledger-only, 0 artifact files).
13. Register censuses: validity-helper grep → only
    `StartsAtOrAfter`/`StartsAfter`; before-form grep → 0 hits.

## 10. Not checked / out of scope

- The other four CU-204 language artifacts (.abas/.cabol/.clog/.karda) —
  other mandates; consulted only where their LIMITATIONS sections bear on
  pascard claims (A-1 sibling recordings, O-3's outstanding adabasic
  sentence).
- The adabasic-dossier erratum itself (round-1 O-3's primary target) —
  controller-owned; I only noted the still-open unit-record sentence.
- Whether the revise lane literally re-executed the parse gate (identical
  output leaves no git trace); the recorded output's correctness was verified
  by my own reproduction instead.
- W1 authoring/revise work-order text: not committed in the repo; the
  wave-pinned `lane:`/`date:` inference rests on the sibling-census pattern
  (round-1 dossier + my own census), not the work order itself.
- Helios versions other than the pinned vendored `vesting/src/helios.js`;
  node-side ledger-context construction (the "ledger-reachable bound class"
  scoping rests on the vendored library's hard-coded closed flag and the
  drivers' closed-window emission; I did not trace node code).
- Full review-log.jsonl / units.jsonl / STATUS.md audits beyond the rows
  bearing on this unit.
- No build, no dune, no make; no corpus code executed; nothing written outside
  this dossier; all ledger access read-only; no branch switch, no commits;
  nothing under `examples/corpus-idiomatic/` modified — review only, no fixes.

## 11. Verdict

**ACCEPT** (W1 round 2, FINAL; revise-round law L-5 satisfied in one round).
**a6_confirmed: true.** All round-1 corrections applied exactly and verified
against reality; all six classes pass; zero findings in any class. The
controller records **accepted (parse clean)** and, on integration, fills the
header `reviewer:` field per PAS-21(1) and closes O-1/O-2/O-3 at the wave
integration gate.
