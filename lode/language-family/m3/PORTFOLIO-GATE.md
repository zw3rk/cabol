# M3 portfolio gate (ADR-030) — decision record

**Date:** 2026-08-06 (refreshed programme residual drive)  
**Integration tip context:** language-family programme residual + ambitious MVP  
**Authority:** PROGRAMME-PLAN §M3 portfolio gate / ADR-030  

## Decisions

| Frontend | Decision | Rationale |
|----------|----------|-----------|
| **PasCard** | **Continue product track** | C01/C06 compile + BE-009 observational accept+reject on SC-fixture residual paths; Menhir surface; CLI + check green |
| **AdaBasic** | **Keep prototype** | ABAS-0…2 surface + BE-009 C01 SC + source_map; not product-ready full BASIC |
| **Karda** | **Keep prototype**; **Karda-as-library** permitted (S5 cost miss) | ArrayCore host + scalar residual BE-009; bulk UPLC not claimed |
| **CardaLog** | **Keep prototype**; prefer **off-chain planner + on-chain witness recheck** | RelCore finite; vault accept/reject BE-009; no unbounded Prolog-in-UPLC |

## Explicit non-promotions

No A/C/D product-track status before **M4** portfolio gate (and only if owners assign capacity).

## Semantic exit honesty

| Class | Status |
|-------|--------|
| C00 / residual peq / C01 SC-fixture residual / C06 residual mint | **Exercised** — empty known divergence under Unit dummy after flat inject |
| C02 residual multi-sig (n_signers PLte) | **Exercised** residual path |
| C02-msig-sc / C05 full / SC-decode CEK | **Blocked** — see `m1/BE-009-CONF.md` |

## Evidence anchors

- `make test-pascard` — C01/C06 live SC accept+reject
- `make test-adabasic` / `test-cardalog` / `test-karda` — prototype BE-009
- `test/family/test_c01_agreement.ml` — observational PasCard↔CABOL
- `m1/BE-009-CONF.md`

## Next

M4: deepen surface C02/C03 examples; re-open A/C/D only per capacity.
