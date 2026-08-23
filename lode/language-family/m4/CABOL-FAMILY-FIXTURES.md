# CABOL family fixtures on shared backend (M4 / ADR-032)

**Updated:** 2026-08-06  
**Purpose:** Representative CABOL contracts compiled through the shared
`compile_from_cps` backend must produce byte-identical UPLC on repeated builds
for the family fixture set. The removed `CABOL_LEGACY_COMPILE` route is not a
comparison leg.

## Fixture set (C00–C06 thematic mapping)

| ID | Theme | CABOL source |
|----|-------|----------------|
| C00 | Always-accept | `test/contracts/always_accept.cabol` |
| C01-arith | Arithmetic / policy-shaped | `test/contracts/arithmetic_check.cabol` |
| C02-assert | Assert / multi-condition | `test/contracts/assert_test.cabol` |
| C03-nft | Mint / non-spending flavour | `examples/nft-minting-example.cabol` |
| C04-stake | Staking / multi-party | `examples/defi-staking-example.cabol` |
| C05-array | Collection / bounds flavour | `test/contracts/array_test.cabol` |
| C06-assert-mint | Minted value assert | `test/contracts/assert_minted_value_test.cabol` |

These are **existing monorepo contracts** used as family-fixture stand-ins
until dedicated C01–C06 CABOL ports land. Gate: backend repeat-build UPLC
identity.

## How to run

```bash
make test-class-a-family
# or:
./lode/language-family/m4/scripts/class-a-family-fixtures.sh
```

Log artifact for goal verification: `{SCRATCH}/phase-c-cabol.log`.
