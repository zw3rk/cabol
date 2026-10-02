# CONTROLLER-VERIFY — independent verification of LANE 5 (DIVIDE fail-closed)

**Date:** 2026-10-02 · **Verifier:** kimi (controller) · checks run
independently on the implementor's uncommitted tree.

## Verdict: ACCEPT — committed by controller.

## Independent checks

1. **Full diff reviewed.** `src/midnight/midnight_ir.ml`: the shared
   `divide_not_expressible` message (full rationale comment: probe-cited
   grammar token list, no `/` operator, no division stdlib call,
   gadget proposed-not-implemented) + exactly THREE
   `Divide -> failwith divide_not_expressible` emitter sites (lines
   1210, 3892, 8722 — the EVIDENCE's :1187/:3888/:8718 citations).
   The two remaining `Divide -> None` sites (2578, 8591) are
   non-emitting allow-guards, not renderers — confirmed.
   `test/test_midnight.ml`: 4 new tests registered as
   `Midnight backend:17:DIVIDE fail-closed` (+ this commit also
   carries LANE 4's stale-NOTE comment fix at ~69558, as announced in
   LANE 4's commit). `lode/CURRENT-LIMITATIONS.md` §8: finding (ii)
   RESOLVED (implementor) + finding (i) RESOLVED (controller, lexer
   lane cross-reference).

2. **Refusal behavior (controller's own compiles, managed backend).**
   Dynamic `COMPUTE C = A / B` (LINKAGE A B): compile aborts with
   `MIDNIGHT-ARITH-002: DIVIDE is not expressible in Compact 0.23
   (reason compact-binary-op-uint-arithmetic-not-expressible:divide)
   ...` — the exact pinned reason — and the output dir contains NO
   `contract.compact`. Constant `COMPUTE C = 8 / 2`: compiles clean,
   renders `const c__1: Uint<64> = 4; return c__1;` — folded literal,
   and `grep -c " / "` on the emitted Compact is 0: no bare `/` is
   emittable.

3. **Suite groups (controller re-run):**
   `Midnight backend:17:DIVIDE fail-closed` 4/4 OK
   (dynamic-refused-with-reason, no-.compact under BOTH backend modes,
   const-folds, no-bare-slash corpus sweep).

4. **Full-suite gate (controller):** `OUNIT_RUNNER=sequential
   test_midnight.exe` — 757/757 OK (result recorded below; run
   launched after checks 1–3, log
   `build/divide-controller/fullsuite-sequential.log`). The
   implementor's own run: 757/757 in 1608 s (753 prior + 4 new), no
   golden re-blesses.

5. **Idiom-check plausibility:** the probe conclusions match the
   already-committed record (CURRENT-LIMITATIONS §8 ii) and the
   grammar citation (expected-token list from compactc's own parse
   error) is independently reproducible — the pinned tree ships bare
   binaries, so probe-based citation is the strongest available form.

## Result

Full sequential suite: **757/757 OK** (controller run, exit 0).
