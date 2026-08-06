# BE-010 — Determinism harness (documentation + in-tree tests)

**Updated:** 2026-08-06  

## What is covered

`make test-backend` includes:

- `compile: determinism same input×2` — identical UPLC text from two sequential `compile_from_cps` calls
- `compile: interleaved sequential determinism` — two distinct programs interleaved
- `compile: concurrent Domain mutex safety` — parallel compiles do not corrupt outcomes
- Mock backend determinism pairs

## CI path

Backend package tests run under `make test-backend` (and are part of broader `make test` when that target is green). Integration line should treat backend determinism failures as stop-ship for substrate merges.

## Not covered here

Cross-environment Nix repro of full CABOL golden corpus (M0 known fails remain inventoried separately).
