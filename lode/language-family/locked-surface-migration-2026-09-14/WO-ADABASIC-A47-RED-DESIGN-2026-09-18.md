# A47-RED — complete live evaluated-resolution contract

## Decision, authority and write boundary

Author a new test-only A47 candidate. Correct R1–R5 in the A46 rejection
[report](../../critical-review/adabasic-stage0-r7-slice46-red-astra-2026-09-18/REVIEW.md),
controller commit `e053ca75cdb56b167d1c490f5e9fb2a6fb4e67d4`.
The rejected A46 candidate is `9e6c42d80f38b74b6cc50134266f28778cd0132a`.
This work order makes the missing assertions explicit; it does not accept a
red candidate or open production ACLs.

- Production base: `27adeb8011d55a650efa0af8d1fad9037595ea29` in the AdaBasic
  lane repository, not the controller repository's object database.
- Proposed fresh author worktree:
  `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice47-astra`;
  branch `family/adabasic-stage0-r7-slice47-astra`.
- Author ACL: `Makefile` and new `fixtures/test_slice47.py` only. Add one
  self-documented, phony `test-slice47` target; preserve existing targets.
- Preserve the A46 checkout, commit, complete source controls and review.
  Start from the production base. Do not import `fixtures.test_slice45` or
  `fixtures.test_slice46`: neither is in that base. The existing
  `fixtures.test_slice38._fixture` is an available helper.
- Use Astra for the author and a different fresh Astra for red review.
  This design's author must not review the resulting candidate.
- No production edit, existing-test expectation change, new public API or
  graph field, held-test correction, heavyweight lane gate or push. In
  particular, H-ADABASIC-01 stays held. Correct R1 only in the new test;
  do not rewrite the rejected A46 artifact.

The Stage 0 reset and A46 work order remain provenance. Where this document
specifies a correction, use this contract. Every source below is a design
specimen until the author records native validation. This design pass ran no
tests or compilation and claims no new base result.

## 1. Preserve the authentic controls and separate all results

Keep A46's complete 167-byte `CONTRACT Review` literal, including its final
newline, and the 13-byte `ordinary text` literal. Keep the exact A46 ordinary,
nested, direct-owner, parameter-selected, nearer-frame and slot source bytes
as historical controls. Preserve all 28 executed supported `_case` leaves
from the review audit, including their full final `let ()=print_int n` line.
Keep the rejected recursive specimen in its separate diagnostic class.
Do not relabel an unexecuted A46 loop tail as a successful control.

For a logical comparison `(raised, caught, matches)`, generate two concrete
sources, one for each `program_on_catch` value. The branch is exactly:

```ocaml
let n=String.length (try raise RAISED with CAUGHT -> FIRST | _ -> SECOND)
let ()=print_int n
```

`RAISED` and `CAUGHT` are the specified paths; `FIRST` and `SECOND` are the
actual complete literals. Never compile these placeholders. Expected stdout
is `167` exactly when `matches == program_on_catch`, otherwise `13`.
The independent source relationship defines `matches`; native execution
validates it. The producer, graph and checker cannot supply that expectation.

Freeze a deterministic registry before execution. Each expanded leaf has a
unique ID, source-family/variant, raised and caught paths, expected match,
literal placement, requested paths and schedule, exact full source bytes and
hash, physical path, and expected declarations/applications/argument spans.
Expand every table below into real leaves, not comments or claimed counts.
Different native comparisons, polarities and schedules must all be visible.
Identical controls may share retained bytes, but every result references its
exact source hash and case ID.

For **each** supported leaf collect separate terminal receipts for:

1. Native compile and execution: compile the full registered bytes, including
   the print line, with `ocamlc -o <exe> <source>`; execute that binary.
   Each subprocess has a 10-second timeout. Retain resolved tool/version,
   cwd, argv, timeout, exit, both streams even when empty, exact bytes and
   hash. Require both exits 0 and the exact expected stdout.
2. Authentic report/inventory generation from those same bytes and a frozen
   authenticated source bundle. Retain bundle/report hashes and source pin.
3. Fresh real `lib.checker.check` with its normal compiler-libs validation;
   require `[]`. Retain its actual result independently.
