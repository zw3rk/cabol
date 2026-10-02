# W7 round-2 FINAL senior review — CU-133-plutus-cardano-samples × pascard

- **Verdict: ACCEPT** (final at this round per L-5; two non-blocking record observations below,
  neither rising to a blocking class)
- **a6_confirmed: true** (every form authority-sanctioned; the parse gate exits 0 — parsed-clean —
  reproduced by me, so the failure-logging conjunct is vacuous)
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md);
  W7 review round 2 (campaign plan T-21/L-5), review dated 2026-09-30 as directed by the ask;
  mechanical checks executed in this session. Campaign base 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-133-plutus-cardano-samples/CU-133-plutus-cardano-samples.pascard`
  — sha256 `0baad1dd8bf144b23ba5c15b7e1929b433a882703332288caab935f71b6ca2c2` (verified by me,
  matches the ask; differs from r1's `1347fbd7…` because the r1 correction was applied — see below).
- Corpus source of record: `ernius/plutus-cardano-samples` @ `3b5476e45725578622889114e1b36d9a6cf56535`,
  `src/MathBounty.hs` — sha256 `b653bfd9f2cbc3f189321f9aff183c8c643292294e0e16bb2fc57ac0b9ff0f78`
  (verified by me, matches the ask; file read IN FULL, 205 lines).

## Rubric class scores

| Class | Score | Basis |
|---|---|---|
| 1 Fidelity (blocking) | PASS | below |
| 2 Surface legality (blocking) | PASS | below |
| 3 Idiomaticity (quality) | PASS (no findings) | below |
| 4 Honesty (blocking) | PASS (one non-blocking record observation, F-2) | below |
| 5 License/provenance (blocking) | PASS | below |
| 6 Parse evidence (blocking) | PASS (reproduced) | below |

## Round-1 corrections verification

R1 had exactly one finding (F-1, REVISE): VERIFICATION.md's pascard controller note claimed a
key-block move the artifact did not contain. R1 offered alternative corrections — (a) apply the
claimed edit (move the intact 12-key block to the top of the leading comment), preferred; or
(b) amend the note to withdraw the claim — "either one, no re-translation".

**F-1: applied-with-deviation — (a) applied exactly; (b) was ALSO applied earlier, leaving the
amended note stale.** Evidence, all executed this session:

- `git diff 0851e64b7 0a6db8879 -- <artifact>`: the ONLY change is the intact 12-key provenance
  block (identical keys, values, canonical order) moved from comment-end (old lines 34–45) to
  immediately after `(**` (now lines 2–13), blank line 14, prose 15–46, terminator `*)` at 47.
  No prose edit, no program-body change — comment-position only, exactly correction (a) as
  specified, matching the four siblings and CU-159.
- `git show 0851e64b7:<artifact> | shasum -a 256` → `1347fbd734cf70605a1798cdb6b5aea3bc1e3c1b6f7dcecec8cd4f8074b13e39`
  (= r1's recorded sha; working tree then = committed, per r1 and re-derivable from the diff);
  `git show b6e8eccaa:<artifact> | shasum -a 256` → same `1347fbd7…` (artifact unchanged through
  verdict integration).
- `git diff 0851e64b7 b6e8eccaa -- VERIFICATION.md`: the controller note was amended at b6e8eccaa
  (BEFORE the revise commit) to read "this artifact's A1 header passed the r1 gate AS AUTHORED —
  no key-block move was performed on this file (an earlier version of this note wrongly claimed
  one)". That was TRUE when written (artifact still `1347fbd7…`) and remains TRUE as scoped to the
  r1 gate; but the later revise commit 0a6db8879 then applied (a), so the note's unqualified
  reading ("no key-block move was performed on this file") no longer matches the file's history.
  VERIFICATION.md was not touched by 0a6db8879 (its git history shows only 0851e64b7 and
  b6e8eccaa); working tree == HEAD for both files (git diff HEAD empty).
- Deviation judgment: applying both alternatives of an "either one" correction is a process
  blemish, not dishonesty — every action is durably documented (r1 dossier, commit messages
  b6e8eccaa "verdicts integrated" and 0a6db8879 "revise r1 applied — 31/31 lanes, all
  corrections"), the bytes now match r1's PREFERRED end state, and the unit is internally
  consistent (all five artifacts keys-at-top: `unit-id:` at line 1 in `.cabol`/`.abas`/`.karda`/
  `.clog`, grep-verified). Recorded as non-blocking finding F-2 below; it does not trigger any
  rubric blocking class (not a fidelity claim, not a limitations entry, not verification data —
  the mechanically load-bearing VERIFICATION.md data is accurate and reproduced, class 6).

## Class 1 — Fidelity: PASS

- Source policy read IN FULL this session: the entire on-chain check is
  `validateSolution (MathBountyDatum y) x ctx = traceIfFalse "Wrong guess" $ x*x == y`
  (`MathBounty.hs:60-62`); datum `MathBountyDatum { mTarget :: Integer }` (`:49-52`, `mDeadline`
  commented at `:51`), redeemer a bare `Integer` (`:76`). The artifact header quotes this leg
  verbatim including the "Wrong guess" literal (artifact lines 21–24) and records it inexpressible
  with both causes, both verified independently by me:
  - no arithmetic operator on the surface — my own grep
    `grep -rn -E '(==|!=|<=|>=|<|>|\+|-|\*| div | mod )'` over all 12 FC pascard examples + the
    locked fixture returns exactly one policy-operator token: FC03:6
    `require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2;` (all other hits
    are comment text). Matches PAS-15(11) ("only comparison `>=` is evidenced").
  - no integer-equality/redeemer-integer predicate — my own `grep -rn 'Redeemer'` over both
    registers returns exactly three usages: `Context.Redeemer.Message("Hello, World!")` (FC02:5,
    full file read), `Context.Redeemer.Sha256(Datum.hashlock)` (FC06:18), and
    `case Context.Redeemer of` enum dispatch (FC05:15, FC06:16). No form names an integer
    redeemer. Matches PAS-13.
- Datum ABI preserved as the one-Integer-field record `type MathBountyDatum record target:
  Integer; end;` (artifact lines 52–54) — the exact FC01-claim record form (full file read:
  `type VestingDatum record beneficiary: PaymentKeyHash; deadline: Integer; end;`); `Integer` is
  an evidenced field type (PAS-04). `mTarget`→`target` rename disclosed (LIMITATIONS pascard
  "Datum field mTarget renamed target (de-Hungarianed lowercase per PAS-14)").
- Bare-Integer redeemer: no enum declared, no case written — correct under PAS-18 (no constructor
  order exists to preserve); FC02 (full read) is the payload-redeemer-without-enum precedent;
  LIMITATIONS records the fabricated-ABI rationale.
- Deadline leg dead in source — verified commented at `:51`, `:63-66`, `:105`, `:198`; not
  resurrected, no validity guard added (A2 no-strengthening). Note (informational, F-3): header
  and LIMITATIONS cite the trace site as ":197-198"; line 197 is `bTarget = 4`, the commented
  `bDeadline` is line 198 — the cited range contains the evidence at its second line; claim true,
  citation cosmetically loose, not material.
- No signer/value/output/mint constraint in the source (full read); none added.
- Off-chain exclusions accurate: bounty endpoint `:126-133`, solution endpoint `:151-172`
  (header's ":126-172" spans both), emulator trace `:188-204` with constants target 4 (`:197`),
  10_000_000 (`:199`), solution 2 (`:202`) — all verified against my full read.
- Purpose preserved: source comment `:56` "This method is the spending validator"; header
  `purpose: spending` + SOURCE.md cites `:56`.
- Net acceptance relation stated in both header ("strictly weaker — the artifact's acceptance set
  strictly contains the source-accepted set") and LIMITATIONS — the PAS-19 mandatory sentence.
- Posture (PAS-19: "review sets the posture" when the whole policy is inexpressible): rung (c)
  documented fail-open is correct. With no expressible leg, every evidenced fail-closed device
  would fabricate a non-source leg — a placeholder `SignedBy` invents a signer, a validity fence
  invents the deadline the source commented out, value/mint guards invent absent constraints
  (A2/A7). Verified same-reasoning precedents by direct read: CU-084 (pilot; body is
  `begin accept end.` under a fail-open disclosure), CU-081 (W7; header "strictly weaker …
  PAS-19"), CU-159 (W5; identical shell with policy-inert record and bare accept).
- No silent simplification found; the maximal expressible subset (datum ABI + spending shell) is
  translated.

## Class 2 — Surface legality: PASS

- Shell 2 of PAS-17 exactly: `program N;` / `params Context` / `purpose spending` / `type … record
  … end;` / `begin accept end.` (artifact lines 49–57). Pinned by style-guide PAS-17(2) with pilot
  DOs (CU-019/CU-029/CU-041/CU-112); CU-159 (W5) read directly and confirmed structurally
  identical through the same clause sequence (`program CardanoOpenOracleProtocol; / params
  Context / purpose spending / type FsDatum record … end; / begin / accept / end.`); FC04 (full
  read) evidences the params→purpose order; FC00 (full read) the bare `accept` body.
- Record form sanctioned by PAS-04 + FC01-claim (read directly). No `PosixTime`, no dossier-only
  forms, no `data variant`, no subranges, no Option, no era clause, no `uses`.
- Leading `(** … *)` header with all 12 plan §8-A1 keys present (PAS-02), now at the top of the
  comment — position is not mandated by PAS-02; keys-at-top matches CU-159 (read directly) and
  all four siblings (grep: `unit-id:` at line 1 in each). No foreign comment forms.
- No invented syntax, no cross-language leakage (no Aiken `expect`, no PlutusTx signatures, no
  COBOL divisions, no FC05-stage-0 free identifiers), no dossier §5–§13 forms.
- Phase 8 authority grepped for pascard rulings (lines 146–148, 186, 204–210, 302, 641–651,
  1210–1247): rulings concern the locked fixture boundary (`uses`/`plutus v3`/`as` casts), typed
  `PaymentKeyHash` constructors, subranges, one type section — none implicated by this artifact;
  nothing conflicting with the forms used.
- Route behavior is not the legality test; for the record the route-register shell parses
  (exit 0, class 6), consistent with the style guide's parse-gate note ("Route-register
  artifacts … are expected to parse").
- Subject selection: the pinned file contains exactly one validator; no in-file selection, so no
  PAS-20 disclosure duty arises. The repo-level multi-script split is recorded in the ledger
  (units.jsonl CU-133 notes: "multi-script; split at wave selection"); the header identifies
  subject and path precisely. Unit-level posture divergence (pascard/adabasic documented
  fail-open/fail-closed renderings vs karda/cardalog reject-all of the same inexpressible leg) is
  per the ask a controller reconciliation item, not a per-cell defect; each language's
  LIMITATIONS states its own net relation honestly (pascard: strictly weaker).
- W7 license-ruling disclosure judged per the ask: header records `license: Apache-2.0` verbatim;
  LIMITATIONS discloses the promotion caveat AND the exact corroboration limits, which I verified:
  `plutus-cardano-samples.cabal:8` reads `License: Apache-2.0` (read) while the snapshot root
  contains no LICENSE file (ls: app, bounty.sh, cabal.project, …, src, testnet — no LICENSE).
  Disclosure proper; the underlying license question was settled by the user (units.jsonl reason:
  "PROMOTED 2026-09-23: explicit user license decision").

## Class 3 — Idiomaticity: PASS, no findings

- Shell-2 choice disclosed with the alternative ("a reviewer could prefer CU-141's shell 1 …
  policy content identical"); CU-141 read directly and confirmed shell 1 (clauseless, purpose in
  header only) as described.
- Program name `PlutusCardanoSamplesMathBounty` disclosed as lane derivation ("PAS-14 unit slug +
  subject, CU-081 pattern"); CU-081 read directly — `program CardanoCtfBank;` is repo-family +
  subject naming, not bare slug PascalCase. Conformant.
- Inert (policy-unread) datum record follows the accepted CU-159 inert-datum precedent (same
  shape read directly).
- Keys-at-top header position now matches the CU-159 arrangement and all four siblings — the unit
  reads as one family (r1's preferred end state).
- No PAS-rule violations found to cite.

## Class 4 — Honesty: PASS (one non-blocking record observation, F-2; one informational, F-3)

Claims in SOURCE.md / LIMITATIONS.md (pascard section) tested this session, all accurate:

- Provenance fields all cross-check (class 5 below).
- License corroboration claim verified exactly (cabal:8 read; no LICENSE file at snapshot root).
- Shell-twin and precedent citations (CU-159 shell 2, CU-141 shell 1, CU-084/CU-081/CU-159
  fail-open, CU-081 name pattern) — each verified by direct read (above).
- Rule-id citations (PAS-13, PAS-14, PAS-15(10)/(11)/(14), PAS-18, PAS-19(c), PAS-21) — checked
  against `sections/pascard.md` (read in full this session); each says what the artifact/
  LIMITATIONS claims it says.
- Source line citations spot-checked against the full source read (class 1); the single
  cosmetic overhang is F-3.
- "Parse route not run by this lane … controller verifies" — consistent with the controller-owned
  re-gate recorded in VERIFICATION.md, which I reproduced (class 6).
- reviewer field `queued` + parenthetical prose is correct for an unaccepted artifact this round
  (ask: "reviewer field reads queued-plus-prose on unaccepted artifacts — that is correct for
  this round"; PAS-21(1): filled only by the controller after ACCEPT).

**F-2 (non-blocking, record hygiene):** VERIFICATION.md:23-25 now states "this artifact's A1
header passed the r1 gate AS AUTHORED — no key-block move was performed on this file (an earlier
version of this note wrongly claimed one)". True when written (b6e8eccaa; artifact sha then still
`1347fbd7…`, verified via `git show`) and true as scoped to the r1 gate, but stale as an
unqualified statement after 0a6db8879 applied r1's preferred correction (a) and moved the block
(read: a key-block move WAS performed on this file, by the revise commit, exactly as r1 directed).
Not fabricated data — the mechanically load-bearing VERIFICATION.md content (command, exit,
mechanical state, diagnostic) is genuine and reproduced — and not an overstated fidelity claim in
SOURCE.md/LIMITATIONS.md; no rubric blocking trigger applies (class 4 triggers: overstated
fidelity / missing limitations / fake verification data; class 6 triggers: missing data / unlogged
failures). Recorded here so the controller can align the note when recording the verdict
(A11/A12); it does not block acceptance and does not warrant a third edit round under L-5.

**F-3 (informational):** the ":197-198" citation for the commented trace deadline (header line 41;
LIMITATIONS pascard) — line 197 is `bTarget = 4`, the commented `bDeadline` is line 198. The
claim (deadline leg commented out in the source) is true and evidenced inside the cited range; no
action needed.

## Class 5 — License/provenance: PASS

Header carries all 12 plan §8-A1 fields with correct values, each independently verified:
unit-id CU-133-plutus-cardano-samples; corpus-row CC-0133; repo ernius/plutus-cardano-samples;
pin 3b5476e45725578622889114e1b36d9a6cf56535; path src/MathBounty.hs; source sha256
`b653bfd9…0f78` (my own shasum); license Apache-2.0 (matches units.jsonl row and cabal:8);
purpose spending; base-commit `2c2700dcc4…c36f` (matches the ask and every companion); date
2026-09-30; lane `w7-cu-0133-pascard` (unit-based per PAS-21(2), matching the W7 convention seen
in CU-081's `w7-cu-0081-pascard`, read directly); reviewer queued-plus-prose (correct for an
unaccepted artifact this round, per the ask and PAS-21(1)). SOURCE.md carries the same
provenance block with the purpose-preservation justification (source `:56`). units.jsonl row
(read) agrees on every field and records the W7 user-ruling promotion and the multi-script wave
split.

## Class 6 — Parse evidence: PASS (reproduced)

Command run from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-133-plutus-cardano-samples/CU-133-plutus-cardano-samples.pascard
```

