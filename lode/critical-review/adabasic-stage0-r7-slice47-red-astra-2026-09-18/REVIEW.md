# AdaBasic A47 test-only red review — 2026-09-18

**REJECT** immutable candidate `0a6037719fbf46705393549c18994cea0626eaf3`
against production base `27adeb8011d55a650efa0af8d1fad9037595ea29` and
[WO-ADABASIC-A47-RED-DESIGN-2026-09-18.md](../../language-family/locked-surface-migration-2026-09-14/WO-ADABASIC-A47-RED-DESIGN-2026-09-18.md).

The separate declaration identity test fixes the same-instance inequality
error. The candidate still fails the required red-contract gate: wrong native
expectations, invalid source, an inactive read observer, missing historical
controls and incomplete live-state/owner/input assertions remain. Its manifest
cannot establish complete execution. These are test-contract defects, not
production requirements. Production ACLs remain closed.

## Scope and provenance

- Reviewed checkout:
  `/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice47-luna`.
  HEAD is the candidate; its sole parent is the exact production base.
- The complete diff is `Makefile` and new `fixtures/test_slice47.py`, 965
  insertions and one deletion. The self-documented, phony target preserves
  existing targets. ACL and `git diff --check 27adeb8 0a60377` pass.
  The author checkout was clean before and after the focused review probes.
- The test imports the base's existing `fixtures.test_slice38._fixture`.
  No A45/A46 import or production change is present.
- Retained manifest:
  `/tmp/adabasic-a47-evidence/a47-results-complete.json`, SHA-256
  `346f8c8914e0e44e97eedb06ea8fc2372e663e0e91fad92e9829101f79f372c5`.
  The reviewer verified the hash, decoded all source bytes and compared
  historical controls with the actual native-command sources embedded in
  the [A46 review](../adabasic-stage0-r7-slice46-red-astra-2026-09-18/REVIEW.md).
- This review used light read-only audits, two real graph fixtures and three
  native specimens. No full suite, helper rebuild, accumulated lane gate,
  Dune qualification, production edit or push was run. The existing native
  helper has the same source/binary hashes recorded in the A46 review; this
  is provenance, not a claim of a fresh A47 helper rebuild.
- Only this controller review document is changed by the reviewer.

## R1 — Corrected declaration equality coexists with wrong native expectations

At test lines 707–723, all four R/S self/cross comparisons and both placements
are present. The equality Boolean is now compared with `matches`. The retained
same-instance answer is twice
`decl:allocation-1|exception-declaration@18:29`, with native stdout `167` for
program-on-catch. This correction is valid.

However, lines 732–737 and 745–747 set `matches=False` for B while choosing
`Stdlib.Not_found` as the caught exception. B.E aliases that exception, so the
comparison matches. This produces nine wrong retained expectations: six
`edge-{open,alias,include}-B-{0,1}` rows and three `read-*-B` rows. The latter
do not assert their native result at all. Neither branch supplies the required
matching and distinct alternative for every A/B variant.

Lines 795–797 also hard-code `matches=False` for the nested schedule source,
whose raised `S.Box.M.E` aliases `Stdlib.Not_found`. All eight nested schedule
rows print `167`, while their registry expects `13`. Native expectations are
not asserted by `_schedule`.

Thus **17 compiling rows have incorrect expected stdout**. A future correct
resolver cannot make those wrong oracles valid. The reviewer independently
recompiled `edge-open-B-1` and `schedule-nested-forward`; both compiled and
ran with exits 0 and stdout `167`, confirming the retained results.

The instrumented declaration method still asserts reads before identities
inside the same subtest at lines 780–786. Its zero-read failure hides its
identity assertion. The separate identity method mitigates that omission but
does not meet the required independent boundaries for each instrumented leaf.

## R2 — Zero selected reads are not calibrated semantic evidence

`read` at lines 449–450 requires `self._active is context`. `_active` starts
as `None`; the public `_graph` path at lines 594–597 never sets it. The only
setter is the unused `activate` context manager. Therefore public queries
cannot record qualifying reads, even if a correct resolver reads a wrapped
selected field. This makes the reported zeros unsuitable as semantic reds.

