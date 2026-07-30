#!/usr/bin/env bash
# Product path demo: proven prop_spec + exact model closer + opaque NC.
set -euo pipefail
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
SCRATCH=${1:-${CABOL_PRODUCT_PATH_SCRATCH:-${TMPDIR:-/tmp}/cabol-product-path-demo}}
mkdir -p "$SCRATCH"

# Structural closer check always runs (no Lake required).
python3 "$REPO_ROOT/scripts/check_blaster_axiom_allowlist.py" \
  | tee "$SCRATCH/allowlist.log"

BANK04=${CABOL_BANK04_WORKDIR:-/tmp/cabol-bank04-branch-diag-20260727/bank-04-lifecycle.blaster}
require_lake=0
if [ "${CI:-}" = "true" ] || [ "${CABOL_REQUIRE_BLASTER_LAKE:-0}" = "1" ] \
   || [ "${CABOL_REQUIRE_BLASTER_LAKE:-}" = "true" ]; then
  require_lake=1
fi

if [ ! -d "$BANK04/.lake/packages/PlutusCore" ]; then
  if [ "$require_lake" = "1" ]; then
    echo "FAIL: bank-04 workdir with packages required in CI/strict mode: $BANK04" >&2
    echo "Set CABOL_BANK04_WORKDIR or provision a lake project." >&2
    exit 1
  fi
  echo "skip lean demo: no bank-04 workdir with packages (set CABOL_REQUIRE_BLASTER_LAKE=1 to fail)" >&2
  echo "ok: structural product-path allowlist only"
  exit 0
fi

if ! command -v lake >/dev/null 2>&1; then
  if [ "$require_lake" = "1" ]; then
    echo "FAIL: lake required in CI/strict mode" >&2
    exit 1
  fi
  echo "skip lean demo: lake not found"
  exit 0
fi

# Ensure residual eq lemmas present
python3 "$REPO_ROOT/scripts/patch_blaster_residual_eq_lemmas.py" "$BANK04/.lake/packages" || true
python3 "$REPO_ROOT/scripts/patch_blaster_reduction_core.py" "$BANK04/.lake/packages" || true
cp "$REPO_ROOT/test/blaster_product_path/"*.lean "$BANK04/CabolBlaster/"
cd "$BANK04"
set +e
lake env lean CabolBlaster/ProductPathDemo.lean >"$SCRATCH/demo.log" 2>&1
rc=$?
set -e
# Product closer is exact after prop_spec — Valid/blasterProven is not required.
if [ "$rc" -ne 0 ]; then
  echo "FAIL: demo lean exit $rc" >&2
  tail -40 "$SCRATCH/demo.log" >&2
  exit 1
fi
if grep -qE 'blasterProven' "$SCRATCH/demo.log"; then
  echo "FAIL: demo used blasterProven (tautology closer must be exact)" >&2
  tail -40 "$SCRATCH/demo.log" >&2
  exit 1
fi
if grep -vE '^\s*--' "$REPO_ROOT/test/blaster_product_path/ProductPathDemo.lean" \
     | grep -qE '^\s*(sorry|admit)\b|^\s*axiom\s+\w'; then
  echo "FAIL: demo contains sorry/axiom/admit tactic" >&2
  exit 1
fi
echo "ok: product path demo typechecks (prop_spec + exact, no blasterProven)"
set +e
lake env lean CabolBlaster/ProductPathDemoNC.lean >"$SCRATCH/demo-nc.log" 2>&1
set -e
if grep -qE 'blasterProven|✅ Valid|Unexpected Valid' "$SCRATCH/demo-nc.log"; then
  echo "FAIL: opaque NC went Valid" >&2
  exit 1
fi
if ! grep -q 'unsolved goals' "$SCRATCH/demo-nc.log"; then
  echo "FAIL: opaque NC expected unsolved goals" >&2
  tail -40 "$SCRATCH/demo-nc.log" >&2
  exit 1
fi
echo "ok: opaque residual NC fail-loud"
echo "✓ product path demo complete"
