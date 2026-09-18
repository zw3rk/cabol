# A46-RED — evaluated-resolution contract corrections

## Decision and scope

This is a test-only design, not acceptance of a red candidate. It closes the
design gaps in the rejected A45 commit
`770cd2732310c36bcf62a303c049d1d922b667be`. The supporting review is
`lode/critical-review/adabasic-stage0-r7-slice45-red-astra-2026-09-18/REVIEW.md`
(controller commit `983788206b0477f5ebd5f357cd276eec58dcabf2`). The parent
Stage 0 work order's authenticity and fresh-review requirements still apply.

- Production base: `27adeb8011d55a650efa0af8d1fad9037595ea29`.
- Proposed isolated author worktree:
  `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice46-luna`.
- Proposed branch: `family/adabasic-stage0-r7-slice46-luna`.
- Red-author ACL: `Makefile` and new `fixtures/test_slice46.py` only.
- Preserve A45 unchanged. Do not import `fixtures.test_slice45`: it does not
  exist at the production base. Existing base fixture helpers may be reused.
- Add a focused `test-slice46` target for this module only. Keep compilation
  and execution bounded and serial. Do not run the accumulated lane gate.
- No production change, new public API, invented graph output field, push or
  production ACL opening is authorized by this document.

No frontend code or tests were written or run for this design pass. The source
forms below are exact proposed fixtures, not claimed execution evidence. The
author must compile/link/run every concrete leaf on the pinned native toolchain
and freeze the successful controls before asking a different fresh Astra agent
to review the candidate. The author must not use a failed setup, unsupported
fixture, missing observation hook or absent field as a semantic red result.

## 1. One native and production oracle per independent leaf

Replace A45's self-catch helper with separate `raised` and `caught` paths:

```ocaml
let n = String.length
  (try raise R.F with Stdlib.Not_found -> PROGRAM | _ -> ORDINARY)
let () = print_int n
```

`PROGRAM` is the existing complete 167-byte `CONTRACT Review` raw literal;
`ORDINARY` is `"ordinary text"`. They are actual literals in generated source,
not identifiers or an abbreviated contract in executable fixtures. For every
identity comparison run both literal placements. Also select both a matching
and a distinct exception where the case specifies them. The expected branch
comes from native execution, cross-checked against the fixture's independent
exception relationship; it must not come from the producer/checker output.

Each logical leaf must independently do all of the following:

1. Compile the exact bytes with `ocamlc -o <exe> <source>`; execute `<exe>`.
   Bound each operation by 10 seconds. Require exits 0 and exactly `167` or
   `13` on stdout. Retain argv, exits, stdout/stderr, source bytes and hashes.
2. Generate the actual inventory/report using the native compiler-libs helper
   and an authenticated frozen source bundle. Select the exact program and
   its consumer through their compiler-derived node/span relationship.
3. Run the real fresh checker on that report/bundle and require `[]`.
4. Compute `bool(_consumer_edges(program, inventory))` through the existing
   production function. Require equality with `native_stdout == b"167"`.
   Also join the existing edge `call_id` to the authentic call's `id` and host,
   not merely any nonempty edge. Its compiler node comes from that joined call;
   do not demand a nonexistent `node_id` field on the consumer edge itself.
5. Run real extraction and require zero obligations for supported source.

Steps 1–5 are independent recorded results. Do not stop recording the remaining
results merely because a later graph assertion is red. No patched success
return, source-spelling filter or same-path fallback can provide the oracle.
Use separate unittest leaves or `subTest` boundaries that actually continue
after failures. Store every source/polarity/query schedule in a case registry;
do not hide unexecuted cases behind the first assertion in a loop.

## 2. Observe the live compilation before its first consumer lookup

The existing production seam is `_ast_flow_analysis(program, call, inventory,
query_order=..., query_paths=...)`. Its function and parameters already exist
at the base. `program` and `call` must be the authentic objects joined in step
2, not reconstructed dictionaries. Exercise `_resolution_graph(...,
query_paths=...)` as well, but do not mistake its final copy for this boundary.

Use a temporary Python runtime observer, with `try/finally` restoration of
the previous profiler/tracer. Anchor the outer frame by the real
`_ast_flow_analysis.__code__` object. Identify its nested
`pre_evaluate_applications` function by the function/code object held in that
same live outer frame. On that function's **return**, before the outer frame
resumes, snapshot the real outer frame's existing mutable structures:

- lexical frames/environments and their binding/event records;
- `application_records`, `application_environments`, `allocation_ids`,
  `application_callee_edges` and `evaluated_applications`;
- `evaluation_trace` and unresolved/cycle state.

Read closure variables from the enclosing analysis frame, not from the nested
function's local frame. A45's retained profiler demonstrates both this seam and
the initially incorrect frame access. Assert that this hook fired once for
each observed analysis and before that analysis's explicit exception queries
or `result(node_id)`. Record a fresh analysis identifier and do not combine
counts from report generation, checker replay or another invocation.

