# Runtime guardrails for agent runs

- **Never** `find /` or search outside the worktree.
- Worktree root: `/Users/angerman/Projects/zw3rk/cabol-m1`
- `dune-project` is at repo root; packages under `src/*/dune`.
- Prefer `rg` / `ls` within the worktree only.
- Do not run full `make test` (known M0 fails). Use `make build` + targeted backend tests.
- Do not touch Blaster/Midnight/sourcemap goldens.
