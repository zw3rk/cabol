# Wave 6 — living status (idiomatic surfaces)

**Goal:** [`GOAL-WAVE6-IDIOM-SURFACES.md`](./GOAL-WAVE6-IDIOM-SURFACES.md)  
**Authority:** [`GEMINI-IDIOM-REDESIGN-2026-08-07.md`](./GEMINI-IDIOM-REDESIGN-2026-08-07.md)  
**Updated:** 2026-08-07 (gating cut closed)  

Legend: `open` | `partial` | `done` | `wontfix`

---

## Phase 6A CRIT (substrate) — **done**

| ID | Status | Evidence |
|----|--------|----------|
| W6-001 Signatories | **done** | host `has_signed_by` + residual **membership** Z-walk (`eval_signer_member`); tests non-head `[cust;ben]` |
| W6-002 Validity lower | **done** | host project + residual validity lower BE-009 |
| W6-003 valuePaidTo | **done** | host sum + residual **address-filtered sum** Z-fold (`eval_value_paid_to_ge`); tests non-first + multi-ben |
| W6-004 Vault datum | **done** | `data_vault_datum` / project + residual deadline eq |
| W6-005 Residual IR notes | **done** | `residual/residual-ir-nodes.md` (honest member/sum claims) |

## Dual-parse first milestones

| ID | Status | Evidence |
|----|--------|----------|
| W6-013 PasCard comments | **done** | `{…}` `(*…*)` + `wirth_accept.pascard` |
| W6-010 full Wirth begin/end | **partial** | deferred; teaching example notes |
| W6-020 AdaBasic END IF | **done** | dual-parse multi-line IF |
| W6-022 AdaBasic LET | **done** | optional LET sugar |
| W6-030 CardaLog bare Horn | **done** | bare fact/rule dual-parse + `payment_bare.clog` |
| W6-031 Goal `:-` residual | **partial** | parse only; no THRESHOLD drive yet |
| W6-040 Karda SCHEMA | **partial** | optional SCHEMA line |
| W6-042 Karda CONSTRAINT | **done** | CONSTRAINT alias of THRESHOLD |

## Vault staged demos

| ID | Status | Evidence |
|----|--------|----------|
| W6-050 Vault ADR | **done** | `VAULT-VESTED-SPEC.md` |
| W6-051 Host-fold ×4 | **done** | `examples/*/vault_host_fold.*` |
| W6-052 Fixture-residual ×4 | **partial** | PasCard fixture warn path; full vault S2 open |
| W6-053 Residual SC vault | **done** (substrate) | Residual_sc_pred multi-blob tests (not full Gemini surface) |
| W6-054 family-site vault | **done** | `docs/family-site/vault.html` |
| W6-055 status+suites | **done** | this file + suite snapshot |

## Other W6-011…045 not listed

**open** for later idiom waves (Wirth `:=`, FOR NEXT residual, full SQL/K spike, etc.)

---

## Goal complete? (AC cut)

| Check | State |
|-------|-------|
| W6-001…005 done or wontfix | **yes** (all done) |
| Dual-parse first milestones all 4 FEs | **yes** |
| Legacy surfaces green | **yes** |
| No Prolog/SQL/K product residual claim | **yes** |
| Vault S1 + residual substrate S3 | **yes** |
| Suites green | **yes** |

## Verification snapshot

| Suite | Result |
|-------|--------|
| kernel | 66 OK |
| backend | 38 OK |
| pascard | 257 OK |
| adabasic | 178 OK |
| karda | 175 OK |
| cardalog | 137 OK |
| c01-agreement | pass=5 |

## Session log

- Wave 0 status open.
- 6A: Sc_predicates + Residual_sc_pred + EqualsByteString BE-009.
- FE MMs: adabasic/karda/cardalog PASS; pascard hung GLM → coordinator finished comment dual-parse from in-progress worktree.
- Vault S1 demos + site page; residual SC via suite tests.
- Skeptic fix: W6-001 residual membership walk + W6-003 address-filtered sum fold; non-head/non-first BE-009 tests.
