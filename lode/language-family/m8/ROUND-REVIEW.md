# m8 narrowing round — lane reviews

## CardaLog — accepted (commit a47bc616)

Verified: `make test-cardalog` green (214, was 201), `make test` exit 0 after
merging, ACL clean. The design's example parses **verbatim**.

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

The three declarations are gone and their absence is enforced: `:- purpose`,
`datum_type`, `datum(_)`, `redeemer(_)` are each located errors pointing at
the narrowing spelling, and the old path-hiding legs are refused with "hide
the path". Narrowing is required exactly once and lowers to `declare_purpose`
at the outermost position, so the gate is what the source narrowed and cannot
disagree with the legs — which also makes a bare `script(Ctx, rewarding(_)).`
a complete program, the case `declare_purpose` was added for.

Two fits worth recording. **Field kinds are inferred from use** rather than
annotated, because the design's example writes `vesting_datum(Beneficiary,
Deadline)` with no `::bytes`/`::int`: `member` demands a key hash, `>=`
demands a time, a field used as both is a located conflict, and a field used
nowhere must be `_`. That is a better answer than the annotations the previous
round required. **A line may carry several goals**, so the design's
comma-conjunction body works; a test pins that it compiles byte-identically to
the one-goal-per-line form.

`Ledger_v3` fit with no local copy — variant names, arities and field names
all come from it, and the only local mapping is variant-name to
`guard_purpose`, which is exactly the mapping the work order asked for.

### The finding that lands on the controller

**The two projections I added last turn have no consuming leg.**
`with_spending_ref_field` and `with_minting_policy` bind bytes and integers,
but no fragment compares a bound value against anything except signatories
(membership) and validity (`>=`). So a surface can offer `ctx.spending.ref`
and then do nothing with it.

This is mine and I should have seen it: my own test for the ref projection
used `signer_present_bound` on the transaction id, with a comment admitting it
was a stand-in because "an equality on bytes is not available". I shipped a
projection whose only demonstrated use was an abuse of another leg.

CardaLog's response was right — it refuses a *named* variable in the
ref/policy/credential/index/cert/voter positions with "no leg reads it yet —
write `_`", rather than surfacing a path to a value nothing can consume.

Combined with AdaBasic's m7 finding (no bound-integer equality, so "the
redeemer must equal exactly N" is only expressible by abusing
`dispatch_redeemer_int`), the missing piece is one thing: **an equality leg
over bound values**. It closes both. Deferred to the post-round API pass
rather than added now, because three lanes are still running.

Two more, recorded:

- **Proving `Nothing` is not expressible.** `spending(_, nothing)` is a
  located refusal: the backend reads the datum but has no require-absence
  fragment, so a spending script that requires the *absence* of a datum
  cannot be written. Honest, and a gap.
- **Purpose relaxation.** Membership and validity legs are now allowed under
  any purpose, since they read TxInfo, which exists under every variant, and
  the gate is `declare_purpose`'s job. The previous view's "deadline leg gates
  spending" error existed only because the leg used to be the gate carrier.
  Datum narrowing and mint facts stay structurally purpose-bound.

Their `make test` showed a 600s timeout in the Midnight backend's external
proof tool lifecycle. It does not reproduce here — `make test` is exit 0 on
the merged tree — so it is worktree-environmental, the same class as the stale
`_build` residue two lanes hit in m7.

## AdaBasic — accepted (commit e69f44df)

Verified: `test_a4l_narrowing.exe` 10/10, `make test` exit 0 after merging,
ACL clean, `Ledger_v3` the only source of ledger shape. The design's example
compiles **verbatim**, indentation included.

Three fits, one of which is a genuine improvement on the design.

**Literals must be quoted.** Rule 1 says an unresolved name is an error and
never a literal — but then a surface needs some way to *say* a literal, which
the design never specified. `REQUIRE "ben" IN CTX.TX.SIGNATORIES` compares a
literal key; a bare `ben` resolving to nothing is a located error that teaches
the quoting rule. That closes the case-folding bug class by construction
rather than by assertion: the bug that baked `#43555354` into an artifact
required a bare identifier to be silently readable as a key, and now it is not
readable as one at all.

**`IN` and `>=` are type-directed rather than name-directed.** The right of
`IN` must resolve through `Ledger_v3` to a list of the bytes family, the left
of `>=` to a PosixTime. `CTX.TX.SIGNATORIES` passes because of what it *is*,
so `CTX.TX.VALIDITY.TO >= …` works for free and `CTX.TX.DATUMS IN …` is
refused with the found type named. This is what having a shared vocabulary
buys, and it is the first place a lane has used it for more than name lookup.

**Binding is the proof of Just.** Narrowing a datum requires binding every
declared field, so a narrowed datum rejects a `Nothing` context even when no
leg reads a field. The Maybe honesty is therefore structural rather than a
consequence of some leg happening to touch the value.

The round's most useful single artifact: a **rewarding** program that accepts
its own context and rejects a spending one. No earlier AdaBasic route could
state that purpose — it is the six-purpose gate extension from the m7 API pass
being used end to end, by a frontend, for the first time.

### Findings — both are `Ledger_v3` gaps, and both are mine

1. **Lookups are exact-match while surfaces case-fold.** `record` / `variant`
   / `field_of` compare strings exactly, and this surface writes
   `CTX.TX.SIGNATORIES` against `"signatories"`. The lane bridged with
   case-insensitive wrappers over the exposed lists — correctly, copying no
   shape — but if the other lanes need the same bridge that is four copies of
   it, which is the exact multiplication `Ledger_v3` exists to stop.
2. **The variant-to-purpose mapping is frontend-side.** Every frontend must
   map `Ledger_v3`'s six variant names onto
   `Cabol_kernel.Script_context.purpose`. It maps names rather than shapes, so
   nothing can drift silently, but it is one copy per frontend of a mapping
   between two modules the controller owns.

Both go in the API pass with the equality leg. Together they say the same
thing: `Ledger_v3` was built as a description and is being used as a lookup
service, and it should offer the lookups.
