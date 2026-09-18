# AdaBasic A46 test-only red review — 2026-09-18

**REJECT** immutable candidate `9e6c42d80f38b74b6cc50134266f28778cd0132a`
against production base `27adeb8011d55a650efa0af8d1fad9037595ea29` and
`lode/language-family/locked-surface-migration-2026-09-14/WO-ADABASIC-A46-RED-DESIGN-2026-09-18.md`.

The candidate exposes real base defects, but it is not the complete A46 red
contract. One assertion requires the wrong identity relationship. The read
observer cannot establish the selected-edge contract. Required live-state,
owner, polarity and new-input cases are missing or stop behind earlier
failures. Production ACLs remain closed. This review does not approve changing
production or existing test expectations.

## Scope and provenance

- Author checkout: `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice46-luna`.
- Candidate parent is exactly the stated base. Author checkout was clean before
  and after review. `git diff --check 27adeb8 9e6c42d` exits 0.
- Complete diff: `Makefile` (3 added/1 removed lines), new
  `fixtures/test_slice46.py` (700 lines). ACL passes; production is unchanged.
- The candidate imports the existing base `fixtures.test_slice38._fixture`.
  It does not import rejected A45 tests.
- Review ran a separate exact-base `git archive`, overlaid only the candidate's
  immutable Makefile/test bytes, and rebuilt the native helper from base source.
  It did not use tracked bytecode: each run used a fresh `PYTHONPYCACHEPREFIX`.
- Nix-provided OCaml 5.3.0 and Python 3.12.10 were already available. Compiler:
  `/nix/store/g33vax2gr1mai9vlrg2zigd17xzvz4h7-ocaml-5.3.0/bin/ocamlc`.
- Runtime evidence is retained at `/tmp/adabasic-a46-astra-review-f_0rhbcj`.
  The commands, raw suite output, source/native receipts and observer probes
  needed for this decision are also recorded below, so the decision does not
  depend only on a scratch path.
- No production changes, accumulated lane gate, heavyweight build or push.
  The only controller change is this review report.

## Blocking findings

### R1 — The declaration test requires unequal identities for the same exception

At `fixtures/test_slice46.py:537`, the first case is `(R.E, R.E, True)`.
After requiring positive binding reads, line 554 unconditionally calls
`assertNotEqual` on the two query identities. A correct implementation must
return equal identities for this same-instance match. The fresh native result
is `167`; both existing query results are
`decl:allocation-1|exception-declaration@18:29`.

The current failure occurs earlier at line 549 because there are zero recorded
binding reads. Thus that real base failure hides a second, incorrect red
expectation. Once reads are implemented, correct same-instance semantics would
still fail. The second `(R.E, S.E, False)` case never executes in this method;
it has no continuing `subTest` boundary. Both literal polarities are also
required by the work order but absent here.

### R2 — List reads do not prove use of the selected evaluated record

`_TransparentEvents` at lines 204–239 wraps entire event/binding lists. It does
not wrap or identify the selected event record, record reads of its existing
`target`, or record declaration fields with the source node and allocation.
The match at lines 505–515 merely finds an event of the requested kind anywhere
in an application whose list was read, using the published graph to classify it.
Reading an unrelated `application` event would satisfy this coarse test.

The recorded `reader_code` is also wrong: `_read` takes only one `f_back`, so it
records the wrapper's `__iter__`, `__getitem__` or `__len__`, not the production
reader. `reading` remains globally true after the first boundary and is not
restricted to active resolver frames, analysis identity or publication phase.
The reviewer calibrated this using an actual live event list after the public
wrapper returned. With **no resolver active**, `next(iter(events))` added one
read with `reader_name="__iter__"` for the first `application` event. This is
an observed false attribution, not a conjecture about a future implementation.

The open closure is authentic and returns the expected base identity, but its
later calls are unobserved: `_profile` removes the outer frame from `_by_outer`
at line 362. The normal-driver `resolver("E", ..., reference_node=Found,
inherited_instance=allocation)` then has no mapped outer frame. The independent
probe measured zero new call records and zero query snapshots for that real
closure query. Its compiler node was `exception-declaration@127:144`, in
`allocation-1`; it returned `decl:exception-declaration@16:27`.

The existing direct-body open/alias/include events **do** contain real evaluated
`target` fields at the boundary. This review found no missing-field/setup error
in these three failures. All four candidate read tests return zero reads, and
the six uninstrumented/instrumented graph controls were identical. Those useful
observations do not establish the mandatory selected-record read contract.
Only actual A and one literal placement are exercised in the open/include/read
rows. The separate native `Found=X.E` row is not the required `open X` variant.
Neither actual B nor both native comparison exceptions/polarities reach each
of the four read seams.

### R3 — Live observation exists, but the required state assertions do not

The observer does reach the real compilation-local pre-evaluation return on
this base. The reviewer checked the recorded nested code object against the
function held in the live `_ast_flow_analysis` frame; they match. The public
wrapper makes two analyses for each reviewed accepted occurrence.

| Source | Live application counts, before → after consumer | Evaluated-body `set.add` counts, before → after |
| --- | --- | --- |
| Ordinary `R.M=Make(); S.M=Make()` | 0 → 1 in each analysis; required pre-count 2 | 0 → 0 |
| Nested `R/S`, each `Box.M=Inner(X)` | 2 → 3 in each analysis; required pre-count 4 | 2 → 2 |

The distinction matters: the late application/allocation creation above does
not imply an additional evaluated-body `set.add`. Both are separately observed.

The candidate's first failed count assertion stops its per-analysis loop, so
it never asserts the second analysis or the later body-count conditions on
this base. It requires only a nonempty pre-add list, not the exact expected
body count. It does not assert one boundary per analysis, ordered before its
explicit query/result calls; most nested entries are selected by name rather
than the captured live function objects.

Although query-return snapshots are captured, no test compares the full
pre/query/post snapshots. The `test_query_paths_do_not_change_live_graph...`
method at line 443 does not install `_LiveObserver` at all: it compares two
published `_resolution_graph` copies. It tests only forward/reverse nested
paths, with no ordinary schedule, repeated path, root-first/inner-first matrix,
independent declaration/span registry or source-ordered allocation oracle.
Query identities are tested for `status="proven"`, not against independently
selected declarations. The open direct probe compares only application records;
it cannot substitute for the missing complete live-state assertions.

### R4 — The work order's ownership and input matrix is incomplete

- Direct nested owner test checks two filtered records, equal caller/capture,
  and an actual named A or B. It does not bind either inner record to the exact
  R/S owner, source application or callee declaration, nor require four total
  applications. The conditional assertion on `actuals[0][1]` is only set
  membership in A/B, not the required source-dependent value.
- Parameter-selected callee test checks nonempty callers/captures and at least
  one unequal pair. Only `C.M.Actual` has a native witness. It does not require
  six applications or the exact `C.M` caller C/capture R and `D.M` caller
  D/capture S with all four Capture/Actual relationships and mismatches.
- The eight-evaluation `R,S,C,C.L,C.M,D,D.L,D.M` fixture, both caller/capture
  axes, and their exact allocation relationships are absent.
- The nearer-frame loop stops at `I.Near`. `I.Arg`, `R.Before` and `I.After`
  are not run by the suite. The separate same-name inner-formal/captured-formal
  pair is absent; `I.After <> Stdlib.Not_found` is absent. These must remain
  unverified, despite the method name claiming broader coverage.
- Slots are checked only by finding *one* four-binding published environment
  with the expected indices/names. There is no R/S-specific actual-value check,
  compiler argument-node/span join, or both literal placements.
