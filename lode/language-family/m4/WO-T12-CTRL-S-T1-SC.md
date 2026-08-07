# WO T12 Controller — S-T1-SC (X2) shared SC list + Value materialization

**Owner:** controller (not an FE lane)  
**ACL (write):** `src/kernel` `src/backend` (only if CEK needs builtins) `test/kernel` `test/backend`  
**Test:** `make test-kernel` (+ `make test-backend` if CEK touched)

## Goal ID

**X2** — Shared SC list / multi-asset Value materialization for residual CEK.

## Context

Residual-bar fixtures still teach lovelace via fee-field hacks. Tier-1 FE claims
(A1 Tx.Outputs residual, L2 SC relations, deeper PasCard SC) need **real list
fields** on shared ScriptContext Data blobs.

## Deliverable

1. Extend `Sc_fixture` (or successor) so Spending fixtures encode:
   - at least one **outputs** (or inputs) list entry with address + **Value**
     carrying lovelace (and optionally one non-ADA asset);
   - keep existing redeemer / datum / deadline teaching fields working.
2. Document field indices / Constr path for residual walkers (kernel mli or short
   comment block in `sc_fixture.ml`).
3. Tests: encode → decode or project lovelace from list path; accept fixture vs
   reject fixture differ on list content.
4. Do **not** break existing PasCard/AdaBasic residual SC tests (run
   `make test-pascard` / `make test-adabasic` smoke after if time).

## Non-goals

FE packages; unbounded recursion (X6); full V3 multi-input product corpus.

## Done when

- Kernel tests green; evidence names in commit message.
- `TIER12-RESIDUAL-STATUS.md` X2 → partial or done with test names.

## Commit

`kernel(T12): S-T1-SC shared outputs/Value fixtures for residual CEK (X2)`
