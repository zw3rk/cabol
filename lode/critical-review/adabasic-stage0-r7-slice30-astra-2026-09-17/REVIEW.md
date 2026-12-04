# AdaBasic Stage 0 R7 slice 30 — independent Astra review

**REJECT integration and cherry-pick.** All **120/120 focused tests** pass.
The exact slice29 open-order consumer errors are repaired in the producer.
The checker now rejects authentic expression-open and local-exception reports.
Adjacent runnable opened-export cases still produce accepted false consumer
proofs and omit real consumers without an obligation. The recursive wire
boundary remains incomplete, including accepted unknown resolution-gap fields.
Obligation 1 remains open; obligations 2–8 remain open. This is neither
full-report nor Stage 0 acceptance. No integration order is approved.

Candidate: `56ab4861c4ea91e93fc44f2afb86e4d3b5b2a7fa`, branch
`family/adabasic-stage0-r7-slice30-luna`, worktree
`/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice30-luna`.
Base: `25483a0f989b76c981b7c89e5a3c2f7875b85c2c`.
Reviewed commits: `25dad75`, `deead96`, `91ed606`, `c37f24c`, `56ab486`.
Only `fixtures/test_slice30.py`, `lib/checker.py`, and `lib/virtual_hosts.py`
change in this range. Controller preflight HEAD was
`037059bf58b735daf70b542d1e307dccb84081aa`.

Authority read: supplied/on-disk agent instructions, the locked five-language
goal and Stage 0 work orders, the Phase 8 locked AdaBasic source and checked
meaning, and the complete slice29 rejection and retained controls. No applicable
`CONTEXT.md` was found. This review changes no locked authority, prior
physical-source acceptance, or migration disposition.

In the examples below, **P** is the retained accepted **167-byte** legacy
AdaBasic program; **O** is `"ordinary text"` (**13 bytes**). Retained source
files contain their complete bytes. Every counterexample reported below runs
successfully on OCaml **5.3.0**. Fresh full checks clear both caches and receive
independently JSON-round-tripped reports with recomputed `content_sha256`.
No consumer claim or source fact is repaired in a submitted report.

## P1 — the closed AST detail schema rejects authentic producer variants

Both branch arrangements of this repaired slice29 example now have the correct
consumer facts, but a fresh `check()` refuses the generated report:

```ocaml
module M = struct module A = struct exception Not_found end end
let n = String.length
  (try (let open M in let open A in raise Not_found)
   with Stdlib.Not_found -> P | _ -> O)
```

The runtime prints **13**, the producer correctly has no P consumer, and the
checker returns `inventory rows row 185 ast node detail fields`, with **zero
compiler-libs and zero AdaBasic processes**. The branch swap prints **167** and
correctly has a producer consumer, but receives the same refusal.

The same regression affects an ordinary local exception:

```ocaml
module M = struct exception Not_found end
open M
let n = String.length
  (try (let exception Not_found in raise Not_found)
   with M.Not_found -> P | _ -> O)
```

This prints **13** and its branch swap prints **167**. Both generated reports
are refused. Even an unused local exception in a previous expression makes
an otherwise valid report fail this boundary.

The unchanged helper emits both `Pexp_open` and `Pexp_letexception` as
`node_kind: "expression"`. Their authentic detail objects contain respectively
`path` and `name`/`alias`/`local_exception`
(`bin/ast_inventory.ml:15–24,87–99`). The new checker allowlist has no matching
expression variant and assigns the empty allowed set
(`lib/checker.py:284–307`). The new flow tests invoke `_consumer_edges`
directly; they do not verify full generated-report acceptance.

The retained slice25–slice28 controls show **17** previously accepted reports
now refused for this reason. The three affected slice29 expression-open pairs
add six refusals. New expression-open alias, enclosing-scope, sibling, and scope
exit controls have correct producer polarity but also fail full checking.
Keep producer-specific closure, include every authentic variant, and exercise
both generation and fresh checking in the paired regressions.

## P1 — unauthenticated opened exports still become false Stdlib proofs

This runnable example prints **13** but both generation and a fresh full check
accept a P consumer at `String.length`, with **no evaluator obligation**:

```ocaml
module A = struct exception Not_found end
module M = struct include A end
open M
let n = String.length
  (try raise Not_found with Stdlib.Not_found -> P | _ -> O)
```

Swapping P and O prints **167** and loses the real consumer, again with no
obligation. Each full check invokes one compiler-libs process and one AdaBasic
process. The program raises A's custom exception, not Stdlib's exception.

