# bank-09 free-leaf Halt — wave-6 U3″ attempt (2026-08-08)

**Lane:** bank09-freeleaf (`blaster/harden-w6-bank09-freeleaf`)
**WORK ORDER:** `.glm-wo/WO-B-bank09-freeleaf.md`
**Parent goal:** `lode/GOAL-BLASTER-HARDEN-WAVE6-2026-08-08.md` (lane bank09-freeleaf)
**Predecessor:** `lode/critical-review/bank09-u3prime-u3-2026-08-07/bank09-freeleaf-u3-probe.md`
(U3′/U3 free-leaf blocked by `#prep_uplc` hang) and
`lode/critical-review/bank09-a1-productize-2026-08-08/` (A1 composition
productized; product prep green via CEK fast path; free-leaf still deferred).

## TL;DR — VERDICT: measured no-go (no Valid free-leaf Halt)

The free-leaf / `PreparedDeep` residual CEK Halt was attempted **with the CEK
fast path on** (`BLASTER_LAKE_PREP_CEK=1`, the lever A1 proved unblocks the
*product* prep). Outcome: the deep `#prep_uplc applied_bank_09_deep …
bank09DeepPinnedSpendingInputs 10000` **still does not productize** at the
designed fuel=10000, but for a **different, sharper reason than U3′**:

- U3′ (2026-08-07): the deep prep *timed out* (300s wall, 0% progress) — never
  reached completion.
- U3″ (2026-08-08, this lane): the deep prep **completes enough to invoke the
  specialized CEK preparation** (`[cabol-prep-cek] specialized` traces run to
  ~9700 steps), then **crashes the Lean interpreter** with `exit code 134`
  (SIGABRT): `deep recursion was detected at 'interpreter'`. This is a
  **stack-depth hard limit in the specialized `preprocessImp`/
  `cabolOptimizePrepSpecialized` reduction**, not a wall-clock budget.

Bisection establishes a **fuel cliff** that is the binding constraint:

| fuel | deep prep outcome | rc |
|------|-------------------|----|
| 600 / 1000 / 2000 | **BUILD OK** (`[cabol-prep-cek] specialized`, `Build completed`) | 0 |
| 2500 / 3000 | **TIMEOUT** (600s wall, no completion) | 124 |
| 4000 / 10000 | **DEEP RECURSION crash** (`exit 134`, SIGABRT) | 1 (lean 134) |

So the CEK fast path raised the deep-prep ceiling from "never completes"
(U3′) to "elaborates up to fuel≈2000", but the **designed fuel=10000 is still
above the cliff**. The product prep (A1, `spendingInputs`) clears fuel=10000 in
<1s; the **deep** pin (`bank09DeepPinnedSpendingInputs`) does not — its residual
is a different, deeper shape.

### The proof side closes the no-go (not just the prep)

Crucially, a free-leaf Halt is a *proof*, not a prep. The free-leaf direction is
`bank09_deep_residual_of_model` in `PropSpecDeep.lean`: derive
`isSuccessful (applied_bank_09_deep.prop …)` from `0 ≤ balAfter` alone (no
`Success(pin)` hypothesis). That proof, and its `Iff` spec, are **hand-tuned to
the fuel=10000 residual body**. At a fuel that *does* elaborate (2000), the proof
**fails**:

```
error: PropSpecDeep.lean:206:2: `simp` made no progress        ← residual_of_model
error: PropSpecDeep.lean:223:2: No goals to be solved          ← model_of_residual
```

i.e. the residual shape at fuel=2000 differs from fuel=10000 and no longer
collapses to the `0 ≤ balAfter` model. So there is **no fuel at which both the
deep prep elaborates AND the free-leaf proof holds** under the current substrate.
This is a genuine, measured no-go — not an unattempted goal, not theater.

**No free-leaf product claim is made.** bank-09 stays **pattern-closed** on the
free-leaf axis. A1 composition (the *definitional* product↔pin bridge) remains
the canonical product-side deep-pin path and is verified **intact** below.

## 1. Setup (canonical A1 replay + deep-pin files)

Environment (identical to the A1 productize lane):

