# Asymmetric C1 public capture

`transcript.json` is the original capture. It records the real generated C1
contract, public Compact insert/read transcripts, and upstream `Uint64` value
representation. Its source and generated-contract hashes identify the files now
checked in at `../contracts/C1-map-rw/`; the original capture and its recorded
provenance are preserved unchanged.

To reproduce the capture from this checkout, provide an installed Midnight
runtime with `@midnight-ntwrk/compact-runtime` 0.16.0 and
`@midnight-ntwrk/ledger-v8` 8.1.2. The source and generated contract come from
the tracked reference above; no Compact compiler invocation, proving, wallet,
or SCRATCH contract checkout is needed. The runtime root is a directory whose
`node_modules` contains those packages. Write to a fresh path so the original
evidence is never overwritten:

```sh
MIDNIGHT_RUNTIME_ROOT=/path/to/pinned/runtime-root \
MIDNIGHT_CAPTURE_OUTPUT=/tmp/c1-asymmetric-reproduced/transcript.json \
node scripts/test/midnight_map_asymmetric_capture.mjs
```

The reproduction includes machine-local paths in provenance metadata. Compare
`cases` and the source/generated-contract SHA-256 values with the original
`transcript.json`; those are the portable evidence. Runtime package versions
must match the pins above. The cases exercise insert then read for an ascending
`00..1f` key with `Uint64::MAX` and a descending `1f..00` key with `171205`.
