verdict: REVISE
# Independent round-2 review of the cost harness and correctness guard
reviewer: gpt-6.1-sol (codex CLI, fresh context, round-2 focused re-review; assigned by the user on 2026-10-13); author: grok-4.7

## Scope

Focused re-review of R1–R7 in `REVIEW.md`, on `family/cost-harness` at `939dd9c5cf3d76c949845c101f927cad939250e2`. Reviewed the seven fix commits above `4d260a8b0`, the affected tool paths and tests, and the relevant plan requirements. Reran equivalent round-1 reproducers with current-format documents, the 63 tests, two full-manifest measurement runs, two full-manifest guard runs, and independent negative controls. No Dune, Lake, compiler build, commit, or source/compiler change was performed.

The verdict is **REVISE for one unfinished requirement of R1**: the guard discards the compiler subprocess exit status. The original false-pass and wrong-cost reproducers now fail safely; R2–R7 are resolved. I found no new defect that passes a changed verdict or records a wrong cost under the intended invocation. This remaining revision concerns R1's explicit requirement to preserve exit status, not a demonstrated guard bypass.

The only worktree modification is this dossier. Probe programs, executables, JSON, UPLC, and logs are in the requested scratch directory. Commands below run from this worktree with:

```sh
S=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
P="$S/codex/cost-harness-r2-probes"
B="$S/bin3"
export PYTHONDONTWRITEBYTECODE=1
export TMPDIR="$P/tmp"
```

Evidence is in `$P/probes.py`, `probes.log`, `integrated.py`, `integrated.log`, `followup.py`, `followup.log`, `classification-evidence.log`, `negative-real-baseline.log`, and the individual `.stdout`/`.stderr` files. These preserve full commands, exit codes, and evaluator output. Original round-1 evidence was read from the adjacent `cost-harness-probes` directory. The author's round-2 results were comparison inputs, not substituted for my runs.

Fix commits:

```text
939dd9c5c cost: record the digest of the compiler that ran
96bef03b5 cost: purpose seeds use complete V3 certificate and proposal payloads
f985a86db cost: a reused work directory cannot reuse an old script
92dcceb3c cost: compare refuses a change of coverage
f36b568b0 cost: a rejection-kind change fails the guard
c648e508f cost: accept only a unit result and one cost line
e0acf57a1 cost: an experiment failure is never a script rejection
```

## Resolution table R1 to R7 with evidence

| Finding | Resolution | Reproducer and evidence |
|---|---|---|
| R1: experiment failures become rejections | **Not fully resolved** | Real argument/script parse failures classify `error/parse`. Outer timeout, missing tool, signal, and unknown exit classify `error`. Compile failure and an error on a previously rejecting context make matrix generation and comparison exit 1. Five gaps are excluded without verdicts. However, a compiler exiting **7** is stored by the guard as **`returncode: null`**. See the R1 output and remaining required change below. |
| R2: substring acceptance and fabricated costs | **Resolved** | Real residual lambda and unit/cost spoof string each classify `["reject","non_unit",64100,500]`; the string no longer supplies CPU 1 / memory 2. Missing, malformed, and multiple costs invalidate evaluation. Embedded complete-looking costs do not override the actual cost. |
| R3: check replaced by builtin fault passes | **Resolved for the intended evaluator invocation** | Kind-only comparison exits 1 in both directions. Two same-source compiler hooks producing real `(error)` and `unIData` faults yield **118 kind changes**, exit 1 each direction. Opposite-kind trace text and constant text do not confuse this pinned evaluator's diagnostics. See the R3 follow-up below. |
| R4: changed coverage/content silently compares equal | **Resolved** | Duplicate rows/cases, empty coverage, invalid status, changed source/context/configuration/evaluator/parameters, unknown selectors, and implicit single-case substitution are refused. The actual lower-bound 2000→3000 probe has identical verdicts but comparison exits 1 with `coverage: context content differs for locked-fc01-pascard accept.vesting_claim`. Explicit pairing preserves source identity. |
| R5: stale UPLC survives a silent compiler | **Resolved** | Seeded stale output followed by exit 0 without output is an experiment error. All seeded outputs are removed. Verified measurement and guard, ordinary output and all CardaLog profile sidecars. |
| R6: incomplete V3 certificate/proposal and short purpose hashes | **Resolved** | Independent nested checks accept all six seeds: registration certificate has credential and `Nothing`; proposal has deposit, credential, and `InfoAction` tag 6. Purpose TxIds are 32 bytes and credential/policy hashes are 28 bytes. Historical `c01tx` is explicitly labeled and retained for locked measurements. |
| R7: PATH execution records a different file's digest | **Resolved** | With bin3 first on PATH, both measurement and guard invoke its resolved absolute executable. CABOL's local wrapper is ignored; PasCard succeeds without a local same-named file. Recorded hashes match the actual binaries. Missing PATH name raises `FileNotFoundError`. |

