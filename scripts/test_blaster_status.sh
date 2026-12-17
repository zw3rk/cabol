#!/usr/bin/env bash
# Blaster status registry + anti-fake-close + vacuity + drift (no Lake required).
set -euo pipefail
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
SCRATCH=${1:-${CABOL_STATUS_SCRATCH:-${TMPDIR:-/tmp}/cabol-blaster-status}}
mkdir -p "$SCRATCH"
cd "$REPO_ROOT"

status_digest() {
  python3 - <<'PY'
import hashlib
from pathlib import Path

digest = hashlib.sha256(b"cabol.blaster-status-files/v1\0")
for name in ("lode/BLASTER_STATUS.json", "lode/BLASTER_STATUS.md"):
    content = Path(name).read_bytes()
    digest.update(len(content).to_bytes(8, "big"))
    digest.update(content)
print(digest.hexdigest())
PY
}

before_status=$(status_digest)

echo "== self-test =="
python3 scripts/blaster_status.py --self-test | tee "$SCRATCH/status-self-test.log"

echo "== recorded drift (tracked proof bundle and ledger) =="
python3 scripts/blaster_status.py --check-recorded | tee "$SCRATCH/drift.log"
test -f lode/BLASTER_STATUS.json
test -f lode/BLASTER_STATUS.md

echo "== anti-fake-close =="
python3 scripts/blaster_status.py --check-anti-fake-close | tee "$SCRATCH/status-anti-fake-close.log"

echo "== vacuity =="
python3 scripts/blaster_status.py --check-vacuity | tee "$SCRATCH/vacuity.log"

# Count fixtures
n=$(python3 -c "import json; print(len(json.load(open('lode/BLASTER_STATUS.json'))['fixtures']))")
if [ "$n" != "24" ]; then
  echo "FAIL: expected 24 fixtures, got $n" >&2
  exit 1
fi
echo "ok: 24 fixtures in registry"

# Residual without lift must not be productClosed
python3 - <<'PY'
import json
from pathlib import Path
reg = json.loads(Path("lode/BLASTER_STATUS.json").read_text())
residual = {
    "bank-01-deposit","bank-04-lifecycle","bank-05-misconfiguration",
    "bank-07-no-mint-no-problem","bank-08-self-collision","bank-09-twin-bank",
    "bank-10-transfer",
}

for r in reg["fixtures"]:
    if r["id"] in residual and r["productClosed"] and not r.get("universalLift"):
        raise SystemExit(f"FAIL fake-close {r['id']}")
    if r.get("vacuousModel") and r["productClosed"]:
        raise SystemExit(f"FAIL vacuous productClosed {r['id']}")
print("ok: registry policy invariants")
PY

after_status=$(status_digest)
if [ "$before_status" != "$after_status" ]; then
  echo "FAIL: test-blaster-status modified its tracked status inputs" >&2
  exit 1
fi
echo "ok: status gate is read-only"

echo "✓ blaster status gates complete"