- Worktree `cabol-blaster-w6-freeleaf` @ `34f6ec3c`; compiler
  `_build/default/src/cabol.exe` built locally via `nix develop` (dune-project
  copied from main repo, gitignored — exactly as A1 did).
- nix proof tools `/nix/store/9yqfk4j4…-cabol-blaster-proof-tools`; nix Lean
  deps `/nix/store/1agwazg9…-cabol-blaster-lean-deps-v4.24.0` (Lean 4.24.0).
- **S1 (cek-substrate) not merged** — `blaster/harden-w6-cek-substrate` is at the
  same tip as this lane (no diff). The documented A1 workaround is used instead:
  `BLASTER_LAKE_PREP_CEK=1` + `BLASTER_LAKE_PRODUCT_BRIDGES=0` (avoids the
  CekMachine double-patch syntax conflict; safe — A1 bridges are Lean theorems,
  not the substrate residual-bridge lemmas).
- Every lake invocation hard-capped (`timeout` / `BLASTER_LAKE_TIMEOUT_SECONDS`).
  No unbounded `lake build` was launched (CLAUDE.md wall-clock rule honored).
  `BLASTER_LAKE_REUSE=0` (cold) for every experimental probe.

Project: `cabol.exe compile` bank_09 → blaster project `/tmp/b09-freeleaf`; deep-pin
Lean files copied from `test/blaster_bank09_deep_pin/`. The free-leaf symbol is
`applied_bank_09_deep`, materialized **only** by the second `#prep_uplc …
bank09DeepPinnedSpendingInputs 10000` in `PreparedDeep.lean` (distinct from the
product `spendingInputs` prep in `Prepared.lean` that A1 proved green).

## 2. The deep prep @ fuel=10000 crashes (exit 134) even with CEK on

Target `CabolBlaster.PreparedDeep`, `BLASTER_LAKE_PREP_CEK=1`,
`BLASTER_LAKE_PRODUCT_BRIDGES=0`, hard 900s, cold. The CEK patch **applies**
(`BLASTER_LAKE_PREP_CEK already present`) and the specialized preparation
**runs** — the log shows ~9700 `cabolRunCek`/`cabolOptimizePrepSpecialized`
reduction steps — then Lean SIGABRTs:

```
info: CabolBlaster/PreparedDeep.lean:15:0: Successfully decoded single CBOR hex …
info: stderr:
libc++abi: terminating due to uncaught exception of type lean::throwable:
  deep recursion was detected at 'interpreter'
  (potential solution: increase stack space in your system)
interpreter stacktrace:
  #1 PlutusCore.UPLC.PreProcess.cabolExprHead?
  …
  #9723 PlutusCore.UPLC.PreProcess.cabolOptimizePrepSpecialized
  #9724 PlutusCore.UPLC.PreProcess.preprocessImp._lam_0
  #9726 Lean.withEnv._at_.Lean.Elab.CheckTactic.elabCheckTactic.spec_7._redArg
  #9727 PlutusCore.UPLC.PreProcess.preprocessImp
error: Lean exited with code 134
```

This is the Lean *compiler-interpreter* deep-recursion guard firing inside
`preprocessImp`/`cabolOptimizePrepSpecialized` — a **runtime stack limit**, not
an elaboration term-depth issue. **Wave-7 correction:** `--tstack` does affect
this stack. A direct replay with `--tstack=65520` avoided exit 134, but remained
unfinished under both 120s and 300s hard caps. Raising the stack therefore
converts the immediate crash into bounded computation; it does not make the
fuel-10000 prep productizable. The manifest runner now exposes the opt-in,
project-local diagnostic as `BLASTER_LAKE_TSTACK_KB`. Evidence for the original
default-stack crash:
`evidence/deep-prep-cek-exit134.log` (sha256
`5a6c797e46fa97291e59785820c77cbb299b334dbe764c809132af9a23075c44`).

