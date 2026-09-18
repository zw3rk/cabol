# AdaBasic Stage 0 R7 Slice44 — independent Astra review

**REJECT integration and cherry-pick.** The new direct nested-application and
parameter-selected-callee controls pass. The authentic 80-case semantic matrix
also passes. However, the required complete evaluated graph is still absent.
Valid applications inside ordinary structures are created by consumer queries;
opposite real queries change allocation and exception IDs. The snapshot reports
`evaluation_complete: true` even when an evaluated module application is missing.
The environment binding/event tables still do not drive semantic lookup.

No new wrong consumer polarity was observed in the valid cases reviewed here.
Rejection rests on the concrete graph defect and the unfulfilled graph contract.
The held Slice39 selector remains a separate failing gate. This review authorizes
no integration, test waiver, frontend change, artifact acceptance, qualification,
push, or deployment. All eight original Stage 0 obligations remain open.

## Exact immutable boundary and history

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice44-luna`.
- Branch: `family/adabasic-stage0-r7-slice44-luna`.
- Base: `72c902b928b90af094b3b0fe6c9770df05620064`.
- First red: `6a256602195e1c351362aea21e28c15a7b26b6ec`.
- Corrected red: `3cbe487ff20d6af6c3c2c005c32f461e37643a56`.
- First implementation: `00cb7f8581794872db36ae5340162db6f5a4ffc5`.
- Candidate: `27adeb8011d55a650efa0af8d1fad9037595ea29`.

These four candidate commits are consecutive. The complete diff is three files,
587 insertions and 53 deletions. First red adds the new fixture and only the
named Make target/`.PHONY` entry. Corrected red adds assertions to that fixture.
The implementation changes `lib/virtual_hosts.py` and adds seven lines of query
trace assertions to the new fixture. The last commit changes one capture-owner
argument. No old fixture is edited. The optional graph module was not added.
The final Make target retains the explicit Slice28–44 and virtual-host list,
including Slice39, and has no build prerequisite. The file ACL is respected.
`git diff --check 72c902b..27adeb8` passes. The commits use the configured user
identity and contain no attribution trailers.

Read the supplied global and project instructions, migration goal, locked Phase
8 AdaBasic source and meaning, relevant live status, and the complete Slice43
rejection and Slice44 contract. No applicable `CONTEXT.md` was found. The current
migration goal's Luna/Astra assignment governs this review. This is the isolated
census-tool candidate; its public frontend remains a separate dependency.

## Red, green, source validity, and retained semantics

The exact first red runs **4 tests: 2 failures, no errors**. The failures are the
real nested-owner and parameter-selected-callee assertions. Both live/nonflow
semantic controls already pass at that tip.

The exact corrected red runs **9 tests: 6 failures, no errors**. Its failures
must not all be described as authentic semantic red:

- Three failures inspect real allocation/capture/callee defects: direct nested
  ownership, parameter-selected callee, and distinct callers with one capture.
- Two stop at the explicit `resolution graph has no query entry point` guard.
  These check an absent API. The opposite-order test never constructs its source
  report, and the forged-occurrence test never executes the forged query at red.
  Neither is evidence of a failing resolver behavior at that exact tip.
- One fails because the recursive-alias diagnostic has no reported cycle. Its
  OCaml source is compiler-invalid, so it cannot establish supported behavior.

The seven new implementation-stage assertion lines strengthen the query trace
checks; they do not weaken a prior semantic expectation. Still, there is no
exact-red behavioral query-order or forged-input assertion behind the two API
guards. Import, helper, setup, and runtime errors do not account for the three
valid structural failures.

Candidate Slice44 runs **9/9 green**. Capturing all source strings passed by the
new fixture yields eight unique source files. **Seven compile with `ocamlc` and
their bytecode executables run successfully**. Each valid source has the expected
167/13-byte runtime polarity, a successful fresh report check, and zero
obligations. The eighth is the explicitly diagnostic recursive-module source;
`ocamlc` exits 2. Its report contains an `unresolved-consumer-flow` obligation
with `unsupported-try-handler`. It is excluded from every product claim here.
The new source spellings are unchanged between corrected red and candidate.

The original **80 review sources** were recovered from the retained Slice43
review evidence, without replacing them with similar new fixture sources. They
comprise eight global-alias cases, sixteen parameter-open/source-order cases,
eight builtin aliases, sixteen prior Not_found/captured/renamed cases, eight
E/open-exported-X.E cases, and twenty-four local-open cases. All 80 compile and
run with the original expected 167/13-byte outputs. All 80 have correct consumer
polarity, successful fresh full checking, and zero obligations. Fresh checking
clears both caches, JSON-round-trips and rehashes the report, and invokes the
unchanged helper. No source, location, inventory, or report repair is used.

The exact retained `make test-slice44` runs **135 tests in 97.327 seconds**:
**134 passes, no assertion failures, one error**. The sole error is the held
Slice39 `test_erased_literal_discriminator_and_local_alias_refuse_at_wire`,
`StopIteration` at `fixtures/test_slice39.py:72`. Its
`binding-pattern-pattern` selector is unchanged, unwaived, and not run with the
proposed replacement. Make exits 2. The retained gate includes Slice38's separate
80 identity cases/eight renamed controls, source order, nearer frames, inner
parameters, open/include ownership, wire/provenance/cache, and prior refusal and
cleanup assertions. This is a focused gate, not corpus or integration acceptance.

## P2 — complete evaluation still depends on consumer queries

`pre_evaluate_applications` selects only application rows whose
`module_parent_identity` is `None` (`lib/virtual_hosts.py:2824–2833`).
`materialize_application` visits immediate functor-body module rows but only
recurses for applications and resolves aliases; it does not evaluate ordinary
structure children (`:2721–2759`). Thus it cannot construct the complete graph
before queries.

This valid compiled source is sufficient to expose the first defect:

```ocaml
module Make()=struct exception E end
module R=struct module M=Make() end
module S=struct module M=Make() end
```

The consumer raises `R.M.E` and handles `Stdlib.Not_found`. The compiled runtime
selects ordinary text and the census reports the correct nonflow polarity.
Both R.M and S.M are nevertheless evaluated module applications in the source.
Tracing the exact candidate shows:

| Observation | Application records |
| --- | ---: |
| Return from pre-evaluation | 0 |
| After ordinary consumer analysis, before snapshot | 1 |
| After explicit query `R.M.E` | 1 |
| After subsequent explicit query `S.M.E` | 2 |

The ordinary snapshot omits S.M but declares evaluation complete. With forward
queries, R.M.E is `decl:allocation-1|exception-declaration@21:32` and S.M.E is
`decl:allocation-2|exception-declaration@21:32`. Reversing the real queries swaps
those IDs. The application table and allocation-key mapping also differ. The
two exceptions remain distinct within each run; the finding is unstable
identities and query-dependent evaluation, not a demonstrated wrong exception
equality within one consumer analysis.

A second compiler-valid specimen puts `module Box=struct module M=Inner(X) end`
inside Outer, then applies Outer to A and B as R and S. Pre-evaluation creates
only the two Outer applications. Consumer analysis adds R.Box.M, producing
three records. Querying both inner paths adds S.Box.M, producing four. Opposite
orders, including root A.E before/after the inner queries, change application
IDs and edges. Here the ultimate aliases still resolve correctly to A.E and
`stdlib:Not_found`. A correct alias result does not complete the missing graph.

By contrast, the candidate's original direct Outer.M example has four real
allocations before query entry, and its parameter-selected Call.M example has
six. Neither retains Slice43's bogus root Outer.M/Call.M records in these traces.
Their opposite real query schedules preserve identities and application edges.
This is a useful bounded repair, but ordinary structure nesting remains broken.

Evidence: `ordinary-structures-graph.json`, `nested-structure-graph.json`,
`nested-graph.json`, `parameter-callee-graph.json`, and
`graph-review-results.json`. All seven independent graph specimen sources compile
and execute successfully. The snapshots record actual function call/return
boundaries and table state, rather than inferring evaluation from field names.

## P2 — reported environments are still not the common resolver state

The independent lexical-frame parents remain useful. They are not source-order
environment predecessors. Each lexical frame stores one list of bindings and
one list of events. There is still no persistent environment at each declaration
or capture point. Modules are appended before exceptions (`:1554–1574`): the
valid global-alias control's root declaration positions are **[29, 68, 0]**.

A read-trap probe replaces each lexical environment's binding and event lists
after construction and restores them only when snapshot serialization starts.
Across all seven graph specimens, pre-evaluation, explicit queries and consumer
analysis make **zero reads** from these lists. Their semantic results remain
unchanged. This is causal evidence about those lists; it does not claim that
the useful application/actual tables or lexical-parent map are unused.

Name resolution still scans source module rows for every path segment and
reconstructs visible candidates (`:1136–1285`). Parameter lookup recovers source
functor parameters and chooses slots from application records (`:1080–1134`).
Open lookup scans AST nodes and resolves the path again (`:1618–1641`). Include
and alias exports are reconstructed by `module_export_sources`; exception lookup
scans declarations and traverses those reconstructed exports. They do not consume
the new retained declaration/open/alias/include event edges.

The new materializer does record resolved targets for some application-body
aliases/opens/includes. In the valid `open X; module Arg=X; include Arg` control,
the application record contains positions **[142, 99, 92, 112]**: application,
alias, open, include. Its lexical open/include events have no resolved `target`.
These records are not one evaluated source-order environment. Semantic open and
include lookup still succeeds through the older resolver independently.

`allocation_environments` is created only in `save_resolution_graph`, after
consumer analysis (`:2838–2868`, `:2952–2953`). Parameter names are recovered from
source rows at that time. Direct nested controls still have only an application
event and parameter slots, not the body's exception/declaration bindings.
`module_values` and `functor_values` retain source rows and feed serialization.
Every application whose callee has parameters is also reported as a functor
value (`:2873–2877`), even if its evaluated result is a structure. Root functors
do not store real lexical closure captures. The implementation remains a fresh
set of nested resolver tables per flow analysis plus `_LAST_RESOLUTION_GRAPH`,
not one compilation-local evaluated graph shared by consumer lookups.

The useful allocation improvements are preserved: flat tokens, named/repeated
parameter slots, distinct callers with the same capture, and one caller with
distinct captured functors pass the new controls. The new mixed-slot specimen
really has unit, anonymous, and repeated X binders; it compiles, runs, and selects
the later X=B correctly. The simple Make() trace now resolves its callee once
per flow analysis; Slice43's extra final-sweep resolution is absent in that
control. These bounded results do not prove one evaluation for every callee,
actual, event and environment throughout the graph.

## Query and unresolved-result boundaries

Unlike Slice43's reversed reporting list, `query_paths` invokes
`exception_identity_for_name` in the supplied order before `result`
(`:2947–2951`). Actual call traces confirm opposite schedules, including a root
query before/after inner queries. However, those calls still run the old resolver
and can allocate missing applications. `evaluated_exception_edges` stores their
answers for later reporting; it is not the source used to resolve exceptions.
The trace label `source: evaluated-graph` and unconditional
`evaluation_complete: true` therefore overstate the evidence. The older
`query_order` parameter still reverses only reported `query_rows` after analysis.

The arbitrary `same_path[0]` fallback is removed. The replacement requires an
exact producer node/span bound within an argument span. The candidate forged
producer/offset test returns a fresh empty graph with `unresolved-input`, and
the retained empty-input controls pass. No new authenticated-input bypass was
demonstrated in this bounded review. The module-global last-snapshot interface
and repeated per-consumer reconstruction still do not meet the requested common
compilation-local ownership model.

Unresolved and cycle data remain diagnostics, not common explicit semantic
lookup/export results. The new pre-evaluation alias-cycle pass maps source path
strings to their first segments (`:2799–2823`); it does not follow evaluated
environment edges. `unresolved_results` and `export_cycles` are collected for
serialization. Export traversal still returns empty lists on cycles
(`:1420–1421`, `:1480–1481`); a separate `has_unresolved_exports` check notices
some failures. Moving the string-cycle pass before analysis does not make its
records inputs to those analyses.

The recursive-module test supplies no compiler-valid cyclic product control.
Its unknown consumer result is useful refusal evidence for diagnostic input,
but cannot prove cycle propagation in supported OCaml programs. The valid nested
positive control resolves successfully. The missing requirement is a shared
explicit unresolved/cyclic result consumed by affected lookup/analysis paths,
with a valid supported positive and an appropriate bounded refusal control.

## Locked FC01 and preservation

`make test-locked-fc01-sources` passes all three tests and confirms that all five
source blocks and their manifest still match Phase 8. The AdaBasic locked source
hash is unchanged:
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`.
Its existing public `check` exits **1** at line 2 column 1 with
`ABAS-E2101: TARGET requires a dotted target name`. The accepted 167-byte legacy
positive exits **0**. The public frontend dependency is separate from this
census work. TARGET/USES/VALIDATOR/SPENDING CONTEXT/DIM spellings remain locked.

