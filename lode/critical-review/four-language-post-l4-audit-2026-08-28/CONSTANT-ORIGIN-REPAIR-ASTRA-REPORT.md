# Constant producer repair — author handoff for independent review

Status: implemented and focused checks GREEN; independent review and controller integration pending. No publication maps, goldens, metadata, public signatures, or frontend files changed. The rejected map patch `20ae95d73ba0f6b52aab3272ca27a777494d7da6276eb24d27eb8a5c167a9292` remains rejected/unapplied.

Worktree: `/Users/angerman/Projects/zw3rk/cabol-constant-origin-repair-20260908`.
Branch: `controller/constant-origin-repair-20260908`.
Base: `f7c6e047e6c42c86daef2795158a3109ce7a8f8e`.
Repair head: 613428689eac2831b330cae6f639bd5e694a3e41.

## Recoverable commits

- `16a0c618e`: `test(uplc): expose constant occurrence attribution failures` — ten new paired controls and their Dune registration, committed before implementation.
- `613428689`: `fix(uplc): retain constant producer locations through lowering` — the three implementation files below.

No existing tests were edited. The new tests were unchanged between the behavioral RED run and GREEN run. The only earlier test correction fixed an OUnit `assert_bool` call label so the new test compiled; both build logs are retained.

## Change and mechanism

The prior source passed explicit origins to variable leaves but dropped them at constant lowering. The printer then guessed a constant's name/location from a global numeric/string-value table. This linked independent equal-valued source occurrences and generated protocol constants to unrelated declarations. Unlocated constants could instead inherit a later continuation's location. The preserved independent review has the exact rejected cases and source lineage.

The repair is limited to:

1. `src/uplc/codegen_textual.ml`: carry the current CPS origin on generated `Constant` leaves using the existing `Uplc_ast.TLocated`. Builtin or compound value lowering keeps its existing shape. Nested origins retain the existing nearest-origin rule.
2. `src/uplc/span_final_complete.ml`: constants use their occurrence's current provenance. Integer/string names remain literal values. The printer no longer derives a variable identity by equal numeric/string value, same declaration position, or the historical line-16 special case. Unlocated legacy constants inherit structural context without borrowing a variable name. Variable declaration/use lookup is unchanged.
3. `src/uplc/optimize.ml`: constant replacements retain their producer wrappers. Variable replacements still acquire the existing retained-use origin; compound replacements retain their previous unwrapped outer shape and located inner leaves. Existing constant-fold rules inspect through leaf wrappers while preserving original retained operands for identity reductions. All previous arithmetic, comparison, string, bytestring, Data, boolean-branch and identity rules remain the same. A folded result keeps an exact common operand origin when both operands carry the same location; distinct operand locations are not fabricated into a single producer. Any existing enclosing expression `TLocated` remains in force.

No CPS, backend, public `.mli`, Makefile, frontend, map, golden, or qualification changes were needed. The implementation delta is 95 added/100 removed lines across three UPLC files. No general value/name lookup was relocated elsewhere.

## RED → GREEN evidence

All commands ran in the existing Nix-provided environment, with controller scheduling. Dune used `-j 1`; OUnit used the sequential runner. Compiler/test processes had explicit wall-clock bounds.

Initial focused build (after the retained new-test API-label correction):

```text
timeout --kill-after=30s 900s dune build -j 1 test/backend/test_constant_provenance.exe src/cabol.exe
exit 0
```

Behavioral RED, from `test/backend`:

```text
timeout --kill-after=15s 120s ../../_build/default/test/backend/test_constant_provenance.exe -runner sequential
exit 1; 10 tests tried, 10 failures, 0 errors, 0 timeouts
```

The fixture executable-baseline equality assertions passed before the provenance failures. Examples: the literal 5 expected MOVE source line 36 but got IF line 39; the protocol zero retained the wrong variable name; the constant-only comparison used the paragraph fallback. `red-controls.log` preserves all ten failures.

Implementation build:

```text
timeout --kill-after=30s 900s dune build -j 1 test/backend/test_constant_provenance.exe test/backend/test_uplc_provenance.exe src/cabol.exe
exit 0
```

GREEN, same test cwd:

```text
timeout --kill-after=15s 120s ../../_build/default/test/backend/test_constant_provenance.exe -runner sequential
exit 0; 10/10 PASS, 0.19 seconds

timeout --kill-after=15s 120s ../../_build/default/test/backend/test_uplc_provenance.exe -runner sequential
exit 0; 10/10 PASS, 0.01 seconds
```

`git diff --check` passed. The repair worktree is clean after the implementation commit.

## Paired controls

The new test file `test/backend/test_constant_provenance.ml` covers:

- Located integer and string code generation.
- Two equal integer values with independent occurrence locations, in the presence of an equal-valued declaration table; both declaration-table orders must preserve occurrence order and locations and produce no borrowed variable name.
- An unlocated constant with a competing WS declaration, which must keep a literal name and structural fallback.
- Both existing UPLC substitution APIs: producer location must survive a different reference location.
- Identity applications at O0/O1/O2/O3: constant producer preserved, exact serialization equal to the unannotated control.
- All existing constant-fold operation/identity/boolean classes, including division-by-zero non-folding, at O0/O1/O2/O3. Exact text must equal the same optimizer run on the term with locations erased.
- Real static/dynamic array fixtures with independent MOVE and EXPECTED constants of the same numeric value. Emitted `iData` constants must point to MOVE; the distinct comparison constant must retain its separate use.
- Real INSPECT/SEARCH fixtures: literal producers must remain on the exact MOVE lines, never the later continuation condition.
- Real preamble tag checks with a conflicting WS VALUE 0: zeros must have literal names and the entry-paragraph origin, never WS-OVERFLOW-FLAG.
- Real REPLACE fixture: both constant-only comparison operands remain on their MOVE/IF source ownership, never MAIN-LOGIC; the directly authored comparison literal must remain on IF.

