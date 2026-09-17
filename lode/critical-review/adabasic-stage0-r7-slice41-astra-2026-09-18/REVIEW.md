# AdaBasic Stage 0 R7 Slice41 — independent Astra review

**REJECT integration and cherry-pick.** Slice41 fixes the two concrete Slice40
regressions/gaps and passes every requested retained semantic matrix. The wider
review nevertheless finds wrong accepted results through exception aliases in
parameter/captured opens, including **eight cases with zero obligations**. The
new frame/environment/value tables do not implement the frozen evaluated graph.
The exact focused gate also retains the separately held Slice39 selector error.
Obligations 1–8 remain open. This review grants no integration, rebuild, corpus
acceptance, heavyweight gate, or qualification.

Candidate: `692d4803be8add374a48a75b2a8cd408f48b47d6`, branch
`family/adabasic-stage0-r7-slice41-luna`, worktree
`/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice41-luna`.
Base: `f9d950bbdbe36f479b4cdda5e94adcb0460820f7`.
Reviewed the complete two-commit range:

- `3bd27974fb931971b8ce53155c668bf315b55ecb` — new red Slice41 tests;
- `692d4803be8add374a48a75b2a8cd408f48b47d6` — resolver implementation, new-test corrections, focused Make target.

Read the supplied/project rules, applicable live context, locked migration goal,
Phase 8 authority and AdaBasic checked meaning, Stage 0 orders, and the complete
Slice40 review. No applicable `CONTEXT.md` was found. The candidate changes only
`lib/virtual_hosts.py`, new `fixtures/test_slice41.py`, and `Makefile`. No
pre-existing test, helper source, artifact, checker, or inventory file changed.
Controller preflight/postflight both record
`4344a66b36b8f33c5987381e06c2ea918c87e291` before this report commit.

## P1 — exception aliases lose the evaluated open and can invent a builtin identity

A new **16-case matrix** covers direct and captured functors, two consistent
module/parameter spellings, fresh versus standard-library actual exceptions,
and both consumer polarities. Every OCaml runtime exits zero. Every fresh full
check accepts. Every report has **zero obligations**. All eight fresh-exception
cases have **wrong consumer polarity**; the eight standard-library controls are
correct. The immutable base has exactly the same outcomes. This is a retained
defect in the required evaluated-environment contract, not a new regression.

P below is the retained accepted 167-byte legacy AdaBasic program; O is the
13-byte string `"ordinary text"`. Full sources are retained in the evidence.

```ocaml
module Make(Q:sig exception Not_found end)=struct
  open Q
  exception F=Not_found
end
module Arg=struct exception Not_found end
module R=Make(Arg)
module M=R
let n=String.length
  (try raise M.F with Stdlib.Not_found -> P | _ -> O)
```

Runtime returns **13**, but the candidate reports that P reaches `String.length`.
Swapping P/O returns **167** and loses the live consumer. The captured variant
puts the open and alias inside `Inner()`, then applies `R.Inner()`; it fails in
the same way. Renaming Make/Q consistently to Creator/Payload does not help.

The fresh trace proves the missing edge. The exported alias declaration carries
its allocation, but `exception_identity_for_name` follows the alias at
`lib/virtual_hosts.py:1516–1518` without carrying that evaluated environment.
`opened_module_identities` at `:1428–1432` calls `visible_open_targets` without
`inherited_instance`. The trace records `resolve_module_reference("Q", 42, ...)`
returning `None` with `inherited_instance=None`, despite the Make application
record containing Arg as its actual. The open is omitted. The final standard
exception fallback at `:1568–1569` then resolves the unqualified `Not_found` as
`stdlib:Not_found`; `M.F` receives that same wrong identity.

An additional **eight-case matrix** uses ordinary E and X.E exception aliases
through a parameter open. All runtimes and fresh checks succeed, but all eight
reports have `unsupported-try-handler`; four live consumers are lost. These
outcomes also match the base. The builtin spelling changes a missing environment
from an explicit obligation into a wrong zero-obligation conclusion. The common
environment must reach exception aliases and their opens, not only module aliases
and includes.

