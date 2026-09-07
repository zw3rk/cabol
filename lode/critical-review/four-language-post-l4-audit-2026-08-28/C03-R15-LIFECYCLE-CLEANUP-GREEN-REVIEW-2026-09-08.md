# C03 R15 lifecycle cleanup — GREEN review — 2026-09-08

## Verdict

**PASS for the bounded R14 HIGH-1 lifecycle repair at exact head `5740e3a145d130177654bb39ffe5841c52bc4a91`.**

The four named lifecycle tests no longer contain the numeric PID `57540` exemption. Cleanup signals only process groups whose leader or registered member still matches the captured PID, PGID, and start identity. It drains and verifies those groups before it removes the test workdir. A stale or reused identity is not signalled; cleanup fails and preserves the workdir instead.

A separate pre-existing system orphan remains outside this candidate's generation records. See “External residue” below. I did not signal it.

## Scope and exact history

Worktree: `/Users/angerman/Projects/zw3rk/cabol-c03-r15-20260908`

Branch: `controller/c03-r15-20260908`

Requested base: `da436a3d6038de84f1d98a9cb3c2c07df9c06b91`

Root-owned scanner commits already present before lifecycle work:

- `ba2af694b` — scanner RED
- `6118c235b` — scanner GREEN

Lifecycle commits:

- `ec405861c994761f94fac5c38f83f0d7cb3c5543` — `test(family): expose lifecycle cleanup ownership gap`
- `5740e3a145d130177654bb39ffe5841c52bc4a91` — `fix(family): drain owned lifecycle test groups`

Minimal lifecycle replay from a tree that already has `6118c235b` is:

```text
6118c235b..5740e3a14
```

The two lifecycle commits have no semantic dependency on the scanner changes. They can also be cherry-picked explicitly in order as `ec405861c` then `5740e3a14` onto a compatible C03 R14 tree.

Changed lifecycle paths:

```text
A  scripts/test/family/glm_test_process_cleanup.sh
M  scripts/test/family/test_glm_four_launchers.sh
M  scripts/test/family/test_glm_lane_dispatch.sh
M  scripts/test/family/test_glm_lane_installed_client.sh
M  scripts/test/family/test_glm_lane_installer.sh
A  scripts/test/family/test_glm_test_process_cleanup.sh
```

No frontend, scanner, installed-skill, public API, or controller integration path was changed by these two commits.

## RED and ownership proofs

RED command:

```text
/bin/bash scripts/test/family/test_glm_test_process_cleanup.sh
```

Result at `ec405861c`: exit 1.

Diagnostic:

```text
missing cleanup helper: /Users/angerman/Projects/zw3rk/cabol-c03-r15-20260908/scripts/test/family/glm_test_process_cleanup.sh
```

Log: `/private/tmp/c03-cleanup-red.log`

The GREEN regression creates two dedicated process groups that run the same mock executable:

1. The owned group contains a parent and descendant. Cleanup must deliver TERM while the owned release marker still exists and then prove that no live non-zombie group member remains.
2. The unrelated group is not registered. It must remain alive and must not observe TERM.
3. The identity-reuse probe presents the unrelated live PID/PGID with deliberately stale start identities. Cleanup must return 1, emit `refusing to signal process group without matching generation identity`, and leave that process alive.

Both shell versions pass the three assertions:

```text
timeout --kill-after=5s 20s /bin/bash scripts/test/family/test_glm_test_process_cleanup.sh
# exit 0; GLM test process cleanup: PASS

timeout --kill-after=5s 20s bash scripts/test/family/test_glm_test_process_cleanup.sh
# exit 0; GLM test process cleanup: PASS
```

Logs and SHA-256:

```text
/private/tmp/c03-cleanup-bash3-r2.log
2547b6a98568c0051dd9f7deb358e10cd707ef2b06ce4349aa98d9bda2c9d2b8

/private/tmp/c03-cleanup-bash5-r2.log
065d883b03d8f6e316c27c9a6b41025a69fe79d1e8f9731a8ce136111ae14faa
```

## Cleanup implementation review

`glm_test_cleanup_register_pid` rejects invalid PIDs, the test shell's own group, and late registration without a live group leader. At registration it records:

- the passed process PID and start identity;
- its PGID;
- the dedicated group leader identity, where leader PID equals PGID.

Before TERM and KILL, `glm_test_cleanup_group_is_owned` requires either the leader or the registered member to retain its exact start identity and PGID. It does not accept command-text matching, numeric exceptions, a guessed PID, or “the PGID is live” as ownership proof.

`glm_test_cleanup_drain` sends TERM, waits for non-zombie members, sends KILL only to a still-proven owned group, waits again, reaps only drained children, and returns nonzero for any remaining group. Each lifecycle trap removes its workdir only after this returns zero. A live unregistered PID from a stale pidfile causes a failure and preservation, not an unsafe kill.

