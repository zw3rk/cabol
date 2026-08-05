# Plan: Cardano Language Family Programme (from Engineering Dossier)

**Status:** FINAL — multi-model consensus (Opus YES ×3, Qwen proceed-with-conditions, Codex YES). Ready for human approval to execute M0.  
**Source package:** imported under `lode/language-family/dossier/` (from `cardano-language-family-engineering-dossier.zip`)  
**Host repo:** `/Users/angerman/Projects/zw3rk/cabol`  
**Primary target:** Cardano Plutus V3 / UPLC 1.1.0  
**Implementation host:** OCaml 5 + Dune + Nix, extending CABOL monorepo  
**Plan version:** v5.1 (Codex cost + ADR-036 channel closed)

**Review log:** §15; compact summary in `REVIEW-LOG.md`  

---

## 0. Executive summary

Build a **shared assurance-oriented compiler platform** that hosts five purpose-built on-chain language views:

| Language | Slogan | Mental model | First product role |
|----------|--------|--------------|--------------------|
| **CABOL** | narrates | COBOL divisions, records, procedures | Compatibility anchor; existing Cardano corpus |
| **PasCard** | structures | Pascal-like typed, audit-first validators | **Sole product-track frontend through M4** |
| **AdaBasic** | teaches | Safe BASIC-shaped bounded policies | Prototype + teaching track; advance only if distinct value at M3 gate |
| **CardaLog** | infers | Finite relations, modes, proof-labelled derivations | Prototype domain IR early; product maturity gated |
| **Karda** | balances | Keyed arrays/tables, Value as sparse vectors | Prototype ArrayCore early; product maturity gated |

These are **siblings, not syntax themes**. They share a Cardano semantic kernel, ABI, CPS→UPLC backend, artifacts, costing, and test harness—not one universal source AST.

**Critical first product is not a new language.** It is a deterministic backend service:

```ocaml
type compile_outcome = {
  artifacts   : Backend_artifacts.t option;
  diagnostics : Diagnostic.t list;  (* always populated; warnings on success *)
}

val compile_from_cps :
  Backend_config.t -> Backend_input.t -> compile_outcome
```

**Invariant (property-tested in BE-006):** `artifacts = None` iff diagnostics contain ≥1 `Error`-severity entry; artifacts are never partial; diagnostic order is a pure function of input. Severity promotion / `-Werror` happens **outside** `compile_from_cps` (CLI/LSP policy), so the invariant is over raw backend severities.

Costing and evaluation are **separate** services over `Backend_artifacts.t` (never inside `compile_from_cps`).

Plus: language-neutral Cardano semantic kernel; in-tree reference UPLC evaluator (correctness TCB); CABOL under an explicit compatibility standard (ADR-032).

**Product claim through M4:** CABOL + PasCard. Other frontends may run vertical slices and domain IR prototypes without equal product maturity labels.

**Programme succeeds only if:**
1. CABOL corpus meets **ADR-032** compatibility standard (byte-identical default)  
2. ≥1 new frontend emits useful auditable contracts without backend cloning  
3. Cross-language contracts **agree** per **ADR-036** (accept/reject + rejection category) under generated ScriptContexts, using in-tree evaluator (pluc optional for costs)  
4. ABI encodings + artifacts are locked and reproducible  
5. Each advanced language beats “just use Aiken/Plinth/Pebble/Scalus” for its audience  
6. Maintenance cost stays below portfolio value  
7. Compilation is deterministic and independently reproducible (in-process + cross-env)

Kill/narrow criteria apply per language (dossier §02, ADR-030) at **scheduled M3 and M4 exit gates**.

---

## 1. Provenance and repository constraints

### 1.1 Dossier claims as snapshot facts (re-verify at M0)

- Active Cardano line was `audit/2026-06-17-findings` (far ahead of stale `master`)  
- Midnight field-vector is a **divergent** parallel line; do not mix dirty worktrees  
- Reusable: `cabol.cps` + `cabol.uplc` (opt, validate, print, mostly source maps)  
- Not reusable: CABOL preprocessor/parser/hierarchy/AST/validator/transform; Midnight; Blaster-as-is  
- No stable `compile_from_cps`; glue duplicated in `cabol.ml`, `batch_compile.ml`, `compile_helper.ml`  
- `cabol.common` mixes neutral `loc`/opt/plutus_v3 with full CABOL AST  
- `TSelect` needs CABOL field analysis — new frontends avoid it (**enforced by Backend_input**, ADR-039)  
- V3 preamble buried in CABOL transform  
- Global name counters need per-compilation state  
- Evaluation/costing historically via external private **pluc** — plan adds in-tree reference evaluator  
- Living handoff: `lode/SUBSTRATE_OVERVIEW.md`  

