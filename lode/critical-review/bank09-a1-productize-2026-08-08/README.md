# bank-09 A1 productization (2026-08-08)

**Lane:** a1-product (`blaster/harden-w5-a1-product`)
**WORK ORDER:** `.glm-wo/WO-A-a1-product.md`
**Parent goal:** `lode/GOAL-BLASTER-HARDEN-WAVE5-2026-08-08.md` (lane a1-product)
**Predecessor:** `lode/critical-review/bank09-prep-diagnostics-2026-08-07/` (wave-4
bank09-diag I1–I5; recommendation: promote A1, hard-defer free-leaf)

## TL;DR

The bank-09 **product-side deep-pin composition path is A1** —
`PreparedComposed.lean`, a single-prep composition that adds **no second
`#prep_uplc`**. This was already in-tree from 2026-08-03; this lane **proves**
it is the documented composition path and, more importantly, **demonstrates an
honest, reproducible rebuild under a hard wall-clock** by exercising the
substrate specialized-CEK fast path (`BLASTER_LAKE_PREP_CEK=1`) that the wave-4
diagnostics (I5) flagged as "the obvious next lever / the real fix."

**Outcome:** the fuel-10000 `#prep_uplc … spendingInputs` (job 302) that was
previously unreachable (super-linear blowup, cliff 600→800, 300s/600s/1500s
timeouts) now builds in **~0.7–0.9s** with the specialized CEK path, and the
full A1 closure (deps + product prep + composition) rebuilds **cold in ~2.5
minutes**, `Build completed successfully (304 jobs)`, rc=0.

Free-leaf Halt remains **hard-deferred** (unchanged). bank-09 stays
**pattern-closed** on the free-leaf axis; A1 is the *compositional/definitional
product↔pin bridge*, not a free-leaf CEK Halt.

## 1. A1 is the product-side composition path (proof)

`PreparedComposed.lean` defines a *composed* deep residual as the **product**
residual evaluated at the pin context, with definitional `delta`/`rfl` bridges,
and issues **zero** residualization commands of its own:

```
$ grep -c 'prep_uplc'  test/blaster_bank09_deep_pin/PreparedComposed.lean
0
$ grep -c 'import_uplc' test/blaster_bank09_deep_pin/PreparedComposed.lean
0
```

Its only `PreparedDeep` reference is a **docstring** (line 34), not an import:

```
import CabolBlaster.Prepared        -- product prep (single #prep_uplc … 10000)
import CabolBlaster.PinnedConversion  -- structure-concrete pin ctx, no prep
```

The second `#prep_uplc … bank09DeepPinnedSpendingInputs 10000` lives **only** in
`PreparedDeep.lean` (the hard-deferred free-leaf pattern-residualization path),
which `PreparedComposed` does **not** import. The A1 closure is therefore
`Prepared` (product prep, olean reused) → `PinnedConversion` (no prep) →
`PreparedComposed` (no prep).

Axiom cleanliness of the three A1 bridge theorems (`#print axioms`):

| theorem | axioms |
|---------|--------|
| `bank09_deep_pin_inputs_eq_spendingInputs` | **none** (pure `rfl`) |
| `applied_bank_09_composed_prop_eq_product_at_pin` | `[propext, Classical.choice, Quot.sound]` |
| `applied_bank_09_composed_exec_eq_product_at_pin` | `[propext, Classical.choice, Quot.sound]` |

The two composed bridges depend only on Lean's **three standard foundational
axioms** — no `sorry`, no `blasterProven`, no fake closer.

## 2. Honest rebuild under hard wall-clock (canonical cold-start)

