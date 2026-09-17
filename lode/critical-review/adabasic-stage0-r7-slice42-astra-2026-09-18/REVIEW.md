# AdaBasic Stage 0 R7 Slice42 — independent Astra review

**REJECT integration and cherry-pick.** The authentic prior 24 exception-alias
cases now pass, as do 24 added local-open variants. Slice42 nevertheless introduces
wrong zero-obligation conclusions by resolving aliases after their declaration
point. It also regresses supported unqualified standard-library aliases. The
persistent evaluated graph remains incomplete: most new tables are diagnostic
projections, and the query-order test does not change query order. The held
Slice39 selector still fails independently. Obligations 1–8 remain open.

This review grants no integration, rebuild, corpus acceptance, heavyweight gate,
qualification, or public-surface change.

## Exact candidate, authority, and preservation

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice42-luna`.
- Branch: `family/adabasic-stage0-r7-slice42-luna`.
- Base: `692d4803be8add374a48a75b2a8cd408f48b47d6`.
- Red: `e9de6df8808ec973f3d8f94860f73586e4f16cc2`, whose sole change is the new
  `fixtures/test_slice42.py`.
- Candidate: `b28bc55f3783e40992bbab7eaca2b097993c32a7`, whose parent is that red
  commit. It changes only `lib/virtual_hosts.py` and the named Make entries.
- Complete base-to-candidate diff: three files, 396 insertions, 23 deletions.
  `git diff --check 692d480..b28bc55` passes.

The exact history satisfies the proposed three-file ACL. There are no old-test,
helper-source, compiled-helper, inventory, checker, or artifact edits. The new
fixture is byte-identical between red and candidate. Both commits use the
configured Moritz Angermann identity and contain no attribution trailers.

Reviewed the global/project rules, relevant live status and Stage 0 orders, the
locked five-language migration goal and Phase 8 authority, the locked AdaBasic
source and checked meaning, and the complete Slice41 review and its Slice42
correction contract. No applicable `CONTEXT.md` was found. The candidate is a
separate census-tool worktree; its source files are not frontend package files
in the controller tree.

Controller preflight and postflight both identify
`2738cec2e92b00e19b71551992c3e2e1f54a4973` before this report commit. All 278 tracked
candidate file hashes match preflight; its exact branch and HEAD remain unchanged,
and its tracked/untracked status is empty. The controller's protected dirty ledger
and unrelated untracked goal/plan retain their original bytes and status. Only
this report is committed by the reviewer. No candidate file was edited or committed.

## P1 — evaluated position changes an exception alias's captured identity

A valid, previously supported source now produces the wrong accepted result:

```ocaml
exception E=Stdlib.Not_found
module Make()=struct
  exception F=E
  exception E
end
module R=Make()
module M=R
let n=String.length
  (try raise M.F with Stdlib.Not_found -> P | _ -> O)
```

Here P denotes the retained, publicly accepted 167-byte legacy AdaBasic program,
and O is `"ordinary text"` (13 bytes). The evidence retains complete executable
sources, not this abbreviated notation.

OCaml returns **167**. The candidate loses the P consumer, despite successful
fresh full checking and **zero obligations**. Swapping P and O makes OCaml return
**13**, while the candidate invents the P consumer. Moving the alias and later
exception into a captured `Inner()` functor reproduces both wrong polarities.
The immutable base resolves all four cases correctly with zero obligations.
All four controls without the later declaration pass at both revisions.

The trace establishes the cause. For the direct case, F is declared at byte 50,
the later E is at bytes 64–75, and the application position is 80.
`exception_identity_for_name` changes the alias lookup position from 50 to 80
through `evaluated_at` at `lib/virtual_hosts.py:1641–1648`. Its unqualified scan
then selects `decl:exception-declaration@64:75`. F must retain the earlier E
identity. The same position replacement exists in the unqualified alias branch
at `:1687–1694`. An allocation's actual arguments can be evaluated later in the
source without making later declarations visible at the alias definition.

A second 16-case matrix puts `open Q; exception F=E` in direct/captured functors,
with/without a later fresh E, fresh/stdlib actuals, and both polarities. All
runtimes and fresh checks succeed. The four later-declaration/stdlib cases have
wrong polarity with zero obligations; the other twelve pass. The base kept
these four cases unresolved, so Slice42 turns incomplete evidence into wrong
certainty there. The global-alias matrix above is the stronger regression:
previously correct, obligation-free behavior becomes wrong.

Evidence: `regression-v2-results.json`, its exact-base counterpart, all eight
`captured-global-alias-source-order-*.ml` sources/reports;
`semantic-review-results.json` and its sixteen `alias-source-order-*` rows;
`alias-source-order-trace.json`.

## P1 — blanket instance refusal loses ordinary standard-library aliases

This valid source is supported by the base:

```ocaml
module Make()=struct exception F=Not_found end
module R=Make()
module M=R
let n=String.length
  (try raise M.F with Stdlib.Not_found -> P | _ -> O)