All **280** tracked candidate files match preflight SHA-256 hashes. Candidate
HEAD, branch, and empty tracked/untracked status are unchanged. The controller
remains at `a5f7fb75ed97e2a65b42079ee5ef4e2e2ec5b635` before this report commit.
The dirty migration ledger and unrelated untracked idiomatic-translation
goal/plan retain their bytes and status. Only this report is committed.

The helper files match the exact base and red archives and were not rebuilt:

| File | SHA-256 |
| --- | --- |
| `bin/ast_inventory.ml` | `d88555557def3ae3faaa83ad94118d822410f92ce73fae74cff6ce6e30d9bac3` |
| `bin/ast_inventory.exe` | `784b4369d06278c74337a7c351fe8bfb8376ce798fe5794e96dec1cd4294dd59` |
| `bin/ast_inventory.cmi` | `2c0c8a51eefdad5ff71cd61c342b4acb97bcb98e7e3f23a10fc9a2f91dde6175` |
| `bin/ast_inventory.cmx` | `46d77424a07dc4f8b0bd98b79ca08cf791f76d78eafe76a21acfb2cf3efe7b07` |
| `bin/ast_inventory.o` | `510a3ecbdb1d0420a5c861377539de40981e1e8d79136059e504f0ebdd26e4c9` |
| Existing public AdaBasic executable | `311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af` |

