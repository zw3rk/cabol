# Vested vault stages (W6-051…053)

| Stage | Paths | How to run |
|-------|-------|------------|
| S1 host-fold | `examples/*/vault_host_fold.*` (AdaBasic, PasCard, Karda, CardaLog) | `make examples-*` / FE compile |
| S2 fixture-residual | FE residual + fixture inject | fixture-residual warning (PasCard PASC-FIXTURE-RESIDUAL) |
| S3 residual SC | `Residual_sc_pred` + `Sc_predicates` tests | `make test-kernel` / `make test-backend` (W6-001…004) |

See `lode/language-family/VAULT-VESTED-SPEC.md`.
