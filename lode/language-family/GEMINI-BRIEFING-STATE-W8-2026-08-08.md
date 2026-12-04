# CABOL Language Family — state briefing for Gemini (pre–Wave 8)

> **Dispatch status:** Historical record only; not dispatchable. Any shared
> lane identity below records the dated briefing and is not current setup.

**Date:** 2026-08-08  
**Purpose:** Single self-contained briefing for external design feedback (Gemini) and for embarking on **Wave 8**.  
**Audience:** Design critics who know Plutus/UPLC but may not know this tree.  
**Controller tip (docs close):** `6514621b` (+ later blaster docs may sit above; family Wave 7 product at `4c0b2d75` / FE tips below).  
**Living status:** [`WAVE7-STATUS.md`](./WAVE7-STATUS.md) (closed), [`WAVE6-STATUS.md`](./WAVE6-STATUS.md), [`LANGUAGE-READINESS.md`](./LANGUAGE-READINESS.md), [`PRODUCT-HARD-STATUS.md`](./PRODUCT-HARD-STATUS.md).  
**Gemini prior input:** [`GEMINI-IDIOM-REDESIGN-2026-08-07.md`](./GEMINI-IDIOM-REDESIGN-2026-08-07.md) + source under `lode/critical-review/gemini-idiom-redesign-2026-08-07.md`.

---

## 0. One-paragraph executive summary

CABOL is a **COBOL-flavored Cardano DSL** that compiles to **UPLC**. Around it we built a **language family**: four frontends (PasCard, AdaBasic, CardaLog, Karda) that share one OCaml **kernel + backend**, lower through residual IR / CPS, and emit UPLC with honesty labels (`residual_mode`, fixture-residual warnings). Through **Wave 7** we closed product-hard residual parity, idiomatic dual-parse surfaces (Wirth / QBasic / bare Horn / SCHEMA), and **vault showcase stages S1–S2** across all four FEs. Substrate residual SC projectors (signers, validity lower, valuePaidTo, vault datum) exist and are BE-009-tested; **full Gemini-style SC method libraries on each FE surface are not product-claimed**. Wave 8 should deepen **honest residual SC vault (S3) FE wrappers** and remaining spirit gaps without reopening theater.

---

## 1. Architecture (shared substrate)

```
FE surface source  →  parse (dual-parse ok)  →  FE Ast
       →  lower / residual IR  →  CPS  →  UPLC (+ optional source map / blueprint)
       →  Eval_reference / pluc (when available) for BE-009 observational accept/reject
```

| Layer | Package / path | Role |
|-------|----------------|------|
| **Kernel** | `src/kernel` | ScriptContext fixtures, Value, schema fingerprints, `Sc_fixture`, `Sc_predicates` |
| **Backend** | `src/backend` | CPS compile, residual IR, `Residual_sc_pred`, `Eval_reference`, artifacts, `residual_mode` |
| **CABOL host** | product COBOL surface | Family C00–C06, Class A, Residual_c01 product residual path |
| **PasCard** | `src/pascard` | Product-track Pascal-ish FE |
| **AdaBasic** | `src/adabasic` | BASIC/COBOL teaching residual FE |
| **CardaLog** | `src/cardalog` | Finite Datalog / Horn FE |
| **Karda** | `src/karda` | Tabular / ArrayCore FE (library exit for bulk cost) |

### Honesty vocabulary (binding)

| Mode | Meaning |
|------|---------|
| **host-fold** | Compiler folds constants; UPLC may bake Accept/Reject (~tens of bytes) |
| **fixture-residual** | Flat inject of SC-shaped scalars as residual Vars; **must** stamp warning / mode |
| **residual** | On-chain Data walk / fold decides verdict (list walk, Constr row, SC projectors) |

**Anti-theater rules we enforce in goals:**

1. No “residual SC” claim for fixture-only without `residual_mode` / fixture warning.  
2. No full Prolog / full SQL / full K residual product claims.  
3. Dual-parse: **legacy** surfaces stay green while new idioms land.  
4. FE implementation only via **worktrees** + glm-lane middle-managers (controller merges/docs).

### Residual SC substrate (Wave 6A — **done**)

| Capability | Host | Residual CEK |
|------------|------|----------------|
| Signer membership | `has_signed_by` | Z-membership walk (non-head tested) |
| Validity lower | project lower bound | residual compare vs deadline |
| valuePaidTo | address-filtered sum | residual sum fold (non-first multi-out tested) |
| Vault datum | Constr project | residual deadline/field eq |

Documented: `VAULT-VESTED-SPEC.md`, `residual/residual-ir-nodes.md`, `residual/vocabulary.md`.