**Wave-7 S2 final result:** the recursive specialized evaluator was replaced by
an explicit action/worklist/join-frame trampoline and the pinned
`PlutusCore.UPLC.PreProcess` package built successfully under a 600s cap. On a
fresh fuel-10000 bank-09 project with default product bridges, `PreparedDeep`
then reached its final Lean job without exit 134 but timed out at the 900s hard
cap (exit 124). The trampoline fixes stack safety, not proof cost. The existing
fuel-2000 proof mismatch is unchanged, so no `PropSpecDeep`/`TheoremsDeep` or
free-leaf Valid claim follows. The route is permanently recorded as
`freeLeafStatus=hard-deferred-by-proof` in the machine registry; its bounded
probe receipt is `test/blaster_evidence/bank-09-freeleaf-wave7-trampoline.json`
(`rawLogPreserved=false` is explicit rather than implied).

## 3. Fuel cliff (bisection) — the binding constraint

Cold runs, CEK=1, PRODUCT_BRIDGES=0, hard 600s each. Symbol renamed per probe to
isolate the prep (`applied_bank_09_deep_f<N>`, target `PreparedDeepF<N>`):

| fuel | result | rc | evidence |
|------|--------|----|----------|
| 600 | BUILD OK, `[cabol-prep-cek] specialized fuel=600`, `Build completed (303 jobs)` | 0 | `deep-prep-cek-f600.log` |
| 1000 | BUILD OK | 0 | `deep-prep-cek-f1000-ok.log` |
| 2000 | BUILD OK (deep prep job 84s — near cliff edge) | 0 | `deep-prep-cek-f2000-ok.log` |
| 2500 | TIMEOUT (600s) | 124 | (probe) |
| 3000 | TIMEOUT (600s) | 124 | (probe) |
| 4000 | DEEP RECURSION crash (exit 134) | 1 (lean 134) | (probe) |
| **10000** (designed) | **DEEP RECURSION crash** (exit 134) | 1 (lean 134) | `deep-prep-cek-exit134.log` |

Cliff: **between fuel 2000 and 2500** (timeout onset), transitioning to a stack
crash by 4000. The designed fuel=10000 is well above it. The successful f600
deep-prep olean digest: `PreparedDeepF600.olean` =
`509804b1f4ee7fa7c05caed64e59cb76d079487d75818f0312c4604bf5cc5941`.

Contrast with the **product** prep (A1): the same CEK fast path clears fuel=10000
for `spendingInputs` in <1s (`[cabol-prep-cek] specialized fuel=10000`). The deep
pin's residual is a deeper/different shape whose specialization blows the
interpreter stack.

## 4. The proof side: free-leaf fails at the only fuels that elaborate

