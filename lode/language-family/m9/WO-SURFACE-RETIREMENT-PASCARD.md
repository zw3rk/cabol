# WORK ORDER — PasCard surface retirement (v2 only)

> **Dispatch status:** Historical record only; not dispatchable. This accepted
> retirement packet records its original lane identity; do not rerun it there.

**Lane:** PasCard
**Cwd / worktree:** `/Users/angerman/Projects/zw3rk/cabol-pascard`
**Branch:** `family/pascard-dev`
**ACL (write only):** `src/pascard`, `test/pascard`, `examples/pascard`
**Policy:** [`../SURFACE-RETIREMENT-POLICY.md`](../SURFACE-RETIREMENT-POLICY.md)
**Test target:** `make test-pascard` + `make examples-pascard`

## Goal

Make Menhir **v2** the only product surface. Remove v1 line DSL, Wirth teaching
parser path, and RD fallback from public `pascard compile|check|parse`.

## Must do

1. **CLI:** Drop `--language-version`; v2 is implicit. Reject sources that lack
   `plutus v3` + `params Context` script-record shape with located errors.
2. **Migrate** `examples/pascard/*.pascard` and `examples/family/contracts/*/pascard/*`
   to v2 Pascal (see `canonical_claim_v2.pascard`, `canonical_threshold_v2.pascard`,
   `canonical_recovery_vault.pascard`).
3. **Archive** unmigratable teaching samples (Wirth portfolio, line-only residual
   stubs) under `examples/pascard/legacy/` — no Makefile target compiles them.
4. **Extend v2** where family needs it: FC05 Claim/Cancel (`canonical_recovery_vault`
   pattern), non-flagship examples that are still product claims.
5. **Delete or unreachable:** `residual_sc_surface` line DSL as public entry,
   `parse_rd` product fallback, v1-only smoke paths.
6. **Tests:** Rewrite fixtures; pin new artifact sizes honestly (accept larger UPLC).

## Acceptance

- `pascard compile` on every non-legacy example succeeds without version flags.
- `pascard compile` on v1 line syntax fails with stable located code (not RD).
- `make test-pascard` and `make examples-pascard` pass with zero SKIP for legacy.
- README documents v2-only surface; v1 mentioned only under `legacy/`.

## Non-goals

- ISO Pascal completeness
- Substrate/kernel changes (separate WO if needed)
