verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)

Author: controller (claude-opus-5-5). Independent review, round 1, 2026-10-18.
Reviewed exactly `git diff a50423328 fdc901294`: `7ba5aaa30`, `77ef9020f`,
`fdc901294`; only `src/common/phase_timings.ml`, its `.mli`, and
`src/uplc/optimize.ml`. Worktree HEAD was `fdc901294aab87ffbc73dc280de4939f6106b83e`.

## Findings

No blocking findings or revision requests within the requested scope. Both
optimizer changes preserve structural output, including locations. The claimed
roughly 474 s to 50 s improvement is reproduced as **user CPU time**; including
system CPU gives 498.20 s to 53.81 s against the supplied instrumented before run.

1. **Fix 1: physical change implies structural change.** In
   `src/uplc/optimize.ml:437-536`, count term constructors, including `TLocated`,
   and treat constant payloads as leaves. Every actual rewrite strictly reduces
   that count:
   - Each `folded` operation replaces two applications, a builtin, and two
     operands with a constant and at most one location wrapper. Its common-origin
     rule is unchanged, even with nested or different operand locations.
   - All six identity reductions recurse into a proper operand subtree.
   - The `IfThenElse` arm replaces the whole conditional with `Force` of its
     selected branch, then folds that term. Even though it allocates a new
     `Force`, the conditional constructors, condition, and unselected branch are
     removed, so the result is strictly smaller than the original conditional.
   - `TLocated`, `Lambda`, and `Delay` now return their original node when their
     child is unchanged. Otherwise their child became strictly smaller.
   - Generic `Apply` and `Force` return the original node when all children are
     physically unchanged. Otherwise a child became strictly smaller, so their
     reconstructed term is structurally different and the recursive re-fold
     receives a smaller term.

   Thus, by induction on finite term size, an unchanged result is physically the
   input, and a physically different result has fewer term constructors. There
   is no shape-preserving allocating rewrite left that could spuriously trigger
   the new test. The old structural inequality and new child identity checks
   trigger re-folding in exactly the same cases. No old-only or new-only re-fold
   case exists under this invariant. The arithmetic guards and location rules
   themselves did not change.

2. **Fix 2: the accepted Z patterns are identical.** In
   `src/uplc/optimize.ml:577-607`, each inspected constructor or variable is
   reached through `view`, which removes any number of location wrappers.
   These are precisely the positions inspected by the old pattern after
   `erase_locations`. The pattern has 20 non-location nodes and ends at variables;
   no uninspected payload needs recursive location erasure. Both versions require
   `f=f1=f2`, `x1=x1a=x1b`, `v1=v1a`, `x2=x2a=x2b`, and `v2=v2a`, using the same
   structural name equality. Neither adds binder-distinctness or binding-resolution
   conditions, so shadowing, equal names, distinct uniques with the same spelling,
   and DeBruijn names retain their previous acceptance behavior. Count/replace
   traversal and fresh-name allocation are unchanged.

3. **Timers are default-off.** `with_pass` immediately calls its body when
   `enabled ()` is false (`phase_timings.ml:81-100`); both clocks and formatting /
   emission are inside the enabled branch. `note_size` likewise guards formatting
   and emission. Crucially, the optimizer guards the *call* to `node_count` before
   evaluating its argument (`optimize.ml:843`), so disabling timing skips that
   traversal. Only exact environment value `1` enables instrumentation. The pass
   order and structural fixpoint comparison are unchanged. Disabled timing still
   has dispatch/environment/closure overhead; it performs no timing clock reads
   or timing output work.

4. **Independent output identity passed.** Existing built reference and candidate
   modules produced identical full AST streams, textual UPLC streams, and Z-match
   decisions. Running the candidate with timing enabled produced the same three
   streams again. Downstream optimizer/CSE comparisons use structural terms and
   names, not allocation identity, so retaining unchanged nodes introduces no
   additional output-sensitive distinction there.

5. **The measured hypothesis holds.** Constant folding and Z matching accounted
   for 403.912 s and 48.606 s CPU in the supplied before log. My CU-132 run took
   1.395 s and 0.091 s respectively. The removed work is visible in those exact
   passes, while output bytes and the four fixpoint input sizes remain identical.

## What I checked

All new probes and raw results are under:

`/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover/codex/eq/o3perf-r1-probes/`

Call that directory `$PROBES` below. The reference is the supplied
`cost-run/baseline-r2-wt` at `a504233289ac1eb26f003bdd7ab288d39a1ba425`.
The candidate is this worktree. I checked that the candidate's built source
copies of the changed `.ml` files match the reviewed source.

### Direct built-library probes

Commands, all exit 0:

```sh
python3 "$PROBES/run_probes.py" candidate
python3 "$PROBES/run_probes.py" reference
python3 "$PROBES/run_probes.py" timed
python3 "$PROBES/check_timers.py"
python3 "$PROBES/summarize.py"
```

