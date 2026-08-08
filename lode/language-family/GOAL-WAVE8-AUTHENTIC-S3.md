# /goal — Wave 8: Authentic FE identities & residual SC vault (S3)

**Status:** **CLOSED** (product-hard W8-001…004 + W8-005 doc; skeptic-hardened surface residual)  
**Created:** 2026-08-08  
**Authority:** This file + Gemini blueprint (verbatim section preserved in  
[`GEMINI-W8-BLUEPRINT-2026-08-08.md`](./GEMINI-W8-BLUEPRINT-2026-08-08.md))  
**Baseline closed:** Wave 7 deep idiom + vault S2 (`WAVE7-STATUS.md`)  
**Briefing Gemini had:** [`GEMINI-BRIEFING-STATE-W8-2026-08-08.md`](./GEMINI-BRIEFING-STATE-W8-2026-08-08.md)  
**Living status:** [`WAVE8-STATUS.md`](./WAVE8-STATUS.md)  
**Careful plan + /goal prompt:** [`WAVE8-PLAN.md`](./WAVE8-PLAN.md), [`GOAL-PROMPT-WAVE8.md`](./GOAL-PROMPT-WAVE8.md)

---

## 0. Goal

1. Expose kernel **residual SC predicates** (`Sc_predicates` / `Residual_sc_pred`) on all four FE surfaces with **honest residual_mode**.  
2. Deliver **Vault Stage S3** demos (multi-blob BE-009 observational) per FE where claimed.  
3. Pivot **Karda** toward **K/APL vector** identity for SC lists (without residual theater).  
4. Deepen authentic surface identity (Wirth / QBasic / bare Horn) **via dual-parse** — legacy green.  
5. Standardize CLI honesty stamps: `[HOST-FOLD]` / `[FIXTURE-RESIDUAL]` / `[RESIDUAL-SC]`.  
6. Document **CardaSQL** as post-W8 off-chain backlog (not Karda primary path).

### Not this goal

- Full SQL on-chain in Karda (JOIN / GROUP BY / dynamic SELECT as product residual).  
- Unbounded Prolog cut/asserta on-chain.  
- Hard-deleting W7 dual-parse surfaces without dual-parse/deprecation plan.  
- Claiming S3 if only fixture inject without residual SC Data walk.  
- FE LSP.

---

## 1. Engineering law (must not break)

| Law | Detail |
|-----|--------|
| **Dual-parse** | New authentic surfaces **desugar** to existing Ast / residual IR. Legacy `require-*`, FACT/RULE, TABLE/ROW, END IF stay green unless user-approved break. |
| **Lower only to shipped substrate** | SC wrappers call `Sc_predicates` / `Residual_sc_pred` (or existing residual list/member/sum). No stamp-only “TxSignedBy” host bool as residual. |
| **residual_mode** | S3 demos stamp **Residual** (or documented Residual_sc). Fixture paths keep fixture-residual warning. |
| **FE process** | FE code via worktrees + glm-lane MMs; controller substrate/docs/merge. |
| **Karda pivot** | K/APL vector track is **primary identity for W8 SC demos**; W7 SCHEMA/TABLE residual may remain as **secondary dual-parse** or staged deprecation — **not silent delete**. |

### Corrections to blueprint sketches (honesty)

| Blueprint sketch | Engineering constraint |
|------------------|------------------------|
| PasCard refuse `require-lt` | **No** — refuse only as *sole* identity claim; line-oriented `require-*` remains dual-parse legacy. |
| CardaLog `[H\|T]` free recursion | Only if **bounded** residual fold / existing list residual; no unbounded on-chain backtracking. |
| Karda remove SCHEMA primary | Prefer **vector primary + dual-parse keep SCHEMA residual** until migration tests green. |
| AdaBasic FUNCTION zero UPLC cost | “Inline” = compile-time desugar to residual nodes; measure size — don’t claim zero allocation without evidence. |
| Full Pascal `TPubKeyHash` / string actions | Lower via existing Data projectors / redeemer tags; don’t invent unlowered types. |

---

## 2. Gating IDs

