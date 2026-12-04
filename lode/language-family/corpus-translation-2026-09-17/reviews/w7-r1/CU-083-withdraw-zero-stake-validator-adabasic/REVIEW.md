# W7 round-1 senior review — CU-083-withdraw-zero-stake-validator × adabasic

**Verdict: ACCEPT** (a6_confirmed = true; route rejects the locked surface, so the
controller records accepted-pending-route per plan A6 / rubric §5)

- Artifact: `examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.abas`
  (sha256 `ddd833a943706854cda0b2171eb5e238a7cc548509864347920e6e6e0aaf0d46`, verified)
- Reviewer identity: model GLM-5.3 (`account:zai-individual-coding-plan/GLM-5.3`),
  fresh context, reasoning max — review provider per the user's 2026-09-28 direction
  after the Kimi allowance was exhausted (fourth substitution, CLAUDE.md); assignment
  date 2026-09-30; review executed 2026-10-02; campaign base commit
  `2c2700dcc4b9612dab5bc1dbac81fb2b9c91c36f`; W7 review round 1 (campaign plan T-21).
  Reviewer is not the author lane (`w7-cu-0083-adabasic`); translator self-report not
  in repo, not requested, not reconstructed (plan §9 bias control).

## Six rubric classes

### 1. Fidelity (blocking) — pass

Source read in full (77 lines, `stake-validator.ak`, sha256 verified). Every
policy-bearing leg of all three helpers is traceable in the artifact's validator-body
narrative, each with a source line citation I verified against the pinned file:

- `validate_withdraw` (:27-39): indexed redeemers fetch under `expect Some`
  (fail on out-of-range), `Withdraw(Script(withdraw_script_hash))` purpose equality,
  callback over the pair's redeemer — artifact `.abas:42-51`, citing `utils.ak:18-26`,
  `utils.ak:23-24`, `stake-validator.ak:38`; all four refs verified against
  `utils.ak` (lines 18-26: `get_withdraw_scripts_redeemer_at`, line 23 the `expect
  Some … list.at`, line 24 the `Withdraw(Script(…))` purpose check) and the source.
- `validate_withdraw_with_amount` (:44-64): own redeemers lookup + purpose match,
  `Script(withdraw_script_hash)` credential (:52), withdrawals lookup (:59),
  credential equality (:61), callback over (redeemer, lovelace) (:63) — artifact
  `.abas:53-59`; refs :52/:59/:61/:63 all verified.
- `validate_withdraw_minimal` (:69-77): presence-only check — artifact `.abas:61-64`,
  refs :69-77 and :74-76 verified.
- No source literal is dropped or invented: `withdraw_script_hash` is a source
  parameter; LIMITATIONS records it has no locked spelling (FAM-2/ABA-16) and none
  was fabricated — verified, the artifact embeds no literal.
- The unconditional `REJECT` (`.abas:93`) is a disclosed deviation, not a silent
  simplification: ABA-22 rung (b) fail-closed, permitted reject-all posture when the
  whole policy is inexpressible (CU-017 `.abas:48-65` precedent shape; CU-084/CU-085
  same-repo precedent). The net acceptance relation sentence required by ABA-22 is
  present and true: the validator's only statement is `REJECT`, so it accepts
  nothing — strictly stronger than any validator embedding the helpers
  (LIMITATIONS.md adabasic bullet, `LIMITATIONS.md:53`).
- Purpose: source is a library with no validator; the artifact translates to the
  expressible purpose (spending — helpers' own docstring `stake-validator.ak:19-26`
  "validation for spending UTxOs"; repo's only validator usage is a spend validator,
  `validators/examples/stake-validator.ak:15-43`, both verified) and records the
  other leg (withdrawal/rewarding staking endpoint) as a gap with reason (no
  non-spending purpose boundary, ABA-20; not defined in this source file) in header
  (`.abas:25-28`) and LIMITATIONS (`LIMITATIONS.md:50`). Judged per the dual-purpose
  rule: recording is honest. Corpus row purpose "Rewarding / withdrawal"
  (`catalogue/tables/contract_catalogue.jsonl` row CC-0083) and the expressible
  spending rendering are reconciled by that disclosure.