Further gaps remain:

- `_wrap` replaces complete event and binding lists with new lists at lines
  473–506. It wraps every dictionary without selecting the exact source
  event/declaration or preserving all owning-container aliases. There is no
  required original-to-wrapper source/owner side table.
- The predicate accepts any event `target`, `node_id`, `path` **or `kind`**
  read, and any binding `node_id`, `identity`, `declared_at` **or `alias`**
  read. It does not require the selected event's target or the selected
  binding's identity/node plus position/alias reads. An unrelated binding or
  a kind-only event read could satisfy the test after activation is fixed.
- Receipts omit the compiler node/span and owning collection. For bindings,
  the field labelled `allocation` is the lexical frame name. The requested
  R/S allocation and exact binding are never joined to an independent oracle.
- Some functions are captured from the live outer frame, but most call/return
  matching uses `co_name`. A single `query_active` Boolean/token is overwritten
  and cleared by nested calls; it is not a stack of selected query ownership.
  Construction functions are admitted as reader codes without phase exclusion.
- `calibrate` merely iterates event lists and appends an `observer-iterate`
  label. It does not calibrate record-field reads, assert zero self-reads,
  exercise unrelated-record rejection, or test deepcopy/publication under a
  query context. `observer.reads` is never populated. `items`/`values` field
  iteration is not a transparent selected-field oracle.
- `direct_exception_identity` is captured but never invoked by any test.
  There is no direct scoped `E` lookup at Found's declaration, no closure-cell
  ownership check and no required call/return/pre/post receipt. No test compares
  instrumented and uninstrumented graphs/results for the full read matrix.

A focused reviewer probe used the unchanged observer with the real
`_resolution_graph` and the authentic direct F/R/S and open fixtures. Both
public calls produced two analyses, zero selected reads and equal plain versus
instrumented published graphs. The probe then invoked the captured open
closure from the normal driver under `activate`, using Found's real node and
R's live allocation. Each analysis returned
`decl:exception-declaration@16:27`, added 838 profile call records and one
query-return snapshot. The retained-closure seam works when invoked; the
candidate does not exercise it. This reviewer probe is not candidate coverage.

## R3 — Live snapshots and schedules do not assert the full contract

`_snapshot` omits existing live `lexical_frame_parents`, `allocation_sources`
and `application_roots`. The focused probe verified all three exist in each
retained outer frame and are absent from its snapshot. They are semantic
state, not permitted diagnostic exclusions.

Query-return snapshots are collected but never compared. `_schedule` compares
only boundary versus outer-return snapshots, after asserting the pre-count.
On a pre-count failure, its first analysis stops the entire remaining
per-analysis loop, including body checks and the second analysis. It neither
requires exactly one ordered pre-boundary nor checks the exact expected body
count. Equal pre/post `set.add` lists alone allow an incorrect pre-count.
Allocation creation is not observed as a separate construction event.

The `c_call` hook does record actual set additions and later filters by the
live evaluated set's identity. That useful mechanism is insufficient without
exact independent counts and continuing assertions. Complete live snapshots,
query-return records and body/allocation counts are discarded from the manifest.

The schedule matrix is also materially incomplete:

- All 98 retained graph-run entries have `order="forward"`. Reversing the
  query tuple does not test `query_order="reverse"`.
- `repeat-p` is `(p,q,p,p,q)`, not required `(p,p,q,p)`.
- The method named root-first/inner-first simply repeats exception schedules.
  It never captures/calls the real module resolver or submits R/R.M/S/S.M
  and the required nested module paths.
- Only one native comparison and placement accompanies each schedule family.
  No source-ordered declaration/application registry joins the opaque answers;
  exact identity stability across the complete schedules is not asserted.

## R4 — Invalid formal source and incomplete ownership/slot matrix

At lines 869–876, both generated formal variants omit the common A/B prefix.
The first, `owner-formal-X`, fails native compilation with exit 2:

