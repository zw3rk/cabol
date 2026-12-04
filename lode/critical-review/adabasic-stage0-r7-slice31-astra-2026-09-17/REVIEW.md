# AdaBasic Stage 0 R7 slice 31 — independent Astra review

**REJECT integration and cherry-pick.** All **129/129 focused tests** pass.
The exact slice30 expression-detail and opened-export examples are repaired.
Adjacent runnable exports still produce accepted false consumer proofs and omit
real consumers without an evaluator obligation. The new optional export metadata
can also be omitted to restore the original false proof. Its source join confuses
node IDs from different files. Required AST detail and nested wire closure remain
incomplete. Obligation 1 remains open; obligations 2–8 remain open. This is neither
full-report nor Stage 0 acceptance. No integration order is approved.

Candidate: `de6287338ed5b8f87987268d62c751f6bf4a564f`, branch
`family/adabasic-stage0-r7-slice31-luna`, worktree
`/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice31-luna`.
Base: `56ab4861c4ea91e93fc44f2afb86e4d3b5b2a7fa`.
Reviewed commits: `a4cb944`, `302fc66`, `79c6fab`, `f2b03f7`, `de62873`.
The range changes only `fixtures/test_slice31.py`, `lib/checker.py`,
`lib/inventory.py`, and `lib/virtual_hosts.py`. Controller preflight HEAD was
`238be9837eca91df256817879dec223a5119b904`.

Authority read: supplied/on-disk agent instructions, locked five-language goal,
Stage 0 work orders, Phase 8 locked AdaBasic source and checked meaning, live
state/gaps/roadmap context, and the full slice30 rejection with its retained
controls. No applicable `CONTEXT.md` was found. This review changes no locked
source, prior physical-source acceptance, or migration disposition.

Here **P** denotes the retained accepted **167-byte** legacy AdaBasic program;
**O** denotes `"ordinary text"` (**13 bytes**). Evidence retains complete source
bytes. All counterexamples below run successfully on OCaml **5.3.0**. Fresh full
checks clear both caches, use independent JSON round trips, and recompute the
report digest. Except for the explicit adversarial metadata-omission experiment,
reports come directly from the unmodified producer with no repaired facts.

## P1 — include order and functor instance identity remain unsound

This program prints **13**, but generation and fresh full checking accept a P
consumer at `String.length`, with no evaluator obligation:

```ocaml
module A = struct exception Not_found = Stdlib.Not_found end
module B = struct exception Not_found end
module M = struct include A include B end
open M
let n = String.length
  (try raise Not_found with Stdlib.Not_found -> P | _ -> O)
```

Swapping P and O prints **167** and loses the real consumer, again accepted with
no obligation. Reversing the two includes also produces the opposite wrong pair.
Nested module exports reproduce this failure:

```ocaml
module X = struct module A = struct exception Not_found end end
module Y = struct module A = struct
  exception Not_found = Stdlib.Not_found
end end
module M = struct include Y include X end
open M
open A
let n = String.length
  (try raise Not_found with Stdlib.Not_found -> P | _ -> O)
```

The recursive export walkers retain declaration positions rather than the
include exposure order (`lib/virtual_hosts.py:788–813,830–850`). Unqualified
exception lookup then discards the export event position, assigns every export
the same open position, and selects the first maximum (`:1016–1024`). The
implementation comment promising exposure timestamps is not implemented by the
recursive return values.

Two generative functor applications are also incorrectly treated as one
exception identity:

```ocaml
module Make () = struct exception Not_found end
module A = Make ()
module B = Make ()
let n = String.length
  (try raise A.Not_found with B.Not_found -> P | _ -> O)
```

Runtime prints **13**; the accepted report says P reaches `String.length`.
The branch swap prints **167** and omits the consumer. The same wrong pairs occur
with nested exported modules, `open A`, and a local `let module B = Make ()`.
The positive control `module B = A` correctly shares identity and passes both
branches. Application traversal follows the functor's declaration and returns
`decl:<node_id>` (`:771–785,830–850,987–1000`), without an application-instance
identity. Preserve both the source declaration and its generative instance;
aliases to one instance must continue to share identity.

