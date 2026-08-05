#!/usr/bin/env bash
# TCB: #print axioms on prop_spec + finals (Lake-backed when workdir available).
#
# Dual-path policy:
#   Pattern finals (deep-pin): forbid sorryAx and blasterProven dependence.
#   Product SMT finals (generated Theorems): may list Blaster.Tactic.blasterProven
#     (SMT-verified, no proof term) — document, do not treat as pattern closer.
#   Allow kernel axioms + ofReduceBool / trustCompiler (native_decide) on closed spines.
#
# Workdir selection (never treat dated /tmp bank-04 as default TCB authority):
#   CABOL_PRINT_AXIOMS_WORKDIR  — explicit lake project root (preferred)
#   CABOL_BANK09_WORKDIR        — bank-09 deep-pin capable project
#   repo .scratch/bank09/...    — if present
# Structural path always runs; live #print requires a real workdir with packages.
#
# Hard-fail:
#   - CABOL_REQUIRE_BLASTER_LAKE=1 without usable workdir/lake
#   - lake+workdir present but lean exits nonzero without any "depends on axioms" lines
#   - pattern mode: sorryAx or blasterProven in #print output
set -euo pipefail
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
SCRATCH=${1:-${CABOL_PRINT_AXIOMS_SCRATCH:-${TMPDIR:-/tmp}/cabol-print-axioms}}
mkdir -p "$SCRATCH"

echo "== structural allowlist (always) =="
python3 "$REPO_ROOT/scripts/check_blaster_axiom_allowlist.py" --self-test \
  | tee "$SCRATCH/allowlist-self-test.log"
python3 "$REPO_ROOT/scripts/check_blaster_axiom_allowlist.py" \
  | tee "$SCRATCH/allowlist-full.log"

echo "== pattern finals: no blasterProven (comment-stripped scan) =="
python3 - "$REPO_ROOT" <<'PY' | tee "$SCRATCH/blasterProven-scan.log"
from pathlib import Path
import re, sys
root = Path(sys.argv[1])
sys.path.insert(0, str(root / "scripts"))
from check_blaster_axiom_allowlist import strip_lean_comments, TARGETS
errs = []
for t in TARGETS:
    p = root / t.rel
    if not p.is_file():
        continue
    text = strip_lean_comments(p.read_text(encoding="utf-8"))
    if re.search(r"\bblasterProven\b", text):
        errs.append(f"{t.rel}: blasterProven in non-comment code")
if errs:
    print("FAIL:", *errs, sep="\n  ", file=sys.stderr)
    sys.exit(1)
print("ok: no blasterProven on scanned product/pattern modules")
PY

cat >"$SCRATCH/print-axioms-policy.md" <<'EOF'
# #print axioms TCB policy (2026-07-30)

## Allowlisted (pattern + product)
- Lean kernel: propext, Classical.choice, Quot.sound
- ofReduceBool / Lean.trustCompiler (native_decide on closed Data spines)

## Pattern finals (deep-pin PropSpecDeep / TheoremsDeep / Refinement)
- Forbidden: sorryAx, Blaster.Tactic.blasterProven
- Closers: `rw prop_spec; exact h` or constructive residual↔model

## Product SMT finals (generated CabolBlaster.Theorems)
- May list Blaster.Tactic.blasterProven (SMT-verified, no proof term) — expected
  for Valid product path under blaster tactic. This is **not** a pattern closer.
- Forbidden: sorryAx
- Structural allowlist still forbids blaster/sorry/axiom in deep-pin sources.

## Workdir
Do not use dated `/tmp/cabol-bank04-…` as default TCB authority.
Set `CABOL_PRINT_AXIOMS_WORKDIR` or use bank-09 deep-pin lake project.
EOF

require_lake=0
if [ "${CABOL_REQUIRE_BLASTER_LAKE:-0}" = "1" ] \
   || [ "${CABOL_REQUIRE_BLASTER_LAKE:-}" = "true" ]; then
  require_lake=1
fi

# Resolve workdir without dated /tmp bank-04 default.
# Explicit CABOL_PRINT_AXIOMS_WORKDIR wins (no silent fallback if set but unusable).
WORKDIR=""
if [ -n "${CABOL_PRINT_AXIOMS_WORKDIR:-}" ]; then
  if [ -d "${CABOL_PRINT_AXIOMS_WORKDIR}/.lake/packages/PlutusCore" ]; then
    WORKDIR=$CABOL_PRINT_AXIOMS_WORKDIR
  else
    if [ "$require_lake" = "1" ]; then
      echo "FAIL: CABOL_PRINT_AXIOMS_WORKDIR unusable under CABOL_REQUIRE_BLASTER_LAKE: ${CABOL_PRINT_AXIOMS_WORKDIR}" >&2
      exit 1
    fi
    echo "skip live #print axioms: CABOL_PRINT_AXIOMS_WORKDIR set but unusable (${CABOL_PRINT_AXIOMS_WORKDIR})"
    echo "ok: print-axioms structural complete"
    exit 0
  fi
