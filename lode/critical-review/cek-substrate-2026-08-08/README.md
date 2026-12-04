# cek-substrate (2026-08-08, wave-6 S1)

**Lane:** cek-substrate (`blaster/harden-w6-cek-substrate`)
**WORK ORDER:** `.glm-wo/WO-A-cek-substrate.md`
**Parent goal:** `lode/GOAL-BLASTER-HARDEN-WAVE6-2026-08-08.md` (lane S1)
**Predecessor:** `lode/critical-review/bank09-a1-productize-2026-08-08/` (wave-5 A1;
§3 recorded the substrate bug this lane owns and fixes)

## TL;DR

`BLASTER_LAKE_PREP_CEK=1` now coexists with **default product bridges**
(`BLASTER_LAKE_PRODUCT_BRIDGES` unset → on) **without** any `CekMachine.lean`
syntax error. bank-09 A1 (`CabolBlaster.PreparedComposed`) rebuilds green under
both flags together, 305 jobs, rc=0, ~cold. The wave-5 workaround
`BLASTER_LAKE_PRODUCT_BRIDGES=0` is **no longer required**.

The wave-5 §3 diagnosis ("both edits edit `CekMachine.lean` → conflict") was
**wrong**. The real root cause was a self-contained bug in the step-lemmas
fragment: two consecutive docstrings before `cabol_step_eval_var`, which Lean
rejects as `unexpected token '/--'`. The step-lemmas injector (run by the
default-on `patch_residual_bridges`) injected the broken pair on **any** path;
`PRODUCT_BRIDGES=0` only masked it by disabling the injector.

## 1. Root cause (corrected diagnosis)

### What wave-5 §3 claimed

> `BLASTER_LAKE_PREP_CEK=1` then applies `scripts/blaster_prep_cek.patch`, which
> **also** patches `CekMachine.lean` … The two modifications **conflict**.

This is factually incorrect for the current repo. `blaster_prep_cek.patch`
edits **only** `PlutusCore/UPLC/PreProcess.lean`:

```
$ grep -c 'CekMachine' scripts/blaster_prep_cek.patch   # refs to the *type*, not file edits
(many — but all are `PlutusCore.UPLC.CekMachine.State` value constructors
inside PreProcess.lean term-elab helpers)
$ git diff --stat in the patch
 PlutusCore/UPLC/PreProcess.lean | 1354 +++++++++++++++++++++++++++++++++++++
 (1 file changed)
```

The two patches touch **different files**. There is no textual conflict.

### The actual bug

`scripts/cabol_cek_step_lemmas.lean.fragment` (injected into `CekMachine.lean`
by `patch_blaster_cek_step_lemmas.py`, which `patch_residual_bridges` runs by
default) carried two consecutive docstrings before `cabol_step_eval_var`:

```lean
/-- Head env binding lookup (most common residual path). -/
/-- Open `step (Eval … (Var x))` to residual `ifBoundOtherwiseError` (for crush). -/
theorem cabol_step_eval_var
```

Lean accepts **one** docstring per declaration. The second `/--` (beginning at
column 1 of its line, immediately after a complete `/- … -/`) is parsed as a
stray token, yielding:

```
error: CekMachine.lean:457:59: unexpected token '/--'; expected 'theorem' ...
```

### Why wave-5 only saw it on the CEK path

It didn't — the bug is present whenever the step-lemmas injector runs, i.e. on
the **default** product path (bridges on). wave-5 A1's green run used
`BLASTER_LAKE_PRODUCT_BRIDGES=0`, which makes `patch_residual_bridges` return
early (line ~1031) and **skips the injector entirely**, so the broken fragment
was never injected and the bug never surfaced in that run. The CEK flag was a
red herring: the README correlated CEK-on with the failure only because that
was the configuration under test.

Reproduced deterministically: a fresh PlutusCore checkout with **only** the
step-lemmas injector applied (no prep CEK patch) produces the identical
`457:59: unexpected token '/--'` error.

