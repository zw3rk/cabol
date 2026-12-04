# VERDICT: REQUEST CHANGES

Reviewed exact state:

- Base: `9b5ecf7cd38f5a9af584f851b0bd7dd0c2b64f2d`
- Rejected head: `3df02fb8f89040f996cb122c429efccfe65ce731`
- Candidate head: `b040d07b9b9bbb1e79fcee407cf0ad5830933a44`
- Full series: 29 commits
- Repair series: 10 commits
- Merge base matches the stated base; rejected head is an ancestor of the candidate.

## Findings

### 1. High — stale recovery can retire a successor lock generation

[fe-task-guard.sh:285](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/lode/language-family/m3/scripts/fe-task-guard.sh:285) retires a lock by validating the directory contents and then moving the lock pathname. It does not receive or atomically validate the expected token. [recover_existing_lock at line 305](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/lode/language-family/m3/scripts/fe-task-guard.sh:305) reads a format-3 token, but line 376 calls `retire_writer_lock` without it.

Executable interleaving:

```text
R1 verifies dead lock generation A, then pauses before mv
R2 recovers and removes A
new guard creates live generation B and starts its writer
R1 resumes: mv "$lock" "$tomb" moves and deletes B
another guard can now acquire while B's writer remains
```

A `PATH` shim that pauses R1’s `mv "$writer_lock_path" "$tomb"` makes this deterministic. The current tests cover delayed children and stale recovery individually, but not two recovery owners racing a successor generation.

This does not meet the generation-bound one-writer requirement.

### 2. High — normal synchronous dispatch intentionally returns before owned descendants and the lock drain

When the direct writer exits but an ordinary descendant remains, [fe-task-guard.sh:779](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/lode/language-family/m3/scripts/fe-task-guard.sh:779) sends `detach`, sets `writer_child_detached=1`, and returns the writer status at line 785. Cleanup then deliberately does not retire the lock at lines 569–572.

The behavior is explicitly tested in [test_glm_lane_dispatch.sh:148](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/scripts/test/family/test_glm_lane_dispatch.sh:148):

```bash
timeout 420 bash scripts/test/family/test_glm_lane_dispatch.sh
```

Its orphan case expects the first synchronous dispatch to return while:

```bash
kill -0 "$orphan_pid"       # descendant remains alive
test -d "$writer_lock"      # lock remains
```

The documentation confirms this behavior at [README.md:81](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/lode/language-family/m3/scripts/README.md:81). It preserves fail-closed exclusion, but it violates the requested rule that normal parent return must drain all owned workers and locks.

### 3. High — the repaired scanner still false-greens executable bypasses

[shell_segments](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/scripts/test/family/check_glm_dispatch_docs.py:42) parses only one shell layer. [scan_shell_block at line 103](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/scripts/test/family/check_glm_dispatch_docs.py:103) then recognizes only exact top-level command tokens.

Direct `scan_text` probes returned `[]`—accepted—for:

```bash
bash -c './glm-dispatch.sh --sync --task t --branch b --base x --controller-root c'
```

```bash
eval './glm-dispatch.sh --sync --task t --branch b --base x --controller-root c'
```

A matching wait need not execute:

```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \
  --task t --branch b --base x --controller-root c
true || glm_bounded_wait
```

A function definition is also mistaken for a wait call:

```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \
  --task t --branch b --base x --controller-root c
glm_bounded_wait() { :; }
```

This is partly a regression: the rejected scanner rejected the `bash -c` direct dispatch, while the candidate accepts it.

### 4. High — installer path handling permits escaped publication and leaves an invalid target on failure

The installer derives paths without canonicalization at [install-reviewed-skill.sh:6](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/.grok/skills/glm-lane/scripts/install-reviewed-skill.sh:6), follows an existing `.glm-lane.versions` symlink at lines 170–173, and creates a symlink from the unnormalized version string at [line 184](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/.grok/skills/glm-lane/scripts/install-reviewed-skill.sh:184).

Scratch probes produced:

```text
relative_exit=1
installed skill verification failed: client/glm-lane
relative_target_link=client/.glm-lane.versions/glm-lane....
relative_target_valid=no
```

Thus a reported failure leaves the public target as a dangling symlink.

With `.glm-lane.versions` pre-created as a symlink outside the target parent:

```text
versions_symlink_exit=0
target_real=.../escaped-versions/glm-lane....
escaped_entries=1
```

The installer reported success and published outside its intended version root.

The stale install-lock retirement at lines 69–74 also moves the pathname after a non-atomic stale-owner check, so two stale-lock contenders can retire a newly acquired install lock by the same successor-generation race described above.

## Baseline comparison

