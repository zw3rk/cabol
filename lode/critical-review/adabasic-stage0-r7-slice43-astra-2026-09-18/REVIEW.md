# AdaBasic Stage 0 R7 Slice43 — independent Astra review

**REJECT integration and cherry-pick.** Slice43 repairs the authentic 80-case
exception matrix. Every case now has the correct consumer polarity, successful
OCaml execution, an accepted fresh full report check, and zero obligations.
The required evaluated graph is still not the resolver state. Its new final
materialization creates applications in nonexistent root contexts and repeats
callee resolution. The new query-order tests compare a reversed reporting list,
not reversed resolver queries. The held Slice39 selector also remains red.

No new wrong consumer polarity was observed in the valid independent semantic
cases. Rejection rests on the unfulfilled graph contract and the concrete graph
regressions below. All eight original Stage 0 obligations remain open. This
report grants no integration, rebuild, corpus acceptance, qualification,
public-surface change, test waiver, push, or deployment.

## Exact candidate and review boundary

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice43-luna`.
- Branch: `family/adabasic-stage0-r7-slice43-luna`.
- Exact base: `b28bc55f3783e40992bbab7eaca2b097993c32a7`.
- Initial red: `43c275338a2fc36f7916e457bd0fa9bea9e6b46f`.
- Corrected authentic red: `2886905ab74802c32aebed7f6687ea790deda290`.
- Candidate: `72c902b928b90af094b3b0fe6c9770df05620064`.

These are consecutive commits. Initial red adds `fixtures/test_slice43.py` and
only the named Make target/`.PHONY` entry. Corrective red changes only that new
fixture. The candidate changes only `lib/virtual_hosts.py`; the corrected fixture
and Makefile are byte-identical from corrected red to candidate. The complete
diff is three files, 501 insertions and 18 deletions. The optional
`lib/resolution_graph.py` was not introduced. `git diff --check b28bc55 72c902b`
passes. The history satisfies the frozen file ACL. All commits use the configured
Moritz Angermann identity and have no attribution trailers.

Reviewed the global/project rules, relevant live status and Stage 0 boundaries,
the locked five-language migration goal, Phase 8 authority and exact AdaBasic
source/meaning, and the complete Slice42 review and its Slice43 contract. The
current goal's Luna/Astra assignment supersedes the historical provider rule.
No applicable `CONTEXT.md` was found. This is the isolated census-tool worktree;
no frontend implementation or candidate edit was made by the reviewer.

Controller preflight and postflight identify
`676a4f8d63d18e61e3d3f399e0aff020febe8cdd` before this report commit. All **279**
tracked candidate hashes match preflight. Candidate HEAD, branch, and empty
tracked/untracked status remain unchanged. The controller's protected dirty
migration ledger and unrelated untracked idiomatic-translation goal/plan retain
their original bytes and status. Only this report is committed by the reviewer.

## Authentic red history and semantic repair

The initial red commit is not a valid complete baseline. Its exact eleven tests
produce **six assertion failures and one error** in 5.561 seconds. The error is
`AttributeError: 'Slice43PriorCases' object has no attribute '_parameter_open'`;
the local-open matrix never executes. Its purported Not_found cases instead use
E and substitute local-open variants for consistent renamings. Corrective red
restores the authentic spellings, captured `Inner()` cases, renamings and open
exports, repairs the missing method reference, and adjusts the graph assertions.
The flawed commit remains preserved; its error is not counted as semantic red.

At **2886905**, the exact eleven tests produce **seven assertion failures, no
errors**, in 10.106 seconds. Three fail on the known source-order/builtin
regressions. Four fail on the missing graph assertions. The three retained
semantic matrices and the weak source-order storage test pass. These are the
intended remaining failures, with no helper, parser, runtime or import error.

An independent collector enumerates all **80** corrected fixture sources rather
than stopping each loop at its first assertion. All 80 typecheck with `ocamlc`,
their compiled bytecode executables run successfully, their independent `ocaml`
runtimes match the expected 167/13 lengths, and their reports pass fresh checking.
The exact baseline results are:

| Matrix | Cases | Correct red polarity | Red zero obligations | Candidate polarity/check/zero obligations |
| --- | ---: | ---: | ---: | ---: |
| Global E alias, later E/no later E, direct/captured, both polarities | 8 | 4 | 8 | 8 |
| Parameter open, source order, fresh/stdlib, direct/captured, both polarities | 16 | 12 | 16 | 16 |
| Qualified/unqualified builtin alias, direct/captured, both polarities | 8 | 6 | 4 | 8 |
| Prior Not_found alias, real captured Inner, consistent renaming | 16 | 16 | 16 | 16 |
| Prior E and X.E obtained through an open-exported X | 8 | 8 | 8 | 8 |
| Prior local-open variants | 24 | 24 | 24 | 24 |
| Total | 80 | 70 | 76 | 80 |

The eight wrong source-order polarities at red have zero obligations. Four
unqualified builtin cases have unresolved obligations; two also lose a live
consumer. This matches the prior findings. The candidate repairs them without
changing the frozen red tests.

The candidate result is supported both by its passing exact fixture and by a
fresh replay of the **original 80 review sources**, independently recovered from
the preserved prior evidence: 72 alias/builtin/open cases plus eight global-alias
cases. All 80 runtimes, consumer polarities, fresh checks and zero-obligation
requirements pass. The original review specimens are not replaced by the new
fixture's similar-looking sources. The 167-byte legacy AdaBasic program passes
the existing public checker. The other branch remains 13-byte `ordinary text`.

Fresh checks clear `_COMPILER_LIBS_CACHE` and `_PARSER_CACHE`, JSON-round-trip and
rehash the report, and use authentic helper output without repair or retagging.
The collectors reject implicit make/Dune/Nix/ocamlopt/helper rebuild dispatch.
Specimen `ocamlc` compilation is separate, bounded, and writes only reviewer
temporary files. No compiler/helper artifact was rebuilt.

## P2 — the environment tables still do not drive semantic lookup

The precomputed declaration parents and independent lexical-frame parents are
retained improvements. Application records still carry useful actual and capture
links. They do not make the added environment/value tables the required common
resolver state:

- `resolve_module_reference` still scans `module_binding_rows` for each path
  segment and chooses `max(candidates, ...)` at `lib/virtual_hosts.py:1102–1224`.
  Parameter lookup reconstructs application and functor rows at `:1029–1067`.
  Open and include lookup scan AST nodes and resolve their path strings on demand
  at `:1283–1309` and `:1557–1585`. The new actual-parameter exception rule
  at `:1644–1668` uses source-path prefix matching and all current application
  records, rather than a binding's stored evaluation environment.
- The lexical `bindings` and `events` lists are populated at `:1494–1533` but
  never read to resolve a name. A read-trap probe replaces those lists after
  construction and restores them only on entry to `save_resolution_graph`.
  Both semantic evaluations still return `("proven", None)` with **zero list
  reads**, across five frames. The stored bindings/events are not semantic input.
- Those binding lists are not even one source-ordered history. Modules are
  appended first, then exceptions. The valid global-alias specimen's root frame
  contains declaration positions **[29, 80, 0]**. There is no environment
  predecessor captured for F's definition. The semantic position repair works
  through the old resolver, independently of that list.
- `module_values` and `functor_values` retain source rows. Their values are only
  consumed by reporting comprehensions. `module_identity` also categorizes
  functor-application source rows as functor values. Allocation results are put
  into both module and functor tables when the callee has parameters
  (`:2670–2709`), even when the result is a structure. This does not represent
  real module values versus closures with captured environments.
- `allocation_environments` is created only inside `save_resolution_graph`,
  **after** `analysis = result(node_id)` at `:2758–2759`. It reconstructs parameter
  names from source rows and stores only an application event. The evaluated
  allocation's opens, aliases, includes and declarations are absent. Lexical
  events still store paths such as X/Y, not resolved targets and environment
  edges. Root functors do not store their lexical capture as a real closure.

This remains one fresh set of nested resolver tables per consumer analysis plus
a module-global last snapshot. It is not one compilation-local evaluated graph
consumed by all module, functor, parameter, open, alias, include and exception
operations. The read-trap result is causal evidence for the named lexical lists;
it is not a claim that the useful older application tables are also unused.

Evidence: `graph-binding-reads.json`, `graph-source-order-bindings-graph.json`,
the retained graph snapshots, and the complete table readers/writers in the exact
candidate source.

## P2 — final materialization invents owners and breaks callee memoization

The new loop at `:2633–2648` visits every source application after semantic
analysis, resolves its callee without an inherited allocation, and calls
`application_instance(row, target, None)`. A nested application is thereby
materialized as if it ran at the root.

One valid compiled specimen has this structure:

```ocaml
module A=struct exception E=Stdlib.Not_found end
module B=struct exception E end
module Outer(X:sig exception E end)=struct
  module Inner(Y:sig exception E end)=struct exception F=Y.E end
  module M=Inner(X)
