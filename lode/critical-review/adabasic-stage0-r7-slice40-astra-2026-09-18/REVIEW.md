# AdaBasic Stage 0 R7 Slice40 — independent Astra review

**REJECT integration and cherry-pick.** Slice40 passes every requested retained
module matrix and closes the literal-payload erasure wire hole. It nevertheless
regresses unequal literal exception patterns, leaves a reproducible module-open
resolution defect, and does not implement the frozen application/environment
contract. The focused gate also has one demonstrably stale existing test lookup.
That test remains unchanged and unwaived. Obligations 1–8 remain open. This review
grants no integration, heavyweight build, corpus acceptance, or qualification.

Candidate: `f9d950bbdbe36f479b4cdda5e94adcb0460820f7`, branch
`family/adabasic-stage0-r7-slice40-luna`, worktree
`/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice40-luna`.
Base: `53b679b4ab4b05fba9a2de857b5e617baa7c4f2b`.

Reviewed the complete four-commit range:

- `ae93ffbd8de62b3b53b61bed44af68481df764c7` — red tests;
- `f3e27f0032d03ce04eb277ddcfd36eaf0443bc1d` — implementation and new-test changes;
- `da2490f5db0e680cf5454cd0afca2a310ebf4f65` — controller-built helper artifacts;
- `f9d950bbdbe36f479b4cdda5e94adcb0460820f7` — new-test lookup accepts the rebuilt producer.

Consulted the supplied/on-disk agent rules, locked migration goal, Phase 8
authority and AdaBasic checked meaning, Stage 0 orders, live state/readiness
context, and the complete Slice39 report. No applicable `CONTEXT.md` was found.
The nine changed files are within the stated Slice40 ACL. No pre-existing
fixture assertion changed. Controller evidence preflight and postflight both
record `f1cd862bf796e1d12551157eea2ef8ee8f94c162`.

## P1 — opening a functor parameter still produces wrong accepted results

A **32-case independent matrix** covers a module-valued parameter Q that exports
X, another parameter X, a preceding `open Q` or its absence, alias/include
consumers, body depths 0/1, both actual-argument identity orders, and both consumer
polarities. All sources run successfully under OCaml 5.3.0. All sixteen cases
with the open are wrong; the sixteen without it are correct. Every report passes
fresh checking, and all 32 have **zero obligations**. The immutable base has the
same failure: this is a retained defect in the required 40B contract, not a new
Slice40 regression.

P below is the retained accepted 167-byte legacy AdaBasic program and O is the
13-byte string `"ordinary text"`:

```ocaml
module Make
  (Q : sig module X : sig exception E end end)
  (X : sig exception E end) = struct
  module Scope = struct
    open Q
    module N = struct include X end
  end
end
module Export = struct module X = struct exception E end end
module Arg = struct exception E = Stdlib.Not_found end
module M = Make (Export) (Arg)
let n = String.length
  (try raise M.Scope.N.E with Stdlib.Not_found -> P | _ -> O)
```

Runtime returns 13; the candidate claims P reaches `String.length`. Swapping P/O
returns 167 but loses its consumer. The direct alias form fails in the same way.

The fresh trace identifies the missing environment. `visible_open_targets` at
`lib/virtual_hosts.py:1317–1319` resolves Q without `inherited_instance`. The
recorded `resolve_module_reference("Q", 102, ...)` returns `None`, despite Q
being bound in the active Make application. The open is omitted. The new
`frame_parents` scan therefore finds no local open shadow and takes the X
parameter at `:1013–1016`. It must instead take the X exported by Q in Scope.
An open needs the same evaluated lexical environment as an alias or include.

Evidence: `slice40_extra-results.json`, its full runtime sources and wrong
reports, `base-control/slice40_extra-results.json`, and
`parameter-open-1-include-True-False-True-slice40-trace-v2.json` in the evidence
directory below. Fresh checking clears both caches and round-trips/re-hashes the
report; no producer repair is used.

## P2 — the new literal kind regresses definite payload inequality

The retained `sub-empty-pattern-positive` now loses its live consumer and gains
`unsupported-try-pattern`. Its runtime returns 167, and fresh checking accepts
the report. The immutable base has the correct consumer and zero obligations.
The paired real-payload match still works. This was found by replaying the full
older collector, not by stopping after the requested module matrices passed.

A smaller independent control is:

```ocaml
let n = String.length
  (try failwith "foo" with Failure "bar" -> O | _ -> P)
```

