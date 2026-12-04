# Wave 9 — careful engineering plan

**Date:** 2026-08-08  
**Goal authority:** [`GOAL-WAVE9-COMPOSITE-SC.md`](./GOAL-WAVE9-COMPOSITE-SC.md)  
**Living status:** [`WAVE9-STATUS.md`](./WAVE9-STATUS.md)  
**Baseline closed:** Wave 8 authentic residual SC wrappers + vault S3 demos  
([`WAVE8-STATUS.md`](./WAVE8-STATUS.md), tip family of `34f6ec3c`)  
**Paste prompt:** [`GOAL-PROMPT-WAVE9.md`](./GOAL-PROMPT-WAVE9.md)

---

## 1. Outcome (what “done” means)

Wave 9 is **product residual SC composition + vault S3 single-script honesty**,
not a new syntax fashion wave and **not** LINQ/CardaSQL.

| Must ship | Must not ship |
|-----------|----------------|
| **Single residual UPLC** that residual-AND-composes ≥2 SC legs (signer ∧ paid, and preferably ∧ validity) under `residual_mode = Residual` / stamp `[RESIDUAL-SC]` | AdaBasic **LINQ** (design stays deferred) |
| Vault S3 demos rebased on that composite claim (×4 FE surfaces) + cancel residual path demos where claimed | **CardaSQL** package / SQL residual product |
| Substrate `compile_vault_s3_claim` (or equivalent) — not only multi-blob host compose | Claiming full SQL/Prolog/K residual |
| Dual-parse: W7/W8 surfaces stay green (`require-*`, FACT/RULE, TABLE/ROW, END IF, FOR EACH, bare Horn, residual_sc_surface early-outs) | Hard-delete of dual-parse legacy |
| Bounded FE authentic depth (see W9-003…006) **without** LINQ/SQL | FE LSP (still deferred unless user elevates) |
| Suites + SCRATCH honesty logs | Theater: multi-leg source that still emits only one leg without honesty label |

### Honest W8 residual (why Wave 9 exists)

W8 product-hard **and** skeptic-hard shipped:

- FE surface forms → `Residual_sc_pred` (signer / validity / paid).
- Vault S3 demos + **multi-blob** `eval_vault_s3_claim` (three residual CEK walks, host ∧).
- Product compile for multi-leg source **prefers strongest single leg** (paid fold) with documented honesty.

Wave 9 closes the **product UPLC gap**: multi-leg vault source should lower to **one residual program** that fails if any required leg fails, still on SC Data (not host bool).

---

## 2. Engineering law (carry forward + W9 addenda)

| Law | Detail |
|-----|--------|
| **Dual-parse** | New composite / depth surfaces **desugar** to residual IR. Legacy green unless user-approved break. |
| **Lower only to shipped substrate** | Composite claim uses residual CPS seq/require over real SC projectors — not host-fold of three bools then emit unit. |
| **residual_mode** | Composite claim + S3 demos stamp **Residual** / `[RESIDUAL-SC]`. Fixture / host-fold paths keep their stamps. |
| **Honesty over theater** | If a path still multi-blobs only, label it observational and do **not** claim single-script S3. |
| **FE process** | FE code via worktrees + glm-lane MMs preferred; controller substrate/docs/merge. Recovery on worktree tip allowed with deviation note. |
| **Karda identity** | K/APL vector primary for SC lists; SCHEMA dual-parse **kept**; JOIN/GROUP BY still refuse as residual product. |
| **Deferred freeze** | **LINQ** (`ADABASIC-LINQ-W8.md`) and **CardaSQL** (`BACKLOG-CARDASQL.md`) — **no W9 implementation**. |

---

## 3. Gating IDs (product-hard)

| ID | Title | DoD |
|----|-------|-----|
| **W9-001** | Substrate residual claim compose | `Residual_sc_pred.compile_vault_s3_claim` (name free) emits **one** residual UPLC: signer ∧ validity ∧ valuePaidTo-ge (or documented 2-leg minimum with honesty). −/+ BE-009 on composite: accept happy; reject missing sig; reject low payout; reject early validity. Stamp `[RESIDUAL-SC]`. Multi-blob `eval_vault_s3_claim` may remain as observational helper. |
| **W9-002** | Vault S3 composite demos ×4 | `examples/*/vault_s3_*` (or successor names) compile via FE surface → **composite** residual; CLI stamp `[RESIDUAL-SC]`; suite proves single artifact fails on each missing leg (not only multi-blob). Site `vault.html` updated: single-script claim honesty. |
| **W9-003** | Vault cancel residual path | Substrate cancel residual already exists (`eval_vault_s3_cancel`); ship **compile** + ≥2 FE surface demos (prefer all 4) + −/+ BE-009 custodian signed / not signed. |
| **W9-004** | Datum residual leg (optional-hard) | Residual walk of vault datum field(s) used in claim (deadline and/or min_payout) **or** explicit wontfix with evidence that host constants remain teaching-only. Prefer `eval_vault_deadline_eq` / projectors already shipped. |
| **W9-005** | FE dual-parse depth (bounded) | Each FE lands **one** authentic depth item from §4 (not all Gemini dreams). Dual-parse green. **No LINQ. No CardaSQL.** |
| **W9-006** | CABOL multi-require residual truth | Close or wontfix **DEF-018**: multi-require CABOL surface residualizes without Residual_c01 CPS-only theater on a named fixture (−/+ BE-009). Family host truth. |
| **W9-007** | Docs + matrix honesty | Update `residual/capability-matrix.md`, `residual/W8-SC-WRAPPER-API.md` → W9 API note, family-site vault/matrix pages; deferred docs say “through Wave 9”. |