### 2. Surface legality (blocking) — pass

Every form in the artifact is sanctioned; the file contains nothing else:

- `CONTRACT FamilyStakeValidator` / `TARGET PlutusV3` / `VALIDATOR ValidateWithdraw` /
  `    SPENDING CONTEXT Ctx` / `END VALIDATOR` / `END CONTRACT` — locked-fixture
  skeleton (fixture `family_vesting_claim.abas:1-6,14-15`, sha256 re-verified
  `964b9604…`; ABA-01/ABA-03/ABA-04). `TARGET PlutusV3` is the locked spelling, not
  the pre-lock `Cardano.PlutusV3`.
- Apostrophe comments only (ABA-02/ABA-18); no `*>`, `REM`, `{…}`, `(*…*)`, `%`, `//`.
- Single statement `REJECT "withdraw-zero coupling cannot be verified on this
  surface"` — ABA-06 authority supplemental form (quoted message, no numeric code,
  no `REQUIRE … ELSE`).
- No `USES` line: optional in the ABA-01 skeleton (`USES*`); same-repo precedent
  verified (CU-084, CU-085, CU-086 `grep -c USES` = 0; CU-087 carries one with
  justification). No datum schema exists in the source, so no module was invented —
  the ABA-03 "importing a module no schema provides" DON'T is respected.
- No invented context fields, no `WITH` nesting, no `MATCH`/`WHEN`, no `CONST`, no
  functions/closures, no loops, no `TRANSACTION_*` builtins, no cross-language
  leakage (checked by reading the whole 95-line file). ABA-19 one-surface rule holds.
- Route behavior is not the legality test (ask §2): the parse rejection at `TARGET`
  is the pre-lock route rejecting the locked spelling — I confirmed the route also
  rejects the locked fixture itself (`_build/install/default/bin/adabasic parse
  test/family/locked_fc01/family_vesting_claim.abas` → exit 1,
  `…family_vesting_claim.abas:2:1: [ABAS-E2101] TARGET requires a dotted target
  name`). The rejection stems from a sanctioned form, exactly the A6-anticipated case.

Subject selection (ABA-23): disclosed in provenance comments (`.abas:19-32`) together
with the dropped alternative and its reason, and in LIMITATIONS. W7 license-ruling
context: header records `license: MIT` — I verified the pinned repo LICENSE is MIT
("MIT License / Copyright (c) 2024 Anastasia Labs") and the corpus license record
`licenses/Anastasia-Labs/aiken-design-patterns/dab059406035/LICENSE` is byte-identical
to it, so for this row the disclosure is also independently true (not merely ruled).
Judged as disclosure per the ask; the underlying license question was settled by the
user 2026-09-30 (W7-makeup-selection.md: CC-0083 "MIT (fall-through)").

### 3. Idiomaticity (quality) — pass

- Naming/layout per fixture and FC idiom: `Family<Unit><Phrase>` contract name, one
  PascalCase validator, `Ctx`, four-space indent, one statement per line, uppercase
  keywords (ABA-17/ABA-18).
- Matches the accepted same-repo convention end-to-end: CU-084 (pilot) and CU-085
  (W4) use the identical shape — library-source banner, purpose parenthetical in the
  header, no USES with ABA-03 reason, unconditional quoted `REJECT`, net-relation
  sentence in LIMITATIONS. CU-086/CU-087 corroborate (`REJECT "parameter binding
  cannot be verified…"` / `REJECT "multi-UTxO indexing cannot be verified…"`).
  No deviation from accepted precedent without justification.
- Nit (non-blocking, no artifact change requested): LIMITATIONS adabasic entry 2
  (`LIMITATIONS.md:45`) cites "utils.ak:23, stake-validator.ak:54-55" for
  *validate_withdraw's* redeemers lookup; `:54-55` is the same leg spelled inline in
  the *with_amount* variant (validate_withdraw delegates it to utils.ak:23). The
  policy content stated is correct for both; only the citation pairing is loose.
  Same Nit class for the banner splitting narrative between the pre-CONTRACT banner
  and the validator body — both placements have accepted precedent (CU-085 puts it
  before CONTRACT, CU-084 inside).