Runtime selects P. The candidate reports no P consumer and one
`unsupported-try-pattern` obligation. A **12-case matrix** uses equal/unequal
`"foo"`, `"bar"`, `"_"`, and empty payloads in both polarities. The base gets all
twelve correct with zero obligations. The candidate adds an obligation in all
six unequal-payload cases and loses three live consumers; the other three
polarities retain the expected absence. All twelve fresh checks accept. The six
equal-payload cases remain correct without obligations.

`bin/ast_inventory.ml:31` correctly introduces `binding-pattern-literal`.
However, the definite unequal-payload branch at
`lib/virtual_hosts.py:1752–1754` still recognizes only
`binding-pattern-pattern` and `binding-pattern-constructor`. A decoded literal
that differs from the raised bytes now returns `"unknown"` instead of `"no"`.
The source inventory and checker binding projections use the general
`binding-pattern-` prefix and retain the new variant; this exact pattern consumer
was not updated. Thus 40A's wire repair passes, but its required exhaustive
consumer audit is incomplete.

Evidence: `slice25_sub-results.json`, `base-control/slice25_sub.out`, the twelve
`literal-payload-*` cases in both extra-matrix results, and
`blocker-comparisons.json`. These are actual producer outputs, not hand-retagged
inventory nodes. Existing unsupported function-pattern/expression obligations
are not claimed fixed by this review.

## P2 — application records do not complete the frozen module-value contract

The implementation now stores `callee`, caller/captured environment links,
ordered actual values, and allocation identity at
`lib/virtual_hosts.py:661–682`. `resolve_functor_parameter` follows those stored
callee/actual edges. This closes all eight retained parameter-selected-callee
obligations and is supported by the complete environment matrix below.

The rest of the frozen contract remains incomplete:

- `module_export_sources` still resolves the source callee on every visit at
  `:1140–1144`, before calling `application_instance`. A fresh trace of
  `Make(); try raise M.E with M.E -> ...` records a second `Make` lookup while
  M's application record already exists in that same analysis. The same
  allocation is visited twice. Actuals are memoized; callee lookup is not.
- Identity construction still recursively serializes instantiated identities
  at `:586–637`. The parameter-selected-callee trace records `_instance_token`
  receiving a tuple whose first element is already an `inst:[...]::symbol:...`
  string, then embedding that string inside another JSON identity. Six such
  serializations occur in that bounded trace. This is directly contrary to the
  frozen rule; no recursion exception is needed to establish the violation.
- There are no separate persistent lexical environment/module-value tables.
  The new frame collection is a set used for a shadow predicate; the resolver
  then combines declaration/open candidates and chooses a source timestamp.
  The application dictionaries are local to each consumer analysis. The open
  failure above demonstrates that the required common environment is absent
  from an active lookup path.

Structural declaration-parent traversal replaces the old source-prefix owner
test, and the include now uses its own source position at `:1118`. Those repairs
pass the retained controls. No fixture-name dispatch was found, and the retained
renaming tests pass. No query-order divergence or recursion exception is claimed
from these runs. The remaining reconstruction and cycle exits have not been
replaced by the specified evaluated graph. A correct result in the bounded
matrices does not waive that explicit design requirement.

Evidence: `slice40_trace-v2-results.json`,
`repeat-application-lookup-slice40-trace-v2.json`, and the corresponding
parameter-selected-callee trace. These are correctness traces, not performance
measurements or an optimization claim.

## Held Slice39 test — stale selector; approval still required

Both the audited immutable wrapper and the exact Make target execute all
**107 tests**: **106 pass, zero assertion failures, one error**. The retained
99-test set contributes 98 passes and this error; all eight Slice40 tests pass.
The exact Make diagnostic is:

```text
ERROR: test_erased_literal_discriminator_and_local_alias_refuse_at_wire (fixtures.test_slice39.Slice39VariantContract.test_erased_literal_discriminator_and_local_alias_refuse_at_wire)
Traceback (most recent call last):
  File "/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice40-luna/fixtures/test_slice39.py", line 72, in test_erased_literal_discriminator_and_local_alias_refuse_at_wire
    literal = next(node for node in nodes
              ^^^^^^^^^^^^^^^^^^^^^^^^^^^
StopIteration

Ran 107 tests in 9.909s

FAILED (errors=1)
make: *** [Makefile:21: test-slice40] Error 1
```