```text
line 2, characters 15-16:
2 | module R=Outer(A)
                   ^
Error: Unbound module "A"
```

The reviewer independently reproduced that diagnostic. The manifest records
one `unresolved-consumer-flow` extraction obligation for this invalid source,
despite a checker `[]` result. It is an incomplete supported fixture, not an
intended semantic red. The immediate graph assertion prevents formal Y and
the subsequent slot source from being registered or executed.

The Y specimen is also wrong in code: it changes the body to `E=Y.E`. The
work order changes only Inner's formal name and keeps `E=X.E`, which selects
captured A. Merely adding A/B would leave a wrong Y oracle.

Other required assertions and rows are absent or too weak:

- Direct owner: one native comparison/placement; four query paths but no
  expected identity checks. The test filters on a callee string and requires
  nonempty caller/capture, without exact R/S allocation/declaration joins.
- Parameter owner: one native comparison/placement and `actuals is not None`;
  no exact C/D caller, R/S capture, inner callee or ordered actual-slot joins.
- Both caller/capture axes: one native comparison/placement and a total-count
  assertion, without the four exact caller/capture relationships or distinct
  source allocations. A failure here can skip the following nearer-frame case.
- Nearer frame: only `I.Near` versus Not_found and two proven-status queries.
  No exact Scope.X binding, inner Y slot, root caller or R capture checks.
  The retained native `167`/consumer `[]` disagreement is real, but the suite
  never asserts consumer versus native equality for this row.
- The complete declaration-time Before/After source and its four comparison
  pairs are absent despite method names mentioning declaration time.
- Slot code, even if reached, accepts one four-binding published environment
  with indices/names. It does not check both allocations, exact actuals,
  compiler argument spans or a live representation. Its row is absent from
  the retained manifest.

All owner sources need the matching exception, its distinct alternative and
both placements, with independent live-state and source-node joins. The
candidate provides no such complete matrix.

## R5 — Authentic A46 controls are replaced or omitted

The length-28 assertion at lines 678–680 counts a newly invented list, not the
28 executed A46 leaves. A byte-hash audit against A46's retained complete native
sources finds **16/28 leaves represented anywhere in A47**, and only 14/28
in the `a46-*` rows. These counts include repeated historical leaves whose
source bytes are identical, as permitted by the work order.

The 12 missing historical leaves are:

| A46 audit ID | Required control | Complete source SHA-256 |
| --- | --- | --- |
| 7 | small successful unresolved | `510989ba5cbd5a20cbc63e456353891c77a0c162d5c0e2e44867b6d8c4f51d31` |
| 8 | ordinary boundary R.M.E | `546b6183760987ce3aaad78fe74a49bc8cf244b00bfd1889ee0dd72a9ecbb97a` |
| 11 | old native Found, A, first placement | `8c33c24f98a38e85a3f53b227a56757130fcb3a15da274ea428c417ee401208e` |
| 12 | old native Found, A, second placement | `97a20d859f816c8e62ec206fd78e3e3610489330258e1ce0062aef5d93d99188` |
| 13 | old native Found, B, first placement | `f3df439cc14751fd5a95c01bedb6b497c8651d53e677c0c7a9db7af03b8d1f32` |
| 14 | old native Found, B, second placement | `fc7efa715f40623aafbbdc5e43f1a7c095e840fc577e0d4414b4d834f86e0f2b` |
| 23 | direct owner R.M.Actual versus Not_found | `6cdfb6fb9c516ef9b2d7fe85c8448e67cbbe91804448866c9f6f020335281c35` |
| 25 | parameter owner C.M.Actual versus Not_found | `0c7e1249f732774132bfeb9c696ad40814f34691ebecd92f9d1f59ad1fdcd238` |
| 26 | slots R.E versus B.E | `21c25c5bd39c37f25fea38618d5f0884fe92c8d724c98e9cdff7bc9974b509db` |
| 27 | slots R.E versus A.E | `8e8ef218c1a3edb831ab5e7ba01413a08ed6b9e5fa3a9de16cc1d75455c462e5` |
| 28 | slots S.E versus A.E | `a3c325799df49b51323b35ed974698e7a3c810a3fb98f8db3ddf9f3fbb7325c2` |
| 29 | slots S.E versus B.E | `bd9d4bb89a5ce6881186f3a7950b6c525a372e6149f2842207a2127f065c07e2` |