## Your reruns

### R1: safe error handling, with lost compiler status

```sh
python3 -u "$P/probes.py" > "$P/probes.log" 2>&1
python3 -u "$P/followup.py" > "$P/followup.log" 2>&1
```

Real `pluc` argument and script parse reproducers exit 1 and classify:

```text
argument-parse-error-classify ["error", "parse", null, null]
script-parse-error-classify ["error", "parse", null, null]
```

Real stderr is preserved verbatim in `argument-parse-error.stderr` and `script-parse-error.stderr`. The evaluator-error probes record:

```text
outer-timeout {"cpu": null, "diagnostic": "evaluator timed out after 0.05s", "error": "timeout", "memory": null, "reject_kind": null, "returncode": null, "verdict": "error"}
missing-tool {"cpu": null, "diagnostic": "evaluator not found: /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/cost-harness-r2-probes/not-a-tool", "error": "missing_tool", "memory": null, "reject_kind": null, "returncode": null, "verdict": "error"}
signal {"cpu": null, "diagnostic": "", "error": "signal", "memory": null, "reject_kind": null, "returncode": -9, "verdict": "error"}
unknown-exit {"cpu": null, "diagnostic": "unexpected infrastructure failure", "error": "unknown_exit", "memory": null, "reject_kind": null, "returncode": 7, "verdict": "error"}
```

Both matrix generation and measurement exit 1 when the evaluator fails on the previously rejecting `vesting_early` context. The wrapper delegates every other operation, including version and Flat encoding, to the real evaluator. The guard writes `status:error`, `error:unknown_exit`, `returncode:7`, and no surviving verdict rows. Comparing against the real PasCard baseline exits 1, stdout empty, stderr exactly:

```text
changed: experiment error in locked-fc01-pascard: reject.vesting_early: deliberate experiment failure on rejecting context
```

Two actual compile-failure documents likewise compare with exit 1, stdout empty, stderr `baseline: experiment error in control: deliberate compile failure\n\n`. The compiler itself is the executable `$P/compile-fail.py`, which writes `deliberate compile failure\n` to stderr and exits 7. Matrix generation exits 1.

The outstanding R1 requirement is visible without inferring it from the CLI's own exit 1. `compile-returncode-evidence.json` independently records `run_compile`, the measurement route, and the generated guard matrix:

```json
{
  "guard": {
    "diagnostic": "deliberate compile failure\n",
    "error": "compile",
    "returncode": null,
    "rows": [],
    "status": "error"
  },
  "measurement": {
    "diagnostic": "deliberate compile failure\n",
    "error": "compile",
    "returncode": 7,
    "status": "error",
    "verdict": "error"
  },
  "run_compile": {
    "diagnostic": "deliberate compile failure\n",
    "returncode": 7
  }
}
```

`scripts/cost/guard.py:126` receives `code`, but its return at line 130 drops it. `build_matrix` then unconditionally sets `returncode = None` at line 187. This is not the original rejection-equivalence defect: comparison correctly refuses the document. It is the still-unmet round-1 requirement “Preserve exit status and actionable diagnostic output.” Measurement already preserves the status.

### R2: exact result and cost parsing

The two original real-evaluator inputs were rerun:

```text
(program 1.1.0 (lam ctx (lam x (con unit ()))))
(program 1.1.0 (lam ctx (con string "(con unit ()) cpu: 1 | mem: 2")))
```

Their exact stdout is:

```text
(program 1.1.0 (lam x (con unit ())))
({cpu: 64100 | mem: 500})
```

