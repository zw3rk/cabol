# WO PasCard W11 — pluc ledger cost_report + product residual C01 surface

**Lane:** pascard · ACL: `src/pascard` `test/pascard` `examples/pascard` · `make test-pascard`

## Deliverable

### 1. Ledger-ish cost via pluc `--costs-stdout`

Extend `cost_report_json` (or add `cost_report_json_with_pluc`):

- Write UPLC text to temp file; run `pluc --costs-stdout --arg '(con unit ())'` (or Data unit if needed) on the program.
- Parse `({cpu: N | mem: M})` from output.
- JSON fields: `"cpu":N,"mem":M,"unit":"pluc-exunits"` when parse succeeds; else keep `"unit":"text-chars-not-ledger"` + uplc_chars.
- Tests: when `pluc` on PATH, cost report contains cpu/mem numbers > 0 for a simple residual; when missing, honest text-chars unit.

### 2. Product residual C01 surface path (NR-SC-DATA-CEK product rung)

Ship a **surface or smoke AST** C01 that evaluates via residual three-axis or redeemer∧deadline∧lovelace on SC Data (not only flat inject Host_eval):

- Prefer exported `eval_c01_residual_sc_data fx` that compiles residual three-axis and uses `evaluate_validator_with_data`.
- Tests: accept + reject-redeemer + reject-deadline + reject-lovelace.
- Document: this is residual product path; full lower-from-surface multi-require still partial.

### 3. Rename honesty

- Keep `blueprint_stub_json` name or add alias `blueprint_json` in mli pointing to same impl; document stub flag is false when pluc works.

### 4. Honesty

Do not mark PASC-3/5 full done in status. Commit `pascard(W11): …`.

## Verify

`make test-pascard`