A nested module exported through `include` has the same accepted wrong pair:

```ocaml
module A = struct exception Not_found = Stdlib.Not_found end
module X = struct module A = struct exception Not_found end end
module M = struct include X end
open M
open A
let n = String.length
  (try raise Not_found with Stdlib.Not_found -> P | _ -> O)
```

The later `open M` supplies X.A in the runtime. The reconstructed environment
uses the earlier direct A. P in the displayed handler gives **13** with a false
consumer; P in the wildcard gives **167** with an omitted consumer.

The paired functor case also runs and is accepted with these same wrong facts:

```ocaml
module Make () = struct exception Not_found end
module M = Make ()
open M
let n = String.length
  (try raise Not_found with Stdlib.Not_found -> P | _ -> O)
```

These are residual adjacent failures, not a claim that slice30 introduced
include or functor support. The current lookup collects direct declarations
and named open exports (`lib/virtual_hosts.py:692–727`). Exception export
lookup requires the declaration's immediate module identity to equal the
opened identity (`:835–854`). Opens that yield no matching declaration supply
no event (`:898–901`), after which the unqualified spelling falls through to
Stdlib (`:924–925`). The accepted report has no evidence that the unsupported
export was absent. If exports cannot yet be reconstructed, retain a located
obligation and stop the definite consumer proof. Do not infer Stdlib identity
from the missing export model.

## P2 — missing and unknown nested wires still cross the early boundary

The original composite `binding.kind` exceptions are repaired. The new controls
exercise `null`, booleans, integers, a float, empty string, lists, and nested
objects in unresolved, lexical-declaration, and qualified-declaration bindings,
in both report and inventory calls. All **132** supplied-bundle/no-bundle
checks refuse structurally with zero guarded calls and no `TypeError`.
Required binding names, questions, symbol IDs, qualified paths, and modules
also reject null, empty, list, and object values. Genuine nullable qualified
aliases remain semantic evidence, not malformed shape.

The remaining holes are independently reproducible from a fully accepted
baseline containing two P instances:

| Mutation | Supplied-bundle guard | No-bundle guard | Fresh full check |
| --- | --- | --- | --- |
| Remove program `consumer_provenance` or virtual-host `consumer` | One `_raw` call | One freeze call | Refuses after 1 AST / 2 AdaBasic processes |
| Remove application-detail `callee`, `callee_node_id`, `callee_kind`, `argument_labels`, or `argument_nodes` | One `_raw` call | One freeze call | Refuses after replay |
| Remove value-binding detail keys such as `binding_group_id`, `recursive`, `bindings`, or `scope` | One `_raw` call | One freeze call | Refuses after replay |
| Add deeply nested `evidence` to a call's argument edge, in either projection | One `_raw` call | One freeze call | Refuses after 1 / 2 processes |
| Add deeply nested `evidence`, `alias`, or `alternate` to a top-level resolution gap | One `_raw` call | One freeze call | **Accepts**, after 1 / 2 processes |

Consumer containers remain optional in the shape walk
(`lib/checker.py:160–163,194–196`). AST detail validation mainly tests fields
only when present (`:310–354`); an allowed-field set is not a required-field
set. Argument edges have no allowed-field check (`:356–363`). Inventory
resolution-gap rows have a closed field set, but their top-level projection
still does not (`:794–802`). A recomputed report digest does not fix these holes.

A real audit-hook control confirms the public-entry consequence. The original
malformed consumer record now refuses with no attempted Git command. Removing
its entire required `consumer_provenance` container instead attempts:

```text
git -C <retained tiny repository> ls-tree -rz --name-only 6454dda56cab3235b2dc5db52161e83f0bfa95ef
PermissionError: Git denied
```

Thus the reordered no-bundle shape check fixes the original record but does
not yet guarantee an early refusal for all malformed records.

Every new guarded check instruments source freeze, `_raw`, compiler-libs
replay, extraction, virtual-host attachment, program-graph validation,
virtual-host verification, and `subprocess.run`. The guards stop at the first
crossing. All **376** early refusals in the new **490-call** matrix have zero
calls to all eight guards. The other **114** calls cross at `_raw` or freeze;
none throws a type exception. These are 245 bounded wire variants checked
through both entry forms, not 245 distinct bugs. They include two nullable
module-name changes that are semantic comparisons; null module names are not
classified here as malformed universally.

