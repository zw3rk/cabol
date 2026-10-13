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