Evidence: `slice41_alias_fallback-results.json`, all sixteen runtime sources and
eight wrong reports; `slice41_extra-results.json`; their immutable-base results;
`alias-builtin-fallback-False-False-False-True-slice41-trace.json`; and
`parameter-open-exception-alias-E-True-True-slice41-trace.json`. Checking clears
both caches, JSON-round-trips and re-hashes reports, and uses the authentic
rebuilt producer without inventory repair.

## P2 — the added tables are not the required persistent evaluated graph

The implementation makes useful repairs: declaration-parent results are cached,
application allocations use flat IDs, and callee resolution is memoized by source
application/caller. Fresh traces of the retained repeated-application and
parameter-selected-callee cases confirm **one callee resolution per key** and no
recursive instance serialization. The prior Slice40 traces were all replayed.
The 76 environment cases retain the correct distinct callers, closures, actuals,
owners, and generativity. Those repairs should be preserved.

The remaining graph requirement is still demonstrably incomplete:

- `lexical_environments` is only a frame-ID-to-string table, populated at
  `:1366`. No lookup consumes it. It has no bindings, source-order predecessor,
  evaluated-open target, allocation, or capture edges. In the repeated-application
  and parameter-selected-callee traces it is entirely empty, although application
  records exist. Their `caller_environment`/`captured_environment` fields refer
  to allocation tokens, not these lexical environments.
- `module_values` and `functor_values` are only populated by `module_identity`
  at `:622–627`. No resolver reads either table. They store uninstantiated source
  rows; instantiated module values and captured functor values are still
  reconstructed from binding rows and application chains.
- `lexical_frame` interns frames when a lookup first asks for them. It selects
  a parent only from frames already encountered and never repairs the link.
  In both the successful parameter-open trace and the failing alias trace, an
  inner frame is allocated as `frame-1` with parent `None`; the root is then
  allocated as `frame-2`, also with parent `None`. The inner frame remains
  disconnected. `open_is_visible` at `:1398–1401` compensates with the structural
  path-prefix fallback. This is recorded query-order-dependent graph state,
  not a complete lexical-parent graph. No output divergence from reordering
  queries is claimed here.
- `resolve_module_reference` still gathers declaration/open candidates and
  selects `max(candidates, key=...)` at `:1112`, while the parameter shadow check
  reconstructs intervening frames. Persistent source-order environment events
  do not own that selection. The alias failure above demonstrates a lookup
  path that never receives the active environment.
- The new `export_cycles` set is only written. The export enumerators still
  return empty lists at `:1250–1252` and `:1310–1312`. The separate
  `has_unresolved_exports` cycle branch now returns True, which is an improvement,
  but the set does not enforce an obligation at every dropped export. No cycle
  occurred in these traces; this is an unclosed explicit contract, not a claimed
  observed recursion failure.

These are correctness/design findings, not performance claims. Passing bounded
runtime matrices does not waive the frozen requirement for separately represented
declarations, lexical environments, evaluated values, applications, and followed
edges. No fixture-name dispatch was found. The required whole-graph contract
cannot be accepted on the presence of write-only table names.

Evidence: `slice41_trace-results.json`, its five complete graph snapshots, the
fallback trace, and the static consumers of the named tables in the exact diff.

## Passing semantic and literal evidence

Every case in this table has a successful real OCaml runtime, correct consumer
polarity, accepted fresh full checking, and zero obligations. Matrices overlap;
their counts must not be added as unique coverage.

