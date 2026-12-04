# WORK ORDER — four-language prerequisite Stage 0

Base: `4144ea43729d21211735d19b40c7ccde04d66ce7`

Worktree: `/Users/angerman/Projects/zw3rk/cabol-family-prereq-stage0-20260813`

Role: controller-owned inventory and work-order preparation. Do not implement
frontend or product code. Do not change the sample-cell states.

## Read first

Read repository instructions, the active goal at
`lode/language-family/GOAL-FOUR-LANGUAGE-PUBLIC-SAMPLE-PARITY-REMEDIATION-2026-08-13.md`,
the whole-code remediation plan, all four whole-code Sol reviews, the sample
parity registry/checker/generated report, every family contract `SPEC.md`,
`STATUS.md`, source and `NOT-APPLICABLE.md`, example READMEs/Make targets, and
current S-02/S-03/S-04/L-C3/K2 evidence/status.

## Frozen ACL

- `lode/language-family/PREREQUISITE-STAGE0-2026-08-13.md` (new)
- `lode/language-family/WO-PREREQUISITE-STAGE0-LUNA-2026-08-13.md`

Do not edit any other path. Do not commit or push.

## Deliverable

Write a concise but exact red inventory at the first ACL path. It must:

1. Record base, branch, worktree, clean tracked state, and preserved unrelated
   untracked state.
2. Recompute the FC00–FC07 source/N/A census and the required 4x4 matrix.
3. Map every required cell to its actual human source, public selector/route,
   parser/checker/IR/backend path, current Make discovery, native showcase
   candidate, exact vector cardinality, and missing evidence.
4. Record the precise top-level-glob/nested-source omissions.
5. List every confirmed P0/P1 defect and its owning lane.
6. Freeze the dependency graph: independent S-02 + four P0 lanes; P1 routes;
   L-C3/K2 after S-02; closed registry; five receipt slices; two driver slices;
   promotion later.
7. Freeze provisional route invariants, but explicitly defer final route and
   version profiles until P0/P1 acceptance.
8. Give a bounded, small-slice work-order index with ACLs, positive/negative
   gates, stop conditions, and required Sol review points. Frontend slices must
   be assigned to Luna middle-managers that dispatch GLM under `glm-lane`.
9. Record fresh baseline results supplied below. Explain that the accidental
   concurrent Dune-lock failures were orchestration noise and that the serial
   rerun is authoritative:
   - self-test: exit 0, PASS;
   - audit: exit 0;
   - generated identity: exit 0;
   - completeness: exit 2, 0 example / 16 test-only / 0 absent.
10. Keep all sixteen cell states unchanged and state that Stage 0 is a red
    inventory, not a parity claim.

Use only verified file/line citations. Do not invent commands or accepted
routes. Run only lightweight read-only checks with `timeout 60`. End with
`git diff --check`, ACL scan, and attribution scan. Return the complete diff
and exact command outcomes to the manager.
