# Karda K-P0-REF repair 2 Luna manager review

VERDICT: DEFERRED
LANE: karda-p0-ref
ATTEMPT: repair 2, final permitted repair
BRANCH: family/karda-p0-ref-20260813
BASE: b7b33059a192420dd05b55c935750df7d4ec62cc
TIP: f5285acfe1e19e98010484a3670fa57165531ab3

## Dispatch evidence

The one permitted repair was dispatched through the current HOME dispatcher:

```text
/Users/angerman/.grok/skills/glm-lane/scripts/glm-dispatch.sh --cwd /Users/angerman/Projects/zw3rk/cabol-karda-p0-ref-20260813 --lane karda-p0-ref-repair-2 --wo /Users/angerman/Projects/zw3rk/cabol-karda-p0-ref-20260813/.glm-wo/WO-K-P0-REF-REPAIR-2.md --logdir /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T//glm-lane-501/karda-p0-ref-repair-2-20260813-203744 --sync
outer timeout: timeout --kill-after=30 1800 ...
dispatch start: 2026-08-13T13:37:44Z
base: f5285acfe1e19e98010484a3670fa57165531ab3
metadata: /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T//glm-lane-501/karda-p0-ref-repair-2-20260813-203744/karda-p0-ref-repair-2.meta.env
complete log: /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T//glm-lane-501/karda-p0-ref-repair-2-20260813-203744/karda-p0-ref-repair-2.log
dispatcher stdout: /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T//glm-lane-501/karda-p0-ref-repair-2-20260813-203744/dispatcher.stdout.log
pre-dispatch record: /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T//glm-lane-501/karda-p0-ref-repair-2-20260813-203744/manager-pre-dispatch.txt
manager dispatch record: /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T//glm-lane-501/karda-p0-ref-repair-2-20260813-203744/manager-dispatch-exit.txt (not completed because the stalled child was stopped before the wrapper could write it)
review-prep: /tmp/karda-p0-ref-repair2-manager-20260813/glm-review-prep.md
review-prep stdout: /tmp/karda-p0-ref-repair2-manager-20260813/glm-review-prep.stdout.log
focused/full gate logs: /tmp/karda-p0-ref-repair2-manager-20260813/
```

The GLM host remained idle with zero-byte output for about ten minutes. The
manager stopped that one stalled process lineage with SIGTERM under the
bounded-attempt safeguard. The lineage was then absent. The complete GLM log
contains exactly:

```text
Error: Turn was cancelled. (traceId: 4817da78-e6c7-422b-9c9e-32df69f541d6)
```

The metadata contains `BASE_TIP=f5285acf` and no `EXIT` or `END_TIP`. Thus no
real GLM child exit code was recorded; the GLM response was cancellation, not
successful completion. No repair commit was created.

## Independent commands

All commands were run after the GLM process lineage was gone.

| Command | Exit | Result |
|---|---:|---|
| `timeout 300 nix develop -c dune exec test/karda/test_reference.exe` (run 1) | 0 | 45/45, OK |
| `timeout 300 nix develop -c dune exec test/karda/test_reference.exe` (run 2) | 0 | 45/45, OK |
| `timeout 1200 nix develop -c make test-karda` (run 1) | 0 | all Karda suites OK |
| `timeout 1200 nix develop -c make test-karda` (run 2) | 0 | all Karda suites OK |
| `git diff --check b7b33059a192420dd05b55c935750df7d4ec62cc..HEAD` | 0 | clean |
| `glm-review-prep.sh ...` | 0 | dossier written; its embedded historical test command failed with exit 2 because `digestif` was unavailable in that subprocess; the independent required reruns above passed |

The focused and full suites are baseline passes. They do not establish the
repair because the candidate tip did not change and the required tests are
still semantically weak in the reviewed diff.

## Diff and acceptance review

Candidate range `BASE..TIP` contains exactly these two paths:

```text
src/karda/reference.ml
test/karda/test_reference.ml
```

