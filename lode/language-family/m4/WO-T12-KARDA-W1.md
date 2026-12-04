# WO T12 Karda W1 — K3 surface language + K4 product CLI

**Lane:** karda  
**ACL:** `src/karda` `test/karda`  
**Test:** `make test-karda`

## Goal IDs

**K3** surface language · **K4** product CLI

## Deliverable

### K3 — minimal surface

1. Line-oriented or small RD surface for table/query/residual threshold, e.g.:

```text
TABLE t
ROW a 10
ROW b 20
THRESHOLD 25
```

2. Parse → residual list-walk or existing bulk residual; pretty/round-trip test.
3. Public API used by tests (not ad-hoc strings only in test file).

### K4 — CLI

1. `karda_main.ml` + dune `public_name karda` (compile/eval/cost/version).
2. `test/karda/dune` **deps** on `karda_main.exe` so CLI tests **do not Skip**.
3. Tests: version exit 0; compile residual path; optional cost when pluc present.

## Non-goals

Recursive table kernels (K1); multi-column (K2) — later wave after X6.

## Commit

`karda(T12-W1): surface language (K3) + product CLI (K4)`

## Report

IDS_ADVANCED: K3, K4 · RESIDUALS: … · GLM_MODEL: …