```text
(program 1.1.0 (con string "(con unit ()) cpu: 1 | mem: 2"))
({cpu: 64100 | mem: 500})
```

Both exit 0 at evaluator level but classify as non-unit script rejection, with the genuine cost. Additional faithful output probes give exactly:

```text
partial-lambda-classify ["reject", "non_unit", 64100, 500]
unit-cost-string-classify ["reject", "non_unit", 64100, 500]
embedded-cost ["reject", "non_unit", 64100, 500]
missing-cost ["error", "missing_cost", null, null]
two-costs ["error", "ambiguous_cost", null, null]
malformed-cost ["error", "malformed_output", null, null]
missing-result ["error", "malformed_output", null, null]
malformed-result ["error", "malformed_output", null, null]
```

The full runs exclude `fc04-cardalog-port`, `fc05-adabasic-cancel`, `fc05-adabasic-claim`, `fc06-adabasic-refund`, and `fc06-cardalog-port`. Each guard case has `status:excluded` and `rows:[]`; each measurement gap has no verdict or cost. The AdaBasic note correctly describes a returned function, rather than unexecuted checks as acceptance.

### R3 follow-up: both directions and the source of the kind

Original planted comparison, updated only with the required document identity fields:

`check-to-evaluator`: exit 1; stdout and stderr exactly:

```text
[{"baseline":"reject","baseline_reject_kind":"check","case_id":"a","change":"reject_kind","changed":"reject","changed_case_id":"a","changed_reject_kind":"evaluator","name":"no"}]
```

```text
1 flip(s)
```

`evaluator-to-check`: exit 1; stdout and stderr exactly:

```text
[{"baseline":"reject","baseline_reject_kind":"evaluator","case_id":"a","change":"reject_kind","changed":"reject","changed_case_id":"a","changed_reject_kind":"check","name":"no"}]
```

```text
1 flip(s)
```

I also generated fresh matrices through `guard.py matrix --source ... --binary ...` using three compiler hooks on identical source bytes. The real evaluator, not a mocked verdict dictionary, evaluated their UPLC. The checked compiler emits `(error)`, the fault compiler emits `unIData` applied to `B #`, and the third emits unit. Checked→fault and fault→checked each exit 1, stderr **`118 flip(s)\n`**. Every reported change is `reject_kind`, while both verdicts remain `reject`. Complete reports are in `real-check-to-fault.stdout` and `real-fault-to-check.stdout`.

The classifier's evidence is the nonzero subprocess diagnostic. It recognizes `Encountered error term` as `check` before the broader runtime-fault prefixes `Type mismatch:` and `Evaluation error:`. It does not use a unit string, an exit-code-only guess, or the compiler's asserted outcome. For the actual fixed invocation:

```text
(error): Evaluation error: Encountered error term
unIData(B #): Type mismatch: unIData((B #)) failed: expected I (integer), got major type 2 (bytestring)
divideInteger(1,0): Evaluation error: Division by zero
headList([]): Evaluation error: headList: empty list
```

These classify respectively `check`, `evaluator`, `evaluator`, and `evaluator`. All are genuine script rejections. A failed check is not confused with the evaluator's infrastructure failures tested under R1.

I checked the evaluator source at the repository's pinned `aff38dcca1ed3c0ddd842e23bb149e1e4b741592` revision, available read-only in the local PluC checkout. `git grep` finds the exact `Encountered error term` diagnostic once in `src/lib/eval/cek_eval.c`, at the explicit error-term branch. The formatter derives the category prefix from its error code. Trace output is suppressed by default (`pluc_suppress_trace_output = 1`); `evaluate_arg` does not enable `--trace` or `--debug`.

To test diagnostic contamination through program text, I evaluated a trace of `Encountered error term` followed by a builtin fault, and a trace of `Type mismatch:` followed by `(error)`. They remain `evaluator` and `check`, respectively; neither trace is emitted under the tool's invocation. Applying or forcing a string constant containing `Encountered error term` produces a type-mismatch diagnostic and remains `evaluator`. Exact commands and both streams are in `classification-evidence.log`.

This confirms the distinction for the pinned evaluator and intended invocation, in both directions. The Python classifier still consumes a text protocol, not a structured error enum; this is not a universal guarantee about substituted evaluators or wrappers that enable diagnostic/trace output.