- The supported-unresolved test checks the existing unresolved/null result,
  but no live graph/count preservation. The refused occurrence and empty input
  controls correctly use existing APIs and pass. The method named “new input”
  never supplies a second authenticated bundle at the same physical path,
  never checks its different native identity/flow, never interleaves/requeries
  it, and never requests the no-argument diagnostic snapshot after refusal.

### R5 — Results and successful source receipts are not independently frozen

`_case` at lines 110–153 calls report generation before native compilation,
then raises immediately on any checker/extraction/flow failure. There is no
persistent case/source/polarity/schedule registry, no complete result stream,
and no independent recording of remaining results after failure. Successful
local receipts are discarded. Several loops lack continuing subtests.

`_native` compiles `raw + b"let ()=print_int n\n"`, but its receipt's `source`
and SHA-256 describe only `raw`. Successful compile stdout/stderr are omitted.
For example, `nearer-I.Near` reports
`a365ca27bb9e90e3dfb4c7cbc1f43523195e13b2977a5190845e495f9093c518`, while the
actual complete compiled source hashes to
`2f5ec9c15936941eba2af6d9aa5e6ad775a4728853c66c891ef69869caacf13d`.

The native source and inventoried source do match during actual execution;
the defect is the claimed retained receipt. The independent review audit
records the complete actual compiler input below.

The real checker calls are present and use the base's fresh compiler-libs
validation path. All 28 executed supported `_case` leaves passed fresh checking
and reached zero extraction obligations. Twenty-seven also passed native/flow
comparison; `I.Near` compiled/ran to `167` but `_consumer_edges` returned `[]`.
This is a real base value-resolution disagreement, not invalid source. Its
failure prevents the remaining controls in that method from running.

The call join checks an edge ID/host against any call on the program's path;
it does not independently select and assert the exact compiler-derived
argument node/span required by the work order, especially for nonflow leaves.

## Exact-base execution

All commands below ran serially in
`/tmp/adabasic-a46-astra-review-f_0rhbcj/base`. Native compile/run subprocesses
have 10-second limits. The helper was rebuilt from base source before testing.

```sh
make build
env PYTHONPYCACHEPREFIX=/tmp/adabasic-a46-astra-review-f_0rhbcj/fresh-pycache make test-slice46
env PYTHONPYCACHEPREFIX=/tmp/adabasic-a46-astra-review-f_0rhbcj/probe-pycache PYTHONPATH=. timeout 120 python3 /tmp/adabasic-a46-astra-review-f_0rhbcj/probe.py
env PYTHONPYCACHEPREFIX=/tmp/adabasic-a46-astra-review-f_0rhbcj/audit-pycache PYTHONPATH=. timeout 120 python3 /tmp/adabasic-a46-astra-review-f_0rhbcj/audit.py
```

- `make build`: exit 0; recipe is
  `timeout 120 ocamlfind ocamlopt -package compiler-libs.common,yojson -linkpkg -o bin/ast_inventory.exe bin/ast_inventory.ml`.
- Unmodified focused suite: make exit 2, unittest exit 1; **15 tests, 8 failure
  records, 0 errors**, 19.055 seconds. Seven methods fail (one has two failed
  subtests), eight pass. No timeout or unsupported-source setup failure.
- Observer probe: exit 0. It invokes existing APIs and the unchanged candidate
  observer; it does not alter returned production values. Six actual fixtures
  have equal uninstrumented/instrumented public graphs, and all actual closure
  observations/graph values are retained below.
- Native audit: exit 1; same 15-test/8-failure result, 24.067 seconds. This one
  extra focused run resolves the missing successful-source/argv receipts. Its
  two pass-through wrappers record `_case` arguments/outcomes and real native
  subprocess streams, then return the original values unchanged. It changes
  no production function, expectation, query result or source byte.
- Audit observed 28 supported `_case` invocations: all 28 compile and run exits
  are 0, stdout is exactly `13` or `167`, and all successful compiler/run
  stderr streams are empty. The separately labelled recursive specimen exits
  2 with an authentic module-signature mismatch at line 1, characters 70–100.
  It is only a diagnostic specimen, not a supported resolver or semantic red.

No heavier check would repair these test-contract defects. The next useful
check is a new immutable test-only candidate covering R1–R5, followed by a fresh
independent Astra review of its focused exact-base results. Do not modify this
rejected commit or treat its passing aggregate methods as complete coverage.

## Focused result (trailing spaces omitted)

