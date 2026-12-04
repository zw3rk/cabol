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

## What now holds — and how far it reaches

> **Correction (2026-08-17, independent review).** This section previously read
> "Each public Spending entry point records a guard". That is false, and the
> overclaim mattered: an independent reviewer measured that **16 of 44 shipped
> family sources are purpose-gated; 28 are not.** Ungated: FC00 ×4, FC01
> `claim`/`refund` ×8, FC03 ×4, FC05 `claim`/`cancel` ×8, FC07 ×4. Gated: FC01
> `port`, FC02, FC04, FC06 ×4 each.
>
> Two causes, both verified by execution:
>
> 1. Most family sources are built by `Residual_sc_pred` entry points
>    (`compile_residual_sc_legs`, `compile_signer_member`,
>    `compile_signer_count_ge`, `compile_vault_s3_claim/cancel`), which
>    assemble CPS by hand and never route through `Residual_sc_fragment`. They
>    cannot receive the gate as built.
> 2. Even inside `Residual_sc_fragment`, two **public** entry points finalize
>    with no guard: `with_decoded_context` (it inherits
>    `callback.spending_guard`, and every `*_in_context` fragment carries
>    `None`) and `unit_success`.
>
> The sharpest illustration: `require-tx-signed-by ben` is purpose-gated in
> FC02 PasCard and ungated in FC07 PasCard — same policy text, different
> internal builder. A Rewarding `ScriptInfo` is accepted by the ungated 28.
>
> **S-02 is therefore closed for the fragment-built routes only, not for the
> family as a whole.** Extending it means either routing the
> `Residual_sc_pred` builders through the fragment API or giving them their
> own gate. That is unstarted.

### Extension (2026-08-18): cause 1 closed, cause 2 still open

Cause 1 is fixed. The S-02 logic was extracted verbatim out of
`Residual_sc_fragment` into a shared `Backend.Purpose_gate`, so it exists once
and both builders use it. `Residual_sc_pred.compile_program` — the single choke
point every hand-built residual passes through — now wraps its program in that
gate. The extraction was checked for faithfulness rather than merely for
compiling: 36/36 fragment tests stayed green and the composed M8 artifacts came
out byte-identical (113,981 / 50,163 / 31,700).

One route opts out, deliberately and by name: `eval_vault_deadline_eq` passes
`~consumes_script_context:false` because it applies a bare datum, not a
ScriptContext. Gating it would have made it reject its own valid input. The
opt-out is a labelled parameter, not a silent special case.

A whole-tree test now enforces this: `test_s02_every_family_source_is_purpose_gated`
enumerates every shipped family source, compiles it, substitutes a Rewarding
`ScriptInfo` (`Constr 2 [B "cred"]`) into the ScriptContext, and fails if any
accepts. It was proven load-bearing by a negative control: with the gate
reverted the test fails with **24 of 44 shipped family sources accept a
Rewarding ScriptInfo**.

That 24 does **not** contradict the reviewer's 28 ungated. Ungated and
accepting are different properties: some ungated sources happened to refuse the
substituted context anyway, because their own guard failed against it. 24 is
the count that actually accepted — a subset of the 28 that carried no gate. The
reviewer's number is the one that describes the code; this one describes the
observed blast radius.

### Cause 2 closed the same day

`with_decoded_context` now takes a **required** `~purpose` and records the
guard itself, so decoding a ScriptContext and forgetting the gate is no longer
expressible. `purpose` is required rather than defaulted on purpose: which
purpose a route demands is a decision, and a default would let it be made by
omission. A guard already carried by the callback still wins, so nothing is
gated twice. `unit_success` keeps `spending_guard = None` and that is correct —
it is a bare unit halt that reads no context.

Behind that, `fragment` gained a `decoded_context` field, so `term` can tell a
program that deliberately reads no context from one that reads a context and
lost its guard. The latter now fails closed with `A4G-E-UNGATED-CONTEXT`.
That check is unreachable through the public API today and is kept as a
backstop against a future entry point, not as a live check.

This was not free, and it was not cosmetic. Closing cause 2 gated **25 call
sites** across PasCard, AdaBasic, Karda and CardaLog that had been decoding a
ScriptContext with no purpose check at all. Ten test fixtures were then found
to be building a placeholder `ScriptInfo` of `Constr 0 []` — not a valid
Spending shape — and were corrected to a real
`Constr 1 [TxOutRef, Nothing]` through a new
`Sc_fixture.data_script_info_spending_no_datum`. The fixtures were corrected,
not the gate loosened.

