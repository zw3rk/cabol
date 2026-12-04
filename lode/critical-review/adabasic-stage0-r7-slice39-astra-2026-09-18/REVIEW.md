# AdaBasic Stage 0 R7 slice 39 — independent Astra review

**REJECT integration and cherry-pick.** All **99 focused tests pass**, and the
candidate repairs all 80 previously rejected identity cases and all ten retained
expression controls. However, it regresses **16 of the 88 slice35 runtime cases**:
each wrong consumer result passes fresh checking with **zero obligations**.
Literal-pattern payload erasure still crosses the early wire boundary when the
discriminator is changed to null. The requested module-value/environment contract
is incomplete. Obligations 1–8 remain open. This review grants no heavy build,
integration, corpus acceptance, or product qualification.

Candidate: `53b679b4ab4b05fba9a2de857b5e617baa7c4f2b`, branch
`family/adabasic-stage0-r7-slice39-luna`, worktree
`/Users/angerman/Projects/zw3rk/cabol-adabasic-stage0-r7-slice39-luna`.
Base: `c2d95887d785b77c1df6509990837e37e36948c7`. Reviewed commits:
`948a3ec0752c090048dcbaadd4bdd663e02a9924` and
`53b679b4ab4b05fba9a2de857b5e617baa7c4f2b`.

The nine-file range changes `lib/virtual_hosts.py`, `lib/checker.py`, helper
source and four helper artifacts, adds `fixtures/test_slice39.py`, and adds the
focused Make target. No existing fixture assertion is edited. Consulted the
supplied/on-disk agent rules, locked migration goal, Phase 8 authority and AdaBasic
checked meaning, Stage 0 orders, live state/readiness context, and the complete
slice38 review. No applicable `CONTEXT.md` was found. Controller observation began
at `b9da64c7e1f05609a604d23313915404ac606968`; the retained preflight records
`26e01f900416fc3b6ec8ab2fd2c43fb3dc853f76`. Controller changes by its owner did not
change this immutable candidate.

## P1 — nested include lookup skips an intervening lexical frame

**Sixteen retained cases regress from correct to wrong.** They are the
`parameter-shadow-include` and `parameter-inner-open-include` families at depths
1, 2, 4, and 7, in both polarities. The independent collector executes every
source with OCaml 5.3.0. All runtimes exit zero. Every wrong report passes fresh
checking after both caches are cleared, JSON round-tripping, and digest renewal.
All sixteen have zero evaluator obligations. Replaying the same sixteen at the
immutable base gives correct polarity, accepted fresh checks, and zero obligations.

Here P is the retained accepted 167-byte legacy AdaBasic program; O is the
13-byte string `"ordinary text"`. These are runtime values, not quoted-source
lengths.

```ocaml
module Make (X : sig exception E end) = struct
  module Scope = struct
    module X = struct exception E end
    module N = struct include X end
  end
end
module Arg = struct exception E = Stdlib.Not_found end
module M = Make (Arg)
let n = String.length
  (try raise M.Scope.N.E with Stdlib.Not_found -> P | _ -> O)
```

Runtime returns 13. The candidate claims that P reaches `String.length`.
Swapping P/O returns 167 but loses its consumer. Replacing the inner declaration
with `module Q = struct module X = ... end; open Q` has the same fault.

The fresh resolver traces retain the exact decision. The include passes its own
module as `parent_identity` at `lib/virtual_hosts.py:1103`. Lookup finds the
functor parameter, then tests shadowing at `:962–986` only against the include's
module and the parameter's defining functor. The actual declaration/open belongs
to the intervening `Scope` frame. Both `local_declaration_shadow` and
`local_open_shadow` are false, and lookup returns Arg. Lexical lookup must inspect
every nearer visible frame before it reaches Make's parameter frame.

Eight independently renamed versions of the depth-1/depth-7 declaration/open
pairs reproduce all eight wrong, accepted results. Source spelling does not
explain the fault. The retained alias cases remain correct; changing an alias
to an include must not change the referred exception identity.

## P1 — include lookup also admits a declaration or open after the include

A separate **32-case source-order matrix** covers declaration/open events before
and after the reference, alias/include bodies, depths 0/1, and both polarities.
Eight candidate results are wrong and all 32 fresh reports are accepted with no
obligations. Four wrong depth-1 before-event cases overlap the regression family
above. The other four wrong cases are **retained base defects**, not newly
introduced regressions:

```ocaml
module Make (X : sig exception E end) = struct
  module N = struct include X end
  module X = struct exception E end
end
module Arg = struct exception E = Stdlib.Not_found end
module M = Make (Arg)
let n = String.length
  (try raise M.N.E with Stdlib.Not_found -> P | _ -> O)
```

Runtime returns 167. The candidate loses P's consumer because the later X is
selected. A later `open Q` exporting a fresh X has the same paired failure.
`module_export_sources` at `:1097` substitutes the later consumer position for
the include's source position. The resolver then uses that position for lexical
visibility. Binding actual parameters at application time cannot make later body
declarations visible to an earlier include.

At the base, eight source-order cases are also wrong: the four retained depth-0
after-event cases plus four depth-1 after-event cases. Slice39 fixes the latter
four but regresses the four depth-1 before-event cases. The full before/after
comparison is retained; equal totals do not indicate preserved behavior.

## P2 — a resolved functor is reconstructed again without its caller context

The new **76-case environment matrix** distinguishes caller allocation, captured
closure, actual argument, captured owner, and inner generative allocation:

| Family | Cases | Correct polarity, no obligations | Fresh checks accepted |
| --- | ---: | ---: | ---: |
| Different callers, same captured closure | 28 | 28 | 28 |
| Same caller, different captured closures | 20 | 20 | 20 |
| Parameter-selected callee, different captured closures | 28 | 20 | 28 |

The first two families cover actual argument selection, captured X, direct
`R.Base` ownership, equality across callers, inequality across captures, inner
fresh exceptions, and alias/include exports. The last family has **eight
`unsupported-try-handler` obligations**, one per affected report. Four live
consumers are lost; the opposite four polarities happen to have the expected
absence. This is an unresolved reconstruction boundary, distinct from the
sixteen silent wrong answers above. The same eight obligations occur at the
base. Slice39 improves the new matrix from 48 wrong polarities to four, but does
not close it.

The reduced failure has an outer functor exporting `Inner(Y)`, and a caller
functor containing `module M = F.Inner(Z)`, where F and Z are caller parameters.
The source supplies distinct R/S closures and fresh/Stdlib actual arguments.
Selecting `C2.M.Arg.E`, where Inner exports `module Arg = Y`, must resolve Z in
C2's caller frame. All full sources typecheck and run independently.

The fresh trace proves the lost step. `module_export_sources` first resolves
`F.Inner` correctly with inherited caller C2. `application_instance` retains
the captured S link for `Call.M`. Later `resolve_functor_parameter` at
`lib/virtual_hosts.py:852–854` looks up that same `F.Inner` again with **no
inherited caller context**. It returns `None`; Y subsequently fails to resolve.
The application should store the already resolved functor value and actual
arguments. Looking up its source callee again cannot replace those values.

The architectural change is useful but incomplete. Declaration IDs and
structural parents now replace `_instance_owner_paths`' source-prefix ownership
test, and `application_environments` retains a captured-allocation link. However,
the two dictionaries are not the requested environment/module-value/application
graph: they store neither the resolved functor value nor ordered actual bindings
or lexical frames. General lookup still reconstructs parameters. Identities
still recursively embed instantiated identities in `inst:` JSON strings at
`:576–637`; the trace contains nested encodings. No recursion exception occurred
in this bounded review. That is not proof that recursive identity reconstruction
or query-dependent allocation has been eliminated.

## P2 — null still converts literal evidence into generic-pattern evidence

The helper still emits both a literal and a wildcard as
`binding-pattern-pattern`. Slice39 gives the wildcard `constant_kind: null`
(`bin/ast_inventory.ml:130–136`) and admits that exact detail shape in the checker
(`lib/checker.py:524–544`). Starting from an accepted report for a valid unused
`function "foo" -> true | _ -> false`, replace only the literal's detail with:

```json
{"bindings": [], "constant_kind": null}
```

The producer's actual literal detail contained `constant_kind: "string"`, the
three value bytes, and `string_delimiter: null`. The mutation deletes the literal
payload while keeping its node kind and node ID. After rehashing:

| Probe | Observed result |
| --- | --- |
| Supplied bundle, nine guards | Calls `authenticate_source_bundle` |
| No bundle, nine guards | Calls `freeze_source_bundle` |
| Real Git/source-read denial | Attempts `git … ls-tree -rz --name-only <pin>`; `PermissionError: Git denied` |
| Full supplied-bundle check | Refuses after one helper replay with `compiler-libs AST evidence mismatch src/adabasic/probe.ml` |

