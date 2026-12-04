# Wave 8 — careful engineering plan

> **Dispatch status:** Historical record only; not dispatchable. Any shared
> lane path below records the completed wave plan and is not current setup.

**Date:** 2026-08-08  
**Goal authority:** [`GOAL-WAVE8-AUTHENTIC-S3.md`](./GOAL-WAVE8-AUTHENTIC-S3.md)  
**Blueprint:** [`GEMINI-W8-BLUEPRINT-2026-08-08.md`](./GEMINI-W8-BLUEPRINT-2026-08-08.md)  
**Living status:** [`WAVE8-STATUS.md`](./WAVE8-STATUS.md)  
**Paste prompt:** §9 below (also `GOAL-PROMPT-WAVE8.md`)

---

## 1. Outcome (what “done” means)

Wave 8 is **product-hard residual SC vault S3 + authentic FE wrappers**, not a syntax fashion show.

| Must ship | Must not ship |
|-----------|----------------|
| FE surface forms → **shipped** `Residual_sc_pred` / residual list-member-sum | LINQ (AdaBasic) — deferred |
| Vault S3 demos ×4 with honesty + multi-blob BE-009 where claimed | CardaSQL package — deferred |
| Karda **vector-shaped** residual spelling for SC lists (dual-parse with SCHEMA) | Full SQL JOIN/GROUP BY residual |
| CLI stamps `[HOST-FOLD]` / `[FIXTURE-RESIDUAL]` / `[RESIDUAL-SC]` | Hard-delete of W7 dual-parse surfaces |
| Legacy green (require-*, FACT/RULE, TABLE/ROW, END IF, FOR EACH, bare Horn) | FE LSP; unbounded Prolog |

**W8-005** is already **doc-done** (`BACKLOG-CARDASQL.md`). No further CardaSQL work.

---

## 2. Substrate inventory (controller, Wave 1)

Shipped BE-009 residual API (`src/backend/residual_sc_pred.mli`):

| Function | Semantics |
|----------|-----------|
| `eval_signer_member ~pkh` | Z-walk signatories membership |
| `eval_value_paid_to_ge ~addr ~need` | Address-filtered output lovelace sum ≥ need |
| `eval_validity_lower_ok ~deadline` | Validity lower vs deadline |
| `eval_vault_deadline_eq ~deadline` | Vault datum deadline project |

Host mirrors: `src/kernel/sc_predicates.mli`.

**W8-001 FE job:** parse-level names (e.g. `TxSignedBy`, `HAS_SIGNER`, `tx_signed_by/1`, `ben in p`) **desugar** to residual IR that emits the **same** residual CEK family — not host-bool theater.

**Minimal accept set per FE (gating):** ≥2 of {signer, validity lower, valuePaidTo-ge}, each with −/+ observational tests.

---

## 3. Phased orchestration

```
Wave 0  docs   WAVE8-STATUS + this plan + /goal prompt  [mostly done]
Wave 1  ctrl   Substrate audit note + residual_mode → CLI stamp map (W8-004 seed)
Wave 2  FE×4   W8-001 wrappers (glm-lane MMs; concurrent worktrees)
Wave 3  karda  W8-003 vector track (may extend karda MM from Wave 2)
Wave 4  FE×4   W8-002 Vault S3 demos + multi-blob tests + vault.html
Wave 5  verify Suites + SCRATCH logs; optional Luna/qwen re-score
```

### Dependency graph

```
W8-005 (done, doc only)
W8-004 label map ──┬──→ FE CLI stamp (with 001/002)
                   │
Residual_sc_pred ──┼──→ W8-001 wrappers ×4 ──→ W8-002 S3 demos ×4
                   │
                   └──→ W8-003 Karda vectors (uses same residual folds;
                         can parallelize after wrapper API names fixed)
```

**Do not start Wave 4 demos before Wave 2 wrappers land** (S3 without wrappers = theater).

---

## 4. Work packages by wave

### Wave 1 — Controller (substrate + honesty map)

| WP | Owner | Deliverable |
|----|-------|-------------|
| W1-A | controller | One-page `residual/W8-SC-WRAPPER-API.md`: FE keyword → Residual_sc_pred function → residual_mode |
| W1-B | controller | Map `Backend_artifacts.residual_mode` → strings `HOST-FOLD` / `FIXTURE-RESIDUAL` / `RESIDUAL-SC` (shared helper if missing) |
| W1-C | controller | Smoke: backend/kernel still green after any helper extract |