end
module R=Outer(A)
module S=Outer(B)
```

The consumer raises R.M.F. The snapshot contains R, R's correctly captured M,
S, and a **bogus root Outer.M** with no capture and `actuals=[None]`. It reports
an unresolved X at byte 187 for that invented application. S.M, which runs when
S is evaluated, is absent. There should be four real allocations; the displayed
four include the wrong fourth allocation. Explicitly querying S.M.F adds the
missing real allocation and leaves the bogus root allocation, yielding five.

The parameter-selected-callee trace similarly invents a root Call.M with
`callee=None`, `actuals=[None]`, and no capture. Its correctly evaluated peer has
caller C2's allocation, capture S's distinct allocation, callee Outer.Inner, and
actual A2. This demonstrates why caller and capture must remain distinct and
why enumerating application source rows is insufficient.

The same loop re-resolves callees already present in
`application_callee_edges`; `setdefault` runs only after that extra resolution.
In the simple `Make(); raise M.E; catch M.E` probe, each consumer analysis
resolves the same Make callee once through `module_export_sources` and again
through `save_resolution_graph`. The exact base resolves it once. The snapshot
still has one dictionary entry, so the new `len(callee_edges)==len(applications)`
assertion cannot detect this regression. Actual argument lists remain memoized,
and allocation tokens remain flat in the reviewed traces. The required one
callee resolution per application/caller has nonetheless been lost. This is an
identity/evaluation-contract finding, not a performance optimization claim.

Independent real-query controls retain the correct relationships: distinct
Call callers using the same R.Inner capture share the exception identity;
the S.Inner capture remains distinct. The tested same-caller/different-capture,
parameter-selected callee, nearer-frame, inner-parameter, unit, anonymous and
repeated-slot semantic controls pass. A separate compiled anonymous/repeated
parameter specimen resolves the later X to B as intended. These useful narrow
results do not validate the invented root allocations or missing evaluated body
environments.

Evidence: `graph-nested-materialization-graph.json`,
`graph-real-query-orders-graph.json`, `graph-repeat-callee-graph.json`,
`base-graph-comparison.json`, the parameter-callee trace, and
`graph-distinct-callers-same-capture-graph.json`.

## P2 — query-order, unresolved and cycle tests do not prove their claims

`query_order` affects only `query_rows.reverse()` at `:2711–2715`, after all
lookups and final materialization. The resulting node IDs are copied to
`query_schedule`. The new tests merely assert that this reported list differs.
The actual forward/reverse resolver calls are identical: **30/30** in the nested
application specimen, **8/8** in the repeated-callee specimen, **22/22** in the
nearer-frame parameter-open specimen, **44/44** in the parameter-callee specimen,
and **36/36** in the captured/local-open specimen.

The reviewer also executes real opposite queries inside the same resolver,
before its consumer result: R.M.F, S.M.F, A.E in opposite orders; and
C1.M.N.E, C2.M.N.E, C3.M.N.E, R.Base.E in opposite orders. These include the root
query before/after inner queries. Recorded calls really differ. The tested
semantic identity equalities survive, while sequential allocation labels change
with query order. Querying previously unvisited bodies changes graph population,
as described above. These are real bounded controls; the candidate's diagnostic
schedule remains vacuous evidence for them.

The stale empty-input case is repaired: explicitly supplied new input with no
calls resets the snapshot. However, `:64–73` adds a prohibited fallback to
`same_path[0]` whenever no consuming call matches but the supplied program has a
producer ID or integer offsets. With a real producer and deliberately mismatched
offsets, both call predicates return false, yet this route produces a graph with
two frames and one module value. An unknown producer correctly remains empty.
This is a diagnostic binding defect and explicit path fallback, not evidence of
a public checker bypass. A new graph should be bound to an authenticated analysis
or return an explicit unsupported/no-match result.

`unresolved_results` is append-only diagnostic data and is consumed only by
serialization. Export-cycle paths still return empty lists (`:1362–1364`,
`:1421–1424`); separate checks may notice some cycles, but there is no shared
explicit lookup/export result propagated through every resolver. The new cycle
loop at `:2652–2668` maps source path strings to path strings after the consumer
result. It does not follow evaluated bindings or source-order environments.
Its test parses an unused recursive alias declaration and asserts that the
report contains a cycle. It supplies no affected consumer refusal, semantic
dependency, or paired supported resolution. The unresolved test is only an empty
call inventory. Neither closes the frozen unresolved/cycle contract.

The other structural assertions are similarly too weak: nonempty tables, field
presence, application counts and selected name presence. The test named
`...repeated_slots...` has no anonymous or repeated parameter names; the
source-order test does not inspect a resolved identity or ordered environment;
the graph test does not inspect resolved open/include events. Preserve their
passing behavior, but add substantive new assertions in the successor rather
than treating these checks as acceptance.

## Retained gate, helper boundary and locked FC01

The exact unchanged Make target runs Slice28–43 and virtual-host tests:

```text
Ran 126 tests in 59.692s
FAILED (errors=1)
make: *** [Makefile:27: test-slice43] Error 1
```

There are **125 passes, no assertion failures**, and the sole error is the held
Slice39 `test_erased_literal_discriminator_and_local_alias_refuse_at_wire`:
`StopIteration` at `fixtures/test_slice39.py:72`. Its selector still asks for
`binding-pattern-pattern`. The proposed change to `binding-pattern-literal`
remains unchanged, unapproved, unexecuted as a patched test, and unwaived.
No retained fixture or discriminator/cleanup/refusal assertion was changed or
excluded. This failure remains separate from the graph findings.

The retained gate includes Slice38's 80 identity cases/eight renamed controls,
Slice41's payload and parameter-open cases, and prior source-order, allocation,
String.sub/Bytes.sub, ownership, wire, provenance and cache controls. This does
not stand in for a full mutation/corpus/integration gate, none of which ran.

All helper files are unchanged from the exact base and both red archives:

| File/tool | SHA-256 |
| --- | --- |
| `bin/ast_inventory.ml` | `d88555557def3ae3faaa83ad94118d822410f92ce73fae74cff6ce6e30d9bac3` |
| `bin/ast_inventory.exe` | `784b4369d06278c74337a7c351fe8bfb8376ce798fe5794e96dec1cd4294dd59` |
| `bin/ast_inventory.cmi` | `2c0c8a51eefdad5ff71cd61c342b4acb97bcb98e7e3f23a10fc9a2f91dde6175` |
| `bin/ast_inventory.cmx` | `46d77424a07dc4f8b0bd98b79ca08cf791f76d78eafe76a21acfb2cf3efe7b07` |
| `bin/ast_inventory.o` | `510a3ecbdb1d0420a5c861377539de40981e1e8d79136059e504f0ebdd26e4c9` |
| Existing AdaBasic public executable | `311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af` |

`make test-locked-fc01-sources` passes all three tests and confirms the five source
blocks and manifest still match Phase 8. AdaBasic's locked source retains hash
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`.
Its exact public `check` still exits **1**, line 2 column 1,
`ABAS-E2101: TARGET requires a dotted target name`. The accepted legacy positive
exits **0**. This frontend dependency remains separate; the locked
TARGET/USES/VALIDATOR/CONTEXT/DIM spellings are not changed by this work.