Output: `name: PlutusCardanoSamplesMathBounty` / `params: [Context]` / `body: [accept]`,
**exit 0** — first diagnostic line `name: PlutusCardanoSamplesMathBounty`, mechanical state
parsed-clean, exactly matching VERIFICATION.md:18-21. The recorded state was taken at the r1
gate against the pre-revision bytes; the revision was comment-position only and I re-ran the
gate on the CURRENT bytes, so no staleness. No parse failure occurred, so the A6
failure-logging conjunct is vacuous; a6_confirmed is true on the sanction conjunct (every form
verified against the locked fixture + FC00–FC07 + PAS-17 shell pinning).

## Checks run (this session)

1. `shasum -a 256` on artifact (`0baad1dd…`, matches ask) and corpus source (`b653bfd9…`,
   matches ask).
2. Full read of `src/MathBounty.hs` (205 lines).
3. Parse gate command above on the current bytes — exit 0, diagnostics recorded.
4. Full read of style guide `sections/pascard.md` (PAS-01..PAS-21).
5. Direct full reads: locked fixture `family_vesting_claim.pascard`; FC00, FC01-claim, FC02,
   FC04, FC07; CU-084 (body), CU-081 (header+body), CU-141 (header region), CU-159 (header +
   program section).
6. `grep -rn 'Redeemer'` across both registers (three usages, none integer-bearing);
   `grep -rn -E '(==|!=|<=|>=|<|>|\+|-|\*| div | mod )'` across both registers (only FC03:6
   `>=` in policy code; remainder comment text).
