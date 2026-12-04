# Stage 0 work orders: locked five-language surface migration

Authority: `../GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal`
and `../../critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`.

Base for all six orders: `15f01615b962c0fb53c20926a8921881294911db`.
These are bounded discovery orders. Language workers must not edit files or run
heavy builds. Their reports freeze the exact implementation ACLs and dependency
edges for the first implementation packages.

Each language report must provide:

1. the dependency-closed implementation file manifest;
2. the paired test, fixture, example, golden, installed-client, documentation,
   and editor-consumer manifest;
3. every current public parser, checker, planner, compiler, and fallback route;
4. the smallest red parser/checker tests for the exact locked FC01 block;
5. module, nominal type, codec, checked-view, and shared-substrate dependencies;
6. current supported-positive, supported-negative, legacy, and historical
   sources that require a migration-ledger row;
7. work packages ordered so a reviewable parser-to-artifact vertical lands
   without a hidden compatibility route; and
8. likely heavy gates, with exact smaller focused commands available first.

The worker must identify facts from source and tests. It must not redesign the
locked syntax, infer behavior from names, or propose that a working positive
become only a retirement diagnostic.

## WO-CABOL-STAGE0-R1

- Worker: direct `gpt-5.6-luna` CABOL lane.
- Worktree: `/Users/angerman/Projects/zw3rk/cabol-cabol-locked-surface-20260914`.
- Branch: `family/cabol-locked-surface-20260914`.
- Read scope: CABOL parser/common AST/validation/CPS/preprocessor/CLI/batch/LSP,
  CABOL tests and examples, copybooks, golden sources/maps, and affected
  Midnight or Blaster AST consumers.
- Required focus: LD-C1, LD-C2, LD-C3, LD-C4, LD-C5, LD-C7; ordinary levels
  02-49; TAG; positional FILLER; OPTIONAL/OMITTED dominance; OCCURS DYNAMIC;
  purpose conflict; direct TxId; arbitrary-precision time; fixed/free columns;
  COPY lookup; builtin forms; SET target types; immediate EXIT PERFORM.
- Write ACL for this order: none.

## WO-PASCARD-STAGE0-R1

- Worker: direct `gpt-5.6-luna` PasCard lane.
- Worktree: `/Users/angerman/Projects/zw3rk/cabol-pascard-locked-surface-20260914`.
- Branch: `family/pascard-locked-surface-20260914`.
- Read scope: `src/pascard/**`, `test/pascard/**`, `examples/pascard/**`, every
  family PasCard source, installed clients, family routes, evidence, and docs.
- Required focus: LD-P2, LD-P3, LD-P4; `uses`; `plutus v3`; typed `params`;
  module-qualified types; checked `as`; ordered terminal failure and dominance;
  normal Pascal declarations/calls; one public compile route.
- Write ACL for this order: none.

## WO-ADABASIC-STAGE0-R1

- Worker: direct `gpt-5.6-luna` AdaBasic lane.
- Worktree: `/Users/angerman/Projects/zw3rk/cabol-adabasic-locked-surface-20260914`.
- Branch: `family/adabasic-locked-surface-20260914`.
- Read scope: `src/adabasic/**`, `test/adabasic/**`, `examples/adabasic/**`, every
  family AdaBasic source, installed clients, family routes, evidence, and docs.
- Required focus: LD-A2, LD-A3, LD-A4; `TARGET PlutusV3`; `USES`; ordinary
  `VALIDATOR`; purpose-constrained `SPENDING CONTEXT`; general typed
  `DIM ... AS ... = Ctx.Datum` initialization; target-declared members; typed
  IN and comparison; apostrophe/REM comments; checker-time refusal; optional
  ELSE. The former purpose-first validator and special DATUM declaration are
  historical migration inputs only; do not add compatibility routes.
- Write ACL for this order: none.

## WO-CARDALOG-STAGE0-R1

- Worker: direct `gpt-5.6-luna` CardaLog lane.
- Worktree: `/Users/angerman/Projects/zw3rk/cabol-cardalog-locked-surface-20260914`.
- Branch: `family/cardalog-locked-surface-20260914`.
- Read scope: `src/cardalog/**`, `test/cardalog/**`, `examples/cardalog/**`, every
  family CardaLog source, installed clients, family routes, evidence, and docs.
- Required focus: LD-D1, LD-D2, LD-D3, LD-D4; Prolog modules/imports/directives;
  schema-scoped nested head patterns; alternative-clause failure; ground
  arithmetic; structural traversal bounds; one checked plan used by plan and
  compile; retirement of line-oriented product parsing.
- Write ACL for this order: none.

## WO-KARDA-STAGE0-R1

