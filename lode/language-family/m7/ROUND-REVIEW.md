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