4. Real `lib.virtual_hosts._consumer_edges` for the authentic occurrence;
   require its Boolean result to equal `native_stdout == b"167"` and retain
   the actual edges and exact call join.
5. Real `lib.evaluator.extract` on the authenticated input; require the actual
   obligations list to be `[]`. Retain it independently of checker or flow
   success.
6. Live graph, identity, read and count assertions applicable to that leaf.

Native execution runs before producer-dependent assertions. A checker failure
must not skip flow or extraction; a flow failure must not skip graph probes.
Use independent copies where an API mutates its input. Collect results before
asserting, then use individual tests or continuing `subTest` boundaries for
each assertion and analysis. No early `assert` inside a shared `_case` may
discard the remaining receipts or later matrix rows. If a prerequisite is
unavailable, record the dependent result as blocked with the concrete cause;
that leaf is incomplete, not an intended semantic red.

Retain successful receipts as well as failures in a complete JSON-serializable
manifest. Encode bytes explicitly (for example base64 plus SHA-256); encode
tuple-keyed maps as entry arrays, sets deterministically, and code/object
identities as side-table tokens with source location. Do not use `repr` as a
replacement for recoverable source bytes. Verify registry/result ID equality,
all mandatory stage entries, JSON round-trip and hashes before freezing the
candidate. The manifest must survive process exit; it cannot exist only in
temporary objects or an exception message. Runtime evidence is external to
the author write ACL and is preserved by the controller with the review.

### Exact call and declaration joins, including nonflow

Locate the program literal and `String.length` application from registered
byte spans in the exact compiled source. Join those spans to the authentic
compiler nodes, their structural parent/argument relationship, the inventory
call `id`/`node_id`/host and its argument node/span. Require exactly the
selected occurrence and selected call before probing flow, even when the
expected edge set is empty. A same-path search or “any call with this host”
does not establish that join. For flow leaves, each selected consumer edge's
existing `call_id`/`host_id` must join that exact call. Do not demand a
nonexistent consumer-edge `node_id`.

Register each relevant declaration, application site and formal/actual slot
by source bytes, span and enclosing source structure. Cross-check those with
the compiler inventory. Bind the expected exported identity to that selected
declaration and, for generative exceptions, its expected owning allocation.
The first produced graph must not become the expected identity oracle.
Compare actual opaque identities exactly within an input and across its
schedules; different polarity sources have their own span registry.

## 2. Correct identity and polarity matrix (R1)

Use `module F()=struct exception E end`, followed by `module R=F()` and
`module S=F()`. Each table row runs both literal placements, both authentic
exception queries, and the selected declaration-read assertion in section 3.

| Raised | Caught | Match | Required identity relationship |
| --- | --- | --- | --- |
| `R.E` | `R.E` | true | equal; same declaration and R allocation |
| `S.E` | `S.E` | true | equal; same declaration and S allocation |
| `R.E` | `S.E` | false | unequal; same declaration, distinct R/S allocations |
| `S.E` | `R.E` | false | unequal; same declaration, distinct S/R allocations |

Never assert unconditional inequality. Assert the identity relationship and
the selected binding reads in separate continuing boundaries so a zero-read
failure cannot hide a wrong same-instance oracle or the cross-instance cases.

## 3. Selected live-record reads, with calibrated attribution (R2)

Anchor each analysis by the real `_ast_flow_analysis.__code__` and a fresh
analysis token. Capture the actual nested function objects from that live
outer frame, not functions chosen only by `co_name`. Keep its live containers
and closure registrations until all scheduled direct probes finish, even
after the outer frame returns. An outer-frame exit ends its stack lifetime;
it must not delete the retained closure's analysis association.

At the return of that frame's actual `pre_evaluate_applications` function,
before the outer frame resumes, identify the selected existing record:

- For open/alias/include, use the actual event dictionary in
  `application_records[selected_allocation]["events"]`, joined by its
  `node_id`, exact source span and kind. Observe reads of its existing
  `target` value. Reading its list, another application event, or just its
  `kind` is insufficient.
