# bank-09 UniversalLift (U1′) — CEK fast path lands prep, Theorems hang blocks UL

**Lane:** bank09-ul (wave-6 U1′)
**Branch:** `blaster/harden-w6-bank09-ul`
**Date:** 2026-08-08
**Verdict:** **still-deferred — residual UL remains 6/7 (not 7/7)**

> **Wave-7 dependency correction:** `UniversalLift.lean` imports the generated
> product `CabolBlaster.Theorems`, which imports ordinary `Prepared`; it does
> **not** import `TheoremsDeep`, `PropSpecDeep`, or `PreparedDeep`. The measured
> job-307/308 timeouts remain valid, but the wave-6 attribution to “free-leaf
> elaboration” was wrong. UL 7/7 and free-leaf S2 are separate heavy surfaces.

This dossier records the bounded, honest outcome of the wave-6 bank-09
UniversalLift rebuild attempt (WO-C REPAIR1). No free-leaf claim is made. No
`Valid` was newly reached for a bank-09 UL package. The residual UL count is
**6/7** (banks 01/04/05/07/08/10 rebuild from HEAD with stable
`oleanSha256`; bank-09 cannot produce a fresh UL olean under the hard
wall-clock cap).

## What this attempt changed

A CEK fast-path mode for the bank-09 fuel-10000 prep landed in an earlier
commit on this branch:

- `ea7073fa feat(ul-rebuild): CEK fast-path mode for bank-09 fuel-10000 prep`
  originally made `UL_REBUILD_PREP_CEK=1` select `PREP_CEK` + `REUSE=0` +
  the wave-5 `PRODUCT_BRIDGES=0` workaround. Wave-7 removed that obsolete
  workaround after S1 proved CEK and default bridges coexist.

The CEK fast path **does** clear the historic fuel-10000 prep cliff (see
`bank09-a1-productize-2026-08-08/`): job 302 `#prep_uplc … 10000`, which was
previously unreachable, now completes in **<1s** with `[cabol-prep-cek]
specialized fuel=10000`. That is real substrate progress — but it turns out
to be **necessary, not sufficient** for a clean bank-09 UL package rebuild.

## Attempts (all under hard wall-clock, no thrash)

| # | Log | Wall cap | Reached | Result |
|---|-----|----------|---------|--------|
| 1 | `evidence/bank-09-cek-build.log` | 1200s | 306/308 `PinSpecModel ✅ Valid` | **timeout** building `CabolBlaster.UniversalLift` (stuck past job 306) |
| 2 | `evidence/bank-09-cek-build-retry.log` | 1500s | 306/308 `PinSpecModel ✅ Valid` (replayed) | **timeout** building `CabolBlaster.UniversalLift` |
| 3 | `evidence/bank-09-cek-build-fullcpu.log` | 2400s | 306/308 `PinSpecModel ✅ Valid` | **timeout** building `CabolBlaster.UniversalLift` |
| 4 | `evidence/cabol-ul-cek-final-run.log` | 2400s (durable rebuild) | CEK prep green, `.uplc`+`.blaster` written | bank-09 **deferred** (`error (lake rc=143)`); rebuilt 0 |

Every attempt reaches the **same wall**: lake job 307/308
`CabolBlaster.UniversalLift` never finishes before the cap. The CEK prep
(job 302/304) and `PinSpecModel` (job 306, `✅ Valid`) are green on every
run; the hang is **downstream of them**.

## Measured boundary (dependency attribution corrected in wave-7)

`CabolBlaster/UniversalLift.lean` **imports `Theorems`**. The bank-09
generated product `Theorems.lean` imports ordinary `Prepared.lean`, not the
deep/free-leaf modules. Concretely, each attempt completes through
`PinSpecModel ✅ Valid` (job 306) and then stalls while building the final
`UniversalLift` closure (job 307/308) until the wall-clock kills it (rc=143).
The preserved logs do not isolate a smaller declaration inside that closure,
so no narrower root cause is claimed.

The wave-6 sentence “blocked by Theorems free-leaf elaboration” was therefore a
misdiagnosis. The honest boundary is only that CEK fixes product prep and UL
still times out downstream. Free-leaf remains separately blocked by
`PreparedDeep`/`PropSpecDeep`; fixing it does not automatically make UL green.

## Why this was not pushed past the cap

Per the lake/Lean wall-clock rule (AGENTS.md): bare
`lake build CabolBlaster.UniversalLift` on bank-09 workdirs thrashes
Lean/SMT for hours with no log progress. Three bounded attempts (1200s /
1500s / 2400s) all hit the identical stall at job 307/308. A fourth
durable-rebuild run deferred bank-09 (`rebuilt: 0`). Further unbounded
rebuilds would violate the rule and the WO; they were **not** launched.

## Evidence integrity

Digests of the preserved logs live in `evidence/DIGESTS.txt` (sha256, one
per log). Recomputed 2026-08-08 and confirmed to match:

```
f20afcc38f73d21071250d8914652f5906abdf3e9d06d6233992dcf3d0ea3e9d  bank-09-cek-build.log
82d28c3b87a008914ff70df2f8ce734a6cacc4aabf4db15c22736c8256f8974f  bank-09-cek-build-retry.log
202e7746f153ce8f4d3e67bfd4b40a459822541a85bf5047b0c44bce6e5f4a60  bank-09-cek-build-fullcpu.log
8e674314ac07ccd9ca88c1f3a7a53a72c8a7efcdd00ab0629cf5daa085e1118d  cabol-ul-cek-final-run.log
```

## Status impact

- **Residual UL:** **6/7** (unchanged). bank-09 still has no fresh UL olean;
  its product-close continues to rest on the trusted-digest receipt (valid
  `oleanSha256`/`logDigest` verified by `universal_lift_build_receipt_ok`),
  not on a clean-checkout UL build. Wave-7 machine status records this boundary
  as `universalLiftRebuild=trusted-digest-only`.
- **Registry:** `make test-blaster-status` **PASS @ 24/24**. The
  anti-fake-close, vacuity, drift, and receipt checks all hold. No
  `productClosedCount` change, no new `Valid`, no claim inflation.
- **Not done (honestly):** bank-09 free-leaf product residual CEK Halt
  (U3″) and a clean-checkout bank-09 UL rebuild toward 7/7. Both remain open,
  but on separate measured surfaces: `PreparedDeep`/`PropSpecDeep` versus the
  final product `UniversalLift` closure.

## Next-step hooks (for a future lane, not this WO)

1. Reopen only to profile or split the final `UniversalLift` closure
   independently of the free-leaf modules; current logs establish the
   final-closure timeout but not a smaller causal declaration.
2. Reuse the script flag `UL_REBUILD_PREP_CEK` (`scripts/rebuild_blaster_universal_lift.sh`)
   to keep the prep fast in any future attempt; do not drop back to the
   unbounded default prep.
3. Keep the residual UL count at **6/7** and bank-09 on the trusted-digest
   receipt unless a materially decomposed closure builds under a hard cap.

## Non-goals (this dossier)

Free-leaf `Valid` claim; Isolation-A; another unbounded `lake build
CabolBlaster.UniversalLift`/`Theorems`; marking the wave-6 goal complete.
