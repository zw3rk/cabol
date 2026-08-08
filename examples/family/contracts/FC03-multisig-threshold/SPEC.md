# FC03 — Multisig N-of-M

**Tier:** T2 | **Purpose:** SPENDING | **Seed:** `examples/aiken/multisig.cabol`

## Policy

Accept iff at least two of the three authorized signers (`a1`, `a2`, `a3`)
appear in `txInfo.signatories`.

## Observational scenarios

| id | signers | expect |
|----|---------|--------|
| accept_2_of_3 | [a1, a2] | accept |
| reject_1_of_3 | [a1] | reject |

## FE residual map

FC03 has a real residual smart-contract program in all four FEs:

| FE | Residual program |
|----|------------------|
| PasCard | `port.pascard` |
| AdaBasic | `port.abas` |
| CardaLog | `port.clog` |
| Karda | `port.karda` |

The family harness compiles each program through its FE API and checks both
the positive 2-of-3 and negative 1-of-3 observation. This is flagship
residual evidence, not evidence that the complete normal-parser pipeline has
been demonstrated for every language surface.

Hardened validation rejects duplicate validity and payment clauses, enforces
backend N-of-M preconditions, and applies strict signer-count token validation
in PasCard and CardaLog. Residual routing is order-independent and fail-closed.
