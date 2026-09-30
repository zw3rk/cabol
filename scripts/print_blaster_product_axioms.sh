#!/usr/bin/env bash
# Bounded live-check contract for Blaster theorem finals (WO-C3,
# interfaces-freeze.md v1.1 §4, cabol.blaster.axiom-policy/v2).
#
# Runs `#print axioms <qualified-theorem-id>` for ONE theorem in a prepared
# lake workdir, under scripts/run_lake_timeout.sh (bounded; default 600 s)
# and the pinned Nix proof tools (LAKE must be
# $BLASTER_NIX_PROOF_TOOLS/bin/lake — bare-PATH lake is never used), then
# evaluates the output against the role allowlist in the policy file via
# scripts/check_blaster_axiom_allowlist.py --live-check.
#
# Exit-code honest: success requires lake exit 0 AND the complete expected
# declaration set AND a role-allowlist match. Missing, partial, unexpected-
# axiom, or failed output exits nonzero with the reason. Usage errors exit 2;
# lake timeouts propagate 124.
#
# Usage:
#   print_blaster_product_axioms.sh --workdir <attempt-workdir> --module <import-module> \
#     --theorem <qualified-id> --role <role> \
#     [--policy scripts/blaster_axiom_policy.json] --out <log>
#
# The per-row product-final <qualified-id> is
# `leanTheorem.module + '.' + leanTheorem.name` of the fixture manifest's
# `sourceTheorems` entry (Lean namespace, not the CABOL theorem label); the
# caller derives it and fails closed on any ambiguity.
set -euo pipefail
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)

usage() {
  cat >&2 <<'USAGE'
usage: print_blaster_product_axioms.sh --workdir <attempt-workdir> --module <import-module> \
         --theorem <qualified-id> --role <role> \
         [--policy scripts/blaster_axiom_policy.json] --out <log>

  --workdir   generated lake project workdir (must contain
              .lake/packages/PlutusCore)
  --theorem   fully qualified Lean theorem id, e.g.
              CabolBlaster.Theorems.one_payment_can_witness_sale
  --role      policy role: product-final | pattern-final | pin-companion |
              lift | universal-lift
  --policy    axiom policy JSON (default: scripts/blaster_axiom_policy.json)
  --out       log path for the raw #print axioms output

Environment:
  BLASTER_NIX_PROOF_TOOLS      required; LAKE must be $root/bin/lake
  BLASTER_AXIOM_LIVECHECK_TIMEOUT_SECONDS  wall-clock bound (default 600)
USAGE
}

WORKDIR=""
MODULE=""
THEOREM=""
ROLE=""
POLICY=""
OUT=""

need_value() { # need_value <flag> <next-argc>
  if [ "${2:-0}" -lt 2 ] || [ -z "${2:-}" ]; then
    echo "FAIL: $1 requires a value" >&2
    usage
    exit 2
  fi
}

while [ $# -gt 0 ]; do
  case "$1" in
    --workdir) need_value "$1" "$#"; WORKDIR=$2; shift 2 ;;
    --module) need_value "$1" "$#"; MODULE=$2; shift 2 ;;
    --theorem) need_value "$1" "$#"; THEOREM=$2; shift 2 ;;
    --role)    need_value "$1" "$#"; ROLE=$2; shift 2 ;;
    --policy)  need_value "$1" "$#"; POLICY=$2; shift 2 ;;
    --out)     need_value "$1" "$#"; OUT=$2; shift 2 ;;
    --help|-h) usage; exit 0 ;;
    *) echo "FAIL: unknown argument: $1" >&2; usage; exit 2 ;;
  esac
done