```text
timeout 300 python3 -m unittest -v fixtures.test_slice46
test_alias_reads_real_evaluated_event (fixtures.test_slice46.Slice46EvaluatedEdgeReads.test_alias_reads_real_evaluated_event) ... FAIL
test_declaration_reads_live_binding_and_distinguishes_instances (fixtures.test_slice46.Slice46EvaluatedEdgeReads.test_declaration_reads_live_binding_and_distinguishes_instances) ... FAIL
test_include_reads_real_evaluated_event (fixtures.test_slice46.Slice46EvaluatedEdgeReads.test_include_reads_real_evaluated_event) ... FAIL
test_open_reads_real_evaluated_event (fixtures.test_slice46.Slice46EvaluatedEdgeReads.test_open_reads_real_evaluated_event) ... FAIL
test_recursive_cycle_is_only_a_native_compiler_diagnostic (fixtures.test_slice46.Slice46InputStates.test_recursive_cycle_is_only_a_native_compiler_diagnostic) ... ok
test_refused_occurrence_and_new_input_do_not_reuse_snapshot (fixtures.test_slice46.Slice46InputStates.test_refused_occurrence_and_new_input_do_not_reuse_snapshot) ... ok
test_supported_unresolved_query_preserves_empty_identity (fixtures.test_slice46.Slice46InputStates.test_supported_unresolved_query_preserves_empty_identity) ... ok
test_pre_consumer_boundary_is_live_and_application_counts_are_exact (fixtures.test_slice46.Slice46LiveBoundary.test_pre_consumer_boundary_is_live_and_application_counts_are_exact) ...
  test_pre_consumer_boundary_is_live_and_application_counts_are_exact (fixtures.test_slice46.Slice46LiveBoundary.test_pre_consumer_boundary_is_live_and_application_counts_are_exact) (source='module Make()=struct') ... FAIL
  test_pre_consumer_boundary_is_live_and_application_counts_are_exact (fixtures.test_slice46.Slice46LiveBoundary.test_pre_consumer_boundary_is_live_and_application_counts_are_exact) (source='module Inner(Y:sig e') ... FAIL
test_query_paths_do_not_change_live_graph_or_query_order_identities (fixtures.test_slice46.Slice46LiveBoundary.test_query_paths_do_not_change_live_graph_or_query_order_identities) ... FAIL
test_each_leaf_has_native_checker_extractor_and_flow_receipt (fixtures.test_slice46.Slice46NativeControls.test_each_leaf_has_native_checker_extractor_and_flow_receipt) ... ok
test_nested_controls_use_both_literal_polarities_and_native_identity (fixtures.test_slice46.Slice46NativeControls.test_nested_controls_use_both_literal_polarities_and_native_identity) ... ok
test_direct_callee_has_exact_caller_and_capture_owner (fixtures.test_slice46.Slice46OwnershipAndSlots.test_direct_callee_has_exact_caller_and_capture_owner) ... ok
test_nearer_frame_declaration_time_and_inner_parameter_are_native (fixtures.test_slice46.Slice46OwnershipAndSlots.test_nearer_frame_declaration_time_and_inner_parameter_are_native) ... FAIL
test_parameter_selected_callee_keeps_caller_capture_and_selected_values (fixtures.test_slice46.Slice46OwnershipAndSlots.test_parameter_selected_callee_keeps_caller_capture_and_selected_values) ... ok
test_unit_anonymous_and_repeated_slots_select_four_authentic_arguments (fixtures.test_slice46.Slice46OwnershipAndSlots.test_unit_anonymous_and_repeated_slots_select_four_authentic_arguments) ... ok

======================================================================
FAIL: test_alias_reads_real_evaluated_event (fixtures.test_slice46.Slice46EvaluatedEdgeReads.test_alias_reads_real_evaluated_event)
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base/fixtures/test_slice46.py", line 524, in test_alias_reads_real_evaluated_event
    self._read_case(
  File "/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base/fixtures/test_slice46.py", line 503, in _read_case
    self.assertTrue(observer.reads,
AssertionError: [] is not true : resolver returned without reading a live event

======================================================================
FAIL: test_declaration_reads_live_binding_and_distinguishes_instances (fixtures.test_slice46.Slice46EvaluatedEdgeReads.test_declaration_reads_live_binding_and_distinguishes_instances)
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base/fixtures/test_slice46.py", line 549, in test_declaration_reads_live_binding_and_distinguishes_instances
    self.assertTrue(binding_reads,
AssertionError: [] is not true : {'raised': 'R.E', 'caught': 'R.E', 'reads': []}

======================================================================
FAIL: test_include_reads_real_evaluated_event (fixtures.test_slice46.Slice46EvaluatedEdgeReads.test_include_reads_real_evaluated_event)
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base/fixtures/test_slice46.py", line 530, in test_include_reads_real_evaluated_event
    self._read_case(
  File "/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base/fixtures/test_slice46.py", line 503, in _read_case
    self.assertTrue(observer.reads,
AssertionError: [] is not true : resolver returned without reading a live event

======================================================================
FAIL: test_open_reads_real_evaluated_event (fixtures.test_slice46.Slice46EvaluatedEdgeReads.test_open_reads_real_evaluated_event)
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base/fixtures/test_slice46.py", line 518, in test_open_reads_real_evaluated_event
    self._read_case(
  File "/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base/fixtures/test_slice46.py", line 503, in _read_case
    self.assertTrue(observer.reads,
AssertionError: [] is not true : resolver returned without reading a live event

======================================================================
FAIL: test_pre_consumer_boundary_is_live_and_application_counts_are_exact (fixtures.test_slice46.Slice46LiveBoundary.test_pre_consumer_boundary_is_live_and_application_counts_are_exact) (source='module Make()=struct')
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base/fixtures/test_slice46.py", line 426, in test_pre_consumer_boundary_is_live_and_application_counts_are_exact
    self.assertEqual(
AssertionError: 0 != 2

======================================================================
FAIL: test_pre_consumer_boundary_is_live_and_application_counts_are_exact (fixtures.test_slice46.Slice46LiveBoundary.test_pre_consumer_boundary_is_live_and_application_counts_are_exact) (source='module Inner(Y:sig e')
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base/fixtures/test_slice46.py", line 426, in test_pre_consumer_boundary_is_live_and_application_counts_are_exact
    self.assertEqual(
AssertionError: 2 != 4

======================================================================
FAIL: test_query_paths_do_not_change_live_graph_or_query_order_identities (fixtures.test_slice46.Slice46LiveBoundary.test_query_paths_do_not_change_live_graph_or_query_order_identities)
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base/fixtures/test_slice46.py", line 454, in test_query_paths_do_not_change_live_graph_or_query_order_identities
    self.assertEqual(_without_query_metadata(forward),
AssertionError: {'fra[5404 chars]tion-1', 'caller': 'allocation-1', 'bindings':[11349 chars]True} != {'fra[5404 chars]tion-2', 'caller': 'allocation-2', 'bindings':[11349 chars]True}
Diff is 53132 characters long. Set self.maxDiff to None to see it.

======================================================================
FAIL: test_nearer_frame_declaration_time_and_inner_parameter_are_native (fixtures.test_slice46.Slice46OwnershipAndSlots.test_nearer_frame_declaration_time_and_inner_parameter_are_native)
----------------------------------------------------------------------
Traceback (most recent call last):
  File "/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base/fixtures/test_slice46.py", line 613, in test_nearer_frame_declaration_time_and_inner_parameter_are_native
    _case(source, raised, caught, matches, True, "nearer-" + raised)
  File "/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base/fixtures/test_slice46.py", line 140, in _case
    raise AssertionError({"label": label, "native": receipt,
AssertionError: {'label': 'nearer-I.Near', 'native': {'label': 'nearer-I.Near', 'compile_argv': ['ocamlc', '-o', '/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-wfky5zs6/probe.exe', '/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-wfky5zs6/probe.ml'], 'run_argv': ['/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-wfky5zs6/probe.exe'], 'compile_exit': 0, 'exit': 0, 'stdout': b'167', 'stderr': b'', 'source': b'exception E=Stdlib.Not_found\nmodule A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule Outer(X:sig exception E end)=struct module Scope=struct module X=B module Inner(Y:sig exception E end)=struct exception Near=X.E exception Arg=Y.E end end end\nmodule R=Outer(A)\nmodule I=R.Scope.Inner(A)\nlet n=String.length (try raise I.Near with Stdlib.Not_found -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> "ordinary text")\n', 'source_sha256': 'a365ca27bb9e90e3dfb4c7cbc1f43523195e13b2977a5190845e495f9093c518'}, 'consumer_edges': []}

----------------------------------------------------------------------
Ran 15 tests in 19.055s

FAILED (failures=8)
make: *** [Makefile:31: test-slice46] Error 1
```

## Observer probe source and output

