verdict: ACCEPT
reviewer: gpt-6.1-sol (codex CLI)

Round 2, narrow. Author of the fixes: muse. Reviewed exactly
`git diff 79500a563..1a64eff98`, including commits `3ff197cc7`, `1c64aa0ee`,
and `1a64eff98`. HEAD was `1a64eff98b5bb8dc54b78e81a5f9b87b26468bc9`;
the worktree was initially clean.

Findings

No blocking findings in the requested scope. Round-1 F1, F2, and F3 are
resolved.

**F1 — Resolved: the explicit Nothing rejection survives default compilation.**

Parsed freshly emitted UPLC from `_build/install/default/bin/adabasic`, with
no optimization flag (default O3), for all five manifest fixtures. Each has
one Just comparison and one Nothing comparison on the same shared Maybe-tag
variable. The tag comes from `fstPair` of the single shared Maybe decode.
The Nothing comparison's true branch is an error term; every datum-field
projection lies inside its false branch, inside the Just-accept branch.
This prefix therefore covers every downstream business/redeemer branch.

| Fresh output | Just tests | Nothing tests | Nothing UPLC line | Field projections |
|---|---:|---:|---:|---:|
| fc01-adabasic-claim | 1 | 1 | 34 | 2 |
| fc01-adabasic-port | 1 | 1 | 34 | 2 |
| fc05-adabasic-port | 1 | 1 | 36 | 4 |
| fc06-adabasic-port | 1 | 1 | 35 | 4 |
| fc07-adabasic-port | 1 | 1 | 34 | 1 |

The entire subtree after the last datum-field binder in each fresh output
also matches its original baseline after decoding generated names and
removing their final numeric identifier suffix. This is a structural check,
not a whole-program equivalence proof.

No Nothing predicate was added to an empty-field route. The explicit empty
case in `basic_context_residual.ml:451` uses the unchanged
`guard_spending_datum_constr`. Compiling that guard with arity zero produces
one Just comparison and zero Nothing comparisons. The empty legacy legs
case produces neither comparison. The record route still bypasses the walk
when its field list is empty. The public parser rejects an empty RECORD
with `ABAS-E2101`, so the CONTEXT empty case is defensive. The checked
helper's projecting-callback precondition is documented in its interface.

**F2 — Resolved: both helpers reserve the callback term before temporaries.**

At `residual_sc_fragment.ml:2905` and `:3113`, the exposed field-list name
is computed first, the callback is obtained and validated, and the actual
builder receives that callback with the matching expected owner.
`bind_downstream_name` reserves the exposed binding (`:2954`, `:3157`).
Every other helper binder uses `fresh`; the checked helper's exact-list
validators use that same builder. `builder` reserves free references and
bound names throughout the callback term. Ownership/scope validation and
the standalone Spending gate remain intact.

The four new free/shadowed-name rejection tests pass in the built backend
test executable and require exactly `A4G-E-DUPLICATE-NAME`. All six new tests
also pass when interpreted against the built backend, with their runtime
assertions redirected to the required fixed pluc. Their two successful
binding cases perform nine evaluations: two accepts and seven explicit
check rejections, all as expected.

Independently checked discrimination by interpreting the backend source
from `79500a563`, with its unchanged name-planner source and the current
dependencies: all six tests fail at the expected assertions. The four
collision cases wrongly return success; both binding/evidence cases fail
at the first nested beneficiary-site assertion, before evaluation. No
baseline build was performed. Twelve additional free/shadowed-name probes
cover early and late temporaries in both helpers and both datum/Maybe
exact-list validator names in the checked helper; all return the duplicate
diagnostic.

**F3 — Resolved: callback inventories and nested sites survive in order.**

Both helpers now use the ordinary `finish` composition (`:443`): local
evidence followed by callback evidence, and local generated names followed
by callback generated names. Callback decoded-context metadata inherits
normally; the wrappers explicitly retain their Spending guard and close
ownership at the standalone boundary.

Direct `to_source_map_locs` probes for both helpers retain all eight sites
in nesting order: wrapper, beneficiary, deadline, redeemer, signer,
validity, equality, success. The checked case has 256 evidence entries and
248 generated-use entries; the unchecked case has 240 and 232. Names are
unique, generated-use names match use locations in order, and the outer
field-list binding precedes callback field bindings. The new public
CONTEXT source-map test passes, including all four field binders at their
declaration lines and the redeemer-match/business-leg lines. Its documented
fallback-map limitation is accurate: the direct backend tests, rather than
the route test alone, discriminate the original metadata loss.

What was checked

