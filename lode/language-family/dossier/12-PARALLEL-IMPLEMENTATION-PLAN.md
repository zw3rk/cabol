# Parallel Implementation Plan

## 1. Programme objective

Build four independent language frontends—PasCard, AdaBasic, CardaLog, and Karda—on the mature Cardano CPS→UPLC substrate in the CABOL repository, while preserving CABOL compatibility and extracting only the shared infrastructure that has evidence for reuse.

The programme is not “write four parsers in parallel.” Its critical product is a stable multi-frontend compiler platform with explicit semantic and ABI contracts. Parallelism is safe only after ownership boundaries, versioned interfaces, and integration gates are established.

## 2. Planning notation

Effort classes describe relative implementation size, not calendar promises:

| Class | Meaning |
|---|---|
| XS | local change or focused experiment; one primary module |
| S | small coherent feature; several modules and tests |
| M | subsystem slice; parser-to-backend or tooling integration |
| L | major language capability or shared service |
| XL | multi-subsystem product milestone requiring staged delivery |

Risk is classified independently:

- **R1:** understood extension of existing code;
- **R2:** some interface or semantic uncertainty;
- **R3:** prototype required before commitment;
- **R4:** research-level or high blast-radius work.

## 3. Programme principles

1. **CABOL remains the compatibility anchor.** Existing Cardano behaviour and corpus must stay green.
2. **The backend is extracted once.** Frontends must not permanently copy CLI orchestration.
3. **Each frontend owns its semantics.** Shared types and operations do not imply a shared source AST.
4. **Interfaces are frozen by executable contract tests.** Documentation alone is insufficient.
5. **Vertical slices precede language completeness.** Each team proves parse→type→domain IR→CPS→UPLC→execution early.
6. **All collection work is bounded and costed.** No team may defer resource semantics until “optimization.”
7. **Schema and purpose behaviour are centralized.** Raw Plutus V3 indices are not independently duplicated.
8. **Experimental paths remain isolated.** Midnight and CABOL-specific Blaster work are not on the critical path.
9. **Integration happens continuously.** Long-lived feature branches cannot redefine the shared kernel in isolation.
10. **Novelty is not a release criterion.** A frontend advances only when its intended users gain a demonstrable advantage.

## 4. Dependency graph

```text
                 ┌──────────────────────────────┐
                 │ W0 Repository baseline       │
                 │ branch, tests, license, CI   │
                 └──────────────┬───────────────┘
                                │
                 ┌──────────────▼───────────────┐
                 │ W1 Backend extraction        │
                 │ compile_from_cps + contracts │
                 └───────┬───────────┬──────────┘
                         │           │
          ┌──────────────▼───┐   ┌───▼────────────────┐
          │ W2 Semantic/ABI  │   │ W3 Corpus/harness  │
          │ kernel + V3 view │   │ models + vectors   │
          └──────┬───────────┘   └───┬────────────────┘
                 │                   │
     ┌───────────┼───────────┬───────┼───────────────┐
     │           │           │       │               │
┌────▼────┐ ┌────▼────┐ ┌────▼────┐ ┌▼────────┐ ┌────▼─────┐
│ W5      │ │ W6      │ │ W7      │ │ W8      │ │ W4 CABOL │
│ PasCard │ │AdaBasic │ │CardaLog │ │ Karda   │ │ compat   │
└────┬────┘ └────┬────┘ └────┬────┘ └────┬────┘ └────┬─────┘
     │           │           │           │           │
     └───────────┴──────┬────┴───────────┴───────────┘
                        │
        ┌───────────────▼─────────────────┐
        │ W9 Tooling/artifacts/LSP        │
        │ W10 Verification/cost/security  │
        └───────────────┬─────────────────┘
                        │
        ┌───────────────▼─────────────────┐
        │ Integrated preview and review   │
        └─────────────────────────────────┘
```

W5–W8 may start parser/interpreter prototypes before W1/W2 are complete, using mock interfaces. Their first merged backend vertical slice depends on W1 and the relevant part of W2.

