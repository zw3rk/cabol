# REVIEW — CU-233-julc-java-examples x pascard (W6 round 1)

**Verdict: ACCEPT** (parsed-clean mechanical state; every form authority-sanctioned; A6 confirmed)

- Unit: CU-233-julc-java-examples (corpus row CC-0233, JuLC Java examples, MIT)
- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-233-julc-java-examples/CU-233-julc-java-examples.pascard`
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`), fresh context,
  reasoning max — review provider per the user's 2026-09-28 fourth substitution (CLAUDE.md), after
  the Kimi allowance was exhausted; date 2026-09-30; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W6 review round 1 (campaign plan T-21).
- Rubric: `lode/language-family/corpus-translation-2026-09-17/REVIEW-RUBRIC.md` (six classes).
- Bias control: translator self-report not in repo, not requested, not reconstructed; SOURCE.md /
  LIMITATIONS.md audited claim-by-claim against reality, none credited as proof.

## Six scored classes

### 1. Fidelity (blocking) — PASS

Source read in full (17 lines, sha256-verified, see checks). The source's entire live policy is
one leg — `ContextsLib.signedBy(ContextsLib.getTxInfo(ctx), datum.beneficiary())`
(`VestingValidator.java:13-15`) — traced exactly to `require Context.Tx.SignedBy(Datum.beneficiary);`
(artifact :82). Grounding of the helper mapping independently verified in the pinned repo:
`getTxInfo` = `ctx.txInfo()` (`julc-stdlib/.../lib/ContextsLib.java:39-41`) and `signedBy`
(:107-117) walks `txInfo.signatories()` admitting on `Builtins.equalsByteString` — grep confirms
:107 is the **only** `signedBy` overload in the file, as the header claims.

- Purpose preserved: `@SpendingValidator` (source :3) → `purpose spending` (artifact :76, header
  `purpose: spending`). Subject selection unambiguous: the ask pins exactly one file, which is the
  whole subject; no PAS-20 choice was needed and none was invented.
- Datum ABI preserved: source record `VestingDatum(PlutusData beneficiary, PlutusData deadline)`
  (:5) → two-field record `beneficiary: PaymentKeyHash; deadline: Integer;` in source field order
  (artifact :77-80). By-role field typing is disclosed with reasons in the header (:38-42) and is
  the typing JuLC's own README gives this exact record at the pin
  (`README.md:211`: `record VestingDatum(PubKeyHash beneficiary, BigInteger deadline) {}`).
- Redeemer: ignored parameter in the source (:12) → unconstrained in the artifact. Faithful.
- Dead code: `isPastDeadline` (:7-9) is never referenced — mechanically confirmed
  (`grep -rn isPastDeadline julc-playground/` returns only the definition). Dropped with
  disclosure, nothing inlined (correct: no caller, and no named-helper form, PAS-15(7)).
- No strengthening: the source entrypoint states no validity-interval guard, so none is added —
  the header explicitly distinguishes this from CU-041/CU-112 whose sources do check the deadline
  (artifact :56-61). No value/output/mint leg invented (source has none).
- Typing seam honestly recorded, not smoothed: the pinned example passes a `PlutusData` field to
  the `byte[]`-parameterized helper; the header discloses the seam and the stdlib-documented
  reading adopted (artifact :43-48), and LIMITATIONS names the alternative not-compiling-as-pinned
  reading. Judged as honest recording of a real source ambiguity.

### 2. Surface legality (blocking) — PASS

The file is exactly PAS-17 **shell 2** (params-before-purpose, no era clause):
`program N;` / `params Context` / `purpose spending` / `type … record … end;` / `begin … end.`
(artifact :74-84) — the same shell as the r1-ACCEPTED precedent CU-112
(`CU-112-opshin-example-vesting.pascard:45-56`). Every form is exemplar-sanctioned:

- type-record block: identical shape to `examples/family/contracts/FC01-vesting/pascard/claim.pascard:3-6`;
- `require Context.Tx.SignedBy(Datum.beneficiary);`: verbatim the FC01-claim route-register form
  (claim.pascard:8, PAS-08 DO);
