## CABOL HEAD residual defect review  
New IDs only; DEF-001…013 remain closed unless VERIFY produces counter-evidence.

| ID | Sev / Area | Defect / risk | Fix sketch |
|---|---|---|---|
| DEF-018 | **CRIT / kernel+backend** | **VERIFY**: multi-require surface CABOL → residual may still use `Residual_c01` CPS path, not full surface COBOL residualization. Paths: `kernel/residual_c01*`, `backend/cabol_surface*`. Product risk: “surface parity” claim is partial. | Add fixture: multi-require CABOL surface → residual IR; fail if CPS-only shortcut detected. Make surface lowering emit residual ops directly. |
| DEF-019 | **HIGH / blaster** | Banks 01/04/05/07/08 hybrid partial `bugInResidual`; only bank-09 full residual. Paths: `blaster/banks/*`. Product risk: residual guarantees inconsistent by bank. | Gate hybrid banks behind explicit flag; add residual conformance matrix; migrate 01/04/05/07/08 to full residual or mark non-product. |
| DEF-020 | **HIGH / pascard+kernel** | **VERIFY**: multi-asset `Map_ada` depth may be under-tested; possible empty-map theater beyond single-map cases. Paths: `backend/map_ada*`, `pascard/*`. Risk: silent loss of nested asset structure. | Property tests: depth ≥3 maps, empty map, duplicate keys, chooseList interaction. Require residual map equality. |
| DEF-021 | **HIGH / examples** | `examples/` only has extensive `pascard/`; `adabasic/karda/cardalog` thin/missing. Risk: users cannot validate family claims. | Add 3 runnable examples per language with README + CI smoke. |
| DEF-022 | **HIGH / lsp** | CABOL-only LSP; no FE language servers. Paths: `lsp/cabol/*`. Risk: editor/tooling gap blocks adoption. | Ship minimal LSP proxy: hover, diagnostics, completion for one FE surface; stub servers for AdaBasic/Karda/CardaLog. |
| DEF-023 | **HIGH / kernel+cardalog** | Multi-validator blueprints may not compose over residual `SC.OUTPUTS`. Risk: invalid residual states pass. | Add blueprint validator registry; negative tests for conflicting validators and missing outputs. |
| DEF-024 | **MED / docs** | `pascard/README.md` still says “ScriptContext field access / real C01 — Later” while residual SC exists in tests. Risk: doc drift / trust. | Update README to current support matrix; link tests and fixtures. |
| DEF-025 | **MED / kernel** | Inputs list exists, but residual policy for missing/optional/duplicate inputs is underspecified. Paths: `kernel/inputs*`. Risk: nondeterministic residual families. | Write input policy spec; add tests: absent, duplicate, malformed inputs. |
| DEF-026 | **MED / tooling** | Green suites may hide skipped paths, especially hybrid banks, source-map-off paths, and FE surfaces. Risk: false confidence. | Add CI `--no-skips` mode or publish skip manifest; list skipped IDs in report. |
| DEF-027 | **MED / backend** | `chooseList` semantics under residual banks, fee-field walks, and multi-asset maps unclear. Risk: surprising output ordering/selection. | Define deterministic selection rule; golden tests across banks. |
| DEF-028 | **MED / backend+blaster** | Fee-field legacy walks may leak into residual outputs. Related: DEF-017. Risk: invalid financial metadata. | Deprecate or canonicalize fee field; add walk tests ensuring no legacy leakage. |
| DEF-029 | **MED / kernel** | Process ACL enforcement on residual `SC.OUTPUTS` not evidenced. Risk: unauthorized residual propagation. | Add ACL check in output residualization; negative tests for denied process paths. |
| DEF-030 | **LOW / tooling** | `c01-agreement` pass=5 is narrow. Paths: `tests/c01_agreement*`. Risk: agreement coverage remains shallow. | Expand matrix: multi-require, multi-asset, bank hybrids, negative fixtures. |
| DEF-031 | **LOW / docs** | Karda docs and PasCard unroll docs still lag. Related: DEF-014/016. Risk: onboarding friction. | Sync docs with recursive Constr-row and recursive surface behavior. |
| DEF-032 | **LOW / tooling** | `emit_source_map=false` honesty is correct but obscures residual provenance in debug. Risk: harder defect triage. | Add debug flag and doc note; optional source-map emit for local runs. |

## Next-step goals, ordered

1. **G1 Surface residual truth** — DoD: multi-require CABOL surface fixture residualizes without CPS-only shortcut; DEF-018 closed.
2. **G2 Blaster residual parity** — DoD: banks 01/04/05/07/08 either full residual or explicitly gated; conformance matrix in CI.
3. **G3 Example credibility** — DoD: `examples/adabasic`, `examples/karda`, `examples/cardalog` each have 3 CI-tested runnable samples.
4. **G4 Residual policy hardening** — DoD: inputs, chooseList, ACL, multi-validator blueprints have specs and negative tests.
5. **G5 LSP beachhead** — DoD: CABOL LSP provides diagnostics/hover/completion for one FE surface; FE stubs registered.
6. **G6 Doc/test trust** — DoD: README drift fixed; skip manifest published; `c01-agreement` pass count ≥10.

## Top 10 quick wins

1. Fix `pascard/README.md` SC/C01 “Later” drift — DEF-024.  
2. Add `examples/adabasic/hello` — DEF-021.  
3. Add `examples/karda/constr_row_recursive` — DEF-021.  
4. Add `examples/cardalog/sc_outputs` — DEF-021.  
5. Add multi-require surface fixture for DEF-018 VERIFY.  
6. Add `Map_ada` depth-3 and empty-map tests — DEF-020.  
7. Add `chooseList` golden tests — DEF-027.  
8. Add ACL denial test for `SC.OUTPUTS` — DEF-029.  
9. Publish test skip manifest — DEF-026.  
10. Add fee-field canonicalization note/tests — DEF-028.