```

At Slice42, both polarities acquire `unresolved-consumer-flow` (reason
`unsupported-try-handler`); the live P consumer is lost. A captured `Inner()`
version has the same outcomes. All four runtime checks exit zero, and all four
fresh full checks accept their reports. The base resolves all four correctly
with zero obligations. The four paired `Stdlib.Not_found` controls still pass
at both revisions.

The new `if inherited_instance is not None: return None` at
`lib/virtual_hosts.py:1703–1704` blocks the normal inherited standard-library
binding whenever an alias is evaluated in an allocation, even when no parameter
open is unresolved. This is not equivalent to resolving the name in the
captured lexical environment. Preserve refusal for an actually unresolved
shadowing binding/open, while retaining normal standard-library lookup when
that binding is visible.

Evidence: the eight `builtin-alias-*` sources and rows in
`semantic-review-results.json` and `base-control/semantic-review-results.json`.

## P2 — the graph remains a projection rather than the shared resolver state

Two changes are real improvements. Declaration parents are now precomputed.
Every observed lexical frame and its parent is interned before semantic lookup;
`open_is_visible` follows the parent map instead of its previous explicit
path-prefix compensation. Five fresh traces preserve one callee resolution per
application/caller key and flat allocation tokens. These repairs should remain.

The rest of the frozen graph contract is not implemented:

- `lexical_environments` receives bindings/events at `:1457–1494`, but no
  semantic lookup consumes those binding/event lists. Opens still resolve their
  path on demand in `visible_open_targets`; parameter resolution reconstructs
  application/functor rows, and module resolution scans candidates and chooses
  `max(candidates, ...)` at `:1187`. The nearer-parameter shadow logic reconstructs
  intervening frames at `:1124–1157`. This is not lookup by stored environment
  bindings and evaluated edges.
- `module_values` and `functor_values` hold source rows populated by
  `module_identity`; their only consumers are `save_resolution_graph`'s reporting
  comprehensions. They are not the module/functor values used by resolution.
- `allocation_environments` exists only inside `save_resolution_graph` at
  `:2549–2581`, after `analysis = result(node_id)`. Parameter lists and values
  are reconstructed from existing application records. Their events contain
  only an application event, not that allocation's evaluated opens, aliases,
  includes, and declarations. No evaluated binding environment connects these
  snapshots to the lexical environment IDs.
- In the concrete `Outer(A)` / `R.Inner(A)` trace, the lexical open event stores
  path `X`, and the include event stores path `Y`; neither stores its evaluated
  target A. The captured allocation edge is retained in the existing application
  records, but the new event tables do not own that resolution.
- The snapshot inserts both application results into `functor_values` merely
  because their callees have parameters (`:2586–2591`). Both results in this
  example are structures. This is not an evaluated module-versus-functor value
  distinction.
- Export-cycle branches still return empty export lists at `:1325–1327` and
  `:1385–1387`. `has_unresolved_exports` separately detects a visited cycle, but
  the new `cycles` snapshot does not propagate a resolution failure/obligation
  through every export lookup. No cycle occurred in the five reviewed traces;
  this is an unfulfilled explicit contract, not a claim of an observed loop.

The new query-order evidence is vacuous. `_resolution_graph` executes
`del query_order` at line 42. Instrumenting actual resolver entries for its
`forward` and `reverse` calls produces **the same 26 queries in the same order**.
The test at `fixtures/test_slice42.py:135–148` therefore compares two normal
executions. It does not request the root before/after an inner-frame query,
reverse the lookup schedule, or inspect independently evaluated environments.

The wrapper also returns the module-global `_LAST_RESOLUTION_GRAPH` unchanged
when explicitly supplied an unrelated program and empty call inventory. The
retained probe establishes that this result equals the preceding graph.
The no-argument convenience snapshot is documented, but stale state for supplied
new inputs is misleading. A structural test can inspect another analysis's graph
unless the graph is bound to the requested analysis.

The five traces are: repeated application lookup; an intervening parameter open;
a parameter-selected callee with distinct closures; an ordinary E alias; and a
captured/local-open case. Each records maximum callee resolutions per key **1**,
no recursively embedded `inst:` allocation token, and no export cycles.
These verify preservation of those narrow mechanics, not the absent graph
contract. No performance claim is made.

Evidence: `graph-projection.json`, `graph-projection-v2.log`,
`slice42_trace-results.json`, its five full `*-slice42-trace.json` snapshots,
and the exact static readers/writers of the named tables.

## P2 — new tests do not encode the requested semantic and structural matrix

The exact red fixture produces **two assertion failures and two ImportErrors**.
Both semantic tests stop on the same first ordinary-E fresh-actual case. Both
graph tests fail because `_resolution_graph` does not yet exist. These are real
red outcomes for the code written; they do not establish the complete requested
matrix or the graph invariants. All four new tests pass at the candidate.

The missing coverage is concrete:

- `_fresh_or_stdlib`'s `captured` flag only changes Q to Payload. Its generated
  source has no `Inner()` or captured functor. It also changes the critical
  `Not_found` spelling to E, so it does not freeze the original wrong-builtin
  fallback case.
- The ordinary `X.E` test creates `module X=Payload` inside Make. The required
  case was `open Q` where Q exports module X, followed by `exception F=X.E`.
  These exercise different resolution paths.
- The tests use the 23-byte `CONTRACT P\nEND CONTRACT` flow marker, not the
  accepted 167-byte legacy AdaBasic program required by the work package.
- The structural test checks nonempty tables and field presence. It does not
  validate which evaluated values the bindings name, the callee/actual set,
  distinct caller and capture relationships, source-order predecessors, nearer
  frames, inner-parameter precedence, unresolved/cyclic results, or actual
  query-order independence. The existing old semantic tests do not supply these
  missing structural assertions.

Independent review supplies the authentic missing semantic evidence: all prior
**16 fresh/stdlib Not_found alias cases** (direct/captured, consistent renaming,
both actuals and polarities), all prior **8 ordinary E/open-exported-X.E cases**,
and all **24 local-open variants** now have correct OCaml/runtime consumer
agreement, accepted fresh full checks, and zero obligations. This confirms the
repair without accepting the substituted tests or remaining graph.

Across the two decisive review collectors, **80 valid sources** run successfully
in OCaml and pass fresh full checking; **70** have correct consumer polarity.
Eight have wrong zero-obligation polarity, and four have the new unresolved
builtin-alias obligation, including two lost live consumers. Counts describe
these review matrices only and are not additive with overlapping retained tests.

## Retained focused gate, wire/helper boundary, and public FC01

The exact unchanged `make test-slice42` runs Slice28–42 plus virtual-host tests:
**115 tests, 114 pass, zero assertion failures, one error**, in 62.655 seconds.
This executes the checked-in retained identity, source-order, generativity,
parameter-slot, payload, real String.sub/Bytes.sub, wire, provenance, and cache
controls in those modules. The Slice38 80-case identity test and its eight renamed
controls, Slice41 twelve payload cases and 32 parameter-open cases remain in the
explicit module list. No retained test was edited or excluded.

The sole error remains:

```text
ERROR: test_erased_literal_discriminator_and_local_alias_refuse_at_wire
  File ".../fixtures/test_slice39.py", line 72
    literal = next(node for node in nodes
StopIteration
Ran 115 tests in 62.655s
FAILED (errors=1)
make: *** [Makefile:25: test-slice42] Error 1
```

Its selector still requests `binding-pattern-pattern` for the explicit literal
variant. The previously proposed single-line change to `binding-pattern-literal`
remains **unchanged, unapproved, unexecuted as a patched test, and unwaived**.
Keep its discriminator condition, mutations, hashing and both refusal assertions
exact. The frozen Make gate fails independently of this review's new findings.

The former Slice41 review's larger independent wire/denial, mutation, provenance,
and auxiliary semantic collectors were not all replayed. The candidate is
already decisively rejected; a full mutation/corpus/integration run was explicitly
outside this review's authorization. Their previous results are historical
retained evidence, not fresh Slice42 acceptance. No changed helper/checker source
or artifact is being justified by those older results.

The authentic helper and frontend hashes remain:

| File/tool | SHA-256 |
| --- | --- |
| `bin/ast_inventory.ml` | `d88555557def3ae3faaa83ad94118d822410f92ce73fae74cff6ce6e30d9bac3` |
| `bin/ast_inventory.exe` | `784b4369d06278c74337a7c351fe8bfb8376ce798fe5794e96dec1cd4294dd59` |
| `bin/ast_inventory.cmi` | `2c0c8a51eefdad5ff71cd61c342b4acb97bcb98e7e3f23a10fc9a2f91dde6175` |
| `bin/ast_inventory.cmx` | `46d77424a07dc4f8b0bd98b79ca08cf791f76d78eafe76a21acfb2cf3efe7b07` |
| `bin/ast_inventory.o` | `510a3ecbdb1d0420a5c861377539de40981e1e8d79136059e504f0ebdd26e4c9` |
| Existing AdaBasic public executable | `311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af` |

All five helper files also match the exact base blobs. No helper or frontend
rebuild ran; no new reproducible-build claim is made. Independent collectors
clear both caches before fresh checking, JSON-round-trip and re-hash reports,
use authentic helper output without repair/retagging, and refuse implicit build
tools through audit hooks. The true-red wrapper records five helper calls and
zero build calls.

`make test-locked-fc01-sources` passes all three tests and confirms all five source
blocks and their manifest match Phase 8. The AdaBasic golden retains SHA-256
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`.
The existing public executable's exact `check` invocation still exits **1** at
line 2, column 1 with `ABAS-E2101: TARGET requires a dotted target name`.
The accepted legacy positive's public check exits **0**. This frontend dependency
is separate; no change to locked TARGET/USES/VALIDATOR/CONTEXT/DIM syntax is
approved by this report.

## Bounded successor — Slice43

Preserve Slice42 at its exact tip. Dispatch an isolated successor from
`b28bc55f3783e40992bbab7eaca2b097993c32a7` with the following exact write ACL:

- `lib/virtual_hosts.py`;
- new `lib/resolution_graph.py`, if the compilation-local graph is factored out;
- new `fixtures/test_slice43.py`;
- only the `test-slice43` target and its `.PHONY` entry in `Makefile`, with the
  explicit retained Slice28–43/virtual-host module list and no build prerequisite.

No other file is in scope. In particular, do not change old fixtures, checker or
inventory/schema code, helper source/binaries, stored reports, source bundles,
public frontend code, locked sources, controller ledgers/status, or prior reviews.
Any required expansion must be frozen by the controller before use.

1. Add genuine paired red tests using the accepted legacy source for the eight
   global-alias cases (with/without the later E, direct/captured, both polarities),
   the sixteen parameter-open/source-order cases, and the eight qualified versus
   unqualified builtin-alias cases. Require valid OCaml runtime, correct consumer
   polarity, fresh accepted checking and zero obligations for supported cases.
   Preserve alias definition position separately from application/actual lookup.
2. Freeze the actual prior sixteen Not_found and eight E/open-exported-X.E cases,
   with real captured `Inner()` functors, consistent renamings and local opens.
   Preserve all forty-eight passing authentic review cases. Do not substitute
   a renamed parameter for a captured closure or a local alias for an open export.
3. Implement one compilation-local evaluated graph consumed by all module,
   functor, parameter, open, alias, include and exception resolution. Give lexical
   frames independent parents and source-order binding/event environments; give
   evaluated allocations their actual/captured environments and resolved events.
   Store real module and functor values, including captures. Traverse those edges
   instead of reconstructing binding candidates from paths at each lookup.
   Keep the existing flat allocations and one memoized callee/actual set for each
   application/caller. Ordinary inherited stdlib bindings remain available;
   unresolved shadowing bindings must not fall through to invented builtins.
4. Make unresolved and cyclic lookup/export results explicit and propagate them
   to the affected analysis. Add positive controls alongside actual unresolved
   and cycle cases. A dropped export list or write-only cycle set is insufficient.
5. Test the actual graph used by resolution: distinct callers/same capture,
   same caller/distinct captures, parameter-selected callees, source order,
   nearer frames, inner parameters, unit/anonymous/repeated parameter slots,
   allocation ownership, and exactly one callee/actual set per key. Exercise real
   opposite query schedules and root-before/after-inner queries; compare semantic
   identities and graph edges. Ensure explicitly supplied new input cannot return
   another analysis's snapshot. Preserve existing tests and all passing repairs.
6. Run only bounded focused gates under controller scheduling. Keep the held
   Slice39 selector exact unless the user separately approves its specific change.
   Obtain a new immutable independent review of red history, full diff, runtime
   controls, actual graph invariants, helper hashes, public FC01 and preservation
   before integration. A passed diagnostic snapshot test is not acceptance.

All eight original Stage 0 obligations remain open: virtual-host provenance/parser
rerun; complete AST/builder/assembly/transformation evaluation; semantic case/group/
binding resolution; source/consumer ownership; source-derived replacement for
limited legacy replay; production reads-denied/no-oracle coverage; source and
signature proofs with complete typed dependencies; and bounded mutation/full
candidate acceptance and integration gates.

## Reproduction and evidence limits

Reviewer-owned evidence is retained at:

`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice42-astra-review-t1mquxe6/`

It includes exact sources/reports, authentic prior-case copies, base comparisons,
trace snapshots, command logs, pre/postflight hashes and `evidence-seal.json`.
No previous evidence directory was modified. Selected evidence SHA-256:

| Evidence | SHA-256 |
| --- | --- |
| `semantic-review-results.json` | `a1024ae6cd68761378432a3af7f0d19d932d55b7f028bc01f7b52fd203b3b839` |
| `regression-v2-results.json` | `b28c74008dc53e5ce294ad487d9c4cdd00bcb52c1cc3a39b37af93e3b8a52daa` |
| `graph-projection.json` | `39fce7b32fbb391ca7fe7d7c5007b08e7e34c5c9c4019a3ed34ec8e32de017f4` |
| `alias-source-order-trace.json` | `ca9a43a7c49357e0d413899154df528d90d37a695da2fb79dfd38239ddae0068` |

Candidate cwd, with EVIDENCE set to the directory above:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 310 make test-slice42
timeout --kill-after=5s 90 python3 -B "$EVIDENCE/red_focused.py"
timeout --kill-after=5s 180 python3 -B "$EVIDENCE/semantic_review.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/regression_review_v2.py"
timeout --kill-after=5s 180 python3 -B "$EVIDENCE/base-control/semantic_review.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/base-control/regression_review_v2.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/graph_projection_v2.py"
timeout --kill-after=5s 90 python3 -B "$EVIDENCE/graph_trace.py"
timeout --kill-after=5s 30 python3 -B "$EVIDENCE/alias_trace.py"
git diff --check 692d480..b28bc55
```

Make exits **2**; the exact-red wrapper exits **1**; all other listed commands
exit **0**. Zero for a collector means observations completed, not that every
semantic case passed. Every runtime child has a ten-second limit. The red
wrapper loads the exact red `lib`, `bin`, `fixtures` and Makefile archive;
all **65** archived tracked files match their red commit blobs. Its resolver and
helper are identical to the base. Its two failures/two errors take 1.565 seconds.

Controller cwd:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 make test-locked-fc01-sources
```

Exit **0**. Public check commands, each with a 30-second subprocess bound, and
complete stdout/stderr are recorded in `public-checks.json`; their arguments are
`_build/default/src/adabasic/adabasic_main.exe check` followed by the absolute
locked source path or reviewer-owned `legacy-positive.abas` path.

An initial full-tree archive extraction hit its 30-second tar limit and was left
as incomplete evidence. The smaller exact 65-file source/helper archive then
completed; no test result relies on the partial archive. The first graph-probe
attempt had a reviewer-local `out`/`OUT` typo; the retained v2 fixes only that
output path and completes. An exploratory duplicate-exception source was rejected
by OCaml and is excluded from all product findings/counts; the global-binding v2
sources above all execute successfully. These failed review attempts were not
hidden or treated as candidate regressions.

No heavyweight/full mutation, corpus, integration or rebuild gate ran. No timeout
occurred in any reported semantic/focused test. The smallest next useful check is
Slice43's paired red source-order/builtin-alias matrix and real graph invariants,
followed by the unchanged focused gate. Nothing was pushed or deployed.
