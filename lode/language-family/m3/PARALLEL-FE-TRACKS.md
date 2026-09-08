# Parallel FE tracks — AdaBasic / Karda / CardaLog (prototypes)

> **Dispatch status:** Historical record only; not dispatchable. “Active”
> below describes the M3 prototype period; shared lane branches are retired.

**Status:** Active strategy for panes A/C/D. Does **not** compete with
PasCard product (pane B).  
**Authority:** `PROGRAMME-PLAN.md` §language roles + M3 portfolio gate;
`PROTOTYPE-FE-ACL.md`; `TMUX-CONTROLLER-LAYOUT.md`.  
**Last updated:** 2026-08-06

This document defines **what A/C/D work on** for the next 2–4 weeks of
agent effort: distinct mental-model spikes that produce **tests** without
full backend clones, full grammars, or product-track maturity.

| Pane | Language | Role | Mental model (PROGRAMME-PLAN) |
|------|----------|------|--------------------------------|
| A | AdaBasic | **prototype** | **teaches** — safe BASIC-shaped bounded policies |
| B | PasCard | **product** (priority) | **structures** — Pascal-like typed validators |
| C | Karda | **prototype** | **balances** — tables / sparse Value vectors |
| D | CardaLog | **prototype** | **infers** — finite relations, det queries |

---

## Hard rules (all of A / C / D)

1. **Write only:**
   - `src/<lang>/`
   - `test/<lang>/`
   - own notes under `lode/language-family/<lang>/` or
     `lode/language-family/m3/` (controller-owned docs only with
     controller approval)
2. **Consume as libraries (read-only):** `cabol.kernel`, `cabol.backend`,
   `cabol.cps`, `cabol.common`. No edits to those packages.
3. **Must NOT:**
   - edit `src/pascard/`, `test/pascard/`, or PasCard examples
   - rewrite / patch `src/backend/`, `src/kernel/`, goldens, Blaster,
     Midnight, root `Makefile` / `dune-project` / `flake.nix`
   - depend on another FE package (`libraries cabol.<other_lang>`)
   - invent a full language surface (parser/grammar product) in this
     window
   - clone PasCard IR module names (`Ast`, `Lower`) as a “host IR”
     shortcut — each FE uses **distinct** module names and shapes
4. **Bar:** `make test-<lang>` green; never block B. Substrate needs →
   propose to controller; queue behind PasCard product lane.
5. **Compile path:** host-fold / host-eval where possible →
   `Cps_builder` Accept/Reject (or C00 fixtures) →
   `Compile.compile_from_cps` under `No_fields`. No `TSelect`.

See `PROTOTYPE-FE-ACL.md` for full ACL.

---

## Controller assignment (A/C/D vs B)

| Actor | Work content |
|-------|----------------|
| **B (PasCard)** | Product track: C01-shaped IR, surface grammar, examples, Seq/Require depth, spending fixtures. Priority for shared-substrate proposals. |
| **A (AdaBasic)** | This doc §AdaBasic near-term milestones — BasicIR / TYPE mapping spikes, teaching diagnostics later. |
| **C (Karda)** | This doc §Karda — table/Value host ops, map/filter stubs, conservation-shaped host checks. |
| **D (CardaLog)** | This doc §CardaLog — fact store, det query, accept/reject from host proof. |
| **Controller** | Assigns slices from this doc + `PROGRAMME-PLAN`; enforces ACL; owns kernel/backend merges; runs `make test-frontends`; never runs four **product-equal** FEs until Gate 3 boring. |

**When four-pane experimental script is up:** A/C/D prompts point here
(`PARALLEL-FE-TRACKS.md`); B points at `PASCARD-C01-ROADMAP.md` /
`PASCARD-HAND-AST.md`. Do not give A/C/D “build a full compiler” briefs.

---

## A — AdaBasic (teaches)

### Programme role
Prototype + teaching track. Advance only if distinct value at M3/M4
portfolio gate. Default fallback: teaching dialect / docs generator over
PasCore — **not** a second product frontend.

### Distinct mental model
**Teaches:** explicit `DIM` / TYPE / ENUM, `REQUIRE`, no hidden
implicits. Beginner-facing diagnostics later. Host types should
eventually map to `Kernel.Types` (INT ↔ Z-backed quantities, etc.), not
to a PasCard clone.

### Anti-pattern (explicit)
**BAD:** Require-as-PasCard host IR clone (`Ast.Require`, `Lower.desugar_*`
copy-paste under AdaBasic names).  
**GOOD:** Thin DSL with **distinct** modules (`Basic_ir`, later
`Basic_types`) — e.g. `DIM x AS INT`, `REQUIRE x > 0` — host-fold IR,
lower via `Cps_builder` only.

### Near-term track (2–4 weeks, three milestones)

| # | Milestone | Tests without full backend clone |
|---|-----------|----------------------------------|
| A1 | **BasicIR slice** — `src/adabasic/basic_ir.ml`: Dim / Require / Accept / Reject; host-fold constant comparisons; lower → Accept/Reject CPS | Unit: fold true/false Require; compile 2 programs → artifacts Some / reject path |
| A2 | **TYPE/ENUM host stubs** — map surface INT/BOOL (and one ENUM tag) onto `Kernel.Types` or local nominal wrappers; no parser | Type-table tests; one program using typed Dim still host-folds |
| A3 | **Explain-shaped diagnostics** — host messages for failed Require (string only; no backend diagnostic redesign) | Failed Require carries stable message; still No_fields compile |

