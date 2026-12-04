#!/usr/bin/env bash
# Retired fixed-WO launcher. WORK-ORDER-M3.md records a shared lane identity.
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
guard="$repo_root/lode/language-family/m3/scripts/fe-task-guard.sh"
test -x "$guard" || { echo "FE task guard missing: $guard" >&2; exit 2; }

cat >&2 <<'EOF'
adabasic/run-work-order.sh is retired: its fixed work order names a shared
lane. Create an exact task worktree, write a task-qualified controller-owned
work order, and use the guarded glm-dispatch.sh interface documented in
lode/language-family/m3/scripts/README.md.
EOF
exit 2