| Matrix | Cases | Correct polarity | Accepted fresh checks | Obligations |
| --- | ---: | ---: | ---: | ---: |
| Slice37 identities | 80 | 80 | 80 | 0 |
| Slice37 renamed | 8 | 8 | 8 | 0 |
| Slice36 | 84 | 84 | 84 | 0 |
| Slice35 | 88 | 88 | 88 | 0 |
| Slice34, including older survivors | 82 | 82 | 82 | 0 |
| Slice38 expression controls | 10 | 10 | 10 | 0 |
| Slice39 environments | 76 | 76 | 76 | 0 |
| Slice39 source order | 32 | 32 | 32 | 0 |
| Slice39 renamed regressions | 8 | 8 | 8 | 0 |
| Slice40 equal/unequal payloads | 12 | 12 | 12 | 0 |
| Slice40 parameter-open matrix | 32 | 32 | 32 | 0 |
| New consistent parameter-open renamings | 32 | 32 | 32 | 0 |
| New captured/module/local-open combinations | 32 | 32 | 32 | 0 |
| New supported payload/pattern shapes | 32 | 32 | 32 | 0 |

The environment split remains 28 different-caller/same-closure cases, 20
same-caller/different-closure cases, and 28 parameter-selected-callee cases. It
includes alias/include, nested ownership, anonymous/unit slots, later equal-name
parameters, inner-parameter precedence, and both actual orders. The new captured
matrix crosses open/no-open, direct/captured functor, qualified/local-open use,
both actual identities, and both polarities. The renaming matrix changes all
user module/exception names consistently while preserving the intentional name
collision between an exported module and a parameter.

The explicit `binding-pattern-literal` consumer audit finds the repaired definite
non-match branch at `:1857–1860`. Authentic string literals with unequal decoded
payloads now return `no`. Equal values, empty and underscore strings, wildcards,
whole-exception aliases, and whole-exception or-patterns retain correct outcomes.
Inventory and checker binding projections retain the general `binding-pattern-`
prefix; scalar wire validation still requires the explicit literal variant.

The retained real `String.sub / Bytes.sub` payload is read from OCaml. Both
String.sub positive controls now return 167 with a live consumer and zero
obligations. Bytes.sub's empty-pattern control returns 13 with no consumer; its
real-payload control returns 167 with a consumer. Both have zero obligations and
accepted fresh checks. The new Bytes.of_string handling also passes a separate
builtin positive/negative pair. Three paired shadowing controls (direct module,
module alias, and open) preserve the base's explicit `unsupported-try-handler`;
they are not promoted to supported zero-obligation results.

Sixteen further payload cases with an alias or or-pattern *inside* the exception
payload retain `unsupported-try-pattern` exactly as at the base. Their eight
live consumers remain unresolved. These are distinct from the supported
whole-exception wrappers above and are not claimed fixed or accepted as complete.
Existing unsupported expression/function cases and the unused coercion's
`invalid AST span` refusal also retain their prior outcomes. The semantic
comparison of the older collectors changes only the intended String.sub and
Bytes.sub repairs; it finds no new regression in those controls.

## Wire, provenance, cache, and helper preservation

The actual helper emits all seven scalar pattern controls as
`binding-pattern-literal`, with complete string/integer/char/float fields and
bindings. Wildcards remain `binding-pattern-pattern` with empty bindings. The
authentic expression-open and local-exception variants, including explicit null
local alias, retain their accepted positive controls.

The retained 149-malformed-report wire matrix has **298 supplied/no-bundle early
refusals**, all before all nine guards: source-bundle authentication/freezing,
raw reads, compiler-libs rerun, extraction, virtual-host attachment, program-graph
validation, virtual-host verification, and subprocess execution. Every guard
count is zero. All **149 real no-bundle denial checks** refuse without attempted
subprocess execution. Real Git and source-read controls each raise PermissionError.

The 57 scalar mutations in both entries, 40 Slice35 and 26 Slice36 guarded
observations, 35 binding/projection refusals, 18 omission/retagging/metadata early
refusals, cross-file/phase swaps, and twelve pre-proof projection attacks retain
their outcomes. Or-pattern binding shape, reordered/multiple bindings, generic
expressions, nested patterns, and explicit null structure paths retain theirs.
The old collectors' semantic/status/guard/cache projections were compared by
case name against the preserved Slice40 observations.