## 2. Fix

Two-part fix (commit `cc9dfe80`):

1. **`scripts/cabol_cek_step_lemmas.lean.fragment`** — merge the two docstrings
   into one canonical docstring:
   ```lean
   /-- Open `step (Eval … (Var x))` to residual `ifBoundOtherwiseError` (most common residual path; for crush). -/
   theorem cabol_step_eval_var
   ```

2. **`scripts/patch_blaster_cek_step_lemmas.py`** — add a
   `normalize_double_docstrings` repair pass that collapses the broken pair to
   the merged form. It runs both on the patch path (before writing) and on the
   already-complete path, so **cached workspaces** carrying the old broken
   injection are repaired on the next run without a full re-resolve.

The injector's marker guards (`MARKER_STEP`, etc.) are unchanged; the repair is
purely a textual normalization of the known-broken docstring pair, so it cannot
touch unrelated docstring pairs elsewhere in `CekMachine.lean`.

## 3. Verification

### 3a. Unit-level: both modules build with both patches

Fresh nix-deps-seeded workspace, step-lemmas injector **and** prep CEK patch
applied together, hard wall-clock:

```
✔ [87/87] Built PlutusCore.UPLC.CekMachine (6.8s)   ← was: error 457:59 unexpected token '/--'
✔ [261/261] Built PlutusCore.UPLC.PreProcess (5.2s)  ← prep CEK specialized path elaborates
Build completed successfully.
```

(Only pre-existing by-design warnings remain: `CekMachine.lean:331:4
declaration uses 'sorry'` — the residual bridge `sorry`s are intentional and
unchanged — and an unused-simp-arg lint.)

### 3b. bank-09 A1 smoke: CEK=1 + DEFAULT bridges, green

`CabolBlaster.PreparedComposed`, `BLASTER_LAKE_PREP_CEK=1`,
`BLASTER_LAKE_REUSE=0`, **`PRODUCT_BRIDGES` unset (default on)**, hard 1000s:

```
patched …/CekMachine.lean (+3 fragment(s))            ← step-lemmas injector ran (bridges ON)
enabled #prep_uplc specialized CEK preparation: …/PreProcess.lean
✔ [160/305] Built PlutusCore.UPLC.CekMachine (5.3s)   ← both patches, no syntax error
…
ℹ [304/305] Built CabolBlaster.Prepared (1.5s)
info: CabolBlaster/Prepared.lean:23:0: [cabol-prep-cek] specialized fuel=10000
✔ [305/305] Built CabolBlaster.PreparedComposed (1.1s)
Build completed successfully (305 jobs).
✓ Blaster manifest Lake targets complete: CabolBlaster.PreparedComposed
```

Evidence log: `evidence/bank09-cek-default-bridges-build.log`.

Olean digests — **identical** to the wave-5 canonical A1 run, proving the fix
changes only *reachability*, not A1's build product:

| artifact | sha256 | matches wave-5? |
|----------|--------|-----------------|
| `Prepared.olean` | `9385d35f3abef00429e19e6b52075c8f0953c6d2ee8734794e0bb2df1ba76005` | ✅ |
| `PreparedComposed.olean` | `bd32500456a1e0e65c4bb49b86e701f286137c3c8356d8609b06e502ee03db49` | ✅ |
| `PinnedConversion.olean` | `f75528bb76a49e668bb0f2ac4049ae910f86607e8b0790b705821793e95fcf11` | ✅ |
| `CekMachine.olean` (both patches) | `956681b5f54b990613ff498bf6ea08f7b20181d39e4f95ce3ea20adbd327ff4b` | new (was unbuilt w/ both) |
| `PreProcess.olean` (prep CEK) | `4b6b833e04f648fce5eb61a5c5db6687e9779369128bf7976d5307f6efe7850e` | new |
| build log | `545f5f5d872b9f4acd1287843a8b889184759d3b56730577a75bd1bab8f4f4b8` | — |