Nothing was double-gated: `Residual_sc_pred` never touches the fragment API,
and the already-gated M8 composed artifacts stayed byte-identical at
113,981 / 50,163 / 31,700 across both changes.

For the routes that do carry it: each such public Spending entry point records
a guard; `term` discharges it once as a prefix that **dominates** the whole
body, so no business logic runs before the purpose is proven. The prefix extracts field 2, requires the Spending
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
not an on-chain limit.

> **Correction (2026-08-17, independent review).** This paragraph previously
> claimed "roughly 212 more bytes on every Spending validator". Both halves
> were wrong. The 388 → 600 / 394 → 606 figures were not a before/after at all:
> they are the *current* values of two *different* routes. Measured cost on the
> a1b Cancel route is **~76 flat bytes**, and the **Claim route measures
> byte-identical before and after** — because it is one of the ungated routes
> above. The ceilings raised on that false basis have been tightened from 700
> to 450, close to the measured value, since 700 was loose enough to hide a
> real regression.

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

### FC04 one-shot, completed the same day (`b1032773`, `69ff49ff`)

`minting_policy_is` is only a purpose and identity check, so building the FE
ports on it would have shipped a weaker check as coverage — the "fake theater"
the FC04 SPEC explicitly warns against. The real semantics landed instead, as
two composable legs:

- **`minting_exactly_one_token`** — under the script's *own* CurrencySymbol,
  projected from ScriptInfo rather than supplied by the caller, exactly one
  TokenName at quantity exactly one. Unrelated policies in the same mint Value
  are skipped, so it works in a transaction minting several policies; a second
  entry for our own policy is rejected rather than merged.
- **`minting_authority_input_spent`** — the frozen authority reference occurs
  among `TxInfo.inputs` **exactly once**. Twice rejects rather than counting as
  present, and that is precisely what makes the policy one-shot: the reference
  can be consumed only once on chain, so the mint cannot be repeated.

They compose through the existing success continuation rather than a new
combined entry, so each stays independently testable. Both are bounded, and
exceeding a bound rejects rather than truncating.

Kernel fixtures gained `data_mint_value`, `?mint`, and `?input_refs`: without
them the mint field was always an empty list and every input shared a
hardcoded `in_tx`, so none of absence, wrong id, wrong index, or duplication
was testable.

A placement bug is worth recording because the RED test caught it immediately:
in `data_txinfo_stub` the field comments *trail* their values, so the mint
Value first went into slot 5 (`tx_certs`) instead of slot 4. The residual
reported `unMapData: expected Data (Map _)` on the first run.

**Limits, stated rather than implied:** the input encoding is the teaching
DEF-011 `Constr 0 [B tx_id; I index; TxOut]`, not the ledger's `TxInInfo`
wrapping a `TxOutRef`, so this matches the family substrate rather than a real
ScriptContext. W10-D003 is **substrate complete, FE ports missing**.

## Still open

- ~~The four FC04 FE ports on top of the one-shot legs~~ — **done 2026-08-17**;
  all four ship an FC04 source driven by shared evaluation vectors, and
  W10-D003 is closed.
- Moving the family substrate from teaching input/Value encodings to ledger
  shapes, if real-ScriptContext fidelity is ever wanted.