Cache A → changed B at the same repo/pin/path → A retains process counts
**1 → 1 → 0**. The real zero-second parser timeout retries, with two processes;
mutating a returned result does not poison the cache. Valid → forged parser
evidence → valid remains accept → refuse → accept. Cold frozen-bundle generation
and checking succeed with real source/Git reads denied, while altered bundles
refuse. Both A4G controls still refuse for missing independent replay. Assembly,
bytes, signature, offset, wrapper, and comment controls retain their recorded
outcomes, including existing obligations where applicable.

No helper rebuild ran. The prior controller receipt remains
`lode/critical-review/adabasic-stage0-r7-slice40-rebuild-2026-09-18/receipt.json`,
SHA-256 `e6833d3d58e1f8a204bd12f641417fec986ef80f119d04d5df926a4b6c3350b3`.
Its recorded command is:

```sh
timeout 120 ocamlfind ocamlopt -package compiler-libs.common,yojson -linkpkg \
  -o bin/ast_inventory.exe bin/ast_inventory.ml
```

That was the controller's Slice40 rebuild at `f3e27f0`, followed by artifact commit
`da2490f` and final base `f9d950b`. The receipt records OCaml 5.3.0, exit 0,
0.716070875 seconds, and empty retained stdout/stderr. This review verifies every
pre-build hash against `f3e27f0`, every post-build hash against `da2490f` and
Slice41, and the artifact-only diff. `ocamlfind ocamlopt -version` returns 5.3.0;
that version query does not rebuild. No second reproducible build is claimed.

| Preserved file/tool | SHA-256 |
| --- | --- |
| `bin/ast_inventory.ml` | `d88555557def3ae3faaa83ad94118d822410f92ce73fae74cff6ce6e30d9bac3` |
| `bin/ast_inventory.exe` | `784b4369d06278c74337a7c351fe8bfb8376ce798fe5794e96dec1cd4294dd59` |
| `bin/ast_inventory.cmi` | `2c0c8a51eefdad5ff71cd61c342b4acb97bcb98e7e3f23a10fc9a2f91dde6175` |
| `bin/ast_inventory.cmx` | `46d77424a07dc4f8b0bd98b79ca08cf791f76d78eafe76a21acfb2cf3efe7b07` |
| `bin/ast_inventory.o` | `510a3ecbdb1d0420a5c861377539de40981e1e8d79136059e504f0ebdd26e4c9` |
| Retained AdaBasic executable | `311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af` |

## Red integrity and held Slice39 gate

The exact `3bd2797` archive changes only the new Slice41 fixture from the base.
Its unchanged four tests run against its authentic original helper: **four
failures, zero errors**. Three failures are genuine implementation evidence:
unequal-payload obligation, wrong module-parameter-open consumer, and missing
Bytes.sub consumer. The fourth is a wrong runtime expectation in the new renamed
case: it renames parameter X to XRenamed but leaves Q's exported module named X,
so opening Q cannot shadow XRenamed. Runtime returns 13 while the test expects 23.

`692d480` keeps that parameter named X and renames Q, restoring the intended
collision; it also adds the other polarity. All assertions remain intact. This
is a correction confined to a newly added test, not approval to edit an existing
fixture. It tests fewer renamed identifiers than a fully consistent renaming;
the independent 32-case renaming matrix supplies that missing coverage. The
new tests have no structural assertions about the claimed environment graph.
Their 23-byte `CONTRACT P\nEND CONTRACT` flow marker is also distinct from the
accepted 167-byte legacy program used in the independent runtime/fresh-check
matrices. No manually retagged producer evidence is used here.

The immutable focused wrapper and exact `make test-slice41` each run **111 tests:
110 pass, zero assertion failures, one error**. All four new tests pass. The
wrapper records 541 authentic helper calls and zero build calls. The unchanged
held failure from the exact Make invocation is:

```text
ERROR: test_erased_literal_discriminator_and_local_alias_refuse_at_wire (fixtures.test_slice39.Slice39VariantContract.test_erased_literal_discriminator_and_local_alias_refuse_at_wire)
Traceback (most recent call last):
  File "/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice41-luna/fixtures/test_slice39.py", line 72, in test_erased_literal_discriminator_and_local_alias_refuse_at_wire
    literal = next(node for node in nodes
              ^^^^^^^^^^^^^^^^^^^^^^^^^^^
StopIteration

Ran 111 tests in 20.725s

FAILED (errors=1)
make: *** [Makefile:23: test-slice41] Error 1
```

Line 73 selects `binding-pattern-pattern` for a literal, contrary to the frozen
explicit-literal producer contract. This error occurs before either refusal
assertion. The independent authentic wire controls prove both refusals, including
the early boundary. The test error is a stale representation selector, separate
from the wrong evaluated results above. The exact proposed correction remains:

```diff
-                       if node["node_kind"] == "binding-pattern-pattern"
+                       if node["node_kind"] == "binding-pattern-literal"
```

**Still unchanged, unapproved, unexecuted as a patched test, and unwaived.** Keep
its discriminator filter, mutations, hashing, and both refusal assertions exact.
The current focused gate remains failed. Its correction requires the previously
specified explicit user approval; neither this review nor passing independent
controls provides that approval. The new `test-slice41` target names the full
module list, has no build prerequisite/discovery, and is in `.PHONY`.

## Public boundary and bounded next correction — Slice42

All five locked FC01 sources and the manifest still match Phase 8. The AdaBasic
fixture retains SHA-256
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`.
Its real public check still exits 1 at line 2 with
`ABAS-E2101: TARGET requires a dotted target name`; the legacy positive passes.
This external frontend dependency stays separate. No authority is given to
change `TARGET PlutusV3`, `USES`, ordinary `VALIDATOR Claim`, `SPENDING CONTEXT Ctx`,
or general typed DIM initialization.

Preserve Slice41 at its exact tip. A bounded isolated successor should:

1. Add genuine red regressions using the accepted legacy source for all sixteen
   fresh/stdlib alias cases, all eight ordinary E/X.E aliases, both polarities,
   captured/local opens, and consistent renamings. Carry the evaluated environment
   through exception identity and alias resolution. A missing parameter open
   must never permit a standard-exception spelling fallback.
2. Complete the already frozen graph contract. Build declaration and lexical
   parents independently of lookup order. Store persistent binding/event
   environments per evaluated frame/allocation, module values, and captured
   functor values. Resolve opens in those environments. Give aliases, includes,
   parameter references, and exception references the same evaluated lookup.
   Preserve the now-working callee/actual memoization and flat allocation IDs.
   Follow stored edges; remove the compensating path/query fallback and make
   every unresolved/cyclic export explicit rather than silently dropping it.
3. Add structural tests that inspect those actual edges and environment bindings,
   including root-before/after-query controls, distinct callers and captures,
   source order, nearer frames, inner parameters, and one callee/actual set per
   application/caller. Unused table names are not evidence of graph evaluation.
4. Retain all matrices and exact old tests in this report, the old real sub and
   bytes-sub payload controls, and wire/provenance/cache checks. Require real
   runtime agreement, fresh check acceptance, and zero obligations for the
   supported cases. Preserve the separately classified unsupported controls.
5. Keep the held selector unchanged unless the user approves the exact one-line
   correction. Even that approval would not clear the independent findings.

Suggested bounded ACL remains `lib/virtual_hosts.py`, new
`fixtures/test_slice42.py`, and the named focused Make/`.PHONY` entries. If a
separate environment module is required, name it explicitly in the controller's
frozen ACL before dispatch. No helper or artifact change is required by these
verified findings; any such change needs its own authorization and rebuild
receipt. This is a correction proposal, not a build lease or integration order.

All eight original obligations remain open: virtual-host provenance/parser
rerun; full AST/builder/assembly/transformation evaluation; semantic case/group/
binding resolution; source/consumer ownership; source-derived replacement for
limited legacy replay; production reads-denied/no-oracle coverage; source and
signature proofs with complete typed dependencies; and bounded mutation/full
candidate acceptance and integration gates.

## Exact commands, outcomes, and immutable evidence

Reviewer-owned evidence:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice41-astra-review-xj5f21cq/`.
It retains original/copy hashes, complete sources/results, wrong reports, exact
red archive and log, base comparisons, fresh traces, provenance checks, and
pre/postflight seals. Copied retained collectors change only the candidate/evidence
paths and the explicitly named focused module list. Their helper seal remains
exact. Audit hooks refuse implicit build tools. Previous evidence is not altered.