## Exact bounded successor — Slice45

Preserve Slice44 at `27adeb8011d55a650efa0af8d1fad9037595ea29`. Start one
isolated successor from that exact tip, under this write ACL:

- `lib/virtual_hosts.py`;
- new `lib/resolution_graph.py`, if the evaluated graph is factored out;
- new `fixtures/test_slice45.py`;
- only the new `test-slice45` target and its `.PHONY` entry in `Makefile`, retaining
  the explicit Slice28–45/virtual-host list and no build prerequisite.

No old fixture, inventory/schema/checker, helper source/binary, input bundle,
saved report, frontend, locked source, ledger/status or prior review is in scope.
Any necessary expansion must be frozen by the controller before use.

1. Add behavioral paired red tests through the **existing** `query_paths` API
   for the ordinary R.M/S.M and nested R.Box.M/S.Box.M specimens above. Compile
   and execute valid sources. Assert all real applications exist before any
   consumer/query; opposite and root/inner schedules must preserve exact
   identities and graph edges without completing the graph. Add corresponding
   live/nonflow controls with fresh checking and zero obligations. Do not count
   an absent API or compiler-invalid source as a semantic red.
2. Replace source-row/candidate reconstruction with one compilation-local
   evaluated graph. Evaluate ordinary structures as well as functor bodies in
   source order. Store independent frame parents, persistent environment
   predecessors, resolved declaration/open/alias/include edges, real module
   values, closures with lexical captures, parameter slots and allocation
   environments. Name and exception lookup must consume those edges. Remove
   the reporting-only reconstruction and unconditional completeness claim.
