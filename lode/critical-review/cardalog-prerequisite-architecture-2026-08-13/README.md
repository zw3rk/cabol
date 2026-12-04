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

## C-P0a R3 work-order qualification

- First R3 verdict: **FAIL** only because the four immutable-oracle authorities
  were ambiguous between shipped examples and byte-identical package copies.
- First R3 review: `sol-xhigh-c-p0a-r3-review-1.md`
- First R3 review bytes/SHA-256: `3675` /
  `3ea16d9b3ec88c3ef62fb2329c9480af9ed0e589264a023f867a1cf050467a6c`
- Final R3 verdict after pinning exact `examples/cardalog/...` paths: **PASS;
  safe to dispatch through Luna manager → actual GLM**.
- Final R3 review: `sol-xhigh-c-p0a-r3-review-2.md`
- Final R3 review bytes/SHA-256: `431` /
  `86302bf4a2bffc992d29117c2423e82a3ee2f9d6ed9d74a6108dc1a4179669f4`
- Accepted work order: `WO-C-P0A-EXACT-INTEGERS-R3.md`
- Work-order bytes/SHA-256: `17422` /
  `f0baf7e4ef512b31c1844a29eb5ec3a058feb3b38925ce3a57a9f1ee905d0be6`
- Boundary: this qualifies dispatch only. No implementation or parity claim
  follows until GLM implementation, Luna manager reproduction, and a fresh
  complete-diff Sol review all pass.

## C-P0a R3 implementation attempt

- Verdict: **DEFERRED / unaccepted**.
- Worktree/base: `cabol-cardalog-p0a-r2-20260813` at
  `cbbb562a8bdfb4d09e7775314dc3c6480ae8b3ea`.
- The first actual GLM dispatch reached its 1,800-second outer timeout with
  exit 124. Cleanup completed and the exact-worktree process scans were empty.
- No commit, manager-run candidate test, or independent review acceptance
  exists. The worktree retains an uncommitted candidate changing `src/cardalog/relcore.ml`,
  `src/cardalog/surface.ml`, and `test/cardalog/test_cardalog.ml` (1,059
  insertions, 54 deletions at the manager check).
- Durable raw evidence and the manager verdict are archived as
  `r3-attempt-1-*` files in this dossier. The timeout receipt records
  `dispatcher_exit=124`, completed cleanup, no exact-cwd ZCode process, and
  unchanged tip `cbbb562a8...`; the verdict records byte counts and SHA-256.
- Do not merge, copy, or infer correctness from the candidate. A later manager
  may issue a materially different bounded repair only after it diagnoses the
  timeout and freezes a clean-source work order. This attempt closes no P0,
  route, receipt, or sample-parity claim.
