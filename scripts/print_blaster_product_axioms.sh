#!/usr/bin/env bash
# #print axioms on re-smoked product fixtures (CTF-01, bank-00) and optional
# pattern deep-pin workdir.
#
# Product policy: finals may list Blaster.Tactic.blasterProven (SMT Valid path).
# Forbid sorryAx. Log dual-path interpretation under SCRATCH.
#
# Usage:
#   print_blaster_product_axioms.sh [scratch] [ctf01_workdir] [bank00_workdir]
set -euo pipefail
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
SCRATCH=${1:-${CABOL_PRINT_AXIOMS_SCRATCH:-${TMPDIR:-/tmp}/cabol-print-product-axioms}}
CTF01=${2:-${CABOL_CTF01_WORKDIR:-}}
BANK00=${3:-${CABOL_BANK00_WORKDIR:-}}
mkdir -p "$SCRATCH"

print_product_theorems() {
  local workdir=$1
  local tag=$2
  local thm=$3
  if [ ! -d "$workdir/.lake/packages/PlutusCore" ]; then
    echo "FAIL: missing lake packages for $tag: $workdir" >&2
    return 1
  fi
  if ! command -v lake >/dev/null 2>&1; then
    echo "FAIL: lake not found" >&2
    return 1
  fi
  local log=$SCRATCH/print-axioms-${tag}.log
  local print_lean=$workdir/CabolBlaster/PrintAxiomsProduct.lean
  cat >"$print_lean" <<LEAN
import CabolBlaster.Theorems
import CabolBlaster.Obligations

-- Product final theorem
#print axioms ${thm}
LEAN
  # DEF-G-06: capture the guarded subshell's exit status instead of letting
  # errexit kill the script before the `lake env lean` fallback and the
  # diagnostics can run.
  local rc=0
  (
    cd "$workdir"
    set +e
    lake build CabolBlaster.PrintAxiomsProduct
    rc=$?
    set -e
    exit $rc
  ) >"$log" 2>&1 || rc=$?
  if ! grep -qE "depends on axioms" "$log"; then
    # try lake env lean path as fallback
    (
      cd "$workdir"
      lake env lean --tstack=1048576 CabolBlaster/PrintAxiomsProduct.lean
    ) >>"$log" 2>&1 || true
  fi
  if ! grep -qE "depends on axioms" "$log"; then
    echo "FAIL: $tag #print axioms produced no listings (see $log)" >&2
    tail -40 "$log" >&2
    return 1
  fi
  if grep -qE 'sorryAx' "$log"; then
    echo "FAIL: $tag #print axioms lists sorryAx" >&2
    return 1
  fi
  {
    echo "tag=$tag workdir=$workdir theorem=$thm"
    echo "policy: product SMT finals may list blasterProven; forbid sorryAx"
    if grep -qE 'blasterProven' "$log"; then
      echo "interpretation: blasterProven PRESENT (expected product SMT Valid path)"
    else
      echo "interpretation: blasterProven ABSENT (kernel/constructive closer)"
    fi
    echo "--- axiom listings ---"
    grep -E "depends on axioms|'|propext|Classical|ofReduceBool|trustCompiler|Quot|blasterProven|sorryAx" "$log" || true
  } | tee "$SCRATCH/print-axioms-${tag}-summary.txt"
  echo "ok: #print axioms $tag → $log"
  return 0
}

# Discover default keep workdirs under SCRATCH if unset
if [ -z "$CTF01" ]; then
  for cand in \
    "$SCRATCH/resmoke/keep-ctf01/ctf-01-sell-nft.blaster" \
    "${CABOL_RESMOKE_SCRATCH:-}/keep-ctf01/ctf-01-sell-nft.blaster"; do
    if [ -d "${cand}/.lake/packages/PlutusCore" ]; then
      CTF01=$cand
      break
    fi
  done
fi
if [ -z "$BANK00" ]; then
  for cand in \
    "$SCRATCH/resmoke/keep-bank00/bank-00-core-invariant.blaster" \
    "${CABOL_RESMOKE_SCRATCH:-}/keep-bank00/bank-00-core-invariant.blaster"; do
    if [ -d "${cand}/.lake/packages/PlutusCore" ]; then
      BANK00=$cand
      break
    fi
  done
fi

if [ -z "$CTF01" ] || [ -z "$BANK00" ]; then
  echo "FAIL: need CTF-01 and bank-00 workdirs (set CABOL_CTF01_WORKDIR / CABOL_BANK00_WORKDIR)" >&2
  echo "  CTF01=$CTF01 BANK00=$BANK00" >&2
  exit 1
fi

print_product_theorems "$CTF01" "ctf01" "one_payment_can_witness_sale"
print_product_theorems "$BANK00" "bank00" "signed_owner_can_overdraw_account"

cat >"$SCRATCH/print-axioms-product-policy.md" <<'EOF'
# Product fixture #print axioms (CTF-01, bank-00)

Captured after product re-smoke (useRootRewriteCache default false).

| Fixture | Theorem | Expected blasterProven? |
|---------|---------|-------------------------|
| CTF-01 | one_payment_can_witness_sale | often yes (product SMT Valid) |
| bank-00 | signed_owner_can_overdraw_account | often yes (product SMT Valid) |

Forbidden: sorryAx on product/pattern finals.
Pattern deep-pin finals: see check_blaster_print_axioms.sh (no blasterProven).
EOF

echo "✓ product fixture #print axioms complete under $SCRATCH"
