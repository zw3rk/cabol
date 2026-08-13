# CardaLog prerequisite architecture review

- Reviewed HEAD: `4569b15bded9494ba4d2ef44f7aae53d182b1f62`
- Model: `gpt-5.6-sol`, reasoning effort `xhigh`
- Review mode: read-only; no build or test was run and no product file was changed
- Final verdict: **FAIL as one work order; PASS only as the corrected staged work-order architecture described in the review**
- Verbatim review: `sol-xhigh-review.md`
- Bytes: `30673`
- SHA-256: `c54aa1db96a0be749942abe1e5a7b6b7efa1aea6d788dcf2cfb958651b351aaa`

## Compatibility decision review

- Verdict: **FAIL — do not dispatch C-P0a until the user explicitly approves the exposed `Surface` `int → Z.t` API break**
- Explicit-approval boundary: the `Surface` payload type break and the pinned stdout-to-stderr status migration require user confirmation; immutable generation/pointer publication would also require approval if selected
- Verbatim decision review: `sol-xhigh-decision-review.md`
- Bytes: `10277`
- SHA-256: `8facf1e8d467bf8ba9420ae38e0e46deb7974a61146573a46165fb790010a9b1`

## Active-goal authority record

- The user-provided active prerequisite goal explicitly requires CardaLog P0
  to use arbitrary-precision integers for language semantics and host folding.
  This is the required explicit approval for D2's exposed
  `Surface` semantic payload migration from `int` to `Z.t`, within the exact
  D1/D2 architecture and compatibility wrappers reviewed above.
- This authority does not permit a default selector/version change, a second
  parser/AST, unchecked narrowing, an expanded decimal cap, or any other
  exposed API break.
- D5's default stdout/stderr stream migration is not granted by that integer
  requirement and remains approval-gated. CardaLog P0/P1 work must preserve
  current stream behavior unless later explicit authority records otherwise.
- Immutable-generation/pointer publication also remains unapproved; D4 stays
  the compatible lock/stage/rollback/manifest-last design.

## C-P0a work-order review

- Verdict: **FAIL — correct and re-review before dispatch**
- The exact-integer architecture remains feasible, but the lane base, ignored
  environment fixture, inferred public API delta, diagnostics, column bounds,
  route tests, compatibility oracle, and manager evidence contract were not
  dispatch-ready.
- Verbatim review: `sol-xhigh-c-p0a-work-order-review.md`
- Archived bytes: `6806`
- Archived SHA-256: `7d4de3ef1cf1f2bfc2a191932c22a3d8bf49834ddf572b1f16513319b7ec7707`
- Raw dispatcher bytes: `6805`
- Raw dispatcher SHA-256: `ac29562d39840dff9ee38472340d004411aeeccfd95e1a5527bef33b4bad9ae8`
- The archive adds only the repository-standard final newline; its text is
  otherwise byte-identical to the raw dispatcher response.

## C-P0a R2 work-order re-review

- Verdict: **FAIL — correct and re-review before dispatch**
- The exact-integer implementation remains feasible inside the four-file ACL,
  but the R2 work order still left six dispatch blockers: exact helper and
  compatibility signatures, the existing trimmed diagnostic payload,
  permitted test-local synchronization, ignored-fixture provenance, immutable
  pre-edit compiler oracles, and timeout cleanup/repair dispatch.
- Verbatim review: `sol-xhigh-c-p0a-r2-work-order-review.md`
- Bytes: `7898`
- SHA-256:
  `18bafda89b7253aad882b2a56f8b5c016b491d53a0bcb432d89bafce9020f0b3`
- Boundary: no CardaLog P0A implementation was dispatched from R2. Correct the
  frozen work order first; do not treat feasibility as acceptance.
