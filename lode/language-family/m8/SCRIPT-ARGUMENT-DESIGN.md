# The script argument: one value, one path

## What we shipped, and why it is wrong

The record-shape round asked the four surfaces to model the V3 script
argument as a record. What landed was this:

```
plutus: v3
purpose: spending
datum: [beneficiary: PaymentKeyHash; deadline: PosixTime]
redeemer: _
```

`datum` and `redeemer` sit side by side as two top-level declarations. That is
the V1/V2 argument triple with new spelling. V1 and V2 really did pass
`(datum, redeemer, context)` as three arguments, and the surface above is a
faithful model of that ledger — the wrong one.

V3 passes **one** argument:

```
ScriptContext = Constr 0 [ TxInfo, Redeemer, ScriptInfo ]

ScriptInfo = Constr 0 [CurrencySymbol]            -- Minting
           | Constr 1 [TxOutRef, Maybe Datum]     -- Spending
           | Constr 2 [Credential]                -- Rewarding
           | Constr 3 [Integer, TxCert]           -- Certifying
           | Constr 4 [Voter]                     -- Voting
           | Constr 5 [Integer, ProposalProcedure]-- Proposing
```

Three facts the shipped surfaces get wrong:

1. **The datum is not a sibling of the redeemer.** The redeemer is
   ScriptContext field 1. The datum is three levels below: field 2, then the
   Spending variant, then its field 1, then inside a `Maybe`. Presenting them
   as peers states a relationship the ledger does not have.
2. **The datum is optional.** `Maybe Datum` means a spending script can be
   invoked with no datum at all. Every shipped surface declares
   `datum: [fields...]` unconditionally. The lowering does fail closed on a
   `Nothing` — CardaLog pins exactly that — so nothing is unsound, but the
   surface claims a guarantee the ledger does not give, and a reader cannot
   tell that absence is a case they are choosing to reject.
3. **The one value the ledger passes has no name.** Karda's projection roots
   are `tx`, `datum` and `redeemer`: three unrelated trees. There is no
   `ScriptContext` anywhere in the surface, so the thing the script is
   actually called with is the one thing a source cannot mention.

The ignore markers inherit the same error. `redeemer _` reads as "there is a
redeemer argument I am not using". There is no redeemer argument. There is a
field of a record, which a program either projects or does not.

## The shape to model

```
ctx : ScriptContext                     -- the one argument
├── ctx.tx          : TxInfo            -- inputs, outputs, mint, validity, signatories, …
├── ctx.redeemer    : Data
└── ctx.<purpose>   : the narrowed ScriptInfo variant
      spending      → .ref : TxOutRef,  .datum : Maybe D
      minting       → .policy : CurrencySymbol
      rewarding     → .credential
      certifying    → .index, .cert
      voting        → .voter
      proposing     → .index, .procedure
```

## The interface

**One declaration.** A source names the single argument once. Everything else
is a path from it. No second root.

**The purpose narrows, and narrowing is what makes variant fields reachable.**
`purpose spending` is not decoration: it selects a branch of a six-way sum, and
only then do `ctx.spending.ref` and `ctx.spending.datum` exist. Under
`purpose minting` those names are not in scope and `ctx.minting.policy` is.
This is already how the S-02 gate behaves at runtime; the surface should say
the same thing.

**The datum's optionality is stated, not assumed.** Three forms:

| declaration | meaning |
|---|---|
| `purpose spending` | no datum ascribed; `ctx.spending.datum` is not in scope |
| `purpose spending datum D` | a datum of shape `D` is **required**; `Nothing` rejects |
| `purpose spending datum optional D` | absence is a case the program must handle |

The middle form is what every current port wants, and saying `required` out
loud is the point: the rejection becomes a stated policy rather than an
accident of the walk.

**An ignore marker asserts non-consultation.** With one argument there is
nothing to leave unbound, so the marker stops being about arity and becomes a
claim the checker enforces: `ignores ctx.redeemer` means this script reads
nothing from the redeemer, and projecting it later is an error. That is worth
keeping — it documents an intentional non-dependency and catches accidental
coupling — but it is a different thing from the `_x` it was modelled on.

**Aliasing keeps paths short.** `ctx.spending.datum.beneficiary` is honest and
long. A binding (`d: ctx.spending.datum`) shortens it without flattening the
shape, which is the difference between abbreviation and misrepresentation.

**The version declaration is unchanged.** It already works and the backend
already enforces it.

## Per language

### PasCard

```pascal
plutus v3
type VestingDatum record beneficiary:PubKeyHash deadline:PosixTime
purpose spending datum VestingDatum
params ctx: ScriptContext
ignores ctx.redeemer
begin
  let d = ctx.spending.datum;
  require ctx.tx.SignedBy(d.beneficiary);
  require ctx.tx.Validity.StartsAtOrAfter(d.deadline);
  accept
end.
```

### AdaBasic

```
PLUTUS V3
TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME
PURPOSE SPENDING DATUM VestingDatum
CONTEXT CTX AS SCRIPTCONTEXT
IGNORES CTX.REDEEMER
LET D = CTX.SPENDING.DATUM
REQUIRE HAS_SIGNER D.beneficiary
REQUIRE CTX.TX.VALIDITY.FROM >= D.deadline
ACCEPT
```

### CardaLog

```prolog
:- plutus(v3).
:- context(Ctx).
:- purpose(Ctx, spending, datum(vesting_datum)).
datum_type(vesting_datum, beneficiary::bytes, deadline::int).
:- ignores(Ctx, redeemer).

spending_datum(Ctx, D),
field(D, beneficiary, B),
field(D, deadline, T),
tx_signed_by(Ctx, B),
tx_lower_bound(Ctx, T).
:- residual_sc.
```

Paths as terms rather than dotted names, because a dotted path is not a Prolog
term. `spending_datum/2` is the narrowing made relational, which is the same
statement in this language's grammar.

### Karda

```
plutus: v3
purpose: spending datum VestingDatum
ctx: ScriptContext
ignores: ctx.redeemer

VestingDatum: [beneficiary: PaymentKeyHash; deadline: PosixTime]

d:        ctx.spending.datum
signed:   d.beneficiary in ctx.tx.signatories
unlocked: ctx.tx.validity.from >= d.deadline
require["vesting claim failed"] signed & unlocked
```

## What this costs to implement

The backend already projects what the leaves need: `with_datum_field`,
`with_redeemer_value` / `with_redeemer_field`, the TxInfo walks behind the
signer/validity/output legs, and `declare_purpose` for the narrowing. The
change is almost entirely in the four frontends: one root instead of three,
paths resolved against a known shape, and the purpose declaration carrying the
datum ascription.

Two backend gaps this design exposes, neither blocking the surface work:

- **`ctx.spending.ref` is not projectable.** The spending TxOutRef is only ever
  compared, inside `minting_authority_input_spent`. A surface that offers
  `ctx.spending.ref` needs a projection for it.
- **`ctx.minting.policy` is not projectable** either — `minting_policy_is`
  compares it against a constant. Same shape of gap.

Both are the same missing capability as the datum had before this round: the
value can be checked but not bound. They are worth closing together, because
the design says every ScriptInfo variant field is a path, and two of them
currently are not.

## What this does not change

The four surfaces still lower to one shared backend, so agreement between them
on a test vector remains one program evaluated four times. Making the surfaces
honest about the ledger does not make them independent implementations.
