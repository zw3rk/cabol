# Pinned upstream aligned-value oracle

`cabol-midnight-oracle-aligned.rs` directly calls upstream
`AlignedValue::field_vec` from ledger revision
`b3551952593f44e82308ca4802bfb849453ea199`. It was compiled and executed by
gpt-6-astra on 2026-10-13 using the dedicated Rust 1.95.0 toolchain and the
proof-adapter's existing locked dependency artifacts. The JSON contains twelve
public vectors; the provenance JSON preserves actual commands and hashes.
No packing algorithm was reconstructed in the oracle.

The OCaml focused test compares every vector, including two-atom framing,
asymmetric Bytes32 leaves, multi-byte Uint64 values, and empty alignment.
Separate Compact/runtime captures use runtime 0.16.0 and ledger-v8 8.1.2;
their package version alone does not establish bit-for-bit identity with this
Git revision.

`cabol-midnight-oracle-ops.rs` is preserved **uncompiled and unexecuted**.
The current adapter build lacks VM/state/storage libraries. It supplies no
executed operation vectors or proof evidence. Full operation parity and real
map proving remain the next Rust adapter slice.

## Executed full-operation field vectors

`cabol-midnight-oracle-ops-executed.rs` is a separate copy of the preserved
full-operation draft with one added `push-empty-map` case. It was compiled
against the six existing proof-server rlibs from ledger revision
`b3551952593f44e82308ca4802bfb849453ea199` using Rust 1.95.0. The resulting
public `Op<ResultModeVerify, InMemoryDB>::field_vec` vectors are in
`cabol-midnight-oracle-ops-executed.json`; invocation, artifact hashes, and
exit statuses are recorded in
`cabol-midnight-oracle-ops-executed-provenance.json`.

For the constructed empty-value cases, `push-empty-cell` yields
`[0x10, 0x1, 0x0]`, while `push-empty-map` yields `[0x10, 0x2]`. These are
upstream operation field vectors, not VM execution or runtime transcript
results. They do not establish map-proving, E4 proof, or general CABOL parity.
The original `cabol-midnight-oracle-ops.rs` and its unexecuted status in
`cabol-midnight-oracle-provenance.json` remain preserved unchanged.
