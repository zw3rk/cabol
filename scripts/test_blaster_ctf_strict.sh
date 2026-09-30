#!/usr/bin/env bash
# Strict Blaster proof driver for the local Invariant-0 Cardano CTF
# CABOL defect transcriptions. By default it attempts every mapped
# defect; set BLASTER_CTF_CASES to a comma-or-whitespace separated
# label list for a focused run, or to "list" to print labels. The
# selection is validated strictly before any work: unknown, duplicate,
# empty, and whitespace-only identifiers all abort with a located
# error naming every bad identifier.
# Set BLASTER_CTF_TARGETS to a comma-separated Lake target list for
# focused triage; by default this remains the full strict proof set.
# Set BLASTER_CTF_OPTIMIZATION_LEVEL to override the CABOL compile
# optimization level used for generated proof artifacts; default 3 keeps
# large bounded-helper contracts small enough for proof preparation.
# Set BLASTER_CTF_SOLVER_TIMEOUT to override the Blaster theorem solver
# timeout; default 10 matches the CABOL compiler CLI.
# Set BLASTER_CTF_WORKDIR to keep generated projects in a stable
# directory across runs; otherwise a temporary directory is removed on
# success/failure unless BLASTER_CTF_KEEP_WORKDIR=1 is set.
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
CTF_MAPPINGS="$REPO_ROOT/scripts/cardano_ctf_mappings.sh"
BLASTER_MANIFEST_RUNNER=${BLASTER_MANIFEST_RUNNER:-"$REPO_ROOT/scripts/run_blaster_manifest.sh"}

BLASTER_CTF_CASES=${BLASTER_CTF_CASES:-all}
BLASTER_CTF_OPTIMIZATION_LEVEL=${BLASTER_CTF_OPTIMIZATION_LEVEL:-3}
BLASTER_CTF_PREP_FUEL=${BLASTER_CTF_PREP_FUEL:-10000}
BLASTER_CTF_SOLVER_TIMEOUT=${BLASTER_CTF_SOLVER_TIMEOUT:-10}
BLASTER_CTF_TARGETS=${BLASTER_CTF_TARGETS:-CabolBlaster.Prepared,CabolBlaster.Obligations,CabolBlaster.Theorems,CabolBlaster.Diagnostics}
BLASTER_CTF_WORKDIR=${BLASTER_CTF_WORKDIR:-}
BLASTER_CTF_KEEP_WORKDIR=${BLASTER_CTF_KEEP_WORKDIR:-0}

fail() {
  echo -e "${RED}$*${NC}" >&2
  exit 1
}

[ -r "$CTF_MAPPINGS" ] ||
  fail "Cardano CTF mapping file not readable: $CTF_MAPPINGS"
# shellcheck source=scripts/cardano_ctf_mappings.sh
. "$CTF_MAPPINGS"

[ -x "$BLASTER_MANIFEST_RUNNER" ] ||
  fail "Blaster manifest runner not executable: $BLASTER_MANIFEST_RUNNER"

LIST_CTF_CASES=0
if [ "$BLASTER_CTF_CASES" = "list" ]; then
  LIST_CTF_CASES=1
fi

if [ "$LIST_CTF_CASES" -eq 1 ]; then
  known_cases=()
  while IFS='|' read -r label _upstream _file; do
    known_cases+=("$label")
  done < <(cardano_ctf_mappings)
  IFS=,
  echo "${known_cases[*]}"
  exit 0
fi

