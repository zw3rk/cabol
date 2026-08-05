# Initial Architecture Decision Register and Open Questions

## 1. How to use this register

This is a starting decision record for review. Status values:

- **Established:** already selected in prior discussions or compelled by the CABOL handoff, subject to correction by evidence.
- **Proposed:** recommended here; requires senior review or prototype confirmation.
- **Accepted:** approved and implemented with linked evidence.
- **Deferred:** intentionally postponed with a trigger for reconsideration.
- **Rejected:** considered and not selected, with rationale.
- **Superseded:** replaced by a later ADR.

Every accepted ADR should be moved into a repository `docs/adr/NNNN-...md` file with:

```text
status/date/owners
context
decision
alternatives
consequences
implementation evidence
revisit trigger
```

## 2. ADR summary

| ADR | Decision | Initial status |
|---|---|---|
| ADR-001 | Maintain a portfolio of distinct language mental models | Established |
| ADR-002 | Implement new frontends in OCaml 5 within the CABOL repository | Proposed/strong prior direction |
| ADR-003 | Use existing CPS as the backend semantic hinge | Established from handoff, pending service spike |
| ADR-004 | Do not share one universal source AST | Established |
| ADR-005 | Extract a stable `compile_from_cps` backend service before product release | Proposed |
| ADR-006 | New frontends avoid CABOL-shaped `TSelect` | Proposed |
| ADR-007 | Centralize Plutus V3 context/purpose decoding | Proposed |
| ADR-008 | Use purpose-typed context views | Established design direction |
| ADR-009 | Define one nominal Cardano semantic kernel | Established design direction |
| ADR-010 | Treat `Value` as sparse keyed multi-asset algebra | Established |
| ADR-011 | Model time as validity intervals, never trusted current time | Established |
| ADR-012 | Require explicit static/runtime bounds for on-chain collections | Established |
| ADR-013 | Use schema locks as public ABI authority | Proposed |
| ADR-014 | Preserve separate language-owned domain IRs | Established |
| ADR-015 | Provide separate first-class CLIs/LSPs over shared protocols | Proposed |
| ADR-016 | Keep compilation offline and locked by default | Proposed |
| ADR-017 | Make canonical Karda source ASCII; glyphs are presentation only | Established |
| ADR-018 | Give CardaLog finite Datalog/Mercury semantics, not general Prolog | Established |
| ADR-019 | Keep PasCard audit-first and independently parsed, not translated to CABOL | Established |
| ADR-020 | Keep AdaBasic strongly typed, nominal, structured, and bounded | Established |
| ADR-021 | Preserve CABOL compatibility rather than rewriting its frontend | Proposed |
| ADR-022 | Treat Midnight and Blaster as separate integration projects | Established from handoff |
| ADR-023 | Use reference models + domain interpreters + compiled execution | Proposed |
| ADR-024 | Require O0–O3 semantic differential and structural validation | Proposed/extends current practice |
| ADR-025 | Separate derivation explanations, witnesses, tests, and formal proofs | Established |
| ADR-026 | Version language, backend, target, ABI, and artifacts independently | Proposed |
| ADR-027 | Use deterministic per-compilation state | Proposed |
| ADR-028 | Resolve CABOL license metadata before external family release | Required open action |
| ADR-029 | Select integration base from live branch evidence, not `master` name | Required open action |
| ADR-030 | Apply advance/narrow/stop gates to each frontend | Proposed |

## 3. Detailed ADRs

## ADR-001 — distinct language mental models

**Status:** Established

### Context

The family exists because different policy problems are naturally understood as business procedures, structured specifications, approachable imperative rules, finite relations, or keyed array/table equations.

### Decision

Maintain:

> CABOL narrates; AdaBasic teaches; PasCard structures; CardaLog infers; Karda balances.

The languages are not cosmetic syntaxes over one source model.

### Consequences

- higher tooling/documentation maintenance;
- need for explicit portfolio/kill criteria;
- shared semantics must be carefully separated from language semantics;
- cross-language corpus compares behaviour rather than syntax.

### Revisit trigger

A vertical slice shows two languages produce no material user or semantic distinction.

## ADR-002 — OCaml implementation in CABOL repository

**Status:** Proposed with strong prior direction

### Decision

