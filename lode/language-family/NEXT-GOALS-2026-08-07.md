# Next-step goals — post product-hard (2026-08-07)

**Sources:**
- DeepSeek family site: `docs/family-site/`
- qwen3.8-max code review: [`../critical-review/qwen38-code-review-next.md`](../critical-review/qwen38-code-review-next.md)
- Closed product-hard: [`PRODUCT-HARD-STATUS.md`](./PRODUCT-HARD-STATUS.md) (DEF-001…013)
- Residual LOW polish: DEF-014…017 in [`T12-DEFECTS-2026-08-07.md`](./T12-DEFECTS-2026-08-07.md)

Legend: **CRIT** / **HIGH** / **MED** / **LOW** / **VERIFY**

---

## Executive snapshot

| Track | State |
|-------|--------|
| Product-hard residual parity (DEF-001…013) | **closed** |
| Family static site | **shipped** under `docs/family-site/` |
| Next risk surface | docs drift, thin FE examples, CABOL-only LSP, Blaster hybrid banks, residual policy depth |

---

## Defect backlog (new IDs; DEF-001…013 stay closed)

| ID | Sev | Area | Title |
|----|-----|------|-------|
| **DEF-018** | CRIT / VERIFY | kernel+backend | Multi-require **CABOL surface** → residual may still be Residual_c01 CPS shortcut, not full surface residualization |
| **DEF-019** | HIGH | blaster | Banks 01/04/05/07/08 hybrid partial `bugInResidual`; only bank-09 full residual |
| **DEF-020** | HIGH / VERIFY | kernel+backend | Map_ada multi-asset depth under-tested (empty/nested/dup keys) |
| **DEF-021** | HIGH | examples | `examples/` deep for pascard only; adabasic/karda/cardalog thin/missing |
| **DEF-022** | HIGH | lsp | CABOL-only LSP; no FE language servers |
| **DEF-023** | HIGH | backend+FEs | Multi-validator blueprint composition over residual SC.OUTPUTS unproven |
| **DEF-024** | MED | pascard docs | README still says SC/C01 “Later” while residual SC tests exist |
| **DEF-025** | MED | kernel | Inputs-list residual policy (absent/dup/malformed) underspecified |
| **DEF-026** | MED | tooling | Suite green may hide Skip paths; no skip manifest |
| **DEF-027** | MED | backend | chooseList / deterministic selection under residual walks |
| **DEF-028** | MED | backend | Fee-field legacy walks (extends DEF-017) |
| **DEF-029** | MED | process | Residual SC ACL / process path evidence thin |
| **DEF-030** | LOW | family | c01-agreement pass=5 narrow coverage |
| **DEF-031** | LOW | docs | Karda/PasCard doc lag (extends DEF-014/016) |
| **DEF-032** | LOW | tooling | emit_source_map=false honesty vs debug provenance |

Full writeup with fix sketches: `lode/critical-review/qwen38-code-review-next.md`.

---

## Ordered next goals

| # | Goal | DoD (one line) |
|---|------|----------------|
| **G1** Surface residual truth | Multi-require CABOL surface fixture residualizes without CPS-only shortcut; DEF-018 closed or wontfix with evidence |
| **G2** Blaster residual parity | Banks 01/04/05/07/08 full residual **or** explicitly gated non-product; CI conformance matrix |
| **G3** Example credibility | `examples/{adabasic,karda,cardalog}` each ≥3 CI-tested samples + README |
| **G4** Residual policy hardening | Inputs / chooseList / multi-validator blueprint specs + negative tests |
| **G5** LSP beachhead | Diagnostics/hover for ≥1 FE surface **or** documented multi-year deferral in readiness matrix |
| **G6** Doc/test trust | DEF-024 + skip manifest + c01-agreement breadth ≥10 cases |

---

## Top 10 quick wins

1. Fix `examples/pascard/README.md` SC/C01 “Later” drift (**DEF-024**)  
2. Add `examples/adabasic/` hello + SC.OUTPUTS residual sample (**DEF-021**)  
3. Add `examples/karda/` TABLE residual sample (**DEF-021**)  
4. Add `examples/cardalog/` FACT/THRESHOLD + SC outputs sample (**DEF-021**)  
5. Multi-require surface residual VERIFY fixture (**DEF-018**)  
6. Map_ada depth-3 + empty-map property tests (**DEF-020**)  
7. chooseList golden tests (**DEF-027**)  
8. Publish OUnit skip manifest in CI (**DEF-026**)  
9. Fee-field canonicalization note + walk tests (**DEF-028** / DEF-017)  
10. Sync Karda package docs with Constr-row recursive (**DEF-014** / DEF-031)

---

## Family site

| Path | Role |
|------|------|
| `docs/family-site/index.html` | Hub + four language cards + residual bar |
| `docs/family-site/matrix.html` | Feature completeness matrix (LSP, CLI, residual SC, …) |
| `docs/family-site/{pascard,adabasic,karda,cardalog}.html` | Per-language pages + examples |
| `docs/family-site/assets/site.css` | Theme |
| `docs/family-site/assets/highlight.js` | Client dialect highlighter |
| `docs/family-site/README.md` | Local serve instructions |

```bash
cd docs/family-site && python3 -m http.server 8765
# open http://127.0.0.1:8765/
```

Authored primarily via **DeepSeek lane** (index pro; assets+langs flash); controller honesty fix on hub (no fake cabol.dev / DISPLAY sample).

---

## Out of scope (do not re-open without evidence)

- Product-hard DEF-001…013 as CRIT reopen without VERIFY counter-evidence  
- Full commercial ISO Pascal / BASIC / Datalog  
- Public release train without permission