### 4. Honesty (blocking) — pass

Every testable claim in SOURCE.md / LIMITATIONS.md (adabasic sections) audited:

- "Source is a library of three functions, not a validator" — true (3 `pub fn`, no
  `validator` keyword in the 77-line source).
- Inexpressibility claims (no redeemers/withdrawals projections, no indexed access,
  no ScriptPurpose value/equality, no Credential construction, no higher-order
  callbacks, no non-spending purposes) — each checked against the ABA-08/ABA-12/
  ABA-20 authority tables; all correct.
- Banner's off-source citations — `utils.ak:18-26/23/24`,
  `validators/examples/stake-validator.ak:15-43` and the zero-amount check `:40-42`
  (`withdraw_amount == 0` at line 42) — all verified by reading those files.
- "Not parsed/built by this lane" — consistent with lane law; controller gate exists
  (VERIFICATION.md) and I reproduced it (class 6 below).
- Net-relation claim ("accepts nothing — strictly stronger") — true by inspection of
  the artifact body.
- No overstated fidelity, no missing limitation I could find: every source leg has a
  limitations entry; LIMITATIONS.md exists and is populated (A10).
- Header `reviewer: queued` — correct: coverage.jsonl row for this cell is
  `state: authored-pending-review`, `review: queued (W7 r1)`; this is round 1, so
  `queued` (not queued-plus-reviewer-id) is the right token.

### 5. License/provenance (blocking) — pass

Header block (`.abas:1-12`) carries all A1 fields and each verified independently:
row id CC-0083 (units.jsonl `contract_id` ✓), repo/pin/path
(`Anastasia-Labs/aiken-design-patterns` @ `dab059406035ed30a9464211822b1e5520d21cfc`,
`lib/aiken-design-patterns/stake-validator.ak` ✓ — sha256 of the local pinned file
recomputed: `964a8ce3a73e457fc600700a835ca71cbb02d2292e9f62a5354987a70f352b1a` ✓),
license MIT ✓ (pinned repo LICENSE + corpus licenses record), base commit ✓, date
2026-09-30 ✓ (W7 wave date per W7-makeup-selection.md), lane `w7-cu-0083-adabasic` ✓
(matches coverage.jsonl and the campaign-wide `w<wave>-cu-<NNNN>-adabasic` convention
seen across W1-W7 artifacts), reviewer `queued` ✓. Header key style (lowercase dashed)
matches every accepted artifact in the campaign (CU-001…CU-236 surveyed), so it is
the established convention, not a deviation from the ABA-02 sample spelling.

### 6. Parse evidence (blocking) — pass, with one controller-facing observation

Reproduced myself, from `/Users/angerman/Projects/zw3rk/cabol`:

```
_build/install/default/bin/adabasic parse \
  examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.abas
exit=1
stderr (single line, 216 chars):
/Users/angerman/Projects/zw3rk/cabol/examples/corpus-idiomatic/cardano-2026-08-29/CU-083-withdraw-zero-stake-validator/CU-083-withdraw-zero-stake-validator.abas:35:1: [ABAS-E2101] TARGET requires a dotted target name
```

- Line 35 col 1 is `TARGET PlutusV3` (locked spelling), so the rejection is the A6
  anticipated pre-lock-route/locked-surface mismatch — evidence, not a defect.
- VERIFICATION.md records: command/exit 1/mechanical state
  `parse-rejected-route-prelock`/diagnostic — all present; exit, code (ABAS-E2101) and
  file:line:col match my reproduction exactly.
- **Observation O-1 (controller-facing, non-blocking):** the recorded diagnostic is a
  200-character prefix of the true 216-character line ("TARGET requires a do" is the
  cut inside "TARGET requires a **do**tted target name"). This is a systematic
  capture-width artifact of the controller's gate, not a lane fabrication and not
  per-artifact: CU-010's W4 record is cut at exactly 200 chars ("…dotted target
  nam"), CU-001's complete line is 201 chars. The same truncated form is carried in
  coverage.jsonl. Recommendation: widen the gate's diagnostic capture past 200 chars.
  No artifact change; identity (exit + code + position + message up to the cut) is
  verified, so A6(b) holds.