Implement frontends in OCaml 5/Dune alongside CABOL to reuse libraries, tests, Nix toolchain, source maps, LSP knowledge, and backend.

### Alternatives

- independent repositories/languages;
- translate source to CABOL;
- implement frontends in Haskell/Rust/TypeScript and call a backend process;
- extract backend into a language-neutral service first.

### Consequences

- one toolchain and easier direct CPS use;
- risk of monorepo coupling and package cycles;
- OCaml expertise required;
- independent release packaging still needed.

### Evidence required

One frontend vertical slice with clean public-module dependencies and acceptable Dune build isolation.

## ADR-003 — CPS as backend hinge

**Status:** Established from current repository analysis; validate by spike

### Decision

Each frontend lowers its typed/domain IR to `Cps_ast.program`; shared CPS validation/optimization and UPLC backend follow.

### Rationale

The handoff identifies CPS and UPLC libraries as reusable while CABOL AST/transform are surface-specific.

### Risks

- CPS may be too low-level for repeated structured encodings;
- domain-specific optimization opportunities can be lost too early;
- current APIs are not curated/productized.

### Evidence required

PasCard scalar, CardaLog aggregate, and Karda group/Value vertical slices through one backend service.

## ADR-004 — no universal source AST

**Status:** Established

### Decision

Each frontend owns a surface AST and typed/domain IR. Share kernel types/operations and lowering support, not one tree.

### Rejected alternative

A single Pascal-like typed AST with syntactic sugar from all languages.

### Rationale

It would erase CardaLog relations/modes and Karda shapes/keys before their analyses and optimizations.

## ADR-005 — stable backend service

**Status:** Proposed

### Decision

Extract `cabol.backend.compile_from_cps` and migrate CLI/batch/LSP callers.

### Required contract

- deterministic per-call state;
- CPS optimize/validate;
- UPLC codegen/pre/post validate/optimize;
- source maps/artifacts;
- evaluator/cost capability;
- no frontend-specific AST.

### Alternative

Copy 30–50 lines of orchestration into each frontend.

### Rejection rationale

Copied glue will drift in validation, counters, source maps, optimization, and artifacts.

## ADR-006 — no `TSelect` for new frontends

**Status:** Proposed

### Decision

New frontends generate primitive/list/map destructuring through shared helpers and pass empty language-neutral field info. They do not use CABOL-shaped `TSelect` initially.

### Consequence

Potentially more verbose CPS; `Cps_builder` must provide usable structured helpers.

### Revisit trigger

Multiple frontends need a typed language-neutral record-selection IR and can define it without importing CABOL AST.

## ADR-007 — centralized V3 decoding

**Status:** Proposed

### Decision

Raw ScriptContext constructor/list indices and purpose-specific synthetic extraction live in `cardano_v3`/kernel modules, not frontend lowerings.

### Evidence

Pinned fixtures for all six purposes.

## ADR-008 — purpose-typed context views

**Status:** Established design direction

### Decision

Spending, minting, certifying, rewarding, voting, and proposing validators receive distinct typed views. Invalid current-purpose operations are compile errors.

### Consequence

Some shared helpers become polymorphic over a common transaction view; source syntax must expose purpose clearly.

## ADR-009 — nominal Cardano kernel

**Status:** Established design direction

### Decision

Use distinct types for credentials, hashes, policy IDs, token names, output refs, times, lovelace, assets, values, and intervals.

### Rejected alternative

Represent ledger identifiers as untyped bytes and values as nested generic maps in every frontend.

## ADR-010 — sparse keyed `Value`

**Status:** Established

### Decision

`Value` is a canonical sparse map/vector keyed by `AssetId`, with explicit alignment and asset-wise operations.

### Rules

- no total scalar ordering;
- `covers` and exact equality are named;
- signed mint and nonnegative output contexts are distinguished;
- zero normalization is pinned.

## ADR-011 — interval semantics

**Status:** Established

### Decision

Expose validity interval predicates. Do not expose trusted wall-clock `CurrentTime`.

### Consequence

Examples and diagnostics use lower/upper bounds precisely.

## ADR-012 — bounded on-chain computation

**Status:** Established

### Decision

All on-chain loops, folds, joins, search, recursion/closure, tables, and witnesses require static or guarded explicit bounds and cost evidence.

