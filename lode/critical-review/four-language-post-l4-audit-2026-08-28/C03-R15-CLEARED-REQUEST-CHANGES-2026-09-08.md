# REQUEST CHANGES — OX-C03 R15 cleared review — 2026-09-08

## Exact review scope

- Candidate worktree: `/Users/angerman/Projects/zw3rk/cabol-c03-r15-20260908`
- Candidate head: `5740e3a145d130177654bb39ffe5841c52bc4a91`
- Required merge base: `9b5ecf7cd38f5a9af584f851b0bd7dd0c2b64f2d`
- Observed merge base: exact required base
- Full candidate range: 41 commits, 107 files, `+5836/-707`
- R15 scanner RED/GREEN: `ba2af694b9fa321c442033924750393cf2f9c2b2` / `6118c235bee4ad89590b03dc1bc6041cd2dc6dbc`
- R15 lifecycle RED/GREEN: `ec405861c994761f94fac5c38f83f0d7cb3c5543` / `5740e3a145d130177654bb39ffe5841c52bc4a91`
- Prior R14 rejected head: `da436a3d6038de84f1d98a9cb3c2c07df9c06b91`

The exact candidate is not approved for integration.

## Findings

### 1. HIGH — static executable parameter expansions still bypass the dispatch scanner

The R15 scanner fix resolves only exact `$name` and `${name}` words. Its
`VARIABLE_REFERENCE` expression does not recognize shell parameter operators.
Therefore a known static dispatch path remains executable without
`glm_bounded_start` while the scanner returns no finding.

Fresh `scan_text` probes against the exact candidate produced:

```text
plain-dollar      REJECT
braced            REJECT
required-value    ACCEPT
default-value     ACCEPT
alternate-value   ACCEPT
```

The accepted executable examples were:

```bash
dispatcher=./glm-dispatch.sh
"${dispatcher:?must-set}" --lane pascard --task x --cwd /tmp/x \
  --branch family/pascard-x \
  --base 0123456789012345678901234567890123456789 \
  --controller-root /tmp/c --wo x.md --sync
```

```bash
dispatcher=./glm-dispatch.sh
"${dispatcher:-./glm-dispatch.sh}" --lane pascard --task x --cwd /tmp/x \
  --branch family/pascard-x \
  --base 0123456789012345678901234567890123456789 \
  --controller-root /tmp/c --wo x.md --sync
```

```bash
dispatcher=./glm-dispatch.sh
"${dispatcher:+./glm-dispatch.sh}" --lane pascard --task x --cwd /tmp/x \
  --branch family/pascard-x \
  --base 0123456789012345678901234567890123456789 \
  --controller-root /tmp/c --wo x.md --sync
```

Independent `/bin/bash` commands confirmed that all three parameter forms
execute the selected command when the variable has the shown nonempty value.
This is the same static executable-position class rejected in R14. The repair
does not yet establish fail-closed scanning for that class.

Required correction: conservatively evaluate known literal parameter
expansions in executable position, including the `?`, `-`, and `+` operators
with and without `:`, and add direct-dispatch, bounded-dispatch, and harmless
reference controls.

### 2. HIGH — the authoritative WORK ORDER template contradicts the new dispatch law

`.grok/skills/glm-lane/SKILL.md` requires every manager to read and use
`references/work-order-template.md`. The candidate leaves that template
unchanged. It still contains:

```text
Branch: <family/*-dev>
Base tip (optional): <short sha>
```

The same candidate declares shared `family/<lane>-dev` branches retired and
requires `family/<lane>-<task>`, a controller root, and an exact 40-hex base.
The dispatcher enforces those identities. Thus the authoritative workflow
directs a manager to create a WORK ORDER with a banned branch and insufficient,
optional base identity. The 39-test scanner suite and repository census accept
the template because they do not check these semantic fields.

Required correction: make the template require an exact task-qualified cwd,
`family/<lane>-<task>`, exact 40-hex base, and controller root. Add a regression
that prevents the authoritative template from returning to shared-lane or
short/optional-base instructions.

## R14 lifecycle finding disposition

The lifecycle patch is a substantive repair. The four test harnesses no longer
contain the PID `57540` exception. The shared helper records the owned PID,
PGID, member start identity, and group-leader start identity; refuses the test
shell's own group; signals only a matching identity; drains non-zombie group
members before directory removal; and fails while preserving the workdir on
unverified live residue.

The dedicated positive, unrelated-generation, and stale-identity regression
passed under macOS Bash 3.2 and Bash 5.2. Installer, lane-dispatch, and
repository-client lifecycle gates also passed under both shells. No process
attributable to these review runs remained in the final read-only census.

