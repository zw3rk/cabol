# Independent Senior Review: `a9be1cea05..0cf0237e1` (`2b918a3fa`, `0cf0237e1`)

Reviewer identity: **Muse** (independent adversarial review session; recorded explicitly per `AGENTS.md` because `claude` hit its weekly limit until Nov 20 11am America/Denver and `codex` `gpt-6-astra` returned workspace out of credits).

---

## Verdict: ACCEPT

Both commits close all six Round 2 notes without regressions, and the two product features are enforced consistently across OCaml, JS runtime, tests, and docs. No tracked file was modified; the tree is clean.

### Notes 1–6 verified closed

- **Note 1:** [test/test_midnight.ml](test/test_midnight.ml) now parses `official_text` and requires a `constrain_bits` object with `"bits": 64` immediately after an `"op": "add"` object. Tests `:115`/`:116` pass, and a probe of the same logic rejects non-adjacent, wrong-bits, and later-`64` decoys.
- **Note 2:** the admission test adds all three mutations (`returnType "Field"`, boundary circuit rename, `mapBoundary.value.boundaryKind "uint"`). Suite passes 24/24 in a clean env.
- **Note 3:** rename confirmed in the binary and suite.
- **Note 4:** `validate_field_map_audit` sits below the `validate_map_audit` doc with its own accurate doc in [direct_executor_template.mli](src/midnight/direct_executor_template.mli).
- **Note 5:** `Exit_circuit` is threaded through [map_input.ml](src/midnight/map_input.ml), `map_input_lower.ml`, and `cabol_map_adapter.ml`, and the parity test strips only `frontendProvenance`. `test_map_input.exe` passes, proving exact `sourceMapSpans` parity.
- **Note 6:** `~field_map_audit` is required with all four call sites updated and no other callers; the Karda split leaves only the arity-failure wildcard, which correctly diagnoses; the mislabeled case now uses `registry.lookup(account_key)`.

### Product features

Field `Map<Bytes<32>, Field>` encoding is gated on the exact raw-data linkage row plus a field-map ledger cell, while standalone and ranged raw-data stay refused, in both `src/midnight_product_values.ml` and `runtime/midnight/values.mjs` (scalar codec stays closed). Standalone `Uint<64>` insert-unit is admitted only in `narrow_capability` with layered guards, and C2/C3/C4/C5/C7/C8 explicitly refuse `insert-unit`. JS suites pass (values 11, abi 9), as do `test_product_values` (9 OK), all five family map suites, and `test_frontend_cli`.

### Notes (non-blocking)

The admission suite fails under a dirty nix shell env (leakage into the scalar-control check) but passes 24/24 with `env -i`; `with_map_flag` restores an unset var to `""` (pre-existing). `has_field_map` is exists-based in OCaml versus exactly-one in JS, and malformed field args under a field map are caught at derivation/call rather than `loadAbi`. No dedicated test proves C2/C3/C4/C5/C7/C8 refuse `insert-unit`, though the guards are explicit in code.
