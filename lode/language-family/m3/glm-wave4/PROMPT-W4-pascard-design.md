WORKTREE ONLY: /Users/angerman/Projects/zw3rk/cabol
NEVER: find /, leave worktree
MAX TOOLS: 12 then STOP
No push. No Co-authored-by.

READ (skim): lode/language-family/dossier/07-PASCARD-LANGUAGE-PLAN.md (first 150 lines if long), lode/language-family/m2/FE-HOWTO-compile_from_cps.md, lode/language-family/m3/TMUX-CONTROLLER-LAYOUT.md

WRITE: lode/language-family/m3/PASCARD-SKELETON-SPEC.md

Specify minimal PasCard package for Wave 4:
- dune public_name cabol.pascard
- modules: syntax stub OR pascard.ml facade, lowering.ml that builds Backend_input with No_fields + Cps_builder.c00_accept (or minimal halt unit) for smoke
- CLI smoke or dune test that calls compile_from_cps and asserts artifacts = Some
- File tree, write ACL for future zcode TUI pane B

Commit doc. Do not implement OCaml unless trivial. Stop.
