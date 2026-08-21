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
2. **The datum is optional, and the surfaces hide it.** `Maybe Datum` means a
   spending script can be invoked with no datum at all. Every shipped surface
   declares `datum: [fields...]` unconditionally. The lowering does fail closed
   on a `Nothing` — CardaLog pins exactly that — so nothing is unsound, but the
   surface claims a guarantee the ledger does not give, and a reader cannot
   tell that rejecting absence is a choice. Once narrowing is the mechanism
   this stops needing its own feature: the `Maybe` is a sum like any other and
   getting the datum out of it is the same act as getting Spending out of
   ScriptInfo.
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

**Narrowing is one concept, and it appears twice.** `ctx.script` is a six-way
sum; reaching Spending's fields means proving the constructor. `s.datum` is a
two-way sum (`Maybe`); reaching the datum means proving the constructor. These
are the same operation, and the backend already implements them the same way —
the purpose gate checks a tag and an arity, and the datum walk unconstrs the
`Maybe`. Both reject when the proof fails.

So the surface needs exactly one idea, not three. There is no `purpose`
declaration, because narrowing `ctx.script` *is* the purpose declaration: a
script whose ScriptInfo must be Spending is a spending script, and the S-02
gate follows from the narrowing rather than from a separate line that has to
agree with it. And there is no `datum` declaration, because the datum is
reached by narrowing what the ledger actually hands you.

**There is no ignore marker.** With one argument there is nothing to leave
unbound: a program either writes a path or does not. The earlier marker
answered a question — "is this argument unused?" — that only exists when there
are arguments to be unused. Keeping it would preserve the arity fiction this
design removes. A lint that asserts a script does not depend on the redeemer
is a reasonable separate feature; it is not part of the argument interface.

**Each language spells the narrowing its own way.** The semantics is fixed —
prove the constructor, reject otherwise — but `as` is one language's word for
it. Forcing a single keyword across four surfaces would be the same mistake as
forcing a single argument shape.

**A narrowing opens the variant's fields directly into scope.** After
narrowing `ctx.script` to Spending, `ref` and `datum` are names; after
narrowing `datum` to `VestingDatum`, `beneficiary` and `deadline` are names.
This is the bargain Pascal's `with` has always made: the path is written once,
at the point where the proof is discharged, instead of at every use. The
provenance stays visible because the narrowing statement names the path it
came from, and the scope is bounded by the narrowing's body.

Three rules keep that from becoming the hazard this project has already been
bitten by twice — a mistyped name silently becoming a literal:

- **An unresolved name is an error, never a literal.** This is the rule
  PasCard already enforces (`PASC-E2308`) and the one AdaBasic's case-folding
  bug violated by another route. Opening fields into scope makes bare names
  common, so it has to hold everywhere, not just where a literal was once
  plausible.
- **Shadowing is reported.** An inner narrowing whose field name collides with
  an outer one is a diagnostic, not a silent rebind. The nesting here is
  shallow and the collisions would be surprising.
- **Fields are in scope only inside the narrowing's body.** A narrowing that
  opened names for the rest of the program would put the reader back to
  guessing where `beneficiary` came from.

**S-02 stays unavoidable.** A source that names `ctx` must narrow `ctx.script`
exactly once. That is what states the purpose, so a program cannot be built
without stating one, and cannot state two.

**Narrowing is the one-armed case of a match.** A script serving several
purposes wants a real match over `ctx.script` with an arm per variant. The
single-variant form is the common case and the only one needed now; spelling
it as narrowing rather than as a declaration means the general form is a
widening of the same construct rather than a replacement for it.

**The version declaration stays.** It types the argument: under V3 `ctx` is a
ScriptContext and there is one of it; under V1/V2 there would be three
arguments and a different context record. The backend already enforces it.

## Per language

Same shape, four idioms, fields opened directly into scope. Note that the
Prolog one needs no cast keyword and no scoping rule at all — narrowing a sum
to a variant is what unification already does, the variables *are* the fields,
and failure to unify is already rejection.

### PasCard — Pascal's `with`, which already opens a record into scope

```pascal
plutus v3;
type VestingDatum = record beneficiary: PubKeyHash; deadline: PosixTime end;
params ctx: ScriptContext;
begin
  with ctx.script as Spending do        { ref, datum now in scope }
    with datum as VestingDatum do       { beneficiary, deadline now in scope }
      begin
        require ctx.tx.SignedBy(beneficiary);
        require ctx.tx.Validity.StartsAtOrAfter(deadline);
        accept
      end
end.
```

`with` means "open this record's fields into scope" in Pascal already; `as`
adds the proof obligation. The two narrowings nest, and the second one reads
`datum` — a name the first one introduced.

### AdaBasic — `WITH … AS … / END WITH`, the block form

```
PLUTUS V3
TYPE VestingDatum beneficiary AS KEYHASH, deadline AS TIME
CONTEXT CTX AS SCRIPTCONTEXT
WITH CTX.SCRIPT AS SPENDING
  WITH DATUM AS VestingDatum
    REQUIRE beneficiary IN CTX.TX.SIGNATORIES
    REQUIRE CTX.TX.VALIDITY.FROM >= deadline
    ACCEPT
  END WITH
END WITH
```

`REQUIRE beneficiary IN CTX.TX.SIGNATORIES` rather than the shipped
`REQUIRE HAS_SIGNER beneficiary`. The old spelling never says where the
signatories come from, while the line under it spells out
`CTX.TX.VALIDITY.FROM` — so half the surface named its paths and half hid
them behind a keyword.

A block that bounds the scope, in the surface's existing uppercase register.

### CardaLog — unification, which is narrowing and binding at once