**Environment:** clean-checkout worktree
`cabol-blaster-w5-a1@7acc6087`; compiler `_build/default/src/cabol.exe` built
locally via `nix develop` (self-contained; `dune-project` is gitignored and was
copied from the main repo, exactly as wave-4 bank09-diag did); nix proof tools
`/nix/store/9yqfk4j4…-cabol-blaster-proof-tools`; nix Lean deps
`/nix/store/1agwazg9…-cabol-blaster-lean-deps-v4.24.0` (Lean 4.24.0); every
`lake` invocation wrapped in a hard `BLASTER_LAKE_TIMEOUT_SECONDS` /
`timeout` cap. No unbounded `lake build` was launched (CLAUDE.md wall-clock rule
honored).

### 2a. Control: the product prep blowup is real (no fast path)

Shared workspace (`BLASTER_LAKE_REUSE=1`, nix-seeded), build
`CabolBlaster.Prepared`, hard 300s — all deps build fast, then job 302 (fuel
10000) times out:

```
✔ [301/302] Built CabolBlaster.Spec (10s)
Blaster Lake build CabolBlaster.Prepared timed out after 300s
```

This **reproduces** wave-4 I1/I2 with current evidence: the blowup is isolated
to job 302 (`#prep_uplc … spendingInputs 10000`); everything around it is cheap.

### 2b. Result: specialized CEK fast path clears the cliff

Cold-start via the runner, `BLASTER_LAKE_PREP_CEK=1` (the substrate lever from
I5), `BLASTER_LAKE_REUSE=0`, hard 900s. The specialized CEK path activates and
job 302 completes in **<1s**:

```
enabled #prep_uplc specialized CEK preparation: …/PlutusCore/UPLC/PreProcess.lean
info: CabolBlaster/Prepared.lean:23:0: [cabol-prep-cek] specialized fuel=10000
✔ [301/304] Built CabolBlaster.Spec (1.2s)
✔ [302/304] Built CabolBlaster.PinnedConversion (677ms)
✔ [303/304] Built CabolBlaster.Prepared (889ms)        ← fuel-10000 prep, was unreachable
✔ [304/304] Built CabolBlaster.PreparedComposed (667ms) ← A1, no second prep
Build completed successfully (304 jobs).
```

Total wall **~2m24s** cold (deps from scratch + CEK prep + A1). rc=0.

**Determinism:** `PreparedComposed.olean` digest `bd325004…` is identical across
two independent builds (manual single-patch and runner cold-start).
`PinnedConversion.olean` `f75528bb…` likewise identical.

Olean / log digests (canonical cold-start run,
`evidence/a1-cek-cold-preparedcomposed-build.log`):

| artifact | sha256 |
|----------|--------|
| `Prepared.olean` | `9385d35f3abef00429e19e6b52075c8f0953c6d2ee8734794e0bb2df1ba76005` |
| `PreparedComposed.olean` | `bd32500456a1e0e65c4bb49b86e701f286137c3c8356d8609b06e502ee03db49` |
| `PinnedConversion.olean` | `f75528bb76a49e668bb0f2ac4049ae910f86607e8b0790b705821793e95fcf11` |
| build log | `f8023a97e9edda33cbe91565a4074e3d397861734c205665ffab63354c0ed3eb` |

Replay command (canonical, bounded):

```bash
CABOL=_build/default/src/cabol.exe
DEPS=$(nix build .#blaster-lean-deps --no-link --print-out-paths)
TOOLS=$(nix build .#blaster-proof-tools --no-link --print-out-paths)
$CABOL compile -O 3 \
  test/contracts/bank_09_twin_bank_double_satisfaction_defect.cabol \
  -o /tmp/b09.uplc --blaster /tmp/b09.blaster \
  --blaster-prep-fuel 10000 --blaster-solver-timeout 10
cp test/blaster_bank09_deep_pin/*.lean /tmp/b09.blaster/CabolBlaster/
env BLASTER_NIX_DEPS="$DEPS" CABOL_BLASTER_PROOF_TOOLS="$TOOLS" \
    BLASTER_LAKE_PREP_CEK=1 BLASTER_LAKE_REUSE=0 \
    BLASTER_LAKE_PRODUCT_BRIDGES=0 BLASTER_ALLOW_EXTRA_TARGETS=1 \
    BLASTER_LAKE_TIMEOUT_SECONDS=900 \
    timeout 1000 scripts/run_blaster_manifest.sh /tmp/b09.blaster CabolBlaster.PreparedComposed
```