3. Preserve the direct nested and parameter-selected allocation repairs and all
   authentic 80 cases. Preserve actual/capture/caller separation, flat tokens,
   one memoized callee/actual evaluation per application/caller, nearer frames,
   inner parameters, and unit/anonymous/repeated slots. Count actual resolver
   evaluations and inspect meaningful resolved edges, not dictionary size or
   nonempty fields alone.
4. Provide explicit unresolved/cycle results shared by module/export/exception
   lookup and affected analyses. Keep compiler-invalid exploratory cycles
   diagnostic-only; pair supported and refused cases without granting product
   support from such a diagnostic. Preserve authenticated-input refusal and
   prevent graph reuse across explicitly supplied new inputs.
5. Run only bounded focused checks under controller scheduling. Keep the held
   Slice39 test separate and unchanged. Obtain a fresh immutable independent
   review of exact red history, graph consumption/completeness, real query
   schedules, authentic semantics, retained gates, hashes and public FC01 before
   any integration. No wider acceptance or qualification is implied.

The eight original Stage 0 obligations remain: virtual-host provenance/parser
rerun; complete AST/builder/assembly/transformation evaluation; semantic case/
group/binding resolution; source/consumer ownership; source-derived replacement
for limited legacy replay; production reads-denied/no-oracle coverage; source
and signature proofs with complete typed dependencies; and bounded mutation/full
candidate acceptance and integration gates.