## 5. Workstream ownership map

| Workstream | Primary responsibility | Must not own unilaterally |
|---|---|---|
| W0 Programme/repository | baseline, branch policy, CI, release manifest, governance | language semantics |
| W1 Backend platform | CPS builder, `compile_from_cps`, deterministic orchestration | frontend-specific AST/type rules |
| W2 Cardano kernel/ABI | nominal types, schemas, V3 views, interval/Value semantics | raw frontend syntax |
| W3 Corpus/reference | independent models, vectors, differential harness | fixing mismatches by changing one compiler silently |
| W4 CABOL compatibility | regression, adapter to shared services, existing UX | redesigning CABOL surface as prerequisite |
| W5 PasCard | parser, typing, PasCore, lowering, formatter, language docs | generic backend internals |
| W6 AdaBasic | parser, typing, BasicCore, lowering, educational diagnostics | generic backend internals |
| W7 CardaLog | relation semantics, modes, RelCore, planner/witness, lowering | turning CPS into a Prolog runtime |
| W8 Karda | shape/key semantics, ArrayCore, sparse algebra, lowering | changing shared `Value` semantics privately |
| W9 Tooling | common CLI protocol, LSP foundation, editor, packaging | redefining compiler diagnostics without frontend owners |
| W10 Assurance | testing infrastructure, cost gates, security, release review | substituting testing for semantic ownership |

Each workstream has one accountable technical owner and at least one reviewer from a different workstream. Shared-interface changes require W1/W2 plus one consuming frontend approval.

## 6. Stage M0 — establish a trustworthy baseline

### Goal

Know exactly which repository state is being extended and prove that it can be reproduced before parallel development begins.

### Required tasks

#### M0.1 Select and record the integration base — S/R2

- Do not use `master` merely because of its name; the handoff reports it as stale.
- Re-run branch topology and working-tree status locally.
- Select the Cardano/Blaster line that contains the intended CPS/UPLC substrate, or create a reviewed integration branch from it.
- Record commit hashes, merge base with active Midnight work, dirty state, and toolchain lock hashes.
- Tag the snapshot, for example `family-baseline-0`.

#### M0.2 Re-run baseline tests — M/R2

At minimum:

```text
make build
make test
make compile-examples
make test-opt-differential
make test-o3-correctness
available pluc integration/cost tests
available source-map tests
```

Capture exact skips caused by private `pluc` access. A skipped capability is not a passing result.

#### M0.3 Preserve current artefacts — S/R1

- golden UPLC hashes;
- representative source maps;
- CIP-57/CIP-171 outputs;
- CLI help and LSP capability snapshot;
- current optimization-level behaviour;
- current test and example inventory.

#### M0.4 Resolve repository policy blockers — S/R2

- clarify MIT versus Apache-2.0 metadata before redistributing new language packages;
- configure at least one authoritative remote and protected integration branch;
- establish code ownership;
- document whether private `pluc` is a required developer capability, optional enhanced test, or replaceable evaluator interface.

### Exit gate M0

- clean tagged baseline;
- reproducible build instructions tested on a second environment;
- test report with pass/fail/skip classification;
- explicit integration branch and license decision owner;
- no language team assumes Midnight or Blaster reuse.

## 7. Stage M1 — productize the CPS→UPLC backend

### Goal

Replace duplicated orchestration with a stable library service before multiple frontends depend on accidental module internals.

### W1 task breakdown

#### BE-001 Inventory exact orchestration differences — S/R2

Compare:

- `src/cabol.ml` compile path;
- `src/batch_compile.ml`;
- `src/lsp/compile_helper.ml`;
- run/watch paths;
- any tools invoking codegen directly.

Produce a table of counter reset, optimization, validation, field info, source maps, printing, and semantic evaluation behaviour.

#### BE-002 Define `Backend_config` and `Backend_input` — S/R2

Pin:

- target and optimization level;
- validation policy;
- deterministic name supply;
- language/compiler/ABI metadata;
- source symbol/spans;
- purpose and schemas;
- artifact requests;
- evaluator capability.

