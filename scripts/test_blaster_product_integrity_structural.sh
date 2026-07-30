#!/usr/bin/env bash
# Always-on structural Blaster product integrity (no Lake / lake-cache required).
set -euo pipefail
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
SCRATCH=${1:-${CABOL_PRODUCT_INTEGRITY_SCRATCH:-${TMPDIR:-/tmp}/cabol-product-integrity}}
mkdir -p "$SCRATCH"

echo "== axiom allowlist =="
python3 "$REPO_ROOT/scripts/check_blaster_axiom_allowlist.py" --self-test \
  | tee "$SCRATCH/axiom-self-test.log"
python3 "$REPO_ROOT/scripts/check_blaster_axiom_allowlist.py" \
  | tee "$SCRATCH/axiom-check.log"

echo "== productize script hygiene =="
PATCH="$REPO_ROOT/scripts/patch_blaster_optimize_product.py"
if grep -qF '/Users/angerman' "$PATCH"; then
  echo "FAIL: absolute /Users/angerman path in productize" >&2
  exit 1
fi
python3 - <<'PY' "$PATCH" | tee "$SCRATCH/product-complete-unit.log"
import importlib.util, re, sys
from pathlib import Path
spec = importlib.util.spec_from_file_location("p", sys.argv[1])
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
opts_stale = "optimizeBudget : Nat := 0\nuseLocalRewriteCache : Bool := false\n"
env_stale = """
rootRewriteCache : RewriteCacheMap
def classifyOptimizeCacheTier (a : Expr) : TranslateEnvT OptimizeCacheTier := do
  if !a.hasFVar then
    return .global
  else if (← allFVarsInRoot a) then
    return .root
  else if (← isGlobalContext) then
    return .global
"""
basic_ok = "cabolOptTickBudget\noptimizeTransitionCount\n"
assert not m.product_complete(opts_stale, env_stale, basic_ok)
opts_ok = opts_stale + "useRootRewriteCache : Bool := false\n"
env_ok = """
rootRewriteCache : RewriteCacheMap
def classifyOptimizeCacheTier (a : Expr) : TranslateEnvT OptimizeCacheTier := do
  if !a.hasFVar then
    return .global
  else if (← get).optEnv.options.solverOptions.useRootRewriteCache && (← allFVarsInRoot a) then
    return .root
  else if (← isGlobalContext) then
    return .global
useLocalRewriteCache
"""
assert m.product_complete(opts_ok, env_ok, basic_ok)
up = m.force_upgrade_classifier(env_stale)
assert "useRootRewriteCache" in up
assert not re.search(r"else if \(← allFVarsInRoot a\) then\s*\n\s*return \.root", up)
print("ok: product_complete rejects stale unconditional root; upgrades gate")
PY

echo "== generator heartbeats finite =="
if ! grep -qF 'set_option maxHeartbeats 40000000' "$REPO_ROOT/src/blaster_gen.ml"; then
  echo "FAIL: expected finite maxHeartbeats 40000000 in blaster_gen.ml" >&2
  exit 1
fi
if grep -qE 'set_option maxHeartbeats 0' "$REPO_ROOT/src/blaster_gen.ml"; then
  echo "FAIL: blaster_gen still emits maxHeartbeats 0" >&2
  exit 1
fi
echo "ok: blaster_gen finite heartbeats"

echo "== runner refuses unbounded lake without opt-in =="
if ! grep -qF 'BLASTER_ALLOW_UNBOUNDED_LAKE' "$REPO_ROOT/scripts/run_blaster_manifest.sh"; then
  echo "FAIL: runner missing BLASTER_ALLOW_UNBOUNDED_LAKE hard-error path" >&2
  exit 1
fi
if ! grep -qF 'patch_bundle' "$REPO_ROOT/scripts/run_blaster_manifest.sh"; then
  echo "FAIL: workspace cache key missing patch_bundle digest" >&2
  exit 1
fi
echo "ok: runner watchdog + patch-bundle cache key"

echo "✓ product integrity structural complete"
