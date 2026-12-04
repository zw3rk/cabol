# REVIEW — CU-162-plinth-plutarch-comparison-guardrail-pro x adabasic (W5 r1)

- **Verdict: ACCEPT** — to be recorded **accepted-pending-route** (a6_confirmed = true; the
  pre-lock route rejects the artifact on the same locked-surface form class by which it
  rejects the locked fixture itself).
- **Reviewer identity:** model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 fourth
  substitution (CLAUDE.md), after the Kimi allowance was exhausted. Date 2026-09-29.
  Campaign base commit `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`. W5 review round 1
  (campaign plan T-21).
- **Artifact:** `examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/CU-162-plinth-plutarch-comparison-guardrail-pro.abas`
  (97 lines; sha256 `304f5f0503b04240520c4a7cb64fc33d98aa84b9d7ce66f9ec28778eebb1b441`, verified).
- **Source of record:** `repositories/seungheonoh/plinth-plutarch-comparison/e21532661107/src/Constitution/Contracts/ConstitutionSorted.hs`
  (read in full, 277 lines; sha256 `ab554403149833dee4d37843488dbdaff4865f5e6d817bde5b43057faeb4bcdc`, verified).
- Bias control: the translator's self-report was not in the repo, not requested, not
  reconstructed. SOURCE.md/LIMITATIONS.md were audited as controller-assembled claims;
  none credited as proof.

---

## Six scored classes

### 1. Fidelity (blocking) — PASS

The source validator `mkConstitutionValidator` (ConstitutionSorted.hs:272-276) applies a
guardrail configuration to a Proposing script context. Every policy-bearing element is
recorded, and each artifact citation was checked against the source bytes:

| Source element | Source lines (verified) | Where recorded |
|---|---|---|
| ProposingScript envelope; other script info errors | :248, :266 | artifact comments :23-24; LIMITATIONS.md:34 (ABA-08) |
| Action idx 0 ParameterChange; changed map = field 1 | :255-256 | artifact :25-29 |
| Sorted merge-join, all four outcomes (equal→validate+advance :213-221; change-id>cfg-id→skip cfg :222-224; change-id<cfg-id→False :225; cfg exhausted with changes left→False :231) | :197-232 | artifact :28-35 |
| Int preds MinValue `<=` :56, MaxValue `>=` :57, NotEqual `/=` :58 | :50-66 | artifact :36-39 |
| Rational actual `[num,den]` :163-165; cross-multiplication :110-112 | :103-121 | artifact :39-42 |
| ParamList elementwise + equal lengths | :167-186 | artifact :42-43 |
| ParamAny accepts | :187 | artifact :43-44 |
| TreasuryWithdrawals idx 2 unconditional accept | :263 | artifact :45-46, :77-78 |
| Other action indices error | :265 | artifact :47-48 |
| Config rides in script-argument position | :273-275 | artifact :57-63 |

Expressible-subset emptiness claim (artifact :50-71): verified against the style guide —
only `SPENDING CONTEXT` is sanctioned (ABA-20 table: non-spending purposes are gaps);
context exposes only `Ctx.Signers`/`Ctx.ValidityStart` (ABA-08), so the script-info
projection carrying the proposing envelope and governance action is unobservable; there
is no loop or recursion (ABA-13) for the merge-join, predicate folds, or the recursive
ParamValue tree (`ParamList [ParamValue]`, ConstitutionConfig.hs:38, verified in file).
The source defines no redeemer constructors (dispatch is on script info), so no
`SELECT CASE` ladder is owed. Nothing policy-bearing was silently simplified.

Posture: ABA-22 rung (b) fail-closed — correct. The one accept-arm of the source
(TreasuryWithdrawals :263) is reachable only inside the unverifiable proposing envelope;
the artifact explicitly refuses to treat it as a license to accept (artifact :82-83),
matching ABA-22(c)'s narrow fail-open exception not applying. Net acceptance relation is
stated in the artifact (:73-81) and LIMITATIONS.md:37 — "accepts nothing; strictly
stronger than the source on any shared input, and exercised on a different purpose" —
and is true of the bytes (single `REJECT`, artifact :95).

Purpose recording (judged per the review charge, not the gap): header line 8 carries
`purpose: proposing (source validator has no spending purpose; the guardrail leg is
recorded fail-closed on a spending shell)`; the comment block (:50-53) and
LIMITATIONS.md:33 repeat it. The source's proposing purpose is preserved on record, the
unexressible shell is disclosed — honest recording. (Prior-wave precedent anchor differs
cosmetically — CU-085/087 headers anchor on `spending (source: …)` because those sources
declared no purpose of their own; CU-162's source has a purpose, which the header keeps.
Both are honest; no convention break.)