## Bounded successor — Slice44

Preserve Slice43 at its exact tip. Start one isolated successor from
`72c902b928b90af094b3b0fe6c9770df05620064`, under this exact write ACL:

- `lib/virtual_hosts.py`;
- new `lib/resolution_graph.py`, if the evaluated graph is factored out;
- new `fixtures/test_slice44.py`;
- only the `test-slice44` target and its `.PHONY` entry in `Makefile`, retaining
  the explicit Slice28–44/virtual-host list and no build prerequisite.

No old fixture, checker, inventory/schema, helper source/binary, saved report,
input bundle, public frontend, locked source, ledger/status or prior review is
in scope. Any needed expansion must be frozen by the controller before use.

1. Add genuine paired red structural/semantic tests for the concrete nested
   Outer.M and parameter-selected Call.M cases. Assert the complete real caller,
   capture, callee and actual relationships; forbid root allocations for nested
   applications and missing evaluated child allocations. Include live and
   nonflow legacy-program polarities, valid compiled runtimes, fresh checking
   and zero obligations for supported cases.
2. Implement one compilation-local evaluated graph before consumer queries.
   Give frames independent parents and environments with source-order
   predecessors. Resolve declaration/open/alias/include events once into actual
   value edges. Store real module values and functor closures, their captures,
   parameter slots and allocation environments. All name and exception lookup
   must consume these edges. Eliminate the reporting-only environment projection,
   path-candidate reconstruction and final root application sweep.