The snapshots are copies used only for assertions. Resolver calls must retain
their original closures and live containers; never feed a snapshot, `_LAST_`
global, fabricated event table or reconstructed projection back as the graph.
Earlier independent analyses during report/checker preparation do not satisfy
this observation. Observe every analysis made by the public wrapper too:
at the base it makes two analyses for these accepted occurrences.

For the existing A45 ordinary and nested source forms, preserve their raw
sources and assert these pre-query counts, which follow OCaml structure
evaluation rather than consumer reachability:

| Source form | Complete application count before lookup | Verified A45 base observation |
| --- | ---: | ---: |
| The A45 ordinary structures containing `R.M=Make()` and `S.M=Make()` | 2 (`R.M`, `S.M`) | 0, then consumer lookup adds 1 |
| `R=Outer(A); S=Outer(B)`, each containing `Box.M=Inner(X)` | 4 (`R`, `R.Box.M`, `S`, `S.Box.M`) | 2, then consumer lookup adds 1 |

Continue the **same live analysis** through `query_paths`. Compare the entire
relevant pre/post graph, including application identities, caller/capture
edges and parameter values, after each observed query return and at consumer
return. Require no new application, allocation, callee edge or evaluated-body
event. Do not remove query-dependent production fields merely to obtain equal
graphs; exclude only the existing diagnostic query schedule/results/trace.

Record actual calls to the existing nested resolver/evaluation functions by
their live code objects. Separate query entries (`exception_identity_for_name`,
module lookup) from construction entries (`application_instance`,
`materialize_application`, pre-evaluation). Query count is not zero: require
the requested queries actually ran. Separate memoized requests from actual
body evaluation; a helper entry alone is not a body evaluation. At this base,
the actual `evaluated_applications.add(...)` occurs after the memoization guard
and immediately before body evaluation. Observe its real Python `c_call` event
by the bound set object's identity, alongside allocations and the function call
vector. Require the expected positive count during pre-evaluation, then zero
additional body evaluations/allocations after the boundary. A cache hit may
enter a helper, but may not reconstruct or extend the graph. `evaluation_trace`
length alone cannot establish these facts. Missing observer support is invalid
harness evidence, never the intended red.

Run forward, reverse and repeated paths within fresh analyses of identical
input, including root-first and inner-first schedules. Compare exact complete
graph identities across schedules and query identities by requested path.
Do not derive expected identities from the first buggy graph. Bind expected
declarations to the independent fixture byte-span registry and source-ordered
application sites; assert the actual opaque identities are exactly stable.

## 3. Prove reads of actual evaluated edges

Use separate open, alias, include and declaration fixtures. The A45 lexical
`graph["events"]` projection does not have evaluated `target` fields. Do not
add a test expecting such a field. The base already has actual evaluated
open/alias/include events with `target` inside
`application_records[allocation]["events"]` for direct functor-body events.
Use those **live existing** events at the pre-query boundary.

A test-local transparent read recorder may wrap a real event/binding record
in its live owning collection. Preserve all original keys, values and semantic
identities; add no semantic field, edge or result. Count real `get`/index/
iteration reads while the authentic resolver call is active. Exclude observer
inspection, deep-copy/publication, checker work and other analyses. Record the
real reader code object, analysis, source node and owning allocation. Restore
the original records before unrelated work. The uninstrumented and transparently
instrumented controls must have identical native/flow/query results and graph
values. A wrapper that changes the program outcome is invalid evidence.

For declaration lookups, observe the existing binding records in the live
lexical environment (module `identity`, exception `node_id`, declaration
position and alias information). Do not demand a new `target` field on them.
For open/alias/include, observe use of the existing evaluated event target.
Require a positive read of the selected binding/event and the correct resolved
identity. A successful resolver answer with **zero reads of its evaluated
edge** is the semantic negative on the base: lookup rebuilt the result from
other inputs. A decorated published dictionary cannot satisfy this test.
The author must demonstrate these zero-read base failures at the real seam;
field absence, wrapper setup failure or an unobserved query is not a substitute.

If the author cannot transparently observe a particular existing live record,
retain the investigation and ask the controller to resolve that seam. Do not
invent a new API in the red test or silently weaken the read requirement.

Use this common prefix in **both** actual variants:

```ocaml
module A = struct exception E end
module B = struct exception E = Stdlib.Not_found end
```

For the open/alias/include rows, instantiate `R` once with `A` and separately with `B`.
Both declarations remain present. Native matching against `A.E` and
`Stdlib.Not_found`, with both literal polarities, distinguishes the identities.

