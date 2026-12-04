# REQUEST CHANGES

Exact candidate reviewed:

- Base: `f94958a42ca9b734324d107e742c9a4615ea1019`
- Head: `d6e93751b50b5cc21affb8f90d567ac831934b7e`
- Merge base: exact supplied base
- Range: one commit, three changed files, `+242/-70`
- Worktree: clean
- R12 review read from commit `2e2683f8e` because the requested file is absent from the candidate tree.
- No `CONTEXT.md` files exist in the worktree.

## Blocking findings

### 1. High — stale installer A can still claim and move live successor B

`install-reviewed-skill.sh:115` checks the identity at `owner.env`. The actual rename occurs separately at line 121. If another recoverer replaces generation A with live B between those operations, R1 moves B's metadata.

The validation at lines 124-129 detects the wrong generation only after B has been claimed and moved. It then restores B. That does not meet the explicit rule that A must never claim, move, remove, or change B.

A deterministic PATH-shim probe paused R1 after its identity check but before `mv`; R2 retired A and published live B; R1 then resumed:

```text
successor_live=yes
successor_owner_path=missing
successor_claimed_by_stale_r1=yes
claimed_token_is_successor_b=yes
successor_restored_after_validation=yes
probe_final_target_valid=yes
```

The new regression pauses earlier—before `retire_stale_install_lock`—at `test_glm_lane_installer.sh:296`. It does not cover the remaining check-to-rename window.

The claim must name or lock the expected generation atomically. A fixed `owner.env` pathname plus check-then-rename cannot provide this property.

### 2. High — equivalent unbounded shell constructs remain accepted

The exact R12 examples now reject. Equivalent executable forms still false-green:

```text
operator_newline_or       ACCEPT
option_argument_bash_c    ACCEPT
indented_heredoc_bypass   ACCEPT
```

Accepted examples:

```bash
glm_bounded_start 10 ./glm-dispatch.sh --sync \
  --task t --branch b --base x --controller-root c
true ||
  glm_bounded_wait
```

This is valid under Bash 3.2 (`bash -n` exit 0), but the wait never executes. `is_continued` recognizes only backslash continuation, and lines 436-440 flush after each other physical line.

```bash
bash -O extglob -c './glm-dispatch.sh --sync --task t --branch b --base x --controller-root c'
```

`nested_shell_texts` stops at the option argument `extglob`, before it reaches `-c`. `bash --rcfile /dev/null -c ...` is also accepted.

Indented CommonMark heredocs can hide everything after the delimiter:

````markdown
- Run:
   ```bash
   cat <<'EOF'
   harmless
   EOF
   ./glm-dispatch.sh --sync --task t --branch b --base x --controller-root c
   ```
````

The fence indentation is captured at line 393 but is not removed from body lines. The exact delimiter comparison at lines 430-434 therefore never sees `EOF`; the direct dispatch is treated as heredoc data.

### 3. Medium — the scanner has a material false positive

This harmless reference is rejected:

```bash
dispatcher=./glm-dispatch.sh
printf '%s\n' "$dispatcher"
```

Output:

```text
harmless_path_variable.md:2: direct dispatch lacks glm_bounded_start
```

`is_dispatch_token` and its use at lines 290-292 treat assignment tokens as executable dispatches.

### 4. High — installed-client boundary remains unqualified

`timeout 40 make test-glm-installed-client` exited 2:

```text
installed glm-lane skill differs from repository authority
```

The installed client is still the rejected base version:

```text
installed target:
  /Users/angerman/.grok/skills/.glm-lane.versions/glm-lane.20260901T171217Z.24489.24265

f949/555 installer SHA-256:
  dd2f4b34e26e6aaa98d8bf27b0edc765906b43ae3a0b30e2c9e18a718e340758

installed installer SHA-256:
  dd2f4b34e26e6aaa98d8bf27b0edc765906b43ae3a0b30e2c9e18a718e340758

head installer SHA-256:
  6e5413f90201469ba2da4c24041edfe2946ef89f3eb0d85361ad966b14a13f5a
```

I did not install, restore, quarantine, or dispatch through it.

## Prior-blocker comparison