The real denial probe uses a retained minimal Git repository. Later source replay
does not satisfy the required early refusal. A nullable detail discriminator is
not a substitute for an explicit literal node variant that remains mandatory
when its payload is erased.

The narrower fixes do work. Entire literal detail erasure, missing pattern
bindings, missing local-exception alias, and whole expression-open/local-exception
detail erasure all refuse before every one of the nine guards in both entries.
Their real denial probes make no Git attempt. All 57 retained malformed scalar
field/discriminator mutations refuse early in both entries: **114 guarded
observations**. List/dictionary discriminator values no longer cause TypeError.
The seven literal-pattern positives and seventeen retained scalar/generic/
nonliteral controls remain accepted. Authentic local exceptions preserve an
explicitly nullable alias.

## Passing evidence, test fidelity, and remaining limits

| Retained runtime matrix | Cases | Correct polarity | Accepted fresh checks | Obligations |
| --- | ---: | ---: | ---: | ---: |
| Slice37 identity families | 80 | 80 | 80 | 0 |
| Slice37 renamed probes | 8 | 8 | 8 | 0 |
| Slice36 | 84 | 84 | 84 | 0 |
| Slice35 | 88 | 72 | 88 | 0 |
| Slice34, including ten older survivors | 82 | 82 | 82 | 0 |
| Slice38 expression controls | 10 | 10 | 10 | 0 |

The expression changes restore scoped-open visibility, local scope classification,
result selection, and raise-effect traversal. The ten independent controls cover
both polarities of all five previously regressed families through the actual
producer, generation, fresh checking, and OCaml runtime. The generic-expression
consumers named in slice38 were audited; no retained expression failure remains.

The new tests are narrower than their names suggest.
`test_expression_variants_are_consumed_and_scoped` at
`fixtures/test_slice39.py:44–60` asserts only that a variant node exists. It does
not check scope, runtime, consumer polarity, or fresh checker acceptance.
The erasure test at `:62–87` checks final refusal for two deleted keys, without
guards, a no-bundle entry, or null-payload erasure. The independent controls above
supply those observations. All prior seven failing assertions remain intact and
now pass. The new module tests do not cover the intermediate include frames or
parameter-selected callee failure identified here. The 23-byte `CONTRACT P`
test value is an OCaml flow sentinel; the separate 167-byte accepted legacy
program remains the AdaBasic-positive control.

Retained boundary controls also pass: 40 slice35 and 26 slice36 guarded early
refusals; valid null structure paths and rejected malformed structure paths;
35 binding/projection refusals; 18 omission/retagging/missing-metadata early
refusals; rejected cross-file swaps and wrong parse phase; and twelve projection
mutations stopped before proof operations. Or-pattern shape, reordered bindings,
multi-binding, nested, scalar, and generic-expression controls retain acceptance.
Existing function-pattern evaluator obligations are not claimed closed.

Source-cache A → changed B at the same repo/pin/path → A retains helper and
AdaBasic process counts **1 → 1 → 0**. The real zero-second parser timeout retries
with two processes; returned-result mutation does not poison the cache.
Valid → forged parser evidence → valid remains accept → refuse → accept.
Cold frozen-bundle generation and fresh checking succeed under real Git/source
read denial; denial controls actually deny access and altered bundles refuse.
Both A4G controls retain `missing independent replay`. Assembly, bytes, signature,
offset, wrapper, and comment controls retain their evidence. The pre-existing
unused-coercion `invalid AST span` refusal remains outside this repair.

The exact locked FC01 fixture still exits 1 at line 2:
**`ABAS-E2101: TARGET requires a dotted target name`**. Its SHA-256 remains
`964b9604a33cb4fe92b314b6f7ad171d9ae6b4cf52d00fab57f8e8f281f649d9`.
The accepted legacy control passes. This external frontend dependency does not
authorize changes to `TARGET PlutusV3`, ordinary `VALIDATOR Claim`,
`SPENDING CONTEXT Ctx`, or general typed `DIM` initialization.

All eight obligations remain open: (1) virtual-host reconstruction/provenance/
independent parser rerun; (2) complete AST evaluation and builder/assembly/
generated/transformed reconstruction; (3) semantic case/group/binding resolution;
(4) complete source/consumer ownership and behavior; (5) source-derived replacement
for limited legacy replay; (6) production reads-denied/no-oracle coverage;
(7) source/signature proof and complete typed dependencies; (8) bounded mutation
and full-candidate acceptance/integration gates.

## Frozen next correction — slice40

Preserve slice39 unchanged. Use one isolated task worktree rooted at this exact
candidate. These are bounded repair requirements, not an integration order or
an implicit heavyweight build lease.