The selector at line 73 requires the old generic node kind for a string literal.
That conflicts with the explicit frozen 40A design. The rebuilt producer emits
the required literal kind and complete fields. Independent controls confirm both
deleted-discriminator and deleted-alias refusals, including the early boundary.
The error happens before either assertion executes. **This test error itself is
a stale representation lookup, not evidence that either refusal is wrong.** The
candidate separately has the implementation defects above.

The minimal proposed correction is only this selector line:

```diff
-                       if node["node_kind"] == "binding-pattern-pattern"
+                       if node["node_kind"] == "binding-pattern-literal"
```

Keep the string-discriminator filter, both mutations, hashing, and both refusal
assertions exactly as written. Do not accept both kinds or restore the ambiguous
producer variant. **This proposal requires explicit user approval under the
existing-test restriction. It has not been applied, executed as a patched test,
or waived.** The current gate remains failed. Even approval and application of
this one-line correction would not remove the independent rejection findings.

## Red integrity and test strength

Archived exact `ae93ffb` into reviewer-owned `red-exact/`; its only change from
the base is the added Slice40 test file. Ran the original eight tests without
modification against its original helper: **five failures, zero errors, three
passes**. The three module tests fail on genuine wrong consumer polarity after
successful OCaml runtime checks. The static producer-kind test also fails.
The fifth failure is the positive wire test: it manually retags an old-producer
node to the anticipated new kind, so full checking reports
`compiler-libs AST evidence mismatch src/adabasic/probe.ml`. That failure alone
is not a native producer positive control.

The three wire-negative tests already pass at red. They do not establish the
missing early refusal for the authentic old literal's null discriminator. The
original nested-frame test also hardcodes `M.Scope0.N.E` for deeper generated
bodies; it stops at the genuine depth-1 failure. `f3e27f0` corrects that generated
path, adds the zero-obligation assertion, and replaces the new wire tests' full
`check` calls with `_wire_shape_errors`. That narrows their positive evidence.
`f9d950b` changes only the newly added fixture's producer lookup for the rebuilt
shape. No older fixture was changed by either commit.

The independent review below supplies real-producer positives and the complete
guarded boundary checks. It does not turn the narrowed new unit assertions into
proof that all consumers were audited. `test-slice40` has the correct named
module list and no build prerequisite or discovery, but was omitted from
`.PHONY`; add that entry when extending the next focused target.

## Passing retained evidence and 40A boundary

Every runtime in this table exits zero. Each case has correct consumer polarity,
accepted fresh checking, and zero obligations. These matrices overlap and must
not be summed as unique cases.

| Retained matrix | Cases | Correct polarity | Accepted fresh checks | Obligations |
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

The environment split is 28 different-caller/same-closure cases, 20
same-caller/different-closure cases, and 28 parameter-selected-callee cases.
All pass, including the eight that previously had `unsupported-try-handler`.
The retained controls cover direct owners, inner generativity, captures,
aliases/includes, nested parameters, both actual orders, anonymous/unit slots,
and later equal-name parameters. They do not cover parameter-based opens; those
are the distinct new failing matrix above.

The actual rebuilt helper emits all seven tested scalar patterns as
`binding-pattern-literal`, with string/integer/char/float discriminators and
complete fields plus bindings. Wildcards remain `binding-pattern-pattern` with
`{"bindings": []}`. Authentic expression-open/local-exception variants and the
explicit null local alias remain accepted. Seven retained literal positives and
seventeen scalar/generic/nonliteral controls pass fresh checking.

The new independent literal wire matrix has **149 malformed reports**: complete
erasure, individual missing keys including bindings/discriminator, null-payload
erasure, null/list/object/Boolean/integer/float/unknown-string discriminators,
malformed bindings, erased expression variants, and missing alias. All **298
supplied/no-bundle observations** refuse before all nine guards:
`authenticate_source_bundle`, `freeze_source_bundle`, `_raw`,
`_compiler_libs_rerun`, `extract`, `attach_virtual_hosts`,
`validate_program_graph`, `verify_virtual_hosts`, and subprocess execution.
Every guard count is zero. All **149 real no-bundle Git/source-denial checks**
refuse with no attempted subprocess. Separate control operations actually raise
`PermissionError: Git denied` and `PermissionError: source read denied`.

Retained wire/provenance controls also pass: the 57 malformed scalar mutations
in both entries, 40 Slice35 and 26 Slice36 guarded observations, 35 binding and
projection refusals, 18 omission/retagging/missing-metadata early refusals,
cross-file swaps, wrong parse phase, and twelve projection attacks before proof
operations. Or-pattern shape, reordered bindings, multi-binding, generic
expressions, nested patterns, and explicitly null structure paths preserve
their earlier outcomes.

