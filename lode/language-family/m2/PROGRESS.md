# M2 progress

**Branch:** `family/m2-kernel`  
**Orchestrator:** Grok  
**Implementer:** zcode/glm-5.2 for tight slices

| Slice | Status |
|-------|--------|
| 0 inventory + package | **done** |
| 1 KERN-001 | pending |
| 2 KERN-009a | pending |
| 3 KERN-005 core | pending |
| 4+ | pending |

## Slice 0 deliverables
- `lode/language-family/m2/INVENTORY.md` — common/CPS/copybook → KERN-* map
- `src/kernel/` — library `cabol.kernel` (`Kernel` facade stub)
- `make build` green; not wired into `cabol` exe yet

## Post-M1 land
- M1 merged to `audit/2026-06-17-findings` as `d9b51a21`
- Worktree base includes `cabol.backend`
