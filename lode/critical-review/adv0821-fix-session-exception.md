# 2026-08-21 fix session — user-authorized subagent routing exception

User instruction (2026-08-21, verbatim objective): "fix all items found in
adversarial-deep-review-2026-08-21.md. Use multiple subagents, cross validate
each fix with a subagent."

This session therefore runs fixes through controller-spawned ZCode subagents
(one lane per worktree, independent validator subagent per lane) instead of
headless GLM offload. This mirrors the 2026-08-16 precedent: the user
explicitly directed the routing, so it is a recorded, user-authorized
exception — not a repeat of the 2026-08-06 in-controller regression. Lane
isolation (separate git worktrees, disjoint file sets, controller merges and
reviews) preserves the spirit of the worktree law. Default remains
offload-to-GLM-worktree for future FE work.

Worktrees: `../cabol-adv0821-{karda,cardalog,substrate}` on
`fix/adv0821-*` branches, merged into `fix/adv0821`.
