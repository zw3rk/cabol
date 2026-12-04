# M2 progress

**Branch:** `family/m2-kernel`  
**Orchestrator:** Grok  
**Implementer:** zcode/glm-5.2 for tight slices

| Slice | Status |
|-------|--------|
| 0 inventory + package | **done** |
| 1 KERN-001 | **done** |
| 2 KERN-009a | **done** |
| 3 KERN-005 core | **done** |
| 4 KERN-003 V3 context sketch | **done** (partial: types+wrap+stubs) |
| 5 KERN-002a spending purpose view | **done** |
| 6 | KERN-004 interval + KERN-008a bounds | **done** |
| 7 | KERN-006 credentials | **done** |
| 8 | KERN-007a schema stub | **done** |
| 9+ | pending |

## Slice 0 deliverables
- `lode/language-family/m2/INVENTORY.md` — common/CPS/copybook → KERN-* map
- `src/kernel/` — library `cabol.kernel` (`Kernel` facade stub)
- `make build` green; not wired into `cabol` exe yet

## Slice 1 deliverables (KERN-001)
- `src/kernel/types.ml` + `types.mli` — abstract nominal host types
- Re-export: `Kernel.Types`
- Unit tests: `test/kernel/test_kernel.ml` (`make test-kernel`)
- String nominals: `Policy_id` (+ `Currency_symbol` alias), `Token_name`,
  `Pub_key_hash`, `Script_hash`, `Tx_id`, `Datum_hash`
- Z.t nominals: `Lovelace`, `Token_amount`, `Posix_time`, `Slot`, `Epoch`,
  `Bps`
- StakeCredential / RewardAddress deferred to KERN-006
- Still not wired into `cabol` exe (consumers opt in later)

## Slice 2 deliverables (KERN-009a)
- `src/kernel/rejection.ml` + `rejection.mli` — typed rejection taxonomy
- Re-export: `Kernel.Rejection`
- Unit tests extended in `test/kernel/test_kernel.ml` (`make test-kernel`)
- Categories: `Auth`, `Value`, `Time`, `Datum`, `Redeemer`, `Phase1`,
  `Other of string`
- Record: `{ category; code; message }` with `make`, `to_string`, `equal`
  (+ `category_to_string`, `category_equal`)
- Still not wired into `cabol` exe (surface `RejectTransactionStmt` stays
  free-form until a later wrap slice)

## Slice 3 deliverables (KERN-005 core)
- `src/kernel/value.ml` + `value.mli` — sparse multi-asset Value algebra
- Re-export: `Kernel.Value`
- Unit tests extended in `test/kernel/test_kernel.ml` (`make test-kernel`)
- Representation: **explicit `lovelace` field** + `Map` of
  `{ policy; name }` → amount (zeros omitted). Not empty-policy key for ADA
  (host nominal safety; Data encode later maps empty policy/name ↔ field).
- Ops: `zero`, `of_lovelace`, `singleton`, `add`, `scale`, `negate`,
  `normalize`, `lovelace`, `get`, `leq`, `contains` (covers), `equal`
- Pure host functions only; no Plutus Data
- Still not wired into `cabol` exe

## Slice 4 deliverables (KERN-003 V3 context sketch) — partial
- `src/kernel/script_context.ml` + `script_context.mli`
- Re-export: `Kernel.Script_context`
- **Real:** `purpose` type + ScriptInfo tags; `Layout.*` thin wrap of
  `Cabol_common.Plutus_v3` (ScriptContext / TxInfo / ScriptInfo / Maybe /
  TxOut / OutputDatum / Interval + map helpers)
- **Stub:** opaque `t` via `make_stub`; spending accessors only purpose-gate
  and return layout indices (no Plutus Data decode)
- Documented V3 layout in `script_context.mli` (no separate SCRIPT-CONTEXT.md)
- Unit tests: purpose tag roundtrip, layout pin vs `Plutus_v3`, stub
  construction, spending accessor gating
- **No** CPS `generate_v3_preamble` extract; CABOL transform untouched
- `cabol.kernel` now depends on `cabol.common` for the wrap
- Still not wired into `cabol` exe

## Slice 5 deliverables (KERN-002a)
- `src/kernel/spending.ml` + `spending.mli` — spending purpose view
- Re-export: `Kernel.Spending`
- Unit tests extended in `test/kernel/test_kernel.ml` (`make test-kernel`)
- Types: `out_ref` (`Tx_id` × index), minimal `output` (address_hint /
  `Value` / optional `Datum_hash`), `spending_view` (own_ref + optional
  datum hash)
- `of_purpose` purpose gate: Ok stub only for `Spending`; Error
  `Rejection.Phase1` / `PURPOSE_MISMATCH` otherwise
- Constructors: `make_out_ref`, `make_output`, `make`; equality helpers
- No Plutus Data decode; no CABOL transform changes
- Still not wired into `cabol` exe

## Slice 6 deliverables (KERN-004 + KERN-008a)
- `src/kernel/interval.ml` + `interval.mli` — POSIX interval predicates
- `src/kernel/bounds.ml` + `bounds.mli` — static collection bound stub
- Re-exports: `Kernel.Interval`, `Kernel.Bounds`
- Unit tests extended in `test/kernel/test_kernel.ml` (`make test-kernel`)
- Interval: closed finite ends (`None` = ±∞); `always`, `never`,
  `before` (−∞, t], `after` [t, +∞), `contains`, `equal`
- Bounds: `{ name; max_len }`, `declare`, `check_len` →
  `Error` `Rejection.Other "Bound"` / `BOUND_EXCEEDED` when exceeded
- Still not wired into `cabol` exe

## Slice 7 deliverables (KERN-006)
- `src/kernel/credential.ml` + `credential.mli` — payment/stake credentials
  + minimal address
- Re-export: `Kernel.Credential`
- Unit tests extended in `test/kernel/test_kernel.ml` (`make test-kernel`)
- Types: `payment_credential` / `stake_credential` (distinct host types,
  `PubKey` | `Script`), `address` (`payment` × optional `stake` × optional
  `network` stub)
- Ops: `payment_pubkey` / `payment_script` / `stake_pubkey` / `stake_script`,
  `make`, equal/compare helpers for credentials and address
- No bech32 / CIP-19 parse; no Plutus Data encode/decode
- Still not wired into `cabol` exe
- Facade merge note: landed with slice 8 (shared `kernel.ml` / `dune`)

## Slice 8 deliverables (KERN-007a)
- `src/kernel/schema.ml` + `schema.mli` — schema declaration stub
- Re-export: `Kernel.Schema`
- Unit tests extended in `test/kernel/test_kernel.ml` (`make test-kernel`)
- Types: `field` (`name` × `typ` string placeholder), `t` (`name` ×
  `version` × ordered `fields`)
- Ops: `make`, `content_fingerprint` (Digest MD5 hex of canonical lines),
  `equal`
- **Fingerprint policy:** fields **as-given** (declaration order); reorder
  changes fingerprint. Matches Plutus Data ABI field position.
- **Identity (provisional ADR-038):** schema content hash is identity;
  script hash is manifest-only, not identity-bearing
- Still not wired into `cabol` exe

## Post-M1 land
- M1 merged to `audit/2026-06-17-findings` as `d9b51a21`
- Worktree base includes `cabol.backend`