The installer launches every background transaction in a dedicated registered group. It registers the stale-R1 paused `mv` child as soon as its PID marker appears. Therefore a failure after the deterministic pause has both the group leader identity and the mutation-child identity available before workdir deletion.

The four-launcher test registers each launcher group and each stubborn writer generation while the group leader is live. The dispatch and installed-client tests register bounded groups and stubborn writer groups while live. Final pidfile assertions reject residue after draining.

## Focused lifecycle gates

All final runs used the exact GREEN tree and a wall-clock timeout.

| Gate | Bash 3.2 | Bash 5.2 |
|---|---:|---:|
| ownership positive/negative/reuse | PASS, exit 0 | PASS, exit 0 |
| installer transaction | PASS, exit 0 | PASS, exit 0 |
| lane dispatch | PASS, exit 0 | PASS, exit 0 |
| installed client, repository skill seam | PASS, exit 0 | PASS, exit 0 |
| four-lane launchers | PASS, exit 0 | PASS, exit 0 |

Commands:

```text
timeout --kill-after=5s 90s /bin/bash scripts/test/family/test_glm_lane_installer.sh
timeout --kill-after=5s 90s bash scripts/test/family/test_glm_lane_installer.sh

timeout --kill-after=5s 120s /bin/bash scripts/test/family/test_glm_lane_dispatch.sh
timeout --kill-after=5s 120s bash scripts/test/family/test_glm_lane_dispatch.sh

GLM_LANE_INSTALLED_DIR=$PWD/.grok/skills/glm-lane timeout --kill-after=5s 60s /bin/bash scripts/test/family/test_glm_lane_installed_client.sh
GLM_LANE_INSTALLED_DIR=$PWD/.grok/skills/glm-lane timeout --kill-after=5s 60s bash scripts/test/family/test_glm_lane_installed_client.sh

timeout --kill-after=10s 240s /bin/bash scripts/test/family/test_glm_four_launchers.sh
timeout --kill-after=10s 240s bash scripts/test/family/test_glm_four_launchers.sh
```

Final gate logs and SHA-256:

```text
/private/tmp/c03-installer-bash3-r2.log
7566c0db2f90c46d3fea960b793d1c044b398c41d33e1b86653a62fc43567e4d
/private/tmp/c03-installer-bash5-r2.log
7566c0db2f90c46d3fea960b793d1c044b398c41d33e1b86653a62fc43567e4d

/private/tmp/c03-dispatch-bash3-r2.log
65c118e7c9af39e698f8a03fcbc66505ee1175e47baa6801db118368e2daf492
/private/tmp/c03-dispatch-bash5-r2.log
8c4d89c50ee5dd68ec7aa23bf7f1b31a5ce48497b2a9f59125a459bb083325af

/private/tmp/c03-installed-bash3-r2-green.log
296cf57ccd2e99e1058deb5ea6d38947abd48cbc510b88cef89faef03bdb13c4
/private/tmp/c03-installed-bash5-r2-green.log
919e267f94e1c96fa635634241c7fcbb95f882a7267bf845eee18b41487608d0

/private/tmp/c03-launchers-bash3-r2.log
a56b8db8ecb152d05bf29510dbe679402745b6f08e12f9ba058ed4306a1284f3
/private/tmp/c03-launchers-bash5-r2.log
a56b8db8ecb152d05bf29510dbe679402745b6f08e12f9ba058ed4306a1284f3
```

The installed-client gate used `GLM_LANE_INSTALLED_DIR=$PWD/.grok/skills/glm-lane` because this task prohibited installing or changing the external skill. This proves the repository client path. It does not claim that the external installed copy is synchronized.

## External residue

PID `57540` is absent.

A read-only final census found a different historical orphan:

```text
PID     31347
PPID    1
PGID    29976
START   Wed Sep 2 03:37:50 2026
ELAPSED 06-04:55:12 at census
STAT    S
COMMAND /bin/sh /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T//glm-lane-installer.cTMz5k/stale-r2-bin/cp -R /Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/.grok/skills/glm-lane /var/folders/pr/d_p9k5mj2ng95cw0z3b0ksy80000gn/T//glm-lane-installer.cTMz5k/stale-race/.glm-lane.versions/.install.XzfzMm/glm-lane
```

Its former workdir is absent. Its start date and command identify it as an old `cabol-ox-c03-isolation-r1` generation, not a process created by the 2026-09-08 R15 tests. The new helper did not register or signal it. I did not kill it. Operator-authorized cleanup remains external to this patch.

No live process from an R15 temporary directory remained in the final process census, and no R15 lifecycle temporary directory remained under the active temporary root.

## Static and repository checks

```text
/bin/bash -n <all six changed shell files>  # PASS
bash -n <all six changed shell files>       # PASS
git diff --check da436a3d..5740e3a14       # PASS
rg -n '57540' <four lifecycle scripts>      # no matches
git status --porcelain=v1                   # empty
```

Final head remained `5740e3a145d130177654bb39ffe5841c52bc4a91`. No push occurred.
