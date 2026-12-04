verdict: REVISE
reviewer: gpt-6.1-sol (codex CLI)

**F1 — P1: rule 2B still captures free continuation names in a moved body.**
`src/cps/optimize.ml:753` and `src/cps/optimize.ml:709` check only term
variables and term binders. `free_vars_cps` deliberately omits continuation
names. Moving a body beneath a different `TLetCont h` can therefore change
which continuation its `TPrimApp ... h` or `TContApp h` invokes.

Exact probe (`u = TValue VUnit`, program parameters `["ctx"]`):

```ocaml
TLetCont ("h", ["z"], TError "outer rejects",
  TLetCont ("k", ["p"], TPrimApp (PChooseUnit, [u; u], "h"),
    TLetCont ("h", ["q"], THalt u, TContApp ("k", [u]))))
```

Through `Compile.compile_from_cps`, O1 and O2 produce scripts that reject
with the script's error term (fixed pluc exit 6). O3 produces a script that
accepts unit (exit 0, CPU 64,100, memory 500), because `k`'s body calls the
inner accepting `h` after inlining. This defect already exists in the
pre-fix optimizer; the new default exposes it and the new guard misses it.
Evidence: `PROBES/continuation-capture.{input,shrunk}.cps`,
`PROBES/continuation-capture.O{1,2,3}.uplc`, and
`PROBES/cps-values.json` (directory definitions below).

Required change: add scope-correct free-continuation/use-site continuation
binder checks to 2B and decline this rewrite. Retain the distinction between
term and continuation namespaces. Add a value-level regression asserting
reject/check at O1, O2, and O3 for this input.

**F2 — P1: rule 2B's sequential parameter substitution changes arguments.**
`src/cps/optimize.ml:767` checks each substitution against the original body,
but `src/cps/optimize.ml:908` performs them sequentially. A later parameter
substitution can overwrite a free variable introduced by an earlier one.
The new body guard does not catch this: both parameters are removed from its
free-variable set.

Exact probe (program parameter `ctx`, evaluated with `(con bool True)`):

```ocaml
TLetCont ("k", ["x"; "ctx"],
  TIf (TVar "x", TError "true rejects", THalt (TValue VUnit)),
  TContApp ("k", [TVar "ctx"; TValue (VBool false)]))
```

O1/O2 reject/check, exit 6. O3 accepts unit, exit 0, CPU 64,100, memory 500.
Substituting `x := ctx` and then `ctx := false` changes the condition from
the caller's true argument to false. Evidence:
`PROBES/cross-parameter.{input,shrunk}.cps`,
`PROBES/cross-parameter.O{1,2,3}.uplc`, `PROBES/cps-values.json`.
This is an existing O3 path newly selected by default, not a claim that the
new lines introduced sequential substitution.

Required change: keep the existing rewrite's meaning and decline calls
whose argument free variables can be rewritten by another parameter's
substitution. A conservative guard against argument free variables
intersecting the continuation's parameter names is sufficient for this
lane. Add a value-level regression for this cross-parameter case.

**F3 — P1: the new shadow stops discard an outer continuation that remains live.**
`src/cps/optimize.ml:555`, `:576`, `:708`, `:889`, and `:911` stop over an
entire same-named `TLetCont`. The analogous stop in `find_contapp_args` has
the same problem. Production lowering is nonrecursive:
`src/uplc/codegen_textual.ml:284` generates a continuation's definition
using the incoming environment and binds its name only for the rest at
`:300`. Thus a reference in an inner same-named continuation's definition
can still refer to the outer continuation.

Exact probe (`u = TValue VUnit`, program parameters `["ctx"]`):

```ocaml
TLetCont ("k", ["x"], TVar "x",
  TLetCont ("k", ["q"], TPrimApp (PChooseUnit, [u; u], "k"),
    TContApp ("k", [u])))
```

O1/O2 compile and accept unit, exit 0. With the exact pre-fix CPS optimizer
interpreted from `dfeeb37fa^`, the resulting script also accepts. HEAD O3
returns no artifact:

```text
error: [BE-CPS-WF] Free continuation in CPS (compiler bug): k
```

The outer identity is dropped after its live primitive-continuation use is
missed; the remaining inner application then becomes a free jump. This is
a regression introduced by the purported decline-only fix. Evidence:
`PROBES/nonrecursive-shadow.{input,shrunk}.cps`,
`PROBES/cps-compile.log`, `PROBES/cps-values.json`.

Required change: make count/find/path/replace helpers agree with production
nonrecursive scope. At a same-named inner `TLetCont`, continue visiting its
definition under the outer continuation binding; stop only in its rest.
Alternatively, conservatively decline outer elimination/inlining when this
scope cannot be established. Add a regression that compiles and evaluates
this input at O1/O2/O3, while keeping the existing shadow regressions.

