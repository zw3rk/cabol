# Blaster fixture status (machine-derived)

Generated: `2026-11-30T01:49:22Z` — **do not hand-edit**.
Regenerate: `make blaster-status` / `python3 scripts/blaster_status.py --write`.

Corpus: **24** fixtures; **product-closed: 0**.

Formal-verification corpus (historical evidence only; 0/24 product-closed current — see registry below). `bank_*` / `ctf_*` are proof-corpus fixture IDs.

`productPath` (direct|refinement) replaced the overloaded `fidelity` field
(exact→direct, lifted→refinement). `residualRejectCount` is the CEK residual
REJECT strength proxy (renamed from procedureRejectCount; same value);
`residualFidelity` (none/thin/moderate/strong) is a machine reject-count grade,
NOT the subjective High/Medium/Low writeup grade in
`lode/BLASTER_CORPUS_WRITEUP.md`. `bugInResidual` (yes/partial/no) is the
declared attack-localization grade from `lode/BLASTER_HYP_RESIDUAL.md`
(where the exploit is actually enforced): hybrid residual banks 01/04/05/07/08
are **partial** — their residual CEK does not fully re-check owner/forge/
config/token-escape semantics; those live mainly in theorem hyps (R4 label).
`pinSpecDirection` (both|reverse-only|forward-only|none) is the declared
PinSpec transport direction set: `both` for hybrid banks, `reverse-only`
for bank-10 (forward is Falsified by proof; counterexample recorded in
`test/blaster_evidence/bank-10-transfer-pinspec-falsified.json`) and bank-09.
Bank-09 is architecture-locked as `freeLeafStatus=hard-deferred-by-proof`
and `universalLiftRebuild=trusted-digest-only`: its committed free-leaf/UL
evidence is research provenance; not a product path — product closure
requires the fully sealed universallift-rebuild-v2 receipt like every
residual bank.

| ID | path | residualReject | residualFidelity | bugInResidual | pinSpecDir | result | productClosed | status |
|----|------|----------------|------------------|---------------|------------|--------|---------------|--------|
| `ctf-01-sell-nft` | direct | 1 | thin | yes | none | stale | no | unverified |
| `ctf-02-vesting` | direct | 1 | thin | yes | none | stale | no | unverified |
| `ctf-03-multisig-treasury` | direct | 5 | moderate | yes | none | stale | no | unverified |
| `ctf-04-tipjar` | direct | 2 | thin | partial | none | stale | no | unverified |
| `ctf-05-purchase-offer` | direct | 1 | thin | yes | none | stale | no | unverified |
| `ctf-06-tipjar-v2` | direct | 4 | moderate | partial | none | stale | no | unverified |
| `ctf-07-multisig-treasury-v2` | direct | 5 | moderate | yes | none | stale | no | unverified |
| `ctf-08-lending` | direct | 3 | thin | yes | none | stale | no | unverified |
| `ctf-09-multisig-treasury-v3` | direct | 4 | moderate | yes | none | stale | no | unverified |
| `ctf-10-king-of-cardano` | direct | 3 | thin | yes | none | stale | no | unverified |
| `bank-00-core-invariant` | direct | 4 | moderate | yes | none | stale | no | unverified |
| `bank-01-deposit` | refinement | 6 | moderate | partial | both | stale | no | pattern-closed |
| `bank-02-mutual-exclusion` | direct | 3 | thin | yes | none | stale | no | unverified |
| `bank-03-increase-balance` | direct | 3 | thin | yes | none | stale | no | unverified |
| `bank-04-lifecycle` | refinement | 5 | moderate | partial | both | stale | no | pattern-closed |
| `bank-05-misconfiguration` | refinement | 5 | moderate | partial | both | stale | no | pattern-closed |
| `bank-06-free-mint` | direct | 2 | thin | partial | none | stale | no | unverified |
| `bank-07-no-mint-no-problem` | refinement | 6 | moderate | partial | both | stale | no | pattern-closed |
| `bank-08-self-collision` | refinement | 6 | moderate | partial | both | stale | no | pattern-closed |
| `bank-09-twin-bank` | refinement | 10 | strong | yes | reverse-only | stale | no | pattern-closed |
| `bank-10-transfer` | refinement | 7 | moderate | partial | reverse-only | stale | no | pattern-closed |
| `bank-11-cheques` | direct | 5 | moderate | yes | none | stale | no | unverified |
| `bank-12-free-pass` | direct | 6 | moderate | yes | none | stale | no | unverified |
| `bank-13-almost-there` | direct | 8 | strong | partial | none | stale | no | unverified |