Cache A → changed B at the same repo/pin/path → A retains process counts
**1 → 1 → 0**. The real zero-second parser timeout retries with two processes;
returned-result mutation does not poison the cache. Valid → forged parser
evidence → valid remains accept → refuse → accept. Cold frozen-bundle generation
and checking succeed with real source/Git reads denied; altered bundles refuse.
Both A4G controls still refuse for missing independent replay. Assembly, bytes,
signature, offset, wrapper, and comment controls retain their outcomes. The
retained unequal-payload regression is explicitly excluded from any passing
claim. Existing unsupported expression/function obligations and the unused
coercion `invalid AST span` refusal remain outside this repair.

## Rebuild provenance and public boundary

The controller receipt is
`lode/critical-review/adabasic-stage0-r7-slice40-rebuild-2026-09-18/receipt.json`,
SHA-256 `e6833d3d58e1f8a204bd12f641417fec986ef80f119d04d5df926a4b6c3350b3`.
Its exact command is:

```sh
timeout 120 ocamlfind ocamlopt -package compiler-libs.common,yojson -linkpkg \
  -o bin/ast_inventory.exe bin/ast_inventory.ml
```

The cwd is the frozen Slice40 worktree. The recorded source commit is
`f3e27f0`, artifact commit is `da2490f`, final candidate is `f9d950b`, compiler
version is OCaml **5.3.0**, and exit status is **0** in **0.716070875 s**.
Recorded start/end are `2026-09-17T20:37:04.958472+00:00` and
`2026-09-17T20:37:05.674788+00:00`. Both retained stdout/stderr files exist and are
empty. `ocamlfind ocamlopt -version` independently returns `5.3.0`, exit 0.
The review verifies every pre-build hash against `f3e27f0`, every post-build
hash against both `da2490f` and the candidate files, and the four-artifact-only
commit diff. The receipt fills the previous missing rebuild-provenance gap.
The reviewer did not rebuild. This verifies the recorded command and outputs;
it does not claim a second reproducible build or an unrecorded toolchain hash.

| Candidate file/tool | SHA-256 |
| --- | --- |
| `bin/ast_inventory.ml` | `d88555557def3ae3faaa83ad94118d822410f92ce73fae74cff6ce6e30d9bac3` |
| `bin/ast_inventory.exe` | `784b4369d06278c74337a7c351fe8bfb8376ce798fe5794e96dec1cd4294dd59` |
| `bin/ast_inventory.cmi` | `2c0c8a51eefdad5ff71cd61c342b4acb97bcb98e7e3f23a10fc9a2f91dde6175` |
| `bin/ast_inventory.cmx` | `46d77424a07dc4f8b0bd98b79ca08cf791f76d78eafe76a21acfb2cf3efe7b07` |
| `bin/ast_inventory.o` | `510a3ecbdb1d0420a5c861377539de40981e1e8d79136059e504f0ebdd26e4c9` |
| Retained AdaBasic executable | `311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af` |