---

## 2. The five language surfaces

### 2.1 CABOL (host product — COBOL spirit)

| Item | State |
|------|--------|
| **Extension** | `.cabol` |
| **Role** | Cardano Business Oriented Language; family fixtures + product residual path |
| **LSP** | **Shipped** (`cabol-lsp`) — only FE with LSP |
| **Purposes** | All six Plutus V3: SPENDING, MINTING, CERTIFYING, REWARDING, VOTING, PROPOSING |
| **Residual** | `Residual_c01` product path on Sc_fixture Data; host-IF bodies remain teaching parallel |
| **Agreement** | `c01-agreement.sh` **pass=5 fail=0** (PasCard/AdaBasic peers + Class A) |

**Syntax flavor (excerpt):**

```cobol
IDENTIFICATION DIVISION.
CONTRACT-ID. FAMILY-C01-VESTING-SHAPE.
SCRIPT-PURPOSE. SPENDING.
...
PROCEDURE DIVISION.
MAIN-LOGIC.
    IF NOT NOW-MS < DEADLINE-MS
       REJECT BECAUSE "before-deadline"
    END-IF.
    ACCEPT.
```

**Progress:** Family Class A **8/8**; dedicated C00–C06 + reject fixtures.  
**Gaps:** Surface multi-require → residual SC depth still thinner than “full Plutus SC product”; multi-validator CIP-57 commercial completeness open; FE LSP only for CABOL.

---

### 2.2 PasCard (product track — Pascal-ish)

| Item | State |
|------|--------|
| **Extension** | `.pascard` |
| **Role** | Primary product FE; Menhir + RD dual-parse |
| **CLI** | `compile` / `check` / `parse` (+ `--source-map` `--cost-report` `--blueprint`) |
| **Suite (W7 verify)** | **267 OK** |
| **Worktree tip** | `2e5f0455` (`family/pascard-dev`) |

#### Surfaces (dual-parse)

**A. Line-oriented residual teaching (original)**

```pascard
program C01RequireAnd
params ctx
purpose spending
let redeemer_tag = 0
require-eq redeemer_tag 0 and require-lt 500 deadline_ms and require-le 5 10
accept
```

Keywords: `require-eq/ne/lt/le/gt/ge/between`, `if-eq`…`end-if`, `case`/`when`/`otherwise`/`end-case`, `function`…`end-function`, schema/enum/variant/record, `bound`/`list`/`threshold`, six purposes.

**B. Wirth dual-parse (Wave 7 — done)**

```pascard
program WirthBeginEnd;
begin
  accept
end.
```

Also: `var x: integer;`, `x := e`, `let x := e`, `case scrut of 0: accept else reject bad end`, `{…}` / `(*…*)` comments, located missing-`end.` diagnostics.

#### Progress highlights

| Area | Status |
|------|--------|
| PASC-0…3 MVP + full-completion residual bars | **done** / NR closed under residual bars |
| C01/C06 live SC fixture eval (accept+reject) | **done** |
| Constr field binds residual, recursive list sum N>8 | **done** |
| Wirth begin/end / `:=` / case of / diags (W6-010…015) | **done** (W7) |
| Vault S1 host-fold + S2 fixture-residual example | **done** (S2 bare compile host-fold; fixture path stamps `PASC-FIXTURE-RESIDUAL`) |

#### Known gaps / non-claims

- Full ISO Pascal **out of scope**.  
- FE **LSP absent**.  
- Wirth surface is **minimal** (accept/reject/assign/case); not full Pascal block/control suite.  
- S2 vault is **not** full residual SC signers+validity+valuePaidTo surface library.  
- Nested Menhir S/R remains careful; hung GLM MM recovered by controller once (process debt).

---

### 2.3 AdaBasic (prototype→product — BASIC / COBOL loop spirit)

| Item | State |
|------|--------|
| **Extension** | `.abas` |
| **Role** | Imperative residual teaching; SC outputs folds |
| **CLI** | compile / eval / cost / check / parse / explain / format |
| **Suite (W7 verify)** | EXIT 0 (unit + examples; residual mode stamps) |
| **Worktree tip** | `2e31759f` |

#### Surfaces

```abas
PROGRAM VaultFixtureResidual
FOR EACH o IN SC.OUTPUTS
NEXT o
REQUIRE Total >= 1000000
ACCEPT
```

Also: `DIM`, multi-line `IF … THEN / ELSE / END IF`, `EVALUATE WHEN/OTHER`, **`SELECT CASE` → Evaluate** (W6-023), optional `LET`, `FOR EACH RESIDUAL …` and dual-parse **without** `RESIDUAL` keyword (W6-021) → same residual node as `REQUIRE SC_OUTPUTS_SUM >= N` (byte-identical UPLC claimed).

