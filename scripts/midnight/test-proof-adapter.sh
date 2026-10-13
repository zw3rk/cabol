#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
timeout_seconds=${MIDNIGHT_PROOF_ADAPTER_TIMEOUT_SECONDS:-1200}
target_dir=${MIDNIGHT_PROOF_ADAPTER_TARGET_DIR:-"$repo_root/build/midnight-proof-adapter/target"}
log_dir=${MIDNIGHT_PROOF_ADAPTER_LOG_DIR:-"$repo_root/build/midnight-proof-adapter/logs"}

if [[ ! $timeout_seconds =~ ^[1-9][0-9]*$ ]]; then
  echo "MIDNIGHT_PROOF_ADAPTER_TIMEOUT_SECONDS must be a positive integer" >&2
  exit 2
fi

mkdir -p "$target_dir" "$log_dir"
target_dir=$(cd -- "$target_dir" && pwd -P)
log_dir=$(cd -- "$log_dir" && pwd -P)
log_file="$log_dir/cargo-test-$(date -u +%Y%m%dT%H%M%SZ).log"

export CARGO_BUILD_JOBS=1
echo "Running locked proof-adapter tests; target=$target_dir; log=$log_file"
set -o pipefail
timeout --signal=TERM --kill-after=30s "$timeout_seconds" \
  cargo test --locked \
    --manifest-path "$repo_root/src/midnight_audit/proof_adapter/Cargo.toml" \
    --target-dir "$target_dir" \
    -- --test-threads=1 2>&1 | tee "$log_file"