### Rejected alternative

Rely on ledger budget failure as an implicit bound.

## ADR-013 — schema locks

**Status:** Proposed

### Decision

Canonical content-addressed schema locks govern public Data encoding across languages and off-chain code.

### Questions

- schema DSL/API shape;
- explicit versus derived tags;
- compatibility adapters;
- canonical map/set representation.

### Evidence required

Identical C01 locks/encodings from PasCard and AdaBasic plus consumer generation.

## ADR-014 — language-owned domain IRs

**Status:** Established

### Decision

- PasCard: PasCore
- AdaBasic: BasicCore
- CardaLog: RelCore
- Karda: ArrayCore

Each preserves analysis and audit structure until lowering.

### Open issue

PasCore and BasicCore may share internal libraries or a scalar sub-IR after prototypes, but not at the cost of language diagnostics or premature semantic coupling.

## ADR-015 — separate CLIs/LSPs

**Status:** Proposed

### Decision

Ship first-class language executables and servers with common command/artifact protocols.

### Alternative

One `cabol --language pascard` executable/server.

### Rationale

Separate identity, configuration, versioning, crash/log isolation, and editor registration; common libraries retain implementation reuse.

### Revisit trigger

Packaging overhead materially exceeds benefit and multiplexing can preserve identity/compatibility.

## ADR-016 — offline locked compilation

**Status:** Proposed

### Decision

Compile/check never access the network. Dependencies are local/content-addressed and lockfile-pinned. Fetch/update is an explicit separate action if introduced.

### Security benefit

Reproducibility, privacy, supply-chain clarity.

## ADR-017 — Karda canonical ASCII

**Status:** Established

### Decision

Canonical source uses restrained ASCII. APL glyphs may be an editor/rendering view only and do not affect source hash.

### Consequence

ASCII syntax must remain readable and not merely transliterate every glyph into punctuation.

## ADR-018 — finite CardaLog semantics

**Status:** Established

### Decision

Use typed finite relations, modes/determinism, stratified negation, explicit aggregates, and bounded closure/witnesses. Exclude cut, dynamic database, unrestricted metaprogramming, unsafe negation-as-failure, and unbounded term-generating recursion.

### Open question

Whether any recursive closure is admitted on chain in version 1 or only proof-witness validation.

## ADR-019 — independent PasCard frontend

**Status:** Established

### Decision

Parse/type/lower PasCard directly in OCaml. Do not translate PasCard source to CABOL or make CABOL syntax/AST its semantic definition.

### Consequence

Shared backend and kernel need productized APIs.

## ADR-020 — safe AdaBasic subset

**Status:** Established

### Decision

Retain recognizable BASIC constructs while enforcing explicit declarations, strong nominal typing, structured control, total validators, explicit conversions, and bounded computation. No `GOTO`, line-number control, dynamic typing, implicit variables, or unrestricted recursion.

## ADR-021 — preserve CABOL frontend

**Status:** Proposed

### Decision

Refactor backend/platform boundaries around CABOL without rewriting its parser/AST/type system as a prerequisite.

### Rationale

CABOL is the existing product and compatibility anchor; a rewrite multiplies risk.

### Revisit trigger

After platform stabilization, isolated CABOL debt can be addressed with its own compatibility plan.

## ADR-022 — Midnight and Blaster separate

**Status:** Established from handoff

### Decision

Do not promise new frontends automatic Midnight or Blaster support. Keep their active divergent branches/worktrees separate from initial Cardano frontend platform work.

### Consequence

Future integration needs explicit common IR/proof interfaces and merge strategy.

## ADR-023 — three semantic oracles

**Status:** Proposed

### Decision

For canonical contracts, compare independent reference model, frontend domain interpreter, and compiled execution.

### Risk

Shared kernel defects can affect both model and compiler; use simple independent formulations and targeted second implementations for critical algebra.

## ADR-024 — O0–O3 differential

**Status:** Proposed

### Decision

All release corpus programs must agree semantically at each optimization level; structural validation runs pre/post UPLC optimization on all public paths.

### Open issue

Normative error ordering and trace classification.

## ADR-025 — distinguish evidence classes

**Status:** Established

### Decision

Use precise terms:

- test result;
- derivation explanation;
- supplied witness validated on chain;
- generated proof obligation;
- compiled-UPLC theorem;
- source-level theorem.

