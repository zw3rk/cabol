#!/usr/bin/env bash
# Opt-level accept/reject differential (AUDIT-M3).
#
# The pluc accept/reject integration suite (test_pluc_integration.sh) runs
# its labelled valid/invalid ScriptContext fixtures at -O1 by default. The
# aggressive optimizer passes (beta reduction, CSE, let-floating,
# forced-builtin hoisting) run only at O2/O3 and previously had no semantic
# safety net at those levels. This differential reruns the SAME shared
# fixtures at two opt levels (default LO=1 vs HI=3) and asserts the per-test
# accept/reject outcome is identical between them.
#
# Default is O1-vs-O3: O1 runs none of the aggressive passes, so the O1↔O3
# delta IS exactly those passes — the class of bug AUDIT-C2/C3 guard against —
# and O1 UPLC is small enough to evaluate quickly. Set LO=0 for a full
# O0-vs-O3 differential (much slower: O0 UPLC is unoptimized and large).
#
# Because the fixtures are real ScriptContexts labelled with their expected
# outcome, agreement across levels proves the optimizer preserves intended
# accept/reject semantics.
#
# The suite recompiles its golden .uplc artifacts at the chosen opt level. This
# runner refuses pre-existing artifact changes before it restores those paths,
# so it cannot discard a caller's staged, unstaged, or untracked work.

set -uo pipefail
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"

LO="${LO:-1}"
HI="${HI:-3}"

artifact_status=$(git status --porcelain -- test/golden examples)
if [[ -n "$artifact_status" ]]; then
  echo "Refusing differential run: test/golden or examples has local changes:" >&2
  printf '%s\n' "$artifact_status" >&2
  exit 2
fi

# Per-test outcome lines (normalized "PASS <name>" / "FAIL <name>") for one
# opt level. ANSI colours stripped; the expected-failure suffix dropped so
# only the name + outcome remain.
outcomes_at() {
  local lvl="$1"
  local out rc=0
  # Run the suite directly — this script is expected to be invoked inside
  # `nix develop` (the make target ensures it). The suite still wraps each
  # compile in its own `nix develop -c`, which dominates runtime.
  # DEF-G-01: capture the suite's exit code (pipefail would otherwise be
  # masked by the trailing `git checkout ... || true`). A suite that dies
  # early (missing pluc, compile failure) must fail the differential, not
  # yield two empty outcome lists whose diff trivially agrees.
  out=$(OPT_LEVEL="$lvl" bash scripts/test_pluc_integration.sh 2>&1 \
    | tee /dev/stderr \
    | sed 's/\x1b\[[0-9;]*m//g' \
    | grep -oE '^[[:space:]]*(PASS|FAIL) .*' \
    | sed 's/^[[:space:]]*//; s/ (expected failure)//') || rc=$?
  # Revert artifacts the suite regenerated at this opt level.
  git checkout -- test/golden examples >/dev/null 2>&1 || true
  if [ "$rc" -ne 0 ]; then
    echo "❌ pluc accept/reject suite failed at -O$lvl (exit $rc) or produced no outcomes — no differential evidence." >&2
    return 1
  fi
  if [ -z "$out" ]; then
    echo "❌ no PASS/FAIL outcomes captured at -O$lvl — no differential evidence." >&2
    return 1
  fi
  printf '%s\n' "$out"
}

echo "Differential: running the pluc accept/reject suite at -O$LO and -O$HI..."
lo=$(outcomes_at "$LO") || exit 1
hi=$(outcomes_at "$HI") || exit 1

echo "  -O$LO: $(printf '%s\n' "$lo" | grep -c '^PASS') pass / $(printf '%s\n' "$lo" | grep -c '^FAIL') fail"
echo "  -O$HI: $(printf '%s\n' "$hi" | grep -c '^PASS') pass / $(printf '%s\n' "$hi" | grep -c '^FAIL') fail"

diff_out=$(diff <(printf '%s\n' "$lo") <(printf '%s\n' "$hi") || true)
if [ -z "$diff_out" ]; then
  echo "✅ -O$LO and -O$HI agree on accept/reject for every fixture."
  exit 0
else
  echo "❌ Accept/reject diverges between -O$LO and -O$HI:"
  printf '%s\n' "$diff_out"
  exit 1
fi