#### BE-003 Implement `compile_from_cps` — M/R2

Expected internal sequence:

```text
create per-compilation deterministic state
validate frontend metadata
CPS optimize at selected level
CPS structural/well-formedness validate
select language-neutral field strategy (initially no TSelect)
UPLC codegen
UPLC structural validate pre-opt
UPLC optimize
UPLC structural validate post-opt
print/serialize
source-map construction
optional semantic evaluation and costs
artifact manifest
```

No global state may leak across invocations. If existing global counters cannot immediately be removed, encapsulate reset and serialize unsafe sections, then schedule their elimination.

#### BE-004 Curate public `.mli` surfaces — M/R2

Create narrow interfaces for:

- CPS optimizer and validator;
- CPS constructors/builder;
- UPLC codegen;
- UPLC optimizer and structural validator;
- printer/source-map entry points;
- backend result/error model.

Do not expose all implementation modules simply to unblock a frontend.

#### BE-005 Introduce `Cps_builder` — M/R2

Provide source-span-aware helpers for:

- `let`, conditionals, continuations, halt/error;
- primitive calls;
- safe `Data` destructuring;
- lists/maps/pairs;
- bounded folds and searches;
- `Value` operations;
- purpose views;
- assertion/rejection with stable codes.

The builder should prevent common malformed CPS forms by construction where practical.

#### BE-006 Backend direct fixtures — M/R1

Implement C00 and low-level primitive tests by hand-building CPS. Test all optimization levels, batch order, source maps, and deterministic hashes.

#### BE-007 Migrate existing callers — M/R3

Move CABOL CLI, batch, run, and LSP preview to the service without changing observable behaviour. Where current paths differ, make the difference explicit in config or fix it under a reviewed compatibility decision.

#### BE-008 Split foundation packages opportunistically — L/R3

Minimum necessary split:

```text
loc / diagnostics / optimization / Plutus V3 tables
```

from the full CABOL surface AST. This can be staged with compatibility aliases. Avoid a repository-wide rename in the same change as semantic extraction.

### Exit gate M1

- C00 passes through direct library, CABOL CLI, batch, and LSP paths;
- CABOL corpus remains green;
- no permanent frontend code imports uncurated codegen internals;
- deterministic repeated compilation test passes;
- O0–O3 structural gates are identical across callers;
- API version and ownership are documented.

## 8. Stage M2 — shared Cardano semantic kernel and ABI

### Goal

Give every frontend one typed, tested definition of ledger-facing concepts without forcing a universal source AST.

### W2 task breakdown

#### KERN-001 Nominal host types — M/R2

Define distinct types for:

```text
PolicyId, TokenName, AssetId, CurrencySymbol
PubKeyHash, ScriptHash, Credential
TxId, TxOutRef
PosixTime, Lovelace
Address, Value, Interval
```

Avoid aliases that permit accidental interchange in frontend APIs.

#### KERN-002 Purpose-typed context views — L/R3

Provide views such as:

```ocaml
Spending_context.t
Minting_context.t
Certifying_context.t
Rewarding_context.t
Voting_context.t
Proposing_context.t
```

Each exposes only semantically valid current-purpose fields. Shared transaction data remains available through a common `Tx_view`.

#### KERN-003 Plutus V3 decoder/wrapper — L/R3

Extract safe context destructuring from CABOL-specific transform logic. Use the live `plutus_v3` tables as authoritative layout constants, with tests against pinned fixture Data.

#### KERN-004 Interval semantics — M/R2

Implement named predicates rather than relying on overloaded comparisons:

```text
starts_at_or_after
starts_after
ends_at_or_before
ends_before
contains_interval
is_bounded_below/above
```

Pin open/closed and infinity semantics with boundary tests.

#### KERN-005 Sparse `Value` algebra — L/R3

Implement canonical operations:

```text
normalize
singleton
add/subtract
policy_slice
quantity_of
covers
exactly_equal
is_nonnegative
is_zero
asset_keys
```

