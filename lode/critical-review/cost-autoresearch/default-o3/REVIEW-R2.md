verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

**Findings**

The three exact round-1 inputs now behave correctly. F2, the F4 probe
split, and both F5 documentation qualifications are accepted. Two related
capture/scope paths remain in the requested F1/F3 seam. These are remaining
O3 defects, not claims that the five repair commits introduced them.
Previously accepted points are not reopened.

**F1-R2 — P1: call arguments can still capture continuation names when
substituted into the continuation body.**

`src/cps/optimize.ml:901` checks continuation capture when `cont_body`
moves to the call site. The opposite movement, argument substitution into
`cont_body`, still checks only term names through `substitution_is_safe`
at `:150` and `:906`. A free continuation in an argument can become bound
by a different same-named continuation inside that body.

Exact probe (`u = TValue VUnit`, program parameters `["ctx"]`, applied
to unit):

```ocaml
TLetCont ("h", ["z"], TError "outer rejects",
  TLetCont ("k", ["p"],
    TLetCont ("h", ["q"], THalt u, TVar "p"),
    TContApp ("k", [TPrimApp (PChooseUnit, [u; u], "h")])))
```

O1/O2 reject/check with fixed pluc exit 6. O3 accepts unit, exit 0,
CPU 64,100, memory 500. The argument originally invokes the outer
rejecting `h`; substitution puts it under the inner accepting `h`.
`args_avoid_params` passes because the argument has no free term variables;
the new continuation guard passes because the continuation body's `h`
is locally bound. Thus neither guard checks the missing direction.

Two variations reproduce the same O1/O2 reject versus O3 accept:
renamed continuations with a three-parameter continuation, and a
lambda-valued argument whose body invokes the free continuation. The
lambda case shows the defect also with a function value as the argument.
Disabling only CPS shrink restores O3 reject/check in all three.

Evidence: `PROBES/scope-survey-{arg,arg3,lambda-arg}.input.cps`, their
`.shrunk.cps` and `.O{1,2,3}.uplc` files,
`scope-survey-values.json`, and `scope-survey-shrink-off/values.json`.

**F3-R2 — P1: use counters miss a live outer continuation in a `TApp`
function child.**

Both counters still match `TApp (_, args)` at
`src/cps/optimize.ml:559` and `:581`. They omit the function child,
although the find/path/rewrite helpers visit it. Consequently the corrected
same-name definition traversal is never reached through this AST position.
Rule 2A at `:957` sees zero primitive uses and removes a live outer identity.

Exact probe (same `u`, parameters and unit application):

```ocaml
TLetCont ("k", ["x"], TVar "x",
  TApp (
    TLetCont ("k", ["q"],
      TPrimApp (PChooseUnit,
        [u; TApp (TValue (VBuiltin "lambda"), [TVar "ignored"; u])],
        "k"),
      TContApp ("k", [u])),
    [u]))
```

O1/O2 compile and accept unit, exit 0, CPU 253,562, memory 1,304.
O3 emits no artifact:

```text
error: [BE-CODEGEN] Unbound continuation: k
```

The primitive use in the inner same-named definition refers to the outer
`k`, as in F3. A simpler function-position primitive variation gives
`[BE-CPS-WF] Free continuation in CPS (compiler bug): k`. Disabling only
CPS shrink restores compile-and-accept at O3 for both variations.
This is a remaining path through the F3 helpers, not a request for a
broader optimizer redesign.

Evidence: `PROBES/scope-survey-head-prim{,-shadow}.input.cps`, their
shrunk CPS and O1/O2 UPLC, `scope-survey-compile.log`,
`scope-survey-values.json`, and `scope-survey-shrink-off/`.

**Exact change list**

1. Extend rule 2B's decline-only capture check to free continuation names
   in arguments substituted into `cont_body`. Respect separate namespaces,
   term-variable shadowing at substitution sites, and nonrecursive
   `TLetCont` scope. Add value-level regressions for the three F1-R2
   probes above: reject/check at O1/O2/O3. Retain the existing guards.
2. Make both continuation-use counters visit the `TApp` function child,
   consistently with the find/path/rewrite helpers. Add value-level
   regressions for the two F3-R2 probes: compile-and-accept at O1/O2/O3.
   Retain the six corrected same-name cases and all existing regressions.