**F4 — P2: the class-(a) parity update also re-pins diagnostic expectations.**
`test/family/language_sample_parity.json:662` replaces four exact
`BE-UPLC-STRUCT-W` warnings with two different warnings. For example, the
pre-opt nesting warning changes from 57 to 52, the builtin count from 64 to
57, and both post-opt warnings disappear. The PasCard and AdaBasic stderr
expectations at `:284` and `:419` also change structural diagnostics.
These changes go beyond removing the O3 statistics note authorized by C16.

The structured diff contains 13 changed leaves: four artifact lengths,
four artifact hashes, two size-bearing stdout strings, and these three
stderr diagnostic strings. Evidence: `PROBES/json-pin-diff.json` and
`PROBES/diagnostic-pins.diff`. No verdict or error-code leaf changed.

The earlier controller note authorizes regenerating stale parity pins;
it does not establish the requested review claim that no diagnostic
expectation was re-pinned. Under this review's explicit restriction, these
three strings cannot be certified as class-(a) byte/hash/size/cost pins.

Required change: preserve diagnostic expectations in a separate O1
fidelity probe, keeping the default-O3 artifact identity probe separate, as
with the other ruling-25 splits. Remove the structural-diagnostic re-pins
from the class-(a) change set. Record any independently stale O1 diagnostic
pin rather than silently updating it. C16's O3 statistics-note removal
remains authorized.

**F5 — P3: qualify the new documentation's evidence claims.**
`USAGE.md:82` says successful compiles are silent without limiting that
statement to the removal of the O3 statistics note. Even the successful
default CABOL map compile writes `Wrote ...` messages on stderr
(`PROBES/cli-levels.json`). Explicit O1 compiles still print
`CPS optimizations: ...`; the O1/O2 printing remains at
`src/cps/optimize.ml:940` and `:504`. The independent locked-fixture O1
runs saved that stderr in `PROBES/*-O1.stderr`.

`lode/DEBT.md:1055` calls the timing sweep's results identical "verdicts."
`time_examples.py` records compiler exit statuses, elapsed time, and output
size; it never evaluates the programs. Recomputing its TSV gives 253 files,
506 rows, zero differing compiler exits, 23 failing files including CU-229,
and 22 excluding it. The time totals excluding CU-229 are correctly rounded
from 81.1 and 638.1 seconds. Evidence: `PROBES/latency-audit.json` and the
author's `example-times.tsv` / `time_examples.py`.

Required change: say successful default/O3 compiles omit optimizer
statistics; say compilation exit statuses match in the timing sweep, and
make the inclusion of CU-229 in the failure count explicit. Do not present
this timing experiment as a runtime-verdict comparison. The approved
compile-latency follow-up is not a blocker or an optimization request.

**Exact change list for the next round**

1. Add the continuation-capture guard and regression in F1, declining unsafe
   inlining.
2. Add the cross-parameter-substitution guard and regression in F2, declining
   unsafe inlining.
3. Correct the nonrecursive shadow handling described in F3, consistently
   across all six traversal/rewrite helpers; retain all five current shrink
   regressions and add the new value-level scope regression.
4. Separate the three structural-warning diagnostic expectations from the
   O3 artifact pins as described in F4. Keep C16's statistics removal.
5. Make the two documentation qualifications in F5. Recheck the focused
   shrink regressions and fixture/rewarding value checks on the repaired
   candidate. This review does not authorize other language-contract changes.

**What I checked**

Scope: branch `family/default-o3`, exact range
`965e9d0d7..15051558fba03561020a86268dd58d4335bda1bc`, 330 changed files.
Git reports 14 commits in that range, rather than the prompt's count of 15;
the endpoints, not the count, defined this review. Author provenance:
`8818344f5` by grok-4.7; subsequent lane commits by muse, as assigned by the
user. Rulings 6, 25, and 26 were read from
`git show 9f8841658:lode/language-family/cost-autoresearch-2026-10-13/PLAN.md`,
including the integration-only source-map and latency decisions. I read the
three work orders, implementer reports, relevant source/test diffs, and the
supporting logs. No builds, dune, lake, compiler-source edits, or commits.
Only this dossier and probe files were written.

For the paths below:

```sh
ROOT=/Users/angerman/Projects/zw3rk/cabol-default-o3
TAKEOVER=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
PROBES="$TAKEOVER/codex/eq/o3-probes"
BIN="$TAKEOVER/bin-default-o3"
AUTHOR="$TAKEOVER/muse/default-o3"
PLUC=/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc
cd "$ROOT"
```