```python
import copy, hashlib, inspect, json, sys
from collections import Counter
from pathlib import Path
from fixtures import test_slice46 as t
from lib import virtual_hosts as vh
OUT=Path('/tmp/adabasic-a46-astra-review-f_0rhbcj')

def safe(x):
    if isinstance(x,bytes): return {'hex':x.hex(),'utf8':x.decode(errors='replace')}
    if isinstance(x,dict): return {str(k):safe(v) for k,v in x.items()}
    if isinstance(x,(list,tuple,set)): return [safe(v) for v in x]
    if x is None or isinstance(x,(str,int,float,bool)): return x
    return repr(x)

def observe(source,path,caught,matches,kind):
    report,bundle,program,receipt=t._case(source,path,caught,matches,True,'review-'+kind)
    control=vh._resolution_graph(program,report['inventory'],query_paths=(path,caught))
    with t._LiveObserver() as obs:
        instrumented=vh._resolution_graph(program,report['inventory'],query_paths=(path,caught))
        analyses=[]
        for a in obs.analyses:
            aliases={item['name']:item['code'] for item in a['calls']}
            pre=a['outer'].f_locals['pre_evaluate_applications']
            analyses.append({'id':a['id'],'pre_code_authentic':a.get('pre_code') is pre.__code__,
                'pre_count':len(a['boundary']['application_records']),
                'post_count':len(a['post']['application_records']),
                'pre_body_adds':len(a['pre_adds']),'post_body_adds':len(a['post_adds']),
                'requested_paths':a['outer'].f_locals.get('query_paths'),
                'calls':dict(Counter(v['name'] for v in a['calls'])),
                'query_snapshots':len(a['snapshots']),
                'prepost_equal':a['boundary']==a['post'],
                'events':{k:v['events'] for k,v in a['boundary']['application_records'].items()}})
        lexical=None
        if kind=='open':
            a=obs.analyses[-1];f=a['direct_exception_identity'];nodes=a['direct_nodes']
            found=next(n for n in nodes.values() if n['node_kind']=='exception-declaration' and (n.get('detail')or{}).get('name')=='Found')
            alloc=next(iter(a['boundary']['application_records']))
            before=len(a['calls']);snaps_before=len(a['snapshots']);value=f('E',found['location']['start']['cnum'],reference_node=found,inherited_instance=alloc)
            lexical={'identity':value,'analysis_call_delta':len(a['calls'])-before,'snapshot_delta':len(a['snapshots'])-snaps_before,'found_node':found['node_id'],'allocation':alloc}
        reads=safe(obs.reads)
    data={'case':kind,'native':receipt,'full_executed_source_sha256':hashlib.sha256(receipt['source']+b'let ()=print_int n\n').hexdigest(),
          'checker':'[] (required by unchanged _case)','obligations':'[] (required by unchanged _case)',
          'flow':bool(vh._consumer_edges(program,report['inventory'])),
          'query_results':control['query_results'],'graph_equal':control==instrumented,
          'analyses':analyses,'candidate_reads':reads,'direct_lexical_probe':lexical}
    (OUT/('probe-'+kind+'.json')).write_text(json.dumps(safe(data),indent=2)+'\n')
    print(json.dumps(safe({k:v for k,v in data.items() if k not in ('native','analyses')})),flush=True)
    print(json.dumps({'case':kind,'analysis_summary':[{k:v for k,v in a.items() if k not in ('calls','events')} for a in analyses]}),flush=True)

observe(t.ORDINARY,'R.M.E','Stdlib.Not_found',False,'ordinary')
observe(t.NESTED,'R.Box.M.E','Stdlib.Not_found',False,'nested')
observe(t.AB+'module F(X:sig exception E end)=struct open X exception Found=E end\nmodule R=F(A)\n','R.Found','Stdlib.Not_found',False,'open')
observe(t.AB+'module F(X:sig exception E end)=struct module Alias=X end\nmodule R=F(A)\n','R.Alias.E','Stdlib.Not_found',False,'alias')
observe(t.AB+'module F(X:sig exception E end)=struct include X end\nmodule R=F(A)\n','R.E','Stdlib.Not_found',False,'include')
observe('module F()=struct exception E end\nmodule R=F()\nmodule S=F()\n','R.E','R.E',True,'declaration')

# Recorder calibration uses an actual existing live event, unchanged.
report,bundle,program,_=t._case(t.AB+'module F(X:sig exception E end)=struct module Alias=X end\nmodule R=F(A)\n','R.Alias.E','Stdlib.Not_found',False,True,'calibration')
with t._LiveObserver() as obs:
    vh._resolution_graph(program,report['inventory'],query_paths=('R.Alias.E',))
    a=obs.analyses[-1]
    events=next(iter(a['outer'].f_locals['application_records'].values()))['events']
    before=len(obs.reads)
    first=next(iter(events))
    print(json.dumps({'case':'reader-calibration','no_resolver_active':True,'new_reads':len(obs.reads)-before,'reader_names':[x['reader_name'] for x in obs.reads[before:]],'first_event_kind':first['kind']}),flush=True)
```

```text
{"case": "ordinary", "full_executed_source_sha256": "546b6183760987ce3aaad78fe74a49bc8cf244b00bfd1889ee0dd72a9ecbb97a", "checker": "[] (required by unchanged _case)", "obligations": "[] (required by unchanged _case)", "flow": false, "query_results": [{"path": "R.M.E", "status": "proven", "identity": "decl:allocation-1|exception-declaration@21:32"}, {"path": "Stdlib.Not_found", "status": "proven", "identity": "stdlib:Not_found"}], "graph_equal": true, "candidate_reads": [], "direct_lexical_probe": null}
{"case": "ordinary", "analysis_summary": [{"id": 1, "pre_code_authentic": true, "pre_count": 0, "post_count": 1, "pre_body_adds": 0, "post_body_adds": 0, "requested_paths": null, "query_snapshots": 4, "prepost_equal": false}, {"id": 2, "pre_code_authentic": true, "pre_count": 0, "post_count": 1, "pre_body_adds": 0, "post_body_adds": 0, "requested_paths": ["R.M.E", "Stdlib.Not_found"], "query_snapshots": 6, "prepost_equal": false}]}
{"case": "nested", "full_executed_source_sha256": "a7048c47d7badced1fb8336c9826e29441f8ad75ee41fbaf8f7893953eef52ba", "checker": "[] (required by unchanged _case)", "obligations": "[] (required by unchanged _case)", "flow": false, "query_results": [{"path": "R.Box.M.E", "status": "proven", "identity": "decl:exception-declaration@166:177"}, {"path": "Stdlib.Not_found", "status": "proven", "identity": "stdlib:Not_found"}], "graph_equal": true, "candidate_reads": [], "direct_lexical_probe": null}
{"case": "nested", "analysis_summary": [{"id": 1, "pre_code_authentic": true, "pre_count": 2, "post_count": 3, "pre_body_adds": 2, "post_body_adds": 2, "requested_paths": null, "query_snapshots": 5, "prepost_equal": false}, {"id": 2, "pre_code_authentic": true, "pre_count": 2, "post_count": 3, "pre_body_adds": 2, "post_body_adds": 2, "requested_paths": ["R.Box.M.E", "Stdlib.Not_found"], "query_snapshots": 8, "prepost_equal": false}]}
{"case": "open", "full_executed_source_sha256": "351d13bf3494a2ffa15ba890ed8a8ddeccf3e0152966e18b04341c90d21f548a", "checker": "[] (required by unchanged _case)", "obligations": "[] (required by unchanged _case)", "flow": false, "query_results": [{"path": "R.Found", "status": "proven", "identity": "decl:exception-declaration@16:27"}, {"path": "Stdlib.Not_found", "status": "proven", "identity": "stdlib:Not_found"}], "graph_equal": true, "candidate_reads": [], "direct_lexical_probe": {"identity": "decl:exception-declaration@16:27", "analysis_call_delta": 0, "snapshot_delta": 0, "found_node": "exception-declaration@127:144", "allocation": "allocation-1"}}
{"case": "open", "analysis_summary": [{"id": 1, "pre_code_authentic": true, "pre_count": 1, "post_count": 1, "pre_body_adds": 1, "post_body_adds": 1, "requested_paths": null, "query_snapshots": 5, "prepost_equal": false}, {"id": 2, "pre_code_authentic": true, "pre_count": 1, "post_count": 1, "pre_body_adds": 1, "post_body_adds": 1, "requested_paths": ["R.Found", "Stdlib.Not_found"], "query_snapshots": 8, "prepost_equal": false}]}
{"case": "alias", "full_executed_source_sha256": "4e4798db6665c0c85410bca634173b35e1cd08a19e85643595d738dc309e9c1d", "checker": "[] (required by unchanged _case)", "obligations": "[] (required by unchanged _case)", "flow": false, "query_results": [{"path": "R.Alias.E", "status": "proven", "identity": "decl:exception-declaration@16:27"}, {"path": "Stdlib.Not_found", "status": "proven", "identity": "stdlib:Not_found"}], "graph_equal": true, "candidate_reads": [], "direct_lexical_probe": null}
{"case": "alias", "analysis_summary": [{"id": 1, "pre_code_authentic": true, "pre_count": 1, "post_count": 1, "pre_body_adds": 1, "post_body_adds": 1, "requested_paths": null, "query_snapshots": 4, "prepost_equal": true}, {"id": 2, "pre_code_authentic": true, "pre_count": 1, "post_count": 1, "pre_body_adds": 1, "post_body_adds": 1, "requested_paths": ["R.Alias.E", "Stdlib.Not_found"], "query_snapshots": 6, "prepost_equal": true}]}
{"case": "include", "full_executed_source_sha256": "dfb55f262dd2d46d6c1e068eb273e75972fc6b678ff79e2b8590b39dbce8ac01", "checker": "[] (required by unchanged _case)", "obligations": "[] (required by unchanged _case)", "flow": false, "query_results": [{"path": "R.E", "status": "proven", "identity": "decl:exception-declaration@16:27"}, {"path": "Stdlib.Not_found", "status": "proven", "identity": "stdlib:Not_found"}], "graph_equal": true, "candidate_reads": [], "direct_lexical_probe": null}
{"case": "include", "analysis_summary": [{"id": 1, "pre_code_authentic": true, "pre_count": 1, "post_count": 1, "pre_body_adds": 1, "post_body_adds": 1, "requested_paths": null, "query_snapshots": 4, "prepost_equal": true}, {"id": 2, "pre_code_authentic": true, "pre_count": 1, "post_count": 1, "pre_body_adds": 1, "post_body_adds": 1, "requested_paths": ["R.E", "Stdlib.Not_found"], "query_snapshots": 6, "prepost_equal": true}]}
{"case": "declaration", "full_executed_source_sha256": "53dd1f3fcbcda5b2214e9da2fe1f1794b163be6a9ab95cf99ad1c436a412e3f0", "checker": "[] (required by unchanged _case)", "obligations": "[] (required by unchanged _case)", "flow": true, "query_results": [{"path": "R.E", "status": "proven", "identity": "decl:allocation-1|exception-declaration@18:29"}, {"path": "R.E", "status": "proven", "identity": "decl:allocation-1|exception-declaration@18:29"}], "graph_equal": true, "candidate_reads": [], "direct_lexical_probe": null}
{"case": "declaration", "analysis_summary": [{"id": 1, "pre_code_authentic": true, "pre_count": 2, "post_count": 2, "pre_body_adds": 2, "post_body_adds": 2, "requested_paths": null, "query_snapshots": 4, "prepost_equal": true}, {"id": 2, "pre_code_authentic": true, "pre_count": 2, "post_count": 2, "pre_body_adds": 2, "post_body_adds": 2, "requested_paths": ["R.E", "R.E"], "query_snapshots": 6, "prepost_equal": true}]}
{"case": "reader-calibration", "no_resolver_active": true, "new_reads": 1, "reader_names": ["__iter__"], "first_event_kind": "application"}
```

