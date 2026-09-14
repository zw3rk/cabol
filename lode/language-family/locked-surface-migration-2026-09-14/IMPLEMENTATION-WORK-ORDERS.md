# Locked-surface implementation work orders

Authority: `../GOAL-FIVE-LANGUAGE-LOCKED-SURFACE-MIGRATION-2026-09-14.goal`
and `../../critical-review/controller-full-code-review-2026-09-12/PHASE8-DESIGN-ACTIONS.html`.

These orders replace the read-only Stage 0 orders after the Stage 0 Astra gate.
The reviewed integration commit is the base for every writer. Each writer must
record that full commit in its first package report before it edits a file.
No writer may infer a boundary fact from a source name, path, identifier, or
statement shape. The five files in `test/family/locked_fc01/` are exact source
inputs, not templates.

## Common lane protocol

Each language keeps its existing task-qualified worktree and branch. Before a
package starts, the controller fast-forwards or rebases the clean lane onto the
reviewed integration base, verifies the write ACL and active writers, and
freezes the package commit range. A lane adds the smallest positive and negative
tests first, records the red result, implements only its package, runs focused
tests under the controller build lease, and makes one clean commit. A fresh
Astra agent reviews that immutable commit. Accepted findings return to the same
lane and invalidate the earlier review conclusion.

Language lanes never edit `Makefile`, `src/kernel/**`, `src/backend/**`, the
shared V3 descriptors, shared family tests or registries, or another language's
tree. They report those dependencies to the controller. The controller never
implements a language frontend.

Every language package must reject at useful spans: wrong-purpose evidence,
wrong tags and arities, absent required datum, malformed application data,
foreign comment and declaration syntax, and unresolved or ambiguous imports.
Renaming user bindings must not change meaning. Every artifact accepts one raw
Data argument and returns actual UPLC Unit on success.

## Controller substrate order

Worktree: `/Users/angerman/Projects/zw3rk/cabol`.

Write ACL:

- `Makefile`;
- `src/common/plutus_v3.{ml,mli}` and `src/common/ledger_v3.{ml,mli}`;
- new common boundary interfaces named in the reviewed package;
- `src/kernel/**`, `src/backend/**`, and their tests;
- `test/family/**` and `scripts/test/family/**`;
- this campaign directory and existing live family status registries;
- shared FC `SPEC.md`, `STATUS.md`, evidence, and generated site files after
  owning-language replacements have integrated.

The controller must not edit `src/{pascard,adabasic,cardalog,karda}/**` or the
CABOL frontend paths assigned below.

Packages:

1. `SUBSTRATE-ABI-R1`: add checked constructor, exact-arity, positional-field,
   byte-width, arbitrary-precision integer, list, Maybe, interval, purpose, and
   Unit-result evidence from `plutus-v3-abi-pin.json`. Correct the datum-hash
   host-view mismatch without silently changing characterized legacy APIs.
2. `SUBSTRATE-EFFECTS-R1`: represent terminal rejection, CardaLog logical
   failure, CABOL optional branching, checked-cast failure, and success as
   separate effects. Validate a full signer list before membership. Validate
   both complete interval bounds before projecting its effective lower bound.
3. `SUBSTRATE-MODULES-R1`: define versioned product modules, nominal identities,
   codec layouts, checked views, search order, ambiguity/cycle errors, install
   layout, and explicit checked-IR evidence. Names remain ordinary resolved
   symbols; the backend receives evidence instead of recognizing names.
4. `SUBSTRATE-FC01-VECTORS-R1`: retain specification-derived positive and
   negative raw Data vectors, including direct B32 TxId, arbitrary-precision
   values, malformed signer suffixes, full intervals, Nothing, malformed datum,
   wrong purpose, and actual Unit results. Add inline and witness-resolved datum
   derivation evidence.

Run the focused kernel/backend/family tests with Dune `-j 1`, sequential OUnit,
and explicit wall-clock bounds. Then obtain an Astra xhigh review before a
frontend consumes the interfaces.

## CABOL lane

Worktree: `/Users/angerman/Projects/zw3rk/cabol-cabol-locked-surface-20260914`.
Branch: `family/cabol-locked-surface-20260914`.
Actions: LD-C1, LD-C2, LD-C3, LD-C4, LD-C5, LD-C7, plus FAM-1/FAM-2 evidence.

Write ACL:

- `src/parser/**`, `src/preprocessor/**`, `src/validation/**`;
- `src/common/ast.{ml,mli}`, `src/common/ast_pp.ml`,
  `src/common/type_expansion.ml`, `src/common/linkage_role.ml`;
- CABOL transforms under `src/cps/**`; shared checked-IR shape changes remain a
  controller dependency;
- `src/cabol.ml`, `src/batch_compile.ml`, `src/cli_args.ml`,
  `src/cli_support.ml`, and CABOL `src/lsp/**` consumers;
- `test/*.ml`, `test/cps/**`, `test/lsp/**`, `test/contracts/**/*.cabol`,
  `test/golden/**`, and `test/family/cabol/**`;
- `examples/**/*.cabol`, `copybooks/**`, and CABOL-specific manuals under
  `docs/CABOL*`, `docs/COPY_AND_TYPES.md`, and `docs/example_contracts.md`.

Packages:

1. `CABOL-SURFACE-R1`: exact locked fixture; explicit fixed/free modes and fixed
   columns; ordinary levels 02-49; TAG, positional FILLER, nominal USAGE,
   OPTIONAL/OMITTED, OCCURS DYNAMIC, `PROCEDURE DIVISION USING`, and the locked
   qualified validation statements. Add AST/exhaustiveness and LSP tests.
2. `CABOL-TYPING-R1`: declaration-derived SET target classes and explicit false
   values; tagged positional linkage plans; exact arities; optional dominance;
   no SCRIPT-PURPOSE beside tagged Spending evidence; arbitrary-precision time.
3. `CABOL-CONTROL-R1`: canonical builtin registry, deterministic containing-file
   COPY search, and immediate innermost EXIT PERFORM for every loop kind.
4. `CABOL-FC01-R1`: lower the exact fixture through the checked substrate and
   its normal CLI/LSP routes; retain artifact, source map, and raw-vector proof.
5. `CABOL-CORPUS-R1+`: resolve every CABOL ledger row, migrate all supported
   sources and consumers, and retire bypass routes only after replacement proof.

## PasCard lane

Worktree: `/Users/angerman/Projects/zw3rk/cabol-pascard-locked-surface-20260914`.
Branch: `family/pascard-locked-surface-20260914`.
Actions: LD-P2, LD-P3, LD-P4, plus FAM-1/FAM-2 evidence.

Write ACL:

- `src/pascard/**`, `test/pascard/**`, and `examples/pascard/**`;
- `examples/family/contracts/*/pascard/**`;
- `docs/family-site/pascard.html` and PasCard sections of existing language
  manuals assigned by an exact follow-up ledger row.

Packages:

1. `PASCARD-SURFACE-R1`: exact locked fixture; `uses`; `plutus v3`; typed
   `params`; module-qualified types; ordinary declarations and assignment;
   checked `as` expressions with ordered terminal failure and dominance.
2. `PASCARD-TYPES-R1`: one Pascal type section, explicit PaymentKeyHash
   constructors, canonical inclusive subranges, nominal module identity, and
   installed module lookup.
3. `PASCARD-FC01-R1`: one checked public route from exact source to retained
   artifact, source map, raw vectors, and Unit; remove declaration-based route
   selection from the candidate.
4. `PASCARD-CORPUS-R1+`: resolve all PasCard ledger rows, migrate supported
   family/native programs, and convert old routes to diagnostic-only readers
   after every positive behavior has replacement evidence.

## AdaBasic lane

Worktree: `/Users/angerman/Projects/zw3rk/cabol-adabasic-locked-surface-20260914`.
Branch: `family/adabasic-locked-surface-20260914`.
Actions: LD-A2, LD-A3, LD-A4, plus FAM-1/FAM-2 evidence.

Write ACL:

- `src/adabasic/**`, `test/adabasic/**`, and `examples/adabasic/**`;
- `examples/family/contracts/*/adabasic/**`;
- `docs/family-site/adabasic.html` and AdaBasic sections of existing language
  manuals assigned by an exact follow-up ledger row.

Packages:

1. `ADABASIC-SURFACE-R1`: exact locked fixture; `TARGET PlutusV3`; one `USES`
   module per line; purpose-first validator; bare CONTEXT; required DATUM;
   apostrophe/REM comments; typed projections, IN, comparison, REQUIRE, ACCEPT;
   reject COBOL comments at their spans.
2. `ADABASIC-CHECKED-R1`: module and nominal resolution, target-declared views,
   full signer validation, effective validity start, optional ELSE with required
   END IF, and checker-time ABAS-E2401 refusals before lowering.
