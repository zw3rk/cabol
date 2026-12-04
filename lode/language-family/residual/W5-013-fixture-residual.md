# W5-013 — fixture residual opacity (honesty close)

**Status:** **done** under residual honesty bar (2026-08-07) — not full surface rewrite.

## Problem
PasCard C01/C06 residual often uses `with_sc_fixture` flat inject + BE-009. Claiming that as pure surface SC residual is theater.

## Product policy
1. **Product residual SC for CABOL family** remains `Residual_c01` + FE residual packages with observational BE-009.
2. **Fixture-residual** is a named mode: host injects flat ints; surface program is residual only on those vars unless a full SC Data walk is in the UPLC.
3. Compile/eval paths that use fixture inject must surface a **warning** or documented mode (W5-016).
4. Full removal of fixture inject (source-only SC Data decode for all surface requires) is **out of Wave-5 gating cut** — tracked as surface depth residual.

## Evidence
- `vocabulary.md` modes  
- `Backend_artifacts.residual_mode` / compile config  
- PasCard fixture residual warning (W5-016)  
- Tests: `test_w5_residual_mode_*` / pascard fixture warn tests  
