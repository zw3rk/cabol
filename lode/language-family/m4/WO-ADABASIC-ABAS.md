# WORK ORDER — AdaBasic ABAS-0…2 residual (GLM pane A)

**Dispatch identity:** the launcher-validated `CABOL_FE_ROOT`,
`CABOL_FE_TASK`, `CABOL_FE_BRANCH`, and `CABOL_FE_BASE` environment values.
**ACL write only:** `src/adabasic/` `test/adabasic/` `examples/adabasic/` (create examples dir if needed)  
**Do not touch:** other FE packages, `src/kernel`, `src/backend`

## Goal slice (pick ≥1; more if time)

1. **ABAS-0:** multi-line **EVALUATE … WHEN … END-EVALUATE** surface (or honest partial + located errors) **or** expand error corpus ≥25 located cases.
2. **ABAS-2:** strengthen C01 Sc_fixture accept/reject (surface or Basic_ir) with residual observational path if available; keep `make test-adabasic` green.
3. Optional: surface pretty covers new constructs.

## Acceptance

- `make test-adabasic` green; report count.
- Tests call shipped `Surface` / `Basic_ir` / compile entry points (no re-impl).
- Small commits; no `Co-authored-by` trailers.
- Note blockers honestly (do not fake CEK).

## Non-goals

PasCard/Karda/CardaLog; goal-complete claims; silent golden rewrites.