**Optional experiment:** `/copilot-luna` **ask** mode — review W1-A API table for naming consistency (not impl).

### Wave 2 — FE wrappers (W8-001) — four concurrent MMs

| Lane | Worktree | Minimal surface (dual-parse) | Tests |
|------|----------|------------------------------|-------|
| pascard | `cabol-pascard` | `TxSignedBy(pkh)` / `TxLowerBound` / `TxValuePaidTo(addr,n)` **or** Wirth call forms; may keep line-oriented require dual-parse | −/+ BE-009 |
| adabasic | `cabol-adabasic` | `HAS_SIGNER` / `TX_LOWER_BOUND` / `VALUE_PAID_TO` (no LINQ) | −/+ BE-009 |
| cardalog | `cabol-cardalog` | finite facts `tx_signed_by/1`, `tx_lower_bound/1`, `tx_paid_to/2` + goal drive if needed | −/+ BE-009 |
| karda | `cabol-karda` | minimal residual SC call **or** first vector spellings of membership/sum (no JOIN) | −/+ BE-009 |

**Process:** glm-lane middle-manager + GLM impl; one GLM per cwd; max 2 repair rounds; no Co-authored-by; no update_goal from MM.

**PasCard hung-MM recovery:** allowed on worktree tip with deviation note (W7 precedent).

### Wave 3 — Karda K/APL (W8-003)

| Item | Plan |
|------|------|
| Vector ops | `+/`, mask `*`, membership `in`/`?`, field project `'`/`@` over SC-shaped 1D lists |
| Lower | Single-pass residual fold (same family as valuePaidTo / list sum) |
| SCHEMA/TABLE | **Keep dual-parse** for W7 residual; not required for S3 demo |
| Refuse | JOIN, GROUP BY, multi-table SELECT as residual product |

### Wave 4 — Vault S3 (W8-002)

| FE | Demo path (suggested) | Observational matrix (minimum) |
|----|----------------------|--------------------------------|
| all | `examples/*/vault_*s3*` or `vault_residual_sc.*` | accept claim happy path; reject missing beneficiary sig **or** low payout (document if matrix is partial) |
| site | `docs/family-site/vault.html` | S3 ✅ with honesty disclaimer |

Full claim∧validity∧paid-to∧cancel matrix preferred; **partial S3** allowed if labeled and residual_mode is Residual-SC.

### Wave 5 — Verify

| Check | Capture |
|-------|---------|
| `make test-kernel` | `{SCRATCH}/wave8-suite-kernel.log` |
| `make test-backend` | `wave8-suite-backend.log` |
| four FE `make test-*` | `wave8-suite-fe-*.log` |
| c01-agreement | `c01-agreement.log` |
| grep no LINQ/CardaSQL product claim | `wave8-honesty.log` |
| vault S3 examples compile | `wave8-vault-s3.log` |

---

## 5. Minimal surface sketches (W8-001 only — not full Gemini vault syntax)

These are **thin wrappers**, not mandatory full TYPE/FUNCTION programs.

**PasCard (line-oriented dual-parse ok):**
```pascard
program S3Signer
params ctx
purpose spending
# residual: TxSignedBy desugars to signer membership residual
require-tx-signed-by beneficiary_pkh
accept
```
(or Wirth `if TxSignedBy(...) then accept else reject …`)

**AdaBasic:**
```abas
PROGRAM S3Signer
REQUIRE HAS_SIGNER Beneficiary
ACCEPT
```

**CardaLog:**
```prolog
FACT beneficiary("…").
:- tx_signed_by(B), beneficiary(B).
```
(exact predicate names fixed in W1-A)

**Karda (vector or residual call):**
```karda
ASSERT beneficiary in tx'signers
```
or interim residual call until vector parser lands.

---

## 6. Anti-theater checklist (every PR)

- [ ] residual_mode is Residual / Residual-SC for S3 claims  
- [ ] − test fails when sig missing or paid below threshold  
- [ ] + test accepts on fixture multi-blob happy path  
- [ ] No stamp-only Accept without residual walk  
- [ ] Legacy suite cases still green  
- [ ] No LINQ / CardaSQL commits  

---

## 7. Model fleet roles (including Luna experiment)

