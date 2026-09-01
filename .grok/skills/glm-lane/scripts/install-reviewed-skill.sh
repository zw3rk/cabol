#!/usr/bin/env bash
# Atomically install the reviewed repository glm-lane skill as a client mirror.
set -euo pipefail

repo_skill="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
target="${1:-$HOME/.grok/skills/glm-lane}"
target_parent="$(dirname -- "$target")"
target_name="$(basename -- "$target")"
versions="$target_parent/.glm-lane.versions"
install_lock="$target_parent/.glm-lane.install.lock"
serialization_lock="$target_parent/.glm-lane.install.guard"
stage_root=""
version=""
swap_path=""
backup=""
lock_held=0
swapped=0
committed=0
published_new=0
lock_token=""
stale_owner_pid=""
stale_owner_started=""
stale_owner_token=""
claimed_install_owner=""
serialization_lock_held=0

test "$target_name" = glm-lane || {
  echo "install target must end in glm-lane: $target" >&2
  exit 2
}
case "$target" in
  /*) ;;
  *)
    echo "install target must be an absolute path: $target" >&2
    exit 2
    ;;
esac
test -f "$repo_skill/SKILL.md" || {
  echo "repository skill missing: $repo_skill" >&2
  exit 2
}

process_started() {
  ps -o lstart= -p "$1" 2>/dev/null | awk '{$1=$1; print; exit}'
}

owner_identity_alive() {
  local pid="$1" started="$2" actual
  [[ "$pid" =~ ^[0-9]+$ ]] || return 1
  test -n "$started" || return 1
  kill -0 "$pid" 2>/dev/null || return 1
  actual="$(process_started "$pid")"
  test -n "$actual" && test "$actual" = "$started"
}

install_metadata_value() {
  local file="$1" key="$2"
  test -f "$file" || return 1
  awk -F= -v key="$key" '$1 == key {
    sub(/^[^=]*=/, "")
    print
    exit
  }' "$file"
}

install_owner_matches() {
  local owner="$1" expected_pid="$2" expected_started="$3" expected_token="$4"
  local actual_pid actual_started actual_token
  test -f "$owner" || return 1
  test ! -L "$owner" || return 1
  actual_pid="$(install_metadata_value "$owner" pid || true)"
  actual_started="$(install_metadata_value "$owner" started || true)"
  actual_token="$(install_metadata_value "$owner" token || true)"
  test "$actual_pid" = "$expected_pid" \
    && test "$actual_started" = "$expected_started" \
    && test "$actual_token" = "$expected_token"
}

lock_owner_stale() {
  local owner="$install_lock/owner.env" pid started token
  stale_owner_pid=""
  stale_owner_started=""
  stale_owner_token=""
  # An absent or partial owner file is the live acquisition window, not proof
  # of a stale lock. Only complete identity metadata can authorize retirement.
  test -f "$owner" || return 1
  test ! -L "$owner" || return 1
  pid="$(install_metadata_value "$owner" pid || true)"
  started="$(install_metadata_value "$owner" started || true)"
  token="$(install_metadata_value "$owner" token || true)"
  [[ "$pid" =~ ^[0-9]+$ ]] || return 1
  test -n "$started" || return 1
  [[ "$token" =~ ^[0-9a-f]{32}$ ]] || return 1
  owner_identity_alive "$pid" "$started" && return 1
  # A pathname change during validation can only reject this observation. It
  # must never replace the identity that made the stale decision.
  install_owner_matches "$owner" "$pid" "$started" "$token" || return 1
  stale_owner_pid="$pid"
  stale_owner_started="$started"
  stale_owner_token="$token"
}

new_install_token() {
  local token
  token="$(LC_ALL=C od -An -N16 -tx1 /dev/urandom 2>/dev/null | tr -d ' \n')"
  [[ "$token" =~ ^[0-9a-f]{32}$ ]] || return 1
  printf '%s\n' "$token"
}

# Keep one stable inode and let the kernel own its lifetime semantics. The
# descriptor is intentionally inherited by child commands: if this shell dies
# while mv(1) is still running, no successor can inspect or mutate the shared
# install lock until that old mutation has also exited.
acquire_serialization_lock() {
  local timeout_seconds="${GLM_LANE_INSTALL_SERIAL_TIMEOUT_SECONDS:-20}"
  [[ "$timeout_seconds" =~ ^[0-9]+$ ]] || {
    echo "GLM_LANE_INSTALL_SERIAL_TIMEOUT_SECONDS must be a nonnegative integer" >&2
    return 2
  }
  test ! -L "$serialization_lock" || {
    echo "glm-lane serialization lock must not be a symlink: $serialization_lock" >&2
    return 2
  }
  exec 9>>"$serialization_lock" || {
    echo "cannot open glm-lane serialization lock: $serialization_lock" >&2
    return 2
  }
  if test -L "$serialization_lock"; then
    exec 9>&-
    echo "glm-lane serialization lock must not be a symlink: $serialization_lock" >&2
    return 2
  fi
  if command -v flock >/dev/null 2>&1; then
    flock -w "$timeout_seconds" 9 || {
      exec 9>&-
      echo "timed out waiting for glm-lane serialization lock: $serialization_lock" >&2
      return 1
    }
  elif command -v lockf >/dev/null 2>&1; then
    lockf -s -t "$timeout_seconds" 9 || {
      exec 9>&-
      echo "timed out waiting for glm-lane serialization lock: $serialization_lock" >&2
      return 1
    }
  else
    exec 9>&-
    echo "glm-lane installation requires flock or lockf" >&2
    return 2
  fi
  serialization_lock_held=1
}

claim_install_lock_generation() {
  local expected_pid="$1" expected_started="$2" expected_token="$3"
  local owner="$install_lock/owner.env" claim
  claimed_install_owner=""
  test ! -L "$install_lock" || return 1
  # This pathname read can only confirm the exact stale observation supplied
  # by lock_owner_stale. A successor generation is never adopted here.
  install_owner_matches "$owner" "$expected_pid" "$expected_started" \
    "$expected_token" || return 1
  claim="$install_lock/owner.env.retired.$expected_token.$$"
  if test -e "$claim" || test -L "$claim"; then
    return 1
  fi
  mv -- "$owner" "$claim" || return 1
  # The pathname could change between the confirmation and rename. Validate
  # the claimed file itself before its identity can authorize a lock move.
  if ! install_owner_matches "$claim" "$expected_pid" "$expected_started" \
    "$expected_token"; then
    if ! test -e "$owner" && ! test -L "$owner"; then
      mv -- "$claim" "$owner" 2>/dev/null || true
    fi
    return 1
  fi
  claimed_install_owner="$claim"
}

restore_install_owner_env() {
  local claim="$1" owner="$install_lock/owner.env"
  test -f "$claim" || return 1
  test ! -e "$owner" && test ! -L "$owner" || return 1
  mv -- "$claim" "$owner" 2>/dev/null
}

retire_stale_install_lock() {
  local expected_pid="$1" expected_started="$2" expected_token="$3"
  local stale claim_name
  claim_install_lock_generation "$expected_pid" "$expected_started" \
    "$expected_token" || return 1
  claim_name="${claimed_install_owner##*/}"
  stale="$install_lock.stale.$$.$RANDOM"
  if ! mv -- "$install_lock" "$stale" 2>/dev/null; then
    restore_install_owner_env "$claimed_install_owner" || true
    return 1
  fi
  rm -f -- "$stale/$claim_name"
  rmdir -- "$stale" 2>/dev/null || true
}