## 3. Substrate note: one real bug found in the CEK cold-start path

The canonical rebuild surfaced a genuine substrate bug, recorded here honestly
(fix is **outside this lane's ACL** — `scripts/run_blaster_manifest.sh` /
`patch_blaster_cek_step_lemmas.py` are substrate; this lane may only note it):

- `patch_residual_bridges` (on by default) runs
  `patch_blaster_cek_step_lemmas.py`, which injects CEK step/runSteps lemma
  fragments into `PlutusCore/UPLC/CekMachine.lean`.
- `BLASTER_LAKE_PREP_CEK=1` then applies `scripts/blaster_prep_cek.patch`, which
  **also** patches `CekMachine.lean` and is self-contained (it already carries
  the step lemmas — 88 `cabolRunCek`/specialized refs after apply).
- The two modifications **conflict**: the double-patch corrupts a docstring
  delimiter → `error: CekMachine.lean:476:59: unexpected token '/-/'`.
  Evidence: `evidence/a1-cek-cold-bridgesconflict-build.log`.

**Workaround (used for the canonical green run):** set
`BLASTER_LAKE_PRODUCT_BRIDGES=0` when using `BLASTER_LAKE_PREP_CEK=1`. This is
**safe for A1**: A1's bridges are Lean theorems inside `PreparedComposed.lean`,
not the substrate residual-bridge lemmas that `PRODUCT_BRIDGES` patches. The
product theorem set is unaffected.

**Recommended substrate fix (controller/substrate lane, not this lane):** when
`BLASTER_LAKE_PREP_CEK=1`, skip `patch_blaster_cek_step_lemmas.py` in
`patch_residual_bridges` (the CEK patch already carries those lemmas), or make
the step-lemma injector a no-op when the CEK markers are already present (the
injector already guards `MARKER_STEP`, but the CEK patch uses different
markers). Either makes `BLASTER_LAKE_PRODUCT_BRIDGES=0` unnecessary.

## 4. What this is / is not

**Is (A1, now productized + proven rebuildable):**
- The product-side *definitional* deep-pin composition: `composed.prop/exec =
  product.prop/exec (bank09DeepPinnedCtx …)`, proven by `delta`/`rfl`.
- A reusable `Prepared` olean (fuel 10000) that the CEK fast path can reproduce
  in <1s (was unreachable).
- Single-prep: **no second `#prep_uplc`** in the composition closure.

**Is NOT (unchanged, still hard-deferred):**
- A **free-leaf** CEK Halt — i.e. `Success(pin)` *derivable* rather than
  assumed. That direction still needs `applied_bank_09_deep`, materialized only
  by the second `#prep_uplc … bank09DeepPinnedSpendingInputs 10000` in
  `PreparedDeep.lean`. The CEK fast path now makes that *technically* reachable
  too, but free-leaf Halt productization is **out of scope for this wave**
  (goal §"Out of scope"). It is the obvious next step once a lane owns it.
- Isolation-A gutting; model-leaf theater; wall-clock-alone-as-success.

## Acceptance checklist (WO-A)

- [x] A1 is the documented product-side deep-pin composition path
- [x] No second `#prep_uplc` in that composition (grep-proven: 0 in closure)
- [x] Rebuild green under hard wall-clock (**rc=0, 304 jobs, ~2.5min cold**) with
      log + olean digests (no theater)
- [x] Free-leaf explicitly still deferred (this section §4)
- [x] Substrate CEK conflict bug recorded honestly (§3); fix left to substrate lane
- [x] No unbounded `lake build` launched; every lake invocation hard-capped
- [x] No edit outside ACL; no `Co-authored-by`