| Edge | Exact functor body and instance shape | Native witness / actual lookup |
| --- | --- | --- |
| Open | `module F(X:sig exception E end)=struct open X exception Found=E end` then `module R=F(A)` or `F(B)` | Native `R.Found`; resolve the unqualified `E` at the actual `Found` declaration in `R`'s evaluated frame. |
| Alias | `module F(X:sig exception E end)=struct module Alias=X end` then `module R=F(A)` or `F(B)` | Native and public query `R.Alias.E`; read the evaluated `Alias` edge in `R`. |
| Include | `module F(X:sig exception E end)=struct include X end` then `module R=F(A)` or `F(B)` | Native and public query `R.E`; read the evaluated direct include edge in `R`. |
| Declaration | `module F()=struct exception E end` then `module R=F()` and `module S=F()` | Query `R.E`/`S.E`; native same-instance match and cross-instance mismatch, both polarities. Read the actual declaration binding with its allocation context. |

Keep include direct in the functor body for this minimal test. The nested
ordinary-structure evaluation defect has its own fixture; do not make an
absent nested event hide the edge-read regression.

For the open probe, use the actual existing `exception_identity_for_name`
closure captured from that live analysis, its existing `reference_node` and
`inherited_instance` parameters, the compiler-derived `Found` declaration
object from the same live `nodes` table, its exact position, and the actual
`R` allocation. The native alias is an independent witness for this precise
lexical lookup. Do not use root-level `query_paths=("E",)` as a replacement:
that would query another scope. Exercise `R.Found` through the public entry
too. Retain these real closures and owning containers at the runtime hook;
execute the additional lexical probe from the normal test driver after the
enclosing analysis returns, before removing the recorders. This avoids running
the resolver recursively inside a profiler callback, where tracing is normally
disabled. Keep its analysis token and compare its still-live state with the
captured pre/post snapshots. All direct closure queries run after the initial
snapshot, are observed as actual calls, and must preserve graph state like the
public queries. The pre-consumer assertion still uses the original boundary,
not the later published snapshot.

The A/B source variation establishes the semantic result and changes the
evaluated actual. It is **not** by itself evidence of reading an evaluated
edge. The read observation above is mandatory. No target poisoning or invented
unresolved identity is needed for this minimal contract.

## 4. Exact owner, frame and slot distinctions

Each comparison below uses independently selected exceptions and both literal
polarities through section 1. Assert exact source-node, callee, allocation,
caller and capture relationships, not only nonempty records or distinct counts.
Queries for two exception paths may share one native fixture, but retain each
query and each native witness as a distinct case.

### Callee and caller/capture matrix

Retain a direct nested `Outer(X)` body that defines `Inner(Y)` and evaluates
`M=Inner(X)`. Instantiate with `A` and `B`. Expect four applications and
`M`'s caller and capture both equal its owning `Outer` allocation. Compare its
exported exception with the selected independent actual.

For parameter-selected callees, use:

```ocaml
module Outer(X:sig exception E end)=struct
  module Inner(Y:sig exception E end)=struct
    exception Capture=X.E
    exception Actual=Y.E
  end
end
module R=Outer(A)
module S=Outer(B)
module Call(F:sig
  module Inner:functor(Y:sig exception E end)->sig
    exception Capture
    exception Actual
  end
end)(Z:sig exception E end)=struct module M=F.Inner(Z) end
module C=Call(R)(B)
module D=Call(S)(A)
```

Expect six applications. `C.M` has caller `C`, capture `R`, `Capture=A.E`
and `Actual=B.E`; `D.M` has caller `D`, capture `S`, and the inverse selected
exceptions. Check all four semantic relationships, including the mismatches.

For both missing caller/capture axes in one small source, use this alternative
`Outer`, after the common `A/B` prefix:

```ocaml
module Outer(X:sig exception E end)=struct
  module Inner()=struct exception E=X.E end
end
module R=Outer(A)
module S=Outer(B)
module Call()=struct
  module L=R.Inner()
  module M=S.Inner()
end
module C=Call()
module D=Call()
```

Expect eight evaluations in source execution order:
`R, S, C, C.L, C.M, D, D.L, D.M`. Within `C`, `L/M` share the caller and
have distinct captures `R/S`. Across `C.L/D.L`, callers differ and capture
is exactly `R`. `C.L.E` and `D.L.E` match `A.E`; `C.M.E` and `D.M.E` match
`B.E`. Allocation identities remain distinct even where exception aliases agree.

### Nearer frame, inner parameter and declaration time

Use separate small controls so a global name or another feature cannot mask
the selected binding:

```ocaml
module Outer(X:sig exception E end)=struct
  module Scope=struct
    module X=B
    module Inner(Y:sig exception E end)=struct
      exception Near=X.E
      exception Arg=Y.E
    end
  end
end
module R=Outer(A)
module I=R.Scope.Inner(A)
```

