#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)

[[ -x "$SCRIPT_DIR/run_blaster_bank09_a_prime.sh" ]] || {
  echo "runner is not executable" >&2
  exit 1
}
bash -n "$SCRIPT_DIR/run_blaster_bank09_a_prime.sh"
git -C "$REPO_ROOT" diff --check

allowed='^(scripts/(run_blaster_bank09_a_prime|test_blaster_bank09_a_prime)\.sh|test/blaster_bank09_a_prime/.*|\.glm-wo(/|/bank09-a-prime/.*)$)'
while IFS= read -r path; do
  [[ -z "$path" ]] || [[ "$path" =~ $allowed ]] || {
    echo "ACL violation: $path" >&2
    exit 1
  }
done < <(git -C "$REPO_ROOT" status --short | sed -E 's/^.. //')

if rg -n --glob 'scripts/run_blaster_bank09_a_prime.sh' \
  'lake update|run_blaster_manifest|native_decide|addDeclWithoutChecking|blasterProven|sh -c|make ' "$REPO_ROOT"; then
  echo "prohibited runner construct" >&2
  exit 1
fi

echo "bank09-a-prime structural suite: PASS"