```prolog
:- plutus(v3).
:- context(Ctx).

script(Ctx, spending(_Ref, just(D))),
datum(D, vesting_datum(Beneficiary, Deadline)),
tx(Ctx, Tx),
signatories(Tx, Signers), member(Beneficiary, Signers),
validity_from(Tx, From), From >= Deadline.
:- residual_sc.
```

The purest form. `spending(_Ref, just(D))` is simultaneously the purpose
declaration, the `Maybe` narrowing and the field binding; a context that does
not match simply fails, which is the fail-closed semantics the other three
have to spell out. `_Ref` also shows the TxOutRef sitting where it really
sits, as the datum's sibling, which no previous surface made visible.

Note `tx(Ctx, Tx)` before the signature check, rather than the shipped
`tx_signed_by(Ctx, Beneficiary)`. The latter takes the whole context and
reaches into `.tx.signatories` inside the predicate — sugar that hides a path,
which is the same move as putting the datum beside the redeemer. Projecting
`Tx` first costs one goal and keeps the rule that every access is a stated
path.

### Karda — `$` is q's cast; `` ` `` is lookup

```
plutus: v3
ctx: ScriptContext
VestingDatum: [beneficiary: PaymentKeyHash; deadline: PosixTime]

s: Spending $ ctx`script
d: VestingDatum $ s`datum

signed:   d`beneficiary in ctx`tx`signatories
unlocked: ctx`tx`validity`from >= d`deadline
require["vesting claim failed"] signed & unlocked
```

`$` is q's cast: bind the result. `` ` `` is k's dict apply (`s`datum` is
`s` at key `` `datum ``). `.` is **not** lookup — it is apply-at-depth and
special names (`.z`, `.Q`). A bare `Spending $ ctx`script` does not open
fields; that is Pascal `with`, which belongs to PasCard. Failed constructor
rejects (on-chain we cannot yield q's null).

## One rule the examples must not break

A leg takes what it needs, and the path to it is written in the source. Two
of the first drafts broke this: CardaLog's `tx_signed_by(Ctx, B)` and
AdaBasic's `REQUIRE HAS_SIGNER b` both accept the whole context, or nothing at
all, and locate the signatories themselves.

That is the same error as the datum/redeemer split, one level down. A surface
that hides `ctx.tx.signatories` inside a keyword is again modelling something
other than what the ledger passes, and it is the shape a reader has to
memorise rather than read. The convenience is real — `HAS_SIGNER b` is shorter
— and it is the kind of convenience this design exists to refuse.

## Where the types come from

Two kinds of name appear in these sources and they have opposite answers.

**Ledger types are supplied by the version.** `ScriptContext`, `TxInfo`,
`ScriptInfo`, `Spending`, `Minting`, `TxOutRef`, `PubKeyHash`, `PosixTime`,
`Value` — none of these is the contract author's to define. Their shape is
fixed by the Plutus version, and `plutus v3` is what selects them. The version
declaration is an import: it says which ledger's vocabulary this source is
written against, which is exactly why it also determines that there is one
argument rather than three. A source cannot declare `Spending`, and a source
that tries is wrong in the same way a program declaring its own `Int` would
be.

**Contract types are declared in source.** `VestingDatum` is not a ledger
type. The datum's shape was chosen by whoever wrote the contract that locked
the UTxO, and nothing in the ledger constrains it beyond "some Data". So the
narrowing `datum as VestingDatum` is a claim the author is making about a
value the ledger hands over untyped, and the source has to say what the claim
is. That the claim is checked at run time and fails closed is the whole point
of spelling it as a narrowing.

### What this means for the implementation, which is currently wrong

There is no shared ledger vocabulary today. The type names are defined four
times over, in four spellings, in four frontends:

| language | spelling | defined in |
|---|---|---|
| PasCard | `PubKeyHash`, `PosixTime` | a builtin-name list in `parse_rd.ml` |
| AdaBasic | `KEYHASH`, `TIME` | surface keywords |
| Karda | `Payment_key_hash`, `Posix_time` | `typed_schema.ml` |
| CardaLog | `::bytes`, `::int` | surface annotations |

`src/common/plutus_v3.ml` is the single source of truth for the *layout* —
constructor tags and field indices — and the backend uses it. But it is
constants, not a type environment, so no frontend consumes it as vocabulary.
Each has hand-copied the parts it needed.

Four spellings are fine and wanted: a BASIC saying `KEYHASH` where a Pascal
says `PubKeyHash` is the point of having four surfaces. Four *definitions* are
not. The version should select one shared, versioned ledger environment —
what variants `ScriptInfo` has, what fields each carries, what element types
exist — and each surface should map its own spelling onto that. Then adding
V1/V2 support is adding an environment rather than editing four frontends and
hoping they agree, and a ledger change that four surfaces missed becomes
impossible rather than merely unlikely.

This is a prerequisite for the design above rather than a consequence of it:
`with ctx.script as Spending` cannot be checked without knowing what variants
`ctx.script` has, and today no frontend knows that from anywhere shared.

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

## What this removes

Three declarations from the shipped surfaces disappear, and none of them is
replaced by anything:

- `purpose:` — the narrowing of `ctx.script` states the purpose, and the S-02
  gate follows from it. A separate line could disagree with the code; this one
  cannot.
- `datum:` — the datum is reached by path and narrowing, like everything else.
- `ignores:` — there is nothing to ignore when there is nothing to bind.

What is left is one argument, paths from it, and one operation for proving a
constructor. That is a smaller language than what we shipped, and a more
truthful one.

## What this does not change

The four surfaces still lower to one shared backend, so agreement between them
on a test vector remains one program evaluated four times. Making the surfaces
honest about the ledger does not make them independent implementations.