### R4: comparison identity and the real changed-context reproducer

Each faithful current-format comparison below has empty stdout. Stderr is shown as an exact Python string literal, including its final newline:

| Probe | Exit | Exact stderr |
|---|---:|---|
| different-single-case | 1 | `'the two matrices do not name the same cases\n'` |
| missing-context | 1 | `'coverage: context names differ for a\n'` |
| duplicate-row-hides-flip | 1 | `'changed: a duplicate context name no\n'` |
| duplicate-case | 1 | `'changed: duplicate case id a\n'` |
| empty | 1 | `'baseline: coverage: empty matrix\n'` |
| missing-case | 1 | `'changed: coverage: empty matrix\n'` |
| invalid-status | 1 | `'changed: a invalid status invalid\n'` |
| error-on-rejecting-row | 1 | `'changed: a no is not a script verdict (error)\n'` |
| changed-source | 1 | `'coverage: source digest differs for a\n'` |
| changed-context-data | 1 | `'coverage: context content differs for a no\n'` |
| changed-depth | 1 | `'coverage: mutation configuration differs for a\n'` |
| changed-evaluator | 1 | `'coverage: evaluator version differs for a\n'` |
| changed-parameters | 1 | `'coverage: parameter digest differs for a\n'` |
| unknown-guard | 1 | `'unknown case: NOT-A-CASE\n'` |
| unknown-measure | 1 | `'unknown case: NOT-A-CASE\n'` |
| actual-changed-context | 1 | `'coverage: context content differs for locked-fc01-pascard accept.vesting_claim\n'` |

The lower-bound repro uses the same actual bin3 PasCard UPLC, replaces `NAMED_CONTEXTS['vesting_claim']` only in the probe process, and regenerates purposes, malformed shapes, and mutations. Exact summary:

```text
actual-context-documents-identical false
actual-context-verdicts-identical true
```

The source digest and each actual rendered evaluator argument are recorded. The mutation configuration, evaluator version, and protocol parameter digest are checked. Compiler and UPLC digests may differ. Identical documents still exit 0, stdout `[]\n`, stderr `no flips\n`; an explicit `--pair a=different-program` on equal-source documents also succeeds. Ordinary accept→reject and reject→accept controls each exit 1 with one reported verdict flip.

### R5: reused work directories

For both `measure_case` and `compile_one`, I seeded every requested output with a valid old unit script and invoked a compiler whose only action is exit 0. Exact measurements and guard results:

```text
stale-ordinary-measure {"remaining_outputs": [], "result": [{"cpu": null, "diagnostic": "compiler exited 0 without writing the output", "error": "compile", "returncode": 0, "status": "error", "uplc_sha256": null, "verdict": "error"}]}
stale-ordinary-guard {"remaining_outputs": [], "result": {"diagnostic": "compiler exited 0 without writing the output", "uplc": null}}
stale-cardalog-source-measure {"remaining_outputs": [], "result": [{"cpu": null, "diagnostic": "compiler exited 0 without writing the output", "error": "compile", "returncode": 0, "status": "error", "uplc_sha256": null, "verdict": "error"}]}
stale-cardalog-source-guard {"remaining_outputs": [], "result": {"diagnostic": "compiler exited 0 without writing the output", "uplc": null}}
```

No old output remains, no UPLC digest is attributed, and no cost or script verdict is fabricated. The integrated repeated runs also exercise successful fresh output production in reused directories, including genuine CardaLog profile cases.

### R6: six purpose seeds

The independent probe checks nested tags, field types, arities, and hash lengths. All six report `errors:[]`. Certifying is `Constr 3 [I 0, Constr 0 [Credential, Constr 1 []]]`; proposing is `Constr 5 [I 0, Constr 0 [I 0, Credential, Constr 6 []]]`. Credentials use `Constr 0 [28-byte Bytes]`. Spending's purpose seed uses a 32-byte out-ref; every purpose TxInfo ID is 32 bytes. Rewarding/voting credentials and minting currency are 28 bytes.

