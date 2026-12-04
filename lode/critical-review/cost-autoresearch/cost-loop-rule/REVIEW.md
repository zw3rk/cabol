verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 1, 2026-10-18. Author: controller (claude-opus-5-5).
Reviewed exactly `git diff 42376adaa..1fec0153d` on
`family/cost-loop-program-rule`; HEAD was
`1fec0153d80cad3ded176ae8671c9e13129611d5`. The checkout was initially clean.

**Finding R1 — low severity: Decimal underflow can keep an unchanged or
below-threshold fee** (`scripts/cost/loop.py:1786` and `:1792`).

The language expressions are algebraically equivalent in exact arithmetic:
`drop * 200 >= base` iff `drop >= base * Decimal("0.005")`.
They are not equivalent for every accepted Decimal value in Python's finite
context. Multiplying a tiny positive baseline by a fraction can round the
threshold down, including to zero. `_fee_problem` accepts these finite,
nonnegative fee strings, and the default context does not trap underflow.
The new program predicate has the same problem.

Reproductions through the actual `decide_keep`, using complete raw metrics
and matching row identities, with the default Decimal context:

| Baseline / candidate | Required decision | Base commit | Candidate |
| --- | --- | --- | --- |
| One program: `1E-1000026` / `1E-1000026` | discard: unchanged | discard | keep; names both language and program |
| One program: `2.01E-1000024` / `2E-1000024` | discard: drop is `1/201`, below 0.5% and 2% | discard | keep; names language |
| Program a: `6E-1000025` / `5.9E-1000025`; unchanged same-language ballast `1E-1000019` | discard: program drop is `1/60`, below 2%; language drop is below 0.5% | discard | keep; names program a |

For the unchanged example, both fractional thresholds round to
`0E-1000026`; the zero drop therefore satisfies both new comparisons.
The old language comparison remains false. The other two examples show
that adding only a positive-drop check would not resolve the issue.

Preserve the old language comparison and use a program comparison that
does not round a below-threshold drop into a win, with regression coverage
for the supported numeric domain. Scaling the drop rather than shrinking
the baseline avoids these particular underflow regressions.

These are extreme numeric inputs, not representative pinned-protocol fee
magnitudes. No ordinary-fee failure was found. REVISE concerns the requested
exact-Decimal conformance and unchanged language rule over inputs currently
accepted by this function; it is not a claim of an observed compiler or
on-chain failure.

**What was checked**

- Read all four changed files: `scripts/cost/loop.py`,
  `scripts/test/cost/test_loop.py`, `USAGE.md`, and
  `lode/language-family/cost-autoresearch-2026-10-13/PLAN.md`.
  The module docstring, function docstring, USAGE, and ruling 29 all state
  the intended no-rise AND (language >= 0.5% OR program >= 2%) rule.
- Verified whole-set validation precedes totals and thresholds. The no-rise
  loop completes before either improvement predicate; a later rising row
  vetoes an earlier qualifying win. Missing/extra/duplicate rows, errors,
  missing raw metrics, invalid fees, and fees missing on either side still
  discard before improvement can keep.
- Independently probed exactly 2%, just below/above 2% with decimal fees,
  exactly 0.5%, just below/above 0.5%, fractional baselines, zero baselines,
  zero-to-positive rises, scoreless rejection/exclusion rows, and a win in
  one context of a multi-context case. These ordinary cases passed. A zero
  baseline cannot supply a percentage win. Compared the old and candidate
  decisions for 768 ordinary-fee cases around the language boundary; all
  matched.
- Grepped `reason` consumers in `loop.py` and `scripts/test/cost`; the
  production consumers copy or display it, rather than parse the old
  wording. Checked language/program names together and program-only reasons.
  A real `build_log_row` -> `append_log_row` -> `read_log_rows` -> CLI
  `status --log` round trip preserved the program-only reason and trade-off
  flag, counted the keep, and printed the reason successfully.
- The four added tests discriminate: the large unchanged second program
  prevents the language predicate from masking the 2% boundary. In-memory
  mutations omitting the program path, making either boundary strict,
  lowering the program cutoff to 1.9%, or bypassing the no-rise veto were
  all caught by the repository's `KeepRuleTest` tests.
- Ran exactly
  `PYTHONDONTWRITEBYTECODE=1 python3 -B -m unittest discover -s scripts/test/cost -p test_loop.py`:
  **147 tests passed**, 74.451 seconds, exit 0.
- Ran `PYTHONDONTWRITEBYTECODE=1 python3 -B /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cost-loop-rule-probes/probe_rule.py`:
  **16 independent tests: 13 passed, 3 failed**, exit 1. All three failures
  reproduce R1. The base function was loaded from `git show
  42376adaa:scripts/cost/loop.py`; product files were not changed.
  The same probe run records the five detected mutations.
- Probe source, full results (`probe-results.txt`), reason-consumer search
  (`reason-consumers.txt`), and status fixture (`status-probe.jsonl`) are in
  the supplied probe directory.
- `git diff --check 42376adaa..1fec0153d` passed. Verified the four reviewed
  files still match the candidate commit after testing. No dune, lake,
  compiler build, commit, or product-file modification was performed.