**Legs extraction and public interface.** Reviewed the moved record,
collector, bind recursion, and wrapper in private
`src/adabasic/residual_sc_datum_binds.ml`. Field selection, positional
indexes, declaration-order nesting, sites, rejection messages, arity 2,
and the no-bind bypass are preserved. Returning errors through the moved
recursion reaches the same outer error conversion. Compared the pre-move
legs source from `79500a563`, interpreted with the built backend, against
the installed current surface for six cases: no fields, keyhash only,
time only, both, reversed leg order, and mixed literal/bound legs. UPLC,
compact UPLC, source map, and fingerprint match exactly in every case.
The built installed-API test case 19 passes its complete textual interface
comparison against the unchanged baseline fixture. This selected test runs
type inference only, with no object/executable generation. The new module
is private; the accidental `datum_bind` export is gone. Legs is 1,365
newline-terminated lines, within the 1,400-line budget.

**Fresh differential table.** Reused the round-1 mutations and accepting
contexts, replacing only the changed-side artifact directory with the
fresh compiler outputs. Baseline remains `cost-run/baseline/measure.work`.
All 339 rows / 678 fresh evaluations agree in verdict and rejection kind;
there are zero evaluation/setup errors in this table. Row totals are 72,
72, 80, 80, and 35 for the five fixtures in the table above. Nothing,
malformed wrappers/envelopes, each datum field's wrong kind, redeemer
shapes, all five non-Spending purposes, context/ScriptInfo shapes, and spent
references retain their round-1 results. Existing short-list builtin faults
remain builtin faults. Full arguments, raw outputs, classifications, costs,
and artifact hashes are recorded in `results.json` and `results.tsv`.

**Other languages and unchanged programs.** Freshly compiled all 66
previously measured manifest programs, using their manifest arguments and
profiles and the built compilers. All 66 compilations succeeded. Exactly
the five named AdaBasic outputs differ from original baseline; all other
61 are byte-identical. This includes every measured CABOL (10), CardaLog
(15), Karda (15), and PasCard (14) program, plus seven unchanged AdaBasic
programs. `compile-results.json` records exact compiler commands and hashes.

Reproduction and evidence

All new probes and generated artifacts are under:

```sh
T=/private/tmp/claude-501/-Users-angerman-Projects-zw3rk-cabol/bbcabe46-94cd-43d2-81e9-ce97af61ae02/scratchpad/takeover
P="$T/codex/eq/costexp-adabasic-r2-probes"
```

Commands run from this worktree, unless noted; all final checks exited 0:

```sh
python3 -B "$P/compile_fresh.py"
python3 -B "$P/probe.py"
python3 -B "$P/uplc_audit.py"

_build/default/test/backend/test_residual_sc_fragment.exe \
  -runner sequential -no-cache-filename -no-output-file \
  -only-test residual_sc_fragment:78 -only-test residual_sc_fragment:79 \
  -only-test residual_sc_fragment:81 -only-test residual_sc_fragment:82
_build/default/test/adabasic/test_adabasic_context_evidence.exe \
  -runner sequential -no-cache-filename -no-output-file
_build/default/test/adabasic/test_adabasic_installed_api.exe \
  -runner sequential -no-cache-filename -no-output-file \
  -only-test adabasic-installed-api:19
git diff --check 79500a563..1a64eff98
```

The three selected test commands used absolute executable paths and ran
with `$P` as cwd. Outcomes: 4 passed / 80 skipped; 1 passed; 1 passed / 33
skipped, respectively. `compile_fresh.py` deliberately requires absent
output files, preventing reuse of stale UPLC.

Interpreted probes ran with a 90-second process timeout, cwd `$P`, and:

```sh
export OCAMLPATH="$PWD/_build/install/default/lib${OCAMLPATH:+:$OCAMLPATH}"
export CAML_LD_LIBRARY_PATH="$PWD/_build/install/default/lib/stublibs${CAML_LD_LIBRARY_PATH:+:$CAML_LD_LIBRARY_PATH}"
# Each invocation's working directory is $P; exports above use the worktree cwd.
ocaml -noinit -noprompt "$P/helper_probe.ml"
ocaml -noinit -noprompt "$P/prefix_discrimination.ml"
ocaml -noinit -noprompt "$P/inventory_probe.ml"
ocaml -noinit -noprompt "$P/legs_move_probe.ml"
```

Corresponding logs are `helper-probe.log`, `prefix-discrimination.log`,
`inventory-probe.log`, and `legs-move-probe.log`. Other evidence:
`uplc-audit.json`, `empty-path-audit.json`, `inventory-checked.json`,
`inventory-unchecked.json`, and `helper-evaluations.jsonl`. An initial helper
probe used the in-tree pretty-printer's incompatible Data-argument syntax;
that parse/setup failure is preserved separately in
`helper-evaluations-first-render-attempt.jsonl`. The corrected probe uses
pluc's Data syntax; no product change was needed.

Every evaluation used only
`/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc`
by full path, with a 20-second timeout. The two backend binding tests were
interpreted with a fixed-pluc adapter because their built executable uses
the in-tree reference evaluator. No dune, lake, project build, commit, or
source/fixture modification was performed. Only this dossier and probe
files were written. No full-suite or renewed cost-saving qualification is
claimed; this verdict covers the six requested round-2 checks.