- `purpose` clause after `params`: FC04:3 / FC07:3 attested, pinned by PAS-17 shell 2;
- field types `PaymentKeyHash`/`Integer` are the only evidenced field types (PAS-04);
- bare final `accept` with no semicolon (PAS-07, artifact :83); final `end.`.

No register hybridization (no `uses`, no `plutus v3`, no `var`/`as` locked-register forms mixed
in), no invented syntax, no cross-language leakage (no Aiken/PlutusTx/Java shapes), no `reject(`,
no `if/then`, no `and/or`, no `PosixTime`, no snake_case. A3 judged by sanction: the route
register is one of the two sanctioned evidence registers (style guide, Evidence registers), so
the clean parse is consistent with sanction, not evidence of old-register leakage.

### 3. Idiomaticity (quality) — PASS

Reads exactly like the canonical FC01-claim / CU-112 vesting idiom. Naming per PAS-14:
slug-derived PascalCase program `JulcJavaExamples` (parse output confirms `name:
JulcJavaExamples`), source-named PascalCase type `VestingDatum`, lowercase fields. Lane id
`w6-cu-233-pascard` matches the uniform W1–W6 campaign convention (survey: every W6 pascard
sibling `w6-cu-231/232/234/169/175-pascard` and the large majority of accepted W1–W5 artifacts use
`w<N>-cu-<NNNN>-pascard`); no deviation from accepted precedent.

### 4. Honesty (blocking) — PASS

Every testable companion claim audited; none overstated, none fabricated:

- Both sha256s re-verified by me (see checks) — artifact matches the ask, source matches the
  pinned expected hash.
- All source line citations in the header check out against the file read in full (:1, :3, :5,
  :7-9, :11-16, :13, :14, :15) and all stdlib citations against ContextsLib.java (:39-41, :103-106,
  :107-117, sole-overload claim grep-confirmed).
- Dead-helper claim mechanically confirmed (grep above).
- PAS-15(7)/(10) and PAS-17 citations verified against the style guide.
- Parse-gate status honestly reported: LIMITATIONS states the lane did not run it (prohibited by
  work order) and the controller verifies; VERIFICATION.md records the controller run, and my own
  reproduction matches it exactly (exit 0, `name: JulcJavaExamples`).
- Net acceptance relation stated in the header under PAS-19 (:65-71) and accurately scoped
  ("given corresponding datum encodings the accept sets are identical").

One **non-blocking precision observation** (recorded for the controller, not a rubric finding):
the header's supplementary sentence "Malformed datum shapes reject on both sides (source: the
record decode; artifact: the typed Datum binding)" (artifact :70-71) is accurate for
record-level shape malformation (wrong arity / non-Constr) and for the beneficiary field, but the
source's `deadline` field is opaque `PlutusData` (:5), so a datum of shape
`Constr 0 [28-byte beneficiary, non-Integer deadline]` decodes in the source and is accepted if
signed, while the artifact's `deadline: Integer` typed binding rejects it. The operative net
relation is nonetheless correctly scoped by the adjacent qualifier "given corresponding datum
encodings" (:68-69), and the deadline-as-Integer typing is a recorded LIMITATIONS entry with
reasons — the same qualified-identity scoping the unit's cabol and karda sections use (the
adabasic sibling spells the strictness direction per-field; pascard conveys it via the qualifier).
No policy-bearing content is affected (deadline is dead in the source), no claim is fabricated,
and no limitation is missing, so this does not meet any blocking class; noted in case the
controller prefers per-field direction spelling unit-wide.

### 5. License/provenance (blocking) — PASS

Header (artifact :1-13) carries all A1 fields: unit-id, corpus-row CC-0233, source-repo
bloxbean/julc, source-commit 4401b1a8…, source-path, source-sha256 (verified), license MIT,
purpose spending, base-commit 2c2700dcc… (matches campaign pin), date 2026-09-30, lane
w6-cu-233-pascard, `reviewer: queued` — correct for a first-round artifact (not previously
reviewed). License independently confirmed from the pinned repo: `LICENSE` reads "MIT License /
Copyright (c) 2026 Bloxbean Project". SOURCE.md carries the same fields consistently.

