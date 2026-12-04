# Legacy AdaBasic archive (non-build)

These files use the **retired** ABAS-0 `PROGRAM` line surface (host-fold teaching,
residual SC sugar, MAP/TX_OUTPUTS stand-ins, the historically optional
`END IF`, etc.). They are kept for historical audit only. The archived source
now includes `END IF`; current parsers reject the omitted form.

Two strata live here; neither is compiled by `make examples-adabasic`:

1. **Retired PROGRAM surface** — ABAS-0 line programs (host-fold teaching,
   residual SC sugar, MAP/TX_OUTPUTS stand-ins). Unreachable from the public
   `adabasic` CLI after surface retirement (2026-08-27).
2. **Historical CONTRACT name-route fixtures** — `shared_paid_to.abas` and
   `shared_signer_count.abas`. Bodies are ACCEPT-only and do **not** enforce
   the policies their filenames suggest. They are check-only/historical
   inventory, pending a general paid-to / signer-count structural lowerer.

Use canonical `CONTRACT … END CONTRACT` product examples in the parent
directory (`always_accept.abas`, `shared_signer.abas`,
`shared_valid_from.abas`), or `adabasic compile-contract` /
`adabasic contract compile` for family FC ports.

Lanes 99 r19-r22 deleted the older-route lowering (r19: narrowing /
record / legs compilers; r22: the cardano-policy lowering, the FC03
count/signer lowering and the teaching `Basic_ir` compile/eval fallback
behind the retired `Surface` arm): these samples refuse with
`ABAS-CLI-LEGACY-RETIRE` on the CLI (`ABAS-SURFACE-RETIRED` through
the installed facade — legs name the older PROGRAM surface
generically, bare `PROGRAM` sources retire at the `Surface` head),
exit 1, no artifact — recorded-gap refusals, not rewrites (the
archive's purpose is the retired surface itself).

See `lode/language-family/SURFACE-RETIREMENT-POLICY.md`.