#### Progress

| Area | Status |
|------|--------|
| ABAS-0…2 MVP + BE-009 observational | **done** |
| FOR EACH SC.OUTPUTS residual sugar | **done** |
| END IF / LET dual-parse | **done** (W6) |
| FOR EACH … NEXT residual + SELECT CASE | **done** (W7) |
| Vault S1 ~41 B host-fold; S2 ~5.7 KB residual | **done** |

#### Known gaps

- Not commercial QBasic/VB (no line numbers, no full `SUB Main`, no COM).  
- SC method sugar (`GET_DATUM`, `TXINFO.PAYOUT_TO`) **not** full Gemini surface library.  
- Map Value / multi-asset fidelity still teaching-shaped in places (product-hard X2 notes).  
- FE LSP absent.

---

### 2.4 CardaLog (prototype — finite Datalog / Horn)

| Item | State |
|------|--------|
| **Extension** | `.clog` |
| **Role** | Finite RelCore + residual sum-threshold / SC outputs |
| **Suite (W7 verify)** | **150 OK** |
| **Worktree tip** | `aab240d0` |

#### Surfaces

**Legacy:**

```prolog
PREDICATE claim_paid.
COLUMN 0.
FACT claim_paid(60).
FACT claim_paid(40).
THRESHOLD 50.
```

**Dual-parse (W6-030):** bare `payment(5).` / `h :- b.` still coexist with `FACT`/`RULE`.

**Goal residual drive (W6-031 — not parse-only):**

```prolog
:- threshold(N).   % drives residual sum-threshold path (RGoalThreshold)
```

**Context inject (W6-033):** `compile_with_context` injects host facts; flipping inject flips residual verdict (anti-theater).

#### Progress

| Area | Status |
|------|--------|
| CLOG-0…2 MVP + recovery-vault Eval_reference | **done** |
| SC outputs residual sum | **done** (product-hard) |
| Bare Horn dual-parse | **done** |
| Goal `:-` residual drive + context inject | **done** (W7) |
| Vault S2 claim_paid sum-threshold (flat inject honesty) | **done** |

#### Known gaps / hard bans

- **No** unbounded Prolog, cut, free list recursion as on-chain product residual.  
- Goal residual drive specialized (e.g. `threshold/1`); not general Horn goal→UPLC.  
- S2 vault is **fixture-residual / sum stand-in**, not full S3 SC signers+validity.  
- FE LSP absent.

---

### 2.5 Karda (prototype — tabular / array library)

| Item | State |
|------|--------|
| **Extension** | `.karda` |
| **Role** | Schema/table residual folds; ArrayCore host + measured residual bulk |
| **Suite (W7 verify)** | **191 OK** |
| **Worktree tip** | `91e7ba12` |
| **Bulk philosophy** | **Library exit** where full costed UPLC bulk kernels not justified; residual Constr-row / list-walk where measured |

#### Surfaces

```karda
SCHEMA vault = { id : INT, val : INT }
TABLE beneficiary_payouts
ROW 1 10
ROW 2 20
ASSERT SUM(val) >= 25
```

Also: `TABLE`/`ROW`, `CONSTRAINT` / `THRESHOLD` / **`ASSERT`** aliases, residual column project + sum fold (W6-040 real SCHEMA residual, not comment theater).

#### Progress

| Area | Status |
|------|--------|
| KARD-0…2 MVP + library exit docs | **done** / narrowed |
| Constr-row recursive residual N≥9 | **done** (product-hard) |
| CONSTRAINT dual-parse | **done** |
| SCHEMA residual fold + ASSERT + row blocks | **done** (W7) |
| Vault S2 residual column schema | **done** |

#### Known gaps

- Full **SQL SELECT/GROUP BY** engine: **not** product residual.  
- K/APL `+/` vector surface: spike only (W6-045 spirit), not shipped product.  
- Costed unbounded table kernels refused (honest library exit).  
- FE LSP absent.

---

## 3. Cross-family showcase: Vested Vault stages

**Spec:** [`VAULT-VESTED-SPEC.md`](./VAULT-VESTED-SPEC.md)  
**Site:** `docs/family-site/vault.html`

| Stage | Mode | Status |
|-------|------|--------|
| **S1** Teaching host-fold | host-fold | **done** ×4 `examples/*/vault_host_fold.*` |
| **S2** Fixture-residual / residual walk | fixture-residual or residual | **done** ×4 `vault_fixture_residual.*` (honesty labels in source) |
| **S3** Residual SC vault | residual SC projectors | **substrate done**; **FE SC library sugar incomplete** |

