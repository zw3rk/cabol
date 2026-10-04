# W7 round-1 senior review — CU-133-plutus-cardano-samples × pascard

- **Verdict: REVISE** (one exact correction, record accuracy; artifact policy content clean)
- **a6_confirmed: true** (every form authority-sanctioned; parse gate exit 0, no failure to log)
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md);
  W7 review round 1 (campaign plan T-21), review dated 2026-09-30 as directed by the ask;
  mechanical checks executed in this session. Campaign base 2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f.
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-133-plutus-cardano-samples/CU-133-plutus-cardano-samples.pascard`
  — sha256 `1347fbd734cf70605a1798cdb6b5aea3bc1e3c1b6f7dcecec8cd4f8074b13e39` (verified by me, matches the ask).
- Corpus source of record: `ernius/plutus-cardano-samples` @ `3b5476e45725578622889114e1b36d9a6cf56535`,
  `src/MathBounty.hs` — sha256 `b653bfd9f2cbc3f189321f9aff183c8c643292294e0e16bb2fc57ac0b9ff0f78`
  (verified by me, matches the ask; file read IN FULL).

## Rubric class scores

| Class | Score | Basis |
|---|---|---|
| 1 Fidelity (blocking) | PASS | below |
| 2 Surface legality (blocking) | PASS | below |
| 3 Idiomaticity (quality) | PASS (no findings) | below |
| 4 Honesty (blocking) | **ONE FINDING → REVISE** | F-1 below |
| 5 License/provenance (blocking) | PASS | below |
| 6 Parse evidence (blocking) | PASS (reproduced) | below |

## F-1 (REVISE) — VERIFICATION.md pascard controller note describes an edit absent from the artifact

`VERIFICATION.md:23-26` (pascard section, "controller r1 gate note") states the lane's provenance
key block "sat after the prose banner inside the leading (** … *) comment (PAS-02 leading-block
law); the 12-key block was moved to the file top in canonical order and the comment terminator
relocated to the prose end — comment-position edit only".

The reviewed artifact does not carry that state: prose occupies lines 1–32, the 12-key block sits
AFTER the prose at lines 34–45 (`unit-id:` at line 34), and the terminator `*)` is at line 46,
after the keys — i.e. exactly the arrangement the note attributes to the lane's pre-fix
submission. Verified committed == working tree: `git show 0851e64b7:<artifact> | shasum -a 256`
→ `1347fbd734cf70605a1798cdb6b5aea3bc1e3c1b6f7dcecec8cd4f8074b13e39` (identical), and 0851e64b7
("r1 gate clean") is the only commit touching the file.

All four sibling artifacts in the unit DID receive the described fix — `unit-id:` at line 1 in
`.cabol`/`.abas`/`.karda`/`.clog` (grep), with the full 12-key block at `.cabol:1-12` verified by
read — so the fix was applied to four of the five languages and the pascard was missed while the
note was written as if applied. PAS-02 itself does not mandate key position inside the leading
comment and the accepted precedent is mixed (keys-at-end: CU-084, CU-112, CU-141, CU-081;
keys-at-top: CU-159), so the artifact is not thereby illegal — but a verification record that
asserts a specific mechanical edit the reviewed file does not contain is a record-accuracy defect
in the honesty class. This is not fabricated parse data (the parse data is genuine and reproduced,
see class 6), so it is REVISE, not REJECT.

**Exact correction (either one, no re-translation):** (a) apply the claimed edit — move the intact
12-key block (lines 34–45, already in canonical order) to the top of the leading `(** … *)`
comment immediately after `(**`, keep the prose after it, terminator after the prose — matching
the four siblings and CU-159; or (b) amend the VERIFICATION.md pascard note to state that no
comment-position edit was applied to the pascard. Option (a) is preferred: it makes the unit
internally consistent and the note true as written.

## Class 1 — Fidelity: PASS

- Source policy read in full: the entire on-chain check is
  `validateSolution (MathBountyDatum y) x ctx = traceIfFalse "Wrong guess" $ x*x == y`
  (`MathBounty.hs:60-62`); datum `MathBountyDatum { mTarget :: Integer }` (`:49-52`), redeemer a
  bare `Integer` (`:76`). The artifact header quotes this leg verbatim (artifact lines 7–10),
  including the "Wrong guess" literal, and records it inexpressible with both causes, which I
  verified independently:
  - no arithmetic operator on the surface — style guide `sections/pascard.md` PAS-15(11) ("only
    comparison `>=` is evidenced (FC03:6)"; FC03 line 6 read directly:
    `require CountUnique(Context.Tx.Signatories bounded 8 in Authorizers) >= 2;`);
  - no integer-equality/redeemer-integer read — grep of both registers
    (`examples/family/contracts/*/pascard/*.pascard`, locked fixture) returns exactly three
    redeemer usages: `Context.Redeemer.Message("Hello, World!")` (FC02:5),
    `Context.Redeemer.Sha256(Datum.hashlock)` (FC06:18), and `case Context.Redeemer of` enum
    dispatch (FC05:15, FC06:16). No form names an integer redeemer.
- Datum ABI preserved as the one-Integer-field record `MathBountyDatum record target: Integer`
  (artifact lines 51–53); `mTarget`→`target` de-Hungarian per PAS-14, disclosed (LIMITATIONS
  pascard, "Datum field mTarget renamed target").
- Bare-Integer redeemer: no enum declared, no case written — correct under PAS-18 (no constructor
  order exists to preserve; FC02/CU-141 precedent, CU-141 header verified: "no case dispatch is
  written because the source redeemer is a single payload, not an enum").
- Deadline leg dead in source — verified commented out at `:51`, `:63-66`, `:105`, `:197-198`;
  not resurrected, no validity guard added (A2 no-strengthening).
- No signer/value/output/mint constraint in the source; none added — verified against the full
  source read.
- Off-chain exclusions accurately cited: endpoints `:126-172` (bounty `:126-133`, solution
  `:151-172`), emulator trace `:188-204` with constants target 4 (`:197`), 10_000_000 (`:199`),
  solution 2 (`:202`) — all line references check out against my full read.
- Purpose preserved: source comment `:56` "This method is the spending validator"; header
  `purpose: spending` + PAS-03/A9 prose statement.
- Net acceptance relation stated in both header ("strictly weaker — the artifact's acceptance set
  strictly contains the source-accepted set") and LIMITATIONS — the PAS-19 mandatory sentence.
- Posture ruling (PAS-19: "review sets the posture" when the whole policy is inexpressible): I
  confirm rung (c) documented fail-open is the correct rung here. Every evidenced fail-closed
  device would fabricate a non-source leg — a placeholder `SignedBy` invents a signer the source
  never has, a validity fence invents the deadline the source itself commented out, and
  value/mint guards invent constraints absent from the source. Accepted precedents with identical
  reasoning verified by direct read: CU-084 (pilot, r1 ACCEPT per PAS-17 DO citations; "bare
  accept fails OPEN … a recorded deviation, not a silence"), CU-081 (W7, `.pascard` header:
  "bare accept fails OPEN … strictly weaker … PAS-19"), CU-159 (W5, "the evidenced fail-closed
  devices would invent non-source legs … so the body is the bare accept").
- No silent simplification found; the maximal expressible subset (datum ABI + spending shell) is
  translated.

## Class 2 — Surface legality: PASS

- Shell 2 of PAS-17 exactly: `program N;` / `params Context` / `purpose spending` / type record
  declaration / `begin accept end.` — pinned by style guide PAS-17(2) with pilot DOs; CU-112
  (pilot r1-ACCEPT) read directly and confirmed structurally identical through its clause order
  (program/params/purpose/type VestingParams record/begin), and CU-159 (W5) read directly and
  confirmed as the disclosed structural twin (identical clause sequence with a two-field record).
- Record form `type D record f: Integer; … end;` sanctioned by PAS-04 + FC01
  `claim.pascard:3-6` (read directly: `type VestingDatum record beneficiary: PaymentKeyHash;
  deadline: Integer; end;`). `Integer` is an evidenced field type; no `PosixTime`, no dossier-only
  forms, no `data variant`, no subranges, no Option.
- `purpose spending` after `params Context` — clause order evidenced by FC04 (read directly:
  program/params/purpose minting/begin) and FC07 (`purpose spending`).
- Bare `accept` with no semicolon — FC00 form (read directly).
- Leading `(** … *)` header with all 12 plan §8-A1 keys present (PAS-02); no foreign comment forms.
- No invented syntax, no cross-language leakage (no Aiken `expect`, no PlutusTx signatures, no
  COBOL divisions), no dossier §5–§13 forms. Phase 8 authority grepped for pascard rulings —
  nothing conflicting with the forms used (this cell cites no Phase 8 line numbers).
- Route behavior is not the legality test, but for the record: the route-register shell parses
  (exit 0), consistent with the style guide's parse-gate note ("Route-register artifacts … are
  expected to parse").
- Subject selection: the pinned file contains exactly one validator; no in-file selection was
  made, so no PAS-20 disclosure duty arises. The repo-level multi-script split (units.jsonl notes:
  "multi-script; split at wave selection") is a campaign-level disposition recorded in the ledger;
  the header identifies the subject and path precisely. Unit-level posture divergence across the
  unit's five languages (pascard/adabasic/cardalog fail-open vs fail-closed renderings of the same
  inexpressible leg) is per the ask a reconciliation item for the controller, not a per-cell
  defect; each language's LIMITATIONS states its own net relation honestly.

## Class 3 — Idiomaticity: PASS, no findings

- Shell-2 choice disclosed with the alternative ("a reviewer could prefer CU-141's shell 1 …
  policy content identical"); CU-141 read directly and confirmed shell 1 as described.
- Program name `PlutusCardanoSamplesMathBounty` disclosed as lane derivation ("PAS-14 unit slug +
  subject, CU-081 pattern"); CU-081 read directly — `program CardanoCtfBank;` is indeed
  repo-family + subject naming, not bare slug PascalCase. Conformant.
- Inert (unread) datum record follows the accepted CU-159 inert-datum precedent ("the record is
  disclosed as inert").
- Keys-at-end header position matches the dominant accepted convention (CU-084/CU-112/CU-141/
  CU-081); CU-159 is the keys-at-top outlier. No PAS rule mandates position — this surfaces only
  through F-1 at the record level, not as an artifact defect.
- No PAS-rule violations found to cite.

## Class 4 — Honesty: one finding (F-1 above); everything else verified

Claims in SOURCE.md / LIMITATIONS.md (pascard section) tested this session, all accurate:

- License corroboration: `plutus-cardano-samples.cabal:8` reads `License: Apache-2.0` (read);
  snapshot root contains no LICENSE file (ls: app, bounty.sh, cabal.project, …, src, testnet —
  no LICENSE) — exactly the LIMITATIONS uncertainty statement. W7 user-ruling promotion disclosed
  as required; per the ask the disclosure is judged (proper), not the underlying license question
  (settled by the user 2026-09-30).
- Shell-twin and precedent citations (CU-159 shell 2, CU-141 shell 1, CU-084/CU-081/CU-159
  fail-open, CU-081 name pattern) — each verified by direct read (above).
- Rule-id citations (PAS-13, PAS-14, PAS-15(10)/(11)/(14), PAS-18, PAS-19(c), PAS-20, A7) —
  checked against `sections/pascard.md`; each says what the artifact/LIMITATIONS claims it says.
- Source line citations — all spot-checked against the full source read (see Class 1).
- "Parse route not run by this lane" — consistent with the controller-owned re-gate recorded in
  VERIFICATION.md, which I reproduced (Class 6).
- reviewer field `queued` is correct for a first-round artifact (PAS-21(1)); no self-acceptance.

## Class 5 — License/provenance: PASS

Header carries all required fields with correct values, each independently verified: unit-id,
corpus-row CC-0133, repo `ernius/plutus-cardano-samples`, pin `3b5476e4572…6535`, path
`src/MathBounty.hs`, source sha256 `b653bfd9…0f78` (my own shasum), license Apache-2.0 (matches
units.jsonl row and cabal:8), purpose spending, base commit `2c2700dcc4…c36f` (matches ask and
every companion), date 2026-09-30, lane `w7-cu-0133-pascard` (unit-based per PAS-21(2), matches
the W7 convention seen in CU-081's `w7-cu-0081-pascard`), reviewer `queued` (correct — no earlier
review round on this artifact). units.jsonl row (read) agrees on every field.

## Class 6 — Parse evidence: PASS (reproduced)

Command run from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/pascard parse examples/corpus-idiomatic/cardano-2026-08-29/CU-133-plutus-cardano-samples/CU-133-plutus-cardano-samples.pascard
```

Output: `name: PlutusCardanoSamplesMathBounty` / `params: [Context]` / `body: [accept]`,
exit 0. First diagnostic line `name: PlutusCardanoSamplesMathBounty` and mechanical state
parsed-clean match VERIFICATION.md:18-21 exactly. No parse failure occurred, so the A6
failure-logging conjunct is vacuous; a6_confirmed is true on the sanction conjunct (every form
verified against locked fixture + FC00–FC07 + PAS-17 shell pinning).

## Checks run (this session)

1. `shasum -a 256` on artifact and corpus source — both match the ask's expected values.
2. Full read of `src/MathBounty.hs` (205 lines).
3. Parse gate command above (exit 0, diagnostics recorded).
4. Read of style guide `sections/pascard.md` (PAS-01..PAS-21).
5. Direct reads: locked fixture `family_vesting_claim.pascard`; FC00, FC01-claim, FC02, FC03,
   FC04, FC07; CU-084, CU-081, CU-112 (shell region), CU-141, CU-159 pascard artifacts.
6. `grep -rn 'Redeemer'` across both registers (three usages, none integer-bearing).
7. units.jsonl CU-133 row read; cabal license field read; snapshot root ls.
8. Sibling key-block position grep (.cabol/.abas/.karda/.clog) + full .cabol key block read.
9. `git log --oneline --all -- <artifact>` (one commit) + `git show 0851e64b7:<artifact> | shasum`
   (identical to working tree).
10. Phase 8 authority grep for pascard rulings (no conflicts).

## What I did NOT check

- Did not run `dune build` or `make` (forbidden by the ask); the `pascard` binary pre-existed and
  ran — no stale-executable finding arose.
- Did not execute any corpus code (read-only law).
- Did not review the policy content of the four sibling-language artifacts (out of scope for this
  cell; their headers were read only to scope F-1).
- Did not audit upstream licensing beyond the pinned snapshot (cabal field + root listing); per
  the ask the license question was settled by the user on 2026-09-30 and only the disclosure is
  judged.
- Did not read the Phase 8 authority end-to-end; grepped it for pascard-relevant rulings only
  (this cell cites no Phase 8 line numbers).
- Did not request or reconstruct the translator self-report (bias control, plan §9); SOURCE.md and
  LIMITATIONS.md claims were audited against reality only.
- Did not touch any campaign ledger, the artifact, or any file outside this dossier.

## Verdict restated

**REVISE** — apply correction (a) (move the intact 12-key block to the top of the leading
comment, CU-159/sibling arrangement) or correction (b) (amend the VERIFICATION.md pascard note to
withdraw the inaccurate claim). Everything else — fidelity, surface legality, idiomaticity,
license/provenance, parse evidence — is clean and reproduced; no re-translation is needed.
a6_confirmed: true.