The retained slice28 matrix now gives **682/682** early refusals, zero source
accesses/subprocesses, and zero type exceptions. Of the retained slice29
**151** mutations, **147** refuse early and four cross the source boundary.
Two crossings change an authentic qualified alias to another valid string and
are semantic comparisons. The other two remove required consumer containers.
Its separate malformed no-bundle control also now refuses early.

## Repaired and preserved behavior

- Exact slice29 direct-module versus later-open priority, reversed declaration
  order versus multiple opens, and captured aliases now have correct consumer
  polarity and pass fresh full checking. Repeated `open First; open Second;
  open First`, later direct declarations, and nested aliases captured through
  opens also pass new runtime pairs.
- Nested expression opens now resolve the module name introduced by an outer
  expression open. Their producer results and scope-exit controls are correct;
  full-check acceptance remains blocked by the P1 schema regression above.
- Top-level ancestor opens, enclosing and deep-enclosing module lookup,
  nonlocal declaration/open order, sibling isolation, direct/nested/local
  module aliases, opened Stdlib shadows, and Stdlib after a local module's
  scope exit retain tested polarity. Same-name unqualified exception aliases
  keep a located obligation instead of proving a consumer.
- All twelve retained exact byte-pattern controls (six pairs: octal, Unicode,
  named quoted, continued, empty, decimal) preserve prior facts and fresh-check
  results. Parenthesized payloads, lazy/comment wrappers, true/false assertions,
  String.sub payloads, and constructor shadows preserve their observations.
  Bytes.sub, unknown constructors, and a raising assertion condition retain
  located obligations. The authentic expression/local-exception schema
  regression is the exception to preserved full-check behavior.
- Ordinary, nested/functor, and nullable-name signatures remain accepted.
  The nested functor signature still emits module-declaration AST nodes with
  no binding rows; obligation 7 is not closed. Own/enclosing module values and
  local module-initializer effects retain their tested obligations.
- Exact ASCII/non-ASCII assembly spans remain correct. A forged discarded
  outer consumer refuses. Both A4G controls still refuse `missing independent
  replay`.
- A real zero-second parser timeout followed by a 30-second retry gives timeout
  then acceptance, with two processes. Mutating a returned result does not
  poison the parser cache. Full valid → altered parser → identical valid
  checking remains accept → refuse → accept.
- Cold generation and fresh checking succeed with a supplied frozen bundle
  while audit hooks deny Git subprocesses and source-repository opens. Explicit
  attempted reads prove both guards active. Each operation invokes the AST
  helper once and AdaBasic twice. An altered bundle refuses with zero
  subprocesses. This tiny-repository control does not close production-wide
  reads-denied coverage or the malformed no-bundle finding above.
- The legacy positive passes; the incomplete negative refuses. The exact
  locked fixture still refuses on line 2 with `ABAS-E2101: TARGET requires a
  dotted target name`. Locked support is not established. The authority
  remains ordinary `VALIDATOR Claim`, explicit `SPENDING CONTEXT Ctx`, and
  general typed `DIM ClaimDatum AS VestingDatum = Ctx.Datum`, with no hidden
  identifier meanings.

