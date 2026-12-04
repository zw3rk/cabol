#!/usr/bin/env bash
set -euo pipefail

repo_root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)
timeout_seconds=${MIDNIGHT_PROOF_SERVER_TIMEOUT_SECONDS:-1200}
work_dir=${MIDNIGHT_PROOF_SERVER_WORK_DIR:-"$repo_root/build/midnight-proof-server"}
target_dir=${MIDNIGHT_PROOF_SERVER_TARGET_DIR:-"$work_dir/target"}
log_dir=${MIDNIGHT_PROOF_SERVER_LOG_DIR:-"$work_dir/logs"}
expected_lock_sha256=c24063a5f8409c80a679ceeb330c38bfe19692098589f5510ca35c836aca240a
source_release=${MIDNIGHT_PROOF_SERVER_SOURCE_RELEASE:-selected}

if [[ ! $timeout_seconds =~ ^[1-9][0-9]*$ ]]; then
  echo "MIDNIGHT_PROOF_SERVER_TIMEOUT_SECONDS must be a positive integer" >&2
  exit 2
fi

source_tag=""
expected_server_version=""
expected_zkir_version=""
if [[ $source_release == "8.0.3" ]]; then
  # This is the official upstream release, independent of CABOL's selected
  # compiler/toolchain pin. Keep the default build on that selected pin.
  source_repo="midnightntwrk/midnight-ledger"
  source_revision="615be91b079ed8df4026c1fd75352ea6d49de1a4"
  source_tag="ledger-8.0.3"
  expected_lock_sha256=48ea101a9e7e7b1f4733d642eb2caaae0be0b80bd5e470c1f3e466357643fba2
  expected_server_version="8.0.3"
  expected_zkir_version="2.1.0"
