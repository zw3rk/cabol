# S0 work-order revision 3

Third fresh cleared-context Sol-xhigh verdict: `REVISE`.

Raw response is preserved verbatim at `s0-sol-review-3-response.md`, SHA-256
`fc83d54be8c3bf51881d77b23d6dae3640b164f4ad883f5e7b7f2c72dc222ff4`.
Metadata and stderr remain under `s0-sol-review-3/`.

Revised work order:

- SHA-256: `d0f50e60c18ce4375a14a2ee1046766fefebbbdd1c36f5948e6130eaa44ed5e5`;
- bytes: `72264`;
- lines: `1437`.

Review-3 blocker mapping:

1. `DoneShape.structuralState` now carries only shape kind; producer tag carries
   exact site/kind/remaining, so `classifyDone Expr` invents no fuel.
2. Prefix faults mutate `CabolPrefix`; identity faults mutate complete
   `RawSuccess`; raw-record faults use a typed writer. `.mdata`/loose/unknown
   variables reject in Lean before opening a raw path and no Python bytes are
   claimed.
3. Success/failure schema field strings now exactly match their hyphenated raw
   top-level tags.
4. Exact canonical JSON mapping, structural content-ID ordering, public
   artifact/accepted/failure paths, receipt schemas, rejection codes,
   installed definition kind/safety, invocation IDs, and failure runner identity
   are frozen in §§4.5/7.
5. S3 common and per-row origin/output environments are explicit. Runtime and
   ledger paths moved under ignored `.blaster-lake-cache/`; the pre-resolved
   workspace symlink exists, is ignored, and its manifest/toolchain/pins/digests
   are frozen. The shared cache is read-only input.
6. All five direct semantic-error provenance Names and all twelve
   residual/structural producer tags are frozen by source line in §4.4; any new
   producer is drift, not a Luna naming choice.

No Luna, Lean, Lake, preparation, product replay, push, or deployment occurred.