Vault checks (north star):

1. Datum: beneficiary, custodian, deadline, min_payout  
2. Claim: beneficiary signed ∧ validity ≥ deadline ∧ valuePaidTo(ben) ≥ min_payout  
3. Cancel: custodian signed anytime  

Gemini full-surface vault = **S3 + per-FE SC method sugar** (not claimed product at W7 close).

---

## 4. Wave history (condensed)

| Wave | Theme | Outcome |
|------|--------|---------|
| MVP ambitious | Four FE bars + Class A + agreement | **Closed** 2026-08-06 |
| Full completion | NR-SC-DATA-CEK, Constr CEK, bulk residual, maps | **Closed** under residual bars |
| Product-hard / T12 | Residual parity DEF-001…013 | **CRIT/HIGH/MED done**; LOW polish open |
| Wave 5 | Spirit/ergonomics, residual_mode honesty, fixture warnings | **Gating closed** |
| Wave 6 | SC predicates 6A + dual-parse first batch + vault S1 | **Gating closed** (skeptic fixed membership/sum theater) |
| Wave 7 | Deep dual-parse + vault S2 ×4 | **Gating closed** (Wirth / FOR-NEXT / goal drive / SCHEMA residual) |

### Suite snapshot (Wave 7 verify re-run)

| Suite | Result |
|-------|--------|
| kernel | 66 OK |
| backend | 38 OK |
| pascard | 267 OK |
| adabasic | EXIT 0 (residual modes stamped) |
| cardalog | 150 OK |
| karda | 191 OK |
| c01-agreement | **pass=5 fail=0** |

---

## 5. Gemini redesign vs HEAD (after Waves 6–7)

| Gemini ask (2026-08-07) | HEAD after W7 | Verdict |
|-------------------------|---------------|---------|
| Wirth `program;` `begin…end.` | Dual-parse shipped | **Met (minimal depth)** |
| `:=` / var / case of | Shipped | **Met** |
| QBasic FOR/NEXT residual | Dual-parse residual, byte-identical claim | **Met for outputs sum** |
| SELECT CASE | Maps to EVALUATE | **Met** |
| Bare Horn | Dual-parse | **Met** |
| Goal `:-` residual | Residual drive (threshold specialized) | **Met with narrow scope** |
| SCHEMA + ASSERT residual | Real column residual fold | **Met for tabular fold** |
| Full SC library on FE surfaces | Substrate only | **Still open (W8+)** |
| Full Prolog / SQL / K product residual | Explicitly banned | **Correctly refused** |
| Vault S3 full surface | S1+S2 demos; S3 substrate | **Partial — honest** |

---

## 6. Known gaps (prioritized for Wave 8 discussion)

### 6.1 Product residual / vault (high value)

| Gap | Severity | Notes |
|-----|----------|-------|
| FE wrappers over `Residual_sc_pred` (signers / validity / valuePaidTo / datum) | **HIGH** | Optional in W7; needed for honest **S3 vault demos per FE** |
| Unified vault S3 example ×4 with multi-blob observational tests | **HIGH** | Avoid surface theater |
| CABOL surface multi-require → residual SC (not only Residual_c01 API) | **MED** | X1 honesty residual |
| Value Map fidelity / multi-asset | **MED** | Still teaching Constr shapes in places |

### 6.2 Idiom / spirit (Gemini track)

| Gap | Severity | Notes |
|-----|----------|-------|
| PasCard Wirth depth (nested blocks, procedures, richer types in Wirth form) | **MED** | Dual-parse exists; surface still thin |
| CardaLog general goals beyond `threshold/1` | **MED** | Keep finite residual bounds |
| Karda-R finite SELECT sugar over **bounded** residual tables | **MED** | Not full SQL |
| Karda-K / APL residual folds with cost bounds | **LOW–MED** | Spike only so far |
| AdaBasic SUB/line-number flavor | **LOW** | Cosmetics |

### 6.3 Tooling / process

| Gap | Severity | Notes |
|-----|----------|-------|
| FE LSP for four languages | **LOW** (deferred multi-year) | CABOL only |
| GLM hung-MM recovery (PasCard W7) | **Process** | Coordinator recovery worked; monitor zombie cleanup needed |
| c01-agreement breadth (pass=5) | **LOW** | DEF-030 style expansion optional |
| Source maps / blueprint polish | **LOW** | Honesty better than empty maps (DEF-012) |

### 6.4 Explicit non-goals (do not ask Gemini to “just ship”)

