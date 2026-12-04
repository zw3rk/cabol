# WORK ORDER — PasCard programme residual (M4 depth)

**Pane:** B / launcher-validated `CABOL_FE_*` task identity
**ACL:** only `src/pascard/`, `test/pascard/`, `examples/pascard/`  
**Do not** mark programme goal complete. Commit often.

## Goal

M4 product depth residual: surface C02 multi-sig teaching example + BE-009
observational accept+reject (residual `n_signers` / threshold — **not** full
SC signatory list). Keep No_fields / no TSelect.

## Acceptance

1. Add `examples/pascard/c02_msig_threshold.pascard` (or equivalent surface file)
   that encodes threshold multi-sig teaching policy (require-le present threshold
   or bound/list inject already supported).
2. Tests that call **shipped** `Parse.of_file` / `compile_program` /
   `eval_with_sc_fixture` or residual eval: accept when present≥threshold;
   Failure when short.
3. `make test-pascard` green. Commit with clear message.

## Non-goals

SC-decode, Constr field extract, full ISO Pascal, programme complete flag.
