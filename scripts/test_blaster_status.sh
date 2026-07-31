#!/usr/bin/env bash
# Blaster status registry + anti-fake-close + vacuity + drift (no Lake required).
set -euo pipefail
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
SCRATCH=${1:-${CABOL_STATUS_SCRATCH:-${TMPDIR:-/tmp}/cabol-blaster-status}}
mkdir -p "$SCRATCH"
cd "$REPO_ROOT"

echo "== self-test =="
python3 scripts/blaster_status.py --self-test | tee "$SCRATCH/status-self-test.log"

echo "== write registry =="
python3 scripts/blaster_status.py --write | tee "$SCRATCH/status-write.log"
test -f lode/BLASTER_STATUS.json
test -f lode/BLASTER_STATUS.md

echo "== anti-fake-close =="
python3 scripts/blaster_status.py --check-anti-fake-close | tee "$SCRATCH/status-anti-fake-close.log"

echo "== vacuity =="
python3 scripts/blaster_status.py --check-vacuity | tee "$SCRATCH/vacuity.log"

echo "== drift (committed == regeneration) =="
python3 scripts/blaster_status.py --check-drift | tee "$SCRATCH/drift.log"

echo "== idempotent rewrite =="
python3 scripts/blaster_status.py --write >/dev/null
# generatedAt changes; compare fixture payload only via check-drift logic
python3 scripts/blaster_status.py --check-drift

# Count fixtures
n=$(python3 -c "import json; print(len(json.load(open('lode/BLASTER_STATUS.json'))['fixtures']))")
if [ "$n" != "24" ]; then
  echo "FAIL: expected 24 fixtures, got $n" >&2
  exit 1
fi
echo "ok: 24 fixtures in registry"

# Refinement without lift must not product-close; Isolation A direct is exact
python3 - <<'PY'
import json
from pathlib import Path
reg = json.loads(Path("lode/BLASTER_STATUS.json").read_text())
closed = sum(1 for r in reg["fixtures"] if r["productClosed"])
if closed != reg.get("productClosedCount"):
    raise SystemExit(f"FAIL productClosedCount mismatch {closed}")
iso_a = {
    "bank-01-deposit","bank-04-lifecycle","bank-05-misconfiguration",
    "bank-07-no-mint-no-problem","bank-08-self-collision","bank-09-twin-bank",
    "bank-10-transfer",
}
for r in reg["fixtures"]:
    if r["productPath"] == "refinement" and r["productClosed"] and not r.get("universalLift"):
        raise SystemExit(f"FAIL fake-close refinement {r['id']}")
    if r.get("vacuousModel") and r["productClosed"]:
        raise SystemExit(f"FAIL vacuous productClosed {r['id']}")
    if r.get("pureAcceptResidual") and r["id"].startswith("bank-") and r["productClosed"]:
        raise SystemExit(f"FAIL pure ACCEPT productClosed {r['id']}")
    if r["id"] in iso_a and r["productClosed"]:
        if r["productPath"] != "direct" or r.get("fidelity") != "exact":
            raise SystemExit(f"FAIL Isolation A shape {r['id']}")
        if r.get("residualStrength") != "isolationA-counts":
            raise SystemExit(f"FAIL residualStrength {r['id']}")
        if r.get("universalLift"):
            raise SystemExit(f"FAIL Isolation A with theatrical universalLift {r['id']}")
print(f"ok: registry policy invariants (productClosedCount={closed}/24)")
PY

echo "✓ blaster status gates complete"
