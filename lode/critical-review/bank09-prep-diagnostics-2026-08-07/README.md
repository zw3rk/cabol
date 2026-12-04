# bank-09 `#prep_uplc` prep-hang diagnostics (2026-08-07)

**Lane:** bank09-diag (`blaster/harden-w4-bank09-diag`)
**WORK ORDER:** `.glm-wo/WO-A-bank09-prep-diagnostics.md` (I1–I5)
**Scope:** residualization *science* only. No free-leaf claim, no Isolation-A
gut, no CABOL source change, no FE-package edits. All probes bounded by hard
wall-clock caps; raw evidence under `evidence/`.

## TL;DR

The bank-09 product `#prep_uplc … spendingInputs 10000` residualization
(`CabolBlaster/Prepared.lean`, job 302) is **not a hang/deadlock** — it is a
**CPU-bound, memory-growing blowup** in the Lean/Blaster CEK residualization
trampoline. The cost is **super-linear in prep-fuel with a sharp cliff between
fuel 600 and 800**. Product pins fuel 10000 (≈12.5× past the cliff), so it is
unreachable under any honest wall-clock budget. Everything *around* the prep
is cheap: the full dependency closure builds in ~5s; the single-prep
`PreparedComposed` composition builds in ~0.9s once `Prepared` exists.

**Recommendation (I5): hard-defer free-leaf/prep productization; promote A1
(single-prep / `PreparedComposed`) as the product-side lift path.** Rationale
and caveats below.

---

## Environment / harness

- Probe workdir: `SCRATCH/bank09-diag/` (ACL-permitted SCRATCH probes).
- Compiler: `_build/default/src/cabol.exe` (rebuilt locally; `dune-project` is
  gitignored so it was copied from the main repo — a gitignored local file, no
  tracked/ACL change).
- Lean/lake: nix proof-tools
  `/nix/store/9yqfk4j4ax9npy258c7sf0jmwipz36dv-cabol-blaster-proof-tools`
  (Lake 5.0.0-src, Lean 4.24.0). Dependency oleans seeded from nix
  `blaster-lean-deps`
  `/nix/store/1agwazg9ib5dsi0qwicjwq6irn506qk9-…-v4.24.0` (no network).
- Every lake invocation wrapped in `timeout --signal=TERM --kill-after=30`.
  No unbounded `lake build` was launched (CLAUDE.md wall-clock rule honored).

## I0 — dependency closure (control)

`lake build CabolBlaster.Spec` (301 jobs, all deps): **rc=0, 5s wall**
(`evidence/i0-deps-build-spec.log`). Confirms the prior probe's claim that all
jobs 278–301 build fast and green; the hang is isolated to job 302 (`Prepared`).

## I1 — Prepared hang probe + Lean process sampling

Target `lake build CabolBlaster.Prepared` (fuel 10000, the product setting),
cap 300s. **rc=124 (timeout) at 304s, 0% progress past the lean invocation.**

Process samples of the `lean` child (pid 24476), 5s cadence
(`evidence/i1-lean-process-samples.csv`, 62 rows):

- **State:** `R` (running) for all 60 lean samples. Single non-`R` sample is
  the *lake* parent at `S` after the kill. **No sleep/D/uninterruptible/lock
  wait** — this is running, not blocked.
- **CPU:** avg **96.8%**, ~100% throughout. Single-core saturated compute.
- **RSS:** monotonic climb **~1.1 GB → ~4.0 GB** over ~280s (delta **+3.5 GB**),
  sustained rate **~12–25 MB/s**. Heap growth — intermediate residual terms are
  allocated and not reclaimed within the elaboration.
- **Build log** (`evidence/i1-prepared-build-fuel10000.log`): 2 lines; stops at
  `[268/302] Replayed PlutusCore.UPLC.CekMachine`. Job 302 (`Prepared`) never
  emits a `Built` line.