## Native audit source

```python
import hashlib,json,subprocess,sys,traceback,unittest
from pathlib import Path
from fixtures import test_slice46 as t
OUT=Path('/tmp/adabasic-a46-astra-review-f_0rhbcj')
rows=[]; current=[]; real_case=t._case; real_run=subprocess.run

def safe(x):
    if isinstance(x,bytes): return {'hex':x.hex(),'utf8':x.decode(errors='replace')}
    if isinstance(x,dict): return {str(k):safe(v) for k,v in x.items()}
    if isinstance(x,(list,tuple)): return [safe(v) for v in x]
    if isinstance(x,(str,int,bool,float)) or x is None: return x
    return repr(x)

def save(): (OUT/'audit.json').write_text(json.dumps(safe(rows),indent=2)+'\n')

def run(argv,*args,**kwargs):
    relevant=isinstance(argv,(list,tuple)) and (Path(str(argv[0])).name=='ocamlc' or str(argv[0]).endswith('/probe.exe'))
    rec={'argv':argv,'timeout':kwargs.get('timeout'),'cwd':str(kwargs.get('cwd',Path.cwd()))}
    if relevant and str(argv[-1]).endswith('.ml'):
        raw=Path(argv[-1]).read_bytes();rec.update(source=raw,sha256=hashlib.sha256(raw).hexdigest())
    result=real_run(argv,*args,**kwargs)
    if relevant:
        rec.update(exit=result.returncode,stdout=result.stdout,stderr=result.stderr)
        if current: current[-1]['native_commands'].append(rec)
        else: rows.append({'id':'diagnostic-native','native_commands':[rec]})
        save()
    return result

def case(*args,**kwargs):
    bound=t.inspect.signature(real_case).bind(*args,**kwargs).arguments
    raw=(bound['source']+t._branch(bound['raised'],bound['caught'],bound['program_on_catch'])).encode()+b'let ()=print_int n\n'
    rec={'id':len(rows)+1,'args':bound,'sha256':hashlib.sha256(raw).hexdigest(),'native_commands':[]}
    rows.append(rec);current.append(rec)
    try:
        result=real_case(*args,**kwargs)
        rec['case_result']='PASS';rec['native_stdout']=result[-1]['stdout'];rec['checker_and_obligations']='[]';return result
    except BaseException as e:
        rec['case_result']=repr(e);raise
    finally:
        current.pop();save()

subprocess.run=run;t._case=case
try:
    result=unittest.TextTestRunner(verbosity=2).run(unittest.defaultTestLoader.loadTestsFromModule(t))
finally:
    subprocess.run=real_run;t._case=real_case;save()
print('AUDIT_SUMMARY',json.dumps({'case_calls':sum('args' in r for r in rows),'native_compile_exits':[c['exit'] for r in rows for c in r['native_commands'] if Path(str(c['argv'][0])).name=='ocamlc'],'native_run_stdout':[c['stdout'].decode() for r in rows for c in r['native_commands'] if str(c['argv'][0]).endswith('/probe.exe')]}))
sys.exit(not result.wasSuccessful())
```

## Every executed native leaf

The following JSON lines retain exact argv, cwd, limits, complete compiled source
bytes as UTF-8 text, source hash, exits and streams. All source text is UTF-8 and
comes from the immutable candidate. The IDs are review-run IDs; the candidate
has no equivalent registry. `case_result` is the helper result, not the result
of later graph assertions. The diagnostic row has no supported-case claim.