## P1 — ordinary functor syntax silently restores the Stdlib guess

These three valid module definitions each reproduce the accepted wrong
false/omitted pair:

```ocaml
module Make () = struct exception Not_found end
module M = (* comment *) Make ()
(* Also: module M = (Make ()) *)
open M
let n = String.length
  (try raise Not_found with Stdlib.Not_found -> P | _ -> O)
```

```ocaml
module Make (X : sig end) = struct exception Not_found end
module M = Make (struct end)
open M
let n = String.length
  (try raise Not_found with Stdlib.Not_found -> P | _ -> O)
```

P in the displayed handler prints **13** but has an accepted consumer; P in the
wildcard prints **167** but has none. There is no evaluator obligation. The
metadata recognizer accepts only a bare nullary application at the start of the
text after the first `=` (`lib/inventory.py:161–187`). Missing metadata supplies
no export producer (`lib/virtual_hosts.py:771–774`), so the unresolved-export
check cannot detect the missing model and lookup falls through to Stdlib.
Unrecognized syntax must produce a located obligation or be reconstructed from
complete AST evidence; it cannot prove the absence of an exported exception.

Across the new ordinary flow controls, **44** source variants run successfully;
**20** have wrong accepted consumer facts and no evaluator obligation. Every such
fresh check invokes one compiler-libs process and one AdaBasic process. Four
additional direct-declaration-before-include variants fail OCaml's duplicate
constructor rule and are excluded, not counted as counterexamples.

## P1 — omitted metadata defeats independent checking

Use the exact repaired slice30 functor example: `Make ()` creates a custom
`Not_found`, `M = Make ()`, `open M`, then a handler for `Stdlib.Not_found`.
Authentic generation has the correct branch polarity and passes fresh checking.

For the adversarial control, a temporary mock wraps only the producer's
`inventory._symbols` and deletes `module_expr` from its returned records. It
changes no source bytes, AST records, declaration IDs, locations, or checker
code. Generation then consistently emits the old false/omitted consumer pair.
After removing the mock, both JSON-round-tripped reports pass the unmodified
fresh checker, with one AST and one AdaBasic process and **zero obligations**.
Both submitted reports are retained in the evidence directory.

`_module_expression_errors` checks only metadata that is already submitted;
missing metadata is skipped (`lib/checker.py:1560–1565`). The later extraction
and virtual-host reconstruction consume that same submitted inventory
(`:1890–1902`). Thus absence of the export proof is authenticated by its own
absence. The checker must derive the expected module-expression inventory from
source and enforce complete coverage before it uses this evidence. Checking
only present fields is insufficient.

## P1 — the new source join crosses physical-host boundaries

Two separate source files start with these respective prefixes, followed by the
same handler source and P/O literals:

```ocaml
(* one.ml *)
module F () = struct exception Not_found end
module A = F ()
open A
```

```ocaml
(* two.ml *)
module G () = struct exception Not_found end
module B = G ()
open B
```

Both programs run and print **13**. Each generated report passes alone. Put both
sources into one 186-path frozen bundle, with 184 empty paths, and the authentic
report refuses with `module expression provenance src/adabasic/two.ml`, after
**two AST and two AdaBasic processes**.

The compact retained source spellings produce equal local IDs
`module-binding@42:54`, but distinct source-qualified symbol IDs. The checker
stores all physical AST nodes in one map keyed only by `node_id`
(`lib/checker.py:1529–1540`) and uses that map for every binding (`:1566–1572`).
The second file overwrites the first file's local node ID. Join on physical-host
identity plus node identity, and authenticate every binding projection against
that correctly scoped source fact.

## P2 — the recursive wire boundary is still incomplete

