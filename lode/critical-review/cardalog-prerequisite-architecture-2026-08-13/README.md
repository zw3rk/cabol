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