The exact R12 scanner fixtures improved as intended:

```text
case                     base f949    head d6e93751b
bash -xec                ACCEPT       REJECT
command bash -lc         ACCEPT       REJECT
static eval              ACCEPT       REJECT
static bash -c           ACCEPT       REJECT
multiline false if       ACCEPT       REJECT
multiline false while    ACCEPT       REJECT
heredoc wait             ACCEPT       REJECT
```

The exact installer regression also passes. However, the narrower precheck-to-rename interleaving above still moves B. Therefore the R12 generation blocker is not genuinely closed.

Earlier R5/R6/R8/R10 repairs remain present, but the deployed installed-client boundary is not current and the full lifecycle gates were unstable.

## ACL and public API

- ACL: compliant. No changes under frontend `src/`, `test/`, or `examples/` packages.
- Changed paths:

  ```text
  .grok/skills/glm-lane/scripts/install-reviewed-skill.sh
  scripts/test/family/check_glm_dispatch_docs.py
  scripts/test/family/test_glm_lane_installer.sh
  ```

- Compiler/public OCaml API: unchanged; no `.ml`, `.mli`, or `src/` changes.
- Installer CLI: unchanged. Internally, stale retirement now requires `pid`, start time, and token.
- Scanner CLI and `scan_text(path, text)` remain unchanged.
- No prohibited attribution trailers.

## Commands and outcomes

| Command | Outcome |
|---|---|
| `PYTHONDONTWRITEBYTECODE=1 timeout 30 python3 -m unittest -q scripts/test/family/test_glm_dispatch_docs.py` | exit 0, 30/30 |
| `PYTHONDONTWRITEBYTECODE=1 timeout 30 python3 scripts/test/family/check_glm_dispatch_docs.py --repo .` | exit 0 |
| `timeout 60 bash scripts/test/family/test_glm_lane_installer.sh` | exit 0, PASS |
| Custom precheck-to-rename installer mutation harness | reproduced live-B claim shown above |
| Direct `scan_text` adversarial matrix | three unsafe accepts and one false positive |
| `timeout 900 make test-family-contract-coverage-self-test` | exit 2; semantic self-test PASS, 44/44 PASS, scanner 30/30 PASS, lane dispatch PASS; four-launcher gate failed |
| `timeout 120 make test-glm-four-launchers` | exit 2; aggregated timeout became 125 |
| `timeout 120 bash -x scripts/test/family/test_glm_four_launchers.sh` | exit 0, full matrix PASS |
| `timeout 420 bash scripts/test/family/test_glm_lane_dispatch.sh` | exit 1; stubborn mock PID did not appear |
| `timeout 420 make test-fe-worktree-isolation` | exit 2; first run failed writer/HUP observation |
| Same FE isolation rerun | Bash 5 pass; Bash 3.2 INT observation failed; aggregate exit 2 |
| Canary and diagnostic gates | both exit 0 |
| `timeout 600 nix develop -c make test-family-portfolio` | exit 0, 27/27 |
| `timeout 40 make test-glm-installed-client` | exit 2, repository/installed mismatch |
| Bash 5.3 and Bash 3.2 syntax | 2/2 changed shell files under each |
| Python AST parse | PASS |
| `git diff --check f94958a42..d6e93751b` | exit 0 |
| Final `git status --porcelain=v1` | clean |

The failing launcher, lane-dispatch, and FE-isolation files have identical blob IDs at base and head. These are baseline/unchanged failures, not regressions introduced by `d6e93751b`. They still prevent a clean approval gate.

Portfolio code and examples are also unchanged. The bounded portfolio test passed.

## Remaining blockers

1. Make the installer's mutation itself generation-specific; post-mutation validation is insufficient.
2. Add RED cases for operator-newline continuations, shell options with arguments before `-c`, and indented CommonMark heredocs.
3. Remove the assignment/reference false positive.
4. Obtain stable green full launcher, lane, and Bash 3.2 isolation gates.
5. After a future source approval and under user authority, update or quarantine the rejected installed client and rerun its gate.

No edit, commit, installation, real GLM dispatch, deletion, or push was performed.