Prohibit scalar ordering. Pin zero-elision and canonical-key behaviour.

#### KERN-006 Address/credential semantics — M/R3

Pin payment versus stake credential extraction and matching. Avoid helper names such as `paid_to_owner` unless the exact credential component is explicit.

#### KERN-007 Schema declaration and locks — L/R3

One schema model should generate/decode:

- constructor tags and field order;
- blueprint fragments;
- language binding metadata;
- compatibility hashes;
- test generators.

Frontend syntax may declare schemas independently, but lowering must resolve them to this model and compare locks.

#### KERN-008 Bound policy — M/R3

Define how bounds are represented:

- static type bound;
- validator parameter bound;
- language profile default;
- runtime guard;
- context-view hard ceiling.

No shared helper may silently truncate a ledger collection.

#### KERN-009 Stable rejection taxonomy — M/R2

Separate:

```text
malformed datum/redeemer/context
purpose mismatch
authorization failure
value obligation failure
time-window failure
state-transition failure
resource bound failure
internal compiler failure
```

Languages may present different prose while preserving machine classes/codes.

### Exit gate M2

- C01–C03 reference models use only kernel types/semantics;
- every purpose has a decode spike or explicit unsupported status;
- schema lock round-trip tests exist;
- interval and `Value` properties are independently tested;
- no frontend duplicates raw context field indices.

## 9. Stage M3 — frontend vertical slices

Each frontend team delivers a deliberately narrow but complete path. Syntax breadth is secondary.

### 9.1 PasCard vertical slice — PASC-VS / L/R2

Minimum source features:

- module/validator declaration;
- records and one variant redeemer;
- nominal credentials/time;
- `if`/`case`/`require`;
- pure helper functions;
- spending context;
- C01 vesting/refund.

Deliverables:

- parser and formatter;
- typed AST and PasCore;
- reference interpreter for the admitted subset;
- CPS lowering through `Cps_builder`;
- source maps and diagnostics;
- O0–O3 execution vectors.

### 9.2 AdaBasic vertical slice — ABAS-VS / L/R2

Minimum source features:

- `TYPE`, `ENUM`, `DIM`;
- `SELECT CASE`, `IF`, `REQUIRE`, `ACCEPT`, `REJECT`;
- no implicit variables/conversions;
- spending context;
- C01 vesting/refund.

Deliver an `explain` or structured control-flow rendering early to validate the educational/audit proposition.

### 9.3 CardaLog vertical slice — CLOG-VS / XL/R3

Minimum source features:

- typed extensional facts from context;
- nonrecursive Horn rules;
- one supported mode per predicate;
- deterministic/set semantics;
- conjunction and guarded negation only if required;
- validator query;
- C01 or C02.

Implement a tiny independent relational interpreter before CPS lowering. Do not implement a generic Prolog VM.

### 9.4 Karda vertical slice — KARD-VS / XL/R3

Minimum source features:

- scalar and table types;
- named columns/axes;
- map, filter, group, reduction, keyed lookup;
- sparse `Value`;
- validator requirement;
- C05 reduced to a bounded initial shape, or C02 if grouping is not ready.

Implement ArrayCore interpreter and shape/key checker before optimization.

### 9.5 CABOL shared-service migration — CAB-VS / M/R3

CABOL should consume the backend service and selected kernel helpers while preserving source behaviour. Do not rewrite the CABOL AST/type checker in this stage.

### Exit gate M3

For each advancing frontend:

- one end-to-end contract agrees with reference model;
- no direct codegen orchestration copy;
- source maps point to user source;
- malformed input is distinct from ordinary rejection;
- compile artifacts identify language and versions;
- formatter output is stable;
- resource bounds are visible in source/type/artifact.

A frontend that cannot meet this gate should not receive a broad syntax expansion.

## 10. Stage M4 — language-specific semantic depth

### 10.1 PasCard depth

Work packages from the language plan:

- nominal ledger types and schema locks;
- bounded lists/sets/maps and loops;
- all script-purpose declarations;
- state/continuing-output APIs;
- one-shot mint and threshold treasury;
- audit-normal control-flow report;
- exhaustive public variants;
- package/module discipline.

Priority sequence:

```text
C01 → C02 → C03 → C06 → remaining purposes
```

### 10.2 AdaBasic depth

- bounded `FOR EACH` and explicit accumulator patterns;
- structured `TYPE`/`ENUM` and schema locks;
- safe standard vocabulary for signatures, intervals, outputs, and `Value`;
- C02 and C04;
- beginner diagnostics with fix-oriented help;
- `explain` output mapping source clauses to transaction evidence;
- no legacy compatibility features that weaken safety.

### 10.3 CardaLog depth

- modes and determinism declarations;
- set/bag distinction;
- aggregates with bounded input relations;
- stratified negation;
- join planning and indexes;
- proof-labelled derivation artifact;
- proof-carrying witness validation;
- bounded closure for C13;
- off-chain query/planner mode kept separate from on-chain admissibility.

### 10.4 Karda depth

- named-axis constraints;
- sparse keyed vectors and exact `Value` alignment;
- grouping and keyed tables;
- bounded joins;
- fusion and audit-normal expansion;
- scans only after cost semantics are proven;
- C05 and C12;
- duplicate-key policy and partial lookup diagnostics.

### 10.5 CABOL compatibility and family examples

- add CABOL implementations to C01–C06 without changing existing examples;
- optionally route selected CABOL Cardano operations through the kernel;
- preserve COBOL-oriented diagnostics and copybook behaviour;
- compare costs and semantics, not source aesthetics.

## 11. Stage M5 — product tooling and artifacts

### Shared deliverables

- one common command protocol with language-specific executables;
- formatter and machine-readable diagnostics for every frontend;
- common artifact directory and manifest;
- CIP-57 blueprint from shared schema model;
- CIP-171-compatible source verification metadata;
- source-map side view in VS Code or a generalized editor extension;
- cost report capability negotiation;
- package/module lockfiles;
- corpus/equivalence command;
- reproducible compiler bundle.

### Gate

A language cannot call itself “preview” when users must invoke internal Dune binaries, hand-encode Data, or infer which artifacts correspond to which source version.

## 12. Stage M6 — assurance and senior review preview

### Required evidence package per language

1. language guide and normative admitted subset;
2. at least three canonical contracts, including one natural showcase;
3. reference-interpreter agreement;
4. O0–O3 compiled differential results;
5. malformed-data and invalid-source results;
6. source-map demonstration;
7. schema lock and artifact manifest;
8. cost envelope at maximum declared bounds;
9. known-unsoundness and unsupported-feature register;
10. an independent review by someone not on the frontend team.

### Programme-level evidence

- CABOL baseline delta report;
- backend API stability report;
- dependency/license/SBOM report;
- deterministic build report;
- six-purpose support matrix based on executable fixtures;
- open ADR list and deferred research list;
- maintenance-cost assessment.

## 13. Detailed parallel workstreams

## W0 — programme, repository, and release engineering

### Deliverables

- authoritative remote and integration branch;
- CODEOWNERS and review rules;
- Dune package namespaces;
- CI capability matrix;
- version and release policy;
- license resolution;
- architecture decision process;
- weekly integration report generated from tests, not prose status alone.

### Tasks

| ID | Task | Effort/Risk |
|---|---|---|
| W0-01 | baseline tag and branch topology rerun | S/R2 |
| W0-02 | protected integration branch and merge queue | S/R1 |
| W0-03 | license/SPDX normalization | S/R2 |
| W0-04 | Dune package naming and dependency lint | M/R2 |
| W0-05 | CI capability labels (`core`, `pluc`, `lean`, `midnight`) | M/R2 |
| W0-06 | release manifest and changelog format | M/R2 |
| W0-07 | architecture ownership and ADR workflow | S/R1 |
| W0-08 | generated status dashboard | M/R2 |