Recheck the affected regressions and the existing fixture/rewarding checks
after those repairs. No additional pin or documentation change is required
by this review. The report's unsupported O1-drift attribution is corrected
below; it is not evidence of a lane regression.

**What I checked**

Scope: branch `family/default-o3`, exact range
`7b007a518..4c22f2244fe182d33842fa3f0a07ccaced8c20ea`;
HEAD is also recorded in `PROBES/provenance.json`. The reviewed
commits are `332fdf10c`, `3b6988e8d`, `254502791`, `60b4cf52c`, and
`4c22f2244`. Six changed files. Implementer: muse. I read the round-1
dossier, exact repair diff, Final report 3, and named supporting logs.
The independent scope spot-check was delegated within this reviewer session;
the concrete inputs and results are retained with the other probes.
No compiler build, dune, lake, source/test edits, or commits were performed.
Only this dossier and permitted probe files were written.

Path definitions used by the commands below:

```sh
ROOT=/Users/angerman/Projects/zw3rk/cabol-default-o3
TAKEOVER=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
PROBES="$TAKEOVER/codex/eq/o3-probes/r2"
BIN="$TAKEOVER/bin-default-o3-r2"
BASE="$TAKEOVER/muse/guard-flags-merge-fix/integration-bin"
AUTHOR="$TAKEOVER/muse/default-o3-fix3"
PLUC=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
cd "$ROOT"
```

All evaluations used that full PLUC path. All five supplied native
executables match their corresponding existing `_build/default` files;
native and used CPS/UPLC/backend bytecode hashes are recorded in
`PROBES/provenance.json`. CPS probes use the existing bytecode libraries,
the real `Compile.compile_from_cps` seam, and the FC03 configuration/input
bridge. These are library-level inputs, not public source CLI programs.

- **Exact round-1 inputs and FC03:** copied the original `run-cps.py`,
  `evaluate-probes.py`, command file and OCaml probe into `PROBES` without
  altering their logic. Ran `python3 -B "$PROBES/run-cps.py"` and
  `python3 -B "$PROBES/evaluate-probes.py"`, both exit 0. F1 and F2 now
  reject/check at O1/O2/O3; F3 compiles and accepts at all three levels.
  The two FC03 rejected fixtures still reject/check and the paired
  accepting fixture accepts at all three levels: 18 current evaluations.
  The original embedded pre-fix module remains only for the original
  comparison probes. The five earlier shrink assertions report
  `before=false after=true`. See `cps-compile.log` and `cps-values.json`.
- **Requested variations:** `python3 -B "$PROBES/run-variations.py"`
  and `python3 -B "$PROBES/evaluate-variations.py"`, both exit 0.
  Ten variants, 30 evaluations: F1 four variants and F2/F3 three each.
  They cover another continuation name, three parameters, and nested
  same-named continuations in definitions/rests. F1/F2 all reject/check;
  F3 all compile-and-accept at O1/O2/O3. Definitions and shrunk terms are
  retained in `f[123]-*.{input,shrunk}.cps`; outcomes are in
  `variations-values.json`.
- **Remaining paths:** `python3 -B "$PROBES/scope-survey.py"`, exit 0
  as a recording driver: 13 evaluations plus the two recorded O3
  no-artifact outcomes described above. `python3 -B
  "$PROBES/shrink-isolation.py"`, exit 0: with
  `CABOL_DEBUG_CPS_DISABLE=shrink`, all five produce the expected O3
  artifacts/verdicts. This isolates the remaining behavior to shrink.
- **Prefail/postfix evidence:** inspected all six author
  `f{1,2,3}-{prefail,postfix}.log` files. The exact new assertions fail
  before each repair at O3: F1/F2 wrongly accept, F3 reports unbound `k`.
  The corresponding post-fix runs pass 19/19, 20/20 and 21/21. The
  existing five shrink regressions remain unchanged in the test diff.
  Author `rerun-cps.log`, `rerun-evaluate.log`, and
  `cps-values-rerun.json` agree with the independently rerun exact inputs.
- **Guard/survey inspection:** F1/F2 additions are conjunctions that
  decline rewrites; they do not implement a new substitution or lowering
  rule. All six F3 same-name cases now visit definitions and skip rests,
  agreeing with `src/uplc/codegen_textual.ml:284`. The blanket survey claim
  does not establish closure because of the two paths above. Outside
  shrink, spot-checked CPS term substitution/binder handling and the
  UPLC exact-name substitution guards, single-argument beta reduction,
  and CSE free-variable filtering/let construction. No further analogous
  defect was established in that bounded spot-check.

