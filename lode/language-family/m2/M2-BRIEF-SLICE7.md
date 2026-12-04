# M2 Slice 7 — KERN-006 credentials / address host types

## Goal
Nominal credential and address-related host types for C01/C02, without full bech32 parse.

## Deliver
`src/kernel/credential.ml` + `.mli`:
- `payment_credential = PubKey of Types.Pub_key_hash.t | Script of Types.Script_hash.t`
- `stake_credential = PubKey of Types.Pub_key_hash.t | Script of Types.Script_hash.t` (or stake-specific if clearer)
- `address = { payment : payment_credential; stake : stake_credential option }` (minimal)
- equal/compare helpers; of constructors
- Optional: `network` tag stub as int option

Re-export `Kernel.Credential`. Tests: construct PKH address, equal, payment Script vs PubKey distinct.
make build + make test-kernel. PROGRESS. Commit. No push.