```jsonl
{"id":1,"args":{"source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct module Alias=X end\nmodule R=F(A)\n","raised":"R.Alias.E","caught":"Stdlib.Not_found","matches":false,"program_on_catch":true,"label":"read-alias-A"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-mw3y4fk4/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-mw3y4fk4/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct module Alias=X end\nmodule R=F(A)\nlet n=String.length (try raise R.Alias.E with Stdlib.Not_found -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"4e4798db6665c0c85410bca634173b35e1cd08a19e85643595d738dc309e9c1d","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-mw3y4fk4/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"13","stderr":""}]}
{"id":2,"args":{"source":"module F()=struct exception E end\nmodule R=F()\nmodule S=F()\n","raised":"R.E","caught":"R.E","matches":true,"program_on_catch":true,"label":"declaration-R.E"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-aoqb6hxl/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-aoqb6hxl/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module F()=struct exception E end\nmodule R=F()\nmodule S=F()\nlet n=String.length (try raise R.E with R.E -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"53dd1f3fcbcda5b2214e9da2fe1f1794b163be6a9ab95cf99ad1c436a412e3f0","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-aoqb6hxl/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"167","stderr":""}]}
{"id":3,"args":{"source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct include X end\nmodule R=F(A)\n","raised":"R.E","caught":"Stdlib.Not_found","matches":false,"program_on_catch":true,"label":"read-include-A"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-qmb98xpk/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-qmb98xpk/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct include X end\nmodule R=F(A)\nlet n=String.length (try raise R.E with Stdlib.Not_found -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"dfb55f262dd2d46d6c1e068eb273e75972fc6b678ff79e2b8590b39dbce8ac01","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-qmb98xpk/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"13","stderr":""}]}
{"id":4,"args":{"source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct open X exception Found=E end\nmodule R=F(A)\n","raised":"R.Found","caught":"Stdlib.Not_found","matches":false,"program_on_catch":true,"label":"read-open-A"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-k8or6m9j/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-k8or6m9j/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct open X exception Found=E end\nmodule R=F(A)\nlet n=String.length (try raise R.Found with Stdlib.Not_found -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"351d13bf3494a2ffa15ba890ed8a8ddeccf3e0152966e18b04341c90d21f548a","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-k8or6m9j/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"13","stderr":""}]}
{"id":"diagnostic-native","native_commands":[{"argv":["ocamlc","-c","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-cycle-8ri04ny2/cycle.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module rec A : sig module B : sig exception E end end = B and B : sig module B : sig exception E end end = A.B\n","sha256":"114681a57c3e367a4e8cda402fc5951b3f931d175b0cd08dcb565983a4b1ee05","exit":2,"stdout":"","stderr":"File \"/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-cycle-8ri04ny2/cycle.ml\", line 1:\nError: Modules do not match:\n         sig exception E end\n       is not included in\n         sig module B : sig exception E end end\n       The module \"B\" is required but not provided\n       File \"/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-cycle-8ri04ny2/cycle.ml\", line 1, characters 70-100:\n         Expected declaration\n"}]}
{"id":6,"args":{"source":"module Make()=struct exception E end\nmodule R=struct module M=Make() end\nmodule S=struct module M=Make() end\n","raised":"R.M.E","caught":"R.M.E","matches":true,"program_on_catch":true,"label":"refusal-control"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-lbllyy3t/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-lbllyy3t/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module Make()=struct exception E end\nmodule R=struct module M=Make() end\nmodule S=struct module M=Make() end\nlet n=String.length (try raise R.M.E with R.M.E -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"d370a43e3d7a82c457c172883145a0f8840fb9eb4cc5805d68dee5f187ca5093","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-lbllyy3t/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"167","stderr":""}]}
{"id":7,"args":{"source":"module A=struct exception E end\n","raised":"Stdlib.Not_found","caught":"Stdlib.Not_found","matches":true,"program_on_catch":true,"label":"unresolved-control"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-ckrwh6y4/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-ckrwh6y4/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module A=struct exception E end\nlet n=String.length (try raise Stdlib.Not_found with Stdlib.Not_found -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"510989ba5cbd5a20cbc63e456353891c77a0c162d5c0e2e44867b6d8c4f51d31","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-ckrwh6y4/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"167","stderr":""}]}
{"id":8,"args":{"source":"module Make()=struct exception E end\nmodule R=struct module M=Make() end\nmodule S=struct module M=Make() end\n","raised":"R.M.E","caught":"Stdlib.Not_found","matches":false,"program_on_catch":true,"label":"boundary-R.M.E"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-s4bazdju/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-s4bazdju/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module Make()=struct exception E end\nmodule R=struct module M=Make() end\nmodule S=struct module M=Make() end\nlet n=String.length (try raise R.M.E with Stdlib.Not_found -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"546b6183760987ce3aaad78fe74a49bc8cf244b00bfd1889ee0dd72a9ecbb97a","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-s4bazdju/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"13","stderr":""}]}
{"id":9,"args":{"source":"module Inner(Y:sig exception E end)=struct exception E=Y.E end\nmodule Outer(X:sig exception E end)=struct module Box=struct module M=Inner(X) end end\nmodule A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule R=Outer(A)\nmodule S=Outer(B)\n","raised":"R.Box.M.E","caught":"Stdlib.Not_found","matches":false,"program_on_catch":true,"label":"boundary-R.Box.M.E"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-asit2y8a/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-asit2y8a/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module Inner(Y:sig exception E end)=struct exception E=Y.E end\nmodule Outer(X:sig exception E end)=struct module Box=struct module M=Inner(X) end end\nmodule A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule R=Outer(A)\nmodule S=Outer(B)\nlet n=String.length (try raise R.Box.M.E with Stdlib.Not_found -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"a7048c47d7badced1fb8336c9826e29441f8ad75ee41fbaf8f7893953eef52ba","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-asit2y8a/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"13","stderr":""}]}
{"id":10,"args":{"source":"module Inner(Y:sig exception E end)=struct exception E=Y.E end\nmodule Outer(X:sig exception E end)=struct module Box=struct module M=Inner(X) end end\nmodule A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule R=Outer(A)\nmodule S=Outer(B)\n","raised":"S.Box.M.E","caught":"Stdlib.Not_found","matches":true,"program_on_catch":true,"label":"schedule-nested"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-g4_dtk_r/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-g4_dtk_r/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module Inner(Y:sig exception E end)=struct exception E=Y.E end\nmodule Outer(X:sig exception E end)=struct module Box=struct module M=Inner(X) end end\nmodule A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule R=Outer(A)\nmodule S=Outer(B)\nlet n=String.length (try raise S.Box.M.E with Stdlib.Not_found -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"187dd23adceb22b463df7e8080b93fb14527278f4a88d255b5a0dd4a0c40d220","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-g4_dtk_r/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"167","stderr":""}]}
{"id":11,"args":{"source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct exception Found=X.E end\nmodule R=F(A)\n","raised":"R.Found","caught":"Stdlib.Not_found","matches":false,"program_on_catch":false,"label":"native-R.FoundFalse"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-amgrvulv/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-amgrvulv/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct exception Found=X.E end\nmodule R=F(A)\nlet n=String.length (try raise R.Found with Stdlib.Not_found -> \"ordinary text\" | _ -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|})\nlet ()=print_int n\n","sha256":"8c33c24f98a38e85a3f53b227a56757130fcb3a15da274ea428c417ee401208e","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-amgrvulv/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"167","stderr":""}]}
{"id":12,"args":{"source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct exception Found=X.E end\nmodule R=F(A)\n","raised":"R.Found","caught":"Stdlib.Not_found","matches":false,"program_on_catch":true,"label":"native-R.FoundTrue"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-wfvt71c7/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-wfvt71c7/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct exception Found=X.E end\nmodule R=F(A)\nlet n=String.length (try raise R.Found with Stdlib.Not_found -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"97a20d859f816c8e62ec206fd78e3e3610489330258e1ce0062aef5d93d99188","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-wfvt71c7/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"13","stderr":""}]}
{"id":13,"args":{"source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct exception Found=X.E end\nmodule R=F(B)\n","raised":"R.Found","caught":"Stdlib.Not_found","matches":true,"program_on_catch":false,"label":"native-R.FoundFalse"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-0df2k5oo/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-0df2k5oo/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct exception Found=X.E end\nmodule R=F(B)\nlet n=String.length (try raise R.Found with Stdlib.Not_found -> \"ordinary text\" | _ -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|})\nlet ()=print_int n\n","sha256":"f3df439cc14751fd5a95c01bedb6b497c8651d53e677c0c7a9db7af03b8d1f32","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-0df2k5oo/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"13","stderr":""}]}
{"id":14,"args":{"source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct exception Found=X.E end\nmodule R=F(B)\n","raised":"R.Found","caught":"Stdlib.Not_found","matches":true,"program_on_catch":true,"label":"native-R.FoundTrue"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-99_p4ykn/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-99_p4ykn/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct exception Found=X.E end\nmodule R=F(B)\nlet n=String.length (try raise R.Found with Stdlib.Not_found -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"fc7efa715f40623aafbbdc5e43f1a7c095e840fc577e0d4414b4d834f86e0f2b","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-99_p4ykn/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"167","stderr":""}]}
{"id":15,"args":{"source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct module Alias=X end\nmodule R=F(A)\n","raised":"R.Alias.E","caught":"Stdlib.Not_found","matches":false,"program_on_catch":false,"label":"native-R.Alias.EFalse"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-4dszc9nr/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-4dszc9nr/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct module Alias=X end\nmodule R=F(A)\nlet n=String.length (try raise R.Alias.E with Stdlib.Not_found -> \"ordinary text\" | _ -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|})\nlet ()=print_int n\n","sha256":"8bfe03fcf5effefbe2c27c42a21a2183ad0d1abef1967be1586d851bddd1589b","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-4dszc9nr/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"167","stderr":""}]}
{"id":16,"args":{"source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct module Alias=X end\nmodule R=F(A)\n","raised":"R.Alias.E","caught":"Stdlib.Not_found","matches":false,"program_on_catch":true,"label":"native-R.Alias.ETrue"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-wdo0ik12/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-wdo0ik12/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct module Alias=X end\nmodule R=F(A)\nlet n=String.length (try raise R.Alias.E with Stdlib.Not_found -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"4e4798db6665c0c85410bca634173b35e1cd08a19e85643595d738dc309e9c1d","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-wdo0ik12/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"13","stderr":""}]}
{"id":17,"args":{"source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct module Alias=X end\nmodule R=F(B)\n","raised":"R.Alias.E","caught":"Stdlib.Not_found","matches":true,"program_on_catch":false,"label":"native-R.Alias.EFalse"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-r_ajusb6/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-r_ajusb6/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct module Alias=X end\nmodule R=F(B)\nlet n=String.length (try raise R.Alias.E with Stdlib.Not_found -> \"ordinary text\" | _ -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|})\nlet ()=print_int n\n","sha256":"276a19293dcb2b1425106e2bb24613a8209cb2daaab65b4de1b84bc42d2936c0","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-r_ajusb6/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"13","stderr":""}]}
{"id":18,"args":{"source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct module Alias=X end\nmodule R=F(B)\n","raised":"R.Alias.E","caught":"Stdlib.Not_found","matches":true,"program_on_catch":true,"label":"native-R.Alias.ETrue"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-5zvbl6eq/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-5zvbl6eq/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule F(X:sig exception E end)=struct module Alias=X end\nmodule R=F(B)\nlet n=String.length (try raise R.Alias.E with Stdlib.Not_found -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"dcbb0abf1237f332508baff78a18f1cd306ac299e4eeaf488b93bce60ba1ac01","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-5zvbl6eq/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"167","stderr":""}]}
{"id":19,"args":{"source":"module Inner(Y:sig exception E end)=struct exception E=Y.E end\nmodule Outer(X:sig exception E end)=struct module Box=struct module M=Inner(X) end end\nmodule A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule R=Outer(A)\nmodule S=Outer(B)\n","raised":"R.Box.M.E","caught":"Stdlib.Not_found","matches":false,"program_on_catch":false,"label":"nested-R.Box.M.E"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-a90y8zh6/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-a90y8zh6/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module Inner(Y:sig exception E end)=struct exception E=Y.E end\nmodule Outer(X:sig exception E end)=struct module Box=struct module M=Inner(X) end end\nmodule A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule R=Outer(A)\nmodule S=Outer(B)\nlet n=String.length (try raise R.Box.M.E with Stdlib.Not_found -> \"ordinary text\" | _ -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|})\nlet ()=print_int n\n","sha256":"2685b3c08c899757e4072c1d911424b04dc77fb64b3a0b8ed9f9a29378fe6288","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-a90y8zh6/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"167","stderr":""}]}
{"id":20,"args":{"source":"module Inner(Y:sig exception E end)=struct exception E=Y.E end\nmodule Outer(X:sig exception E end)=struct module Box=struct module M=Inner(X) end end\nmodule A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule R=Outer(A)\nmodule S=Outer(B)\n","raised":"R.Box.M.E","caught":"Stdlib.Not_found","matches":false,"program_on_catch":true,"label":"nested-R.Box.M.E"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-05w_1g2y/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-05w_1g2y/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module Inner(Y:sig exception E end)=struct exception E=Y.E end\nmodule Outer(X:sig exception E end)=struct module Box=struct module M=Inner(X) end end\nmodule A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule R=Outer(A)\nmodule S=Outer(B)\nlet n=String.length (try raise R.Box.M.E with Stdlib.Not_found -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"a7048c47d7badced1fb8336c9826e29441f8ad75ee41fbaf8f7893953eef52ba","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-05w_1g2y/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"13","stderr":""}]}
{"id":21,"args":{"source":"module Inner(Y:sig exception E end)=struct exception E=Y.E end\nmodule Outer(X:sig exception E end)=struct module Box=struct module M=Inner(X) end end\nmodule A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule R=Outer(A)\nmodule S=Outer(B)\n","raised":"S.Box.M.E","caught":"Stdlib.Not_found","matches":true,"program_on_catch":false,"label":"nested-S.Box.M.E"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-8msh0s76/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-8msh0s76/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module Inner(Y:sig exception E end)=struct exception E=Y.E end\nmodule Outer(X:sig exception E end)=struct module Box=struct module M=Inner(X) end end\nmodule A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule R=Outer(A)\nmodule S=Outer(B)\nlet n=String.length (try raise S.Box.M.E with Stdlib.Not_found -> \"ordinary text\" | _ -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|})\nlet ()=print_int n\n","sha256":"e58f57bf9ef35c4c9a585cb82fb626c5dd4fb3e5a103f947a46abb276e8bebdf","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-8msh0s76/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"13","stderr":""}]}
{"id":22,"args":{"source":"module Inner(Y:sig exception E end)=struct exception E=Y.E end\nmodule Outer(X:sig exception E end)=struct module Box=struct module M=Inner(X) end end\nmodule A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule R=Outer(A)\nmodule S=Outer(B)\n","raised":"S.Box.M.E","caught":"Stdlib.Not_found","matches":true,"program_on_catch":true,"label":"nested-S.Box.M.E"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-9wa4q6u7/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-9wa4q6u7/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module Inner(Y:sig exception E end)=struct exception E=Y.E end\nmodule Outer(X:sig exception E end)=struct module Box=struct module M=Inner(X) end end\nmodule A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule R=Outer(A)\nmodule S=Outer(B)\nlet n=String.length (try raise S.Box.M.E with Stdlib.Not_found -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"187dd23adceb22b463df7e8080b93fb14527278f4a88d255b5a0dd4a0c40d220","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-9wa4q6u7/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"167","stderr":""}]}
{"id":23,"args":{"source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule Outer(X:sig exception E end)=struct module Inner(Y:sig exception E end)=struct exception Capture=X.E exception Actual=Y.E end module M=Inner(X) end\nmodule R=Outer(A)\nmodule S=Outer(B)\n","raised":"R.M.Actual","caught":"Stdlib.Not_found","matches":false,"program_on_catch":true,"label":"graph-R.M.Actual-Stdlib.Not_found"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-b0v9kz7s/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-b0v9kz7s/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule Outer(X:sig exception E end)=struct module Inner(Y:sig exception E end)=struct exception Capture=X.E exception Actual=Y.E end module M=Inner(X) end\nmodule R=Outer(A)\nmodule S=Outer(B)\nlet n=String.length (try raise R.M.Actual with Stdlib.Not_found -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"6cdfb6fb9c516ef9b2d7fe85c8448e67cbbe91804448866c9f6f020335281c35","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-b0v9kz7s/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"13","stderr":""}]}
{"id":24,"args":{"source":"exception E=Stdlib.Not_found\nmodule A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule Outer(X:sig exception E end)=struct module Scope=struct module X=B module Inner(Y:sig exception E end)=struct exception Near=X.E exception Arg=Y.E end end end\nmodule R=Outer(A)\nmodule I=R.Scope.Inner(A)\n","raised":"I.Near","caught":"Stdlib.Not_found","matches":true,"program_on_catch":true,"label":"nearer-I.Near"},"case_result":"FAIL: native stdout 167, consumer_edges []","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-s0l0gxc5/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-s0l0gxc5/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"exception E=Stdlib.Not_found\nmodule A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule Outer(X:sig exception E end)=struct module Scope=struct module X=B module Inner(Y:sig exception E end)=struct exception Near=X.E exception Arg=Y.E end end end\nmodule R=Outer(A)\nmodule I=R.Scope.Inner(A)\nlet n=String.length (try raise I.Near with Stdlib.Not_found -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"2f5ec9c15936941eba2af6d9aa5e6ad775a4728853c66c891ef69869caacf13d","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-s0l0gxc5/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"167","stderr":""}]}
{"id":25,"args":{"source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule Outer(X:sig exception E end)=struct module Inner(Y:sig exception E end)=struct exception Capture=X.E exception Actual=Y.E end end\nmodule R=Outer(A)\nmodule S=Outer(B)\nmodule Call(F:sig module Inner:functor(Y:sig exception E end)->sig exception Capture exception Actual end end)(Z:sig exception E end)=struct module M=F.Inner(Z) end\nmodule C=Call(R)(B)\nmodule D=Call(S)(A)\n","raised":"C.M.Actual","caught":"Stdlib.Not_found","matches":true,"program_on_catch":true,"label":"graph-C.M.Actual-Stdlib.Not_found"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-5ki91ue8/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-5ki91ue8/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule Outer(X:sig exception E end)=struct module Inner(Y:sig exception E end)=struct exception Capture=X.E exception Actual=Y.E end end\nmodule R=Outer(A)\nmodule S=Outer(B)\nmodule Call(F:sig module Inner:functor(Y:sig exception E end)->sig exception Capture exception Actual end end)(Z:sig exception E end)=struct module M=F.Inner(Z) end\nmodule C=Call(R)(B)\nmodule D=Call(S)(A)\nlet n=String.length (try raise C.M.Actual with Stdlib.Not_found -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"0c7e1249f732774132bfeb9c696ad40814f34691ebecd92f9d1f59ad1fdcd238","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-5ki91ue8/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"167","stderr":""}]}
{"id":26,"args":{"source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule Make()(_:sig end)(X:sig exception E end)(X:sig exception E end)=struct exception E=X.E end\nmodule R=Make()(struct end)(A)(B)\nmodule S=Make()(struct end)(B)(A)\n","raised":"R.E","caught":"B.E","matches":true,"program_on_catch":true,"label":"graph-R.E-B.E"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-x8zu6s34/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-x8zu6s34/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule Make()(_:sig end)(X:sig exception E end)(X:sig exception E end)=struct exception E=X.E end\nmodule R=Make()(struct end)(A)(B)\nmodule S=Make()(struct end)(B)(A)\nlet n=String.length (try raise R.E with B.E -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"21c25c5bd39c37f25fea38618d5f0884fe92c8d724c98e9cdff7bc9974b509db","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-x8zu6s34/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"167","stderr":""}]}
{"id":27,"args":{"source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule Make()(_:sig end)(X:sig exception E end)(X:sig exception E end)=struct exception E=X.E end\nmodule R=Make()(struct end)(A)(B)\nmodule S=Make()(struct end)(B)(A)\n","raised":"R.E","caught":"A.E","matches":false,"program_on_catch":true,"label":"graph-R.E-A.E"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-hcfi2k2p/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-hcfi2k2p/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule Make()(_:sig end)(X:sig exception E end)(X:sig exception E end)=struct exception E=X.E end\nmodule R=Make()(struct end)(A)(B)\nmodule S=Make()(struct end)(B)(A)\nlet n=String.length (try raise R.E with A.E -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"8e8ef218c1a3edb831ab5e7ba01413a08ed6b9e5fa3a9de16cc1d75455c462e5","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-hcfi2k2p/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"13","stderr":""}]}
{"id":28,"args":{"source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule Make()(_:sig end)(X:sig exception E end)(X:sig exception E end)=struct exception E=X.E end\nmodule R=Make()(struct end)(A)(B)\nmodule S=Make()(struct end)(B)(A)\n","raised":"S.E","caught":"A.E","matches":true,"program_on_catch":true,"label":"graph-S.E-A.E"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-dqtavsiu/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-dqtavsiu/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule Make()(_:sig end)(X:sig exception E end)(X:sig exception E end)=struct exception E=X.E end\nmodule R=Make()(struct end)(A)(B)\nmodule S=Make()(struct end)(B)(A)\nlet n=String.length (try raise S.E with A.E -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"a3c325799df49b51323b35ed974698e7a3c810a3fb98f8db3ddf9f3fbb7325c2","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-dqtavsiu/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"167","stderr":""}]}
{"id":29,"args":{"source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule Make()(_:sig end)(X:sig exception E end)(X:sig exception E end)=struct exception E=X.E end\nmodule R=Make()(struct end)(A)(B)\nmodule S=Make()(struct end)(B)(A)\n","raised":"S.E","caught":"B.E","matches":false,"program_on_catch":true,"label":"graph-S.E-B.E"},"case_result":"PASS","native_commands":[{"argv":["ocamlc","-o","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-bkkebpw_/probe.exe","/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-bkkebpw_/probe.ml"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","source":"module A=struct exception E end\nmodule B=struct exception E=Stdlib.Not_found end\nmodule Make()(_:sig end)(X:sig exception E end)(X:sig exception E end)=struct exception E=X.E end\nmodule R=Make()(struct end)(A)(B)\nmodule S=Make()(struct end)(B)(A)\nlet n=String.length (try raise S.E with B.E -> {|CONTRACT Review\nTARGET Cardano.PlutusV3\nVALIDATOR Claim SPENDING\nCONTEXT Ctx AS SCRIPTCONTEXT\nWITH Ctx.SCRIPT AS SPENDING\n  ACCEPT\nEND WITH\nEND VALIDATOR\nEND CONTRACT\n|} | _ -> \"ordinary text\")\nlet ()=print_int n\n","sha256":"bd9d4bb89a5ce6881186f3a7950b6c525a372e6149f2842207a2127f065c07e2","exit":0,"stdout":"","stderr":""},{"argv":["/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-a46-native-bkkebpw_/probe.exe"],"timeout":10,"cwd":"/private/tmp/adabasic-a46-astra-review-f_0rhbcj/base","exit":0,"stdout":"13","stderr":""}]}
```