One fresh four-launcher Bash 3.2 run exited 1 with an empty log. The same gate
had passed in the manager's prior Bash 3.2/Bash 5.2 runs. A subsequent wrapper
attempt did not preserve the inner exit code and is not counted as evidence.
I did not broaden or repeat lifecycle verification after that. The unexplained
fresh nonzero result prevents claiming that every independent lifecycle gate
was green in this review, although findings 1 and 2 already reject the
candidate.

## Commands and outcomes

| Command | Outcome |
|---|---|
| `git rev-parse HEAD` | exact `5740e3a145d130177654bb39ffe5841c52bc4a91` |
| `git merge-base 9b5ecf7cd... 5740e3a14...` | exact `9b5ecf7cd38f5a9af584f851b0bd7dd0c2b64f2d` |
| `git diff --check 9b5ecf7cd..5740e3a14` | PASS, exit 0 |
| scanner unit command below | PASS, 39/39 |
| scanner repository census below | PASS, exit 0 |
| fresh parameter-expansion `scan_text` matrix | three unsafe ACCEPT results |
| cleanup helper, `/bin/bash` 3.2 | PASS, exit 0 |
| cleanup helper, `bash` 5.2 | PASS, exit 0 |
| installer transaction, Bash 3.2 and 5.2 | PASS, exit 0 each |
| lane dispatch, Bash 3.2 and 5.2 | PASS, exit 0 each |
| installed-client repository seam, Bash 3.2 and 5.2 | PASS, exit 0 each |
| four-launcher matrix, Bash 3.2 | FAIL, exit 1, empty log |
| restricted frontend ACL search | PASS; no frontend package path changed |
| prohibited commit-trailer search | PASS; no match |
| final `git status --porcelain=v1` | empty |

Exact focused commands:

```text
PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60s \
  python3 -m unittest -q scripts/test/family/test_glm_dispatch_docs.py

PYTHONDONTWRITEBYTECODE=1 timeout --kill-after=5s 60s \
  python3 scripts/test/family/check_glm_dispatch_docs.py --repo .

timeout --kill-after=5s 30s /bin/bash \
  scripts/test/family/test_glm_test_process_cleanup.sh
timeout --kill-after=5s 30s bash \
  scripts/test/family/test_glm_test_process_cleanup.sh

timeout --kill-after=5s 120s /bin/bash \
  scripts/test/family/test_glm_lane_installer.sh
timeout --kill-after=5s 120s bash \
  scripts/test/family/test_glm_lane_installer.sh

timeout --kill-after=5s 180s /bin/bash \
  scripts/test/family/test_glm_lane_dispatch.sh
timeout --kill-after=5s 180s bash \
  scripts/test/family/test_glm_lane_dispatch.sh

GLM_LANE_INSTALLED_DIR=$PWD/.grok/skills/glm-lane \
  timeout --kill-after=5s 90s /bin/bash \
  scripts/test/family/test_glm_lane_installed_client.sh
GLM_LANE_INSTALLED_DIR=$PWD/.grok/skills/glm-lane \
  timeout --kill-after=5s 90s bash \
  scripts/test/family/test_glm_lane_installed_client.sh

timeout --kill-after=10s 300s /bin/bash \
  scripts/test/family/test_glm_four_launchers.sh
```

Logs are under:

```text
/private/tmp/cabol-completion-20260908/c03-r15-cleared-review-logs/
```

## Integration range and composition advice

A read-only three-way comparison used root `9afe6a345d2dc3d1d8c78a83767ed1688b8d63ed`,
candidate `5740e3a145d130177654bb39ffe5841c52bc4a91`, and their exact common base
`9b5ecf7cd38f5a9af584f851b0bd7dd0c2b64f2d`. The full C03 delivery is the
entire `9b5ecf7cd..5740e3a14` range. Integrating only the last four commits would
omit the controller, guard, installer, bounded launcher, documentation, and
test changes on which R15 depends.

The comparison found four manual composition conflicts: the Makefile `.PHONY`
union and three WORK ORDER identity headers. Current product and approval text
must remain, while C03's task-qualified cwd/branch identity is adopted. An
already newer task-qualified H12 identity must remain instead of adding a
duplicate header. All automatically merged controller scripts and documentation
still require post-merge scanner, isolation, receipt, and clean-tree gates.

Do not integrate the exact candidate into root while findings 1 and 2 remain.
After paired RED/GREEN repairs, merge the full candidate history through the
isolated composition, preserve the conflict decisions above, and review the
resulting exact composition head. Do not change the active root dispatcher
while the pre-existing PasCard GLM is still using it.

No production or test file, installed skill, process outside review-owned test
groups, branch, commit, or upstream state was changed by this review.
