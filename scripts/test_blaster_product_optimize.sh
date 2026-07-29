#!/usr/bin/env bash
# Characterization + structural tests for product Optimize landings.
#
# Verifies shipped code:
#   - scripts/patch_blaster_optimize_product.py applies Options/Env/Basic patches
#   - No world-writable /tmp budget path in product Basic.lean
#   - optimizeBudget default 0; useLocalRewriteCache default false
#   - rootRewriteCache + classifyOptimizeCacheTier present
#   - abort path raises CABOL opt budget exceeded (structured error text)
#   - runner always invokes patch_optimize_product
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
SCRATCH=${1:-${CABOL_PRODUCT_OPT_SCRATCH:-/tmp/cabol-product-opt-nc}}
mkdir -p "$SCRATCH"

RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'

fail() { echo -e "${RED}FAIL:${NC} $*" >&2; exit 1; }
pass() { echo -e "${GREEN}ok:${NC} $*"; }

assert_contains() {
  local hay="$1" needle="$2"
  if ! printf '%s' "$hay" | grep -qF -- "$needle"; then
    fail "expected to contain: $needle"
  fi
}

assert_not_contains() {
  local hay="$1" needle="$2"
  if printf '%s' "$hay" | grep -qF -- "$needle"; then
    fail "expected NOT to contain: $needle"
  fi
}

# --- 1. Script exists and is executable path ---
PATCH="$REPO_ROOT/scripts/patch_blaster_optimize_product.py"
[ -f "$PATCH" ] || fail "missing $PATCH"
pass "patch script present"

# --- 2. Apply to a disposable copy of product Blaster baseline ---
BASE_BLASTER="$REPO_ROOT/.blaster-lake-cache/.lake/packages/Blaster"
if [ ! -d "$BASE_BLASTER/Blaster" ]; then
  fail "product Blaster package missing at $BASE_BLASTER (need lake cache)"
fi

# Work on a clean baseline: if already patched, re-copy from git index if possible,
# else use current (idempotent re-apply).
WORKDIR="$SCRATCH/blaster-pkg"
rm -rf "$WORKDIR"
mkdir -p "$WORKDIR"
# Prefer unpatched baseline if we stashed one; else copy current package sources only.
if [ -d "$SCRATCH/product-baselines" ] && [ -f "$SCRATCH/product-baselines/Options.lean" ]; then
  mkdir -p "$WORKDIR/Blaster/Command" "$WORKDIR/Blaster/Optimize"
  cp "$SCRATCH/product-baselines/Options.lean" "$WORKDIR/Blaster/Command/"
  cp "$SCRATCH/product-baselines/Syntax.lean" "$WORKDIR/Blaster/Command/"
  cp "$SCRATCH/product-baselines/Env.lean" "$WORKDIR/Blaster/Optimize/"
  cp "$SCRATCH/product-baselines/Basic.lean" "$WORKDIR/Blaster/Optimize/"
  cp "$SCRATCH/product-baselines/OptimizeStack.lean" "$WORKDIR/Blaster/Optimize/"
else
  # Copy only the five product files from live tree, then strip product markers
  # by requiring the live tree already has them (verify in place).
  cp -R "$BASE_BLASTER/Blaster" "$WORKDIR/Blaster"
fi

python3 "$PATCH" "$WORKDIR"
python3 "$PATCH" "$WORKDIR" | tee "$SCRATCH/reapply.txt"
assert_contains "$(cat "$SCRATCH/reapply.txt")" "already applied"
pass "patch idempotent"

OPTS=$(cat "$WORKDIR/Blaster/Command/Options.lean")
assert_contains "$OPTS" "optimizeBudget : Nat := 0"
assert_contains "$OPTS" "useLocalRewriteCache : Bool := false"
pass "Options defaults: budget 0, local cache off"

