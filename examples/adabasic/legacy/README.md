# Legacy AdaBasic PROGRAM archive (non-build)

These files use the **retired** ABAS-0 `PROGRAM` line surface (host-fold teaching,
residual SC sugar, MAP/TX_OUTPUTS stand-ins, the historically optional
`END IF`, etc.). They are kept for historical audit only. The archived source
now includes `END IF`; current parsers reject the omitted form.

They are **not** compiled by `make examples-adabasic` and are **not** reachable
from the public `adabasic` CLI after surface retirement (2026-08-27). Use
canonical `CONTRACT … END CONTRACT` in the parent directory, or
`adabasic compile-contract` / `adabasic contract compile` for family FC ports.

See `lode/language-family/SURFACE-RETIREMENT-POLICY.md`.