if [ "$LIST_CTF_CASES" -eq 0 ]; then
  # Strict fail-closed selection: BLASTER_CTF_CASES must be comma-or-
  # whitespace separated labels from the known mapping table. Unknown,
  # duplicate, empty, and whitespace-only identifiers are all reported
  # and abort before any fixture work (no workdir, no compile, no Lake).
  validate_ctf_case_selection() {
    local rest field sp label candidate known count first pos
    local i j
    local -a field_labels=()

    known_ctf_cases=()
    while IFS='|' read -r label _upstream _file; do
      known_ctf_cases+=("$label")
    done < <(cardano_ctf_mappings)

    case_selection_errors=()
    validated_ctf_cases=()
    rest="$BLASTER_CTF_CASES,"
    pos=0
    while [ -n "$rest" ]; do
      field=${rest%%,*}
      rest=${rest#*,}
      pos=$((pos + 1))
      if [ -z "$field" ]; then
        case_selection_errors+=("empty case identifier at position $pos")
        continue
      fi
      if [ -z "${field//[[:space:]]/}" ]; then
        case_selection_errors+=(
          "whitespace-only case identifier at position $pos")
        continue
      fi
      sp=${field//[[:space:]]/ }
      IFS=' ' read -r -a field_labels <<< "$sp"
      for label in "${field_labels[@]}"; do
        validated_ctf_cases+=("$label")
      done
    done

    if [ "${#validated_ctf_cases[@]}" -eq 0 ]; then
      return 0
    fi

    for ((i = 0; i < ${#validated_ctf_cases[@]}; i++)); do
      first=1
      for ((j = 0; j < i; j++)); do
        if [ "${validated_ctf_cases[j]}" = "${validated_ctf_cases[i]}" ]; then
          first=0
          break
        fi
      done
      if [ "$first" -eq 0 ]; then
        continue
      fi
      count=0
      for ((j = 0; j < ${#validated_ctf_cases[@]}; j++)); do
        if [ "${validated_ctf_cases[j]}" = "${validated_ctf_cases[i]}" ]; then
          count=$((count + 1))
        fi
      done
      if [ "$count" -gt 1 ]; then
        case_selection_errors+=(
          "duplicate case label: '${validated_ctf_cases[i]}' (requested $count times)")
      fi
    done

    for label in "${validated_ctf_cases[@]}"; do
      known=0
      for candidate in "${known_ctf_cases[@]}"; do
        if [ "$candidate" = "$label" ]; then
          known=1
          break
        fi
      done
      if [ "$known" -eq 0 ]; then
        case_selection_errors+=("unknown case label: '$label'")
      fi
    done
  }

  case_selection_errors=()
  validated_ctf_cases=()
  if [ "$BLASTER_CTF_CASES" != "all" ]; then
    validate_ctf_case_selection
  fi
  if [ "${#case_selection_errors[@]}" -gt 0 ]; then
    selection_error="invalid BLASTER_CTF_CASES selection: $BLASTER_CTF_CASES"
    for selection_problem in "${case_selection_errors[@]}"; do
      selection_error+=$'\n'"  - $selection_problem"
    done
    selection_error+=$'\n'"known cases: $(IFS=,; echo "${known_ctf_cases[*]}")"
    fail "$selection_error"
  fi

  if [ -n "${CABOL:-}" ]; then
    :
  elif [ -x "$REPO_ROOT/_build/default/src/cabol.exe" ]; then
    CABOL="$REPO_ROOT/_build/default/src/cabol.exe"
  elif [ -x "$REPO_ROOT/_build/install/default/bin/cabol" ]; then
    CABOL="$REPO_ROOT/_build/install/default/bin/cabol"
  else
    fail "cabol exe not found; run 'dune build src/cabol.exe' first"
  fi

  case "$CABOL" in
    */*)
      [ -x "$CABOL" ] || fail "cabol exe not executable at $CABOL"
      ;;
    *)
      command -v "$CABOL" >/dev/null 2>&1 ||
        fail "cabol command not found: $CABOL"
      ;;
  esac
fi

case_requested() {
  local label=$1
  local requested_case

  if [ "$BLASTER_CTF_CASES" = "all" ]; then
    return 0
  fi

  # BLASTER_CTF_CASES was validated up-front; every entry here is a
  # known, non-empty label.
  for requested_case in "${validated_ctf_cases[@]}"; do
    if [ "$requested_case" = "$label" ]; then
      return 0
    fi
  done

  return 1
}

print_failure_context() {
  local label=$1
  local src=$2
  local project=$3
  local manifest="$project/manifest.json"

  echo -e "${RED}Cardano CTF Blaster target failed:${NC} $label" >&2
  echo "  source: $src" >&2
  echo "  project: $project" >&2

  if [ ! -s "$manifest" ]; then
    echo "  manifest: missing or empty ($manifest)" >&2
    return 0
  fi

  local py=${PYTHON3:-$(command -v python3 2>/dev/null || true)}
  if [ -z "$py" ]; then
    echo "  manifest: $manifest (python3 unavailable; cannot summarize)" >&2
    return 0
  fi

  "$py" - "$manifest" <<'PY' >&2 || true
import json
import sys

path = sys.argv[1]
try:
    with open(path, "r", encoding="utf-8") as handle:
        manifest = json.load(handle)
except Exception as exc:
    print(f"  manifest: {path} (unreadable: {exc})")
    raise SystemExit(0)

print(f"  manifest: {path}")

prep = manifest.get("proofPreparation")
if isinstance(prep, dict):
    phase = prep.get("preparedPhase", "unknown")
    recursive = prep.get("recursiveUplc", "unknown")
    walker = prep.get("recursiveListWalker", "unknown")
    bytes_ = prep.get("uplcTextBytes", "unknown")
    lines = prep.get("uplcTextLines", "unknown")
    builtins = prep.get("uplcBuiltinCount", "unknown")
    print(
        "  proofPreparation: "
        f"phase={phase}, recursiveUplc={recursive}, "
        f"recursiveListWalker={walker}, "
        f"uplcTextBytes={bytes_}, uplcTextLines={lines}, "
        f"uplcBuiltinCount={builtins}"
    )

theorems = manifest.get("sourceTheorems")
if isinstance(theorems, list) and theorems:
    print("  sourceTheorems:")
    for theorem in theorems:
        if not isinstance(theorem, dict):
            continue
        name = theorem.get("theorem", "<unknown>")
        direction = theorem.get("direction", "<unknown>")
        conclusion = theorem.get("conclusion", "")
        location = theorem.get("sourceLocation")
        loc = ""
        if isinstance(location, dict):
            filename = location.get("filename")
            line = location.get("lineStart")
            if filename is not None and line is not None:
                loc = f" at {filename}:{line}"
        print(f"    - {name} [{direction}]{loc}")
        if conclusion:
            print(f"      {conclusion}")
PY
}

case "$BLASTER_CTF_TARGETS" in
  "" | "," | ,* | *, | *,,*)
    fail "BLASTER_CTF_TARGETS must be a comma-separated list of non-empty Lake targets"
    ;;
esac

case "$BLASTER_CTF_OPTIMIZATION_LEVEL" in
  0 | 1 | 2 | 3) ;;
  *)
    fail "BLASTER_CTF_OPTIMIZATION_LEVEL must be 0, 1, 2, or 3"
    ;;
esac

IFS=',' read -r -a blaster_ctf_targets <<< "$BLASTER_CTF_TARGETS"
if [ "${#blaster_ctf_targets[@]}" -eq 0 ]; then
  fail "BLASTER_CTF_TARGETS must select at least one Lake target"
fi
for target in "${blaster_ctf_targets[@]}"; do
  [ -n "$target" ] || fail "BLASTER_CTF_TARGETS contains an empty Lake target"
done

if [ -n "$BLASTER_CTF_WORKDIR" ]; then
  TMPDIR=$BLASTER_CTF_WORKDIR
  mkdir -p "$TMPDIR"
  cleanup_workdir=0
else
  TMPDIR=$(mktemp -d)
  if [ "$BLASTER_CTF_KEEP_WORKDIR" = "1" ] || \
     [ "$BLASTER_CTF_KEEP_WORKDIR" = "true" ]; then
    cleanup_workdir=0
  else
    cleanup_workdir=1
  fi
fi

cleanup_ctf_workdir() {
  if [ "$cleanup_workdir" -eq 1 ]; then
    rm -rf "$TMPDIR"
  else
    echo "preserved Cardano CTF Blaster workdir: $TMPDIR" >&2
  fi
}

trap cleanup_ctf_workdir EXIT

ran_case=0
known_cases=()

while IFS='|' read -r label _upstream file; do
  known_cases+=("$label")

  if ! case_requested "$label"; then
    continue
  fi

  src="$REPO_ROOT/test/contracts/$file"
  [ -s "$src" ] || fail "missing CTF CABOL source for $label: $src"

  stem=${file%.cabol}
  project="$TMPDIR/$label.blaster"
  uplc="$TMPDIR/$stem.uplc"

  ran_case=1
  echo "Proving CTF defect with Blaster: $label" >&2
  "$CABOL" compile -O "$BLASTER_CTF_OPTIMIZATION_LEVEL" "$src" -o "$uplc" \
    --blaster "$project" \
    --blaster-prep-fuel "$BLASTER_CTF_PREP_FUEL" \
    --blaster-solver-timeout "$BLASTER_CTF_SOLVER_TIMEOUT" >/dev/null

  "$BLASTER_MANIFEST_RUNNER" "$project" "${blaster_ctf_targets[@]}" || {
    status=$?
    print_failure_context "$label" "$src" "$project"
    exit "$status"
  }
done < <(cardano_ctf_mappings)

if [ "$ran_case" -eq 0 ]; then
  echo -e "${RED}no Cardano CTF strict cases matched:${NC} $BLASTER_CTF_CASES" >&2
  IFS=,
  echo "known cases: ${known_cases[*]}" >&2
  exit 1
fi

echo -e "${GREEN}✓ strict Cardano CTF Blaster Lake targets complete:${NC} ${blaster_ctf_targets[*]}"