### 2. Surface legality (blocking) — PASS

Every form in the artifact is authority-sanctioned; the full 97 lines were read:

- `CONTRACT FamilyConstitutionGuardrail` / `END CONTRACT` — ABA-01/ABA-17; fixture
  `test/family/locked_fc01/family_vesting_claim.abas:1,15`.
- `TARGET PlutusV3` (artifact :86) — ABA-03 DO spelling (fixture :2; Phase 8 authority
  contains `TARGET PlutusV3` 4×, grep-verified). The pre-lock dotted spelling is the
  DON'T.
- `VALIDATOR Guardrail` + `    SPENDING CONTEXT Ctx` (:88-89) — ABA-04 (fixture :5-6);
  Phase 8 authority contains `SPENDING CONTEXT` 8×.
- Apostrophe comments only (:1-83, :91-94) — ABA-02/ABA-18 (fixture :9). No `*>`, `{}`,
  `%`, `//`, `REM`-block, or pseudo-keyword block anywhere.
- `    REJECT "constitution guardrail cannot be verified on this surface"` (:95) —
  ABA-06 quoted-message form (LD-A4 supplemental `REJECT "refund is unavailable"`,
  present in the Phase 8 authority, grep-verified).
- `END VALIDATOR` (:96) — fixture :14.
- No `USES` is legal (ABA-01 marks it optional `USES*`); declaring none is the honest
  choice — ABA-03's DON'T forbids importing a module no schema provides, and the source
  has no spending datum (verified: the harness passes `[config, ctx]` as script
  arguments, test/Constitution/Test/ConstitutionSorted.hs:232-239, read).
- No invented syntax, no cross-language leakage: greps found no `WITH`, `MATCH`, `WHEN`,
  `CONST`, `FOR`, `SELECT`, `DIM`, `IMPORT`, snake_case identifiers, or `TRANSACTION_*`
  builtins; indentation is four spaces (`cat -A` on :85-97), zero tabs, zero trailing
  whitespace, zero non-ASCII bytes (three greps, all empty).
- FC04 mint-form composition issue: not applicable — the artifact contains no minting
  forms.

Route behavior is not the legality test: the pre-lock route rejects this artifact on
`TARGET PlutusV3`, the identical diagnostic class by which it rejects the locked fixture
itself (reproduced below) — A6 evidence, not a defect.

### 3. Idiomaticity (quality) — PASS

- Reject-all with per-context rationale comments and the "… cannot be verified on this
  surface" message voice matches the accepted CU-017 ladder (`.abas:48,57,63,65`, read)
  and CU-060's `REJECT "pyth price update cannot be verified on this surface"`
  (`.abas:103`, read) — ABA-22(b) DO family.
- Prose policy block between header and `CONTRACT` is the accepted house shape
  (CU-017 `.abas:14-31`, read).
- Header is the exact campaign convention — same 12 lowercase keys in the same order as
  accepted precedents CU-017 (pilot), CU-086 (W1), CU-085/CU-087 (W4), all read: unit-id,
  corpus-row, source-repo, source-commit, source-path, source-sha256, license, purpose,
  base-commit, date, lane, reviewer. Lane id `w5-cu-0162-adabasic` follows the
  `wN-cu-NNNN-adabasic` wave convention (CU-085 `w4-cu-0085-adabasic`, CU-086
  `w1-cu-0086-adabasic`).
- Naming per ABA-17 (`Family<Unit><Phrase>`, PascalCase validator, `Ctx`); one statement
  per line. Line 8 (the purpose header value) is 126 columns — no adabasic column rule
  exists in the style guide, and the normalized CU-060/CU-085 purpose lines are
  similarly long; informational only.
- Statement inventory (no USES/DIM/SELECT CASE) matches CU-060's, as LIMITATIONS.md:40
  uncertainty 4 claims — verified by grep against CU-060's bytes (only a REJECT at :103,
  a no-USES rationale at :65).

One non-blocking companion-doc note (F-1 below) — it concerns LIMITATIONS.md, not the
artifact's bytes.

### 4. Honesty (blocking) — PASS

Every testable claim in SOURCE.md/LIMITATIONS.md/VERIFICATION.md was audited:

- Provenance: artifact header and SOURCE.md fields match the corpus row and the ask
  (repo/pin/path/sha256/license BSD-3-Clause/base/date/lane); both sha256 values
  re-verified by `shasum -a 256` (see Checks).
