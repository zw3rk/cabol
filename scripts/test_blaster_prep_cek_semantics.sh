#!/usr/bin/env bash
# Compare specialized #prep_uplc output with the pinned upstream CEK machine.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
FIXTURE_ROOT="$REPO_ROOT/test/blaster_prep_cek"
PATCH=${BLASTER_LAKE_PREP_CEK_PATCH:-"$SCRIPT_DIR/blaster_prep_cek.patch"}
LAKE=${LAKE:-$(command -v lake 2>/dev/null || true)}

fail() {
  printf '✗ %s\n' "$*" >&2
  exit 1
}

if [ -n "${CABOL:-}" ]; then
  :
elif [ -x "$REPO_ROOT/_build/default/src/cabol.exe" ]; then
  CABOL="$REPO_ROOT/_build/default/src/cabol.exe"
else
  fail "cabol executable not found; run 'dune build src/cabol.exe' first"
fi

[ -x "$CABOL" ] || fail "cabol executable is not executable: $CABOL"
[ -n "${BLASTER_NIX_DEPS:-}" ] || fail "BLASTER_NIX_DEPS is required for the focused semantic gate"
[ -d "$BLASTER_NIX_DEPS/vendor" ] || fail "BLASTER_NIX_DEPS has no vendor tree: $BLASTER_NIX_DEPS"
[ -x "$LAKE" ] || fail "lake executable is not executable: $LAKE"
[ -r "$PATCH" ] || fail "specialized CEK patch is not readable: $PATCH"
[ -r "$FIXTURE_ROOT/PrepCekDifferential.lean" ] || fail "missing Lean differential module"
[ -r "$FIXTURE_ROOT/fixtures/subtract.uplc" ] || fail "missing subtraction fixture"
[ -r "$FIXTURE_ROOT/lakefile.lean" ] || fail "missing focused Lake configuration"

workdir=$(mktemp -d)
cleanup() {
  rm -rf -- "$workdir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

project="$workdir/prep-cek-semantics.blaster"
uplc="$workdir/blaster_true_theorem_test.uplc"

"$CABOL" compile -O 3 "$REPO_ROOT/test/contracts/blaster_true_theorem_test.cabol" \
  -o "$uplc" \
  --blaster "$project" \
  --blaster-prep-fuel 10000 \
  --blaster-solver-timeout 10 >/dev/null

cp "$FIXTURE_ROOT/PrepCekDifferential.lean" \
  "$project/CabolBlaster/PrepCekDifferential.lean"
mkdir -p "$project/artifacts/prep_cek"
cp "$FIXTURE_ROOT"/fixtures/*.uplc "$project/artifacts/prep_cek/"

cp -R "$BLASTER_NIX_DEPS/vendor" "$project/vendor"
chmod -R u+w "$project/vendor"
cp "$BLASTER_NIX_DEPS/lake-manifest.json" "$project/lake-manifest.json"
[ -f "$BLASTER_NIX_DEPS/lean-toolchain" ] && \
  cp "$BLASTER_NIX_DEPS/lean-toolchain" "$project/lean-toolchain"
cp "$FIXTURE_ROOT/lakefile.lean" "$project/lakefile.lean"

plutus_core="$project/vendor/PlutusCore"
prep="$plutus_core/PlutusCore/UPLC/PreProcess.lean"
[ -r "$prep" ] || fail "pinned upstream PreProcess.lean is missing: $prep"

if ! (cd "$plutus_core" && git apply --unidiff-zero --check "$PATCH"); then
  fail "specialized CEK patch did not apply to pinned upstream PlutusCore"
fi
(cd "$plutus_core" && git apply --unidiff-zero "$PATCH")
printf 'enabled #prep_uplc specialized CEK preparation: %s\n' "$prep" >&2

(
  cd "$project"
  "$REPO_ROOT/scripts/run_lake_timeout.sh" \
    "${BLASTER_LAKE_TIMEOUT_SECONDS:-300}" -- \
    "$LAKE" build CabolBlaster.PrepCekDifferential
)

printf '✓ specialized CEK output matches the independent upstream CEK oracle\n'