The five locked FC01 sources and manifest still match the Phase 8 authority.
The exact AdaBasic fixture retains SHA-256
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`.
Its public check exits **1** at line 2 with
**`ABAS-E2101: TARGET requires a dotted target name`**. The accepted legacy
control passes. This external frontend dependency remains separate. Nothing in
this review authorizes changing `TARGET PlutusV3`, `USES`, ordinary
`VALIDATOR Claim`, `SPENDING CONTEXT Ctx`, or general typed `DIM` initialization.

## Bounded next correction — Slice41

Preserve Slice40 unchanged. Freeze one isolated successor worktree at this exact
candidate. The next order must close these bounded contracts before review:

1. Update every consumer of the explicit literal variant. In particular, a
   known unequal decoded exception payload must be a definite non-match.
   Add real-producer positive and negative regressions before/with the fix.
   Preserve wildcard, equal literal, empty/underscore payload, aliases, and
   or-pattern behavior. Retain the old sub/bytes-sub runtime controls.
2. Finish the evaluated module/environment graph specified by 40B. Store
   declaration parents, lexical frame/environment IDs, module/functor values,
   and application records separately. Resolve opens in their evaluated frame,
   including module-valued parameters and captures. Keep source-order events,
   nearer-frame precedence, and inner-parameter precedence explicit. Store each
   resolved callee/actual set once per source application and caller instance;
   follow those edges afterward. Replace recursive identity serialization with
   flat allocation IDs. Do not add spelling/query fallback or a guard that
   silently drops exports.
3. Retain all matrices in this report, all 107 existing focused tests without
   waiver, the 12 payload cases, 32 parameter-open controls, old sub-payload
   pair, wire/provenance/cache/renaming controls, and complete fresh checking.
   Require correct polarity and zero obligations for these supported cases.
   Add parameter-open renamings and captured/local-open variants to the bounded
   repair tests. Passing a collector process is not semantic acceptance.
4. Resolve the held Slice39 selector only through explicit user approval of the
   exact one-line proposal. Until then, preserve the failed test and its
   diagnostic. No other old assertion is in scope. Strengthen the newly added
   tests with authentic rebuilt-producer full checking where applicable.

Suggested implementation ACL is `lib/virtual_hosts.py`, new
`fixtures/test_slice41.py`, and only the focused Make target/`.PHONY` entries.
Explicitly include `lib/module_environments.py` in the controller's frozen order
if splitting the resolver. Add the single existing-test line only after its
separate approval. No helper change is currently required for the two verified
semantic defects; any further helper/checker or artifact change needs its own
explicit ACL and controller-scheduled rebuild receipt. This is a repair proposal,
not a dispatch, integration order, or build lease.

All eight original obligations remain open: virtual-host provenance and parser
rerun; full AST/builder/assembly/transformation evaluation; semantic case/group/
binding resolution; source/consumer ownership; source-derived replacement for
limited legacy replay; production reads-denied/no-oracle coverage; source and
signature proofs with complete typed dependencies; and bounded mutation/full
candidate acceptance and integration gates.

## Commands and preservation

Reviewer-owned evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice40-astra-review-jd9zk8gt/`.
It retains copied collectors, original/copy hashes, full runtime sources and
results, wrong reports, exact red archive tests and output, base comparisons,
fresh traces, rebuild verification, command output, and pre/postflight hashes.
Only paths, helper seals, and the explicitly named focused module list changed
in copied collectors. Prior collectors/evidence were not overwritten. Audit
hooks prohibit implicit builds and require the exact candidate helper hash.

```sh
EVIDENCE=/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice40-astra-review-jd9zk8gt
# Candidate cwd. First exits 1; each following Python collector exits 0.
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
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 310 make test-slice40
# Make exits 2, retaining the one Slice39 error.
git diff --check 53b679b4ab4b05fba9a2de857b5e617baa7c4f2b..f9d950bbdbe36f479b4cdda5e94adcb0460820f7
# Diff check exits 0.

# Exact ae93ffb archive cwd; exits 1 with five failures / zero errors.
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60 python3 -B immutable_focused.py

# Immutable Slice39/base cwd; both exit 0 and retain full observations.
timeout --kill-after=5s 120 python3 -B "$EVIDENCE/base-control/slice40_extra.py"
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/base-control/slice25_sub.py"

# Controller cwd; drift exits 0, public check exits 1 as documented above.
timeout --kill-after=5s 20 python3 -B scripts/test/family/check_locked_fc01_sources.py
timeout --kill-after=5s 20 /Users/angerman/Projects/zw3rk/cabol/_build/default/src/adabasic/adabasic_main.exe check /Users/angerman/Projects/zw3rk/cabol/test/family/locked_fc01/family_vesting_claim.abas
```

The audited focused wrapper runs 107 tests in **12.412 s**, with 439 helper
calls and zero build calls. The exact Make target runs 107 tests in **9.909 s**.
The six, twelve, and seven sequential child collectors in the three retained
runners all exit zero within their own 60–240-second bounds. No timeout occurs.
Their zero exit means collection completed; semantic failures are retained in
their results. Runtime children have ten-second limits. No performance claim is
made. `make test` was skipped because it rebuilds and discovers all tests;
the complete named focused target was run instead. No Dune/full lane,
production mutation/census/corpus, helper rebuild, or heavy gate ran here.

All **276 candidate tracked files** retain their preflight hashes and match
their committed blobs. Candidate and immutable base retain exact HEADs and clean
tracked status. The protected migration ledger, rebuild receipt, and both logs
retain their preflight hashes. The ledger remains unstaged with SHA-256
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this controller report is committed with `git commit --only`. Unrelated
controller dirt and the two corpus goal/plan files remain preserved. Nothing was
integrated, pushed, or deployed.
