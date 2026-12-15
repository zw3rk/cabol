#!/usr/bin/env bash
# Run Lake targets listed in a generated CABOL Blaster manifest.
# A real proof run (evidence-bearing: *.Theorems or CabolBlaster.UniversalLift)
# emits one post-patch provenance stamp before Lake and one terminal completion
# record only after a fresh theorem object is produced.
#
# Usage:
#   scripts/run_blaster_manifest.sh path/to/blaster-project
#   BLASTER_RUN_DRY_RUN=1 scripts/run_blaster_manifest.sh path/to/blaster-project
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)

usage() {
  cat >&2 <<'EOF'
Usage: scripts/run_blaster_manifest.sh [--dry-run] PROJECT_DIR [TARGET...]

Runs `lake update` and then `lake build TARGET` for each target.
When TARGET arguments are omitted, targets are read from
PROJECT_DIR/manifest.json at lean.buildTargets.
When TARGET arguments are provided, each target must be listed in
lean.buildTargets or match lean.rootTarget.

Environment:
  BLASTER_RUN_DRY_RUN=1          Print commands without running Lake.
  BLASTER_LAKE_TIMEOUT_SECONDS   Wall-clock timeout per Lake command.
  BLASTER_LAKE_PROFILE=1         Print per-command wall-clock timings for
                                  lake update/build commands.
  BLASTER_LAKE_PROFILE_FILE=PATH Append tab-separated timing rows:
                                  label, status, elapsed_ms, command.
                                  This is target-level profiling only; it
                                  does not log internal #prep_uplc phases.
  BLASTER_LAKE_TSTACK_KB=N       Give root CabolBlaster Lean jobs an explicit
                                  thread stack of N KiB via Lake moreLeanArgs.
                                  Experimental; requires BLASTER_LAKE_REUSE=0.
  BLASTER_LAKE_PREP_TRACE=1      Patch PlutusCore's #prep_uplc command in
                                  this generated project to emit phase logs.
                                  Requires BLASTER_LAKE_REUSE=0.
  BLASTER_LAKE_PREP_CHECKPOINT_CHUNK=N
                                  Patch PlutusCore's #prep_uplc command to
                                  optimize CEK preparation in chunks of at
                                  most N fuel steps. Experimental; requires
                                  BLASTER_LAKE_REUSE=0.
  BLASTER_LAKE_PREP_CEK=1        Patch PlutusCore's #prep_uplc command to use
                                  CABOL's experimental specialized CEK
                                  preparation path. Requires
                                  BLASTER_LAKE_REUSE=0 and is incompatible
                                  with BLASTER_LAKE_PREP_TRACE and
                                  BLASTER_LAKE_PREP_CHECKPOINT_CHUNK.
                                  Also enables the Blaster match fast path.
  BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1
                                  With BLASTER_LAKE_PREP_CEK=1, keep symbolic
                                  DataList/PairDataList head/tail/null prep as
                                  explicit case states instead of compact
                                  residual ops. Requires BLASTER_LAKE_REUSE=0.
  BLASTER_LAKE_PREP_CEK_TRACE=1  Patch an already specialized CEK preparation
                                  path to emit opt-in progress logs while
                                  running `cabolRunCek`. Requires
                                  BLASTER_LAKE_REUSE=0; use with
                                  BLASTER_LAKE_PREP_CEK=1 for fresh projects.
  BLASTER_LAKE_MATCH_FASTPATH=1   Patch Blaster's match reducer to select
                                  known constructor alternatives directly,
                                  avoiding generic matcher WHNF. Requires
                                  BLASTER_LAKE_REUSE=0.
  BLASTER_LAKE_PROOF_FASTPATH=1   Patch Blaster's theorem optimizer to reduce
                                  known Data/List/CEK case wrappers and
                                  TxInfo Data/List mapper shapes plus
                                  isSuccessful over known states before
                                  generic branch optimization, normalize
                                  Nat/Int OfNat literals in match lets, and
                                  rewrite CardanoLedgerApi TxInfo list mapper
                                  macros to equivalent structural recursion.
                                  Requires
                                  BLASTER_LAKE_REUSE=0. Also enabled by
                                  BLASTER_LAKE_PREP_CEK.
  BLASTER_LAKE_SMT_COMPAT=1       Patch Blaster's SMT application translator
                                  for compact theorem shapes that contain
                                  first-order nonrecursive definitions.
                                  Requires BLASTER_LAKE_REUSE=0. Also enabled
                                  by BLASTER_LAKE_PREP_CEK.
  BLASTER_LAKE_OPT_TRACE=1       Patch Blaster's optimizer in this generated
                                  project to emit progress counters while
                                  #prep_uplc is running. Requires
                                  BLASTER_LAKE_REUSE=0.
  BLASTER_LAKE_PRODUCT_OPT=0     Set to 0/false to skip product Optimize
                                  landings (optimizeBudget Options, root
                                  rewrite cache, local tier gated off).
                                  Default: always apply (product path).
  BLASTER_LAKE_QUIET_NIX_FALLBACK=1
                                  Do not print the nix fallback notice.
  BLASTER_ALLOW_EXTRA_TARGETS=1  Allow target overrides not declared
                                  by the manifest. Refused on
                                  evidence-bearing runs (*.Theorems,
                                  CabolBlaster.UniversalLift).
  USE_NIX_LAKE=1                 Run developer targets through the repository
                                  flake even when ambient lake is on PATH.
                                  This indirect mode is not evidence-eligible.
  LAKE                           Lake executable selection. For evidence it
                                  must be $BLASTER_NIX_PROOF_TOOLS/bin/lake.
  BLASTER_NIX_PROOF_TOOLS        Exact `.#blaster-proof-tools` Nix output.
                                  Required for evidence-bearing runs
                                  (*.Theorems or UniversalLift); LAKE must
                                  equal $root/bin/lake.
  BLASTER_GENERATOR              The exact cabol executable that produced the
                                  generated tree. Required for evidence-bearing
                                  runs; defaults to cabol on PATH or the
                                  repository _build cabol binary.
  BLASTER_DEEP_PIN_BANK          Two-digit residual bank (01 04 05 07 08 09
                                  10) for CabolBlaster.UniversalLift evidence
                                  runs; the committed deep-pin modules must be
                                  copied into <project>/CabolBlaster/ first.
EOF
}

truthy() {
  case "${1:-}" in
    1|true|TRUE|yes|YES|on|ON) return 0 ;;
    *) return 1 ;;
  esac
}

profile_enabled() {
  truthy "${BLASTER_LAKE_PROFILE:-0}" || [ -n "${BLASTER_LAKE_PROFILE_FILE:-}" ]
}

monotonic_ms() {
  "$PYTHON3" -c 'import time; print(time.monotonic_ns() // 1000000)'
}

print_shell_words() {
  local sep="" arg
  for arg in "$@"; do
    printf '%s%q' "$sep" "$arg"
    sep=" "
  done
}

profile_record() {
  local label=$1
  local status=$2
  local elapsed_ms=$3
  shift 3

  profile_enabled || return 0

  {
    printf 'PROFILE %s: status=%s elapsed_ms=%s command: ' \
      "$label" "$status" "$elapsed_ms"
    print_shell_words "$@"
    printf '\n'
  } >&2

  if [ -n "${BLASTER_LAKE_PROFILE_FILE:-}" ]; then
    {
      printf '%s\t%s\t%s\t' "$label" "$status" "$elapsed_ms"
      print_shell_words "$@"
      printf '\n'
    } >> "$BLASTER_LAKE_PROFILE_FILE"
  fi
}

dry_run=${BLASTER_RUN_DRY_RUN:-0}
if [ "${1:-}" = "--dry-run" ]; then
  dry_run=1
  shift
fi

if [ "$#" -lt 1 ]; then
  usage
  exit 2
fi

project_dir=$1
shift
manifest="$project_dir/manifest.json"

if [ ! -d "$project_dir" ]; then
  echo -e "${RED}Blaster project directory not found:${NC} $project_dir" >&2
  exit 1
fi

if [ ! -s "$manifest" ]; then
  echo -e "${RED}Blaster manifest not found or empty:${NC} $manifest" >&2
  exit 1
fi

PYTHON3=${PYTHON3:-$(command -v python3 2>/dev/null || true)}
if [ -z "$PYTHON3" ]; then
  echo -e "${RED}python3 not found; cannot read Blaster manifest${NC}" >&2
  exit 1
fi

manifest_tmp=$(mktemp -d)
WS_LOCKDIR=""
ACTIVE_LAKE_WATCHDOG_PID=""
# DEF-G-10: PID of the shared-workspace build subshell while it runs. The
# parent owns the signal traps, so on INT/TERM it must forward them to this
# subshell's process group and reap it BEFORE the EXIT trap releases the
# workspace lock — otherwise the lock is freed while an orphaned subshell
# keeps building and a second runner can wipe the workspace mid-build.
BUILD_SUBSHELL_PID=""

terminate_active_lake() {
  local watchdog_pid="${ACTIVE_LAKE_WATCHDOG_PID:-}"
  local _=""
  [ -n "$watchdog_pid" ] || return 0

  # A non-foreground GNU timeout owns a dedicated process group. Terminate
  # that whole group so Lake's Lean/clang grandchildren cannot outlive an
  # outer SIGINT/SIGTERM. Fall back to the watchdog PID only for timeout
  # implementations that do not create the group.
  kill -TERM -- "-$watchdog_pid" 2>/dev/null || \
    kill -TERM "$watchdog_pid" 2>/dev/null || true
  for _ in $(seq 1 20); do
    kill -0 "$watchdog_pid" 2>/dev/null || break
    sleep 0.1
  done
  kill -KILL -- "-$watchdog_pid" 2>/dev/null || true
  wait "$watchdog_pid" 2>/dev/null || true
  ACTIVE_LAKE_WATCHDOG_PID=""
}

release_ws_lock() {
  local owner=""
  local owner_file=""
  [ -n "${WS_LOCKDIR:-}" ] || return 0
  owner_file="$WS_LOCKDIR/owner"
  if [ -f "$owner_file" ]; then
    IFS= read -r owner < "$owner_file" || true
  fi
  # Delete only a lock acquired by this runner. The empty-owner case covers a
  # signal between atomic directory creation and owner-file publication.
  if [ -z "$owner" ] || [ "$owner" = "$$" ]; then
    rm -f -- "$owner_file"
    rmdir "$WS_LOCKDIR" 2>/dev/null || true
  fi
  WS_LOCKDIR=""
}
cleanup() {
  terminate_active_lake
  if [ -n "${BUILD_SUBSHELL_PID:-}" ]; then
    # DEF-G-10: forward the signal to the build subshell's process group and
    # reap it before the workspace lock is released below.
    kill -TERM -- "-$BUILD_SUBSHELL_PID" 2>/dev/null ||
      kill -TERM "$BUILD_SUBSHELL_PID" 2>/dev/null || true
    wait "$BUILD_SUBSHELL_PID" 2>/dev/null || true
    BUILD_SUBSHELL_PID=""
  fi
  rm -rf "$manifest_tmp"
  release_ws_lock
  return 0
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

manifest_targets_file="$manifest_tmp/build-targets"
manifest_allowed_targets_file="$manifest_tmp/allowed-targets"

"$PYTHON3" - "$manifest" "$manifest_targets_file" "$manifest_allowed_targets_file" <<'PY'
import json
import sys

path, targets_path, allowed_targets_path = sys.argv[1:]
try:
    with open(path, "r", encoding="utf-8") as handle:
        manifest = json.load(handle)
except json.JSONDecodeError as exc:
    raise SystemExit(f"invalid Blaster manifest JSON: {exc}")
except OSError as exc:
    raise SystemExit(f"unable to read Blaster manifest: {exc}")

lean = manifest.get("lean", {})
if not isinstance(lean, dict):
    raise SystemExit("manifest lean must be an object")

targets = lean.get("buildTargets")
if not isinstance(targets, list) or not targets:
    raise SystemExit("manifest lean.buildTargets is missing or empty")

build_targets = []
for target in targets:
    if not isinstance(target, str) or not target:
        raise SystemExit("manifest lean.buildTargets must contain non-empty strings")
    build_targets.append(target)

root_target = lean.get("rootTarget")
allowed_targets = list(build_targets)
if root_target is not None:
    if not isinstance(root_target, str) or not root_target:
        raise SystemExit("manifest lean.rootTarget must be a non-empty string")
    allowed_targets.append(root_target)

with open(targets_path, "w", encoding="utf-8") as handle:
    for target in build_targets:
        print(target, file=handle)

with open(allowed_targets_path, "w", encoding="utf-8") as handle:
    for target in allowed_targets:
        print(target, file=handle)
PY

manifest_targets=()
while IFS= read -r target || [ -n "$target" ]; do
  manifest_targets+=("$target")
done < "$manifest_targets_file"

manifest_allowed_targets=()
while IFS= read -r target || [ -n "$target" ]; do
  manifest_allowed_targets+=("$target")
done < "$manifest_allowed_targets_file"

if [ "$#" -gt 0 ]; then
  targets=("$@")
else
  targets=("${manifest_targets[@]}")
fi

if [ "${#targets[@]}" -eq 0 ]; then
  echo -e "${RED}no Blaster Lake targets selected${NC}" >&2
  exit 1
fi

# Only evidence-bearing targets can create proof evidence: an explicit
# *.Theorems build (product) or the CabolBlaster.UniversalLift deep-pin
# rebuild (interfaces-freeze v1.1 §3.1). Focused modules, root convenience
# targets, and explicitly allowed extra targets cannot.
provenance_required=0
ul_evidence=0
for target in "${targets[@]}"; do
  case "$target" in
    *.Theorems) provenance_required=1 ;;
    CabolBlaster.UniversalLift) provenance_required=1; ul_evidence=1 ;;
  esac
done

# Extra-target overrides are refused on ANY evidence-bearing run
# (interfaces-freeze v1.1 §2 B1.1): a stamped run must build exactly the
# manifest-declared target set (plus the runner-level UniversalLift
# allowlist), never an ad-hoc override.
if [ "$provenance_required" -eq 1 ] && \
   { [ "${BLASTER_ALLOW_EXTRA_TARGETS:-0}" = "1" ] || \
     [ "${BLASTER_ALLOW_EXTRA_TARGETS:-0}" = "true" ]; }; then
  echo -e "${RED}BLASTER_ALLOW_EXTRA_TARGETS=1 is refused on evidence-bearing runs${NC}" >&2
  echo "Evidence-bearing targets (*.Theorems, CabolBlaster.UniversalLift) run with the manifest-declared target set only." >&2
  exit 2
fi

if [ "$#" -gt 0 ] && \
   [ "${BLASTER_ALLOW_EXTRA_TARGETS:-0}" != "1" ] && \
   [ "${BLASTER_ALLOW_EXTRA_TARGETS:-0}" != "true" ]; then
  for target in "${targets[@]}"; do
    # The runner allowlists exactly CabolBlaster.UniversalLift as the
    # UL-evidence target; no manifest edit or generator change is needed.
    [ "$target" = "CabolBlaster.UniversalLift" ] && continue
    found=0
    for allowed in "${manifest_allowed_targets[@]}"; do
      if [ "$target" = "$allowed" ]; then
        found=1
        break
      fi
    done
    if [ "$found" -eq 0 ]; then
      echo -e "${RED}Blaster Lake target is not declared by manifest:${NC} $target" >&2
      echo "allowed targets: ${manifest_allowed_targets[*]}" >&2
      exit 1
    fi
  done
fi

# UniversalLift evidence runs must name the residual bank whose committed
# deep-pin modules were copied into the generated project (freeze v1.1 §3.1).
if [ "$ul_evidence" -eq 1 ]; then
  if [ -z "${BLASTER_DEEP_PIN_BANK:-}" ]; then
    echo -e "${RED}UniversalLift evidence run requires BLASTER_DEEP_PIN_BANK (e.g. 04)${NC}" >&2
    echo "The committed deep-pin modules must be copied into <project>/CabolBlaster/ before this run." >&2
    exit 2
  fi
  case "$BLASTER_DEEP_PIN_BANK" in
    01|04|05|07|08|09|10) ;;
    *)
      echo -e "${RED}BLASTER_DEEP_PIN_BANK is not a residual deep-pin bank:${NC} $BLASTER_DEEP_PIN_BANK" >&2
      echo "residual banks: 01 04 05 07 08 09 10" >&2
      exit 2
      ;;
  esac
  if [ ! -d "$REPO_ROOT/test/blaster_bank${BLASTER_DEEP_PIN_BANK}_deep_pin" ]; then
    echo -e "${RED}committed deep-pin modules not found:${NC} test/blaster_bank${BLASTER_DEEP_PIN_BANK}_deep_pin" >&2
    exit 2
  fi
fi

BLASTER_LAKE_TIMEOUT_SECONDS=${BLASTER_LAKE_TIMEOUT_SECONDS:-1200}
LAKE=${LAKE:-$(command -v lake 2>/dev/null || true)}
LAKE_CMD=()
force_nix_lake=0
if [ "${USE_NIX_LAKE:-0}" = "1" ] || [ "${USE_NIX_LAKE:-0}" = "true" ]; then
  force_nix_lake=1
fi

if [ "$dry_run" = "1" ] || [ "$dry_run" = "true" ]; then
  LAKE_CMD=(lake)
elif [ "$force_nix_lake" -eq 1 ]; then
  if ! command -v nix >/dev/null 2>&1; then
    echo -e "${RED}USE_NIX_LAKE requested but nix is not available${NC}" >&2
    exit 1
  fi
  LAKE_CMD=(nix develop "$REPO_ROOT" --command lake)
  if [ "${BLASTER_LAKE_QUIET_NIX_FALLBACK:-0}" != "1" ] && \
     [ "${BLASTER_LAKE_QUIET_NIX_FALLBACK:-0}" != "true" ]; then
    echo -e "${YELLOW}using flake dev shell for Blaster Lake via USE_NIX_LAKE${NC}" >&2
  fi
elif [ -n "$LAKE" ]; then
  if [ ! -x "$LAKE" ] && ! command -v "$LAKE" >/dev/null 2>&1; then
    echo -e "${RED}lake executable not found:${NC} $LAKE" >&2
    exit 1
  fi
  LAKE_CMD=("$LAKE")
elif command -v nix >/dev/null 2>&1; then
  LAKE_CMD=(nix develop "$REPO_ROOT" --command lake)
  if [ "${BLASTER_LAKE_QUIET_NIX_FALLBACK:-0}" != "1" ] && \
     [ "${BLASTER_LAKE_QUIET_NIX_FALLBACK:-0}" != "true" ]; then
    echo -e "${YELLOW}lake not found on PATH; using flake dev shell via nix develop${NC}" >&2
  fi
else
  echo -e "${RED}lake not found and nix fallback unavailable${NC}" >&2
  exit 1
fi

run_lake() {
  local label=$1
  shift
  if [ "$dry_run" = "1" ] || [ "$dry_run" = "true" ]; then
    printf 'DRY-RUN %s:' "$label"
    printf ' %q' "$@"
    printf '\n'
    profile_record "$label" "dry-run" 0 "$@"
    return 0
  fi

  local start_ms=0
  local end_ms=0
  local elapsed_ms=0
  local status=0
  if profile_enabled; then
    start_ms=$(monotonic_ms)
  fi

  if command -v timeout >/dev/null 2>&1; then
    # GNU timeout's default mode creates a process group and signals the full
    # Lake tree at the wall-clock bound. Track that watchdog so the EXIT trap
    # can also terminate the group when this runner receives SIGINT/SIGTERM.
    timeout -k 5s "${BLASTER_LAKE_TIMEOUT_SECONDS}s" "$@" &
    ACTIVE_LAKE_WATCHDOG_PID=$!
    # [build_in_project] and [build_in_shared_workspace] run in subshells.
    # Install handlers here because Bash resets inherited caught traps in a
    # subshell. The handler owns the watchdog PID in this same shell.
    trap 'terminate_active_lake; exit 130' INT
    trap 'terminate_active_lake; exit 143' TERM
    if wait "$ACTIVE_LAKE_WATCHDOG_PID"; then
      status=0
    else
      status=$?
    fi
    ACTIVE_LAKE_WATCHDOG_PID=""
    trap 'exit 130' INT
    trap 'exit 143' TERM
    if [ "$status" -eq 124 ]; then
      echo -e "${RED}Blaster Lake ${label} timed out after ${BLASTER_LAKE_TIMEOUT_SECONDS}s:${NC} $*" >&2
    fi
    if profile_enabled; then
      end_ms=$(monotonic_ms)
      elapsed_ms=$((end_ms - start_ms))
      profile_record "$label" "$status" "$elapsed_ms" "$@"
    fi
    return "$status"
  fi

  # Unbounded lake without a wall-clock watchdog is unsafe for CI/product.
  # Require timeout(1) unless explicitly opted into investigation mode.
  if truthy "${BLASTER_ALLOW_UNBOUNDED_LAKE:-0}"; then
    echo -e "${YELLOW}timeout not found; BLASTER_ALLOW_UNBOUNDED_LAKE=1 — running without wall-clock limit${NC}" >&2
    if "$@"; then
      status=0
    else
      status=$?
    fi
    if profile_enabled; then
      end_ms=$(monotonic_ms)
      elapsed_ms=$((end_ms - start_ms))
      profile_record "$label" "$status" "$elapsed_ms" "$@"
    fi
    return "$status"
  fi
  echo -e "${RED}timeout not found; refusing unbounded Blaster Lake ${label}${NC}" >&2
  echo "Install GNU coreutils timeout, or set BLASTER_ALLOW_UNBOUNDED_LAKE=1 for investigation only." >&2
  return 127
}

emit_blaster_provenance_stamp() {
  local workspace=$1
  local command=(
    "$PYTHON3" "$SCRIPT_DIR/blaster_provenance.py" emit
    --project-dir "$workspace"
    --repo "$REPO_ROOT"
    --digest-file "$manifest_tmp/provenance-digest"
    --proof-tool-identity "$manifest_tmp/proof-tool.json"
    --generator "$BLASTER_GENERATOR_RESOLVED"
  )
  if [ "$ul_evidence" -eq 1 ]; then
    command+=(--deep-pin-bank "$BLASTER_DEEP_PIN_BANK")
  fi
  if truthy "${BLASTER_LAKE_PREP_CEK:-0}"; then
    command+=(--prep-cek-patch "$REPO_ROOT/scripts/blaster_prep_cek.patch")
  fi
  "${command[@]}"
}

resolve_blaster_proof_tool() {
  [ "$provenance_required" -eq 1 ] || return 0
  if [ -z "${BLASTER_NIX_PROOF_TOOLS:-}" ]; then
    echo -e "${RED}evidence-bearing runs require the current pinned Nix proof tools${NC}" >&2
    echo "Set BLASTER_NIX_PROOF_TOOLS to: nix build .#blaster-proof-tools --no-link --print-out-paths" >&2
    return 1
  fi
  "$PYTHON3" "$SCRIPT_DIR/blaster_provenance.py" resolve-tool \
    --repo "$REPO_ROOT" \
    --proof-tools-root "$BLASTER_NIX_PROOF_TOOLS" \
    --lake "$LAKE" \
    --output "$manifest_tmp/proof-tool.json" >/dev/null
}

resolve_blaster_generator() {
  # interfaces-freeze v1.1 §1: the stamp seals the exact cabol executable that
  # produced the generated tree. Resolve it before any stamp is emitted.
  [ "$provenance_required" -eq 1 ] || return 0
  local generator=""
  if [ -n "${BLASTER_GENERATOR:-}" ]; then
    generator=$BLASTER_GENERATOR
  elif command -v cabol >/dev/null 2>&1; then
    generator=$(command -v cabol)
  elif [ -x "$REPO_ROOT/_build/default/src/cabol.exe" ]; then
    generator=$REPO_ROOT/_build/default/src/cabol.exe
  elif [ -x "$REPO_ROOT/_build/install/default/bin/cabol" ]; then
    generator=$REPO_ROOT/_build/install/default/bin/cabol
  else
    echo -e "${RED}evidence-bearing runs require the cabol generator executable${NC}" >&2
    echo "Set BLASTER_GENERATOR to the cabol binary that produced the generated tree." >&2
    return 1
  fi
  if [ ! -x "$generator" ]; then
    echo -e "${RED}cabol generator is not executable:${NC} $generator" >&2
    return 1
  fi
  BLASTER_GENERATOR_RESOLVED=$(CDPATH= cd -- "$(dirname -- "$generator")" && pwd)/$(basename -- "$generator")
}

remove_prior_theorem_object() {
  local workspace=$1
  [ "$provenance_required" -eq 1 ] || return 0
  rm -f -- \
    "$workspace/.lake/build/lib/lean/CabolBlaster/Theorems.olean" \
    "$workspace/.lake/build/lib/lean/CabolBlaster/Theorems.ilean"
  if [ "$ul_evidence" -eq 1 ]; then
    rm -f -- \
      "$workspace/.lake/build/lib/lean/CabolBlaster/UniversalLift.olean" \
      "$workspace/.lake/build/lib/lean/CabolBlaster/UniversalLift.ilean"
  fi
}

emit_blaster_completion() {
  local workspace=$1
  local digest=""
  local command=()
  local target=""
  [ "$provenance_required" -eq 1 ] || return 0
  if [ ! -s "$manifest_tmp/provenance-digest" ]; then
    echo -e "${RED}missing pre-build Blaster provenance digest${NC}" >&2
    return 1
  fi
  IFS= read -r digest < "$manifest_tmp/provenance-digest"
  command=(
    "$PYTHON3" "$SCRIPT_DIR/blaster_provenance.py" complete
    --project-dir "$workspace"
    --repo "$REPO_ROOT"
    --provenance-digest "$digest"
    --proof-tool-identity "$manifest_tmp/proof-tool.json"
    --generator "$BLASTER_GENERATOR_RESOLVED"
  )
  if [ "$ul_evidence" -eq 1 ]; then
    command+=(--deep-pin-bank "$BLASTER_DEEP_PIN_BANK")
  fi
  if truthy "${BLASTER_LAKE_PREP_CEK:-0}"; then
    command+=(--prep-cek-patch "$REPO_ROOT/scripts/blaster_prep_cek.patch")
  fi
  for target in "${targets[@]}"; do
    command+=(--target "$target")
  done
  "${command[@]}"
}

finish_blaster_run() {
  local workspace=$1
  echo -e "${GREEN}✓ Blaster manifest Lake targets complete:${NC} ${targets[*]}"
  if [ "$dry_run" != "1" ] && [ "$dry_run" != "true" ]; then
    emit_blaster_completion "$workspace"
  fi
}

patch_prep_trace() {
  local workspace=$1
  local prep="$workspace/.lake/packages/PlutusCore/PlutusCore/UPLC/PreProcess.lean"

  if ! truthy "${BLASTER_LAKE_PREP_TRACE:-0}"; then
    return 0
  fi
  if [ "$dry_run" = "1" ] || [ "$dry_run" = "true" ]; then
    return 0
  fi

  if [ ! -f "$prep" ]; then
    echo -e "${RED}cannot enable BLASTER_LAKE_PREP_TRACE; PreProcess.lean not found:${NC} $prep" >&2
    return 1
  fi

  if grep -qF "[cabol-prep-profile]" "$prep"; then
    echo -e "${YELLOW}BLASTER_LAKE_PREP_TRACE already present:${NC} $prep" >&2
    return 0
  fi

  "$PYTHON3" - "$prep" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")
replacements = [
    (
        "def preprocessImp : CommandElab := fun stx => do\n"
        "  let (propDecl, execDecl, structDef, structDescr, structInst) ←\n",
        "def preprocessImp : CommandElab := fun stx => do\n"
        "  logInfo s!\"[cabol-prep-profile] start #prep_uplc\"\n"
        "  let (propDecl, execDecl, structDef, structDescr, structInst) ←\n",
    ),
    (
        "        let plutusScript ← validUplcProg stx[2]\n"
        "        let app ← mkUplcApply stx plutusScript\n"
        "        let (e, _) ← Optimize.main app|>.run default\n"
        "        let t ← inferType e\n",
        "        logInfo s!\"[cabol-prep-profile] resolving PlutusScript definition\"\n"
        "        let plutusScript ← validUplcProg stx[2]\n"
        "        logInfo s!\"[cabol-prep-profile] building CEK application\"\n"
        "        let app ← mkUplcApply stx plutusScript\n"
        "        logInfo s!\"[cabol-prep-profile] begin Optimize.main\"\n"
        "        let (e, _) ← Optimize.main app|>.run default\n"
        "        logInfo s!\"[cabol-prep-profile] finished Optimize.main\"\n"
        "        logInfo s!\"[cabol-prep-profile] inferring optimized expression type\"\n"
        "        let t ← inferType e\n",
    ),
    (
        "        return (propDef, execDef, structDef, structDescr, structInst)\n"
        "  modifyEnv (addNoncomputable · propDecl.definitionVal!.name)\n"
        "  liftCoreM <| addDecl propDecl\n"
        "  liftCoreM <| addAndCompile execDecl\n"
        "  liftCoreM <| addAndCompile structDef\n"
        "  liftCoreM <| modifyEnv (λ env => registerStructure env structDescr)\n"
        "  modifyEnv (addNoncomputable · structInst.definitionVal!.name)\n"
        "  liftCoreM <| addDecl structInst\n",
        "        logInfo s!\"[cabol-prep-profile] prepared generated declarations\"\n"
        "        return (propDef, execDef, structDef, structDescr, structInst)\n"
        "  logInfo s!\"[cabol-prep-profile] adding noncomputable prop declaration\"\n"
        "  modifyEnv (addNoncomputable · propDecl.definitionVal!.name)\n"
        "  liftCoreM <| addDecl propDecl\n"
        "  logInfo s!\"[cabol-prep-profile] compiling executable declaration\"\n"
        "  liftCoreM <| addAndCompile execDecl\n"
        "  logInfo s!\"[cabol-prep-profile] compiling PrepUPLC structure\"\n"
        "  liftCoreM <| addAndCompile structDef\n"
        "  liftCoreM <| modifyEnv (λ env => registerStructure env structDescr)\n"
        "  modifyEnv (addNoncomputable · structInst.definitionVal!.name)\n"
        "  liftCoreM <| addDecl structInst\n"
        "  logInfo s!\"[cabol-prep-profile] finished #prep_uplc\"\n",
    ),
]

for old, new in replacements:
    if old not in text:
        raise SystemExit(f"unable to patch {path}: expected snippet not found")
    text = text.replace(old, new, 1)

path.write_text(text, encoding="utf-8")
PY

  echo -e "${YELLOW}enabled #prep_uplc phase trace:${NC} $prep" >&2
}

patch_prep_checkpoint() {
  local workspace=$1
  local chunk=${BLASTER_LAKE_PREP_CHECKPOINT_CHUNK:-}
  local prep="$workspace/.lake/packages/PlutusCore/PlutusCore/UPLC/PreProcess.lean"

  if [ -z "$chunk" ]; then
    return 0
  fi
  if [ "$dry_run" = "1" ] || [ "$dry_run" = "true" ]; then
    return 0
  fi
  case "$chunk" in
    ''|*[!0-9]*)
      echo -e "${RED}BLASTER_LAKE_PREP_CHECKPOINT_CHUNK must be a positive integer:${NC} $chunk" >&2
      return 1
      ;;
  esac
  if [ "$chunk" -le 0 ]; then
    echo -e "${RED}BLASTER_LAKE_PREP_CHECKPOINT_CHUNK must be positive:${NC} $chunk" >&2
    return 1
  fi

  if [ ! -f "$prep" ]; then
    echo -e "${RED}cannot enable BLASTER_LAKE_PREP_CHECKPOINT_CHUNK; PreProcess.lean not found:${NC} $prep" >&2
    return 1
  fi

  if grep -qF "def cabolPrepCheckpointChunk : Nat := $chunk" "$prep"; then
    echo -e "${YELLOW}BLASTER_LAKE_PREP_CHECKPOINT_CHUNK already present:${NC} $prep" >&2
    return 0
  fi
  if grep -qF "cabolPrepCheckpointChunk" "$prep"; then
    echo -e "${RED}cannot enable BLASTER_LAKE_PREP_CHECKPOINT_CHUNK; incompatible prior checkpoint patch is already present:${NC} $prep" >&2
    echo "use a fresh generated Blaster workspace or reset the generated dependency checkout" >&2
    return 1
  fi

  "$PYTHON3" - "$prep" "$chunk" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
chunk = int(sys.argv[2])
text = path.read_text(encoding="utf-8")

def replace_once(old: str, new: str) -> None:
    global text
    if old not in text:
        raise SystemExit(f"unable to patch {path}: expected snippet not found")
    text = text.replace(old, new, 1)

replace_once(
    "def parseMaxSteps : TSyntax `uplcMaxSteps → TermElabM Nat\n"
    "  | `(uplcMaxSteps | $n:num) => return n.getNat\n"
    "  | _ => throwUnsupportedSyntax\n\n",
    "def parseMaxSteps : TSyntax `uplcMaxSteps → TermElabM Nat\n"
    "  | `(uplcMaxSteps | $n:num) => return n.getNat\n"
    "  | _ => throwUnsupportedSyntax\n\n"
    f"def cabolPrepCheckpointChunk : Nat := {chunk}\n\n"
    "def cabolRunStepsDefault (sigma : PlutusCore.UPLC.CekMachine.State) (n : Nat) : PlutusCore.UPLC.CekMachine.State :=\n"
    "  runSteps default sigma n\n\n"
    "def cabolRunStepsCheckpoint (sigma : PlutusCore.UPLC.CekMachine.State) (n : Nat) : PlutusCore.UPLC.CekMachine.State :=\n"
    "  match n, sigma with\n"
    "  | _, PlutusCore.UPLC.CekMachine.State.Halt _ => sigma\n"
    "  | _, PlutusCore.UPLC.CekMachine.State.Error => sigma\n"
    "  | 0, _ => sigma\n"
    "  | Nat.succ remaining, _ => cabolRunStepsCheckpoint (step default sigma) remaining\n\n"
    "def cabolInitialProgramState (p : UPLC.Term.Program) (params : List UPLC.Term.Term) : PlutusCore.UPLC.CekMachine.State :=\n"
    "  match p with\n"
    "  | UPLC.Term.Program.Program _ body =>\n"
    "      initialState (applyParams body params)\n\n"
    "def cabolValidFunType (t : Expr) : TermElabM Bool := do\n"
    "  Meta.forallTelescope t fun _ ret =>\n"
    "    match ret with\n"
    "    | Expr.app (Expr.const ``List _) (Expr.const ``UPLC.Term.Term _) => return true\n"
    "    | _ => return false\n\n"
    "def cabolValidConversionFun (f : Syntax) : TermElabM (Option Expr) := do\n"
    "  match f.getOptional? with\n"
    "  | none => return none\n"
    "  | some f' =>\n"
    "     let some conv ← resolveId? f' |\n"
    "       throwErrorAt f' m!\"unknown constant '{.ofConstName f'.getId}'\"\n"
    "     let ConstantInfo.defnInfo info ← getConstInfo conv.constName! |\n"
    "       throwErrorAt f' m!\"unknown definition '{.ofConstName f'.getId}'\"\n"
    "     if !(← cabolValidFunType info.type) then\n"
    "       throwErrorAt f' m!\"invalid input conversion fun type '{info.type}'\"\n"
    "     return conv\n\n"
    "def cabolMkUplcApplyWithFuel (stx : Syntax) (plutusScript : Expr) (unit : Nat) : TermElabM Expr := do\n"
    "  let cekExec := Lean.mkConst ``cekExecuteProgram\n"
    "  let termType := Lean.mkConst ``UPLC.Term.Term\n"
    "  let uplcProg := mkProj ``PlutusScript 1 plutusScript\n"
    "  match (← cabolValidConversionFun stx[3]) with\n"
    "  | none => return mkApp3 cekExec uplcProg (mkApp (Lean.mkConst ``List.nil) termType) (mkNatLit unit)\n"
    "  | some f =>\n"
    "       Meta.lambdaTelescope (← Meta.etaExpand f) fun xs _ =>\n"
    "         mkLambdaFVars xs (mkApp3 cekExec uplcProg (mkAppN f xs) (mkNatLit unit))\n\n"
    "def cabolMkInitialCekState (stx : Syntax) (plutusScript : Expr) : TermElabM Expr := do\n"
    "  let termType := Lean.mkConst ``UPLC.Term.Term\n"
    "  let uplcProg := mkProj ``PlutusScript 1 plutusScript\n"
    "  let initial := Lean.mkConst ``cabolInitialProgramState\n"
    "  match (← cabolValidConversionFun stx[3]) with\n"
    "  | none => return mkApp2 initial uplcProg (mkApp (Lean.mkConst ``List.nil) termType)\n"
    "  | some f =>\n"
    "       Meta.lambdaTelescope (← Meta.etaExpand f) fun xs _ =>\n"
    "         mkLambdaFVars xs (mkApp2 initial uplcProg (mkAppN f xs))\n\n"
    "def cabolWrapRunStepsOverResult (e : Expr) (unit : Nat) : TermElabM Expr := do\n"
    "  let t ← inferType e\n"
    "  match t with\n"
    "  | Expr.forallE .. =>\n"
    "      Meta.lambdaTelescope (← Meta.etaExpand e) fun xs body => do\n"
    "        mkLambdaFVars xs (mkApp2 (Lean.mkConst ``cabolRunStepsDefault) body (mkNatLit unit))\n"
    "  | _ =>\n"
    "      return mkApp2 (Lean.mkConst ``cabolRunStepsDefault) e (mkNatLit unit)\n\n"
    "def cabolWrapCheckpointRunStepsOverResult (e : Expr) (unit : Nat) : TermElabM Expr := do\n"
    "  let t ← inferType e\n"
    "  match t with\n"
    "  | Expr.forallE .. =>\n"
    "      Meta.lambdaTelescope (← Meta.etaExpand e) fun xs body => do\n"
    "        mkLambdaFVars xs (mkApp2 (Lean.mkConst ``cabolRunStepsCheckpoint) body (mkNatLit unit))\n"
    "  | _ =>\n"
    "      return mkApp2 (Lean.mkConst ``cabolRunStepsCheckpoint) e (mkNatLit unit)\n\n"
    "def cabolResetPrepChunkEnv (env : TranslateEnv) : TranslateEnv :=\n"
    "  { smtEnv := default,\n"
    "    optEnv := { env.optEnv with\n"
    "      localRewriteCache := Std.HashMap.emptyWithCapacity,\n"
    "      rootRewriteCache := Std.HashMap.emptyWithCapacity,\n"
    "      rootFVarIds := Std.HashSet.emptyWithCapacity,\n"
    "      optimizeTransitionCount := 0,\n"
    "      hypothesisContext := default,\n"
    "      matchInContext := Std.HashMap.emptyWithCapacity,\n"
    "      recFunCache := Std.HashSet.emptyWithCapacity,\n"
    "      options := default,\n"
    "      restart := false,\n"
    "      ctx := default } }\n\n"
    "partial def cabolOptimizePrepLoop (remaining : Nat) (current : Expr) (env : TranslateEnv) : TermElabM (Expr × TranslateEnv) := do\n"
    "  if remaining == 0 then\n"
    "    return (current, env)\n"
    "  else\n"
    "    let step := Nat.min cabolPrepCheckpointChunk remaining\n"
    "    logInfo s!\"[cabol-prep-checkpoint] optimize chunk step={step} remaining={remaining}\"\n"
    "    let next ←\n"
    "      if remaining <= cabolPrepCheckpointChunk then\n"
    "        cabolWrapRunStepsOverResult current step\n"
    "      else\n"
    "        cabolWrapCheckpointRunStepsOverResult current step\n"
    "    let (optimized, env) ← Optimize.main next|>.run (cabolResetPrepChunkEnv env)\n"
    "    cabolOptimizePrepLoop (remaining - step) optimized env\n\n"
    "def cabolOptimizePrepWithCheckpoints (stx : Syntax) (plutusScript : Expr) (totalFuel : Nat) : TermElabM Expr := do\n"
    "  if totalFuel <= cabolPrepCheckpointChunk then\n"
    "    let app ← cabolMkUplcApplyWithFuel stx plutusScript totalFuel\n"
    "    let (e, _) ← Optimize.main app|>.run default\n"
    "    return e\n"
    "  else\n"
    "    logInfo s!\"[cabol-prep-checkpoint] chunk={cabolPrepCheckpointChunk} total={totalFuel}\"\n"
    "    let initial ← cabolMkInitialCekState stx plutusScript\n"
    "    let firstStep ← cabolWrapCheckpointRunStepsOverResult initial cabolPrepCheckpointChunk\n"
    "    let (first, env) ← Optimize.main firstStep|>.run default\n"
    "    let (e, _) ← cabolOptimizePrepLoop (totalFuel - cabolPrepCheckpointChunk) first env\n"
    "    return e\n\n",
)

replace_once(
    "        let (e, _) ← Optimize.main app|>.run default\n",
    "        let totalFuel ← parseMaxSteps ⟨stx[4]⟩\n"
    "        let e ← cabolOptimizePrepWithCheckpoints stx plutusScript totalFuel\n",
)

replace_once(
    "    mkUplcApply (stx : Syntax) (plutusScript : Expr) : TermElabM Expr := do\n"
    "      let unit ← parseMaxSteps ⟨stx[4]⟩\n"
    "      -- validate that Type(f) := α₁ → .. → αₙ → List Term` ∧\n"
    "      --  ∀ i ∈ [1..inputs.size], Type(inputs[i]!) = αᵢ\n"
    "      let cekExec := Lean.mkConst ``cekExecuteProgram\n"
    "      let termType := Lean.mkConst ``UPLC.Term.Term\n"
    "      let uplcProg := mkProj ``PlutusScript 1 plutusScript\n"
    "      match (← validConversionFun stx[3]) with\n"
    "      | none => return mkApp3 cekExec uplcProg (mkApp (Lean.mkConst ``List.nil) termType) (mkNatLit unit)\n"
    "      | some f =>\n"
    "           Meta.lambdaTelescope (← Meta.etaExpand f) fun xs _ =>\n"
    "             mkLambdaFVars xs (mkApp3 cekExec uplcProg (mkAppN f xs) (mkNatLit unit))\n",
    "    mkUplcApply (stx : Syntax) (plutusScript : Expr) : TermElabM Expr := do\n"
    "      let unit ← parseMaxSteps ⟨stx[4]⟩\n"
    "      cabolMkUplcApplyWithFuel stx plutusScript unit\n",
)

path.write_text(text, encoding="utf-8")
PY

  echo -e "${YELLOW}enabled #prep_uplc checkpointing:${NC} $prep (chunk=$chunk)" >&2
}

# The pinned named-variable evaluator predates PV11. The Nix package
# includes the same backport. Check the entire patch on reused sources.
patch_pv11() {
  local workspace=$1 pkg="$1/.lake/packages/PlutusCore"
  local patch="$REPO_ROOT/scripts/blaster_pv11.patch"
  if truthy "$dry_run"; then return 0; fi
  if [ -d "$workspace/vendor/PlutusCore" ]; then pkg="$workspace/vendor/PlutusCore"; fi
  # Synthetic runner tests may have no Lean sources.
  if [ ! -f "$pkg/PlutusCore/UPLC/FlatEncoding/Basic.lean" ]; then return 0; fi
  apply_pv11_patch "$pkg" "$patch" || return 1
  apply_pv11_patch "$(dirname "$pkg")/CardanoLedgerApi" "$REPO_ROOT/scripts/blaster_txout_pv11.patch"
}

apply_pv11_patch() {
  local pkg=$1 patch=$2
  (
    cd "$pkg" || exit 1
    export GIT_CEILING_DIRECTORIES="$(dirname "$PWD")"
    if git apply --reverse --check "$patch" 2>/dev/null; then exit 0; fi
    git apply "$patch" || exit 1
    git apply --reverse --check "$patch"
  )
}

patch_prep_cek() {
  local workspace=$1
  local pkg="$workspace/.lake/packages/PlutusCore"
  local prep="$pkg/PlutusCore/UPLC/PreProcess.lean"
  local patch="$REPO_ROOT/scripts/blaster_prep_cek.patch"

  if ! truthy "${BLASTER_LAKE_PREP_CEK:-0}"; then
    return 0
  fi
  if [ "$dry_run" = "1" ] || [ "$dry_run" = "true" ]; then
    return 0
  fi
  if truthy "${BLASTER_LAKE_PREP_TRACE:-0}" || [ -n "${BLASTER_LAKE_PREP_CHECKPOINT_CHUNK:-}" ]; then
    echo -e "${RED}BLASTER_LAKE_PREP_CEK is incompatible with BLASTER_LAKE_PREP_TRACE and BLASTER_LAKE_PREP_CHECKPOINT_CHUNK${NC}" >&2
    return 1
  fi
  if [ ! -f "$prep" ]; then
    echo -e "${RED}cannot enable BLASTER_LAKE_PREP_CEK; PreProcess.lean not found:${NC} $prep" >&2
    return 1
  fi
  if [ ! -f "$patch" ]; then
    echo -e "${RED}cannot enable BLASTER_LAKE_PREP_CEK; patch file not found:${NC} $patch" >&2
    return 1
  fi
  if grep -qF "cabolOptimizePrepSpecialized" "$prep"; then
    echo -e "${YELLOW}BLASTER_LAKE_PREP_CEK already present:${NC} $prep" >&2
    return 0
  fi
  if ! ( cd "$pkg" && GIT_CEILING_DIRECTORIES="$workspace" git apply --unidiff-zero --check "$patch" ); then
    echo -e "${RED}cannot enable BLASTER_LAKE_PREP_CEK; patch did not apply cleanly:${NC} $prep" >&2
    echo "use a fresh generated Blaster workspace or reset the generated dependency checkout" >&2
    return 1
  fi
  ( cd "$pkg" && GIT_CEILING_DIRECTORIES="$workspace" git apply --unidiff-zero "$patch" )

  echo -e "${YELLOW}enabled #prep_uplc specialized CEK preparation:${NC} $prep" >&2
}

patch_lake_tstack() {
  local workspace=$1
  local stack_kb="${BLASTER_LAKE_TSTACK_KB:-}"
  local lakefile="$workspace/lakefile.lean"

  if [ -z "$stack_kb" ]; then
    return 0
  fi
  if ! [[ "$stack_kb" =~ ^[0-9]+$ ]] || [ "$stack_kb" -eq 0 ]; then
    echo -e "${RED}BLASTER_LAKE_TSTACK_KB must be a positive integer:${NC} $stack_kb" >&2
    return 2
  fi
  if [ "$dry_run" = "1" ] || [ "$dry_run" = "true" ]; then
    return 0
  fi
  if [ ! -f "$lakefile" ]; then
    echo -e "${RED}cannot set BLASTER_LAKE_TSTACK_KB; lakefile.lean not found:${NC} $lakefile" >&2
    return 1
  fi

  "$PYTHON3" - "$lakefile" "$stack_kb" <<'PY'
from pathlib import Path
import re
import sys

path = Path(sys.argv[1])
stack_kb = sys.argv[2]
text = path.read_text(encoding="utf-8")
arg = f'--tstack={stack_kb}'

if re.search(r'--tstack=[0-9]+', text):
    text = re.sub(r'--tstack=[0-9]+', arg, text, count=1)
else:
    anchor = 'lean_lib «CabolBlaster» where\n'
    if anchor not in text:
        raise SystemExit(f"root CabolBlaster library stanza not found: {path}")
    text = text.replace(
        anchor,
        anchor + f'  moreLeanArgs := #["{arg}"]\n',
        1,
    )

path.write_text(text, encoding="utf-8")
PY

  echo -e "${YELLOW}enabled Lean thread stack: ${stack_kb} KiB (${lakefile})${NC}" >&2
}

patch_prep_cek_legacy_list_cases() {
  local workspace=$1
  local prep="$workspace/.lake/packages/PlutusCore/PlutusCore/UPLC/PreProcess.lean"
  local profile=full

  if ! truthy "${BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES:-0}"; then
    return 0
  fi
  if [ "$dry_run" = "1" ] || [ "$dry_run" = "true" ]; then
    return 0
  fi
  if [ ! -f "$prep" ]; then
    echo -e "${RED}cannot enable BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES; PreProcess.lean not found:${NC} $prep" >&2
    return 1
  fi
  if ! grep -qF "cabolOptimizePrepSpecialized" "$prep"; then
    echo -e "${RED}cannot enable BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES; specialized CEK prep patch is not present:${NC} $prep" >&2
    echo "set BLASTER_LAKE_PREP_CEK=1 for fresh generated projects" >&2
    return 1
  fi
  if truthy "${BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES_DATA_ONLY:-0}"; then
    profile=data-only
  fi

  local data_done=0 pair_done=0
  grep -qF "return .done (cabolMkDataListCaseState xs onCons onNil)" "$prep" && data_done=1
  grep -qF "return .done (cabolMkPairDataListCaseState xs onCons onNil)" "$prep" && pair_done=1
  if [ "$data_done" = "1" ] &&
     { [ "$profile" = "data-only" ] || [ "$pair_done" = "1" ]; }; then
    echo -e "${YELLOW}BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES already present (profile=${profile}):${NC} $prep" >&2
    return 0
  fi

  if ! "$PYTHON3" \
      "$REPO_ROOT/scripts/apply_blaster_prep_cek_legacy_profile.py" \
      "$profile" "$prep"; then
    echo -e "${RED}cannot enable BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES; production profile transformation failed:${NC} $prep" >&2
    return 1
  fi

  if [ "$profile" = "data-only" ]; then
    echo -e "${YELLOW}enabled #prep_uplc legacy DataList-only SHALLOW case preparation (continueValue branches; Pair residual kept):${NC} $prep" >&2
  else
    echo -e "${YELLOW}enabled #prep_uplc legacy DataList/PairDataList case preparation:${NC} $prep" >&2
  fi
}

patch_prep_cek_trace() {
  local workspace=$1
  local prep="$workspace/.lake/packages/PlutusCore/PlutusCore/UPLC/PreProcess.lean"

  if ! truthy "${BLASTER_LAKE_PREP_CEK_TRACE:-0}"; then
    return 0
  fi
  if [ "$dry_run" = "1" ] || [ "$dry_run" = "true" ]; then
    return 0
  fi
  if [ ! -f "$prep" ]; then
    echo -e "${RED}cannot enable BLASTER_LAKE_PREP_CEK_TRACE; PreProcess.lean not found:${NC} $prep" >&2
    return 1
  fi
  if grep -qF "[cabol-prep-cek-trace]" "$prep"; then
    echo -e "${YELLOW}BLASTER_LAKE_PREP_CEK_TRACE already present:${NC} $prep" >&2
    return 0
  fi
  if ! grep -qF "cabolOptimizePrepSpecialized" "$prep"; then
    echo -e "${RED}cannot enable BLASTER_LAKE_PREP_CEK_TRACE; specialized CEK prep patch is not present:${NC} $prep" >&2
    echo "set BLASTER_LAKE_PREP_CEK=1 for fresh generated projects" >&2
    return 1
  fi

  "$PYTHON3" - "$prep" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")

def replace_once(old: str, new: str) -> None:
    global text
    if old not in text:
        raise SystemExit(f"unable to patch {path}: expected snippet not found")
    text = text.replace(old, new, 1)

replace_once(
    "partial def cabolRunCekStep (remaining : Nat) (sigma : Expr) : TermElabM cabolCekAction := do\n"
    "  let sigma ← whnf sigma\n",
    "partial def cabolRunCekStep (remaining : Nat) (sigma : Expr) : TermElabM cabolCekAction := do\n"
    "  let sigma ← whnf sigma\n"
    "  if remaining % 250 == 0 then\n"
    "    logInfo s!\"[cabol-prep-cek-trace] step remaining={remaining} head={cabolExprHead? sigma} depth={sigma.approxDepth.toNat}\"\n",
)

replace_once(
    "partial def cabolOptimizePrepSpecialized (stx : Syntax) (plutusScript : Expr) (totalFuel : Nat) : TermElabM Expr := do\n"
    "  logInfo s!\"[cabol-prep-cek] specialized fuel={totalFuel}\"\n"
    "  let initial ← cabolMkInitialCekStateSpecialized stx plutusScript\n"
    "  let result ← do\n"
    "    let t ← inferType initial\n"
    "    match t with\n"
    "    | Expr.forallE .. =>\n"
    "        Meta.lambdaTelescope (← Meta.etaExpand initial) fun xs body => do\n"
    "          let result ← cabolRunCek totalFuel body\n"
    "          mkLambdaFVars xs result\n"
    "    | _ => cabolRunCek totalFuel initial\n"
    "  return result\n",
    "partial def cabolOptimizePrepSpecialized (stx : Syntax) (plutusScript : Expr) (totalFuel : Nat) : TermElabM Expr := do\n"
    "  logInfo s!\"[cabol-prep-cek] specialized fuel={totalFuel}\"\n"
    "  logInfo s!\"[cabol-prep-cek-trace] building initial state fuel={totalFuel}\"\n"
    "  let start ← IO.monoMsNow\n"
    "  let initial ← cabolMkInitialCekStateSpecialized stx plutusScript\n"
    "  let built ← IO.monoMsNow\n"
    "  logInfo s!\"[cabol-prep-cek-trace] init_ms={built - start} initial head={cabolExprHead? initial} depth={initial.approxDepth.toNat}\"\n"
    "  let result ← do\n"
    "    let t ← inferType initial\n"
    "    match t with\n"
    "    | Expr.forallE .. =>\n"
    "        Meta.lambdaTelescope (← Meta.etaExpand initial) fun xs body => do\n"
    "          logInfo s!\"[cabol-prep-cek-trace] entering run binders={xs.size} head={cabolExprHead? body} depth={body.approxDepth.toNat}\"\n"
    "          let result ← cabolRunCek totalFuel body\n"
    "          logInfo s!\"[cabol-prep-cek-trace] finished run head={cabolExprHead? result} depth={result.approxDepth.toNat}\"\n"
    "          mkLambdaFVars xs result\n"
    "    | _ => do\n"
    "        logInfo s!\"[cabol-prep-cek-trace] entering run binders=0 head={cabolExprHead? initial} depth={initial.approxDepth.toNat}\"\n"
    "        let result ← cabolRunCek totalFuel initial\n"
    "        logInfo s!\"[cabol-prep-cek-trace] finished run head={cabolExprHead? result} depth={result.approxDepth.toNat}\"\n"
    "        return result\n"
    "  logInfo s!\"[cabol-prep-cek-trace] run_ms={(← IO.monoMsNow) - built}\"\n"
    "  return result\n",
)

# Report only reference continuations that could not be specialized.
replace_once(
    "  return .done (mkApp2 (Lean.mkConst ``cabolRunStepsDefault) step (mkNatLit remaining))",
    '  logInfo s!"[cabol-prep-cek-trace] residual={cabolExprHead? step} remaining={remaining} depth={step.approxDepth.toNat}"\n'
    "  return .done (mkApp2 (Lean.mkConst ``cabolRunStepsDefault) step (mkNatLit remaining))",
)

path.write_text(text, encoding="utf-8")
PY

  echo -e "${YELLOW}enabled #prep_uplc specialized CEK trace:${NC} $prep" >&2
}

patch_cardano_structural_mappers() {
  local workspace=$1
  local pkg="$workspace/.lake/packages/CardanoLedgerApi/CardanoLedgerApi"
  local v1="$pkg/V1/Contexts.lean"
  local v2="$pkg/V2/Contexts.lean"
  local v3="$pkg/V3/Contexts.lean"

  if ! truthy "${BLASTER_LAKE_PROOF_FASTPATH:-0}" && ! truthy "${BLASTER_LAKE_PREP_CEK:-0}"; then
    return 0
  fi
  if [ "$dry_run" = "1" ] || [ "$dry_run" = "true" ]; then
    return 0
  fi

  for path in "$v1" "$v2" "$v3"; do
    if [ ! -f "$path" ]; then
      echo -e "${RED}cannot enable CardanoLedgerApi structural mapper patch; source not found:${NC} $path" >&2
      return 1
    fi
  done

  "$PYTHON3" - "$v1" "$v2" "$v3" <<'PY'
from pathlib import Path
import re
import sys

files = {
    Path(sys.argv[1]): [
        ("txInfoWdrlToListData", "IsData.toData x"),
        ("txInfoDataToListData", "IsData.toData x"),
        ("txInfoInputsToListData", "IsData.toData x"),
        ("txInfoOutputsToListData", "IsData.toData x"),
        ("txInfoDCertsToListData", "IsData.toData x"),
        ("txInfoSignatoriesToListData", "Data.B x"),
    ],
    Path(sys.argv[2]): [
        ("txInfoWdrlToListPairData", "(IsData.toData x.1, Data.I x.2)"),
        ("txInfoDataToListPairData", "(Data.B x.1, x.2)"),
        ("txInfoRedeemersToListPairData", "(IsData.toData x.1, x.2)"),
        ("txInfoInputsToListData", "IsData.toData x"),
        ("txInfoOutputsToListData", "IsData.toData x"),
    ],
    Path(sys.argv[3]): [
        ("withdrawalsToListPairData", "(IsData.toData x.1, Data.I x.2)"),
        ("txInfoRedeemersToListPairData", "(IsData.toData x.1, x.2)"),
        ("governanceVoteMapToListPairData", "(IsData.toData x.1, IsData.toData x.2)"),
        ("voterMapToListPairData", "(IsData.toData x.1, IsData.toData x.2)"),
        ("txInfoInputsToListData", "IsData.toData x"),
        ("txInfoProposalProcsToListData", "IsData.toData x"),
        ("txInfoTxCertsToListData", "IsData.toData x"),
    ],
}

changed = False
missing = []
for path, replacements in files.items():
    text = path.read_text()
    original = text
    for name, body in replacements:
        pattern = re.compile(
            rf"(def {re.escape(name)} \(xs : [^\n]+?\) : [^\n]+?:=\n)"
            rf"  Recursor\.map x in xs with {re.escape(body)}"
        )
        replacement = (
            rf"\1"
            f"  match xs with\n"
            f"  | [] => []\n"
            f"  | x :: xs => {body} :: {name} xs"
        )
        text, count = pattern.subn(replacement, text, count=1)
        structural = (
            f"def {name} " in text and
            f"| x :: xs => {body} :: {name} xs" in text
        )
        if count == 1:
            changed = True
        elif not structural:
            missing.append(f"{path}:{name}")
    if text != original:
        path.write_text(text)

if missing:
    raise SystemExit(
        "CardanoLedgerApi structural mapper patch anchors missing: "
        + ", ".join(missing)
    )

PY

  echo -e "${YELLOW}enabled CardanoLedgerApi structural TxInfo mappers:${NC} $pkg" >&2
}

# Product Optimize landings (always on unless BLASTER_LAKE_PRODUCT_OPT=0):
# optimizeBudget Options + structured abort, rootRewriteCache, local tier gated.
# Idempotent; safe on REUSE=1 shared workspaces (does not touch experimental patches).
patch_optimize_product() {
  local workspace=$1
  local blaster="$workspace/.lake/packages/Blaster"
  local script="$SCRIPT_DIR/patch_blaster_optimize_product.py"

  # Default ON. Only skip when explicitly disabled.
  if [ "${BLASTER_LAKE_PRODUCT_OPT:-1}" = "0" ] || [ "${BLASTER_LAKE_PRODUCT_OPT:-1}" = "false" ]; then
    return 0
  fi
  if [ "$dry_run" = "1" ] || [ "$dry_run" = "true" ]; then
    return 0
  fi
  if [ ! -d "$blaster/Blaster" ]; then
    echo -e "${YELLOW}skip product Optimize landings; Blaster package not present:${NC} $blaster" >&2
    return 0
  fi
  if [ ! -f "$script" ]; then
    echo -e "${RED}cannot apply product Optimize landings; script not found:${NC} $script" >&2
    return 1
  fi
  "$PYTHON3" "$script" "$blaster"
}

# Product residual bridges (always on unless BLASTER_LAKE_PRODUCT_BRIDGES=0).
patch_residual_bridges() {
  local workspace=$1
  local pkgs="$workspace/.lake/packages"
  local script="$SCRIPT_DIR/patch_blaster_residual_bridges.py"
  local core="$SCRIPT_DIR/patch_blaster_reduction_core.py"

  if [ "${BLASTER_LAKE_PRODUCT_BRIDGES:-1}" = "0" ] || [ "${BLASTER_LAKE_PRODUCT_BRIDGES:-1}" = "false" ]; then
    return 0
  fi
  if [ "$dry_run" = "1" ] || [ "$dry_run" = "true" ]; then
    return 0
  fi
  if [ ! -d "$pkgs/PlutusCore" ] || [ ! -d "$pkgs/CardanoLedgerApi" ]; then
    echo -e "${YELLOW}skip residual bridges; packages not present:${NC} $pkgs" >&2
    return 0
  fi
  if [ ! -f "$script" ]; then
    echo -e "${RED}cannot apply residual bridges; script not found:${NC} $script" >&2
    return 1
  fi
  if [ -f "$core" ]; then
    "$PYTHON3" "$core" "$pkgs"
  fi
  local eq="$SCRIPT_DIR/patch_blaster_residual_eq_lemmas.py"
  if [ -f "$eq" ]; then
    "$PYTHON3" "$eq" "$pkgs"
  fi
  local ceksteps="$SCRIPT_DIR/patch_blaster_cek_step_lemmas.py"
  if [ -f "$ceksteps" ]; then
    "$PYTHON3" "$ceksteps" "$pkgs"
  fi
  "$PYTHON3" "$script" "$pkgs"
}

patch_match_fastpath() {
  local workspace=$1
  local match="$workspace/.lake/packages/Blaster/Blaster/Optimize/Rewriting/OptimizeMatch.lean"

  if ! truthy "${BLASTER_LAKE_MATCH_FASTPATH:-0}" && ! truthy "${BLASTER_LAKE_PREP_CEK:-0}"; then
    return 0
  fi
  if [ "$dry_run" = "1" ] || [ "$dry_run" = "true" ]; then
    return 0
  fi

  if [ ! -f "$match" ]; then
    echo -e "${RED}cannot enable BLASTER_LAKE_MATCH_FASTPATH; OptimizeMatch.lean not found:${NC} $match" >&2
    return 1
  fi
  if grep -qF "directCtorMatchReduction?" "$match"; then
    if grep -qF "match natLit? args[idx]!" "$match"; then
      echo -e "${YELLOW}BLASTER_LAKE_MATCH_FASTPATH already present:${NC} $match" >&2
      return 0
    fi
    "$PYTHON3" - "$match" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")

ctor_gate_old = """    allMatchDiscrsAreCtor (args : Array Expr) (idx : Nat) (stop : Nat) : TranslateEnvT Bool := do
     if idx ≥ stop then return true
     else if !(← isConstructor args[idx]!) then return false
     else allMatchDiscrsAreCtor args (idx + 1) stop
"""
ctor_gate_new = """    allMatchDiscrsAreCtor (args : Array Expr) (idx : Nat) (stop : Nat) : TranslateEnvT Bool := do
     if idx ≥ stop then return true
     else if (← isConstructor args[idx]!) then
       allMatchDiscrsAreCtor args (idx + 1) stop
     else
       match natLit? args[idx]! with
       | some _ => allMatchDiscrsAreCtor args (idx + 1) stop
       | none => return false
"""
if ctor_gate_old in text:
    path.write_text(text.replace(ctor_gate_old, ctor_gate_new, 1), encoding="utf-8")
elif "match natLit? args[idx]!" in text or "allMatchDiscrsAreCtor (args : Array Expr)" not in text:
    path.write_text(text, encoding="utf-8")
else:
    raise SystemExit(f"unable to patch {path}: allMatchDiscrsAreCtor body not found")
PY
    echo -e "${YELLOW}upgraded Blaster match-reduction constructor fast path:${NC} $match" >&2
    return 0
  fi

  "$PYTHON3" - "$match" <<'PY'
from pathlib import Path
import sys

path = Path(sys.argv[1])
text = path.read_text(encoding="utf-8")

helper = """private inductive CtorPatternMatch where
| yes (args : Array Expr)
| no
| unknown

private inductive CtorAltMatch where
| yes (result : Expr)
| no
| unknown

private def ctorAppInfo? (e : Expr) : TranslateEnvT (Option (Name × Array Expr)) := do
  let (f, args) := getAppFnWithArgs e
  match f with
  | Expr.const n _ =>
      match (← getConstEnvInfo n) with
      | ConstantInfo.ctorInfo info =>
          return some (n, args.extract info.numParams args.size)
      | _ => return none
  | _ => return none

private partial def natLit? (e : Expr) : Option Nat :=
  match e with
  | Expr.lit (Literal.natVal n) => some n
  | Expr.mdata _ body => natLit? body
  | _ => none

private partial def matchCtorPattern? (value pattern : Expr) : TranslateEnvT CtorPatternMatch := do
  match pattern with
  | Expr.fvar .. => return .yes #[value]
  | Expr.lit .. =>
      if exprEq value pattern then
        return .yes #[]
      else if value.isLit then
        return .no
      else
        return .unknown
  | Expr.const n _ =>
      if n == ``Nat.zero then
        match natLit? value with
        | some 0 => return .yes #[]
        | some _ => return .no
        | none => return .unknown
      else
        match (← getConstEnvInfo n) with
        | ConstantInfo.ctorInfo _ =>
            match (← ctorAppInfo? value) with
            | some (valueCtor, valueArgs) =>
                if valueCtor == n && valueArgs.isEmpty then
                  return .yes #[]
                else
                  return .no
            | none => return .unknown
        | _ => return .unknown
  | Expr.app .. =>
      let (patternFn, patternArgs) := getAppFnWithArgs pattern
      match patternFn with
      | Expr.const n _ =>
          if n == ``namedPattern then
            return .unknown
          else if n == ``Nat.succ then
            match natLit? value, patternArgs[0]? with
            | some 0, _ => return .no
            | some (Nat.succ pred), some predPattern =>
                matchCtorPattern? (Expr.lit (Literal.natVal pred)) predPattern
            | _, _ => return .unknown
          else
            match (← getConstEnvInfo n) with
            | ConstantInfo.ctorInfo info =>
                match (← ctorAppInfo? value) with
                | some (valueCtor, valueArgs) =>
                    if valueCtor != n then return .no
                    let patternArgs := patternArgs.extract info.numParams patternArgs.size
                    if patternArgs.size != valueArgs.size then return .unknown
                    let mut acc := #[]
                    for i in [:patternArgs.size] do
                      match (← matchCtorPattern? valueArgs[i]! patternArgs[i]!) with
                      | .yes args => acc := acc ++ args
                      | .no => return .no
                      | .unknown => return .unknown
                    return .yes acc
                | none => return .unknown
            | _ => return .unknown
      | _ => return .unknown
  | _ => return .unknown

private def reduceCtorAlt?
    (args : Array Expr) (mInfo : MatchInfo) (altIdx : Nat) (alt : Expr) :
    TranslateEnvT CtorAltMatch := do
  forallTelescope alt fun _ b => do
    let lhs := b.getAppArgs
    if lhs.size != mInfo.numDiscrs then return .unknown
    let mut altArgs := #[]
    for j in mInfo.getDiscrRange do
      let idxLhs := j - mInfo.getFirstDiscrPos
      match (← matchCtorPattern? args[j]! lhs[idxLhs]!) with
      | .yes patternArgs => altArgs := altArgs ++ patternArgs
      | .no => return .no
      | .unknown => return .unknown
    let result := betaReduceRhs args[altIdx]! altArgs
    let result := mkAppN result (args.extract (mInfo.getFirstAltPos + mInfo.numAlts) args.size)
    return .yes (headBeta' result)

private def directCtorMatchReduction?
    (args : Array Expr) (mInfo : MatchInfo) : TranslateEnvT (Option Expr) := do
  let alts := getMatchAlts args mInfo
  for i in [:alts.size] do
    match (← reduceCtorAlt? args mInfo (mInfo.getFirstAltPos + i) alts[i]!) with
    | .yes result => return some result
    | .no => pure ()
    | .unknown => return none
  return none

"""

needle = "namespace Blaster.Optimize\n\n"
if needle not in text:
    raise SystemExit(f"unable to patch {path}: namespace marker not found")
text = text.replace(needle, needle + helper, 1)

original_old = """def reduceMatch? (f : Expr) (args : Array Expr) (mInfo : MatchInfo) : TranslateEnvT (Option Expr) := do
 if !(← allMatchDiscrsAreCtor args mInfo.getFirstDiscrPos mInfo.getFirstAltPos) then return none
 let m := mkAppN f args
 match (← get).optEnv.whnfCache.get? m with
 | some b => return b
 | none =>
     let res ← tryReduction? args
     modify (fun env => { env with optEnv.whnfCache := env.optEnv.whnfCache.insert m res})
     return res
"""

original_new = """def reduceMatch? (f : Expr) (args : Array Expr) (mInfo : MatchInfo) : TranslateEnvT (Option Expr) := do
 if !(← allMatchDiscrsAreCtor args mInfo.getFirstDiscrPos mInfo.getFirstAltPos) then return none
 let m := mkAppN f args
 match (← get).optEnv.whnfCache.get? m with
 | some b => return b
 | none =>
     if let some r ← directCtorMatchReduction? args mInfo then
       modify (fun env => { env with optEnv.whnfCache := env.optEnv.whnfCache.insert m (some r)})
       return some r
     let res ← tryReduction? args
     modify (fun env => { env with optEnv.whnfCache := env.optEnv.whnfCache.insert m res})
     return res
"""

trace_old = """ | none =>
     discard <| bumpProfileCounter "reduceMatch.try"
     emitReduceMatchCandidate "before-try" f args mInfo m
     let res ← tryReduction? args
"""

trace_new = """ | none =>
     if let some r ← directCtorMatchReduction? args mInfo then
       modify (fun env => { env with optEnv.whnfCache := env.optEnv.whnfCache.insert m (some r)})
       return some r
     discard <| bumpProfileCounter "reduceMatch.try"
     emitReduceMatchCandidate "before-try" f args mInfo m
     let res ← tryReduction? args
"""

if original_old in text:
    text = text.replace(original_old, original_new, 1)
elif trace_old in text:
    text = text.replace(trace_old, trace_new, 1)
else:
    raise SystemExit(f"unable to patch {path}: reduceMatch? shape not recognized")

ctor_gate_old = """    allMatchDiscrsAreCtor (args : Array Expr) (idx : Nat) (stop : Nat) : TranslateEnvT Bool := do
     if idx ≥ stop then return true
     else if !(← isConstructor args[idx]!) then return false
     else allMatchDiscrsAreCtor args (idx + 1) stop
"""
ctor_gate_new = """    allMatchDiscrsAreCtor (args : Array Expr) (idx : Nat) (stop : Nat) : TranslateEnvT Bool := do
     if idx ≥ stop then return true
     else if (← isConstructor args[idx]!) then
       allMatchDiscrsAreCtor args (idx + 1) stop
     else
       match natLit? args[idx]! with
       | some _ => allMatchDiscrsAreCtor args (idx + 1) stop
       | none => return false
"""
if ctor_gate_old in text:
    text = text.replace(ctor_gate_old, ctor_gate_new, 1)
elif "match natLit? args[idx]!" not in text and "allMatchDiscrsAreCtor (args : Array Expr)" in text:
    raise SystemExit(f"unable to patch {path}: allMatchDiscrsAreCtor body not found")

generic_new = "let result := betaReduceRhs args[idx]! auxApp.getAppArgs"
generic_olds = [
    "let result := mkAppN args[idx]! auxApp.getAppArgs",
    "let result := betaLambda args[idx]! auxApp.getAppArgs",
]
for generic_old in generic_olds:
    if generic_old in text:
        text = text.replace(generic_old, generic_new, 1)
        break
else:
    if generic_new not in text:
        raise SystemExit(f"unable to patch {path}: generic match reduction shape not recognized")

path.write_text(text, encoding="utf-8")
PY

  echo -e "${YELLOW}enabled Blaster match-reduction constructor fast path:${NC} $match" >&2
}

patch_proof_fastpath() {
  local workspace=$1
  local opt_app="$workspace/.lake/packages/Blaster/Blaster/Optimize/Rewriting/OptimizeApp.lean"
  local normalize_match="$workspace/.lake/packages/Blaster/Blaster/Optimize/Rewriting/NormalizeMatch.lean"
  local hypotheses="$workspace/.lake/packages/Blaster/Blaster/Optimize/Hypotheses.lean"
  local relational="$workspace/.lake/packages/Blaster/Blaster/Optimize/Rewriting/OptimizeRelational.lean"
  local basic="$workspace/.lake/packages/Blaster/Blaster/Optimize/Basic.lean"
  local translate="$workspace/.lake/packages/Blaster/Blaster/Smt/Translate.lean"

  if ! truthy "${BLASTER_LAKE_PROOF_FASTPATH:-0}" && ! truthy "${BLASTER_LAKE_PREP_CEK:-0}"; then
    return 0
  fi
  if [ "$dry_run" = "1" ] || [ "$dry_run" = "true" ]; then
    return 0
  fi

  for path in "$opt_app" "$normalize_match" "$hypotheses" "$relational" "$basic" "$translate"; do
    if [ ! -f "$path" ]; then
      echo -e "${RED}cannot enable BLASTER_LAKE_PROOF_FASTPATH; Blaster optimizer source not found:${NC} $path" >&2
      return 1
    fi
  done

  # Also repair existing proof workspaces before the warm-cache check.
  "$PYTHON3" "$SCRIPT_DIR/patch_blaster_match.py" "$normalize_match" || return 1

  if grep -qF "def cabolOptimizeSuccessState?" "$opt_app" && \
     grep -qF "def cabolRunDataListOpResidualSuccess?" "$opt_app" && \
     grep -qF "def cabolRunUnMapDataResidualSuccess?" "$opt_app" && \
     grep -qF "def cabolReduceKnownTxInfoPairDataListApp?" "$opt_app" && \
     grep -qF "def cabolKnownMappedDataListEmpty?" "$opt_app" && \
     grep -qF "def cabolKnownTxInfoDataListPrivateWorkerEmpty?" "$opt_app" && \
     grep -qF "def cabolKnownTxInfoDataListHead?" "$opt_app" && \
     grep -qF "def cabolReduceKnownTxInfoDataListExpr?" "$opt_app" && \
     grep -qF "def cabolNormalizeDataListResidualState?" "$opt_app" && \
     grep -qF "def cabolIsKnownTxInfoDataListMapperOrWorker" "$opt_app" && \
     grep -qF "private partial def cabolTermKnownData?" "$opt_app" && \
     grep -qF "private partial def cabolEvalKnownTermValue?" "$opt_app" && \
     grep -qF "private def cabolTermIntegerArgsWithEqualityMap?" "$opt_app" && \
     grep -qF "match cabolEvalKnownTermValueWithEqualityMap? eqs env term" "$opt_app" && \
     grep -qF "match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunMapDataName" "$opt_app" && \
     grep -qF "def cabolKeepTxInfoSerializationAppCompact?" "$opt_app" && \
     grep -qF "def cabolKeepCekFrameListAppCompact?" "$opt_app" && \
     grep -qF "def cabolKeepCekEnvironmentAppCompact?" "$opt_app" && \
     grep -qF "def cabolKnownValueToData?" "$opt_app" && \
     grep -qF "def cabolKnownToDataTxOutValue?" "$opt_app" && \
     grep -qF "def cabolKnownToDataTxInInfoResolvedValue?" "$opt_app" && \
     grep -qF "def cabolNormalizeCekDataValue?" "$opt_app" && \
     grep -qF "def cabolNormalizeCekDataListValue?" "$opt_app" && \
     grep -qF "def cabolStackConsumesConstructorData?" "$opt_app" && \
     grep -qF "def cabolStackConsumesListData?" "$opt_app" && \
     grep -qF "def cabolWhnfOptionReturnErrorState?" "$opt_app" && \
     grep -qF "def cabolNormalizeCekDataListValueForStack?" "$opt_app" && \
     grep -qF "def cabolKnownDataMapPairs?" "$opt_app" && \
     grep -qF "def cabolTermSecondConstrFieldSource?" "$opt_app" && \
     grep -qF "def cabolTermKnownTxOutValueData?" "$opt_app" && \
     grep -qF "def cabolTermKnownTxInInfoResolvedValueData?" "$opt_app" && \
     grep -qF "def cabolBuiltinFunBDataName" "$opt_app" && \
     grep -qF "def cabolBuiltinFunLessThanIntegerName" "$opt_app" && \
     grep -qF "match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunLessThanEqualsIntegerName" "$opt_app" && \
     grep -qF "def cabolReducePlutusIntegerBuiltin?" "$opt_app" && \
     grep -qF "def cabolRewriteIntegerPairWithEqualityMap" "$opt_app" && \
     grep -qF "def cabolFirstPolicyFirstToken?" "$opt_app" && \
     grep -qF "def cabolFirstPolicyFirstTokenAmount?" "$opt_app" && \
     grep -qF "def cabolKnownPairDataListFirstAsset?" "$opt_app" && \
     grep -qF "def cabolRewriteNativeAssetAmountWithEqualityMap" "$opt_app" && \
     grep -qF "def cabolStringLit?" "$opt_app" && \
     grep -qF "def cabolByteStringEmpty?" "$opt_app" && \
     grep -qF "def cabolSymbolicAdaValueOfAssetElse?" "$opt_app" && \
     grep -qF "def cabolCaseScrutineeBoolBranch?" "$opt_app" && \
     grep -qF "def cabolIfThenElseDelayStack?" "$opt_app" && \
     grep -qF "def cabolBoundedValueOfAssetElse?" "$opt_app" && \
     grep -qF "def cabolBoundedValueOfAssetNullListSuccess?" "$opt_app" && \
     grep -qF "def cabolExpandExpectedArgs?" "$opt_app" && \
     grep -qF "def cabolConstPairDataPayload?" "$opt_app" && \
     grep -qF "def cabolRunUnConstrDataResidualSuccess?" "$opt_app" && \
     grep -qF "def cabolRunUnIDataResidualSuccess?" "$opt_app" && \
     grep -qF "def cabolRunUnMapDataBuiltinResidualSuccess?" "$opt_app" && \
     grep -qF "def cabolBuiltinFunMkConsName" "$opt_app" && \
     grep -qF "def cabolBuiltinFunConstrDataName" "$opt_app" && \
     grep -qF "def cabolBuiltinFunMkNilDataName" "$opt_app" && \
     grep -qF "def cabolWhnfObservedBuiltinEta?" "$opt_app" && \
     grep -qF "def cabolReduceCekArgGuardApp?" "$opt_app" && \
     grep -qF "def cabolIfBoundOtherwiseErrorMatch1Name" "$opt_app" && \
     grep -qF "def cabolReduceIfBoundOtherwiseErrorApp?" "$opt_app" && \
     grep -qF "def cabolWhnfReturnDispatchState?" "$opt_app" && \
     grep -qF "def cabolReduceStepMatchAppWhnf?" "$opt_app" && \
     grep -qF "def cabolReduceStepApp?" "$opt_app" && \
     grep -qF "def cabolReduceRunStepsStateHeadApp?" "$opt_app" && \
     grep -qF "some (cabolMkRunSteps semantics state' fuel)" "$opt_app" && \
     grep -qF "def cabolReduceRunStepsMatchIfThenElseState?" "$opt_app" && \
     grep -qF "def cabolReduceRunStepsMatchAppWhnf?" "$opt_app" && \
     grep -qF "def cabolRunStepsReducerLimit" "$opt_app" && \
     grep -qF "def cabolReduceRunStepsAppOnce?" "$opt_app" && \
     grep -qF "def cabolReduceRunStepsExprBounded?" "$opt_app" && \
     grep -qF "def cabolReduceRunStepsApp?" "$opt_app" && \
     grep -qF "def cabolRightApplicationFreshBuiltinFrame?" "$opt_app" && \
     grep -qF "def cabolPopFreshBuiltinRightFrame?" "$opt_app" && \
     grep -qF "def cabolPopBank08TxInInfoCredentialPrefix?" "$opt_app" && \
     grep -qF "def cabolDataConstrField?" "$opt_app" && \
     grep -qF "def cabolBank08TxInInfoCredentialData?" "$opt_app" && \
     grep -qF "def cabolReduceBank08TxInInfoCredentialReturn?" "$opt_app" && \
     grep -qF "def cabolReduceRunStepsReturnWhnfApp?" "$opt_app" && \
     grep -qF "def cabolReduceEvaluateBuiltinFunctionMatchApp?" "$opt_app" && \
     grep -qF "def cabolReduceEvalBuiltinApp?" "$opt_app" && \
     grep -qF "def cabolBuiltinFunctionsListNullListName" "$opt_app" && \
     grep -qF "def cabolReduceListBuiltinFunctionApp?" "$opt_app" && \
     grep -qF "def cabolReduceOptionCasesOnApp?" "$opt_app" && \
     grep -qF "cabolHasHead f cabolBuiltinFunctionsListNullListName" "$opt_app" && \
     grep -qF "mkConst cabolBuiltinFunNullListName" "$opt_app" && \
     grep -qF "cabolBoundedValueOfAssetNullListSuccess? eqs remaining stack xs" "$opt_app" && \
     grep -qF "private partial def cabolSuccessExpr (eqs : EqualityMap)" "$opt_app" && \
     grep -qF "private partial def cabolContinueValueSuccess?" "$opt_app" && \
     grep -qF "private partial def cabolContinueValueSuccessWhnf?" "$opt_app" && \
     grep -qF "cabolContinueValueSuccess? eqs remaining stack value" "$opt_app" && \
     grep -qF "match ← cabolNormalizeCekDataListValueForStack? stackNorm value' with" "$opt_app" && \
     grep -qF "match ← cabolNormalizeCekDataListValueForStack? stack'' value' with" "$opt_app" && \
     grep -qF "match ← cabolWhnfOptionReturnErrorState? innerState with" "$opt_app" && \
     grep -qF "if let some state' ← cabolReduceRunStepsMatchAppWhnf? stateFn stateArgs then" "$opt_app" && \
     grep -qF "else if let some state' ← cabolReduceRunStepsReturnWhnfApp? stateFn stateArgs then" "$opt_app" && \
     grep -qF "match ← cabolReduceBank08TxInInfoCredentialReturn? stack value with" "$opt_app" && \
     grep -qF "match ← cabolNormalizeCekDataListValueForStack? stack value with" "$opt_app" && \
     grep -qF "cabolRewriteNativeAssetAmountWithEqualityMap eqs lhsInt" "$opt_app" && \
     grep -qF "cabolFrameCaseScrutineeName" "$opt_app" && \
     grep -qF "let a := (← rewriteUsingEqualityMap? args[0]!).getD args[0]!" "$opt_app" && \
     grep -qF "let eqs := (← get).optEnv.hypothesisContext.equalityMap" "$opt_app" && \
     grep -qF "let state := (← rewriteUsingEqualityMap? args[0]!).getD args[0]!" "$opt_app" && \
     grep -qF "if let some e := cabolSuccessState? eqs state then" "$opt_app" && \
     grep -qF "cabolIsOfNatLiteral" "$normalize_match" && \
     grep -qF "def cabolPlutusIntegerTypeName" "$hypotheses" && \
     grep -qF "def rewriteUsingEqualityMap?" "$hypotheses" && \
     grep -qF "def rewriteRelationalOperands?" "$relational" && \
     grep -qF "cabolReduceStepMatchAppWhnf? f args" "$basic" && \
     grep -qF "cabolReduceStepMatchAppWhnf? f ras" "$basic" && \
     grep -qF "cabolReduceStepApp? f args" "$basic" && \
     grep -qF "cabolReduceStepApp? f ras" "$basic" && \
     grep -qF "cabolReduceRunStepsMatchAppWhnf? f args" "$basic" && \
     grep -qF "cabolReduceRunStepsMatchAppWhnf? f ras" "$basic" && \
     grep -qF "cabolReduceRunStepsApp? f args" "$basic" && \
     grep -qF "cabolReduceRunStepsApp? f ras" "$basic" && \
     grep -qF "cabolReduceRunStepsReturnWhnfApp? f args" "$basic" && \
     grep -qF "cabolReduceRunStepsReturnWhnfApp? f ras" "$basic" && \
     grep -qF "cabolReduceEvaluateBuiltinFunctionMatchApp? f args" "$basic" && \
     grep -qF "cabolReduceEvaluateBuiltinFunctionMatchApp? f ras" "$basic" && \
     grep -qF "cabolReduceEvalBuiltinApp? f args" "$basic" && \
     grep -qF "cabolReduceEvalBuiltinApp? f ras" "$basic" && \
     grep -qF "cabolReduceListBuiltinFunctionApp? f args" "$basic" && \
     grep -qF "cabolReduceListBuiltinFunctionApp? f ras" "$basic" && \
     grep -qF "cabolReduceOptionCasesOnApp? f args" "$basic" && \
     grep -qF "cabolReduceOptionCasesOnApp? f ras" "$basic" && \
     grep -qF "cabolReduceIfBoundOtherwiseErrorApp? f args" "$basic" && \
     grep -qF "cabolReduceIfBoundOtherwiseErrorApp? f ras" "$basic" && \
     grep -qF "cabolOptimizeSuccessStateSimplified? f args" "$basic" && \
     grep -qF "cabolKeepTxInfoSerializationAppCompact? f ras" "$basic" && \
     grep -qF "cabolKeepCekFrameListAppCompact? f ras" "$basic" && \
     grep -qF "cabolKeepCekEnvironmentAppCompact? f ras" "$basic" && \
     grep -qF "CABOL known-case sweep" "$translate"; then
    echo -e "${YELLOW}BLASTER_LAKE_PROOF_FASTPATH already present:${NC} $opt_app" >&2
    return 0
  fi
  if grep -qF "def cabolOptimizeSuccessState?" "$opt_app" || \
     grep -qF "def cabolRunDataListOpResidualSuccess?" "$opt_app" || \
     grep -qF "def cabolRunUnMapDataResidualSuccess?" "$opt_app" || \
     grep -qF "def cabolReduceKnownTxInfoPairDataListApp?" "$opt_app" || \
     grep -qF "def cabolKnownMappedDataListEmpty?" "$opt_app" || \
     grep -qF "def cabolKnownTxInfoDataListPrivateWorkerEmpty?" "$opt_app" || \
     grep -qF "def cabolKnownTxInfoDataListHead?" "$opt_app" || \
     grep -qF "def cabolReduceKnownTxInfoDataListExpr?" "$opt_app" || \
     grep -qF "def cabolNormalizeDataListResidualState?" "$opt_app" || \
     grep -qF "def cabolIsKnownTxInfoDataListMapperOrWorker" "$opt_app" || \
     grep -qF "private partial def cabolTermKnownData?" "$opt_app" || \
     grep -qF "private partial def cabolEvalKnownTermValue?" "$opt_app" || \
     grep -qF "private def cabolTermIntegerArgsWithEqualityMap?" "$opt_app" || \
     grep -qF "match cabolEvalKnownTermValueWithEqualityMap? eqs env term" "$opt_app" || \
     grep -qF "match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunMapDataName" "$opt_app" || \
     grep -qF "def cabolKeepTxInfoSerializationAppCompact?" "$opt_app" || \
     grep -qF "def cabolKeepCekFrameListAppCompact?" "$opt_app" || \
     grep -qF "def cabolKeepCekEnvironmentAppCompact?" "$opt_app" || \
     grep -qF "def cabolKnownValueToData?" "$opt_app" || \
     grep -qF "def cabolKnownToDataTxOutValue?" "$opt_app" || \
     grep -qF "def cabolKnownToDataTxInInfoResolvedValue?" "$opt_app" || \
     grep -qF "def cabolNormalizeCekDataValue?" "$opt_app" || \
     grep -qF "def cabolNormalizeCekDataListValue?" "$opt_app" || \
     grep -qF "def cabolStackConsumesConstructorData?" "$opt_app" || \
     grep -qF "def cabolStackConsumesListData?" "$opt_app" || \
     grep -qF "def cabolWhnfOptionReturnErrorState?" "$opt_app" || \
     grep -qF "def cabolNormalizeCekDataListValueForStack?" "$opt_app" || \
     grep -qF "def cabolKnownDataMapPairs?" "$opt_app" || \
     grep -qF "def cabolTermSecondConstrFieldSource?" "$opt_app" || \
     grep -qF "def cabolTermKnownTxOutValueData?" "$opt_app" || \
     grep -qF "def cabolTermKnownTxInInfoResolvedValueData?" "$opt_app" || \
     grep -qF "def cabolBuiltinFunBDataName" "$opt_app" || \
     grep -qF "def cabolBuiltinFunLessThanIntegerName" "$opt_app" || \
     grep -qF "match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunLessThanEqualsIntegerName" "$opt_app" || \
     grep -qF "def cabolReducePlutusIntegerBuiltin?" "$opt_app" || \
     grep -qF "def cabolRewriteIntegerPairWithEqualityMap" "$opt_app" || \
     grep -qF "def cabolFirstPolicyFirstToken?" "$opt_app" || \
     grep -qF "def cabolFirstPolicyFirstTokenAmount?" "$opt_app" || \
     grep -qF "def cabolKnownPairDataListFirstAsset?" "$opt_app" || \
     grep -qF "def cabolRewriteNativeAssetAmountWithEqualityMap" "$opt_app" || \
     grep -qF "def cabolStringLit?" "$opt_app" || \
     grep -qF "def cabolByteStringEmpty?" "$opt_app" || \
     grep -qF "def cabolSymbolicAdaValueOfAssetElse?" "$opt_app" || \
     grep -qF "def cabolCaseScrutineeBoolBranch?" "$opt_app" || \
     grep -qF "def cabolIfThenElseDelayStack?" "$opt_app" || \
     grep -qF "def cabolBoundedValueOfAssetElse?" "$opt_app" || \
     grep -qF "def cabolBoundedValueOfAssetNullListSuccess?" "$opt_app" || \
     grep -qF "def cabolExpandExpectedArgs?" "$opt_app" || \
     grep -qF "def cabolConstPairDataPayload?" "$opt_app" || \
     grep -qF "def cabolRunUnConstrDataResidualSuccess?" "$opt_app" || \
     grep -qF "def cabolRunUnIDataResidualSuccess?" "$opt_app" || \
     grep -qF "def cabolRunUnMapDataBuiltinResidualSuccess?" "$opt_app" || \
     grep -qF "def cabolBuiltinFunMkConsName" "$opt_app" || \
     grep -qF "def cabolBuiltinFunConstrDataName" "$opt_app" || \
     grep -qF "def cabolBuiltinFunMkNilDataName" "$opt_app" || \
     grep -qF "def cabolWhnfObservedBuiltinEta?" "$opt_app" || \
     grep -qF "def cabolReduceCekArgGuardApp?" "$opt_app" || \
     grep -qF "def cabolIfBoundOtherwiseErrorMatch1Name" "$opt_app" || \
     grep -qF "def cabolReduceIfBoundOtherwiseErrorApp?" "$opt_app" || \
     grep -qF "def cabolWhnfReturnDispatchState?" "$opt_app" || \
     grep -qF "def cabolReduceStepMatchAppWhnf?" "$opt_app" || \
     grep -qF "def cabolReduceStepApp?" "$opt_app" || \
     grep -qF "def cabolReduceRunStepsStateHeadApp?" "$opt_app" || \
     grep -qF "some (cabolMkRunSteps semantics state' fuel)" "$opt_app" || \
     grep -qF "def cabolReduceRunStepsMatchIfThenElseState?" "$opt_app" || \
     grep -qF "def cabolReduceRunStepsMatchAppWhnf?" "$opt_app" || \
     grep -qF "def cabolRunStepsReducerLimit" "$opt_app" || \
     grep -qF "def cabolReduceRunStepsAppOnce?" "$opt_app" || \
     grep -qF "def cabolReduceRunStepsExprBounded?" "$opt_app" || \
     grep -qF "def cabolReduceRunStepsApp?" "$opt_app" || \
     grep -qF "def cabolRightApplicationFreshBuiltinFrame?" "$opt_app" || \
     grep -qF "def cabolPopFreshBuiltinRightFrame?" "$opt_app" || \
     grep -qF "def cabolPopBank08TxInInfoCredentialPrefix?" "$opt_app" || \
     grep -qF "def cabolDataConstrField?" "$opt_app" || \
     grep -qF "def cabolBank08TxInInfoCredentialData?" "$opt_app" || \
     grep -qF "def cabolReduceBank08TxInInfoCredentialReturn?" "$opt_app" || \
     grep -qF "def cabolReduceRunStepsReturnWhnfApp?" "$opt_app" || \
     grep -qF "def cabolReduceEvaluateBuiltinFunctionMatchApp?" "$opt_app" || \
     grep -qF "def cabolReduceEvalBuiltinApp?" "$opt_app" || \
     grep -qF "def cabolBuiltinFunctionsListNullListName" "$opt_app" || \
     grep -qF "def cabolReduceListBuiltinFunctionApp?" "$opt_app" || \
     grep -qF "def cabolReduceOptionCasesOnApp?" "$opt_app" || \
     grep -qF "cabolHasHead f cabolBuiltinFunctionsListNullListName" "$opt_app" || \
     grep -qF "mkConst cabolBuiltinFunNullListName" "$opt_app" || \
     grep -qF "cabolBoundedValueOfAssetNullListSuccess? eqs remaining stack xs" "$opt_app" || \
     grep -qF "private partial def cabolSuccessExpr (eqs : EqualityMap)" "$opt_app" || \
     grep -qF "private partial def cabolContinueValueSuccess?" "$opt_app" || \
     grep -qF "private partial def cabolContinueValueSuccessWhnf?" "$opt_app" || \
     grep -qF "cabolContinueValueSuccess? eqs remaining stack value" "$opt_app" || \
     grep -qF "match ← cabolNormalizeCekDataListValueForStack? stackNorm value' with" "$opt_app" || \
     grep -qF "match ← cabolNormalizeCekDataListValueForStack? stack'' value' with" "$opt_app" || \
     grep -qF "match ← cabolWhnfOptionReturnErrorState? innerState with" "$opt_app" || \
     grep -qF "if let some state' ← cabolReduceRunStepsMatchAppWhnf? stateFn stateArgs then" "$opt_app" || \
     grep -qF "else if let some state' ← cabolReduceRunStepsReturnWhnfApp? stateFn stateArgs then" "$opt_app" || \
     grep -qF "match ← cabolReduceBank08TxInInfoCredentialReturn? stack value with" "$opt_app" || \
     grep -qF "match ← cabolNormalizeCekDataListValueForStack? stack value with" "$opt_app" || \
     grep -qF "cabolRewriteIntegerPairWithEqualityMap eqs lhsInt rhsInt" "$opt_app" || \
     grep -qF "cabolRewriteNativeAssetAmountWithEqualityMap eqs lhsInt" "$opt_app" || \
     grep -qF "cabolFrameCaseScrutineeName" "$opt_app" || \
     grep -qF "let a := (← rewriteUsingEqualityMap? args[0]!).getD args[0]!" "$opt_app" || \
     grep -qF "let eqs := (← get).optEnv.hypothesisContext.equalityMap" "$opt_app" || \
     grep -qF "let state := (← rewriteUsingEqualityMap? args[0]!).getD args[0]!" "$opt_app" || \
     grep -qF "if let some e := cabolSuccessState? eqs state then" "$opt_app" || \
     grep -qF "cabolIsOfNatLiteral" "$normalize_match" || \
     grep -qF "def cabolPlutusIntegerTypeName" "$hypotheses" || \
     grep -qF "def rewriteUsingEqualityMap?" "$hypotheses" || \
     grep -qF "def rewriteRelationalOperands?" "$relational" || \
     grep -qF "cabolReduceStepMatchAppWhnf? f args" "$basic" || \
     grep -qF "cabolReduceStepMatchAppWhnf? f ras" "$basic" || \
     grep -qF "cabolReduceStepApp? f args" "$basic" || \
     grep -qF "cabolReduceStepApp? f ras" "$basic" || \
     grep -qF "cabolReduceRunStepsMatchAppWhnf? f args" "$basic" || \
     grep -qF "cabolReduceRunStepsMatchAppWhnf? f ras" "$basic" || \
     grep -qF "cabolReduceRunStepsApp? f args" "$basic" || \
     grep -qF "cabolReduceRunStepsApp? f ras" "$basic" || \
     grep -qF "cabolReduceRunStepsReturnWhnfApp? f args" "$basic" || \
     grep -qF "cabolReduceRunStepsReturnWhnfApp? f ras" "$basic" || \
     grep -qF "cabolReduceEvaluateBuiltinFunctionMatchApp? f args" "$basic" || \
     grep -qF "cabolReduceEvaluateBuiltinFunctionMatchApp? f ras" "$basic" || \
     grep -qF "cabolReduceEvalBuiltinApp? f args" "$basic" || \
     grep -qF "cabolReduceEvalBuiltinApp? f ras" "$basic" || \
     grep -qF "cabolReduceListBuiltinFunctionApp? f args" "$basic" || \
     grep -qF "cabolReduceListBuiltinFunctionApp? f ras" "$basic" || \
     grep -qF "cabolReduceOptionCasesOnApp? f args" "$basic" || \
     grep -qF "cabolReduceOptionCasesOnApp? f ras" "$basic" || \
     grep -qF "cabolReduceIfBoundOtherwiseErrorApp? f args" "$basic" || \
     grep -qF "cabolReduceIfBoundOtherwiseErrorApp? f ras" "$basic" || \
     grep -qF "cabolOptimizeSuccessStateSimplified? f args" "$basic" || \
     grep -qF "cabolKeepCekFrameListAppCompact? f ras" "$basic" || \
     grep -qF "cabolKeepCekEnvironmentAppCompact? f ras" "$basic" || \
     grep -qF "CABOL known-case sweep" "$translate"; then
    echo -e "${RED}cannot enable BLASTER_LAKE_PROOF_FASTPATH; partial prior patch is already present:${NC} $workspace/.lake/packages/Blaster/Blaster/Optimize" >&2
    echo "use a fresh generated Blaster workspace or reset the generated dependency checkout" >&2
    return 1
  fi

  "$PYTHON3" - "$opt_app" "$normalize_match" "$hypotheses" "$relational" "$basic" "$translate" <<'PY'
from pathlib import Path
import sys

opt_app_path, normalize_match_path, hypotheses_path, relational_path, basic_path, translate_path = map(Path, sys.argv[1:])

def replace_once(text: str, old: str, new: str, path: Path, label: str) -> str:
    if old not in text:
        raise SystemExit(f"unable to patch {path}: expected {label} snippet not found")
    return text.replace(old, new, 1)

opt_app = opt_app_path.read_text(encoding="utf-8")
normalize_match = normalize_match_path.read_text(encoding="utf-8")
hypotheses = hypotheses_path.read_text(encoding="utf-8")
relational = relational_path.read_text(encoding="utf-8")
basic = basic_path.read_text(encoding="utf-8")
translate = translate_path.read_text(encoding="utf-8")

normalize_match = replace_once(
    normalize_match,
    """def isCtorPattern (p : Expr) : TranslateEnvT (Option (Name × Array Expr)) := do
 match p.getAppFn' with
 | Expr.const n _ =>
     match (← getConstEnvInfo n) with
     | ConstantInfo.ctorInfo info =>
         let args := p.getAppArgs
         return (n, args[info.numParams:args.size].toArray)
     | _ => return none
 | _ => return none

mutual
""",
    """def isCtorPattern (p : Expr) : TranslateEnvT (Option (Name × Array Expr)) := do
 match p.getAppFn' with
 | Expr.const n _ =>
     match (← getConstEnvInfo n) with
     | ConstantInfo.ctorInfo info =>
         let args := p.getAppArgs
         return (n, args[info.numParams:args.size].toArray)
     | _ => return none
 | _ => return none

private def cabolIsOfNatLiteral (e : Expr) : Bool :=
  match e with
  | Expr.app (Expr.app (Expr.app (Expr.const ``OfNat.ofNat _) ty)
      (Expr.lit (Literal.natVal _))) _inst =>
      isNatType ty || isIntType ty
  | _ => false

mutual
""",
    normalize_match_path,
    "NormalizeMatch OfNat literal helper",
)

normalize_match = replace_once(
    normalize_match,
    """   if isCstLiteral e then return (← k t) -- case: isIntNatStrCst(e)
""",
    """   if isCstLiteral e || cabolIsOfNatLiteral e then return (← k t) -- case: isIntNatStrCst(e)
""",
    normalize_match_path,
    "NormalizeMatch constant-let literal guard",
)

hypotheses = replace_once(
    hypotheses,
    """abbrev UpdatedHypContext := Bool × HypothesisContext
-- flag Bool is set to true only when the context has been updated.
""",
    """abbrev UpdatedHypContext := Bool × HypothesisContext
-- flag Bool is set to true only when the context has been updated.

private def cabolName (parts : List String) : Name :=
  parts.foldl Name.mkStr Name.anonymous

private def cabolPlutusIntegerTypeName : Name :=
  cabolName ["PlutusCore", "Integer", "Integer"]

private partial def hypothesisEqualityWeight : Expr → Nat
  | Expr.bvar ..
  | Expr.fvar ..
  | Expr.mvar ..
  | Expr.sort ..
  | Expr.const ..
  | Expr.lit .. => 1
  | Expr.app f a => 1 + hypothesisEqualityWeight f + hypothesisEqualityWeight a
  | Expr.lam _ t b _ => 1 + hypothesisEqualityWeight t + hypothesisEqualityWeight b
  | Expr.forallE _ t b _ => 1 + hypothesisEqualityWeight t + hypothesisEqualityWeight b
  | Expr.letE _ t v b _ => 1 + hypothesisEqualityWeight t + hypothesisEqualityWeight v + hypothesisEqualityWeight b
  | Expr.mdata _ b => 1 + hypothesisEqualityWeight b
  | Expr.proj _ _ s => 1 + hypothesisEqualityWeight s

private def hypothesisEqualitySortSupported : Expr → Bool
  | Expr.const n _ => n == ``Nat || n == ``Int || n == cabolPlutusIntegerTypeName
  | _ => false

private def orientedHypothesisEquality? (e : Expr) : Option (Expr × Expr) :=
  match eq? e with
  | some (sort, lhs, rhs) =>
      if !hypothesisEqualitySortSupported sort then
        none
      else if exprEq lhs rhs || lhs.hasLooseBVars || rhs.hasLooseBVars then
        none
      else
        let lhsWeight := hypothesisEqualityWeight lhs
        let rhsWeight := hypothesisEqualityWeight rhs
        if lhsWeight > rhsWeight then
          some (lhs, rhs)
        else if rhsWeight > lhsWeight then
          some (rhs, lhs)
        else
          none
  | none => none

private def updateEqualityMap (m : EqualityMap) (e : Expr) : Bool × EqualityMap :=
  match orientedHypothesisEquality? e with
  | some (key, value) =>
      match m.get? key with
      | none => (true, m.insert key value)
      | some _ => (false, m)
  | none => (false, m)

/-- Rewrite an expression by oriented Nat/Int equalities currently in scope.
    Rewrites only from structurally larger terms to smaller terms, as recorded by
    `addHypotheses`, so a single pass cannot create an equality rewrite cycle. -/
def rewriteUsingEqualityMap? (e : Expr) : TranslateEnvT (Option Expr) := do
  if e.hasLooseBVars then return none
  let eqs := (← get).optEnv.hypothesisContext.equalityMap
  let e' := e.replace fun a => eqs.get? a
  if exprEq e e' then return none else return e'
""",
    hypotheses_path,
    "Hypotheses equality-map helpers",
)

hypotheses = replace_once(
    hypotheses,
    """    updateHypContext (h : UpdatedHypContext) (e : Expr) (fv : Expr) : UpdatedHypContext :=
      let (b, hyps) := updateHypMap (h.1, h.2.1) e fv
      (b, {h.2 with hypothesisMap := hyps})
""",
    """    updateHypContext (h : UpdatedHypContext) (e : Expr) (fv : Expr) : UpdatedHypContext :=
      let (b, hyps) := updateHypMap (h.1, h.2.1) e fv
      let (eqUpdated, eqs) := updateEqualityMap h.2.equalityMap e
      (b || eqUpdated, {h.2 with hypothesisMap := hyps, equalityMap := eqs})
""",
    hypotheses_path,
    "Hypotheses equality-map update",
)

relational = replace_once(
    relational,
    """def isOneNat (e : Expr) : Bool :=
  match isNatValue? e with
  | some 1 => true
  | _ => false
""",
    """def isOneNat (e : Expr) : Bool :=
  match isNatValue? e with
  | some 1 => true
  | _ => false

def rewriteRelationalOperands? (op1 : Expr) (op2 : Expr) : TranslateEnvT (Option (Expr × Expr)) := do
  let op1' := (← rewriteUsingEqualityMap? op1).getD op1
  let op2' := (← rewriteUsingEqualityMap? op2).getD op2
  if exprEq op1 op1' && exprEq op2 op2' then
    return none
  setRestart
  return some (op1', op2')
""",
    relational_path,
    "OptimizeRelational equality operand rewrite helper",
)

relational = replace_once(
    relational,
    """ let op1 := args[2]!
 let op2 := args[3]!
 if (exprEq op1 op2) then return (← mkPropFalse)
""",
    """ let op1 := args[2]!
 let op2 := args[3]!
 if let some (op1', op2') ← rewriteRelationalOperands? op1 op2 then
   return mkApp4 f args[0]! args[1]! op1' op2'
 if (exprEq op1 op2) then return (← mkPropFalse)
""",
    relational_path,
    "OptimizeRelational optimizeLT equality operand rewrite",
)

if (
    "import Blaster.Optimize.Rewriting.OptimizeMatch\n" not in opt_app
    and "import Blaster.Optimize.Rewriting.OptimizeITE\n" in opt_app
):
    opt_app = replace_once(
        opt_app,
        "import Blaster.Optimize.Rewriting.OptimizeITE\n",
        "import Blaster.Optimize.Rewriting.OptimizeITE\n"
        "import Blaster.Optimize.Rewriting.OptimizeMatch\n",
        opt_app_path,
        "OptimizeApp OptimizeMatch import",
    )

helper = r"""private def cabolName (parts : List String) : Name :=
  parts.foldl Name.mkStr Name.anonymous

private def cabolExprHead? (e : Expr) : Option Name :=
  match e.getAppFn with
  | Expr.const n _ => some n
  | _ => none

private def cabolHasHead (e : Expr) (n : Name) : Bool :=
  cabolExprHead? e == some n

private def cabolIsSuccessfulName : Name :=
  cabolName ["PlutusCore", "UPLC", "Utils", "isSuccessful"]

private def cabolIsHaltStateName : Name :=
  cabolName ["PlutusCore", "UPLC", "Utils", "isHaltState"]

private def cabolStateErrorName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekMachine", "State", "Error"]

private def cabolStateEvalName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekMachine", "State", "Eval"]

private def cabolStateReturnName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekMachine", "State", "Return"]

private def cabolStateHaltName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekMachine", "State", "Halt"]

private def cabolStateTypeName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekMachine", "State"]

private def cabolRunStepsName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekMachine", "runSteps"]

private def cabolRunStepsMatch1Name : Name :=
  Name.append cabolRunStepsName `match_1

private def cabolStepName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekMachine", "step"]

private def cabolStepMatch3Name : Name :=
  Name.append cabolStepName `match_3

private def cabolIfBoundOtherwiseErrorName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekMachine", "ifBoundOtherwiseError"]

private def cabolIfBoundOtherwiseErrorMatch1Name : Name :=
  Name.append cabolIfBoundOtherwiseErrorName `match_1

private def cabolEvalBuiltinName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekMachine", "evalBuiltin"]

private def cabolIfArgVOtherwiseErrorName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekMachine", "ifArgVOtherwiseError"]

private def cabolIfArgVOtherwiseErrorMatch1Name : Name :=
  Name.append cabolIfArgVOtherwiseErrorName `match_1

private def cabolIfArgQOtherwiseErrorName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekMachine", "ifArgQOtherwiseError"]

private def cabolIfArgQOtherwiseErrorMatch1Name : Name :=
  Name.append cabolIfArgQOtherwiseErrorName `match_1

private def cabolEvaluateBuiltinFunctionName : Name :=
  cabolName ["PlutusCore", "UPLC", "BuiltinFunctions", "Evaluate", "evaluateBuiltinFunction"]

private def cabolEvaluateBuiltinFunctionMatch1Name : Name :=
  Name.append cabolEvaluateBuiltinFunctionName `match_1

private def cabolBuiltinFunctionsListHeadListName : Name :=
  cabolName ["PlutusCore", "UPLC", "BuiltinFunctions", "List", "headList"]

private def cabolBuiltinFunctionsListTailListName : Name :=
  cabolName ["PlutusCore", "UPLC", "BuiltinFunctions", "List", "tailList"]

private def cabolBuiltinFunctionsListNullListName : Name :=
  cabolName ["PlutusCore", "UPLC", "BuiltinFunctions", "List", "nullList"]

private def cabolFrameTypeName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekMachine", "Frame"]

private def cabolFrameForceFrameName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekMachine", "Frame", "ForceFrame"]

private def cabolFrameLeftApplicationToTermName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekMachine", "Frame", "LeftApplicationToTerm"]

private def cabolFrameLeftApplicationToValueName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekMachine", "Frame", "LeftApplicationToValue"]

private def cabolFrameRightApplicationOfValueName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekMachine", "Frame", "RightApplicationOfValue"]

private def cabolFrameCaseScrutineeName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekMachine", "Frame", "CaseScrutinee"]

private def cabolCekValueTypeName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekValue", "CekValue"]

private def cabolEnvironmentEmptyName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekValue", "Environment", "EmptyEnvironment"]

private def cabolEnvironmentNonEmptyName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekValue", "Environment", "NonEmptyEnvironment"]

private def cabolCekValueVDelayName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekValue", "CekValue", "VDelay"]

private def cabolCekValueVLamName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekValue", "CekValue", "VLam"]

private def cabolCekValueVBuiltinName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekValue", "CekValue", "VBuiltin"]

private def cabolTermVarName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "Term", "Var"]

private def cabolTermLamName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "Term", "Lam"]

private def cabolTermDelayName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "Term", "Delay"]

private def cabolTermForceName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "Term", "Force"]

private def cabolTermApplyName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "Term", "Apply"]

private def cabolTermConstTermName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "Term", "Const"]

private def cabolTermBuiltinName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "Term", "Builtin"]

private def cabolTermErrorName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "Term", "Error"]

private def cabolExpectedArgsName : Name :=
  cabolName ["PlutusCore", "UPLC", "Builtins", "expectedArgs"]

private def cabolBuiltinFunIfThenElseName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "IfThenElse"]

private def cabolBuiltinFunFstPairName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "FstPair"]

private def cabolBuiltinFunSndPairName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "SndPair"]

private def cabolBuiltinFunHeadListName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "HeadList"]

private def cabolBuiltinFunTailListName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "TailList"]

private def cabolBuiltinFunNullListName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "NullList"]

private def cabolBuiltinFunMkConsName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "MkCons"]

private def cabolBuiltinFunConstrDataName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "ConstrData"]

private def cabolBuiltinFunMapDataName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "MapData"]

private def cabolBuiltinFunListDataName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "ListData"]

private def cabolBuiltinFunIDataName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "IData"]

private def cabolBuiltinFunBDataName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "BData"]

private def cabolBuiltinFunUnConstrDataName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "UnConstrData"]

private def cabolBuiltinFunUnMapDataName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "UnMapData"]

private def cabolBuiltinFunUnListDataName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "UnListData"]

private def cabolBuiltinFunEqualsDataName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "EqualsData"]

private def cabolBuiltinFunAddIntegerName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "AddInteger"]

private def cabolBuiltinFunSubtractIntegerName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "SubtractInteger"]

private def cabolBuiltinFunUnIDataName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "UnIData"]

private def cabolBuiltinFunUnBDataName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "UnBData"]

private def cabolBuiltinFunEqualsIntegerName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "EqualsInteger"]

private def cabolBuiltinFunLessThanIntegerName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "LessThanInteger"]

private def cabolBuiltinFunLessThanEqualsIntegerName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "LessThanEqualsInteger"]

private def cabolBuiltinFunMkNilDataName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "BuiltinFun", "MkNilData"]

private def cabolExpectedBuiltinArgsMoreName : Name :=
  cabolName ["PlutusCore", "UPLC", "Builtins", "ExpectedBuiltinArgs", "More"]

private def cabolExpectedBuiltinArgsOneName : Name :=
  cabolName ["PlutusCore", "UPLC", "Builtins", "ExpectedBuiltinArgs", "One"]

private def cabolExpectedBuiltinArgArgQName : Name :=
  cabolName ["PlutusCore", "UPLC", "Builtins", "ExpectedBuiltinArg", "ArgQ"]

private def cabolExpectedBuiltinArgArgVName : Name :=
  cabolName ["PlutusCore", "UPLC", "Builtins", "ExpectedBuiltinArg", "ArgV"]

private def cabolFromHaltStateMatchName : Name :=
  cabolName ["PlutusCore", "UPLC", "Utils", "fromHaltState", "match_1"]

private def cabolBoolIfThenElseName : Name :=
  cabolName ["PlutusCore", "Bool", "PlutusCore", "BoolInternal", "ifThenElse"]

private def cabolDataCaseStateName : Name :=
  cabolName ["PlutusCore", "UPLC", "PreProcess", "cabolDataCaseState"]

private def cabolDataCaseStateMatchName : Name :=
  Name.append cabolDataCaseStateName `match_1

private def cabolDataListCaseStateName : Name :=
  cabolName ["PlutusCore", "UPLC", "PreProcess", "cabolDataListCaseState"]

private def cabolDataListCaseStateMatchName : Name :=
  Name.append cabolDataListCaseStateName `match_1

private def cabolPairDataListCaseStateName : Name :=
  cabolName ["PlutusCore", "UPLC", "PreProcess", "cabolPairDataListCaseState"]

private def cabolPairDataListCaseStateMatchName : Name :=
  Name.append cabolPairDataListCaseStateName `match_1

private def cabolConstListCaseStateName : Name :=
  cabolName ["PlutusCore", "UPLC", "PreProcess", "cabolConstListCaseState"]

private def cabolConstListCaseStateMatchName : Name :=
  Name.append cabolConstListCaseStateName `match_1

private def cabolContinueValueName : Name :=
  cabolName ["PlutusCore", "UPLC", "PreProcess", "cabolContinueValue"]

private def cabolRunDataListOpResidualName : Name :=
  cabolName ["PlutusCore", "UPLC", "PreProcess", "cabolRunDataListOpResidual"]

private def cabolRunPairDataListOpResidualName : Name :=
  cabolName ["PlutusCore", "UPLC", "PreProcess", "cabolRunPairDataListOpResidual"]

private def cabolRunConstListOpResidualName : Name :=
  cabolName ["PlutusCore", "UPLC", "PreProcess", "cabolRunConstListOpResidual"]

private def cabolRunUnMapDataResidualName : Name :=
  cabolName ["PlutusCore", "UPLC", "PreProcess", "cabolRunUnMapDataResidual"]

private def cabolDataTypeName : Name :=
  cabolName ["PlutusCore", "Data", "PlutusCore", "DataInternal", "Data"]

private def cabolDataCasesOnName : Name :=
  Name.append cabolDataTypeName `casesOn

private def cabolDataConstrName : Name :=
  cabolName ["PlutusCore", "Data", "PlutusCore", "DataInternal", "Data", "Constr"]

private def cabolDataMapName : Name :=
  cabolName ["PlutusCore", "Data", "PlutusCore", "DataInternal", "Data", "Map"]

private def cabolDataListName : Name :=
  cabolName ["PlutusCore", "Data", "PlutusCore", "DataInternal", "Data", "List"]

private def cabolDataIName : Name :=
  cabolName ["PlutusCore", "Data", "PlutusCore", "DataInternal", "Data", "I"]

private def cabolDataBName : Name :=
  cabolName ["PlutusCore", "Data", "PlutusCore", "DataInternal", "Data", "B"]

private def cabolPlutusEqualsDataName : Name :=
  cabolName ["PlutusCore", "Data", "PlutusCore", "DataInternal", "equalsData"]

private def cabolIsDataClassName : Name :=
  cabolName ["CardanoLedgerApi", "IsData", "Class", "IsData"]

private def cabolIsDataToDataName : Name :=
  Name.append cabolIsDataClassName `toData

private def cabolLedgerMkDataConstrName : Name :=
  cabolName ["CardanoLedgerApi", "IsData", "Class", "mkDataConstr"]

private def cabolAddressTypeName : Name :=
  cabolName ["CardanoLedgerApi", "V1", "Address", "Address"]

private def cabolCredentialTypeName : Name :=
  cabolName ["CardanoLedgerApi", "V1", "Credential", "Credential"]

private def cabolPubKeyCredentialName : Name :=
  Name.append cabolCredentialTypeName `PubKeyCredential

private def cabolScriptCredentialName : Name :=
  Name.append cabolCredentialTypeName `ScriptCredential

private def cabolTxOutTypeName : Name :=
  cabolName ["CardanoLedgerApi", "V2", "Tx", "TxOut"]

private def cabolV3TxInInfoTypeName : Name :=
  cabolName ["CardanoLedgerApi", "V3", "Contexts", "TxInInfo"]

private def cabolV3TxInfoTypeName : Name :=
  cabolName ["CardanoLedgerApi", "V3", "Contexts", "TxInfo"]

private def cabolV3ScriptContextTypeName : Name :=
  cabolName ["CardanoLedgerApi", "V3", "Contexts", "ScriptContext"]

private def cabolV1TxInfoInputsToListDataName : Name :=
  cabolName ["CardanoLedgerApi", "V1", "Contexts", "txInfoInputsToListData"]

private def cabolV1TxInfoOutputsToListDataName : Name :=
  cabolName ["CardanoLedgerApi", "V1", "Contexts", "txInfoOutputsToListData"]

private def cabolV1TxInfoDCertsToListDataName : Name :=
  cabolName ["CardanoLedgerApi", "V1", "Contexts", "txInfoDCertsToListData"]

private def cabolV1TxInfoWdrlToListDataName : Name :=
  cabolName ["CardanoLedgerApi", "V1", "Contexts", "txInfoWdrlToListData"]

private def cabolV1TxInfoDataToListDataName : Name :=
  cabolName ["CardanoLedgerApi", "V1", "Contexts", "txInfoDataToListData"]

private def cabolV1TxInfoSignatoriesToListDataName : Name :=
  cabolName ["CardanoLedgerApi", "V1", "Contexts", "txInfoSignatoriesToListData"]

private def cabolV2TxInfoInputsToListDataName : Name :=
  cabolName ["CardanoLedgerApi", "V2", "Contexts", "txInfoInputsToListData"]

private def cabolV2TxInfoOutputsToListDataName : Name :=
  cabolName ["CardanoLedgerApi", "V2", "Contexts", "txInfoOutputsToListData"]

private def cabolV2TxInfoWdrlToListPairDataName : Name :=
  cabolName ["CardanoLedgerApi", "V2", "Contexts", "txInfoWdrlToListPairData"]

private def cabolV2TxInfoDataToListPairDataName : Name :=
  cabolName ["CardanoLedgerApi", "V2", "Contexts", "txInfoDataToListPairData"]

private def cabolV2TxInfoRedeemersToListPairDataName : Name :=
  cabolName ["CardanoLedgerApi", "V2", "Contexts", "txInfoRedeemersToListPairData"]

private def cabolV3TxInfoInputsToListDataName : Name :=
  cabolName ["CardanoLedgerApi", "V3", "Contexts", "txInfoInputsToListData"]

private def cabolV3TxInfoReferenceInputsToListDataName : Name :=
  cabolName ["CardanoLedgerApi", "V3", "Contexts", "txInfoReferenceInputsToListData"]

private def cabolV3TxInfoOutputsToListDataName : Name :=
  cabolName ["CardanoLedgerApi", "V3", "Contexts", "txInfoOutputsToListData"]

private def cabolV3TxInfoProposalProcsToListDataName : Name :=
  cabolName ["CardanoLedgerApi", "V3", "Contexts", "txInfoProposalProcsToListData"]

private def cabolV3TxInfoTxCertsToListDataName : Name :=
  cabolName ["CardanoLedgerApi", "V3", "Contexts", "txInfoTxCertsToListData"]

private def cabolV3WithdrawalsToListPairDataName : Name :=
  cabolName ["CardanoLedgerApi", "V3", "Contexts", "withdrawalsToListPairData"]

private def cabolV3TxInfoRedeemersToListPairDataName : Name :=
  cabolName ["CardanoLedgerApi", "V3", "Contexts", "txInfoRedeemersToListPairData"]

private def cabolV3GovernanceVoteMapToListPairDataName : Name :=
  cabolName ["CardanoLedgerApi", "V3", "Contexts", "governanceVoteMapToListPairData"]

private def cabolV3VoterMapToListPairDataName : Name :=
  cabolName ["CardanoLedgerApi", "V3", "Contexts", "voterMapToListPairData"]

private def cabolIntegerTypeName : Name :=
  cabolName ["PlutusCore", "Integer", "Integer"]

private def cabolAddIntegerName : Name :=
  cabolName ["PlutusCore", "Integer", "PlutusCore", "IntegerInternal", "addInteger"]

private def cabolSubtractIntegerName : Name :=
  cabolName ["PlutusCore", "Integer", "PlutusCore", "IntegerInternal", "subtractInteger"]

private def cabolEqualsIntegerName : Name :=
  cabolName ["PlutusCore", "Integer", "PlutusCore", "IntegerInternal", "equalsInteger"]

private def cabolLessThanIntegerName : Name :=
  cabolName ["PlutusCore", "Integer", "PlutusCore", "IntegerInternal", "lessThanInteger"]

private def cabolLessThanEqualsIntegerName : Name :=
  cabolName ["PlutusCore", "Integer", "PlutusCore", "IntegerInternal", "lessThanEqualsInteger"]

private def cabolByteStringTypeName : Name :=
  cabolName ["PlutusCore", "ByteString", "PlutusCore", "ByteStringInternal", "ByteString"]

private def cabolByteStringMkName : Name :=
  cabolName ["PlutusCore", "ByteString", "PlutusCore", "ByteStringInternal", "ByteString", "mk"]

private def cabolByteStringEmptyName : Name :=
  cabolName ["PlutusCore", "ByteString", "PlutusCore", "ByteStringInternal", "emptyByteString"]

private def cabolByteStringStringToByteStringName : Name :=
  cabolName ["PlutusCore", "ByteString", "PlutusCore", "ByteStringInternal", "ByteString", "stringToByteString"]

private def cabolLovelaceOfName : Name :=
  cabolName ["CardanoLedgerApi", "V1", "Value", "lovelaceOf"]

private def cabolConstTypeName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "Const"]

private def cabolCekValueVConName : Name :=
  cabolName ["PlutusCore", "UPLC", "CekValue", "CekValue", "VCon"]

private def cabolTermConstDataName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "Const", "Data"]

private def cabolTermConstIntegerName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "Const", "Integer"]

private def cabolTermConstByteStringName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "Const", "ByteString"]

private def cabolTermConstPairDataName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "Const", "PairData"]

private def cabolTermConstPairName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "Const", "Pair"]

private def cabolTermConstDataListName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "Const", "ConstDataList"]

private def cabolTermConstPairDataListName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "Const", "ConstPairDataList"]

private def cabolTermConstListName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "Const", "ConstList"]

private def cabolTermConstBoolName : Name :=
  cabolName ["PlutusCore", "UPLC", "Term", "Const", "Bool"]

private def cabolDataType : Expr :=
  mkConst cabolDataTypeName

private def cabolIntegerType : Expr :=
  mkConst cabolIntegerTypeName

private def cabolByteStringType : Expr :=
  mkConst cabolByteStringTypeName

private def cabolConstType : Expr :=
  mkConst cabolConstTypeName

private def cabolStateType : Expr :=
  mkConst cabolStateTypeName

private def cabolFrameType : Expr :=
  mkConst cabolFrameTypeName

private def cabolCekValueType : Expr :=
  mkConst cabolCekValueTypeName

private def cabolBoolType : Expr :=
  mkConst ``Bool

private def cabolTrueExpr : Expr :=
  mkConst ``true

private def cabolFalseExpr : Expr :=
  mkConst ``false

private def cabolNatLit? : Expr → Option Nat
  | Expr.lit (Literal.natVal n) => some n
  | Expr.app (Expr.app (Expr.app (Expr.const ``OfNat.ofNat _) ty)
      (Expr.lit (Literal.natVal n))) _inst =>
      if cabolHasHead ty ``Nat then some n else none
  | Expr.mdata _ body => cabolNatLit? body
  | _ => none

private def cabolStringLit? : Expr → Option String
  | Expr.lit (Literal.strVal s) => some s
  | Expr.mdata _ body => cabolStringLit? body
  | _ => none

private partial def cabolByteStringEmpty? : Expr → Bool
  | Expr.mdata _ body => cabolByteStringEmpty? body
  | e =>
      if cabolHasHead e cabolByteStringEmptyName then
        true
      else if cabolHasHead e cabolByteStringMkName ||
              cabolHasHead e cabolByteStringStringToByteStringName then
        match e.getAppArgs[0]? with
        | some s => cabolStringLit? s == some ""
        | none => false
      else
        false

private def cabolDataBEmpty? (d : Expr) : Bool :=
  if cabolHasHead d cabolDataBName then
    match d.getAppArgs[0]? with
    | some bs => cabolByteStringEmpty? bs
    | none => false
  else
    false

private def cabolListType (elem : Expr) : Expr :=
  mkApp (mkConst ``List [levelZero]) elem

private def cabolPairType (left right : Expr) : Expr :=
  mkApp2 (mkConst ``Prod [levelZero, levelZero]) left right

private def cabolPropMotive (domain : Expr) : Expr :=
  mkLambda `x BinderInfo.default domain (mkSort levelZero)

private def cabolMkIsSuccessful (state : Expr) : Expr :=
  mkApp (mkConst cabolIsSuccessfulName) state

private def cabolApply1 (f a : Expr) : Expr :=
  headBeta' (mkApp f a)

private def cabolApply2 (f a b : Expr) : Expr :=
  headBeta' (mkApp2 f a b)

private def cabolIsNamedType (ty : Expr) (n : Name) : Bool :=
  cabolExprHead? ty == some n

private def cabolAppArgsForHead? (e : Expr) (n : Name) : Option (Array Expr) :=
  let (f, args) := getAppFnWithArgs e
  if cabolHasHead f n then some args else none

private def cabolListElemType? (ty : Expr) : Option Expr :=
  match cabolAppArgsForHead? ty ``List with
  | some args => args[0]?
  | none => none

private def cabolMkListExpr (elem : Expr) (items : List Expr) : Expr :=
  items.foldr
    (fun item acc => mkApp3 (mkConst ``List.cons [levelZero]) elem item acc)
    (mkApp (mkConst ``List.nil [levelZero]) elem)

private partial def cabolExprListToArray? (xs : Expr) : Option (Array Expr) :=
  if cabolHasHead xs ``List.nil then
    some #[]
  else if cabolHasHead xs ``List.cons then
    match xs.getAppArgs[1]?, xs.getAppArgs[2]? with
    | some head, some tail =>
        match cabolExprListToArray? tail with
        | some rest => some (#[head] ++ rest)
        | none => none
    | _, _ => none
  else
    none

private def cabolExprListCons? (xs : Expr) : Option (Expr × Expr) :=
  if cabolHasHead xs ``List.cons then
    match xs.getAppArgs[1]?, xs.getAppArgs[2]? with
    | some head, some tail => some (head, tail)
    | _, _ => none
  else
    none

private partial def cabolExprListGet? (xs : Expr) (idx : Nat) : Option Expr :=
  if cabolHasHead xs ``List.cons then
    match idx, xs.getAppArgs[1]?, xs.getAppArgs[2]? with
    | 0, some head, _ => some head
    | Nat.succ idx, _, some tail => cabolExprListGet? tail idx
    | _, _, _ => none
  else
    none

private def cabolMkFrameListCons (frame rest : Expr) : Expr :=
  mkApp3 (mkConst ``List.cons [levelZero]) cabolFrameType frame rest

private def cabolMkCekValueList (items : List Expr) : Expr :=
  cabolMkListExpr cabolCekValueType items

private def cabolMkDataConstr (tag : Int) (fields : List Expr) : TranslateEnvT Expr := do
  mkExpr <| mkApp2 (mkConst cabolDataConstrName)
    (← mkIntLitExpr tag)
    (cabolMkListExpr cabolDataType fields)

private def cabolMkDataMap (pairs : Expr) : Expr :=
  mkApp (mkConst cabolDataMapName) pairs

private def cabolMkDataList (items : Expr) : Expr :=
  mkApp (mkConst cabolDataListName) items

private def cabolMkDataI (value : Expr) : Expr :=
  mkApp (mkConst cabolDataIName) value

private def cabolMkDataB (value : Expr) : Expr :=
  mkApp (mkConst cabolDataBName) value

def cabolKnownValueToData? (ty value : Expr) : TranslateEnvT (Option Expr) := do
  let ty ← whnf ty
  match cabolListElemType? ty with
  | some elemTy =>
      let elemTy ← whnf elemTy
      match cabolAppArgsForHead? elemTy ``Prod with
      | some args =>
          match args[0]?, args[1]? with
          | some left, some right =>
              let left ← whnf left
              let right ← whnf right
              if cabolIsNamedType left cabolDataTypeName &&
                 cabolIsNamedType right cabolDataTypeName then
                return some (cabolMkDataMap value)
              else
                return none
          | _, _ => return none
      | none => return none
  | none => return none

private def cabolMkIntLeExpr (a b : Expr) : TranslateEnvT Expr := do
  let leInst ←
    match ← trySynthConstraintInstance? (mkApp (← mkLEConst) cabolIntegerType) with
    | some inst => pure inst
    | none => throwEnvError "cabolMkIntLeExpr: synthesize instance for LE Integer failed"
  return mkApp4 (← mkLeOp) cabolIntegerType leInst a b

private def cabolMkDecideProp (p : Expr) : TranslateEnvT Expr := do
  return mkApp (← mkBlasterDecideConst) p

private def cabolRewriteWithEqualityMap (eqs : EqualityMap) (e : Expr) : Expr :=
  if e.hasLooseBVars then e else e.replace fun a => eqs.get? a

private def cabolFirstPolicyFirstToken?
    (value : Expr) : Option (Expr × Expr × Expr) :=
  match cabolExprListCons? value with
  | some (policyPair, _) =>
      if cabolHasHead policyPair ``Prod.mk then
        match policyPair.getAppArgs[2]?, policyPair.getAppArgs[3]? with
        | some policyData, some tokenMapData =>
            if cabolHasHead policyData cabolDataBName &&
                cabolHasHead tokenMapData cabolDataMapName then
              match tokenMapData.getAppArgs[0]? with
              | some tokenMap =>
                  match cabolExprListCons? tokenMap with
                  | some (tokenPair, _) =>
                      if cabolHasHead tokenPair ``Prod.mk then
                        match tokenPair.getAppArgs[2]?, tokenPair.getAppArgs[3]? with
                        | some tokenData, some amountData =>
                            if cabolHasHead tokenData cabolDataBName &&
                                cabolHasHead amountData cabolDataIName then
                              match amountData.getAppArgs[0]? with
                              | some amount => some (policyData, tokenData, amount)
                              | none => none
                            else
                              none
                        | _, _ => none
                      else
                        none
                  | none => none
              | none => none
            else
              none
        | _, _ => none
      else
        none
  | none => none

private def cabolFirstPolicyFirstTokenAmount? (value : Expr) : Option Expr :=
  match cabolFirstPolicyFirstToken? value with
  | some (_, _, amount) => some amount
  | none => none

private def cabolRewriteNativeAssetAmountWithEqualityMap
    (eqs : EqualityMap) (e : Expr) : Expr :=
  match cabolFirstPolicyFirstTokenAmount? e with
  | some amount => cabolRewriteWithEqualityMap eqs amount
  | none => cabolRewriteWithEqualityMap eqs e

private def cabolRewriteIntegerPairWithEqualityMap
    (eqs : EqualityMap) (lhs rhs : Expr) : Expr × Expr :=
  (cabolRewriteWithEqualityMap eqs lhs, cabolRewriteWithEqualityMap eqs rhs)

def cabolReducePlutusIntegerBuiltin? (f : Expr) (args : Array Expr) : TranslateEnvT (Option Expr) := do
  if args.size != 2 then return none
  let a := (← rewriteUsingEqualityMap? args[0]!).getD args[0]!
  let b := (← rewriteUsingEqualityMap? args[1]!).getD args[1]!
  if cabolHasHead f cabolAddIntegerName then
    setRestart
    return some (mkApp2 (← mkIntAddOp) a b)
  else if cabolHasHead f cabolSubtractIntegerName then
    setRestart
    return some (mkApp2 (← mkIntAddOp) a (mkApp (← mkIntNegOp) b))
  else if cabolHasHead f cabolEqualsIntegerName then
    setRestart
    return some (← cabolMkDecideProp (← mkIntEqExpr a b))
  else if cabolHasHead f cabolLessThanIntegerName then
    setRestart
    return some (← cabolMkDecideProp (← mkIntLtExpr a b))
  else if cabolHasHead f cabolLessThanEqualsIntegerName then
    setRestart
    return some (← cabolMkDecideProp (← cabolMkIntLeExpr a b))
  else
    return none

private def cabolToDataApp? (e : Expr) : Option (Expr × Expr) :=
  let (f, args) := getAppFnWithArgs e
  if cabolHasHead f cabolIsDataToDataName && args.size == 3 then
    match args[0]?, args[2]? with
    | some ty, some value => some (ty, value)
    | _, _ => none
  else
    none

private def cabolKnownToDataTxOutValue? (d : Expr) : Option Expr :=
  match cabolToDataApp? d with
  | some (ty, out) =>
      if cabolIsNamedType ty cabolTxOutTypeName then
        some (cabolMkDataMap (mkProj cabolTxOutTypeName 1 out))
      else
        none
  | none => none

private def cabolKnownToDataTxInInfoResolvedValue? (d : Expr) : Option Expr :=
  match cabolToDataApp? d with
  | some (ty, input) =>
      if cabolIsNamedType ty cabolV3TxInInfoTypeName then
        let resolved := mkProj cabolV3TxInInfoTypeName 1 input
        some (cabolMkDataMap (mkProj cabolTxOutTypeName 1 resolved))
      else
        none
  | none => none

private def cabolKnownDataMapPairs? (d : Expr) : Option Expr :=
  if cabolHasHead d cabolDataMapName then
    d.getAppArgs[0]?
  else
    match cabolKnownToDataTxOutValue? d with
    | some valueData =>
        if cabolHasHead valueData cabolDataMapName then
          valueData.getAppArgs[0]?
        else
          none
    | none =>
        match cabolKnownToDataTxInInfoResolvedValue? d with
        | some valueData =>
            if cabolHasHead valueData cabolDataMapName then
              valueData.getAppArgs[0]?
            else
              none
        | none => none

private def cabolMkToData? (value : Expr) : TranslateEnvT (Option Expr) := do
  let ty ← whnf (← inferTypeEnv value)
  if cabolIsNamedType ty cabolDataTypeName then
    return some value
  else
    let constraint := mkApp (mkConst cabolIsDataClassName [levelZero]) ty
    match ← trySynthConstraintInstance? constraint with
    | some inst =>
        return some (mkAppN (mkConst cabolIsDataToDataName [levelZero]) #[ty, inst, value])
    | none =>
        return none

private partial def cabolNameHasPrefix (n pref : Name) : Bool :=
  if n == pref then
    true
  else
    match n with
    | Name.str parent _ => cabolNameHasPrefix parent pref
    | Name.num parent _ => cabolNameHasPrefix parent pref
    | _ => false

private partial def cabolNameHasComponent (n : Name) (part : String) : Bool :=
  match n with
  | Name.str parent s => s == part || cabolNameHasComponent parent part
  | Name.num parent _ => cabolNameHasComponent parent part
  | _ => false

private def cabolIsKnownTxInfoDataListPrivateWorkerName (n : Name) : Bool :=
  cabolNameHasComponent n "go" &&
    (cabolNameHasComponent n "txInfoInputsToListData" ||
     cabolNameHasComponent n "txInfoOutputsToListData" ||
     cabolNameHasComponent n "txInfoDCertsToListData" ||
     cabolNameHasComponent n "txInfoWdrlToListData" ||
     cabolNameHasComponent n "txInfoDataToListData" ||
     cabolNameHasComponent n "txInfoSignatoriesToListData" ||
     cabolNameHasComponent n "txInfoReferenceInputsToListData" ||
     cabolNameHasComponent n "txInfoProposalProcsToListData" ||
     cabolNameHasComponent n "txInfoTxCertsToListData")

private def cabolIsKnownTxInfoDataListMapper (f : Expr) : Bool :=
  match cabolExprHead? f with
  | some n =>
      cabolNameHasPrefix n cabolV1TxInfoInputsToListDataName ||
      cabolNameHasPrefix n cabolV1TxInfoOutputsToListDataName ||
      cabolNameHasPrefix n cabolV1TxInfoDCertsToListDataName ||
      cabolNameHasPrefix n cabolV1TxInfoWdrlToListDataName ||
      cabolNameHasPrefix n cabolV1TxInfoDataToListDataName ||
      cabolNameHasPrefix n cabolV1TxInfoSignatoriesToListDataName ||
      cabolNameHasPrefix n cabolV2TxInfoInputsToListDataName ||
      cabolNameHasPrefix n cabolV2TxInfoOutputsToListDataName ||
      cabolNameHasPrefix n cabolV3TxInfoInputsToListDataName ||
      cabolNameHasPrefix n cabolV3TxInfoReferenceInputsToListDataName ||
      cabolNameHasPrefix n cabolV3TxInfoOutputsToListDataName ||
      cabolNameHasPrefix n cabolV3TxInfoProposalProcsToListDataName ||
      cabolNameHasPrefix n cabolV3TxInfoTxCertsToListDataName
  | none => false

private def cabolIsKnownTxInfoDataListMapperOrWorker (f : Expr) : Bool :=
  cabolIsKnownTxInfoDataListMapper f ||
    match cabolExprHead? f with
    | some n => cabolIsKnownTxInfoDataListPrivateWorkerName n
    | none => false

private def cabolIsKnownTxInfoPairDataListMapper (f : Expr) : Bool :=
  match cabolExprHead? f with
  | some n =>
      cabolNameHasPrefix n cabolV2TxInfoWdrlToListPairDataName ||
      cabolNameHasPrefix n cabolV2TxInfoDataToListPairDataName ||
      cabolNameHasPrefix n cabolV2TxInfoRedeemersToListPairDataName ||
      cabolNameHasPrefix n cabolV3WithdrawalsToListPairDataName ||
      cabolNameHasPrefix n cabolV3TxInfoRedeemersToListPairDataName ||
      cabolNameHasPrefix n cabolV3GovernanceVoteMapToListPairDataName ||
      cabolNameHasPrefix n cabolV3VoterMapToListPairDataName
  | none => false

private def cabolIsKnownTxInfoDataListExpr (e : Expr) : Bool :=
  let (f, args) := getAppFnWithArgs e
  if args.size == 1 then
    cabolIsKnownTxInfoDataListMapper f ||
      match cabolExprHead? f with
      | some n => cabolIsKnownTxInfoDataListPrivateWorkerName n
      | none => false
  else
    false

private def cabolIsKnownTxInfoPairDataListExpr (e : Expr) : Bool :=
  let (f, args) := getAppFnWithArgs e
  if args.size == 1 then
    cabolIsKnownTxInfoPairDataListMapper f
  else
    false

def cabolKeepTxInfoSerializationAppCompact? (f : Expr) (args : Array Expr) : Bool :=
  if args.size != 1 then
    false
  else if cabolHasHead f cabolDataListName ||
          cabolHasHead f cabolTermConstDataListName then
    cabolIsKnownTxInfoDataListExpr args[0]!
  else if cabolHasHead f cabolDataMapName ||
          cabolHasHead f cabolTermConstPairDataListName then
    cabolIsKnownTxInfoPairDataListExpr args[0]!
  else
    false

def cabolKeepCekFrameListAppCompact? (f : Expr) (args : Array Expr) : Bool :=
  if cabolHasHead f ``List.cons && args.size == 3 then
    exprEq args[0]! cabolFrameType
  else if cabolHasHead f ``List.nil && args.size == 1 then
    exprEq args[0]! cabolFrameType
  else
    false

def cabolKeepCekEnvironmentAppCompact? (f : Expr) (args : Array Expr) : Bool :=
  if cabolHasHead f cabolEnvironmentEmptyName && args.size == 0 then
    true
  else if cabolHasHead f cabolEnvironmentNonEmptyName && args.size == 3 then
    true
  else
    false

private partial def cabolKnownTxInfoDataListHead? (head : Expr) : TranslateEnvT (Option Expr) := do
  let ty ← whnf (← inferTypeEnv head)
  if cabolIsNamedType ty cabolTxOutTypeName then
    let address := mkProj cabolTxOutTypeName 0 head
    let value := mkProj cabolTxOutTypeName 1 head
    let datum := mkProj cabolTxOutTypeName 2 head
    let refScript := mkProj cabolTxOutTypeName 3 head
    let some addressData ← cabolMkToData? address | return none
    let some datumData ← cabolMkToData? datum | return none
    let some refScriptData ← cabolMkToData? refScript | return none
    return some (← cabolMkDataConstr 0
      [addressData, cabolMkDataMap value, datumData, refScriptData])
  else if cabolIsNamedType ty cabolV3TxInInfoTypeName then
    let outRef := mkProj cabolV3TxInInfoTypeName 0 head
    let resolved := mkProj cabolV3TxInInfoTypeName 1 head
    let some outRefData ← cabolMkToData? outRef | return none
    let some resolvedData ← cabolKnownTxInfoDataListHead? resolved | return none
    return some (← cabolMkDataConstr 0 [outRefData, resolvedData])
  else
    cabolMkToData? head

private partial def cabolKnownTxInfoDataList?
    (f xs : Expr) : TranslateEnvT (Option Expr) := do
  if cabolHasHead xs ``List.nil then
    return some (cabolMkListExpr cabolDataType [])
  else if cabolHasHead xs ``List.cons then
    match xs.getAppArgs[1]?, xs.getAppArgs[2]? with
    | some head, some tail =>
        let some headData ← cabolKnownTxInfoDataListHead? head | return none
        let tailData ←
          match ← cabolKnownTxInfoDataList? f tail with
          | some reducedTail => pure reducedTail
          | none => pure (mkApp f tail)
        return some (mkApp3 (mkConst ``List.cons [levelZero]) cabolDataType headData tailData)
    | _, _ =>
        return none
  else
    return none

private def cabolReduceKnownTxInfoDataListApp?
    (f : Expr) (args : Array Expr) : TranslateEnvT (Option Expr) := do
  unless cabolIsKnownTxInfoDataListMapperOrWorker f && args.size == 1 do
    return none
  cabolKnownTxInfoDataList? f args[0]!

private def cabolReduceKnownTxInfoDataListExpr?
    (xs : Expr) : TranslateEnvT (Option Expr) := do
  let (f, args) := getAppFnWithArgs xs
  cabolReduceKnownTxInfoDataListApp? f args

private def cabolIsKnownSignatoryDataListMapper (f : Expr) : Bool :=
  match cabolExprHead? f with
  | some n => cabolNameHasPrefix n cabolV1TxInfoSignatoriesToListDataName
  | none => false

private partial def cabolNormalizeKnownSignatoryDataList? (xs : Expr) : Option Expr :=
  let (f, args) := getAppFnWithArgs xs
  if cabolIsKnownSignatoryDataListMapper f && args.size == 1 then
    cabolNormalizeKnownSignatoryDataList? args[0]!
  else if cabolHasHead xs ``List.nil then
    some (cabolMkListExpr cabolDataType [])
  else if cabolHasHead xs ``List.cons then
    match xs.getAppArgs[1]?, xs.getAppArgs[2]? with
    | some head, some tail =>
        match cabolNormalizeKnownSignatoryDataList? tail with
        | some reducedTail =>
            some (mkApp3 (mkConst ``List.cons [levelZero])
              cabolDataType (mkApp (mkConst cabolDataBName) head) reducedTail)
        | none =>
            some (mkApp3 (mkConst ``List.cons [levelZero])
              cabolDataType (mkApp (mkConst cabolDataBName) head) tail)
    | _, _ => none
  else
    none

private def cabolListEmptiness? (xs : Expr) : Option Bool :=
  if cabolHasHead xs ``List.nil then
    some true
  else if cabolHasHead xs ``List.cons then
    some false
  else
    none

private def cabolKnownTxInfoDataListPrivateWorkerEmpty? (xs : Expr) : Option Bool :=
  let (f, args) := getAppFnWithArgs xs
  match cabolExprHead? f with
  | some n =>
      if args.size == 1 && cabolIsKnownTxInfoDataListPrivateWorkerName n then
        cabolListEmptiness? args[0]!
      else
        none
  | none => none

def cabolKnownMappedDataListEmpty? (xs : Expr) : Option Bool :=
  match cabolListEmptiness? xs with
  | some empty => some empty
  | none =>
      match cabolKnownTxInfoDataListPrivateWorkerEmpty? xs with
      | some empty => some empty
      | none =>
          let (f, args) := getAppFnWithArgs xs
          if args.size == 1 &&
             (cabolIsKnownTxInfoDataListMapper f ||
              cabolIsKnownSignatoryDataListMapper f) then
            cabolListEmptiness? args[0]!
          else
            none

private def cabolKnownMappedPairDataListEmpty? (xs : Expr) : Option Bool :=
  match cabolListEmptiness? xs with
  | some empty => some empty
  | none =>
      let (f, args) := getAppFnWithArgs xs
      if args.size == 1 && cabolIsKnownTxInfoPairDataListMapper f then
        cabolListEmptiness? args[0]!
      else
        none

private def cabolKnownPairDataListCons? (xs : Expr) : Option (Expr × Expr) :=
  cabolExprListCons? xs

private def cabolKnownPairDataListFirstAsset?
    (xs : Expr) : Option (Expr × Expr × Expr × Expr) :=
  match cabolKnownPairDataListCons? xs with
  | some (firstPair, _) =>
      match cabolFirstPolicyFirstToken? xs with
      | some (policyData, tokenData, amount) =>
          some (firstPair, policyData, tokenData, amount)
      | none => none
  | none => none

private def cabolMkDataPair (left right : Expr) : Expr :=
  mkApp4 (mkConst ``Prod.mk [levelZero, levelZero])
    cabolDataType cabolDataType left right

private partial def cabolKnownTxInfoPairDataList?
    (f xs : Expr) : TranslateEnvT (Option Expr) := do
  if cabolHasHead xs ``List.nil then
    return some (cabolMkListExpr (cabolPairType cabolDataType cabolDataType) [])
  else if cabolHasHead xs ``List.cons then
    match xs.getAppArgs[1]?, xs.getAppArgs[2]? with
    | some head, some tail =>
        let key := mkProj ``Prod 0 head
        let value := mkProj ``Prod 1 head
        let some keyData ← cabolMkToData? key | return none
        let some valueData ← cabolMkToData? value | return none
        let tailData ←
          match ← cabolKnownTxInfoPairDataList? f tail with
          | some reducedTail => pure reducedTail
          | none => pure (mkApp f tail)
        return some (mkApp3 (mkConst ``List.cons [levelZero])
          (cabolPairType cabolDataType cabolDataType)
          (cabolMkDataPair keyData valueData)
          tailData)
    | _, _ =>
        return none
  else
    return none

def cabolReduceKnownTxInfoPairDataListApp?
    (f : Expr) (args : Array Expr) : TranslateEnvT (Option Expr) := do
  unless cabolIsKnownTxInfoPairDataListMapper f && args.size == 1 do
    return none
  cabolKnownTxInfoPairDataList? f args[0]!

private partial def cabolKnownToDataListElems? (xs : Expr) : TranslateEnvT (Option Expr) := do
  if cabolHasHead xs ``List.nil then
    return some (cabolMkListExpr cabolDataType [])
  else if cabolHasHead xs ``List.cons then
    match xs.getAppArgs[1]?, xs.getAppArgs[2]? with
    | some head, some tail =>
        let some headData ← cabolKnownTxInfoDataListHead? head | return none
        let some tailData ← cabolKnownToDataListElems? tail | return none
        return some (mkApp3 (mkConst ``List.cons [levelZero]) cabolDataType headData tailData)
    | _, _ =>
        return none
  else
    return none

private def cabolKnownListToData? (elemTy xs : Expr) : TranslateEnvT (Option Expr) := do
  let elemTy ← whnf elemTy
  unless cabolIsNamedType elemTy cabolV3TxInInfoTypeName ||
         cabolIsNamedType elemTy cabolTxOutTypeName ||
         cabolIsNamedType elemTy cabolDataTypeName do
    return none
  match ← cabolKnownToDataListElems? xs with
  | some items => return some (cabolMkDataList items)
  | none => return none

private def cabolKnownAddressToData? (addr : Expr) : TranslateEnvT (Option Expr) := do
  let cred := mkProj cabolAddressTypeName 0 addr
  let stake := mkProj cabolAddressTypeName 1 addr
  let some credData ← cabolMkToData? cred | return none
  let some stakeData ← cabolMkToData? stake | return none
  return some (← cabolMkDataConstr 0 [credData, stakeData])

private def cabolKnownCredentialToData? (cred : Expr) : TranslateEnvT (Option Expr) := do
  let args := cred.getAppArgs
  if cabolHasHead cred cabolPubKeyCredentialName then
    match args[0]? with
    | some pk => return some (← cabolMkDataConstr 0 [mkApp (mkConst cabolDataBName) pk])
    | none => return none
  else if cabolHasHead cred cabolScriptCredentialName then
    match args[0]? with
    | some sh => return some (← cabolMkDataConstr 1 [mkApp (mkConst cabolDataBName) sh])
    | none => return none
  else
    return none

private def cabolKnownTxOutToData? (out : Expr) : TranslateEnvT (Option Expr) := do
  let address := mkProj cabolTxOutTypeName 0 out
  let value := mkProj cabolTxOutTypeName 1 out
  let datum := mkProj cabolTxOutTypeName 2 out
  let refScript := mkProj cabolTxOutTypeName 3 out
  let some addressData ← cabolMkToData? address | return none
  let some datumData ← cabolMkToData? datum | return none
  let some refScriptData ← cabolMkToData? refScript | return none
  return some (← cabolMkDataConstr 0 [addressData, cabolMkDataMap value, datumData, refScriptData])

private def cabolKnownTxInInfoToData? (input : Expr) : TranslateEnvT (Option Expr) := do
  let outRef := mkProj cabolV3TxInInfoTypeName 0 input
  let resolved := mkProj cabolV3TxInInfoTypeName 1 input
  let some outRefData ← cabolMkToData? outRef | return none
  let some resolvedData ← cabolKnownTxInfoDataListHead? resolved | return none
  return some (← cabolMkDataConstr 0 [outRefData, resolvedData])

private def cabolKnownTxInfoToData? (info : Expr) : TranslateEnvT (Option Expr) := do
  let inputs := mkProj cabolV3TxInfoTypeName 0 info
  let referenceInputs := mkProj cabolV3TxInfoTypeName 1 info
  let outputs := mkProj cabolV3TxInfoTypeName 2 info
  let fee := mkProj cabolV3TxInfoTypeName 3 info
  let mint := mkProj cabolV3TxInfoTypeName 4 info
  let txCerts := mkProj cabolV3TxInfoTypeName 5 info
  let withdrawals := mkProj cabolV3TxInfoTypeName 6 info
  let validRange := mkProj cabolV3TxInfoTypeName 7 info
  let signatories := mkProj cabolV3TxInfoTypeName 8 info
  let redeemers := mkProj cabolV3TxInfoTypeName 9 info
  let dataMap := mkProj cabolV3TxInfoTypeName 10 info
  let txId := mkProj cabolV3TxInfoTypeName 11 info
  let votes := mkProj cabolV3TxInfoTypeName 12 info
  let proposalProcedures := mkProj cabolV3TxInfoTypeName 13 info
  let currentTreasuryAmount := mkProj cabolV3TxInfoTypeName 14 info
  let treasuryDonation := mkProj cabolV3TxInfoTypeName 15 info
  let some inputsData ← cabolMkToData? inputs | return none
  let some referenceInputsData ← cabolMkToData? referenceInputs | return none
  let some outputsData ← cabolMkToData? outputs | return none
  let some txCertsData ← cabolMkToData? txCerts | return none
  let some withdrawalsData ← cabolMkToData? withdrawals | return none
  let some signatoriesData ← cabolMkToData? signatories | return none
  let some redeemersData ← cabolMkToData? redeemers | return none
  let some dataMapData ← cabolMkToData? dataMap | return none
  let some txIdData ← cabolMkToData? txId | return none
  let some votesData ← cabolMkToData? votes | return none
  let some proposalProceduresData ← cabolMkToData? proposalProcedures | return none
  return some (← cabolMkDataConstr 0
    [ inputsData
    , referenceInputsData
    , outputsData
    , cabolMkDataI fee
    , cabolMkDataMap mint
    , txCertsData
    , withdrawalsData
    , validRange
    , signatoriesData
    , redeemersData
    , dataMapData
    , txIdData
    , votesData
    , proposalProceduresData
    , currentTreasuryAmount
    , treasuryDonation
    ])

private def cabolKnownScriptContextToData? (ctx : Expr) : TranslateEnvT (Option Expr) := do
  let info := mkProj cabolV3ScriptContextTypeName 0 ctx
  let redeemer := mkProj cabolV3ScriptContextTypeName 1 ctx
  let scriptInfo := mkProj cabolV3ScriptContextTypeName 2 ctx
  let some infoData ← cabolMkToData? info | return none
  let some scriptInfoData ← cabolMkToData? scriptInfo | return none
  return some (← cabolMkDataConstr 0 [infoData, redeemer, scriptInfoData])

def cabolKnownToData? (e : Expr) : TranslateEnvT (Option Expr) := do
  let some (ty, value) := cabolToDataApp? e | return none
  let ty ← whnf ty
  if cabolIsNamedType ty cabolDataTypeName then
    return some value
  else
    match ← cabolKnownValueToData? ty value with
    | some data => return some data
    | none =>
        if cabolIsNamedType ty cabolAddressTypeName then
          cabolKnownAddressToData? value
        else if cabolIsNamedType ty cabolCredentialTypeName then
          cabolKnownCredentialToData? value
        else if cabolIsNamedType ty cabolTxOutTypeName then
          cabolKnownTxOutToData? value
        else if cabolIsNamedType ty cabolV3TxInInfoTypeName then
          cabolKnownTxInInfoToData? value
        else if cabolIsNamedType ty cabolV3TxInfoTypeName then
          cabolKnownTxInfoToData? value
        else if cabolIsNamedType ty cabolV3ScriptContextTypeName then
          cabolKnownScriptContextToData? value
        else
          match cabolListElemType? ty with
          | some elemTy => cabolKnownListToData? elemTy value
          | none => return none

def cabolKnownAtomicToData? (e : Expr) : TranslateEnvT (Option Expr) := do
  let some (ty, value) := cabolToDataApp? e | return none
  let ty ← whnf ty
  if cabolIsNamedType ty cabolDataTypeName then
    return some value
  else
    match ← cabolKnownValueToData? ty value with
    | some data => return some data
    | none =>
        if cabolIsNamedType ty cabolCredentialTypeName then
          cabolKnownCredentialToData? value
        else
          return none

private def cabolUnderBinders (body : Expr) (n : Nat) : Expr :=
  body.liftLooseBVars 0 n

private def cabolUnitUnit : Expr :=
  mkConst ``Unit.unit

private partial def cabolApplyUnitThunk? (f : Expr) : Option Expr :=
  match f with
  | Expr.lam .. => some (betaLambda f #[cabolUnitUnit])
  | Expr.mdata _ body => cabolApplyUnitThunk? body
  | _ => none

private def cabolReduceListCase?
    (xs onNil onCons : Expr) : Option Expr :=
  if cabolHasHead xs ``List.nil then
    some onNil
  else if cabolHasHead xs ``List.cons then
    match xs.getAppArgs[1]?, xs.getAppArgs[2]? with
    | some head, some tail => some (cabolApply2 onCons head tail)
    | _, _ => none
  else
    none

private def cabolReduceListMatcher?
    (xs onCons onNilThunk : Expr) : Option Expr :=
  if cabolHasHead xs ``List.nil then
    cabolApplyUnitThunk? onNilThunk
  else if cabolHasHead xs ``List.cons then
    match xs.getAppArgs[1]?, xs.getAppArgs[2]? with
    | some head, some tail => some (cabolApply2 onCons head tail)
    | _, _ => none
  else
    none

private def cabolReduceDataCase?
    (d onConstr onMap onList onI onB : Expr) : Option Expr :=
  let dArgs := d.getAppArgs
  if cabolHasHead d cabolDataConstrName then
    match dArgs[0]?, dArgs[1]? with
    | some tag, some fields => some (cabolApply2 onConstr tag fields)
    | _, _ => none
  else if cabolHasHead d cabolLedgerMkDataConstrName then
    match dArgs[0]?, dArgs[1]? with
    | some tag, some fields => some (cabolApply2 onConstr tag fields)
    | some tag, none => some (cabolApply2 onConstr tag (cabolMkListExpr cabolDataType []))
    | _, _ => none
  else if cabolHasHead d cabolDataMapName then
    dArgs[0]? |>.map fun xs => cabolApply1 onMap xs
  else if cabolHasHead d cabolDataListName then
    dArgs[0]? |>.map fun xs => cabolApply1 onList xs
  else if cabolHasHead d cabolDataIName then
    dArgs[0]? |>.map fun i => cabolApply1 onI i
  else if cabolHasHead d cabolDataBName then
    dArgs[0]? |>.map fun b => cabolApply1 onB b
  else
    none

private def cabolReduceFromHaltState?
    (state onHalt onOther : Expr) : Option Expr :=
  if cabolHasHead state cabolStateHaltName then
    state.getAppArgs[0]? |>.map fun value => cabolApply1 onHalt value
  else if cabolHasHead state cabolStateErrorName ||
          cabolHasHead state cabolStateEvalName ||
          cabolHasHead state cabolStateReturnName then
    some (cabolApply1 onOther state)
  else
    none

def cabolReduceKnownCaseApp? (f : Expr) (args : Array Expr) : Option Expr :=
  if cabolHasHead f ``List.casesOn && args.size == 5 then
    cabolReduceListCase? args[2]! args[3]! args[4]!
  else if cabolHasHead f ``List.casesOn && args.size == 3 then
    cabolReduceListCase? args[0]! args[1]! args[2]!
  else if cabolHasHead f cabolDataCasesOnName && args.size == 7 then
    cabolReduceDataCase? args[1]! args[2]! args[3]! args[4]! args[5]! args[6]!
  else if cabolHasHead f cabolDataCaseStateMatchName && args.size == 7 then
    cabolReduceDataCase? args[1]! args[2]! args[3]! args[4]! args[5]! args[6]!
  else if (cabolHasHead f cabolDataListCaseStateMatchName ||
           cabolHasHead f cabolPairDataListCaseStateMatchName ||
           cabolHasHead f cabolConstListCaseStateMatchName) && args.size == 4 then
    cabolReduceListMatcher? args[1]! args[2]! args[3]!
  else if cabolHasHead f cabolFromHaltStateMatchName && args.size == 4 then
    cabolReduceFromHaltState? args[1]! args[2]! args[3]!
  else if cabolHasHead f cabolDataCaseStateName && args.size == 6 then
    cabolReduceDataCase? args[0]! args[1]! args[2]! args[3]! args[4]! args[5]!
  else if (cabolHasHead f cabolDataListCaseStateName ||
           cabolHasHead f cabolPairDataListCaseStateName ||
           cabolHasHead f cabolConstListCaseStateName) && args.size == 3 then
    cabolReduceListCase? args[0]! args[2]! args[1]!
  else
    none

private def cabolPropMotive? (motive : Expr) : Bool :=
  match motive with
  | Expr.lam _ _ body _ => body.isProp
  | _ => false

private def cabolMotiveReturns? (motive expected : Expr) : Bool :=
  match motive with
  | Expr.lam _ _ body _ => exprEq body expected
  | _ => false

private def cabolMkVCon (c : Expr) : Expr :=
  mkApp (mkConst cabolCekValueVConName) c

private def cabolMkVDelay (term env : Expr) : Expr :=
  mkApp2 (mkConst cabolCekValueVDelayName) term env

private def cabolMkVLam (name body env : Expr) : Expr :=
  mkApp3 (mkConst cabolCekValueVLamName) name body env

private def cabolMkVBuiltin (b values eta : Expr) : Expr :=
  mkApp3 (mkConst cabolCekValueVBuiltinName) b values eta

private def cabolMkStateEval (stack env term : Expr) : Expr :=
  mkApp3 (mkConst cabolStateEvalName) stack env term

private def cabolMkStateReturn (stack value : Expr) : Expr :=
  mkApp2 (mkConst cabolStateReturnName) stack value

private def cabolMkRightApplicationFrame (value : Expr) : Expr :=
  mkApp (mkConst cabolFrameRightApplicationOfValueName) value

private def cabolMkLeftApplicationToTermFrame (term env : Expr) : Expr :=
  mkApp2 (mkConst cabolFrameLeftApplicationToTermName) term env

private def cabolMkLeftApplicationToValueFrame (value : Expr) : Expr :=
  mkApp (mkConst cabolFrameLeftApplicationToValueName) value

private def cabolMkEnvCons (env name value : Expr) : Expr :=
  mkApp3 (mkConst cabolEnvironmentNonEmptyName) env name value

private def cabolMkExpectedArgs (b : Expr) : Expr :=
  mkApp (mkConst cabolExpectedArgsName) b

private def cabolMkProd (leftTy rightTy left right : Expr) : Expr :=
  mkApp4 (mkConst ``Prod.mk [levelZero, levelZero]) leftTy rightTy left right

private def cabolMkConstInteger (i : Expr) : Expr :=
  mkApp (mkConst cabolTermConstIntegerName) i

private def cabolMkConstByteString (b : Expr) : Expr :=
  mkApp (mkConst cabolTermConstByteStringName) b

private def cabolMkConstData (d : Expr) : Expr :=
  mkApp (mkConst cabolTermConstDataName) d

private def cabolMkConstPair (left right : Expr) : Expr :=
  mkApp (mkConst cabolTermConstPairName)
    (cabolMkProd cabolConstType cabolConstType left right)

private def cabolMkConstPairData (d : Expr) : Expr :=
  mkApp (mkConst cabolTermConstPairDataName) d

private def cabolMkConstDataList (xs : Expr) : Expr :=
  mkApp (mkConst cabolTermConstDataListName) xs

private def cabolMkConstPairDataList (xs : Expr) : Expr :=
  mkApp (mkConst cabolTermConstPairDataListName) xs

private def cabolMkConstList (xs : Expr) : Expr :=
  mkApp (mkConst cabolTermConstListName) xs

private def cabolMkConstBool (b : Bool) : Expr :=
  mkApp (mkConst cabolTermConstBoolName) (if b then cabolTrueExpr else cabolFalseExpr)

private def cabolMkContinueValueState (remaining stack value : Expr) : Expr :=
  mkApp3 (mkConst cabolContinueValueName) remaining stack value

private def cabolConstBoolOfValue? (value : Expr) : Option Expr :=
  if cabolHasHead value cabolCekValueVConName then
    match value.getAppArgs[0]? with
    | some c =>
        if cabolHasHead c cabolTermConstBoolName then
          c.getAppArgs[0]?
        else
          none
    | none => none
  else
    none

private def cabolCaseScrutineeBoolBranch? (branches cond : Expr) : Option Expr :=
  if exprEq cond cabolFalseExpr then
    cabolExprListGet? branches 0
  else if exprEq cond cabolTrueExpr then
    cabolExprListGet? branches 1
  else
    none

private def cabolVBuiltin? (value : Expr) : Option (Expr × Expr × Expr) :=
  if cabolHasHead value cabolCekValueVBuiltinName then
    match value.getAppArgs[0]?, value.getAppArgs[1]?, value.getAppArgs[2]? with
    | some b, some values, some eta => some (b, values, eta)
    | _, _, _ => none
  else
    none

private def cabolVLam? (value : Expr) : Option (Expr × Expr × Expr) :=
  if cabolHasHead value cabolCekValueVLamName then
    match value.getAppArgs[0]?, value.getAppArgs[1]?, value.getAppArgs[2]? with
    | some name, some body, some env => some (name, body, env)
    | _, _, _ => none
  else
    none

private def cabolExpectedArgV : Expr :=
  mkConst cabolExpectedBuiltinArgArgVName

private def cabolExpectedArgQ : Expr :=
  mkConst cabolExpectedBuiltinArgArgQName

private def cabolExpectedOne (arg : Expr) : Expr :=
  mkApp (mkConst cabolExpectedBuiltinArgsOneName) arg

private def cabolExpectedMore (arg tail : Expr) : Expr :=
  mkApp2 (mkConst cabolExpectedBuiltinArgsMoreName) arg tail

private def cabolExpectedVV : Expr :=
  cabolExpectedMore cabolExpectedArgV (cabolExpectedOne cabolExpectedArgV)

private def cabolExpectedV : Expr :=
  cabolExpectedOne cabolExpectedArgV

private def cabolExpectedQVVV : Expr :=
  cabolExpectedMore cabolExpectedArgQ
    (cabolExpectedMore cabolExpectedArgV
      (cabolExpectedMore cabolExpectedArgV (cabolExpectedOne cabolExpectedArgV)))

private def cabolExpectedQVV : Expr :=
  cabolExpectedMore cabolExpectedArgQ
    (cabolExpectedMore cabolExpectedArgV (cabolExpectedOne cabolExpectedArgV))

private def cabolExpectedQQV : Expr :=
  cabolExpectedMore cabolExpectedArgQ
    (cabolExpectedMore cabolExpectedArgQ (cabolExpectedOne cabolExpectedArgV))

private def cabolExpectedQV : Expr :=
  cabolExpectedMore cabolExpectedArgQ (cabolExpectedOne cabolExpectedArgV)

private def cabolExpandExpectedArgs? (eta : Expr) : Option Expr :=
  if !cabolHasHead eta cabolExpectedArgsName then
    none
  else
    match eta.getAppArgs[0]? with
    | none => none
    | some b =>
        if cabolHasHead b cabolBuiltinFunIfThenElseName then
          some cabolExpectedQVVV
        else if cabolHasHead b cabolBuiltinFunFstPairName ||
                cabolHasHead b cabolBuiltinFunSndPairName then
          some cabolExpectedQQV
        else if cabolHasHead b cabolBuiltinFunHeadListName ||
                cabolHasHead b cabolBuiltinFunTailListName ||
                cabolHasHead b cabolBuiltinFunNullListName then
          some cabolExpectedQV
        else if cabolHasHead b cabolBuiltinFunMkConsName then
          some cabolExpectedQVV
        else if cabolHasHead b cabolBuiltinFunMapDataName ||
                cabolHasHead b cabolBuiltinFunListDataName ||
                cabolHasHead b cabolBuiltinFunIDataName ||
                cabolHasHead b cabolBuiltinFunBDataName ||
                cabolHasHead b cabolBuiltinFunMkNilDataName ||
                cabolHasHead b cabolBuiltinFunUnConstrDataName ||
                cabolHasHead b cabolBuiltinFunUnMapDataName ||
                cabolHasHead b cabolBuiltinFunUnListDataName ||
                cabolHasHead b cabolBuiltinFunUnIDataName ||
                cabolHasHead b cabolBuiltinFunUnBDataName then
          some cabolExpectedV
        else if cabolHasHead b cabolBuiltinFunAddIntegerName ||
                cabolHasHead b cabolBuiltinFunSubtractIntegerName ||
                cabolHasHead b cabolBuiltinFunEqualsIntegerName ||
                cabolHasHead b cabolBuiltinFunLessThanIntegerName ||
                cabolHasHead b cabolBuiltinFunLessThanEqualsIntegerName ||
                cabolHasHead b cabolBuiltinFunConstrDataName ||
                cabolHasHead b cabolBuiltinFunEqualsDataName then
          some cabolExpectedVV
        else
          none

private def cabolExpectedArgsTail? (eta : Expr) : Option Expr :=
  let eta := (cabolExpandExpectedArgs? eta).getD eta
  if cabolHasHead eta cabolExpectedBuiltinArgsMoreName then
    eta.getAppArgs[1]?
  else
    none

private def cabolExpectedArgsNeedsQuote? (eta : Expr) : Bool :=
  let eta := (cabolExpandExpectedArgs? eta).getD eta
  if cabolHasHead eta cabolExpectedBuiltinArgsMoreName ||
     cabolHasHead eta cabolExpectedBuiltinArgsOneName then
    match eta.getAppArgs[0]? with
    | some arg => cabolHasHead arg cabolExpectedBuiltinArgArgQName
    | none => false
  else
    false

private def cabolExpectedArgsNeedsValue? (eta : Expr) : Bool :=
  let eta := (cabolExpandExpectedArgs? eta).getD eta
  if cabolHasHead eta cabolExpectedBuiltinArgsMoreName ||
     cabolHasHead eta cabolExpectedBuiltinArgsOneName then
    match eta.getAppArgs[0]? with
    | some arg => cabolHasHead arg cabolExpectedBuiltinArgArgVName
    | none => false
  else
    false

private partial def cabolLookupVar? (env name : Expr) : Option Expr :=
  if cabolHasHead env cabolEnvironmentEmptyName then
    none
  else if cabolHasHead env cabolEnvironmentNonEmptyName then
    match env.getAppArgs[0]?, env.getAppArgs[1]?, env.getAppArgs[2]? with
    | some parent, some boundName, some value =>
        if exprEq name boundName then
          some value
        else
          cabolLookupVar? parent name
    | _, _, _ => none
  else
    none

private partial def cabolLookupVarState? (stack env name : Expr) : Option Expr :=
  if cabolHasHead env cabolEnvironmentEmptyName then
    some (mkConst cabolStateErrorName)
  else if cabolHasHead env cabolEnvironmentNonEmptyName then
    match env.getAppArgs[0]?, env.getAppArgs[1]?, env.getAppArgs[2]? with
    | some parent, some boundName, some value =>
        if exprEq name boundName then
          some (cabolMkStateReturn stack value)
        else
          match cabolStringLit? name, cabolStringLit? boundName with
          | some wanted, some bound =>
              if wanted == bound then
                some (cabolMkStateReturn stack value)
              else
                cabolLookupVarState? stack parent name
          | _, _ => none
    | _, _, _ => none
  else
    none

private def cabolVConConst? (value : Expr) : Option Expr :=
  if cabolHasHead value cabolCekValueVConName then
    value.getAppArgs[0]?
  else
    none

private def cabolConstData? (value : Expr) : Option Expr :=
  match cabolVConConst? value with
  | some c =>
      if cabolHasHead c cabolTermConstDataName then c.getAppArgs[0]? else none
  | none => none

def cabolNormalizeCekDataValue? (value : Expr) : TranslateEnvT (Option Expr) := do
  match cabolVConConst? value with
  | some c =>
      if cabolHasHead c cabolTermConstDataName then
        match c.getAppArgs[0]? with
        | some d =>
            match ← cabolKnownToData? d with
            | some d' =>
                if exprEq d' d then
                  return none
                else
                  return some (cabolMkVCon (cabolMkConstData d'))
            | none => return none
        | none => return none
      else
        return none
  | none => return none

def cabolNormalizeCekDataListValue? (value : Expr) : TranslateEnvT (Option Expr) := do
  match cabolVConConst? value with
  | some c =>
      if cabolHasHead c cabolTermConstDataListName then
        match c.getAppArgs[0]? with
        | some xs =>
            match ← cabolReduceKnownTxInfoDataListExpr? xs with
            | some xs' =>
                if exprEq xs' xs then
                  return none
                else
                  return some (cabolMkVCon (cabolMkConstDataList xs'))
            | none => return none
        | none => return none
      else
        return none
  | none => return none

private def cabolFrameConsumesConstructorData? (frame : Expr) : Bool :=
  if cabolHasHead frame cabolFrameRightApplicationOfValueName then
    match frame.getAppArgs[0]? with
    | some fn =>
        match cabolVBuiltin? fn with
        | some (b, _, _) =>
            cabolHasHead b cabolBuiltinFunUnConstrDataName ||
            cabolHasHead b cabolBuiltinFunUnMapDataName ||
            cabolHasHead b cabolBuiltinFunUnListDataName
        | none => false
    | none => false
  else
    false

private def cabolStackConsumesConstructorData? (stack : Expr) : Bool :=
  match cabolExprListCons? stack with
  | some (frame, _) => cabolFrameConsumesConstructorData? frame
  | none => false

private def cabolFrameConsumesListData? (frame : Expr) : Bool :=
  if cabolHasHead frame cabolFrameRightApplicationOfValueName then
    match frame.getAppArgs[0]? with
    | some fn =>
        match cabolVBuiltin? fn with
        | some (b, _, _) =>
            cabolHasHead b cabolBuiltinFunHeadListName ||
            cabolHasHead b cabolBuiltinFunTailListName ||
            cabolHasHead b cabolBuiltinFunNullListName
        | none => false
    | none => false
  else
    false

private def cabolStackConsumesListData? (stack : Expr) : Bool :=
  match cabolExprListCons? stack with
  | some (frame, _) => cabolFrameConsumesListData? frame
  | none => false

private partial def cabolExprContainsHeadBounded
    (fuel : Nat) (needle : Name) (e : Expr) : Bool :=
  if fuel == 0 then
    false
  else if cabolHasHead e needle then
    true
  else
    let next := fuel - 1
    match e with
    | Expr.app f a =>
        cabolExprContainsHeadBounded next needle f ||
        cabolExprContainsHeadBounded next needle a
    | Expr.lam _ d b _ =>
        cabolExprContainsHeadBounded next needle d ||
        cabolExprContainsHeadBounded next needle b
    | Expr.forallE _ d b _ =>
        cabolExprContainsHeadBounded next needle d ||
        cabolExprContainsHeadBounded next needle b
    | Expr.letE _ t v b _ =>
        cabolExprContainsHeadBounded next needle t ||
        cabolExprContainsHeadBounded next needle v ||
        cabolExprContainsHeadBounded next needle b
    | Expr.mdata _ b => cabolExprContainsHeadBounded next needle b
    | Expr.proj _ _ b => cabolExprContainsHeadBounded next needle b
    | _ => false

private partial def cabolOptionReturnErrorStateCandidate? (state : Expr) : Bool :=
  let (stateFn, stateArgs) := getAppFnWithArgs state
  if !(cabolHasHead stateFn ``Option.casesOn && stateArgs.size == 5) then
    false
  else
    match stateArgs[3]?, stateArgs[4]? with
    | some onNone, some onSome =>
        cabolHasHead onNone cabolStateErrorName &&
        cabolExprContainsHeadBounded 64 cabolStateReturnName onSome
    | _, _ => false

private partial def cabolWhnfOptionReturnErrorState?
    (state : Expr) : TranslateEnvT (Option Expr) := do
  if !cabolOptionReturnErrorStateCandidate? state then
    return none
  let state' ← whnf state
  if exprEq state' state || !cabolHasHead state' cabolStateReturnName then
    return none
  else
    match state'.getAppArgs[0]? with
    | some stack =>
        if cabolStackConsumesConstructorData? stack ||
           cabolStackConsumesListData? stack then
          return some state'
        else
          return none
    | none => return none

def cabolNormalizeCekDataListValueForStack?
    (stack value : Expr) : TranslateEnvT (Option Expr) := do
  if cabolStackConsumesListData? stack then
    cabolNormalizeCekDataListValue? value
  else
    return none

private def cabolConstInteger? (value : Expr) : Option Expr :=
  match cabolVConConst? value with
  | some c =>
      if cabolHasHead c cabolTermConstIntegerName then c.getAppArgs[0]? else none
  | none => none

private def cabolConstByteString? (value : Expr) : Option Expr :=
  match cabolVConConst? value with
  | some c =>
      if cabolHasHead c cabolTermConstByteStringName then c.getAppArgs[0]? else none
  | none => none

private def cabolConstDataList? (value : Expr) : Option Expr :=
  match cabolVConConst? value with
  | some c =>
      if cabolHasHead c cabolTermConstDataListName then c.getAppArgs[0]? else none
  | none => none

private def cabolConstList? (value : Expr) : Option Expr :=
  match cabolVConConst? value with
  | some c =>
      if cabolHasHead c cabolTermConstListName then c.getAppArgs[0]? else none
  | none => none

private def cabolConstPairDataList? (value : Expr) : Option Expr :=
  match cabolVConConst? value with
  | some c =>
      if cabolHasHead c cabolTermConstPairDataListName then c.getAppArgs[0]? else none
  | none => none

private def cabolProdFields? (p : Expr) : Option (Expr × Expr) :=
  if cabolHasHead p ``Prod.mk then
    match p.getAppArgs[2]?, p.getAppArgs[3]? with
    | some left, some right => some (left, right)
    | _, _ => none
  else
    none

private def cabolConstPairFields? (value : Expr) : Option (Expr × Expr) :=
  match cabolVConConst? value with
  | some c =>
      if cabolHasHead c cabolTermConstPairName then
        match c.getAppArgs[0]? with
        | some p => cabolProdFields? p
        | none => none
      else
        none
  | none => none

private def cabolConstPairDataFields? (value : Expr) : Option (Expr × Expr) :=
  match cabolVConConst? value with
  | some c =>
      if cabolHasHead c cabolTermConstPairDataName then
        match c.getAppArgs[0]? with
        | some p => cabolProdFields? p
        | none => none
      else
        none
  | none => none

private def cabolConstPairDataPayload? (value : Expr) : Option Expr :=
  match cabolVConConst? value with
  | some c =>
      if cabolHasHead c cabolTermConstPairDataName then c.getAppArgs[0]? else none
  | none => none

private def cabolFinalPairDataProjection?
    (b values eta value : Expr) : Option Expr :=
  if !cabolHasHead eta cabolExpectedBuiltinArgsOneName then
    none
  else
    match cabolExprListToArray? values with
    | some oldValues =>
        if oldValues.size != 0 then
          none
        else
          match cabolConstPairDataFields? value with
          | some (left, _) =>
              if cabolHasHead b cabolBuiltinFunFstPairName then
                some (cabolMkVCon (cabolMkConstData left))
              else
                match cabolConstPairDataFields? value with
                | some (_, right) =>
                    if cabolHasHead b cabolBuiltinFunSndPairName then
                      some (cabolMkVCon (cabolMkConstData right))
                    else
                      none
                | none => none
          | none => none
    | none => none

private def cabolTermApply? (term : Expr) : Option (Expr × Expr) :=
  if cabolHasHead term cabolTermApplyName then
    match term.getAppArgs[0]?, term.getAppArgs[1]? with
    | some fn, some arg => some (fn, arg)
    | _, _ => none
  else
    none

private def cabolTermDelay? (term : Expr) : Option Expr :=
  if cabolHasHead term cabolTermDelayName then
    term.getAppArgs[0]?
  else
    none

private def cabolTermForce? (term : Expr) : Option Expr :=
  if cabolHasHead term cabolTermForceName then
    term.getAppArgs[0]?
  else
    none

private def cabolTermLam? (term : Expr) : Option (Expr × Expr) :=
  if cabolHasHead term cabolTermLamName then
    match term.getAppArgs[0]?, term.getAppArgs[1]? with
    | some name, some body => some (name, body)
    | _, _ => none
  else
    none

private def cabolTermVar? (term : Expr) : Option Expr :=
  if cabolHasHead term cabolTermVarName then
    term.getAppArgs[0]?
  else
    none

private def cabolTermConst? (term : Expr) : Option Expr :=
  if cabolHasHead term cabolTermConstTermName then
    term.getAppArgs[0]?
  else
    none

private def cabolTermConstInteger? (term : Expr) : Option Expr :=
  match cabolTermConst? term with
  | some c =>
      if cabolHasHead c cabolTermConstIntegerName then c.getAppArgs[0]? else none
  | none => none

private def cabolTermKnownByteString? (env term : Expr) : Option Expr :=
  match cabolTermConst? term with
  | some c =>
      if cabolHasHead c cabolTermConstByteStringName then c.getAppArgs[0]? else none
  | none =>
      match cabolTermVar? term with
      | some name =>
          match cabolLookupVar? env name with
          | some value => cabolConstByteString? value
          | none => none
      | none => none

private def cabolTermBuiltinFun? (env term : Expr) : Option Expr :=
  if cabolHasHead term cabolTermBuiltinName then
    term.getAppArgs[0]?
  else
    match cabolTermVar? term with
    | some name =>
        match cabolLookupVar? env name with
        | some value =>
            match cabolVBuiltin? value with
            | some (b, _, _) => some b
            | none => none
        | none => none
    | none => none

private def cabolFreshVBuiltinFun? (value : Expr) : Option Expr :=
  match cabolVBuiltin? value with
  | some (b, values, eta) =>
      match cabolExprListToArray? values with
      | some valueArray =>
          if valueArray.size == 0 && exprEq eta (cabolMkExpectedArgs b) then some b else none
      | none => none
  | none => none

private def cabolRightApplicationFreshBuiltinFrame?
    (frame : Expr) (builtin : Name) : Bool :=
  if cabolHasHead frame cabolFrameRightApplicationOfValueName then
    match frame.getAppArgs[0]? with
    | some value =>
        match cabolFreshVBuiltinFun? value with
        | some b => cabolHasHead b builtin
        | none => false
    | none => false
  else
    false

private def cabolPopFreshBuiltinRightFrame?
    (stack : Expr) (builtin : Name) : Option Expr :=
  match cabolExprListCons? stack with
  | some (frame, rest) =>
      if cabolRightApplicationFreshBuiltinFrame? frame builtin then
        some rest
      else
        none
  | none => none

private def cabolPopBank08TxInInfoCredentialPrefix? (stack : Expr) : Option Expr :=
  match cabolPopFreshBuiltinRightFrame? stack cabolBuiltinFunUnConstrDataName with
  | some s1 =>
      match cabolPopFreshBuiltinRightFrame? s1 cabolBuiltinFunSndPairName with
      | some s2 =>
          match cabolPopFreshBuiltinRightFrame? s2 cabolBuiltinFunTailListName with
          | some s3 =>
              match cabolPopFreshBuiltinRightFrame? s3 cabolBuiltinFunHeadListName with
              | some s4 =>
                  match cabolPopFreshBuiltinRightFrame? s4 cabolBuiltinFunUnConstrDataName with
                  | some s5 =>
                      match cabolPopFreshBuiltinRightFrame? s5 cabolBuiltinFunSndPairName with
                      | some s6 =>
                          match cabolPopFreshBuiltinRightFrame? s6 cabolBuiltinFunHeadListName with
                          | some s7 =>
                              match cabolPopFreshBuiltinRightFrame? s7 cabolBuiltinFunUnConstrDataName with
                              | some s8 =>
                                  match cabolPopFreshBuiltinRightFrame? s8 cabolBuiltinFunSndPairName with
                                  | some s9 =>
                                      cabolPopFreshBuiltinRightFrame? s9 cabolBuiltinFunHeadListName
                                  | none => none
                              | none => none
                          | none => none
                      | none => none
                  | none => none
              | none => none
          | none => none
      | none => none
  | none => none

private def cabolDataConstrField? (d : Expr) (idx : Nat) : Option Expr :=
  if cabolHasHead d cabolDataConstrName then
    match d.getAppArgs[1]? with
    | some fields => cabolExprListGet? fields idx
    | none => none
  else
    none

private def cabolBank08TxInInfoCredentialData? (d : Expr) : TranslateEnvT (Option Expr) := do
  let d ←
    match ← cabolKnownToData? d with
    | some d' => pure d'
    | none => pure d
  match cabolDataConstrField? d 1 with
  | some resolvedTxOut =>
      match cabolDataConstrField? resolvedTxOut 0 with
      | some address =>
          match cabolDataConstrField? address 0 with
          | some credential => return some credential
          | none => return none
      | none => return none
  | none => return none

private def cabolReduceBank08TxInInfoCredentialReturn?
    (stack value : Expr) : TranslateEnvT (Option (Expr × Expr)) := do
  match cabolPopBank08TxInInfoCredentialPrefix? stack, cabolConstData? value with
  | some rest, some d =>
      match ← cabolBank08TxInInfoCredentialData? d with
      | some credential =>
          return some (rest, cabolMkVCon (cabolMkConstData credential))
      | none => return none
  | _, _ => return none

private def cabolTermFreshBuiltinFun? (env term : Expr) : Option Expr :=
  if cabolHasHead term cabolTermBuiltinName then
    term.getAppArgs[0]?
  else
    match cabolTermVar? term with
    | some name =>
        match cabolLookupVar? env name with
        | some value => cabolFreshVBuiltinFun? value
        | none => none
    | none => none

private partial def cabolTermApplySpine (term : Expr) : Expr × List Expr :=
  match cabolTermApply? term with
  | some (fn, arg) =>
      let (head, args) := cabolTermApplySpine fn
      (head, args ++ [arg])
  | none => (term, [])

private def cabolTermBuiltinAppArgsByName?
    (env term : Expr) (builtin : Name) : Option (Array Expr) :=
  let (fn, args) := cabolTermApplySpine term
  match cabolTermFreshBuiltinFun? env fn with
  | some b => if cabolHasHead b builtin then some args.toArray else none
  | none => none

private def cabolTermSecondConstrFieldSource? (env term : Expr) : Option Expr :=
  match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunHeadListName with
  | some headArgs =>
      if headArgs.size == 1 then
        match cabolTermBuiltinAppArgsByName? env headArgs[0]! cabolBuiltinFunTailListName with
        | some tailArgs =>
            if tailArgs.size == 1 then
              match cabolTermBuiltinAppArgsByName? env tailArgs[0]! cabolBuiltinFunSndPairName with
              | some sndArgs =>
                  if sndArgs.size == 1 then
                    match cabolTermBuiltinAppArgsByName?
                        env sndArgs[0]! cabolBuiltinFunUnConstrDataName with
                    | some constrArgs =>
                        if constrArgs.size == 1 then some constrArgs[0]! else none
                    | none => none
                  else
                    none
              | none => none
            else
              none
        | none => none
      else
        none
  | none => none

mutual
private partial def cabolTermKnownData? (env term : Expr) : Option Expr :=
  match cabolTermConst? term with
  | some c =>
      if cabolHasHead c cabolTermConstDataName then c.getAppArgs[0]? else none
  | none =>
      match cabolTermVar? term with
      | some name =>
          match cabolLookupVar? env name with
          | some value => cabolConstData? value
          | none => none
      | none =>
          match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunHeadListName with
          | some args =>
              if args.size == 1 then
                match cabolTermKnownDataList? env args[0]! with
                | some xs =>
                    match cabolExprListCons? xs with
                    | some (head, _) => some head
                    | none => none
                | none =>
                    match cabolTermKnownTxInInfoResolvedValueData? env term with
                    | some d => some d
                    | none => cabolTermKnownTxOutValueData? env term
              else
                none
          | none =>
              match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunBDataName with
              | some args =>
                  if args.size == 1 then
                    match cabolTermKnownByteString? env args[0]! with
                    | some bs => some (cabolMkDataB bs)
                    | none => none
                  else
                    none
              | none =>
                  match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunMapDataName with
                  | some args =>
                      if args.size == 1 then
                        match cabolTermKnownPairDataList? env args[0]! with
                        | some xs => some (cabolMkDataMap xs)
                        | none => none
                      else
                        none
                  | none =>
                      match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunListDataName with
                      | some args =>
                          if args.size == 1 then
                            match cabolTermKnownDataList? env args[0]! with
                            | some xs => some (cabolMkDataList xs)
                            | none => none
                          else
                            none
                      | none =>
                          match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunFstPairName with
                          | some args =>
                              if args.size == 1 then
                                match cabolTermKnownPairDataFields? env args[0]! with
                                | some (left, _) => some left
                                | none => none
                              else
                                none
                          | none =>
                              match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunSndPairName with
                              | some args =>
                                  if args.size == 1 then
                                    match cabolTermKnownPairDataFields? env args[0]! with
                                    | some (_, right) => some right
                                    | none => none
                                  else
                                    none
                              | none => none

private partial def cabolTermKnownTxOutValueData? (env term : Expr) : Option Expr :=
  match cabolTermSecondConstrFieldSource? env term with
  | some source =>
      match cabolTermKnownData? env source with
      | some d => cabolKnownToDataTxOutValue? d
      | none => none
  | none => none

private partial def cabolTermKnownTxInInfoResolvedValueData?
    (env term : Expr) : Option Expr :=
  match cabolTermSecondConstrFieldSource? env term with
  | some resolvedTxOutData =>
      match cabolTermSecondConstrFieldSource? env resolvedTxOutData with
      | some txInInfoData =>
          match cabolTermKnownData? env txInInfoData with
          | some d => cabolKnownToDataTxInInfoResolvedValue? d
          | none => none
      | none => none
  | none => none

private partial def cabolTermKnownPair? (env term : Expr) : Option (Expr × Expr) :=
  match cabolTermConst? term with
  | some c =>
      if cabolHasHead c cabolTermConstPairName then
        match c.getAppArgs[0]? with
        | some p => cabolProdFields? p
        | none => none
      else
        none
  | none =>
      match cabolTermVar? term with
      | some name =>
          match cabolLookupVar? env name with
          | some value => cabolConstPairFields? value
          | none => none
      | none =>
          match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunUnConstrDataName with
          | some args =>
              if args.size == 1 then
                match cabolTermKnownData? env args[0]! with
                | some d =>
                    if cabolHasHead d cabolDataConstrName then
                      match d.getAppArgs[0]?, d.getAppArgs[1]? with
                      | some tag, some fields =>
                          some (cabolMkConstInteger tag, cabolMkConstDataList fields)
                      | _, _ => none
                    else
                      none
                | none => none
              else
                none
          | none => none

private partial def cabolTermKnownDataList? (env term : Expr) : Option Expr :=
  match cabolTermConst? term with
  | some c =>
      if cabolHasHead c cabolTermConstDataListName then c.getAppArgs[0]? else none
  | none =>
      match cabolTermVar? term with
      | some name =>
          match cabolLookupVar? env name with
          | some value => cabolConstDataList? value
          | none => none
      | none =>
          match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunTailListName with
          | some args =>
              if args.size == 1 then
                match cabolTermKnownDataList? env args[0]! with
                | some xs =>
                    match cabolExprListCons? xs with
                    | some (_, tail) => some tail
                    | none => none
                | none => none
              else
                none
          | none =>
              match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunUnListDataName with
              | some args =>
                  if args.size == 1 then
                    match cabolTermKnownData? env args[0]! with
                    | some d =>
                        if cabolHasHead d cabolDataListName then d.getAppArgs[0]? else none
                    | none => none
                  else
                    none
              | none =>
                  match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunSndPairName with
                  | some args =>
                      if args.size == 1 then
                        match cabolTermKnownPair? env args[0]! with
                        | some (_, right) =>
                            if cabolHasHead right cabolTermConstDataListName then
                              right.getAppArgs[0]?
                            else
                              none
                        | none => none
                      else
                        none
                  | none => none

private partial def cabolTermKnownPairDataList? (env term : Expr) : Option Expr :=
  match cabolTermConst? term with
  | some c =>
      if cabolHasHead c cabolTermConstPairDataListName then c.getAppArgs[0]? else none
  | none =>
      match cabolTermVar? term with
      | some name =>
          match cabolLookupVar? env name with
          | some value => cabolConstPairDataList? value
          | none => none
      | none =>
          match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunTailListName with
          | some args =>
              if args.size == 1 then
                match cabolTermKnownPairDataList? env args[0]! with
                | some xs =>
                    match cabolExprListCons? xs with
                    | some (_, tail) => some tail
                    | none => none
                | none => none
              else
                none
          | none =>
              match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunUnMapDataName with
              | some args =>
                  if args.size == 1 then
                    match cabolTermKnownData? env args[0]! with
                    | some d => cabolKnownDataMapPairs? d
                    | none => none
                  else
                    none
              | none => none

private partial def cabolTermKnownPairDataFields?
    (env term : Expr) : Option (Expr × Expr) :=
  match cabolTermConst? term with
  | some c =>
      if cabolHasHead c cabolTermConstPairDataName then
        match c.getAppArgs[0]? with
        | some p => cabolProdFields? p
        | none => none
      else
        none
  | none =>
      match cabolTermVar? term with
      | some name =>
          match cabolLookupVar? env name with
          | some value => cabolConstPairDataFields? value
          | none => none
      | none =>
          match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunHeadListName with
          | some args =>
              if args.size == 1 then
                match cabolTermKnownPairDataList? env args[0]! with
                | some xs =>
                    match cabolExprListCons? xs with
                    | some (head, _) => cabolProdFields? head
                    | none => none
                | none => none
              else
                none
          | none => none
end

private def cabolTermResolvesToData? (env term : Expr) : Option Expr :=
  cabolTermKnownData? env term

private def cabolTermResolvesToPairDataList? (env term : Expr) : Option Expr :=
  cabolTermKnownPairDataList? env term

private def cabolTermResolvesToDataList? (env term : Expr) : Option Expr :=
  cabolTermKnownDataList? env term

private def cabolEvalDataListTermValue? (env term : Expr) : Option Expr :=
  match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunHeadListName with
  | some args =>
      if args.size == 1 then
        match cabolTermKnownDataList? env args[0]! with
        | some xs =>
            match cabolExprListCons? xs with
            | some (head, _) => some (cabolMkVCon (cabolMkConstData head))
            | none => none
        | none =>
            match cabolTermKnownPairDataList? env args[0]! with
            | some xs =>
                match cabolExprListCons? xs with
                | some (head, _) => some (cabolMkVCon (cabolMkConstPairData head))
                | none => none
            | none => none
      else
        none
  | none =>
      match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunTailListName with
      | some args =>
          if args.size == 1 then
            match cabolTermKnownDataList? env args[0]! with
            | some xs =>
                match cabolExprListCons? xs with
                | some (_, tail) => some (cabolMkVCon (cabolMkConstDataList tail))
                | none => none
            | none =>
                match cabolTermKnownPairDataList? env args[0]! with
                | some xs =>
                    match cabolExprListCons? xs with
                    | some (_, tail) => some (cabolMkVCon (cabolMkConstPairDataList tail))
                    | none => none
                | none => none
          else
            none
      | none =>
          match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunNullListName with
          | some args =>
              if args.size == 1 then
                match cabolTermKnownDataList? env args[0]! with
                | some xs =>
                    match cabolKnownMappedDataListEmpty? xs with
                    | some empty => some (cabolMkVCon (cabolMkConstBool empty))
                    | none => none
                | none =>
                    match cabolTermKnownPairDataList? env args[0]! with
                    | some xs =>
                        match cabolKnownMappedPairDataListEmpty? xs with
                        | some empty => some (cabolMkVCon (cabolMkConstBool empty))
                        | none => none
                    | none => none
              else
                none
          | none => none

private def cabolTermResolvesToPairDataFields?
    (env term : Expr) : Option (Expr × Expr) :=
  cabolTermKnownPairDataFields? env term

private def cabolTermFstPairData? (env term : Expr) : Option Expr :=
  match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunFstPairName with
  | some args =>
      if args.size == 1 then
        match cabolTermResolvesToPairDataFields? env args[0]! with
        | some (left, _) => some left
        | none => none
      else
        none
  | none => none

private def cabolTermSndPairData? (env term : Expr) : Option Expr :=
  match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunSndPairName with
  | some args =>
      if args.size == 1 then
        match cabolTermResolvesToPairDataFields? env args[0]! with
        | some (_, right) => some right
        | none => none
      else
        none
  | none => none

private def cabolTermUnMapDataList? (env term : Expr) : Option Expr :=
  cabolTermKnownPairDataList? env term

private def cabolTermUnIDataInteger? (env term : Expr) : Option Expr :=
  match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunUnIDataName with
  | some args =>
      if args.size == 1 then
        match cabolTermResolvesToData? env args[0]! with
        | some d =>
            if cabolHasHead d cabolDataIName then d.getAppArgs[0]? else none
        | none =>
            match cabolTermSndPairData? env args[0]! with
            | some d =>
                if cabolHasHead d cabolDataIName then d.getAppArgs[0]? else none
            | none => none
      else
        none
  | none => none

mutual
private partial def cabolTermKnownValue? (env term : Expr) : Option Expr :=
  match cabolTermVar? term with
  | some name =>
      match cabolLookupVar? env name with
      | some value => some value
      | none => none
  | none =>
      match cabolTermConst? term with
      | some c => some (cabolMkVCon c)
      | none =>
          match cabolTermLam? term with
          | some (name, body) => some (cabolMkVLam name body env)
          | none =>
              match cabolTermDelay? term with
              | some body => some (cabolMkVDelay body env)
              | none =>
                  match cabolTermBuiltinFun? env term with
                  | some b =>
                      some (cabolMkVBuiltin b (cabolMkCekValueList []) (cabolMkExpectedArgs b))
                  | none => cabolEvalKnownTermValue? env term

private partial def cabolEvalKnownTermValue? (env term : Expr) : Option Expr :=
  match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunIfThenElseName with
  | some args =>
      if args.size == 3 then
        match cabolTermKnownValue? env args[0]!,
              cabolTermKnownValue? env args[1]!,
              cabolTermKnownValue? env args[2]! with
        | some condValue, some trueValue, some falseValue =>
            match cabolConstBoolOfValue? condValue with
            | some cond =>
                if exprEq cond cabolTrueExpr then
                  some trueValue
                else if exprEq cond cabolFalseExpr then
                  some falseValue
                else
                  none
            | none => none
        | _, _, _ => none
      else
        none
  | none =>
      match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunHeadListName with
      | some args =>
          if args.size == 1 then
            match cabolTermKnownDataList? env args[0]! with
            | some xs =>
                match cabolExprListCons? xs with
                | some (head, _) => some (cabolMkVCon (cabolMkConstData head))
                | none => none
            | none =>
                match cabolTermKnownPairDataList? env args[0]! with
                | some xs =>
                    match cabolExprListCons? xs with
                    | some (head, _) => some (cabolMkVCon (cabolMkConstPairData head))
                    | none => none
                | none => none
          else
            none
      | none =>
          match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunTailListName with
          | some args =>
              if args.size == 1 then
                match cabolTermKnownDataList? env args[0]! with
                | some xs =>
                    match cabolExprListCons? xs with
                    | some (_, tail) => some (cabolMkVCon (cabolMkConstDataList tail))
                    | none => none
                | none =>
                    match cabolTermKnownPairDataList? env args[0]! with
                    | some xs =>
                        match cabolExprListCons? xs with
                        | some (_, tail) => some (cabolMkVCon (cabolMkConstPairDataList tail))
                        | none => none
                    | none => none
              else
                none
          | none =>
              match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunNullListName with
              | some args =>
                  if args.size == 1 then
                    match cabolTermKnownDataList? env args[0]! with
                    | some xs =>
                        match cabolKnownMappedDataListEmpty? xs with
                        | some empty => some (cabolMkVCon (cabolMkConstBool empty))
                        | none => none
                    | none =>
                        match cabolTermKnownPairDataList? env args[0]! with
                        | some xs =>
                            match cabolKnownMappedPairDataListEmpty? xs with
                            | some empty => some (cabolMkVCon (cabolMkConstBool empty))
                            | none => none
                        | none => none
                  else
                    none
              | none =>
                  match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunFstPairName with
                  | some args =>
                      if args.size == 1 then
                        match cabolTermKnownPair? env args[0]! with
                        | some (left, _) => some (cabolMkVCon left)
                        | none =>
                            match cabolTermKnownPairDataFields? env args[0]! with
                            | some (left, _) => some (cabolMkVCon (cabolMkConstData left))
                            | none => none
                      else
                        none
                  | none =>
                      match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunSndPairName with
                      | some args =>
                          if args.size == 1 then
                            match cabolTermKnownPair? env args[0]! with
                            | some (_, right) => some (cabolMkVCon right)
                            | none =>
                                match cabolTermKnownPairDataFields? env args[0]! with
                                | some (_, right) => some (cabolMkVCon (cabolMkConstData right))
                                | none => none
                          else
                            none
                      | none =>
                          match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunUnConstrDataName with
                          | some args =>
                              if args.size == 1 then
                                match cabolTermKnownData? env args[0]! with
                                | some d =>
                                    if cabolHasHead d cabolDataConstrName then
                                      match d.getAppArgs[0]?, d.getAppArgs[1]? with
                                      | some tag, some fields =>
                                          some (cabolMkVCon
                                            (cabolMkConstPair
                                              (cabolMkConstInteger tag)
                                              (cabolMkConstDataList fields)))
                                      | _, _ => none
                                    else
                                      none
                                | none => none
                              else
                                none
                          | none =>
                              match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunUnMapDataName with
                              | some args =>
                                  if args.size == 1 then
                                    match cabolTermKnownData? env args[0]! with
                                    | some d =>
                                        match cabolKnownDataMapPairs? d with
                                        | some xs => some (cabolMkVCon (cabolMkConstPairDataList xs))
                                        | none => none
                                    | none => none
                                  else
                                    none
                              | none =>
                                  match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunUnListDataName with
                                  | some args =>
                                      if args.size == 1 then
                                        match cabolTermKnownData? env args[0]! with
                                        | some d =>
                                            if cabolHasHead d cabolDataListName then
                                              match d.getAppArgs[0]? with
                                              | some xs => some (cabolMkVCon (cabolMkConstDataList xs))
                                              | none => none
                                            else
                                              none
                                        | none => none
                                      else
                                        none
                                  | none =>
                                      match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunUnIDataName with
                                      | some args =>
                                          if args.size == 1 then
                                            match cabolTermKnownData? env args[0]! with
                                            | some d =>
                                                if cabolHasHead d cabolDataIName then
                                                  match d.getAppArgs[0]? with
                                                  | some i => some (cabolMkVCon (cabolMkConstInteger i))
                                                  | none => none
                                                else
                                                  none
                                            | none => none
                                          else
                                            none
                                      | none =>
                                          match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunEqualsDataName with
                                          | some args =>
                                              if args.size == 2 then
                                                match cabolTermKnownData? env args[0]!,
                                                      cabolTermKnownData? env args[1]! with
                                                | some lhs, some rhs =>
                                                    if exprEq lhs rhs then
                                                      some (cabolMkVCon (cabolMkConstBool true))
                                                    else
                                                      none
                                                | _, _ => none
                                              else
                                                none
                                          | none =>
                                              match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunAddIntegerName with
                                              | some args =>
                                                  if args.size == 2 then
                                                    match cabolTermKnownValue? env args[0]!,
                                                          cabolTermKnownValue? env args[1]! with
                                                    | some lhs, some rhs =>
                                                        match cabolConstInteger? lhs, cabolConstInteger? rhs with
                                                        | some lhsInt, some rhsInt =>
                                                            some (cabolMkVCon (cabolMkConstInteger
                                                              (mkApp2 (mkConst cabolAddIntegerName) lhsInt rhsInt)))
                                                        | _, _ => none
                                                    | _, _ => none
                                                  else
                                                    none
                                              | none =>
                                                  match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunSubtractIntegerName with
                                                  | some args =>
                                                      if args.size == 2 then
                                                        match cabolTermKnownValue? env args[0]!,
                                                              cabolTermKnownValue? env args[1]! with
                                                        | some lhs, some rhs =>
                                                            match cabolConstInteger? lhs, cabolConstInteger? rhs with
                                                            | some lhsInt, some rhsInt =>
                                                                some (cabolMkVCon (cabolMkConstInteger
                                                                  (mkApp2 (mkConst cabolSubtractIntegerName) lhsInt rhsInt)))
                                                            | _, _ => none
                                                        | _, _ => none
                                                      else
                                                        none
                                                  | none =>
                                                      match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunLessThanIntegerName with
                                                      | some args =>
                                                          if args.size == 2 then
                                                            match cabolTermKnownValue? env args[0]!,
                                                                  cabolTermKnownValue? env args[1]! with
                                                            | some lhs, some rhs =>
                                                                match cabolConstInteger? lhs, cabolConstInteger? rhs with
                                                                | some lhsInt, some rhsInt =>
                                                                    some (cabolMkVCon
                                                                      (mkApp (mkConst cabolTermConstBoolName)
                                                                        (mkApp2 (mkConst cabolLessThanIntegerName) lhsInt rhsInt)))
                                                                | _, _ => none
                                                            | _, _ => none
                                                          else
                                                            none
                                                      | none =>
                                                          match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunLessThanEqualsIntegerName with
                                                          | some args =>
                                                              if args.size == 2 then
                                                                match cabolTermKnownValue? env args[0]!,
                                                                      cabolTermKnownValue? env args[1]! with
                                                                | some lhs, some rhs =>
                                                                    match cabolConstInteger? lhs, cabolConstInteger? rhs with
                                                                    | some lhsInt, some rhsInt =>
                                                                        some (cabolMkVCon
                                                                          (mkApp (mkConst cabolTermConstBoolName)
                                                                            (mkApp2 (mkConst cabolLessThanEqualsIntegerName) lhsInt rhsInt)))
                                                                    | _, _ => none
                                                                | _, _ => none
                                                              else
                                                                none
                                                          | none =>
                                                              match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunEqualsIntegerName with
                                                              | some args =>
                                                                  if args.size == 2 then
                                                                    match cabolTermKnownValue? env args[0]!,
                                                                          cabolTermKnownValue? env args[1]! with
                                                                    | some lhs, some rhs =>
                                                                        match cabolConstInteger? lhs, cabolConstInteger? rhs with
                                                                        | some lhsInt, some rhsInt =>
                                                                            some (cabolMkVCon
                                                                              (mkApp (mkConst cabolTermConstBoolName)
                                                                                (mkApp2 (mkConst cabolEqualsIntegerName) lhsInt rhsInt)))
                                                                        | _, _ => none
                                                                    | _, _ => none
                                                                  else
                                                                    none
                                                              | none => none
end

private def cabolTermIntegerArgsWithEqualityMap?
    (eqs : EqualityMap) (env term : Expr) (builtin : Name) : Option (Expr × Expr) :=
  match cabolTermBuiltinAppArgsByName? env term builtin with
  | some args =>
      if args.size == 2 then
        match cabolTermKnownValue? env args[0]!,
              cabolTermKnownValue? env args[1]! with
        | some lhs, some rhs =>
            match cabolConstInteger? lhs, cabolConstInteger? rhs with
            | some lhsInt, some rhsInt =>
                some
                  (cabolRewriteNativeAssetAmountWithEqualityMap eqs lhsInt,
                   cabolRewriteNativeAssetAmountWithEqualityMap eqs rhsInt)
            | _, _ => none
        | _, _ => none
      else
        none
  | none => none

private def cabolEvalKnownTermValueWithEqualityMap?
    (eqs : EqualityMap) (env term : Expr) : Option Expr :=
  match cabolTermIntegerArgsWithEqualityMap? eqs env term cabolBuiltinFunAddIntegerName with
  | some (lhsInt, rhsInt) =>
      some (cabolMkVCon (cabolMkConstInteger
        (mkApp2 (mkConst cabolAddIntegerName) lhsInt rhsInt)))
  | none =>
      match cabolTermIntegerArgsWithEqualityMap? eqs env term cabolBuiltinFunSubtractIntegerName with
      | some (lhsInt, rhsInt) =>
          some (cabolMkVCon (cabolMkConstInteger
            (mkApp2 (mkConst cabolSubtractIntegerName) lhsInt rhsInt)))
      | none =>
          match cabolTermIntegerArgsWithEqualityMap? eqs env term cabolBuiltinFunLessThanIntegerName with
          | some (lhsInt, rhsInt) =>
              some (cabolMkVCon
                (mkApp (mkConst cabolTermConstBoolName)
                  (mkApp2 (mkConst cabolLessThanIntegerName) lhsInt rhsInt)))
          | none =>
              match cabolTermIntegerArgsWithEqualityMap? eqs env term cabolBuiltinFunLessThanEqualsIntegerName with
              | some (lhsInt, rhsInt) =>
                  some (cabolMkVCon
                    (mkApp (mkConst cabolTermConstBoolName)
                      (mkApp2 (mkConst cabolLessThanEqualsIntegerName) lhsInt rhsInt)))
              | none =>
                  match cabolTermIntegerArgsWithEqualityMap? eqs env term cabolBuiltinFunEqualsIntegerName with
                  | some (lhsInt, rhsInt) =>
                      let cond :=
                        if exprEq lhsInt rhsInt then
                          cabolTrueExpr
                        else
                          mkApp2 (mkConst cabolEqualsIntegerName) lhsInt rhsInt
                      some (cabolMkVCon (mkApp (mkConst cabolTermConstBoolName) cond))
                  | none => cabolEvalKnownTermValue? env term

private def cabolTermIfThenElseArgs? (env term : Expr) : Option (Expr × Expr × Expr) :=
  match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunIfThenElseName with
  | some args =>
      if args.size == 3 then some (args[0]!, args[1]!, args[2]!) else none
  | none => none

private def cabolTermEqualsData? (env term : Expr) : Option (Expr × Expr) :=
  match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunEqualsDataName with
  | some args =>
      if args.size == 2 then some (args[0]!, args[1]!) else none
  | none => none

private def cabolIfThenElseDelayStack?
    (stack : Expr) : Option (Expr × Expr × Expr × Expr) :=
  match cabolExprListCons? stack with
  | some (frame, restAfterApply) =>
      if cabolHasHead frame cabolFrameRightApplicationOfValueName then
        match frame.getAppArgs[0]? with
        | some fn =>
            match cabolVBuiltin? fn with
            | some (b, _, _) =>
                if cabolHasHead b cabolBuiltinFunIfThenElseName then
                  match cabolExprListCons? restAfterApply with
                  | some (zeroFrame, restAfterZero) =>
                      if cabolHasHead zeroFrame cabolFrameLeftApplicationToTermName then
                        match zeroFrame.getAppArgs[0]? with
                        | some zeroDelay =>
                            match cabolTermDelay? zeroDelay,
                                  cabolExprListCons? restAfterZero with
                            | some zeroTerm, some (falseFrame, restAfterFalse) =>
                                if cabolHasHead falseFrame cabolFrameLeftApplicationToTermName then
                                  match falseFrame.getAppArgs[0]?, falseFrame.getAppArgs[1]? with
                                  | some falseDelay, some falseEnv =>
                                      match cabolTermDelay? falseDelay,
                                            cabolExprListCons? restAfterFalse with
                                      | some falseTerm, some (forceFrame, rest) =>
                                          if cabolHasHead forceFrame cabolFrameForceFrameName then
                                            some (zeroTerm, falseTerm, falseEnv, rest)
                                          else
                                            none
                                      | _, _ => none
                                  | _, _ => none
                                else
                                  none
                            | _, _ => none
                        | none => none
                      else
                        none
                  | none => none
                else
                  none
            | none => none
        | none => none
      else
        none
  | none => none

private def cabolTermHeadListPairData?
    (env term expectedXs : Expr) : Option Expr :=
  match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunHeadListName with
  | some args =>
      if args.size == 1 then
        match cabolTermResolvesToPairDataList? env args[0]! with
        | some xs =>
            if exprEq xs expectedXs then
              match cabolKnownPairDataListCons? xs with
              | some (head, _) => some head
              | none => none
            else
              none
        | none => none
      else
        none
  | none => none

private def cabolTermBuiltinUnaryArg?
    (env term : Expr) (builtin : Name) : Option Expr :=
  match cabolTermBuiltinAppArgsByName? env term builtin with
  | some args =>
      if args.size == 1 then args[0]? else none
  | none => none

private def cabolTermVarIs? (term expectedName : Expr) : Bool :=
  match cabolTermVar? term with
  | some actualName => exprEq actualName expectedName
  | none => false

private def cabolTermPairDataFieldVar?
    (env term : Expr) (fieldBuiltin : Name) (expectedName : Expr) : Bool :=
  match cabolTermBuiltinUnaryArg? env term fieldBuiltin with
  | some pairTerm => cabolTermVarIs? pairTerm expectedName
  | none => false

private def cabolTermHeadListSourcePairData?
    (env term : Expr) : Option Expr :=
  match cabolTermBuiltinUnaryArg? env term cabolBuiltinFunHeadListName with
  | some listTerm => cabolTermResolvesToPairDataList? env listTerm
  | none => none

private def cabolTermHeadListVar?
    (env term listName : Expr) : Bool :=
  match cabolTermBuiltinUnaryArg? env term cabolBuiltinFunHeadListName with
  | some listTerm => cabolTermVarIs? listTerm listName
  | none => false

private def cabolTermNullListVar?
    (env term listName : Expr) : Bool :=
  match cabolTermBuiltinUnaryArg? env term cabolBuiltinFunNullListName with
  | some listTerm => cabolTermVarIs? listTerm listName
  | none => false

private def cabolTermUnMapDataSndPairVar?
    (env term pairName : Expr) : Bool :=
  match cabolTermBuiltinUnaryArg? env term cabolBuiltinFunUnMapDataName with
  | some mapTerm =>
      cabolTermPairDataFieldVar? env mapTerm cabolBuiltinFunSndPairName pairName
  | none => false

private def cabolTermUnIDataSndPairVar?
    (env term pairName : Expr) : Bool :=
  match cabolTermBuiltinUnaryArg? env term cabolBuiltinFunUnIDataName with
  | some dataTerm =>
      cabolTermPairDataFieldVar? env dataTerm cabolBuiltinFunSndPairName pairName
  | none => false

private def cabolEqualsDataFieldVarAndExpected?
    (env cond : Expr) (fieldBuiltin : Name) (pairName : Expr) : Option Expr :=
  match cabolTermEqualsData? env cond with
  | some (lhs, rhs) =>
      if cabolTermPairDataFieldVar? env lhs fieldBuiltin pairName then
        cabolTermResolvesToData? env rhs
      else if cabolTermPairDataFieldVar? env rhs fieldBuiltin pairName then
        cabolTermResolvesToData? env lhs
      else
        none
  | none => none

private def cabolSymbolicAdaValueOfAssetElse?
    (term env xs : Expr) : Option Expr :=
  match cabolTermApply? term with
  | some (fn, headTerm) =>
      match cabolTermLam? fn with
      | some (outerName, outerBody) =>
          match cabolTermHeadListSourcePairData? env headTerm with
          | some headXs =>
              if !exprEq headXs xs then
                none
              else
                match cabolTermForce? outerBody with
                | some outerIf =>
                    match cabolTermIfThenElseArgs? env outerIf with
                    | some (outerCond, outerTrueDelay, outerFalseDelay) =>
                        match cabolEqualsDataFieldVarAndExpected?
                                env outerCond cabolBuiltinFunFstPairName outerName,
                              cabolTermDelay? outerTrueDelay,
                              cabolTermDelay? outerFalseDelay with
                        | some expectedPolicy, some innerTerm, some outerElse =>
                            if !cabolDataBEmpty? expectedPolicy then
                              none
                            else
                              match cabolTermConstInteger? outerElse,
                                    cabolTermApply? innerTerm with
                              | some _, some (innerFn, innerArg) =>
                                  match cabolTermLam? innerFn with
                                  | some (innerListName, innerBody) =>
                                      if !cabolTermUnMapDataSndPairVar?
                                            env innerArg outerName then
                                        none
                                      else
                                        match cabolTermForce? innerBody with
                                        | some innerIf =>
                                            match cabolTermIfThenElseArgs? env innerIf with
                                            | some (innerCond, innerZeroDelay, innerLookupDelay) =>
                                                match cabolTermDelay? innerZeroDelay,
                                                      cabolTermDelay? innerLookupDelay with
                                                | some innerZero, some lookupTerm =>
                                                    if !cabolTermNullListVar?
                                                          env innerCond innerListName then
                                                      none
                                                    else
                                                      match cabolTermConstInteger? innerZero,
                                                            cabolTermApply? lookupTerm with
                                                      | some _, some (lookupFn, lookupHeadTerm) =>
                                                          if !cabolTermHeadListVar?
                                                                env lookupHeadTerm innerListName then
                                                            none
                                                          else
                                                            match cabolTermLam? lookupFn with
                                                            | some (innerHeadName, innerHeadBody) =>
                                                                match cabolTermForce? innerHeadBody with
                                                                | some tokenIf =>
                                                                    match cabolTermIfThenElseArgs?
                                                                            env tokenIf with
                                                                    | some (tokenCond, amountDelay, tokenElseDelay) =>
                                                                        match cabolEqualsDataFieldVarAndExpected?
                                                                                env tokenCond
                                                                                cabolBuiltinFunFstPairName
                                                                                innerHeadName,
                                                                              cabolTermDelay? amountDelay,
                                                                              cabolTermDelay? tokenElseDelay with
                                                                        | some expectedToken,
                                                                          some amountTerm,
                                                                          some tokenElse =>
                                                                            if !cabolDataBEmpty? expectedToken ||
                                                                               !cabolTermUnIDataSndPairVar?
                                                                                  env amountTerm innerHeadName then
                                                                              none
                                                                            else
                                                                              match cabolTermConstInteger? tokenElse with
                                                                              | some _ =>
                                                                                  some (mkApp (mkConst cabolLovelaceOfName) xs)
                                                                              | none => none
                                                                        | _, _, _ => none
                                                                    | none => none
                                                                | none => none
                                                            | none => none
                                                      | _, _ => none
                                                | _, _ => none
                                            | none => none
                                        | none => none
                                  | none => none
                              | _, _ => none
                        | _, _, _ => none
                    | none => none
                | none => none
          | none => none
      | none => none
  | none => none

private def cabolBoundedValueOfAssetElse?
    (term env xs : Expr) : Option (Expr × Expr × Expr) :=
  match cabolKnownPairDataListFirstAsset? xs with
  | some (firstPair, firstPolicyData, firstTokenData, firstAmount) =>
      match cabolTermApply? term with
      | some (fn, headTerm) =>
          match cabolTermLam? fn with
          | some (outerName, outerBody) =>
              match cabolTermHeadListPairData? env headTerm xs with
              | some outerHead =>
                  if !exprEq outerHead firstPair then
                    none
                  else
                    let outerEnv :=
                      cabolMkEnvCons env outerName
                        (cabolMkVCon (cabolMkConstPairData firstPair))
                    match cabolTermForce? outerBody with
                    | some outerIf =>
                        match cabolTermIfThenElseArgs? outerEnv outerIf with
                        | some (outerCond, outerTrueDelay, outerFalseDelay) =>
                            match cabolTermEqualsData? outerEnv outerCond,
                                  cabolTermDelay? outerTrueDelay,
                                  cabolTermDelay? outerFalseDelay with
                            | some (outerLhs, outerRhs), some innerTerm, some outerElse =>
                                match cabolTermFstPairData? outerEnv outerLhs,
                                      cabolTermResolvesToData? outerEnv outerRhs,
                                      cabolTermConstInteger? outerElse with
                                | some actualPolicy, some expectedPolicy, some _ =>
                                    if !exprEq actualPolicy firstPolicyData ||
                                       !exprEq expectedPolicy firstPolicyData then
                                      none
                                    else
                                      match cabolTermApply? innerTerm with
                                      | some (innerFn, innerArg) =>
                                          match cabolTermLam? innerFn,
                                                cabolTermUnMapDataList? outerEnv innerArg with
                                          | some (innerListName, innerBody), some tokenMap =>
                                              match cabolExprListCons? tokenMap with
                                              | some (firstTokenPair, _) =>
                                                  let innerListEnv :=
                                                    cabolMkEnvCons outerEnv innerListName
                                                      (cabolMkVCon
                                                        (cabolMkConstPairDataList tokenMap))
                                                  match cabolTermForce? innerBody with
                                                  | some innerIf =>
                                                      match cabolTermIfThenElseArgs? innerListEnv innerIf with
                                                      | some (innerCond, innerZeroDelay, innerLookupDelay) =>
                                                          match cabolTermBuiltinAppArgsByName?
                                                                  innerListEnv innerCond cabolBuiltinFunNullListName,
                                                                cabolTermDelay? innerZeroDelay,
                                                                cabolTermDelay? innerLookupDelay with
                                                          | some nullArgs, some innerZero, some lookupTerm =>
                                                              if nullArgs.size != 1 then
                                                                none
                                                              else
                                                                match cabolTermResolvesToPairDataList?
                                                                        innerListEnv nullArgs[0]!,
                                                                      cabolTermConstInteger? innerZero,
                                                                      cabolTermApply? lookupTerm with
                                                                | some nullXs, some _, some (lookupFn, lookupHeadTerm) =>
                                                                    if !exprEq nullXs tokenMap then
                                                                      none
                                                                    else
                                                                      match cabolTermLam? lookupFn,
                                                                            cabolTermHeadListPairData?
                                                                              innerListEnv lookupHeadTerm tokenMap with
                                                                      | some (innerHeadName, innerHeadBody), some innerHead =>
                                                                          if !exprEq innerHead firstTokenPair then
                                                                            none
                                                                          else
                                                                            let innerHeadEnv :=
                                                                              cabolMkEnvCons innerListEnv innerHeadName
                                                                                (cabolMkVCon
                                                                                  (cabolMkConstPairData firstTokenPair))
                                                                            match cabolTermForce? innerHeadBody with
                                                                            | some tokenIf =>
                                                                                match cabolTermIfThenElseArgs?
                                                                                        innerHeadEnv tokenIf with
                                                                                | some (tokenCond, amountDelay, tokenElseDelay) =>
                                                                                    match cabolTermEqualsData?
                                                                                            innerHeadEnv tokenCond,
                                                                                          cabolTermDelay? amountDelay,
                                                                                          cabolTermDelay? tokenElseDelay with
                                                                                    | some (tokenLhs, tokenRhs), some amountTerm, some tokenElse =>
                                                                                        match cabolTermFstPairData? innerHeadEnv tokenLhs,
                                                                                              cabolTermResolvesToData? innerHeadEnv tokenRhs,
                                                                                              cabolTermUnIDataInteger?
                                                                                                innerHeadEnv amountTerm,
                                                                                              cabolTermConstInteger? tokenElse with
                                                                                        | some actualToken, some expectedToken,
                                                                                          some actualAmount, some _ =>
                                                                                            if exprEq actualToken firstTokenData &&
                                                                                               exprEq expectedToken firstTokenData &&
                                                                                               exprEq actualAmount firstAmount then
                                                                                              some (firstPolicyData, firstTokenData, firstAmount)
                                                                                            else
                                                                                              none
                                                                                        | _, _, _, _ => none
                                                                                    | _, _, _ => none
                                                                                | none => none
                                                                            | none => none
                                                                      | _, _ => none
                                                                | _, _, _ => none
                                                          | _, _, _ => none
                                                      | none => none
                                                  | none => none
                                              | none => none
                                          | _, _ => none
                                      | none => none
                                | _, _, _ => none
                            | _, _, _ => none
                        | none => none
                    | none => none
              | none => none
          | none => none
      | none => none
  | none => none

def cabolKeepCaseAppCompact? (_f : Expr) (args : Array Expr) : TranslateEnvT Bool := do
  let hasEqualityHypotheses := (← get).optEnv.hypothesisContext.equalityMap.size != 0
  return args.any cabolPropMotive? && !hasEqualityHypotheses

mutual
private partial def cabolSuccessExpr (eqs : EqualityMap) (state : Expr) : Expr :=
  match cabolSuccessState? eqs state with
  | some e => e
  | none => cabolMkIsSuccessful state

private partial def cabolMkBoolSuccessDite
    (eqs : EqualityMap) (cond thenState elseState : Expr) : Expr :=
  if cabolHasHead cond ``true then
    cabolSuccessExpr eqs thenState
  else if cabolHasHead cond ``false then
    cabolSuccessExpr eqs elseState
  else
    let propType := mkSort levelZero
    let condProp :=
      mkApp3 (mkConst ``Eq [levelOne]) cabolBoolType cabolTrueExpr cond
    let thenCase :=
      mkLambda `h BinderInfo.default condProp
        (cabolUnderBinders (cabolSuccessExpr eqs thenState) 1)
    let elseCase :=
      mkLambda `h BinderInfo.default (mkApp (mkConst ``Not) condProp)
        (cabolUnderBinders (cabolSuccessExpr eqs elseState) 1)
    mkApp4 (mkConst ``Blaster.dite' [levelOne]) propType condProp thenCase elseCase

private partial def cabolMkListCasesSuccess
    (eqs : EqualityMap) (elem xs onCons onNil : Expr) : Expr :=
  let listType := cabolListType elem
  let motive := cabolPropMotive listType
  let nilCase := cabolSuccessExpr eqs onNil
  let consBody :=
    cabolSuccessExpr eqs
      (cabolApply2 (cabolUnderBinders onCons 2) (mkBVar 1) (mkBVar 0))
  let consCase :=
    mkLambda `head BinderInfo.default elem
      (mkLambda `tail BinderInfo.default listType consBody)
  mkAppN (mkConst ``List.casesOn [levelOne, levelZero])
    #[elem, motive, xs, nilCase, consCase]

private partial def cabolMkDataCasesSuccess
    (eqs : EqualityMap) (d onConstr onMap onList onI onB : Expr) : Expr :=
  let dataListType := cabolListType cabolDataType
  let dataPairListType := cabolListType (cabolPairType cabolDataType cabolDataType)
  let motive := cabolPropMotive cabolDataType
  let constrBody :=
    cabolSuccessExpr eqs
      (cabolApply2 (cabolUnderBinders onConstr 2) (mkBVar 1) (mkBVar 0))
  let constrCase :=
    mkLambda `tag BinderInfo.default cabolIntegerType
      (mkLambda `fields BinderInfo.default dataListType constrBody)
  let mapCase :=
    mkLambda `xs BinderInfo.default dataPairListType
      (cabolSuccessExpr eqs (cabolApply1 (cabolUnderBinders onMap 1) (mkBVar 0)))
  let listCase :=
    mkLambda `xs BinderInfo.default dataListType
      (cabolSuccessExpr eqs (cabolApply1 (cabolUnderBinders onList 1) (mkBVar 0)))
  let intCase :=
    mkLambda `i BinderInfo.default cabolIntegerType
      (cabolSuccessExpr eqs (cabolApply1 (cabolUnderBinders onI 1) (mkBVar 0)))
  let bytesCase :=
    mkLambda `b BinderInfo.default cabolByteStringType
      (cabolSuccessExpr eqs (cabolApply1 (cabolUnderBinders onB 1) (mkBVar 0)))
  mkAppN (mkConst cabolDataCasesOnName [levelOne])
    #[motive, d, constrCase, mapCase, listCase, intCase, bytesCase]

private partial def cabolListCaseSuccess?
    (eqs : EqualityMap) (elem xs onCons onNil : Expr) : Option Expr :=
  if cabolHasHead xs ``List.nil then
    some (cabolSuccessExpr eqs onNil)
  else if cabolHasHead xs ``List.cons then
    match xs.getAppArgs[1]?, xs.getAppArgs[2]? with
    | some head, some tail =>
        some (cabolSuccessExpr eqs (cabolApply2 onCons head tail))
    | _, _ => none
  else
    some (cabolMkListCasesSuccess eqs elem xs onCons onNil)

private partial def cabolListMatcherSuccess?
    (eqs : EqualityMap) (elem xs onCons onNilThunk : Expr) : Option Expr :=
  match cabolApplyUnitThunk? onNilThunk with
  | some onNil => cabolListCaseSuccess? eqs elem xs onCons onNil
  | none => none

private partial def cabolDataCaseSuccess?
    (eqs : EqualityMap) (d onConstr onMap onList onI onB : Expr) : Option Expr :=
  let dArgs := d.getAppArgs
  if cabolHasHead d cabolDataConstrName then
    match dArgs[0]?, dArgs[1]? with
    | some tag, some fields =>
        some (cabolSuccessExpr eqs (cabolApply2 onConstr tag fields))
    | _, _ => none
  else if cabolHasHead d cabolDataMapName then
    dArgs[0]? |>.map fun xs => cabolSuccessExpr eqs (cabolApply1 onMap xs)
  else if cabolHasHead d cabolDataListName then
    dArgs[0]? |>.map fun xs => cabolSuccessExpr eqs (cabolApply1 onList xs)
  else if cabolHasHead d cabolDataIName then
    dArgs[0]? |>.map fun i => cabolSuccessExpr eqs (cabolApply1 onI i)
  else if cabolHasHead d cabolDataBName then
    dArgs[0]? |>.map fun b => cabolSuccessExpr eqs (cabolApply1 onB b)
  else
    some (cabolMkDataCasesSuccess eqs d onConstr onMap onList onI onB)

private partial def cabolRunUnConstrDataResidualSuccess?
    (eqs : EqualityMap) (remaining stack d : Expr) : Expr :=
  let dataListType := cabolListType cabolDataType
  let motive := cabolPropMotive cabolDataType
  let constrBody :=
    cabolContinueValueSuccess eqs
      (cabolUnderBinders remaining 2)
      (cabolUnderBinders stack 2)
      (cabolMkVCon
        (cabolMkConstPair
          (cabolMkConstInteger (mkBVar 1))
          (cabolMkConstDataList (mkBVar 0))))
  let constrCase :=
    mkLambda `tag BinderInfo.default cabolIntegerType
      (mkLambda `fields BinderInfo.default dataListType constrBody)
  let mapCase :=
    mkLambda `xs BinderInfo.default (cabolListType (cabolPairType cabolDataType cabolDataType))
      (mkConst ``False)
  let listCase :=
    mkLambda `xs BinderInfo.default dataListType (mkConst ``False)
  let intCase :=
    mkLambda `i BinderInfo.default cabolIntegerType (mkConst ``False)
  let bytesCase :=
    mkLambda `b BinderInfo.default cabolByteStringType (mkConst ``False)
  mkAppN (mkConst cabolDataCasesOnName [levelOne])
    #[motive, d, constrCase, mapCase, listCase, intCase, bytesCase]

private partial def cabolRunUnIDataResidualSuccess?
    (eqs : EqualityMap) (remaining stack d : Expr) : Expr :=
  let dataListType := cabolListType cabolDataType
  let motive := cabolPropMotive cabolDataType
  let falseConstr :=
    mkLambda `tag BinderInfo.default cabolIntegerType
      (mkLambda `fields BinderInfo.default dataListType (mkConst ``False))
  let falseMap :=
    mkLambda `xs BinderInfo.default (cabolListType (cabolPairType cabolDataType cabolDataType))
      (mkConst ``False)
  let falseList :=
    mkLambda `xs BinderInfo.default dataListType (mkConst ``False)
  let intCase :=
    mkLambda `i BinderInfo.default cabolIntegerType
      (cabolContinueValueSuccess eqs
        (cabolUnderBinders remaining 1)
        (cabolUnderBinders stack 1)
        (cabolMkVCon (cabolMkConstInteger (mkBVar 0))))
  let falseBytes :=
    mkLambda `b BinderInfo.default cabolByteStringType (mkConst ``False)
  mkAppN (mkConst cabolDataCasesOnName [levelOne])
    #[motive, d, falseConstr, falseMap, falseList, intCase, falseBytes]

private partial def cabolRunUnMapDataBuiltinResidualSuccess?
    (eqs : EqualityMap) (remaining stack d : Expr) : Expr :=
  let dataListType := cabolListType cabolDataType
  let dataPairListType := cabolListType (cabolPairType cabolDataType cabolDataType)
  let motive := cabolPropMotive cabolDataType
  let falseConstr :=
    mkLambda `tag BinderInfo.default cabolIntegerType
      (mkLambda `fields BinderInfo.default dataListType (mkConst ``False))
  let mapCase :=
    mkLambda `xs BinderInfo.default dataPairListType
      (cabolContinueValueSuccess eqs
        (cabolUnderBinders remaining 1)
        (cabolUnderBinders stack 1)
        (cabolMkVCon (cabolMkConstPairDataList (mkBVar 0))))
  let falseList :=
    mkLambda `xs BinderInfo.default dataListType (mkConst ``False)
  let falseInt :=
    mkLambda `i BinderInfo.default cabolIntegerType (mkConst ``False)
  let falseBytes :=
    mkLambda `b BinderInfo.default cabolByteStringType (mkConst ``False)
  mkAppN (mkConst cabolDataCasesOnName [levelOne])
    #[motive, d, falseConstr, mapCase, falseList, falseInt, falseBytes]

private partial def cabolEvalBuiltinSuccess?
    (eqs : EqualityMap) (remaining stack b : Expr) (values : List Expr) : Option Expr :=
  if cabolHasHead b cabolBuiltinFunIfThenElseName then
    match values with
    | falseCase :: trueCase :: condValue :: [] =>
        match cabolConstBoolOfValue? condValue with
        | some cond =>
            if exprEq cond cabolTrueExpr then
              some (cabolContinueValueSuccess eqs remaining stack trueCase)
            else if exprEq cond cabolFalseExpr then
              some (cabolContinueValueSuccess eqs remaining stack falseCase)
            else
              some (cabolMkBoolSuccessDite eqs cond
                (cabolMkContinueValueState remaining stack trueCase)
                (cabolMkContinueValueState remaining stack falseCase))
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunHeadListName then
    match values with
    | value :: [] =>
        match cabolConstDataList? value with
        | some xs =>
            match cabolExprListCons? xs with
            | some (head, _) =>
                some (cabolContinueValueSuccess eqs remaining stack
                  (cabolMkVCon (cabolMkConstData head)))
            | none =>
                cabolRunDataListOpResidualSuccess? eqs remaining stack (mkNatLit 0) xs
        | none =>
            match cabolConstPairDataList? value with
            | some xs =>
                match cabolExprListCons? xs with
                | some (head, _) =>
                    some (cabolContinueValueSuccess eqs remaining stack
                      (cabolMkVCon (cabolMkConstPairData head)))
                | none =>
                    cabolRunPairDataListOpResidualSuccess? eqs remaining stack (mkNatLit 0) xs
            | none =>
                match cabolConstList? value with
                | some xs =>
                    match cabolExprListCons? xs with
                    | some (head, _) =>
                        some (cabolContinueValueSuccess eqs remaining stack
                          (cabolMkVCon head))
                    | none =>
                        cabolRunConstListOpResidualSuccess? eqs remaining stack (mkNatLit 0) xs
                | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunTailListName then
    match values with
    | value :: [] =>
        match cabolConstDataList? value with
        | some xs =>
            match cabolExprListCons? xs with
            | some (_, tail) =>
                some (cabolContinueValueSuccess eqs remaining stack
                  (cabolMkVCon (cabolMkConstDataList tail)))
            | none =>
                cabolRunDataListOpResidualSuccess? eqs remaining stack (mkNatLit 1) xs
        | none =>
            match cabolConstPairDataList? value with
            | some xs =>
                match cabolExprListCons? xs with
                | some (_, tail) =>
                    some (cabolContinueValueSuccess eqs remaining stack
                      (cabolMkVCon (cabolMkConstPairDataList tail)))
                | none =>
                    cabolRunPairDataListOpResidualSuccess? eqs remaining stack (mkNatLit 1) xs
            | none =>
                match cabolConstList? value with
                | some xs =>
                    match cabolExprListCons? xs with
                    | some (_, tail) =>
                        some (cabolContinueValueSuccess eqs remaining stack
                          (cabolMkVCon (cabolMkConstList tail)))
                    | none =>
                        cabolRunConstListOpResidualSuccess? eqs remaining stack (mkNatLit 1) xs
                | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunNullListName then
    match values with
    | value :: [] =>
        match cabolConstDataList? value with
        | some xs =>
            match cabolKnownMappedDataListEmpty? xs with
            | some isNil =>
                some (cabolContinueValueSuccess eqs remaining stack
                  (cabolMkVCon (cabolMkConstBool isNil)))
            | none =>
                cabolRunDataListOpResidualSuccess? eqs remaining stack (mkNatLit 2) xs
        | none =>
            match cabolConstPairDataList? value with
            | some xs =>
                match cabolKnownMappedPairDataListEmpty? xs with
                | some isNil =>
                    some (cabolContinueValueSuccess eqs remaining stack
                      (cabolMkVCon (cabolMkConstBool isNil)))
                | none =>
                    cabolRunPairDataListOpResidualSuccess? eqs remaining stack (mkNatLit 2) xs
            | none =>
                match cabolConstList? value with
                | some xs =>
                    match cabolListEmptiness? xs with
                    | some isNil =>
                        some (cabolContinueValueSuccess eqs remaining stack
                          (cabolMkVCon (cabolMkConstBool isNil)))
                    | none =>
                        cabolRunConstListOpResidualSuccess? eqs remaining stack (mkNatLit 2) xs
                | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunMkConsName then
    match values with
    | tailValue :: headValue :: [] =>
        match cabolConstData? headValue, cabolConstDataList? tailValue with
        | some head, some tail =>
            some (cabolContinueValueSuccess eqs remaining stack
              (cabolMkVCon
                (cabolMkConstDataList
                  (mkApp3 (mkConst ``List.cons [levelZero]) cabolDataType head tail))))
        | _, _ => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunFstPairName then
    match values with
    | value :: [] =>
        match cabolConstPairFields? value with
        | some (left, _) =>
            some (cabolContinueValueSuccess eqs remaining stack (cabolMkVCon left))
        | none =>
            match cabolConstPairDataFields? value with
            | some (left, _) =>
                some (cabolContinueValueSuccess eqs remaining stack
                  (cabolMkVCon (cabolMkConstData left)))
            | none =>
                match cabolConstPairDataPayload? value with
                | some p =>
                    some (cabolContinueValueSuccess eqs remaining stack
                      (cabolMkVCon (cabolMkConstData (mkProj ``Prod 0 p))))
                | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunSndPairName then
    match values with
    | value :: [] =>
        match cabolConstPairFields? value with
        | some (_, right) =>
            some (cabolContinueValueSuccess eqs remaining stack (cabolMkVCon right))
        | none =>
            match cabolConstPairDataFields? value with
            | some (_, right) =>
                some (cabolContinueValueSuccess eqs remaining stack
                  (cabolMkVCon (cabolMkConstData right)))
            | none =>
                match cabolConstPairDataPayload? value with
                | some p =>
                    some (cabolContinueValueSuccess eqs remaining stack
                      (cabolMkVCon (cabolMkConstData (mkProj ``Prod 1 p))))
                | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunMapDataName then
    match values with
    | value :: [] =>
        match cabolConstPairDataList? value with
        | some xs =>
            some (cabolContinueValueSuccess eqs remaining stack
              (cabolMkVCon (cabolMkConstData (cabolMkDataMap xs))))
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunListDataName then
    match values with
    | value :: [] =>
        match cabolConstDataList? value with
        | some xs =>
            some (cabolContinueValueSuccess eqs remaining stack
              (cabolMkVCon (cabolMkConstData (cabolMkDataList xs))))
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunIDataName then
    match values with
    | value :: [] =>
        match cabolConstInteger? value with
        | some i =>
            some (cabolContinueValueSuccess eqs remaining stack
              (cabolMkVCon (cabolMkConstData (cabolMkDataI i))))
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunBDataName then
    match values with
    | value :: [] =>
        match cabolConstByteString? value with
        | some bs =>
            some (cabolContinueValueSuccess eqs remaining stack
              (cabolMkVCon (cabolMkConstData (cabolMkDataB bs))))
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunConstrDataName then
    match values with
    | fieldsValue :: tagValue :: [] =>
        match cabolConstInteger? tagValue, cabolConstDataList? fieldsValue with
        | some tag, some fields =>
            some (cabolContinueValueSuccess eqs remaining stack
              (cabolMkVCon
                (cabolMkConstData
                  (mkApp2 (mkConst cabolDataConstrName) tag fields))))
        | _, _ => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunUnConstrDataName then
    match values with
    | value :: [] =>
        match cabolConstData? value with
        | some d =>
            if cabolHasHead d cabolDataConstrName then
              match d.getAppArgs[0]?, d.getAppArgs[1]? with
              | some tag, some fields =>
                  some (cabolContinueValueSuccess eqs remaining stack
                    (cabolMkVCon
                      (cabolMkConstPair
                        (cabolMkConstInteger tag)
                        (cabolMkConstDataList fields))))
              | _, _ => none
            else
              some (cabolRunUnConstrDataResidualSuccess? eqs remaining stack d)
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunUnMapDataName then
    match values with
    | value :: [] =>
        match cabolConstData? value with
        | some d =>
            match cabolKnownDataMapPairs? d with
            | some xs =>
                some (cabolContinueValueSuccess eqs remaining stack
                  (cabolMkVCon (cabolMkConstPairDataList xs)))
            | none =>
                some (cabolRunUnMapDataBuiltinResidualSuccess? eqs remaining stack d)
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunUnListDataName then
    match values with
    | value :: [] =>
        match cabolConstData? value with
        | some d =>
            if cabolHasHead d cabolDataListName then
              match d.getAppArgs[0]? with
              | some xs =>
                  some (cabolContinueValueSuccess eqs remaining stack
                    (cabolMkVCon (cabolMkConstDataList xs)))
              | none => none
            else
              none
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunEqualsDataName then
    match values with
    | rhs :: lhs :: [] =>
        match cabolConstData? lhs, cabolConstData? rhs with
        | some lhsData, some rhsData =>
            let cond :=
              if exprEq lhsData rhsData then
                cabolTrueExpr
              else
                mkApp2 (mkConst cabolPlutusEqualsDataName) lhsData rhsData
            some (cabolContinueValueSuccess eqs remaining stack
              (cabolMkVCon (mkApp (mkConst cabolTermConstBoolName) cond)))
        | _, _ => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunAddIntegerName then
    match values with
    | rhs :: lhs :: [] =>
        match cabolConstInteger? lhs, cabolConstInteger? rhs with
        | some lhsInt, some rhsInt =>
            let lhsInt := cabolRewriteNativeAssetAmountWithEqualityMap eqs lhsInt
            let rhsInt := cabolRewriteNativeAssetAmountWithEqualityMap eqs rhsInt
            let value := mkApp2 (mkConst cabolAddIntegerName) lhsInt rhsInt
            some (cabolContinueValueSuccess eqs remaining stack
              (cabolMkVCon (cabolMkConstInteger value)))
        | _, _ => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunSubtractIntegerName then
    match values with
    | rhs :: lhs :: [] =>
        match cabolConstInteger? lhs, cabolConstInteger? rhs with
        | some lhsInt, some rhsInt =>
            let lhsInt := cabolRewriteNativeAssetAmountWithEqualityMap eqs lhsInt
            let rhsInt := cabolRewriteNativeAssetAmountWithEqualityMap eqs rhsInt
            let value := mkApp2 (mkConst cabolSubtractIntegerName) lhsInt rhsInt
            some (cabolContinueValueSuccess eqs remaining stack
              (cabolMkVCon (cabolMkConstInteger value)))
        | _, _ => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunUnIDataName then
    match values with
    | value :: [] =>
        match cabolConstData? value with
        | some d =>
            if cabolHasHead d cabolDataIName then
              match d.getAppArgs[0]? with
              | some i =>
                  some (cabolContinueValueSuccess eqs remaining stack
                    (cabolMkVCon (cabolMkConstInteger i)))
              | none => none
            else
              some (cabolRunUnIDataResidualSuccess? eqs remaining stack d)
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunUnBDataName then
    match values with
    | value :: [] =>
        match cabolConstData? value with
        | some d =>
            if cabolHasHead d cabolDataBName then
              match d.getAppArgs[0]? with
              | some bs =>
                  some (cabolContinueValueSuccess eqs remaining stack
                    (cabolMkVCon (cabolMkConstByteString bs)))
              | none => none
            else
              none
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunMkNilDataName then
    match values with
    | _ :: [] =>
        some (cabolContinueValueSuccess eqs remaining stack
          (cabolMkVCon
            (cabolMkConstDataList
              (mkApp (mkConst ``List.nil [levelZero]) cabolDataType))))
    | _ => none
  else if cabolHasHead b cabolBuiltinFunEqualsIntegerName then
    match values with
    | rhs :: lhs :: [] =>
        match cabolConstInteger? lhs, cabolConstInteger? rhs with
        | some lhsInt, some rhsInt =>
            let lhsInt := cabolRewriteNativeAssetAmountWithEqualityMap eqs lhsInt
            let rhsInt := cabolRewriteNativeAssetAmountWithEqualityMap eqs rhsInt
            let cond :=
              if exprEq lhsInt rhsInt then
                cabolTrueExpr
              else
                mkApp2 (mkConst cabolEqualsIntegerName) lhsInt rhsInt
            some (cabolContinueValueSuccess eqs remaining stack
              (cabolMkVCon (mkApp (mkConst cabolTermConstBoolName) cond)))
        | _, _ => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunLessThanIntegerName then
    match values with
    | rhs :: lhs :: [] =>
        match cabolConstInteger? lhs, cabolConstInteger? rhs with
        | some lhsInt, some rhsInt =>
            let lhsInt := cabolRewriteNativeAssetAmountWithEqualityMap eqs lhsInt
            let rhsInt := cabolRewriteNativeAssetAmountWithEqualityMap eqs rhsInt
            let cond := mkApp2 (mkConst cabolLessThanIntegerName) lhsInt rhsInt
            some (cabolContinueValueSuccess eqs remaining stack
              (cabolMkVCon (mkApp (mkConst cabolTermConstBoolName) cond)))
        | _, _ => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunLessThanEqualsIntegerName then
    match values with
    | rhs :: lhs :: [] =>
        match cabolConstInteger? lhs, cabolConstInteger? rhs with
        | some lhsInt, some rhsInt =>
            let lhsInt := cabolRewriteNativeAssetAmountWithEqualityMap eqs lhsInt
            let rhsInt := cabolRewriteNativeAssetAmountWithEqualityMap eqs rhsInt
            let cond := mkApp2 (mkConst cabolLessThanEqualsIntegerName) lhsInt rhsInt
            some (cabolContinueValueSuccess eqs remaining stack
              (cabolMkVCon (mkApp (mkConst cabolTermConstBoolName) cond)))
        | _, _ => none
    | _ => none
  else
    none

private partial def cabolMkStateHalt (value : Expr) : Expr :=
  mkApp (mkConst cabolStateHaltName) value

private partial def cabolMkRunSteps (semantics state fuel : Expr) : Expr :=
  mkApp3 (mkConst cabolRunStepsName) semantics state fuel

private partial def cabolMkBoolIfThenElseState
    (cond thenState elseState : Expr) : Expr :=
  mkApp4 (mkConst cabolBoolIfThenElseName [levelZero])
    cabolStateType cond thenState elseState

private partial def cabolExpectedArgsHead? (eta : Expr) : Option Expr :=
  let eta := (cabolExpandExpectedArgs? eta).getD eta
  if cabolHasHead eta cabolExpectedBuiltinArgsMoreName ||
     cabolHasHead eta cabolExpectedBuiltinArgsOneName then
    eta.getAppArgs[0]?
  else
    none

private partial def cabolExpectedArgsIsValue? (eta : Expr) : Option Bool :=
  match cabolExpectedArgsHead? eta with
  | some arg =>
      if cabolHasHead arg cabolExpectedBuiltinArgArgVName then
        some true
      else if cabolHasHead arg cabolExpectedBuiltinArgArgQName then
        some false
      else
        none
  | none => none

private partial def cabolEvalBuiltinValue? (b : Expr) (values : List Expr) : Option Expr :=
  if cabolHasHead b cabolBuiltinFunIfThenElseName then
    match values with
    | falseCase :: trueCase :: condValue :: [] =>
        match cabolConstBoolOfValue? condValue with
        | some cond =>
            if exprEq cond cabolTrueExpr then
              some trueCase
            else if exprEq cond cabolFalseExpr then
              some falseCase
            else
              none
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunHeadListName then
    match values with
    | value :: [] =>
        match cabolConstDataList? value with
        | some xs =>
            match cabolExprListCons? xs with
            | some (head, _) => some (cabolMkVCon (cabolMkConstData head))
            | none => none
        | none =>
            match cabolConstPairDataList? value with
            | some xs =>
                match cabolExprListCons? xs with
                | some (head, _) => some (cabolMkVCon (cabolMkConstPairData head))
                | none => none
            | none =>
                match cabolConstList? value with
                | some xs =>
                    match cabolExprListCons? xs with
                    | some (head, _) => some (cabolMkVCon head)
                    | none => none
                | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunTailListName then
    match values with
    | value :: [] =>
        match cabolConstDataList? value with
        | some xs =>
            match cabolExprListCons? xs with
            | some (_, tail) => some (cabolMkVCon (cabolMkConstDataList tail))
            | none => none
        | none =>
            match cabolConstPairDataList? value with
            | some xs =>
                match cabolExprListCons? xs with
                | some (_, tail) => some (cabolMkVCon (cabolMkConstPairDataList tail))
                | none => none
            | none =>
                match cabolConstList? value with
                | some xs =>
                    match cabolExprListCons? xs with
                    | some (_, tail) => some (cabolMkVCon (cabolMkConstList tail))
                    | none => none
                | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunNullListName then
    match values with
    | value :: [] =>
        let isNil? :=
          match cabolConstDataList? value with
          | some xs => cabolKnownMappedDataListEmpty? xs
          | none =>
              match cabolConstPairDataList? value with
              | some xs => cabolKnownMappedPairDataListEmpty? xs
              | none =>
                  match cabolConstList? value with
                  | some xs => cabolListEmptiness? xs
                  | none => none
        match isNil? with
        | some isNil => some (cabolMkVCon (cabolMkConstBool isNil))
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunFstPairName then
    match values with
    | value :: [] =>
        match cabolConstPairFields? value with
        | some (left, _) => some (cabolMkVCon left)
        | none =>
            match cabolConstPairDataFields? value with
            | some (left, _) => some (cabolMkVCon (cabolMkConstData left))
            | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunSndPairName then
    match values with
    | value :: [] =>
        match cabolConstPairFields? value with
        | some (_, right) => some (cabolMkVCon right)
        | none =>
            match cabolConstPairDataFields? value with
            | some (_, right) => some (cabolMkVCon (cabolMkConstData right))
            | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunMapDataName then
    match values with
    | value :: [] =>
        match cabolConstPairDataList? value with
        | some xs => some (cabolMkVCon (cabolMkConstData (cabolMkDataMap xs)))
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunListDataName then
    match values with
    | value :: [] =>
        match cabolConstDataList? value with
        | some xs => some (cabolMkVCon (cabolMkConstData (cabolMkDataList xs)))
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunIDataName then
    match values with
    | value :: [] =>
        match cabolConstInteger? value with
        | some i => some (cabolMkVCon (cabolMkConstData (cabolMkDataI i)))
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunBDataName then
    match values with
    | value :: [] =>
        match cabolConstByteString? value with
        | some bs => some (cabolMkVCon (cabolMkConstData (cabolMkDataB bs)))
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunUnConstrDataName then
    match values with
    | value :: [] =>
        match cabolConstData? value with
        | some d =>
            if cabolHasHead d cabolDataConstrName then
              match d.getAppArgs[0]?, d.getAppArgs[1]? with
              | some tag, some fields =>
                  some (cabolMkVCon
                    (cabolMkConstPair
                      (cabolMkConstInteger tag)
                      (cabolMkConstDataList fields)))
              | _, _ => none
            else
              none
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunUnMapDataName then
    match values with
    | value :: [] =>
        match cabolConstData? value with
        | some d =>
            match cabolKnownDataMapPairs? d with
            | some xs => some (cabolMkVCon (cabolMkConstPairDataList xs))
            | none => none
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunUnListDataName then
    match values with
    | value :: [] =>
        match cabolConstData? value with
        | some d =>
            if cabolHasHead d cabolDataListName then
              match d.getAppArgs[0]? with
              | some xs => some (cabolMkVCon (cabolMkConstDataList xs))
              | none => none
            else
              none
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunEqualsDataName then
    match values with
    | rhs :: lhs :: [] =>
        match cabolConstData? lhs, cabolConstData? rhs with
        | some lhsData, some rhsData =>
            if exprEq lhsData rhsData then
              some (cabolMkVCon (mkApp (mkConst cabolTermConstBoolName) cabolTrueExpr))
            else
              none
        | _, _ => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunAddIntegerName then
    match values with
    | rhs :: lhs :: [] =>
        match cabolConstInteger? lhs, cabolConstInteger? rhs with
        | some lhsInt, some rhsInt =>
            some (cabolMkVCon (cabolMkConstInteger
              (mkApp2 (mkConst cabolAddIntegerName) lhsInt rhsInt)))
        | _, _ => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunSubtractIntegerName then
    match values with
    | rhs :: lhs :: [] =>
        match cabolConstInteger? lhs, cabolConstInteger? rhs with
        | some lhsInt, some rhsInt =>
            some (cabolMkVCon (cabolMkConstInteger
              (mkApp2 (mkConst cabolSubtractIntegerName) lhsInt rhsInt)))
        | _, _ => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunUnIDataName then
    match values with
    | value :: [] =>
        match cabolConstData? value with
        | some d =>
            if cabolHasHead d cabolDataIName then
              match d.getAppArgs[0]? with
              | some i => some (cabolMkVCon (cabolMkConstInteger i))
              | none => none
            else
              none
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunUnBDataName then
    match values with
    | value :: [] =>
        match cabolConstData? value with
        | some d =>
            if cabolHasHead d cabolDataBName then
              match d.getAppArgs[0]? with
              | some bs => some (cabolMkVCon (cabolMkConstByteString bs))
              | none => none
            else
              none
        | none => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunEqualsIntegerName then
    match values with
    | rhs :: lhs :: [] =>
        match cabolConstInteger? lhs, cabolConstInteger? rhs with
        | some lhsInt, some rhsInt =>
            let cond :=
              if exprEq lhsInt rhsInt then
                cabolTrueExpr
              else
                mkApp2 (mkConst cabolEqualsIntegerName) lhsInt rhsInt
            some (cabolMkVCon (mkApp (mkConst cabolTermConstBoolName) cond))
        | _, _ => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunLessThanIntegerName then
    match values with
    | rhs :: lhs :: [] =>
        match cabolConstInteger? lhs, cabolConstInteger? rhs with
        | some lhsInt, some rhsInt =>
            some (cabolMkVCon (mkApp (mkConst cabolTermConstBoolName)
              (mkApp2 (mkConst cabolLessThanIntegerName) lhsInt rhsInt)))
        | _, _ => none
    | _ => none
  else if cabolHasHead b cabolBuiltinFunLessThanEqualsIntegerName then
    match values with
    | rhs :: lhs :: [] =>
        match cabolConstInteger? lhs, cabolConstInteger? rhs with
        | some lhsInt, some rhsInt =>
            some (cabolMkVCon (mkApp (mkConst cabolTermConstBoolName)
              (mkApp2 (mkConst cabolLessThanEqualsIntegerName) lhsInt rhsInt)))
        | _, _ => none
    | _ => none
  else
    none

private partial def cabolOptionSomeCekValue (value : Expr) : Expr :=
  mkApp2 (mkConst ``Option.some [levelZero]) cabolCekValueType value

private partial def cabolOptionNoneCekValue : Expr :=
  mkApp (mkConst ``Option.none [levelZero]) cabolCekValueType

private partial def cabolKnownEmptyCekListInput? (value : Expr) : Option Bool :=
  match cabolConstDataList? value with
  | some xs => if cabolHasHead xs ``List.nil then some true else none
  | none =>
      match cabolConstPairDataList? value with
      | some xs => if cabolHasHead xs ``List.nil then some true else none
      | none =>
          match cabolConstList? value with
          | some xs => if cabolHasHead xs ``List.nil then some true else none
          | none => none

partial def cabolReduceListBuiltinFunctionApp? (f : Expr) (args : Array Expr) : Option Expr :=
  if !(cabolHasHead f cabolBuiltinFunctionsListHeadListName ||
       cabolHasHead f cabolBuiltinFunctionsListTailListName ||
       cabolHasHead f cabolBuiltinFunctionsListNullListName) || args.size != 1 then
    none
  else
    match args[0]? with
    | none => none
    | some values =>
        match cabolExprListToArray? values with
        | none => none
        | some valueArray =>
            match valueArray.toList with
            | value :: [] =>
                let builtin :=
                  if cabolHasHead f cabolBuiltinFunctionsListHeadListName then
                    mkConst cabolBuiltinFunHeadListName
                  else if cabolHasHead f cabolBuiltinFunctionsListNullListName then
                    mkConst cabolBuiltinFunNullListName
                  else
                    mkConst cabolBuiltinFunTailListName
                match cabolEvalBuiltinValue? builtin [value] with
                | some result => some (cabolOptionSomeCekValue result)
                | none =>
                    if cabolHasHead f cabolBuiltinFunctionsListNullListName then
                      none
                    else
                      match cabolKnownEmptyCekListInput? value with
                      | some true => some cabolOptionNoneCekValue
                      | _ => none
            | _ => none

private partial def cabolEvalBuiltinState? (_semantics stack b values : Expr) : Option Expr :=
  match cabolExprListToArray? values with
  | none => none
  | some valueArray =>
      match cabolEvalBuiltinValue? b valueArray.toList with
      | some value => some (cabolMkStateReturn stack value)
      | none =>
          if cabolHasHead b cabolBuiltinFunIfThenElseName then
            match valueArray.toList with
            | falseCase :: trueCase :: condValue :: [] =>
                match cabolConstBoolOfValue? condValue with
                | some cond =>
                    some (cabolMkBoolIfThenElseState cond
                      (cabolMkStateReturn stack trueCase)
                      (cabolMkStateReturn stack falseCase))
                | none => none
            | _ => none
          else
            none

partial def cabolReduceCekArgGuardApp? (f : Expr) (args : Array Expr) : Option Expr :=
  if cabolHasHead f cabolIfArgVOtherwiseErrorName && args.size == 2 then
    match args[0]?, args[1]? with
    | some state, some arg =>
        if cabolHasHead arg cabolExpectedBuiltinArgArgVName then
          some state
        else if cabolHasHead arg cabolExpectedBuiltinArgArgQName then
          some (mkConst cabolStateErrorName)
        else
          none
    | _, _ => none
  else if cabolHasHead f cabolIfArgQOtherwiseErrorName && args.size == 2 then
    match args[0]?, args[1]? with
    | some state, some arg =>
        if cabolHasHead arg cabolExpectedBuiltinArgArgQName then
          some state
        else if cabolHasHead arg cabolExpectedBuiltinArgArgVName then
          some (mkConst cabolStateErrorName)
        else
          none
    | _, _ => none
  else if cabolHasHead f cabolIfArgVOtherwiseErrorMatch1Name && args.size == 4 then
    match args[1]?, args[2]?, args[3]? with
    | some arg, some onArgV, some onArgQ =>
        if cabolHasHead arg cabolExpectedBuiltinArgArgVName then
          some onArgV
        else if cabolHasHead arg cabolExpectedBuiltinArgArgQName then
          some onArgQ
        else
          none
    | _, _, _ => none
  else if cabolHasHead f cabolIfArgQOtherwiseErrorMatch1Name && args.size == 4 then
    match args[1]?, args[2]?, args[3]? with
    | some arg, some onArgQ, some onArgV =>
        if cabolHasHead arg cabolExpectedBuiltinArgArgQName then
          some onArgQ
        else if cabolHasHead arg cabolExpectedBuiltinArgArgVName then
          some onArgV
        else
          none
    | _, _, _ => none
  else
    none

partial def cabolReduceIfBoundOtherwiseErrorApp? (f : Expr) (args : Array Expr) : Option Expr :=
  if cabolHasHead f cabolIfBoundOtherwiseErrorName && args.size == 3 then
    match args[0]?, args[1]?, args[2]? with
    | some stack, some env, some name => cabolLookupVarState? stack env name
    | _, _, _ => none
  else if cabolHasHead f cabolIfBoundOtherwiseErrorMatch1Name && args.size == 4 then
    match args[1]?, args[2]?, args[3]? with
    | some env, some onEmpty, some onNonEmpty =>
        if cabolHasHead env cabolEnvironmentEmptyName then
          some (headBeta' (mkApp onEmpty cabolUnitUnit))
        else if cabolHasHead env cabolEnvironmentNonEmptyName then
          match env.getAppArgs[0]?, env.getAppArgs[1]?, env.getAppArgs[2]? with
          | some parent, some name, some value =>
              some (headBeta' (mkAppN onNonEmpty #[parent, name, value]))
          | _, _, _ => none
        else
          none
    | _, _, _ => none
  else
    none

private partial def cabolEvaluateBuiltinFunctionBranchIndex? (b : Expr) : Option Nat :=
  if cabolHasHead b cabolBuiltinFunAddIntegerName then
    some 2
  else if cabolHasHead b cabolBuiltinFunSubtractIntegerName then
    some 3
  else if cabolHasHead b cabolBuiltinFunEqualsIntegerName then
    some 9
  else if cabolHasHead b cabolBuiltinFunLessThanIntegerName then
    some 10
  else if cabolHasHead b cabolBuiltinFunLessThanEqualsIntegerName then
    some 11
  else if cabolHasHead b cabolBuiltinFunIfThenElseName then
    some 28
  else if cabolHasHead b cabolBuiltinFunFstPairName then
    some 31
  else if cabolHasHead b cabolBuiltinFunSndPairName then
    some 32
  else if cabolHasHead b cabolBuiltinFunMkConsName then
    some 34
  else if cabolHasHead b cabolBuiltinFunHeadListName then
    some 35
  else if cabolHasHead b cabolBuiltinFunTailListName then
    some 36
  else if cabolHasHead b cabolBuiltinFunNullListName then
    some 37
  else if cabolHasHead b cabolBuiltinFunConstrDataName then
    some 39
  else if cabolHasHead b cabolBuiltinFunMapDataName then
    some 40
  else if cabolHasHead b cabolBuiltinFunListDataName then
    some 41
  else if cabolHasHead b cabolBuiltinFunIDataName then
    some 42
  else if cabolHasHead b cabolBuiltinFunBDataName then
    some 43
  else if cabolHasHead b cabolBuiltinFunUnConstrDataName then
    some 44
  else if cabolHasHead b cabolBuiltinFunUnMapDataName then
    some 45
  else if cabolHasHead b cabolBuiltinFunUnListDataName then
    some 46
  else if cabolHasHead b cabolBuiltinFunUnIDataName then
    some 47
  else if cabolHasHead b cabolBuiltinFunUnBDataName then
    some 48
  else if cabolHasHead b cabolBuiltinFunEqualsDataName then
    some 49
  else if cabolHasHead b cabolBuiltinFunMkNilDataName then
    some 51
  else
    none

partial def cabolReduceEvaluateBuiltinFunctionMatchApp? (f : Expr) (args : Array Expr) : Option Expr :=
  if !cabolHasHead f cabolEvaluateBuiltinFunctionMatch1Name then
    none
  else if args.size < 93 then
    none
  else
    match args[1]? with
    | none => none
    | some b =>
        match cabolEvaluateBuiltinFunctionBranchIndex? b with
        | none => none
        | some branchIdx =>
            match args[branchIdx]? with
            | none => none
            | some branch =>
                let selected := headBeta' (mkApp branch cabolUnitUnit)
                some (mkAppN selected (args.extract 93 args.size))

partial def cabolReduceEvalBuiltinApp? (f : Expr) (args : Array Expr) : Option Expr :=
  if cabolHasHead f cabolEvalBuiltinName && args.size == 4 then
    match args[0]?, args[1]?, args[2]?, args[3]? with
    | some semantics, some stack, some b, some values =>
        cabolEvalBuiltinState? semantics stack b values
    | _, _, _, _ => none
  else if cabolHasHead f cabolEvaluateBuiltinFunctionName && args.size == 3 then
    match args[1]?, args[2]? with
    | some b, some values =>
        match cabolExprListToArray? values with
        | none => none
        | some valueArray =>
            match cabolEvalBuiltinValue? b valueArray.toList with
            | some value =>
                some (mkApp2 (mkConst ``Option.some [levelZero]) cabolCekValueType value)
            | none => none
    | _, _ => none
  else
    none

private partial def cabolKnownOptionCekValue? (e : Expr) : Option (Option Expr) :=
  if cabolHasHead e ``Option.none then
    some none
  else if cabolHasHead e ``Option.some then
    match e.getAppArgs[1]? with
    | some value => some (some value)
    | none => none
  else
    none

private partial def cabolReduceKnownOptionDiscriminator? (e : Expr) : Option Expr :=
  match cabolKnownOptionCekValue? e with
  | some _ => some e
  | none =>
      let (f, args) := getAppFnWithArgs e
      match cabolReduceListBuiltinFunctionApp? f args with
      | some reduced => some reduced
      | none => cabolReduceEvalBuiltinApp? f args

partial def cabolReduceOptionCasesOnApp? (f : Expr) (args : Array Expr) : Option Expr :=
  if cabolHasHead f ``Option.casesOn && args.size == 5 then
    match args[2]?, args[3]?, args[4]? with
    | some discr, some onNone, some onSome =>
        match cabolReduceKnownOptionDiscriminator? discr with
        | none => none
        | some discr' =>
            match cabolKnownOptionCekValue? discr' with
            | some none => some onNone
            | some (some value) => some (headBeta' (mkApp onSome value))
            | none =>
                if exprEq discr' discr then
                  none
                else
                  some (mkAppN f (args.set! 2 discr'))
    | _, _, _ => none
  else
    none

private partial def cabolApplyBuiltinState?
    (semantics stack fn value : Expr) : Option Expr :=
  match cabolVBuiltin? fn with
  | none => none
  | some (b, values, eta) =>
      let etaView := (cabolExpandExpectedArgs? eta).getD eta
      match cabolExpectedArgsIsValue? etaView with
      | none => none
      | some false => some (mkConst cabolStateErrorName)
      | some true =>
          match cabolExprListToArray? values with
          | none => none
          | some oldValues =>
              match cabolFinalPairDataProjection? b values etaView value with
              | some projected => some (cabolMkStateReturn stack projected)
              | none =>
                  let newValues := value :: oldValues.toList
                  if cabolHasHead etaView cabolExpectedBuiltinArgsOneName then
                    cabolEvalBuiltinState? semantics stack b (cabolMkCekValueList newValues)
                  else
                    match cabolExpectedArgsTail? etaView with
                    | some etaTail =>
                        some (cabolMkStateReturn stack
                          (cabolMkVBuiltin b (cabolMkCekValueList newValues) etaTail))
                    | none => none

private partial def cabolKnownCekStep? (semantics state : Expr) : Option Expr :=
  if cabolHasHead state cabolStateEvalName then
    match state.getAppArgs[0]?, state.getAppArgs[1]?, state.getAppArgs[2]? with
    | some stack, some env, some term =>
        if cabolHasHead term cabolTermErrorName then
          some (mkConst cabolStateErrorName)
        else if cabolHasHead term cabolTermVarName then
          match term.getAppArgs[0]? with
          | some name =>
              match cabolLookupVar? env name with
              | some value => some (cabolMkStateReturn stack value)
              | none => some (mkConst cabolStateErrorName)
          | none => none
        else if cabolHasHead term cabolTermConstTermName then
          match term.getAppArgs[0]? with
          | some c => some (cabolMkStateReturn stack (cabolMkVCon c))
          | none => none
        else if cabolHasHead term cabolTermLamName then
          match term.getAppArgs[0]?, term.getAppArgs[1]? with
          | some name, some body => some (cabolMkStateReturn stack (cabolMkVLam name body env))
          | _, _ => none
        else if cabolHasHead term cabolTermDelayName then
          match term.getAppArgs[0]? with
          | some body => some (cabolMkStateReturn stack (cabolMkVDelay body env))
          | none => none
        else if cabolHasHead term cabolTermForceName then
          match term.getAppArgs[0]? with
          | some body =>
              some (cabolMkStateEval
                (cabolMkFrameListCons (mkConst cabolFrameForceFrameName) stack)
                env body)
          | none => none
        else
          match cabolEvalKnownTermValue? env term with
          | some value => some (cabolMkStateReturn stack value)
          | none =>
              if cabolHasHead term cabolTermApplyName then
                match term.getAppArgs[0]?, term.getAppArgs[1]? with
                | some fnTerm, some argTerm =>
                    some (cabolMkStateEval
                      (cabolMkFrameListCons (cabolMkLeftApplicationToTermFrame argTerm env) stack)
                      env fnTerm)
                | _, _ => none
              else if cabolHasHead term cabolTermBuiltinName then
                match term.getAppArgs[0]? with
                | some b =>
                    some (cabolMkStateReturn stack
                      (cabolMkVBuiltin b (cabolMkCekValueList []) (cabolMkExpectedArgs b)))
                | none => none
              else
                none
    | _, _, _ => none
  else if cabolHasHead state cabolStateReturnName then
    match state.getAppArgs[0]?, state.getAppArgs[1]? with
    | some stack, some value =>
        if cabolHasHead stack ``List.nil then
          some (cabolMkStateHalt value)
        else
          match cabolExprListCons? stack with
          | none => none
          | some (frame, rest) =>
              if cabolHasHead frame cabolFrameLeftApplicationToTermName then
                match frame.getAppArgs[0]?, frame.getAppArgs[1]? with
                | some term, some env =>
                    some (cabolMkStateEval
                      (cabolMkFrameListCons (cabolMkRightApplicationFrame value) rest)
                      env term)
                | _, _ => none
              else if cabolHasHead frame cabolFrameRightApplicationOfValueName then
                match frame.getAppArgs[0]? with
                | some fn =>
                    match cabolVLam? fn with
                    | some (name, body, env) =>
                        some (cabolMkStateEval rest (cabolMkEnvCons env name value) body)
                    | none => cabolApplyBuiltinState? semantics rest fn value
                | none => none
              else if cabolHasHead frame cabolFrameLeftApplicationToValueName then
                match frame.getAppArgs[0]? with
                | some argValue =>
                    match cabolVLam? value with
                    | some (name, body, env) =>
                        some (cabolMkStateEval rest (cabolMkEnvCons env name argValue) body)
                    | none => cabolApplyBuiltinState? semantics rest value argValue
                | none => none
              else if cabolHasHead frame cabolFrameForceFrameName then
                if cabolHasHead value cabolCekValueVDelayName then
                  match value.getAppArgs[0]?, value.getAppArgs[1]? with
                  | some term, some env => some (cabolMkStateEval rest env term)
                  | _, _ => none
                else
                  match cabolVBuiltin? value with
                  | some (b, values, eta) =>
                      match cabolExpectedArgsIsValue? eta with
                      | none => none
                      | some true => some (mkConst cabolStateErrorName)
                      | some false =>
                          if cabolHasHead eta cabolExpectedBuiltinArgsOneName then
                            cabolEvalBuiltinState? semantics rest b values
                          else
                            match cabolExpectedArgsTail? eta with
                            | some etaTail =>
                                some (cabolMkStateReturn rest
                                  (cabolMkVBuiltin b values etaTail))
                            | none => none
                  | none => none
              else if cabolHasHead frame cabolFrameCaseScrutineeName then
                match frame.getAppArgs[0]?, frame.getAppArgs[1]?, cabolConstBoolOfValue? value with
                | some branches, some env, some cond =>
                    match cabolCaseScrutineeBoolBranch? branches cond with
                    | some branch => some (cabolMkStateEval rest env branch)
                    | none => none
                | _, _, _ => none
              else
                none
    | _, _ => none
  else
    none

partial def cabolReduceStepApp? (f : Expr) (args : Array Expr) : Option Expr :=
  if cabolHasHead f cabolStepName && args.size == 2 then
    match args[0]?, args[1]? with
    | some semantics, some state => cabolKnownCekStep? semantics state
    | _, _ => none
  else
    none

private partial def cabolStepMatchBranch? (args : Array Expr) (branch : Nat) : Option Expr :=
  args[branch + 1]?

partial def cabolReduceStepMatchApp? (f : Expr) (args : Array Expr) : Option Expr :=
  if !(cabolHasHead f cabolStepMatch3Name && args.size == 40) then
    none
  else
    match args[1]? with
    | some state =>
        if cabolHasHead state cabolStateReturnName then
          match state.getAppArgs[0]?, state.getAppArgs[1]? with
          | some stack, some value =>
              if cabolHasHead stack ``List.nil then
                match cabolStepMatchBranch? args 12 with
                | some h => some (mkApp h value)
                | none => none
              else
                match cabolExprListCons? stack with
                | none => none
                | some (frame, rest) =>
                    if cabolHasHead frame cabolFrameLeftApplicationToTermName then
                      match frame.getAppArgs[0]?, frame.getAppArgs[1]?,
                            cabolStepMatchBranch? args 13 with
                      | some term, some env, some h =>
                          some (mkAppN h #[term, env, rest, value])
                      | _, _, _ => none
                    else if cabolHasHead frame cabolFrameRightApplicationOfValueName then
                      match frame.getAppArgs[0]? with
                      | some fn =>
                          match cabolVLam? fn, cabolVBuiltin? fn with
                          | some (name, body, env), _ =>
                              match cabolStepMatchBranch? args 14 with
                              | some h => some (mkAppN h #[name, body, env, rest, value])
                              | none => none
                          | none, some (b, values, eta) =>
                              if cabolHasHead eta cabolExpectedBuiltinArgsMoreName then
                                match eta.getAppArgs[0]?, eta.getAppArgs[1]?,
                                      cabolStepMatchBranch? args 16 with
                                | some arg, some etaTail, some h =>
                                    some (mkAppN h #[b, values, arg, etaTail, rest, value])
                                | _, _, _ => none
                              else if cabolHasHead eta cabolExpectedBuiltinArgsOneName then
                                match eta.getAppArgs[0]?, cabolStepMatchBranch? args 18 with
                                | some arg, some h =>
                                    some (mkAppN h #[b, values, arg, rest, value])
                                | _, _ => none
                              else
                                none
                          | none, none => none
                      | none => none
                    else if cabolHasHead frame cabolFrameLeftApplicationToValueName then
                      match frame.getAppArgs[0]? with
                      | some argValue =>
                          match cabolVLam? value, cabolVBuiltin? value with
                          | some (name, body, env), _ =>
                              match cabolStepMatchBranch? args 15 with
                              | some h => some (mkAppN h #[argValue, rest, name, body, env])
                              | none => none
                          | none, some (b, values, eta) =>
                              if cabolHasHead eta cabolExpectedBuiltinArgsMoreName then
                                match eta.getAppArgs[0]?, eta.getAppArgs[1]?,
                                      cabolStepMatchBranch? args 17 with
                                | some arg, some etaTail, some h =>
                                    some (mkAppN h #[argValue, rest, b, values, arg, etaTail])
                                | _, _, _ => none
                              else if cabolHasHead eta cabolExpectedBuiltinArgsOneName then
                                match eta.getAppArgs[0]?, cabolStepMatchBranch? args 19 with
                                | some arg, some h =>
                                    some (mkAppN h #[argValue, rest, b, values, arg])
                                | _, _ => none
                              else
                                none
                          | none, none => none
                      | none => none
                    else if cabolHasHead frame cabolFrameForceFrameName then
                      if cabolHasHead value cabolCekValueVDelayName then
                        match value.getAppArgs[0]?, value.getAppArgs[1]?,
                              cabolStepMatchBranch? args 20 with
                        | some term, some env, some h =>
                            some (mkAppN h #[rest, term, env])
                        | _, _, _ => none
                      else
                        match cabolVBuiltin? value with
                        | some (b, values, eta) =>
                            if cabolHasHead eta cabolExpectedBuiltinArgsMoreName then
                              match eta.getAppArgs[0]?, eta.getAppArgs[1]?,
                                    cabolStepMatchBranch? args 21 with
                              | some arg, some etaTail, some h =>
                                  some (mkAppN h #[rest, b, values, arg, etaTail])
                              | _, _, _ => none
                            else if cabolHasHead eta cabolExpectedBuiltinArgsOneName then
                              match eta.getAppArgs[0]?, cabolStepMatchBranch? args 22 with
                              | some arg, some h =>
                                  some (mkAppN h #[rest, b, values, arg])
                              | _, _ => none
                            else
                              none
                        | none => none
                    else
                      none
          | _, _ => none
        else
          none
    | none => none

private partial def cabolObservedBuiltinEtaTarget? (b : Expr) : Bool :=
  cabolHasHead b cabolBuiltinFunMapDataName ||
  cabolHasHead b cabolBuiltinFunListDataName ||
  cabolHasHead b cabolBuiltinFunIDataName ||
  cabolHasHead b cabolBuiltinFunBDataName ||
  cabolHasHead b cabolBuiltinFunMkConsName ||
  cabolHasHead b cabolBuiltinFunConstrDataName ||
  cabolHasHead b cabolBuiltinFunMkNilDataName ||
  cabolHasHead b cabolBuiltinFunUnIDataName ||
  cabolHasHead b cabolBuiltinFunUnMapDataName ||
  cabolHasHead b cabolBuiltinFunUnConstrDataName ||
  cabolHasHead b cabolBuiltinFunUnListDataName ||
  cabolHasHead b cabolBuiltinFunEqualsDataName ||
  cabolHasHead b cabolBuiltinFunAddIntegerName ||
  cabolHasHead b cabolBuiltinFunSubtractIntegerName ||
  cabolHasHead b cabolBuiltinFunEqualsIntegerName ||
  cabolHasHead b cabolBuiltinFunLessThanIntegerName ||
  cabolHasHead b cabolBuiltinFunLessThanEqualsIntegerName

private partial def cabolWhnfObservedBuiltinEta? (value : Expr) : TranslateEnvT (Option Expr) := do
  match cabolVBuiltin? value with
  | none => return none
  | some (b, values, eta) =>
      if !cabolObservedBuiltinEtaTarget? b then
        return none
      else
        let eta' ← whnf eta
        if exprEq eta' eta then
          return none
        else
          return some (cabolMkVBuiltin b values eta')

private partial def cabolWhnfDispatchValue (value : Expr) : TranslateEnvT Expr := do
  let value' ← whnf value
  match ← cabolWhnfObservedBuiltinEta? value' with
  | some value'' => return value''
  | none => return value'

private partial def cabolWhnfCekFrameDispatch (frame : Expr) : TranslateEnvT Expr := do
  let frame' ← whnf frame
  if cabolHasHead frame' cabolFrameRightApplicationOfValueName then
    match frame'.getAppArgs[0]? with
    | some fn =>
        let fn' ← cabolWhnfDispatchValue fn
        return cabolMkRightApplicationFrame fn'
    | none => return frame'
  else if cabolHasHead frame' cabolFrameLeftApplicationToValueName then
    match frame'.getAppArgs[0]? with
    | some argValue =>
        let argValue' ← cabolWhnfDispatchValue argValue
        return cabolMkLeftApplicationToValueFrame argValue'
    | none => return frame'
  else
    return frame'

partial def cabolWhnfReturnDispatchState? (state : Expr) : TranslateEnvT (Option Expr) := do
  let state' ← whnf state
  if cabolHasHead state' cabolStateReturnName then
    match state'.getAppArgs[0]?, state'.getAppArgs[1]? with
    | some stack, some value =>
        let stack' ← whnf stack
        let value' ← cabolWhnfDispatchValue value
        let stackNorm ←
          if cabolHasHead stack' ``List.nil then
            pure stack'
          else
            match cabolExprListCons? stack' with
            | none => pure stack'
            | some (frame, rest) =>
                let frameNorm ← cabolWhnfCekFrameDispatch frame
                pure (cabolMkFrameListCons frameNorm rest)
        let stateNorm ←
          match ← cabolReduceBank08TxInInfoCredentialReturn? stackNorm value' with
          | some (stack'', value'') =>
              pure (cabolMkStateReturn stack'' value'')
          | none =>
              let valueNorm ←
                match ← cabolNormalizeCekDataListValueForStack? stackNorm value' with
                | some value'' => pure value''
                | none => pure value'
              pure (cabolMkStateReturn stackNorm valueNorm)
        if exprEq stateNorm state then
          return none
        else
          return some stateNorm
    | _, _ =>
        if exprEq state' state then return none else return some state'
  else if exprEq state' state then
    return none
  else
    return some state'

partial def cabolReduceStepMatchAppWhnf?
    (f : Expr) (args : Array Expr) : TranslateEnvT (Option Expr) := do
  if let some reduced := cabolReduceStepMatchApp? f args then
    return some reduced
  else if cabolHasHead f cabolStepMatch3Name && args.size == 40 then
    match args[1]? with
    | some state =>
        match ← cabolWhnfReturnDispatchState? state with
        | some state' => return cabolReduceStepMatchApp? f (args.set! 1 state')
        | none => return none
    | none => return none
  else
    return none

private partial def cabolNestedKnownStep? (semantics state : Expr) : Option Expr :=
  let (f, args) := getAppFnWithArgs state
  if args.size == 2 && exprEq args[0]! semantics then
    cabolReduceStepApp? f args
  else
    none

partial def cabolReduceRunStepsMatchApp? (f : Expr) (args : Array Expr) : Option Expr :=
  if !(cabolHasHead f cabolRunStepsMatch1Name && args.size == 7) then
    none
  else
    match args[1]?, args[2]? with
    | some fuel, some state =>
        if cabolHasHead state cabolStateHaltName then
          match state.getAppArgs[0]?, args[3]? with
          | some value, some h => some (headBeta' (mkApp2 h fuel value))
          | _, _ => none
        else if cabolHasHead state cabolStateErrorName then
          match args[4]? with
          | some h => some (headBeta' (mkApp h fuel))
          | none => none
        else
          match cabolNatLit? fuel with
          | some 0 =>
              match args[5]? with
              | some h => some (headBeta' (mkApp h state))
              | none => none
          | some (Nat.succ pred) =>
              match args[6]? with
              | some h => some (headBeta' (mkApp2 h (mkNatLit pred) state))
              | none => none
          | none => none
    | _, _ => none

private partial def cabolRunStepsMotiveReturnsState? (motive : Expr) : Bool :=
  match motive with
  | Expr.lam _ _ body _ => cabolRunStepsMotiveReturnsState? body
  | Expr.mdata _ body => cabolRunStepsMotiveReturnsState? body
  | body => exprEq body cabolStateType

partial def cabolReduceRunStepsMatchIfThenElseState? (f : Expr) (args : Array Expr) : Option Expr :=
  if !(cabolHasHead f cabolRunStepsMatch1Name && args.size == 7) then
    none
  else
    match args[0]?, args[2]? with
    | some motive, some state =>
        if !cabolRunStepsMotiveReturnsState? motive then
          none
        else if cabolHasHead state cabolBoolIfThenElseName then
          match state.getAppArgs[1]?, state.getAppArgs[2]?, state.getAppArgs[3]? with
          | some cond, some thenState, some elseState =>
              some (cabolMkBoolIfThenElseState cond
                (mkAppN f (args.set! 2 thenState))
                (mkAppN f (args.set! 2 elseState)))
          | _, _, _ => none
        else
          none
    | _, _ => none

partial def cabolReduceRunStepsStateHeadApp? (state : Expr) : Option Expr :=
  let (stateFn, stateArgs) := getAppFnWithArgs state
  match cabolReduceIfBoundOtherwiseErrorApp? stateFn stateArgs with
  | some reduced => some reduced
  | none =>
      match cabolReduceCekArgGuardApp? stateFn stateArgs with
      | some reduced => some reduced
      | none => cabolReduceOptionCasesOnApp? stateFn stateArgs

partial def cabolReduceRunStepsMatchAppWhnf?
    (f : Expr) (args : Array Expr) : TranslateEnvT (Option Expr) := do
  if let some reduced := cabolReduceRunStepsMatchApp? f args then
    return some reduced
  else if let some reduced := cabolReduceRunStepsMatchIfThenElseState? f args then
    return some reduced
  else if cabolHasHead f cabolRunStepsMatch1Name && args.size == 7 then
    match args[1]?, args[2]? with
    | some fuel, some state =>
        match cabolReduceRunStepsStateHeadApp? state with
        | some state' =>
            let args' := args.set! 2 state'
            match cabolReduceRunStepsMatchApp? f args' with
            | some reduced => return some reduced
            | none =>
                match cabolReduceRunStepsMatchIfThenElseState? f args' with
                | some reduced => return some reduced
                | none => return some (mkAppN f args')
        | none =>
            let fuel' ← whnf fuel
            let state' ← whnf state
            if exprEq fuel' fuel && exprEq state' state then
              return none
            else
              let args' := (args.set! 1 fuel').set! 2 state'
              match cabolReduceRunStepsMatchApp? f args' with
              | some reduced => return some reduced
              | none => return cabolReduceRunStepsMatchIfThenElseState? f args'
    | _, _ => return none
  else
    return none

private partial def cabolReduceRunStepsAppOnce? (f : Expr) (args : Array Expr) : Option Expr :=
  if !(cabolHasHead f cabolRunStepsName && args.size == 3) then
    none
  else
    match args[0]?, args[1]?, args[2]? with
    | some semantics, some state, some fuel =>
        if cabolHasHead state cabolBoolIfThenElseName then
          match state.getAppArgs[1]?, state.getAppArgs[2]?, state.getAppArgs[3]? with
          | some cond, some thenState, some elseState =>
              some (cabolMkBoolIfThenElseState cond
                (cabolMkRunSteps semantics thenState fuel)
                (cabolMkRunSteps semantics elseState fuel))
          | _, _, _ => none
        else if cabolHasHead state cabolStateHaltName ||
           cabolHasHead state cabolStateErrorName then
          some state
        else
          match cabolReduceRunStepsStateHeadApp? state with
          | some state' => some (cabolMkRunSteps semantics state' fuel)
          | none =>
              match cabolNatLit? fuel with
              | some 0 => some (mkConst cabolStateErrorName)
              | some (Nat.succ pred) =>
                  match cabolNestedKnownStep? semantics state with
                  | some stepped => some (cabolMkRunSteps semantics stepped fuel)
                  | none =>
                      match cabolKnownCekStep? semantics state with
                      | some stepped => some (cabolMkRunSteps semantics stepped (mkNatLit pred))
                      | none => none
              | none =>
                  match cabolNestedKnownStep? semantics state with
                  | some stepped => some (cabolMkRunSteps semantics stepped fuel)
                  | none => none
    | _, _, _ => none

private partial def cabolRunStepsReducerLimit : Nat := 24

private partial def cabolReduceRunStepsExprBounded?
    (remaining : Nat) (expr : Expr) : Option Expr :=
  match remaining with
  | 0 => none
  | Nat.succ remaining' =>
      let (f, args) := getAppFnWithArgs expr
      match cabolReduceRunStepsAppOnce? f args with
      | none => none
      | some reduced =>
          if exprEq reduced expr then
            none
          else
            match cabolReduceRunStepsExprBounded? remaining' reduced with
            | some reduced' => some reduced'
            | none => some reduced

partial def cabolReduceRunStepsApp? (f : Expr) (args : Array Expr) : Option Expr :=
  if cabolHasHead f cabolRunStepsName && args.size == 3 then
    cabolReduceRunStepsExprBounded? cabolRunStepsReducerLimit (mkAppN f args)
  else
    none

partial def cabolReduceRunStepsReturnWhnfApp?
    (f : Expr) (args : Array Expr) : TranslateEnvT (Option Expr) := do
  if cabolHasHead f cabolRunStepsName && args.size == 3 then
    match args[0]?, args[1]?, args[2]? with
    | some semantics, some state, some fuel =>
        if cabolHasHead state cabolStateReturnName then
          match state.getAppArgs[0]?, state.getAppArgs[1]? with
          | some stack, some value =>
              match ← cabolReduceBank08TxInInfoCredentialReturn? stack value with
              | some (rest, value') =>
                  return some (cabolMkRunSteps semantics
                    (cabolMkStateReturn rest value') fuel)
              | none =>
                  if cabolStackConsumesConstructorData? stack then
                    match ← cabolNormalizeCekDataValue? value with
                    | some value' =>
                        return some (cabolMkRunSteps semantics
                          (cabolMkStateReturn stack value') fuel)
                    | none => return none
                  else
                    match ← cabolNormalizeCekDataListValueForStack? stack value with
                    | some value' =>
                        return some (cabolMkRunSteps semantics
                          (cabolMkStateReturn stack value') fuel)
                    | none => return none
          | _, _ => return none
        else
          return none
    | _, _, _ => return none
  else
    return none

private partial def cabolEvalTermSuccess
    (eqs : EqualityMap) (remaining stack env term : Expr) : Expr :=
  if cabolHasHead term cabolTermErrorName then
    mkConst ``False
  else if cabolHasHead term cabolTermVarName then
    match term.getAppArgs[0]? with
    | some name =>
        match cabolLookupVar? env name with
        | some value => cabolContinueValueSuccess eqs remaining stack value
        | none => mkConst ``False
    | none => cabolSuccessExpr eqs (cabolMkStateEval stack env term)
  else if cabolHasHead term cabolTermLamName then
    match term.getAppArgs[0]?, term.getAppArgs[1]? with
    | some name, some body =>
        cabolContinueValueSuccess eqs remaining stack (cabolMkVLam name body env)
    | _, _ => cabolSuccessExpr eqs (cabolMkStateEval stack env term)
  else if cabolHasHead term cabolTermDelayName then
    match term.getAppArgs[0]? with
    | some body => cabolContinueValueSuccess eqs remaining stack (cabolMkVDelay body env)
    | none => cabolSuccessExpr eqs (cabolMkStateEval stack env term)
  else if cabolHasHead term cabolTermForceName then
    match term.getAppArgs[0]? with
    | some body =>
        let nextStack := cabolMkFrameListCons (mkConst cabolFrameForceFrameName) stack
        cabolEvalTermSuccess eqs remaining nextStack env body
    | none => cabolSuccessExpr eqs (cabolMkStateEval stack env term)
  else
    match cabolEvalKnownTermValueWithEqualityMap? eqs env term with
    | some value => cabolContinueValueSuccess eqs remaining stack value
    | none =>
        if cabolHasHead term cabolTermApplyName then
          match term.getAppArgs[0]?, term.getAppArgs[1]? with
          | some fnTerm, some argTerm =>
              let nextStack :=
                cabolMkFrameListCons (cabolMkLeftApplicationToTermFrame argTerm env) stack
              cabolEvalTermSuccess eqs remaining nextStack env fnTerm
          | _, _ => cabolSuccessExpr eqs (cabolMkStateEval stack env term)
        else if cabolHasHead term cabolTermConstTermName then
          match term.getAppArgs[0]? with
          | some c => cabolContinueValueSuccess eqs remaining stack (cabolMkVCon c)
          | none => cabolSuccessExpr eqs (cabolMkStateEval stack env term)
        else if cabolHasHead term cabolTermBuiltinName then
          match term.getAppArgs[0]? with
          | some b =>
              cabolContinueValueSuccess eqs remaining stack
                (cabolMkVBuiltin b (cabolMkCekValueList []) (cabolMkExpectedArgs b))
          | none => cabolSuccessExpr eqs (cabolMkStateEval stack env term)
        else
          cabolSuccessExpr eqs (cabolMkStateEval stack env term)

private partial def cabolApplyBuiltinSuccess?
    (eqs : EqualityMap) (remaining stack fn value : Expr) : Option Expr :=
  match cabolVBuiltin? fn with
  | none => none
  | some (b, values, eta) =>
      let etaView := (cabolExpandExpectedArgs? eta).getD eta
      if !cabolExpectedArgsNeedsValue? etaView then
        none
      else
        match cabolExprListToArray? values with
        | none => none
        | some oldValues =>
            match cabolFinalPairDataProjection? b values etaView value with
            | some projected =>
                some (cabolContinueValueSuccess eqs remaining stack projected)
            | none =>
                let newValues := value :: oldValues.toList
                if cabolHasHead etaView cabolExpectedBuiltinArgsOneName then
                  cabolEvalBuiltinSuccess? eqs remaining stack b newValues
                else
                  match cabolExpectedArgsTail? etaView with
                  | some etaTail =>
                      some (cabolContinueValueSuccess eqs remaining stack
                        (cabolMkVBuiltin b (cabolMkCekValueList newValues) etaTail))
                  | none => none

private partial def cabolContinueValueSuccess?
    (eqs : EqualityMap) (remaining stack value : Expr) : Option Expr :=
  if cabolHasHead stack ``List.nil then
    some (mkConst ``True)
  else
    match cabolExprListCons? stack with
    | none => none
    | some (frame, rest) =>
        if cabolHasHead frame cabolFrameForceFrameName then
          if cabolHasHead value cabolCekValueVDelayName then
            match value.getAppArgs[0]?, value.getAppArgs[1]? with
            | some term, some env => some (cabolEvalTermSuccess eqs remaining rest env term)
            | _, _ => none
          else
            match cabolVBuiltin? value with
            | some (b, values, eta) =>
                if cabolExpectedArgsNeedsQuote? eta then
                  match cabolExpectedArgsTail? eta with
                  | some etaTail =>
                      some (cabolContinueValueSuccess eqs remaining rest
                        (cabolMkVBuiltin b values etaTail))
                  | none => none
                else
                  some (mkConst ``False)
            | none => some (mkConst ``False)
        else if cabolHasHead frame cabolFrameLeftApplicationToTermName then
          match frame.getAppArgs[0]?, frame.getAppArgs[1]? with
          | some term, some env =>
              let nextStack :=
                cabolMkFrameListCons (cabolMkRightApplicationFrame value) rest
              some (cabolEvalTermSuccess eqs remaining nextStack env term)
          | _, _ => none
        else if cabolHasHead frame cabolFrameRightApplicationOfValueName then
          match frame.getAppArgs[0]? with
          | some fn =>
              match cabolVLam? fn with
              | some (name, body, env) =>
                  some (cabolEvalTermSuccess eqs remaining rest (cabolMkEnvCons env name value) body)
              | none =>
                  cabolApplyBuiltinSuccess? eqs remaining rest fn value
          | none => none
        else if cabolHasHead frame cabolFrameLeftApplicationToValueName then
          match frame.getAppArgs[0]? with
          | some argValue =>
              match cabolVLam? value with
              | some (name, body, env) =>
                  some (cabolEvalTermSuccess eqs remaining rest (cabolMkEnvCons env name argValue) body)
              | none =>
                  cabolApplyBuiltinSuccess? eqs remaining rest value argValue
          | none => none
        else if cabolHasHead frame cabolFrameCaseScrutineeName then
          match frame.getAppArgs[0]?, frame.getAppArgs[1]?, cabolConstBoolOfValue? value with
          | some branches, some env, some cond =>
              match cabolCaseScrutineeBoolBranch? branches cond with
              | some branch => some (cabolEvalTermSuccess eqs remaining rest env branch)
              | none => none
          | _, _, _ => none
        else
          none

private partial def cabolContinueValueSuccessWhnf?
    (eqs : EqualityMap) (remaining stack value : Expr) : TranslateEnvT (Option Expr) := do
  match cabolContinueValueSuccess? eqs remaining stack value with
  | some e => return some e
  | none =>
      let stack' ← whnf stack
      let value' ← cabolWhnfDispatchValue value
      let stack'' ←
        if cabolHasHead stack' ``List.nil then
          pure stack'
        else
          match cabolExprListCons? stack' with
          | none => pure stack'
          | some (frame, rest) =>
              let frame' ← cabolWhnfCekFrameDispatch frame
              pure (cabolMkFrameListCons frame' rest)
      let value'' ←
        match ← cabolNormalizeCekDataListValueForStack? stack'' value' with
        | some value'' => pure value''
        | none => pure value'
      if exprEq stack'' stack && exprEq value'' value then
        return none
      else
        return cabolContinueValueSuccess? eqs remaining stack'' value''

private partial def cabolContinueValueSuccess
    (eqs : EqualityMap) (remaining stack value : Expr) : Expr :=
  match cabolContinueValueSuccess? eqs remaining stack value with
  | some e => e
  | none => cabolMkIsSuccessful (cabolMkContinueValueState remaining stack value)

private partial def cabolBoundedValueOfAssetNullListSuccess?
    (eqs : EqualityMap) (remaining stack xs : Expr) : Option Expr :=
  match cabolIfThenElseDelayStack? stack with
  | some (zeroTerm, falseTerm, falseEnv, rest) =>
      match cabolTermConstInteger? zeroTerm with
      | some _ =>
          match cabolBoundedValueOfAssetElse? falseTerm falseEnv xs with
          | some (_, _, amount) =>
              let amount := cabolRewriteWithEqualityMap eqs amount
              some (cabolContinueValueSuccess eqs remaining rest
                (cabolMkVCon (cabolMkConstInteger amount)))
          | none =>
              match cabolSymbolicAdaValueOfAssetElse? falseTerm falseEnv xs with
              | some amount =>
                  let amount := cabolRewriteWithEqualityMap eqs amount
                  some (cabolContinueValueSuccess eqs remaining rest
                    (cabolMkVCon (cabolMkConstInteger amount)))
              | none => none
      | none => none
  | none => none

private partial def cabolResidualListCasesSuccess
    (eqs : EqualityMap) (elem xs nilCase consBody : Expr) : Expr :=
  if cabolHasHead xs ``List.nil then
    nilCase
  else if cabolHasHead xs ``List.cons then
    match xs.getAppArgs[1]?, xs.getAppArgs[2]? with
    | some head, some tail =>
        let body := (consBody.instantiate1 tail).instantiate1 head
        cabolSuccessExpr eqs body
    | _, _ => nilCase
  else
    let listType := cabolListType elem
    let motive := cabolPropMotive listType
    let consCase :=
      mkLambda `head BinderInfo.default elem
        (mkLambda `tail BinderInfo.default listType
          (cabolSuccessExpr eqs consBody))
    mkAppN (mkConst ``List.casesOn [levelOne, levelZero])
      #[elem, motive, xs, nilCase, consCase]

private partial def cabolResidualListCasesProp
    (_eqs : EqualityMap) (elem xs nilCase consProp : Expr) : Expr :=
  if cabolHasHead xs ``List.nil then
    nilCase
  else if cabolHasHead xs ``List.cons then
    match xs.getAppArgs[1]?, xs.getAppArgs[2]? with
    | some head, some tail =>
        (consProp.instantiate1 tail).instantiate1 head
    | _, _ => nilCase
  else
    let listType := cabolListType elem
    let motive := cabolPropMotive listType
    let consCase :=
      mkLambda `head BinderInfo.default elem
        (mkLambda `tail BinderInfo.default listType consProp)
    mkAppN (mkConst ``List.casesOn [levelOne, levelZero])
      #[elem, motive, xs, nilCase, consCase]

private partial def cabolRunDataListOpResidualSuccess?
    (eqs : EqualityMap) (remaining stack op xs : Expr) : Option Expr :=
  let xs := (cabolNormalizeKnownSignatoryDataList? xs).getD xs
  match cabolNatLit? op with
  | some 0 =>
      let nilCase := mkConst ``False
      let consBody :=
        cabolMkContinueValueState
          (cabolUnderBinders remaining 2)
          (cabolUnderBinders stack 2)
          (cabolMkVCon (cabolMkConstData (mkBVar 1)))
      some (cabolResidualListCasesSuccess eqs cabolDataType xs nilCase consBody)
  | some 1 =>
      let nilCase := mkConst ``False
      let consBody :=
        cabolMkContinueValueState
          (cabolUnderBinders remaining 2)
          (cabolUnderBinders stack 2)
          (cabolMkVCon (cabolMkConstDataList (mkBVar 0)))
      some (cabolResidualListCasesSuccess eqs cabolDataType xs nilCase consBody)
  | some 2 =>
      let nilCase :=
        cabolContinueValueSuccess eqs remaining stack
          (cabolMkVCon (cabolMkConstBool true))
      let consProp :=
        cabolContinueValueSuccess eqs
          (cabolUnderBinders remaining 2)
          (cabolUnderBinders stack 2)
          (cabolMkVCon (cabolMkConstBool false))
      match cabolKnownMappedDataListEmpty? xs with
      | some true => some nilCase
      | some false =>
          if remaining.hasLooseBVars || stack.hasLooseBVars then
            some (cabolResidualListCasesProp eqs cabolDataType xs nilCase consProp)
          else
            some (cabolContinueValueSuccess eqs remaining stack
              (cabolMkVCon (cabolMkConstBool false)))
      | none =>
          some (cabolResidualListCasesProp eqs cabolDataType xs nilCase consProp)
  | _ => none

private partial def cabolRunPairDataListOpResidualSuccess?
    (eqs : EqualityMap) (remaining stack op xs : Expr) : Option Expr :=
  match cabolNatLit? op with
  | some 0 =>
      let elem := cabolPairType cabolDataType cabolDataType
      let nilCase := mkConst ``False
      let consBody :=
        cabolMkContinueValueState
          (cabolUnderBinders remaining 2)
          (cabolUnderBinders stack 2)
          (cabolMkVCon (cabolMkConstPairData (mkBVar 1)))
      some (cabolResidualListCasesSuccess eqs elem xs nilCase consBody)
  | some 1 =>
      let elem := cabolPairType cabolDataType cabolDataType
      let nilCase := mkConst ``False
      let consBody :=
        cabolMkContinueValueState
          (cabolUnderBinders remaining 2)
          (cabolUnderBinders stack 2)
          (cabolMkVCon (cabolMkConstPairDataList (mkBVar 0)))
      some (cabolResidualListCasesSuccess eqs elem xs nilCase consBody)
  | some 2 =>
      let elem := cabolPairType cabolDataType cabolDataType
      let nilCase :=
        cabolContinueValueSuccess eqs remaining stack
          (cabolMkVCon (cabolMkConstBool true))
      let consProp :=
        cabolContinueValueSuccess eqs
          (cabolUnderBinders remaining 2)
          (cabolUnderBinders stack 2)
          (cabolMkVCon (cabolMkConstBool false))
      match cabolBoundedValueOfAssetNullListSuccess? eqs remaining stack xs with
      | some reduced => some reduced
      | none =>
          match cabolKnownMappedPairDataListEmpty? xs with
          | some true => some nilCase
          | some false =>
              if remaining.hasLooseBVars || stack.hasLooseBVars then
                some (cabolResidualListCasesProp eqs elem xs nilCase consProp)
              else
                some (cabolContinueValueSuccess eqs remaining stack
                  (cabolMkVCon (cabolMkConstBool false)))
          | none =>
              some (cabolResidualListCasesProp eqs elem xs nilCase consProp)
  | _ => none

private partial def cabolRunConstListOpResidualSuccess?
    (eqs : EqualityMap) (remaining stack op xs : Expr) : Option Expr :=
  match cabolNatLit? op with
  | some 0 =>
      let nilCase := mkConst ``False
      let consBody :=
        cabolMkContinueValueState
          (cabolUnderBinders remaining 2)
          (cabolUnderBinders stack 2)
          (cabolMkVCon (mkBVar 1))
      some (cabolResidualListCasesSuccess eqs cabolConstType xs nilCase consBody)
  | some 1 =>
      let nilCase := mkConst ``False
      let consBody :=
        cabolMkContinueValueState
          (cabolUnderBinders remaining 2)
          (cabolUnderBinders stack 2)
          (cabolMkVCon (cabolMkConstList (mkBVar 0)))
      some (cabolResidualListCasesSuccess eqs cabolConstType xs nilCase consBody)
  | some 2 =>
      let nilCase :=
        cabolContinueValueSuccess eqs remaining stack
          (cabolMkVCon (cabolMkConstBool true))
      let consProp :=
        cabolContinueValueSuccess eqs
          (cabolUnderBinders remaining 2)
          (cabolUnderBinders stack 2)
          (cabolMkVCon (cabolMkConstBool false))
      some (cabolResidualListCasesProp eqs cabolConstType xs nilCase consProp)
  | _ => none

private partial def cabolRunUnMapDataResidualSuccess?
    (eqs : EqualityMap) (remaining stack d : Expr) : Option Expr :=
  match cabolKnownDataMapPairs? d with
  | some xs =>
      some (cabolContinueValueSuccess eqs remaining stack
        (cabolMkVCon (cabolMkConstPairDataList xs)))
  | none => none

private partial def cabolNormalizeDataListResidualState?
    (state : Expr) : TranslateEnvT (Option Expr) := do
  if !cabolHasHead state cabolRunDataListOpResidualName then
    return none
  else
    match state.getAppArgs[0]?, state.getAppArgs[1]?, state.getAppArgs[2]?, state.getAppArgs[3]? with
    | some remaining, some stack, some op, some xs =>
        match ← cabolReduceKnownTxInfoDataListExpr? xs with
        | some xs' =>
            if exprEq xs' xs then
              return none
            else
              return some (mkAppN (mkConst cabolRunDataListOpResidualName)
                #[remaining, stack, op, xs'])
        | none => return none
    | _, _, _, _ => return none

private partial def cabolSuccessState? (eqs : EqualityMap) (state : Expr) : Option Expr :=
  if cabolHasHead state cabolStateErrorName then
    some (mkConst ``False)
  else if cabolHasHead state cabolStateHaltName then
    some (mkConst ``True)
  else
    let args := state.getAppArgs
    if cabolHasHead state cabolContinueValueName then
      match args[0]?, args[1]?, args[2]? with
      | some remaining, some stack, some value =>
          cabolContinueValueSuccess? eqs remaining stack value
      | _, _, _ => none
    else if cabolHasHead state cabolBoolIfThenElseName then
      match args[1]?, args[2]?, args[3]? with
      | some cond, some thenState, some elseState =>
          some (cabolMkBoolSuccessDite eqs cond thenState elseState)
      | _, _, _ => none
    else if cabolHasHead state cabolStateEvalName then
      match args[2]? with
      | some term =>
          if cabolHasHead term cabolTermErrorName then some (mkConst ``False) else none
      | none => none
    else if cabolHasHead state cabolDataCaseStateName then
      match args[0]?, args[1]?, args[2]?, args[3]?, args[4]?, args[5]? with
      | some d, some onConstr, some onMap, some onList, some onI, some onB =>
          cabolDataCaseSuccess? eqs d onConstr onMap onList onI onB
      | _, _, _, _, _, _ => none
    else if cabolHasHead state cabolDataCaseStateMatchName then
      match args[1]?, args[2]?, args[3]?, args[4]?, args[5]?, args[6]? with
      | some d, some onConstr, some onMap, some onList, some onI, some onB =>
          cabolDataCaseSuccess? eqs d onConstr onMap onList onI onB
      | _, _, _, _, _, _ => none
    else if cabolHasHead state cabolDataCasesOnName then
      match args[0]?, args[1]?, args[2]?, args[3]?, args[4]?, args[5]?, args[6]? with
      | some motive, some d, some onConstr, some onMap, some onList, some onI, some onB =>
          if cabolMotiveReturns? motive cabolStateType then
            cabolDataCaseSuccess? eqs d onConstr onMap onList onI onB
          else
            none
      | _, _, _, _, _, _, _ => none
    else if cabolHasHead state cabolRunDataListOpResidualName then
      match args[0]?, args[1]?, args[2]?, args[3]? with
      | some remaining, some stack, some op, some xs =>
          cabolRunDataListOpResidualSuccess? eqs remaining stack op xs
      | _, _, _, _ => none
    else if cabolHasHead state cabolRunPairDataListOpResidualName then
      match args[0]?, args[1]?, args[2]?, args[3]? with
      | some remaining, some stack, some op, some xs =>
          cabolRunPairDataListOpResidualSuccess? eqs remaining stack op xs
      | _, _, _, _ => none
    else if cabolHasHead state cabolRunConstListOpResidualName then
      match args[0]?, args[1]?, args[2]?, args[3]? with
      | some remaining, some stack, some op, some xs =>
          cabolRunConstListOpResidualSuccess? eqs remaining stack op xs
      | _, _, _, _ => none
    else if cabolHasHead state cabolRunUnMapDataResidualName then
      match args[0]?, args[1]?, args[2]? with
      | some remaining, some stack, some d =>
          cabolRunUnMapDataResidualSuccess? eqs remaining stack d
      | _, _, _ => none
    else if cabolHasHead state cabolDataListCaseStateName ||
            cabolHasHead state cabolPairDataListCaseStateName ||
            cabolHasHead state cabolConstListCaseStateName then
      match args[0]?, args[1]?, args[2]? with
      | some xs, some onCons, some onNil =>
          if cabolHasHead state cabolPairDataListCaseStateName then
            cabolListCaseSuccess? eqs
              (cabolPairType cabolDataType cabolDataType) xs onCons onNil
          else if cabolHasHead state cabolConstListCaseStateName then
            cabolListCaseSuccess? eqs cabolConstType xs onCons onNil
          else
            cabolListCaseSuccess? eqs cabolDataType xs onCons onNil
      | _, _, _ => none
    else if cabolHasHead state cabolDataListCaseStateMatchName ||
            cabolHasHead state cabolPairDataListCaseStateMatchName ||
            cabolHasHead state cabolConstListCaseStateMatchName then
      match args[1]?, args[2]?, args[3]? with
      | some xs, some onCons, some onNilThunk =>
          if cabolHasHead state cabolPairDataListCaseStateMatchName then
            cabolListMatcherSuccess? eqs
              (cabolPairType cabolDataType cabolDataType) xs onCons onNilThunk
          else if cabolHasHead state cabolConstListCaseStateMatchName then
            cabolListMatcherSuccess? eqs cabolConstType xs onCons onNilThunk
          else
            cabolListMatcherSuccess? eqs cabolDataType xs onCons onNilThunk
      | _, _, _ => none
    else if cabolHasHead state ``List.casesOn then
      match args[0]?, args[1]?, args[2]?, args[4]?, args[3]? with
      | some elem, some motive, some xs, some onCons, some onNil =>
          if cabolMotiveReturns? motive cabolStateType then
            cabolListCaseSuccess? eqs elem xs onCons onNil
          else
            none
      | _, _, _, _, _ => none
    else
      none
end

def cabolOptimizeSuccessState?
    (f : Expr) (args : Array Expr) : TranslateEnvT (Option Expr) := do
  if (cabolHasHead f cabolIsSuccessfulName ||
      cabolHasHead f cabolIsHaltStateName) && args.size == 1 then
    let eqs := (← get).optEnv.hypothesisContext.equalityMap
    let state := (← rewriteUsingEqualityMap? args[0]!).getD args[0]!
    let state ←
      match ← cabolNormalizeDataListResidualState? state with
      | some state' =>
          setRestart
          pure state'
      | none => pure state
    if let some e := cabolSuccessState? eqs state then
      unless cabolHasHead e ``True || cabolHasHead e ``False do
        setRestart
      return some e
    else
      let continued ←
        if cabolHasHead state cabolContinueValueName then
          match state.getAppArgs[0]?, state.getAppArgs[1]?, state.getAppArgs[2]? with
          | some remaining, some stack, some value =>
              cabolContinueValueSuccessWhnf? eqs remaining stack value
          | _, _, _ => pure none
        else
          pure none
      match continued with
      | some e =>
          unless cabolHasHead e ``True || cabolHasHead e ``False do
            setRestart
          return some e
      | none =>
          let (stateFn, stateArgs) := getAppFnWithArgs state
          let optionReturnState ←
            if cabolHasHead stateFn cabolRunStepsName && stateArgs.size == 3 then
              match stateArgs[0]?, stateArgs[1]?, stateArgs[2]? with
              | some semantics, some innerState, some fuel =>
                  match ← cabolWhnfOptionReturnErrorState? innerState with
                  | some innerState' =>
                      pure (some (cabolMkRunSteps semantics innerState' fuel))
                  | none => pure none
              | _, _, _ => pure none
            else
              pure none
          match optionReturnState with
          | some state' =>
            setRestart
            return some (cabolMkIsSuccessful state')
          | none =>
              if let some state' ← cabolReduceRunStepsMatchAppWhnf? stateFn stateArgs then
                setRestart
                return some (cabolMkIsSuccessful state')
              else if let some state' := cabolReduceRunStepsApp? stateFn stateArgs then
                setRestart
                return some (cabolMkIsSuccessful state')
              else if let some state' ← cabolReduceRunStepsReturnWhnfApp? stateFn stateArgs then
                setRestart
                return some (cabolMkIsSuccessful state')
              else if let some state' ← getUnfoldFunDef? stateFn stateArgs then
                setRestart
                return some (cabolMkIsSuccessful state')
              else
                return none
  else
    return none

"""

opt_app = replace_once(
    opt_app,
    "namespace Blaster.Optimize\n\n",
    "namespace Blaster.Optimize\n\n" + helper,
    opt_app_path,
    "OptimizeApp namespace",
)

post_reduce_helper = r"""private def cabolCaseDiscriminatorIndex? (f : Expr) (args : Array Expr) : Option Nat :=
  if cabolHasHead f ``List.casesOn && args.size == 5 then
    some 2
  else if cabolHasHead f ``List.casesOn && args.size == 3 then
    some 0
  else if (cabolHasHead f cabolDataListCaseStateMatchName ||
           cabolHasHead f cabolPairDataListCaseStateMatchName ||
           cabolHasHead f cabolConstListCaseStateMatchName) && args.size == 4 then
    some 1
  else
    none

def cabolReduceKnownEncodedCaseApp? (f : Expr) (args : Array Expr) : TranslateEnvT (Option Expr) := do
  if cabolHasHead f cabolDataCasesOnName && args.size == 7 then
    match ← cabolKnownToData? args[1]! with
    | some d => return cabolReduceDataCase? d args[2]! args[3]! args[4]! args[5]! args[6]!
    | none => return none
  else if cabolHasHead f cabolDataCaseStateMatchName && args.size == 7 then
    match ← cabolKnownToData? args[1]! with
    | some d => return cabolReduceDataCase? d args[2]! args[3]! args[4]! args[5]! args[6]!
    | none => return none
  else if cabolHasHead f cabolDataCaseStateName && args.size == 6 then
    match ← cabolKnownToData? args[0]! with
    | some d => return cabolReduceDataCase? d args[1]! args[2]! args[3]! args[4]! args[5]!
    | none => return none
  else
    return none

partial def cabolNormalizeProjectionSpine (e : Expr) : TranslateEnvT Expr := do
  match e with
  | Expr.app .. =>
      let (f, args) := getAppFnWithArgs e
      let f ← cabolNormalizeProjectionSpine f
      let args ← args.mapM cabolNormalizeProjectionSpine
      let app := mkAppN f args
      if app.hasLooseBVars then
        return app
      else if let some reduced ← cabolKnownAtomicToData? app then
        cabolNormalizeProjectionSpine reduced
      else if let some reduced ← cabolReduceKnownTxInfoDataListApp? f args then
        cabolNormalizeProjectionSpine reduced
      else if let some reduced ← cabolReduceKnownTxInfoPairDataListApp? f args then
        cabolNormalizeProjectionSpine reduced
      else if let some reduced ← getUnfoldFunDef? f args then
        cabolNormalizeProjectionSpine reduced
      else
        return app
  | Expr.proj n idx s =>
      let s' ← cabolNormalizeProjectionSpine s
      if s'.hasLooseBVars then
        return mkProj n idx s'
      else
        match ← optimizeProjection? n idx s' with
        | some reduced => cabolNormalizeProjectionSpine reduced
        | none => return mkProj n idx s'
  | Expr.mdata d body =>
      return Expr.mdata d (← cabolNormalizeProjectionSpine body)
  | _ => return e

def cabolReduceCaseDiscriminator?
    (f : Expr) (args : Array Expr) : TranslateEnvT (Option Expr) := do
  unless args.any cabolPropMotive? || (cabolHasHead f ``List.casesOn && args.size == 3) do
    return none
  let some discrIdx := cabolCaseDiscriminatorIndex? f args | return none
  let some discr := args[discrIdx]? | return none
  let (discrFn, discrArgs) := getAppFnWithArgs discr
  let discrArgs ← discrArgs.mapM cabolNormalizeProjectionSpine
  let discr := mkAppN discrFn discrArgs
  if discr.hasLooseBVars then
    return none
  if let some reduced ← cabolReduceKnownTxInfoDataListApp? discrFn discrArgs then
    return some (mkAppN f (args.set! discrIdx reduced))
  if let some reduced ← cabolReduceKnownTxInfoPairDataListApp? discrFn discrArgs then
    return some (mkAppN f (args.set! discrIdx reduced))
  if let some reduced ← cabolKnownToData? discr then
    return some (mkAppN f (args.set! discrIdx reduced))
  let reduced? ←
    if let some reduced ← reduceApp? discrFn discrArgs then
      pure (some reduced)
    else if let some mInfo ← isMatcher? discrFn then
      matchReduction? discrFn discrArgs mInfo
    else
      getUnfoldFunDef? discrFn discrArgs
  match reduced? with
  | none => return none
  | some reduced => return some (mkAppN f (args.set! discrIdx reduced))

partial def cabolSimplifyKnownCases (e : Expr) : TranslateEnvT Expr := do
  match e with
  | Expr.app .. =>
      let (f, args) := getAppFnWithArgs e
      let f ← cabolSimplifyKnownCases f
      let args ← args.mapM cabolSimplifyKnownCases
      let app := mkAppN f args
      if let some r ← cabolKnownAtomicToData? app then
        cabolSimplifyKnownCases r
      else if let some r ← cabolReduceKnownTxInfoDataListApp? f args then
        cabolSimplifyKnownCases r
      else if let some r ← cabolReduceKnownTxInfoPairDataListApp? f args then
        cabolSimplifyKnownCases r
      else if let some r := cabolReduceKnownCaseApp? f args then
        cabolSimplifyKnownCases r
      else if let some r ← cabolReduceKnownEncodedCaseApp? f args then
        cabolSimplifyKnownCases r
      else if let some r ← cabolReduceCaseDiscriminator? f args then
        cabolSimplifyKnownCases r
      else
        return mkAppN f args
  | Expr.lam n t b bi =>
      return Expr.lam n (← cabolSimplifyKnownCases t) (← cabolSimplifyKnownCases b) bi
  | Expr.forallE n t b bi =>
      return Expr.forallE n (← cabolSimplifyKnownCases t) (← cabolSimplifyKnownCases b) bi
  | Expr.letE n t v b nondep =>
      let t ← cabolSimplifyKnownCases t
      let v ← cabolSimplifyKnownCases v
      if b.hasLooseBVars then
        return Expr.letE n t v b nondep
      else
        return Expr.letE n t v (← cabolSimplifyKnownCases b) nondep
  | Expr.mdata d b =>
      return Expr.mdata d (← cabolSimplifyKnownCases b)
  | Expr.proj n idx s =>
      let s ← cabolSimplifyKnownCases s
      if s.hasLooseBVars then
        return mkProj n idx s
      else
        match ← optimizeProjection? n idx s with
        | some r => cabolSimplifyKnownCases r
        | none => return mkProj n idx s
  | _ => return e

def cabolOptimizeSuccessStateSimplified?
    (f : Expr) (args : Array Expr) : TranslateEnvT (Option Expr) := do
  match ← cabolOptimizeSuccessState? f args with
  | some e => return some (← cabolSimplifyKnownCases e)
  | none => return none

"""

opt_app = replace_once(
    opt_app,
    """def optimizeAppAux (f : Expr) (args: Array Expr) : TranslateEnvT Expr := do
""",
    post_reduce_helper
    + """def optimizeAppAux (f : Expr) (args: Array Expr) : TranslateEnvT Expr := do
""",
    opt_app_path,
    "OptimizeApp post-reduce helper",
)

opt_app = replace_once(
    opt_app,
    """def optimizeAppAux (f : Expr) (args: Array Expr) : TranslateEnvT Expr := do
  let args ← reorderOperands f args
  if let some e ← optimizePropNot? f args then return e
""",
"""def optimizeAppAux (f : Expr) (args: Array Expr) : TranslateEnvT Expr := do
  let args ← reorderOperands f args
  if let some e ← cabolReducePlutusIntegerBuiltin? f args then return e
  if let some e ← cabolKnownAtomicToData? (mkAppN f args) then return e
  if let some e := cabolReduceCekArgGuardApp? f args then return e
  if let some e := cabolReduceIfBoundOtherwiseErrorApp? f args then return e
  if let some e := cabolReduceListBuiltinFunctionApp? f args then return e
  if let some e := cabolReduceOptionCasesOnApp? f args then return e
  if let some e := cabolReduceEvaluateBuiltinFunctionMatchApp? f args then return e
  if let some e := cabolReduceEvalBuiltinApp? f args then return e
  if let some e ← cabolReduceStepMatchAppWhnf? f args then return e
  if let some e := cabolReduceStepApp? f args then return e
  if let some e ← cabolReduceRunStepsMatchAppWhnf? f args then return e
  if let some e := cabolReduceRunStepsApp? f args then return e
  if let some e ← cabolReduceRunStepsReturnWhnfApp? f args then return e
  if let some e ← cabolReduceKnownTxInfoDataListApp? f args then return e
  if let some e ← cabolReduceKnownTxInfoPairDataListApp? f args then return e
  if let some e := cabolReduceKnownCaseApp? f args then return e
  if let some e ← cabolReduceKnownEncodedCaseApp? f args then return e
  if let some e ← cabolOptimizeSuccessStateSimplified? f args then return e
  if let some e ← optimizePropNot? f args then return e
""",
    opt_app_path,
    "OptimizeApp optimizeAppAux",
)

basic_init_original = """             -- check if f is a lambda term
             if f.isLambda then
"""
basic_init_new = """             -- check if f is a lambda term
             if let some r := cabolReduceIfBoundOtherwiseErrorApp? f ras then
               optimizeExprAux (.InitOptimizeExpr r :: i_stack)
             else if let some r := cabolReduceListBuiltinFunctionApp? f ras then
               optimizeExprAux (.InitOptimizeExpr r :: i_stack)
             else if let some r := cabolReduceOptionCasesOnApp? f ras then
               optimizeExprAux (.InitOptimizeExpr r :: i_stack)
             else if let some r := cabolReduceEvaluateBuiltinFunctionMatchApp? f ras then
               optimizeExprAux (.InitOptimizeExpr r :: i_stack)
             else if let some r := cabolReduceEvalBuiltinApp? f ras then
               optimizeExprAux (.InitOptimizeExpr r :: i_stack)
             else if let some r ← cabolReduceStepMatchAppWhnf? f ras then
               optimizeExprAux (.InitOptimizeExpr r :: i_stack)
             else if let some r := cabolReduceStepApp? f ras then
               optimizeExprAux (.InitOptimizeExpr r :: i_stack)
             else if let some r ← cabolReduceRunStepsMatchAppWhnf? f ras then
               optimizeExprAux (.InitOptimizeExpr r :: i_stack)
             else if let some r := cabolReduceRunStepsApp? f ras then
               optimizeExprAux (.InitOptimizeExpr r :: i_stack)
             else if let some r ← cabolReduceRunStepsReturnWhnfApp? f ras then
               optimizeExprAux (.InitOptimizeExpr r :: i_stack)
             else if let some r := cabolReduceKnownCaseApp? f ras then
               optimizeExprAux (.InitOptimizeExpr r :: i_stack)
             else if cabolKeepTxInfoSerializationAppCompact? f ras then
               match (← stackContinuity i_stack (mkAppN f ras)) with
               | Sum.inr e' => return e'
               | Sum.inl stack' => optimizeExprAux stack'
             else if cabolKeepCekFrameListAppCompact? f ras then
               match (← stackContinuity i_stack (mkAppN f ras)) with
               | Sum.inr e' => return e'
               | Sum.inl stack' => optimizeExprAux stack'
             else if cabolKeepCekEnvironmentAppCompact? f ras then
               match (← stackContinuity i_stack (mkAppN f ras)) with
               | Sum.inr e' => return e'
               | Sum.inl stack' => optimizeExprAux stack'
             else if f.isLambda then
"""
basic_init_fixture = """          -- check if f is a lambda term
          if f.isLambda then
"""
basic_init_fixture_new = """          -- check if f is a lambda term
          if let some r := cabolReduceIfBoundOtherwiseErrorApp? f ras then
            optimizeExprAux (.InitOptimizeExpr r :: i_stack)
          else if let some r := cabolReduceListBuiltinFunctionApp? f ras then
            optimizeExprAux (.InitOptimizeExpr r :: i_stack)
          else if let some r := cabolReduceOptionCasesOnApp? f ras then
            optimizeExprAux (.InitOptimizeExpr r :: i_stack)
          else if let some r := cabolReduceEvaluateBuiltinFunctionMatchApp? f ras then
            optimizeExprAux (.InitOptimizeExpr r :: i_stack)
          else if let some r := cabolReduceEvalBuiltinApp? f ras then
            optimizeExprAux (.InitOptimizeExpr r :: i_stack)
          else if let some r ← cabolReduceStepMatchAppWhnf? f ras then
            optimizeExprAux (.InitOptimizeExpr r :: i_stack)
          else if let some r := cabolReduceStepApp? f ras then
            optimizeExprAux (.InitOptimizeExpr r :: i_stack)
          else if let some r ← cabolReduceRunStepsMatchAppWhnf? f ras then
            optimizeExprAux (.InitOptimizeExpr r :: i_stack)
          else if let some r := cabolReduceRunStepsApp? f ras then
            optimizeExprAux (.InitOptimizeExpr r :: i_stack)
          else if let some r ← cabolReduceRunStepsReturnWhnfApp? f ras then
            optimizeExprAux (.InitOptimizeExpr r :: i_stack)
          else if let some r := cabolReduceKnownCaseApp? f ras then
            optimizeExprAux (.InitOptimizeExpr r :: i_stack)
          else if cabolKeepTxInfoSerializationAppCompact? f ras then
            match (← stackContinuity i_stack (mkAppN f ras)) with
            | Sum.inr e' => return e'
            | Sum.inl stack' => optimizeExprAux stack'
          else if cabolKeepCekFrameListAppCompact? f ras then
            match (← stackContinuity i_stack (mkAppN f ras)) with
            | Sum.inr e' => return e'
            | Sum.inl stack' => optimizeExprAux stack'
          else if cabolKeepCekEnvironmentAppCompact? f ras then
            match (← stackContinuity i_stack (mkAppN f ras)) with
            | Sum.inr e' => return e'
            | Sum.inl stack' => optimizeExprAux stack'
          else if f.isLambda then
"""
if basic_init_original in basic:
    basic = basic.replace(basic_init_original, basic_init_new, 1)
elif basic_init_fixture in basic:
    basic = basic.replace(basic_init_fixture, basic_init_fixture_new, 1)
else:
    raise SystemExit(f"unable to patch {basic_path}: Basic init-app known-case fast path snippet not found")

basic = replace_once(
    basic,
    """         else if let some mInfo ← isMatcher? f then
""",
    """         else if let some r ← cabolOptimizeSuccessStateSimplified? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceIfBoundOtherwiseErrorApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceListBuiltinFunctionApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceOptionCasesOnApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceEvaluateBuiltinFunctionMatchApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceEvalBuiltinApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r ← cabolReduceStepMatchAppWhnf? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceStepApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r ← cabolReduceRunStepsMatchAppWhnf? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceRunStepsApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r ← cabolReduceRunStepsReturnWhnfApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceKnownCaseApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r ← cabolReduceKnownEncodedCaseApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if cabolKeepTxInfoSerializationAppCompact? f args then
           match (← stackContinuity xs (mkAppN f args)) with
           | Sum.inr e' => return e'
           | Sum.inl stack' => optimizeExprAux stack'
         else if cabolKeepCekFrameListAppCompact? f args then
           match (← stackContinuity xs (mkAppN f args)) with
           | Sum.inr e' => return e'
           | Sum.inl stack' => optimizeExprAux stack'
         else if cabolKeepCekEnvironmentAppCompact? f args then
           match (← stackContinuity xs (mkAppN f args)) with
           | Sum.inr e' => return e'
           | Sum.inl stack' => optimizeExprAux stack'
         else if let some mInfo ← isMatcher? f then
""",
    basic_path,
    "Basic implicit-args matcher entry",
)

explicit_original = """         else if let some argInfo := mInfo then
           match (← optimizeMatch f args argInfo xs) with
           | Sum.inr e' => return e'
           | Sum.inl stack' => optimizeExprAux stack'
"""
explicit_original_new = """         else if let some argInfo := mInfo then
          if let some r := cabolReduceIfBoundOtherwiseErrorApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceListBuiltinFunctionApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceOptionCasesOnApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceEvaluateBuiltinFunctionMatchApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceEvalBuiltinApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r ← cabolReduceStepMatchAppWhnf? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceStepApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r ← cabolReduceRunStepsMatchAppWhnf? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceRunStepsApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r ← cabolReduceRunStepsReturnWhnfApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceKnownCaseApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r ← cabolReduceKnownEncodedCaseApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if cabolKeepTxInfoSerializationAppCompact? f args then
            match (← stackContinuity xs (mkAppN f args)) with
            | Sum.inr e' => return e'
            | Sum.inl stack' => optimizeExprAux stack'
          else if cabolKeepCekFrameListAppCompact? f args then
            match (← stackContinuity xs (mkAppN f args)) with
            | Sum.inr e' => return e'
            | Sum.inl stack' => optimizeExprAux stack'
          else if cabolKeepCekEnvironmentAppCompact? f args then
            match (← stackContinuity xs (mkAppN f args)) with
            | Sum.inr e' => return e'
            | Sum.inl stack' => optimizeExprAux stack'
          else if ← cabolKeepCaseAppCompact? f args then
             match (← stackContinuity xs (mkAppN f args)) with
             | Sum.inr e' => return e'
             | Sum.inl stack' => optimizeExprAux stack'
           else
             match (← optimizeMatch f args argInfo xs) with
             | Sum.inr e' => return e'
             | Sum.inl stack' => optimizeExprAux stack'
"""
explicit_traced = """         else if let some argInfo := mInfo then
           match (← optimizeMatch f args argInfo xs) with
           | Sum.inr e' =>
               discard <| bumpProfileCounter "rule.optimizeMatch.done"
               return e'
           | Sum.inl stack' =>
               discard <| bumpProfileCounter "rule.optimizeMatch.cont"
               optimizeExprAux stack'
"""
explicit_traced_new = """         else if let some argInfo := mInfo then
          if let some r := cabolReduceIfBoundOtherwiseErrorApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceListBuiltinFunctionApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceOptionCasesOnApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceEvaluateBuiltinFunctionMatchApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceEvalBuiltinApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r ← cabolReduceStepMatchAppWhnf? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceStepApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r ← cabolReduceRunStepsMatchAppWhnf? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceRunStepsApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r ← cabolReduceRunStepsReturnWhnfApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceKnownCaseApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r ← cabolReduceKnownEncodedCaseApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if cabolKeepTxInfoSerializationAppCompact? f args then
            match (← stackContinuity xs (mkAppN f args)) with
            | Sum.inr e' => return e'
            | Sum.inl stack' => optimizeExprAux stack'
          else if cabolKeepCekFrameListAppCompact? f args then
            match (← stackContinuity xs (mkAppN f args)) with
            | Sum.inr e' => return e'
            | Sum.inl stack' => optimizeExprAux stack'
          else if cabolKeepCekEnvironmentAppCompact? f args then
            match (← stackContinuity xs (mkAppN f args)) with
            | Sum.inr e' => return e'
            | Sum.inl stack' => optimizeExprAux stack'
          else if ← cabolKeepCaseAppCompact? f args then
             match (← stackContinuity xs (mkAppN f args)) with
             | Sum.inr e' => return e'
             | Sum.inl stack' => optimizeExprAux stack'
           else
             match (← optimizeMatch f args argInfo xs) with
             | Sum.inr e' =>
                 discard <| bumpProfileCounter "rule.optimizeMatch.done"
                 return e'
             | Sum.inl stack' =>
                 discard <| bumpProfileCounter "rule.optimizeMatch.cont"
                 optimizeExprAux stack'
"""
if explicit_original in basic:
    basic = basic.replace(explicit_original, explicit_original_new, 1)
elif explicit_traced in basic:
    basic = basic.replace(explicit_traced, explicit_traced_new, 1)
else:
    raise SystemExit(f"unable to patch {basic_path}: Basic explicit-args match branch not found")

basic = replace_once(
    basic,
    """        if idx ≥ mInfo.getFirstAltPos then
          if let some r ← matchReduction? f args mInfo then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else
""",
    """        if idx ≥ mInfo.getFirstAltPos then
          if let some r := cabolReduceIfBoundOtherwiseErrorApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceListBuiltinFunctionApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceOptionCasesOnApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceEvaluateBuiltinFunctionMatchApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceEvalBuiltinApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r ← cabolReduceStepMatchAppWhnf? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceStepApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r ← cabolReduceRunStepsMatchAppWhnf? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceRunStepsApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r ← cabolReduceRunStepsReturnWhnfApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r := cabolReduceKnownCaseApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r ← cabolReduceKnownEncodedCaseApp? f args then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if let some r ← matchReduction? f args mInfo then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else if cabolKeepTxInfoSerializationAppCompact? f args then
            match (← stackContinuity xs (mkAppN f args)) with
            | Sum.inr e' => return e'
            | Sum.inl stack' => optimizeExprAux stack'
          else if cabolKeepCekFrameListAppCompact? f args then
            match (← stackContinuity xs (mkAppN f args)) with
            | Sum.inr e' => return e'
            | Sum.inl stack' => optimizeExprAux stack'
          else if cabolKeepCekEnvironmentAppCompact? f args then
            match (← stackContinuity xs (mkAppN f args)) with
            | Sum.inr e' => return e'
            | Sum.inl stack' => optimizeExprAux stack'
          else if ← cabolKeepCaseAppCompact? f args then
            match (← stackContinuity xs (mkAppN f args)) with
            | Sum.inr e' => return e'
            | Sum.inl stack' => optimizeExprAux stack'
          else
""",
    basic_path,
    "Basic match-choice branch",
)

basic_reduce_original = """         else if let some re ← reduceApp? f args then
           -- trace[Optimize.reduceApp] "application reduction {reprStr f} {reprStr args} => {reprStr re}"
           optimizeExprAux (.InitOptimizeExpr re :: xs)
"""
basic_reduce_original_new = """         else if let some r := cabolReduceIfBoundOtherwiseErrorApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceListBuiltinFunctionApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceOptionCasesOnApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceEvaluateBuiltinFunctionMatchApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceEvalBuiltinApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r ← cabolReduceStepMatchAppWhnf? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceStepApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r ← cabolReduceRunStepsMatchAppWhnf? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceRunStepsApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r ← cabolReduceRunStepsReturnWhnfApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some re ← reduceApp? f args then
           -- trace[Optimize.reduceApp] "application reduction {reprStr f} {reprStr args} => {reprStr re}"
           optimizeExprAux (.InitOptimizeExpr re :: xs)
"""
basic_reduce_traced = """         else if let some re ← reduceApp? f args then
           discard <| bumpProfileCounter "rule.reduceApp.hit"
           -- trace[Optimize.reduceApp] "application reduction {reprStr f} {reprStr args} => {reprStr re}"
           optimizeExprAux (.InitOptimizeExpr re :: xs)
"""
basic_reduce_traced_new = """         else if let some r := cabolReduceIfBoundOtherwiseErrorApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceListBuiltinFunctionApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceOptionCasesOnApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceEvaluateBuiltinFunctionMatchApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceEvalBuiltinApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r ← cabolReduceStepMatchAppWhnf? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceStepApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r ← cabolReduceRunStepsMatchAppWhnf? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r := cabolReduceRunStepsApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some r ← cabolReduceRunStepsReturnWhnfApp? f args then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
         else if let some re ← reduceApp? f args then
           discard <| bumpProfileCounter "rule.reduceApp.hit"
           -- trace[Optimize.reduceApp] "application reduction {reprStr f} {reprStr args} => {reprStr re}"
           optimizeExprAux (.InitOptimizeExpr re :: xs)
"""
if basic_reduce_original in basic:
    basic = basic.replace(basic_reduce_original, basic_reduce_original_new, 1)
elif basic_reduce_traced in basic:
    basic = basic.replace(basic_reduce_traced, basic_reduce_traced_new, 1)
else:
    raise SystemExit(f"unable to patch {basic_path}: Basic reduceApp fallback branch not found")

translate = replace_once(
    translate,
    """    let optExpr ← profileTask "Optimization" $ Optimize.main e'
    trace[Translate.optExpr] "optimized expression: {← ppExpr optExpr}"
""",
    """    let optExpr ← profileTask "Optimization" $ Optimize.main e'
    let optExpr ←
      if (← get).optEnv.options.solverOptions.onlyOptimize then
        pure optExpr
      else
        profileTask "CABOL known-case sweep" $ cabolSimplifyKnownCases optExpr
    trace[Translate.optExpr] "optimized expression: {← ppExpr optExpr}"
""",
    translate_path,
    "Translate final known-case sweep",
)

opt_app_path.write_text(opt_app, encoding="utf-8")
normalize_match_path.write_text(normalize_match, encoding="utf-8")
hypotheses_path.write_text(hypotheses, encoding="utf-8")
relational_path.write_text(relational, encoding="utf-8")
basic_path.write_text(basic, encoding="utf-8")
translate_path.write_text(translate, encoding="utf-8")
PY

  echo -e "${YELLOW}enabled Blaster theorem optimizer fast path:${NC} $opt_app" >&2
}

patch_smt_compat() {
  local workspace=$1
  local app="$workspace/.lake/packages/Blaster/Blaster/Smt/Translate/Application.lean"
  local match_translate="$workspace/.lake/packages/Blaster/Blaster/Smt/Translate/Match.lean"
  local quant="$workspace/.lake/packages/Blaster/Blaster/Smt/Translate/Quantifier.lean"
  local syntax="$workspace/.lake/packages/Blaster/Blaster/Smt/Syntax.lean"
  local emit="$workspace/.lake/packages/Blaster/Blaster/Smt/EmitCommand.lean"
  local env="$workspace/.lake/packages/Blaster/Blaster/Optimize/Env.lean"
  local opaque="$workspace/.lake/packages/Blaster/Blaster/Optimize/Opaque.lean"

  if ! truthy "${BLASTER_LAKE_SMT_COMPAT:-0}" && ! truthy "${BLASTER_LAKE_PREP_CEK:-0}"; then
    return 0
  fi
  if [ "$dry_run" = "1" ] || [ "$dry_run" = "true" ]; then
    return 0
  fi

  for path in "$app" "$match_translate" "$quant" "$syntax" "$emit" "$env" "$opaque"; do
    if [ ! -f "$path" ]; then
      echo -e "${RED}cannot enable BLASTER_LAKE_SMT_COMPAT; Blaster source not found:${NC} $path" >&2
      return 1
    fi
  done

  if grep -qF "translateUninterpretedDefApp?" "$app" && \
     grep -qF "translateDefConstant?" "$app" && \
     grep -qF "recoverRecFunBody" "$app" && \
     grep -qF "let some lhs := args[args.size - 2]?" "$app" && \
     grep -qF "isOpaqueExternalTypeExpr receiverType" "$app" && \
     grep -qF "opaque_ctor" "$app" && \
     grep -qF '| ``Decidable.decide =>' "$app" && \
     grep -qF '| ``ite => getOpaqueSmtEquivFun f iteSymbol' "$app" && \
     grep -qF "def cabolIsStringLikeRelationalType" "$app" && \
     grep -qF "cabolByteStringMkName" "$app" && \
     grep -qF "cabolFinMkName" "$app" && \
     grep -qF "let optimized := generalized" "$app" && \
     grep -qF "n == cabolByteStringTypeName && idx == 0" "$app" && \
     grep -qF "n == cabolFinTypeName && idx == 0" "$app" && \
     grep -qF "cabolGetMatchInfo?" "$match_translate" && \
     grep -qF "getMatcherRecInfo?" "$match_translate" && \
     grep -qF "let some mInfo ← cabolGetMatchInfo? f" "$match_translate" && \
     grep -qF "mkLet se args[0]! rhs k" "$match_translate" && \
     grep -qF "mkCond se args[0]! andTerms termTranslator" "$match_translate" && \
     grep -qF "opaqueExternalTypeNames" "$quant" && \
     ! grep -qF 'CardanoLedgerApi.V3.TxCert.TxCert' "$quant" && \
     ! grep -qF 'CardanoLedgerApi.V3.Governance.Voter' "$quant" && \
     grep -qF "cabolByteStringTypeName" "$quant" && \
     grep -qF "translateByteStringType e" "$quant" && \
     grep -qF "cabolFinTypeName" "$quant" && \
     grep -qF "translateFinType t" "$quant" && \
     grep -qF "let t ← removeTypeAbbrev (headBeta' t)" "$quant" && \
     grep -qF "let t := headBeta' t" "$quant" && \
     grep -qF "| Expr.fvar _ => return trueSmt" "$quant" && \
     grep -qF "| Expr.sort .. =>" "$quant" && \
     grep -qF 's!"(! {t.toString} {sannot})\n"' "$syntax" && \
     grep -qF 'h.putStr "(! "' "$emit" && \
     grep -qF "| Expr.bvar _ => return false" "$env" && \
     grep -qF "cabolOpaqueByteStringTypeName" "$opaque"; then
    echo -e "${YELLOW}BLASTER_LAKE_SMT_COMPAT already present:${NC} $app" >&2
    return 0
  fi
  # Note: product Optimize landings (patch_blaster_optimize_product.py) softens
  # Env.lean `| Expr.bvar _ => return false` independently of SMT_COMPAT. That
  # single marker must NOT count as a partial SMT_COMPAT install or bank-00 /
  # CTF-01 regression fails after product Optimize is applied first.
  if grep -qF "translateUninterpretedDefApp?" "$app" || \
     grep -qF "translateDefConstant?" "$app" || \
     grep -qF "recoverRecFunBody" "$app" || \
     grep -qF "let some lhs := args[args.size - 2]?" "$app" || \
     grep -qF "isOpaqueExternalTypeExpr receiverType" "$app" || \
     grep -qF "opaque_ctor" "$app" || \
     grep -qF '| ``Decidable.decide =>' "$app" || \
     grep -qF '| ``ite => getOpaqueSmtEquivFun f iteSymbol' "$app" || \
     grep -qF "def cabolIsStringLikeRelationalType" "$app" || \
     grep -qF "cabolByteStringMkName" "$app" || \
     grep -qF "cabolFinMkName" "$app" || \
     grep -qF "let optimized := generalized" "$app" || \
     grep -qF "cabolGetMatchInfo?" "$match_translate" || \
     grep -qF "let some mInfo ← cabolGetMatchInfo? f" "$match_translate" || \
     grep -qF "mkLet se args[0]! rhs k" "$match_translate" || \
     grep -qF "mkCond se args[0]! andTerms termTranslator" "$match_translate" || \
     grep -qF "opaqueExternalTypeNames" "$quant" || \
     grep -qF "cabolByteStringTypeName" "$quant" || \
     grep -qF "cabolFinTypeName" "$quant" || \
     grep -qF "let t ← removeTypeAbbrev (headBeta' t)" "$quant" || \
     grep -qF "| Expr.fvar _ => return trueSmt" "$quant" || \
     grep -qF 's!"(! {t.toString} {sannot})\n"' "$syntax" || \
     grep -qF 'h.putStr "(! "' "$emit" || \
     grep -qF "cabolOpaqueByteStringTypeName" "$opaque"; then
    echo -e "${RED}cannot enable BLASTER_LAKE_SMT_COMPAT; partial prior patch is already present:${NC} $app" >&2
    echo "use a fresh generated Blaster workspace or reset the generated dependency checkout" >&2
    return 1
  fi

  "$PYTHON3" - "$app" "$match_translate" "$quant" "$syntax" "$emit" "$env" "$opaque" <<'PY'
from pathlib import Path
import sys

app_path, match_path, quant_path, syntax_path, emit_path, env_path, opaque_path = map(Path, sys.argv[1:])
path = app_path
text = app_path.read_text(encoding="utf-8")

def replace_once(old: str, new: str, label: str) -> None:
    global text
    if old not in text:
        raise SystemExit(f"unable to patch {path}: expected {label} snippet not found")
    text = text.replace(old, new, 1)

replace_once(
    "  | ``Blaster.dite' => getOpaqueSmtEquivFun f iteSymbol\n",
    "  | ``Blaster.dite'\n"
    "  | ``ite => getOpaqueSmtEquivFun f iteSymbol\n",
    "opaque ite mapping",
)

replace_once(
    "    let ret ← translateFunLambdaParamType retType termTranslator\n"
    "    declareFun s pargs ret\n",
    "    let retType' ← removeTypeAbbrev retType\n"
    "    let ret ← translateFunLambdaParamType retType' termTranslator\n"
    "    declareFun s pargs ret\n",
    "undeclared function return type",
)

replace_once(
    "      let forallBody ← createPredQualifierAppAux f_applyTerm retType\n",
    "      let forallBody ← createPredQualifierAppAux f_applyTerm retType'\n",
    "undeclared function quantified codomain",
)

replace_once(
    "      assertTerm (← createPredQualifierAppAux (smtSimpleVarId s) retType)\n",
    "      assertTerm (← createPredQualifierAppAux (smtSimpleVarId s) retType')\n",
    "undeclared function constant codomain",
)

replace_once(
    "    if let some r ← translateAxiomOrOpaque? n then return r\n"
    "    if let some r ← translateIndTypeExpr? e termTranslator then return r\n",
    "    if let some r ← translateAxiomOrOpaque? n then return r\n"
    "    if let some r ← translateDefConstant? n then return r\n"
    "    if let some r ← translateIndTypeExpr? e termTranslator then return r\n",
    "definition constant dispatch",
)

replace_once(
    "    translateTheorem? (n : Name) : TranslateEnvT (Option SmtTerm) := do\n",
    "    translateDefConstant? (n : Name) : TranslateEnvT (Option SmtTerm) := do\n"
    "      let ConstantInfo.defnInfo info ← getConstEnvInfo n | return none\n"
    "      if ← isFunType info.type then\n"
    "        return none\n"
    "      match (← get).smtEnv.options.axiomMap.get? n with\n"
    "      | some s => return (smtSimpleVarId s)\n"
    "      | none =>\n"
    "          let smtSym ← updateAxiomMap n\n"
    "          let t' ← removeTypeAbbrev info.type\n"
    "          let smtType ← translateTypeAux termTranslator t'\n"
    "          declareConst smtSym smtType\n"
    "          let pTerm ← createPredQualifierApp smtSym t'\n"
    "          assertTerm pTerm\n"
    "          return (smtSimpleVarId smtSym)\n\n"
    "    translateTheorem? (n : Name) : TranslateEnvT (Option SmtTerm) := do\n",
    "definition constant translator",
)

replace_once(
    "def translateOpaqueFun (f : Expr) (n : Name) (args : Array Expr) : TranslateEnvT SmtQualifiedIdent := do\n"
    "  match n with\n",
    "def cabolIsStringLikeRelationalType (e : Expr) : Bool :=\n"
    "  isStringType e ||\n"
    "    match e with\n"
    "    | Expr.const n _ => n == cabolByteStringTypeName\n"
    "    | _ => false\n\n"
    "def translateOpaqueFun (f : Expr) (n : Name) (args : Array Expr) : TranslateEnvT SmtQualifiedIdent := do\n"
    "  match n with\n",
    "String-like relational type helper",
)

replace_once(
    "  | ``LE.le\n"
    "  | ``Nat.ble => getOpaqueSmtEquivFun f leqSymbol\n"
    "  | ``LT.lt =>\n"
    "        if Nat.blt args.size 2 then throwEnvError \"translateOpaqueFun: at least two arguments expected for Lt.lt\"\n"
    "        if isStringType args[0]!\n"
    "        then return .SimpleIdent strLtSymbol\n"
    "        else getOpaqueSmtEquivFun f ltSymbol\n",
    "  | ``LE.le =>\n"
    "        if Nat.blt args.size 2 then throwEnvError \"translateOpaqueFun: at least two arguments expected for LE.le\"\n"
    "        if cabolIsStringLikeRelationalType args[0]!\n"
    "        then return .SimpleIdent strLeqSymbol\n"
    "        else getOpaqueSmtEquivFun f leqSymbol\n"
    "  | ``Nat.ble => getOpaqueSmtEquivFun f leqSymbol\n"
    "  | ``LT.lt =>\n"
    "        if Nat.blt args.size 2 then throwEnvError \"translateOpaqueFun: at least two arguments expected for LT.lt\"\n"
    "        if cabolIsStringLikeRelationalType args[0]!\n"
    "        then return .SimpleIdent strLtSymbol\n"
    "        else getOpaqueSmtEquivFun f ltSymbol\n",
    "String-like relational SMT operators",
)

replace_once(
    "         if let some r ← translateRelational? f n args then return r\n"
    "         if let some r ← translateDITE? f n args then return r\n",
    "         if let some r ← translateRelational? f n args then return r\n"
    "         if let some r ← translateITE? f n args then return r\n"
    "         if let some r ← translateDITE? f n args then return r\n",
    "ite dispatch",
)

replace_once(
    "    translateDITE? (f : Expr) (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do\n",
    "    translateITE? (f : Expr) (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do\n"
    "      match n with\n"
    "       | ``ite =>\n"
    "            let pInfo ← getFunEnvInfo f\n"
    "            if pInfo.paramsInfo.size != args.size then\n"
    "               throwEnvError \"translateITE?: unexpected partially applied ite got {reprStr args}\"\n"
    "            createAppN f (← Sum.inl <$> translateOpaqueFun f n args) args termTranslator\n"
    "       | _ => return none\n\n"
    "    translateDITE? (f : Expr) (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do\n",
    "ite translator",
)

replace_once(
    "       | ``Int.ofNat =>\n"
    "            if args.size != 1 then\n"
    "               throwEnvError \"translateOfNat?: exaclty one argument expected\"\n"
    "            termTranslator args[0]!\n"
    "       | _ => return none\n",
    "       | ``Int.ofNat =>\n"
    "            if args.size != 1 then\n"
    "               throwEnvError \"translateOfNat?: exaclty one argument expected\"\n"
    "            termTranslator args[0]!\n"
    "       | ``OfNat.ofNat =>\n"
    "            let mut lit? : Option Nat := none\n"
    "            for arg in args do\n"
    "              if let some lit := isNatValue? arg then\n"
    "                lit? := some lit\n"
    "            let some lit := lit? | return none\n"
    "            let ty ← removeTypeAbbrev (← inferTypeEnv e)\n"
    "            match ty with\n"
    "            | Expr.const ``Int _ => return intLitSmt (Int.ofNat lit)\n"
    "            | Expr.const ``Nat _ => return natLitSmt lit\n"
    "            | _ => return none\n"
    "       | _ => return none\n",
    "OfNat literal translator",
)

replace_once(
    "    translateDecide? (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do\n"
    "      match n with\n"
    "       | ``Blaster.decide' =>\n"
    "            if args.size != 1 then\n"
    "               throwEnvError \"translateDecide?: unexpected partially applied {n} got {reprStr args}\"\n"
    "            termTranslator args[0]!\n"
    "       | _ => return none\n",
    "    translateDecide? (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do\n"
    "      match n with\n"
    "       | ``Blaster.decide' =>\n"
    "            if args.size != 1 then\n"
    "               throwEnvError \"translateDecide?: unexpected partially applied {n} got {reprStr args}\"\n"
    "            termTranslator args[0]!\n"
    "       | ``Decidable.decide =>\n"
    "            if args.size != 2 then\n"
    "               throwEnvError \"translateDecide?: unexpected partially applied {n} got {reprStr args}\"\n"
    "            termTranslator args[0]!\n"
    "       | _ => return none\n",
    "Decidable.decide translator",
)

replace_once(
    "    translateRelational? (f : Expr) (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do\n"
    "      match n with\n"
    "       | ``BEq.beq\n"
    "       | ``LE.le\n"
    "       | ``LT.lt =>\n"
    "            if (← isOpaqueRelational n args) then\n"
    "              if args.size == 3 then\n"
    "                throwEnvError \"translateRelational?: unexpected partially applied {n} got {reprStr args}\"\n"
    "              if args.size == 2 then return (← termTranslator (← Optimize.etaExpand e))\n"
    "              createAppN f (← Sum.inl <$> translateOpaqueFun f n args) args termTranslator\n"
    "            else return none -- undefined fun class case\n"
    "       | _ => return none\n",
    "    translateRelational? (f : Expr) (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do\n"
    "      match n with\n"
    "       | ``BEq.beq\n"
    "       | ``LE.le\n"
    "       | ``LT.lt =>\n"
    "            if (← isOpaqueRelational n args) then\n"
    "              if args.size == 3 then\n"
    "                throwEnvError \"translateRelational?: unexpected partially applied {n} got {reprStr args}\"\n"
    "              if args.size == 2 then return (← termTranslator (← Optimize.etaExpand e))\n"
    "              let some lhs := args[args.size - 2]? | return none\n"
    "              let some rhs := args[args.size - 1]? | return none\n"
    "              let smtId ← translateOpaqueFun f n args\n"
    "              return mkSmtAppN smtId #[← termTranslator lhs, ← termTranslator rhs]\n"
    "            else return none -- undefined fun class case\n"
    "       | _ => return none\n",
    "relational explicit operand translator",
)

replace_once(
    "         if let some r ← translateTheorem n args then return r\n"
    "         if let some r ← translateInductivePredicate? f n args then return r\n",
    "         if let some r ← translateTheorem n args then return r\n"
    "         if let some r ← translateUninterpretedDefApp? f n args then return r\n"
    "         if let some r ← translateInductivePredicate? f n args then return r\n",
    "definition application dispatch",
)

replace_once(
    "    translateAppliedCtor? (f : Expr) (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do\n"
    "      let ConstantInfo.ctorInfo info ← getConstEnvInfo n | return none\n",
    "    translateAppliedCtor? (f : Expr) (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do\n"
    "      if n == cabolByteStringMkName && args.size == 1 then\n"
    "        return some (← termTranslator args[0]!)\n"
    "      let ConstantInfo.ctorInfo info ← getConstEnvInfo n | return none\n"
    "      if n == cabolFinMkName && args.size >= info.numParams + info.numFields then\n"
    "        if info.numFields == 0 then\n"
    "          return none\n"
    "        else\n"
    "          return some (← termTranslator args[info.numParams]!)\n",
    "ByteString constructor translator",
)

replace_once(
    "        else\n"
    "          createAppN f (Sum.inl $ .QualifiedIdent (nameToSmtSymbol n) st) args termTranslator\n",
    "        else\n"
    "          if isOpaqueExternalTypeExpr (← removeTypeAbbrev (← inferTypeEnv e)) then\n"
    "            let ctorKey := mkConst (Name.str n \"opaque_ctor\")\n"
    "            match (← get).smtEnv.funInstCache.get? ctorKey with\n"
    "            | none =>\n"
    "                let pInfo ← getFunEnvInfo f\n"
    "                let nbSize := if args.size < pInfo.paramsInfo.size then args.size else pInfo.paramsInfo.size\n"
    "                let mut fieldTypes := #[]\n"
    "                for i in [:nbSize] do\n"
    "                  if pInfo.paramsInfo[i]!.isExplicit then\n"
    "                    fieldTypes := fieldTypes.push (← translateType termTranslator (← inferTypeEnv args[i]!))\n"
    "                declareFun (nameToSmtSymbol n) fieldTypes st\n"
    "                updateFunInstCacheBase ctorKey (.SimpleIdent (nameToSmtSymbol n))\n"
    "            | some _ => pure ()\n"
    "            createAppN f (Sum.inl $ .SimpleIdent (nameToSmtSymbol n)) args termTranslator\n"
    "          else\n"
    "            createAppN f (Sum.inl $ .QualifiedIdent (nameToSmtSymbol n) st) args termTranslator\n",
    "opaque external constructor translator",
)

replace_once(
    "    translateFullyApplied? (f : Expr) (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do\n",
    "    translateUninterpretedDefApp? (f : Expr) (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do\n"
    "      if isForbiddenConst n then return none\n"
    "      if (← isOpaqueFun n args) then return none\n"
    "      let ConstantInfo.defnInfo _ ← getConstEnvInfo n | return none\n"
    "      if ← isRecursiveFun n then return none\n"
    "      if ← isFunType (← inferTypeEnv e) then return none\n"
    "      let pInfo ← getFunEnvInfo f\n"
    "      if pInfo.paramsInfo.size > args.size then\n"
    "        return ← termTranslator (← Optimize.etaExpand e)\n"
    "      let params ← getImplicitParameters f args\n"
    "      let instApp ← getUndeclFunAppInst f params\n"
    "      match (← get).smtEnv.funInstCache.get? instApp with\n"
    "      | none =>\n"
    "          let smtId ← generateFunInst f params\n"
    "          let .SimpleIdent s := smtId\n"
    "            | throwEnvError \"translateUninterpretedDefApp?: SimpleIdent expected but got {smtId}\"\n"
    "          generateUndeclaredFun f s params termTranslator\n"
    "          createAppN f (Sum.inl smtId) args termTranslator\n"
    "      | some smtId =>\n"
    "          createAppN f (Sum.inl smtId) args termTranslator\n\n"
    "    translateFullyApplied? (f : Expr) (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do\n",
    "uninterpreted definition application translator",
)

replace_once(
    "    generateRecFunDefinitions\n"
    "      (funs : List Name) (us : List Level) (params : ImplicitParameters) : TranslateEnvT Unit := do\n",
    "    recoverRecFunBody (auxApp : Expr) (params : ImplicitParameters) : TranslateEnvT Expr := do\n"
    "      let Expr.const n us := auxApp\n"
    "        | throwEnvError \"recoverRecFunBody: name expression expected but got {reprStr auxApp}\"\n"
    "      let unsafeName := Name.str n \"_unsafe_rec\"\n"
    "      match (← getEnv).find? unsafeName with\n"
    "      | some cInfo@(ConstantInfo.defnInfo _) =>\n"
    "          let rawBody ← instantiateValueLevelParams cInfo us\n"
    "          generalizeRecCall (mkConst unsafeName us) params rawBody\n"
    "      | _ =>\n"
    "          let some rawBody ← getFunBody auxApp\n"
    "            | throwEnvError \"translateRecFun: function body expected for {reprStr auxApp}\"\n"
    "          generalizeRecCall auxApp params rawBody\n\n"
    "    generateRecFunDefinitions\n"
    "      (funs : List Name) (us : List Level) (params : ImplicitParameters) : TranslateEnvT Unit := do\n",
    "recursive function body recovery helper",
)

replace_once(
    "        let instApp ← getInstApp auxApp params\n"
    "        let some fbody := env.optEnv.recFunInstCache.get? instApp\n"
    "          | throwEnvError \"translateRecFun: function body expected for {reprStr instApp}\"\n",
    "        let instApp ← getInstApp auxApp params\n"
    "        let fbody ←\n"
    "          match env.optEnv.recFunInstCache.get? instApp with\n"
    "          | some fbody => pure fbody\n"
    "          | none =>\n"
    "              let generalized ← recoverRecFunBody auxApp params\n"
    "              cacheFunName instApp\n"
    "              -- Avoid re-entering the optimizer from SMT translation; Optimize.main already ran.\n"
    "              let optimized := generalized\n"
    "              uncacheFunName instApp\n"
    "              discard $ storeRecFunDef instApp params optimized\n"
    "              let some fbody := (← get).optEnv.recFunInstCache.get? instApp\n"
    "                | throwEnvError \"translateRecFun: recovered function body cache miss for {reprStr instApp}\"\n"
    "              pure fbody\n",
    "recursive function body cache miss recovery",
)

replace_once(
    "def translateProj\n"
    "  (n : Name) (idx : Nat) (p : Expr)\n"
    "  (termTranslator : Expr → TranslateEnvT SmtTerm) : TranslateEnvT SmtTerm := do\n"
    " let selectorSym := mkCtorSelectorSymbol (← getProjectionCtor n) idx\n"
    " return (mkSimpleSmtAppN selectorSym #[← termTranslator p])\n",
    "def translateProj\n"
    "  (n : Name) (idx : Nat) (p : Expr)\n"
    "  (termTranslator : Expr → TranslateEnvT SmtTerm) : TranslateEnvT SmtTerm := do\n"
    " let selectorSym := mkCtorSelectorSymbol (← getProjectionCtor n) idx\n"
    " let receiverType ← removeTypeAbbrev (← inferTypeEnv p)\n"
    " if n == cabolByteStringTypeName && idx == 0 then\n"
    "   return (← termTranslator p)\n"
    " if n == cabolFinTypeName && idx == 0 then\n"
    "   return (← termTranslator p)\n"
    " if isOpaqueExternalTypeExpr receiverType then\n"
    "   let domain ← translateType termTranslator receiverType\n"
    "   let range ← translateType termTranslator (← inferTypeEnv (Expr.proj n idx p))\n"
    "   let selectorKey := mkConst (Name.str n s!\"opaque_proj_{idx}\")\n"
    "   match (← get).smtEnv.funInstCache.get? selectorKey with\n"
    "   | none =>\n"
    "       declareFun selectorSym #[domain] range\n"
    "       updateFunInstCacheBase selectorKey (.SimpleIdent selectorSym)\n"
    "   | some _ => pure ()\n"
    " return (mkSimpleSmtAppN selectorSym #[← termTranslator p])\n",
    "opaque external projection translator",
)

app_text = text

quant_text = quant_path.read_text(encoding="utf-8")

def replace_once_in(source: str, old: str, new: str, path: Path, label: str) -> str:
    if old not in source:
        raise SystemExit(f"unable to patch {path}: expected {label} snippet not found")
    return source.replace(old, new, 1)

match_text = match_path.read_text(encoding="utf-8")
match_text = replace_once_in(
    match_text,
    "/-- Translate a `match` expression to an smt if-then-else term s.t.:\n",
    "private def cabolGetMatchInfo? (f : Expr) : TranslateEnvT (Option MatchInfo) := do\n"
    "  if let some mInfo ← isMatcher? f then\n"
    "    return some mInfo\n"
    "  let Expr.const n l := f | return none\n"
    "  let some recInfo ← getMatcherRecInfo? n l | return none\n"
    "  let cInfo ← getConstEnvInfo n\n"
    "  let instApp ← instantiateValueLevelParams cInfo l\n"
    "  let mInfo := ({ name := n, nameExpr := f, instApp, recInfo } : MatchInfo)\n"
    "  updateIsMatcherCache n mInfo\n"
    "  return some mInfo\n\n"
    "/-- Translate a `match` expression to an smt if-then-else term s.t.:\n",
    match_path,
    "matcher cache recovery helper",
)

match_text = replace_once_in(
    match_text,
    "  let some mInfo ← isMatcher? f | return none\n",
    "  let some mInfo ← cabolGetMatchInfo? f | return none\n",
    match_path,
    "match info lookup",
)

match_text = replace_once_in(
    match_text,
    "     if args.size == 0 then\n"
    "       -- case: p = C (i.e., nullary constructor)\n"
    "       k rhs\n"
    "     else\n"
    "       -- case: p' = C x₁ ... xₖ\n"
    "       mkLetCtors n (args.size - 1) args se rhs k\n",
    "     if n == cabolByteStringMkName && args.size == 1 then\n"
    "       mkLet se args[0]! rhs k\n"
    "     else if args.size == 0 then\n"
    "       -- case: p = C (i.e., nullary constructor)\n"
    "       k rhs\n"
    "     else\n"
    "       -- case: p' = C x₁ ... xₖ\n"
    "       mkLetCtors n (args.size - 1) args se rhs k\n",
    match_path,
    "ByteString match let erasure",
)

match_text = replace_once_in(
    match_text,
    "     let mut mand := andTerms.push (mkCtorTestorTerm n se)\n"
    "     for i in [:args.size] do\n"
    "       let selectorTerm := mkSimpleSmtAppN (mkCtorSelectorSymbol n i) #[se]\n"
    "       mand ← mkCond selectorTerm args[i]! mand termTranslator\n"
    "     return mand\n",
    "     if n == cabolByteStringMkName && args.size == 1 then\n"
    "       mkCond se args[0]! andTerms termTranslator\n"
    "     else\n"
    "       let mut mand := andTerms.push (mkCtorTestorTerm n se)\n"
    "       for i in [:args.size] do\n"
    "         let selectorTerm := mkSimpleSmtAppN (mkCtorSelectorSymbol n i) #[se]\n"
    "         mand ← mkCond selectorTerm args[i]! mand termTranslator\n"
    "       return mand\n",
    match_path,
    "ByteString match condition erasure",
)

quant_text = replace_once_in(
    quant_text,
    "/-- Translate opaque sorts to their Smt counterpart.\n"
    "    An error is triggered when `e` does not correspond to a name expression.\n"
    "    TODO: update function when opacifying other Lean inductive types (e.g., BitVector, Char, etc).\n"
    "-/\n",
    "def cabolByteStringTypeName : Name :=\n"
    "  \"PlutusCore.ByteString.PlutusCore.ByteStringInternal.ByteString\".toName\n\n"
    "def cabolByteStringMkName : Name :=\n"
    "  \"PlutusCore.ByteString.PlutusCore.ByteStringInternal.ByteString.mk\".toName\n\n"
    "def cabolFinTypeName : Name := ``Fin\n\n"
    "def cabolFinMkName : Name := ``Fin.mk\n\n"
    "def cabolIsFinTypeExpr (e : Expr) : Bool :=\n"
    "  match e.getAppFn with\n"
    "  | Expr.const n _ => n == cabolFinTypeName\n"
    "  | _ => false\n\n"
    "def translateByteStringType (e : Expr) : TranslateEnvT SortExpr := do\n"
    "  discard $ translateSmtEquivType (mkConst ``String) stringSymbol stringSort\n"
    "  match (← get).smtEnv.indTypeInstCache.get? e with\n"
    "  | some decl => return decl.instSort\n"
    "  | none =>\n"
    "      let decl ← updateIndInstCache e stringSymbol stringSort (isReservedSymbol := true)\n"
    "      return decl.instSort\n\n"
    "def translateFinType (e : Expr) : TranslateEnvT SortExpr := do\n"
    "  discard $ translateNatType (mkConst ``Nat)\n"
    "  match (← get).smtEnv.indTypeInstCache.get? e with\n"
    "  | some decl => return decl.instSort\n"
    "  | none =>\n"
    "      let decl ← updateIndInstCache e natSymbol natSort (isReservedSymbol := true)\n"
    "      return decl.instSort\n\n"
    "def opaqueExternalTypeNames : NameHashSet :=\n"
    "  List.foldr (fun c s => s.insert c) Std.HashSet.emptyWithCapacity\n"
    "  [\n"
    "    \"CardanoLedgerApi.V1.Contexts.ScriptContext\".toName,\n"
    "    \"CardanoLedgerApi.V1.Contexts.TxInfo\".toName,\n"
    "    \"CardanoLedgerApi.V1.Contexts.TxInInfo\".toName,\n"
    "    \"CardanoLedgerApi.V1.Tx.TxOut\".toName,\n"
    "    \"CardanoLedgerApi.V2.Contexts.ScriptContext\".toName,\n"
    "    \"CardanoLedgerApi.V2.Contexts.TxInfo\".toName,\n"
    "    \"CardanoLedgerApi.V2.Contexts.TxInInfo\".toName,\n"
    "    \"CardanoLedgerApi.V2.Tx.TxOut\".toName,\n"
    "    \"CardanoLedgerApi.V3.Contexts.ScriptContext\".toName,\n"
    "    \"CardanoLedgerApi.V3.Contexts.TxInfo\".toName,\n"
    "    \"CardanoLedgerApi.V3.Contexts.TxInInfo\".toName,\n"
    "    \"CardanoLedgerApi.V3.Tx.TxOut\".toName\n"
    # TxCert/Delegatee/DRep/Voter/ProposalProcedure/GovernanceActionId intentionally
    # NOT opaque: match patterns emit is-Ctor testors; opaque sorts declare no
    # constructors → SMT \"unknown constant is-…TxCertRegStaking\" / is-…CommitteeVoter
    # (ctf-02). Keep as full inductives so constructor testors are declared.
    "  ]\n\n"
    "def isOpaqueExternalTypeName (n : Name) : Bool :=\n"
    "  opaqueExternalTypeNames.contains n\n\n"
    "def isOpaqueExternalTypeExpr (e : Expr) : Bool :=\n"
    "  match e.getAppFn with\n"
    "  | Expr.const n _ => isOpaqueExternalTypeName n\n"
    "  | _ => false\n\n"
    "def translateOpaqueExternalType (e : Expr) (n : Name) : TranslateEnvT SortExpr := do\n"
    "  match (← get).smtEnv.indTypeInstCache.get? e with\n"
    "  | some decl => return decl.instSort\n"
    "  | none =>\n"
    "      let sortSym := indNameToSmtSymbol n\n"
    "      let sort := .SymbolSort sortSym\n"
    "      declareSort sortSym 0\n"
    "      let decl ← updateIndInstCache e (nameToSmtSymbol n) sort\n"
    "      definePredQualifier decl.instName #[sort] (some true)\n"
    "      return sort\n\n"
    "/-- Translate opaque sorts to their Smt counterpart.\n"
    "    An error is triggered when `e` does not correspond to a name expression.\n"
    "    TODO: update function when opacifying other Lean inductive types (e.g., BitVector, Char, etc).\n"
    "-/\n",
    quant_path,
    "opaque external type helpers",
)

quant_text = replace_once_in(
    quant_text,
    " | Expr.const n _ =>\n"
    "    match n with\n",
    " | Expr.const n _ =>\n"
    "    if n == cabolByteStringTypeName then\n"
    "      return some (← translateByteStringType e)\n"
    "    if isOpaqueExternalTypeName n then\n"
    "      return some (← translateOpaqueExternalType e n)\n"
    "    match n with\n",
    quant_path,
    "opaque external type dispatch",
)

quant_text = replace_once_in(
    quant_text,
    "  else\n"
    "    let Expr.fvar v := t\n"
    "         | throwEnvError \"createPredQualifierAppAux: FVarExpr expected for polymorphic type but got {reprStr t}\"\n"
    "    return (mkSimpleSmtAppN decl.instName #[st, smtSimpleVarId (← typeParamNameToSmtSymbol v (unique := !inPredQualifier))])\n",
    "  else\n"
    "    match t with\n"
    "    | Expr.fvar v =>\n"
    "        return (mkSimpleSmtAppN decl.instName #[st, smtSimpleVarId (← typeParamNameToSmtSymbol v (unique := !inPredQualifier))])\n"
    "    | Expr.sort .. =>\n"
    "        return trueSmt\n"
    "    | _ =>\n"
    "        throwEnvError \"createPredQualifierAppAux: FVarExpr expected for polymorphic type but got {reprStr t}\"\n",
    quant_path,
    "predicate qualifier sort handling",
)

quant_text = replace_once_in(
    quant_text,
    "partial def translateTypeAux\n"
    "  (termTranslator : Expr → TranslateEnvT SmtTerm)\n"
    "  (t : Expr) (topts := (default : TypeOptions)) :\n"
    "  TranslateEnvT SortExpr := do\n"
    "   let e := t.getAppFn\n",
    "partial def translateTypeAux\n"
    "  (termTranslator : Expr → TranslateEnvT SmtTerm)\n"
    "  (t : Expr) (topts := (default : TypeOptions)) :\n"
    "  TranslateEnvT SortExpr := do\n"
    "   let t ← removeTypeAbbrev (headBeta' t)\n"
    "   let e := t.getAppFn\n",
    quant_path,
    "type translator normalization",
)

quant_text = replace_once_in(
    quant_text,
    "   | Expr.const .. =>\n"
    "      if let some r ← translateOpaqueType e then return r\n"
    "      translateNonOpaqueType e t.getAppArgs\n",
    "   | Expr.const .. =>\n"
    "      if cabolIsFinTypeExpr t then\n"
    "        return (← translateFinType t)\n"
    "      if let some r ← translateOpaqueType e then return r\n"
    "      translateNonOpaqueType e t.getAppArgs\n",
    quant_path,
    "Fin type lowering dispatch",
)

quant_text = replace_once_in(
    quant_text,
    "   | Expr.fvar v =>\n"
    "      let t ← inferTypeEnv e\n"
    "      if !(isTypeUniverse t) then throwEnvError \"translateType: sort type expected but got {reprStr t}\"\n",
    "   | Expr.fvar v =>\n"
    "      let t ← inferTypeEnv e\n"
    "      if !(isTypeUniverse t) then\n"
    "        if t.isForall then\n"
    "          return (← translateArrowType t topts)\n"
    "        else\n"
    "          throwEnvError \"translateType: sort type expected but got {reprStr t}\"\n",
    quant_path,
    "type-level function variable handling",
)

quant_text = replace_once_in(
    quant_text,
    "   | Expr.sort .. => throwEnvError \"translateType: unexpected sort type {reprStr e}\"\n",
    "   | Expr.sort .. =>\n"
    "        let decl ← generateSortInstDecl e\n"
    "        return decl.instSort\n",
    quant_path,
    "universe sort type handling",
)

quant_text = replace_once_in(
    quant_text,
    "def createPredQualifierAppAux (st : SmtTerm) (t : Expr) (inPredQualifier := false) : TranslateEnvT SmtTerm := do\n"
    "  let some decl ← getPredicateDeclaration t\n"
    "    | throwEnvError \"createPredQualifierAppAux: predicate declaration expected for {reprStr t}\"\n"
    "  createPredQualifierAppAux' st t decl inPredQualifier\n",
    "def createPredQualifierAppAux (st : SmtTerm) (t : Expr) (inPredQualifier := false) : TranslateEnvT SmtTerm := do\n"
    "  let t ← removeTypeAbbrev (headBeta' t)\n"
    "  let t := headBeta' t\n"
    "  match ← getPredicateDeclaration t with\n"
    "  | some decl => createPredQualifierAppAux' st t decl inPredQualifier\n"
    "  | none =>\n"
    "      match t.getAppFn with\n"
    "      | Expr.fvar _ => return trueSmt\n"
    "      | Expr.sort .. => return trueSmt\n"
    "      | _ => throwEnvError \"createPredQualifierAppAux: predicate declaration expected for {reprStr t}\"\n",
    quant_path,
    "predicate qualifier type normalization",
)

env_text = env_path.read_text(encoding="utf-8")
# Product Optimize landings may already soften this arm to `return false`.
# Treat that as already-applied so SMT_COMPAT remains composable.
_bvar_soft = " | Expr.bvar _ => return false\n"
_bvar_hard = " | Expr.bvar _ => throwEnvError \"isGenericParam: unexpected bound variable {reprStr e}\"\n"
if _bvar_soft in env_text:
    pass  # already softened (product Optimize or prior SMT_COMPAT)
elif _bvar_hard in env_text:
    env_text = replace_once_in(
        env_text,
        _bvar_hard,
        _bvar_soft,
        env_path,
        "generic parameter bound variable handling",
    )
else:
    raise SystemExit(
        f"unable to patch {env_path}: expected generic parameter bound variable handling snippet not found"
    )

opaque_text = opaque_path.read_text(encoding="utf-8")
opaque_text = replace_once_in(
    opaque_text,
    "/-- list of types for which:\n",
    "def cabolOpaqueByteStringTypeName : Name :=\n"
    "  \"PlutusCore.ByteString.PlutusCore.ByteStringInternal.ByteString\".toName\n\n"
    "/-- list of types for which:\n",
    opaque_path,
    "ByteString relational type helper",
)
opaque_text = replace_once_in(
    opaque_text,
    "  [ ``Nat,\n"
    "    ``Int,\n"
    "    ``Bool,\n"
    "    ``String\n"
    "  ]\n",
    "  [ ``Nat,\n"
    "    ``Int,\n"
    "    ``Bool,\n"
    "    ``String,\n"
    "    cabolOpaqueByteStringTypeName\n"
    "  ]\n",
    opaque_path,
    "ByteString relational compatibility",
)

syntax_text = syntax_path.read_text(encoding="utf-8")
syntax_text = replace_once_in(
    syntax_text,
    '       s!"(!{t.toString} {sannot})\\n"\n',
    '       s!"(! {t.toString} {sannot})\\n"\n',
    syntax_path,
    "SMT annotated term string spacing",
)

emit_text = emit_path.read_text(encoding="utf-8")
emit_text = replace_once_in(
    emit_text,
    '       h.putStr "(!"\n'
    "       t.emit\n",
    '       h.putStr "(! "\n'
    "       t.emit\n",
    emit_path,
    "SMT annotated term emit spacing",
)

app_path.write_text(app_text, encoding="utf-8")
match_path.write_text(match_text, encoding="utf-8")
quant_path.write_text(quant_text, encoding="utf-8")
syntax_path.write_text(syntax_text, encoding="utf-8")
emit_path.write_text(emit_text, encoding="utf-8")
env_path.write_text(env_text, encoding="utf-8")
opaque_path.write_text(opaque_text, encoding="utf-8")
PY

  echo -e "${YELLOW}enabled Blaster SMT translation compatibility patch:${NC} $app" >&2
}

patch_optimizer_trace() {
  local workspace=$1
  local opt_dir="$workspace/.lake/packages/Blaster/Blaster/Optimize"
  local env="$opt_dir/Env.lean"
  local opt_stack="$opt_dir/OptimizeStack.lean"
  local basic="$opt_dir/Basic.lean"
  local match="$opt_dir/Rewriting/OptimizeMatch.lean"
  local fun="$opt_dir/Rewriting/FunPropagation.lean"

  if ! truthy "${BLASTER_LAKE_OPT_TRACE:-0}"; then
    return 0
  fi
  if [ "$dry_run" = "1" ] || [ "$dry_run" = "true" ]; then
    return 0
  fi

  for path in "$env" "$opt_stack" "$basic" "$match" "$fun"; do
    if [ ! -f "$path" ]; then
      echo -e "${RED}cannot enable BLASTER_LAKE_OPT_TRACE; Blaster optimizer source not found:${NC} $path" >&2
      return 1
    fi
  done

  if grep -qF "cabolOptProfileVersion : Nat := 10" "$env"; then
    echo -e "${YELLOW}BLASTER_LAKE_OPT_TRACE already present:${NC} $opt_dir" >&2
    return 0
  fi
  if grep -qF "[cabol-opt-profile]" "$env"; then
    echo -e "${RED}cannot enable BLASTER_LAKE_OPT_TRACE; incompatible prior CABOL optimizer trace patch is already present:${NC} $env" >&2
    echo "use a fresh generated Blaster workspace or reset the generated dependency checkout" >&2
    return 1
  fi

  "$PYTHON3" - "$env" "$opt_stack" "$basic" "$match" "$fun" <<'PY'
from pathlib import Path
import sys

env_path, opt_stack_path, basic_path, match_path, fun_path = map(Path, sys.argv[1:])

def replace_once(path: Path, old: str, new: str) -> None:
    text = path.read_text(encoding="utf-8")
    if old not in text:
        raise SystemExit(f"unable to patch {path}: expected snippet not found")
    path.write_text(text.replace(old, new, 1), encoding="utf-8")

def replace_one_of(path: Path, replacements: list[tuple[str, str]]) -> None:
    text = path.read_text(encoding="utf-8")
    for old, new in replacements:
        if new in text:
            return
        if old in text:
            path.write_text(text.replace(old, new, 1), encoding="utf-8")
            return
    raise SystemExit(f"unable to patch {path}: expected snippet not found")

replace_once(
    env_path,
    "abbrev TranslateEnvT := StateRefT TranslateEnv MetaM\n\n",
    "abbrev TranslateEnvT := StateRefT TranslateEnv MetaM\n\n"
    "def cabolOptProfileVersion : Nat := 10\n\n"
    "initialize cabolOptTotal : IO.Ref Nat ←\n"
    "  IO.mkRef 0\n\n"
    "initialize cabolProfileCounters : IO.Ref (Std.HashMap String Nat) ←\n"
    "  IO.mkRef Std.HashMap.emptyWithCapacity\n\n"
    "initialize cabolProfileLog : IO.Ref String ←\n"
    "  IO.mkRef \"\"\n\n"
    "initialize cabolReduceMatchEvents : IO.Ref Nat ←\n"
    "  IO.mkRef 0\n\n"
    "initialize cabolReduceMatchLog : IO.Ref String ←\n"
    "  IO.mkRef \"\"\n\n"
    "initialize cabolOpaqueFallbackEvents : IO.Ref Nat ←\n"
    "  IO.mkRef 0\n\n"
    "initialize cabolOpaqueFallbackLog : IO.Ref String ←\n"
    "  IO.mkRef \"\"\n\n"
    "initialize cabolAppTraversalEvents : IO.Ref Nat ←\n"
    "  IO.mkRef 0\n\n"
    "initialize cabolAppTraversalLog : IO.Ref String ←\n"
    "  IO.mkRef \"\"\n\n"
    "initialize cabolStructuralCacheEvents : IO.Ref Nat ←\n"
    "  IO.mkRef 0\n\n"
    "initialize cabolStructuralCacheLog : IO.Ref String ←\n"
    "  IO.mkRef \"\"\n\n"
    "/-- [cabol-opt-profile] Increment an opt-in optimizer RCA counter. -/\n"
    "@[inline] def bumpProfileCounter (key : String) : TranslateEnvT Nat := do\n"
    "  let counters ← cabolProfileCounters.get\n"
    "  let next := counters.getD key 0 + 1\n"
    "  cabolProfileCounters.set (counters.insert key next)\n"
    "  return next\n\n"
    "@[inline] def profileCounter (counters : Std.HashMap String Nat) (key : String) : Nat :=\n"
    "  counters.getD key 0\n\n"
    "partial def exprNodeCountBounded (limit : Nat) (root : Expr) : Nat :=\n"
    "  let rec visit (stack : List Expr) (count : Nat) : Nat :=\n"
    "    if count ≥ limit then limit\n"
    "    else\n"
    "      match stack with\n"
    "      | [] => count\n"
    "      | e :: rest =>\n"
    "          let count := count + 1\n"
    "          let rest :=\n"
    "            match e with\n"
    "            | Expr.forallE _ d b _ => d :: b :: rest\n"
    "            | Expr.lam _ d b _ => d :: b :: rest\n"
    "            | Expr.letE _ t v b _ => t :: v :: b :: rest\n"
    "            | Expr.app f a => f :: a :: rest\n"
    "            | Expr.mdata _ e => e :: rest\n"
    "            | Expr.proj _ _ e => e :: rest\n"
    "            | _ => rest\n"
    "          visit rest count\n"
    "  visit [root] 0\n\n"
    "partial def exprHeadTag (e : Expr) : String :=\n"
    "  match e.getAppFn with\n"
    "  | Expr.const n _ => toString n\n"
    "  | Expr.lam .. => \"<lambda>\"\n"
    "  | Expr.forallE .. => \"<forall>\"\n"
    "  | Expr.letE .. => \"<let>\"\n"
    "  | Expr.fvar .. => \"<fvar>\"\n"
    "  | Expr.mvar .. => \"<mvar>\"\n"
    "  | Expr.bvar i => s!\"<bvar:{i}>\"\n"
    "  | Expr.sort .. => \"<sort>\"\n"
    "  | Expr.lit (Literal.natVal n) => s!\"<lit:nat:{n}>\"\n"
    "  | Expr.lit (Literal.strVal _) => \"<lit:str>\"\n"
    "  | Expr.mdata _ inner => exprHeadTag inner\n"
    "  | Expr.proj n i _ => s!\"<proj:{n}.{i}>\"\n"
    "  | Expr.app .. => \"<app>\"\n\n"
    "partial def exprAppArgsList (e : Expr) (acc : List Expr) : List Expr :=\n"
    "  match e with\n"
    "  | Expr.app f a => exprAppArgsList f (a :: acc)\n"
    "  | _ => acc\n\n"
    "@[inline] def exprAppArgsArray (e : Expr) : Array Expr :=\n"
    "  (exprAppArgsList e []).toArray\n\n"
    "def exprArg? (e : Expr) (idx : Nat) : Option Expr :=\n"
    "  (exprAppArgsArray e)[idx]?\n\n"
    "def exprLitString? (e : Expr) : Option String :=\n"
    "  match e with\n"
    "  | Expr.lit (Literal.strVal s) => some s\n"
    "  | _ => none\n\n"
    "partial def exprListLengthBounded (limit : Nat) (e : Expr) : String :=\n"
    "  let rec loop (remaining : Nat) (count : Nat) (cur : Expr) : String :=\n"
    "    if remaining == 0 then s!\">={count}\"\n"
    "    else\n"
    "      match exprHeadTag cur with\n"
    "      | \"List.nil\" => toString count\n"
    "      | \"List.cons\" =>\n"
    "          match exprArg? cur 2 with\n"
    "          | some tail => loop (remaining - 1) (count + 1) tail\n"
    "          | none => s!\"{count}+?\"\n"
    "      | head => s!\"{count}+{head}\"\n"
    "  loop limit 0 e\n\n"
    "partial def summarizeUplcTerm (fuel : Nat) (e : Expr) : String :=\n"
    "  if fuel == 0 then s!\"...:{exprHeadTag e}\"\n"
    "  else\n"
    "    let args := exprAppArgsArray e\n"
    "    match exprHeadTag e with\n"
    "    | \"PlutusCore.UPLC.Term.Term.Var\" =>\n"
    "        let x := args[0]?.bind exprLitString? |>.getD \"?\"\n"
    "        s!\"Var({x})\"\n"
    "    | \"PlutusCore.UPLC.Term.Term.Const\" =>\n"
    "        s!\"Const({args[0]?.map exprHeadTag |>.getD \"?\"})\"\n"
    "    | \"PlutusCore.UPLC.Term.Term.Builtin\" =>\n"
    "        s!\"Builtin({args[0]?.map exprHeadTag |>.getD \"?\"})\"\n"
    "    | \"PlutusCore.UPLC.Term.Term.Lam\" =>\n"
    "        let x := args[0]?.bind exprLitString? |>.getD \"?\"\n"
    "        s!\"Lam({x},{args[1]?.map (summarizeUplcTerm (fuel - 1)) |>.getD \"?\"})\"\n"
    "    | \"PlutusCore.UPLC.Term.Term.Apply\" =>\n"
    "        s!\"Apply({args[0]?.map (summarizeUplcTerm (fuel - 1)) |>.getD \"?\"},{args[1]?.map (summarizeUplcTerm (fuel - 1)) |>.getD \"?\"})\"\n"
    "    | \"PlutusCore.UPLC.Term.Term.Delay\" =>\n"
    "        s!\"Delay({args[0]?.map (summarizeUplcTerm (fuel - 1)) |>.getD \"?\"})\"\n"
    "    | \"PlutusCore.UPLC.Term.Term.Force\" =>\n"
    "        s!\"Force({args[0]?.map (summarizeUplcTerm (fuel - 1)) |>.getD \"?\"})\"\n"
    "    | \"PlutusCore.UPLC.Term.Term.Constr\" =>\n"
    "        s!\"Constr(tag={args[0]?.map exprHeadTag |>.getD \"?\"},terms={args[1]?.map (exprListLengthBounded 20) |>.getD \"?\"})\"\n"
    "    | \"PlutusCore.UPLC.Term.Term.Case\" =>\n"
    "        s!\"Case(scrut={args[0]?.map (summarizeUplcTerm (fuel - 1)) |>.getD \"?\"},alts={args[1]?.map (exprListLengthBounded 20) |>.getD \"?\"})\"\n"
    "    | \"PlutusCore.UPLC.Term.Term.Error\" => \"Error\"\n"
    "    | head => head\n\n"
    "partial def summarizeCekValue (fuel : Nat) (e : Expr) : String :=\n"
    "  if fuel == 0 then s!\"...:{exprHeadTag e}\"\n"
    "  else\n"
    "    let args := exprAppArgsArray e\n"
    "    match exprHeadTag e with\n"
    "    | \"PlutusCore.UPLC.CekValue.CekValue.VCon\" =>\n"
    "        s!\"VCon({args[0]?.map exprHeadTag |>.getD \"?\"})\"\n"
    "    | \"PlutusCore.UPLC.CekValue.CekValue.VDelay\" =>\n"
    "        s!\"VDelay({args[0]?.map (summarizeUplcTerm (fuel - 1)) |>.getD \"?\"})\"\n"
    "    | \"PlutusCore.UPLC.CekValue.CekValue.VLam\" =>\n"
    "        let x := args[0]?.bind exprLitString? |>.getD \"?\"\n"
    "        s!\"VLam({x},{args[1]?.map (summarizeUplcTerm (fuel - 1)) |>.getD \"?\"})\"\n"
    "    | \"PlutusCore.UPLC.CekValue.CekValue.VConstr\" =>\n"
    "        s!\"VConstr(tag={args[0]?.map exprHeadTag |>.getD \"?\"},values={args[1]?.map (exprListLengthBounded 20) |>.getD \"?\"})\"\n"
    "    | \"PlutusCore.UPLC.CekValue.CekValue.VBuiltin\" =>\n"
    "        s!\"VBuiltin({args[0]?.map exprHeadTag |>.getD \"?\"},args={args[1]?.map (exprListLengthBounded 20) |>.getD \"?\"})\"\n"
    "    | head => head\n\n"
    "partial def summarizeCekEnvLookup (fuel : Nat) (name : String) (env : Expr) : String :=\n"
    "  if fuel == 0 then \"<depth-limit>\"\n"
    "  else\n"
    "    let args := exprAppArgsArray env\n"
    "    match exprHeadTag env with\n"
    "    | \"PlutusCore.UPLC.CekValue.Environment.EmptyEnvironment\" => \"<unbound>\"\n"
    "    | \"PlutusCore.UPLC.CekValue.Environment.NonEmptyEnvironment\" =>\n"
    "        let x := args[1]?.bind exprLitString? |>.getD \"?\"\n"
    "        if x == name then args[2]?.map (summarizeCekValue 4) |>.getD \"?\"\n"
    "        else\n"
    "          match args[0]? with\n"
    "          | some tail => summarizeCekEnvLookup (fuel - 1) name tail\n"
    "          | none => \"?\"\n"
    "    | head => s!\"<not-env:{head}>\"\n\n"
    "def appendTraceField (a b : String) : String :=\n"
    "  if a == \"\" then b else if b == \"\" then a else a ++ \";\" ++ b\n\n"
    "partial def summarizeTermVarBindings (fuel : Nat) (env term : Expr) : String :=\n"
    "  if fuel == 0 then \"\"\n"
    "  else\n"
    "    let args := exprAppArgsArray term\n"
    "    match exprHeadTag term with\n"
    "    | \"PlutusCore.UPLC.Term.Term.Var\" =>\n"
    "        let x := args[0]?.bind exprLitString? |>.getD \"?\"\n"
    "        s!\"{x}->{summarizeCekEnvLookup 80 x env}\"\n"
    "    | \"PlutusCore.UPLC.Term.Term.Lam\" =>\n"
    "        args[1]?.map (summarizeTermVarBindings (fuel - 1) env) |>.getD \"\"\n"
    "    | \"PlutusCore.UPLC.Term.Term.Apply\" =>\n"
    "        appendTraceField\n"
    "          (args[0]?.map (summarizeTermVarBindings (fuel - 1) env) |>.getD \"\")\n"
    "          (args[1]?.map (summarizeTermVarBindings (fuel - 1) env) |>.getD \"\")\n"
    "    | \"PlutusCore.UPLC.Term.Term.Delay\" =>\n"
    "        args[0]?.map (summarizeTermVarBindings (fuel - 1) env) |>.getD \"\"\n"
    "    | \"PlutusCore.UPLC.Term.Term.Force\" =>\n"
    "        args[0]?.map (summarizeTermVarBindings (fuel - 1) env) |>.getD \"\"\n"
    "    | \"PlutusCore.UPLC.Term.Term.Case\" =>\n"
    "        args[0]?.map (summarizeTermVarBindings (fuel - 1) env) |>.getD \"\"\n"
    "    | _ => \"\"\n\n"
    "partial def summarizeCekFrame (fuel : Nat) (e : Expr) : String :=\n"
    "  if fuel == 0 then s!\"...:{exprHeadTag e}\"\n"
    "  else\n"
    "    let args := exprAppArgsArray e\n"
    "    match exprHeadTag e with\n"
    "    | \"PlutusCore.UPLC.CekMachine.Frame.ForceFrame\" => \"ForceFrame\"\n"
    "    | \"PlutusCore.UPLC.CekMachine.Frame.LeftApplicationToTerm\" =>\n"
    "        s!\"LeftApplicationToTerm({args[0]?.map (summarizeUplcTerm (fuel - 1)) |>.getD \"?\"})\"\n"
    "    | \"PlutusCore.UPLC.CekMachine.Frame.LeftApplicationToValue\" =>\n"
    "        s!\"LeftApplicationToValue({args[0]?.map (summarizeCekValue (fuel - 1)) |>.getD \"?\"})\"\n"
    "    | \"PlutusCore.UPLC.CekMachine.Frame.RightApplicationOfValue\" =>\n"
    "        s!\"RightApplicationOfValue({args[0]?.map (summarizeCekValue (fuel - 1)) |>.getD \"?\"})\"\n"
    "    | \"PlutusCore.UPLC.CekMachine.Frame.ConstructorArgument\" =>\n"
    "        s!\"ConstructorArgument(tag={args[0]?.map exprHeadTag |>.getD \"?\"},done={args[1]?.map (exprListLengthBounded 20) |>.getD \"?\"},todo={args[2]?.map (exprListLengthBounded 20) |>.getD \"?\"})\"\n"
    "    | \"PlutusCore.UPLC.CekMachine.Frame.CaseScrutinee\" =>\n"
    "        s!\"CaseScrutinee(alts={args[0]?.map (exprListLengthBounded 20) |>.getD \"?\"})\"\n"
    "    | head => head\n\n"
    "def summarizeCekStack (e : Expr) : String :=\n"
    "  let len := exprListLengthBounded 40 e\n"
    "  let top :=\n"
    "    if exprHeadTag e == \"List.cons\" then\n"
    "      match exprArg? e 1 with\n"
    "      | some frame => summarizeCekFrame 3 frame\n"
    "      | none => \"?\"\n"
    "    else exprHeadTag e\n"
    "  s!\"len={len},top={top}\"\n\n"
    "partial def summarizeCekEnv (e : Expr) : String :=\n"
    "  let rec loop (remaining : Nat) (count : Nat) (cur : Expr) : String :=\n"
    "    if remaining == 0 then s!\">={count}\"\n"
    "    else\n"
    "      match exprHeadTag cur with\n"
    "      | \"PlutusCore.UPLC.CekValue.Environment.EmptyEnvironment\" => toString count\n"
    "      | \"PlutusCore.UPLC.CekValue.Environment.NonEmptyEnvironment\" =>\n"
    "          match exprArg? cur 0 with\n"
    "          | some tail => loop (remaining - 1) (count + 1) tail\n"
    "          | none => s!\"{count}+?\"\n"
    "      | head => s!\"{count}+{head}\"\n"
    "  loop 40 0 e\n\n"
    "def summarizeCekState (e : Expr) : String :=\n"
    "  let args := exprAppArgsArray e\n"
    "  match exprHeadTag e with\n"
    "  | \"PlutusCore.UPLC.CekMachine.State.Eval\" =>\n"
    "      let env := args[1]?\n"
    "      let term := args[2]?\n"
    "      s!\"Eval(stack={args[0]?.map summarizeCekStack |>.getD \"?\"},env={env.map summarizeCekEnv |>.getD \"?\"},term={term.map (summarizeUplcTerm 5) |>.getD \"?\"},bindings={match env, term with | some ρ, some t => summarizeTermVarBindings 8 ρ t | _, _ => \"?\"})\"\n"
    "  | \"PlutusCore.UPLC.CekMachine.State.Return\" =>\n"
    "      s!\"Return(stack={args[0]?.map summarizeCekStack |>.getD \"?\"},value={args[1]?.map (summarizeCekValue 4) |>.getD \"?\"})\"\n"
    "  | \"PlutusCore.UPLC.CekMachine.State.Error\" => \"Error\"\n"
    "  | \"PlutusCore.UPLC.CekMachine.State.Halt\" =>\n"
    "      s!\"Halt({args[0]?.map (summarizeCekValue 4) |>.getD \"?\"})\"\n"
    "  | head => head\n\n"
    "partial def summarizeCekDiscrs (args : Array Expr) (idx stop : Nat) : String :=\n"
    "  if idx ≥ stop || idx ≥ args.size then \"\"\n"
    "  else\n"
    "    let e := args[idx]!\n"
    "    let state :=\n"
    "      match exprHeadTag e with\n"
    "      | \"PlutusCore.UPLC.CekMachine.State.Eval\" => summarizeCekState e\n"
    "      | \"PlutusCore.UPLC.CekMachine.State.Return\" => summarizeCekState e\n"
    "      | \"PlutusCore.UPLC.CekMachine.State.Error\" => summarizeCekState e\n"
    "      | \"PlutusCore.UPLC.CekMachine.State.Halt\" => summarizeCekState e\n"
    "      | _ => \"\"\n"
    "    let entry := if state == \"\" then \"\" else s!\"{idx}:{state}\"\n"
    "    let next := idx + 1\n"
    "    let rest := summarizeCekDiscrs args next stop\n"
    "    if entry == \"\" then rest\n"
    "    else if rest == \"\" then entry\n"
    "    else entry ++ \";\" ++ rest\n\n"
    "partial def summarizeExprRange (args : Array Expr) (idx stop limit : Nat) : String :=\n"
    "  if idx ≥ stop || idx ≥ args.size then \"\"\n"
    "  else\n"
    "    let e := args[idx]!\n"
    "    let entry := s!\"{idx}:head={exprHeadTag e}:nodes={exprNodeCountBounded limit e}:depth={e.approxDepth.toNat}\"\n"
    "    let next := idx + 1\n"
    "    if next ≥ stop || next ≥ args.size then entry\n"
    "    else entry ++ \",\" ++ summarizeExprRange args next stop limit\n\n"
    "partial def summarizeExprRangeHeads (args : Array Expr) (idx stop : Nat) : String :=\n"
    "  if idx ≥ stop || idx ≥ args.size then \"\"\n"
    "  else\n"
    "    let e := args[idx]!\n"
    "    let entry := s!\"{idx}:head={exprHeadTag e}:depth={e.approxDepth.toNat}\"\n"
    "    let next := idx + 1\n"
    "    if next ≥ stop || next ≥ args.size then entry\n"
    "    else entry ++ \",\" ++ summarizeExprRangeHeads args next stop\n\n"
    "def cabolTraceInertHeadTag (head : String) : Bool :=\n"
    "  head == \"List.cons\" ||\n"
    "  head == \"List.nil\" ||\n"
    "  head == \"PlutusCore.Data.PlutusCore.DataInternal.Data.Constr\" ||\n"
    "  head == \"PlutusCore.Data.PlutusCore.DataInternal.Data.Map\" ||\n"
    "  head == \"PlutusCore.Data.PlutusCore.DataInternal.Data.List\" ||\n"
    "  head == \"PlutusCore.Data.PlutusCore.DataInternal.Data.I\" ||\n"
    "  head == \"PlutusCore.Data.PlutusCore.DataInternal.Data.B\" ||\n"
    "  head == \"PlutusCore.UPLC.CekValue.CekValue.VCon\" ||\n"
    "  head == \"PlutusCore.UPLC.Term.Term.Const\" ||\n"
    "  head == \"PlutusCore.UPLC.CekValue.Environment.EmptyEnvironment\" ||\n"
    "  head == \"PlutusCore.UPLC.CekValue.Environment.NonEmptyEnvironment\"\n\n"
    "def cabolTraceInertExpr (e : Expr) : Bool :=\n"
    "  cabolTraceInertHeadTag (exprHeadTag e)\n\n"
    "partial def exprHasAssignedFVarBounded (fuel : Nat) (e : Expr) : TranslateEnvT Bool := do\n"
    "  if fuel == 0 then return false\n"
    "  else\n"
    "    match e with\n"
    "    | Expr.fvar .. =>\n"
    "        try\n"
    "          return (← e.fvarId!.getValue?).isSome\n"
    "        catch _ =>\n"
    "          return false\n"
    "    | Expr.forallE _ d b _ =>\n"
    "        if ← exprHasAssignedFVarBounded (fuel - 1) d then return true\n"
    "        else exprHasAssignedFVarBounded (fuel - 1) b\n"
    "    | Expr.lam _ d b _ =>\n"
    "        if ← exprHasAssignedFVarBounded (fuel - 1) d then return true\n"
    "        else exprHasAssignedFVarBounded (fuel - 1) b\n"
    "    | Expr.letE _ t v b _ =>\n"
    "        if ← exprHasAssignedFVarBounded (fuel - 1) t then return true\n"
    "        else if ← exprHasAssignedFVarBounded (fuel - 1) v then return true\n"
    "        else exprHasAssignedFVarBounded (fuel - 1) b\n"
    "    | Expr.app f a =>\n"
    "        if ← exprHasAssignedFVarBounded (fuel - 1) f then return true\n"
    "        else exprHasAssignedFVarBounded (fuel - 1) a\n"
    "    | Expr.mdata _ inner => exprHasAssignedFVarBounded (fuel - 1) inner\n"
    "    | Expr.proj _ _ inner => exprHasAssignedFVarBounded (fuel - 1) inner\n"
    "    | _ => return false\n\n"
    "partial def summarizeAssignedFVarArgs (args : Array Expr) (idx stop fuel : Nat) : TranslateEnvT String := do\n"
    "  if idx ≥ stop || idx ≥ args.size then return \"\"\n"
    "  else\n"
    "    let assigned ← exprHasAssignedFVarBounded fuel args[idx]!\n"
    "    let entry := s!\"{idx}:{assigned}\"\n"
    "    let next := idx + 1\n"
    "    if next ≥ stop || next ≥ args.size then return entry\n"
    "    else\n"
    "      let rest ← summarizeAssignedFVarArgs args next stop fuel\n"
    "      return entry ++ \",\" ++ rest\n\n"
    "def emitStructuralCacheProbe (site outcome scope : String) (e : Expr) : TranslateEnvT Unit := do\n"
    "  if cabolTraceInertExpr e then\n"
    "    discard <| bumpProfileCounter \"structCache.inert\"\n"
    "    discard <| bumpProfileCounter s!\"structCache.{site}.{outcome}\"\n"
    "    let event ← cabolStructuralCacheEvents.get\n"
    "    let next := event + 1\n"
    "    cabolStructuralCacheEvents.set next\n"
    "    if next ≤ 400 || next % 10000 == 0 then\n"
    "      let args := exprAppArgsArray e\n"
    "      let stop := min args.size 8\n"
    "      let assigned ← summarizeAssignedFVarArgs args 0 stop 150\n"
    "      let line := s!\"[cabol-struct-cache] event={next} site={site} outcome={outcome} scope={scope} head={exprHeadTag e} args={args.size} nodes={exprNodeCountBounded 5000 e} depth={e.approxDepth.toNat} hasFVar={e.hasFVar} argHeads={summarizeExprRangeHeads args 0 stop} assignedFVarArgs={assigned}\"\n"
    "      IO.eprintln line\n"
    "      (← IO.getStderr).flush\n"
    "      let prior ← cabolStructuralCacheLog.get\n"
    "      let updated := prior ++ line ++ \"\\n\"\n"
    "      cabolStructuralCacheLog.set updated\n"
    "      IO.FS.writeFile \"cabol-struct-cache.log\" updated\n"
    "  pure ()\n\n"
    "def emitReduceMatchCandidate (phase : String) (f : Expr) (args : Array Expr) (mInfo : MatchInfo) (candidate : Expr) : TranslateEnvT Unit := do\n"
    "  let event ← cabolReduceMatchEvents.get\n"
    "  let next := event + 1\n"
    "  cabolReduceMatchEvents.set next\n"
    "  if phase == \"before-whnf\" || phase == \"after-whnf\" then\n"
    "    let current := s!\"[cabol-reduce-match-current] phase={phase} event={next} matcher={mInfo.name} fn={exprHeadTag f} args={args.size} discrs={mInfo.numDiscrs} alts={mInfo.numAlts} candidateHead={exprHeadTag candidate} candidateDepth={candidate.approxDepth.toNat} discr={summarizeExprRangeHeads args mInfo.getFirstDiscrPos mInfo.getFirstAltPos} cek={summarizeCekDiscrs args mInfo.getFirstDiscrPos mInfo.getFirstAltPos}\"\n"
    "    IO.FS.writeFile \"cabol-reduce-match-current.log\" (current ++ \"\\n\")\n"
    "  if next ≤ 200 || next % 1000 == 0 then\n"
    "    let line := s!\"[cabol-reduce-match] phase={phase} event={next} matcher={mInfo.name} fn={exprHeadTag f} args={args.size} params={mInfo.numParams} discrs={mInfo.numDiscrs} alts={mInfo.numAlts} arity={mInfo.arity} firstDiscr={mInfo.getFirstDiscrPos} firstAlt={mInfo.getFirstAltPos} candidateHead={exprHeadTag candidate} candidateNodes={exprNodeCountBounded 20000 candidate} candidateDepth={candidate.approxDepth.toNat} discr={summarizeExprRange args mInfo.getFirstDiscrPos mInfo.getFirstAltPos 5000} cek={summarizeCekDiscrs args mInfo.getFirstDiscrPos mInfo.getFirstAltPos}\"\n"
    "    IO.eprintln line\n"
    "    (← IO.getStderr).flush\n"
    "    let prior ← cabolReduceMatchLog.get\n"
    "    let updated := prior ++ line ++ \"\\n\"\n"
    "    cabolReduceMatchLog.set updated\n"
    "    IO.FS.writeFile \"cabol-reduce-match.log\" updated\n"
    "  pure ()\n\n"
    "def emitOpaqueFallbackSample (f : Expr) (args : Array Expr) : TranslateEnvT Unit := do\n"
    "  let event ← cabolOpaqueFallbackEvents.get\n"
    "  let next := event + 1\n"
    "  cabolOpaqueFallbackEvents.set next\n"
    "  if next ≤ 200 || next % 10000 == 0 then\n"
    "    let app := mkAppN f args\n"
    "    let stop := min args.size 8\n"
    "    let line := s!\"[cabol-opaque-fallback] event={next} fn={exprHeadTag f} args={args.size} appNodes={exprNodeCountBounded 5000 app} appDepth={app.approxDepth.toNat} argHeads={summarizeExprRangeHeads args 0 stop}\"\n"
    "    IO.eprintln line\n"
    "    (← IO.getStderr).flush\n"
    "    let prior ← cabolOpaqueFallbackLog.get\n"
    "    let updated := prior ++ line ++ \"\\n\"\n"
    "    cabolOpaqueFallbackLog.set updated\n"
    "    IO.FS.writeFile \"cabol-opaque-fallback.log\" updated\n"
    "  pure ()\n\n"
    "def emitAppTraversalSample (phase : String) (f : Expr) (args : Array Expr) (idx stopIdx : Nat) : TranslateEnvT Unit := do\n"
    "  let event ← cabolAppTraversalEvents.get\n"
    "  let next := event + 1\n"
    "  cabolAppTraversalEvents.set next\n"
    "  if next ≤ 200 || next % 10000 == 0 then\n"
    "    let app := mkAppN f args\n"
    "    let stop := min args.size 8\n"
    "    let line := s!\"[cabol-app-traversal] event={next} phase={phase} fn={exprHeadTag f} args={args.size} idx={idx} stop={stopIdx} appNodes={exprNodeCountBounded 5000 app} appDepth={app.approxDepth.toNat} argHeads={summarizeExprRangeHeads args 0 stop}\"\n"
    "    IO.eprintln line\n"
    "    (← IO.getStderr).flush\n"
    "    let prior ← cabolAppTraversalLog.get\n"
    "    let updated := prior ++ line ++ \"\\n\"\n"
    "    cabolAppTraversalLog.set updated\n"
    "    IO.FS.writeFile \"cabol-app-traversal.log\" updated\n"
    "  pure ()\n\n"
    "def emitOptimizeProfile (label : String) : TranslateEnvT Unit := do\n"
    "  let env ← get\n"
    "  let total ← cabolOptTotal.get\n"
    "  let counters ← cabolProfileCounters.get\n"
    "  let line := s!\"[cabol-opt-profile] {label} total={total} init={profileCounter counters \"stack.InitOptimizeExpr\"} appImplicit={profileCounter counters \"stack.AppOptimizeImplicitArgs\"} appExplicit={profileCounter counters \"stack.AppOptimizeExplicitArgs\"} matchChoice={profileCounter counters \"stack.MatchChoiceOptimizeDiscrs\"} matchReduce.calls={profileCounter counters \"matchReduction.calls\"} matchReduce.hit={profileCounter counters \"matchReduction.hit\"} matchReduce.miss={profileCounter counters \"matchReduction.miss\"} reduceMatch.calls={profileCounter counters \"reduceMatch.calls\"} reduceMatch.hit={profileCounter counters \"reduceMatch.hit\"} reduceMatch.miss={profileCounter counters \"reduceMatch.miss\"} reduceMatch.cacheHit={profileCounter counters \"reduceMatch.cacheHit\"} constMatch.calls={profileCounter counters \"constMatch.calls\"} constMatch.hit={profileCounter counters \"constMatch.hit\"} constMatch.miss={profileCounter counters \"constMatch.miss\"} funProp.calls={profileCounter counters \"funPropagation.calls\"} funProp.hit={profileCounter counters \"funPropagation.hit\"} funProp.miss={profileCounter counters \"funPropagation.miss\"} funProp.matchHit={profileCounter counters \"funPropagation.matchHit\"} funProp.diteHit={profileCounter counters \"funPropagation.diteHit\"} beta={profileCounter counters \"rule.betaLambda\"} unfold={profileCounter counters \"rule.unfoldDef.hit\"} reduceApp={profileCounter counters \"rule.reduceApp.hit\"} normChoice={profileCounter counters \"rule.normChoiceApplication.hit\"} opaqueFallback={profileCounter counters \"rule.opaqueFallback\"} structCache.inert={profileCounter counters \"structCache.inert\"} structCache.hit={profileCounter counters \"structCache.isInOptimizeEnvCache.hit\"} structCache.miss={profileCounter counters \"structCache.isInOptimizeEnvCache.miss\"} structCache.store={profileCounter counters \"structCache.stackContinuity.store\"} structCache.skip={profileCounter counters \"structCache.stackContinuity.skip\"} whnfCache={env.optEnv.whnfCache.size} localCache={env.optEnv.localRewriteCache.size} globalCache={env.optEnv.globalRewriteCache.size} funInfoCache={env.optEnv.memCache.getFunEnvInfoCache.size} matcherCache={env.optEnv.memCache.isMatcherCache.size}\"\n"
    "  IO.eprintln line\n"
    "  (← IO.getStderr).flush\n"
    "  let prior ← cabolProfileLog.get\n"
    "  let updated := prior ++ line ++ \"\\n\"\n"
    "  cabolProfileLog.set updated\n"
    "  IO.FS.writeFile \"cabol-opt-profile.log\" updated\n"
    "  pure ()\n\n"
    "def bumpOptimizeTotalAndMaybeReport : TranslateEnvT Nat := do\n"
    "  let total ← cabolOptTotal.get\n"
    "  let next := total + 1\n"
    "  cabolOptTotal.set next\n"
    "  if next % 1000 == 0 then\n"
    "    emitOptimizeProfile s!\"progress@{next}\"\n"
    "  return next\n\n",
)

replace_once(
    opt_stack_path,
    "       if !skipCache then updateOptimizeEnvCache e optExpr isGlobal\n"
    "       match xs with\n",
    "       if !skipCache then\n"
    "         emitStructuralCacheProbe \"stackContinuity\" \"store\" (if isGlobal then \"global\" else \"local\") e\n"
    "         updateOptimizeEnvCache e optExpr isGlobal\n"
    "       else\n"
    "         emitStructuralCacheProbe \"stackContinuity\" \"skip\" \"skipCache\" e\n"
    "       match xs with\n",
)

replace_once(
    opt_stack_path,
    "  match (← isInOptimizeCache? a isGlobal) with\n"
    "  | some b => Sum.inr <$> stackContinuity stack b\n"
    "  | none => return Sum.inl (.InitOptimizeReturn a isGlobal :: stack)\n",
    "  match (← isInOptimizeCache? a isGlobal) with\n"
    "  | some b =>\n"
    "      emitStructuralCacheProbe \"isInOptimizeEnvCache\" \"hit\" (if isGlobal then \"global\" else \"local\") a\n"
    "      Sum.inr <$> stackContinuity stack b\n"
    "  | none =>\n"
    "      emitStructuralCacheProbe \"isInOptimizeEnvCache\" \"miss\" (if isGlobal then \"global\" else \"local\") a\n"
    "      return Sum.inl (.InitOptimizeReturn a isGlobal :: stack)\n",
)

replace_once(
    basic_path,
    "partial def optimizeExprAux (stack : List OptimizeStack) : TranslateEnvT Expr := do\n"
    "  match stack with\n",
    "partial def optimizeExprAux (stack : List OptimizeStack) : TranslateEnvT Expr := do\n"
    "  discard bumpOptimizeTotalAndMaybeReport\n"
    "  match stack with\n",
)

replace_once(
    basic_path,
    "  | .InitOptimizeExpr e :: xs =>\n"
    "      match (← isInOptimizeEnvCache e xs) with\n",
    "  | .InitOptimizeExpr e :: xs =>\n"
    "      discard <| bumpProfileCounter \"stack.InitOptimizeExpr\"\n"
    "      match (← isInOptimizeEnvCache e xs) with\n",
)

replace_once(
    basic_path,
    "          | Expr.app .. =>\n"
    "             let (f, ras) := getAppFnWithArgs e\n",
    "          | Expr.app .. =>\n"
    "             discard <| bumpProfileCounter \"expr.app\"\n"
    "             let (f, ras) := getAppFnWithArgs e\n"
    "             emitAppTraversalSample \"init-app\" f ras 0 ras.size\n",
)

replace_one_of(
    basic_path,
    [
        (
            "             if f.isLambda then\n"
            "               -- perform beta reduction and apply optimization\n"
            "               optimizeExprAux (.InitOptimizeExpr (betaLambda f ras) :: i_stack)\n",
            "             if f.isLambda then\n"
            "               discard <| bumpProfileCounter \"rule.betaLambda\"\n"
            "               -- perform beta reduction and apply optimization\n"
            "               optimizeExprAux (.InitOptimizeExpr (betaLambda f ras) :: i_stack)\n",
        ),
        (
            "             else if f.isLambda then\n"
            "               -- perform beta reduction and apply optimization\n"
            "               optimizeExprAux (.InitOptimizeExpr (betaLambda f ras) :: i_stack)\n",
            "             else if f.isLambda then\n"
            "               discard <| bumpProfileCounter \"rule.betaLambda\"\n"
            "               -- perform beta reduction and apply optimization\n"
            "               optimizeExprAux (.InitOptimizeExpr (betaLambda f ras) :: i_stack)\n",
        ),
    ],
)

replace_once(
    basic_path,
    "  | .AppOptimizeImplicitArgs f args idx startIdx stopIdx pInfo :: xs =>\n"
    "       if idx ≥ stopIdx then\n",
    "  | .AppOptimizeImplicitArgs f args idx startIdx stopIdx pInfo :: xs =>\n"
    "       discard <| bumpProfileCounter \"stack.AppOptimizeImplicitArgs\"\n"
    "       emitAppTraversalSample \"implicit\" f args idx stopIdx\n"
    "       if idx ≥ stopIdx then\n",
)

replace_once(
    basic_path,
    "         else if let some mInfo ← isMatcher? f then\n"
    "            -- try match reduction rule first to avoid unnecessary optimization on discriminators\n"
    "            if let some r ← matchReduction? f args mInfo then\n"
    "              optimizeExprAux (.InitOptimizeExpr r :: xs)\n"
    "            else\n",
    "         else if let some mInfo ← isMatcher? f then\n"
    "            discard <| bumpProfileCounter \"rule.matcher.detected\"\n"
    "            -- try match reduction rule first to avoid unnecessary optimization on discriminators\n"
    "            if let some r ← matchReduction? f args mInfo then\n"
    "              discard <| bumpProfileCounter \"rule.matchReduction.hit.pre\"\n"
    "              optimizeExprAux (.InitOptimizeExpr r :: xs)\n"
    "            else\n"
    "              discard <| bumpProfileCounter \"rule.matchReduction.miss.pre\"\n",
)

replace_once(
    basic_path,
    "         else if let some r ← funPropagation? f args (reorderArgs := true) then\n"
    "           optimizeExprAux (.InitOptimizeExpr r :: xs)\n",
    "         else if let some r ← funPropagation? f args (reorderArgs := true) then\n"
    "           discard <| bumpProfileCounter \"rule.funPropagation.hit.pre\"\n"
    "           optimizeExprAux (.InitOptimizeExpr r :: xs)\n",
)

replace_once(
    basic_path,
    "  | .AppOptimizeExplicitArgs f args idx stopIdx pInfo mInfo :: xs =>\n"
    "       if idx ≥ stopIdx then\n",
    "  | .AppOptimizeExplicitArgs f args idx stopIdx pInfo mInfo :: xs =>\n"
    "       discard <| bumpProfileCounter \"stack.AppOptimizeExplicitArgs\"\n"
    "       emitAppTraversalSample \"explicit\" f args idx stopIdx\n"
    "       if idx ≥ stopIdx then\n",
)

replace_once(
    basic_path,
    "         if let some re ← normChoiceApplication? f args then\n"
    "           -- trace[Optimize.normChoiceApp] \"normalizing choice application {reprStr f} {reprStr args} => {reprStr re}\"\n"
    "           optimizeExprAux (.InitOptimizeExpr re :: xs)\n",
    "         if let some re ← normChoiceApplication? f args then\n"
    "           discard <| bumpProfileCounter \"rule.normChoiceApplication.hit\"\n"
    "           -- trace[Optimize.normChoiceApp] \"normalizing choice application {reprStr f} {reprStr args} => {reprStr re}\"\n"
    "           optimizeExprAux (.InitOptimizeExpr re :: xs)\n",
)

replace_once(
    basic_path,
    "           match (← optimizeMatch f args argInfo xs) with\n"
    "           | Sum.inr e' => return e'\n"
    "           | Sum.inl stack' => optimizeExprAux stack'\n",
    "           match (← optimizeMatch f args argInfo xs) with\n"
    "           | Sum.inr e' =>\n"
    "               discard <| bumpProfileCounter \"rule.optimizeMatch.done\"\n"
    "               return e'\n"
    "           | Sum.inl stack' =>\n"
    "               discard <| bumpProfileCounter \"rule.optimizeMatch.cont\"\n"
    "               optimizeExprAux stack'\n",
)

replace_once(
    basic_path,
    "           match (← optimizeIfThenElse? f args xs) with\n"
    "           | Sum.inr e' => return e'\n"
    "           | Sum.inl stack' => optimizeExprAux stack'\n",
    "           match (← optimizeIfThenElse? f args xs) with\n"
    "           | Sum.inr e' =>\n"
    "               discard <| bumpProfileCounter \"rule.optimizeIfThenElse.done\"\n"
    "               return e'\n"
    "           | Sum.inl stack' =>\n"
    "               discard <| bumpProfileCounter \"rule.optimizeIfThenElse.cont\"\n"
    "               optimizeExprAux stack'\n",
)

replace_once(
    basic_path,
    "         else if let some re ← reduceApp? f args then\n"
    "           -- trace[Optimize.reduceApp] \"application reduction {reprStr f} {reprStr args} => {reprStr re}\"\n"
    "           optimizeExprAux (.InitOptimizeExpr re :: xs)\n",
    "         else if let some re ← reduceApp? f args then\n"
    "           discard <| bumpProfileCounter \"rule.reduceApp.hit\"\n"
    "           -- trace[Optimize.reduceApp] \"application reduction {reprStr f} {reprStr args} => {reprStr re}\"\n"
    "           optimizeExprAux (.InitOptimizeExpr re :: xs)\n",
)

replace_once(
    basic_path,
    "         else if let some fdef ← getUnfoldFunDef? f args then\n"
    "           -- trace[Optimize.unfoldDef] \"unfolding function definition {reprStr f} {reprStr args} => {reprStr fdef}\"\n"
    "           optimizeExprAux (.InitOptimizeExpr fdef :: xs)\n",
    "         else if let some fdef ← getUnfoldFunDef? f args then\n"
    "           discard <| bumpProfileCounter \"rule.unfoldDef.hit\"\n"
    "           -- trace[Optimize.unfoldDef] \"unfolding function definition {reprStr f} {reprStr args} => {reprStr fdef}\"\n"
    "           optimizeExprAux (.InitOptimizeExpr fdef :: xs)\n",
)

replace_once(
    basic_path,
    "         else if let some pe ← normPartialFun? f args then\n"
    "           -- trace[Optimize.normPartial] \"normalizing partial function {reprStr f} {reprStr args} => {reprStr pe}\"\n"
    "           optimizeExprAux (.InitOptimizeExpr pe :: xs)\n"
    "         -- applying optimization on opaque rec function and app and proceed with fun propagation rules\n"
    "         else optimizeExprAux (.InitOpaqueRecExpr f args :: xs)\n",
    "         else if let some pe ← normPartialFun? f args then\n"
    "           discard <| bumpProfileCounter \"rule.normPartial.hit\"\n"
    "           -- trace[Optimize.normPartial] \"normalizing partial function {reprStr f} {reprStr args} => {reprStr pe}\"\n"
    "           optimizeExprAux (.InitOptimizeExpr pe :: xs)\n"
    "         -- applying optimization on opaque rec function and app and proceed with fun propagation rules\n"
    "         else\n"
    "           discard <| bumpProfileCounter \"rule.opaqueFallback\"\n"
    "           emitOpaqueFallbackSample f args\n"
    "           optimizeExprAux (.InitOpaqueRecExpr f args :: xs)\n",
)

replace_once(
    basic_path,
    "  | .MatchChoiceOptimizeDiscrs f args pInfo startArgIdx idx mInfo :: xs =>\n"
    "        if idx ≥ mInfo.getFirstAltPos then\n",
    "  | .MatchChoiceOptimizeDiscrs f args pInfo startArgIdx idx mInfo :: xs =>\n"
    "        discard <| bumpProfileCounter \"stack.MatchChoiceOptimizeDiscrs\"\n"
    "        if idx ≥ mInfo.getFirstAltPos then\n",
)

replace_once(
    basic_path,
    "  | .MatchRhsLambdaNext next :: xs =>\n"
    "      match next with\n",
    "  | .MatchRhsLambdaNext next :: xs =>\n"
    "      discard <| bumpProfileCounter \"stack.MatchRhsLambdaNext\"\n"
    "      match next with\n",
)

replace_once(
    basic_path,
    "def Optimize.main (e : Expr) : TranslateEnvT Expr := do\n"
    "  -- set start local context\n"
    "  updateLocalContext (← mkLocalContext)\n"
    "  -- populate recFunInstCache with recursive function definition.\n"
    "  cacheOpaqueRecFun\n"
    "  optimizeExpr e\n",
    "def Optimize.main (e : Expr) : TranslateEnvT Expr := do\n"
    "  emitOptimizeProfile \"start\"\n"
    "  -- set start local context\n"
    "  updateLocalContext (← mkLocalContext)\n"
    "  -- populate recFunInstCache with recursive function definition.\n"
    "  cacheOpaqueRecFun\n"
    "  emitOptimizeProfile \"after-cacheOpaqueRecFun\"\n"
    "  let result ← optimizeExpr e\n"
    "  emitOptimizeProfile \"finish\"\n"
    "  return result\n",
)

replace_once(
    match_path,
    "def reduceMatch? (f : Expr) (args : Array Expr) (mInfo : MatchInfo) : TranslateEnvT (Option Expr) := do\n"
    " if !(← allMatchDiscrsAreCtor args mInfo.getFirstDiscrPos mInfo.getFirstAltPos) then return none\n"
    " let m := mkAppN f args\n"
    " match (← get).optEnv.whnfCache.get? m with\n"
    " | some b => return b\n"
    " | none =>\n"
    "     let res ← tryReduction? args\n"
    "     modify (fun env => { env with optEnv.whnfCache := env.optEnv.whnfCache.insert m res})\n"
    "     return res\n",
    "def reduceMatch? (f : Expr) (args : Array Expr) (mInfo : MatchInfo) : TranslateEnvT (Option Expr) := do\n"
    " discard <| bumpProfileCounter \"reduceMatch.calls\"\n"
    " if !(← allMatchDiscrsAreCtor args mInfo.getFirstDiscrPos mInfo.getFirstAltPos) then\n"
    "   discard <| bumpProfileCounter \"reduceMatch.noCtor\"\n"
    "   return none\n"
    " let m := mkAppN f args\n"
    " match (← get).optEnv.whnfCache.get? m with\n"
    " | some b =>\n"
    "     discard <| bumpProfileCounter \"reduceMatch.cacheHit\"\n"
    "     match b with\n"
    "     | some _ => discard <| bumpProfileCounter \"reduceMatch.cacheHit.some\"\n"
    "     | none => discard <| bumpProfileCounter \"reduceMatch.cacheHit.none\"\n"
    "     return b\n"
    " | none =>\n"
    "     discard <| bumpProfileCounter \"reduceMatch.try\"\n"
    "     emitReduceMatchCandidate \"before-try\" f args mInfo m\n"
    "     let res ← tryReduction? args\n"
    "     match res with\n"
    "     | some _ => discard <| bumpProfileCounter \"reduceMatch.hit\"\n"
    "     | none => discard <| bumpProfileCounter \"reduceMatch.miss\"\n"
    "     modify (fun env => { env with optEnv.whnfCache := env.optEnv.whnfCache.insert m res})\n"
    "     return res\n",
)

replace_once(
    match_path,
    "        let auxApp ← whnf (mkAppN auxApp hs)\n"
    "        let auxAppFn := auxApp.getAppFn\n",
    "        let auxApplied := mkAppN auxApp hs\n"
    "        emitReduceMatchCandidate \"before-whnf\" f args mInfo auxApplied\n"
    "        let auxApp ← whnf auxApplied\n"
    "        emitReduceMatchCandidate \"after-whnf\" f args mInfo auxApp\n"
    "        let auxAppFn := auxApp.getAppFn\n",
)

replace_once(
    match_path,
    "def constMatchPropagation?\n"
    "  (cm : Expr) (cargs : Array Expr) (mInfo : MatchInfo) : TranslateEnvT (Option Expr) := do\n"
    "  if !(← allDiscrsAreCstMatch mInfo.getFirstDiscrPos mInfo.getFirstAltPos)\n"
    "  then return none\n"
    "  else loop mInfo.getFirstDiscrPos mInfo.getFirstAltPos\n",
    "def constMatchPropagation?\n"
    "  (cm : Expr) (cargs : Array Expr) (mInfo : MatchInfo) : TranslateEnvT (Option Expr) := do\n"
    "  discard <| bumpProfileCounter \"constMatch.calls\"\n"
    "  if !(← allDiscrsAreCstMatch mInfo.getFirstDiscrPos mInfo.getFirstAltPos)\n"
    "  then\n"
    "    discard <| bumpProfileCounter \"constMatch.noCstDiscr\"\n"
    "    return none\n"
    "  else\n"
    "    let res ← loop mInfo.getFirstDiscrPos mInfo.getFirstAltPos\n"
    "    match res with\n"
    "    | some _ => discard <| bumpProfileCounter \"constMatch.hit\"\n"
    "    | none => discard <| bumpProfileCounter \"constMatch.miss\"\n"
    "    return res\n",
)

replace_once(
    match_path,
    "@[always_inline, inline]\n"
    "def matchReduction? (f : Expr) (args : Array Expr) (mInfo : MatchInfo) : TranslateEnvT (Option Expr) :=\n"
    "  withLocalContext $ do\n"
    "    -- try match reduction first\n"
    "    if let some r ← reduceMatch? f args mInfo then return r\n"
    "    -- try to apply match constant propagation rules\n"
    "    constMatchPropagation? f args mInfo\n",
    "@[always_inline, inline]\n"
    "def matchReduction? (f : Expr) (args : Array Expr) (mInfo : MatchInfo) : TranslateEnvT (Option Expr) :=\n"
    "  withLocalContext $ do\n"
    "    discard <| bumpProfileCounter \"matchReduction.calls\"\n"
    "    -- try match reduction first\n"
    "    if let some r ← reduceMatch? f args mInfo then\n"
    "      discard <| bumpProfileCounter \"matchReduction.hit\"\n"
    "      return r\n"
    "    -- try to apply match constant propagation rules\n"
    "    let res ← constMatchPropagation? f args mInfo\n"
    "    match res with\n"
    "    | some _ => discard <| bumpProfileCounter \"matchReduction.hit\"\n"
    "    | none => discard <| bumpProfileCounter \"matchReduction.miss\"\n"
    "    return res\n",
)

replace_once(
    match_path,
    "def optimizeMatchAlt\n"
    "  (args : Array Expr) (mInfo : MatchInfo) (altIdx : Nat) (rhs : Expr)\n"
    "  (stack : List OptimizeStack) : TranslateEnvT (List OptimizeStack) := withLocalContext $ do\n"
    " let currIdx := altIdx - mInfo.getFirstAltPos\n",
    "def optimizeMatchAlt\n"
    "  (args : Array Expr) (mInfo : MatchInfo) (altIdx : Nat) (rhs : Expr)\n"
    "  (stack : List OptimizeStack) : TranslateEnvT (List OptimizeStack) := withLocalContext $ do\n"
    " discard <| bumpProfileCounter \"optimizeMatchAlt.calls\"\n"
    " let currIdx := altIdx - mInfo.getFirstAltPos\n",
)

replace_once(
    fun_path,
    "def funPropagation? (cf : Expr) (cargs : Array Expr) (skipPropCheck := false) (reorderArgs := false) : TranslateEnvT (Option Expr) :=\n"
    " withLocalContext $ do\n"
    "  match cf with\n"
    "  | Expr.const n _ =>\n"
    "      if skipPropCheck then loop 0 cargs\n"
    "      else\n"
    "        if n == ``Blaster.dite' || (← isNotFun cf) then return none\n"
    "        if !(← propagate cf n cargs) then return none\n"
    "        if reorderArgs\n"
    "        then loop 0 (← reorderOperands cf cargs)\n"
    "        else loop 0 cargs\n"
    "  | _ => return none\n",
    "def funPropagation? (cf : Expr) (cargs : Array Expr) (skipPropCheck := false) (reorderArgs := false) : TranslateEnvT (Option Expr) :=\n"
    " withLocalContext $ do\n"
    "  discard <| bumpProfileCounter \"funPropagation.calls\"\n"
    "  match cf with\n"
    "  | Expr.const n _ =>\n"
    "      let res ←\n"
    "        if skipPropCheck then\n"
    "          discard <| bumpProfileCounter \"funPropagation.skipPropCheck\"\n"
    "          loop 0 cargs\n"
    "        else\n"
    "          if n == ``Blaster.dite' || (← isNotFun cf) then\n"
    "            discard <| bumpProfileCounter \"funPropagation.blockedNotFun\"\n"
    "            return none\n"
    "          if !(← propagate cf n cargs) then\n"
    "            discard <| bumpProfileCounter \"funPropagation.propagateFalse\"\n"
    "            return none\n"
    "          if reorderArgs\n"
    "          then\n"
    "            discard <| bumpProfileCounter \"funPropagation.reorderArgs\"\n"
    "            loop 0 (← reorderOperands cf cargs)\n"
    "          else loop 0 cargs\n"
    "      match res with\n"
    "      | some _ => discard <| bumpProfileCounter \"funPropagation.hit\"\n"
    "      | none => discard <| bumpProfileCounter \"funPropagation.miss\"\n"
    "      return res\n"
    "  | _ =>\n"
    "      discard <| bumpProfileCounter \"funPropagation.nonConst\"\n"
    "      return none\n",
)

replace_once(
    fun_path,
    "      if idx ≥ args.size then return none\n"
    "      else if let some re ← diteCstProp? cf args idx then return re\n"
    "      else if let some re ← matchCstProp? cf args idx then return re\n"
    "      else loop (idx + 1) args\n",
    "      if idx ≥ args.size then return none\n"
    "      else if let some re ← diteCstProp? cf args idx then\n"
    "        discard <| bumpProfileCounter \"funPropagation.diteHit\"\n"
    "        return re\n"
    "      else if let some re ← matchCstProp? cf args idx then\n"
    "        discard <| bumpProfileCounter \"funPropagation.matchHit\"\n"
    "        return re\n"
    "      else loop (idx + 1) args\n",
)
PY

  echo -e "${YELLOW}enabled Blaster optimizer RCA counters:${NC} $opt_dir" >&2
}

# --- Dependency-build reuse via a persistent, rev-keyed Lake workspace -------
#
# Every generated Blaster project pins the SAME three Lean dependencies
# (PlutusCore + CardanoLedgerApi + Blaster) at the SAME revs, and the
# dependency build is a pure function of {those revs, lean-toolchain} —
# nothing fixture-specific. Building them in a throwaway PROJECT_DIR per
# fixture re-clones and re-compiles ~300 identical modules every time
# (~30 min each). Instead we keep ONE workspace per dependency key, build the
# deps there once, and for each fixture only swap in its generated
# CabolBlaster/ sources + artifacts and rebuild those — Lake's incremental
# build reuses the unchanged dependency oleans.
#
#   BLASTER_LAKE_REUSE=0            Disable reuse; build in PROJECT_DIR (legacy).
#   BLASTER_LAKE_WORKSPACE_CACHE    Cache root (default: XDG cache / cabol-blaster).
#   BLASTER_NIX_DEPS               Path to a prebuilt dependency tree (a
#                                   directory with .lake/packages + a
#                                   lake-manifest.json) to seed the workspace
#                                   from, skipping the one-time local dep build
#                                   (the Tier-2 nix store output).

sha256_16() {
  if command -v sha256sum >/dev/null 2>&1; then sha256sum; else shasum -a 256; fi \
    | cut -c1-16
}

# Portable best-effort lock (flock is absent on macOS). Serializes concurrent
# callers that share a workspace; serial callers acquire immediately.
ws_lock() {
  local lockdir=$1 waited=0
  local owner="" stale=""
  while ! mkdir "$lockdir" 2>/dev/null; do
    owner=""
    if [ -f "$lockdir/owner" ]; then
      IFS= read -r owner < "$lockdir/owner" || true
    fi
    stale=0
    case "$owner" in
      ''|*[!0-9]*)
        # A new owner publishes immediately. Recover an ownerless/corrupt lock
        # only after a grace period, which also handles locks from old runners.
        if "$PYTHON3" - "$lockdir" <<'PY'
import os
import sys
import time

try:
    age = time.time() - os.stat(sys.argv[1]).st_mtime
except OSError:
    raise SystemExit(1)
raise SystemExit(0 if age >= 30 else 1)
PY
        then
          stale=1
        fi
        ;;
      *)
        if ! kill -0 "$owner" 2>/dev/null; then
          stale=1
        fi
        ;;
    esac
    if [ "$stale" -eq 1 ]; then
      local stale_dir="$lockdir.stale.$$"
      if mv "$lockdir" "$stale_dir" 2>/dev/null; then
        rm -rf -- "$stale_dir"
        continue
      fi
    fi
    sleep 1; waited=$((waited + 1))
    if [ "$waited" -ge 1800 ]; then
      echo -e "${RED}timed out waiting for Blaster workspace lock:${NC} $lockdir" >&2
      return 1
    fi
  done
  WS_LOCKDIR=$lockdir
  if ! printf '%s\n' "$$" > "$lockdir/owner"; then
    release_ws_lock
    return 1
  fi
}
ws_unlock() {
  release_ws_lock
}

# Project-local proofs must retain their own dependency trees. Seed a fresh
# project from the pinned, offline Nix closure when available. The path
# manifest, lakefile and every patched source are sealed by the same runner.
seed_local_dependencies() {
  local deps="${BLASTER_NIX_DEPS:-}"
  if truthy "$dry_run" || [ -z "$deps" ] || [ -e .lake/packages ]; then
    return 0
  fi
  [ -d "$deps/vendor/PlutusCore" ] || { echo "Missing Nix PlutusCore" >&2; return 1; }
  mkdir -p .lake
  cp -R "$deps/vendor" .lake/packages
  chmod -R u+w .lake/packages
  sed 's|vendor/|.lake/packages/|g; s|«DepsProbe»|«CabolBlaster»|g' \
    "$deps/lakefile.lean" > lakefile.lean
  sed 's|vendor/|.lake/packages/|g' "$deps/lake-manifest.json" > lake-manifest.json
}

build_in_project() {
  ( cd "$project_dir"
    seed_local_dependencies
    patch_lake_tstack "$project_dir"
    run_lake "update" "${LAKE_CMD[@]}" update
    patch_pv11 "$project_dir" || exit 1
    patch_optimize_product "$project_dir"
    patch_residual_bridges "$project_dir"
    patch_prep_trace "$project_dir"
    patch_prep_checkpoint "$project_dir"
    patch_prep_cek "$project_dir"
    patch_prep_cek_legacy_list_cases "$project_dir"
    patch_prep_cek_trace "$project_dir"
    patch_cardano_structural_mappers "$project_dir"
    patch_optimizer_trace "$project_dir"
    patch_match_fastpath "$project_dir"
    patch_proof_fastpath "$project_dir"
    patch_smt_compat "$project_dir"
    remove_prior_theorem_object "$project_dir"
    if [ "$dry_run" != "1" ] && [ "$dry_run" != "true" ] && \
       [ "$provenance_required" -eq 1 ]; then
      emit_blaster_provenance_stamp "$project_dir"
    fi
    for target in "${targets[@]}"; do
      run_lake "build $target" "${LAKE_CMD[@]}" build "$target"
    done
    finish_blaster_run "$project_dir"
  )
}

build_in_shared_workspace() {
  # Cache key = dependency-defining files + nix-deps path + product patch
  # bundle digest so productize/bridge script changes do not reuse a stale
  # workspace with partial Optimize/root-cache landings.
  local sha
  local patch_bundle
  patch_bundle=$( {
    cat "$SCRIPT_DIR/blaster_pv11.patch"
    cat "$SCRIPT_DIR/blaster_txout_pv11.patch"
    cat "$SCRIPT_DIR/blaster_prep_cek.patch"
    cat "$SCRIPT_DIR/patch_blaster_match.py"
    cat "$SCRIPT_DIR/patch_blaster_optimize_product.py" 2>/dev/null
    cat "$SCRIPT_DIR/patch_blaster_residual_bridges.py" 2>/dev/null
    cat "$SCRIPT_DIR/patch_blaster_reduction_core.py" 2>/dev/null
    cat "$SCRIPT_DIR/patch_blaster_residual_eq_lemmas.py" 2>/dev/null
    cat "$SCRIPT_DIR/patch_blaster_cek_step_lemmas.py" 2>/dev/null
    printf 'manifest-runner-v2\n'
  } | sha256_16 )
  sha=$( { cat "$project_dir/lakefile.lean";
           cat "$project_dir/lean-toolchain" 2>/dev/null;
           printf '%s' "${BLASTER_NIX_DEPS:-}";
           printf '%s' "$patch_bundle"; } | sha256_16 )
  local cache_root="${BLASTER_LAKE_WORKSPACE_CACHE:-${XDG_CACHE_HOME:-$HOME/.cache}/cabol-blaster}"
  local ws="$cache_root/ws-$sha"
  mkdir -p "$cache_root"
  ws_lock "$cache_root/ws-$sha.lock" || return 1

  # First-time skeleton: the dependency-defining files (+ optional prebuilt deps).
  if [ ! -d "$ws" ]; then
    mkdir -p "$ws"
    cp "$project_dir/lakefile.lean" "$ws/lakefile.lean"
    [ -f "$project_dir/lean-toolchain" ] && cp "$project_dir/lean-toolchain" "$ws/lean-toolchain"
    # Tier-2: seed the prebuilt dependency closure from a nix store output
    # (`nix build .#blaster-lean-deps`), which skips the one-time local dep
    # build entirely. The nix output is a PATH-dep layout: vendor/<dep> with
    # built oleans + a pre-resolved path lake-manifest.json. We copy them in
    # (writable; the store is read-only) and write a path-dep root lakefile
    # whose package name matches the baked manifest, so lake honours the
    # manifest and neither re-resolves nor fetches. Pair with LAKE pointing at
    # `.#blaster-lean-toolchain` so the oleans are reused, not rebuilt.
    if [ -n "${BLASTER_NIX_DEPS:-}" ] && [ -d "$BLASTER_NIX_DEPS/vendor" ]; then
      cp -R "$BLASTER_NIX_DEPS/vendor" "$ws/vendor"
      chmod -R u+w "$ws/vendor"
      cp "$BLASTER_NIX_DEPS/lake-manifest.json" "$ws/lake-manifest.json"
      [ -f "$BLASTER_NIX_DEPS/lean-toolchain" ] && cp "$BLASTER_NIX_DEPS/lean-toolchain" "$ws/lean-toolchain"
      cat > "$ws/lakefile.lean" <<'NIXLAKE'
import Lake
open Lake DSL
package «cabol_blaster_deps» where
require Blaster from "vendor/Blaster"
require PlutusCore from "vendor/PlutusCore"
require «CardanoLedgerApi» from "vendor/CardanoLedgerApi"
@[default_target] lean_lib «CabolBlaster» where
NIXLAKE
      : > "$ws/.deps-resolved"
    fi
  fi

  # Swap in this fixture's generated content. Sources + artifacts only — never
  # touch .lake, which holds the reusable dependency oleans.
  rm -rf "$ws/CabolBlaster" "$ws/artifacts"
  cp -R "$project_dir/CabolBlaster" "$ws/CabolBlaster"
  [ -f "$project_dir/CabolBlaster.lean" ] && cp "$project_dir/CabolBlaster.lean" "$ws/CabolBlaster.lean"
  [ -d "$project_dir/artifacts" ] && cp -R "$project_dir/artifacts" "$ws/artifacts"
  cp "$manifest" "$ws/manifest.json"

  local rc=0
  ( cd "$ws"
    # Resolve the manifest (clone deps) exactly once per workspace.
    # DEF-G-09: 'run_lake … && : > .deps-resolved' under set -e does NOT stop
    # on run_lake failure (failure of a non-final AND-list command is
    # ignored), so the build ran on with unresolved deps. Match the strict
    # build loop below.
    if [ ! -f .deps-resolved ]; then
      run_lake "update" "${LAKE_CMD[@]}" update || exit $?
      : > .deps-resolved
    fi
    patch_pv11 "$ws" || exit 1
    patch_optimize_product "$ws"
    patch_residual_bridges "$ws"
    patch_prep_trace "$ws"
    patch_prep_checkpoint "$ws"
    patch_prep_cek "$ws"
    patch_prep_cek_legacy_list_cases "$ws"
    patch_prep_cek_trace "$ws"
    patch_cardano_structural_mappers "$ws"
    patch_optimizer_trace "$ws"
    patch_match_fastpath "$ws"
    patch_proof_fastpath "$ws"
    patch_smt_compat "$ws"
    remove_prior_theorem_object "$ws"
    if [ "$provenance_required" -eq 1 ]; then
      emit_blaster_provenance_stamp "$ws"
    fi
    for target in "${targets[@]}"; do
      run_lake "build $target" "${LAKE_CMD[@]}" build "$target" || exit $?
    done
    finish_blaster_run "$ws"
  ) &
  # DEF-G-10: give the build subshell its own process group so the runner's
  # traps can signal its whole tree, then wait for it BEFORE ws_unlock —
  # releasing the lock while the subshell still runs would let a second
  # runner wipe the shared workspace mid-build.
  set -m
  BUILD_SUBSHELL_PID=$!
  set +m
  wait "$BUILD_SUBSHELL_PID" || rc=$?
  BUILD_SUBSHELL_PID=""
  ws_unlock
  return "$rc"
}

if [ "$dry_run" != "1" ] && [ "$dry_run" != "true" ]; then
  resolve_blaster_proof_tool
  resolve_blaster_generator
fi

reuse=${BLASTER_LAKE_REUSE:-1}
if [ "$dry_run" != "1" ] && [ "$dry_run" != "true" ] && \
   truthy "${BLASTER_LAKE_PREP_CEK:-0}" && \
   { truthy "${BLASTER_LAKE_PREP_TRACE:-0}" || [ -n "${BLASTER_LAKE_PREP_CHECKPOINT_CHUNK:-}" ]; }; then
  echo -e "${RED}BLASTER_LAKE_PREP_CEK is incompatible with BLASTER_LAKE_PREP_TRACE and BLASTER_LAKE_PREP_CHECKPOINT_CHUNK${NC}" >&2
  exit 2
fi

if [ "$dry_run" != "1" ] && [ "$dry_run" != "true" ] && \
   { truthy "${BLASTER_LAKE_PREP_TRACE:-0}" || truthy "${BLASTER_LAKE_PREP_CEK:-0}" || truthy "${BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES:-0}" || truthy "${BLASTER_LAKE_PREP_CEK_TRACE:-0}" || truthy "${BLASTER_LAKE_MATCH_FASTPATH:-0}" || truthy "${BLASTER_LAKE_PROOF_FASTPATH:-0}" || truthy "${BLASTER_LAKE_SMT_COMPAT:-0}" || truthy "${BLASTER_LAKE_OPT_TRACE:-0}" || [ -n "${BLASTER_LAKE_PREP_CHECKPOINT_CHUNK:-}" ] || [ -n "${BLASTER_LAKE_TSTACK_KB:-}" ]; } && \
   { [ "$reuse" = "1" ] || [ "$reuse" = "true" ]; }; then
  echo -e "${RED}Blaster source patching requires BLASTER_LAKE_REUSE=0:${NC} refusing to patch the shared Lake workspace cache" >&2
  exit 2
fi

if [ "$dry_run" = "1" ] || [ "$dry_run" = "true" ]; then
  build_in_project          # dry-run only prints commands; keep it simple
elif [ "$reuse" = "1" ] || [ "$reuse" = "true" ]; then
  build_in_shared_workspace
else
  build_in_project
fi
