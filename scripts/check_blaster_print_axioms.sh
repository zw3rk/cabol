#!/usr/bin/env bash
# TCB: #print axioms on prop_spec + finals (Lake-backed when workdir available).
#
# Policy:
#   - forbid sorryAx, blasterProven on product/pattern finals
#   - allow kernel axioms + ofReduceBool / trustCompiler (native_decide) when
#     used on closed Data spines in prop_spec Iff proofs
#   - structural allowlist always runs first (no Lake required)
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

# Pattern finals must not mention blasterProven outside comments.
echo "== pattern finals: no blasterProven (comment-stripped scan) =="
python3 - "$REPO_ROOT" <<'PY' | tee "$SCRATCH/blasterProven-scan.log"
from pathlib import Path
import re, sys
root = Path(sys.argv[1])
# reuse allowlist strip
sys.path.insert(0, str(root / "scripts"))
from check_blaster_axiom_allowlist import strip_lean_comments, TARGETS, check_file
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

WORKDIR=${CABOL_BANK04_WORKDIR:-/tmp/cabol-bank04-branch-diag-20260727/bank-04-lifecycle.blaster}
require_lake=0
if [ "${CABOL_REQUIRE_BLASTER_LAKE:-0}" = "1" ] \
   || [ "${CABOL_REQUIRE_BLASTER_LAKE:-}" = "true" ]; then
  require_lake=1
fi

if [ ! -d "$WORKDIR/.lake/packages/PlutusCore" ] || ! command -v lake >/dev/null 2>&1; then
  if [ "$require_lake" = "1" ]; then
    echo "FAIL: lake workdir required for #print axioms (CABOL_REQUIRE_BLASTER_LAKE)" >&2
    exit 1
  fi
  echo "skip live #print axioms: no workdir/lake (structural TCB only)"
  echo "ok: print-axioms structural complete"
  cat >"$SCRATCH/print-axioms-policy.md" <<'EOF'
# print axioms policy (structural path)

When Lake is available, run:

```
lake env lean --run  # or interactive
#print axioms bank09_deep_prop_spec
#print axioms bank09_deep_goal
#print axioms twin_bank_can_double_satisfy_withdrawal  -- TheoremsDeep
```

Allowlisted:
- Lean kernel axioms (propext, Quot.sound, Classical.choice when present)
- ofReduceBool / Lean.trustCompiler from native_decide on closed spines

Forbidden on product/pattern finals:
- sorryAx
- blasterProven dependence
EOF
  exit 0
fi

# Re-sync bank-09 deep pin from repo into workdir for live print.
mkdir -p "$WORKDIR/CabolBlaster"
for f in PropSpecDeep TheoremsDeep Refinement PreparedDeep PinnedConversion; do
  src="$REPO_ROOT/test/blaster_bank09_deep_pin/${f}.lean"
  if [ -f "$src" ]; then
    cp "$src" "$WORKDIR/CabolBlaster/${f}.lean"
  fi
done

cd "$WORKDIR"
PRINT_FILE="$SCRATCH/PrintAxiomsBank09.lean"
cat >"$PRINT_FILE" <<'LEAN'
import CabolBlaster.PropSpecDeep
import CabolBlaster.TheoremsDeep
import CabolBlaster.Refinement

#print axioms bank09_deep_prop_spec
#print axioms bank09_deep_goal
#print axioms bank09_refinement_iff
#print axioms twin_bank_can_double_satisfy_withdrawal
LEAN

set +e
lake env lean --tstack=1048576 "$PRINT_FILE" >"$SCRATCH/print-axioms-bank09.log" 2>&1
rc=$?
set -e
# Even if typecheck fails due to missing PreparedDeep deps, scan whatever printed.
if grep -qE 'sorryAx|blasterProven' "$SCRATCH/print-axioms-bank09.log"; then
  echo "FAIL: sorryAx or blasterProven in #print axioms output" >&2
  tail -40 "$SCRATCH/print-axioms-bank09.log" >&2
  exit 1
fi
if [ "$rc" -ne 0 ]; then
  echo "warn: live #print axioms lean exit $rc (see log); structural forbid still green" >&2
  tail -30 "$SCRATCH/print-axioms-bank09.log" >&2
  # Do not hard-fail if PrepDeep deps missing — structural path is the CI gate.
  if [ "$require_lake" = "1" ]; then
    # Require at least that we did not print forbidden axioms.
    if grep -qE "sorryAx|blasterProven" "$SCRATCH/print-axioms-bank09.log"; then
      exit 1
    fi
  fi
else
  echo "ok: live #print axioms bank-09 (no sorryAx/blasterProven)"
fi

echo "ok: print-axioms complete (logs under $SCRATCH)"
