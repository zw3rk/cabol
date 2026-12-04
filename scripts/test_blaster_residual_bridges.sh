#!/usr/bin/env bash
# Characterization tests for residual bridge library + coverage fail-loud.
set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
SCRATCH=${1:-${CABOL_BRIDGES_SCRATCH:-/tmp/cabol-bridges}}
mkdir -p "$SCRATCH"

RED='\033[0;31m'
GREEN='\033[0;32m'
NC='\033[0m'
fail() { echo -e "${RED}FAIL:${NC} $*" >&2; exit 1; }
pass() { echo -e "${GREEN}ok:${NC} $*"; }

PATCH="$REPO_ROOT/scripts/patch_blaster_residual_bridges.py"
CHECK="$REPO_ROOT/scripts/check_residual_bridge_coverage.py"
[ -f "$PATCH" ] || fail "missing $PATCH"
[ -f "$CHECK" ] || fail "missing $CHECK"

# Prefer live lake-cache packages
PKG_ROOT="$REPO_ROOT/.blaster-lake-cache/.lake/packages"
if [ ! -d "$PKG_ROOT/PlutusCore" ] || [ ! -d "$PKG_ROOT/CardanoLedgerApi" ]; then
  fail "lake-cache packages missing under $PKG_ROOT"
fi

# Work on a disposable copy of the four files we patch
WORKDIR="$SCRATCH/pkgs"
rm -rf "$WORKDIR"
mkdir -p "$WORKDIR/PlutusCore/PlutusCore/Data" \
         "$WORKDIR/CardanoLedgerApi/CardanoLedgerApi/IsData" \
         "$WORKDIR/CardanoLedgerApi/CardanoLedgerApi/V3" \
         "$WORKDIR/CardanoLedgerApi/CardanoLedgerApi/V1"
cp "$PKG_ROOT/PlutusCore/PlutusCore/Data/Lemmas.lean" "$WORKDIR/PlutusCore/PlutusCore/Data/"
cp "$PKG_ROOT/CardanoLedgerApi/CardanoLedgerApi/IsData/Class.lean" "$WORKDIR/CardanoLedgerApi/CardanoLedgerApi/IsData/"
cp "$PKG_ROOT/CardanoLedgerApi/CardanoLedgerApi/V3/Contexts.lean" "$WORKDIR/CardanoLedgerApi/CardanoLedgerApi/V3/"
cp "$PKG_ROOT/CardanoLedgerApi/CardanoLedgerApi/V1/Value.lean" "$WORKDIR/CardanoLedgerApi/CardanoLedgerApi/V1/"

# If live already patched, strip markers by using pre-patch content is hard;
# applying twice must be idempotent.
python3 "$PATCH" "$WORKDIR" | tee "$SCRATCH/apply1.log"
python3 "$PATCH" "$WORKDIR" | tee "$SCRATCH/apply2.log"
grep -q "already\|patched\|wrote" "$SCRATCH/apply2.log" || fail "second apply produced no status"

for needle in equalsData_true_iff unConstrData_constrData toData_integer_inj tryCatchSome_ok \
              unConstrData_toData_scriptContext lovelaceOf_singleton lovelaceOf_singleton; do
  if ! grep -rqF "$needle" "$WORKDIR"; then
    fail "bridge lemma missing after patch: $needle"
  fi
done
pass "bridge lemmas present after patch"

# Live lake-cache must also have bridges (product path)
python3 "$PATCH" "$PKG_ROOT" | tee "$SCRATCH/apply-live.log"
MANIFEST="$PKG_ROOT/cabol-residual-bridges.json"
[ -f "$MANIFEST" ] || fail "missing coverage manifest $MANIFEST"
pass "coverage manifest written"

# Bank-04 residual census (from known prop-body stats)
CENSUS="$SCRATCH/bank-04-census.txt"
cat > "$CENSUS" <<'EOF'
# bank-04 residual census (from PropBodyInspect 2026-07-29)
104	PlutusCore.UPLC.Term.BuiltinFun.UnConstrData
41	PlutusCore.UPLC.Term.BuiltinFun.EqualsData
10	PlutusCore.UPLC.Term.BuiltinFun.UnMapData
3	PlutusCore.UPLC.Term.BuiltinFun.UnListData
15	PlutusCore.UPLC.Term.BuiltinFun.UnIData
8	CardanoLedgerApi.IsData.Class.IsData.toData
4	PlutusCore.UPLC.Term.BuiltinFun.HeadList
4	PlutusCore.UPLC.Term.BuiltinFun.TailList
4	PlutusCore.UPLC.Term.BuiltinFun.NullList
EOF
cp "$CENSUS" "$(dirname "$SCRATCH")/bank-04-census.txt" 2>/dev/null || true
# also write plan-required path under implementer scratch parent if provided
python3 "$CHECK" --manifest "$MANIFEST" --census "$CENSUS" | tee "$SCRATCH/coverage-ok.log"
pass "bank-04 residual census covered"

