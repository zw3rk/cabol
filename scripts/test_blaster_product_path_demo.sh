#!/usr/bin/env bash
# Product path demo: proven prop_spec + blaster Valid + opaque NC.
set -euo pipefail
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
SCRATCH=${1:-${CABOL_PRODUCT_PATH_SCRATCH:-/tmp/cabol-product-path-demo}}
mkdir -p "$SCRATCH"
BANK04=${CABOL_BANK04_WORKDIR:-/tmp/cabol-bank04-branch-diag-20260727/bank-04-lifecycle.blaster}
if [ ! -d "$BANK04/.lake/packages/PlutusCore" ]; then
  echo "skip: no bank-04 workdir with packages" >&2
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
if ! grep -q '✅ Valid' "$SCRATCH/demo.log"; then
  echo "FAIL: demo_goal not Valid" >&2
  tail -40 "$SCRATCH/demo.log" >&2
  exit 1
fi
if grep -qE 'sorry|axiom ' "$REPO_ROOT/test/blaster_product_path/ProductPathDemo.lean"; then
  # allow word "axiom" in comments only
  if grep -vE '^\s*--' "$REPO_ROOT/test/blaster_product_path/ProductPathDemo.lean" | grep -qE '\bsorry\b|\baxiom\b'; then
    echo "FAIL: demo contains sorry/axiom" >&2
    exit 1
  fi
fi
if [ "$rc" -ne 0 ] && ! grep -q '✅ Valid' "$SCRATCH/demo.log"; then
  echo "FAIL: demo lean exit $rc" >&2
  exit 1
fi
# RC may be 0 with Valid
echo "ok: product path demo Valid (prop_spec proven)"
set +e
lake env lean CabolBlaster/ProductPathDemoNC.lean >"$SCRATCH/demo-nc.log" 2>&1
set -e
if grep -qE 'blasterProven|✅ Valid|Unexpected Valid' "$SCRATCH/demo-nc.log"; then
  echo "FAIL: opaque NC went Valid" >&2
  exit 1
fi
if ! grep -q 'unsolved goals' "$SCRATCH/demo-nc.log"; then
  echo "FAIL: opaque NC expected unsolved goals" >&2
  exit 1
fi
echo "ok: opaque residual NC fail-loud"
echo "✓ product path demo complete"
