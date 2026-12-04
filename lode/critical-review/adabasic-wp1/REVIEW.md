# Lane 50 review r1 — AdaBasic WP1 (CLI routes, diagnostics, corpus authority)

Reviewer: Claude Fable (claude-fable-5-1), substituting for gpt-6.1-sol by user decision.
Range: `git diff 3b46a4858..e62872762` in /Users/angerman/Projects/zw3rk/cabol-adabasic-wp (read-only).
Exes: HEAD adabasic.exe md5 aec735fdccbfb2b3f20cbc3f07fa648b; MAIN exes from cost-run/main-3b46a4858; pluc /nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc.
Probe dir: scratchpad/takeover/codex/eq/abaswp-probes/r1/ (vectors.py, fc01/, survey/, hint/, a2/).

## Verdict: REVISE

One BLOCKING finding (A3 introduces a new test failure; the author's "pre-existing packaging gap" diagnosis is wrong). Everything else checked is correct: A1 routes and all 11 value vectors hold, the hint fires only on the three identity files, diagnostics W1-W3 are located and name the real problem with no accept/reject change, protected paths are untouched, and the test diff only tightens pins.

## BLOCKING

### B1. A3 `Unix.putenv "OCAML_COLOR" "never"` makes `adabasic-installed-api:0` fail — new, caused by this change

- Where: test/adabasic/test_adabasic_installed_api.ml:105 (`installed_command`), added in 070c99b32.
- What happens: OUnit2 snapshots the process environment at the start of every test and fails the test if it changed. `installed_command` calls `Unix.putenv` during test 0, so test 0 fails with OUnit's own check; tests 1..33 start with the variable already set and pass. This is exactly the author's observed "33/34, only case 0 fails".
- Evidence (the author's own log, read-only): `_build/default/test/adabasic/oUnit-adabasic-installed-api-MacBook-Air.local#00.log` lines 22-23:
  `E: Test adabasic-installed-api:0:supported bytecode facade compiles and runs has failed.`
  `E: Check that the environment variables haven't changed during the test.`
  Diffing the `expected:` block (lines 24-186) against the `but got:` block (187-356) by variable name: only in got = `['OCAML_COLOR=']`, nothing only in expected. There is no ocamlfind/dll/stublibs error anywhere in the log (grep for `ocamlfind|dll|stublibs|Error|cannot|not found` on `E:` lines hits only the CAML_LD_LIBRARY_PATH env dump).
- Base state: the census log scratchpad/takeover/census/adabasic/test-adabasic.log line 120-121 shows this suite at 3b46a4858 as `Ran: 34 tests in: 8.29 seconds.` / `OK` (92 `Ran:` lines, 0 failures). So the case passed at base and fails at HEAD: a new test failure.
- The author's root cause ("installed cabol.common META carries no bytecode dll wiring") is not what the failing assertion says; the bytecode facade never got to run its assertion. Whether a separate `ocamlfind ocamlc -linkpkg` packaging gap exists was not demonstrated by this log and should not be filed as the cause of this failure.
- Fix (either): drop the `putenv` and put `OCAML_COLOR=never` into the shell command string next to the existing `OCAMLPATH=...` prefix in `installed_command` (child-only, no process env change); or set it once at module top level before `run_test_tt_main` (line 551) so OUnit's snapshot already contains it. Keep `strip_ansi`. Re-run the suite and report 34/34.
- Hygiene note for the controller (not a lane defect): that OUnit failure dumps the whole environment, and the author's scratch log scratchpad/takeover/abaswp/r1/finalgate.log lines 100-300 and the `_build` log contain live API keys from the session environment (DASHSCOPE/BAILIAN/DEEPSEEK). Consider scrubbing those files.

## NONBLOCKING

### N1. A1 hint is keyed on the validator name, not on the envelope the contract route will accept
- A lone `VALIDATOR Cancel` with unrelated PARAMETERs (probe hint/cancel_other.abas) now gets `note: adabasic contract compile --validator Cancel ... --custodian-hex <56-hex>`; running that command fails with `cancel_other.abas:3:1: [ABAS-A4G-FC05-ENVELOPE] FC05 validators must be ordered Claim then Cancel`. Same for a lone `VALIDATOR Vesting` (hint/vesting_named.abas → `[ABAS-A4H-FC01-ENVELOPE] FC01 validator must be exactly Claim`). The Claim case is already shape-checked via `single_nonfrozen_claim`; Cancel/Authorize/Vesting are not. The hinted command does not silently misbehave (it fails fast, located), and the three documented identity files are unaffected, so I rate this NONBLOCKING; but the hint should only be emitted when the named overlay's envelope check would pass (reuse the A4G/A4H envelope predicates), otherwise keep the old body refusal.
- Multi-validator file with non-catalog names (hint/multi_other.abas, validators Open/Shut): plain compile says `compile one with the contract route` with no `note:` command, and `contract compile --validator Open multi_other.abas` returns the identical message (adabasic_canonical_cli.ml `multi_validator_outcome` is reached from both routes). The message points to a route that does not exist for this file. Say so honestly ("no contract route for Open, Shut") instead.
- The hinted `-o` is `<source-stem>.<Validator>.uplc` next to the source, i.e. inside examples/adabasic/identity/ for the documented files. Running the hint verbatim writes untracked artifacts into the repo. Cosmetic; consider `-o <Validator>.uplc` or a note.

### N2. Author survey measured rc/bytes only; stderr changed for 112 of 209 tracked .abas
- My survey (survey/rows.txt, survey/classified.txt): 209 tracked `.abas`, plain `compile`, MAIN vs HEAD, comparing rc, stderr and artifact md5. 97 identical. 112 differ in stderr only: 109 are exactly the DEBT-DEFECTS-3 undoubling (same rc, same code, same message, the duplicated `path:l:c: [CODE]` gone), 3 are the identity files (new hint). No rc change, no artifact md5 change anywhere. So the author's "0 diffs" claim is true for what it measured; the intended text changes were not surveyed. Record this for the lane rather than re-run.

### N3. FC01 at-deadline is not an AdaBasic-vs-CABOL language divergence; it is the CABOL example port's spelling
See the table below. The locked CABOL fixture (`IS AT OR AFTER`) accepts lower == deadline like the other four languages; only examples/family/contracts/FC01-vesting/cabol/ref.cabol (`IS AFTER`, strict) rejects. The author's report should say this instead of "declared ABA-21 difference".

### N4. Register citation
The E2285-E2288 DON'T text the author quotes as "ABA-30 DON'T" is at sections/adabasic.md:871-882 under the "Amendment to ABA-27 (residual-closure R2 lane AD)" block (line 849), not under ABA-30 (line 883). Same lane, same decision; fix the citation in the report.

### N5. Unexplained measurement discrepancy in the author's vectors table
Author reports vesting_claim `cpu=72572243 mem=159381`; on the byte-identical artifact (md5 d5924608679e714af7f328e943fc641f both for my compile and the author's v2-vesting.uplc) the fixed pluc prints `({cpu: 12184325 | mem: 45943})`. Verdicts agree 11/11; the numbers in the report do not come from this artifact with this pluc. Not consequential for this lane (no cost claim depends on them) but the report should carry reproducible numbers.

### N6. Pre-existing (backlog)
- `DIM Count AS Integer = 5` (matching scalar, probe a2/w2_same.abas) still refuses with the E2279 "sanctioned datum form" message on both MAIN and HEAD; the message is about datum shapes, which is not the problem for a plain scalar DIM. Out of W2's scope by the author's design; worth a backlog line.
- lode/DEBT.md:965 DEBT-ABAS-1 is stale (see item 5 below).

## Item-by-item

### 1. A1 routes and value vectors — PASS
Plain compile with HEAD (probe output in the transcript; stderr differs from MAIN only as shown):
- identity/vesting_fc01.abas → `4:1 ... [ABAS-E2401] plain \`compile\` binds no validator policy; validator \`Claim\` carries PARAMETER bindings for the contract route` + `note: adabasic contract compile --validator Vesting ... --beneficiary-hex <56-hex> --deadline <n>` + TxSigners note. MAIN: `9:1 ... checked validator body has no supported AdaBasic lowering`.
- identity/recovery_vault_fc05.abas → two notes (Claim with beneficiary/deadline/minimum, Cancel with custodian).
- identity/multisig_fc03.abas → one note (Authorize with three signer flags).
Each hinted command run verbatim with HEAD (only `-o` redirected into the probe dir) → rc 0, `validator=Claim|Claim|Cancel|Authorize`, pretty sizes 13504 / 30492 / 5703 / 10987, build fingerprints d5924608…, f20c1fb7…, 30d224a5…, 466adec5…. `--validator Claim` on vesting_fc01 now returns `[ABAS-CLI-CONTRACT-VALIDATOR] ... compile it with: adabasic contract compile --validator Vesting ...` on both the no-flag and full-flag paths (MAIN: `[ABAS-A4G-FC05-ENVELOPE]`).

Vectors (vectors.py, fixed pluc, `--costs-stdout --timeout 25`), all 11 match; rejects are explicit error terms:

| artifact | vector | want | got |
|---|---|---|---|
| vesting (Vesting, ben b*28, deadline 1000) | vesting_claim | ACCEPT | ACCEPT cpu=12184325 mem=45943 |
| | vesting_at_deadline | ACCEPT | ACCEPT |
| | vesting_unsigned | REJECT | REJECT(check) |
| | vesting_early | REJECT | REJECT(check) |
| recovery Claim (ben/cust, 1000, 40) | vault_family_claim | ACCEPT | ACCEPT cpu=18457218 mem=70513 |
| | vault_family_underpaid | REJECT | REJECT(check) |
| | vault_family_early | REJECT | REJECT(check) |
| | vault_family_wrong_signer | REJECT | REJECT(check) |
| recovery Cancel (cust) | vault_family_cancel | ACCEPT | ACCEPT cpu=7015597 mem=25906 |
| multisig (A/B/C) | multisig_two | ACCEPT | ACCEPT cpu=15754186 mem=62257 |
| | multisig_one | REJECT | REJECT(check) |

Hint scope: fires on exactly the three identity files among the 209 tracked `.abas` (N2); the frozen FC05 claim/cancel plain compiles and every other tracked file keep rc, code, message and artifact md5. The guard at adabasic_canonical_cli.ml (post-hoc match on the exact old `[ABAS-E2401] checked validator body has no supported AdaBasic lowering` text for a lone catalog-named, parameterised, context-less validator) is what makes that true; the multi-validator branch is unconditional (every multi-validator file was already E2401, only recovery_vault_fc05.abas is tracked).

### 2. FC01 at-deadline across five languages — table (MAIN exes, beneficiary signed unless noted, deadline 1000)

| port | lower=999 | lower=1000 | lower=1001 | 1000 unsigned | 2000 unsigned |
|---|---|---|---|---|---|
| examples adabasic/claim.abas | REJECT | ACCEPT | ACCEPT | REJECT | REJECT |
| locked family_vesting_claim.abas | REJECT | ACCEPT | ACCEPT | REJECT | REJECT |
| examples cabol/ref.cabol (`IS AFTER`) | REJECT | **REJECT** | ACCEPT | REJECT | REJECT |
| locked family_vesting_claim.cabol (`IS AT OR AFTER`) | REJECT | ACCEPT | ACCEPT | REJECT | REJECT |
| examples pascard/claim.pascard | REJECT | ACCEPT | ACCEPT | REJECT | REJECT |
| locked family_vesting_claim.pascard | REJECT | ACCEPT | ACCEPT | REJECT | REJECT |
| examples karda/claim.karda | REJECT | ACCEPT | ACCEPT | REJECT | REJECT |
| locked family_vesting_claim.karda | REJECT | ACCEPT | ACCEPT | REJECT | REJECT |
| examples cardalog/claim.clog (public `--source` profile) | REJECT | ACCEPT | ACCEPT | REJECT | REJECT |
| locked family_vesting_claim.clog | REJECT | ACCEPT | ACCEPT | REJECT | REJECT |
| HEAD identity/vesting_fc01.abas (Vesting route) | REJECT | ACCEPT | ACCEPT | REJECT | REJECT |

(cardalog example: default `compile` refuses with CLOG-SC-NARROW-ROUTE; compiled with `cardalog compile --family-diagnostic --source ... --out ... --compact-out ... --map ... --fingerprint ... --blueprint ...`.)

SPEC.md says "the validity lower bound is at least the deadline" (inclusive). Nine of ten ports implement >=. The single strict port is the CABOL example `ref.cabol`, which spells `VALIDATE TIME-RANGE IS AFTER DEADLINE`.

What CABOL documents for `IS AFTER` (they disagree):
- docs/CABOL - COBOL for Cardano Smart Contracts.md ~135: "checks if the transaction's validity interval begins after the specified time" (strict wording).
- same doc ~183 (verb table): `VALIDATE TIME-RANGE IS {AFTER | BEFORE} <time>` ≡ `from <time> contains txInfoValidRange` — `from t` is [t, +inf), so `contains` is inclusive (lower >= t).
- same doc ~262: "its lower bound is greater than the DEADLINE-TIMESTAMP" (strict).
- docs/TIME_VALIDATION_GUIDE.md:67-68: "This will compare RANGE-START > DEADLINE" (strict).
- Implementation observed above: strict.
A CABOL spelling for "at or after" exists: `VALIDATE TIME-RANGE ... IS AT OR AFTER <bound>` (src/parser/parser.mly:2954-2961: "The inclusive fence `IS AT OR AFTER` (CBL-27's opshin-contains reading, endpoint >= bound) ... the strict desugar target [ValidateTimeAfter] is reserved for the `IS AFTER` spellings"); the locked CABOL fixture uses it and accepts at the deadline. Not deciding; the open question is whether `examples/family/contracts/FC01-vesting/cabol/ref.cabol` should be re-spelled `IS AT OR AFTER` to meet SPEC.md, and whether the ~183 table row should be corrected to the strict reading.

### 3. A2 diagnostics / A3 / A4 — PASS (A3 test harness: see B1)
HEAD vs MAIN `check` on probes (a2/):
- W1 w1cell.abas: MAIN `7:5: error: [ABAS-E2104] w1cell.abas:7:5: [ABAS-E2104] unreachable statement after terminal`; HEAD `7:5: error: [ABAS-E2104] unreachable statement after terminal in IF arm; the IF block may be missing ELSE ... END IF before this statement`. syntax_parser.ml:713 parses the THEN arm with `Stop_else` and :725 the ELSE arm with `Stop_if_or_else`, matching the two messages. Other stops keep the generic text.
- W2 w2.abas (`DIM Flag AS Bool = 5`): MAIN E2279 datum-form text; HEAD `6:5: error: [ABAS-E2206] DIM Flag declares Boolean but the initializer has type Integer — no implicit coercion`. Guards verified: matching scalar (w2_same) and non-checking initializer (w2_unbound) keep E2279 on both. Still an error either way; no accept/reject change (basic_check.ml:957-993 only replaces one error with another).
- W3 w3cell.abas (`SPENDINGG CONTEXT Ctx`): MAIN `4:5: [ABAS-E2101] malformed assignment`; HEAD `4:5: error: [ABAS-E2101] unknown purpose "SPENDINGG"; the validator purpose line requires exactly SPENDING CONTEXT <name>, ...`. `unknown_purpose_word` (syntax_parser.ml:1385) only runs on the line after the VALIDATOR header when `parse_purpose_context_line` returns None and the line is `Identifier CONTEXT ...`, which no body statement can be.
- Undoubled prefix: static_check_error_outcome / exact_error_outcome now pass `error.message`; the 109 undoubling-only survey rows confirm code and location render once and nothing else changed.
- A3 strip_ansi (test_adabasic_installed_api.ml:37-57) is a correct CSI stripper and the exact pins are unchanged; the `putenv` half is B1.
- A4: HEAD plain `compile` and `contract compile --validator Check` on test/adabasic/fixtures/structured_property_gate.abas both give `13:3: error: [ABAS-LOWER] [ABAS-E2401] checked validator body has no supported AdaBasic lowering` with no `contract compile` note; pinned in test_a2_properties.ml `test_fixture_has_no_compile_route`.

### 4. `test_adabasic_installed_api` "supported bytecode facade" — NEW failure → B1
No main-built test executable exists in cabol-r4ri-res01/_build, the main checkout, or the worktree to rerun, so the determination rests on (a) the census log showing 34/34 OK at 3b46a4858 and (b) the HEAD failure log whose sole assertion is OUnit's env-changed check with `OCAML_COLOR` as the only delta, which this diff introduced.

### 5. A5 spot-checks and DEBT-ABAS-1 — PASS (one citation fix, N4)
- E2204 bare REDEEMER → re-spell under ABA-12: sections/adabasic.md:209-228 ("Redeemer choice is `SELECT CASE … END SELECT` with explicit totality", DO block `SELECT CASE REDEEMER / CASE Claim / ACCEPT`), amendment :489-526 ("Payload binds ... `CASE Label (Name AS Type, …)` ... Redeemer access outside `SELECT CASE` dispatch remains unattested"). Verdict supported.
- E2288 option datum fields → recorded gap: :871-874 "a datum field typed outside the decode surface (ABAS-E2288 — Integer, ByteString, PaymentKeyHash, PosixTime lower; lists/maps/strings do not)". `grep -i 'option<|nullable|Maybe'` over the register finds no sanctioning row (only the ABA-27 fault-guard note at :1754). Verdict supported; citation should read "ABA-27 amendment (lane AD)".
- E2287 module authoring → recorded gap: :870-872 "a `USES` module the mined set does not carry (ABAS-E2285, at the USES line); a type no USES module records (ABAS-E2287, at the DIM) or a shape-unrecorded module (ABAS-E2286)". Verdict supported.
- DEBT-ABAS-1: `git show --stat 330d13639f` (2026-08-31 "refactor(adabasic): retire dead teaching wedges") deletes basic_signer_envelope.ml/.mli, basic_signer_residual.ml/.mli, basic_vesting_residual.ml/.mli (2,080 lines) plus test_a4c/a4d/a4e/a4f. `git grep` outside lode/ finds only the three negative pins test_adabasic_installed_api.ml:509-514 ("... is not importable"); 6 historical files under lode/ mention the names; lode/DEBT.md:965 still carries the open entry. Author's inventory is correct; the entry is stale.

### 6. Tests and protected paths — PASS
- `git diff 3b46a4858..e62872762 -- test/`: every pin change either drops the doubled `path:l:c: [CODE]` tail (menv:119, critical-fix:174/264, immutable:206/249/298) or tightens (fc0506:412 `includes "ABAS-E-NARROW"` → exact message equality with the code still pinned at `d.code`; a4i:591 `ABAS-A4G-FC05-ENVELOPE` → `ABAS-CLI-CONTRACT-VALIDATOR`, the intended A1 behaviour change, with the same inputs). New cells: a1a (3), a2 (W1, W3, A4), dim (W2). No assertion deleted or weakened.
- `git diff 3b46a4858..e62872762 -- 'src/midnight*' test/golden/midnight 'examples/midnight*' '*.compact' test/family/locked_fc01 | wc -c` → 0.

## Commands of record
- Plain compiles / hinted commands / redirects: transcript blocks above (HEAD and MAIN exes on examples/adabasic/identity/*).
- Vectors: `python3 -I vectors.py <uplc> '<ctx>;...'` (contexts from scripts/cost/contexts.py `named_context` / `vesting_context(lower=…)`).
- FC01 table: `<MAIN>/<lang>.exe compile <src> -o fc01/<lang>-<tag>.uplc`, cardalog example via the `--family-diagnostic --source` profile; vectors `lower=999;lower=1000;lower=1001;lower=1000,unsigned;lower=2000,unsigned`.
- Survey: 209 × {MAIN,HEAD} plain `compile`, rc + stderr + artifact md5 → survey/rows.txt (97 SAME, 112 DIFF), survey/classified.txt ({'undouble-only': 109, 'OTHER': 3}).
- Installed-api: OUnit log diff of `expected:` vs `but got:` variable names → only `OCAML_COLOR=` in got; census log line 120-121 `Ran: 34 tests ... OK`.
No builds, no test suites, no lake/Lean were run; no background processes left.
