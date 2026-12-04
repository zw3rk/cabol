# M2 Slice 0 — inventory + kernel package skeleton

## Goal
Create `src/kernel/` library `cabol.kernel` (public_name) with empty/minimal modules and an inventory note of existing Cardano types to migrate/wrap.

## Read only (max 8)
- lode/language-family/m2/M2-ORCHESTRATION.md
- lode/language-family/PROGRAMME-PLAN.md §M2a (table only)
- src/backend/dune (package pattern)
- src/common/ — list modules; skim any value/scriptcontext/plutus related .mli
- dune-project (first 40 lines)

## Deliver
1. `lode/language-family/m2/INVENTORY.md` — table: existing type/module → proposed KERN-* owner → migrate vs wrap vs leave
2. `src/kernel/dune` + `kernel.ml`/`kernel.mli` facade re-exporting nothing yet (or unit stub)
3. Register modules so `make build` green
4. `lode/language-family/m2/PROGRESS.md` — slice 0 done

## Hard rails
- NEVER find / ; stay in worktree
- No Blaster/Midnight/sourcemap goldens
- No implementing full Value algebra yet (slice 3)
- Commit with good message; no push; no Co-authored-by

Stop after slice 0 commit.
