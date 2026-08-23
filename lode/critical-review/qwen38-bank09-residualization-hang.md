# Qwen 3.8-max: bank-09 residualization hang

**Model:** Token Plan `qwen3.8-max`  
**Date:** 2026-08-07  
**Input:** hang dossier + probe notes under `lode/critical-review/bank09-u3prime-u3-2026-08-07/`

---

1. Diagnosis  
Most likely **(B) super-linear/exponential residualization cost**, with an **(E) resource-stall qualifier**.  
It is not a normal busy infinite loop if CPU is truly ~0%. The trigger is the `#prep_uplc` residualization at fuel `10000`, not downstream proofs. Lean may end up blocked in allocation, kernel/typechecker entry, environment extension, or an internal wait state after constructing/pathologically unfolding a huge residual term. `maxHeartbeats`/recursion limits may be the eventual visible failure mode, but they are symptoms, not the root cause. Treat true non-termination as unproven unless low-fuel runs also spin at 100% CPU. Deadlock/I-O wait is secondary; verify only with process-state/stack sampling.

2. Why bank-09 only?  
Bank-09 is the worst-case residual shape:

- 10 `REJECT` branches.
- Twin-bank double-satisfaction structure.
- Multi-input context with cross-bank dependencies.
- Full residualization, no hybrid pruning.

The residualizer likely does not scale linearly with fuel or REJECT count. Each reject path can duplicate or re-unify large `ScriptContext` fragments, and twin-bank satisfaction creates a cross-product of input/output constraints. Hybrid OCCURS-2 banks succeed because the occurs-check/pruning removes branch combinations and avoids the full multi-input blowup. The fact that `PreparedComposed` built quickly historically strongly suggests the term/pin representation is fine; the second full `#prep_uplc` pass is the pathological component.

3. Is free-leaf CEK Halt productizable without architecture change?  
**No.** Not realistically under the current full-residual single-`#prep_uplc` path.

The free-leaf witness needs `applied_bank_09_deep`, which is materialized only by the hanging prep step. Pin-Success transport is not free-leaf. Trusted olean digest is rebuild/transport evidence, not a proof of free-leaf CEK Halt. `PreparedComposed` is a definitional bridge, not by itself a free-leaf CEK Halt theorem. Without restructuring residualization or providing an independently verified residual term, bank-09 U3/U3′ remains blocked.

4. Concrete next experiments, ordered smallest first

| # | Experiment / command | Expected signal | Wall-clock | Risk to 24/24 honesty |
|---|---|---|---:|---|
| 1 | Run isolated probe and sample Lean process: `lake build CabolBlaster.Prepared`, then `ps -o state,%cpu,rss -p <lean-pid>` and macOS `sample <pid> 5` or `lldb -p <pid> -o bt -o quit`. | RSS growth => term explosion/memory. Stable RSS + `read`/`futex`/pipe wait => IPC/lock stall. Stack in typechecker/elab => residualization blowup. | 5–10 min | None if scratch; receipts untouched. |
| 2 | Fuel ladder in scratch: change fuel to `50`, `200`, `1000`, then `lake build CabolBlaster.Prepared`. | Low fuel completes or fails with precise error. Threshold behavior confirms super-linear fuel sensitivity. | 10–30 min | None. |
| 3 | Direct Lean with diagnostics: `lake env lean -DmaxHeartbeats=200000000 -DmaxRecDepth=8192 -Dtrace.profiler=true CabolBlaster/Prepared.lean` or equivalent. | Last trace point identifies stuck macro/whnf/typecheck stage. Heartbeat/recursion message distinguishes resource wall from silent stall. | 30–60 min | None. |
| 4 | Rebuild known-green single-prep bridge: generate bank-09 `PreparedComposed` and `lake build CabolBlaster.PreparedComposed`. | Should build fast (~seconds). Confirms second full prep is culprit and gives restructure baseline. | 15 min | Low, if not counted as free-leaf/product closure. |
| 5 | REJECT-count bisection: create scratch bank-09 residuals with 1, 2, 5, 9 REJECTs or remove twin-bank input; rerun prep fuel `10000`. | Complexity curve reveals exponential/cross-product behavior. Identifies minimal pathological shape. | 1–3 h | None. |
| 6 | Staged prep prototype: residualize individual branches/inputs with low fuel, then compose via generator/single-prep; prove bridge by `delta`/`Eq.refl` where possible. | If it builds, shows viable architecture. If CEK Halt still fails, separates residualization from CEK-walk problem. | 1–3 days | Medium; must not be claimed as free-leaf unless theorem actually proved. |
| 7 | Offline residual term extraction: export UPLC/deep term, generate Lean `def applied_bank_09_deep := ...`, then prove correspondence and CEK Halt separately. | Avoids hanging prep macro. Could productize U3 if correspondence and Halt are proved without axioms. | Days | High if tempted to axiomatize; only acceptable with full allowlist/gates. |

5. Recommended product stance  
For the current product line: **hard-defer U3/U3′ for bank-09 under the existing full-residual `#prep_uplc` architecture.** Keep registry 24/24 via pin-Success transport and trusted olean digest, but explicitly mark bank-09 free-leaf CEK Halt as architecture-blocked, not closed.

Do not brute-force larger wall-clock budgets as product evidence. If free-leaf bank-09 is strategically required, invest only in a residualization restructure: `PreparedComposed`, single-prep, staged prep, branch-local prep, or verified offline residual terms. Lower fuel is acceptable only as a diagnostic or if the lower fuel is sufficient and honestly documented; it cannot be presented as the full `fuel 10000` residual product.

6. Red lines  
Must NOT:

- Gut Isolation-A or remove obligations to make bank-09 elaborate.
- Use `sorry`, `axiom`, `opaque`, or trusted olean digest as a substitute for free-leaf CEK Halt.
- Claim free-leaf from pin-Success transport, `Success(pin)` assumptions, or term-list `rfl`.
- Claim `PreparedComposed` as free-leaf Halt unless the CEK Halt theorem is proved without hidden assumptions.
- Lower prep fuel and still claim full-residual `fuel 10000` closure.
- Manually assert `applied_bank_09_deep` or bypass `#prep_uplc` without a proved correspondence.
- Edit receipts, GAPS, or product counts without rerunning the three HEAD gates.
- Disable structural integrity or axiom allowlist gates to force a build.