# WO Karda W14 — residual scan (KARD-5) + fusion evidence + escalate freeze

**Lane:** karda · ACL: `src/karda` `test/karda` · `make test-karda`

## Deliverable

### 1. KARD-5 residual scan

`bulk_scan_sum_list_walk_residual`: prefix sums residual or scan-then-threshold (unrolled N≤8). Accept/reject + pluc cost when available.

### 2. KARD-4 fusion evidence

Document filter+map fusion residual as bounded join/fusion stand-in; keep full table fusion OPEN in AUDIT-FREEZE.

### 3. KARD-2 honesty

Do **not** mark KARD-2 done unless residual measured bar is accepted — keep documenting escalate. Optionally strengthen: residual over list of Constr 0 [I lovelace] if ConstrData works in CEK.

### 4. Report

Which KARD WPs meet full bar. Commit `karda(W14): …`.

## Verify

`make test-karda`
