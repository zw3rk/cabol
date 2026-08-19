# m7 datum-binding round — dispatch incident and lane reviews

## Dispatch incident: every lane was fired twice (controller error)

The four work orders were dispatched twice into the same four worktrees.

What happened: the first dispatch used `nohup … &` from the controller shell.
Its log files stayed empty and a `pgrep` for the worktree paths returned
nothing, so the batch was read as dead and a second batch was issued through
the harness's own background mechanism. The first batch was in fact alive —
zcode buffers its output until it finishes, and the `pgrep` pattern matched
the worktree path rather than `zcode.cjs`, so it found nothing. Two workers
were then live in each worktree at once.

This is a controller process failure, not a lane fault, and not a defect in
the dispatch scripts. Two agents writing one worktree can corrupt both runs;
that it did not is luck plus one lane's care.

The Karda lane caught it: its second worker saw files changing under it
mid-session (`family_policy.mli` already modified at first read, a diff
growing from 180 to 236 lines between checks, a test file appearing while it
read the tree), stood down rather than writing, waited for the first worker
to commit, and then verified that commit independently. That is the correct
response and it is why Karda's result is trustworthy.

**Rules for next time.** Confirm liveness by the thing being run
(`pgrep -f zcode.cjs`), not by the argument path. Treat an empty log as no
evidence either way, because the tool buffers. Never re-dispatch into a
worktree without first proving the previous worker is gone.

## Karda — accepted (commit b2dde3de)

Verified by the controller rather than taken from the lane's report:
`test_datum_bound.exe` 8/8, `make test-karda` green, and `make test` exit 0
with the C32 census PASS after merging. Only `src/karda` and `test/karda`
were touched; nothing under `examples/`, no backend edits, no trailers.

Syntax landed, simpler than the work order proposed:

```
signed: datum.beneficiary in tx.signatories
unlocked: tx.validity.from >= datum.deadline
ok: signed & unlocked
require["vesting claim failed"] ok
```

Scalar membership replaces the proposed `[datum.beneficiary]` / `int'` / `+/`
/ `>= 1` chain: a threshold over one element can only be one, so the count
machinery stated nothing the membership did not. Accepted.

The decisive test is the right shape — one `compiled ()` artifact evaluated
against six contexts, including accept for a `cust` datum signed by `cust`
and reject for a `cust` datum signed by `ben`. A baked-in constant cannot
produce that pair, which is the whole point.

### Two deviations, both recorded rather than waved through

1. **The datum shape is fixed, not source-declared.** The work order asked
   that a source declare the shape; the commit fixes
   `datum.beneficiary : PaymentKeyHash` and `datum.deadline : PosixTime` in
   `family_policy_schema` with indices 0 and 1 fixed in the lowering. The
   lane's argument is that the work order itself fixes the V3 datum shape.
   That is true but not the whole story: the backend takes any field index
   and either element type, so a source-declared shape is supportable today.
   Accepted for this round, open as a follow-up — the family ports cannot
   honestly claim "declares its datum" until it lands.

2. **A mistyped field reports as unknown.** Through `compile_located`,
   `datum.deadline` used where a signer is expected surfaces as E2001
   "unknown projection" rather than a type error. Located, so the route still
   qualifies, but the code misdescribes the fault. Follow-up.

## AdaBasic — accepted (commit 07e14bb9)

Verified by the controller: `test_a4j_datum_bound.exe` 6/6, and `make test`
exit 0 with census PASS after merging. Only `src/adabasic` and
`test/adabasic` were touched.

Syntax landed as proposed, with the declaration given a sharper meaning than
the work order specified: the element kind pins the field index, so `KEYHASH`
binds field 0 and `TIME` binds field 1 of `Constr 0 [B; I]`. Either may be
declared alone, at most one of each, and declaration order does not matter.
Literal legs still compose — a literal `HAS_SIGNER cust` beside
`HAS_SIGNER DATUM.beneficiary` requires both signatures.

The lane found a routing hazard worth recording: the canonical parser's
`HAS_SIGNER` / `VALUE_PAID_TO` arms would have taken `DATUM.beneficiary` for
a literal signer name before the scanner that owns the declaration ever saw
it. `surface.ml` now refuses DATUM-operands in those two arms so such sources
fall through to the scanner and get a located error. That is the same
canonical-route-is-more-permissive-than-the-scanner shape this lane has been
caught by before.

### Its test was better than the substrate's, and has been adopted

`no-beneficiary-baked-into-artifact` asserts that the bytes of `ben`
(`62656e`) and `cust` (`63757374`) do not occur anywhere in the emitted UPLC,
and that `equalsByteString` does — a direct statement of "nothing is baked
in". The outcome matrix alone would still pass if a constant were embedded
and simply never matched, so this is the stronger property. It has been
copied into `test/backend/test_residual_sc_fragment.ml` so every lane
inherits the standard rather than only the one that thought of it.

### Backend API findings from this lane

No misfits. Three notes, all accepted as accurate: the binder-in-scope
callback removed any need for `datum_field_binder` precomputation; the
automatic S-02 gate made the Minting rejection free; and `index` plus
`datum_element` can name datum shapes the current `Sc_fixture` cannot build,
so if the datum ever grows past `Constr 0 [B; I]` a shape-naming helper would
stop four lanes hand-pinning indices separately.