- For declarations, use the selected existing binding dictionary in the live
  lexical environment, joined to the declaration's exact node/span/frame.
  Require a read of the selected exception binding's existing `node_id` (or
  a selected module binding's `identity`), together with the declaration
  position/alias reads used by that lookup. Position, name or kind reads alone
  are insufficient. Record the resolver's owning allocation. An exception binding need
  not have a module `identity` or any `target` field. The R/S distinction
  comes from the real allocation context, not an invented binding field.

A test-local transparent dictionary recorder may replace that record in its
owning live collection. Retain original-to-wrapper identity in a side table;
preserve all semantic keys/values and container aliases, and restore the
original in `finally`. Do not replace whole lists as the read oracle, add
semantic fields, poison targets, patch a resolver return, or feed a snapshot
back to production. Record ordinary field reads (`get`, indexing, relevant
items/values iteration) without changing dictionary behavior. If a read form
cannot be observed transparently, report the seam gap rather than call it red.

Each qualifying read receipt must contain analysis token, query token,
selected record token and owning collection, field/operation, compiler source
node/span, lexical frame/allocation, and the **production reader code object**.
Walk past recorder helper frames; `_read`, `__iter__`, `__getitem__`, `__len__`
or a test callback cannot be the production reader. Count only when a captured
authentic resolver frame is active in the selected query and selected
analysis. Exclude observer snapshots/calibration, publication/deepcopy,
checker replay, construction and every other analysis. A global `reading`
Boolean that remains true after the boundary is prohibited.

While the outer frame is live, use its stack/closure ownership. For a retained
closure invoked later, the normal driver activates its registered analysis
and query context around the **actual captured closure** call, checks the
live closure cells against the retained containers, and observes its real
call/return frames. Clear that context in `finally`. Never accept a driver
activation alone as a resolver call. The closure's return must produce both
a call receipt and a same-analysis query-return snapshot.

Required observer controls, separate from semantic assertions:

1. Read/iterate the exact wrapped live record from the observer/test driver
   with no resolver active, including after public-wrapper return. Require
   zero qualifying reads. Also take snapshots and run publication/deepcopy;
   those must not add qualifying reads even if a query context surrounds them.
2. Calibrate the recorder's raw read mechanism outside the semantic count,
   and verify a real query entry/return is captured. Raw calibration reads
   are explicitly not semantic positive evidence.
3. Require an unrelated record/list read never to satisfy the selected-record
   predicate. Audit the recorded production frame and selected field directly.
4. For every read fixture variant, compare uninstrumented and instrumented
   native/consumer/query results and complete graph values under the same
   schedule. They must agree. Restore the prior profiler/tracer and every
   wrapped record even on failure.

The base semantic negative is a real successful resolver call with the
native-supported answer but zero qualifying reads of the selected evaluated
record. Require the selected record to exist before evaluating that negative.
Missing setup, unobserved closure calls and observer self-reads are harness
failures. A future passing implementation must have positive selected reads
and correct answers; a positive raw calibration alone never passes that test.

### Exact edge sources and complete comparisons

Every open/alias/include source begins with both declarations:

```ocaml
module A=struct exception E end
module B=struct exception E=Stdlib.Not_found end
```

For each following body, freeze two sources: `module R=F(A)` and `F(B)`.
For **each** source compare its exported exception with both `A.E` and
`Stdlib.Not_found`, in both literal placements: eight semantic/read leaves
per edge family. A actual matches A only; B actual matches Not_found only.

| Family | Exact functor body | Native/public exception | Selected read/probe |
| --- | --- | --- | --- |
| Open | `module F(X:sig exception E end)=struct open X exception Found=E end` | `R.Found` | existing evaluated `open X` target; lexical `E` at the actual Found declaration |
| Alias | `module F(X:sig exception E end)=struct module Alias=X end` | `R.Alias.E` | existing Alias event target in R |
| Include | `module F(X:sig exception E end)=struct include X end` | `R.E` | existing direct include target in R |
| Declaration | section 2's complete source | `R.E` and `S.E` | selected declaration binding, with actual R/S allocation |

Keep include direct in the functor body. Do not replace `open X` with
`exception Found=X.E`. The latter's old native controls remain historical
controls, but do not cover the open seam.