## Commands, evidence, and immutability

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice30-astra-review-9ktjj6ni/`.
It retains source controls, exact scripts, raw output, summaries, subprocess
audit, preflight state, and before/after hashes. Tiny reports use a frozen
synthetic bundle with one nonempty source and 185 empty paths. They are not
production census generation.

The following bounded commands ran from the unchanged candidate; every listed
command exited **0**. Script exit zero means collection completed, not that all
observations passed review. Flow and schema collectors write their raw output
to their matching `.out` file; the focused wrapper writes its own log.

```sh
EVIDENCE=/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice30-astra-review-9ktjj6ni
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/immutable_focused.py"
timeout --kill-after=5s 500 python3 -B "$EVIDENCE/retained_replay.py"
timeout --kill-after=5s 240 python3 -B "$EVIDENCE/slice29_replay.py"
timeout --kill-after=5s 100 python3 -B "$EVIDENCE/slice30_flow.py" > "$EVIDENCE/slice30_flow.out" 2>&1
timeout --kill-after=5s 120 python3 -B "$EVIDENCE/slice30_schema.py" > "$EVIDENCE/slice30_schema.out" 2>&1
timeout --kill-after=5s 30 python3 -B "$EVIDENCE/slice30_no_bundle.py" > "$EVIDENCE/slice30_no_bundle.out" 2>&1
git diff --check 25483a0..56ab486
```

The focused wrapper loads `fixtures.test_slice16` through
`fixtures.test_slice30` plus `fixtures.test_virtual_hosts`: **120 tests**, zero
failures/errors, **5.180 seconds**, **187 tracked-helper invocations**, zero
build invocations. The exact set is the prior 111 tests plus nine new methods;
the supplied 114-test count is not the count of this set. The wrapper rejects
build tools and checks the tracked helper path and hash at each invocation.
`make test` was not used because it rebuilds the helper and runs full discovery.

`retained_replay.py` sequentially runs the thirteen slice25–slice28 flow,
schema, byte/signature, and boundary collectors named in the slice29 review.
`slice29_replay.py` runs `slice29_flow`, `slice29_schema`, and `slice29_extra`.
Each child has a 60-second timeout and 70-second parent bound. OCaml runtime
controls have ten-second bounds. Four old slice27 duplicate-module controls
and the old slice29 pair referring to M during M's definition remain invalid
OCaml controls and are excluded. The corrected deep-enclosing pair passes.
All 26 new slice30 flow controls run successfully.

All tracked helper bytes, helper source, and the AdaBasic executable remain
unchanged and equal the prior review's hashes. No rebuild occurred.

| Artifact | SHA-256 |
| --- | --- |
| `ast_inventory.cmi` | `34a7f94fa461db8767ce37d8780766d55dedc068e3028609d537c7beb1d8996e` |
| `ast_inventory.cmx` | `13de6f310202efd978575d0ef87e05db44999ad005dd07f7a4666855ef7ab77d` |
| `ast_inventory.exe` | `65f2ae8a7768a93115e95a810300c97c69e40b6dc9dc2315405ce6c5d9657897` |
| `ast_inventory.o` | `81598ce2cc2c2d75a49fef6e0d3394d3bf58eb671268bd17e80aff0ed13ebfa4` |
| `ast_inventory.ml` | `b0fd98caa6d4b2909563bac286e7e7a3a201125544225313f55c79dc5bd90123` |
| AdaBasic executable | `311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af` |

| Evidence output | SHA-256 |
| --- | --- |
| `focused-immutable.out` | `7fc26811ff3942a42272ab4799d78b5b3eafa753866e3716217a073dbe8e8ada` |
| `slice29_flow.out` | `772dc326bb2ac79da4ed1640ca9b5c31da045069254a4cc7dae7c6aa178808df` |
| `slice29_schema.out` | `e2f393e5ad6757f1de0f1a96c498a2515947458ee8aab2551d7a39d9eea1bfea` |
| `slice30_flow.out` | `09ec8c2b89d55e953a5366cdfaae53b296e58078b4339f12ef523706ec048a6f` |
| `slice30_schema.out` | `fc14fbd15118c7cd7685baecafe891a09fb9f796a4f586c71ceb035c6fcf1f03` |
| `slice30_no_bundle.out` | `38d4d0c68403b951cae0dc3ae70fdd38b63da066cdf7b89584ad3f9a764f3dfe` |

The candidate remains git-clean at its original HEAD. No candidate source,
test, or tracked artifact was modified. No Dune, helper build, heavyweight
campaign build, full test discovery, production mutation gate, corpus,
production generation, or integration/full gate ran. No performance claim is
made.

## Required next package and residual obligations

Repair authentic expression detail validation and test full generation plus
fresh checking. Preserve the corrected ordered-open cases. Model opened
exports or retain explicit obligations where the export proof is incomplete.
Complete the required/allowed wire fields for both projections and nested
records, before source freezing or reconstruction. Add positive and negative
regressions for the specific runnable and malformed cases above. Obtain fresh
immutable review before integration or any broad gate. The smallest useful
next gate is those paired regressions, the 120 focused tests, and these bounded
runtime/boundary controls.

All eight obligations remain explicit:

1. Virtual-host reconstruction, provenance, and independent parser rerun:
   rejected by this review.
2. Full AST evaluation and exact reconstruction of builders, assemblies,
   generated inputs, and transformed inputs.
3. Semantic case/group and binding resolution beyond reviewed physical edges.
4. Complete source/consumer ownership and behavior classification.
5. Replacement of limited legacy replay assumptions with source-derived proof.
6. Reads-denied/no-oracle coverage across production generation and checking.
7. Producer source/signature proof and the complete typed dependency graph.
8. Complete bounded mutation and full-candidate acceptance/integration gates.

Only this report is committed. Existing controller dirt and untracked files
are preserved. The protected migration ledger was neither modified nor staged;
its before/after SHA-256 remains
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
No push or deployment was made.
