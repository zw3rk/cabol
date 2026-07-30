# Blaster fixture status (machine-derived)

Generated: `2026-07-30T06:57:03Z` — **do not hand-edit**.
Regenerate: `make blaster-status` / `python3 scripts/blaster_status.py --write`.

Corpus: **24** fixtures; **product-closed: 0**.

Formal verification only. `bank_*` / `ctf_*` are proof-corpus fixture IDs.

| ID | path | fidelity | result | productClosed | status |
|----|------|----------|--------|---------------|--------|
| `ctf-01-sell-nft` | direct | exact | not-run | no | unverified |
| `ctf-02-vesting` | direct | exact | not-run | no | unverified |
| `ctf-03-multisig-treasury` | direct | exact | not-run | no | unverified |
| `ctf-04-tipjar` | direct | exact | not-run | no | unverified |
| `ctf-05-purchase-offer` | direct | exact | not-run | no | unverified |
| `ctf-06-tipjar-v2` | direct | exact | not-run | no | unverified |
| `ctf-07-multisig-treasury-v2` | direct | exact | not-run | no | unverified |
| `ctf-08-lending` | direct | exact | not-run | no | unverified |
| `ctf-09-multisig-treasury-v3` | direct | exact | not-run | no | unverified |
| `ctf-10-king-of-cardano` | direct | exact | not-run | no | unverified |
| `bank-00-core-invariant` | direct | exact | not-run | no | unverified |
| `bank-01-deposit` | refinement | narrow | not-run | no | pattern-closed |
| `bank-02-mutual-exclusion` | direct | exact | not-run | no | unverified |
| `bank-03-increase-balance` | direct | exact | not-run | no | unverified |
| `bank-04-lifecycle` | refinement | narrow | not-run | no | pattern-closed |
| `bank-05-misconfiguration` | refinement | narrow | not-run | no | pattern-closed |
| `bank-06-free-mint` | direct | exact | not-run | no | unverified |
| `bank-07-no-mint-no-problem` | refinement | narrow | not-run | no | pattern-closed |
| `bank-08-self-collision` | refinement | narrow | not-run | no | pattern-closed |
| `bank-09-twin-bank` | refinement | narrow | not-run | no | pattern-closed |
| `bank-10-transfer` | refinement | vacuous | not-run | no | placeholder |
| `bank-11-cheques` | direct | exact | not-run | no | unverified |
| `bank-12-free-pass` | direct | exact | not-run | no | unverified |
| `bank-13-almost-there` | direct | exact | not-run | no | unverified |

## Open residual rows

- `ctf-01-sell-nft`: result=not-run, no evidence digest
- `ctf-02-vesting`: result=not-run, no evidence digest
- `ctf-03-multisig-treasury`: result=not-run, no evidence digest
- `ctf-04-tipjar`: result=not-run, no evidence digest
- `ctf-05-purchase-offer`: result=not-run, no evidence digest
- `ctf-06-tipjar-v2`: result=not-run, no evidence digest
- `ctf-07-multisig-treasury-v2`: result=not-run, no evidence digest
- `ctf-08-lending`: result=not-run, no evidence digest
- `ctf-09-multisig-treasury-v3`: result=not-run, no evidence digest
- `ctf-10-king-of-cardano`: result=not-run, no evidence digest
- `bank-00-core-invariant`: result=not-run, no evidence digest
- `bank-01-deposit`: no universal_lift (anti-fake-close), result=not-run, no evidence digest
- `bank-02-mutual-exclusion`: result=not-run, no evidence digest
- `bank-03-increase-balance`: result=not-run, no evidence digest
- `bank-04-lifecycle`: no universal_lift (anti-fake-close), result=not-run, no evidence digest
- `bank-05-misconfiguration`: no universal_lift (anti-fake-close), result=not-run, no evidence digest
- `bank-06-free-mint`: result=not-run, no evidence digest
- `bank-07-no-mint-no-problem`: no universal_lift (anti-fake-close), result=not-run, no evidence digest
- `bank-08-self-collision`: no universal_lift (anti-fake-close), result=not-run, no evidence digest
- `bank-09-twin-bank`: no universal_lift (anti-fake-close), result=not-run, no evidence digest
- `bank-10-transfer`: vacuous model, no universal_lift (anti-fake-close), result=not-run, no evidence digest
- `bank-11-cheques`: result=not-run, no evidence digest
- `bank-12-free-pass`: result=not-run, no evidence digest
- `bank-13-almost-there`: result=not-run, no evidence digest