| ID | Title | DoD (product-hard) |
|----|-------|-------------------|
| **W8-001** | FE residual SC wrappers ×4 | Each FE: surface form → `Residual_sc_pred` (or equivalent residual) for **≥2 of**: signer membership, validity lower, valuePaidTo-ge; OUnit observational accept/reject; residual_mode Residual (not host-fold only). **AdaBasic:** use existing residual forms (e.g. `HAS_SIGNER` / `VALUE_PAID_TO` / FOR EACH dual-parse) — **not** LINQ (deferred). |
| **W8-002** | Vault S3 demos ×4 | `examples/*/vault_*s3*` (or named S3) compile; multi-blob BE-009 accept claim / reject missing sig / reject low payout (or documented subset with honesty if full matrix phased); site vault.html S3 row. |
| **W8-003** | Karda K/APL vector track | Vector ops for SC lists (`+/`, mask `*`, membership, field project) compile to **single-pass residual fold**; doc identity pivot; SCHEMA/TABLE not required for S3 demo; refuse JOIN/GROUP BY as residual product (parse error or explicit non-residual). |
| **W8-004** | CLI honesty modes | FE CLIs (at least pascard + adabasic product paths; all four preferred) emit standardized host-fold / fixture-residual / residual-sc labels from artifact residual_mode. |
| **W8-005** | CardaSQL backlog doc | Isolated backlog doc only — **no implementation** this wave (doc may already exist). |

### Deferred (not Wave 8 implementation)

| Item | Doc | W8 action |
|------|-----|-----------|
| **AdaBasic VB-style 1D LINQ** | [`ADABASIC-LINQ-W8.md`](./ADABASIC-LINQ-W8.md) | Design only — **do not implement** |
| **CardaSQL / RelCarda** | [`BACKLOG-CARDASQL.md`](./BACKLOG-CARDASQL.md) | Backlog only — **do not implement** |

W8 AdaBasic vault/paid-sum uses existing residual sugar only. W8 Karda remains K/APL vectors (W8-003), not SQL.

### Optional depth (non-gating)

- PasCard Wirth procedures / richer records if wrappers land first.  
- AdaBasic FUNCTION/SUB desugar (alongside LINQ).  
- CardaLog goal family beyond threshold if finite residual.  
- CABOL Residual_c01 backport of wrapper patterns.

---

## 3. Orchestration

**Authoritative detail:** [`WAVE8-PLAN.md`](./WAVE8-PLAN.md).

```
Wave 0: docs/status/plan/prompt
Wave 1: controller — Residual_sc_pred FE API note + residual_mode→CLI stamp map
        optional /copilot-luna ask review of API table (non-blocking experiment)
Wave 2: 4 FE MMs (glm-lane) — W8-001 thin wrappers ×4
Wave 3: Karda W8-003 vector residual (dual-parse keep SCHEMA)
Wave 4: W8-002 Vault S3 demos ×4 + multi-blob tests + vault.html
Wave 5: suites + SCRATCH logs; optional qwen re-score
```

**Start:** Wave 1 then W8-001 wrappers; **not** full vault syntax or Karda SQL-delete first.  
**Lanes:** FE impl = glm-lane/GLM; cheap opinions = `/copilot-luna` (prefer) or `/gpt-luna`.

---

## 4. AC complete when

- [x] W8-001…004 `done` or user `wontfix`  
- [x] W8-005 backlog doc exists  
- [x] No full SQL/Prolog/K product residual claims  
- [x] Legacy dual-parse suites green  
- [x] `make test-kernel` `test-backend` four FE suites + c01-agreement green with SCRATCH logs  

---

## 5. Session log

- 2026-08-08: Blueprint received; goal + status + verbatim blueprint saved; dual-parse corrections recorded.  
- 2026-08-08: LINQ + CardaSQL deferred (no impl).  
- 2026-08-08: WAVE8-PLAN + GOAL-PROMPT-WAVE8; copilot-luna experiment scoped.  
- 2026-08-08: Closed after skeptic-hard surface residual SC + vault S3 + stamp honesty; see WAVE8-STATUS.md.