## W1 — backend platform

Beyond M1, W1 owns:

- backend API compatibility policy;
- deterministic compilation state;
- CPS builder evolution;
- structural validation invariants;
- source-map service;
- evaluator/costing capability interface;
- backend fuzzing and direct fixtures.

W1 must not absorb frontend domain logic merely because CPS lacks a convenience constructor.

## W2 — semantic kernel and ABI

W2 is a small high-seniority team. Errors here propagate to every language. It should include Cardano ledger expertise plus compiler/type expertise.

Required review rule: every semantic helper has a prose law, reference implementation, boundary tests, and at least two consuming-language tests before being called stable.

## W3 — corpus and independent semantic models

W3 should not be staffed entirely by frontend implementers. Its reference predicates are intentionally independent. Responsibilities:

- typed context generator and encoder;
- malformed `Data` fuzzer;
- C00–C13 fixture specifications;
- semantic result normalization;
- shrink/reproduction support;
- cross-language dashboard;
- cost input matrices.

## W4 — CABOL compatibility

W4 protects the current product. It owns:

- baseline corpus and artifact comparisons;
- migration of orchestration callers;
- CABOL adapter to shared diagnostics/spans where non-breaking;
- compatibility exceptions;
- legacy source-map/LSP validation;
- proof that new package splits do not accidentally pull frontend dependencies into deploy artifacts.

## W5–W8 — frontend teams

Each frontend team should have:

- one language/semantic lead;
- one compiler implementation lead;
- shared access to W2 and W3 reviewers;
- a tooling contributor, possibly shared across teams.

Each team maintains:

```text
LANGUAGE.md                 admitted semantics
GRAMMAR.md                  grammar and lexical rules
DIAGNOSTICS.md              stable code catalogue
LOWERING.md                 domain IR → CPS obligations
COST-MODEL.md               bounds and complexity
COMPATIBILITY.md            version/schema policy
UNSOUNDNESS.md              known gaps; initially explicit “none known” only with evidence
```

## W9 — tooling, LSP, packaging

Start after diagnostics/spans have minimal stable contracts, but prototype editor syntax earlier. W9 builds shared protocol infrastructure without flattening language-specific services.

## W10 — verification, cost, security, and audit

W10 defines gates and tooling but does not own all tests. It integrates:

- property and differential testing;
- optimizer validation;
- cost regressions;
- source-map integrity;
- reproducibility/SBOM;
- generic verification-IR research;
- release threat model and incident process.

## 14. Interface freeze sequence

Interfaces should be frozen in this order:

1. `Loc` and diagnostic JSON.
2. deterministic compilation state/name supply.
3. backend input/output and `compile_from_cps`.
4. nominal Cardano host types.
5. ScriptContext purpose views.
6. schema lock and ABI artifact model.
7. interval and `Value` operations.
8. CPS builder convenience layer.
9. common CLI/artifact conventions.
10. optional generic proof-obligation interface.

Later items may depend on earlier ones, but early freezes must still allow additive evolution. Use explicit API versions and deprecation, not unversioned module reshaping.

## 15. Mock interfaces for early parallelism

Before W1/W2 stabilize, frontend teams may use a small mock package checked into `experimental/family_mock/`:

```ocaml
type purpose = Spending | Minting

type expr =
  | Bool of bool
  | Require of string * expr
  | Signed_by of expr * expr
  | Interval_starts_at_or_after of expr * expr
  | ...

val emit_mock_cps : typed_program -> Cps_ast.program
```

Rules:

- mock modules are explicitly experimental and cannot be imported by release packages;
- semantics are tested against W3 reference models;
- replacement tasks are tracked from the first commit;
- no frontend duplicates raw V3 decoding in the mock;
- mock APIs should be deleted at M3, not maintained as a second backend.

## 16. Branch and worktree discipline

### 16.1 Proposed branch families

```text
integration/family-v0
platform/backend-service
platform/cardano-kernel
platform/corpus
compat/cabol-backend-service
frontend/pascard
frontend/adabasic
frontend/cardalog
frontend/karda
tooling/family
assurance/family
```