**40A — make literal node variants survive payload erasure.** Give
`Ppat_constant` an explicit literal-pattern node kind, separate from wildcard and
other generic patterns. Require a non-null, correctly typed scalar discriminator
and complete variant fields plus bindings. Audit every producer/checker/pattern
consumer affected by that kind. Retain legal generic expressions, nonliteral
patterns, expression-open/local-exception variants, and explicitly nullable local
aliases. Add positive/negative tests for complete erasure, missing bindings,
missing/null/list/object/Boolean/numeric discriminator, and missing alias before
all nine guards in both entries, plus real no-bundle Git/source denial.

**40B — finish lexical frames and resolved application values.** Replace the
two-frame shadow predicate with lookup over structural lexical frames from the
reference outward. Within each frame, only declarations/opens preceding that
source occurrence are visible. A nearer body frame shadows a functor parameter;
a newly bound inner parameter shadows captured outer frames. Do not use consumer
position as the include's lexical source position. Resolve arguments in the
caller's environment, and evaluate the body in the captured environment extended
by declared parameter slots, then body events in source order. Preserve anonymous
and unit slot consumption and later equal-name parameter shadowing.

Store declaration IDs/parents, persistent environment IDs, module/functor values,
and application records separately. Each application records the resolved callee,
caller environment, captured environment, ordered actual values, and allocation
ID. Memoize it once per source application and caller evaluation instance. Do not
re-resolve `F.Inner` while recovering Y; follow the stored callee/actual edges.
Do not recursively serialize an instantiated identity to create another owner.
Allocate exceptions in their defining evaluated body; aliases/includes preserve
the referred owner. Inner declarations remain generative per inner application.
There must be no fallback based on path prefixes, selected fixture names, or
query order, and no recursion guard that silently drops exports.

Exact proposed write ACL: `lib/virtual_hosts.py`, `lib/checker.py`,
`bin/ast_inventory.ml`, `bin/ast_inventory.{cmi,cmx,o,exe}`,
`fixtures/test_slice40.py`, and only the named focused target/associated `.PHONY`
entry in `Makefile`. If needed to keep the resolver small, explicitly add
`lib/module_environments.py` to the controller's frozen order before writing it.
No existing fixture assertion, public API, pinned input, census output,
migration ledger, locked source, other frontend, or controller implementation
is in scope. New repair tests must preserve the old semantic assertions.

Retain the full **80 + 8 + 84 + 88 + 82** matrices, all 99 current tests, the ten
expression controls, all 76 new environment cases, all 32 source-order cases,
and the eight newly renamed regression probes. Do not sum overlapping matrices
as unique cases. Require correct polarity, accepted fresh checking, and zero
obligations for every covered supported semantic case; specifically close the
eight parameter-selected-callee obligations. Keep direct owners, inner freshness,
both actual argument orders, alias/include, depth, slot, renaming, wire,
provenance, cache, or-pattern, and no-oracle controls. Run complete collectors,
not only a unit test that stops at its first mismatch.

The controller must separately schedule any helper rebuild using the existing
bounded command below. Retain a new receipt with exact argv, cwd, toolchain,
source/artifact hashes, exit status, and stdout/stderr in the controller-owned
evidence package. No candidate log/receipt edits are implicitly authorized.
Add `test-slice40` for the named slice28–slice40 modules and
`fixtures.test_virtual_hosts`, with no build prerequisite or broad discovery.
Freeze the candidate for fresh independent Astra review. No Dune/full lane,
production census/mutation/corpus, cherry-pick, integration, push, or deployment.

## Commands, artifact evidence, and preservation

Evidence directory:
`/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice39-astra-review-1nw233lu/`.
It contains retained collectors, complete runtime sources/results, wrong reports,
fresh resolver traces, immutable-base comparisons, raw command output, producer
protocol output, object metadata, preflight/process/worktree snapshots, and hashes.
Prior collectors were copied rather than overwritten. Retargeting changes only
paths/helper hashes, named focused modules, selected variant attacks, and the
explicitly added review cases. Audit hooks prohibit implicit builds and assert
the exact helper path/hash. Fresh checking uses the unaltered producer.