3. `ADABASIC-FC01-R1`: lower the exact checked program through one normal public
   route to retained artifact, source map, raw vectors, and Unit.
4. `ADABASIC-CORPUS-R1+`: resolve all AdaBasic ledger rows, migrate the 32 live
   sources and consumers, unify public commands, and retire compile-producing
   narrowing, legacy, and factory shortcuts only after replacement proof.

## CardaLog lane

Worktree: `/Users/angerman/Projects/zw3rk/cabol-cardalog-locked-surface-20260914`.
Branch: `family/cardalog-locked-surface-20260914`.
Actions: LD-D1, LD-D2, LD-D3, LD-D4, plus FAM-1/FAM-2 evidence.

Write ACL:

- `src/cardalog/**`, `test/cardalog/**`, and `examples/cardalog/**`;
- `examples/family/contracts/*/cardalog/**`;
- `docs/family-site/cardalog.html` and CardaLog sections of existing language
  manuals assigned by an exact follow-up ledger row.

Packages:

1. `CARDALOG-SURFACE-R1`: exact locked fixture; modules/imports; predicate
   indicators; directives; quoted atoms; compound-term head patterns; normal
   variables, anonymous variables, conjunction, clauses, and comments.
2. `CARDALOG-CHECKED-R1`: schema-scoped tag/arity/type checking; imports;
   explicit export ABI; alternative-clause failure; ground arithmetic;
   structural traversal bounds; separate modes and determinism; typed pkh/1.
3. `CARDALOG-PLAN-R1`: one canonical checked plan, with real source evidence,
   consumed unchanged by both plan and compile. Unknown, duplicate, unused, or
   contradictory bounds are errors.
4. `CARDALOG-FC01-R1`: lower the exact source with Prolog failure semantics,
   retain artifact/map/vectors, and prove a later clause can succeed after an
   earlier head mismatch.
5. `CARDALOG-CORPUS-R1+`: resolve all CardaLog ledger rows, migrate 15 family
   sources and native examples, then retire line/narrowing/fallback compilers.

## Karda lane

Worktree: `/Users/angerman/Projects/zw3rk/cabol-karda-locked-surface-20260914`.
Branch: `family/karda-locked-surface-20260914`.
Actions: LD-K1, LD-K2, LD-K3, plus FAM-1/FAM-2 evidence.

Write ACL:

- `src/karda/**`, `test/karda/**`, and `examples/karda/**`;
- `examples/family/contracts/*/karda/**`;
- `docs/family-site/karda.html` and Karda sections of existing language manuals
  assigned by an exact follow-up ledger row.

Packages:

1. `KARDA-SURFACE-R1`: exact locked fixture; slash comments; symbols; immutable
   bindings; lambdas; bracket application; projection; explicit nested symbol
   indexing; Boolean atoms; semicolon sequencing; reject percent comments.
2. `KARDA-CHECKED-R1`: modules/imports, qualified nominal positional types,
   generic cast and checked views, function types, application, generic
   specialization without lexical capture, and installed module lookup.
3. `KARDA-FC01-R1`: implement the explicit typed spending combinator and export
   registration; keep policy logic boundary-free; convert Bool to Unit in the
   adapter; prove renamed bindings do not affect semantics.
4. `KARDA-ROUTES-R1`: make the array parser the only product parser and turn
   narrowing, vector, script-argument, constructor-case, family-policy, and
   name-based specializers into located non-producing migration refusals.
5. `KARDA-CORPUS-R1+`: resolve every Karda ledger row, migrate all live family
   and native programs, clients, evidence, and docs after required q/K features
   have explicit reviewed designs.

## Integration and review order

1. Stage 0 Astra review of fixtures, ABI pin, ledgers, ACLs, and ordering.
2. Controller substrate packages and Astra xhigh substrate review.
3. Up to three independent Luna language packages concurrently, in two waves.
4. Fresh Astra review of every immutable language package before integration.
5. One language integration at a time with focused tests after each merge.
6. Integrated FC01 matrix and Astra xhigh review.
7. Bounded corpus packages, each followed by Astra review.
8. Astra xhigh review before first route removal and after all removals.
9. Serialized final gates, clean-checkout proof, and final Astra xhigh review.

No frontend package may remove a route in the same unreviewed commit that first
claims replacement coverage. The migration ledger and action ledger remain red
for completion until their concrete replacement and review evidence is present.
