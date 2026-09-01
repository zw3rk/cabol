# REQUEST CHANGES — OX-C03 R14

Review target: `/var/tmp/cabol-c03-r15-review-final.txt`  
Approval scope: exact head `da436a3d6038de84f1d98a9cb3c2c07df9c06b91` only.  
That head is not approved.

## Findings

1. **HIGH — lifecycle gates conceal a known live orphan and failure cleanup can create another.**

   The test cleanup explicitly excludes PID `57540` in:

   - [test_glm_lane_installer.sh:11](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/scripts/test/family/test_glm_lane_installer.sh:11)
   - [test_glm_four_launchers.sh:19](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/scripts/test/family/test_glm_four_launchers.sh:19)
   - [test_glm_lane_dispatch.sh:29](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/scripts/test/family/test_glm_lane_dispatch.sh:29)
   - `test_glm_lane_installed_client.sh:30`

   Final census confirmed that PID is still alive:

   ```text
   PID 57540  PPID 1  PGID 57526  elapsed 04-12:59:59
   bash .../mock_zcode_electron.sh ... --prompt stubborn probe
   ```

   It continued to spawn `sleep 1` children. Its associated temporary pathname was already removed, but the process retained the log descriptor.

   The installer test cleanup also kills only recorded top-level PIDs, immediately removes the work directory, and does not terminate or drain descendants. The deterministic RED run reproduced this: a paused mutation child survived cleanup and lost its release marker. I terminated only that review-created child and removed its review-created temporary directory. I did not touch PID `57540`.

   These exemptions let lifecycle gates pass while a known orphan remains. Therefore, the “no orphan/residue” requirement is not established.

2. **HIGH — scanner accepts a direct dispatch through a static executable variable.**

   At [check_glm_dispatch_docs.py:317](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/scripts/test/family/check_glm_dispatch_docs.py:317), the scanner does not apply its static-variable resolver to the executable token.

   This live probe was accepted:

   ```bash
   dispatcher=./glm-dispatch.sh
   "$dispatcher" --lane pascard --task x --cwd /tmp/x \
     --branch b --base c --controller-root /tmp/c --wo x.md --sync
   ```

   A literal executable after an environment assignment is correctly rejected, and a harmless assignment plus `printf` is correctly accepted. However, the accepted variable form is an equivalent unbounded direct dispatch and violates fail-closed scanning.

## Reviewed history

Base:

```text
d6e93751b50b5cc21affb8f90d567ac831934b7e
```

Candidate:

```text
da436a3d6038de84f1d98a9cb3c2c07df9c06b91
```

Candidate commits:

```text
1fa1f9b1f53afe1ee01566bca729dce4bbc7a038  test(family): expose C03 R13 serialization gaps
37f95de3e3502d981d34d16e49b0483c5a0c731a  fix(family): serialize C03 install recovery
93a030a06a752126108db620d84fb3ac99c351ef  fix(family): stabilize C03 lifecycle gates
da436a3d6038de84f1d98a9cb3c2c07df9c06b91  test(family): make receipt API gate self-contained
```

The merge base is the exact requested base. The range contains four commits and ten changed paths, totaling `+340/-69`.

## Deterministic RED differential

I archived and tested the RED commit `1fa1f9b1...` outside the repository.

Scanner RED:

```text
exit 1
36 tests
6 expected failures
```

The six failures were:

- operator-newline `||`
- operator-newline `&&`
- `bash -O ... -c`
- `bash --rcfile ... -c`
- indented CommonMark heredoc
- harmless assignment plus `printf` false positive

Installer RED:

```text
exit 1
R1 claimed live successor generation B after validating A
R1 hid live successor generation B after validating A
R1 changed live successor generation B after validating A
```

All six specified scanner cases and the A→B race are green at the candidate head.

## Lock and A→B race assessment

The installer source fix is sound for the reviewed race:

- Shared inspection and mutation occur under a process-scoped OS lock on descriptor 9.
- The guard is acquired before shared install-lock, target, or generation inspection.
- There is no check-then-rename window between cooperating installers.
- The persistent guard is never stale-recovered, renamed, or removed.
- Symlinks are rejected before and after opening the guard.
- Bash 3.2 syntax is valid.
- This macOS host has no `flock`; the tests exercised the real BSD `/usr/bin/lockf` descriptor fallback.

Independent crash-release proof:

```text
holder_exit=137
contended_exit=75
child_retained=yes
final_acquire=yes
```

After the parent was killed, a child retaining descriptor 9 continued to hold the lock. A contender failed while the child lived. The lock released automatically when that child exited.