The original variable controls also remain green: variable codegen/inheritance, nested and sibling boundaries, text/evaluation transparency, reorder/DCE O0..O3, explicit declaration/use precedence, recursive route behavior, and identity substitution.

## Exact executable invariance

The baseline executable was copied before rebuilding implementation. SHA256:
`09848eedddeffedde49b9ee31311ee62a2399105a462cb0a947aa81bf3fba27c`, identical to the reviewed original CLI.

Command:

```text
timeout --kill-after=30s 900s python3 -B /private/tmp/cabol-completion-20260908/constant-origin-repair-evidence/check-cli-invariance.py
exit 0; PASS 64 exact UPLC comparisons
```

Eight fixtures × four levels (O0/O1/O2/O3) × two layouts (compact/pretty), each run with both copied executables = 128 sequential CLI executions. Every CLI call exited 0 within its 60-second bound. The eight fixtures were always_accept, array_assign_test, array_assign_dynamic_test, inspect_all_test, search_all_test, search_test, size_error_test, and test_replace_directive. All 64 corresponding UPLC files are byte-identical. Source, flags and layout match; output paths use separate scratch directories per executable. This matrix is an executable-invariance diagnostic, not a publication-map regeneration or acceptance.

The source-aware scratch inspection command:

```text
python3 -B /private/tmp/cabol-completion-20260908/constant-origin-repair-evidence/check-repaired-occurrences.py
exit 0
```

It checks original physical positions and generated positions in all 64 repaired maps with the unchanged audit validators. Every old/new generated-coordinate sequence is identical. It retains 136 O1 constant/binder/use records with old/new source tuples and physical source text.

## Corrected occurrence examples

Coordinates below are zero-based Source Map v3. The generated positions are compact O1 and are unchanged between executables. The previous column is the rejected f7 candidate attribution, not the older tracked golden.

| Fixture / generated position | Emitted occurrence | Previous original `(line,column,name)` | Repaired original `(line,column,name)` |
|---|---|---|---|
| array_assign_test 0:2018 | comparison constant 42 | 14:10 EXPECTED | 32:38 `42` (EXPECTED source use) |
| array_assign_test 0:2235 | array `iData 42` | 14:10 EXPECTED | 31:11 `42` (MOVE) |
| array_assign_dynamic_test 0:2042 | comparison constant 99 | 15:10 WS-EXPECTED | 34:43 `99` (WS-EXPECTED source use) |
| array_assign_dynamic_test 0:3802 | array `iData 99` | 15:10 WS-EXPECTED | 33:11 `99` (MOVE) |
| inspect_all_test 0:4954 | array `iData 5` | 38:14 `5` (IF) | 35:11 `5` (MOVE) |
| inspect_all_test 0:5892 | array `iData 11` | 38:14 `11` (IF) | 33:11 `11` (MOVE) |
| test_replace_directive 0:1878 | substituted WS value 12345 | 32:7 `12345` (MAIN-LOGIC) | 35:14 `12345` (WS-TEST-VALUE source use) |
| test_replace_directive 0:1898 | authored RHS literal 12345 | 32:7 `12345` (MAIN-LOGIC) | 35:30 `12345` (RHS literal) |

The three size_error_test protocol-tag zeros now use literal name `0` at source 29:7 (MAIN), rather than WS-OVERFLOW-FLAG at 15:10. All tested static SEARCH and INSPECT array literals retain their separate MOVE producers. Exact records for these and always_accept are in `repaired-occurrences.json`.

## Evidence inventory and next reviewer boundary

Evidence directory: `/private/tmp/cabol-completion-20260908/constant-origin-repair-evidence/`.

- `red-build.log`, `red-build-corrected.log`, `red-controls.log`.
- `green-build-1.log`, `green-controls-1.log`, `existing-variable-controls.log`.
- `baseline-cabol`, `repaired-cabol` and their SHA256 values in `MANIFEST.json`.
- `check-cli-invariance.py`, `cli-invariance.log`, `cli-invariance.json`; all per-execution stdout/stderr/UPLC/map bytes under `executable-invariance/`.
- `check-repaired-occurrences.py`, `repaired-occurrences.json`.

The independent reviewer must evaluate the source changes, paired controls, constant-substitution behavior, folding transparency, and ownership evidence before integration. This author report is not that review. No full backend/CPS/UPLC suite, full 169-program publication matrix, or public package rebuild was run in this bounded slot. Those remain controller-scheduled checks. No claim is made that every map from every optimization level now has perfect provenance when an expression combines distinct constant producers; the repair deliberately avoids inventing an origin for a newly folded value when it lacks one.

After source review/integration, the controller can prepare a new exact candidate delta and obtain source-aware review and the required publication decision. The original historical map audit must remain unchanged unless a separate bounded reviewed adaptation is approved. The original rejected patch must not be promoted based on these diagnostic results.