Candidate cwd, sequential collection:

```sh
EVIDENCE=/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice41-astra-review-xj5f21cq
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/immutable_focused.py"
timeout --kill-after=5s 240 python3 -B "$EVIDENCE/slice37_flow.py"
timeout --kill-after=5s 910 python3 -B "$EVIDENCE/run_new36.py"
timeout --kill-after=5s 2950 python3 -B "$EVIDENCE/bounded_retained.py"
timeout --kill-after=5s 730 python3 -B "$EVIDENCE/run_followup.py"
timeout --kill-after=5s 120 python3 -B "$EVIDENCE/slice39_order.py"
timeout --kill-after=5s 90 python3 -B "$EVIDENCE/slice39_renamed.py"
timeout --kill-after=5s 90 python3 -B "$EVIDENCE/slice39_trace.py"
timeout --kill-after=5s 120 python3 -B "$EVIDENCE/slice40_extra.py"
timeout --kill-after=5s 120 python3 -B "$EVIDENCE/slice40_wire.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/slice40_trace.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/slice40_trace-v2.py"
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 310 make test-slice41
timeout --kill-after=5s 180 python3 -B "$EVIDENCE/slice41_extra.py"
timeout --kill-after=5s 90 python3 -B "$EVIDENCE/slice41_trace.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/slice41_byte_bindings.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/slice41_alias_fallback.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/slice41_fallback_trace.py"
git diff --check f9d950b..HEAD
```

The wrapper exits **1**; Make exits **2**; every other listed collector/check
exits **0**. The wrapper takes 31.770 seconds and exact Make 20.725 seconds.
The six, twelve, and seven sequential child collectors in the retained runners
all exit zero within their individual bounds. No timeout occurs. A collector's
zero exit means completed observations; failed semantic cases above remain
failures. Runtime children have ten-second bounds. No timing comparison or
performance claim is made.

Exact red archive cwd:

```sh
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 310 python3 -B immutable_focused.py
```

Exit **1**, four failures/zero errors in 3.541 seconds. No archived source changed.
Base comparisons, launched from candidate cwd with a base-bound copied probe:

```sh
timeout --kill-after=5s 90 python3 -B "$EVIDENCE/base-control/comparisons.py"
timeout --kill-after=5s 90 python3 -B "$EVIDENCE/base-control/additional.py"
```

Both exit **0**. Controller cwd:

```sh
timeout --kill-after=5s 20 python3 -B scripts/test/family/check_locked_fc01_sources.py
timeout --kill-after=5s 20 /Users/angerman/Projects/zw3rk/cabol/_build/default/src/adabasic/adabasic_main.exe check /Users/angerman/Projects/zw3rk/cabol/test/family/locked_fc01/family_vesting_claim.abas
```

Exits **0** and **1**, respectively, with the exact public diagnostic above.
`make test` is skipped because it rebuilds and discovers all fixtures; the complete
named focused gate was run instead. No Dune/full lane, production mutation/census/
corpus, helper rebuild, or heavyweight gate ran.

All **277 candidate tracked files** and **276 base tracked files** retain their
preflight hashes and match their exact committed blobs. Both worktrees retain
their exact HEADs and clean status. All **2,352 files** in the prior Slice40 review
evidence retain their hashes. The protected rebuild receipt, logs, previous report,
migration ledger, and unrelated corpus goal/plan files are unchanged. The ledger
remains unstaged at SHA-256
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this report is committed in the controller with `git commit --only`.
Nothing was integrated, pushed, or deployed.
