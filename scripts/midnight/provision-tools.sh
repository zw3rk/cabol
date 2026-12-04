#!/usr/bin/env bash
# Provision the flake's pinned ZKIR closure. Output: one immutable store path.
# The Python parent bounds evaluation, downloads and build as one process group.
set -euo pipefail
if [[ $# -gt 1 ]]; then
  echo 'usage: provision-tools.sh [FLAKE-PATH]' >&2
  exit 2
fi
script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
flake_path=${1:-"$(cd -- "$script_dir/../.." && pwd)"}
exec python3 - "$flake_path" <<'PY'
import os
import signal
import subprocess
import sys

process = None

def stop(signum, _frame):
    if process is not None:
        try:
            os.killpg(process.pid, signal.SIGKILL)
        except ProcessLookupError:
            pass
        process.wait()
    raise SystemExit(128 + signum)

signal.signal(signal.SIGTERM, stop)
signal.signal(signal.SIGINT, stop)
try:
    process = subprocess.Popen(
        ['nix', 'build', sys.argv[1] + '#midnight-tools', '--no-link',
         '--print-out-paths', '--max-jobs', '1', '--timeout', '600'],
        start_new_session=True)
    raise SystemExit(process.wait(timeout=660))
except subprocess.TimeoutExpired:
    os.killpg(process.pid, signal.SIGKILL)
    process.wait()
    print('Midnight tool provisioning deadline exceeded', file=sys.stderr)
    raise SystemExit(124)
except OSError:
    print('Cannot start Nix tool provisioning', file=sys.stderr)
    raise SystemExit(1)
PY
