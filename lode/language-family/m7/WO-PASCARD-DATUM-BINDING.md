# WO PasCard — bind the script arguments

## Goal

Give PasCard real script-argument binding. Today every value in a PasCard policy is a
source literal baked into the artifact, so a second beneficiary needs a second
compiled script. After this, one compiled script serves every agreement because
the beneficiary and the deadline are read from the datum at run time.

## Surface

A proposal, shaped to your grammar. Refine the spelling if something fits PasCard
better — keep the semantics, and say what you changed and why.

```
program Vesting;
type VestingDatum = record
  beneficiary: PaymentKeyHash;
  deadline: PosixTime
end;
params Datum: VestingDatum; Context
purpose spending
begin
  require Context.Tx.SignedBy(Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Datum.deadline);
  accept
end.
```

The existing literal forms must keep working; this is additive.

## The backend you lower to (already landed — commit 3ef1af16)

`Cabol_backend.Residual_sc_fragment` now exposes:

```ocaml
type datum_element = Datum_int | Datum_bytes

val with_datum_field :
  scope:scope -> context_var:string -> index:int ->
  element:datum_element -> site:site -> reject:string ->
  body:(string -> (fragment, error) result) -> (fragment, error) result

val signer_present_bound :
  scope:scope -> context_var:string -> pkh_var:string ->
  site:site -> reject:string -> success:fragment -> (fragment, error) result

val validity_starts_at_or_after_bound :
  scope:scope -> context_var:string -> deadline_var:string ->
  site:site -> reject:string -> success:fragment -> (fragment, error) result
```

`with_datum_field` projects field `index` of the spending datum, decodes it at
`element`, binds it, and hands the binder name to `body`. Whatever fragment
`body` returns becomes the continuation, so the bound value is in scope for it.
Bindings go outermost, legs innermost:

```ocaml
with_datum_field ~index:0 ~element:Datum_bytes ~body:(fun beneficiary ->
  with_datum_field ~index:1 ~element:Datum_int ~body:(fun deadline ->
    let done_f = unit_success ... in
    let* valid = validity_starts_at_or_after_bound ~deadline_var:deadline ~success:done_f in
    signer_present_bound ~pkh_var:beneficiary ~success:valid))
```

The datum shape is the V3 spending one: `Constr 0 [B beneficiary; I deadline]`,
field 0 is the beneficiary bytes and field 1 the deadline integer. The route
carries the S-02 spending purpose gate already; you do not add one.

See `test/backend/test_residual_sc_fragment.ml`, test
"datum-bound vesting: one artifact, many datums", for a worked example.

## Definition of done

1. A source in your language can declare the datum shape and refer to its
   fields where it previously wrote a literal.
2. `make test-pascard` is green, and so is `make test` for your tree.
3. A new test that **compiles once and evaluates the same artifact against at
   least three contexts**: accepting for a datum naming `ben` and signed by
   `ben`; rejecting when the datum names `cust` and `ben` signs; accepting
   when the datum names `cust` and `cust` signs. Recompiling per case defeats
   the purpose — the point is that one script serves every agreement.
4. A rejecting case for a Minting context, so the purpose gate is exercised.
5. Diagnostics stay located: a datum declaration that names an unknown field,
   or a field used at the wrong type, reports with a line.

## Boundaries

- Write **only** under your lane's `src/<lang>/` and `test/<lang>/`.
- Do **not** add files under `examples/` — the C32 census pins per-language
  file counts and a new example fails `INVENTORY-ASSERTION`. The controller
  will add the family ports and update the manifest once all four lanes land.
- Do **not** modify `src/backend/`, `src/kernel/`, or another language's tree.
- Keep the existing constant-taking syntax working; this is additive.
- No `Co-authored-by:` or similar trailers in commits.

## Report back

A short summary: the syntax you chose, the commit sha, the test names, and
anything in the backend API that did not fit — the API is new and the
controller owns it, so a bad fit is a finding, not something to work around.
