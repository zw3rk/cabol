#!/usr/bin/env bash
# Force live GLM canaries onto real ZCode binaries; reject fixture contamination.
# Source from pascard-canary (and tests). Do not run directly.
set -euo pipefail

GLM_CANARY_ZCODE_ELECTRON_DEFAULT="/Applications/ZCode.app/Contents/MacOS/ZCode"
GLM_CANARY_ZCODE_CJS_DEFAULT="/Applications/ZCode.app/Contents/Resources/glm/zcode.cjs"

glm_canary_unset_mock_env() {
  # Drop every MOCK_GLM_* binding so fixture hang/commit modes cannot leak.
  # Portable across bash 3.2 (macOS) — avoid ${!MOCK_GLM_@}.
  unset MOCK_GLM_MODE MOCK_GLM_HANG_SECONDS MOCK_GLM_SLOW_SECONDS \
        MOCK_GLM_PIDFILE 2>/dev/null || true
  local name
  for name in $(env | sed -n 's/^\(MOCK_GLM_[^=]*\)=.*/\1/p'); do
    unset "$name" 2>/dev/null || true
  done
}

glm_canary_path_is_fixture() {
  local path="$1"
  case "$path" in
    */scripts/test/* | */fixtures/* | */mock_zcode*)
      return 0
      ;;
  esac
  return 1
}

# Export absolute real ZCode paths and fail if either resolves under test fixtures.
glm_canary_force_real_zcode() {
  local electron="${1:-$GLM_CANARY_ZCODE_ELECTRON_DEFAULT}"
  local cjs="${2:-$GLM_CANARY_ZCODE_CJS_DEFAULT}"
  local electron_real cjs_real

  glm_canary_unset_mock_env

  [[ -x "$electron" ]] || {
    echo "glm-canary-env: ZCode electron missing or not executable: $electron" >&2
    return 1
  }
  [[ -f "$cjs" ]] || {
    echo "glm-canary-env: zcode.cjs missing: $cjs" >&2
    return 1
  }

  electron_real="$(cd "$(dirname "$electron")" && pwd -P)/$(basename "$electron")"
  cjs_real="$(cd "$(dirname "$cjs")" && pwd -P)/$(basename "$cjs")"

  if glm_canary_path_is_fixture "$electron_real"; then
    echo "glm-canary-env: refuse fixture electron path: $electron_real" >&2
    return 1
  fi
  if glm_canary_path_is_fixture "$cjs_real"; then
    echo "glm-canary-env: refuse fixture zcode.cjs path: $cjs_real" >&2
    return 1
  fi

  export ZCODE_ELECTRON="$electron_real"
  export ZCODE_CJS="$cjs_real"
  echo "ZCODE_ELECTRON=$ZCODE_ELECTRON"
  echo "ZCODE_CJS=$ZCODE_CJS"
}
