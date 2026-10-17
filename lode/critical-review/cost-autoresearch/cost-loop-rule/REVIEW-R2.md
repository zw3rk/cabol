verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

Round 2 (narrow), 2026-10-18. Author: controller (claude-opus-5-5).
Reviewed exactly `git diff 1fec0153d..HEAD` on
`family/cost-loop-program-rule`, with HEAD
`4f88bc12f1e7fe0a27540c946b56a76180b935fa`. The checkout was initially clean.
The diff contains `scripts/cost/loop.py`, `scripts/test/cost/test_loop.py`,
and the round-1 dossier. This review covers only R1, the two cutoffs,
large magnitudes/overflow, and test discrimination.

**Finding R1 remains incomplete — low severity: context rounding still
keeps below-threshold fees** (`scripts/cost/loop.py:1788` and `:1794`).

Scaling the drop fixes all three round-1 underflow reproductions, but
does not establish the new comment's claim that no Decimal rounding can
turn a smaller drop into a win. Accepted fees can have more significant
digits than the default context's precision of 28. Language aggregation
at lines 1761–1762 and program subtraction still round before comparison.

Reproductions through the actual `decide_keep`, with matching identities,
complete integer raw metrics, and the unmodified default Decimal context:

| Path | Baseline | Candidate | Unchanged same-language ballast | Required / actual |
| --- | --- | --- | --- | --- |
| Language | `1` | `0.995000000000000000000000000001` | none | discard / keep, `fee improved for cabol` |
| Program | `1` | `0.980000000000000000000000000001` | `100000` | discard / keep, `program fee improved by at least 2% for a/ctx` |

The exact drop fractions are respectively `0.005 - 1E-30` and
`0.02 - 1E-30`, strictly below the required boundaries. A separate
`fractions.Fraction` oracle confirms both expected discards. In the
language example, adding the candidate to the initially zero total
rounds away the final digit; the comparison sees exactly 0.5%. In the
program example, `1 - candidate` rounds to
`0.02000000000000000000000000000`, whose scaled value equals the baseline.
Ballast prevents the language path from masking the program failure.

Both failures also reproduce at large magnitudes without an exception:
scale the language example by `1E+999999`; scale the program example by
`1E+999997` and use unchanged ballast `1E+999999`. These are genuine false
keeps, rather than overflow/setup failures.

Make the predicates and their prerequisite aggregation exact, or otherwise
prevent inexact arithmetic from producing a qualifying win. Add regressions
for these high-precision inputs. The new tiny-fee test discriminates the
original bug, but does not cover this remaining part of R1. This is a
numeric-domain conformance finding, not an observed production compiler or
on-chain failure.

**What was checked**

- Reran all 16 round-1 independent probes through unittest discovery:
  **16 passed**, 0.399 seconds, exit 0. All three R1 underflow examples now
  discard with `no improvement`. The original probe's standalone mutation
  entrypoint uses obsolete expression strings, so discovery runs the
  unchanged reproductions; R2 supplies mutations for the current expressions.
- Exactly 0.5% and exactly 2% keep; values just under discard and just over
  keep for ordinary representable fees. The R2 boundary tables exercise
  18 combinations across ordinary values, exponent +100, and near the upper
  exponent limit. Program probes include unchanged ballast and assert the
  program-only reason. The four high-precision failures above remain.
- Large unchanged `9E+999999` fees and a below-threshold change to
  `8.96E+999999` discard. Default-context overflow probes (a large genuine
  win whose scaled drop overflows, an unchanged fee outside the context's
  exponent range, and unchanged rows whose sum overflows) raise `Overflow`;
  **none returns keep**. An exception is not counted as a returned discard.
  With overflow trapping disabled, the tested unchanged out-of-range fee
  raises `InvalidOperation`; disabling that trap too returns discard.
- In-memory mutations independently restoring either fractional threshold
  are caught by the new tiny-fee regression. Loading the exact pre-fix
  `decide_keep` from `git show 1fec0153d:scripts/cost/loop.py`, with its
  original fraction constants, fails all three new tiny-fee subcases.
  Strict language/program boundaries, a 1.9% program cutoff, and omitting
  the program keep path are also caught by repository `KeepRuleTest`
  assertions. No mutation produced setup errors.
- Ran exactly
  `PYTHONDONTWRITEBYTECODE=1 python3 -B -m unittest discover -s scripts/test/cost -p test_loop.py`:
  **148 tests passed**, 113.285 seconds, exit 0.
- Ran
  `PYTHONDONTWRITEBYTECODE=1 python3 -B -m unittest discover -s /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cost-loop-rule-probes -p probe_rule.py -v`
  for the round-1 rerun, and
  `PYTHONDONTWRITEBYTECODE=1 python3 -B /private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/cost-loop-rule-probes/probe_round2.py`
  for R2: **13 independent tests, 9 passed and 4 failed**, exit 1. All four
  failures are the false keeps documented above. Source and full R2 output
  are `probe_round2.py` and `probe-results-r2.txt` in that probe directory;
  round-1 source/results were preserved.
- `git diff --check 1fec0153d..HEAD` passed. No dune, lake, compiler build,
  commit, or product/test-file modification was performed. Writes were
  limited to this dossier and the authorized probe directory.
