# VERDICT: REQUEST CHANGES

Reviewed exact state:

- Base: `9b5ecf7cd38f5a9af584f851b0bd7dd0c2b64f2d`
- Previously rejected head: `b040d07b9b9bbb1e79fcee407cf0ad5830933a44`
- Candidate head: `55519f3902d87a611480643e504990a1f8ca5b5a`
- Repair commits: `4546956ba21f7a7dc8a15b3e8bf95fd4b0ec2a15`, then `55519f3902d87a611480643e504990a1f8ca5b5a`
- Full series: 31 commits
- The merge base matches the stated base. The rejected head is an ancestor of the candidate.

## Blocking findings

### 1. High — installer stale recovery can still retire a live successor generation

[install-reviewed-skill.sh:151](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/.grok/skills/glm-lane/scripts/install-reviewed-skill.sh:151) first calls `lock_owner_stale`, which validates generation A. It then calls `retire_stale_install_lock`, whose [claim step](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/.grok/skills/glm-lane/scripts/install-reviewed-skill.sh:82) rereads whichever token is currently at the pathname. It does not receive or require A’s observed token.

Executable interleaving:

1. R1 proves A stale, then pauses before its token reread.
2. R2 retires A and acquires live generation B.
3. R1 resumes, reads B’s token, claims B, and removes B’s lock while R2 remains alive.

A bounded DEBUG-trap harness against the exact candidate reproduced:

```text
successor_live=yes
successor_owner_before=5864
current_owner_after=none
lock_exists=no
```

The new regression pauses R1 only after it has already claimed A. It therefore does not cover this remaining stale-check-to-claim race.

Required RED: pause the first recoverer after `lock_owner_stale` validates A but before generation claim; let a second installer retire A and publish live B; prove the first recoverer cannot claim or move B.

Required fix: return the exact generation token and owner identity from the stale check, pass them into the claim, and reject any changed generation. Revalidate that the claimed metadata is the exact stale identity that authorized retirement.

### 2. High — scanner still accepts executable nested dispatches and nonexecuting waits

Direct `scan_text` probes against [check_glm_dispatch_docs.py](/Users/angerman/Projects/zw3rk/cabol-ox-c03-isolation-r1/scripts/test/family/check_glm_dispatch_docs.py) produced:

```text
unconditional       ACCEPT
bash_c              REJECT
eval                REJECT
conditional_or      REJECT
definition          REJECT
bash_xec             ACCEPT
command_bash_c       REJECT
command_bash_lc      ACCEPT
dynamic_eval         ACCEPT
command_dynamic_eval ACCEPT
dynamic_bash_c       ACCEPT
multiline_if         ACCEPT
multiline_while      ACCEPT
heredoc_data         ACCEPT
function_keyword     REJECT
```

Blocking examples include:

```bash
bash -xec './glm-dispatch.sh --sync --task t --branch b --base x --controller-root c'
```

```bash
command bash -lc './glm-dispatch.sh --sync --task t --branch b --base x --controller-root c'
```

```bash
cmd='./glm-dispatch.sh --sync --task t --branch b --base x --controller-root c'
eval "$cmd"
```

```bash
cmd='./glm-dispatch.sh --sync --task t --branch b --base x --controller-root c'
bash -c "$cmd"
```

These nonexecuting waits incorrectly satisfy a prior start:

```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \
  --task t --branch b --base x --controller-root c
if false; then
  glm_bounded_wait
fi
```

```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \
  --task t --branch b --base x --controller-root c
cat <<'EOF'
glm_bounded_wait
EOF
```

The scanner loses control-flow state across lines and treats here-document contents as commands. Its nested-shell parser recognizes only an exact `-c`, not combined flags such as `-lc` or `-xec`, and it does not resolve simple assignment-based `eval` or shell execution.

Required RED cases: combined shell flags, command-wrapped combined flags, static variable plus `eval`, static variable plus `bash -c`, multiline false `if`/`while` waits, and here-document wait text. Preserve the existing green case for one unconditional `glm_bounded_start` followed by one unconditional `glm_bounded_wait`.

## Verified repairs

The exact covered forms now pass:

- FE stale retirement is bound to its expected token.
- Ordinary descendants and the writer lock drain before normal synchronous return.
- SIGKILL remains fail-closed until explicit stale recovery.
- Exact `bash -c`, direct `eval`, `true || glm_bounded_wait`, and function definitions are rejected.
- Relative installer targets and symlinked version roots are rejected.
- Tested interruption and new-target failure paths restore or remove the public target.
- macOS Bash 3.2 and Bash 5.3 parse all 24 changed shell scripts.

The README accurately describes the repaired FE guard behavior. Its broader safety position is not yet true for the installer and scanner because of the blockers above.

## Commands and outcomes

| Command | Outcome |
|---|---|
| `timeout 900 make test-family-contract-coverage-self-test` | exit 0 |
| Coverage self-test | PASS |
| Coverage unit suite | 44/44 |
| Scanner unit suite | 22/22 plus repository census |
| Lane dispatch regression | PASS |
| Four-lane bounded launcher matrix | PASS |
| Installer transaction suite | PASS |
| Canary environment gate | PASS |
| Diagnostic protocol gate | PASS |
| FE isolation, Bash 5.3 | PASS |
| FE isolation, macOS Bash 3.2 | PASS |
| `timeout 40 make test-glm-installed-client` | exit 0, PASS |
| Bash 3.2 syntax | 24/24 |
| Bash 5.3 syntax | 24/24 |
| `git diff --check b040d07..55519f390` | exit 0 |
| `git diff --check 9b5ecf7..55519f390` | exit 0 |
| ACL search | no frontend-package changes |
| Compiler/API search | no `src/`, `.ml`, or `.mli` changes |
| Prohibited-trailer search | no matches |
| Candidate worktree status | clean |

## Installed-copy disposition

`~/.grok/skills/glm-lane` is a symlink to:

```text
/Users/angerman/.grok/skills/.glm-lane.versions/glm-lane.20260901T171217Z.24489.24265
```

`diff -qr` returned exit 0. SHA-256 comparison found no mismatch across all 10 files. The installed-client mock gate passed. Thus the premature installation is byte-for-byte the reviewed—but rejected—candidate, including the defective installer.

It must not be treated as an approved client or used for GLM dispatch. Restore a known-approved previous client or remove/quarantine this installation under separate user authority, then install only after the blockers pass review. I did not mutate it.

No scratch directory, install lock, swap path, or staging directory from this review remains. Five intentionally retained `glm-lane.previous.*` backups exist. Process inspection also found pre-existing orphan PID `57540`, a stubborn mock ZCode process referring to a removed `glm-lane-test.qQMtL4` path. The candidate tests explicitly avoid killing PID `57540`; this review did not create or modify it.

No edit, commit, installation, deletion, or push was performed.