## Open residual rows

- `ctf-01-sell-nft`: legacy-unsealed receipt: source hash mismatch, result=stale
- `ctf-02-vesting`: legacy-unsealed receipt: source hash mismatch, result=stale
- `ctf-03-multisig-treasury`: legacy-unsealed receipt: source hash mismatch, result=stale
- `ctf-04-tipjar`: legacy-unsealed receipt: source hash mismatch, result=stale
- `ctf-05-purchase-offer`: legacy-unsealed receipt: source hash mismatch, result=stale
- `ctf-06-tipjar-v2`: legacy-unsealed receipt: source hash mismatch, result=stale
- `ctf-07-multisig-treasury-v2`: legacy-unsealed receipt: source hash mismatch, result=stale
- `ctf-08-lending`: legacy-unsealed receipt: source hash mismatch, result=stale
- `ctf-09-multisig-treasury-v3`: legacy-unsealed receipt: source hash mismatch, result=stale
- `ctf-10-king-of-cardano`: legacy-unsealed receipt: source hash mismatch, result=stale
- `bank-00-core-invariant`: legacy-unsealed receipt: source hash mismatch, result=stale
- `bank-01-deposit`: legacy-unsealed receipt: source hash mismatch, result=stale
- `bank-02-mutual-exclusion`: legacy-unsealed receipt: source hash mismatch, result=stale
- `bank-03-increase-balance`: legacy-unsealed receipt: source hash mismatch, result=stale
- `bank-04-lifecycle`: legacy-unsealed receipt: source hash mismatch, result=stale
- `bank-05-misconfiguration`: legacy-unsealed receipt: source hash mismatch, result=stale
- `bank-06-free-mint`: legacy-unsealed receipt: source hash mismatch, result=stale
- `bank-07-no-mint-no-problem`: legacy-unsealed receipt: source hash mismatch, result=stale
- `bank-08-self-collision`: legacy-unsealed receipt: source hash mismatch, result=stale
- `bank-09-twin-bank`: legacy-unsealed receipt: source hash mismatch, result=stale
- `bank-10-transfer`: legacy-unsealed receipt: source hash mismatch, result=stale
- `bank-11-cheques`: legacy-unsealed receipt: source hash mismatch, result=stale
- `bank-12-free-pass`: legacy-unsealed receipt: source hash mismatch, result=stale
- `bank-13-almost-there`: legacy-unsealed receipt: source hash mismatch, result=stale

## Residual strength (REJECT-count proxy)

`residualFidelity` bands: none=0, thin=1–3, moderate=4–7, strong≥8. This is a coarse REJECT-count signal, not the per-contract subjective grade in `BLASTER_CORPUS_WRITEUP.md`.

- **strong**: bank-09-twin-bank (10), bank-13-almost-there (8)
- **moderate**: ctf-03-multisig-treasury (5), ctf-06-tipjar-v2 (4), ctf-07-multisig-treasury-v2 (5), ctf-09-multisig-treasury-v3 (4), bank-00-core-invariant (4), bank-01-deposit (6), bank-04-lifecycle (5), bank-05-misconfiguration (5), bank-07-no-mint-no-problem (6), bank-08-self-collision (6), bank-10-transfer (7), bank-11-cheques (5), bank-12-free-pass (6)
- **thin**: ctf-01-sell-nft (1), ctf-02-vesting (1), ctf-04-tipjar (2), ctf-05-purchase-offer (1), ctf-08-lending (3), ctf-10-king-of-cardano (3), bank-02-mutual-exclusion (3), bank-03-increase-balance (3), bank-06-free-mint (2)