The range contains exactly the existing commits:

```text
f5285acfe1e19e98010484a3670fa57165531ab3 test(karda): cover K-P0-REF reference evaluation matrix
b502a6d269595b76d651db75a82ed8c5e569b8f9 feat(karda): dependency-directed reference evaluation
```

There is no new repair commit, so the required changed TIP and implementation
commit for repair 2 are absent. The full diff was inspected. The first exact
blocker is:

```text
src/karda/reference.ml:568-569
  eval left environment cardinalities,
  eval right environment cardinalities
```

The right operand of scalar `Checked_equality_each` receives the incoming
cardinality state instead of the state returned by the left operand. The same
unrepaired pattern remains at:

```text
src/karda/reference.ml:581-582   shaped-array Checked_equality_each
src/karda/reference.ml:658-659   scalar Checked_equality
src/karda/reference.ml:669-670   Checked_mask_where
src/karda/reference.ml:926-927   shaped-array Checked_membership
```

This audit covers all same-state eager pairs found in the evaluator. The
`Checked_greater_equal` branch at lines 840-843/874 already threads `cards`,
but the four required missed forms and the additional shaped equality branch
do not.

The second exact blocker is the Domain assertion in
`test/karda/test_reference.ml:1155-1164`. Every `Accepted` result returns
`Ok (i, true)`, even for an odd-index reject domain. The join only asserts
`ok`, so an unexpected Accepted decision is accepted by the test. The repair
order required exact expected decisions for every Domain result.

The candidate therefore does not satisfy the repair order's cardinality
controls, exact Domain decision assertion, new repair commit, or changed-TIP
requirements. The earlier fresh review's forward-reference, source-order,
terminal-require, memo, cycle, and external-lookup findings remain accepted
within the candidate boundary, but they do not overcome these blockers.

## Hygiene and residual dirt

`git status --porcelain=v1` has no tracked modifications. The complete
untracked status is manager evidence only:

```text
?? .glm-wo/WO-K-P0-REF-REPAIR-1.md
?? .glm-wo/WO-K-P0-REF-REPAIR-2.md
?? .glm-wo/WO-K-P0-REF.md
?? .luna-wo/K-P0-REF-FRESH-REVIEW-20260813.md
?? .luna-wo/K-P0-REF-FRESH-REVIEWER.md
?? .luna-wo/K-P0-REF-MANAGER.md
?? .luna-wo/K-P0-REF-REPAIR2-MANAGER-PROMPT.md
?? .luna-wo/K-P0-REF-snapshot.md
?? .luna-wo/WO-K-P0-REF-REPAIR-1.md
?? .luna-wo/K-P0-REF-REPAIR-2-MANAGER.md
```

No frontend path was edited by the manager. Candidate ACL paths are exactly
the two allowed paths above. Candidate commit messages contain no
`Co-authored-by`, `Generated-by`, `Assisted-by`, or analogous attribution
trailers. Nothing was merged or pushed.

## Claim boundary

This review establishes only that the pre-repair candidate remains at
`f5285acfe`, its existing tests pass twice, and the final permitted GLM repair
did not complete. It does not claim K-P0-REF repair 2, full Karda P0, S-02, K2,
sample parity, or any programme completion. The precise outcome is
`DEFERRED`: no further repair dispatch is authorized in this manager turn.

VERDICT: DEFERRED
LANE: karda-p0-ref
BASE: b7b33059a192420dd05b55c935750df7d4ec62cc
TIP: f5285acfe1e19e98010484a3670fa57165531ab3
TESTS: focused twice exit 0 (45/45 each); make test-karda twice exit 0; diff check exit 0
COMMITS: none for repair 2; preserved existing b502a6d2 and f5285acf
RESIDUALS: cardinality threading holes; weak Domain decision assertion; no GLM EXIT/END_TIP; no repair commit
NO-PUSH: confirmed; no merge or push performed