Every evaluator invocation used that full PLUC path. Supplied native
compiler hashes match the corresponding existing `_build/default` native
executables for all five languages; hashes are retained in
`PROBES/review-provenance.json`.

- **FC03 at value level:** `python3 -B "$PROBES/run-cps.py"` and
  `python3 -B "$PROBES/evaluate-probes.py"`, exit 0. Used the prebuilt HEAD
  bytecode libraries through `Fc03_fixture_plan.make_fixture/build`,
  `Fc03_fixture_cps.build_program/make_input/config`, and the real
  `Compile.compile_from_cps` seam. The fixture bridge has no corresponding
  public source CLI route, so these are library-level compiles, not claims
  that the five CLI binaries expose that fixture-only API. No in-tree
  reference evaluator was used. Both exact rejected fixtures (:5 and :11,
  zero-based OUnit indexes) reject/check at O1/O2/O3; the accepting paired
  fixture accepts at all three levels. The two rejected inputs are
  required `[a;b]`, actual `[x;a;x;b;b]`, threshold 3, and required `[a;b]`,
  actual `[a;c]`, threshold 2.
- **Pre-fix discrimination:** interpreted the exact optimizer source from
  `git show dfeeb37fa^:src/cps/optimize.ml` in a probe module, without
  rebuilding. All five newly added shrink regression assertions fail with
  that module and pass with HEAD. Passing the pre-fix optimized FC03 CPS
  through current backend O0 (to avoid running shrink again) produces two
  accepting scripts; fixed HEAD O3 produces rejecting scripts. This isolates
  the reported defect at value level. It is not an exact pre-fix full-native
  compiler build: subsequent UPLC optimization is deliberately off in that
  isolation. An exact `965e9d0d7` base executable was not available or built;
  the older f29679a4a-era copies were not treated as an exact base.
- **Locked matrix:** ran `python3 -B scripts/cost/guard.py matrix` with
  `--pluc "$PLUC" --bindir "$BIN"`, all five `--case locked-fc01-LANGUAGE`
  selections, `--out "$PROBES/locked-matrix.json"`, and
  `--work "$PROBES/locked-build"`. Exit 0: five matrices of 118 rows,
  each 48 accept / 70 reject, every rejection `check`. The harness's `equal`
  command against `locked-fc01-pascard` exits 0, no differing rows.
- **Default accepting/rejecting spots:**
  `python3 -B "$PROBES/locked-spotcheck.py"`, exit 0. All five compilers at
  default and explicit O1 accept `vesting_claim`, reject/check
  `vesting_unsigned`, and reject/check `vesting_early`: 30 evaluations.
  Results and compiler stderr are retained in `locked-spots.json` and
  `locked-spotcheck.log`.
- **Rewarding and level flags:**
  `python3 -B "$PROBES/runtime-checks.py"`, exit 0. The script records the
  exact guard `matrix` and `expect` commands, with the supplied compiler
  directory and full evaluator path. All five declared rewarding accepts
  pass. It also compiles every locked fixture at default, O3, O0, and
  `--no-optimize`: default bytes equal O3, and no-optimize bytes equal O0
  in all five. No O3 statistics note is emitted. See `runtime-checks.log`,
  `cli-levels.json`, and `rewarding-matrix.json`.
- **O3 source maps:** independently compiled all five locked fixtures with
  maps using the supplied CLIs. The repository's
  `Source_map_v3.validate_generated_text` accepts each map as nonempty V3
  against the emitted UPLC; mapped source paths match the fixture. Measured
  name counts are CABOL 120, AdaBasic 108, Karda 104, PasCard 108, CardaLog
  119 (`check-maps.ml` / `check-maps.log`). Interpreted a probe copy of the
  actual new coverage test against the prebuilt libraries, changing only
  its project-root discovery for the interpreter: 5/5 pass. A second copy
  changes only CABOL's threshold to 121: exit 1, exactly one failure,
  `cabol O3 names 120 below pinned 121`. See `coverage-original.log` and
  `coverage-negative.log`; test assertions were not weakened.
- **C16:** the optimizer diff removes the O3 `eprintf` and returns the same
  optimized body; O1/O2 branches retain their existing statistics. Default
  CLI probes confirm removal. The unchanged CardaLog profile assertion
  passes in author `c16-profile.log` (10/10).

The class-(a) sample covered more than ten pin sites, including:

