# GOAL: Blaster harden wave-3 (U3 / U4 / residual deepen)

**Started:** 2026-08-07  
**Parent:** wave-1 + wave-2 closed (D1–D4, R1–R4, U1–U2, L1; productClosed 24/24)  
**Coordinator:** Grok 4.5  
**Branch:** `audit/2026-06-17-findings`  
**Backlog:** remaining U3/U4 + residual deepen from `lode/BLASTER_NEXT.md`  
**Implementors:** GLM-5.2 via ZCode (`glm-lane` / `zcode.cjs --mode yolo`), managed by middle-manager subagents

## Objective

| ID | Item | Lane | Offload |
|----|------|------|---------|
| **U3′** | bank-09 live UL rebuild from HEAD **or** hard-deferred with hang evidence | `bank09-ul` | GLM-5.2 |
| **U3** | bank-09 free-leaf CEK Halt attempt (or documented hang) | `bank09-ul` | GLM-5.2 |
| **U4** | bank-10 forward PinSpec / Success(pin) **or** reverse-only machine flag | `bank10-fwd` | GLM-5.2 |
| **R-deep** | ctf-02 START residual and/or bank-06 exact mint residual (optional one hybrid) | `residual-deep` | GLM-5.2 |

## Hard rules

- Anti-fake-close: no Isolation-A gutting, empty residual, model-leaf theater
- Prefer **honest deferred with evidence** over fake free-leaf or fake UL green
- No push without permission; no Co-authored-by trailers
- One GLM cwd per lane (worktrees)
- Lanes never mark multi-session goal complete
- After residual edits: `make test-blaster-status`

## Lanes

| Lane | Worktree | Branch |
|------|----------|--------|
| bank09-ul | `/Users/angerman/Projects/zw3rk/cabol-blaster-bank09ul` | `blaster/harden-w3-bank09-ul` |
| bank10-fwd | `/Users/angerman/Projects/zw3rk/cabol-blaster-bank10fwd` | `blaster/harden-w3-bank10-fwd` |
| residual-deep | `/Users/angerman/Projects/zw3rk/cabol-blaster-rdeep` | `blaster/harden-w3-residual-deep` |

## Done when

- U3′: bank-09 UL rebuilt from HEAD **or** hard-deferred with hang log + digest receipt still valid
- U3: free-leaf Halt Valid **or** explicit not-claimed + hang evidence
- U4: forward PinSpec productized **or** reverse-only status flag
- R-deep: ≥1 residual semantic improve with Valid **or** honest blocked notes for both ctf-02 START and bank-06 exact-mint
- Registry honest; prefer 24/24 productClosed

## Progress

- 2026-08-07: Wave-3 opened; worktrees + WOs + middle-managers (GLM implementors) spawned.
