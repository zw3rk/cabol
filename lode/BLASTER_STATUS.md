# Blaster fixture status (machine-derived)

Generated: `2026-07-30T11:29:49Z` — **do not hand-edit**.
Regenerate: `make blaster-status` / `python3 scripts/blaster_status.py --write`.

Corpus: **24** fixtures; **product-closed: 10**.

Formal verification only. `bank_*` / `ctf_*` are proof-corpus fixture IDs.

| ID | path | fidelity | result | productClosed | status |
|----|------|----------|--------|---------------|--------|
| `ctf-01-sell-nft` | direct | exact | Valid | yes | product-closed |
| `ctf-02-vesting` | direct | exact | error | no | unverified |
| `ctf-03-multisig-treasury` | direct | exact | Valid | yes | product-closed |
| `ctf-04-tipjar` | direct | exact | Valid | yes | product-closed |
| `ctf-05-purchase-offer` | direct | exact | Valid | yes | product-closed |
| `ctf-06-tipjar-v2` | direct | exact | Falsified | no | unverified |
| `ctf-07-multisig-treasury-v2` | direct | exact | timeout | no | unverified |
| `ctf-08-lending` | direct | exact | Falsified | no | unverified |
| `ctf-09-multisig-treasury-v3` | direct | exact | Valid | yes | product-closed |
| `ctf-10-king-of-cardano` | direct | exact | timeout | no | unverified |
| `bank-00-core-invariant` | direct | exact | Valid | yes | product-closed |
| `bank-01-deposit` | refinement | narrow | not-run | no | pattern-closed |
| `bank-02-mutual-exclusion` | direct | exact | Valid | yes | product-closed |
| `bank-03-increase-balance` | direct | exact | Valid | yes | product-closed |
| `bank-04-lifecycle` | refinement | narrow | not-run | no | pattern-closed |
| `bank-05-misconfiguration` | refinement | narrow | not-run | no | pattern-closed |
| `bank-06-free-mint` | direct | exact | Falsified | no | unverified |
| `bank-07-no-mint-no-problem` | refinement | narrow | not-run | no | pattern-closed |
| `bank-08-self-collision` | refinement | narrow | not-run | no | pattern-closed |
| `bank-09-twin-bank` | refinement | narrow | not-run | no | pattern-closed |
| `bank-10-transfer` | refinement | vacuous | not-run | no | placeholder |
| `bank-11-cheques` | direct | exact | Valid | yes | product-closed |
| `bank-12-free-pass` | direct | exact | Valid | yes | product-closed |
| `bank-13-almost-there` | direct | exact | timeout | no | unverified |

## Open residual rows

- `ctf-02-vesting`: result=error
- `ctf-06-tipjar-v2`: result=Falsified
- `ctf-07-multisig-treasury-v2`: result=timeout
- `ctf-08-lending`: result=Falsified
- `ctf-10-king-of-cardano`: result=timeout
- `bank-01-deposit`: no universal_lift (anti-fake-close), result=not-run, no evidence digest
- `bank-04-lifecycle`: no universal_lift (anti-fake-close), result=not-run, no evidence digest
- `bank-05-misconfiguration`: no universal_lift (anti-fake-close), result=not-run, no evidence digest
- `bank-06-free-mint`: result=Falsified
- `bank-07-no-mint-no-problem`: no universal_lift (anti-fake-close), result=not-run, no evidence digest
- `bank-08-self-collision`: no universal_lift (anti-fake-close), result=not-run, no evidence digest
- `bank-09-twin-bank`: no universal_lift (anti-fake-close), result=not-run, no evidence digest
- `bank-10-transfer`: vacuous model, no universal_lift (anti-fake-close), result=not-run, no evidence digest
- `bank-13-almost-there`: result=timeout

