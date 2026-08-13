# Receipt R1 final trust review

- Date: 2026-08-13
- Reviewed base: `b2085e80bdb96c5292540adb9c2f4a1b29115e53`
- Reviewed candidate: `fe347bdabb7da4fe98c6917429af4761f54d833c`
- Verdict: **FAIL — reject; do not integrate**
- Review: `sol-xhigh-review.md`
- Review bytes: `4009`
- Review SHA-256:
  `4b4e7a005919287c0bbda9e5fc53a31b7d9ba41fb5f6acc8568b6babdf77c451`
- Attempt boundary: the initial Luna attempt and both authorized repairs were
  consumed before the final Sol review; no third repair is authorized in this
  lane.
- Classification: **REJECTED / DEFERRED at R1**. The candidate must not be
  integrated. A new clean-room lane is required; this exhausted lane cannot be
  repaired again.
- Exact blockers:
  1. field typing and nominal validation are interleaved instead of using the
     required two-phase precedence;
  2. the private profile validator accepts `.` and `..` executable literals;
  3. future registry invariants do not execute unique-ID, exact-identity, and
     every nominal/digest mutation checks.
- Independently green: focused build, 23/23 R1 tests, `make test-receipt-r1`,
  SHA-256 3/3, `dune build @install`, parity self-test/audit/generated checks,
  `git diff --check`, and the expected completeness exit 2 at 0 example / 16
  test-only / 0 absent.
- D1 boundary: even a corrected R1 core needs a separate narrow reviewed API
  follow-up for typed complete-template binding/argv instantiation, source
  suffix, case capability, slot/output/path/exit accessors, and the complete
  profile digest. D1 must not duplicate these types or consume
  `Receipt_r1.Parsed.t`.
- Clean-room architecture: `sol-xhigh-cleanroom-architecture.md`.
- Clean-room architecture verdict: **PASS-to-dispatch as two stacked,
  independently reviewed lanes, R1-A then R1-B**.
- Clean-room architecture bytes: `12656`.
- Clean-room architecture SHA-256:
  `29e95a40501c406a2b479d1841b869572095d2b25c9a5ab0f95c796a42e3d201`.

## R1-A clean-room candidate review

- Reviewed base: `99b992da675c8e117ab84f5d4aa5b9fe93356a52`
- Reviewed candidate: `febbba2f5e43bc8d463a6877e85171bf200560ad`
- Verdict: **FAIL — do not integrate; final authorized repair required**
- Verbatim review: `sol-xhigh-r1a-cleanroom-review.md`
- Review bytes: `4707`
- Review SHA-256:
  `9543d07c5f64d7fb6f514d3d3ed4ae93a400c9f0c1152bf4f2a28b8f436a3767`
- Exact blockers: installed `.private` core exposure, missing valid map-producing
  compile shape, and accepted capability overclaims. Also consolidate the
  production authority, complete nominal-pair diagnostics, and add empty-input
  coverage.
- Independently green checks do not override these trust/model defects.
- Claim boundary stays R1-A DEFERRED and matrix `0 example / 16 test-only / 0 absent`.
