#!/usr/bin/env bash
# Characterization + structural tests for product Optimize landings.
#
# Verifies shipped code:
#   - scripts/patch_blaster_optimize_product.py applies Options/Env/Basic patches
#   - No world-writable /tmp budget path in product Basic.lean
#   - optimizeBudget default 0; useLocalRewriteCache default false
#   - useRootRewriteCache default false and gates classifyOptimizeCacheTier
#   - fall-through form (useRoot && allFVarsInRoot); not third-mode .none Off
#   - stale pre-gate + third-mode trees re-apply
#   - no absolute /Users/angerman machine paths in productize script
#   - hermetic in-repo fixture for CI (no developer /tmp lake required)
#   - Lean NC hard-fails under CABOL_REQUIRE_BLASTER_LAKE when workdir missing
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
SCRATCH=${1:-${CABOL_PRODUCT_OPT_SCRATCH:-${TMPDIR:-/tmp}/cabol-product-opt-nc}}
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

# Lean NC requires a provisioned bank-04 lake workdir. Characterization
# (third-mode/stale/hermetic fixture) always runs and is what CI gates on.
# Hard-fail missing NC only when explicitly required — not bare CI=true
# (GitHub sets CI=true without bank-04 provision).
require_lake=0
if [ "${CABOL_REQUIRE_BLASTER_LAKE:-0}" = "1" ] \
   || [ "${CABOL_REQUIRE_BLASTER_LAKE:-}" = "true" ]; then
  require_lake=1
fi

# --- 1. Script exists ---
PATCH="$REPO_ROOT/scripts/patch_blaster_optimize_product.py"
[ -f "$PATCH" ] || fail "missing $PATCH"
if grep -qF '/Users/angerman' "$PATCH"; then
  fail "productize script still embeds absolute /Users/angerman path"
fi
pass "patch script present (no absolute machine paths)"