SYN=$(cat "$WORKDIR/Blaster/Command/Syntax.lean")
assert_contains "$SYN" 'syntax "(optimize-budget:" num ")" : solveOption'
assert_contains "$SYN" "parseOptimizeBudget"
assert_contains "$SYN" "use-local-rewrite-cache"
pass "Syntax parsers for budget + local cache"

ENV=$(cat "$WORKDIR/Blaster/Optimize/Env.lean")
assert_contains "$ENV" "rootRewriteCache : RewriteCacheMap"
assert_contains "$ENV" "rootFVarIds : Std.HashSet FVarId"
assert_contains "$ENV" "optimizeTransitionCount : Nat"
assert_contains "$ENV" "def classifyOptimizeCacheTier"
assert_contains "$ENV" "useLocalRewriteCache"
assert_contains "$ENV" "def setRootFVarIdsFromCtx"
pass "Env root tier + classify present"

BASIC=$(cat "$WORKDIR/Blaster/Optimize/Basic.lean")
assert_contains "$BASIC" "cabolOptTickBudget"
assert_contains "$BASIC" "CABOL opt budget exceeded"
assert_contains "$BASIC" "setRootFVarIdsFromCtx"
assert_contains "$BASIC" "optimizeTransitionCount"
# Product must not control proof budget via world-writable /tmp paths
assert_not_contains "$BASIC" "/tmp/cabol-bank04-opt-budget"
assert_not_contains "$BASIC" "/tmp/cabol-bank04-opt-counter"
assert_not_contains "$BASIC" "/tmp/cabol-bank04-opt-flags"
pass "Basic budget/abort product-clean (no /tmp control)"

# Live product cache must match
LIVE_BASIC=$(cat "$BASE_BLASTER/Blaster/Optimize/Basic.lean")
assert_contains "$LIVE_BASIC" "cabolOptTickBudget"
assert_not_contains "$LIVE_BASIC" "/tmp/cabol-bank04-opt-budget"
LIVE_OPTS=$(cat "$BASE_BLASTER/Blaster/Command/Options.lean")
assert_contains "$LIVE_OPTS" "optimizeBudget : Nat := 0"
pass "live .blaster-lake-cache product package patched"

# Runner wiring (grep file directly — avoid huge bash string edge cases)
if ! grep -qF "patch_optimize_product" "$REPO_ROOT/scripts/run_blaster_manifest.sh"; then
  fail "runner missing patch_optimize_product"
fi
if ! grep -qF "patch_blaster_optimize_product.py" "$REPO_ROOT/scripts/run_blaster_manifest.sh"; then
  fail "runner missing patch_blaster_optimize_product.py"
fi
if ! grep -qF "rootRewriteCache := Std.HashMap.emptyWithCapacity" "$REPO_ROOT/scripts/run_blaster_manifest.sh"; then
  fail "runner checkpoint reset missing rootRewriteCache"
fi
pass "runner wires product patch + checkpoint root cache reset"

