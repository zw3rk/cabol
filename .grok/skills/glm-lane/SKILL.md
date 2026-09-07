---
name: glm-lane
description: >
  Offload implementation WORK ORDERs to headless GLM (ZCode zcode.cjs) from a
  lane middle-manager subagent, then wait and review before reporting to the
  coordinator. Use when coordinating multi-lane FE work, spawning subagents that
  must not implement heavy code themselves, dispatching GLM work packages,
  reviewing GLM commits, or running /glm-lane. Triggers: "offload to glm",
  "glm lane", "middle manager", "dispatch work order", "four concurrent glm".
argument-hint: "[dispatch|wait|status|review|manager-loop] [--lane …] [--cwd …] [--wo …]"
---

# GLM lane — middle-manager offload + review

Three-tier workflow:

| Role | Who | Job |
|------|-----|-----|
| **Coordinator** | Main Grok session | Assign residual WOs to lanes; merge; substrate; never DIY FE packages when law says so |
| **Middle-manager** | `spawn_subagent` with **this skill** loaded | Write WO → dispatch GLM → wait → **review** → pass/fail report |
| **GLM implementer** | Headless ZCode (`zcode.cjs --mode yolo`) | Heavy edit/test/commit **only** under ACL in the lane cwd |

Read once per session:

- `references/middle-manager-protocol.md`
- `references/work-order-template.md`

## Resolve the authoritative skill dir

The reviewed skill in the controller repository is authoritative. Do not fall
back to an installed or lane-worktree copy when it is missing or stale.

```bash
controller_root="${CABOL_CTRL_ROOT:?set CABOL_CTRL_ROOT to the controller repository}"
skill_dir="$controller_root/.grok/skills/glm-lane"
test -f "$skill_dir/SKILL.md"
chmod +x "$skill_dir/scripts/"*.sh
```

Scripts:

| Script | Purpose |
|--------|---------|
| `scripts/glm-dispatch.sh` | Run one GLM job synchronously inside a bounded process group |
| `scripts/glm-bounded-sync.sh` | Own timeout, process group, TERM/KILL escalation, and reaping |
| `scripts/glm-wait.sh` | Retired; fails with migration guidance |
| `scripts/glm-status.sh` | Poll one logdir or meta |
| `scripts/glm-review-prep.sh` | Build review dossier + optional test run |
| `scripts/install-reviewed-skill.sh` | Atomically refresh the installed client mirror from this repository skill |

## Hard rules (all roles)

1. **One GLM cwd per task.** Use only `cabol-<lane>-<task>` linked worktrees
   on `family/<lane>-<task>`. Shared lane worktrees and branches are retired.
2. **ACL:** GLM and middle-manager only write paths listed in the WORK ORDER.
3. **No Co-authored-by / Generated-by** trailers on commits.
4. **Never** `update_goal(completed)` or claim multi-session goals done from a lane.
5. **No test theater:** verification must call **shipped** entry points.
6. **Coordinator merges** integration; middle-manager does not push without permission.
7. Prefer **short WOs + `--wo` attach** (avoids z.ai 524 timeouts on huge prompts).

---

## Mode A — Coordinator: spawn lane middle-managers

For each lane (example: pascard / adabasic / karda / cardalog):

1. Create or verify the exact task worktree with all five explicit arguments
   to `m3/scripts/setup-fe-worktrees.sh`.
2. Write or point at WORK ORDER files (use template).
3. `spawn_subagent` with:

```text
subagent_type: general-purpose
cwd: <absolute worktree path>
capability_mode: all
description: "lane-<name> middle-manager"
prompt: |
  Load and follow skill: <controller-root>/.grok/skills/glm-lane/SKILL.md.
  This repository copy is authoritative; do not fall back to ~/.grok.

  You are the MIDDLE-MANAGER for lane <name>, not the implementer.
  Cwd is already the isolated worktree. ACL: <paths>.
  Test command: <make test-…>.

  WORK ORDERS to execute in order:
  1) <path-or-inline WO>

  For each WO:
    1. Keep the WO in the controller tree or another controller-owned path.
    2. Dispatch GLM via scripts/glm-bounded-sync.sh + glm-dispatch.sh --sync
    3. Wait via glm_bounded_wait
    4. Review via scripts/glm-review-prep.sh + make test
    5. On FAIL: one repair WO then re-dispatch (max 2 repair rounds)
    6. On PASS: stop implementing; report to coordinator

  Return exactly:
    VERDICT: PASS|FAIL
    LANE: …
    TIP: <sha>
    TESTS: <one-line make result>
    COMMITS: <oneline list>
    RESIDUALS: <bullets or none>
    REVIEW: <path to dossier if written>
```

4. `get_command_or_subagent_output` on all lane task_ids (long timeout).
5. Merge only **PASS** tips; re-queue FAIL lanes.

Do **not** implement FE packages in the controller cwd when project law forbids it.

---

## Mode B — Middle-manager loop (subagent executes this)

### B1 — Snapshot base tip

```bash
controller_root="<absolute-controller-root>"
cwd="$PWD"   # must already be cabol-<lane>-<task>
task="<task>"
branch="family/<lane>-<task>"
base="<exact-40-hex-controller-base>"
lane="<lane-name>"
logdir="${GLM_LOGDIR:-${TMPDIR:-/tmp}/glm-lane-$(id -u)/${lane}-$(date +%Y%m%d-%H%M%S)}"
mkdir -p "$logdir"
```

### B2 — Materialize WORK ORDER

Write `WO-<slice>.md` in the controller tree from the template. Keep acceptance
testable and non-goals explicit. Do not copy the WO into the FE worktree.

### B3 — Dispatch GLM in a bounded synchronous process group

