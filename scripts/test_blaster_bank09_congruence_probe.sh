#!/usr/bin/env bash
# Structural guard for the bank-09 observation-congruence experiment.

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
PROBE="$REPO_ROOT/test/blaster_bank09_deep_pin/ObsCongruenceProbe.lean"
BASE="$REPO_ROOT/test/blaster_bank09_deep_pin/ObsCongruenceProbeBase.lean"
RUNNER="$SCRIPT_DIR/probe_blaster_bank09_congruence.sh"

fail() { echo "FAIL: $*" >&2; exit 1; }

[ -s "$PROBE" ] || fail "missing non-empty congruence probe: $PROBE"
[ -s "$BASE" ] || fail "missing non-empty congruence base: $BASE"
[ -x "$RUNNER" ] || fail "missing executable probe runner: $RUNNER"

if grep -Eq '^import[[:space:]]+CabolBlaster\.Theorems([[:space:]]|$)' "$PROBE" "$BASE"; then
  fail "probe must not import CabolBlaster.Theorems"
fi
if grep -Eq 'twin_bank_can_double_satisfy_withdrawal_(hypotheses|source_hypotheses)' "$PROBE" "$BASE"; then
  fail "probe must not assume the generated full/source theorem hypotheses"
fi
if grep -Eq 'def[[:space:]]+bank09ObsEq.*(isSuccessful|\.prop)' "$BASE"; then
  fail "ObsEq must be stated over program observations, not residual Success"
fi
if grep -Eq '(^|[^[:alnum:]_])(sorry|axiom)([^[:alnum:]_]|$)' "$PROBE" "$BASE"; then
  fail "probe must not contain sorry or local axioms"
fi

grep -q 'def bank09ObsEq' "$BASE" || fail "missing explicit bank09ObsEq"
grep -q 'def bank09Representative3x2Ctx' "$BASE" || \
  fail "missing representative three-input/two-output context"
grep -q 'theorem bank09_obs_eq_3x2_witness' "$BASE" || \
  fail "missing closed non-vacuity witness"
grep -q 'bank09_pin_of' "$PROBE" "$BASE" || fail "probe does not compare against bank09_pin_of"
grep -q 'isSuccessful' "$PROBE" || fail "probe does not compare residual Success"
grep -q 'CabolBlaster.ObsCongruenceProbeBase' "$RUNNER" || \
  fail "runner does not build the proof-clean base first"
grep -q 'CabolBlaster.ObsCongruenceProbe' "$RUNNER" || \
  fail "runner does not target the congruence module"
grep -q 'BLASTER_LAKE_TIMEOUT_SECONDS' "$RUNNER" || \
  fail "runner does not impose the Lake wall-clock cap"
grep -q 'BLASTER_LAKE_PREP_CEK=1' "$RUNNER" || \
  fail "runner does not use the stack-safe CEK preparation path"

echo "ok: bank-09 congruence probe structural guard"