# --- 3. Lean NC suite when bank-04 workspace is available ---
BANK04=${CABOL_BANK04_WORKDIR:-/tmp/cabol-bank04-branch-diag-20260727/bank-04-lifecycle.blaster}
if [ -d "$BANK04/.lake/packages/Blaster" ] && command -v lake >/dev/null 2>&1; then
  echo "Running Lean NC suite in $BANK04"
  python3 "$PATCH" "$BANK04/.lake/packages/Blaster" || true

  # Ensure NC modules exist (copy from repo fixtures if we ship them)
  FIX_DIR="$REPO_ROOT/test/blaster_nc"
  if [ -d "$FIX_DIR" ]; then
    cp -f "$FIX_DIR"/*.lean "$BANK04/CabolBlaster/" 2>/dev/null || true
  fi

  # Minimal false-goal NC (no residual): must Falsify, never Valid
  cat > "$BANK04/CabolBlaster/ProductNcFalse.lean" <<'EOF'
import Blaster
set_option maxHeartbeats 2000000
theorem product_nc_false_nat : (0 : Nat) = 1 := by
  blaster (verbose: 1) (timeout: 10) (solve-result: 1)
theorem product_nc_false_prop : False := by
  blaster (verbose: 1) (timeout: 10) (solve-result: 1)
EOF

  # Budget abort NC: only-optimize with tiny budget on a recursive-shaped goal.
  # Expect error containing "CABOL opt budget exceeded", not Valid.
  cat > "$BANK04/CabolBlaster/ProductNcBudget.lean" <<'EOF'
import Blaster
set_option maxHeartbeats 2000000
-- Force Optimize work; tiny budget must abort (error), never Valid.
theorem product_nc_budget_abort :
    ∀ (n : Nat), n + 0 = n := by
  blaster (only-optimize: 1) (optimize-budget: 1) (verbose: 1) (solve-result: 2)
EOF

  # Opaque residual NC if Prepared is present
  if [ -f "$BANK04/CabolBlaster/Prepared.lean" ]; then
    cat > "$BANK04/CabolBlaster/ProductNcOpaque.lean" <<'EOF'
import Blaster
import PlutusCore.UPLC.Utils
import CardanoLedgerApi.V3
import CabolBlaster.Prepared
set_option maxHeartbeats 2000000
open CardanoLedgerApi.V3
open PlutusCore.UPLC.Utils
noncomputable opaque product_nc_opaque
    (ctx : ScriptContext) : PlutusCore.UPLC.CekMachine.State :=
  applied_bank_04_lifecycle_forged_account_defect.prop ctx
theorem product_nc_opaque_not_valid (ctx : ScriptContext) :
    isSuccessful (product_nc_opaque ctx) := by
  blaster (verbose: 1) (timeout: 30) (solve-result: 2)
EOF
  fi

  (
    cd "$BANK04"
    set +e
    lake env lean CabolBlaster/ProductNcFalse.lean >"$SCRATCH/nc-false.log" 2>&1
    set -e
    if grep -qE 'blasterProven|Unexpected Valid|✅ Valid' "$SCRATCH/nc-false.log"; then
      fail "false goal produced Valid/blasterProven — see $SCRATCH/nc-false.log"
    fi
    if grep -qF '✅ Expected Falsified' "$SCRATCH/nc-false.log"; then
      pass "false goals → Expected Falsified (never Valid)"
    else
      tail -40 "$SCRATCH/nc-false.log"
      fail "false NC missing Expected Falsified"
    fi

    set +e
    lake env lean CabolBlaster/ProductNcBudget.lean >"$SCRATCH/nc-budget.log" 2>&1
    set -e
    if grep -qE 'blasterProven|Unexpected Valid|✅ Valid' "$SCRATCH/nc-budget.log"; then
      fail "budget abort path reported Valid — see $SCRATCH/nc-budget.log"
    fi
    if grep -qF 'CABOL opt budget exceeded' "$SCRATCH/nc-budget.log"; then
      pass "budget abort raises structured error (not Valid)"
    else
      tail -30 "$SCRATCH/nc-budget.log"
      fail "budget abort did not fire with structured error"
    fi

    if [ -f CabolBlaster/ProductNcOpaque.lean ]; then
      set +e
      lake env lean CabolBlaster/ProductNcOpaque.lean >"$SCRATCH/nc-opaque.log" 2>&1
      set -e
      if grep -qE 'blasterProven|Unexpected Valid|✅ Valid' "$SCRATCH/nc-opaque.log"; then
        fail "opaque residual went Valid — soundness bug; see $SCRATCH/nc-opaque.log"
      fi
      if grep -qF 'unsolved goals' "$SCRATCH/nc-opaque.log"; then
        pass "opaque residual → Undetermined/unsolved (no blasterProven)"
      else
        tail -40 "$SCRATCH/nc-opaque.log"
        fail "opaque NC expected unsolved goals"
      fi
    fi
  )
else
  echo "skip Lean NC (no bank-04 workdir or lake): structural tests only"
fi

echo -e "${GREEN}✓ product Optimize NC / characterization complete${NC}"
echo "logs under $SCRATCH"
