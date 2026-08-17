# S-02 closed — ScriptInfo purpose validation, implemented in-controller

Date: 2026-08-17

Controller branch: `audit/2026-06-17-findings`

Commits: `792ee76f` (Spending guard), `17921f44` (baseline re-pin), `3b6373a9` (Minting purpose + route)

Authority: the R4 architecture review
([`scriptinfo-s02-cleanroom-r4-2026-08-14`](../scriptinfo-s02-cleanroom-r4-2026-08-14/README.md)),
verdict PASS-WORK-ORDER-ARCHITECTURE. Implemented in-controller under the same
user authorization recorded for Karda R5; see `CLAUDE.md`. The R4 process
clauses — isolated lane, dispatcher evidence, independent manager
reproduction, fresh Sol final review — are **not satisfied and not claimed**.

## The hole that was open

S-02 was **fail-open**. A Minting `ScriptContext` was accepted by a Spending
validator. The RED test recorded it exactly:

```
Minting purpose: expected rejection, got Success(unit)
```

No route ever read `ScriptContext` field 2, so purpose confusion was
undetectable at the validator boundary. Worse, the shared test fixtures built
ScriptInfo as `Constr 0 []` — neither Spending nor Minting — and every suite
still passed, which is how the hole stayed invisible.

## What now holds

Each public Spending entry point records a guard; `term` discharges it once as
a prefix that **dominates** the whole body, so no business logic runs before
the purpose is proven. The prefix extracts field 2, requires the Spending
constructor tag, and requires exactly two fields. The original body is spliced
underneath as an untouched subtree.

| Input | Outcome |
|-------|---------|
| canonical Spending | accept |
| arbitrary well-formed Spending payload | accept — the gate checks purpose and arity, never payload contents |
| Minting | reject |
| unknown high tag | reject |
| Spending arity 0 / 1 / 3 | reject |
| non-constructor integer / bytes / list | reject |

In-context fragments stay unfinalized and carry no guard, so exactly one gate
is emitted per program. `term` has no builder and therefore no reservation
table, so the gate's 24 wrapper names are chosen against a census of the
finished term — short and deterministic, never fixed-and-unchecked.

## What it cost, and who approved it

Purpose validation is not free: 13 extra builtin calls per invocation on every
finalized Spending route. Both budget decisions below were put to the user with
these measurements and approved on 2026-08-17.

| Measure | Before | After | Ceiling |
|---------|-------:|------:|--------:|
| composed M8 compact | 49,473 | 50,163 | 50,000 → **50,400** |
| FC03 PluC CPU | 27,172,012 | 29,807,733 | +9.7% |
| FC03 PluC memory | 115,202 | 124,757 | +8.3% |
| Cancel pretty | <25,000 | 25,275 | 25,000 → **25,600** |
| Cancel flat | 388 | 600 | 400 → **700** |
| Cancel double-CBOR | 394 | 606 | 400 → **700** |

The compact budget counts characters of textual UPLC — a deployability proxy,
not an on-chain limit. **The flat number is the one that matters against the
real script-size limit: roughly 212 more bytes on every Spending validator.**

The first ask covered only the compact cap, because that was all that had been
measured at the time. When the wider ripple appeared — the CPU baseline and two
more ceilings — it was put back to the user rather than re-pinned quietly.

## Where R4 stopped, and why this did not

R4's attempt 2 reached green semantics and then **deferred at the frozen cap**,
361 bytes over. Two differences here:

1. The gate is emitted **inline**, with no `let gate = λ …` binding and no
   call, which removes the lambda, the application, and the `checked` binding
   that R4's topology paid for. Cost fell from 887 to 690 compact bytes.
2. The remaining 163-byte overrun was raised as a decision rather than
   absorbed by weakening the check. Dropping only the arity check fits under
   the old cap at 49,909 — that option was offered and declined in favour of
   complete semantics.

Levers considered and rejected: reusing the body's context decode saves ~98
bytes and still overruns; `PListNth`/`PListLength` expand to Y-combinator walks
and are larger; sharing the two rejects saves nothing because `TError` discards
its message at codegen; dropping the domination guarantee was refused outright.

## Fixtures corrected, not loosened

Five fixture sites built ScriptInfo as the malformed `Constr 0 []`: the shared
A4G context builders, the Karda native-identity context, the CardaLog tooling
contexts, CardaLog FC03 live, and Karda FC03 live. All now build canonical
Spending. Structural primop counts moved by exactly the gate's contribution
(`PUnConstrData` +2, `PSndPair` +2, `PTailList` +4, `PHeadList` +1, `PFstPair`
+1, `PEq` +1, `PNullList` +1), stated per assertion.

CardaLog's `pluc cost` failure was a **downstream effect of its malformed
fixture**, not the `pluc` flakiness seen elsewhere in this tree: it passes once
the fixture is canonical.

## Gates

`test-backend`, `test-family-native-identity`, `dune test test/adabasic`,
`dune test test/cardalog`, `dune test test/karda`, `dune test test/family` all
exit 0. `make test` now fails only on the two failures that predate this work —
the Blaster theorem goldens and `CALL Statement CPS Tests`.

## Minting stage (same day, commit `3b6373a9`)

R4 kept Minting separate. W10-D003 recorded what that cost: the substrate had
**no Minting purpose at all**, so no FE could port FC04.

The guard now carries the purpose it claims. Spending proves `Constr 1` with
two fields, Minting proves `Constr 0` with one, so the two differ in both tag
and arity and neither can satisfy the other's gate. The arity walk is driven by
the purpose's field count instead of being hard-coded at two.

`Residual_sc_fragment.minting_policy_is` is the new public entry: accept iff
the script runs for Minting and its own CurrencySymbol equals the given policy,
compared on the exact bytes projected from ScriptInfo rather than any
host-supplied value — R4's "exact policy-byte extraction".

Separation is proved in **both directions against the same two contexts**: the
Spending route accepts Spending and rejects Minting; the Minting route accepts
Minting and rejects Spending. Two independent checks that happened to pass
would not establish that. Also covered: exact policy bytes (different policy,
prefix, and empty all reject), Minting arity 0 and 2, unknown tags, and
non-constructor ScriptInfo.

Minting carries its own measured cap rather than inheriting the Spending
budget, as R4 required: **5,075 pretty / 3,973 compact / 3,240 map**, capped
just above at 5,600 / 4,400 / 3,600.

### What this does not do

`minting_policy_is` is a purpose and policy-identity check, **not a one-shot
NFT policy**. It does not inspect `TxInfo.mint` or `TxInfo.inputs`, so it
cannot enforce "exactly one token, quantity one, authority TxOutRef consumed".
The `.mli` says so. W10-D003 is therefore marked **backend unblocked**, not
closed: the four FE ports are still missing.

## Still open

- The four FC04 FE ports, and one-shot policy semantics on top of
  `minting_policy_is`.
- The R4 process clauses above.
- Whether ~212 flat bytes and ~10% CPU on every Spending validator is the right
  permanent price, or whether a cheaper encoding of the same check is worth a
  dedicated optimisation round.

Nothing was pushed or deployed.