7. Git, read-only: `git log --oneline --all` for artifact (0851e64b7, 0a6db8879) and
   VERIFICATION.md (0851e64b7, b6e8eccaa); `git show 0851e64b7:<artifact> | shasum` and
   `git show b6e8eccaa:<artifact> | shasum` (both `1347fbd7…`); `git diff 0851e64b7 0a6db8879 --
   <artifact>` (comment-position-only key-block move); `git diff 0851e64b7 b6e8eccaa --
   VERIFICATION.md` (note amendment); `git diff HEAD` on both (clean).
8. units.jsonl CU-133 row read (provenance, W7 promotion reason, multi-script split note);
   `plutus-cardano-samples.cabal:8` license field read; snapshot root ls (no LICENSE file).
9. Sibling key-block position grep (`.cabol`/`.abas`/`.karda`/`.clog` — `unit-id:` at line 1 in
   each).
10. Phase 8 authority grep for pascard rulings (no conflicts with the forms used).

## What I did NOT check

- Did not run `dune build` or `make` (forbidden by the ask); the `pascard` binary pre-existed and
  ran — no stale-executable finding arose.
- Did not execute any corpus code (read-only law).
- Did not review the policy content of the four sibling-language artifacts (out of scope for this
  cell; their key-block positions were read only to verify the revision's unit consistency).
- Did not audit upstream licensing beyond the pinned snapshot (cabal field + root listing); per
  the ask the license question was settled by the user and only the disclosure is judged.
- Did not read the Phase 8 authority end-to-end; grepped it for pascard-relevant rulings only
  (this cell cites no Phase 8 line numbers).
- Did not request or reconstruct the translator self-report (bias control, plan §9); SOURCE.md
  and LIMITATIONS.md claims were audited against reality only.
- Did not touch any campaign ledger, the artifact, or any file outside this dossier.

## Verdict restated

**ACCEPT** — the r1 correction was applied (preferred option (a), exactly, comment-position
only), the revision introduced no new artifact defect, and the artifact scores clean in all six
rubric classes with fresh eyes: fidelity (single inexpressible leg honestly recorded, datum ABI
preserved, purpose preserved, no strengthening), surface legality (PAS-17 shell 2, all forms
sanctioned, no leakage), idiomaticity (no findings), honesty (all testable claims verified),
license/provenance (12/12 header fields verified), parse evidence (reproduced exit 0,
parsed-clean). The two recorded observations (F-2 stale VERIFICATION.md note wording after the
double application of an "either-one" correction; F-3 cosmetic citation overhang) are non-blocking
and noted for the controller's verdict-recording pass. a6_confirmed: true. Final at this round
per L-5.