### 1.2 Established design decisions

- Distinct mental models (ADR-001); OCaml monorepo (ADR-002); CPS hinge (ADR-003); no universal source AST (ADR-004)  
- Purpose-typed views; interval time; sparse Value; bounded collections  
- CardaLog = finite Datalog/Mercury; Karda ASCII-canonical  
- Midnight + Blaster separate (ADR-022); Cardano UPLC V3 first  

### 1.3 Required open actions before external release / M0–M2

| Item | When |
|------|------|
| ADR-028 license (freeze Apache-2.0 headers now pending resolution) | M0 |
| ADR-029 integration base + **merge-back policy** for family line | M0 |
| ADR-032 CABOL compatibility standard | Before BE-007 |
| ADR-033 execution oracle (in-tree required; pluc costing-only) | M1 entry |
| ADR-038 ABI identity (schema vs script hash) | **M2 entry** |
| pluc capability policy written | M0 |

---

## 2. Architecture (target)

```text
Language products: CABOL | PasCard | AdaBasic | CardaLog | Karda
        │
        ▼ language-owned: lexer → AST → typed AST → domain IR
        │   CabolIR | PasCore | BasicCore | RelCore | ArrayCore
        ▼
Shared Cardano Semantic Kernel
  types, schemas, purposes, interval/Value, context views, bounds, diagnostics, ABI locks
        │
        ▼
Shared lowering support
  Cps_builder, name supply, spans, primops, bounded folds, V3 entry wrapper
        │
        ▼
cabol.backend.compile_from_cps   ← pure deterministic compile (no pluc)
  CPS IR/opt/validate → UPLC codegen/opt/validate → print → maps/artifacts
        │
        ├──► Costing.evaluate (optional; pluc or future cost tools)
        └──► Eval_reference.run (in-tree; required for semantic gates)
        │
External optional: pluc costs; later generic verification; CABOL Blaster/Midnight isolated
```

### 2.1 Packages (provisional)

**Foundation:** `cabol.loc`, `cabol.diagnostic`, `cabol.name_supply`, `cabol.optimization_level`, `cabol.cardano_types`, `cabol.cardano_schema`, `cabol.cardano_semantics`, `cabol.cardano_v3`, `cabol.abi`, `cabol.artifact`, `cabol.costing`, `cabol.eval_reference`

**Backend:** `cabol.cps` / `cabol.uplc` (curated) + `cabol.cps_builder`, `cabol.backend`, `cabol.backend_testing` (includes `Backend.Mock` same `.mli`)

**Frontends:** per-language `*.syntax` / `*.typing` / `*.core` / `*.lowering` / `*.cli` / `*.lsp`

### 2.2 Stable backend contract (`compile_from_cps`)

**Effect boundary:** no external process, no costing, no evaluation inside this function.

Sequence:

0. Assert per-compilation state isolation (no leaked module-level mutable state)  
1. Create deterministic name supply / span state for this call  
2. Validate frontend metadata (language_id, versions, purpose, schemas)  
3. Admit CPS subset: **field strategy** is `No_fields | Cabol_fields of …`  
   - `No_fields`: any `TSelect` → hard fail diagnostic **`BE-E010`** (negative fixture in BE-006)  
   - New frontends always use `No_fields` (ADR-039)  
4. CPS optimize at level  
5. CPS well-formedness (defence-in-depth; `Cps_builder` aims for WF-by-construction)  
6. UPLC codegen (version 1.1.0)  
7. Structural validate pre-opt  
8. UPLC optimize  
9. Structural validate post-opt  
10. Print / serialize  
11. Source maps if requested (format version + trust-boundary note)  
12. Artifact manifest (extensible for language-specific classes — ADR-037)

**Separate services:**

