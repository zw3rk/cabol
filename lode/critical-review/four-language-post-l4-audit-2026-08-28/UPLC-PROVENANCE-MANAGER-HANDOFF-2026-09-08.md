# UPLC occurrence provenance candidate — review handoff

Date: 2026-09-08

## Candidate

- Worktree: `/Users/angerman/Projects/zw3rk/cabol-uplc-provenance-20260908`
- Branch: `controller/uplc-provenance-20260908`
- Base: `d04902ed69a7088b54bbadff1c6063cc9c0234a2`
- RED: `323d92bdb0c4931b6bdee1bc60baa88aedecd257`
- GREEN: `5abfea927` (`feat(uplc): retain exact variable occurrence provenance`)
- Review range: `d04902ed6..5abfea927`
- Final status: clean
- No push. No controller worktree mutation. `src/backend/compile.ml` is unchanged.

## Result

The public UPLC term type has one additive variant:

```ocaml
TLocated of Cabol_common.Ast.loc * term
```

No source-map table, snapshot, protected-map, or backend input type changed.
No other public function was added or changed.

Codegen carries the nearest enclosing CPS `TLocated` origin down to generated
UPLC variable leaves. A nested CPS origin replaces the inherited origin only
inside its subtree. UPLC `Apply`, `Lambda`, `Delay`, and `Force` redex shapes
remain unwrapped.

The final source-map renderer uses this occurrence precedence:

1. an explicit `use_locs` queue for the name;
2. the node-carried UPLC location;
3. the explicit `loc_map` definition location.

Thus a frontend can retain explicit definition entries and omit stale use
queues. Legacy callers that provide explicit use queues retain their current
behavior. No derived queue is concatenated with an explicit queue.

## Qualification composition obligation

This slice intentionally does not edit `src/backend/compile.ml`. Before merge,
the Phase B backend composition must strip or ignore wrappers unless their
nonempty filename exactly matches a nonempty `input.source_files.path`.
It must also strip all wrappers for `source_map_locs=None` or no qualifying
source file, preserving the old empty-skeleton behavior. Derived occurrence
queues must not be passed to the final renderer; node wrappers carry derived
uses. The controller owns this integration.

## Optimizer and runtime boundary

All production UPLC walkers in this tree compile with `TLocated` handling:
UPLC O0..O3 analyses and rewrites, CSE, alpha-freshening, textual serialization,
source-map rendering, semantic validation, structural validation, and the
reference evaluator.

The byte-equivalence guarantee is tested for the codegen invariant: wrappers
occur on variable leaves. Beta substitution keeps a use-site wrapper only if
the replacement remains a variable. It removes that wrapper for constant or
compound replacements so it does not hide constant-folding redexes. CSE
compares locations transparently and avoids self-matching while rebuilding a
candidate definition.

Arbitrary public `TLocated` placement around structural children is not claimed
to produce the same optimized syntax. Printers, validators, and evaluation
ignore/recurse through such wrappers, so semantics remain transparent, but an
optimizer pattern can remain hidden if a caller inserts a wrapper between the
pattern's structural nodes. The shipped codegen never emits that shape. If the
public API must promise byte-identical optimization for arbitrary placement,
that is a separate normalization design and is outside this bounded candidate.

## TDD and regression evidence

- Initial RED: `uplc-provenance-red.log` — unbound `U.TLocated`, as required.
- Inherited-origin RED: `uplc-provenance-inherited-red.log` — 2/8 failures for
  discarded enclosing origin and nested override.
- Inherited-origin GREEN: `uplc-provenance-inherited-green.log` — 8/8 PASS.
- Final backend: `uplc-provenance-backend-after-inherit.log` — 69/69 PASS.
- Phase 6 optimizer/serialization: `uplc-provenance-phase6-after-inherit.log`
  — 18/18 PASS.
- Residual fragment: `uplc-provenance-residual-after-inherit.log` — 75/75 PASS.
- Earlier unchanged modules: `uplc-provenance-focused-suite.log` — located
  backend 4/4 and source-map reader 40/40 PASS.
- Direct canonical signer-count probe: baseline and candidate text are both
  6,922 bytes and `cmp` returned 0. Files:
  `uplc-base-route.uplc`, `uplc-candidate-route-2.uplc`.
- Focused O0..O3 regression asserts exact retained occurrence coordinates
  after body/value reorder and DCE, plus identical compact UPLC against the
  same unlocated input at every level.
- Shipped recursive residual route compiles and evaluates successfully.

All logs and probe artifacts above are under
`/private/tmp/cabol-completion-20260908/`.

## Public exhaustive-client rebuild boundary

Adding a public variant requires exhaustive clients to add an unwrap case.
This candidate updates the two authorized substrate test walkers:

- `test/backend/test_residual_sc_fragment.ml`
- `test/test_phase6.ml`

`nix develop -c bash -lc 'timeout 300 dune build @all'` still stops at external
clients outside this slice. The UPLC-specific boundary is
`test/pascard/test_l_p2_properties.ml:223`, whose exhaustive normalizer needs a
`TLocated` case. The same build also reports pre-existing CPS `TLocated`
exhaustiveness gaps at this base in AdaBasic source and PasCard/Karda tests.
Those are Phase A composition work, not failures introduced by this UPLC type.
Exact log: `uplc-provenance-all-build-final.log`.

## Review notes

- The first implementation exposed two verified regressions: CSE could create
  a self-reference through location-insensitive comparison, and beta
  substitution could wrap a constant/compound replacement and hide O3 folds.
  Both have focused guards. The full backend suite returned from 64/69 to
  69/69 without changing existing expectations.
- The candidate is reviewable but is not an approved merge until the public
  variant and the Phase B qualification composition are accepted.