elif [ -n "${CABOL_BANK09_WORKDIR:-}" ] && [ -d "${CABOL_BANK09_WORKDIR}/.lake/packages/PlutusCore" ]; then
  WORKDIR=$CABOL_BANK09_WORKDIR
elif [ -d "$REPO_ROOT/.scratch/bank09/bank-09.blaster/.lake/packages/PlutusCore" ]; then
  WORKDIR=$REPO_ROOT/.scratch/bank09/bank-09.blaster
fi

if [ -z "$WORKDIR" ] || ! command -v lake >/dev/null 2>&1; then
  if [ "$require_lake" = "1" ]; then
    echo "FAIL: lake workdir required for #print axioms (CABOL_REQUIRE_BLASTER_LAKE)" >&2
    echo "Set CABOL_PRINT_AXIOMS_WORKDIR to a lake project with packages." >&2
    exit 1
  fi
  echo "skip live #print axioms: no workdir/lake (structural TCB only)"
  echo "ok: print-axioms structural complete"
  exit 0
fi

echo "== live #print axioms workdir: $WORKDIR =="
# Re-sync bank-09 deep pin from repo (pattern finals under test).
mkdir -p "$WORKDIR/CabolBlaster"
for f in PropSpecDeep TheoremsDeep Refinement PreparedDeep PinnedConversion; do
  src="$REPO_ROOT/test/blaster_bank09_deep_pin/${f}.lean"
  if [ -f "$src" ]; then
    cp "$src" "$WORKDIR/CabolBlaster/${f}.lean"
  fi
done

cd "$WORKDIR"
# Prefer lake build so oleans exist (avoids missing .olean soft-fail).
# Always wall-clock bound (never unbounded Theorems thrash).
LAKE_TO="${CABOL_LAKE_TIMEOUT_SECONDS:-${BLASTER_LAKE_TIMEOUT_SECONDS:-900}}"
set +e
"$REPO_ROOT/scripts/run_lake_timeout.sh" "$LAKE_TO" -- \
  lake build CabolBlaster.PropSpecDeep CabolBlaster.TheoremsDeep CabolBlaster.Refinement \
  >"$SCRATCH/print-axioms-bank09-build.log" 2>&1
build_rc=$?
set -e
if [ "$build_rc" -ne 0 ]; then
  echo "FAIL: lake build pattern modules exit $build_rc (see $SCRATCH/print-axioms-bank09-build.log)" >&2
  tail -40 "$SCRATCH/print-axioms-bank09-build.log" >&2
  exit 1
fi
echo "ok: lake build PropSpecDeep TheoremsDeep Refinement"

# In-tree print module so lake finds oleans.
cat >"$WORKDIR/CabolBlaster/PrintAxioms.lean" <<'LEAN'
import CabolBlaster.PropSpecDeep
import CabolBlaster.TheoremsDeep
import CabolBlaster.Refinement

#print axioms bank09_deep_prop_spec
#print axioms bank09_deep_goal
#print axioms bank09_refinement_iff
#print axioms bank09_residual_success_implies_model
#print axioms twin_bank_can_double_satisfy_withdrawal
LEAN

set +e
"$REPO_ROOT/scripts/run_lake_timeout.sh" "$LAKE_TO" -- \
  lake build CabolBlaster.PrintAxioms >"$SCRATCH/print-axioms-bank09.log" 2>&1
rc=$?
set -e

if ! grep -qE "depends on axioms" "$SCRATCH/print-axioms-bank09.log"; then
  echo "FAIL: no #print axioms listings produced (lean/lake exit $rc)" >&2
  tail -50 "$SCRATCH/print-axioms-bank09.log" >&2
  exit 1
fi
if grep -qE 'sorryAx' "$SCRATCH/print-axioms-bank09.log"; then
  echo "FAIL: sorryAx in pattern #print axioms output" >&2
  exit 1
fi
# Pattern finals must not depend on blasterProven (product path may; this is pattern).
if grep -qE 'blasterProven' "$SCRATCH/print-axioms-bank09.log"; then
  echo "FAIL: blasterProven in pattern #print axioms (deep-pin finals)" >&2
  tail -40 "$SCRATCH/print-axioms-bank09.log" >&2
  exit 1
fi
if [ "$rc" -ne 0 ]; then
  echo "FAIL: lake build PrintAxioms exit $rc despite axiom lines" >&2
  tail -40 "$SCRATCH/print-axioms-bank09.log" >&2
  exit 1
fi
echo "ok: live #print axioms bank-09 pattern (no sorryAx/blasterProven)"
echo "ok: print-axioms complete (logs under $SCRATCH)"