fail_use() { echo "FAIL: $1" >&2; usage; exit 2; }
[ -n "$WORKDIR" ] || fail_use "--workdir is required"
[ -n "$THEOREM" ] || fail_use "--theorem is required"
[ -n "$ROLE" ] || fail_use "--role is required"
[ -n "$OUT" ] || fail_use "--out is required"
[ -n "$POLICY" ] || POLICY="$REPO_ROOT/scripts/blaster_axiom_policy.json"
[ -d "$WORKDIR" ] || { echo "FAIL: workdir is not a directory: $WORKDIR" >&2; exit 1; }
[ -d "$WORKDIR/.lake/packages/PlutusCore" ] || {
  echo "FAIL: missing lake packages under $WORKDIR (.lake/packages/PlutusCore)" >&2
  exit 1
}
[ -f "$POLICY" ] || { echo "FAIL: policy file missing: $POLICY" >&2; exit 1; }
# The generator emits TOP-LEVEL theorem declarations (no namespace block):
# the printed declaration is the bare leanName (freeze §4 amendment), and
# the module that must be imported comes from --module (manifest
# leanTheorem.module). Wave-H smoke finding: deriving either from a dotted
# id printed Unknown constants.
[ -n "$MODULE" ] || fail_use "--module is required (the module importing the theorem)"

# Pinned tool resolution (sibling-gate law): bare-PATH lake is not eligible.
if [ -z "${BLASTER_NIX_PROOF_TOOLS:-}" ]; then
  echo "FAIL: BLASTER_NIX_PROOF_TOOLS is required for the live axiom check" >&2
  echo "Set BLASTER_NIX_PROOF_TOOLS to: nix build .#blaster-proof-tools --no-link --print-out-paths" >&2
  exit 1
fi
pinned_lake="$BLASTER_NIX_PROOF_TOOLS/bin/lake"
LAKE="${LAKE:-$pinned_lake}"
if [ "$LAKE" != "$pinned_lake" ]; then
  echo "FAIL: LAKE must be $pinned_lake (got $LAKE)" >&2
  exit 1
fi
if [ ! -x "$LAKE" ]; then
  echo "FAIL: pinned lake is not executable: $LAKE" >&2
  exit 1
fi

LIVE_TO=${BLASTER_AXIOM_LIVECHECK_TIMEOUT_SECONDS:-600}
case "$LIVE_TO" in
  ''|*[!0-9]*) echo "FAIL: BLASTER_AXIOM_LIVECHECK_TIMEOUT_SECONDS must be an integer (got $LIVE_TO)" >&2; exit 2 ;;
esac

mkdir -p "$(dirname -- "$OUT")"
: > "$OUT"

# Freshness marker + prior-object removal: lake must re-elaborate the print
# module every run (a cached build emits no #print axioms output, which would
# masquerade as a partial result).
print_lean="$WORKDIR/CabolBlaster/PrintAxiomsLive.lean"
mkdir -p "$WORKDIR/CabolBlaster"
stamp=$(date -u +%Y-%m-%dT%H:%M:%SZ)
cat > "$print_lean" <<LEAN
-- blaster live-check $stamp pid=$$: freshness marker (defeats lake caching)
import ${MODULE}

#print axioms ${THEOREM}
LEAN
rm -f \
  "$WORKDIR/.lake/build/lib/lean/CabolBlaster/PrintAxiomsLive.olean" \
  "$WORKDIR/.lake/build/lib/lean/CabolBlaster/PrintAxiomsLive.ilean"

echo "[live-check] workdir=$WORKDIR theorem=$THEOREM role=$ROLE policy=$POLICY bound=${LIVE_TO}s" >&2
rc=0
# Lake must run from the workdir: the generated project (not the repo root)
# holds the lakefile; from elsewhere lake walks up and fails with "no
# configuration file" (found during the Wave-H driver smoke).
( cd "$WORKDIR" && "$REPO_ROOT/scripts/run_lake_timeout.sh" "$LIVE_TO" -- \
    "$LAKE" build CabolBlaster.PrintAxiomsLive ) >"$OUT" 2>&1 || rc=$?
if [ "$rc" -ne 0 ]; then
  echo "FAIL: live #print axioms lake build exited $rc (theorem=$THEOREM role=$ROLE; see $OUT)" >&2
  tail -40 "$OUT" >&2 || true
  exit "$rc"
fi

# Role-allowlist evaluation (complete declaration set + allowlist match).
python3 "$REPO_ROOT/scripts/check_blaster_axiom_allowlist.py" \
  --live-check --policy "$POLICY" --role "$ROLE" --theorem "$THEOREM" \
  --log "$OUT"

echo "ok: live axiom check complete (role=$ROLE theorem=$THEOREM; log=$OUT)"
