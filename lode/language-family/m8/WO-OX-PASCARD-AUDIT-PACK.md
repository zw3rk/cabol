# WORK ORDER — PasCard / reproducible external audit pack

**Lane:** `pascard`
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-pascard-audit-pack-r1`
**Branch:** `family/pascard-audit-pack-r1`
**ACL (write only):** `test/pascard`, `examples/pascard`
**Test target:** `make test-pascard`
**Planning base:** `f1153f91`

## Goal

Replace the dated W5 `examples/pascard/AUDIT-FREEZE.md` snapshot with a
reproducible reviewer pack for the actual shipped PasCard product. The pack
must let a reviewer trace source and schema through the retained UPLC/map and
replay positive, opposite-verdict, malformed, and maximum-bound vectors. It
must state every unavailable or unproved capability without implying external
sign-off.

This is a final lane slice. Start after the accepted PasCard correctness,
ceiling, subrange, non-goal, and property/fuzz work orders. Re-pin the dispatch
base to that reviewed lane tip.

## Acceptance (must all hold)

1. Record exact source revision, `pascard` language/compiler versions, target
   and ledger era, backend/optimizer profile, public argv, tool versions, and
   content hashes. A reviewer must be able to rebuild from a clean checkout
   with bounded commands. Do not cite a mutable worktree or untracked log.
2. Inventory every shipped PasCard route and surface separately: default v1,
   explicit v2, residual line forms, Wirth source, bounded fallbacks, and every
   public compile/check/parse/format/evaluate/cost/blueprint/map operation.
   State which parser, typed/AST representation, lowering, residual stamp,
   schema, purpose, and artifact policy each route uses. Do not merge unlike
   routes into one claim.
3. For each supported policy family, pin the valid and invalid source, exact
   schema/purpose, pretty/compact UPLC, source map, fingerprint, Flat/double-
   CBOR state, retained positive/opposite/malformed vectors, and measured or
   explicitly unavailable cost facts from one generation. Include maximum-
   bound and late-reject adversarial costs where the language declares a
   bound.
4. Generate audit-normal tables from the shipped typed/AST and artifact APIs.
   Do not reparse formatted text or reverse-engineer UPLC. Every source-map
   entry records logical path, source hash, language/version, original versus
   generated status, and a useful source span. State that the report is a
   compiler-generated explanation, not an independent proof or audit.
5. Replace stale W5 claims with current evidence. In particular, do not call
   the old fee-as-lovelace teaching convention or teaching-Value walk a real
   ledger Value path. Remove the copied `K / q / APL` review-pack wording;
   PasCard's ancestry review is Wirth/Pascal plus Cardano/UPLC semantics.
6. Give reviewers explicit sections for grammar/recovery, nominal typing and
   subranges, schema/ABI and all six purpose boundaries, retained lowering,
   malformed Data, source maps/artifacts, optimizer/differential evidence,
   size/cost ceilings, concurrency/determinism, tooling, and documented
   non-goals. Link every assertion to a stable test or generated receipt.
7. Add a machine check that every referenced path exists, every recorded hash
   matches, every command is bounded, every required vector/artifact field is
   present or has a typed unavailable reason, and no stale source/test count or
   product claim remains. `timeout 1200 make test-pascard` must run this check.
8. Leave external-review boxes empty in the preparer commit. GLM, the lane
   middle-manager, and the controller cannot self-sign. The handoff must name
   the exact pack root/hash and the unresolved review questions. Final closure
   requires a user-named reviewer outside the author workstream, preserved raw
   review evidence, resolution of every finding, and a second clean rebuild.
9. Commit the preparation pack when its internal checks are green. Do not mark
   PASC-6 externally approved or change the language version before the
   independent review completes.

## Non-goals

- Claiming third-party review from generated-agent output
- Hiding unsupported routes, unavailable tools, failed vectors, or cost caps
- A language-version/default migration
- Shared kernel/backend/family-evidence implementation
- Editing outside the ACL
- Co-authored-by or generated attribution trailers

## Handoff back to middle-manager

Leave exact bounded commands/outcomes, pack and source-tree hashes, changed
paths, commit hash, remaining review questions, required reviewer expertise,
and final `git status --short` output.