For open, call the captured `exception_identity_for_name` with `"E"`, the
actual Found declaration position and compiler node via `reference_node`,
and R's live allocation via `inherited_instance`. Execute from the normal
driver after outer return while registrations and wrappers remain alive;
do not recurse from a profiler callback. Check its exact answer against the
native `R.Found` witness and separately exercise public `R.Found`. Require a
nonzero observed call count and a before/return/after snapshot for that direct
probe. Root `query_paths=("E",)` is a different scope and is not a substitute.

## 4. Same-analysis pre/query/post stability (R3)

Snapshot the live outer state at pre-evaluation return, at every top-level
requested query return, at consumer `result` return, after publication and at
outer return. For retained direct closure probes add immediate pre/post
snapshots of those same live containers. Assert exactly one pre-evaluation
boundary per accepted analysis, ordered before explicit queries and the
consumer result. Observe every analysis created by each public call; A46's
accepted `_resolution_graph` calls produced two. Report every invocation
separately, including the selection analysis without explicit query paths;
do not silently test only the first or combine their event counts.

The stable snapshot includes lexical frames/parents/environments with their
bindings/events; declaration parents; module/functor values; application
records/environments/roots; allocation IDs and sources; callee edges;
evaluated applications; evaluation trace; unresolved and cycle state. Include
parameter values and caller/capture links wherever the live representation
stores them. Publication-only projections are supplementary checks, never
the source of live assertions.

Compare the entire semantic snapshot unchanged after each query and consumer
return. Exclude only explicitly named diagnostic query metadata: public
`query_order`, `query_schedule`, `query_trace`, `query_results`, and the live
`evaluated_exception_edges` diagnostic answer accumulator. Record/check the
accumulator's requested answers separately. Do not remove evaluation trace,
callee/parameter state, unresolved/cycle state or any field merely because
the base changes it. Snapshot with observer recording suppressed and record
the suppression, so the observer cannot create its own read evidence.

Observe real construction requests by captured live code objects
(`application_instance`, `materialize_application`, pre-evaluation) separately
from query requests (`exception_identity_for_name`, module resolution).
Count actual body evaluations by the real `c_call` to `set.add` whose bound
`__self__` is that analysis's `evaluated_applications`, after its memoization
guard. Record allocation creation separately. A helper entry may be a cache
hit; unchanged `set.add` count cannot excuse a new allocation or application.
Require exact pre-boundary body/allocation counts and zero additions after
the boundary. Positive query calls must still occur; “zero calls” is not the
contract. Do not infer body counts from `evaluation_trace` alone.

Preserve these exact A46 sources:

```ocaml
module Make()=struct exception E end
module R=struct module M=Make() end
module S=struct module M=Make() end
```

```ocaml
module Inner(Y:sig exception E end)=struct exception E=Y.E end
module Outer(X:sig exception E end)=struct module Box=struct module M=Inner(X) end end
module A=struct exception E end
module B=struct exception E=Stdlib.Not_found end
module R=Outer(A)
module S=Outer(B)
```

| Source | Required pre-evaluated application/body order | Preserved A46 base observation per public-wrapper analysis |
| --- | --- | --- |
| Ordinary | `R.M, S.M` (2 each) | applications 0 → 1; body adds 0 → 0 |
| Nested | `R, R.Box.M, S, S.Box.M` (4 each) | applications 2 → 3; body adds 2 → 2 |

Ordinary R/S are lexical structures, not applications: each M's caller joins
its own R/S lexical environment, with no invented R/S allocation. Nested
R.Box.M/S.Box.M callers join the corresponding R/S allocation. Their callee
is the registered root Inner; keep the definition's lexical owner distinct
from the caller allocation and assert the existing capture representation
against that relationship. Do not infer a captured functor declaration merely
from a nonnull `captured_environment` field.

For ordinary compare every R/S self/cross exception pair as in section 2,
using `R.M.E`/`S.M.E`. For nested compare each exported exception against
both `A.E` and `Stdlib.Not_found`. Run both literal placements for each.

Each exact source/polarity has these actual resolver schedules in fresh
analyses, with `query_order` both forward and reverse: `(p,q)`, `(q,p)`,
`(p,p,q,p)` and `(q,q,p,q)`, where p/q are the R/S exception paths. Keep
duplicates in the call/result registry. Also use the captured authentic
module resolver from the normal driver for root-first and inner-first
schedules: `R, R.M, S, S.M` and its reverse for ordinary; `R, R.Box,
R.Box.M, S, S.Box, S.Box.M` and its reverse for nested. Use the authentic
consumer reference node/position; pair each module lookup with its exported
exception query. Module lookup is not an exception query for bare `R`.