3. Preserve the eight global-alias, sixteen parameter-open/source-order, eight
   builtin, prior sixteen Not_found, eight E/open-exported-X.E and twenty-four
   local-open repairs. Keep alias definition position distinct from actual
   argument evaluation. Retain normal inherited builtin bindings and refuse
   genuinely unresolved shadowing bindings. Do not edit Slice43 to weaken these
   tests.
4. Keep flat allocation tokens and one memoized callee/actual set per
   application/caller. Count actual resolver evaluations, not dictionary keys.
   Test distinct callers/same capture, same caller/distinct captures,
   parameter-selected callees, nearer frames, inner parameters, unit/anonymous/
   repeated slots and allocation ownership. Inspect resolved events and values,
   not just populated fields.
5. Provide actual independently ordered query entry points into that same graph.
   Run opposite schedules and root-before/after-inner queries. Compare semantic
   identities and evaluated graph edges, permitting no query-dependent graph
   completion or arbitrary path/call fallback. Explicitly supplied new input
   must never inspect another input's graph or an unrelated selected call.
6. Represent unresolved and cyclic lookups/exports explicitly in semantic
   results. Propagate the result to each affected analysis, with a supported
   positive control. A post-analysis string cycle list or empty call inventory
   is not sufficient. Preserve invalid exploratory inputs as diagnostic evidence
   and distinguish them from valid OCaml product controls.