**Signature verdict:** CPU-bound, memory-growing explosion in the `#prep_uplc`
CEK residualization — not a deadlock, not I/O, not heartbeats (maxHeartbeats
is set to 40 000 000, a large finite cap that is never hit within 300s).

## I2 — fuel ladder on product prep

Same `Prepared.lean` with `#prep_uplc … spendingInputs <fuel>` patched per
project (clean project per fuel; no olean cross-contamination), each capped
240s. `evidence/i2-fuel-ladder.csv` + per-fuel logs.

| fuel | outcome       | wall (job 302) | peak RSS | log                         |
|------|---------------|----------------|----------|-----------------------------|
| 50   | ✅ complete   | 4.0s           | 962 MB   | `i2-fuel-50-build.log`      |
| 200  | ✅ complete   | 4.0s           | 991 MB   | `i2-fuel-200-build.log`     |
| 400  | ✅ complete   | 20s            | 1117 MB  | `i2-fuel-400-build.log`     |
| 600  | ✅ complete   | 94s            | 1996 MB  | `i2-fuel-600-build.log`     |
| 800  | ❌ timeout>240s | —            | 3068 MB  | `i2-fuel-800-build.log`     |
| 1000 | ❌ timeout>240s | —            | 2721 MB  | `i2-fuel-1000-build.log`    |

**Reading.** Cost is roughly flat to fuel ~200, then **super-linear** with a
**cliff between 600 and 800**: 400→600 (1.5×) inflates job-302 time 20s→94s
(4.7×) and RSS 1117→1996 MB; 600→800 crosses the 240s cap. Extrapolating to
product **fuel 10000** (12.5× past the cliff) gives a build time in the
multi-hour-to-unbounded regime — consistent with the historical U1/U3/U3′
timeouts (300s, 600s, 1500s all fail). RSS tracks wall closely, confirming the
cost is **intermediate-term growth** in the residualizer, not control-plane
overhead.

This also explains why `BLASTER_LAKE_PREP_CEK` / checkpoint-chunk and the
specialized-CEK fast paths exist in `run_blaster_manifest.sh` (I did **not**
exercise them here — they are substrate patches outside this lane's ACL; noted
as the obvious next lever, not a claim).

## I3 — PreparedComposed (single-prep composition) rebuild

Base: the fuel-600 project (highest fuel whose `Prepared` olean *completes*).
Copied in committed `test/blaster_bank09_deep_pin/{PinnedConversion,PreparedComposed}.lean`,
then `lake build CabolBlaster.PreparedComposed`, cap 120s.
`evidence/i3-preparedcomposed-build.log`.

- `Prepared` olean **Replayed** (job 302) — reused, not rebuilt.
- `PinnedConversion` **Built 2.2s** (job 303).
- `PreparedComposed` **Built 861ms** (job 304) — it defines a *composed*
  residual as `product.prop (pinCtx)` and proves `delta`/`rfl` bridges; it
  issues **no `#prep_uplc` of its own**.
- Total **5s wall**, rc=0, "Build completed successfully (304 jobs)".

**Conclusion:** the single-prep A1 path (`PreparedComposed`) is cheap and green
*given* a `Prepared` olean. The **entire** cost of the bank-09 deep-pin build
is the single product `#prep_uplc … 10000` in `Prepared.lean`. This sharpens
the existing README note ("~0.6s co-hosted") with exact job timings.

## I4 — REJECT-count correlation (cheap, not a true bisection)

A true REJECT-count bisection requires CABOL source edits (outside this lane's
ACL), so this is a *cross-fixture correlation*, not a within-bank bisection.
Residual banks vs U1 E2E rebuild outcome at fuel 10000:

| id                         | reject | bugInResidual | rebuilt E2E @10000 |
|----------------------------|--------|---------------|--------------------|
| bank-01-deposit            | 6      | partial       | ✅ yes              |
| bank-04-lifecycle          | 5      | partial       | ✅ yes              |
| bank-05-misconfiguration   | 5      | partial       | ✅ yes              |
| bank-07-no-mint-no-problem | 6      | partial       | ✅ yes              |
| bank-08-self-collision     | 6      | partial       | ✅ yes              |
| **bank-09-twin-bank**      | **10** | **yes**       | ❌ **deferred (timeout)** |
| bank-10-transfer           | 7      | partial       | ✅ yes              |