```ocaml
val evaluate_reference : Backend_artifacts.t -> Script_context.t list -> Eval_report.t
val evaluate_costs : ?pluc:Pluc.t -> Backend_artifacts.t -> [ `Unavailable | `Failed of Diagnostic.t list | `Ok of Cost_report.t ]
```

### 2.3 CABOL compatibility standard (ADR-032) — **blocking definition**

**Default gate for backend migrations (BE-007 and later) — compatibility classes (Qwen):**

| Class | Meaning | Approvers |
|-------|---------|-----------|
| **A (default)** | Byte-identical UPLC **and** normalized source maps at O0–O3 for pin corpus | automatic if green |
| **B** | **Observationally equivalent** on the pinned conformance suite (BE-009 accept/reject + ADR-036 category); cost delta **must stay within** recorded envelope | W4+W10 |
| **C** | Diagnostic/map-only change; UPLC bytes unchanged | W4+W9 |

**BE-007 migration itself requires Class A** unless W4+W10 sign a *named, per-example* exception. Class B is not a laundering path for migration failures.
Any non-A deviation requires recorded justification + diagnostic golden delta if any.

Also preserve a **diagnostic-text golden set** (error quality is a project value).

**Corpus pin:** ADR-032 applies to the corpus frozen at tag `family-baseline-0` (M0.3 hashes); O-levels O0–O3; source-map format version recorded. Byte-identical maps require a declared **normalization** (strip absolute paths, timestamps, host/toolchain strings; stable entry order). Examples added after the pin enter a separate non-gating set until W4 promotes them.

“CABOL green” / “behaviourally compatible” in this plan **means ADR-032**, not a weaker hand-wave.

### 2.4 Explicit non-goals (v1)

- Translate other languages → CABOL source  
- Shared CABOL Midnight for new frontends  
- Source-level formal proofs before shared verification IR  
- Costing or evaluation inside `compile_from_cps`  
- Full off-chain app framework  
- Unbounded recursion/search, network package resolution, nondeterministic compile  
- Universal Karda ArrayCore as family core without evidence  
- Equal product maturity for all five languages at M3  

---

## 3. Workstreams and ownership

| ID | Workstream | Owns | Must not unilaterally own |
|----|------------|------|---------------------------|
| W0 | Programme / repo | baseline, branch policy, **merge-back**, CI, license freeze, CODEOWNERS, headcount assumptions | language semantics |
| W1 | Backend platform | `compile_from_cps`, Cps_builder, curated .mli, Mock, determinism harness, ref evaluator | frontend type rules |
| W2 | Cardano kernel/ABI | types, schemas, V3 views, interval/Value, rejection taxonomy | syntax |
| W3 | Corpus / harness | reference models, vectors, differential tests, ADR-036 conformance | silent one-compiler “fixes” |
| W4 | CABOL compat | regression under ADR-032, migrate to shared services | redesign CABOL surface |
| W5 | PasCard | full frontend vertical (product track) | backend internals |
| W6 | AdaBasic | frontend + explain diagnostics | backend internals |
| W7 | CardaLog | RelCore, modes, planner/witness | Prolog VM in CPS |
| W8 | Karda | ArrayCore, shape/key, audit-normal | private Value semantics |
| W9 | Tooling | CLI protocol, LSP foundation, packaging, diagnostic envelope | redefine diagnostics alone |
| W10 | Assurance | cost gates, security, release review, **ledger/Plutus era tracking**, cost-model version tracking | substitute tests for ownership |

Shared-interface changes require **W1 + W2 + one consuming frontend** approval.

**Staffing assumption (plan honesty):** unless product owners state otherwise, assume a **small team (2–4 engineers)** serializing FE work after M1: product track = PasCard only; CardaLog/Karda domain IR prototypes may time-slice; AdaBasic after PasCard scalar path exists. Parallelism in diagrams is **capability**, not guaranteed headcount.

---

## 4. Phased delivery (M0–M6)

Effort: XS/S/M/L/XL. Risk: R1–R4.

### M0 — Trustworthy baseline

| Task | Class | Notes |
|------|-------|-------|
| M0.1 Select integration base | S/R2 | Live topology; tag `family-baseline-0`; not `master` by name |
| M0.2 Re-run tests | M/R2 | build/test/compile-examples/opt-diff/o3 + pluc if any; skip ≠ pass |
| M0.3 Preserve artefacts | S/R1 | golden hashes, maps, CIP-57/171, CLI/LSP, **cost envelopes**, **diagnostic-text goldens** |
| M0.4 Policy blockers | S/R2 | license headers freeze Apache-2.0 pending ADR-028; remote/protected branch; **merge-back policy**; CODEOWNERS; pluc policy; headcount note |

**Exit:** tagged baseline; second-env repro; pass/fail/skip report; merge-back policy; no FE assumes Midnight/Blaster; M0 staff assumption recorded.

**Also start at M0 exit (parallel with M1):** KERN-001 nominal types sketch; KERN-003 spike design; harness-v0 fixture format + C00/C01 reference models (not full differential).

### M1 — Productize CPS→UPLC backend (critical path)

| ID | Task | Class |
|----|------|-------|
| BE-001 | Diff orchestration: cabol.ml / batch / LSP / run | S/R2 |
| BE-002 | Backend_config + Backend_input (incl. field strategy ADT) | S/R2 |
| BE-003 | Implement `compile_from_cps` / `compile_outcome` | M/R2 |
| BE-004 | Curate public .mli surfaces | M/R2 |
| BE-005 | `Cps_builder` + design note: WF-by-construction; mandatory spans; **for `No_fields`, no `TSelect` constructor** (BE-E010 is defence-in-depth for hand-built/deserialized input) | M/R2 |
| BE-006 | Backend fixtures: C00, O0–O3, **BE-E010 TSelect rejection**, determinism pairs | M/R1 |
| BE-007 | Migrate CABOL CLI/batch/run/LSP under **ADR-032** | M/R3 |
| BE-008 | Split foundation packages **behind facade**; must not block BE-007 or FE work; incremental after API freeze | L/R3 |
| BE-009 | **In-tree reference UPLC evaluator** (slow, uncosted, correctness) | M/R2 |
| BE-009-CONF | **Hard conformance gate** (merge of prior BE-009a): primary oracle = **public Plutus/UPLC conformance suite**; optional pluc cross-check when available; builtins/Data/ScriptContext edge cases; negative cases; known-divergence log must be **empty for every semantic class exercised by C01–C06** before BE-009 gates any FE; write results as standalone reviewable artifact | M/R2 |
| BE-007-ROLLBACK | Keep pre-shared CABOL compile path behind flag until: accepted ADR-032 class (A, or approved B/C per policy) **and** N consecutive CI green releases (N default 2) **and** explicit W4 removal decision | S/R2 |
| BE-014 | **Publish + version backend contract at M1 exit** (ADR-031 approved, not draft): Backend_input, CPS schema version, compile_from_cps, artifact/diagnostic envelope versions, curated .mli. Label **stable** only after thin real PasCard CPS smoke + CABOL migration; CardaLog/Karda need not pre-freeze (ADR-031 additive evolution) | S/R1 |
| BE-010 | **Determinism harness**: same input×2; two inputs both orders; interleaved; compares UPLC bytes, source-map bytes, diagnostic sequence; **CI every commit from M1** | S/R1 |
| BE-011 | **`Backend.Mock`** same package/`.mli` as real backend | S/R1 |
| BE-012 | Diagnostic envelope + typed language-specific payload hook (ADR-034) | S/R2 |
| BE-013 | Extensible artifact manifest (ADR-037); source-map format version note | S/R2 |

**Exit:** C00 via library+CLI+batch+LSP; ADR-032 green (Class A unless named exceptions); no FE imports uncurated codegen; BE-010 green; non-fatal diagnostics on success path; BE-009 available; BE-014 complete + ADR-031 **approved/versioned** (published contract); BE-009-CONF results artifact produced (pass bar may complete early M2 if vectors incomplete, but **must pass before any M3 semantic exit**).

### M2 — Shared Cardano semantic kernel + ABI

**Entry condition:** Prefer ADR-038 resolved at **M1 exit** (Qwen). Else default: schema-content hash identity; script hash in manifest but **not** identity-bearing; all identity fields marked **provisional** until ADR-038 final. Reversal before M5 requires ADR-031.

### M2a — MVP kernel for PasCard/CABOL (unblocks M3)

| ID | Task |
|----|------|
| KERN-001 | Nominal host types (no accidental aliases) |
| KERN-002a | Spending purpose view fully; other purposes stubs |
| KERN-003 | Extract V3 decoder/wrapper; pin fixtures (S3) |
| KERN-004 | Named interval predicates needed by C01 |
| KERN-005 | Sparse Value algebra (covers, normalize, …) |
| KERN-006 | Address/credential extraction for C01/C02 |
| KERN-007a | Schema declaration stub (locks provisional if ADR-038 open) |
| KERN-009a | Rejection taxonomy subset used by C01–C03 |
| KERN-008a | **Minimal static-bound declaration** for collection types used by C01 (so M3 “visible bounds” is not vacuous) |

**M2a exit:** C01 path green for PasCard+CABOL; no FE duplicates raw V3 indices; M2a unblocks **frontend implementation**, not unqualified M3 semantic exit.

### M2b — Full kernel (parallel / after M3 start)

| ID | Task |
|----|------|
| KERN-002b | Remaining purpose views as needed by C06+ |
| KERN-007b | Schema locks identity-bearing per ADR-038 |
| KERN-008 | Bound policy v1: static + param only |
| KERN-009b | Full rejection taxonomy |
| KERN-010 | Rejection-taxonomy conformance suite (ADR-036 executable) |

**M2b exit:** C01–C03 full; schema lock RT; ADR-036 suite CI-enforceable.

**Kernel start note:** KERN-001/003/005 may begin at M0 exit parallel to M1 so M2 is not a pure long pole.

### M3 — Frontend vertical slices

Merge needs M1 + relevant M2 pieces. Parsers/interpreters may use `Backend.Mock` earlier.

| FE | Track | Min features | Showcase |
|----|-------|--------------|----------|
| PasCard | **product** | module/validator, records, redeemer variant, require, spending | C01; also **≥1 non-Spending** (e.g. C06 mint) |
| AdaBasic | prototype→gate | TYPE/ENUM/DIM, SELECT CASE, REQUIRE, no implicits | C01 + early `explain` |
| CardaLog | prototype | typed facts, nonrecursive Horn, one mode, det/set | C01/C02; rel interpreter first |
| Karda | prototype | tables, map/filter/group/reduce, sparse Value | C05 reduced or C02; ArrayCore interpreter first |
| CABOL | product (compat) | consume backend service | ADR-032 |

**Exit per advancing FE:** e2e observational agreement via **BE-009 only after BE-009-CONF pass** (and pluc if available); no codegen glue copy; source maps; malformed ≠ reject; artifact versions; stable formatter; visible bounds (static bound decls from KERN-008a). Accept/reject agreement required; **rejection-category agreement** required only where KERN-010 suite for that fixture is live (else deferred, documented).

**Predecessor of any M3 semantic exit:** `BE-009-CONF` (+ applicable KERN-010 rows).

**M3 portfolio gate (ADR-030, scheduled):** AdaBasic/CardaLog/Karda may deepen as **prototypes only** through M4; they **cannot acquire product-track status before the M4 exit decision**. Require named owner, capacity, and timebox for every prototype. Pre-written narrow options:
- AdaBasic → teaching dialect / docs generator over PasCore  
- CardaLog → off-chain planner + on-chain witness checker only  
- Karda → library of ArrayCore ops embedded in PasCard, not full language  

### M4 — Language semantic depth (product = PasCard + CABOL unless gate advanced others)

- PasCard: C01→C02→C03→C06→ purposes; bounded collections; schema locks; audit-normal  
- AdaBasic (if advanced): FOR EACH; C02/C04; beginner diagnostics  
- CardaLog (if advanced): modes; aggregates; stratified negation; proof artifacts; witness recheck  
- Karda (if advanced): axes; grouping; fusion; C05/C12; scans after cost proof  
- CABOL: family fixtures C01–C06 without changing existing examples  

**M4 portfolio gate:** re-evaluate product claims; book independent reviewers if heading to M6.

### M5 — Product tooling / artifacts

Common CLI protocol + per-language executables; formatters; machine diagnostics; artifact dir; CIP-57; CIP-171; editor source-map view; cost capability negotiation; lockfiles; corpus/equivalence command; reproducible bundle (reproducibility also checked continuously from M0 pins).

### M6 — Assurance and senior review preview

Per-language evidence package (10 items from dossier). Programme-level: CABOL ADR-032 delta, backend API stability (ADR-031), SBOM/license, deterministic build, purpose matrix, ADR list, maintenance-cost assessment.

Independent reviewers identified at **M3**, engaged by M6 (not discovered at M6).

---

## 5. Cross-language corpus (W3)

| ID | Theme | Notes |
|----|-------|-------|
| C00 | Always-accept/reject hand CPS | Backend-only; **M1 / harness-v0** |
| C01 | Vesting/refund | All participating languages |
| C02 | Multi-sig threshold | |
| C03 | Schema + purpose | |
| C04 | Teaching policy | AdaBasic primary |
| C05 | Value conservation | Karda primary |
| C06 | One-shot mint | PasCard; exercises non-Spending |

**Harness layers:**
1. Independent reference model  
2. Domain interpreter (where applicable)  
3. Compiled UPLC via **BE-009 in-tree evaluator** (required for gates)  
4. Optional pluc for costs / secondary check  

Without pluc, layers 1–3 still define agreement. Without BE-009, **no semantic e2e gate** may pass.

**“Agree” (ADR-036):** same accept/reject outcome on the shared vector set; same rejection **category** when the fixture’s KERN-010 row is live.

**Category observation channel** (required in KERN-010 design note before suite lands): test-only instrumentation **or** an off-chain classifier over evaluation traces — **must not alter production UPLC semantics or costs**. Suite requires: independently generated ScriptContexts, canonical Data fixtures, positive/reject/malformed cases, expected categories, deterministic seed/replay, structured legitimate-divergence fields. Class B migrations are **observational** equivalence on this suite, not unrestricted semantic equivalence.

---

## 6. Testing, verification, costing

1. Unit: parsers, type checkers, domain IR interpreters  
2. Backend: CPS fixtures, structural gates, O0–O3 differential  
3. **Property-based well-formed random CPS × O0–O3 differential** (independent of contract corpus)  
4. Cross-language semantic vectors (ADR-036)  
5. Golden UPLC/source-map + diagnostic goldens (CABOL)  
6. Cost envelopes record **cost-model params hash** (ADR-035); invalidate on change  
7. Blaster/formal: out of v1 critical path  

**Product-track cost evidence (joint, binding):** every product-track release/example must have `evaluate_costs` result `` `Ok `` under a **pinned ledger era + cost-model hash** and pass a declared envelope; otherwise the artifact manifest **and** documentation must say `uncosted` and `not deployment-ready`. Result `` `Unavailable `` **blocks** deployment-ready status (same as missing evidence). `` `Failed `` is a hard test failure. 