| Role | Tool | Use in W8 |
|------|------|-----------|
| Controller | Grok | plan, merge, substrate, gates, status |
| FE implement | **glm-lane** + GLM | WOs on worktrees only |
| Cheap second opinion | **`/copilot-luna`** (prefer) or `/gpt-luna` | W1-A API table review; WO draft nits; classify residual_mode strings; **not** FE architecture |
| Spirit re-score | qwen3.8-max optional | Wave 5 optional |
| Hard design conflict | gpt-sol / opus | only if stuck |

### Copilot Luna experiment (explicit)

**When:** After W1-A draft API table exists.  
**How:** `/copilot-luna` mode `ask`, short prompt + table only (no monorepo dump).  
**Success:** Luna returns naming consistency notes; controller accepts/rejects with evidence.  
**Failure:** fall back to Codex `/gpt-luna` or skip — **do not block W8**.  
**Never:** Luna as sole FE implementer; never push; never Co-authored-by.

---

## 8. Risk register

| Risk | Mitigation |
|------|------------|
| Wrapper is host-fold theater | Require Residual_sc_pred path + multi-blob −/+ tests |
| Full Gemini vault syntax too large | Thin wrappers first; S3 demos compose wrappers |
| Karda SQL identity drift | Vector primary; SCHEMA dual-parse; refuse JOIN residual |
| GLM hang (PasCard history) | timeout + coordinator recovery on worktree |
| LINQ/CardaSQL creep | Deferred table; AC forbids impl |
| CLI stamp inconsistency | Shared residual_mode → string map in Wave 1 |

---

## 9. /goal prompt (paste to start execution)

See also standalone: [`GOAL-PROMPT-WAVE8.md`](./GOAL-PROMPT-WAVE8.md)

```
GOAL: Wave 8 authentic FE residual SC wrappers + vault S3 per
lode/language-family/GOAL-WAVE8-AUTHENTIC-S3.md
Plan: lode/language-family/WAVE8-PLAN.md
Blueprint: lode/language-family/GEMINI-W8-BLUEPRINT-2026-08-08.md
Baseline closed: Wave 7 (WAVE7-STATUS.md). W8-005 CardaSQL doc already done.

Close product-hard (no residual theater):
- W8-001 FE residual SC wrappers ×4 → Residual_sc_pred / residual member-sum
  (≥2 of: signer, validity lower, valuePaidTo-ge each FE; −/+ BE-009)
- W8-002 Vault S3 demos ×4 + multi-blob observational tests + vault.html
- W8-003 Karda K/APL vector residual track (dual-parse keep SCHEMA; no JOIN residual)
- W8-004 CLI honesty stamps [HOST-FOLD]/[FIXTURE-RESIDUAL]/[RESIDUAL-SC]
- W8-005 already done (BACKLOG-CARDASQL.md only — no impl)

DEFERRED (do not implement):
- AdaBasic VB-style LINQ (ADABASIC-LINQ-W8.md design only)
- CardaSQL package (BACKLOG-CARDASQL.md only)

ANTI-EARLY-EXIT:
- No completed=true while W8-001 or W8-002 open (unless user wontfix).
- No S3 claim without residual SC Data walk + residual_mode honesty.
- No full SQL/Prolog/K residual product claims.
- Dual-parse: require-*, FACT/RULE, TABLE/ROW, END IF, FOR EACH, bare Horn stay green.
- FE only via worktrees + glm-lane MMs; substrate controller OK.
- Maintain WAVE8-STATUS.md every wave.
- Capture Verification plan logs under implementer SCRATCH.

ORCHESTRATION:
- Wave 0: status/plan (if not already).
- Wave 1: controller substrate API note + residual_mode→stamp map (W8-004 seed).
  Optional: /copilot-luna ask-mode review of API table (experiment; non-blocking).
- Wave 2: 4 concurrent FE MMs for W8-001 wrappers.
- Wave 3: Karda W8-003 vector residual (extend karda lane).
- Wave 4: Vault S3 ×4 + site + multi-blob tests.
- Wave 5: suites (kernel, backend, 4 FE, c01-agreement) + honesty grep; SCRATCH logs.

START:
1) Confirm WAVE8-STATUS open IDs; W8-005 done; LINQ/CardaSQL deferred.
2) Wave 1 substrate API inventory + stamp helper.
3) Spawn 4 FE MMs for W8-001.
4) Loop until W8-001…004 closed or user wontfix; only then completed=true.
```

---

## 10. Session log

- 2026-08-08: Careful plan written; /goal prompt; copilot-luna experiment scoped; LINQ/CardaSQL deferred reinforced.
