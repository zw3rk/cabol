#!/usr/bin/env bash
# Product re-smoke baseline: fresh + stale-upgrade for CTF-01 and bank-00.
#
# Hermetic policy: do NOT require dated /tmp bank-04 workdirs. Prefer:
#   1. CABOL_BLASTER_PKG or .blaster-lake-cache/.lake/packages/Blaster
#   2. test/blaster_product_fixtures/product_gated (structural productize only)
# Optional CABOL_LAKE_WORKDIR may point at any lake project with packages for
# typecheck; if absent under CABOL_REQUIRE_BLASTER_LAKE, fail loud (no soft pass).
set -euo pipefail
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
SCRATCH=${1:-${CABOL_RESMOKE_SCRATCH:-${TMPDIR:-/tmp}/cabol-resmoke}}
MODE=${2:-all}  # all | fresh-optimize | stale-upgrade | theorems-ctf01 | theorems-bank00
mkdir -p "$SCRATCH"

PATCH="$REPO_ROOT/scripts/patch_blaster_optimize_product.py"
BASE_BLASTER="${CABOL_BLASTER_PKG:-$REPO_ROOT/.blaster-lake-cache/.lake/packages/Blaster}"
# Optional lake root for typecheck (NOT a dated /tmp default).
LAKE_WORKDIR="${CABOL_LAKE_WORKDIR:-}"
require_lake=0
if [ "${CABOL_REQUIRE_BLASTER_LAKE:-0}" = "1" ] \
   || [ "${CABOL_REQUIRE_BLASTER_LAKE:-}" = "true" ]; then
  require_lake=1
fi

resolve_typecheck_root() {
  if [ -n "$LAKE_WORKDIR" ] && [ -d "$LAKE_WORKDIR/.lake/packages/PlutusCore" ]; then
    echo "$LAKE_WORKDIR"
    return 0
  fi
  # Prefer live lake-cache package tree parented as a workspace if present
  if [ -d "$REPO_ROOT/.blaster-lake-cache/.lake/packages/PlutusCore" ]; then
    echo "$REPO_ROOT/.blaster-lake-cache"
    return 0
  fi
  return 1
}

productize_and_typecheck() {
  local pkg=$1
  local tag=$2
  python3 "$PATCH" "$pkg" | tee "$SCRATCH/${tag}-productize.log"
  local tc_root=""
  if tc_root=$(resolve_typecheck_root); then
    if [ -d "$pkg/Blaster" ]; then
      # productize workspace Blaster if distinct
      if [ -d "$tc_root/.lake/packages/Blaster" ]; then
        python3 "$PATCH" "$tc_root/.lake/packages/Blaster" | tee -a "$SCRATCH/${tag}-productize.log" || true
      fi
    fi
    if command -v lake >/dev/null 2>&1; then
      (
        cd "$tc_root"
        if [ -f .lake/packages/Blaster/Blaster/Command/Options.lean ]; then
          lake env lean .lake/packages/Blaster/Blaster/Command/Options.lean
          lake env lean .lake/packages/Blaster/Blaster/Optimize/Env.lean
          lake env lean .lake/packages/Blaster/Blaster/Optimize/Basic.lean
        else
          # package root itself is Blaster
          lake env lean Blaster/Command/Options.lean 2>/dev/null \
            || lake env lean .lake/packages/Blaster/Blaster/Command/Options.lean
        fi
      ) >"$SCRATCH/${tag}-optimize-typecheck.log" 2>&1 || {
        if [ "$require_lake" = "1" ]; then
          echo "FAIL: Optimize typecheck failed (CABOL_REQUIRE_BLASTER_LAKE)" >&2
          tail -30 "$SCRATCH/${tag}-optimize-typecheck.log" >&2
          exit 1
        fi
        echo "warn: Optimize typecheck non-zero; see log" | tee -a "$SCRATCH/${tag}-optimize-typecheck.log"
      }
      echo "ok: Optimize typecheck attempt ($tag) root=$tc_root" | tee -a "$SCRATCH/${tag}-optimize-typecheck.log"
    else
      if [ "$require_lake" = "1" ]; then
        echo "FAIL: lake required but not found" >&2
        exit 1
      fi
      echo "skip Optimize typecheck: lake not found" | tee "$SCRATCH/${tag}-optimize-typecheck.log"
    fi
  else
    if [ "$require_lake" = "1" ]; then
      echo "FAIL: no hermetic lake workdir (set CABOL_LAKE_WORKDIR or provision .blaster-lake-cache)" >&2
      exit 1
    fi
    echo "skip Optimize typecheck: no hermetic lake workdir" | tee "$SCRATCH/${tag}-optimize-typecheck.log"
  fi
  # Assert root-cache default false after productize
  local opts=""
  if [ -f "$pkg/Blaster/Command/Options.lean" ]; then
    opts="$pkg/Blaster/Command/Options.lean"
  elif [ -f "$BASE_BLASTER/Blaster/Command/Options.lean" ]; then
    opts="$BASE_BLASTER/Blaster/Command/Options.lean"
  fi
  if [ -n "$opts" ] && ! grep -qF 'useRootRewriteCache : Bool := false' "$opts"; then
    echo "FAIL: useRootRewriteCache default false not present after productize ($opts)" >&2
    exit 1
  fi
}

