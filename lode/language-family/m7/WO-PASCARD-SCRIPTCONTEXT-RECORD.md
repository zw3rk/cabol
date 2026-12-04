# WO PasCard — the script argument as a record

## Goal

Give PasCard a record-shaped view of what the script is called with: `ScriptContext`
as a named type, its fields reached by projection, the purpose narrowing
`ScriptInfo`, and the Plutus version declared in the source.

The previous round bound datum fields through a bespoke declaration. This
replaces that with ordinary record projection, which is the shape the ledger
actually has.

## Surface

A proposal in PasCard spelling. Refine it to fit the grammar — say what you changed
and why — but keep the four things it encodes: a version declaration, a purpose
that narrows ScriptInfo, a named context record, and an explicit ignore marker.

```
plutus v3
purpose spending

type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime

params Context: ScriptContext of VestingDatum
redeemer _

begin
  require Context.Tx.SignedBy(Context.Datum.beneficiary);
  require Context.Validity.StartsAtOrAfter(Context.Datum.deadline);
  accept
end.
```

## What you are modelling

Plutus V3 passes a script **one** argument, and `ScriptContext` is a record:

```
ScriptContext = Constr 0 [ TxInfo, Redeemer, ScriptInfo ]

ScriptInfo    = Constr 0 [CurrencySymbol]          -- Minting
              | Constr 1 [TxOutRef, Maybe Datum]   -- Spending
              | Constr 2..5 [...]                  -- Rewarding/Certifying/Voting/Proposing
```

The datum is **not** an argument. It lives inside the Spending variant, which
is why reading it implies the Spending purpose. The `(datum, redeemer, ctx)`
triple is the V1/V2 shape — real arity there, three arguments for spending and
two otherwise — and it is precisely what you are *not* modelling.

This is the decision behind the surface: since `ScriptContext` is a record,
binding script arguments is ordinary record-field projection, not a bespoke
syntax. `purpose spending` earns its keep by narrowing the six-way `ScriptInfo`
sum, so within a spending program the datum is directly reachable and the
narrowing does the work a `case` would otherwise do.

## The backend you lower to (landed; see commits 3ef1af16, af6f11ae, ea5ac9ab)

Unchanged from the datum round, plus the redeemer:

```ocaml
val with_datum_field :
  scope:scope -> context_var:string -> index:int -> element:datum_element ->
  site:site -> reject:string ->
  body:(string -> (fragment, error) result) -> (fragment, error) result

val with_redeemer_value :
  purpose:guard_purpose -> scope:scope -> context_var:string ->
  element:datum_element -> site:site -> reject:string ->
  body:(string -> (fragment, error) result) -> (fragment, error) result

val with_redeemer_field :  (* same, plus index:int, for a record redeemer *)
val signer_present_bound            : ... pkh_var:string      -> ...
val validity_starts_at_or_after_bound : ... deadline_var:string -> ...
```

Three rules that matter:

- `with_datum_field` records the Spending gate itself. `with_redeemer_*`
  requires an explicit `~purpose` — the redeemer exists under every purpose,
  so it cannot be inferred, and defaulting it was an S-02 hole.
- Composition keeps the **outermost** declared purpose. An inner
  `signer_present` records Spending, but a redeemer binding declared
  `Guard_minting` carries the whole program. So a minting policy that requires
  a signature is expressible.
- `Backend_config.target` now names `Cardano_uplc_v1 | _v2 | _v3`, and
  `compile_from_cps` refuses anything but V3 with `BE-E011`.

`test/backend/test_residual_sc_fragment.ml` has worked examples for all of it.

## Definition of done

1. **Version declared in source.** A source states its target. A source with
   **no** declaration is a located error — the backend cannot know whether a
   source said anything, so declaredness is yours to enforce.
2. **The seam is real, not hardcoded.** A source declaring V1 or V2 sets
   `Backend_config.target` accordingly and surfaces `BE-E011`. A test must
   prove this, otherwise nothing distinguishes "wired" from "always V3".
3. **Purpose narrows ScriptInfo.** The datum is reachable only under a
   spending purpose; a minting program naming a datum is a located error.
4. **Explicit ignore marker** for an argument deliberately not consulted, and
   a declared-but-never-used binding is reported.
5. **The datum property still holds through the new surface**: compile once,
   evaluate the same artifact against at least three datums with differing
   verdicts.
6. **Redeemer binding demonstrated the same way**: one artifact, different
   redeemers, different verdicts, with no key baked into the UPLC. Assert the
   absence directly — the hex of your test keys must not occur in the emitted
   text. (The AdaBasic lane's `no-beneficiary-baked-into-artifact` is the
   pattern; outcome tests alone pass even when a constant is embedded and
   simply never matched.)
7. `make test-pascard` and `make test` green.

## Boundaries

- Write **only** under `src/<lang>/` and `test/<lang>/`.
- Do **not** add files under `examples/` — the C32 census pins per-language
  file counts. The controller updates the family corpus once all four land.
- Do **not** modify `src/backend/`, `src/kernel/`, or another language's tree.
- The previous round's syntax must keep working, or if you supersede it, say
  so explicitly and keep a test proving the old sources still compile.
- No `Co-authored-by:` or similar trailers.

## Report back

The syntax you chose and what you changed from the proposal; the commit sha;
the test names; and any part of the backend API that did not fit. The API is
new and the controller owns it — a bad fit is a finding, not something to work
around. The last round produced three such findings and all three were acted
on.