The new direct/parameter controls delete S/D and compare B.E instead of the
historical Not_found witness. The real `open X` source replaces the old native
Found alias controls instead of retaining both. Required unchanged controls
cannot be satisfied by source variants with the same intended meaning.

## R6 — Refusal and same-path input sequence is incomplete

The unresolved probe uses a single-R alias source, not the required nonempty
direct F/R/S source. It asserts a status but no null identity, same-live-state
preservation or exact count stability. The small A46 unresolved control is
missing. Refused and empty inputs use existing APIs, but neither is followed
by the required no-argument diagnostic snapshot.

The same-path method makes four fresh in-memory bundles via `_fixture`.
Native compilation uses separate temporary physical paths; no physical input
path is replaced in the specified V1/V2 sequence. More directly, `rows[1]`
at lines 923–929 is **V1/program-on-catch**, not V2. The alleged `forged-v2`
probe and replay both operate on saved V1. The forged occurrence changes only
its producer ID, and there is no interleaved empty input, immediate no-argument
snapshot, saved-V2 replay or exact V2 identity/source-binding assertion.

The recursive specimen stays outside supported `_case` rows, but its complete
source, argv, streams and exact diagnostic location are never persisted or
checked. A generic nonzero compile exit is not the specified diagnostic receipt.

## R7 — Receipt persistence improves, but completeness and independence fail

The retained JSON has 88 unique registry IDs and 88 matching result IDs.
All registered full source bytes decode and hash correctly, including the
print line. Native compile/run streams, checker results, consumer edges and
extraction obligations are represented. These are useful improvements.

However, `_register` runs only when a leaf executes. A skipped loop tail is
absent from both sets, so the final equality check cannot detect it. The
registry is not frozen before execution. Its expected declarations and
applications are populated from the producer's inventory after execution,
not independent source spans. All `expected_argument_spans` in the reviewed
owner examples are empty; `expected_applications` includes ordinary module
bindings (three for the two-application direct F/R/S specimen).

`_case` puts producer, checker, extractor and consumer under one `try` block.
A raised checker/extractor error blocks later stages and overwrites the
producer receipt with `status="exception"`. The same checked report/bundle
feeds downstream stages. Most methods do not assert checker/consumer/zero-
obligation receipts independently; there is no assertion anywhere equating
each consumer flow with its native flow. Independent stage dictionaries alone
do not establish independent assertions.

`_exact_call` confirms a producer-selected span and unique enclosing argument.
It does not independently register the literal and String.length spans, prove
the AST structural parent relation, or assert every edge's call/host joins
for every leaf. A nonnull join is only asserted in the edge method, and even
there it follows a native assertion in the same subtest.

Persistence drops graph bodies to hashes and aggregate counts. It stores no
per-analysis token, full live snapshot, selected-record/reader receipt,
construction counts, closure-cell registration or graph assertion outcome.
Report/bundle hashes are present, but their full authenticated values are not
retained in this supplied artifact. A graph hash cannot recover omitted state.
Also, `_graph` appends to `result.graph_runs` and then to the identical result
object in `_MANIFEST`; 98 entries include duplicated receipts, not 98
independent resolver executions (48 distinct per-leaf receipt values).

Observed manifest outcomes are:

| Receipt | Actual retained result |
| --- | --- |
| Native compile | 87 exits 0; one exit 2 (`owner-formal-X`) |
| Native expected stdout | 17 wrong expectations among compiling sources |
| Producer/authentication | all 88 report `ok` / authentic |
| Fresh checker | all 88 record `errors=[]` |
| Extraction | 87 empty lists; one obligation for invalid `owner-formal-X` |
| Consumer/native | 87 Boolean agreements; `owner-nearer` records false versus true |
| Graph stage | all 88 labelled `ready`, including invalid native source |
| Native/formal-Y and slots tail | absent, not blocked or failed receipts |
| Live observation | aggregate zeros/counts only; no recoverable live assertions |

