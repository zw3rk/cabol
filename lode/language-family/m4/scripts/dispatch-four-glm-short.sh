#!/usr/bin/env bash
# Dispatch four short GLM slices and wait for every bounded lane.
set -euo pipefail

ROOT="${CABOL_CTRL_ROOT:-/Users/angerman/Projects/zw3rk/cabol}"
LOGDIR="${1:-$ROOT/.scratch/glm-four-short}"
# shellcheck disable=SC1091
source "$ROOT/lode/language-family/m4/scripts/dispatch-four-bounded.sh"

glm_four_run \
  pascard "$ROOT/lode/language-family/m4/WO-PASCARD-SLICE.md" \
  adabasic "$ROOT/lode/language-family/m4/WO-ADABASIC-SLICE.md" \
  karda "$ROOT/lode/language-family/m4/WO-KARDA-SLICE.md" \
  cardalog "$ROOT/lode/language-family/m4/WO-CARDALOG-SLICE.md"

echo "all four short lanes finished; logs under $LOGDIR"