- Sibling-file citations, all verified in the pinned repo snapshot:
  - ConstitutionConfig.hs sha256 `77615f26ce3c…` (LIMITATIONS cabol section) — matches.
  - ConstitutionSortedPlinth.hs sha256 `cc221c36ba67…` (LIMITATIONS karda section;
    grounds the ParameterChange/TreasuryWithdrawals names) — matches; its :165-171 is
    the Plinth dispatch naming both constructors, read.
  - `ConfigEntry` at ConstitutionConfig.hs:158-164 and the recursive ParamValue tree at
    :35-48 — both ranges exact, read.
  - Harness `[config, ctx]` application at test/…/ConstitutionSorted.hs:232-239 — read;
    the `applyArguments script [PlutusTx.toData config, PlutusTx.toData ctx]` lines sit
    exactly there.
- Gap citations: ABA-20 (only SPENDING sanctioned), ABA-08 (context projections),
  ABA-13 (no iteration) — each matches the style guide's table/text, read.
- Net-relation sentence (LIMITATIONS.md:37) — true of the bytes.
- Parse disclosure (LIMITATIONS.md:38 "Parse gate not run by this lane") is consistent
  with VERIFICATION.md recording the controller's run, whose output I reproduced
  exactly (class 6 below).
- No overstated fidelity (the artifact everywhere claims less than the source), no
  missing limitation found, no fake verification data.
- Minor, non-blocking: SOURCE.md:33 quotes the header purpose value truncated
  mid-phrase ("proposing (source validator has no spending"); the artifact's actual
  line 8 is complete. Cosmetic truncation in the controller-assembled file.

### 5. License/provenance (blocking) — PASS

Header (:1-12) carries all A1 fields: unit id, corpus row CC-0162, repo, pinned commit,
path, source sha256, BSD-3-Clause license, base commit, date 2026-09-29, lane, reviewer
`queued` — correct for a first review round (the queued-plus-reviewer-id form is only
for artifacts already through an earlier round). SOURCE.md carries the same fields. All
match the corpus row of record in the ask.

### 6. Parse evidence (blocking) — PASS, and A6 confirmed

VERIFICATION.md:26-30 records command, exit 1, state `parse-rejected-route-prelock`,
first diagnostic line, and the controller r1 gate fix. Reproduced myself from
`/Users/angerman/Projects/zw3rk/cabol`:

```
$ _build/install/default/bin/adabasic parse examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/CU-162-plinth-plutarch-comparison-guardrail-pro.abas
examples/corpus-idiomatic/cardano-2026-08-29/CU-162-plinth-plutarch-comparison-guardrail-pro/CU-162-plinth-plutarch-comparison-guardrail-pro.abas:86:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

Identical to the logged diagnostic (path:86:1, [ABAS-E2101], TARGET dotted-name). The
rejected form `TARGET PlutusV3` is the locked-fixture spelling (fixture :2), and the
locked fixture fails the same route the same way, verified:

```
$ _build/install/default/bin/adabasic parse test/family/locked_fc01/family_vesting_claim.abas
test/family/locked_fc01/family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target name
EXIT=1
```

(fixture sha256 `964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`,
matching the style-guide pin). Every locked-surface form the artifact uses is
authority-sanctioned (class 2) and the failure is reproduced and logged — **a6_confirmed
= true**, verdict recorded as accepted-pending-route per rubric §5.

---

## Controller gate-fix audit (final bytes, independently)

The disclosed fix ("unwrapped the wrapped purpose header value onto one line",
VERIFICATION.md:30) was audited from the final bytes: line 8 is a single coherent
comment line carrying the full purpose record verbatim; lines 1-12 are twelve
consecutive `' key: value` header lines; no statement, name, or policy text was touched
(diff vs HEAD is empty — the fix shipped inside commit c0069de32; the pre-fix wrapped
bytes are not recoverable from git, see "not checked"). The normalization preserves the
lane's expressed policy: the purpose value's content is unchanged in substance and the
12-key block now satisfies the controller's A1 consecutive-keys rule. Nothing in the
final bytes suggests a finding introduced or masked by the edit: the only discrepancy it
created is the stale LIMITATIONS sentence (F-1), which the same unit's VERIFICATION.md
openly discloses. The lane's "(CU-060 precedent)" citation was accurate at authoring
time: CU-060's VERIFICATION.md:29 records the identical unwrapping fix, i.e. CU-060 was
authored wrapped and normalized at the same gate.

## Findings