Additional failure-mode probes passed:

```text
no lock utility: exit 2, target unchanged, no shared install lock
failing flock: exit 1, target unchanged, fail closed
```

The exact stale R1 race did not claim, move, remove, hide, or alter live generation B at head.

## Scanner grammar assessment

Required R14 cases:

```text
operator-newline OR             REJECT
operator-newline AND            REJECT
bash -O ... -c                  REJECT
bash --rcfile ... -c            REJECT
indented heredoc dispatch       REJECT
assignment + literal dispatch   REJECT
assignment + printf reference   ACCEPT
```

Scanner unit tests passed `36/36`; repository census passed over 527 tracked Markdown files.

The static-variable executable bypass in finding 2 remains release-blocking.

## Lifecycle and receipt assessment

The lifecycle implementation is a real process-group drain fix, not only timeout inflation. It keeps a generation anchor, waits for non-zombie group members to drain, and reaps only afterward. Repeated Bash 5 and Bash 3 positive tests were stable.

I cannot certify the overall no-orphan property because the test harness hides PID `57540` and has incomplete failure cleanup.

The receipt API change is self-contained:

- It explicitly builds the test-only seam.
- Testable artifacts remain excluded from installation.
- The fresh-prefix `lib/stublibs` path provides the C stub.
- Poison-path checks prove the intended family package was selected.
- No public OCaml API or package stanza changed.
- No external-client failure was masked in the exercised path.

Receipt result included:

```text
poison-selected=1
poison-common-resolvable=1
poison-family-status=41
```

## Gate results

| Gate | Result |
|---|---|
| Scanner unit tests and census | PASS |
| Installer, Bash 5, two runs | PASS |
| Installer, Bash 3.2, two runs | PASS |
| Four-launcher, Bash 5 | PASS twice |
| Four-launcher, Bash 3.2 | PASS twice |
| Lane dispatch, Bash 5 | PASS twice |
| Lane dispatch, Bash 3.2 | PASS twice |
| FE isolation, Bash 5 | PASS twice |
| FE isolation, Bash 3.2 | PASS twice |
| `timeout 1200 make test-family-contract-coverage-self-test` | PASS |
| Canary and diagnostics, focused plus aggregate | PASS |
| `timeout 600 nix develop -c make test-family-portfolio` | PASS, 27/27 |
| `timeout 1200 nix develop -c make test-receipt-r1-api-boundary` | PASS |
| `timeout 1200 nix develop -c make test-common-findlib-link` | PASS |
| Changed shell syntax, Bash 5 and Bash 3.2 | PASS |
| Changed Python syntax | PASS |

The common findlib bytecode and native results matched:

```text
d2dae1730d87c16b7d093d01813cb1ac9b5682411e2017fa1fbaadbcbc0d4f73
```

## Installed-skill comparison

The installed skill was inspected read-only. It was not executed or modified.

Only this file differs:

```text
.grok/skills/glm-lane/scripts/install-reviewed-skill.sh
```

Hashes:

```text
repository installer:
c9b2270634a99c2d897d22da9c5e3779ee462fda823c4ac5656fa054b728eeed

installed installer:
dd2f4b34e26e6aaa98d8bf27b0edc765906b43ae3a0b30e2c9e18a718e340758
```

`SKILL.md` is identical. The installed symlink points to:

```text
.glm-lane.versions/glm-lane.20260901T171217Z.24489.24265
```

The quarantined installation cannot serve as proof for this candidate. Synchronization remains a deployment blocker outside this review’s authority.

## ACL, API, diff, and clean state

- Exact head and ancestry: PASS.
- Frontend ACL: PASS; no restricted frontend implementation paths changed.
- Public OCaml API diff: none.
- `git diff --check`: PASS.
- Attribution/trailer check: PASS.
- Shell and Python syntax: PASS.
- Final worktree state: clean.
- Final head remained `da436a3d6038de84f1d98a9cb3c2c07df9c06b91`.
- No repository files, commits, branches, or history were changed.

## Required corrections

1. Remove all numeric PID exemptions.
2. Make test cleanup generation-scoped and process-group-aware; terminate, drain, and verify descendants before removing release markers or work directories.
3. Add a final residue assertion that fails on surviving generation processes.
4. Resolve tracked static variables in executable position during scanner dispatch detection.
5. Re-run the complete Bash 5/Bash 3.2, lifecycle, scanner, aggregate, portfolio, receipt, and API gates in a clean environment.
6. Under explicit operator authority, clean up the pre-existing PID `57540`; this review did not alter it.