acquire_install_lock() {
  local i polls="${GLM_LANE_INSTALL_LOCK_POLLS:-400}" token
  [[ "$polls" =~ ^[0-9]+$ ]] || {
    echo "GLM_LANE_INSTALL_LOCK_POLLS must be a nonnegative integer" >&2
    return 2
  }
  for ((i = 0; i <= polls; i++)); do
    if test -L "$install_lock"; then
      echo "glm-lane install lock must not be a symlink: $install_lock" >&2
      return 2
    fi
    if mkdir -- "$install_lock" 2>/dev/null; then
      lock_held=1
      token="$(new_install_token)" || {
        rmdir -- "$install_lock" 2>/dev/null || true
        lock_held=0
        echo "cannot create glm-lane install lock token" >&2
        return 2
      }
      lock_token="$token"
      printf 'pid=%s\nstarted=%s\ntoken=%s\n' "$$" "$(process_started "$$")" "$token" \
        >"$install_lock/owner.env"
      return 0
    fi
    if test -d "$install_lock" && lock_owner_stale; then
      retire_stale_install_lock "$stale_owner_pid" "$stale_owner_started" \
        "$stale_owner_token" && continue
    fi
    test "$i" -lt "$polls" && sleep 0.05
  done
  echo "timed out waiting for glm-lane install lock: $install_lock" >&2
  return 1
}

# Exchange two existing paths in one filesystem operation. This keeps the
# client target valid while transitioning a legacy directory or a prior
# version symlink. Both supported calls are atomic rename-exchange primitives.
atomic_swap_paths() {
  python3 - "$1" "$2" <<'PY'
import ctypes
import os
import platform
import sys

left = os.fsencode(sys.argv[1])
right = os.fsencode(sys.argv[2])
libc = ctypes.CDLL(None, use_errno=True)

if sys.platform == "darwin":
    rename = libc.renameatx_np
    rename.argtypes = [ctypes.c_int, ctypes.c_char_p, ctypes.c_int,
                       ctypes.c_char_p, ctypes.c_uint]
    rename.restype = ctypes.c_int
    result = rename(-2, left, -2, right, 0x00000002)  # AT_FDCWD, RENAME_SWAP
elif sys.platform.startswith("linux") and hasattr(libc, "renameat2"):
    rename = libc.renameat2
    rename.argtypes = [ctypes.c_int, ctypes.c_char_p, ctypes.c_int,
                       ctypes.c_char_p, ctypes.c_uint]
    rename.restype = ctypes.c_int
    result = rename(-100, left, -100, right, 0x00000002)  # RENAME_EXCHANGE
else:
    raise SystemExit(f"atomic path exchange is unsupported on {platform.system()}")

if result != 0:
    error = ctypes.get_errno()
    raise OSError(error, os.strerror(error), sys.argv[1], sys.argv[2])
PY
}