### In-tree now
- **A1 done:** `src/adabasic/basic_ir.ml` + REQUIRE fold/compile tests
- **A2 done:** `src/adabasic/basic_types.ml` — INT→`Types.Lovelace`, Status ENUM,
  typed Dim program still host-folds
- **A3 done:** stable `ABAS-REQUIRE:` fail message + `explain` host lines;
  reject path still compiles under No_fields
- **M3 teaching vertical done (GLM / family/adabasic-dev):** `If_then`,
  `Evaluate` (SELECT CASE), C01 evaluate-status fixture, no-implicit-coercion
  diagnostics, `lode/language-family/adabasic/M3-SPIKE.md`

---

## C — Karda (balances)

### Programme role
Prototype ArrayCore / table-Value track. Product maturity gated. Fallback
at cost miss: Karda-as-library of ops embedded in PasCard, not full
language (`PROGRAMME-PLAN` S5).

### Distinct mental model
**Balances:** keyed tables/rows; sparse multi-asset `Kernel.Value` as
first-class host algebra (leq / contains / add). map/filter/group as
**pure host functions** first; on-chain emit stays C00 or simple
accept/reject until cost envelopes exist.

### Anti-pattern
**BAD:** Reimplement Value inside Karda; emit full ArrayCore to UPLC
without host interpreter.  
**GOOD:** Rows hold `Value.t`; host checks (lovelace leq, contains);
`compile_smoke` remains C00 accept; later milestones attach decision →
CPS only after host proof.

### Near-term track (2–4 weeks, three milestones)

| # | Milestone | Tests without full backend clone |
|---|-----------|----------------------------------|
| C1 | **Table + Value row** — `src/karda/table.ml`: row with lovelace/`Value.t`; `lovelace_leq` via `Value.leq`; map/filter stubs | Host unit tests for leq true/false; smoke still C00 green |
| C2 | **Filter → decision** — filter rows by Value predicate; if any/all hold → accept else reject CPS | 2 compile cases from host table fixture |
| C3 | **Multi-asset contains** — use `Value.contains` / asset singletons on rows | Host tests for token obligation; one compile path |

### In-tree now
- **C1 done:** `src/karda/table.ml` — row/Value, lovelace_leq, map/filter stubs
- **C2 done:** `compile_filter_decision` Any/All → accept/reject CPS + tests
- **C3 done:** multi-asset `Value.contains` / token obligation +
  `compile_contains_decision`
- **M3 ArrayCore done (GLM / family/karda-dev):** `array_core.ml` map/filter/
  group/reduce + reduced C05/C02 decision path;
  `lode/language-family/karda/S5-FEASIBILITY.md`

---

## D — CardaLog (infers)

### Programme role
Prototype RelCore early; product maturity gated. Fallback: off-chain
planner + on-chain witness checker only.

### Distinct mental model
**Infers:** ground facts + finite nonrecursive rules; **deterministic**
queries host-evaluate to bool (or finite set later); compiler emits
accept/reject (or witness check) — **not** a Prolog VM in CPS.

### Anti-pattern
**BAD:** Unbounded search, recursive stratified engine in UPLC, or
“copy PasCard Require as facts”.  
**GOOD:** Fact store + `query_holds`; if holds → `Cps_builder` accept
else reject.

### Near-term track (2–4 weeks, three milestones)

| # | Milestone | Tests without full backend clone |
|---|-----------|----------------------------------|
| D1 | **Ground facts + det query** — `src/cardalog/facts.ml`: assert facts; `query_holds`; compile accept/reject from result | Host query true/false; 2 compile outcomes |
| D2 | **One Horn rule (host)** — single nonrecursive rule evaluated on host; still det | Rule fixture tests; compile from derived fact |
| D3 | **Witness label (host only)** — query returns proof label string (not on-chain yet); message on reject | Label stable in tests; No_fields still |

### In-tree now
- **D1 done:** ground facts + `query_holds` + accept/reject compile
- **D2 done:** one Horn rule `allowed(X) :- authorized(X), active(X)` host-side
- **D3 done:** stable `witness:` / `witness:missing:` labels + reject message embed
- **M3 RelCore done (GLM / family/cardalog-dev):** `relcore.ml` typed facts,
  moded Horn, finite join, policy compile, witness recheck;
  `lode/language-family/cardalog/S4-WITNESS-PLACEMENT.md`

---

## How this coexists with PasCard (B)

- B owns product vertical depth (grammar, C01, examples, CLI).
- A/C/D own **model spikes** that prove the mental model maps to kernel +
  backend without forking them.
- Shared helpers stay in `cabol.kernel` / `cabol.backend` only when
  controller lands them for **all** FEs — prototypes may not private-fork
  Value/CPS builder.
- `make test-frontends` = all four green; B breakage is a stop-ship for
  merges that touch shared rails.

---

## Related

- **`GOAL-DRIVE-FOUR-FE.md`** — pasteable `/goal` for Grok controller to drive A–D  
- `PROTOTYPE-FE-ACL.md` — write ACL and product vs prototype roles  
- `TMUX-CONTROLLER-LAYOUT.md` — panes, gates, scripts  
- `PASCARD-C01-ROADMAP.md` / `PASCARD-HAND-AST.md` — **B only**  
- `../PROGRAMME-PLAN.md` — roles teaches / balances / infers  
- `../m2/FE-HOWTO-compile_from_cps.md` — compile path  
- `src/adabasic/basic_ir.ml`, `src/karda/table.ml`, `src/cardalog/facts.ml`
