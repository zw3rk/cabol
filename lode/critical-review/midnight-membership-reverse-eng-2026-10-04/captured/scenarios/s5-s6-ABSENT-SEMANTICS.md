# s5/s6 finding: absent-key map reads ABORT the gather — no default, no null-shaped popeq result

Stack: compactc 0.31.1, language 0.23.0, `@midnight-ntwrk/compact-runtime` 0.16.0 /
`@midnight-ntwrk/onchain-runtime-v3` (wasm), node v24.21.0. All runs 2026-10-04.

## Claim tested

The gather brief for s5/s6 assumed `m.lookup(k)` on an absent key yields the type
default (`0n`) with a transcript whose final `popeq` result is null-shaped ("null vs
cell"), i.e. an honest absent-read transcript could be gathered and proven (`c3read.*`,
`c3read2.*`).

## Observed semantics (four independent reproductions)

An absent-key lookup aborts the circuit call **client-side, in-gather**, before any
transcript or proofData exists:

```
CompactError: Error: expected a cell, received null
    at Module.queryLedgerState (.../compact-runtime/dist/circuit-context.js:145:19)
    at Contract._read_absent_0 (.../contracts/C3-absent-read/out/contract/index.js:205:53)
```

1. **Empty map** (s5 as asked): `read_absent(0x33*32)` on `Array(1) [Map {}]` — THREW.
   Verbatim: `scenarios/s5-c3-read-absent-fresh/gather.log` (driver exit 1).
2. **Non-empty map, key absent** (s6 as asked): `seed(0x0d*32)` completed
   (map `{0d..0d -> 01}`), then `read_absent(0x33*32)` — THREW identically.
   Verbatim: `scenarios/s6-c3-read-absent-other-seeded/gather.log` (driver exit 1).
   "still default" is falsified.
3. **Non-empty map via C1** (`probe-absent.mjs`): `insert(0x0d*32, 7)` then
   `read(0x33*32)` — THREW identically. So this is absent-key lookup semantics of the
   runtime, not something specific to C3.
4. **The runtime cannot represent a null-valued map entry at all**
   (`probe-nullvalue.mjs`): `StateMap.insert(keyCell, StateValue.newNull())` is rejected
   with `Error: missing field \`value\`` — tried with hand-built key cells AND with the
   exact `new RT.CompactTypeBytes(32).toValue(k3)` AlignedValue the compiled contract
   itself uses. Map values must be cells; there is no state shape that produces an
   absent/null read transcript.

Corroborating prior: the controller smoke prototype (`smoke/gather.mjs`) already showed
the same error on the REPLAY side (`replay-vs-absent-key-state(empty map)` THREW
`expected a cell, received null`); the reproductions above show it also applies to the
GATHER side.

## Consequences

- No honest `popeq` result (null or cell) exists for an absent-key read — the popeq is
  never reached with a value; the `idx` read throws first.
- `c3read.*` and `c3read2.*` check/prove bodies cannot be built by the mandated
  prototype path (`proofDataIntoSerializedPreimage` over a real gather's proofData);
  fabricating a transcript the runtime never emitted was not attempted.
- The s5 replay control ("vs a state where k3 was seeded") is likewise impossible: there
  is no completed read_absent transcript to replay.
- Design note (matches the brief's own motivation): this is precisely why
  election/private-bid flows must run the member guard **before** the lookup (as C2
  does) — an unguarded lookup of an absent key aborts the gather client-side.

## Related finding (s3, gas accounting)

Replaying the FULL `guarded_insert` public transcript against the pre-call state with
`gas = r.gasCost` throws `ran out of gas budget`; at 10x gasCost it replays OK
(`scenarios/probe-gas.mjs`). Read-only transcripts (s1/s2) replay fine at 1x gasCost,
and the demanded member-block replays in s3 use the member-check prefix where the
demanded verdicts hold: OK vs absent state, `mismatch between expected (<[-]: b1>) and
actual (<[01]: b1>)` vs a state containing the key (`scenarios/s3-c2-guarded-insert-absent/replay-controls.log`).