The candidate fixes the three exact R8 findings in their tested forms:

- Comments, echoed waits, semicolon-separated flags, and historical preamble masking are now rejected.
- Established four-lane managers now synchronously wait during HUP, INT, and TERM handling.
- The installer now has serialization, version staging, atomic path exchange, rollback tests, and a publication-window test.

However:

- `bash -c` changed from rejected at `3df02fb` to accepted at `b040d07`.
- Normal orphan-descendant return remains intentionally non-draining.
- Recovery retirement remains pathname-bound rather than generation-bound.
- The new version-symlink installer introduces relative-path failure residue and accepts symlinked publication roots.

## ACL and API comparison

- Controller ACL: compliant. No changes under any `src/{pascard,adabasic,karda,cardalog}`, corresponding tests, or examples.
- Compiler/public OCaml API: unchanged. No `src/`, `.ml`, or `.mli` changes.
- Tool API changes from base:
  - Shared four-lane setup became exact single-task worktree setup.
  - `glm-dispatch.sh` now requires task, branch, base, controller root, and synchronous guarded execution.
  - New `fe-task-guard.sh` `check`, `run`, and `recover` interfaces.
  - New bounded four-lane owner and reviewed-skill installer.
  - New Make targets for scanner, launcher, installer, installed client, and isolation.
- Executable-route inventory contains no active shared-lane identity or unguarded production ZCode route.
- Legacy `family/*-dev` worktrees remain registered, but the candidate retires their active launcher routes.

## Commits and TDD

Initial 19 commits through the rejected head:

```text
88092d3 9cfbf7a 7136313 6c6fe5d 0842eee bcc73c0 56dccb6
31d1b8e cbfa4fb c82219b 3091971 69102a9 6c245c0 6b0add0
29d7c73 f6b91ab d3dd7ff 06809d4 3df02fb
```

Repair commits:

```text
968ac3f test: expose R8 transaction gaps
65fb877 fix: parse documented commands
cabcca2 fix: drain signalled launchers
8eb6ce9 test: require serialized installs
e401948 fix: atomic installer
297d353 test: expose install-lock publication race
d2e42e1 fix: protect publication window
cb9654b fix: acquisition signal race
5c12d10 test: expose dead acquisition-lock residue
b040d07 fix: retire timed-out acquisition locks
```

The repair has clear test/fix sequencing for the reported cases. The missing counterexamples show that the coverage is still incomplete.

## Commands, exits, and counts

| Command | Result |
|---|---:|
| Coverage self-test script | exit 0 |
| Coverage unit suite | exit 0, 44/44 |
| `make test-glm-dispatch-docs` | exit 0, 17/17 plus repository census |
| `make test-glm-installer` | exit 0 |
| Canary environment gate | exit 0 |
| Diagnostic protocol gate | exit 0 |
| `git diff --check base..head` | exit 0 |
| Bash 5.3 syntax | 24/24 |
| macOS Bash 3.2 syntax | 24/24 |
| Installed/reviewed tree `diff -qr` | exit 0, 10/10 files |
| Prohibited-trailer search | no matches |
| Aggregate direct Make gate | exit 2 after 44/44 and 17/17; lifecycle step could not use `ps` |
| `nix develop` aggregate | exit 1; sandbox denied Nix fetcher-cache lock |
| Launcher/installed-client lifecycle gates | environment-blocked: sandbox denied `/bin/ps` |
| Bounded FE isolation attempt | exit 124; identity tests could not use `/bin/ps`; cleanup completed |

The sandbox restrictions prevent an independent rerun of the full process-group matrix. They are not the basis for the verdict; the approval blockers above were reproduced or established directly.

## Diff, status, and residue

- Full diff: 104 files, `+4383/-704`.
- `git diff --check`: pass.
- Worktree: clean at exact candidate head.
- Installed skill: byte-for-byte equal to the reviewed tree.
- No test scratch directories remain.
- No repository writer lock or installed-skill lock remains.
- No prohibited attribution trailer.
- No edit, commit, or push was performed during review.
- Process-wide residue inspection was unavailable because this sandbox denies `ps`; all attributable PID/scratch/lock evidence was clean.

## Blockers

1. Make stale recovery retirement conditional on the exact lock generation and safe against concurrent recoverers/successors.
2. Drain or terminate ordinary descendants and retire their lock before normal synchronous parent return.
3. Fail closed on nested shell execution and non-executing/conditional wait constructs.
4. Canonicalize or reject relative targets, reject symlinked installer control paths, and remove or restore the public target on every reported failure.

OX-C03 is not genuinely complete at `b040d07b9b9bbb1e79fcee407cf0ad5830933a44`.