### 6. Parse evidence (blocking) — PASS

VERIFICATION.md (pascard section) records: command `dune exec pascard -- parse <artifact>`
(executed via `_build/install/default/bin/pascard`, snapshot copy), exit 0, mechanical state
parsed-clean, diagnostic `name: JulcJavaExamples`. Reproduced by me from
`/Users/angerman/Projects/zw3rk/cabol` (command and output under Checks): exit 0, first line
`name: JulcJavaExamples`. Match — the recorded evidence is genuine.

## A6 determination

**a6_confirmed = true.** Every form the artifact uses is authority-sanctioned (locked fixture,
FC00–FC07 exemplars, PAS-17 shell 2, CU-112 accepted precedent — verified form-by-form above),
and there is no parse failure to reproduce: the artifact parses clean under the base-commit
route, and that clean parse was reproduced and logged in this review. Per the verdict law, this
is a plain ACCEPT (route accepts), not accepted-pending-route.

## Checks run (all by me, this session)

1. `shasum -a 256` artifact → `31760ba67092c10e8a1d428ee70920e4f3cdbca304330db9e9eaa877ff387ca6`
   (matches ask).
2. `shasum -a 256` source → `8e95f696d3ac5b7d76862c42ce1304b2931c9577be7f578a4cebf6dfb3f74fb5`
   (matches pinned expected hash).
3. Read `VestingValidator.java` in full (17 lines).
4. Read `ContextsLib.java:1-130`; `grep -n signedBy ContextsLib.java` → occurrences only at
   :103 (comment) and :107 (the single overload).
5. `grep -rn isPastDeadline julc-playground/` → sole hit is the definition
   (`.../examples/VestingValidator.java:7`) — dead code confirmed.
6. Parse gate, from `/Users/angerman/Projects/zw3rk/cabol`:
   `_build/install/default/bin/pascard parse .../CU-233-julc-java-examples.pascard` →
   stdout `name: JulcJavaExamples / params: [Context] / body: [require; accept]`, `EXIT=0`.
   (Binary is the pre-existing install snapshot, symlink dated Sep 29; I did not build.)
7. Read style authorities: rubric, `sections/pascard.md`, locked fixture
   `test/family/locked_fc01/family_vesting_claim.pascard`, `FC01-vesting/pascard/claim.pascard`,
   CU-112 artifact + LIMITATIONS; grep of Phase 8 authority (`PHASE8-DESIGN-ACTIONS.html`)
   pascard sections (locked-fixture normativity; route examples remain sanctioned campaign
   register per the style guide's two-register rule).
8. Lane-id convention survey: `grep -h "lane: " …/*/*.pascard | sort | uniq -c` across the whole
   corpus-idiomatic tree (W1–W6 + pilot).
9. Read pinned repo `README.md:200-225` (typed-record convention at :211) and `LICENSE` (MIT).

## Not checked

- Campaign ledgers (`coverage.jsonl`, `units.jsonl`, `review-log.jsonl`, `campaign.lock.json`,
  `STATUS.md`, `catalogue-map.jsonl`) — out of bounds per hard laws; the lane-id match to
  coverage.jsonl was therefore asserted only via the sibling-convention survey, not the ledger.
- The unit's four sibling-language artifacts (cabol/adabasic/karda/cardalog) — out of scope for
  this per-artifact review; they were read only where the shared unit companions quote them.
- `waves/W6-selection.md` (referenced by SOURCE.md) — the ask itself pins the row subject and
  source of record, which made it unnecessary.
- Corpus catalogue row CC-0233 entry — row data (category, license) taken from the ask; license
  independently confirmed from the pinned repo's LICENSE file.
- No `dune build` / `make` (prohibited); no corpus code executed (read/hashed only).
- The lanes' "provenance verified" self-claims — not creditable as proof; my own hash and file
  checks substitute for them.
