#!/usr/bin/env bash
# Emit a review dossier for the middle-manager after GLM finishes.
# Usage:
#   glm-review-prep.sh --cwd DIR --base TIP [--out FILE] [--log FILE] [--test-cmd "make test-x"]
#   glm-review-prep.sh --meta PATH.meta.env [--out FILE] [--test-cmd "make test-x"]
set -euo pipefail

META=""
CWD=""
BASE=""
OUT=""
LOG=""
TEST_CMD=""

while [[ $# -gt 0 ]]; do
  case "$1" in
    --meta) META="${2:?}"; shift 2 ;;
    --cwd) CWD="${2:?}"; shift 2 ;;
    --base) BASE="${2:?}"; shift 2 ;;
    --out) OUT="${2:?}"; shift 2 ;;
    --log) LOG="${2:?}"; shift 2 ;;
    --test-cmd) TEST_CMD="${2:?}"; shift 2 ;;
    *) echo "unknown arg: $1" >&2; exit 2 ;;
  esac
done

if [[ -n "$META" ]]; then
  [[ -f "$META" ]] || { echo "meta not found: $META" >&2; exit 2; }
  # Dispatch metadata is controller-generated shell data. It supplies CWD,
  # BASE_TIP, and LOG while explicit CLI arguments remain available for the
  # dossier path and test command.
  # shellcheck disable=SC1090
  source "$META"
  BASE="${BASE:-${BASE_TIP:-}}"
fi

[[ -n "$CWD" && -d "$CWD" ]] || { echo "need --cwd" >&2; exit 2; }
[[ -n "$BASE" ]] || { echo "need --base tip/sha" >&2; exit 2; }

TIP=$(git -C "$CWD" rev-parse --short HEAD)
BODY=$(mktemp)
review_ec=0
{
  echo "# GLM lane review dossier"
  echo
  echo "- **cwd**: \`$CWD\`"
  echo "- **base**: \`$BASE\`"
  echo "- **tip**: \`$TIP\`"
  echo "- **branch**: \`$(git -C "$CWD" branch --show-current 2>/dev/null || echo '?')\`"
  echo "- **when**: $(date -u +%Y-%m-%dT%H:%MZ)"
  echo
  echo "## Commits"
  echo '```'
  git -C "$CWD" log --oneline "${BASE}..HEAD" 2>/dev/null || echo "(no commits or bad base)"
  echo '```'
  echo
  echo "## Diffstat"
  echo '```'
  git -C "$CWD" diff --stat "${BASE}..HEAD" 2>/dev/null || true
  echo '```'
  echo
  echo "## Paths touched"
  echo '```'
  git -C "$CWD" diff --name-only "${BASE}..HEAD" 2>/dev/null || true
  echo '```'
  echo
  echo "## Working tree (src/test/examples)"
  echo '```'
  git -C "$CWD" status --porcelain -- src test examples 2>/dev/null || true
  echo '```'
  if [[ -n "$LOG" && -f "$LOG" ]]; then
    echo
    echo "## GLM log tail"
    echo '```'
    tail -100 "$LOG"
    echo '```'
  fi
  if [[ -n "$TEST_CMD" ]]; then
    echo
    echo "## Verification (\`$TEST_CMD\`)"
    echo '```'
    set +e
    (cd "$CWD" && eval "$TEST_CMD") 2>&1 | tail -40
    ec=${PIPESTATUS[0]}
    set -e
    review_ec="$ec"
    echo '```'
    echo "exit=$ec"
  fi
  echo
  echo "## Middle-manager checklist (fill)"
  echo "- [ ] ACL respected (only allowed paths)"
  echo "- [ ] Tests drive shipped entry points (no theater)"
  echo "- [ ] Commits atomic / messages clear / no Co-authored-by"
  echo "- [ ] Acceptance from WORK ORDER met or explicit gap noted"
  echo "- [ ] Residual / non-goals not silently claimed done"
  echo
  echo "## Verdict"
  echo "_pending middle-manager review_"
} >"$BODY"

if [[ -n "$OUT" ]]; then
  cp "$BODY" "$OUT"
  echo "wrote $OUT"
else
  cat "$BODY"
fi
rm -f "$BODY"
exit "$review_ec"
