# verify-controls — re-run of the LOCAL controls (fresh-context verifier)

Date: 2026-10-04. Verifier: control-verifier (GLM-5.3, fresh context, not an author).
Scope: re-run — not re-read — the local controls of
`SCRATCH/midnight-membership-re-2026-10-04/`, per ask. No docker, no network.
All node scripts ran only inside the sandbox copy under
`reviews/controls-rerun/`, whose ancestor chain reaches
`SCRATCH/midnight-membership-re-2026-10-04/` (so the `node_modules` symlink to
`build/midnight-testnet-spike/dapp/node_modules` resolves). Node v24.21.0.

## 0. Sandbox

```
mkdir -p SCRATCH/midnight-membership-re-2026-10-04/reviews/controls-rerun
cp -R .../smoke     .../reviews/controls-rerun/
cp -R .../scenarios .../reviews/controls-rerun/
cp -R .../contracts .../reviews/controls-rerun/
```
Result: `contracts/`, `scenarios/`, `smoke/` present in the copy. No script
was run in the real `smoke/`, `scenarios/`, or `contracts/` trees.

## 1. smoke `gather.mjs` re-run

Command (cwd `reviews/controls-rerun/smoke/`): `node gather.mjs` — exit 0.
Exact output:

```
put result: [] | state after: Array(1) [Map {<[abababababababababababababababababababababababababababababababab]: b32>: <[2a]: b8>}]
get result: 42n (expect 42)
preimage bytes: 151 | check body: 282 | prove body: 148362
replay-vs-correct-state : replay OK
replay-vs-wrong-value-state(k=43) : replay THREW: Error: mismatch between expected (<[2a]: b8>) and actual (<[2b]: b8>) read
replay-vs-absent-key-state(empty map) : replay THREW: Error: expected a cell, received null
```

All expected outcome lines are present: put result (state map shows key
`0xab`×32 → value `[2a]: b8` = 42), get result 42n, sizes 151/282/148362,
replay-vs-correct OK, and the two THROWS with the exact error strings — the
read mismatch naming expected `(<[2a]: b8>)` vs actual `(<[2b]: b8>)` (b8
values), and the absent-key error `expected a cell, received null`.

Diff vs the copied `scenarios/s2-c1-insert-read-present/replay-controls.log`
(diff of the three gather replay lines against the pristine copied log,
saved to /tmp before the step-3 driver overwrote the sandbox copy):

```
1c1
< replay-vs-correct-state : replay OK
---
> replay-vs-correct-state(k=42) : replay OK
```

Where the flows overlap, the two negative-control THROW lines are
byte-identical (same labels, same error strings); the only difference is the
`(k=42)` suffix on the OK line's label — `gather.mjs:69` labels it
`replay-vs-correct-state`, the scenario driver (`driver.mjs:61`) labels it
`replay-vs-correct-state(k=42)`. Semantics identical.

## 2. `doctor.mjs` / `doctor2.mjs` re-run (same sandbox copy)

`node doctor.mjs` — exit 0:
```
original popeq result: {"value":[{"0":42}],"alignment":[{"tag":"atom","value":{"tag":"bytes","length":8}}]}
doctored popeq result: {"value":[{"0":43}],"alignment":[{"tag":"atom","value":{"tag":"bytes","length":8}}]}
doctored bodies written
```

`node doctor2.mjs` — exit 0:
```
honest output: {"value":[{"0":42}],"alignment":[{"tag":"atom","value":{"tag":"bytes","length":8}}]}
lie bodies written
```

Both build their (doctored / fully-consistent-lie) bodies without error.
doctor.mjs prints original popeq 42 → doctored popeq 43. doctor2.mjs does
**not** print original/doctored popeq values (its source, `doctor2.mjs:19-21`,
doctors every popeq result to 43n without logging); what it prints is the
honest output (42) and `lie bodies written`. Evidence the doctoring took
effect: `cmp` of the honest `get.preimage` vs `get.doctored.preimage` and vs
`get.lie.preimage` both differ (exit 1), and the rebuilt bodies have the
expected sizes (check 282, prove 148362 bytes, timestamps 14:08).

