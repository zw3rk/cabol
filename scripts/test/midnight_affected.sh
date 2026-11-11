#!/bin/sh
# Lane 66: family-gate helper. Does this batch touch code Midnight links?
#
# Usage: midnight_affected.sh BASE HEAD
#
# Exits 0 and prints the matching paths (one per line) when
# `git diff --name-only BASE HEAD` touches any source of the libraries
# Midnight links (cabol.common -> src/common, cabol.parser -> src/parser,
# cabol.validation -> src/validation; see src/midnight/dune and
# src/midnight_audit/dune), anything under src/midnight* (Midnight itself,
# the midnight_test_support library and the audit executable), the Midnight
# test and goldens (test/test_midnight*, test/golden/midnight), or the
# Midnight stanzas' dune files (test/dune, test/property/dune).
# Otherwise exits 1 (Midnight unaffected: the family gate may set
# CABOL_GATE_SKIP_MIDNIGHT=1). A git failure exits 0 (fail closed: run
# the Midnight suites rather than skip on an unreadable diff).
set -u
base=${1:?usage: midnight_affected.sh BASE HEAD}
head=${2:?usage: midnight_affected.sh BASE HEAD}
paths=$(git diff --name-only "$base" "$head" --) || exit 0
hit=1
for p in $paths; do
  case "$p" in
    src/common/*|src/parser/*|src/validation/*|src/midnight*|test/test_midnight*|test/golden/midnight/*|test/dune|test/property/dune)
      printf '%s\n' "$p"; hit=0;;
  esac
done
exit $hit