All schedules must retain exact stable opaque identities, joined to the
independent source-ordered application/declaration registry. Assert the
expected pre-count, every query stability comparison, consumer stability,
exact body counts and every analysis independently, even when all are red.

## 5. Exact owner, caller/capture, frame and slot matrix (R4)

Every exported path below is a separate native/query comparison against its
matching independent exception **and its distinct alternative**, in both
literal placements. Use the common A/B prefix from section 3 unless the
source explicitly declares its own top-level exception. Run the live-state
checks for these sources too. Assert total applications, each source site,
callee declaration and caller/capture link by registry join, not membership
in A/B, nonempty fields, filtered counts or “at least one unequal pair”.
Root callers join their actual lexical environment; nested callers and
captures join their specified allocation. Distinct source allocations remain
distinct when their exception aliases are equal.
For root-defined Outer/Call/Make/F applications invoked at top level, require
the exact registered root caller frame/environment and absent captured
allocation. For exported Inner invoked at top level, require the root caller
and its defining R/S captured allocation. Join the callee's declaration frame
as well; the allocation does not replace that lexical owner.

### Direct nested and parameter-selected callees

Retain the A46 direct source:

```ocaml
module Outer(X:sig exception E end)=struct
  module Inner(Y:sig exception E end)=struct
    exception Capture=X.E exception Actual=Y.E
  end
  module M=Inner(X)
end
module R=Outer(A)
module S=Outer(B)
```

Exactly four evaluations: `R, R.M, S, S.M`. Both M callee nodes are the
registered Inner declaration. R.M caller/capture is R and actual Y is A;
S.M caller/capture is S and actual Y is B. Test `R.M.Capture`, `R.M.Actual`
against A/B (A matches), and both S paths against A/B (B matches).

For parameter-selected callees, use that Outer with its `module M=Inner(X)`
line omitted, then R/S as above and:

```ocaml
module Call(F:sig
  module Inner:functor(Y:sig exception E end)->sig
    exception Capture exception Actual
  end
end)(Z:sig exception E end)=struct module M=F.Inner(Z) end
module C=Call(R)(B)
module D=Call(S)(A)
```

Exactly six evaluations: `R, S, C, C.M, D, D.M`. C actual slots select R/B;
D selects S/A. C.M callee is R's captured Inner, caller C, capture R, Y=B;
D.M callee is S's captured Inner, caller D, capture S, Y=A. Test all four:
`C.M.Capture=A.E`, `C.M.Actual=B.E`, `D.M.Capture=B.E`, `D.M.Actual=A.E`,
plus each opposite-exception nonmatch and both placements.

### Both caller/capture axes

```ocaml
module Outer(X:sig exception E end)=struct
  module Inner()=struct exception E=X.E end
end
module R=Outer(A)
module S=Outer(B)
module Call()=struct module L=R.Inner() module M=S.Inner() end
module C=Call()
module D=Call()
```

Exactly eight evaluations: `R,S,C,C.L,C.M,D,D.L,D.M`. Within each C/D,
L/M have the same caller and captures R/S respectively. Across C.L/D.L the
callers differ and capture is exactly R; across C.M/D.M capture is exactly S.
Test all four exports against A/B: L matches A, M matches B. Require each
distinct allocation, source application and captured callee, even though L
instances share an alias and M instances share another alias.

### Nearer frame, same-named inner formal and declaration time

Retain the exact A46 nearer-frame source, including its otherwise unrelated
top-level `exception E=Stdlib.Not_found`, as a control. Its Outer body is:

```ocaml
module Outer(X:sig exception E end)=struct
  module Scope=struct module X=B
    module Inner(Y:sig exception E end)=struct
      exception Near=X.E exception Arg=Y.E
    end
  end
end
module R=Outer(A)
module I=R.Scope.Inner(A)
```