7. Run only bounded focused checks under controller scheduling, preserving the
   held Slice39 selector. Obtain another immutable independent review of exact
   red history, full diff, real graph use, authentic semantic cases, retained
   gates, helper hashes, public FC01 and preservation before integration.

The eight original Stage 0 obligations remain: virtual-host provenance/parser
rerun; complete AST/builder/assembly/transformation evaluation; semantic case/
group/binding resolution; source/consumer ownership; source-derived replacement
for limited legacy replay; production reads-denied/no-oracle coverage; source
and signature proofs with complete typed dependencies; and bounded mutation/full
candidate acceptance and integration gates.

## Reproduction, evidence and limits

Reviewer-owned evidence:

`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice43-astra-review-_3kofcwh/`

The directory contains exact sources, reports, bounded command logs, actual
resolver traces, original/corrected red output, compiled runtimes, source/helper
archives, pre/postflight hashes and `evidence-seal.json`. All **66** files in each
red `lib/bin/fixtures/Makefile` archive and **65** base archive files match their
commit blobs. The candidate was not checked out, rewritten or rebuilt for these
comparisons. Prior evidence directories were not changed.

Selected evidence hashes:

| Evidence | SHA-256 |
| --- | --- |
| `red-matrix/results.json` | `c66249894a4d29ca77c8bdbff4b293a7ce6fb71bb77644e1fcc83b72c3693e2d` |
| `semantic-review-results.json` | `885ab92d191dcc22788ae628df66b76b179ae05662e848dd2409f40d471fa43d` |
| `regression-v2-results.json` | `c813f5f926bbf8f2a30fa05fa041b5ab040a3df2b295cfe2ba8100d4963d8d5c` |
| `graph-binding-reads.json` | `184be37b3c29f013e08a042a8e651e9d5eef0264df4be4182ca75e10a16ff36b` |
| `graph-supplement-results.json` | `9e5b9c7d17eb9436ad6c9bc5e27ab8286bf19a114cba80204d085ad5b7b1e426` |