**F4 accepted; no O1 artifact drift reproduced against the base proxy.**

The JSON adds three distinct `*-human-source-o1` probes with explicit
`-O 1`, separate from the original default-O3 artifact probes. The
original probes are unchanged by the round-2 repair. `python3 -B
"$PROBES/parity-fidelity.py"`, exit 0, directly runs the supplied native
CLIs without dune: stdout, stderr, artifact lengths and SHA-256 match
for all six O1/default probe executions. See `parity-fidelity.json`.

`python3 -B "$PROBES/o1-compare.py"`, exit 0, compares explicit O1
UPLC from HEAD and the supplied integration build of `9f8841658`.
The optimizer files are unchanged between `965e9d0d7` and `9f8841658`;
the sampled sources are unchanged. This is the user-authorized base
proxy, not an exact executable built at `965e9d0d7`.

| Source | Base O1 bytes | HEAD O1 bytes | SHA-256 comparison |
|---|---:|---:|---|
| Locked CABOL | 142146 | 142146 | identical |
| Locked PasCard | 178894 | 178894 | identical |
| Locked AdaBasic | 184604 | 184604 | identical |
| Locked Karda | 164000 | 164000 | identical |
| Locked CardaLog | 164950 | 164950 | identical |
| PasCard parity source | 226982 | 226982 | identical |
| AdaBasic parity source | 30874 | 30874 | identical |
| Karda parity source | 24895 | 24895 | identical |

`test/contracts/always_accept.cabol`, `test/contracts/simple.cabol`, and
`examples/complex/hash_preimage.cabol` are also byte-identical at O1
(47301, 48967, and 101138 bytes).
Commands and hashes are in `o1-artifact-comparison.json`.

The three live O1 parity artifacts therefore already match the base
proxy, despite differing from the stored `965e9d0d7` JSON pins. No
lane-induced O1 drift was observed on these eleven sources. Final report
3's attribution to the lane's earlier O1 substitution changes is not
supported by this comparison. O1 indeed does not run shrink. This is a
bounded artifact comparison, not a universal O1-equivalence proof.

For completeness, evaluated both base and HEAD O1 locked artifacts with
the authentic fixture matrix: five languages, 118 contexts each on each
build, 1,180 evaluations. Every case has 48 accepts and 70 reject/check
results. `guard.compare_matrices` reports zero verdict or rejection-kind
changes. See `locked-O1-{base,head}-matrix.json` and
`o1-verdict-diff.json`. The same harness, contexts, mutation depth,
parameters and fixed evaluator were used on both sides.

**F5 accepted.** `USAGE.md` now limits the silence claim to omission of
default/O3 optimizer statistics. `lode/DEBT.md` now says compiler exit
statuses match and explicitly includes CU-229 in the 23 failing files
while excluding its timeout from timing totals. It makes no runtime-verdict
claim for that timing sweep. No performance optimization was attempted.

**Suite evidence and limits.** Author `full-suite-muse.log` and
`suite-exits-muse.txt` show registration exit 2 and dune-test exit 1;
all other recorded stages exit 0. The nine unique OUnit failures are
exactly six `CPS producer seams` cases (:0, :1, :10–:13),
`flagship-envelope:5`, `lsp_compile_helper:5`, and
`test_blaster_theorem_keywords:2`. All occur in the existing
`lode/language-family/residual-closure-2026-10-05/base-test-failures.txt`.
Compared with the previous lane run, no signature was added and the
previous `user data:4` lifecycle failure is absent. Registration is the
same two inventory failures, including `95 != 78`; the integration fix
is `c0f0625ec030973dffe91664c3aa6e39f6b6147d`, which records the 17 later
registrations. See `suite-audit.json`.

The author wrapper explicitly skipped `compile-examples`; I do not call
this a fresh complete `make test` run. Fixture-matrix and rewarding-accept
stages are recorded passing; the independent FC03 and O1 checks above
provide additional value-level evidence. I did not rerun a full suite
under the no-build rule. `git diff --check 7b007a518..HEAD` passes.
`python3 -B "$PROBES/verify-evidence.py"` exits 0 and checks the recorded
outcomes, including both remaining defects; see `verification.json`.