These nested representations agree with the [primary Plutus V3 definitions and constructor indices](https://raw.githubusercontent.com/IntersectMBO/plutus/master/plutus-ledger-api/src/PlutusLedgerApi/V3/Contexts.hs): `TxCertRegStaking` has credential and optional deposit; `ProposalProcedure` has deposit, return credential, and governance action; `InfoAction` is tag 6. Full rendered seeds are in `probes.log` under `purpose-schema-*`.

The locked vesting reference still renders bytes `636f317478` (`c01tx`). It is now explicitly documented as historical/synthetic rather than a ledger-sized TxId. The locked contract source and its literal behavior were preserved, so no measurement was silently rebaselined. This verifies Data shape and hash length; it is not a claim that these synthetic transactions are ledger-admissible transactions.

### R7: the PATH route

```sh
PATH="$B:$PATH" python3 "$P/probes.py"
```

`probes.py` also sets this PATH internally for its two PATH-route checks. For both measurement and guard, the recorded executable, `argv[0]`, and independently hashed binary agree:

| Compiler | Local same-named file | Executed path | Exact SHA-256 |
|---|---|---|---|
| CABOL | 180-byte wrapper exists | `$B/cabol` | `3270ba6387d4985c6f744ddf135b772af8341d6b13bd53fb514bd099f0ddb234` |
| PasCard | absent | `$B/pascard` | `81192f3ac0da5f070adc98b5005241ae799bf4c4b7ad24897c12169d1810b867` |

The recorded paths are absolute in the JSON; the table abbreviates the common directory as `$B`. An unresolved name fails with `FileNotFoundError`, rather than a successful row with an unrelated or null compiler digest.

### Unit tests, real-tree costs, and determinism

```sh
python3 -m unittest discover -s scripts/test/cost
python3 -u "$P/integrated.py" > "$P/integrated.log" 2>&1
```

`integrated.py` runs that unit command once, then each of these commands twice with unchanged arguments and the same output/work paths:

```sh
python3 scripts/cost/measure.py --bindir "$B" --out "$P/measure.json"
python3 scripts/cost/guard.py matrix --bindir "$B" --out "$P/matrix.json"
python3 scripts/cost/guard.py compare "$P/matrix-1.json" "$P/matrix-2.json"
```

Tests: exit 0; **63 tests in 1.325s, OK**, no skips. The incidental `no flips` / `1 flip(s)` text comes from the tests' CLI probes. Both measurement runs and both matrix runs exit 0. Identical-matrix comparison exits 0, stdout `[]\n`, stderr `no flips\n`.

Exact summaries:

```text
BYTE_IDENTICAL measure True
BYTE_IDENTICAL matrix True
MEASURE_COUNTS 186 {'measured': 181, 'excluded': 5} {'reject': 102, 'accept': 79, None: 5}
MATRIX_COUNTS 66 8499 {'measured': 61, 'excluded': 5} {None: 5496, 'check': 1614, 'evaluator': 1389}
AUTHOR_MEASURE_DIFFERENCES []
AUTHOR_MATRIX_ROWS_IDENTICAL True
ROUND1_MEASUREMENT_DIFFERENCES []
ROUND1_MEASURED_MATRIX_DIFFERENCES []
```

All 181 surviving measurement rows match round 1 on CPU, memory, three sizes, verdict/kind, compiler/UPLC/parameter digests, and both fee scores. All 61 measured cases have the same row names and verdict/kind pairs as round 1. The 20 removed guard rows are exactly the former five gaps: 18 factory rows and two compile placeholders. Nothing round 1 established for genuine measured programs was lost.

| Language | CPU | Memory | Text bytes | Flat bytes | Double-CBOR witness bytes | Fee score |
|---|---:|---:|---:|---:|---:|---:|
| CABOL | 25,030,723 | 89,504 | 50,147 | 763 | 769 | 40805.0959283 |
| AdaBasic | 30,938,223 | 117,689 | 74,127 | 1,068 | 1,074 | 56277.3011783 |
| Karda | 31,118,398 | 114,552 | 63,184 | 956 | 962 | 51181.2868958 |
| CardaLog | 40,776,743 | 151,170 | 95,994 | 1,276 | 1,282 | 68070.5121703 |
| PasCard | 55,800,042 | 222,339 | 177,547 | 2,027 | 2,033 | 106304.1433282 |

I recomputed the fee and reference-price score independently with `fractions.Fraction` from the pinned decimal prices. All five match exactly. Compiler hashes match the supplied bin3 executables and UPLC hashes match their fresh outputs. Independently requested Flat bytes have the recorded lengths; the two CBOR byte-string headers add six bytes for these five sizes.

The parameter SHA-256 is `66eb079185333cf62ef1efe26c29efce6f32ef6ef17ae44402f67c42fee1b6a7`. The evaluator is `/nix/store/2wj6ag35y9zwl0ci9kw7lnadlhmpg09b-pluc-0.1.0/bin/pluc`, reports `pluc version 0.2.0`, and hashes to `3e9abb12f8c881f26a7b81e861958710078a6a01118fc8c18dbbc7b7a04d968f`.

Output digests, identical across each pair:

```json
{
  "matrix-1.json": "f95df61ab9b4702af96a3cb46c1da1c226ae636bed062d4e8ab35ef422df8b8f",
  "matrix-2.json": "f95df61ab9b4702af96a3cb46c1da1c226ae636bed062d4e8ab35ef422df8b8f",
  "measure-1.json": "545872463e0b442265b9543a2d146d0b0f80731701bd4dcc44c83f2e5c34c811",
  "measure-2.json": "545872463e0b442265b9543a2d146d0b0f80731701bd4dcc44c83f2e5c34c811"
}
```

### The 13 malformed shapes, including rejection kind

`A` means accept with no rejection kind; `C` means reject/check; `E` means reject/evaluator. Each cell is taken from the fresh real-tree matrix. Each locked case has 118 rows: six purposes, one accepting row, two rejecting rows, 13 named shapes, and 96 mutations.

| Shape | CABOL | AdaBasic | Karda | CardaLog | PasCard |
|---|---|---|---|---|---|
| datum_extra_field | A | C | C | C | C |
| datum_integer | E | E | E | E | C |
| datum_missing_field | E | E | E | E | C |
| datum_tag_1 | C | C | C | C | C |
| maybe_integer | E | E | E | E | C |
| maybe_just_empty | E | E | C | E | C |
| maybe_just_extra | C | C | C | C | C |
| maybe_nothing | C | C | C | C | C |
| maybe_nothing_extra | C | C | C | C | C |
| maybe_tag_2 | C | C | C | C | C |
| reference_extra_field | A | A | A | A | C |
| reference_integer | E | A | A | A | C |
| reference_tag_1 | C | A | A | A | C |

Counts remain CABOL 11/13; AdaBasic, Karda, and CardaLog 10/13; PasCard 13/13. These are the supplied **pre-equalization** binaries. The plan separately requires equalizing strictness before the loop baseline; this review does not certify that unperformed compiler work.

The independent round-1-style traversal also still covers every node through depth 8 in all 22 accepting builders. Each has no missing node, no equal-to-seed mutation, no duplicate rendered mutation, and stable mutation ordering. Deepest actual seed node is depth 7. Evidence: `MUTATIONS-*` in `followup.log`.

## The negative control ruling

Refusing a cross-source comparison is **correct for the cost-loop gate**. The loop is allowed to change compilers, not the protected source contract. Different sources can change verdicts independently of the compiler. `--pair` may explicitly relate case IDs; it must not waive equal source bytes. The historical comparison remains useful as historical strictness evidence, but it is not a valid current gate control.

I independently extracted `locked_declared_record` from `git show 287036620:test/pascard/test_qr_locked_route.ml`, ran the old binary at `$S/../del-pascard/pascard-pre.exe`, and reproduced its seven accepted named shapes. The fresh bin3 locked fixture accepts none. Both matrices generate successfully, but comparison:

```text
without --pair: exit 1; stdout empty; stderr 'the two matrices do not name the same cases\n'
with --pair deleted-pascard=locked-fc01-pascard:
exit 1; stdout empty; stderr 'coverage: source digest differs for deleted-pascard\n'
```

I also compiled the **current identical locked source** with the old binary and with bin3. Both produce UPLC SHA-256 `497e9ed8045c6f5c5df4baff660d53614a800777b18be65e725b87f121ab0bd4`. Their guard matrices compare with exit 0, stdout `[]\n`, stderr `no flips\n`. The author's report is therefore reproduced: that same-source historical pair cannot demonstrate dropped checks, because its generated UPLC is identical.

A valid replacement control uses the actual locked source and actual bin3 baseline, with a deliberately faulty compiler hook that emits `(program 1.1.0 (lam ctx (con unit ())))` for the **same source**. Only the compiler binary and generated UPLC differ; source, case ID, contexts, mutation configuration, evaluator, and parameters match. The source is a genuine accepted PasCard program, and the baseline's accepting row really accepts.

```sh
python3 scripts/cost/guard.py matrix \
  --source test/family/locked_fc01/family_vesting_claim.pascard \
  --binary "$P/compiler-dropped.py" --compiler pascard --language pascard \
  --id locked-fc01-pascard --accepting vesting_claim \
  --rejecting vesting_unsigned --rejecting vesting_early --vesting-fixture \
  --out "$P/negative-real-dropped.json"
python3 scripts/cost/guard.py compare \
  "$P/negative-bin3.json" "$P/negative-real-dropped.json"
```

Generation exits 0. Comparison exits **1**, stderr exactly **`70 flip(s)\n`**. All 70 are real reject→accept verdict changes, including all 13 named malformed shapes. The reverse comparison also exits 1 with `70 flip(s)\n`. Complete reports and commands are in `negative-real-baseline.log` and `negative-real-compare-{forward,reverse}.stdout`.

The first exact forward flip is:

```json
{
  "baseline": "reject",
  "baseline_reject_kind": "check",
  "case_id": "locked-fc01-pascard",
  "change": "verdict",
  "changed": "accept",
  "changed_case_id": "locked-fc01-pascard",
  "changed_reject_kind": null,
  "name": "malformed.datum_extra_field"
}
```

The plan's negative-control sentence should now say:

> Negative control: on identical source bytes and identical guard inputs, compare the baseline compiler with a deliberately faulty compiler that drops checks; the guard must report the resulting verdict flips and exit nonzero. The deleted PasCard route and its historical declared-record source remain historical strictness evidence; a cross-source pair must be refused, and the old binary on the current locked source is not a negative control when it emits identical UPLC.

I have not edited the plan, as only this dossier was authorized for worktree changes.

## New findings with exact required changes

**New findings: none.** No new false-pass or wrong-cost defect was demonstrated under the intended use.

**Remaining required change from R1:** carry the original compile subprocess status from `run_compile` through `compile_one` into the guard's error matrix; do not replace a known exit code with null. Preserve 7 for the reproducer, a signal status when available, and 0 for an exit-0/no-artifact failure. Null is appropriate when no compiler process could be started or no status is available. Keep `status:error`, actionable diagnostics, nonzero matrix CLI exit, empty verdict rows, and comparison refusal. Add a regression that obtains an actual compiler failure through `compile_one`/the matrix CLI and asserts the stored `returncode`; the current tests construct a failure matrix directly and do not detect this loss. No comparator, source-identity rule, cost formula, or public language contract change is required.

The dangerous part of R1 is fixed, but its explicit exit-status preservation requirement is not complete. That is the sole reason for REVISE.

## What you did not check

No compiler rebuild, Dune/OUnit behavior suite, Lean/Lake proof, compiler optimization, strictness equalization, release qualification, or deployment. This was the requested bounded harness/guard re-review.

No independent Plutus-compatible Flat decoder or ledger submission. The round-1 Flat read-back discrepancy remains an unqualified external serialization limit; this round verified byte counts, two CBOR headers, and unchanged outputs, not deployability. The reference-price result remains its documented score rather than a full tiered ledger reference-script fee.

No exhaustive proof that finite contexts/mutations detect every possible dropped check. The plan's unlisted-shape limitation remains. No qualification of another evaluator build, cost model, trace/debug wrapper, or arbitrary diagnostic protocol. The failed internal-timeout exploratory probes are not evidence of an internal timeout: the small diverging term reached PluC's memory limit (classified as experiment error), and the slower term was killed by my 10-second subprocess bound. The successful outer-timeout reproducer is the timeout evidence used above.

An initial scratch-script invocation had an erroneous duplicate `--source` in the historical-control command; its failed setup was excluded. The corrected script was rerun completely and produced the successful evidence reported here. No production tool code was changed to accommodate a probe.