The slice30 **490-call** matrix now has **386** early refusals with zero guarded
calls and **104** boundary crossings. All 52 corresponding full supplied-bundle
checks refuse eventually. Two variants change a nullable module name to another
valid AST shape; those are semantic comparisons, not malformed-type findings.
The remaining examples include missing application `callee`, `callee_node_id`,
`callee_kind`, `argument_labels`, or `argument_nodes`; missing value-binding
fields; and nested unknown `evidence` on call argument edges in both projections.
The allowlists still do not require these AST detail fields, and `ast_edge` still
has no allowed-field check (`lib/checker.py:288–391`).

A real public-entry audit confirms the consequence. Removing application
`callee`, or adding nested argument-edge `evidence`, attempts
`git -C <boundary-repo> ls-tree -rz --name-only <pin>` and raises
`PermissionError: Git denied`. These malformed reports do not refuse before Git.
The original malformed and missing consumer-container controls now refuse with
**no attempted subprocesses**.

The new **371-variant / 742-call** matrix checks both supplied-bundle and no-bundle
entries with nine independent call counters:

| Cases | Result |
| --- | --- |
| 564 resolution-gap calls: both projections, nested unknown `evidence`/`alias`/`alternate`, missing required fields, nulls, wrong scalar/container types | All refuse before every guarded call |
| 36 missing/wrong consumer-container calls | All refuse before every guarded call |
| 82 authentic-expression detail mutations | 80 early refusals; deleting the sole open `path` leaves the authentic generic `{}` variant and crosses before replay refuses |
| 60 new module-expression mutations | All cross; 21 full mutated reports accept, 9 refuse later |

All **680** early refusals have zero calls to bundle authentication, source
freeze, `_raw`, compiler-libs replay, extraction, virtual-host attachment,
program-graph validation, virtual-host verification, and `subprocess.run`.
There are no type exceptions. The guards stop at the first crossing.

For `module_expr: {"kind": "structure"}`, adding `path` with null, booleans,
numbers, strings, lists, or deeply nested objects is shape-valid because the
validator checks `path` only for `functor-application`
(`lib/checker.py:447–459`). The top-level binding and per-row binding projections
accept these additions even after full checking. The inventory-wide binding
projection refuses only at the later provenance comparison. Deleting the whole
optional metadata field accepts in all three projections; the coherent semantic
consequence is the P1 finding above.

A separate missing-table pair confirms that removing top-level
`resolution_gaps` refuses early, but removing `inventory.resolution_gaps` reaches
bundle authentication or source freeze and refuses only later with
`resolution gap count`. Thus the repaired gap records do not yet establish
complete container coverage. Authentic generic expression variants must remain
accepted; strict missing-detail detection needs an unambiguous variant witness,
not a blanket rejection of `{}`.

## Repaired and preserved controls

- Authentic compiler-libs expression-open and local-exception reports now pass
  full generation and fresh checking. The 17 retained slice25–slice28 schema
  regressions and the slice29 expression-open pairs are repaired. Wrong
  expression field types and unknown nested fields reject structurally in the
  tested variants; the missing sole open-path case is described above.
- All exact slice30 include-exception, nested included-module, and single
  nullary-functor branch pairs now have correct consumer polarity and pass fresh
  checking. Repeated opens, captured aliases, declaration/open order, enclosing
  lookup, sibling isolation, local scope exit, and Stdlib shadow controls retain
  their facts. Same-name unqualified exception aliases still retain an obligation.
- New local/nested includes, aliases to included modules, qualified nested
  exports, included Stdlib, included Stdlib shadows, enclosing declarations,
  local functor application, and aliases to one functor instance pass their pairs.
- Retained slice25–slice28 flow facts, obligations, and runtime results are
  unchanged. Exact byte controls retain all six positive/negative pairs: octal,
  Unicode, named quoted, continued, empty, decimal. Wrapper, assertion, String.sub,
  Bytes.sub, unknown-constructor, and signature observations are preserved.
  Nullable signature module names remain accepted. Signature module declarations
  still lack complete binding evidence; obligation 7 remains open.