Use short-lived task branches from these workstream branches and merge through the integration queue. The workstream branch is not permission to diverge indefinitely.

### 16.2 Worktree isolation

- Keep active Midnight proof-adapter work in its existing separate worktree.
- Keep Blaster residual work separate from frontend platform extraction when `_build` or generated proof trees conflict.
- Each frontend can have a worktree but must build against the integration branch at least daily/each merge cycle.
- Generated artifacts must not be shared through mutable global directories.

### 16.3 Merge requirements

Every merge into `integration/family-v0` requires:

- scope/ADR reference;
- unit and relevant corpus tests;
- no unclassified snapshot changes;
- package dependency diff;
- deterministic build check for compiler-affecting changes;
- W4 approval for CABOL-visible changes;
- W1/W2 approval for shared interface changes;
- language owner approval for semantic changes.

## 17. Integration cadence and anti-divergence controls

- Maintain a continuously green core CI lane that requires no private tools.
- Run enhanced pluc/cost and Lean/Blaster lanes where credentials/toolchains exist, clearly labelled.
- Rebase/merge integration into workstreams frequently; do not batch months of grammar and lowering work.
- Demonstrate one cross-language contract after every shared semantic change.
- Generate a machine report of direct imports from forbidden internal backend modules.
- Reject duplicated copies of context indices, primitive maps, or schema encoders.
- Track API consumers; a “small” shared change that breaks four frontends is an architecture event.

## 18. Critical path

The critical path is:

```text
baseline
→ compile_from_cps
→ deterministic/source-map contract
→ spending + minting context views
→ interval + Value + schema locks
→ C01/C02/C03 reference corpus
→ one vertical slice per frontend
→ tooling/artifact integration
→ assurance preview
```

Not on the critical path:

- broad syntax completeness;
- Midnight support;
- generic Blaster reuse;
- sophisticated Karda fusion;
- CardaLog unrestricted recursion;
- multi-package online registry;
- a browser playground.

These may be explored, but cannot block the evidence needed to validate the family premise.

## 19. High-leverage spikes before major commitment

### Spike S1 — backend service extraction — M/R2

Prove C00 through library, CLI, batch, LSP with identical hashes/outcomes.

### Spike S2 — schema lock round trip — M/R3

Declare one datum/redeemer schema independently in PasCard and AdaBasic, resolve to shared schema, emit identical Data/blueprint locks, and execute C01.

### Spike S3 — CardaLog relational lowering — M/R3

Implement a tiny nonrecursive threshold relation with an interpreter and CPS lowering. Measure whether generated code remains predictable and source maps useful.

### Spike S4 — Karda sparse payout — L/R3

Implement a bounded payout grouping over sparse `Value`. Compare direct ArrayCore interpretation, audit-normal form, and CPS execution/cost.

### Spike S5 — source-map abstraction — M/R3

Compile nested rules/reductions from all four frontends and verify rejection attribution survives optimization.

### Spike S6 — purpose views — M/R3

Decode one fixture for all six Plutus V3 purposes through centralized helpers. Record unsupported/ambiguous live representation issues before syntax promises are made.

### Spike S7 — generic verification obligation — M/R4

Represent one simple invariant independently of CABOL AST and connect it to compiled UPLC evidence. This is research; failure should not block the compiler preview.

## 20. Programme milestones and gates

| Milestone | Evidence | Languages allowed to claim |
|---|---|---|
| M0 Baseline | tagged build/test/status snapshot | none new |
| M1 Backend service | C00 across all callers, CABOL green | experimental parsers only |
| M2 Kernel/ABI | C01–C03 models, schema/context tests | experimental vertical slices |
| M3 Vertical slices | one compiled canonical contract per frontend | “prototype” |
| M4 Semantic depth | ≥3 contracts, natural showcase, cost bounds | “developer preview” candidate |
| M5 Product tooling | CLI/LSP/artifacts/reproducibility | “developer preview” |
| M6 Assurance review | independent review, threat/cost/test evidence | release-candidate decision |