---

## 7. Tooling / LSP / packaging

- Separate executables initially; shared libraries  
- Shared diagnostic JSON envelope with language-specific payload (from M1)  
- LSP patterns shared; not CABOL analysis  
- Versions: language / backend / target / ABI independent (ADR-026)  
- Offline, locked-by-default (ADR-016)  

---

## 8. Security, auditability, versioning

Threats: miscompilation, schema drift, nondeterminism, malicious source maps, supply-chain, evaluator/tool mismatch, **reference-evaluator error becoming silent family-wide semantics**, **Plutus era drift**, **cost-model drift**.

Controls: post-opt structural validation, ADR-032, schema locks, deterministic name supply, SBOM, release gates, BE-E010, era field in manifest (W10).

---

## 9. Sequencing

```text
M0 baseline (+ harness-v0 + KERN-001/003 design)
        │
        ▼
M1 backend extract + BE-009/010/011  ── parallel early KERN-001/003/005
        │
        ├── harness-v0 C00/C01
        │
        ▼
M2 kernel (ADR-038 entry) + harness-v1 differential
        │
        ▼
M3 verticals: PasCard product; others prototype
        │  M3 portfolio gate
        ▼
M4 depth (product track) ── M4 portfolio gate
        │
        ▼
M5 tooling → M6 assurance
```

