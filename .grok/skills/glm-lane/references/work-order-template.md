# WORK ORDER — `<lane>` / `<short-title>`

**Lane:** `<pascard|adabasic|karda|cardalog|…>`
**Task:** `<task>`
**Cwd / worktree:** `<absolute path>/cabol-<lane>-<task>`
**Branch:** `family/<lane>-<task>`
**ACL (write only):** `<paths>`
**Test target:** `make test-<lane>` (or exact command)
**Base tip (required):** `<exact 40-hex reviewed controller commit>`
**Controller root:** `<absolute controller repository path>`

## Goal

One paragraph: what “done” means for this slice only.

## Acceptance (must all hold)

1. …
2. Tests call **shipped** entry points (parse/compile/eval/…) — no re-implementation in tests.
3. `make test-…` green; commit when green.

## Non-goals

- Marking multi-session / programme goals complete
- Editing outside ACL
- Co-authored-by / Generated-by trailers
- Full ISO / unbounded / costed bulk unless explicitly in scope

## Handoff back to middle-manager

When finished, leave:

- Green test command output
- Commit hash(es) on the lane branch
- Any honest residual / blocked item (one line each)
