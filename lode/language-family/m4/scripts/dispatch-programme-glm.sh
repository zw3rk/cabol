#!/usr/bin/env bash
# Dispatch four programme residuals and wait for every bounded lane.
set -euo pipefail

ROOT="${CABOL_CTRL_ROOT:-/Users/angerman/Projects/zw3rk/cabol}"
LOGDIR="${1:-$ROOT/.scratch/glm-programme}"
# shellcheck disable=SC1091
source "$ROOT/lode/language-family/m4/scripts/dispatch-four-bounded.sh"

glm_four_run \
  pascard "$ROOT/lode/language-family/m4/WO-PROGRAMME-PASCARD.md" \
  adabasic "$ROOT/lode/language-family/m4/WO-PROGRAMME-ADABASIC.md" \
  karda "$ROOT/lode/language-family/m4/WO-PROGRAMME-KARDA.md" \
  cardalog "$ROOT/lode/language-family/m4/WO-PROGRAMME-CARDALOG.md"

echo "all four programme lanes finished; logs under $LOGDIR"