---

## 10. Prototype spikes

| Spike | Purpose | Decision |
|-------|---------|----------|
| S1 | `compile_from_cps` + C00 library | M1 architecture |
| S2 | Hand CPS C01 vs CABOL under ADR-032 | **gates BE-007** |
| S3 | Extract V3 preamble helper → **KERN-003 deliverable** (not throwaway); depends S1 | kernel |
| S4 | CardaLog rel interpreter + join plan; **resolve witness placement** as exit | CLOG feasibility |
| S5 | Karda ArrayCore Value.covers/group; **if costs miss envelopes → Karda-as-library** is permitted outcome | KARD feasibility |
| S6a | Determinism multi-compile same language (M1 / BE-010) | name supply |
| S6b | Multi-language batch isolation (M3) | package split |

---

## 11. ADR table (working law + new)

| ADR | Status / action |
|-----|-----------------|
| 001,003,004,008–012,014,017–020,022,025 | Working law |
| 005,006,007,013,023,024,026,027 | Implement ASAP (as refined) |
| 028 | Freeze Apache-2.0 headers M0; resolve metadata |
| 029 | Integration base + merge-back M0 |
| 030 | Scheduled gates M3/M4 with pre-written narrow options |
| 015,021,002 | Validate with PasCard isolation |
| **031** | Backend API compat policy — M1 exit |
| **032** | CABOL byte-identical default — before BE-007 |
| **033** | In-tree evaluator TCB; pluc costing-only — M1 entry |
| **034** | Diagnostics on success path + payload — M1 entry |
| **035** | Cost-model hash in envelopes — M2 |
| **036** | Cross-language agreement definition — M2 |
| **037** | Extensible artifact manifest — M1 |
| **038** | ABI identity schema vs script hash — **provisional policy at M1 exit**; no identity-bearing lock/deploy claim until approved |
| **039** | Backend_input CPS subset; TSelect enforced — M1 entry |

