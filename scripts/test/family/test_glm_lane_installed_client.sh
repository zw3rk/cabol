#!/usr/bin/env bash
# Prove the real installed glm-lane client matches and executes the repo skill.
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
repo_skill="$repo_root/.grok/skills/glm-lane"
installed_skill="${GLM_LANE_INSTALLED_DIR:-$HOME/.grok/skills/glm-lane}"
mock_electron="$repo_root/scripts/test/family/fixtures/mock_zcode_electron.sh"
mock_zcode="$repo_root/scripts/test/family/fixtures/mock_zcode.cjs"

test -d "$installed_skill" || {
  echo "installed glm-lane skill missing: $installed_skill" >&2
  exit 1
}
if ! diff -qr "$repo_skill" "$installed_skill"; then
  echo "installed glm-lane skill differs from repository authority" >&2
  exit 1
fi

bounded="$installed_skill/scripts/glm-bounded-sync.sh"
dispatch="$installed_skill/scripts/glm-dispatch.sh"
test -f "$bounded"
test -x "$dispatch"

workdir="$(mktemp -d "${TMPDIR:-/tmp}/glm-installed-client.XXXXXX")"
mock_pidfile="$workdir/mock.pid"
# shellcheck disable=SC1091
source "$repo_root/scripts/test/family/glm_test_process_cleanup.sh"
glm_test_cleanup_init
cleanup() {
  cleanup_ec=$?
  trap - EXIT
  set +e
  glm_test_cleanup_drain
  drain_ec=$?
  glm_test_cleanup_assert_pidfile_dead "$mock_pidfile" || drain_ec=1
  if test "$drain_ec" -eq 0; then
    rm -rf -- "$workdir"
  else
    echo "kept installed-client test workdir after cleanup residue: $workdir" >&2
  fi
  test "$cleanup_ec" -ne 0 && exit "$cleanup_ec"
  exit "$drain_ec"
}
trap cleanup EXIT

controller="$workdir/controller"
lane_root="$workdir/cabol-pascard-installed-r1"
git -C "$workdir" init -q controller
git -C "$controller" config user.email glm-installed-test@example.com
git -C "$controller" config user.name glm-installed-test
git -C "$controller" commit --allow-empty -q -m baseline
base="$(git -C "$controller" rev-parse HEAD)"
git -C "$controller" worktree add -q -b family/pascard-installed-r1 \
  "$lane_root" "$base"
wo="$controller/WO.md"
printf 'ACL: src/pascard test/pascard examples/pascard\n' >"$wo"

export CABOL_FE_GUARD="$repo_root/lode/language-family/m3/scripts/fe-task-guard.sh"
export ZCODE_ELECTRON="$mock_electron" ZCODE_CJS="$mock_zcode"
# shellcheck disable=SC1090
source "$bounded"

task_args=(--cwd "$lane_root" --lane pascard --task installed-r1 \
  --branch family/pascard-installed-r1 --base "$base" \
  --controller-root "$controller")

# Invalid identity proves the installed dispatcher reaches the production guard.
export MOCK_GLM_MODE=ok
set +e
glm_bounded_start 3 "$dispatch" --cwd "$lane_root" --lane pascard \
  --task wrong-task --branch family/pascard-installed-r1 --base "$base" \
  --controller-root "$controller" --wo "$wo" \
  --logdir "$workdir/invalid" --sync
glm_bounded_wait
invalid_ec=$?
set -e
test "$invalid_ec" -ne 0

logdir="$workdir/success"
glm_bounded_start 3 "$dispatch" "${task_args[@]}" --wo "$wo" \
  --logdir "$logdir" --sync
glm_bounded_wait
# shellcheck disable=SC1090
source "$logdir/pascard.meta.env"
test "$LANE" = pascard
test "$TASK" = installed-r1
test "$BRANCH" = family/pascard-installed-r1
test "$TASK_BASE" = "$base"
test "$CONTROLLER_ROOT" = "$controller"
test "$WO" = "$wo"
test ! -e "$lane_root/.glm-wo"

# The actual installed client must bound and reap a TERM-resistant child.
export MOCK_GLM_MODE=stubborn MOCK_GLM_PIDFILE="$mock_pidfile"
export GLM_BOUNDED_KILL_AFTER_SECONDS=1
glm_bounded_start 1 "$dispatch" "${task_args[@]}" --wo "$wo" \
  --logdir "$workdir/stubborn" --sync
for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
  test -s "$mock_pidfile" && break
  sleep 0.05
done
test -s "$mock_pidfile"
mock_pid="$(cat "$mock_pidfile")"
glm_test_cleanup_register_pid "$mock_pid"
glm_test_cleanup_register_pid "$GLM_BOUNDED_PID"
set +e
glm_bounded_wait
timeout_ec=$?
set -e
case "$timeout_ec" in 124 | 137) ;; *) exit 1 ;; esac
if kill -0 "$mock_pid" 2>/dev/null; then
  echo "installed client left stubborn child alive: $mock_pid" >&2
  exit 1
fi
if test -e "$(git -C "$lane_root" rev-parse --git-path cabol-fe-writer.lock)"; then
  echo "installed client left writer lock residue" >&2
  exit 1
fi
glm_bounded_group_alive && {
  echo "installed client left process-group residue" >&2
  exit 1
}

echo "installed glm-lane client: PASS"