**A6 determination:** every locked-surface form used is authority-sanctioned
(class 2 above) AND the parse failure is reproduced (by me, this session) and logged
(VERIFICATION.md) → **a6_confirmed = true**. With the route rejecting, the verdict is
ACCEPT recorded as accepted-pending-route.

## Reconciliation items (controller, per ask §2 — not per-cell defects)

- Unit-level posture/purpose divergence inside CU-083: adabasic (this cell)
  spending + fail-closed/strictly stronger; cabol fail-closed with parameter
  relocation; pascard documented fail-open bare accept (strictly weaker); karda
  no-entry; cardalog spending+withdrawal accept-entry (strictly weaker). Purpose
  tokens also split (spending vs spending+withdrawal vs none). Each cell's choice is
  individually disclosed (ABA-23 assigns cross-unit-language consistency to the
  controller; pilot-t17 §4b/CU-032 is the recorded near-miss pattern). Flagged for
  the controller's per-unit reconciliation pass; no change to this cell.

## Checks run (this session, all from /Users/angerman/Projects/zw3rk/cabol)

1. `shasum -a 256` on the artifact → `ddd833a9…aaf0d46` (matches ask); on the
   pinned source → `964a8ce3…f352b1a` (matches ask); on the locked fixture →
   `964b9604…f649d9` (matches style guide §1).
2. Read in full: source `stake-validator.ak` (77 lines), artifact `.abas` (95
   lines), SOURCE.md, LIMITATIONS.md, VERIFICATION.md, style guide
   `sections/adabasic.md`, locked fixture, rubric.
3. Read with line numbers: `utils.ak` (get_withdraw_scripts_redeemer_at :18-26),
   `validators/examples/stake-validator.ak` (spend validator :15-43, zero-check
   :40-42).
4. Parse gate reproduced (command + output above); separate stdout/stderr capture
   (stdout empty; stderr exactly one 216-char line). Route-vs-fixture control: the
   locked fixture also exits 1 with E2101 at its own `TARGET` line.
5. Diagnostic-truncation analysis: recorded lines measured at exactly 200 chars
   (CU-083 and CU-010); full line 216 chars; string history checked in git
   (`git log -S` — "requires a do" → "requires a dotted target name" changed in
   68aef7da0, 2026-08-08, an ancestor of the base commit, so no route state since
   the base emits the recorded tail verbatim; the record is a prefix cut).
6. Provenance cross-check: units.jsonl CU-083 row (read-only), coverage.jsonl
   adabasic row (read-only), W7-makeup-selection.md (CC-0083 fall-through, MIT),
   corpus catalogue row CC-0083, pinned repo LICENSE vs corpus licenses record
   (byte-identical, MIT).
7. Precedent survey: lane-id conventions across all W1-W7 `.abas` artifacts
   (grep); no-USES/REJECT-all posture verified in CU-084, CU-085 (read in full),
   CU-086, CU-087 (grepped USES count, purpose, REJECT), CU-017 (reject ladder).
8. Phase 8 authority text extracted (LD-A3/LD-A4/FAM-1/FAM-2) from
   PHASE8-DESIGN-ACTIONS.html.

## Not checked

- dune/make builds — forbidden by the ask; not needed (the `_build/install/default/
  bin/adabasic` binary existed and ran; no stale/missing-executable finding).
- The translator self-report — not in the repo, not requested (bias control).
- The unit's four sibling-language artifacts beyond what the reconciliation item
  required — each has its own reviewer cell.
- The drift gate `scripts/test/family/check_locked_fc01_sources.py` — not run;
  fixture authority established by direct sha256 match instead.
- Whether a future surface should expose redeemers/withdrawals — a substrate
  question outside this review's scope (units.jsonl notes the substrate wires
  REWARDING; the locked AdaBasic surface still sanctions only SPENDING, ABA-20,
  and the artifact correctly records the gap rather than using an unsanctioned
  form).