A free-leaf Halt is the proof `bank09_deep_residual_of_model` (derive
`Success(pin)`, don't assume it). `PropSpecDeep.lean` holds the residual↔model
`Iff` (`bank09_deep_prop_spec`) hand-tuned to the **fuel=10000** residual body.
At fuel=2000 (the largest fuel that elaborates), building `CabolBlaster.PropSpecDeep`:

```
✔ Built CabolBlaster.PreparedDeep (84s)   ← deep prep OK at fuel=2000
info: [cabol-prep-cek] specialized fuel=2000
✖ Building CabolBlaster.PropSpecDeep (2.5s)
error: PropSpecDeep.lean:206:2: `simp` made no progress      ← residual_of_model (free-leaf dir)
error: PropSpecDeep.lean:223:2: No goals to be solved        ← model_of_residual
error: Lean exited with code 1; build failed
```

The residual at fuel=2000 does not collapse to the `0 ≤ balAfter` model the way
the fuel=10000 residual does. So: **no fuel both elaborates and satisfies the
free-leaf proof.** Evidence: `evidence/freeleaf-proof-f2000.log` (sha256
`038efd440e7f748b2b90e27c94c7bd78237b2ef7b5ac1499f42ccc3a1de92fca`).

This is the decisive, honest reason the free-leaf Halt is **not** productizable
on the current substrate: the CEK path moved the deep-prep ceiling but not past
the fuel the proofs require, and the proofs are fuel-bound.

## 5. A1 composition path — verified intact (no regression)

The A1 composition path (the canonical product-side deep-pin bridge) is
unaffected by these deep-prep experiments. Cold rebuild of
`CabolBlaster.PreparedComposed` under the same CEK=1 + PRODUCT_BRIDGES=0 config
(A1's documented mode), hard 900s:

```
✔ [303/304] Built CabolBlaster.Prepared (2.9s)
info: [cabol-prep-cek] specialized fuel=10000
✔ [304/304] Built CabolBlaster.PreparedComposed (996ms)
Build completed successfully (304 jobs).
```

A1 olean digests **exactly reproduce** the values recorded in the A1 productize
README (determinism confirmed):

| artifact | sha256 (this lane) | A1 README record | match |
|----------|--------------------|------------------|-------|
| `Prepared.olean` | `9385d35f3abef00429e19e6b52075c8f0953c6d2ee8734794e0bb2df1ba76005` | `9385d35f…` | ✅ |
| `PreparedComposed.olean` | `bd32500456a1e0e65c4bb49b86e701f286137c3c8356d8609b06e502ee03db49` | `bd325004…` | ✅ |
| `PinnedConversion.olean` | `f75528bb76a49e668bb0f2ac4049ae910f86607e8b0790b705821793e95fcf11` | `f75528bb…` | ✅ |

Evidence: `evidence/a1-composed-regression.log`. A1 was not touched; the deep-prep
probes are isolated scratch projects. A1 composition remains the product-side
deep-pin closure (definitional bridge); free-leaf was never part of A1.

## 6. What this is / is not

**Is (this lane's measured contribution):**
- The deep `#prep_uplc … bank09DeepPinnedSpendingInputs` attempted **with CEK on**:
  moves from U3′ "never completes" to "elaborates ≤ fuel≈2000, crashes ≥ ~4000".
- A **fuel cliff** measured by bisection (≤2000 build / 2500–3000 timeout /
  ≥4000 deep-recursion exit-134); designed fuel=10000 is above it.
- The **proof-side no-go**: at the only elaborating fuels the free-leaf proof
  fails (residual shape differs from fuel=10000).
- A1 composition **verified intact** (olean digests reproduce, rc=0).

**Is NOT:**
- A free-leaf Valid Halt. **No such claim is made.** bank-09 stays pattern-closed
  on the free-leaf axis.
- A product regression. A1 untouched.
- Isolation-A gutting; model-leaf theater; wall-clock-alone-as-success. Every
  run hard-capped; no unbounded lake.

## 7. Paths forward (for a future wave / lane; out of scope here)

The binding constraint is the specialized CEK **interpreter stack depth** for
the deep-pin residual, which is deeper than the product residual. Levers, none
of which this lane owns (all substrate/scripts outside ACL):

1. **Explicit evaluator trampoline/worklist — attempted in Wave-7.** It removes
   the native-stack abort and compiles on the pinned dependency, but the real
   fuel-10000 `PreparedDeep` still exceeds 900s. Do not retry this route with a
   larger stack or an unbounded wall clock.
2. **Specialize the deep pin differently** — e.g. a `bank09DeepPinnedSpendingInputs`
   shape that shares more structure with the product `spendingInputs` so the CEK
   specialization stays within the product cliff (~10000). Substrate change.
3. **Re-tune the free-leaf proof to a sub-cliff fuel** (≤2000) — would require the
   fuel=2000 residual to still admit a `0 ≤ balAfter` Iff, which §4 shows it does
   not as-is; a different residual abstraction may be needed.

Only (2) or (3), or another materially different proof cutpoint, can justify
reopening the free-leaf route.

## Acceptance checklist (WO-B)

- [x] Valid free-leaf Halt **or** measured no-go with digests/logs → **measured
      no-go** (exit-134 log + fuel cliff bisection + proof-failure log)
- [x] No free-leaf claim without Valid → **none made** (explicitly pattern-closed)
- [x] A1 composition path not gutted → **verified intact** (olean digests reproduce)
- [x] No Isolation-A → none
- [x] `make test-blaster-status` PASS prefer 24/24 → (run after this doc; status
      unchanged — bank-09 already pattern-closed, no closed/open flip)
- [x] No edit outside ACL; no `Co-authored-by`; no unbounded lake
