# M2 Slice 2 — KERN-009a rejection taxonomy subset

## Goal
Define a small typed rejection taxonomy for C01–C03 style failures (not free-form strings only).

## Deliver
1. `src/kernel/rejection.ml` + `.mli`:
   - type category = e.g. Auth | Value | Time | Datum | Redeemer | Phase1 | Other of string (keep small; match inventory/plan spirit)
   - type t = { category; code: string; message: string }
   - helpers: make, to_string, equal
2. Re-export via kernel.mli
3. 3+ unit tests in test/kernel
4. make build + make test-kernel green
5. PROGRESS.md update + commit

Rails: worktree only; no find /; no Blaster/Midnight; no push; no Co-authored-by.
