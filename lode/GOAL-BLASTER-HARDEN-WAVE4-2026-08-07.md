# GOAL: Blaster harden wave-4 (bank-09 prep science + residual pilots)

**Started:** (when `/goal` is set)  
**Parent:** waves 1–3 closed — honesty 24/24; U3 bank-09 hard-deferred; U4 reverse-only-by-proof  
**Coordinator:** Grok 4.5  
**Implementors:** GLM-5.2 via ZCode (`glm-lane` / `glm-dispatch.sh` yolo)  
**Managers:** 3 middle-manager subagents (one per isolated worktree)  
**Backlog basis:** remaining open items after wave-3; Qwen hang analysis in  
`lode/critical-review/qwen38-bank09-residualization-hang.md`

## Objective

Drive **investigation and measured residual pilots** — not fake free-leaf / Isolation-A.

| Lane | Todos | Offload | Worktree / branch (suggested) |
|------|--------|---------|-------------------------------|
| **bank09-diag** | I1–I5 prep hang science | GLM-5.2 | `cabol-blaster-w4-b09diag` / `blaster/harden-w4-bank09-diag` |
| **residual-pilot** | C1: **one** hybrid named-bug residual experiment | GLM-5.2 | `cabol-blaster-w4-hybrid` / `blaster/harden-w4-hybrid-pilot` |
| **bank10-sub** | C2: true second-output feasibility (or document impossible) | GLM-5.2 | `cabol-blaster-w4-b10` / `blaster/harden-w4-bank10-sub` |

**Do not start Tier-B architecture (A1 staged prep / free-leaf product)** until bank09-diag reports.

## Hard rules

- Anti-fake-close: no Isolation-A gutting, empty residual, model-leaf theater
- Prefer measured hang/Falsified/no-go over longer wall-clock theater
- No push without explicit permission; no Co-authored-by trailers
- One GLM cwd per lane
- Lanes never mark multi-session goal complete
- After residual/status edits: `make test-blaster-status` (+ integrity/axiom if code)
- **Out of scope this wave:** ctf-02 START residual, bank-06 exact-mint residual (logical ceilings), L2 multi-script, L3 auto-localization, claiming free-leaf Halt

## Done when

1. **bank09-diag:** dossier under `lode/critical-review/bank09-prep-diagnostics-*/` covering process sample (I1), fuel ladder (I2), PreparedComposed rebuild (I3), optional REJECT bisection note (I4); clear recommendation: hard-defer forever vs promote A1  
2. **residual-pilot:** exactly one hybrid (pick from 01/04/05/07/08) either residual-strengthened with Valid evidence **or** Falsified/no-go with SMT/log note; other hybrids untouched  
3. **bank10-sub:** residual second-output walk **or** documented substrate impossibility; no re-opening forward PinSpec as “open” (already reverse-only-by-proof)  
4. Registry still **honest**; prefer **productClosed 24/24**

## Lane WOs (middle-manager attaches these)

### WO-A — bank09-diag (`I1–I5`)

- ACL: `lode/critical-review/`, optional scratch under worktree `SCRATCH/` only; **no** Isolation-A residual gut; optional read of `test/blaster_bank09_deep_pin/`, `scripts/rebuild_blaster_universal_lift.sh`  
- Run: process sample during hang; fuel ladder; `PreparedComposed` build; write findings  
- Accept: written diagnosis + ordered next step (defer / A1)  
- Non-goal: free-leaf product claim; brute-force 1500s as “success”

### WO-B — residual-pilot (`C1`)

- ACL: **one** of `bank_01|04|05|07|08` defect `.cabol` + its evidence JSON + writeup section for that bank only  
- Prefer: owner (01), forge (04), config (05), token (07/08) — **choose one**  
- Accept: Valid product residual strengthen **or** honest blocked  
- Non-goal: all five hybrids; Isolation-A

### WO-C — bank10-sub (`C2`)

- ACL: `bank_10` defect + deep_pin + evidence; writeup bank-10 only  
- Accept: residual CEK of true second account output **or** documented impossible under current builtins  
- Non-goal: re-prove forward PinSpec (already Falsified)

## Coordinator merge order

1. bank09-diag (docs only — low conflict)  
2. residual-pilot / bank10-sub (residual code — sequential if both touch status)  
3. `make test-blaster-status` (+ integrity/axiom if residuals changed)

## Progress log

- (fill when `/goal` starts and when each MM reports VERDICT)

## Progress log (filled)

- 2026-08-07: worktrees + WOs created; 3 MM subagents spawned (GLM-5.2)
- **Lane A PASS** tip d7236824 → merge 5448d91d — bank09-prep-diagnostics-2026-08-07; promote A1; hard-defer free-leaf
- **Lane C PASS** tip 3c49f56b → merge 72dc5374 — second-output substrate-impossible; reverse-only-by-proof retained
- **Lane B PASS** tip cfc3c67a → merge b8f00c4a — bank-05 residual CEK no-go (Theorems 600s/1200s timeout; baseline Valid); residual not landed
- Controller verification: `make test-blaster-status` PASS **24/24** product-closed; anti-fake-close green
- Out of scope held: no free-leaf theater, no Isolation-A, no ctf-02 START / bank-06 exact-mint residual