- Full ISO Pascal / commercial VB / SWI-Prolog / Postgres-on-chain  
- Unbounded on-chain backtracking or recursive SQL  
- Claiming vault product residual without BE-009 multi-blob tests  
- Public release polish without process freeze  

---

## 7. Process & engineering notes (for realistic plans)

1. **Controller** owns kernel/backend, merges, status, vault site, family tests.  
2. **FE lanes** `cabol-{pascard,adabasic,cardalog,karda}` on `family/*-dev`; glm-lane middle-manager dispatches GLM.  
3. **Dual-parse** is the migration strategy: new idiom → same Ast/residual IR.  
4. **Measurement:** on-chain resources via pluc when present; otherwise residual CEK / Eval_reference.  
5. **Default copyright:** Moritz Angermann / zw3rk; Apache-2.0.  

---

## 8. Questions we want Gemini to answer (Wave 8 design)

Please critique and prioritize. Be concrete about **residual vs host** for each recommendation.

1. **Vault S3:** Minimal honest FE API surface for signers + validity + valuePaidTo + datum — keyword sketch per language **without** inventing unlowerable methods.  
2. **PasCard Wirth:** Next 5–10 syntax constructs with best spirit/residual ROI (vs pure line-oriented growth).  
3. **CardaLog:** How far can goals grow while remaining **finite + residual-foldable**? What should stay host-only?  
4. **Karda:** Choose one next track: (a) bounded SELECT sugar, (b) richer SCHEMA constraints, (c) K-style folds — which first and why?  
5. **AdaBasic:** Is FOR EACH…NEXT enough for “BASIC loop spirit,” or is SUB/procedure essential for teaching residual?  
6. **CABOL host:** Should family demos push residual SC on the COBOL surface next, or stay FE-led?  
7. **Honesty UX:** Best user-facing labeling for host-fold vs fixture-residual vs residual SC in CLI and examples (today: residual_mode + warnings).  
8. **What to refuse:** List constructs that look idiomatic but would force residual theater on UPLC/CEK cost.

---

## 9. Proposed Wave 8 framing (draft — not started)

**Working title:** Honest residual SC vault S3 + FE wrappers (no full library theater)

**Gating candidates (draft):**

| ID | Candidate |
|----|-----------|
| W8-001 | FE surface wrappers → `Residual_sc_pred` / `Sc_predicates` (observational tests) |
| W8-002 | Vault S3 demo ×1 product path first (then ×4) with multi-blob BE-009 |
| W8-003 | residual_mode / CLI honesty for S3 vs S2 |
| W8-004 | Optional: one idiom-depth pick (Wirth blocks **or** Karda SELECT **or** CardaLog goal family) |

**Do not gate W8 on:** FE LSP, full SQL, full Prolog, full ISO Pascal.

**Entry condition:** Wave 7 closed (this briefing + `WAVE7-STATUS.md`).

---

## 10. Pointers (repo)

| Doc | Use |
|-----|-----|
| [`WAVE7-STATUS.md`](./WAVE7-STATUS.md) | Closed W7 evidence |
| [`GEMINI-IDIOM-REDESIGN-2026-08-07.md`](./GEMINI-IDIOM-REDESIGN-2026-08-07.md) | Our response to Gemini redesign |
| [`GOAL-WAVE6-IDIOM-SURFACES.md`](./GOAL-WAVE6-IDIOM-SURFACES.md) | Full W6 ID catalog |
| [`VAULT-VESTED-SPEC.md`](./VAULT-VESTED-SPEC.md) | Vault stages |
| [`LANGUAGE-READINESS.md`](./LANGUAGE-READINESS.md) | WP matrix (MVP + full) |
| [`PRODUCT-HARD-STATUS.md`](./PRODUCT-HARD-STATUS.md) | Residual parity DEFs |
| [`T12-DEFECTS-2026-08-07.md`](./T12-DEFECTS-2026-08-07.md) | Historical honesty audit |
| `docs/family-site/` | Public-facing language + vault pages |
| `examples/{pascard,adabasic,cardalog,karda}/` | Executable demos |

---

## 11. Paste-ready one-liner for Gemini

> Here is the CABOL Cardano language-family state as of 2026-08-08 after Wave 7: four FEs compile to UPLC via shared residual-honest kernel; dual-parse idioms (Wirth / FOR-NEXT / bare Horn / SCHEMA) and vault S1–S2 are shipped; residual SC projectors exist on substrate but FE SC library + vault S3 surface demos are not product-claimed. Please critique gaps and propose Wave 8 priorities under residual honesty constraints (no full Prolog/SQL/K, no fixture theater). Full briefing: `lode/language-family/GEMINI-BRIEFING-STATE-W8-2026-08-08.md`.

---

*End of briefing.*
