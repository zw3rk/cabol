# WORK ORDER — AdaBasic / FC05+FC06 frozen-policy repair

**Lane:** adabasic  
**Cwd:** `/Users/angerman/Projects/zw3rk/cabol-adabasic`  
**Branch:** `family/adabasic-dev` (merged `a2bb4afff`; preserves `1a9d4310`, `f168619a`)  
**ACL:** `src/adabasic/`, `test/adabasic/`, `examples/adabasic/`, `examples/family/contracts/FC05-vault-claim-cancel/adabasic/`, `examples/family/contracts/FC06-htlc-hashlock/adabasic/`  
**Test target:** `make test-adabasic`, FC05/FC06 portfolio cells

## Goal

Same frozen FC05/FC06 law as the dossier (claim/cancel action dispatch; HTLC
claim+refund with hashlock/deadline checks). Use canonical CONTRACT surface
only — no legacy PROGRAM. Preserve surface-retirement routing.

## Acceptance

1. FC05/FC06 AdaBasic family ports satisfy action dispatch + refund paths.
2. `make test-adabasic` green; portfolio FC05/FC06 vectors pass.
3. Unknown-action rejection is executable through shipped CLI.
4. No attribution trailers.

## Non-goals

- Resurrecting PROGRAM surface
- Controller harness edits
