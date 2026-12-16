#!/usr/bin/env bash
# Guard the specialized CEK patch's explicit trampoline structure.
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
PATCH="$SCRIPT_DIR/blaster_prep_cek.patch"

fail() {
  printf '✗ %s\n' "$*" >&2
  exit 1
}

assert_contains() {
  local needle=$1
  grep -Fq -- "$needle" "$PATCH" || fail "CEK patch is missing: $needle"
}

assert_not_contains() {
  local needle=$1
  if grep -Fq -- "$needle" "$PATCH"; then
    fail "CEK patch unexpectedly contains: $needle"
  fi
}

# This parses every unified-diff hunk and catches stale line counts.
git apply --numstat "$PATCH" >/dev/null

assert_contains '+inductive cabolCekAction where'
assert_contains '+inductive cabolCekWork where'
assert_contains '+  while !work.isEmpty do'
assert_contains '+            work := .run onTrue :: .run onFalse :: .join condition :: work'
assert_contains '+            | onFalse :: onTrue :: remainingResults =>'
assert_contains '+                results := cabolMkStateIte condition onTrue onFalse :: remainingResults'
assert_contains '+    return .done (cabolMkDataCaseState dWhnf onConstr err1 err2 err3 err4)'
assert_contains '+        let cond ← if !cond.hasFVar && !cond.hasMVar && !cond.hasLooseBVars then whnf cond else pure cond'

# Linear CEK transitions use actions. The remaining calls are scoped symbolic
# branch bodies (ten Data arms, one list entry and one PV11 success arm).
assert_contains '+          cabolRunCek remaining entry'
assert_contains '+      mkLambdaFVars #[v] (← cabolRunCek remaining (resume v))'
assert_contains '+        return .done (mkApp2 (Lean.mkConst ``cabolRunStepsDefault) entry (mkNatLit remaining))'
assert_contains '+partial def cabolRunCek (remaining : Nat) (state : Expr) : TermElabM Expr := do'
transition_calls=$(python3 - "$PATCH" <<'PY'
import pathlib
import re
import sys

added = "\n".join(
    line[1:] for line in pathlib.Path(sys.argv[1]).read_text().splitlines()
    if line.startswith("+") and not line.startswith("+++")
)
print(len(re.findall(r"\bcabolRunCek\s+remaining\b", added)))
PY
)
[[ "$transition_calls" == 12 ]] || fail "unexpected scoped CEK call count: $transition_calls"
assert_contains '+              return some (← mkLetFVars usedContinuations matched)'
assert_contains '+                            (mkApp2 continueSingleton tag field)'
assert_contains '+                                (mkApp3 continueDoubleton tag field second)'
assert_contains '+                                (mkApp5 continueMultiple tag field second third remainingFields)'
assert_contains '+        return some (← runKnownPair tag fields)'

printf '✓ specialized CEK patch uses an explicit worklist trampoline\n'