Test `I.Near` against B/A (B matches) and `I.Arg` against A/B (A matches),
plus preserve the A46 `I.Near` versus `Stdlib.Not_found` witness. Bind Near
to Scope.X's nearer frame and Arg to I's inner formal Y, not Outer.X or the
unrelated top-level E. Exactly two applications R/I; I's caller is the root
call environment, its captured allocation is R, and its callee declaration
frame is Scope within Outer. Assert those exact joins, including Scope's
nearer X binding.

Freeze both following sources, differing only in Inner's formal name:

```ocaml
module Outer(X:sig exception E end)=struct
  module Inner(X:sig exception E end)=struct exception E=X.E end
end
module R=Outer(A)
module I=R.Inner(B)
```

The shown source selects B; replacing only formal `Inner(X:` with `Inner(Y:`
selects captured A. Test each `I.E` against A and B in both placements; join
the chosen binding's exact frame/slot. Both have two applications R/I.

Retain the A46 declaration-time source:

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

Two applications R/I. Test `R.Before` versus `Stdlib.Not_found` (match) and
`R.E` (nonmatch); test `I.After` versus `R.E` (match) and
`Stdlib.Not_found` (nonmatch). Both placements apply to all four rows. Join
Before to the earlier top-level declaration and After to Outer.E with R's
allocation. A later same-spelled declaration cannot stand in for the earlier
binding. All rows must execute after a nearer-frame failure.

### Unit, anonymous and repeated slots

```ocaml
module Make()(_:sig end)(X:sig exception E end)(X:sig exception E end)=struct
  exception E=X.E
end
module R=Make()(struct end)(A)(B)
module S=Make()(struct end)(B)(A)
```

Two applications R/S. Require each allocation's four slots in order:
indices `0,1,2,3`, names `$anonymous-0,$anonymous-1,X,X`. Join every formal
and ordered actual argument node/span to the exact compiler inventory,
including unit and anonymous structures. Do not invent a nonnull module
identity for those first two arguments. Assert R's slots 2/3 are A/B and
S's are B/A, independently in the live record and its published projection.
Test R.E versus B (match)/A (nonmatch), S.E versus A (match)/B (nonmatch),
both placements. Finding one four-slot environment does not satisfy either
allocation's contract; a repeated-name dictionary collapse must fail.

## 6. Accepted, unresolved, refused and new-input matrix (R4)

Use existing APIs and states. All valid source controls retain the six
independent receipts in section 1; a deliberately refused occurrence is a
separate API probe against its authenticated valid donor, not a native source.

| State | Exact required result and stability |
| --- | --- |
| Accepted query, flow | `status="proven"`, exact independently selected identity; native 167 and selected consumer edge present |
| Accepted query, nonflow | same proven identity contract; native 13 and selected consumer edge absent |
| Supported unresolved query | valid compiling/running source with no runtime Missing reference; query `Missing.E` gives existing unresolved/null result; live semantic graph and body/allocation counts unchanged |
| Refused occurrence | alter the valid occurrence's producer ID and span so no compiler-derived argument binds it; empty application/allocation maps and existing `unresolved-input` diagnostic |
| Empty new input | `_resolution_graph({"path":"new-input.ml"}, {"calls":[]})`; same empty maps and unresolved-input behavior |
| No-argument snapshot after each refusal | `_resolution_graph()` returns that empty refused snapshot, with no earlier accepted identities |

Exercise unresolved on the nonempty direct F/R/S source in section 2 as well
as preserving A46's small successful unresolved control. Run accepted queries,
Missing.E and repeated accepted queries within one retained live analysis;
compare every pre/return/post snapshot. A correct unresolved answer alone
does not prove graph preservation. Never require a new output status/field.

For the new-input case use one real fixture path, e.g. `input.ml`, with common
A/B declarations and the direct alias body from section 3. Input V1 ends
`module R=F(A)`; V2 ends `module R=F(B)`. The fixed native comparison is
`R.Alias.E` versus `Stdlib.Not_found`; matches are false then true. Run the
whole sequence for each literal placement, so native flow flips in opposite
directions. These are two distinct complete source byte strings, reports,
authenticated bundles and source pins, at the **same physical path**.