---

## 12. Implementation readiness checklist

- [ ] Integration branch selected + tagged; Midnight not mixed  
- [ ] Merge-back policy recorded  
- [ ] Baseline test report with skip classification  
- [ ] License headers frozen under org default; ADR-028 owner  
- [ ] CODEOWNERS + shared-interface review rule  
- [ ] pluc policy written  
- [ ] ADR-032 written and approved  
- [ ] ADR-033 written; BE-009 scheduled  
- [ ] ADR-038 resolution plan for M2 entry  
- [ ] BE-010 determinism harness specified  
- [ ] Headcount assumption recorded  
- [ ] BE-001 orchestration matrix complete  
- [ ] W1/W2 owners named  
- [ ] C00/C01 fixtures as independent models (harness-v0)  
- [ ] Each FE has Backend.Mock against real `.mli`  
- [ ] Kill criteria + M3/M4 gates acknowledged  
- [ ] Independent reviewers provisionally identified  

---

## 13. Risk register

| Risk | Sev | Mitigation |
|------|-----|------------|
| Backend glue drift if FEs ship before extract | High | Product-ready gated on M1; Mock only for spikes |
| False sharing via premature universal IR | High | ADR-004; domain IRs first |
| Value/interval duplicated incorrectly | High | Kernel + differential tests |
| CardaLog becomes unbounded Prolog | High | Finite modes; interpreter first |
| Karda cost blowups / silent truncation | High | Bound policy; cost envelopes |
| CABOL golden hash churn | Med | ADR-032 + W4/W10 sign-off |
| Monorepo package cycles | Med | Dune deps; PasCard isolation spike |
| Staffing five languages | High | Product track PasCard; M3/M4 gates |
| pluc private blocks CI | Med | BE-009 TCB; pluc optional costs |
| Blaster/Midnight distraction | Med | ADR-022 |
| **API reshaped by 4th FE** | High | S4/S5 against real backend before freeze |
| **Optimizer soundness on unseen CPS** | High | Random well-formed CPS × O-diff |
| **Plutus/ledger era drift** | High | W10 era tracking; manifest field |
| **Cost-model param drift** | Med-High | ADR-035 |
| **“Agreement” undefined** | High | ADR-036 + KERN-010 |
| **Branch divergence recurrence** | Med-High | Merge-back policy M0 |
| **License drift monotonic** | Med | Freeze headers M0 |
| **Independent review capacity** | Med | Book at M3 |
| **Diagnostic regression CABOL** | Med | Diagnostic goldens M0.3 |
| **Nix reproducibility late discovery** | Low-Med | Pin M0; continuous check |

