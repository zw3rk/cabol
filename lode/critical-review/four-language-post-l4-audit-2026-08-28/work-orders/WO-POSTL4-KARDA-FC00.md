# WORK ORDER — Karda / FC00 always-accept repair

**Lane:** karda  
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-karda`  
**Branch:** `family/karda-dev`  
**ACL (write only):** `src/karda/`, `test/karda/`, `examples/karda/`, `examples/family/contracts/FC00-always-accept/karda/`  
**Test target:** `make test-karda` and family portfolio cell for FC00  
**Base tip:** controller merge at `e8533e967` (lane fast-forwarded)

## Goal

Replace the forbidden Karda FC00 `0-of-1` threshold surrogate in
`examples/family/contracts/FC00-always-accept/karda/port.karda` with a
true-to-form unconditional always-accept policy through Karda's **normal array
canonical route** (not a teaching threshold count, not a vector-leg `&/ ()`
shortcut, not a scanner-only path).

The program must still be a genuine on-chain residual that reads
ScriptContext and accepts every valid Spending context while wrong-purpose and
malformed contexts reject through the shared boundary.

## Acceptance (must all hold)

1. `examples/family/contracts/FC00-always-accept/karda/port.karda` no longer
   uses `count >= 0` / 0-of-1 threshold semantics; use the enrolled
   always-accept specialization (`require-always-accept` or equivalent canonical
   Karda route documented in `src/karda/family_policy.ml` / `surface.ml`).
2. `make test-karda` green; FC00 family portfolio vectors accept/reject match
   the census oracle for Karda.
3. Compiled artifact for FC00 Karda is materially smaller than the current
   ~56k threshold pipeline (honest residual, not bloated threshold lowering).
4. Update `examples/family/contracts/FC00-always-accept/SPEC.md` or STATUS only
   if the on-chain semantics description changes (minimal delta).
5. Tests call shipped `karda compile` / eval entry points only.

## Non-goals

- FC05/FC06 (separate work orders)
- Controller cwd edits
- Co-authored-by / Generated-by trailers
- Cost-driven lowering optimization

## Handoff

Green `make test-karda`, commit hash on `family/karda-dev`, one-line note if
any frozen-policy gate remains blocked.
