# Independent Adversarial Review: Midnight Family `insert-unit` Multiplication, Multi-Entry `c1-map-bytes32-uint64-v1`, & Runtime/CLI Hardening

- **Date**: 2026-11-15
- **Branch**: `midnight/rebased-uplc-20261110`
- **Commits Reviewed**: `54da093a49`, `df62a73f1d`
- **Reviewer**: `Muse` (independent read-only adversarial review session; recorded explicitly per `AGENTS.md` while `claude` and `codex` `gpt-6-astra` are quota-limited)
- **Verdict**: **ACCEPT**

---

## Verbatim Review Output

## Verdict: ACCEPT

Static read-only review of `8d7fe6cc11..HEAD` (`54da093a4`, `df62a73f1`). All checklist items hold. No existing rejection was weakened; all deletions are refactors or doc expansions.

## 1. Sibling `insert-unit` soundness

- **AdaBasic** (`src/adabasic/midnight_map_check.ml`): new single-`E_insert` arm is gated on `not allow_composition_prelude`, checks key/value/cell identity, and lowers to `[Insert_disclosed]`. `result_type` is `Unit` iff `effects = [Insert_disclosed _]`. Composition path (`check_composition_source`, `allow_composition_prelude:true`) cannot take this arm, so privacy-composed entries still require the trailing read.
- **PasCard** (`src/pascard/midnight_map_check.ml`): two new arms — bare `[Call insert]` and `[Call insert; Return unit]` — both require `check_insert_stmt` (which enforces `MidnightV1.insert` + `with disclosure`), target-cell equality, and exactly 2 params. Both lower to `[Insert_disclosed]` with `Unit`. Insert-present-read and present-read arms are untouched.
- **Karda** (`src/karda/midnight_map_check.ml`, `midnight_map_syntax.ml`): new `disclosedStore` tail on non-field ledgers lowers to `StoreUnit` → `[Insert_disclosed]`, `Unit`, with key/value param identity, cell check, and `[Bytes32; Uint64]` arity. `disclosedInsert` tail remains field-only; bare `disclosedInsert`/`insert` on `Uint64` falls through to the generic `KARDA-MIDNIGHT-MAP-READ` failure. New `store`-without-disclosure arm fails `KARDA-MIDNIGHT-MAP-DISCLOSURE`. `map_combinator` addition of `ledgerFieldMap`/`disclosedStore` is what the new `claims_source` test asserts.
- **CardaLog** (`src/cardalog/midnight_map_check.ml`, `midnight_map_syntax.ml`): `entry/2` result logic now admits `unit` for arity-2 non-transfer `Uint64` entries; the new standalone branch rejects guards (`MAP-GUARD`), requires exactly one `insert(argument(1), argument(2))` disclosed write (`MAP-WRITE`/`MAP-WRITE-SOURCE`), rejects any `read_after_success` (`MAP-READ`), and lowers to `[Insert_disclosed]`, `Unit`. `transfer_candidate` entries are excluded from the `unit` path, so C4/C5 still demand `uint64`. `claims_source` now also selects `new_ledger`/`ledger_state` directives containing `map`/`empty_map`, behind the existing `has_privacy || has_vector → false` guard, so Boolean, privacy, and Cardano sources stay unclaimed.
- Multi-entry `c1-map-bytes32-uint64-v1` (`insert-unit` + `insert-present-read` + `present-read` on one cell, capability shapes sorted `["insert-present-read"; "insert-unit"; "present-read"]`) is asserted for all four siblings plus `map_input` and the product admission test, for `ir_major` 2 and 3 with `returnType []`, `impact` op on v3, and bzkir headers.

## 2. Negatives preserved

Diff shows zero deleted test assertions (1333 insertions, deletions are only moved blocks and doc lines). Still present and unweakened: C3/C7/C8 composition routing (`claims_composition` tests in PasCard/CardaLog), `Adjust_disclosed` without trailing read failing closed (AdaBasic `E_adjust`-only falls to `ABAS-MAP-OPERATIONS`; PasCard `credit`/`debit` bare call still fails `PASCARD-MAP-OPERATIONS` after an explicit `check_adjust_stmt`; CardaLog `add`/`subtract` with `unit` result fails `MAP-WRITE-SOURCE`), Karda `test_uint64_tail_insert_still_read` (`KARDA-MIDNIGHT-MAP-READ`) plus the new undisclosed-`store` → `MAP-DISCLOSURE` rejection, and CardaLog `test_claims`/`test_no_fallback` (Boolean, privacy bulletin board, C3 private-accounting, Cardano).

## 3. Storage / runtime / CLI hardening

- `src/midnight_product_values.ml:92-128`: `has_field_map` now enforces the full row (`boundaryKind=map`, `occursCount=null`, `mapOf`, full `mapBoundary.key/value` including 32-byte exact, `raw-data`/`non-empty-data-payload`, all range/modulus nulls) and single-ledger-row shape. New `test_product_values.ml` cases reject bad `mapOf`, 16-byte key, `bounded-integer` payload, `range` policy, and a second ledger row.
- `runtime/midnight/abi.mjs:86-92`: `loadAbi` rejects a non-null `mapCapability` on a field map unless `id=c1-map-bytes32-field-v1` with a non-empty all-`insert-unit` circuit list. New `abi.test.mjs` cases cover the ranged-value rejection and the mismatched-capability rejection.
- `test_product_map_admission.ml`: startup clears all 8 ambient `CABOL_MIDNIGHT_*` vars to `""`, which `with_map_flag` semantics treat as off (tests assert `""`/`"0"` refuse, `"1"` admits). Multi-entry admission asserts capability `id` and the three query shapes.
- `test_frontend_cli.ml` + `dune`: copies `midnight_product_values` in-process, compiles v3 bundles via the mock zkir tool with `MAP_READS=1`, asserts `manifest.mapCapability` and calls `encode_arguments` for `c1-map-bytes32-field-v1` (`update_registry`) and multi-entry `c1-map-bytes32-uint64-v1` (`update_balance`, `insert_and_read`, `read_balance`).

## Non-blocking notes

- PasCard's `[Call insert; Return unit]` spelling has no dedicated standalone test (standalone test uses the bare-insert spelling); the branch mirrors the tested one.
- Karda's preserved-read test exercises bare undisclosed `insert`, not bare `disclosedInsert`, on `Uint64` — both fall through to the same `MAP-READ` failure, but only the former is pinned.
- `loadAbi` capability-mismatch gating covers only the field-map shape; `Uint64` mismatch is enforced at the derive/assert layer, which is consistent with the stated scope.

---

## Resolution of Non-Blocking Notes

- **PasCard `[Call insert; Return unit]` lex/parse & test**: Added `Ep_lex.K_unit -> Ref ("unit", ...)` in `src/pascard/midnight_map_syntax.ml` (`parse_simple_expression`) so `return unit` parses through the Pascal lexer (`K_unit` keyword token) and added an explicit assertion in `test/midnight_family/pascard_map/test_pascard_map.ml` (`test_uint64_standalone_insert`) verifying that `MidnightV1.insert(balances, accountKey, newBalance) with disclosure; return unit` lowers to `[Insert_disclosed _]` with `result_type = Unit`.
- **Single-cell `Map<Bytes<32>, Uint<64>>` capability check in `loadAbi`**: Extended `loadAbi` in `runtime/midnight/abi.mjs` to also reject mismatched `mapCapability.id` (such as `c1-map-bytes32-field-v1` or `c5-map-cross-cell-transfer-bytes32-uint64-v1`) on a single-cell `Map<Bytes<32>, Uint<64>>` ABI.
