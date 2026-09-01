#!/usr/bin/env bash
# Dispatch four concurrent GLM FE workers and wait for every bounded lane.
set -euo pipefail

ROOT="${CABOL_CTRL_ROOT:-/Users/angerman/Projects/zw3rk/cabol}"
LOGDIR="${1:-$ROOT/.scratch/glm-four}"
# shellcheck disable=SC1091
source "$ROOT/lode/language-family/m4/scripts/dispatch-four-bounded.sh"

glm_four_run \
  pascard "$ROOT/lode/language-family/m4/WO-PASCARD-PASC03.md" \
  adabasic "$ROOT/lode/language-family/m4/WO-ADABASIC-ABAS.md" \
  karda "$ROOT/lode/language-family/m4/WO-KARDA-KARD.md" \
  cardalog "$ROOT/lode/language-family/m4/WO-CARDALOG-CLOG.md"

echo "all four lanes finished; logs under $LOGDIR"