Never call all of these “proof” without qualification.

## ADR-026 — multi-dimensional versioning

**Status:** Proposed

### Decision

Version language spec, frontend, family platform, backend API, target/layout, ABI profile/schema, standard library, artifact format, and optimizer implementation separately.

## ADR-027 — per-compilation deterministic state

**Status:** Proposed

### Decision

Eliminate or encapsulate global fresh-name/span state. Public backend is reentrant and output independent of prior compilation order.

## ADR-028 — license resolution

**Status:** Required open action

### Context

The handoff reports `dune-project` MIT versus organization default Apache-2.0.

### Decision required

Identify copyright holders/contributions, select actual project license, normalize headers/metadata, and assess compatibility of all shipped dependencies before external distribution.

## ADR-029 — integration base from evidence

**Status:** Required open action

### Decision

Rerun live branch/worktree topology, select/tag an integration base, and record exact commit. Do not start from stale `master` or assume the snapshot branch remains current.

## ADR-030 — advance/narrow/stop gates

**Status:** Proposed

### Decision

After vertical slices, each new frontend receives an explicit portfolio verdict based on differentiation, safety, cost, tooling, and maintenance evidence.

### Consequence

The programme may legitimately ship fewer than four new general-purpose frontends.

## 4. Open questions by domain

## 4.1 Repository and programme

| ID | Question | Why it matters | Evidence/owner |
|---|---|---|---|
| OQ-R01 | What is the current authoritative Cardano integration tip? | all work depends on correct baseline | rerun git topology; repository owner |
| OQ-R02 | Are there private remotes or unpushed commits not visible in the handoff clone? | reproducibility and loss risk | repository owner audit |
| OQ-R03 | Which test lanes can run without private `pluc`? | CI accessibility | platform/assurance spike |
| OQ-R04 | What project license is intended? | external release blocker | legal/project owner |
| OQ-R05 | What staffing can maintain five language products? | portfolio viability | programme owner |
| OQ-R06 | Is one pilot frontend required before four teams lower to CPS? | integration risk | senior review |

## 4.2 Backend and CPS

| ID | Question | Prototype/evidence |
|---|---|---|
| OQ-B01 | Can all caller paths use one backend service without output drift? | S1 C00/CABOL migration |
| OQ-B02 | Should CPS receive typed metadata or remain untyped plus frontend guarantees? | PasCard/CardaLog/Karda slices |
| OQ-B03 | Is a small common scalar IR needed? | compare PasCore/BasicCore lowering duplication |
| OQ-B04 | Should an in-tree CPS evaluator be implemented? | cost of mismatch debugging versus effort |
| OQ-B05 | Should an in-tree UPLC CEK be implemented or imported? | evaluator independence/licensing/semantic fidelity review |
| OQ-B06 | How are source spans represented after CSE/hoisting? | S5 source-map spike |
| OQ-B07 | Can global counters be fully removed without large CABOL churn? | backend extraction implementation |
| OQ-B08 | What public primitive set is stable for frontends? | inventory current primops and language needs |
| OQ-B09 | Is UPLC textual output sufficient, or must flat serialization be first-class? | deployment UX review |
| OQ-B10 | What error ordering is normative across optimizations? | failing-require differential tests |

## 4.3 Cardano kernel and target

| ID | Question | Prototype/evidence |
|---|---|---|
| OQ-K01 | Exact Plutus V3 layouts for all six purposes in pinned dependencies? | S6 raw fixture/decode |
| OQ-K02 | How should context collection bounds be selected and versioned? | protocol/tooling study + cost tests |
| OQ-K03 | What is canonical `Value` zero normalization? | kernel law and encoding tests |
| OQ-K04 | Are output `Value`s enforced nonnegative in host types or validators? | ledger model review |
| OQ-K05 | Exact semantics of `value_paid_to` and credential matching? | C04/C05 reference review |
| OQ-K06 | Inline datum versus datum hash support policy? | C06 and API design |
| OQ-K07 | How are reference scripts/inputs exposed? | purpose/context design |
| OQ-K08 | Which cryptographic builtins are safe/high-level enough to expose initially? | primop/security/cost audit |
| OQ-K09 | How are protocol/cost-model upgrades represented in manifests? | target version policy |
| OQ-K10 | Should context decode be one shared CPS preamble or demand-driven per frontend? | code-size/cost benchmark |

