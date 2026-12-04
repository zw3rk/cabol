# M2 Slice 5 — KERN-002a spending purpose view

## Goal
Flesh out spending-purpose view on top of `Script_context` + `Types` + `Value` for C01-style "what is being spent" metadata — still **no** full Data decode from chain bytes.

## Deliver
1. Extend `script_context.ml` or add `src/kernel/spending.ml`:
   - type `out_ref = { tx_id : Types.Tx_id.t; index : int }`
   - type `output = { address_hint : string option; value : Value.t; datum_hash : Types.Datum_hash.t option }` (keep minimal)
   - type `spending_view = { own_ref : out_ref; maybe_datum_hash : Types.Datum_hash.t option }` stub fields that can be filled later
   - `of_purpose : Script_context.purpose -> (spending_view, Rejection.t) result` — Ok only for Spending; Error Auth/Phase1 otherwise
2. Unit tests for purpose gate + construction
3. make build + test-kernel green
4. PROGRESS + commit

No CABOL transform changes. No full Plutus Data decode.