### Non-gating polish (nice if cheap)

- Fixture residual stamp consistency (AdaBasic S2 currently honest-Residual for real SC walk — document).
- Examples README drift (DEF-024) if touched in lane.
- Skip-manifest note if suite Skip paths appear (DEF-026).

### Explicitly out of Wave 9

| Item | Disposition |
|------|-------------|
| AdaBasic VB-style LINQ | **Deferred** — `ADABASIC-LINQ-W8.md` only |
| CardaSQL / RelCarda package | **Deferred** — `BACKLOG-CARDASQL.md` only |
| FE LSP | Deferred (DEF-022 / G5) unless user elevates |
| Unbounded Prolog / free recursion | Refuse |
| Full SQL JOIN/GROUP BY residual | Refuse (Karda) |
| Blaster hybrid bank residual parity (DEF-019) | Separate Blaster track — not Wave 9 FE gate |

---

## 4. Bounded FE depth menu (W9-005)

Pick **exactly one** depth deliverable per FE (or mark wontfix with reason). Prefer items that **compose with residual SC**, not greenfield dialects.

| FE | Candidate depth (choose one) | Lowering constraint |
|----|------------------------------|---------------------|
| **PasCard** | Wirth `procedure` / `function` wrappers around residual SC requires; **or** record field sugar for vault datum project | Desugar to existing residual IR / `Residual_sc_pred` |
| **AdaBasic** | `FUNCTION` / `SUB` … `END` desugar to residual nodes (inline at compile) — **not** LINQ | Same residual list/SC machinery as FOR EACH / HAS_SIGNER |
| **CardaLog** | Finite goal family: `claim/0` or `cancel/0` driven residual composite (bare Horn dual-parse kept) | Finite residual fold / residual SC compose — no unbounded backtracking |
| **Karda** | Vector expression depth: address mask + paid sum in one residual fold (spirit of `+/ (val * (addr=ben))`) **or** multi-leg vector → composite claim | Single-pass residual fold; no JOIN |

Anti-goals for W9-005: ISO Pascal completeness, full VB, full Datalog, Karda SQL.

---

## 5. Substrate inventory (controller Wave 1)

### Shipped (W8 / W6)

| API | Role |
|-----|------|
| `compile_signer_member` / `eval_*` | Residual signer membership |
| `compile_validity_lower_ok` / `eval_*` | Residual validity lower |
| `compile_value_paid_to_ge` / `eval_*` | Residual valuePaidTo ≥ N |
| `eval_vault_deadline_eq` | Residual vault datum deadline |
| `eval_vault_s3_claim` / `vault_s3_claim_ok` | **Multi-blob** observational ∧ |
| `eval_vault_s3_cancel` | Residual custodian signer |
| `cli_stamp_of_*` / `[RESIDUAL-SC]` | Honesty stamps |

### Missing for product-hard W9 (gating)

| Gap | Required |
|-----|----------|
| Single residual claim program | `compile_vault_s3_claim ~beneficiary ~deadline ~min_payout` → one CPS/UPLC residual walking SC Data for all legs |
| Compile cancel | `compile_vault_s3_cancel ~custodian` (eval exists) |
| FE surface multi-leg → composite | residual_sc_surface / compile_auto prefer **compose**, not “pick paid only” (or keep pick-one only for single-leg sources) |
| Datum constants | Prefer residual project over hard-coded deadline/min in product demos when W9-004 ships |

### Design sketch (not binding)

```
residual_vault_claim =
  Require (signer_member ben,
    Require (validity_lower ≥ deadline,
      Require (value_paid_to ben ≥ min,
        Accept)))
```

Each Require lowers to residual projector + branch to reject message; whole program stamped Residual.

**Size honesty:** composite UPLC will be larger than single-leg paid fold; measure in suite (bytes / nest depth) and note on vault.html — do not claim “same size as W8 paid-only”.

---

## 6. Phased orchestration

