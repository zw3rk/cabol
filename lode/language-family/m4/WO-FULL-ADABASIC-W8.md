# WO AdaBasic W8 — CLI invoke + audit pack

**Lane:** adabasic · ACL: `src/adabasic` `test/adabasic` · `make test-adabasic`

## Deliverable

### 1. Product-ish invoke path

- If no main binary: add `src/adabasic/adabasic_main.ml` + dune installable or package-executable that:
  - reads a `.abas`/`.txt` file or stdin
  - parses surface
  - for Residual_sum programs: compile residual + print uplc_text length / ok
  - `--help` works
- Wire dune so `dune exec` or existing Makefile target can run it; test invokes the public API the CLI uses (or runs the binary if dune allows in tests).

If main already exists, extend it with residual-sum eval mode and tests.

### 2. Audit pack

- `test/adabasic/AUDIT-PREVIEW.md`: freeze-candidate section listing residual surface tests + known gaps (no Tx.Outputs FOR EACH).

### 3. Honesty

Commit `adabasic(W8): …`; ACL only; no goal-complete.

## Verify

`make test-adabasic`