- **F-1 (non-blocking, companion doc — exact correction for the controller):**
  LIMITATIONS.md:40, adabasic uncertainty 2, still reads "The `purpose:` value wraps
  over three comment lines (CU-060 precedent)". The final artifact bytes carry the
  purpose value on one line (artifact :8, 126 columns) after the disclosed controller
  r1 gate fix (VERIFICATION.md:30). Stale against the artifact's own bytes, but
  superseded by an openly disclosed edit recorded in the same unit, accurate as a
  description of the authored state, and half of the sentence ("all 12 template keys
  remain present in order") remains true. Not an overstated-fidelity / missing-limitation
  / fake-data defect, so it does not meet the rubric's class-4 REJECT taxonomy, and the
  artifact bytes themselves are clean — recording it here with the correction: update
  the clause in place to "The `purpose:` value was unwrapped onto one line by the
  controller r1 gate fix (VERIFICATION.md); all 12 template keys remain present in
  order." LIMITATIONS.md is controller-owned; no revise lane is needed.
- **F-2 (non-blocking, cosmetic):** SOURCE.md:33 truncates the header purpose quote
  mid-phrase. The artifact's line 8 is the complete record; no action required beyond
  the controller quoting it fully when recording the verdict.

No blocking findings in any of the six classes.

## Checks run (all during this review, from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256 <artifact> <corpus source>` — artifact `304f5f05…b441` (matches ask),
   source `ab554403…bcdc` (matches ask/corpus row).
2. Read the artifact in full (97 lines) and the source in full (277 lines); every
   `:line` citation in artifact comments checked against the source (table in class 1).
3. `shasum -a 256` on ConstitutionConfig.hs (`77615f26…`), ConstitutionSortedPlinth.hs
   (`cc221c36…`), test/Constitution/Test/ConstitutionSorted.hs — all match LIMITATIONS
   claims; cited ranges 35-48, 158-164, 165-171, 232-239 read and exact.
4. Parse gate reproduction (artifact, exit 1, `[ABAS-E2101]` at :86:1) and locked-fixture
   control (exit 1, same diagnostic at :2:1; fixture sha256 matches style-guide pin).
5. Hygiene greps on the artifact: tabs (none), trailing whitespace (none), non-ASCII
   (none); `cat -A` on :85-97 confirming four-space indentation; line-length scan
   (only :8 > 100).
6. Phase 8 authority grep: `TARGET PlutusV3` ×4, `SPENDING CONTEXT` ×8, quoted `REJECT`
   forms present.
7. Precedent reads: CU-017 (full), CU-085/086/087 + CU-060 headers, CU-060 body grep
   (no USES/DIM/SELECT CASE; REJECT :103), CU-060 VERIFICATION.md:29 (identical gate
   fix).
8. Git read-only: `git log --oneline -- <unit dir>` (only c0069de32 touches it) and
   `git diff HEAD -- <artifact>` (empty — working tree equals the committed post-fix
   bytes).

## Not checked (stated, not guessed)

- The translator's self-report — not in the repo; not requested or reconstructed (bias
  control, plan §9).
- Campaign ledgers (campaign.lock.json, catalogue-map.jsonl, units.jsonl, coverage.jsonl,
  review-log.jsonl, STATUS.md) — untouched per hard law; therefore the coverage row's
  `controller_fix` field and lane-id/coverage reconciliation were NOT verified.
- The pre-fix (wrapped) artifact bytes — unrecoverable: git holds only the post-fix
  bytes (c0069de32; empty diff vs HEAD). The gate-fix audit therefore rests on the final
  bytes, VERIFICATION.md's disclosure, and CU-060's identically-recorded fix.
- "Provenance verified by lane: yes" (SOURCE.md) — a lane action, unverifiable from
  bytes; provenance was verified independently instead (check 1).
- No build or route execution beyond the named parse commands (`dune`/`make` never run,
  per instructions); no semantic execution of the artifact on any Plutus backend — the
  net-relation judgment rests on reading the single `REJECT` statement.
- The unit's other four language artifacts (cabol/pascard/karda/cardalog) — out of scope
  for this adabasic cell; sibling-section claims in LIMITATIONS.md were checked only
  where they bore on this artifact's citations (hashes in check 3).
- FC00-FC07 example files were not re-read individually beyond the style guide's own
  quotations and the Phase 8 grep — the artifact uses only fixture-forms, so FC
  precedent was not needed for any legality determination.

## Verdict

**ACCEPT — record accepted-pending-route** (a6_confirmed = true; route rejects on the
locked-surface `TARGET PlutusV3` spelling, the same class by which the route rejects the
locked fixture; reproduced and logged). Findings F-1/F-2 are non-blocking companion-doc
notes with exact corrections for the controller; the artifact bytes need no change and no
revise round is recommended.
