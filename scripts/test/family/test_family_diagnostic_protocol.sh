#!/usr/bin/env bash
# Public family diagnostic protocol boundary (controller-owned; no FE packages).
set -euo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../../.." && pwd -P)"
command_timeout="${CABOL_FAMILY_DIAGNOSTIC_TIMEOUT_SECONDS:-120}"

run_bounded() { timeout "$command_timeout" "$@"; }

run_bounded python3 "$repo_root/scripts/test/family/check_family_diagnostic_protocol.py"