## 3. Scenario `s2-c1-insert-read-present` driver re-run

`ls` of the sandbox dir (before running): `c1insert.check-body`,
`c1insert.prove-body`, `c1read-lie.check-body`, `c1read-lie.prove-body`,
`c1read.check-body`, `c1read.prove-body`, `driver.mjs`, `gather.log`,
`input-output.json`, `replay-controls.log`, `transcript.json` — a driver and
the log both exist. Naming note: the ask says "the driver script runA left
there"; no file is literally named `runA` — the gather/replay driver present
is `driver.mjs` (it performs both the gather/body-building and the replay
controls), and that is what I ran.

Command (cwd `reviews/controls-rerun/scenarios/s2-c1-insert-read-present/`):
`node driver.mjs` — exit 0, ends `s2 OK`. Replay-control lines:

```
replay-vs-correct-state(k=42) : replay OK
replay-vs-wrong-value-state(k=43) : replay THREW: Error: mismatch between expected (<[2a]: b8>) and actual (<[2b]: b8>) read
replay-vs-absent-key-state(empty map) : replay THREW: Error: expected a cell, received null
```

Confirmed: the replay controls throw for the wrong-value state (mismatch,
expected 2a/actual 2b b8) and for the absent-key state (`expected a cell,
received null`), and replay succeeds against the correct state. The driver
also rebuilt the honest bodies (c1read: preimage 152, check 283, prove
148363; c1insert: 158/305/148506) and the fully-consistent lie bodies
(c1read-lie: popeq 42→43 and circuit output→43 printed by `lib.mjs`
liePopeq/lieOutput) without error.

The regenerated `replay-controls.log` is byte-identical to the pristine
copied log (`diff` empty → LOG_IDENTICAL): the captured controls are
deterministic and reproducible.

## 4. Real-tree proofs cross-check (read-only)

`proofs/http-log.txt` (14 lines) cross-checked against the actual
`.check-resp`/`.prove-resp` files with a node script (node:fs only) run from
`SCRATCH/midnight-membership-re-2026-10-04/`:

```
c0read /check 200 logged=30 actual=30 -> MATCH
c0read /prove 200 logged=2940 actual=2940 -> MATCH
c0read-lie /check 200 logged=30 actual=30 -> MATCH
c0read-lie /prove 200 logged=2940 actual=2940 -> MATCH
c1read /check 200 logged=31 actual=31 -> MATCH
c1read /prove 200 logged=2940 actual=2940 -> MATCH
c1read-lie /check 200 logged=31 actual=31 -> MATCH
c1read-lie /prove 200 logged=2940 actual=2940 -> MATCH
c1insert /check 200 logged=32 actual=32 -> MATCH
c1insert /prove 200 logged=2940 actual=2940 -> MATCH
c2guarded /check 200 logged=37 actual=37 -> MATCH
c2guarded /prove 200 logged=2940 actual=2940 -> MATCH
c2guarded-lie-member /check 400 logged=9 actual=9 content="bad input" -> MATCH
c2guarded-lie-member /prove 400 logged=9 actual=9 content="bad input" -> MATCH
ALL 14 TARGETS MATCH
```

Every 200 line has a resp file of exactly the logged byte size; both 400
lines have 9-byte resp files whose content is exactly `bad input`.

## 5. Non-mutation proof

Command (cwd `SCRATCH/midnight-membership-re-2026-10-04/`):
`shasum -a 256 -c INVENTORY.sha256` — exit 0, **168/168 lines `: OK`, 0
non-OK**. The full tree verifies; nothing outside `reviews/` was modified.
(`reviews/` additions are not inventory entries and do not affect the check.)

## Verdict

verified. Every local control re-ran clean and reproduced its captured
outcomes exactly: the replay guards throw on wrong-value and absent-key
states, the doctoring controls rebuild altered bodies without error (42→43),
the http-log matches its resp files byte-for-byte (14/14), and the inventory
verifies in full (168/168). One naming observation, not a defect: the s2
driver file is `driver.mjs`; nothing named `runA` exists.
