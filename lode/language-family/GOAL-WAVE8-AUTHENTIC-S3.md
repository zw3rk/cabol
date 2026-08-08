# /goal — Wave 8: Authentic FE identities & residual SC vault (S3)

**Status:** **OPEN** (blueprint accepted; engineering gates below)  
**Created:** 2026-08-08  
**Authority:** This file + Gemini blueprint (verbatim section preserved in  
[`GEMINI-W8-BLUEPRINT-2026-08-08.md`](./GEMINI-W8-BLUEPRINT-2026-08-08.md))  
**Baseline closed:** Wave 7 deep idiom + vault S2 (`WAVE7-STATUS.md`)  
**Briefing Gemini had:** [`GEMINI-BRIEFING-STATE-W8-2026-08-08.md`](./GEMINI-BRIEFING-STATE-W8-2026-08-08.md)  
**Living status:** [`WAVE8-STATUS.md`](./WAVE8-STATUS.md)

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
| **W8-001** | FE residual SC wrappers ×4 | Each FE: surface form → `Residual_sc_pred` (or equivalent residual) for **≥2 of**: signer membership, validity lower, valuePaidTo-ge; OUnit observational accept/reject; residual_mode Residual (not host-fold only). **AdaBasic:** may use VB-style 1D LINQ (see [`ADABASIC-LINQ-W8.md`](./ADABASIC-LINQ-W8.md)) as preferred spelling of address-filtered paid sum. |
| **W8-002** | Vault S3 demos ×4 | `examples/*/vault_*s3*` (or named S3) compile; multi-blob BE-009 accept claim / reject missing sig / reject low payout (or documented subset with honesty if full matrix phased); site vault.html S3 row. |
| **W8-003** | Karda K/APL vector track | Vector ops for SC lists (`+/`, mask `*`, membership, field project) compile to **single-pass residual fold**; doc identity pivot; SCHEMA/TABLE not required for S3 demo; refuse JOIN/GROUP BY as residual product (parse error or explicit non-residual). |
| **W8-004** | CLI honesty modes | FE CLIs (at least pascard + adabasic product paths; all four preferred) emit standardized host-fold / fixture-residual / residual-sc labels from artifact residual_mode. |
| **W8-005** | CardaSQL backlog | Isolated backlog doc only — no product residual claim. |

### AdaBasic LINQ (first-class W8 extension)

**Authority:** [`ADABASIC-LINQ-W8.md`](./ADABASIC-LINQ-W8.md)

VB-style **1D** query expressions for AdaBasic only:

```text
(FROM o IN SC.Outputs WHERE o.Address = Ben SELECT o.Lovelace).Sum()
```

- Lowers to the same residual list filter→map→fold family as existing SC outputs sum / valuePaidTo.  
- **Allowed:** FROM/IN, WHERE, SELECT, .Sum/.Count/.Any (linear).  
- **Refuse residual:** JOIN, GROUP BY, ORDER BY, deferred IQueryable.  
- Coexists with `FOR EACH … NEXT` dual-parse (no delete).  
- Tracked under **W8-001** (wrappers / aggregation spelling) and **W8-002** (S3 demo); sub-IDs W8-ABAS-LINQ-* in the LINQ doc.  
- **Not** Karda (Karda remains K/APL vectors; SQL → [`BACKLOG-CARDASQL.md`](./BACKLOG-CARDASQL.md)).

### Optional depth (non-gating)

- PasCard Wirth procedures / richer records if wrappers land first.  
- AdaBasic FUNCTION/SUB desugar (alongside LINQ).  
- CardaLog goal family beyond threshold if finite residual.  
- CABOL Residual_c01 backport of wrapper patterns.

---

## 3. Orchestration (suggested)

```
Wave 0: WAVE8-STATUS open; commit blueprint + this goal
Wave 1: Substrate audit (Residual_sc_pred API surface list) + W8-004 label map on controller
Wave 2: 4 FE MMs concurrent — W8-001 wrappers (minimal syntax → residual)
Wave 3: W8-003 Karda vector (may share Wave 2 karda MM or follow-up WO)
Wave 4: W8-002 Vault S3 demos + site + multi-blob tests
Wave 5: Suites green; optional qwen/Gemini re-score
```

**Start recommendation (controller judgment):**  
**W8-001 first** (shared residual wrappers on all FEs, including a **minimal** Karda vector or existing residual call), then vault S3 demos, with **W8-003** as the Karda-shaped expression of the same substrate — not SQL deletion first.

Rationale: S3 honesty depends on wrappers; Karda identity pivot without residual SC wrappers is spirit-only. Vector ops without signer/valuePaidTo residual still fail vault S3.

---

## 4. AC complete when

- [ ] W8-001…004 `done` or user `wontfix`  
- [ ] W8-005 backlog doc exists  
- [ ] No full SQL/Prolog/K product residual claims  
- [ ] Legacy dual-parse suites green  
- [ ] `make test-kernel` `test-backend` four FE suites + c01-agreement green with SCRATCH logs  

---

## 5. Session log

- 2026-08-08: Blueprint received; goal + status + verbatim blueprint saved; dual-parse corrections recorded.
