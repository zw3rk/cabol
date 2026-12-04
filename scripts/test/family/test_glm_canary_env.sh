#!/usr/bin/env bash
# Preflight regressions for glm-canary-env.sh (mock contamination refusal).
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
env_sh="$repo_root/.grok/skills/glm-lane/scripts/glm-canary-env.sh"
mock_electron="$repo_root/scripts/test/family/fixtures/mock_zcode_electron.sh"
mock_cjs="$repo_root/scripts/test/family/fixtures/mock_zcode.cjs"
real_electron="/Applications/ZCode.app/Contents/MacOS/ZCode"
real_cjs="/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs"
workdir="$(mktemp -d "${TMPDIR:-/tmp}/glm-canary-env-test.XXXXXX")"
cleanup() { rm -rf -- "$workdir"; }
trap cleanup EXIT

test -f "$env_sh"
test -x "$real_electron"
test -f "$real_cjs"
# shellcheck disable=SC1090
source "$env_sh"

# 1) Fixture electron path must fail (in-process; capture via file, not $()).
export MOCK_GLM_MODE=hang
export MOCK_GLM_HANG_SECONDS=99
export ZCODE_ELECTRON="$mock_electron"
export ZCODE_CJS="$real_cjs"
set +e
glm_canary_force_real_zcode "$mock_electron" "$real_cjs" >"$workdir/fail.txt" 2>&1
ec=$?
set -e
test "$ec" -ne 0
grep -E 'refuse fixture|fixture' "$workdir/fail.txt" >/dev/null

# 2) After forcing real paths in-process, MOCK_GLM_* must be gone.
export MOCK_GLM_MODE=hang
export MOCK_GLM_PIDFILE=/tmp/should-not-survive
export MOCK_GLM_HANG_SECONDS=99
export ZCODE_ELECTRON="$mock_electron"
export ZCODE_CJS="$mock_cjs"
glm_canary_force_real_zcode >"$workdir/ok.txt" 2>&1
grep -F 'ZCODE_ELECTRON=' "$workdir/ok.txt" | grep -F '/Applications/ZCode.app/Contents/MacOS/ZCode' >/dev/null
grep -F 'ZCODE_CJS=' "$workdir/ok.txt" | grep -F '/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs' >/dev/null
if env | grep -E '^MOCK_GLM_' >/dev/null 2>&1; then
  echo "MOCK_GLM_* leaked after force_real_zcode" >&2
  env | grep -E '^MOCK_GLM_' >&2
  exit 1
fi
case "$ZCODE_ELECTRON" in
  */scripts/test/* | */fixtures/* | */mock_zcode*)
    echo "ZCODE_ELECTRON still fixture: $ZCODE_ELECTRON" >&2
    exit 1
    ;;
esac
case "$ZCODE_CJS" in
  */scripts/test/* | */fixtures/* | */mock_zcode*)
    echo "ZCODE_CJS still fixture: $ZCODE_CJS" >&2
    exit 1
    ;;
esac
[[ "$(basename "$ZCODE_ELECTRON")" == "ZCode" ]]
[[ "$(basename "$ZCODE_CJS")" == "zcode.cjs" ]]

echo "glm canary env preflight regression: PASS"
