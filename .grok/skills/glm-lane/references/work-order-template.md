# WORK ORDER — `<lane>` / `<short-title>`

**Lane:** `<pascard|adabasic|karda|cardalog|…>`  
**Cwd / worktree:** `<absolute path>`  
**Branch:** `<family/*-dev>`  
**ACL (write only):** `<paths>`  
**Test target:** `make test-<lane>` (or exact command)  
**Base tip (optional):** `<short sha>`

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
