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
