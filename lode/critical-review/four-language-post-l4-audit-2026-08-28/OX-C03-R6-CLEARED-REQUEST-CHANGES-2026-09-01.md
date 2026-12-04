# REQUEST CHANGES

Reviewed exact range:

- Base: `9b5ecf7cd38f5a9af584f851b0bd7dd0c2b64f2d`
- Head: `f6b91ab4e34465a475ad9694f6e6efa95c75f26e`
- Branch: `controller/ox-c03-isolation-r1`
- Commits: 16
- Worktree: clean

## Findings

1. Critical — the active installed `glm-lane` skill still bypasses C03.

   The repository skill defaults to the installed tree:

   - `.grok/skills/glm-lane/SKILL.md:31`
   - `.grok/skills/glm-lane/SKILL.md:78`
   - `.grok/skills/glm-lane/SKILL.md:136`
   - `.grok/skills/glm-lane/SKILL.md:251`

   But `/Users/angerman/.grok/skills/glm-lane` is a separate, stale copy:

   - Repo `SKILL.md`: SHA-256 `28a794540b2c14896f3d8fbed63b1cd8a8dde936a68207d1164dec1d29c904ca`
   - Installed `SKILL.md`: SHA-256 `ea45f385568011cd3ef60bbab89014e2c0c79a1c2a7f60ead73e52cd81c332db`
   - Repo dispatcher: `969ffe82904389d5a81c76cc5862e2060486bc3b71d78a05ae5816ec1acb0f47`
   - Installed dispatcher: `a9c1491f5b6990356a0ab71962f6c246b1d0564fad9ccf0bd98ae7702eec02e0`
   - Installed tree has no `glm-bounded-sync.sh`.

   Installed `glm-dispatch.sh` still:

   - accepts no task/branch/base/controller identity;
   - copies the WO into `.glm-wo` at lines 57–69;
   - directly runs ZCode without the guard at lines 85–100;
   - supports unsafe asynchronous dispatch at lines 114–119.

   Installed `SKILL.md` documents those unsafe routes at lines 130, 142, and 233.

2. High — the documentation census is false green.

   Two active instructions still invoke `glm-dispatch.sh --sync` directly, without `glm_bounded_start` or `glm_bounded_wait`:

   - `CLAUDE.md:35-40`
   - `lode/language-family/GOAL-LANGUAGES-AMBITIOUS.md:132-137`

   The current gate misses them because:

   - `test_fe_worktree_isolation.sh:942` recognizes only column-zero fences. Both examples are indented CommonMark fences.
   - `test_fe_worktree_isolation.sh:963-966` scans only `lode` and `.grok`, so it never examines root `CLAUDE.md`.
   - It checks only that the dispatch logical command contains `glm_bounded_start`. It does not require a matching `glm_bounded_wait`.
   - Required identity flags are checked at block level, not on the dispatch command itself.

   Evidence:

   - Existing isolation test: `PASS`
   - Read-only robust census over all live Markdown:
     - `CLAUDE.md:36: direct dispatch lacks glm_bounded_start`
     - `lode/language-family/GOAL-LANGUAGES-AMBITIOUS.md:133: direct dispatch lacks glm_bounded_start`

3. High — the promoted four-lane launchers remain unbounded.

   These scripts start raw guarded ZCode writers in background subshells, return without a bounded owner/wait, and have no wall-clock limit:

   - `dispatch-four-glm.sh:55-67`
   - `dispatch-four-glm-short.sh:37-52`
   - `dispatch-programme-glm.sh:42-55`

   `CLAUDE.md:42-44` actively recommends `dispatch-four-glm.sh`.

   The guard prevents a second writer, but a hung writer can retain the lock indefinitely. This does not meet the stated bounded-dispatch rule. For concurrency, each lane needs its own subshell that sources `glm-bounded-sync.sh`, calls one `glm_bounded_start`, and calls the matching `glm_bounded_wait`. The parent must aggregate and wait for those manager processes.

## Required repair checklist

1. Create a red documentation-census boundary with synthetic fixtures:

   - active indented fenced direct dispatch: reject;
   - active bounded start without wait: reject;
   - complete start plus matching wait: accept;
   - exact identity flags must belong to the same logical dispatch command;
   - classified historical direct dispatch: accept;
   - root `CLAUDE.md` must be in the live inventory.

2. Make the scanner cover:

   - all live tracked Markdown, including repository-root files;
   - CommonMark fences with 0–3 leading spaces;
   - backtick and tilde shell fences;
   - command-level `--task`, `--branch`, `--base`, and `--controller-root`;
   - one matching `glm_bounded_wait` for each start, before another start or block end;
   - explicit historical classification without masking active sections.

3. Fix both missed active examples:

   - source `glm-bounded-sync.sh`;
   - call `glm_bounded_start`;
   - call `glm_bounded_wait` in the same shell;
   - handle its exit status.

4. Repair or retire the three concurrent launchers:

   - use the guarded repo dispatcher;
   - one bounded owner and matching wait per lane;
   - aggregate lane results;
   - add stubborn-child timeout and no-residue tests.

5. Close the installed-client boundary:

   - choose one authoritative skill path;
   - synchronize/install the reviewed skill into `~/.grok/skills/glm-lane`, or stop active instructions from resolving there;
   - verify installed skill/scripts match the reviewed implementation;
   - run an installed-path mock dispatch proving exact identity, guard use, bounded timeout, wait, and no WO copy.

6. Run a fresh cleared review after all repairs and installed-client evidence are complete.

## Passing evidence

The core format-3 guard implementation itself passed the requested tests:

- `test_glm_lane_dispatch.sh`: PASS twice
- Family coverage self-tests: 44/44 PASS
- Canary environment regression: PASS
- Family diagnostic protocol: PASS
- FE isolation under Nix Bash 5.2: PASS
- FE isolation through actual `/bin/bash` 3.2.57: PASS
- SIGKILL/FIFO orphan-supervisor regression: PASS
- Exact task worktree, generation, owner/child identity, PGID, recovery, signals, and lock cleanup cases: PASS
- `git diff --check`: PASS
- Bash 3 and Bash 5 syntax: PASS
- Candidate worktree writer lock: absent
- Candidate test-process residue: none
- Protected unrelated PID `57540`: observed and untouched
- FE ACL diff: 0 paths
- Compiler/public API diff: 0 paths
- Attribution trailers: none

The commit structure is coherent and mostly follows red/green boundaries. The remaining blockers are active execution-path and census defects, not failures in the tested format-3 guard.
