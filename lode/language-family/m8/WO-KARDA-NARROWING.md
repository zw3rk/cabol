# WO Karda — narrowing the one script argument

**Living spelling (2026-08-21):** `$` is a bound cast; lookup is `` ` `` only.
Write `s: Spending $ ctx`script` then `d: VestingDatum $ s`datum` and
`d`beneficiary`. `.` is apply-at-depth and special names, not field access.
A bare `Spending $ ctx`script` is refused (KARD-E2618). See
`SCRIPT-ARGUMENT-DESIGN.md`.

## Goal

Implement the m8 design for Karda: one argument, paths from it, and narrowing
as the single operation that proves a constructor.

## Target syntax

From the design. Fit it to your grammar — say what you changed and why — but
keep what it encodes: one named argument, a version declaration, narrowing that
both states the purpose and opens fields into scope, and no leg that hides a
path.

```
plutus: v3
ctx: ScriptContext
VestingDatum: [beneficiary: PaymentKeyHash; deadline: PosixTime]

Spending $ ctx.script          / ref, datum in scope
VestingDatum $ datum           / beneficiary, deadline in scope

signed:   beneficiary in ctx.tx.signatories
unlocked: ctx.tx.validity.from >= deadline
require["vesting claim failed"] signed & unlocked
```

## Read this first

`lode/language-family/m8/SCRIPT-ARGUMENT-DESIGN.md` is the design. This work
order implements it for your language. Read it before starting; the reasoning
matters more than the spelling, and the spelling is yours to fit.

## What changes

V3 passes **one** argument. `ScriptContext = Constr 0 [TxInfo, Redeemer,
ScriptInfo]`, and the datum is not a sibling of the redeemer — it is three
levels down, inside the Spending variant of ScriptInfo, wrapped in a `Maybe`,
with the TxOutRef as its actual sibling.

What you shipped last round declares a `datum` and a `redeemer` side by side.
That is the V1/V2 argument triple with new spelling, and it is what this round
replaces. **Three declarations go away and nothing replaces them:**

- `purpose` — narrowing `ctx.script` states the purpose, and the S-02 gate
  follows from the narrowing rather than from a separate line that could
  disagree with it.
- `datum` — the datum is reached by path and narrowing, like everything else.
- the ignore marker — with one argument there is nothing to leave unbound.

What is left is one argument, paths from it, and one operation: **narrowing**,
which proves a constructor and rejects otherwise. It appears twice, because
`ScriptInfo` is a six-way sum and `Maybe Datum` is a two-way one. The backend
already implements both the same way.

**`plutus v3` stays.** It types the argument — under V1/V2 there would be three
arguments and a different context record — and the backend enforces it.

## The vocabulary is defined for you

`Cabol_common.Ledger_v3` says what `ScriptContext` contains, what variants
`ScriptInfo` has and what each carries, and what the element types are, with
every index taken from `Plutus_v3` so it cannot drift from what the backend
walks.

**Do not hand-copy the ledger shape into your frontend.** That is how we got
four different definitions of the same thing. Map your surface's spelling onto
these names — `KEYHASH` onto `PubKeyHash`, `::bytes` onto `Bytes`, whatever
your language calls them — and resolve paths against the record and variant
definitions. Four spellings are the point; four definitions are the defect.

## Narrowing opens fields directly into scope

After narrowing `ctx.script` to Spending, `ref` and `datum` are names. After
narrowing `datum` to a declared record, its fields are names. This is Pascal's
`with` bargain: the path is written once, where the proof is discharged,
instead of at every use.

Three rules, because this makes bare names common and this project has been
bitten twice by a mistyped name becoming a silent literal:

1. **An unresolved name is an error, never a literal.** PasCard already
   enforces this (`PASC-E2308`); AdaBasic's case-folding bug violated it by
   another route and baked `#43555354` into an artifact.
2. **Shadowing is reported**, not silently rebound.
3. **Fields are in scope only inside the narrowing's body.**

## A leg must not hide the path to what it reads

`tx_signed_by(Ctx, B)` and `REQUIRE HAS_SIGNER b` both locate the signatories
themselves, from the whole context or from nothing. That is the same error as
the datum/redeemer split one level down: the surface models something other
than what the ledger passes, and the shape becomes something a reader
memorises rather than reads.

Write the path. `beneficiary in ctx.tx.signatories`, `tx(Ctx, Tx)` before the
check, `CTX.TX.SIGNATORIES` — whatever your grammar makes natural, as long as
the source says where the value comes from. The convenience of the short form
is real, and refusing it is the point of this design.

## The backend you lower to

Unchanged from the last two rounds, plus the two projections that make every
ScriptInfo variant field reachable:

```ocaml
with_datum_field        ~index ~element        (* Spending datum field *)
with_spending_ref_field ~index ~element        (* TxOutRef: 0 = id, 1 = index *)
with_minting_policy                            (* this script's CurrencySymbol *)
with_redeemer_value     ~purpose ~element      (* bare redeemer *)
with_redeemer_field     ~purpose ~index ~element
signer_present_bound    ~pkh_var
validity_starts_at_or_after_bound ~deadline_var
declare_purpose         ~purpose               (* the gate alone, no decode *)
```

`guard_purpose` now names all six purposes. Composition keeps the **outermost**
declared purpose. `declare_purpose` exists for a program that states a purpose
without reading anything else.

## Definition of done

1. The narrowing surface parses and compiles the design's example for your
   language.
2. **The three removed declarations are gone from it.** A source using the new
   surface has no `purpose`, no `datum` declaration and no ignore marker.
3. Narrowing `ctx.script` is required exactly once, and it is what gates the
   program. Narrowing to the wrong variant for what the source then reads is a
   located error.
4. **The `Maybe` is honest**: a program that narrows the datum rejects a
   context whose ScriptInfo carries `Nothing`, and a program that does not
   narrow it accepts that context. Both directions tested — CardaLog's
   `datum(_)` test from last round is the model.
5. No leg hides a path. Every value a leg reads is named in the source.
6. The scoping rules hold: unresolved name is an error, shadowing reported,
   scope bounded.
7. `Ledger_v3` is the only source of the ledger shape in your frontend. If you
   find something it does not describe that you need, report it — do not add a
   local copy.
8. One artifact, many contexts: the datum property and the redeemer property
   both, with the test values asserted **absent** from the emitted UPLC.
9. The previous surfaces still compile, or if you supersede one, say so and
   keep a test proving the old sources still build.
10. `make test-karda` and `make test` green.

## Boundaries

- Write **only** under `src/<lang>/` and `test/<lang>/`.
- Do **not** add files under `examples/` — the C32 census pins per-language
  file counts. The controller updates the corpus once all four land.
- Do **not** modify `src/backend/`, `src/common/`, `src/kernel/`, or another
  language's tree. `Ledger_v3` is shared; if it is wrong or incomplete, that is
  a finding for the controller, not an edit.
- No `Co-authored-by:` or similar trailers.

## Report back

The syntax you chose and what you changed from the design; the commit sha; the
test names; anything in `Ledger_v3` or the backend API that did not fit. Three
rounds have produced findings that were all acted on — a bad fit is a finding,
not something to work around.
