# REVIEW — `src/kernel/script_context.{mli,ml}` (KERN-003)

Scope: stub-vs-real status, layout-wrap correctness risk, and what PasCard
still needs to land C01 (a spending-script contract).

## Summary

`Script_context` is a **thin re-export wrapper** over the authoritative
layout tables in `Cabol_common.Plutus_v3` (aliased `module P`). It exposes
a stable kernel surface — purpose tags, TxInfo/ScriptInfo/TxOut/Interval
field indices, `Maybe` tags, and map-field predicates — without
re-implementing any Plutus `Data` decoding. Alongside the real layout
constants it ships an **opaque stub type** `t = { purpose : purpose }`
plus purpose-gated accessors that return *layout indices*, not decoded
values. The live on-chain destructuring still lives in the CPS preamble
(`generate_v3_preamble` / `Transform_v3_helpers`); this module exists so
frontends can depend on a stable API shape before the real decoder
migrates in.

## Strengths

- **Single source of truth, genuinely.** Every `Layout.*` constant is
  `= P.<same name>`. There is no duplicated table that can drift; a wrap,
  not a rewrite. If `Plutus_v3` is correct, this is correct.
- **Purpose↔tag round-trip is explicit and total-ish.**
  `script_info_tag` / `purpose_of_script_info_tag` are the only sanctioned
  way to convert between the host `purpose` variant and wire Constr tags.
  Unknown tags return `None` rather than crashing.
- **Variant order is documented as host convenience** and decoupled from
  wire order (host lists `Spending` first; wire has `Minting = 0`). The
  docstring calls this out, so no one is tempted to derive a tag by
  reading the variant position.
- **Purpose gating on stubs is honest.** `spending_out_ref_field` /
  `spending_maybe_datum_field` return `Error` for non-`Spending` purposes
  with a readable message, instead of silently returning an index.
- **Layout surface is complete for V3.** ScriptContext, TxInfo (all 16
  Conway fields), ScriptInfo (6 purpose tags + Spending/Minting field
  indices), Maybe, TxOut, OutputDatum, and the full Interval/Bound/
  Extended tree are all re-exported. Frontends should not need to reach
  into `Plutus_v3` directly.
- **Map-awareness is surfaced** via `txinfo_field_is_map` /
  `txinfo_field_is_nested_map`, flagging that mint/votes (nested) and
  wdrl/redeemers/datums need `UnMapData`, not a list walk.

## Issues

1. **`t` carries no `Data` — every "accessor" is a constant in disguise.**
   `spending_out_ref_field` and `spending_maybe_datum_field` look like
   field accessors but always return the same two integers
   (`Layout.ScriptInfo.Spending.tx_out_ref_idx` / `maybe_datum_idx`),
   gated only on purpose. They encode *where* the field is, never *what*
   it contains. A reader could mistake them for decoding. The `.mli`
   docstrings do say "layout index, not decoded TxOutRef," which mitigates
   this — but the names (`_field`) are still mildly misleading. Consider
   `_field_idx` to match `spending_tx_out_ref_idx`.

2. **Double bookkeeping *risk* is latent, not actual.** Today the CPS
   preamble hardcodes the same Conway indices independently of
   `Plutus_v3`. That is a second source of truth for the *same* numbers.
   As long as `Script_context` only wraps `Plutus_v3`, this module cannot
   drift — but the preamble can drift from `Plutus_v3`, and nothing here
   cross-checks. The migration noted in the docstring (move the preamble
   onto these tables) is what removes that risk; it has not happened yet.

3. **No runtime validation against an actual Constr.** All indices are
   static `int`s. Nothing asserts that a given `Data` value really is
   `Constr <tag> [...]` with the expected arity. That is fine *because*
   decoding is out of scope here, but it means the module gives zero
   defense against a malformed ScriptContext at the kernel layer — all
   such defense currently lives in the preamble.

4. **`purpose_equal` is verbose but correct.** The catch-all
   `(Spending|Minting|...) , _ -> false` form works; a simpler
   `a = b` structural compare would do the same, but this is style, not a
   bug.

5. **`purpose_of_script_info_tag` is a linear if-chain.** Fine at 6
   entries; would become a `match` if the family grows. Not actionable now.

## Gaps for C01

C01 is a spending-script contract. To compile and *run* it end-to-end on
a real ScriptContext, PasCard needs more than this module gives today:

- **A real `t` carrying `Data`.** The stub `{ purpose }` has no payload.
  C01 needs the actual `ScriptContext` Constr (TxInfo + Redeemer +
  ScriptInfo) attached, or — equivalently — a decoded view.
- **TxOutRef decoding.** `spending_out_ref_field` returns index `0`; C01
  needs the *value* at that index decoded into a tx id (bytes) + output
  index (int). Not present.
- **Maybe Datum unwrapping.** C01 will want the inline datum / hash from
  the spent output. `Layout.Maybe` gives the Just/Nothing tags, but there
  is no decoder that walks `Maybe Datum` and extracts the inner `Data`.
- **TxInfo field access by index with decoding.** C01 will inspect at
  least `inputs`, `outputs`, `signatories`, `valid_range`, and `datums`.
  The indices are all here; the *typed extraction* (list of TxOut, list
  of PubKeyHash, Interval, Map DatumHash Datum) is not.
- **A chosen integration path.** Two options: (a) reuse the existing CPS
  preamble destructuring (works today, bypasses this module), or (b)
  grow real decoders into `Script_context` so the kernel becomes the
  single path and the preamble can be retired. For C01, (a) is the
  pragmatic route; (b) is the migration this slice explicitly defers.

Net: this module is an excellent **index/address-book** for C01's
on-chain data, but C01's *value* access must still come from the CPS
preamble until the decoder migration lands.

## Verdict

**Ship as-is for KERN-003's stated scope.** The layout wrap is correct,
low-risk, and the stub-vs-real line is honestly drawn and well
documented. The only real correctness exposure is *outside* this file:
the CPS preamble and `Plutus_v3` remain independent copies of the same
Conway numbers, and this module does not (and should not, yet) reconcile
them.

For PasCard C01, treat `Script_context` as the authoritative **index
source** and route actual `Data` decoding through the existing preamble
for now. The follow-up that turns the stub `t` into a real decoded
context — and collapses the preamble onto these tables — is the natural
next kernel slice and is where the remaining double-bookkeeping risk gets
retired.
