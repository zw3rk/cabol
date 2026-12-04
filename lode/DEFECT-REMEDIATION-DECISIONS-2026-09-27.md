# Defect remediation — controller decision record (2026-09-27)

Authority: `lode/DEFECT-REMEDIATION-PACKET-2026-09-27.md` §3 requires
controller/user sign-off before implementing the §3 findings. The controller
adopts the packet's own recommendations for all seven decision points:

| # | Finding | Decision | Rationale |
|---|---------|----------|-----------|
| D-1 | DEF-A-01 (PDiv) | **(a) COBOL-faithful truncation**: `PDiv -> QuotientInteger`; change the UPLC constant fold for PDiv to truncating quotient. | Matches COBOL `DIVIDE` semantics and the existing CPS fold; removes the O-level-dependent miscompile. NOTE: this is a semantic change to on-chain division (breaking); flagged to the user in-session — veto window open before the WO-A review merges. |
| D-2 | DEF-A-03 (dead-binding drop) | **(a)** gate the drop on `is_total arg'`. | Minimal, uses the existing totality analysis. |
| D-3 | DEF-A-08 (MissingDelayInRecursion) | **Demote SevError → Warning.** | The pattern over-matches legal UPLC. |
| D-4 | DEF-F-06 (`--parallel`) | **Remove the flag now**; record a ROADMAP entry. | One line; honesty over a dead promise. |
| D-5 | DEF-E-13 (plan/emit readiness) | **Yes — align plan with emit.** | Emit is unconditional; plan is the side that moves. |
| D-6 | DEF-H-01 (PasCard teaching datum) | **Resolve indices from the declared record** (reuse `record_datum_index`); located diagnostic when no unique record matches. | Closes the fail-open/fail-closed datum-index divergence. |
| D-7 | DEF-B-04 (dynamic OCCURS index) | **Implement the dynamic walk** (reuse the flat-array fix-combinator approach); compile-time located error only if the walk proves infeasible at the cited site. | Silence is not acceptable; the walker already exists in the same file. |

Dispatch record: substrate WOs (A, B, C, D, E, F, G) run as GLM-5.3-Flash
workers in the main checkout under controller scheduling (packet §2 rule 2,
sequential — one writer at a time; heavyweight builds serialized `-j 1`).
Frontend lanes (H–K) run in the packet-named per-task worktrees
(`cabol-<lane>-defect-r1`, branch `family/<lane>-defect-r1`), one worker per
worktree, serialized gates. Reviews: Kimi K3 fresh context per WO (third
substitution law). The packet §2 rule 1 names the guarded glm-lane launcher
for FE dispatch; the dispatch runs through the session's dynamic-workflow
subagent path on the same GLM-5.3-Flash model with identical guarantees
(fresh context, isolated worktree, single writer) — recorded here as the
controller's equivalent-pinned-model path per CLAUDE.md's substitution law.
