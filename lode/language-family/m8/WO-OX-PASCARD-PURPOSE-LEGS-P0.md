# WORK ORDER — PasCard purpose coherence and complete teaching legs

## Objective

Repair two public source-authority miscompilations in active PasCard v2:

1. a source-declared Minting program can be emitted and stamped as Spending;
2. repeated validity, paid, message, hash, or authority requirements can be
   silently discarded by `V2_teaching.compile_legs` using `List.find_map`.

The source program must determine every retained condition and the runtime
script-purpose guard.

## Ownership and base

- Work only in a fresh isolated PasCard worktree created from controller
  `master` after the scalar/API repair is integrated.
- Suggested worktree:
  `/Users/angerman/Projects/zw3rk/cabol-pascard-purpose-legs-p0`.
- Suggested branch: `family/pascard-purpose-legs-p0`.
- Write ACL: `src/pascard/**`, `test/pascard/**`,
  `examples/pascard/**`.
- Do not edit substrate, other frontends, controller checklists, source-map
  goldens, or frozen family evidence.
- Do not push. Do not add attribution trailers.

## Reproduced defects

- `canonical_v2.ml` sends an otherwise accepted `purpose minting` source to
  `V2_teaching`, which does not preserve `program.purpose`.
- `Residual_sc_pred.compile_accept_all` inserts and stamps a Spending guard.
- `V2_teaching.compile_legs` selects at most one leg from each predicate
  family. Later requirements of the same family do not affect the artifact or
  behavior.
- The datum shortcut must also be audited: it may not substitute, add, or
  remove conditions relative to the checked source.

## Required semantic laws

1. For every successful public compile:

   ```text
   checked source purpose = backend purpose = emitted runtime guard
   ```

2. Implement the active source-declared Minting route honestly. A correct
   Minting context can pass; the equivalent Spending context must fail. Do not
   silently change the purpose or preserve a metadata-only tag.
3. Preserve every checked `require` in source order. Multiple requirements of
   one predicate family are a conjunction. If a checked combination has no
   correct lowerer yet, return one stable located unsupported-lowering
   diagnostic and no artifacts. Never select the first or last leg silently.
4. Mutating either of two repeated legs must change the artifact and relevant
   runtime result, or produce the located unsupported diagnostic. Deleting a
   leg must never leave a byte-identical accepting program when that leg is
   semantically load-bearing.
5. Keep `accept` terminal semantics explicit. Reject any statement after a
   terminal rather than dropping it.
6. On every failure, stdout is empty and no UPLC/map/Flat/CBOR output is
   created or overwritten. Existing sentinels remain byte-identical.
7. Any successful route that offers `--source-map` must publish mappings for
   its exact emitted UPLC with actual input-file provenance. Do not change
   existing source-map goldens in this work order.

## TDD and commits

Make a trailer-free test-only RED commit first. It must reproduce:

1. Minting source compiled with a Spending guard.
2. Wrong-purpose runtime acceptance/rejection.
3. Two load-bearing validity requirements, with independent boundary mutants.
4. Two paid requirements with distinct beneficiaries or amounts.
5. Two message/hash/authority requirements where both can be observed.
6. A mixed-leg program and the datum shortcut, proving no source leg is lost.
7. Exact located unsupported diagnostics and atomic no-artifact behavior for
   any combination deliberately not lowered.

Then make one or more focused GREEN commits. Do not weaken a test to retain
first-leg dispatch. Do not add a filename, contract-name, comment, or source
substring recognizer.

## Required gates

Run with wall-clock bounds:

```sh
timeout 1200 nix develop -c dune exec test/pascard/test_purpose_leg_truth.exe -- -runner sequential
timeout 1200 nix develop -c make test-pascard
timeout 600 nix develop -c make test-family-portfolio
timeout 600 nix develop -c make test-family-native-identity
timeout 1200 nix develop -c dune build @install
git diff --check
```

The source-map writer reordering may leave the separately approval-gated
`40357` to `40202` size assertion red. Do not edit that assertion here. Report
the exact failure set and prove this lane adds no unrelated regression.

## Non-goals

- General bounded-Pascal functions, locals, records, modules, or collections
- Family-wide strict bare-name migration
- Canonical-V3 frozen-vector migration
- Source-map golden rebaseline
- Any backend or other-frontend edit
