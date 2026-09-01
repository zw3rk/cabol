# WORK ORDER — PasCard PASC-0…3 residual (GLM pane B)

**Dispatch identity:** the launcher-validated `CABOL_FE_ROOT`,
`CABOL_FE_TASK`, `CABOL_FE_BRANCH`, and `CABOL_FE_BASE` environment values.
**ACL (write only):** `src/pascard/` `test/pascard/` `examples/pascard/`  
**Optional docs (if needed):** `lode/language-family/LANGUAGE-READINESS.md`  
**Do not write:** `src/kernel` `src/backend` other FEs  

**Controller owns:** merge, Class A / S-036 / S-SC, readiness final matrix.

---

## Context (read first)

Controller tree has substantial PasCard surface already (Menhir primary,
and-chains, gt/ge/between, bound/list/threshold, Host_codec, SC flat inject
with `deadline` alias, 165 tests at controller HEAD).  

**Your job:** continue **dossier residual** on the worktree without
re-implementing substrate. Prefer small commits + green `make test-pascard`.

Live readiness: `lode/language-family/LANGUAGE-READINESS.md`  
Goal law: `GOAL-LANGUAGES-AMBITIOUS.md` (anti-early-exit; no TSelect).

---

## Acceptance (must all hold)

1. **`make test-pascard` green** at end of WO (report count in log).
2. **C01 + C06** still compile + observational accept/reject via shipped
   Sc_fixture / live fixtures (do not break PASC-3 tests).
3. At least **one** of the following residual slices lands with tests:

### Slice A — Constr / payload honesty (PASC-1 preferred)
- Document or implement **host** path that binds `when Tag(x)` payload names
  from fixture inject (still **No_fields** / no TSelect in CPS).
- Tests call **shipped** parse/lower/compile entry points.
- If full Constr CEK still blocked: leave readiness row `partial` with
  honest blocker; do **not** fake CEK.

### Slice B — Menhir completeness / diagnostics (PASC-0)
- Close a real RD-only edge case **or** improve located Menhir errors
  (token/keyword expected).
- Expand error corpus if you add surface (located `line N:`).
- Menhir-only examples+fixtures corpus still green.

### Slice C — Live SC surface (PASC-3)
- Example or fixture that uses **`deadline`** (Host_codec field name) and/or
  `require-between` on SC inject path with accept **and** reject vectors.
- BE-009 / eval_reference or project equivalent on residual path.

4. Update **only if you touch status:** note evidence in commit message;
   controller will refresh `LANGUAGE-READINESS.md` on merge if you cannot.

---

## Non-goals

- Implementing AdaBasic/Karda/CardaLog
- Kernel/backend/Sc_fixture redesign (open a note; controller owns)
- Marking ambitious goal complete
- Silent golden rewrites
- `Co-authored-by` / robot trailers on commits

---

## How to run (in worktree)

```bash
cd "$CABOL_FE_ROOT"
# ensure shell / direnv as for main cabol
make test-pascard 2>&1 | tee /tmp/pascard-wo.log   # prefer worktree-local log
```

Prefer logging under worktree `.scratch/` if present.

---

## Done when

Reply / leave: commit SHAs, test count, which slice A/B/C, blockers for
Constr CEK if any. Controller merges after review.