- The R4 process clauses above.
- ~~Whether the gate's price is right, or whether a cheaper encoding is worth
  an optimisation round.~~ **Answered 2026-08-18, and the answer was not a
  cheaper encoding.** `Residual_sc_pred` was compiling at
  `Optimization_level.default`, which is O1, while O3 carries exactly the
  passes this code needs: force/delay cancel, CSE, and forced-builtin prelude
  sharing. The gate emits repeated `force (force (builtin sndPair))` and four
  `force (builtin tailList)`, none of which O1 shares. Measured end to end on
  the PasCard flagship routes:

  | Route | flat bytes | pluc CPU | pluc memory |
  |-------|-----------|----------|-------------|
  | FC01-accept | 545 → 317 (−42%) | 16,679,480 → 12,087,480 (−28%) | 65,021 → 36,321 (−44%) |
  | FC03-accept | 396 → 225 (−43%) | 10,627,029 → 7,834,931 (−26%) | 42,940 → 26,438 (−38%) |

  Every gated route is now smaller and cheaper than it was **before the gate
  existed**: the gate cost ~2.6M CPU, and O3 returns ~4.6M on FC01.

  The duplicate unwrap is still there in the CPS, but O3 already absorbs much
  of it. Gate marginal cost at O3, in compact bytes: +296 on vesting-claim,
  where the body also decodes the context and CSE can share the work, against
  +524 on accept-all, where nothing else decodes it. That ~230-byte spread is
  the sharing already happening. A decode-once refactor would chase what is
  left of it, which is why it is no longer worth doing on size grounds alone. The 2026-08-18 extension sharpens this: the
  gate is a fixed prefix costing ~5,250 *rendered UPLC characters* (not flat
  bytes — a different unit from the line above, measured by the W11 cost
  envelope), so it is proportionally worst on the smallest residuals:
  signer-member 4,831 → 10,081 (+109%), vault-s3-claim 24,244 → 29,494 (+22%).
  Closing cause 2 the same day added a second body of measurements, on the
  routes that had never been gated at all. Every one is a measured
  before → after, re-pinned rather than relaxed:

  | Route | Metric | Before | After |
  |-------|--------|--------|-------|
  | PasCard FC03-v2 | pretty / flat | 51,436 / 561 | 57,518 / 635 |
  | PasCard FC01-v2 | pretty / flat | 50,093 / 584 | 56,091 / 658 |
  | PasCard FC05 v2 | fingerprint | `8f0b4c7d…` | `ebcd272c…` |
  | PasCard FC05 v2 | Claim CPU / mem | 18,316,994 / 73,318 | 20,952,715 / 82,873 |
  | PasCard FC05 v2 | Cancel CPU / mem | 11,166,251 / 44,067 | 13,801,972 / 53,622 |
  | AdaBasic FC01 live | CPU / mem | 12,336,888 / 48,228 | 14,972,609 / 57,783 |

  The execution cost is remarkably consistent: ~2.6M CPU units and ~9.5k
  memory units per invocation on every route, because the gate is a fixed
  prefix rather than anything proportional to the validator.
- **Residual routes compile at O3 wherever no source map is emitted.**
  Implemented as one policy in `Compile`: a residual never compiles below O3.
  Getting there took one wrong turn and one wrong judgement, both recorded
  because the reasoning matters more than the result.

  *Source-map fidelity — a real constraint.* O3's CSE and eta reduction
  rewrite the bindings a source map refers to, and the residual routes that
  emit one assert exact structural source-map equality. Applying O3 regardless
  broke **12 suites** across all four frontends; scoping to
  `emit_source_map = false` fixed all 12, which confirms the diagnosis rather
  than assuming it. Optimising the mapped routes requires the maps to survive
  O3 first, and remains open.

  *Residual honesty — where I was wrong.* CardaLog's empty-relation tests
  assert that a fold over an empty relation still emits its comparison
  builtin. I first read that as the property `ebcb95cb` defended when it
  reverted product-closing banks via vacuous ACCEPT residuals, and declined to
  touch it. That conflated two different things. `ebcb95cb` was about gutting
  contract **source** so the host decides; this is the **compiler** folding a
  computation that was already constant. Constant folding can only remove what
  is constant, so it cannot turn a context-dependent decision into a constant
  — verified, not assumed: the whole-tree S-02 test still passes at O3, so
  every family source still rejects a foreign purpose, and the non-empty
  CardaLog fold tests still emit their builtins because a recursive list-walk
  is not unrolled.

  The facts settle it. `Relcore` takes its amounts from a host-side
  `fact_base`, so `sum(empty) >= 0` is constant at compile time; at O1 the
  emitted UPLC walked a constant list to recompute a known answer. At O3:

  | Program | O1 | O3 |
  |---------|----|-----|
  | `sum(empty) >= 0` | list-walk + comparison | `(lam ctx (con unit ()))` |
  | `sum(empty) >= 1` | list-walk + comparison | `(lam ctx (error))` |
  | CardaLog sample artifact | 2,421 bytes | 814 bytes (−66%) |

  Every failure was on a "this builtin appears in the UPLC" assertion; no
  evaluation assertion failed. Those assertions pinned the theater rather than
  the property, and W8's own docstring already conceded the point — "the
  runtime outcome is the real anti-theater signal". The three tests now assert
  the fold **and** the outcome, which is strictly stronger than before: they
  hold that the constant decision is folded away *and* that accept/reject is
  unchanged.

- **The gate re-unwraps the ScriptContext.** The purpose gate does its own
  `PUnConstrData` on the context and then on the ScriptInfo, and the outer
  decoder unwraps the context again — four unwraps in the prefix where two
  would do (pinned by `assert_shared_outer_decoder`). Decoding once and
  checking the purpose from the already-decoded fields would remove the
  duplication. This is the concrete shape of the "cheaper encoding" question
  above, and is where an optimisation round should start.

Nothing was pushed or deployed.