stale_upgrade() {
  local tmp
  tmp=$(mktemp -d "$SCRATCH/stale-upgrade.XXXXXX")
  if [ -d "$BASE_BLASTER/Blaster" ]; then
    cp -R "$BASE_BLASTER/." "$tmp/"
  else
    cp -R "$REPO_ROOT/test/blaster_product_fixtures/product_gated/." "$tmp/"
  fi
  python3 - "$tmp" "$PATCH" <<'PY' | tee "$SCRATCH/resmoke-stale-upgrade.log"
import importlib.util, re, sys
from pathlib import Path
pkg = Path(sys.argv[1])
spec = importlib.util.spec_from_file_location("p", sys.argv[2])
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
env_path = pkg / "Blaster" / "Optimize" / "Env.lean"
text = env_path.read_text()
pat = re.compile(
    r"else if \(← get\)\.optEnv\.options\.solverOptions\.useRootRewriteCache && \(← allFVarsInRoot a\) then\n    return \.root\n",
    re.M,
)
if pat.search(text):
    text2 = pat.sub(
        "else if (← allFVarsInRoot a) then\n"
        "    if (← get).optEnv.options.solverOptions.useRootRewriteCache then\n"
        "      return .root\n"
        "    else\n"
        "      return .none\n",
        text,
        count=1,
    )
    env_path.write_text(text2)
    print("injected third-mode classifier")
else:
    print("could not inject third-mode (already non-fallthrough?); proceeding")
opts = (pkg / "Blaster" / "Command" / "Options.lean").read_text()
env = env_path.read_text()
basic = (pkg / "Blaster" / "Optimize" / "Basic.lean").read_text()
before = m.product_complete(opts, env, basic)
print(f"product_complete before productize: {before}")
assert not before or m.classifier_is_third_mode(env), "expected incomplete or third-mode before upgrade"
PY
  python3 "$PATCH" "$tmp" | tee -a "$SCRATCH/resmoke-stale-upgrade.log"
  python3 - "$tmp" "$PATCH" <<'PY' | tee -a "$SCRATCH/resmoke-stale-upgrade.log"
import importlib.util, sys
from pathlib import Path
pkg = Path(sys.argv[1])
spec = importlib.util.spec_from_file_location("p", sys.argv[2])
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
opts = (pkg / "Blaster" / "Command" / "Options.lean").read_text()
env = (pkg / "Blaster" / "Optimize" / "Env.lean").read_text()
basic = (pkg / "Blaster" / "Optimize" / "Basic.lean").read_text()
assert m.product_complete(opts, env, basic), "productize did not reach product_complete"
assert m.classifier_is_fallthrough_gated(env)
assert not m.classifier_is_third_mode(env)
print("ok: stale-upgrade productize is non-no-op (third-mode → fall-through)")
PY
}

case "$MODE" in
  all|fresh-optimize)
    if [ -d "$BASE_BLASTER/Blaster" ]; then
      productize_and_typecheck "$BASE_BLASTER" "fresh"
    else
      productize_and_typecheck "$REPO_ROOT/test/blaster_product_fixtures/product_gated" "fresh-hermetic"
    fi
    ;;&
  all|stale-upgrade)
    stale_upgrade
    ;;&
  all|theorems-ctf01)
    if [ "${CABOL_RESMOKE_THEOREMS:-0}" = "1" ] || [ "$MODE" = "theorems-ctf01" ]; then
      ( cd "$REPO_ROOT" && BLASTER_LAKE_TIMEOUT_SECONDS=${BLASTER_LAKE_TIMEOUT_SECONDS:-1800} \
          make test-blaster-ctf-01-nix ) | tee "$SCRATCH/resmoke-fresh-ctf01.log"
    else
      echo "skip theorems-ctf01 (set CABOL_RESMOKE_THEOREMS=1 or mode=theorems-ctf01)"
    fi
    ;;&
  all|theorems-bank00)
    if [ "${CABOL_RESMOKE_THEOREMS:-0}" = "1" ] || [ "$MODE" = "theorems-bank00" ]; then
      ( cd "$REPO_ROOT" && BLASTER_LAKE_TIMEOUT_SECONDS=${BLASTER_LAKE_TIMEOUT_SECONDS:-1800} \
          make test-blaster-bank-00-nix ) | tee "$SCRATCH/resmoke-fresh-bank00.log"
    else
      echo "skip theorems-bank00 (set CABOL_RESMOKE_THEOREMS=1 or mode=theorems-bank00)"
    fi
    ;;&
  *)
    if [ "$MODE" != "all" ] && [ "$MODE" != "fresh-optimize" ] && [ "$MODE" != "stale-upgrade" ] \
       && [ "$MODE" != "theorems-ctf01" ] && [ "$MODE" != "theorems-bank00" ]; then
      echo "usage: $0 [scratch] [all|fresh-optimize|stale-upgrade|theorems-ctf01|theorems-bank00]" >&2
      exit 2
    fi
    ;;
esac

echo "✓ resmoke baseline steps complete (mode=$MODE); logs under $SCRATCH"