- ASCII/non-ASCII assembly spans remain correct. Forged discarded outer-consumer
  evidence refuses. Both A4G controls still refuse `missing independent replay`.
- A real zero-second parser timeout followed by a 30-second retry gives timeout
  then acceptance with two processes. Returned-result mutation does not poison
  the parser cache. Valid → altered parser → identical valid remains
  accept → refuse → accept.
- Cold generation and fresh checking succeed from a supplied frozen bundle while
  audit hooks deny Git and source-repository opens. Explicit attempted reads
  confirm both guards. Each operation uses one AST and two AdaBasic processes;
  an altered bundle refuses with zero processes. Repository/pin context mismatch
  still returns `frozen source bundle context` before authentication or `_raw`.
- The retained slice28 matrix has **682/682** early refusals. Slice29 has **150**
  early refusals and only two boundary crossings, both valid-string alias changes.
- The legacy positive passes and incomplete negative refuses. The exact locked
  fixture still refuses at line 2 with `ABAS-E2101: TARGET requires a dotted target
  name`. No locked-surface support is established. The authority remains ordinary
  `VALIDATOR Claim`, explicit `SPENDING CONTEXT Ctx`, and general typed
  `DIM ClaimDatum AS VestingDatum = Ctx.Datum`, without identifier conventions.