target_points_to_version() {
  local target_real version_real
  test -d "$target" || return 1
  test -d "$version" || return 1
  target_real="$(cd -- "$target" && pwd -P)"
  version_real="$(cd -- "$version" && pwd -P)"
  test "$target_real" = "$version_real"
}

cleanup() {
  local cleanup_ec=0
  trap - HUP INT TERM EXIT

  # Before commit, restore the old target with another indivisible exchange.
  if test "$swapped" -eq 1 && test -e "$target" && test -e "$swap_path"; then
    atomic_swap_paths "$target" "$swap_path" || cleanup_ec=$?
    test "$cleanup_ec" -eq 0 && swapped=0
  fi
  if test -n "$swap_path" && test -L "$swap_path"; then
    rm -f -- "$swap_path"
  fi
  if test "$committed" -eq 0 && test "$published_new" -eq 1; then
    if test -L "$target"; then
      rm -f -- "$target"
    elif test -e "$target"; then
      rm -f -- "$target"
    fi
    published_new=0
  fi
  if test "$committed" -eq 0 && test -n "$version" && test -d "$version" \
    && ! target_points_to_version; then
    case "$version" in
      "$versions"/glm-lane.*) rm -rf -- "$version" ;;
    esac
  fi
  if test -n "$stage_root" && test -d "$stage_root"; then
    case "$stage_root" in
      "$versions"/.install.*) rm -rf -- "$stage_root" ;;
    esac
  fi
  if test "$lock_held" -eq 1; then
    rm -f -- "$install_lock/owner.env" "$install_lock"/owner.env.retired.*
    rmdir -- "$install_lock" 2>/dev/null || true
    lock_held=0
  fi
  if test "$serialization_lock_held" -eq 1; then
    exec 9>&-
    serialization_lock_held=0
  fi
  test "$cleanup_ec" -eq 0 || {
    echo "glm-lane installer rollback failed; target remains valid but needs inspection" >&2
  }
}

signal_exit() {
  local status="$1"
  exit "$status"
}

trap cleanup EXIT
trap 'signal_exit 129' HUP
trap 'signal_exit 130' INT
trap 'signal_exit 143' TERM

mkdir -p "$target_parent"
acquire_serialization_lock
if test -L "$versions"; then
  echo "glm-lane version root must not be a symlink: $versions" >&2
  exit 2
fi
if test -L "$install_lock"; then
  echo "glm-lane install lock must not be a symlink: $install_lock" >&2
  exit 2
fi
acquire_install_lock
if test -L "$versions" || test -L "$install_lock"; then
  echo "glm-lane control path must not be a symlink" >&2
  exit 2
fi
mkdir -p "$versions"
if test -L "$versions"; then
  echo "glm-lane version root must not be a symlink: $versions" >&2
  exit 2
fi
parent_real="$(cd -- "$target_parent" && pwd -P)" || {
  echo "cannot resolve install parent: $target_parent" >&2
  exit 2
}
versions_real="$(cd -- "$versions" && pwd -P)" || {
  echo "cannot resolve glm-lane version root: $versions" >&2
  exit 2
}
if test "$versions_real" != "$parent_real/.glm-lane.versions"; then
  echo "glm-lane version root escaped the install parent: $versions_real" >&2
  exit 2
fi
stage_root="$(mktemp -d "$versions/.install.XXXXXX")"
stage="$stage_root/glm-lane"
cp -R "$repo_skill" "$stage"
chmod +x "$stage/scripts/"*.sh
diff -qr "$repo_skill" "$stage"

version="$versions/glm-lane.$(date -u +%Y%m%dT%H%M%SZ).$$.$RANDOM"
mv -- "$stage" "$version"
rmdir -- "$stage_root"
stage_root=""
swap_path="$target_parent/.glm-lane.swap.$$.$RANDOM"
ln -s "$version" "$swap_path"

if test -e "$target" || test -L "$target"; then
  atomic_swap_paths "$target" "$swap_path"
  swapped=1
else
  mv -- "$swap_path" "$target"
  published_new=1
  swap_path=""
fi

if ! diff -qr "$repo_skill" "$target"; then
  echo "installed skill verification failed: $target" >&2
  exit 1
fi

if test "$swapped" -eq 1; then
  backup="$target_parent/glm-lane.previous.$(date -u +%Y%m%dT%H%M%SZ).$$"
  mv -- "$swap_path" "$backup"
  swap_path=""
  swapped=0
fi
committed=1

echo "installed reviewed glm-lane client: $target"
if test -n "$backup"; then
  echo "previous client retained at: $backup"
fi
