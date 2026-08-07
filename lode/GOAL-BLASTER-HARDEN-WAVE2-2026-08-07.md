# GOAL: Blaster harden wave-2 (R4 / U1–U2 / L1)

**Started:** 2026-08-07  
**Parent goal:** `lode/GOAL-BLASTER-HARDEN-2026-08-07.md` (wave-1 closed)  
**Coordinator:** Grok 4.5  
**Base tip:** `eb0325b2f278e1723ea34cb7aba724eb79c5f214` on `audit/2026-06-17-findings`  
**Backlog:** `lode/BLASTER_NEXT.md` P2–P4  

## Objective

After wave-1 (D1–D3, R1–R3 merged; registry **24/24**), execute wave-2 honesty hardening:

| ID | Item | Lane |
|----|------|------|
| **R4** | Hybrid banks 01/04/05/07/08: strengthen residual toward named bug **or** permanent `bugInResidual: partial` status/writeup lock | `hybrid-label` (GLM) |
| **U1** | `make test-blaster-universal-lift-rebuild` (clean-checkout UL for residual banks) | `ul-rebuild` (GLM) |
| **U2** | Durable UL receipts/logs in-repo (finish any remaining SCRATCH-only paths) | with U1 |
| **L1** | Manual CABOL↔Aiken localization map for all 24 fixtures | `localize` (DeepSeek + MM) |

## Hard rules

- Anti-fake-close: no Isolation-A gutting, empty residual, model-leaf theater
- No push without user permission; no Co-authored-by trailers
- One implementer cwd per lane (worktrees)
- Lanes never mark multi-session goal complete
- After residual/status edits: `make test-blaster-status` (+ integrity/axiom if residual code)

## Lanes (wave 2)

| Lane | Worktree | Branch | Offload |
|------|----------|--------|---------|
| hybrid-label | `…/cabol-blaster-hybrid` | `blaster/harden-hybrid-r4` | GLM |
| ul-rebuild | `…/cabol-blaster-ul` | `blaster/harden-ul-rebuild` | GLM |
| localize | `…/cabol-blaster-localize` | `blaster/harden-localize` | DeepSeek |

## Done when

- R4: each hybrid bank has explicit partial badge in status and/or stronger residual (documented)
- U1: make target exists and rebuilds residual UL receipts from HEAD (or honest blocked-with-evidence)
- L1: `lode/BLASTER_LOCALIZATION.md` maps each fixture theorem/missing check to upstream Aiken path
- Registry still honest; prefer 24/24 productClosed

## Progress

- 2026-08-07: Wave-2 opened; worktrees + WOs + middle-managers spawned.
