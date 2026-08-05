# M2 orchestration — Grok drives, zcode slices

**Branch / worktree:** `family/m2-kernel` @ `/Users/angerman/Projects/zw3rk/cabol-m2`  
**Base:** post-M1 merge (`compile_from_cps` available)  
**Authority:** `PROGRAMME-PLAN.md` §M2 / M2a  
**Model split:**

| Role | Who |
|------|-----|
| Orchestrator | Grok — plan, gates, verify, merge commits, kill rails |
| Implementer (small slices) | zcode/glm-5.2 — one KERN-ID, fixed files, max tool budget |
| Implementer (large OCaml API) | Grok subagent if zcode thrashing |

## Rails for every zcode invocation

1. **One KERN task only** (e.g. KERN-001 types package).
2. **Worktree only** — never `find /`; never leave `/Users/angerman/Projects/zw3rk/cabol-m2`.
3. **`--mode yolo`** for write permission; orchestrator monitors for `find /` and kills.
4. **Max ~15 tool calls** per slice; then stop.
5. **Acceptance:** `make build` + any new unit tests named in the brief.
6. **No push**; no Co-authored-by; no golden/sourcemap/Blaster/Midnight.
7. Prefer `Write`/`Edit` after ≤5 Reads.

## M2a slice order

| Slice | ID | zcode-suitable? | Notes |
|-------|-----|-----------------|-------|
| 0 | Inventory + package skeleton | yes (docs) | map existing common types |
| 1 | KERN-001 nominal host types | yes (small types) | new `cabol.kernel` or `src/kernel/` |
| 2 | KERN-009a rejection taxonomy subset | yes | pure types + tests |
| 3 | KERN-005 sparse Value algebra (core ops) | mixed | start with normalize/cover tests |
| 4 | KERN-003 V3 decoder extract sketch | no (careful) | Grok-led; zcode only for fixtures |
| 5 | KERN-002a spending purpose view | mixed | after 003/001 |
| 6 | KERN-004/006/007a/008a | as needed for C01 | product-gated |

## Gates

After each slice: orchestrator runs `make build` and targeted tests; updates `PROGRESS.md`; commits if zcode could not.

## ADR-038 default (M1 exit)

Schema-content hash identity; script hash manifest-only, not identity-bearing; all identity fields **provisional**.