elif [[ $source_release == "selected" ]]; then
  # Derive the source identity from the already selected CABOL Midnight pin.
  readarray -t source_identity < <(python3 - "$repo_root/src/midnight/official_external_contract.ml" <<'PY'
import re
import sys
from pathlib import Path
text = Path(sys.argv[1]).read_text()
repo = re.search(r'^let selected_source_repository = "([^"]+)"$', text, re.M)
uri = re.search(r'^  "https://github.com/([^/]+/[^/]+)/tree/([0-9a-f]{40})/zkir"$', text, re.M)
if repo is None or uri is None or repo.group(1) != uri.group(1):
    raise SystemExit("cannot resolve the selected Midnight source pin")
print(repo.group(1))
print(uri.group(2))
PY
  )
  if (( ${#source_identity[@]} != 2 )); then
    echo "failed to read the selected Midnight source pin" >&2
    exit 2
  fi
  source_repo=${source_identity[0]}
  source_revision=${source_identity[1]}
else
  echo "MIDNIGHT_PROOF_SERVER_SOURCE_RELEASE must be 'selected' or '8.0.3'" >&2
  exit 2
fi
source_ref="github:${source_repo}/${source_revision}"

printf 'Resolving pinned source %s\n' "$source_ref"
metadata=$(nix flake prefetch --json "$source_ref")
source_root=$(python3 -c 'import json,sys; print(json.load(sys.stdin)["storePath"])' <<<"$metadata")
locked_revision=$(python3 -c 'import json,sys; print(json.load(sys.stdin)["locked"]["rev"])' <<<"$metadata")
if [[ $locked_revision != "$source_revision" ]]; then
  echo "resolved source revision differs from the selected pin" >&2
  exit 2
fi

lock_path="$source_root/Cargo.lock"
if [[ ! -f $lock_path || ! -f $source_root/Cargo.toml || ! -f $source_root/proof-server/Cargo.toml ]]; then
  echo "resolved source is missing the expected Midnight workspace files" >&2
  exit 2
fi
lock_sha256=$(sha256sum "$lock_path" | awk '{print $1}')
if [[ $lock_sha256 != "$expected_lock_sha256" ]]; then
  echo "upstream Cargo.lock digest mismatch: got $lock_sha256" >&2
  exit 2
fi
server_version=$(python3 - "$source_root/Cargo.toml" <<'PY'
import sys, tomllib
from pathlib import Path
root = tomllib.loads(Path(sys.argv[1]).read_text())
print(root["workspace"]["package"]["version"])
PY
)
if [[ -n $expected_server_version && $server_version != "$expected_server_version" ]]; then
  echo "resolved source workspace version mismatch: expected $expected_server_version, got $server_version" >&2
  exit 2
fi
if [[ -n $expected_zkir_version ]]; then
  zkir_version=$(python3 - "$source_root/zkir/Cargo.toml" <<'PY'
import sys, tomllib
from pathlib import Path
print(tomllib.loads(Path(sys.argv[1]).read_text())["package"]["version"])
PY
  )
  if [[ $zkir_version != "$expected_zkir_version" ]]; then
    echo "resolved ZKIR version mismatch: expected $expected_zkir_version, got $zkir_version" >&2
    exit 2
  fi
fi

mkdir -p "$target_dir" "$log_dir"
target_dir=$(cd -- "$target_dir" && pwd -P)
log_dir=$(cd -- "$log_dir" && pwd -P)
work_dir=$(cd -- "$work_dir" && pwd -P)
log_file="$log_dir/cargo-build-$(date -u +%Y%m%dT%H%M%SZ).log"
binary="$target_dir/debug/midnight-proof-server"
receipt="$work_dir/build-info.json"
export CARGO_BUILD_JOBS=1
rustc_version=$(rustc --version)
cargo_version=$(cargo --version)
rustc_host=$(rustc -vV | awk -F ': ' '$1 == "host" { print $2 }')
build_command=(cargo build --locked -p midnight-proof-server \
  --manifest-path "$source_root/Cargo.toml" --target-dir "$target_dir")

printf 'Pinned source: %s (%s)\nCargo workspace version: %s\nCargo.lock SHA-256: %s\n' \
  "$source_repo@$source_revision" "$source_root" "$server_version" "$lock_sha256"
printf 'Native host: %s %s (%s)\nRust toolchain: %s; %s\n' \
  "$(uname -s)" "$(uname -m)" "$rustc_host" "$rustc_version" "$cargo_version"
printf 'Building midnight-proof-server with one Cargo job; target=%s; log=%s\n' "$target_dir" "$log_file"
set +e
set -o pipefail
timeout --signal=TERM --kill-after=30s "$timeout_seconds" \
  "${build_command[@]}" 2>&1 | tee "$log_file"
build_status=$?
set -e

binary_sha256=""
if [[ -x $binary ]]; then
  binary_sha256=$(sha256sum "$binary" | awk '{print $1}')
fi

python3 - "$receipt" "$source_repo" "$source_revision" "$source_tag" "$source_root" "$server_version" \
  "$lock_sha256" "$binary" "$binary_sha256" "$build_status" "$log_file" \
  "$(uname -s)" "$(uname -m)" "$rustc_host" "$rustc_version" "$cargo_version" \
  "${build_command[@]}" <<'PY'
import json, sys
from pathlib import Path
(path, repo, revision, tag, source, version, lock_sha, binary, binary_sha,
 build_status, log, host_os, host_arch, rust_host, rustc, cargo, *command) = sys.argv[1:]
record = {
    "format": "cabol-midnight-proof-server-build",
    "version": 2 if tag else 1,
    "sourceRepository": repo,
    "sourceRevision": revision,
    "resolvedSourcePath": source,
    "cargoPackageVersion": version,
    "cargoLockSha256": lock_sha,
    "binaryPath": binary,
    "binarySha256": binary_sha or None,
    "host": {"os": host_os, "architecture": host_arch, "rustTarget": rust_host},
    "rustcVersion": rustc,
    "cargoVersion": cargo,
    "buildCommand": command,
    "buildExitCode": int(build_status),
    "outcome": "success" if build_status == "0" else "failed",
    "logPath": log,
}
if tag:
    record["sourceTag"] = tag
    record["zkirVersion"] = "2.1.0"
Path(path).write_text(json.dumps(record, indent=2, sort_keys=True) + "\n")
PY

if (( build_status != 0 )); then
  echo "proof-server build failed (exit $build_status); receipt=$receipt" >&2
  exit "$build_status"
fi
if [[ ! -x $binary || -z $binary_sha256 ]]; then
  echo "Cargo succeeded but did not produce $binary" >&2
  exit 1
fi
printf 'Built %s %s; binary SHA-256: %s\nReceipt: %s\n' \
  "midnight-proof-server" "$server_version" "$binary_sha256" "$receipt"
