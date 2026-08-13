# PasCard P0-A final manager rejection

**Verdict:** FAIL / REJECTED. No candidate commit is mergeable.

- Lane base and unchanged tip:
  `ec8d181899ddd4e985bdad5f97d6038c64a6cff8`.
- Initial GLM, repair 1, and repair 2 each reached the bounded timeout with
  wrapper exit 124.
- No lane commit exists. The candidate remains uncommitted ACL-only frontend
  dirt and must not be integrated.
- The focused executable builds, but its sequential run reached multiple
  failures and then timed out.
- `src/pascard/parse_rd.ml` function `nth_token_col` does not advance when
  `k = n`; the forced recursive-descent parity path loops forever.
- The candidate also loses required source identity: expression/binding and
  most statement equality omit spans, assignment targets carry only text,
  case bindings are empty, function-argument locations use the program-name
  span, co-declared variables share one declaration span, and several forms
  still reconstruct V1 from a later AST.
- Several Wirth fixtures do not match the current `VAR_KW d=var_decl` grammar
  and fail with `PASC-E2001` at line 3.
- Required pre-change artifact hashes and complete red evidence were not
  produced.
- `git diff --check` passed and changed implementation paths stayed within the
  frozen ACL. Exact-cwd process cleanup passed.

Raw dispatcher evidence:

- initial:
  `/var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T/glm-lane-501/pascard-p0a-admission-20260813-181334/`;
- repair 1:
  `/tmp/glm-lane-501/pascard-p0a-admission-repair01-20260813-184502/`;
- repair 2:
  `/tmp/glm-lane-501/pascard-p0a-admission-repair02-20260813-<REDACTED>/`.

Each directory contains the GLM log and `.meta.env`. Repair 2's log records
`Turn was cancelled` and its metadata has no `EXIT` or `END_TIP`.

Classification: PasCard P0-A remains DEFERRED at lossless V1 admission. The
attempt budget is exhausted. No controller or Luna frontend repair, merge,
push, route, receipt, or sample-cell claim was made.