`run_probes.py` invokes `ocaml -noinit` with the already built `.cmo` modules,
Zarith, and Unix; it does not compile the compiler or the harness. Exact interpreter
arguments are retained in `{reference,candidate,timed}.argv.txt`. The probe calls
the real `Cabol_uplc.Optimize.constant_fold`, `is_z_combinator`, and
`optimize_at_level O3`, with no copied optimizer implementation. Timing is unset
for reference/candidate and exactly `1` for timed. No debug pass exclusions were
present. Fresh names are reset before each O3 case in both processes.

Each run passed:

- 20,170 constant-fold cases: every folding opcode, all six identity rules,
  shared/different/nested origins, division guards, nested arithmetic under
  lambdas/delays/forces, constant and folded conditional conditions, and 20,000
  deterministically generated terms. Candidate runs additionally assert that
  physical and structural change agree and each changed result is smaller.
- 2,175 complete O3 cases: the 170 directed cases, 2,000 generated closed
  arithmetic/conditional lambda terms, and five duplicate-Z sharing cases with
  locations inside both combinator halves.
- 1,429,620 Z recognition cases, including all `2^20` location masks with two
  nested wrappers at each selected position; all `6^5` binder assignments over
  six names; every variable position changed to each of those names; and a
  constructor mismatch at each of the 20 pattern positions. All three runs
  accepted 1,118,560 cases and rejected the rest identically.

Byte comparisons passed, including the location-bearing AST serialization
(`Marshal.No_sharing` deliberately removes allocation-sharing differences):

| Stream | Bytes | SHA-256, same in all three runs |
| --- | ---: | --- |
| `outputs.ast` | 2,238,586 | `bcb9cd5d62303d005c2e5576cd14435c73f3140dda8c3cee24c4f4953a665822` |
| `outputs.uplc` | 6,640,623 | `c14dd572ef42a7bb7039c08b27cecaccba15ac821b7e23134e9f3e9fe9e73aa1` |
| `z-matches.bin` | 1,429,620 | `e058f97ebe3fc673d08b281386dd0d44575ed3f46523b1de711601e218302f2a` |

`check_timers.py` tests the built timing module with unset, empty, `0`, `true`,
and `1` values. All disabled values emit zero stderr bytes. Enabled timing emits
the expected pass/size lines. The body runs once, its returned object is preserved,
and its exception object is preserved. Default-off optimizer probes emit no timing
lines. The first two interpreter invocations have an OCaml loader deprecation
warning about `-I +unix`; the runner now supplies it. That warning is independent
of compiler instrumentation. The absence of disabled clock reads and `node_count`
calls was established by control-flow inspection, not a timing threshold test.

### CU-132 measurement

From this worktree, with `set -o pipefail`:

```sh
env CABOL_PHASE_TIMINGS=1 /usr/bin/time -p timeout 900 \
  _build/install/default/bin/cabol compile \
  examples/corpus-idiomatic/cardano-2026-08-29/CU-132-cardano-options-catalyst-milestone/CU-132-cardano-options-catalyst-milestone.cabol \
  -O 3 -o "$PROBES/cu132-review.uplc" \
  2>&1 | tee "$PROBES/cu132-review.log"
```

Exit 0. CPU seconds below; pass values are `Sys.time` deltas summed across rounds.
The before column comes from the author's instrumented-before log
`cu132-O3-passes.log`, not a new baseline run by this reviewer.

| Measurement | Supplied before | Supplied fix2 | Independent fix2 |
| --- | ---: | ---: | ---: |
| `constfold`, all four rounds | 403.912 | 1.498 | 1.395 |
| `zshare` | 48.606 | 0.069 | 0.091 |
| All timed optimizer passes, sum | 465.720 | 16.286 | 17.312 |
| Whole compiler, user CPU | 474.35 | 49.70 | 49.84 |
| Whole compiler, system CPU | 23.85 | 4.10 | 3.97 |

The independent run's wall time was 108.93 s on the loaded host; it is not the
speedup metric. User CPU improves about 9.52x against the supplied before run.
Fixpoint input sizes in all three logs are `991140`, `352326`, `84786`, `84266`.
The uninstrumented reference log separately records 469.73 s user CPU.

The independently emitted CU-132 output is 3,062,144 bytes and matches all three
supplied reference/instrumented-before/fix2 outputs. Shared SHA-256:
`1394223efcaeffcee6ae532f2e883ed9407b0c6a0e7284a932e6fc0e52c0e175`.

### Supplied artifact cross-checks and limits

I independently hashed all 66 `manifest-fix2` UPLC files against the baseline
`measure.json` digests: 66 equal, zero missing/different. Counts: CABOL 10,
AdaBasic 12, Cardalog 15, Karda 15, Pascard 14. This is an audit of supplied
artifacts; the independent fresh equivalence runs are the library probes above.

A non-waiting snapshot of completed corpus index entries found 148 completed
reference and 204 completed candidate entries, with 148 paired successful
compiles, all byte-identical. I did not wait for the author's corpus process or
claim that its complete campaign finished.

The universal equivalence reasoning concerns finite AST values with unchanged
payloads; allocation identity and resource use intentionally differ. The generated
tests support that reasoning and are not presented as exhaustive enumeration of
all UPLC inputs. I did not remeasure the old compiler's long run, rebuild either
compiler, run Dune/Lake, change implementation/tests, or commit. Only this dossier
and files in the designated probe directory were written.
