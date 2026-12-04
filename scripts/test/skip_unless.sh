#!/bin/sh
# Lane 66: opt-in Midnight skip for the family staging gate.
#
# Usage: skip_unless.sh <suite> <exe> [args...]
#
# When CABOL_GATE_SKIP_MIDNIGHT=1 is set, print exactly one line
#   SKIPPED (CABOL_GATE_SKIP_MIDNIGHT=1): <suite>
# and exit 0 without running the suite. Otherwise exec the suite unchanged,
# so the default run is byte-for-byte identical to running %{test} directly.
set -u
suite=${1:?usage: skip_unless.sh <suite> <exe> [args...]}
shift
if [ "${CABOL_GATE_SKIP_MIDNIGHT:-}" = "1" ]; then
  printf 'SKIPPED (CABOL_GATE_SKIP_MIDNIGHT=1): %s\n' "$suite"
  exit 0
fi
# dune passes %{test} as a bare file name in the test's own directory;
# exec would search PATH for it, so run it by path.
exe=${1:?usage: skip_unless.sh <suite> <exe> [args...]}
shift
case $exe in
  */*) ;;
  *) exe=./$exe ;;
esac
exec "$exe" "$@"
