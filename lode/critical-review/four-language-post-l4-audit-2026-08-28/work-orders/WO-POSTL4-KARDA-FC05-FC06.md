# WORK ORDER — Karda / FC05+FC06 frozen-policy repair

**Lane:** karda  
**Cwd:** `/Users/angerman/Projects/zw3rk/cabol-karda`  
**Branch:** `family/karda-dev`  
**ACL:** `src/karda/`, `test/karda/`, `examples/karda/`, `examples/family/contracts/FC05-vault-claim-cancel/karda/`, `examples/family/contracts/FC06-htlc-hashlock/karda/`  
**Test target:** `make test-karda`, FC05/FC06 portfolio cells  
**Note:** Run **after** or **in parallel with** `WO-POSTL4-KARDA-FC00.md` only if FC00 changes do not conflict; prefer FC00 first.

## Goal

Implement frozen FC05 action dispatch and FC06 claim/refund in canonical Karda
array syntax through normal routes (FC01/FC03/FC05 flagship paths where
applicable). No line-scanner-only shortcuts. Separate claim/cancel files must
not be the sole qualification evidence for `vault-claim-cancel`.

## Acceptance

1. FC05 unknown-action rejection and claim/cancel dispatch executable.
2. FC06 refund path (deadline + seller) plus claim path (hashlock + buyer).
3. `make test-karda` green; portfolio FC05/FC06 pass.
4. No 0-of-1 teaching surrogates for policies that require unconditional or
   single-signer semantics.
5. No attribution trailers.

## Non-goals

- FC00 (separate WO)
- Cost optimization
