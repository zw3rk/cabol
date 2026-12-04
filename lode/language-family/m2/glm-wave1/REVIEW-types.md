## Summary

`src/kernel/types.{mli,ml}` (KERN-001) defines language-neutral nominal Cardano
host types via two generative functors (`Make_string`, `Make_z`). Each `Make_… ()`
application yields a fresh abstract `t`, so a `Policy_id.t` is statically distinct
from a `Pub_key_hash.t` even though both are `string` at runtime. Seven
string-nominal identity types (`Policy_id`/`Currency_symbol`, `Token_name`,
`Pub_key_hash`, `Script_hash`, `Tx_id`, `Datum_hash`) and six Z-nominal
quantity/time types (`Lovelace`, `Token_amount`, `Posix_time`, `Slot`, `Epoch`,
`Bps`) are provided. `Currency_symbol` is intentionally shared with `Policy_id`,
mirroring Plutus (`CurrencySymbol = PolicyId`). Byte widths for the CABOL PIC
surface are documented; validation is explicitly deferred to encoders/FE.

## Strengths

- **Real nominal typing via generative functors.** `Make_string ()` / `Make_z ()`
  are generative (the `()` argument), so every identity type is a distinct
  abstract `t`. The central KERN-001 promise — "a `Policy_id` cannot be passed
  where a `Pub_key_hash` is expected" — actually holds, enforced by the OCaml
  type-checker, no phantom-type tricks required.
- **Faithful Plutus alignment.** `module Currency_symbol = Policy_id` with
  `with type t = Policy_id.t` in the `.mli` correctly expresses that
  `CurrencySymbol` *is* `PolicyId` on-chain; the shared identity is exposed, not
  papered over. The `Ast.blockchain_usage` → kernel map in the header is clear
  and auditable.
- **Clean STRING/Z split, minimal surface.** Two small symmetric module types,
  no mutable state, no I/O, no escape hatches. Easy to reason about and to
  consume identically from CABOL or a second frontend.

## Issues

**MED — sign invariant documented but unenforced (`Lovelace` et al.).** `Lovelace`
is described as "non-negative on-chain" yet is a `Z_NOMINAL`, so
`Lovelace.of_z Z.minus_one` is accepted. The CABOL PIC `S9(18)` (signed) makes
this *intentional* at the surface — but the `.mli` line reads as a promise a
consumer will rely on. A negative value can then flow into an encoder and either
fail opaquely or, worse, bypass a spending guard. *Fix:* either (a) add a checked
constructor `of_z_checked : Z.t -> (t, string) result` in the kernel, keeping
`of_z` for trusted internal use, or (b) reword to "(signed at the CABOL PIC
surface; non-negativity enforced at the encoder)" so the contract is unambiguous.
Prefer (a) — the kernel is the trusted boundary.

**MED — no hex/byte normalization or validation at the kernel boundary.**
Width/hex checks are deferred to encoders/FE, defensible in principle — but the
kernel is the single shared choke point across CABOL and PasCard, whereas
encoders may be per-FE. Two concrete consequences: (1) `Policy_id.of_string "xyz"`
and `of_string ""` succeed silently; (2) **mixed-case hex equality bug** —
`of_string "0xAB…"` and `of_string "0xab…"` for the *same* on-chain value compare
unequal, since `equal = String.equal` is case-sensitive with no normalization.
That is a realistic cross-source mismatch (chain lowercase vs a literal written
uppercase) and also breaks `compare`/Map-key identity. *Fix:* centralize a
`validate : string -> (t, string) result` (length + hex) and lowercase in
`of_string`, so every FE inherits it.

**LOW — no `Bytes` interop / pretty-printer.** Hashes are stored as hex `string`,
not 28/32 raw bytes; any FE that speaks bytes (Data encoders) must hex-decode at
the boundary. A consistent convention but undocumented as a cross-FE rule; a
one-line header note would help PasCard/Karda authors. No `pp`/sexp either — fine
for a kernel, but it slightly limits debuggability.

## M2/PasCard consumer risks

- **Pascal subrange types don't map.** PasCard (Pascal family) will want
  bounded/subrange integer types (`type Slot = 0..MAX`). `Z_NOMINAL` is unbounded,
  so PasCard must keep its own range check and box through `of_z` — double
  bookkeeping at the FE boundary, with no shared validator to lean on (see MED
  hex/sign issues).
- **Validation must be re-implemented per FE** unless centralized (above). This is
  the largest consumer risk: divergence between CABOL's and PasCard's notion of a
  "valid `Policy_id`", and the case-sensitivity bug will bite whichever FE doesn't
  normalize.
- **No `Hashable` functor input.** A consumer wanting `Map.Make(Policy_id)` is
  fine (`compare` is present), but `Hashtbl`-friendly `hash` isn't provided;
  `Hashtbl.Poly` works on the abstract type but a documented `hash` would be
  safer. Minor.
- **Consumer-*friendly* aspects:** the `Currency_symbol`/`Policy_id` sharing and
  the abstract `t` (no construction without `of_string`/`of_z`) mean every FE gets
  the same sound, opaque identity types for free.

## Verdict: needs-fix (minor)

The type-level design is correct and clean — generative nominal typing works,
Plutus alignment is faithful, and the surface is minimal. Blocking it from
"ready" are two cheap kernel-resident fixes that prevent real downstream bugs:
(1) clarify/enforce the `Lovelace` sign contract, and (2) centralize hex
normalization + validation (the mixed-case-equality bug is the concrete trigger).
Both are O(tens of lines) and belong here precisely because the kernel is the
shared boundary M2 and PasCard both consume. Once those land, this is ready.