## 4.4 ABI and modules

| ID | Question | Prototype/evidence |
|---|---|---|
| OQ-A01 | One shared schema syntax/model or adapters from each frontend? | S2 schema lock spike |
| OQ-A02 | Explicit constructor tags required for all public types? | migration/usability review |
| OQ-A03 | Canonical set/map encoding and duplicate rejection? | C02/malformed Data tests |
| OQ-A04 | How are generic/bounded collection schemas represented? | blueprint compatibility test |
| OQ-A05 | Can schemas be imported across languages directly? | family workspace prototype |
| OQ-A06 | Package registry ever needed, or local/content-addressed enough? | product demand after preview |
| OQ-A07 | How are off-chain bindings generated and versioned? | one TypeScript/Java/Haskell consumer spike |
| OQ-A08 | Can a schema remain ABI-stable while source type names differ? | lock logical identity decision |

## 4.5 PasCard

| ID | Question | Evidence |
|---|---|---|
| OQ-P01 | Case sensitivity policy? | grammar/user study |
| OQ-P02 | Procedures in v1 or pure functions only? | audit/readability prototype |
| OQ-P03 | Any admitted recursion? | cost and need analysis |
| OQ-P04 | `begin/end` versus more Cardano-specific validator sections? | examples/reviewer study |
| OQ-P05 | Method-like syntax for ledger types? | partiality/cost clarity review |
| OQ-P06 | Generic types needed in v1? | corpus implementation pressure |
| OQ-P07 | Exception/result syntax? | invalid lookup/decode examples |
| OQ-P08 | Module/interface split inspired by Pascal units? | package ergonomics prototype |
| OQ-P09 | Can PasCore and BasicCore share a library? | lowering duplication measurement |
| OQ-P10 | Is PasCard the primary new general frontend? | vertical-slice portfolio review |

## 4.6 AdaBasic

| ID | Question | Evidence |
|---|---|---|
| OQ-BAS01 | Canonical extension `.adab` or `.adabasic`? | ecosystem/editor collision check |
| OQ-BAS02 | Are functions/subroutines admitted in v1? | C02/C04 readability |
| OQ-BAS03 | Should `LET` be optional or absent? | syntax study; no implicit declarations |
| OQ-BAS04 | What does `DIM` add beyond typed `VAR`? | target-user feedback |
| OQ-BAS05 | How plain-English should standard vocabulary be? | Cardano concept accuracy study |
| OQ-BAS06 | Is `ACCEPT` required explicitly or can successful end imply accept? | totality/audit review; recommended explicit |
| OQ-BAS07 | How much educational explanation belongs in compiler versus docs? | user testing |
| OQ-BAS08 | Production language or teaching/generation profile? | vertical-slice comprehension/cost review |

## 4.7 CardaLog

| ID | Question | Evidence |
|---|---|---|
| OQ-C01 | Set semantics default for every predicate? | C02/C13 duplicate tests |
| OQ-C02 | Syntax for modes/determinism? | parser and user study |
| OQ-C03 | On-chain recursion in v1? | C13 search versus witness cost |
| OQ-C04 | Which aggregates are admitted? | RelCore/interpreter/cost matrix |
| OQ-C05 | How are relation indexes selected and reported? | planner spike |
| OQ-C06 | Is clause order entirely nonsemantic, including diagnostics? | interpreter/lowering tests |
| OQ-C07 | How are proof explanations bounded/serialized? | C13 derivation artifact |
| OQ-C08 | Off-chain planner package boundary? | CLI/module design |
| OQ-C09 | Can facts be streamed/demand-decoded from context rather than materialized? | cost spike |
| OQ-C10 | How are deterministic predicates checked with aggregates/negation? | static analysis prototype |
| OQ-C11 | Name `CardaLog` final? | trademark/domain/ecosystem check |

## 4.8 Karda

