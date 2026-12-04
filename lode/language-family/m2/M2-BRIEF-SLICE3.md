# M2 Slice 3 — KERN-005 sparse Value algebra (core)

## Goal
Sparse multi-asset Value in `cabol.kernel`: lovelace + (policy_id × token_name → amount), with normalize/add/negate/leq/contains ops suitable for C01-style checks later.

## Design constraints
- Use `Types.Policy_id`, `Types.Token_name`, `Types.Lovelace`, `Types.Token_amount` (Z.t nominals)
- Zero amounts omitted after normalize
- Lovelace is the ADA entry (empty policy / empty name OR explicit lovelace field — pick one design and document)
- Pure functions only; no Plutus Data yet

## API sketch (adjust names to OCaml style)
```ocaml
type asset_class = { policy : Types.Policy_id.t; name : Types.Token_name.t }
type t
val zero : t
val of_lovelace : Types.Lovelace.t -> t
val singleton : asset_class -> Types.Token_amount.t -> t
val add : t -> t -> t
val scale : t -> Types.Token_amount.t -> t  (* or Z.t *)
val negate : t -> t
val normalize : t -> t
val lovelace : t -> Types.Lovelace.t
val get : t -> asset_class -> Types.Token_amount.t
val leq : t -> t -> bool   (* componentwise *)
val equal : t -> t -> bool
```

## Deliver
1. `src/kernel/value.ml` + `value.mli`
2. Re-export `Kernel.Value`
3. Tests: zero, add commute, normalize drops zeros, leq, lovelace-only, multi-asset, negate+add = zero
4. `make build` + `make test-kernel` green
5. PROGRESS.md + commit (no push, no Co-authored-by)

No V3 decoder, no FE, no Blaster.