Sequence: authenticate/compile/query V1; replace physical bytes and build
fresh authenticated V2; compile/query V2; refuse a forged V2 occurrence;
read its no-argument snapshot; submit empty new input; read its no-argument
snapshot; re-query the saved authentic V2 bundle and its same exported path.
Observe distinct analysis tokens and bind each accepted result to its own
source bytes and native witness. Re-querying V2 must still select B and keep
its stable V2 identities. Neither a cached V1 graph nor an empty refusal may
satisfy that result. Do not use an ad hoc dictionary labelled “new input” as
a replacement for the actual second authenticated bundle.

Preserve A46's invalid recursive module specimen only as a native compiler
diagnostic. Its reviewed native exit was 2 with a module-signature mismatch
at line 1, characters 70–100. Retain exact source/argv/streams/location and
keep it outside supported resolver and intended semantic-red totals.

## 7. Base evidence, bounded author run and fresh acceptance

Preserved A46 evidence, not new A47 results:

- `make build` passed on OCaml 5.3.0/Python 3.12.10; native helper rebuilt
  from the pinned source. Focused suite: 15 methods, 8 failure records,
  0 errors, make exit 2/unittest exit 1. Seven methods failed.
- All 28 executed supported native leaves compiled/ran successfully, passed
  fresh checking and had zero extraction obligations. Twenty-seven agreed
  with real consumer flow. `I.Near` versus Not_found, program on catch,
  printed 167 while `_consumer_edges` returned `[]`.
- Ordinary/nested live application and body counts are recorded in section 4.
  The published forward/reverse nested graphs differed.
- Six instrumented/uninstrumented graphs agreed. All four coarse candidate
  read tests reported zero, but their recorder does not prove selected reads.
  A no-resolver event iteration falsely added one read labelled `__iter__`.
  The retained authentic open closure produced zero additional call and
  snapshot records. Do not preserve either observer defect as a valid oracle.
- The A46 declaration same-instance query returned the same identity twice,
  `decl:allocation-1|exception-declaration@18:29`; native stdout was 167.
  Its hidden unconditional inequality assertion was wrong.

The author must record the **actual A47 exact-base result for every leaf**.
Do not predict unrun failures from this design or transplant A46's aggregate
counts. Setup failures and wrong expectations cannot qualify a red candidate.
Existing passing controls stay passing; intended semantic negatives must
name their real result disagreement, live mutation or calibrated zero read.

When the controller schedules the focused run, use the existing pinned Nix
toolchain, rebuild the helper via bounded `make build`, then run only the
new `make test-slice47` with fresh `PYTHONPYCACHEPREFIX` (the base tracks
bytecode). Keep subprocesses serial and explicitly bounded; use a declared
focused-suite wall-clock limit large enough to complete the expanded registry,
and record it. A timeout is incomplete evidence, not semantic red. Preserve
live output and the full result manifest. Do not run the accumulated lane gate
or Dune qualification. No tests or compilation are authorized for this design
pass itself.

Fresh reviewer acceptance checklist:

1. Immutable exact-base candidate; two-file ACL; preserved A46 controls;
   every registry leaf and stage receipt present, recoverable and correctly
   hashed against the **complete** compiled/inventoried source.
2. Correct same-instance equality and cross-instance inequality, both
   placements; no read failure hides the identity assertion.
3. All four selected record families and A/B/match/nonmatch/placement rows;
   exact target or binding reads with correct reader/allocation attribution;
   zero self-read controls; actual retained-closure call/return observations.
4. Every analysis has its real pre-query boundary, exact body/allocation
   counts and same-live-state comparisons after every query and consumer;
   complete repeated/reversed/root-first/inner-first schedules and independent
   source/identity joins.
5. Exact direct and parameter-selected owners; both caller/capture axes;
   nearer frame, inner-formal/captured-formal pair, declaration-time negative;
   both allocations' complete ordered slot/actual joins and native matrices.
6. Accepted flow/nonflow, nonempty supported unresolved, both refusals and
   immediate no-argument snapshots; two actual same-path authenticated inputs,
   interleaving and V2 replay, with their independent native results.
7. Separate native, producer, fresh checker, exact consumer and zero-obligation
   receipts for successes and failures; no loop tail or stage hidden by an
   earlier assertion; exact base outcomes classified without invented APIs.

Only a different fresh Astra's acceptance of that immutable red contract may
lead to a later production work order. This document grants no such acceptance.