## Evidence hashes

| Artifact | SHA-256 |
| --- | --- |
| `metadata.json` | `c537f00837d98817141faf7c23c734936a25e50ce259658da105be0856c95341` |
| `base/fixtures/test_slice46.py` | `d0ecf072c67e089a7eed41406baeae3d733f3451586405183b3a35e3fe49a7f6` |
| `base/bin/ast_inventory.ml` | `d88555557def3ae3faaa83ad94118d822410f92ce73fae74cff6ce6e30d9bac3` |
| `base/bin/ast_inventory.exe` | `784b4369d06278c74337a7c351fe8bfb8376ce798fe5794e96dec1cd4294dd59` |
| `suite.log` | `9fe1d85961dd75e44efdce50144ed501ae3c1b9bf613916e28f5b949788a09ff` |
| `probe.py` | `36ceef23627137afab6b80ee3bfc13a601b7af4b17d721bb2b103a5b19f10aff` |
| `probe.log` | `71e5446d8be1f02701884796f9001db2520e081751d23c322c18d82eb5d38463` |
| `audit.py` | `15a5796f65eb09444c05a9578657bd9411484d04850799b86eba0ce1de90729c` |
| `audit.log` | `2313e2979a35fff1c948ec06025dc4807aa8bd7f72c701f3f2d861d331acce51` |
| `audit.json` | `88a86997074a240c1c92e31082740f87f69ce2334ceca3b4ed34cbfb2b00bb79` |
