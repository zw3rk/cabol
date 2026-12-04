# CABOL family multi-language contract portfolio (Wave 10)

Comparable smart contracts across **CABOL + PasCard + AdaBasic + CardaLog + Karda**,
seeded from Aiken/OpShin/Scalus CABOL examples.

| Doc | Role |
|-----|------|
| [PORTFOLIO.md](./PORTFOLIO.md) | Contract index + port status |
| [DEFECTS.md](./DEFECTS.md) | Living defect matrix (expose) |
| [EXPOSE.md](./EXPOSE.md) | Language review narrative |
| `contracts/FC*/` | SPEC, CABOL ref, per-language ports |

## Quick smoke

```bash
make test-family-portfolio   # observational BE-009 on residual ports
make test-pascard test-adabasic test-karda test-cardalog
```

## Anti-claims

No LINQ, no CardaSQL, no full SQL residual, no unbounded Prolog.
NOT-APPLICABLE + defect beats fake residual theater.