```
Wave 0  docs     WAVE9-STATUS + this plan + goal + prompt          [this session]
Wave 1  ctrl     Substrate composite claim + cancel compile (W9-001, W9-003 seed)
                 + API note + multi-blob vs single-script honesty table
Wave 2  FE×4     Wire multi-leg surfaces → composite compile (W9-002 core)
Wave 3  FE depth W9-005 one depth item per FE (glm-lane concurrent)
Wave 4  cancel   Surface cancel demos + tests (W9-003 complete)
                 + optional datum residual (W9-004)
Wave 5  host     W9-006 CABOL multi-require residual VERIFY (controller or cabol lane)
Wave 6  verify   Suites + honesty grep + SCRATCH; site/docs (W9-007)
```

### Dependency graph

```
W9-001 substrate composite ──┬──→ W9-002 S3 composite demos ×4
                             ├──→ W9-003 cancel compile + demos
                             └──→ W9-005 FE depth (may share residual compose)

W9-004 datum residual ──────→ strengthens W9-002 demos (optional-hard)

W9-006 CABOL multi-require ── parallel after W9-001 (independent FE lanes)

W9-007 docs ──────────────── last / continuous

LINQ / CardaSQL ──────────── frozen (no edges into impl)
```

**Do not** start multi-leg “product S3 single-script” claims before W9-001 lands.

---

## 7. Work packages

### Wave 1 — Controller substrate

| WP | Deliverable |
|----|-------------|
| W1-A | `compile_vault_s3_claim` + BE-009 −/+ matrix (accept / −sig / −pay / −valid) |
| W1-B | `compile_vault_s3_cancel` + −/+ |
| W1-C | Document multi-blob vs single-script in `residual/W9-COMPOSITE-SC-API.md` |
| W1-D | `make test-backend` green; SCRATCH log |

Optional: `/copilot-luna` ask-mode review of compose CPS shape (non-blocking).

### Wave 2 — FE multi-leg → composite

| Lane | Change |
|------|--------|
| pascard / adabasic / cardalog | `residual_sc_surface.compile_legs` multi-leg → composite (not paid-only prefer) |
| karda | multi-leg vector → same composite API |
| tests | Surface multi-leg source: single artifact reject on each missing leg |

### Wave 3 — FE depth (W9-005)

Four concurrent glm-lane MMs; one depth item each from §4 menu.

### Wave 4 — Cancel + datum

Cancel demos ×≥2 (prefer ×4); datum residual if W9-004 not wontfix.

### Wave 5 — CABOL DEF-018

Named multi-require fixture; residual path evidence; close or wontfix with log.

### Wave 6 — Verify

| Check | Capture |
|-------|---------|
| `make test-kernel` | `lode/critical-review/family-waves-8-11-evidence-2026-08-08/wave9-suite-kernel.log` |
| `make test-backend` | `…/wave9-suite-backend.log` |
| four FE suites | `…/wave9-suite-{pascard,adabasic,karda,cardalog}.log` |
| c01-agreement | `…/wave9-suite-c01-agreement.log` |
| honesty stamps | `…/wave9-honesty-stamps.log` (composite S3 + cancel + host/fixture controls) |
| dual-parse smoke | legacy require-* / FACT / TABLE / END IF / FOR EACH / bare Horn still green |

---

## 8. Skeptic checklist (anti-theater)

Before any `completed=true`:

1. Multi-leg vault source produces **one** UPLC whose BE-009 eval fails when **only** signer is wrong (same for paid, validity) — not host ∧ of three separate compiles unless labeled observational-only.
2. CLI stamp on composite path is `[RESIDUAL-SC]`, not `[HOST-FOLD]`.
3. No LINQ tokens / CardaSQL package in the tree as product.
4. JOIN residual still refused on Karda.
5. W8 dual-parse suites still green.
6. WAVE9-STATUS gating table matches reality (no premature **done**).

---

## 9. Risks and mitigations

| Risk | Mitigation |
|------|------------|
| Composite UPLC size / nest depth warnings | Accept with honesty; optional later CSE; do not host-fold to “fix” size |
| residual_sc_surface early-out bypasses Menhir dual-parse | Document dual-path; W9-005 may deepen product parse if needed; keep early-out for residual-only demos |
| Datum residual SMT/size pain | W9-004 optional-hard / wontfix with evidence |
| FE process thrash | glm-lane WO caps; controller merge; recovery note |
| Scope creep into LINQ/SQL | Freeze table in goal + plan; gate reviews reject |

---

## 10. Success snapshot

Wave 9 is closed when W9-001…003 and W9-005…007 are **done** (W9-004 done or user **wontfix**), SCRATCH suites green, skeptic checklist passes, and deferred docs still say LINQ/CardaSQL are not implemented.

---

## 11. Session log

- 2026-08-08: Plan authored from W8 close + honest multi-blob gap; LINQ/CardaSQL explicitly deferred through W9.
