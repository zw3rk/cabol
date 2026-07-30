#!/usr/bin/env bash
# Product re-smoke baseline: fresh + stale-upgrade for CTF-01 and bank-00.
#
# Fresh path:
#   1. productize Blaster Optimize (Options/Env/Basic)
#   2. typecheck those modules (Lake)
#   3. run make test-blaster-ctf-01-nix / test-blaster-bank-00-nix
#      (prep-CEK, useRootRewriteCache default false via productize)
#
# Stale-upgrade path:
#   1. inject third-mode classifier into a Blaster package copy
#   2. productize → fall-through gate (prove non-no-op)
#   3. re-typecheck Optimize; re-run theorems when LAKE workspaces ready
#
# Logs: $SCRATCH/resmoke-fresh-ctf01.log, resmoke-fresh-bank00.log,
#       resmoke-stale-upgrade.log
#
# Does NOT treat dated /tmp bank-04 workdirs as sole product evidence for
# residual banks; CTF-01/bank-00 use generated product Theorems path.
set -euo pipefail
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
SCRATCH=${1:-${CABOL_RESMOKE_SCRATCH:-${TMPDIR:-/tmp}/cabol-resmoke}}
MODE=${2:-all}  # all | fresh-optimize | stale-upgrade | theorems-ctf01 | theorems-bank00
mkdir -p "$SCRATCH"

PATCH="$REPO_ROOT/scripts/patch_blaster_optimize_product.py"
BASE_BLASTER="${CABOL_BLASTER_PKG:-$REPO_ROOT/.blaster-lake-cache/.lake/packages/Blaster}"
BANK04=${CABOL_BANK04_WORKDIR:-/tmp/cabol-bank04-branch-diag-20260727/bank-04-lifecycle.blaster}

productize_and_typecheck() {
  local pkg=$1
  local tag=$2
  python3 "$PATCH" "$pkg" | tee "$SCRATCH/${tag}-productize.log"
  if [ -d "$BANK04/.lake/packages/PlutusCore" ] && command -v lake >/dev/null 2>&1; then
    # Prefer typechecking via bank-04 lake env (has deps built).
    local lean_root=$BANK04
    if [ -d "$pkg/Blaster" ] && [ "$(cd "$pkg" && pwd)" != "$(cd "$BANK04/.lake/packages/Blaster" 2>/dev/null && pwd)" ]; then
      # Ensure bank04 package is productized too for typecheck
      python3 "$PATCH" "$BANK04/.lake/packages/Blaster" | tee -a "$SCRATCH/${tag}-productize.log"
    fi
    (
      cd "$lean_root"
      lake env lean .lake/packages/Blaster/Blaster/Command/Options.lean
      lake env lean .lake/packages/Blaster/Blaster/Optimize/Env.lean
      lake env lean .lake/packages/Blaster/Blaster/Optimize/Basic.lean
    ) >"$SCRATCH/${tag}-optimize-typecheck.log" 2>&1
    echo "ok: Optimize Options/Env/Basic typecheck ($tag)" | tee -a "$SCRATCH/${tag}-optimize-typecheck.log"
  else
    echo "skip Optimize typecheck: no lake workdir" | tee "$SCRATCH/${tag}-optimize-typecheck.log"
  fi
  # Assert root-cache default false in productized Options
  if ! grep -qF 'useRootRewriteCache : Bool := false' "$pkg/Blaster/Command/Options.lean" \
     && ! grep -qF 'useRootRewriteCache : Bool := false' "$BANK04/.lake/packages/Blaster/Blaster/Command/Options.lean" 2>/dev/null; then
    echo "FAIL: useRootRewriteCache default false not present after productize" >&2
    exit 1
  fi
}

stale_upgrade() {
  local tmp
  tmp=$(mktemp -d "$SCRATCH/stale-upgrade.XXXXXX")
  if [ -d "$BASE_BLASTER/Blaster" ]; then
    cp -R "$BASE_BLASTER/." "$tmp/"
  elif [ -d "$BANK04/.lake/packages/Blaster/Blaster" ]; then
    cp -R "$BANK04/.lake/packages/Blaster/." "$tmp/"
  else
    cp -R "$REPO_ROOT/test/blaster_product_fixtures/product_gated/." "$tmp/"
  fi
  # Inject third-mode classifier (pre-gate incomplete)
  python3 - "$tmp" "$PATCH" <<'PY' | tee "$SCRATCH/resmoke-stale-upgrade.log"
import importlib.util, re, sys
from pathlib import Path
pkg = Path(sys.argv[1])
spec = importlib.util.spec_from_file_location("p", sys.argv[2])
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
env_path = pkg / "Blaster" / "Optimize" / "Env.lean"
text = env_path.read_text()
# Force third-mode shape if fall-through present
third = """
  else if (← allFVarsInRoot a) then
    if (← get).optEnv.options.solverOptions.useRootRewriteCache then
      return .root
    else
      return .none
"""
# crude replace of fall-through arm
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
    elif [ -d "$BANK04/.lake/packages/Blaster" ]; then
      productize_and_typecheck "$BANK04/.lake/packages/Blaster" "fresh"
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