- Worker: direct `gpt-5.6-luna` Karda lane.
- Worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-locked-surface-20260914`.
- Branch: `family/karda-locked-surface-20260914`.
- Read scope: `src/karda/**`, `test/karda/**`, `examples/karda/**`, every family
  Karda source, installed clients, family routes, evidence, and docs.
- Required focus: LD-K1, LD-K2, LD-K3; q slash comments; symbols and nested
  dictionary indexing; lambdas/application/projection; modules and nominal
  positional types; generic cast and checked views; compiled spending adapter;
  explicit export; specialization without lexical capture; Boolean-to-Unit;
  removal of plan-shaped product routing and percent comments.
- Write ACL for this order: none.

## WO-CONTROLLER-STAGE0-R1

- Owner: controller in `/Users/angerman/Projects/zw3rk/cabol`.
- Branch: `integration/four-language-completion-20260908`.
- Write ACL: Makefile; controller-owned scripts and `test/family/**`; shared
  kernel/backend interfaces and tests; this campaign directory; existing status
  registries when backed by accepted evidence.
- Deliverables: preflight record; exact locked-source extraction and drift gate;
  dependency and source-consumer migration-ledger generator plus completeness
  self-tests; Plutus V3 representation pin; shared-substrate dependency map;
  final implementation work orders based on all five language reports.
- Heavy builds: none in Stage 0. Use bounded Python/unit/HTML checks and
  `git diff --check` only.

Stage 0 closes only after an Astra review accepts the frozen denominator,
worktree/ACL layout, exact fixture drift gate, and dependency ordering.

## WO-CONTROLLER-STAGE0-HOST-EVIDENCE-R1

- Design authority:
  `../../critical-review/shared-ocaml-host-evidence-foundation-design-astra-2026-09-15/REVIEW.md`.
- Worker: direct `gpt-5.6-luna` controller-dependency lane.
- Base: `fd3924858fe1425819aabd07b690220ad079db85`.
- Source census authority: `e6827f7ef3aca40b685f08f7de10c36af280540e`.
- Worktree:
  `/Users/angerman/Projects/zw3rk/cabol-host-evidence-stage0-r1-20260915`.
- Branch: `controller/host-evidence-stage0-r1-20260915`.
- Write ACL: `scripts/host_evidence/**`, `test/family/host_evidence/**`, and
  only the named host-evidence targets in the root `Makefile`.
- Forbidden writes: every language frontend, language test/example tree,
  migration ledger, reconciliation schema/checker, prior partial package,
  status file, and unrelated controller substrate.

This package replaces the failed CardaLog R7a1-R7a3 and Karda R9 M2 resolver
implementations. Preserve those packages as failure specimens. Do not read
their semantic reports as generator input. The shared tool proves physical
source identity, exhaustive OCaml syntax, declaration identity, lexical
visibility, module and interface exports, Dune ownership, compilation context,
and immutable reconstruction. CardaLog and Karda retain separate lane-owned
source selectors, sink registries, value and call analysis, products,
assertions, and migration-ledger adapters.

Implement these bounded milestones in order. Freeze a clean commit at every
milestone. A failed milestone remains partial.

1. **A - executable red contract and strict wire schema.** Add tiny
   compiler-controlled positive and negative fixtures for every scope, pattern,
   application, module, interface, Dune, generated-source, and installed-client
   case listed in the design authority. Tests inspect records and identities,
   not totals.
2. **B - exhaustive source records.** Use OCaml 5.3 compiler-libs with explicit
   exhaustive matches. Emit every syntax node, structural child edge, pattern
   occurrence, logical declaration, application, argument, and stable
   domain-separated identity. Add an independent raw coverage and binder
   checker. Obtain fresh Astra review of the immutable A-B range.
3. **C - lexical environments.** Implement persistent source-order
   environments and all visibility rules in the design authority. Resolve
   references to exact declarations. Represent field-call and dynamic callee
   obligations precisely. Never use a blanket unresolved state.
4. **D - Dune, signatures, and compilation contexts.** Authenticate the
   support closure, stanza ownership, wrappers, private modules, interfaces,
   exports, flags, copy/generated rules, and bounded installed-client command
   contexts. Obtain fresh Astra review of the immutable C-D range.
5. **E - coherent mutations and immutable verification.** The checker parses
   source and reconstructs scopes, declarations, module views, and Dune facts
   independently from the producer. It enumerates expected obligations before
   reading the report. Add every coherent mutation from the design authority.
   Verification must not rewrite its input.
6. **F - lane profiles and sealed reproduction.** Generate CardaLog and Karda
   physical/source certificates from independently supplied profiles. Rebuild
   each twice in clean outputs, verify exact equality, seal the artifacts, and
   prove generation does not depend on old semantic reports or the migration
   ledger. Obtain fresh Astra acceptance of the exact tool commit, profile
   hashes, certificate hashes, and commands.

Required Make targets are `host-evidence-build`,
`test-host-evidence-syntax`, `test-host-evidence-scope`,
`test-host-evidence-dune`, `test-host-evidence-checker`,
`test-host-evidence-mutations`, `host-evidence-generate`,
`host-evidence-verify`, `test-host-evidence-reproducibility`, and
`host-evidence-seal`. Each target must have a self-documenting `##` comment.
Use the exact bounded commands and subprocess limits in the design authority.
Any Dune build uses `-j 1`. Do not run a frontend, full repository, Lean, or
Blaster build in this package.

Acceptance of this package means only that source and lexical evidence is
verified for the supplied contexts. CardaLog R7a4 and Karda R9 M2 must consume
the accepted versioned certificate through separate lane adapters and receive
their own immutable Astra reviews. This package cannot close later value-flow,
semantic, product, assertion, or migration obligations.