# Fail-loud: invent an unbridged critical builtin
BAD_CENSUS="$SCRATCH/bad-census.txt"
cat > "$BAD_CENSUS" <<'EOF'
5	PlutusCore.UPLC.Term.BuiltinFun.UnConstrData
3	PlutusCore.UPLC.Term.BuiltinFun.UnBData
EOF
# UnBData is critical; ensure it is in CRITICAL set — if bridged via unBData_rfl it should pass.
# Force a synthetic builtin not in the library by temporarily using EqualsData with empty bridges.
# Instead: check a made-up critical by editing a temp manifest without EqualsData bridges.
BAD_MANIFEST="$SCRATCH/bad-manifest.json"
python3 - <<PY
import json
from pathlib import Path
m=json.loads(Path("$MANIFEST").read_text())
m["bridges"]=[b for b in m["bridges"] if b["builtin"]!="EqualsData"]
Path("$BAD_MANIFEST").write_text(json.dumps(m, indent=2))
PY
BAD_EQ="$SCRATCH/eq-only-census.txt"
echo "9	PlutusCore.UPLC.Term.BuiltinFun.EqualsData" > "$BAD_EQ"
if python3 "$CHECK" --manifest "$BAD_MANIFEST" --census "$BAD_EQ" >"$SCRATCH/coverage-fail.log" 2>&1; then
  fail "coverage checker should fail-loud on unbridged EqualsData"
fi
grep -q "FAIL" "$SCRATCH/coverage-fail.log" || fail "coverage fail log missing FAIL"
pass "coverage fail-loud on missing EqualsData bridge"

# Lean unit theorems when bank-04 workspace + lake available
BANK04=${CABOL_BANK04_WORKDIR:-/tmp/cabol-bank04-branch-diag-20260727/bank-04-lifecycle.blaster}
if [ -d "$BANK04/.lake/packages/PlutusCore" ] && command -v lake >/dev/null 2>&1; then
  python3 "$PATCH" "$BANK04/.lake/packages" | tee "$SCRATCH/apply-bank04.log"
  cat > "$BANK04/CabolBlaster/BridgeUnit.lean" <<'EOF'
import PlutusCore.Data
import PlutusCore.Data.Lemmas
import CardanoLedgerApi.IsData.Class
import CardanoLedgerApi.V1.Value
import CardanoLedgerApi.V3

open PlutusCore.Data
open PlutusCore.Integer (Integer)
open CardanoLedgerApi.IsData.Class
open CardanoLedgerApi.V1.Value
open CardanoLedgerApi.V3

-- Drive shipped bridge lemmas (not re-implemented here).
example : equalsData (Data.I 1) (Data.I 1) = true := equalsData_refl _
example : equalsData (Data.I 1) (Data.I 2) = false := by native_decide
example (h : equalsData (Data.I 3) (Data.I 3) = true) : Data.I 3 = Data.I 3 :=
  eq_of_equalsData h
example : unConstrData (constrData 0 [Data.I 1]) = pure ((0 : Integer), [Data.I 1]) :=
  unConstrData_constrData 0 _
example : unIData (iData (7 : Integer)) = pure (7 : Integer) := unIData_iData _
example : lovelaceOf (singleton adaSymbol adaToken (42 : Integer)) = (42 : Integer) :=
  lovelaceOf_singleton _
example (a b : Integer) (h : IsData.toData a = IsData.toData b) : a = b :=
  toData_integer_inj a b h
EOF
  (
    cd "$BANK04"
    set +e
    lake env lean CabolBlaster/BridgeUnit.lean >"$SCRATCH/bridge-unit.log" 2>&1
    rc=$?
    set -e
    if [ "$rc" -eq 0 ]; then
      pass "Lean BridgeUnit theorems (shipped lemmas)"
    else
      # Rebuild PlutusCore.Data.Lemmas if needed
      lake build PlutusCore.Data.Lemmas CardanoLedgerApi.IsData.Class CardanoLedgerApi.V1.Value CardanoLedgerApi.V3.Contexts \
        >"$SCRATCH/bridge-rebuild.log" 2>&1 || true
      set +e
      lake env lean CabolBlaster/BridgeUnit.lean >"$SCRATCH/bridge-unit.log" 2>&1
      rc=$?
      set -e
      if [ "$rc" -eq 0 ]; then
        pass "Lean BridgeUnit theorems after rebuild"
      else
        tail -50 "$SCRATCH/bridge-unit.log"
        fail "BridgeUnit Lean theorems failed (rc=$rc)"
      fi
    fi
  )
else
  echo "skip Lean BridgeUnit (no bank-04 workdir/lake)"
fi

echo -e "${GREEN}✓ residual bridge tests complete${NC}"
echo "logs under $SCRATCH"