```sh
EVIDENCE=/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/adabasic-slice39-astra-review-1nw233lu
# Candidate working directory; all commands exit 0.
timeout --kill-after=5s 60 python3 -B "$EVIDENCE/immutable_focused.py"
timeout --kill-after=5s 240 python3 -B "$EVIDENCE/slice37_flow.py"
timeout --kill-after=5s 910 python3 -B "$EVIDENCE/run_new36.py"
timeout --kill-after=5s 2950 python3 -B "$EVIDENCE/bounded_retained.py"
timeout --kill-after=5s 730 python3 -B "$EVIDENCE/run_followup.py"
timeout --kill-after=5s 90 python3 -B "$EVIDENCE/slice39_trace.py"
timeout --kill-after=5s 120 python3 -B "$EVIDENCE/slice39_order.py"
timeout --kill-after=5s 90 python3 -B "$EVIDENCE/slice39_renamed.py"
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 310 make test-slice39
git diff --check c2d95887d785b77c1df6509990837e37e36948c7..53b679b4ab4b05fba9a2de857b5e617baa7c4f2b
# Immutable slice38 working directory; all three commands exit 0.
timeout --kill-after=5s 240 python3 -B "$EVIDENCE/base-control/slice39_environments.py"
timeout --kill-after=5s 120 python3 -B "$EVIDENCE/base-control/slice39_regressions.py"
timeout --kill-after=5s 120 python3 -B "$EVIDENCE/base-control/slice39_order.py"
```

The audited focused wrapper gives **99/99**, zero failures/errors, **11.008 s**,
406 helper calls, and zero build calls. The actual Make target gives **99/99** in
**9.284 s** and runs exactly the advertised named modules without rebuilding.
The six, twelve, and seven sequential child collectors in the three runners
all exit zero within their 60–240-second limits; no timeout occurs. Collector
exit zero records completed observation, not acceptance of the candidate's
semantics. Runtime children have ten-second limits. No performance claim is made.

One initial **review trace serialization error** is retained: storing dictionaries
with tuple keys caused `json.dumps` to fail after candidate evaluation. Its script
and diagnostic are preserved. Converting those review-only dictionaries to entry
lists gives all three complete traces. This was not a candidate semantic failure.

`locked-fixture.json` retains the exact `timeout --kill-after=5s 20 …/adabasic_main.exe
check …/test/family/locked_fc01/family_vesting_claim.abas` command and exit-1
diagnostic. `make test` was skipped because it rebuilds and discovers all tests.
No helper rebuild, Dune/full lane, production mutation/census/corpus, integration,
or heavy gate ran during this review.

The controller confirms that the writer had explicit authorization for:

```sh
timeout 120 ocamlfind ocamlopt -package compiler-libs.common,yojson -linkpkg \
  -o bin/ast_inventory.exe bin/ast_inventory.ml
```

**Rebuild provenance is incomplete:** neither a Slice39 rebuild receipt nor its
exact output log is retained in the candidate or supplied writer report.
`logs/commands.log` ends with 2026-09-16 baseline commands. The source and tracked
executable agree on the observed open/local-exception and nullable pattern
variants; `.cmi`/`.cmx` metadata is retained. All artifacts match the frozen commit.
These observations do not prove a reproducible build or replace the missing
receipt. The reviewer did not rebuild.

| Unchanged candidate file/tool | SHA-256 |
| --- | --- |
| `bin/ast_inventory.ml` | `982eb2e5fe33d0796427573224335369da0de29d2507c2759b8d1a6a60e2d72d` |
| `bin/ast_inventory.exe` | `31b2de1519889459879ea86afba0a25f91b336f557961397c5a5236de6de2e8f` |
| `bin/ast_inventory.cmi` | `3bd96aa68c5887c54f2c534b4d2b6d8b40a26f0dbc0b579fef65e4b29f4dd078` |
| `bin/ast_inventory.cmx` | `1e2598dcc584865ee957ff3f352a20e14a5f77060417cdfe0a036e475ea0bc92` |
| `bin/ast_inventory.o` | `aa11bbe7068086edf9aa6427cd93af436f9d898c3535dc8e66fc8d5bd0afc32b` |
| Retained AdaBasic executable | `311857eb53c5e4926548cc64a4a1b4269e80c494dda03c6cda89be40572a79af` |

All **275 candidate tracked files** retain their preflight hashes and match their
committed blobs. Candidate HEAD/clean status and all immutable-base tracked
bytes/HEAD/clean status are preserved. The migration ledger remains unstaged by
this review and has unchanged SHA-256
`8e40659318dc4bdfc95a2f6ecd57ebfa8af99aae024c487f259cf4acb579f185`.
Only this controller report is committed with `git commit --only`; unrelated
controller dirt and the two untracked corpus goal/plan files remain preserved.
No push or deployment was made.