Candidate cwd, with EVIDENCE set to the directory above:

```sh
PYTHONDONTWRITEBYTECODE=1 ADABASIC_CHECKER=/Users/angerman/Projects/zw3rk/cabol/_build/default/src/adabasic/adabasic_main.exe timeout --kill-after=5s 310 make test-slice43
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 90 python3 -B "$EVIDENCE/run_tests_v2.py" "$EVIDENCE/red" corrected-red fixtures.test_slice43
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 90 python3 -B "$EVIDENCE/run_tests_v2.py" "$EVIDENCE/first-red" first-red fixtures.test_slice43
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 python3 -B "$EVIDENCE/collect_fixture_matrix.py" "$EVIDENCE/red" "$EVIDENCE/red-matrix"
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 90 python3 -B "$EVIDENCE/compile_matrix.py" "$EVIDENCE/red-matrix"
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 180 python3 -B "$EVIDENCE/semantic_review.py"
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B "$EVIDENCE/regression_review_v2.py"
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 90 python3 -B "$EVIDENCE/graph_adversary.py"
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 90 python3 -B "$EVIDENCE/graph_supplement.py"
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 30 python3 -B "$EVIDENCE/graph_binding_reads.py"
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 30 python3 -B "$EVIDENCE/compare_graph_base.py"
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 90 python3 -B "$EVIDENCE/compile_matrix.py" "$EVIDENCE"
git diff --check b28bc55 72c902b
```

Make exits **2**. Both exact-red test commands exit **1**. All other listed
commands exit **0**. A collector's zero exit means its observations completed;
its per-case results, not the collector exit, establish acceptance. All runtime
and specimen compiler children have ten-second bounds. The public checks each
have a 30-second bound; full arguments/output are in `public-checks.json`.
Controller `PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 make
test-locked-fc01-sources` exits **0**.

The first reviewer suite wrapper omitted the candidate cwd. It produced 37
relative-path/helper file errors plus the held Slice39 error. That run is
preserved as `candidate-focused.*` and is not candidate regression evidence.
The exact Make rerun above corrects the invocation and is the retained result.
The graph collector was extended with source-order/fallback probes and rerun;
its earlier output is preserved under `graph-v1/`.

An exploratory top-level repeated-module alias specimen runs in the OCaml
toplevel but `ocamlc` rejects its duplicate module name. Its apparent diagnostic
cycle is therefore **excluded from valid product findings**. The valid nested
local-module replacement compiles, runs, and reports no cycle. Both attempts are
retained. The additional compiler pass covers 93 sources: the original 80 review
sources and 13 graph specimens. All 80 original sources compile and run; 92 of
the 93 total sources compile and run, with only the excluded duplicate-module
experiment refused. No finding depends on the rejected source, or on treating interpreter
acceptance alone as compilation-unit validity.

No heavyweight build, full mutation pipeline, corpus, integration or
qualification gate ran. No reported bounded semantic/focused command timed out.
The smallest next useful check is Slice44's paired tests for real allocation
ownership, actual graph consumption and real query ordering. Nothing was pushed
or deployed.