## Commands, evidence, and immutability

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice31-astra-review-76s4yed7/`.
It retains scripts, complete source controls, reports, raw outputs, summaries,
subprocess audit, and before/after hashes. Synthetic reports normally use one
nonempty source and 185 empty paths. The cross-file control uses two nonempty
sources. These are bounded controls, not a production census.

The following commands ran sequentially from the unchanged candidate. Each
final run exited **0**; collector exit zero means collection finished, not review
acceptance. Flow/schema/provenance collectors redirect output to their matching
`.out` file. The first extra-boundary collector exited **1** because an old
literal-only repository had no application; its output is preserved as
`slice31_boundary_extra-first.out`. The corrected collector creates its own tiny
repository with an application and exits zero.

```sh
EVIDENCE=/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice31-astra-review-76s4yed7
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/immutable_focused.py"
timeout --kill-after=5s 500 python3 -B "$EVIDENCE/retained_replay.py"
timeout --kill-after=5s 240 python3 -B "$EVIDENCE/slice29_replay.py"
timeout --kill-after=5s 100 python3 -B "$EVIDENCE/slice30_flow.py" > "$EVIDENCE/slice30_flow.out" 2>&1
timeout --kill-after=5s 180 python3 -B "$EVIDENCE/slice31_flow.py" > "$EVIDENCE/slice31_flow.out" 2>&1
timeout --kill-after=5s 120 python3 -B "$EVIDENCE/slice30_schema.py" > "$EVIDENCE/slice30_schema.out" 2>&1
timeout --kill-after=5s 120 python3 -B "$EVIDENCE/slice31_schema.py" > "$EVIDENCE/slice31_schema.out" 2>&1
timeout --kill-after=5s 30 python3 -B "$EVIDENCE/slice30_no_bundle.py" > "$EVIDENCE/slice30_no_bundle.out" 2>&1
timeout --kill-after=5s 80 python3 -B "$EVIDENCE/slice31_provenance.py" > "$EVIDENCE/slice31_provenance.out" 2>&1
timeout --kill-after=5s 40 python3 -B "$EVIDENCE/slice31_boundary_extra.py" > "$EVIDENCE/slice31_boundary_extra.out" 2>&1
git diff --check 56ab486..de62873
```

The focused wrapper loads `fixtures.test_slice16` through `fixtures.test_slice31`
and `fixtures.test_virtual_hosts`: **129 tests**, zero failures/errors,
**6.509 seconds**, **206 tracked-helper invocations**, zero build invocations.
It rejects build tools and verifies the tracked helper path/hash at each call.
`make test` was not used because it rebuilds that tracked helper and runs full
discovery. Retained replay covers the same thirteen slice25–slice28 collectors
named by slice30, then the three slice29 collectors; each child has a 60-second
bound and 70-second parent bound. Runtime OCaml controls have ten-second bounds.
Previously documented invalid duplicate-module/self-reference controls remain
excluded. No retained invalid control is used to support a finding.

All tracked helper files, helper source, and the AdaBasic executable are unchanged:

| Artifact | SHA-256 |
| --- | --- |
| `ast_inventory.exe` | `65f2ae8a7768a93115e95a810300c97c69e40b6dc9dc2315405ce6c5d9657897` |
| `ast_inventory.cmi` | `34a7f94fa461db8767ce37d8780766d55dedc068e3028609d537c7beb1d8996e` |
| `ast_inventory.cmx` | `13de6f310202efd978575d0ef87e05db44999ad005dd07f7a4666855ef7ab77d` |
| `ast_inventory.o` | `81598ce2cc2c2d75a49fef6e0d3394d3bf58eb671268bd17e80aff0ed13ebfa4` |
| `ast_inventory.ml` | `b0fd98caa6d4b2909563bac286e7e7a3a201125544225313f55c79dc5bd90123` |
| AdaBasic executable | `311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af` |

| Evidence output | SHA-256 |
| --- | --- |
| `focused-immutable.out` | `bbb0da535a35796599da3154151657b7d7dea5ccbdc2393be83415164ab9560d` |
| `slice30_schema.out` | `ad6eb026a6a8a788d7f090bc36cce8a37ec85422f750473d72c2314de28372d1` |
| `slice31_flow.out` | `88e33ea8aefc32b22ba3db8231e0380b6243688462ac85c52a23053f0097b718` |
| `slice31_schema.out` | `571463dac23cbf9f24eb3f7f5ca990666ae37c0056c81b08f3721e5d0f8e1a74` |
| `slice31_provenance.out` | `f7968a3783035eb1c60b963a6cf49081762c5b7da3144eb385246cf61b2b6659` |
| `slice31_boundary_extra.out` | `e32c6e3b290ab683a44dce4e586005a43418a38e80232cc6268dc6184b5481a3` |

The candidate remains git-clean at its original HEAD. No candidate source, test,
or tracked artifact was modified. No helper rebuild, Dune, heavyweight campaign
build, full discovery, production mutation gate, corpus gate, production census,
or integration/full gate ran. No performance claim is made.

## Required next package and residual limits

Derive complete export evidence independently, including module-instance identity
and include exposure order. Unknown syntax must retain a located obligation.
Authenticate required metadata coverage and every projection, with physical-host
identity in all node joins. Complete the required/allowed recursive wire records
before authentication, source freeze, or reconstruction. Add full-generation plus
fresh-check paired regressions for these cases, not only `_consumer_edges` tests.
The smallest next useful gate is those pairs, the 129 focused tests, and the
bounded runtime/wire controls in this review. Obtain fresh immutable Astra review
before integration or any broad gate.

All eight obligations remain open:

1. Virtual-host reconstruction, provenance, and independent parser rerun.
2. Full AST evaluation and exact reconstruction of builders, assemblies,
   generated inputs, and transformed inputs.
3. Semantic case/group and binding resolution beyond reviewed physical edges.
4. Complete source/consumer ownership and behavior classification.
5. Replacement of limited legacy replay assumptions with source-derived proof.
6. Reads-denied/no-oracle coverage across production generation and checking.
7. Producer source/signature proof and the complete typed dependency graph.
8. Complete bounded mutation and full-candidate acceptance/integration gates.

Only this report is committed. Existing controller dirt and untracked files are
preserved. The protected migration ledger was neither modified nor staged; its
before/after SHA-256 remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push or deployment was made.