These values do not support calling all failures intended semantic reds.

## Verification and run limitations

The reviewer ran `git rev-parse HEAD`, `git rev-parse 0a60377^`,
`git show --stat --oneline 0a60377`, `git diff --check 27adeb8 0a60377` and
`git status --short` in the candidate checkout. All succeeded and confirmed
the base/ACL facts above. `shasum -a 256` and Python JSON/source-byte audits
confirmed the retained manifest and historical-source coverage.

Two bounded inline probes ran in the candidate checkout, with fresh bytecode
locations and no test-file or production edits:

```sh
env PYTHONPYCACHEPREFIX=/tmp/adabasic-a47-review-fresh-pycache PYTHONPATH=. timeout 60 python3 -
env PYTHONPYCACHEPREFIX=/tmp/adabasic-a47-review-native-pycache timeout 60 python3 -
```

The first used `_fixture`, the real `_resolution_graph`, the unchanged observer
and a read-auditing subclass that forwards to it. It compared plain/instrumented
graphs, inspected live-map presence and invoked the retained open closure as
described in R2. It exited 0. No positive raw selected read was observed; the
inactive public read predicate is established by the actual control flow.

The second decoded three exact registered source strings, wrote each to its
own `TemporaryDirectory`, invoked the resolved Nix OCaml 5.3.0 compiler as
`ocamlc -o <directory>/probe.exe <directory>/probe.ml`, then ran that executable
only after successful compilation. Every subprocess had `timeout=10`; the
driver exited 0. Both successful compilations had empty stdout/stderr, both
executables had empty stderr, and the failed compilation had empty stdout.

| Rechecked source | SHA-256 | Compile / run / stdout |
| --- | --- | --- |
| `edge-open-B-1` | `40c022d459bae58515bb5b9cd7135bc2f8d9de852d8ae475874660119552a6a8` | 0 / 0 / `167` (candidate expects `13`) |
| `schedule-nested-forward` | `187dd23adceb22b463df7e8080b93fb14527278f4a88d255b5a0dd4a0c40d220` | 0 / 0 / `167` (candidate expects `13`) |
| `owner-formal-X` | `c2646c9072d2b0275056408300222d7ad46ef880f97e06b042f207d3820493fd` | 2 / not run / unbound A at 2:15–16 |

The controller reports that the author claimed a completed `make test-slice47`
run of 202.715 seconds, 16 tests, 37 “intended failures”, zero errors, exit 1.
No terminal full-run log was supplied to this reviewer. The controller also
independently observed an earlier 900-second timeout, followed by a focused
`A47NativeAndReceipts` plus `ZzzA47ManifestIntegrity` run. These are distinct
reported runs; their relationship and final-run provenance are not established
by this manifest. The timeout is incomplete evidence, and the unretained
summary cannot validate the claimed failure classification. This review did
not rerun the expensive full suite because the verified harness defects
already require rejection.

| Reviewed artifact | SHA-256 |
| --- | --- |
| `fixtures/test_slice47.py` | `6f17d09f6f6c301162f7b0bb5d4ffe69c88547554dcd4ca52a053184d9a1dd7c` |
| `bin/ast_inventory.ml` | `d88555557def3ae3faaa83ad94118d822410f92ce73fae74cff6ce6e30d9bac3` |
| `bin/ast_inventory.exe` | `784b4369d06278c74337a7c351fe8bfb8376ce798fe5794e96dec1cd4294dd59` |

The next useful gate is a new immutable test-only candidate that implements
the exact work order, with a frozen complete registry and retained terminal
results, followed by a different fresh Astra review. Do not repair production
to satisfy this rejected candidate's wrong expectations or treat omitted,
invalid, unobserved or timed-out cases as semantic red evidence.
