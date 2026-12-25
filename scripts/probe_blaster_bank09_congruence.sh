#!/usr/bin/env bash
# Build the one-arrangement bank-09 observation-congruence experiment.

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
SOURCE="$REPO_ROOT/test/contracts/bank_09_twin_bank_double_satisfaction_defect.cabol"
FIXTURES="$REPO_ROOT/test/blaster_bank09_deep_pin"
TARGET=CabolBlaster.ObsCongruenceProbe
BASE_TARGET=CabolBlaster.ObsCongruenceProbeBase
LAKE_TIMEOUT=${BLASTER_LAKE_TIMEOUT_SECONDS:-180}
BASE_TIMEOUT=${BLASTER_BANK09_BASE_TIMEOUT_SECONDS:-300}

fail() { echo "FAIL: $*" >&2; exit 1; }

if [ -n "${CABOL:-}" ]; then
  CABOL_BIN=$CABOL
elif [ -x "$REPO_ROOT/_build/default/src/cabol.exe" ]; then
  CABOL_BIN="$REPO_ROOT/_build/default/src/cabol.exe"
else
  fail "cabol executable missing; run 'nix develop -c dune build src/cabol.exe' first"
fi

[ -x "$CABOL_BIN" ] || fail "cabol executable is not executable: $CABOL_BIN"
[ -s "$FIXTURES/ObsCongruenceProbe.lean" ] || fail "missing congruence fixture"

if [ -n "${BANK09_CONGRUENCE_WORKDIR:-}" ]; then
  PROBE_ROOT=$BANK09_CONGRUENCE_WORKDIR
  mkdir -p "$PROBE_ROOT"
else
  PROBE_ROOT=$(mktemp -d "${TMPDIR:-/tmp}/cabol-bank09-congruence.XXXXXX")
fi
PROJECT="$PROBE_ROOT/bank-09-twin-bank.blaster"
UPLC="$PROBE_ROOT/bank-09-twin-bank.uplc"
BASE_LOG="$PROBE_ROOT/bank-09-congruence-base.log"
LOG="$PROBE_ROOT/bank-09-congruence.log"

[ ! -e "$PROJECT" ] || fail "probe project already exists: $PROJECT"

echo "bank-09 observation-congruence probe"
echo "  workdir: $PROBE_ROOT"
echo "  base:    $BASE_TARGET (${BASE_TIMEOUT}s cap)"
echo "  target:  $TARGET"
echo "  cap:     ${LAKE_TIMEOUT}s per Lake command"

"$CABOL_BIN" compile -O 3 "$SOURCE" -o "$UPLC" --blaster "$PROJECT" \
  --blaster-prep-fuel 10000 --blaster-solver-timeout 10

# Project-local CEK preparation expects this path even before Lake has written
# its first build artifact.
mkdir -p "$PROJECT/.lake"
cp "$FIXTURES/PinnedConversion.lean" "$PROJECT/CabolBlaster/"
cp "$FIXTURES/ObsCongruenceProbeBase.lean" "$PROJECT/CabolBlaster/"
cp "$FIXTURES/ObsCongruenceProbe.lean" "$PROJECT/CabolBlaster/"

# First require the definitions and closed observation-equality witness to
# build without any admitted theorem.  Its cold dependency budget is separate
# from the semantic experiment's 180-second cap.
set +e
BLASTER_ALLOW_EXTRA_TARGETS=1 \
BLASTER_LAKE_PREP_CEK=1 \
BLASTER_LAKE_REUSE=0 \
BLASTER_LAKE_TIMEOUT_SECONDS="$BASE_TIMEOUT" \
  "$SCRIPT_DIR/run_blaster_manifest.sh" "$PROJECT" "$BASE_TARGET" 2>&1 | tee "$BASE_LOG"
base_rc=${PIPESTATUS[0]}
set -e

if [ "$base_rc" -ne 0 ]; then
  echo "BASE-ERROR: bank-09 observation definitions/witness did not build (rc=$base_rc)" >&2
  echo "  log:     $BASE_LOG"
  exit "$base_rc"
fi
echo "BASE-VALID: bank-09 observation definitions and closed witness"

set +e
BLASTER_ALLOW_EXTRA_TARGETS=1 \
BLASTER_LAKE_PREP_CEK=1 \
BLASTER_LAKE_REUSE=0 \
BLASTER_LAKE_TIMEOUT_SECONDS="$LAKE_TIMEOUT" \
  "$SCRIPT_DIR/run_blaster_manifest.sh" "$PROJECT" "$TARGET" 2>&1 | tee "$LOG"
rc=${PIPESTATUS[0]}
set -e

case "$rc" in
  0)
    echo "VALID: bank-09 3x2 observation-congruence probe"
    ;;
  124|137)
    # 137 = SIGKILL after timeout -k grace; normalize to timeout (R2).
    echo "TIMEOUT: bank-09 3x2 observation-congruence probe (${LAKE_TIMEOUT}s cap)" >&2
    ;;
  *)
    if grep -q 'Falsified' "$LOG"; then
      echo "FALSIFIED: bank-09 3x2 observation-congruence probe" >&2
    else
      echo "ERROR: bank-09 3x2 observation-congruence probe (rc=$rc)" >&2
    fi
    ;;
esac

echo "  base log: $BASE_LOG"
echo "  log:     $LOG"
exit "$rc"