| Sample | Inspection / outcome |
|---|---|
| AdaBasic optflag default | O1 comparison becomes O3; invalid/missing-level diagnostics unchanged |
| CardaLog optflag default | Same default-only comparison change |
| Karda optflag default | Same default-only comparison change |
| PasCard optflag default | Same default-only comparison change |
| CardaLog B05 fixture baseline | Effective default level O1 to O3; residual/map expectations unchanged |
| AdaBasic FC03 cost | CPU 35,286,867 to 26,402,720; memory 145,863 to 91,760; ceilings retained |
| Karda public fingerprints | Baseline and mutant hashes move; semantic mutation assertions retained |
| AdaBasic B05 identities | Six pretty/compact MD5 pins move; coordinate assertions use O1 unchanged |
| PasCard vault retained artifact | Fingerprint and pretty/compact/map byte lengths move; mapped-site pins use O1 unchanged |
| PasCard vault flat/cost | Flat 1,920 to 1,241 plus hash and exact Claim/Cancel execution units; verdict/ceiling assertions retained |
| Parameter golden | `fee_guard_applied.uplc` regenerated; author reports 21/21 check pass |
| Ordinary UPLC goldens | Ten freshly compiled samples independently byte-identical to HEAD goldens |
| Family cell evidence | Recursive JSON comparison: 1,269 artifact-digest leaves and 46 artifact-byte leaves only; zero observed/semantic/input changes |
| Parity inventory | Eight length/hash leaves and two size-bearing stdout leaves; three diagnostic re-pins are F4 |

The ten independently reproduced goldens are `always_accept`,
`assert_has_value_test`, `bytestring_eq_test`, `datum_constr_test`,
`hash_preimage`, `many_vars`, `nft-mint`, `pic_edit_test`, `simple`, and
`test_simple_accept`. Commands match `scripts/check_golden_uplc.sh`:
`"$BIN/cabol" compile -I copybooks -o PROBE_OUTPUT SOURCE`.
See `golden-samples.json` and `runtime-checks.log`. The author regeneration
logs show the existing golden command updated 96 files (97 sourced goldens
pass, 18 sourceless skips), the R4-P0 golden command was used, and
`update_all_sourcemaps.sh --examples-only` updated 83/83 pairs, followed by
`make test-example-sourcemaps` passing 83 pairs. I did not rerun regeneration
commands because they build or write outside the permitted review outputs.

Class-(b) checks retain their expectations and request O1 explicitly:
`test_backend.ml`'s BE-OPT-FORCE case uses the new optional config-level
argument (not an explicit request that would bypass the force rule),
`test_karda.ml`'s four growth builders use their `_with` APIs, and
`test_fc01_residual.ml`'s builtin-shape check requests O1.

I checked all C1–C15 fidelity edits against the diff: C1 CPS producer seams;
C2 Karda audit plan; C3 AdaBasic R4P1A; C4 CALL parameter shape; C5 operand
origins; C6/C7 AdaBasic FC05 residual/CLI; C8 CardaLog tooling and plan;
C9 CardaLog OX-H11; C10 PasCard OX-E10; C11 PasCard threshold; C12 AdaBasic
FC01 live; C13 both vault suites; C14 AdaBasic B05 coordinates; C15 constant
provenance. They add O1 requests or separate O1 fidelity artifacts while
retaining the original shape/map expectations. Existing O3 artifact
identity assertions remain separately checked where mixed with fidelity.
No source-map golden expectation under `test/golden` changed. Published
example UPLC/maps changed under the explicit C17 regeneration ruling.

**Evidence reused and limits**

Author `full-suite-muse.log` / `suite-exits-muse.txt`: registration exits 2
and dune-test exits 1; the other listed stages exit 0. Nine surviving base
signatures are present (six CPS producer seams, flagship-envelope:5,
lsp_compile_helper:5, test_blaster_theorem_keywords:2). The run also had
`user data:4` with a subprocess-lifecycle error; `rerun-userdata.log` passes
6/6 at the same HEAD. I inspected these logs; I did not rerun the full
suite under the no-build rule.

Author route-sweep JSON has 775 HOLD rows, 155 per language, no IMPROVE or
REGRESS. Its fields describe route/compile status, not evaluator verdicts;
I did not reinterpret HOLD as runtime acceptance. This evidence does not
cover the three discriminating CPS inputs above. The independent fixed-
evaluator fixture and rewarding checks supply runtime evidence for those
named routes.

Midnight: no changed path matching Midnight or `*.compact`, no locked-fixture
source changes, and no optimization-level reference in `src/midnight/**` or
the Midnight product modules. The LSP edit is a comment describing its
existing O1 preview. Author results show no new Midnight failure; the known
LSP Midnight preview failure remains recorded. I did not build or execute
a fresh Midnight toolchain.

`git diff --check 965e9d0d7..HEAD` passes. The latency numbers and the O3
name thresholds reproduce their supporting measurements. Acceptance is
blocked by F1–F3's demonstrated compiler behavior, with the pin/documentation
corrections listed above also required for the stated review contract.
