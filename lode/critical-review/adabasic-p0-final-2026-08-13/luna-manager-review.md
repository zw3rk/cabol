# AdaBasic A-P0 final middle-manager review

**Verdict:** DEFERRED

**Lane:** `adabasic-p0`

**Worktree:** `/Users/angerman/Projects/zw3rk/cabol-adabasic-p0-20260813`

**Branch:** `family/adabasic-p0-20260813`

## Base and tip

- Required base: `ec8d181899ddd4e985bdad5f97d6038c64a6cff8` (`ec8d1818`)
- Final tip: `ec8d181899ddd4e985bdad5f97d6038c64a6cff8` (`ec8d1818`)
- Commits after base: none
- Merge: none
- Push: none

## Dispatch record

The final repair-2 work order was written at
`.glm-wo/WO-adabasic-p0-checker-soundness-repair2-final.md` and dispatched
once through the current HOME `glm-dispatch.sh`.

- Dispatch output: `started ... pid=97516`, shell exit **0**
- Log: `/tmp/glm-lane-501/adabasic-p0-repair2-final-20260813-210623/adabasic-p0-repair2-final.log`
- Metadata: `/tmp/glm-lane-501/adabasic-p0-repair2-final-20260813-210623/adabasic-p0-repair2-final.meta.env`
- Wait log: `/tmp/glm-lane-501/adabasic-p0-repair2-final-20260813-210623/adabasic-p0-repair2-final.wait.log`
- Review-prep dossier: `/tmp/glm-lane-501/adabasic-p0-repair2-final-20260813-210623/adabasic-p0-repair2-final-review.md`
- GLM process: exited before producing output; wait wrapper exit **0**
- GLM log size: **0 bytes**
- Metadata has `PID`, but no `EXIT` or `END_TIP`
- End tip observed by wait: `ec8d1818`
- GLM commits: none

The initial and repair-1 evidence remains preserved:

- `/tmp/glm-lane-501/adabasic-p0-20260813-195821/adabasic-p0.log` — cancellation only
- `/tmp/glm-lane-501/adabasic-p0-repair1-20260813-203024/adabasic-p0-repair1.log` — cancellation only

The empty final GLM log and absent commit are the first and decisive blocker.
This was the final permitted repair. No repair 3 was attempted.

## Partial candidate review

The full dirty diff was inspected before dispatch and preserved at
`/tmp/adabasic-p0-partial.diff`. It changes 627 lines in
`src/adabasic/basic_check.ml`, exports three codes in
`src/adabasic/basic_check.mli`, adds a Dune test stanza, changes
`test/adabasic/test_adabasic.ml`, and leaves
`test/adabasic/test_p0_checker_soundness.ml` untracked.

The focused candidate is green, but it is not a complete accepted slice:

1. The authorized stale A3C assertion change also removed unrelated function
   signature and typed-call assertions. The current replacement at
   `test/adabasic/test_adabasic.ml:8070` claims that coverage is unaffected,
   but the old assertions are absent. This is test weakening.
2. The focused test has generic `adabasic check` coverage at
   `test/adabasic/test_p0_checker_soundness.ml:607`, but no exact-template
   `adabasic contract check FILE.abas --validator ...` route gate.
3. Span checks use fixed numeric locations rather than comparing the error to
   the shipped parser's located identifier or SELECT spans. This does not
   meet the repair-order requirement for parser-derived span evidence.
4. The suite does not cover a pre-assigned outer DIM inside `LIST MAX 0`, the
   mixed terminating/continuing MAX >= 2 write path, or the reducer invalid
   shape/diagnostic-precedence boundary. Therefore the implementation's
   MAX-0 and path-specific loop behavior and reducer precedence are not
   independently established.
5. The initial and repair-1 logs contain no red characterization output. The
   final GLM did not run because its log is empty, so this evidence remains
   missing.

The implementation diff itself does not touch evaluator, parser, CLI
implementation, examples, backend, residual, or source-map paths. That is a
scope observation only; it does not make the uncommitted candidate shippable.

## Independent verification

All commands below were wall-clock bounded. Complete outputs are preserved in
the listed `/tmp` logs.

| Command | Exit/result | Log |
|---|---:|---|
| `timeout --kill-after=30 1200 nix develop -c dune build test/adabasic/test_p0_checker_soundness.exe` | 0 | `/tmp/adabasic-p0-final-focused-build-20260813.log` |
| `timeout --kill-after=30 1200 nix develop -c dune exec test/adabasic/test_p0_checker_soundness.exe` | 0; 28 tests | `/tmp/adabasic-p0-final-focused-test-20260813.log` |
| `timeout --kill-after=30 1200 make test-adabasic` | 2; bare shell cannot find `digestif` before tests | `/tmp/adabasic-p0-partial-make-test-20260813.log` |
| `timeout --kill-after=30 1200 nix develop -c make test-adabasic` | 0; all AdaBasic suites and examples | `/tmp/adabasic-p0-final-make-test-adabasic-20260813.log` |
| `timeout --kill-after=30 1200 nix develop -c make examples-adabasic` | 0 | `/tmp/adabasic-p0-final-make-examples-adabasic-20260813.log` |
| `timeout --kill-after=30 1200 nix develop -c make test-family-portfolio` | 0; 13 tests | `/tmp/adabasic-p0-final-make-family-portfolio-20260813.log` |
| `timeout --kill-after=30 1200 nix develop -c make test-family-native-identity` | 0; 4 tests | `/tmp/adabasic-p0-final-make-family-native-identity-20260813.log` |
| `git diff --check ec8d1818` | 0 | terminal audit |

`glm-review-prep.sh` completed with exit **0**, but its dossier confirms no
commits and only the pre-existing dirty paths. Its test command used the Nix
shell and passed; that is not a substitute for a GLM commit.

## ACL, routes, tests, and trailers

Dirty tracked paths are exactly `src/adabasic/basic_check.ml`,
`src/adabasic/basic_check.mli`, `test/adabasic/dune`, and
`test/adabasic/test_adabasic.ml`. The untracked focused test is within the
frozen ACL. Other untracked files are manager-owned `.glm-wo/` and `.luna-wo/`
evidence. The focused implementation file is still uncommitted, so the tree
is not clean and the lane cannot pass.

`git diff` probes for `basic_eval*`, `adabasic_main*`, and `syntax_parser*`
are empty. No public route implementation change was found. The dirty diff
contains no `Co-authored-by`, `Generated-by`, `Assisted-by`, or analogous
trailer. There is no post-base commit message to inspect for trailers.

## Residual dirt and handoff

- Four tracked ACL files remain dirty against the base.
- `test/adabasic/test_p0_checker_soundness.ml` remains untracked.
- No GLM commit or tip exists to hand off.
- Required semantic and non-weakening test gates remain unresolved.
- The bare non-Nix `make test-adabasic` environment failure is documented;
  the Nix-shell form is green.
- No merge and no push were performed.

**Claim:** AdaBasic A-P0 only; no P1, route, receipt, sample, merge, push, or
programme-completion claim.