# --- 1b. Unit: product_complete rejects third-mode / unconditional ---
python3 - "$PATCH" <<'PY' | tee "$SCRATCH/product-complete-unit.log"
import importlib.util, re, sys
spec = importlib.util.spec_from_file_location("p", sys.argv[1])
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
opts = (
    "optimizeBudget : Nat := 0\n"
    "useLocalRewriteCache : Bool := false\n"
    "useRootRewriteCache : Bool := false\n"
)
basic = "cabolOptTickBudget\noptimizeTransitionCount\n"
env_uncond = """
rootRewriteCache : RewriteCacheMap
def classifyOptimizeCacheTier (a : Expr) : TranslateEnvT OptimizeCacheTier := do
  if !a.hasFVar then
    return .global
  else if (← allFVarsInRoot a) then
    return .root
  else if (← isGlobalContext) then
    return .global
useLocalRewriteCache
solverOptions.useRootRewriteCache
"""
env_third = """
rootRewriteCache : RewriteCacheMap
def classifyOptimizeCacheTier (a : Expr) : TranslateEnvT OptimizeCacheTier := do
  if !a.hasFVar then
    return .global
  else if (← allFVarsInRoot a) then
    if (← get).optEnv.options.solverOptions.useRootRewriteCache then
      return .root
    else
      return .none
  else if (← isGlobalContext) then
    return .global
useLocalRewriteCache
solverOptions.useRootRewriteCache
"""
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
solverOptions.useRootRewriteCache
"""
assert not m.product_complete(opts, env_uncond, basic), "uncond must fail"
assert not m.product_complete(opts, env_third, basic), "third-mode must fail"
assert m.classifier_is_third_mode(env_third)
assert m.product_complete(opts, env_ok, basic), "fall-through must pass"
up = m.force_upgrade_classifier(env_third)
assert m.classifier_is_fallthrough_gated(up), "force_upgrade must yield fall-through"
assert not m.classifier_is_third_mode(up)
print("ok: product_complete rejects third-mode/uncond; force_upgrade fall-through")
PY
pass "product_complete unit (third-mode rejected)"

# --- 2. Package source: hermetic fixture (CI) or live lake-cache ---
HERMETIC_FIXTURE="$REPO_ROOT/test/blaster_product_fixtures/product_gated"
BASE_BLASTER="$REPO_ROOT/.blaster-lake-cache/.lake/packages/Blaster"
if [ -d "$BASE_BLASTER/Blaster" ]; then
  PACKAGE_SRC="$BASE_BLASTER"
  PACKAGE_SRC_KIND=live-lake-cache
elif [ -d "$HERMETIC_FIXTURE/Blaster" ]; then
  PACKAGE_SRC="$HERMETIC_FIXTURE"
  PACKAGE_SRC_KIND=hermetic-fixture
else
  fail "no product Blaster package: need $BASE_BLASTER or $HERMETIC_FIXTURE"
fi
pass "package source: $PACKAGE_SRC_KIND ($PACKAGE_SRC)"

WORKDIR="$SCRATCH/blaster-pkg"
rm -rf "$WORKDIR"
mkdir -p "$WORKDIR"
cp -R "$PACKAGE_SRC/Blaster" "$WORKDIR/Blaster"

python3 "$PATCH" "$WORKDIR"
python3 "$PATCH" "$WORKDIR" | tee "$SCRATCH/reapply.txt"
assert_contains "$(cat "$SCRATCH/reapply.txt")" "already applied"
pass "patch idempotent"

OPTS=$(cat "$WORKDIR/Blaster/Command/Options.lean")
assert_contains "$OPTS" "optimizeBudget : Nat := 0"
assert_contains "$OPTS" "useLocalRewriteCache : Bool := false"
assert_contains "$OPTS" "useRootRewriteCache : Bool := false"
pass "Options defaults: budget 0, local cache off, root cache off"

SYN=$(cat "$WORKDIR/Blaster/Command/Syntax.lean")
assert_contains "$SYN" 'syntax "(optimize-budget:" num ")" : solveOption'
assert_contains "$SYN" "parseOptimizeBudget"
assert_contains "$SYN" "use-local-rewrite-cache"
pass "Syntax parsers for budget + local cache"

ENV_FILE="$WORKDIR/Blaster/Optimize/Env.lean"
[ -f "$ENV_FILE" ] || fail "missing $ENV_FILE"
for needle in \
  "rootRewriteCache : RewriteCacheMap" \
  "rootFVarIds : Std.HashSet FVarId" \
  "optimizeTransitionCount : Nat" \
  "def classifyOptimizeCacheTier" \
  "useLocalRewriteCache" \
  "solverOptions.useRootRewriteCache" \
  "def setRootFVarIdsFromCtx"
do
  if ! grep -qF -- "$needle" "$ENV_FILE"; then
    fail "Env.lean missing: $needle"
  fi
done
python3 - "$WORKDIR/Blaster/Optimize/Env.lean" "$PATCH" <<'PY'
import importlib.util, sys
from pathlib import Path
spec = importlib.util.spec_from_file_location("p", sys.argv[2])
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
env = Path(sys.argv[1]).read_text()
if m.classifier_is_unconditional_root(env):
    raise SystemExit("classifier still unconditional root")
if m.classifier_is_third_mode(env):
    raise SystemExit("classifier still third-mode")
if not m.classifier_is_fallthrough_gated(env):
    raise SystemExit("classifier missing fall-through gated form")
print("classifier fall-through gated ok")
PY
pass "Env root tier + gated classify present"

# bvar soft path (product default): isGenericParam returns false on Expr.bvar
# rather than throwEnvError. Residual CEK shapes require this; fail-loud is
# diagnostics-only opt-in, not product default. See patch_blaster_optimize_product.py.
if ! grep -qF '| Expr.bvar _ => return false' "$ENV_FILE"; then
  fail "Env.lean missing product soft bvar branch (isGenericParam)"
fi
if grep -qF 'isGenericParam: unexpected bound variable' "$ENV_FILE"; then
  fail "Env.lean still has hard-error bvar branch (product default is soft)"
fi
pass "bvar soft path (product default documented + characterized)"

BASIC=$(cat "$WORKDIR/Blaster/Optimize/Basic.lean")
assert_contains "$BASIC" "cabolOptTickBudget"
assert_contains "$BASIC" "CABOL opt budget exceeded"
assert_contains "$BASIC" "setRootFVarIdsFromCtx"
assert_contains "$BASIC" "optimizeTransitionCount"
assert_not_contains "$BASIC" "/tmp/cabol-bank04-opt-budget"
assert_not_contains "$BASIC" "/tmp/cabol-bank04-opt-counter"
assert_not_contains "$BASIC" "/tmp/cabol-bank04-opt-flags"
pass "Basic budget/abort product-clean (no /tmp control)"

# Live lake-cache re-patch when present
if [ "$PACKAGE_SRC_KIND" = "live-lake-cache" ]; then
  python3 "$PATCH" "$BASE_BLASTER" | tee "$SCRATCH/live-repatch.txt"
  LIVE_OPTS=$(cat "$BASE_BLASTER/Blaster/Command/Options.lean")
  assert_contains "$LIVE_OPTS" "useRootRewriteCache : Bool := false"
  LIVE_ENV=$(cat "$BASE_BLASTER/Blaster/Optimize/Env.lean")
  python3 - "$BASE_BLASTER/Blaster/Optimize/Env.lean" "$PATCH" <<'PY'
import importlib.util, sys
from pathlib import Path
spec = importlib.util.spec_from_file_location("p", sys.argv[2])
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
env = Path(sys.argv[1]).read_text()
assert m.classifier_is_fallthrough_gated(env)
assert not m.classifier_is_third_mode(env)
assert not m.classifier_is_unconditional_root(env)
print("live fall-through ok")
PY
  pass "live .blaster-lake-cache product package patched with root gate"
else
  pass "skip live lake-cache re-patch (hermetic fixture mode)"
fi

# --- 2b. Unconditional root stale tree must re-apply ---
STALE="$SCRATCH/stale-pre-gate"
rm -rf "$STALE"
mkdir -p "$STALE/Blaster/Command" "$STALE/Blaster/Optimize"
cp "$WORKDIR/Blaster/Command/Options.lean" "$STALE/Blaster/Command/"
cp "$WORKDIR/Blaster/Command/Syntax.lean" "$STALE/Blaster/Command/"
cp "$WORKDIR/Blaster/Optimize/Env.lean" "$STALE/Blaster/Optimize/"
cp "$WORKDIR/Blaster/Optimize/Basic.lean" "$STALE/Blaster/Optimize/"
cp "$WORKDIR/Blaster/Optimize/OptimizeStack.lean" "$STALE/Blaster/Optimize/"
python3 - "$STALE" <<'PY'
from pathlib import Path
import re, sys
root = Path(sys.argv[1])
opts = (root / "Blaster/Command/Options.lean").read_text()
opts2 = re.sub(
    r"\n  /-- When true, use the root-tier rewrite cache.*?\n  useRootRewriteCache : Bool := false\n",
    "\n",
    opts,
    count=1,
    flags=re.S,
)
if "useRootRewriteCache" in opts2:
    opts2 = opts2.replace("useRootRewriteCache : Bool := false\n", "")
(root / "Blaster/Command/Options.lean").write_text(opts2)
env = (root / "Blaster/Optimize/Env.lean").read_text()
env2 = re.sub(
    r"else if \(← get\)\.optEnv\.options\.solverOptions\.useRootRewriteCache && \(← allFVarsInRoot a\) then\n    return \.root\n",
    "else if (← allFVarsInRoot a) then\n    return .root\n",
    env,
    count=1,
)
if env2 == env:
    raise SystemExit("failed to inject unconditional root")
(root / "Blaster/Optimize/Env.lean").write_text(env2)
print("stale fixture written")
PY
python3 "$PATCH" "$STALE" | tee "$SCRATCH/stale-upgrade.txt"
if grep -qF 'already applied' "$SCRATCH/stale-upgrade.txt"; then
  fail "stale pre-gate tree reported already applied without upgrade"
fi
STALE_OPTS=$(cat "$STALE/Blaster/Command/Options.lean")
assert_contains "$STALE_OPTS" "useRootRewriteCache : Bool := false"
STALE_ENV=$(cat "$STALE/Blaster/Optimize/Env.lean")
python3 - "$STALE/Blaster/Optimize/Env.lean" "$PATCH" <<'PY'
import importlib.util, sys
from pathlib import Path
spec = importlib.util.spec_from_file_location("p", sys.argv[2])
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
env = Path(sys.argv[1]).read_text()
assert m.classifier_is_fallthrough_gated(env)
assert not m.classifier_is_unconditional_root(env)
print("stale upgraded to fall-through")
PY
pass "stale pre-gate tree re-applies root gate"

# --- 2c. Third-mode must re-apply (B.5 fall-through) ---
THIRD="$SCRATCH/third-mode"
rm -rf "$THIRD"
mkdir -p "$THIRD/Blaster/Command" "$THIRD/Blaster/Optimize"
cp "$WORKDIR/Blaster/Command/Options.lean" "$THIRD/Blaster/Command/"
cp "$WORKDIR/Blaster/Command/Syntax.lean" "$THIRD/Blaster/Command/"
cp "$WORKDIR/Blaster/Optimize/Env.lean" "$THIRD/Blaster/Optimize/"
cp "$WORKDIR/Blaster/Optimize/Basic.lean" "$THIRD/Blaster/Optimize/"
cp "$WORKDIR/Blaster/Optimize/OptimizeStack.lean" "$THIRD/Blaster/Optimize/"
python3 - "$THIRD" "$PATCH" <<'PY'
from pathlib import Path
import re, sys, importlib.util
root = Path(sys.argv[1])
spec = importlib.util.spec_from_file_location("p", sys.argv[2])
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
env = (root / "Blaster/Optimize/Env.lean").read_text()
env2 = re.sub(
    r"else if \(← get\)\.optEnv\.options\.solverOptions\.useRootRewriteCache && \(← allFVarsInRoot a\) then\n    return \.root\n",
    "else if (← allFVarsInRoot a) then\n"
    "    if (← get).optEnv.options.solverOptions.useRootRewriteCache then\n"
    "      return .root\n"
    "    else\n"
    "      return .none\n",
    env,
    count=1,
)
if env2 == env:
    raise SystemExit("failed to inject third-mode classifier")
(root / "Blaster/Optimize/Env.lean").write_text(env2)
o = (root / "Blaster/Command/Options.lean").read_text()
b = (root / "Blaster/Optimize/Basic.lean").read_text()
if m.product_complete(o, env2, b):
    raise SystemExit("product_complete must reject third-mode")
if not m.classifier_is_third_mode(env2):
    raise SystemExit("classifier_is_third_mode false after inject")
print("third-mode fixture: product_complete=False ok")
PY
python3 "$PATCH" "$THIRD" | tee "$SCRATCH/third-mode-upgrade.txt"
if grep -qF 'already applied' "$SCRATCH/third-mode-upgrade.txt"; then
  fail "third-mode tree reported already applied without upgrade"
fi
THIRD_ENV=$(cat "$THIRD/Blaster/Optimize/Env.lean")
python3 - "$THIRD/Blaster/Optimize/Env.lean" "$PATCH" <<'PY'
import importlib.util, sys
from pathlib import Path
spec = importlib.util.spec_from_file_location("p", sys.argv[2])
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
env = Path(sys.argv[1]).read_text()
if m.classifier_is_third_mode(env):
    raise SystemExit("third-mode upgrade left third-mode")
if not m.classifier_is_fallthrough_gated(env):
    raise SystemExit("third-mode upgrade missing fall-through")
print("third-mode upgraded to fall-through")
PY
pass "third-mode classifier re-applies to fall-through gate"

# Runner wiring
if ! grep -qF "patch_optimize_product" "$REPO_ROOT/scripts/run_blaster_manifest.sh"; then
  fail "runner missing patch_optimize_product"
fi
if ! grep -qF "patch_blaster_optimize_product.py" "$REPO_ROOT/scripts/run_blaster_manifest.sh"; then
  fail "runner missing patch_blaster_optimize_product.py"
fi
if ! grep -qF "rootRewriteCache := Std.HashMap.emptyWithCapacity" "$REPO_ROOT/scripts/run_blaster_manifest.sh"; then
  fail "runner checkpoint reset missing rootRewriteCache"
fi
if ! grep -qF "patch_bundle" "$REPO_ROOT/scripts/run_blaster_manifest.sh"; then
  fail "runner workspace cache missing patch_bundle digest"
fi
pass "runner wires product patch + checkpoint root cache reset + patch_bundle key"

# --- 3. Lean NC suite ---
BANK04=${CABOL_BANK04_WORKDIR:-/tmp/cabol-bank04-branch-diag-20260727/bank-04-lifecycle.blaster}
if [ -d "$BANK04/.lake/packages/Blaster" ] && command -v lake >/dev/null 2>&1; then
  echo "Running Lean NC suite in $BANK04"
  python3 "$PATCH" "$BANK04/.lake/packages/Blaster" || true

  cat > "$BANK04/CabolBlaster/ProductNcFalse.lean" <<'EOF'
import Blaster
set_option maxHeartbeats 2000000
theorem product_nc_false_nat : (0 : Nat) = 1 := by
  blaster (verbose: 1) (timeout: 10) (solve-result: 1)
theorem product_nc_false_prop : False := by
  blaster (verbose: 1) (timeout: 10) (solve-result: 1)
EOF

  cat > "$BANK04/CabolBlaster/ProductNcBudget.lean" <<'EOF'
import Blaster
set_option maxHeartbeats 2000000
theorem product_nc_budget_abort :
    ∀ (n : Nat), n + 0 = n := by
  blaster (only-optimize: 1) (optimize-budget: 1) (verbose: 1) (solve-result: 2)
EOF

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
  if [ "$require_lake" = "1" ]; then
    fail "Lean NC required (CABOL_REQUIRE_BLASTER_LAKE=1) but bank-04 workdir/lake missing (BANK04=$BANK04)"
  fi
  # Explicit non-silent skip: characterization already passed; NC is optional without provision.
  echo "ok: characterization complete without Lean NC (no bank-04 workdir/lake; set CABOL_REQUIRE_BLASTER_LAKE=1 to require NC)"
fi

echo -e "${GREEN}✓ product Optimize NC / characterization complete${NC}"
echo "logs under $SCRATCH"