---

## 14. Definition of done (programme preview)

- M0–M3 complete for PasCard (product) + backend service + BE-009  
- CABOL ADR-032 green on shared backend  
- C01 accept/reject agreement across participating languages; category agreement where KERN-010 live  
- Schema locks + deterministic artifacts  
- Independent senior review package path defined  

Full five-language supported release is **not** M3 done.

---

## 15. Multi-model review log

### Method

1. Synthesize plan from dossier (v0)  
2. Iterate with Claude Opus (`claude -p --model opus --tools ""`) up to 10 rounds  
3. Qwen3.8-Max (`bl text chat --model qwen3.8-max`)  
4. Joint review of Qwen input with Opus + Codex (`codex exec -m gpt-5.6-sol`)  
5. Fold agreed changes  

### Rounds

| Round | Agent | Result |
|-------|-------|--------|
| v0 | Grok synthesis | Initial plan |
| **R1** | **Opus** | **AGREE: NO** — B1–B6 blocking (API signature, TSelect enforce, CABOL compat standard, in-tree eval, ABI identity timing, determinism proof). Full review: `/tmp/cardano-lang-plan-review/opus-r1.md` |
| **v1** | **Grok adapt** | Incorporated B1–B6 + H* sequencing/ADR-031..039 + product-track narrowing + staffing honesty |
| **R2** | **Opus** | **AGREE: YES** — B1–B6 all ADDRESSED; nits only (eval conformance, outcome invariant, builder TSelect, ADR-032 pin, ADR-038 default, CI determinism) |
| **v2** | **Grok adapt** | Folded R2 nits: BE-009a, outcome invariant, BE-005 TSelect, corpus pin, ADR-038 default, BE-010 CI |
| **R3** | **Opus** | **AGREE: YES** — no new blockers; optional nits (Werror/invariant, map normalization, cost Unavailable|Failed|Ok) |
| **v3** | **Grok adapt** | Folded R3 optional nits |
| **Qwen** | **qwen3.8-max** | **PROCEED-WITH-CONDITIONS** — evaluator TCB, staffing, ADR-038 timing, ADR-032 classes, M2 MVP split, cost policy, API freeze, CABOL rollback (full: `/tmp/cardano-lang-plan-review/qwen-review.md`) |
| **v4** | **Grok adapt** | Folded Qwen conditions into plan |
| **Joint** | **Opus** | **AGREE YES** (residual gates named; none block M0/M1 start) |
| **Joint** | **Codex (gpt-5.6-sol)** | **AGREE NO** initially — incomplete Qwen fold; residual edits listed |
| **v5** | **Grok adapt** | Closed joint residuals: cost evidence, BE-009-CONF merge, BE-014 publish-vs-stable, M2a bounds, M3 predecessors, Class B observational, rollback window, category observation channel, scope product-track freeze till M4 |
| **Final Opus** | **AGREE YES** | 8/8 residuals closed |
| **Final Codex** | **AGREE NO** (v5) | PARTIAL cost-deploy rule + category channel |
| **v5.1** | **Grok adapt** | Inserted binding cost evidence + full ADR-036 observation channel into §5–§6 |
| **Final Codex v5.1** | **AGREE YES** | cost + ADR-036 MET |
| **CONSENSUS** | Opus YES + Qwen conditions folded + Codex YES | **Approve to execute M0** |
| Qwen | qwen3.8-max | pending |
| **Joint** | **Opus** | **AGREE YES** (residual gates named; none block M0/M1 start) |
| **Joint** | **Codex (gpt-5.6-sol)** | **AGREE NO** initially — incomplete Qwen fold; residual edits listed |
| **v5** | **Grok adapt** | Closed joint residuals: cost evidence, BE-009-CONF merge, BE-014 publish-vs-stable, M2a bounds, M3 predecessors, Class B observational, rollback window, category observation channel, scope product-track freeze till M4 |
| **Final Opus** | **AGREE YES** | 8/8 residuals closed |
| **Final Codex** | **AGREE NO** (v5) | PARTIAL cost-deploy rule + category channel |
| **v5.1** | **Grok adapt** | Inserted binding cost evidence + full ADR-036 observation channel into §5–§6 |
| **Final Codex v5.1** | **AGREE YES** | cost + ADR-036 MET |
| **CONSENSUS** | Opus YES + Qwen conditions folded + Codex YES | **Approve to execute M0** |

### Agreement criteria

Opus: blocking findings empty or fully addressed; ends with `AGREE: YES` or residual only as deferred ADRs with owners.

---

## 16. Sources

Dossier docs 00–18 + `references/` handoff; local `lode/SUBSTRATE_OVERVIEW.md`, `lode/ARCHITECTURE.md`.