Here `I.Near=B.E` and `I.Arg=A.E`: the nearer `Scope.X` wins over captured
`Outer.X`. In another source use:

```ocaml
module Outer(X:sig exception E end)=struct
  module Inner(X:sig exception E end)=struct exception E=X.E end
end
module R=Outer(A)
module I=R.Inner(B)
```

Require `I.E=B.E`. The captured-parameter paired source changes only the inner
formal declaration to `Inner(Y:sig exception E end)`, while keeping
`exception E=X.E`; it must select `A.E`. Freeze and natively validate both
concrete sources, not a name-only assertion.

For declaration time, use:

```ocaml
exception E=Stdlib.Not_found
module Outer()=struct
  exception Before=E
  exception E
  module Inner()=struct exception After=E end
end
module R=Outer()
module I=R.Inner()
```

Require `R.Before=Stdlib.Not_found`, `I.After=R.E`, and
`I.After<>Stdlib.Not_found`. Merely finding a later declaration cannot satisfy
any of these native/consumer/query comparisons.

### Unit, anonymous and repeated slots

```ocaml
module Make()(_:sig end)(X:sig exception E end)(X:sig exception E end)=struct
  exception E=X.E
end
module R=Make()(struct end)(A)(B)
module S=Make()(struct end)(B)(A)
```

Retain all four slot indices and the existing parameter names
`$anonymous-0`, `$anonymous-1`, `X`, `X`. Match the actual ordered argument
nodes to the compiler inventory and exact source spans; do not demand a
non-null module identity for the unit/anonymous arguments. Require the third
and fourth argument identities to be `A/B` for `R` and `B/A` for `S`.
Native and production semantics must show `R.E=B.E` and `S.E=A.E`, with
opposite-exception nonmatches. This detects a repeated-name collapse that
slot-presence or self-catch tests would miss.

## 5. Accepted, unresolved, refused and new-input states

Keep the existing API's states; do not require a new status or output field.

- **Accepted query:** valid authenticated source/program/inventory; real
  `query_results` has `status="proven"` and the exact native-supported
  exception identity. Consumer flow is separately `proven` or `nonflow`
  according to the actual selected literal, not according to query acceptance.
- **Supported unresolved query:** compile/run an otherwise valid source that
  never references `Missing` at runtime, then ask the diagnostic API for
  `Missing.E`. Require its existing `unresolved` result and null identity;
  existing graph identities and evaluation counts must stay unchanged.
- **Refused occurrence:** start with an actual accepted report, alter the
  program occurrence's producer identity/span so no authentic call argument
  binds it, and call the existing graph API. Require empty application and
  allocation dictionaries plus the existing `unresolved-input` diagnostic.
  Do not accept an arbitrary same-path call or count a new missing status field.
- **New input:** run two fully authenticated bundles sequentially at the same
  physical fixture path, with distinct bytes and independently different
  native exception results. Observe separate live analyses, query the same
  exported path, and assert the second identity/flow from its own native
  witness. Interleave the refused occurrence and the existing empty-new-input
  refusal, then re-query the second valid input. No prior graph may serve the
  second input or survive in a refused snapshot. Include the no-argument
  diagnostic snapshot immediately after refusal to verify that it is empty.
- **Invalid recursive cycle:** retain the old specimen only as a separately
  labelled compiler diagnostic after native positive setup succeeds. Record
  its exact exit and source-located diagnostic. It contributes neither a
  supported resolver case nor an intended semantic red.

## Acceptance checklist for the next fresh reviewer

1. Exact production base, test-only ACL, clean immutable red commit, and every
   logical leaf/command/outcome retained; no reliance on the rejected A45 file.
2. Every supported source compiles/links/runs, checks fresh, has zero
   obligations, and compares the exact production consumer with native output.
3. The pre-consumer observer fires at the actual compilation-local boundary;
   the ordinary/nested base failures are incomplete live evaluation, with real
   post-boundary resolver work recorded. Opposite/repeated schedules assert
   exact identities and unchanged graph state, not output-field existence.
4. All four edge families have native positive/nonmatch controls and observed
   reads at the real lookup seam. Zero-read negatives use existing live records;
   source substitution or a copied diagnostic graph does not provide the proof.
5. Direct/parameter-selected callee owners, both caller/capture axes, nearer
   frames, declaration time, inner parameters and all four slots have the
   exact distinctions above. No self-catch or record-presence substitute.
6. Accepted/unresolved/refused/new-input cases use existing APIs and actual
   source evidence; invalid cycles and failed setup remain diagnostic only.
7. Run focused tests serially with explicit timeouts and fresh Python imports
   (the base tracks bytecode). Rebuild the native helper from the pinned source
   if needed. No heavyweight lane gate is required for red acceptance.

The next reviewer must independently verify the observer as well as the
assertions. This design's author must not review the resulting candidate.