| ID | Question | Evidence |
|---|---|---|
| OQ-KAR01 | Final ASCII syntax and precedence? | C05/C12 formatter prototype |
| OQ-KAR02 | Named axes mandatory for rank > 1? | audit and type-system study |
| OQ-KAR03 | One array/table model or explicit separate types? | ArrayCore prototype |
| OQ-KAR04 | Duplicate keyed-table policy? | C05 group/join tests |
| OQ-KAR05 | Missing values as `Option`, sentinel, or prohibited? | lookup/join examples |
| OQ-KAR06 | Which joins in v1? | bound/cost analysis |
| OQ-KAR07 | Are scans needed on chain? | natural-contract inventory |
| OQ-KAR08 | Rank polymorphism or only first-order bounded shapes? | implementation complexity spike |
| OQ-KAR09 | How is audit-normal form stabilized/versioned? | source-map/review prototype |
| OQ-KAR10 | Full language or domain obligation DSL? | vertical-slice portfolio review |
| OQ-KAR11 | Name `Karda` final and collision-free? | ecosystem/trademark check |

## 4.9 Testing, proof, and cost

| ID | Question | Evidence |
|---|---|---|
| OQ-T01 | Is the reference model independent enough from shared kernel? | second implementation for interval/Value |
| OQ-T02 | Which outcomes/error codes are normative? | optimization differential review |
| OQ-T03 | Which evaluator is public/reproducible if `pluc` remains private? | evaluator survey/implementation decision |
| OQ-T04 | How are protocol cost model updates baselined? | manifest/cost schema prototype |
| OQ-T05 | What formal property IR is useful and tractable? | S7 single invariant |
| OQ-T06 | Can Blaster’s compiled-UPLC core be separated from CABOL AST? | code review/prototype |
| OQ-T07 | What source-map coverage metric is meaningful? | audit fixture experiment |
| OQ-T08 | How many generated vectors are needed per release versus nightly? | CI runtime data |
| OQ-T09 | Which adversarial fixtures are safe/public to ship? | security review |

## 4.10 Tooling and distribution

| ID | Question | Evidence |
|---|---|---|
| OQ-U01 | Separate LSP binaries or multiplexed server? | packaging/resource measurement |
| OQ-U02 | File extensions and editor registry collisions? | ecosystem check |
| OQ-U03 | One workspace manifest adequate for all languages? | family example workspace |
| OQ-U04 | Flat UPLC serialization path and dependencies? | deployment spike |
| OQ-U05 | Which off-chain scenario format should be canonical? | C01–C05 simulation UX |
| OQ-U06 | Browser/WASM compiler feasibility? | deferred post-preview spike |
| OQ-U07 | What artifact portions are stable public schemas? | reviewer/tool consumer feedback |
| OQ-U08 | How are compiler binaries and editor extensions version-coupled? | release channel design |

## 5. Decision priority

### Must decide before M0 completes

- OQ-R01 authoritative integration base;
- OQ-R02 remote/unpushed state;
- OQ-R04 license owner/process;
- OQ-R05 staffing/ownership;
- core CI capability classification.

### Must decide before M1 API freeze

- OQ-B01 caller unification;
- OQ-B02 CPS metadata boundary;
- OQ-B06 source-map representation;
- OQ-B07 deterministic state;
- OQ-B08 primitive/public builder surface;
- normative error outcome classes.

### Must decide before M2 kernel freeze

- OQ-K01 purpose layouts;
- OQ-K02 bounds policy;
- OQ-K03/K04 `Value` normalization/domain;
- OQ-K05 payment/credential semantics;
- OQ-A01/A02/A03 schema/tag/collection policy.

### Decide from vertical slices

- PasCard/AdaBasic shared scalar internals;
- CardaLog on-chain recursion and planner split;
- Karda full language versus obligation DSL;
- separate versus multiplexed LSP;
- which frontends advance.

### Defer until post-preview unless required by evidence

- Midnight support for new languages;
- broad generic formal proof system;
- online package registry;
- browser playground;
- advanced Karda rank polymorphism/scans;
- broad CardaLog recursive search.

## 6. Decision quality requirements

A decision is ready for acceptance when it includes:

- the user/security/compiler problem;
- at least two credible alternatives;
- executable prototype or repository evidence for high-risk choices;
- impact on CABOL;
- impact on each frontend;
- cost/resource and source-map implications;
- compatibility/version consequences;
- owner and implementation gate;
- conditions that would cause reconsideration.

A preference for a familiar language feature is not sufficient evidence for an on-chain semantic decision.
