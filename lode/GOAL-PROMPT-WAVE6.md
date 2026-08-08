# Paste-ready `/goal` prompt — Blaster wave-6

Copy everything inside the fence into the Grok session (or run as `/goal` objective text).

---

```
/goal Blaster harden wave-6: substrate CEK/bridges fix + bank-09 free-leaf attempt + bank-09 UL rebuild 7/7 (GLM-5.2 via middle-managers). Prefer measured evidence over theater; keep productClosed 24/24 under anti-fake-close.

CONTEXT (do not re-litigate as open):
- Waves 1–5 done: status honesty, hybrid partial labels, UL rebuild 6/7, L1 map, bank-09 A1 productized (PreparedComposed, no second prep), CEK fast path makes fuel-10000 prep less than 1s, free-leaf product claim still deferred, bank-04/05 datum residual CEK no-gos, bank-10 first-match honesty + reverse-only-by-proof, logical ceilings ctf-02 START / bank-06 exact-mint.
- Wave-5 open substrate bug: BLASTER_LAKE_PREP_CEK=1 conflicts with default patch_blaster_cek_step_lemmas.py on CekMachine.lean (workaround was BLASTER_LAKE_PRODUCT_BRIDGES=0).
- Dossiers: lode/critical-review/bank09-a1-productize-2026-08-08/, bank09-prep-diagnostics-2026-08-07/
- Goal file: lode/GOAL-BLASTER-HARDEN-WAVE6-2026-08-08.md
- Backlog: lode/BLASTER_NEXT.md

OBJECTIVE — three parallel lanes only (one GLM-5.2 implementor per isolated worktree; middle-managers orchestrate via ~/.grok/skills/glm-lane):

LANE A — cek-substrate (S1)
  Worktree: cabol-blaster-w6-cek  branch: blaster/harden-w6-cek-substrate
  Fix BLASTER_LAKE_PREP_CEK vs product-bridges CekMachine.lean patch conflict:
  - Prefer skip step-lemma injector when CEK path is on, or make patches composable
  - Smoke rebuild with CEK=1 AND default product bridges under hard timeout
  - Document flags + fix under lode/critical-review/ and GAPS/NEXT
  - Do NOT claim free-leaf product success

LANE B — bank09-freeleaf (U3″)
  Worktree: cabol-blaster-w6-freeleaf  branch: blaster/harden-w6-bank09-freeleaf
  Attempt free-leaf / PreparedDeep residual CEK Halt WITH CEK path (prefer after S1 available):
  - Hard wall-clock on all lake/lean; kill thrash early
  - Accept Valid free-leaf evidence OR honest no-go with digests/logs
  - Do NOT claim free-leaf product success without Valid
  - No Isolation-A gut of bank-09 residual; keep A1 composition path intact

LANE C — bank09-ul (U1′)
  Worktree: cabol-blaster-w6-ul  branch: blaster/harden-w6-bank09-ul
  Rebuild bank-09 UniversalLift E2E (prefer CEK=1 after S1) under hard wall-clock:
  - Live olean + receipt if green → residual UL 7/7
  - Else honest deferral with evidence
  - Prefer make test-blaster-universal-lift-rebuild or bank-09-only path

OUT OF SCOPE THIS WAVE:
- bank-04/05 residual re-attempt; hybrid 01/07/08 datum-walk thrash
- ctf-02 START residual; bank-06 exact-mint residual (logical ceilings)
- L2 multi-script; L3 auto localization
- Re-open bank-10 forward PinSpec as open
- Push without explicit user permission; Co-authored-by trailers

COORDINATOR (this session / Grok):
1. Create worktrees + short WOs under .glm-wo/
2. Spawn 3 middle-manager subagents (general-purpose, capability all, cwd=worktree) that load glm-lane and dispatch GLM-5.2; they return VERDICT/TIP/TESTS/COMMITS/RESIDUALS/REVIEW only
3. Merge only PASS tips (prefer S1 first, then freeleaf/ul); regenerate make test-blaster-status (prefer 24/24)
4. update_goal progress; never let a lane mark multi-session goal complete

SUCCESS CRITERIA:
- LANE A: CEK+bridges coexistence fixed or honestly scoped; smoke green
- LANE B: free-leaf Valid OR measured no-go (no theater claim)
- LANE C: bank-09 UL live rebuild (7/7) OR honest still-deferred with evidence
- No anti-fake-close regression; no Isolation-A; no free-leaf theater

Hard rule: formal honesty only.
```

---

## Optional short form (if character limits)

```
/goal Wave-6 Blaster: 3 GLM-5.2 lanes via MMs — (A) fix PREP_CEK vs product-bridges CekMachine conflict; (B) bank-09 free-leaf attempt with CEK path (Valid or measured no-go); (C) bank-09 UL rebuild toward 7/7. Keep 24/24 anti-fake-close. See lode/GOAL-BLASTER-HARDEN-WAVE6-2026-08-08.md and lode/GOAL-PROMPT-WAVE6.md.
```
