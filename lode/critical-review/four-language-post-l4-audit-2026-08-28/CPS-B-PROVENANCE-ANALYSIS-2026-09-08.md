# CPS Phase B provenance analysis — 2026-09-08

## Result

**Optimized located CPS alone is insufficient for exact repeated-name source maps.** Location tables derived from optimized CPS lose occurrence identity before mapping because CPS-to-UPLC lowering changes traversal order, and the later UPLC optimizer removes, moves, and can duplicate UPLC subtrees. A FIFO keyed by the textual/base name cannot recover which surviving UPLC occurrence came from which located CPS occurrence.

This analysis used commit `dc974ded00d121d2f5d1a71edd4842729c372e92` in a detached temporary clone. The shared Phase B worktree was not changed or built.

## Phase B contract

`lode/language-family/m8/WO-OX-CPS-LOCATED-SUBSTRATE.md` requires:

- derive the compatibility snapshot from optimized located CPS;
- preserve the public `Backend_input.source_map_locs` type and explicit-name merge policy;
- prove that when optimization removes an earlier repeated-name occurrence, the retained later occurrence maps to its own location at O0/O1/O2/O3;
- extend provenance through UPLC if ordering is lost, rather than add a name-order heuristic.

## Current flow at `dc974ded0`

1. `Compile.compile_from_cps_body` computes `final_prog = Cabol_cps.Optimize.optimize_at_level ... input.program`.
2. `Codegen_textual.generate_validator_program_with_field_info` lowers `final_prog` to plain `Uplc_ast.term`. Its `TLocated` case discards the wrapper: `TLocated (_, term) -> generate_term env term`.
3. CPS `TLet (x, value, body)` becomes UPLC `Apply (Lambda (x, body), value)`. CPS occurrence order is value then body; emitted/printed UPLC order is lambda body then argument.
4. `TLetCont` stores one generated continuation lambda, then each `TContApp` inserts an alpha-freshened copy. One CPS occurrence can therefore become several UPLC occurrences.
5. `Cabol_uplc.Optimize.optimize_at_level` runs after codegen. Dead-binding elimination, beta substitution, constant branch folding, eta reduction, inward let floating, CSE, and sharing can remove, move, or duplicate terms.
6. Only after UPLC optimization, `print_uplc` gives the original name/location tables to `Span_final_complete.generate_complete`.
7. `Span_final_complete` groups `use_locs` by base string. `next_use_loc` consumes a per-name index in printed UPLC order and clamps exhaustion to the final location. `Uplc_ast.Name`'s unique identifies a binder; every use of that binder has the same unique, so it is not an occurrence identifier.

The source-map writer later sorts by generated position. It cannot restore source occurrence identity that codegen and optimization already erased.

## Executable counterexamples

Probe source and output:

- `/private/tmp/cps-b-probe-dc974ded0/probe/probe.ml`
- `/private/tmp/cps-b-probe-dc974ded0/probe-output-v2.log`

Command:

```sh
nix develop -c bash -lc 'timeout 300 dune exec probe/probe.exe'
```

Exit: `0`.

### Lowering changes order at O0

Input CPS contains an early dead value occurrence `ctx@2:1` and a retained body occurrence `ctx@8:3`. The snapshot is derived by walking the optimized located CPS:

```text
optimized-CPS queue: [2:1; 8:3]
emitted UPLC: (program 1.1.0 (lam ctx_0 [(lam dead_1 ctx_0) ctx_0]))
decoded ctx mappings: [2:1; 2:1; 8:3]
```

The first `ctx_0` inside the dead-binding application body is the later `8:3` CPS occurrence, but it receives the earlier queue entry. The final application argument is the early `2:1` occurrence, but it receives the later entry. The additional mapping is the validator lambda binder inheriting child provenance. This fails before UPLC optimization.

### UPLC dead-code elimination destroys the remaining alignment

A second public probe uses three located occurrences `[2:1; 4:2; 8:3]`, lowers without CPS optimization, then runs the public UPLC O1 optimizer directly. O1 removes both earlier dead arguments:

```text
pre-UPLC optimized-CPS queue: [2:1; 4:2; 8:3]
final UPLC: (program 1.1.0 (lam ctx_1 ctx_1))
decoded ctx mappings: [2:1; 2:1]
retained body expected: 8:3
```

No traversal order over the pre-UPLC CPS queue can identify the surviving `ctx_1`. Consuming an entry for the lambda binder or clamping the queue can sometimes hide a one-removal case, but it has no semantic relationship to the removed occurrences and fails this two-removal case.

## Why a different CPS queue order is not sufficient

A collector could imitate codegen's current `TLet` order. That would be another order heuristic and would still fail for:

- continuation expansion and alpha-freshening;
- UPLC dead binding and constant-branch removal;
- beta substitution and profitable multi-use duplication;
- inward let movement, eta reduction, and CSE;
- future changes to codegen or UPLC optimization order.

A side table keyed by physical term identity is also unsound because every optimizer rebuilds terms and substitution duplicates them. Binder uniques do not distinguish repeated uses.

## Smallest exact extension

Add one semantically transparent constructor to the UPLC term representation:

```ocaml
type term =
  | ...
  | TLocated of Cabol_common.Ast.loc * term
```

Use the same invariants as located CPS:

1. CPS codegen preserves `Cps_ast.TLocated (loc, term)` as `Uplc_ast.TLocated (loc, generated_term)`.
2. All UPLC validators, evaluators, serializers, size/cost walkers, printers, and optimizers treat the wrapper as semantically inert.
3. Rewrites inspect through wrappers and carry wrappers with retained or substituted subtrees. Removed nodes lose their locations. Duplicated nodes duplicate their locations. Constant-folded nodes inherit the operation's nearest location.
4. Normal and compact UPLC text, flat serialization, evaluation, and hashes strip/ignore wrappers, so artifact bytes stay unchanged.
5. `Span_final_complete` carries the nearest UPLC wrapper while printing. A directly located retained `Var` uses that location. The existing explicit `loc_map`/`use_locs` policy remains the fallback for unlocated compatibility input; the exact Phase B route does not consume a name queue for an annotated occurrence.
6. Lambda binders remain declaration locations or unlocated unless their own UPLC wrapper provides a binder location. They must not consume variable-use occurrences.

No new occurrence ID is required: the location travels on the actual UPLC subtree and therefore follows optimizer structure. Nested wrappers preserve multiple origins; the closest wrapper around the emitted leaf wins, while enclosing wrappers provide a structural fallback.

## Compatibility boundary

Adding `TLocated` to public `Uplc_ast.term` is an installed additive variant change. External exhaustive matches require source updates and rebuilds, as they did for CPS Phase A. The candidate must:

- update every in-repository exhaustive UPLC match;
- add an external installed client built with exhaustive-match warnings as errors;
- record the exact installed interface change;
- remain a reviewable integration candidate until compatibility approval.

An internal parallel annotated UPLC tree would avoid this public constructor but is larger: it duplicates the UPLC optimizer/validator/serializer surface or requires every rewrite to transform a lockstep side tree. It is not the smallest reliable extension.

## Required RED/GREEN evidence

- RED O0 case proving `TLet` body/argument reordering maps the later occurrence incorrectly with a name queue.
- RED UPLC O1/O2/O3 cases where earlier repeated-name occurrences are removed and the retained occurrence must remain at its own later coordinate.
- Positive and negative assertions for exact coordinate, wrong earlier coordinate, and queue-exhaustion/clamping behavior.
- Raw versus located UPLC byte equality for pretty, compact, and flat serialization at O0/O1/O2/O3.
- Evaluation and structural/semantic validation equality.
- Substitution duplication, dead removal, constant folding, eta, CSE, and sharing location preservation/removal tests where those passes can affect annotated terms.
- Existing explicit tables still win for the compatibility path, and protected source-map bytes remain unchanged until the separate map-byte review.