Replay (bounded; uses prebuilt `_build` from the main `cabol` worktree as the
wave-5 run did):

```bash
CABOL=/Users/angerman/Projects/zw3rk/cabol/_build/default/src/cabol.exe
DEPS=$(nix build .#blaster-lean-deps --no-link --print-out-paths)
TOOLS=$(nix build .#blaster-proof-tools --no-link --print-out-paths)
$CABOL compile -O 3 \
  test/contracts/bank_09_twin_bank_double_satisfaction_defect.cabol \
  -o /tmp/b09.uplc --blaster /tmp/b09.blaster \
  --blaster-prep-fuel 10000 --blaster-solver-timeout 10
cp test/blaster_bank09_deep_pin/{PinnedConversion,PreparedComposed}.lean \
   /tmp/b09.blaster/CabolBlaster/
env BLASTER_NIX_DEPS="$DEPS" CABOL_BLASTER_PROOF_TOOLS="$TOOLS" \
    BLASTER_LAKE_PREP_CEK=1 BLASTER_LAKE_REUSE=0 \
    BLASTER_ALLOW_EXTRA_TARGETS=1 \
    BLASTER_LAKE_TIMEOUT_SECONDS=900 \
    timeout 1000 scripts/run_blaster_manifest.sh /tmp/b09.blaster CabolBlaster.PreparedComposed
```

(Note vs. wave-5: `BLASTER_LAKE_PRODUCT_BRIDGES=0` is **omitted** — bridges are
on by default, and the run is green.)

## 4. Flag reference (post-fix)

| flag | effect | notes |
|------|--------|-------|
| `BLASTER_LAKE_PREP_CEK=1` | applies `blaster_prep_cek.patch` to `PreProcess.lean` (specialized CEK `#prep_uplc`) | coexists with bridges as of this lane |
| `BLASTER_LAKE_PRODUCT_BRIDGES` (default `1`) | runs `patch_residual_bridges` → `patch_blaster_cek_step_lemmas.py` (injects step lemmas into `CekMachine.lean`) + residual bridges | set `=0` only to skip *all* residual bridging; **no longer needed** to use the CEK path |
| `BLASTER_LAKE_PREP_CEK` vs `BLASTER_LAKE_PREP_TRACE` / `BLASTER_LAKE_PREP_CHECKPOINT_CHUNK` | mutually exclusive (both edit `PreProcess.lean`) | unchanged; runner rejects the combination |

## 5. Residual risks / out of scope

- **`CekMachine.lean:331 'sorry'`:** the residual bridge lemmas use `sorry`
  intentionally (unchanged from before; documented in the residual-bridges
  dossier). Not a regression; not in this lane's scope to close.
- **Unused-simp-arg lint** (`CekMachine.lean:926`): cosmetic, pre-existing.
- **`test-blaster-manifest-runner` opt-trace sub-case:** a *pre-existing*
  fixture gap (`not a Blaster package root: missing …/Blaster/Command/Options.lean`)
  fails identically on the clean baseline before this lane's changes. It is in
  the Blaster package fixture, not the CEK substrate, and is outside this
  lane's ACL. No new regression introduced.
- **Free-leaf Halt / Isolation-A / residual bank rewrites:** explicitly
  non-goals (WO §Non-goals), unchanged.

## Acceptance checklist (WO-A)

- [x] No `CekMachine` syntax conflict under `PREP_CEK=1` + default bridges
- [x] Smoke green under hard wall-clock (305 jobs, rc=0, log + olean digests)
- [x] critical-review note + GAPS/NEXT updated (misdiagnosis corrected)
- [x] No unbounded `lake build`; every lake invocation hard-capped
- [x] No edit outside ACL; no `Co-authored-by`
- [ ] `make test-blaster-status` (run in final step; prefer 24/24)