A project status page must use these definitions. “Parser complete” or “compiles examples” is not equivalent to a milestone.

## 21. Frontend stop/narrow criteria

A frontend should be paused, narrowed to off-chain use, or cancelled when one or more remain true after its vertical-slice review:

- its core examples are consistently clearer in an existing family language;
- it requires backend changes that are specific to surface convenience rather than semantics;
- its reference semantics cannot be made finite and predictable on chain;
- source maps cannot explain optimized failures adequately;
- maximum-bound costs are not viable;
- its intended users still require expertise equivalent to a lower-level language;
- maintenance would duplicate schema, tooling, and documentation without distinct value;
- the implementation team cannot state an admitted safe subset precisely.

Likely narrowing options:

- CardaLog as off-chain planner plus proof-witness validator subset;
- Karda as analysis/obligation DSL feeding PasCard/CABOL rather than independent general frontend;
- AdaBasic as teaching/generation layer with a smaller validator subset;
- PasCard as the primary new general audit-oriented frontend.

These are legitimate outcomes, not programme failure.

## 22. Documentation responsibilities during implementation

Every merged semantic feature updates:

- language reference;
- domain IR specification;
- lowering obligations;
- diagnostic catalogue;
- corpus vector or property;
- cost complexity statement;
- ADR/open-question status if applicable.

Generated API docs do not substitute for these documents. A feature with no user-visible semantic description is incomplete.

## 23. Senior review checkpoints

### Review A — after M0/M1 design, before backend merge

Questions:

- Is the selected branch safe?
- Does the backend API expose enough without freezing internals?
- Are deterministic state and validation gates correct?
- Is CABOL compatibility evidence sufficient?

### Review B — after kernel spikes

- Are purpose views and schemas faithful to the pinned ledger representation?
- Are interval/Value laws precise?
- Is the bound model implementable and auditable?
- Are malformed inputs classified correctly?

### Review C — after frontend vertical slices

- Does each language preserve its proposed mental model?
- Are domain IRs justified?
- Are generated costs and source maps acceptable?
- Which frontends advance, narrow, or stop?

### Review D — before preview

- Is the maintenance model credible?
- Are artifacts/reproducibility/security ready for external users?
- Are claims limited to demonstrated purposes/features?
- What independent audit is required?

## 24. Handoff package per implementation team

Each team receives:

1. this dossier;
2. the tagged CABOL baseline and exact integration branch;
3. backend and kernel API docs plus executable C00–C03 examples;
4. language-specific plan;
5. workstream issue list with acceptance tests;
6. forbidden-dependency rules;
7. diagnostic/source-map conventions;
8. cost and bound policy;
9. code ownership/review contacts;
10. template for weekly evidence report.

The first team deliverable is a reviewed vertical-slice design note and executable spike, not a large grammar commit.

## 25. Weekly evidence report format

```text
Workstream:
Integration commit tested:
Capabilities exercised:
Completed acceptance tests:
New semantic decisions/ADRs:
Interface changes requested:
CABOL regressions:
Cross-language corpus status:
Cost changes:
Known unsoundness/blockers:
Next merge-sized deliverables:
```

Reports should link machine artifacts. Percent-complete estimates are discouraged because language breadth is not the primary measure.

## 26. Definition of programme completion

The initial programme is complete when:

- CABOL uses the extracted backend without regression;
- the shared kernel and ABI are versioned and independently tested;
- PasCard, AdaBasic, CardaLog, and Karda have each reached a documented advance/narrow/stop decision based on an executable vertical slice;
- every advancing frontend has at least three canonical contracts and one natural showcase;
- source maps, blueprints, manifests, cost reports, and deterministic builds work through public CLIs;
- cross-language semantic tests run in CI;
- security/version/release policy is in force;
- remaining Midnight and generic formal-verification work is explicitly separate;
- a senior engineering review has accepted the architecture or recorded blocking changes.