## Reproduction and evidence

Reviewer-owned evidence directory:

`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice44-astra-review-6x8z96y9/`

It contains exact base/red source archives verified against commit blobs,
preflight/postflight hashes and process/worktree observations, test output,
compiled sources, public checks, actual resolver traces, graph snapshots,
semantic/source-validity results and `evidence-seal.json`. Previous review
evidence was read, not modified. Trace instruments were loaded in reviewer
processes; no candidate source file was patched.

With `EVIDENCE` set to that directory, candidate cwd, and the existing Nix
environment, the principal commands were:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 90 python3 -B "$EVIDENCE/run_tests.py" "$EVIDENCE/first-red" first-red fixtures.test_slice44
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 90 python3 -B "$EVIDENCE/run_tests.py" "$EVIDENCE/red" corrected-red fixtures.test_slice44
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 90 python3 -B "$EVIDENCE/run_tests.py" "$PWD" candidate-green fixtures.test_slice44
PYTHONDONTWRITEBYTECODE=1 ADABASIC_CHECKER=/Users/angerman/Projects/zw3rk/cabol/_build/default/src/adabasic/adabasic_main.exe timeout --kill-after=5s 310 make test-slice44
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 python3 -B "$EVIDENCE/semantic_review.py"
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 90 python3 -B "$EVIDENCE/graph_review.py"
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B "$EVIDENCE/fixture_sources.py"
git diff --check 72c902b..27adeb8
```

Both red commands exit **1**, candidate green exits **0**, retained Make exits
**2**, and all remaining listed commands exit **0**. The graph collector's zero
exit means observations completed; its recorded failures of graph invariants
determine rejection. OCaml compiler/runtime children have ten-second bounds.
The two public checks have thirty-second bounds; exact arguments and outputs
are in `public-checks.json`. Controller
`PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 make test-locked-fc01-sources`
exits **0**. No bounded command timed out.

No heavyweight Dune/Lean build, helper rebuild, full mutation pipeline, corpus,
integration or qualification gate ran. The controller requested that coverage
stop once the decisive graph evidence was obtained. The smallest next useful
check is Slice45's paired red for pre-query ordinary/nested structure evaluation.
Nothing was pushed or deployed.