```bash
skill_dir="$controller_root/.grok/skills/glm-lane"
source "$skill_dir/scripts/glm-bounded-sync.sh"
glm_bounded_start 1800 "$skill_dir/scripts/glm-dispatch.sh" \
  --cwd "$cwd" \
  --lane "$lane" \
  --task "$task" \
  --branch "$branch" \
  --base "$base" \
  --controller-root "$controller_root" \
  --wo "$controller_root/path/to/WO-<slice>.md" \
  --logdir "$logdir" \
  --sync
set +e
glm_bounded_wait
dispatch_ec=$?
set -e
case "$dispatch_ec" in
  0) ;;
  124|137) echo "bounded GLM timeout" >&2; exit "$dispatch_ec" ;;
  *) echo "GLM dispatch failed: $dispatch_ec" >&2; exit "$dispatch_ec" ;;
esac
```

The dispatch metadata is `$logdir/<lane>.meta.env`.

Optional short prompt override only when no WO file:

```bash
glm_bounded_start 1800 "$skill_dir/scripts/glm-dispatch.sh" \
  --cwd "$cwd" --lane "$lane" --task "$task" --branch "$branch" \
  --base "$base" --controller-root "$controller_root" \
  --logdir "$logdir" --sync \
  --prompt "GLM lane $lane: … ACL … make test-… green; commit; exit."
set +e
glm_bounded_wait
dispatch_ec=$?
set -e
test "$dispatch_ec" -eq 0
```

### B4 — Wait

Each B3 example calls the matching `glm_bounded_wait` in the same shell and
handles its exit status. Do not put work between start and wait, and do not
start another dispatch before the wait completes.

On **timeout (124)** or empty tip delta: read log tail; if HTTP 524 / hang, **shorten WO** and re-dispatch once. Do not thrash.

### B5 — Review (mandatory)

```bash
dossier="$logdir/${lane}-review.md"
"$skill_dir/scripts/glm-review-prep.sh" \
  --cwd "$cwd" \
  --base "$base" \
  --log "$logdir/${lane}.log" \
  --test-cmd "make test-<lane>" \
  --out "$dossier"
```

Then **actually review** (read the diff, not only the dossier summary):

| Check | Fail if |
|-------|---------|
| ACL | Any path outside WO ACL in `git diff --name-only base..HEAD` |
| Tests | `make test-…` non-zero; or new tests don't call shipped APIs |
| Acceptance | WO acceptance bullets unmet |
| Commits | No commit, or only docs when code required |
| Honesty | Residual claimed done without evidence |

**PASS** only if all critical/high checks clear.  
**FAIL** → write repair WO citing exact failure; re-dispatch (cap 2).  
Tiny post-review nits: prefer repair WO over middle-manager rewriting large implementation (keeps GLM as implementer).

### B6 — Report to coordinator

Return the fixed block from the spawn prompt (`VERDICT` / `TIP` / `TESTS` / …). Attach dossier path under logdir.

---

## Mode C — Status-only / multi-lane poll (coordinator)

```bash
"$skill_dir/scripts/glm-status.sh" --logdir "$logdir"
```

---

## CABOL language-family defaults (when in that monorepo)

| Lane | Required task path | ACL | Test |
|------|--------------------|-----|------|
| pascard | `CABOL_PASCARD_ROOT=…/cabol-pascard-<task>` | `src/pascard test/pascard examples/pascard` | `make test-pascard` |
| adabasic | `CABOL_ADABASIC_ROOT=…/cabol-adabasic-<task>` | `src/adabasic test/adabasic` | `make test-adabasic` |
| karda | `CABOL_KARDA_ROOT=…/cabol-karda-<task>` | `src/karda test/karda` | `make test-karda` |
| cardalog | `CABOL_CARDALOG_ROOT=…/cabol-cardalog-<task>` | `src/cardalog test/cardalog` | `make test-cardalog` |

ZCode:

```text
ELECTRON_RUN_AS_NODE=1
$ZCODE_ELECTRON  (default /Applications/ZCode.app/Contents/MacOS/ZCode)
$ZCODE_CJS       (default …/Resources/glm/zcode.cjs)
--cwd <worktree> --mode yolo [--attach WO] --prompt '…'
```

Project helpers (optional): `lode/language-family/m4/scripts/dispatch-programme-glm.sh`, `m3/scripts/fe-worker-pane.sh`.

---

## Anti-patterns

- Middle-manager implements the whole WO “because GLM is slow” without recording a process deviation.
- Dispatching without a written WO (unbounded prompts → 524 timeouts).
- Rubber-stamp PASS on empty log + no tip movement.
- Shared cwd for parallel lanes.
- Co-authored-by trailers; goal-complete from a lane.

## Quick reference

```bash
controller_root="${CABOL_CTRL_ROOT:?set CABOL_CTRL_ROOT}"
skill_dir="$controller_root/.grok/skills/glm-lane"
# dispatch
source "$skill_dir/scripts/glm-bounded-sync.sh"
glm_bounded_start 1800 "$skill_dir/scripts/glm-dispatch.sh" \
  --cwd "$WT" --lane pascard --task "$TASK" --branch "$BRANCH" \
  --base "$BASE" --controller-root "$CTRL" --wo "$CTRL/path/to/WO.md" \
  --logdir "$LOGDIR" --sync
set +e
glm_bounded_wait
dispatch_ec=$?
set -e
test "$dispatch_ec" -eq 0
# review dossier + tests
$skill_dir/scripts/glm-review-prep.sh --cwd "$WT" --base "$BASE" --log "$LOGDIR/pascard.log" \
  --test-cmd "make test-pascard" --out "$LOGDIR/pascard-review.md"
```