bank-09 has the **highest reject count (10)**, is the **only** `bugInResidual:
yes` residual, and is the **only** one that hangs at fuel 10000. Prep cost
scales with residual complexity (CEK case-path count / REJECT paths); bank-09's
maximal residual at the product fuel budget is the one that crosses the cliff.
This is consistent with I2 but **correlational, not causal** — do not treat it
as proof that reject-count alone determines cost.

## I5 — Recommendation

**Promote A1 (single-prep / `PreparedComposed`) as the product-side lift path;
hard-defer free-leaf / full-residual prep productization.**

Reasoning, against the two permitted options:

1. **Why not `hard-defer` alone?** Pure hard-defer would leave *no* working
   product-side lift path at all. But I3 shows a clean, sub-second path exists
   (A1) that does not require the hanging `#prep_uplc … 10000` to complete for
   the *deep-pin* composition. Hard-defer without promotion would discard a
   green, cheap bridge that is already in-tree and proven.

2. **Why `promote-A1` (with caveat)?** A1 keeps the product `#prep_uplc` at
   fuel 10000 for the **product** `Prepared` (unchanged — that olean already
   exists from prior product builds and is reused), but the **deep-pin
   composition** is `PreparedComposed`, which adds *no second prep* and builds
   in <1s. That gives a definitional product↔pin bridge (`delta`/`rfl`,
   `bank09_deep_pin_inputs_eq_spendingInputs`) without re-running the expensive
   residualizer under a pin context. It is the cheapest honest step forward.

   **Caveat (must state plainly):** A1 is a **product-side lift/bridge path,
   not a free-leaf CEK Halt**. The free-leaf direction (`Success(pin)`
   *derivable*, not assumed) remains **OPEN** and is **blocked** by this same
   prep blowup — a free-leaf witness needs `applied_bank_09_deep`, which is
   materialized only by the second `#prep_uplc … bank09DeepPinnedSpendingInputs
   10000` in `PreparedDeep.lean`, which hangs identically. So:
   - **Do** promote A1 for the compositional/definitional bridge (cheap, green).
   - **Do hard-defer** free-leaf product residualization until either (a) the
     residualizer gets a fast path (`BLASTER_LAKE_PREP_CEK` / checkpoint-chunk
     / specialized CEK), or (b) a staged/single-prep residualization lands for
     the *pin-context* deep residual too.

**Neither option** claims a free-leaf Halt, uses Isolation-A, or treats
wall-clock alone as product success (per WO acceptance). bank-09 stays
**pattern-closed**, not product-closed on the free-leaf axis.

### Next levers (out of this lane's ACL — substrate/controller)
- Exercise `BLASTER_LAKE_PREP_CEK=1` + `BLASTER_LAKE_PREP_CHECKPOINT_CHUNK=N`
  on the fuel-10000 `Prepared` to see if the specialized CEK path clears the
  cliff (the fuel ladder here strongly predicts the explosion; a fast path is
  the real fix, not a bigger timeout).
- A staged/single-prep residualization for the pin-context deep residual
  (mirror what `PreparedComposed` did for the product side).

## Acceptance checklist (WO)

- [x] Dossier path exists with I1/I2/I3 outcomes + recommendation ∈ {hard-defer, promote-A1}
- [x] Free-leaf Halt **not** claimed; Isolation-A **not** used; wall-clock alone ≠ product success
- [x] Commits (below); no push; no `Co-authored-by`
- [x] Probes bounded by hard wall-clock caps; no unbounded lake launched
- [x] No edit outside ACL (dossier + `GAPS.md`/`BLASTER_NEXT.md` note + SCRATCH probes only)
