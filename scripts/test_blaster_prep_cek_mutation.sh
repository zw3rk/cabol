#!/usr/bin/env bash
# Require every prepared-CEK semantic family mutant to fail its named theorem.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
FIXTURE_ROOT="$REPO_ROOT/test/blaster_prep_cek"
BASE_PATCH="$SCRIPT_DIR/blaster_prep_cek.patch"
CABOL="$REPO_ROOT/_build/default/src/cabol.exe"
LAKE=${LAKE:-$(command -v lake 2>/dev/null || true)}
MUTANT_LAKE_SECONDS=300

fail() {
  printf '✗ %s\n' "$*" >&2
  exit 1
}

for name in \
  BLASTER_CTF_MATRIX_DRIVER \
  BLASTER_CTF_MATRIX_TIMEOUT_SECONDS \
  BLASTER_LAKE_TIMEOUT_SECONDS \
  BLASTER_LAKE_PREP_CEK_PATCH \
  CABOL \
  BLASTER_MANIFEST_RUNNER \
  BLASTER_CTF_CASES \
  BLASTER_CTF_TARGETS \
  BLASTER_CTF_OPTIMIZATION_LEVEL \
  BLASTER_CTF_PREP_FUEL \
  BLASTER_CTF_SOLVER_TIMEOUT \
  BLASTER_CTF_WORKDIR \
  BLASTER_CTF_KEEP_WORKDIR; do
  if env | grep -q "^${name}="; then
    fail "prepared-CEK mutation gate rejects inherited override: $name"
  fi
done

[ -x "$CABOL" ] || fail "cabol executable is not executable: $CABOL"
[ -n "${BLASTER_NIX_DEPS:-}" ] || fail "BLASTER_NIX_DEPS is required for the focused mutation gate"
[ -d "$BLASTER_NIX_DEPS/vendor" ] || fail "BLASTER_NIX_DEPS has no vendor tree: $BLASTER_NIX_DEPS"
[ -x "$LAKE" ] || fail "lake executable is not executable: $LAKE"
[ -r "$BASE_PATCH" ] || fail "specialized CEK patch is not readable: $BASE_PATCH"
[ -r "$FIXTURE_ROOT/mutants.tsv" ] || fail "missing exact mutant manifest"
[ -r "$FIXTURE_ROOT/mutate_prep.py" ] || fail "missing fixed mutation helper"
[ "$(awk 'NF { count++ } END { print count + 0 }' "$FIXTURE_ROOT/mutants.tsv")" -eq 13 ] ||
  fail "mutation gate requires exactly 13 mutant families"
[ "$(cut -f1 "$FIXTURE_ROOT/mutants.tsv" | sort -u | wc -l | tr -d ' ')" -eq 13 ] ||
  fail "mutation family identifiers are not unique"

workdir=$(mktemp -d)
cleanup() {
  rm -rf -- "$workdir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

project="$workdir/prep-cek-mutation.blaster"
uplc="$workdir/blaster_true_theorem_test.uplc"

"$CABOL" compile -O 3 "$REPO_ROOT/test/contracts/blaster_true_theorem_test.cabol" \
  -o "$uplc" \
  --blaster "$project" \
  --blaster-prep-fuel 10000 \
  --blaster-solver-timeout 10 >/dev/null

cp "$FIXTURE_ROOT/PrepCekDifferential.lean" \
  "$project/CabolBlaster/PrepCekDifferential.lean"
cp "$FIXTURE_ROOT/LegacyDifferential.lean" \
  "$project/CabolBlaster/LegacyDifferential.lean"
mkdir -p "$project/artifacts/prep_cek" "$project/artifacts/prep_cek_legacy"
cp "$FIXTURE_ROOT"/fixtures/*.uplc "$project/artifacts/prep_cek/"
cp "$FIXTURE_ROOT"/legacy_fixtures/*.uplc "$project/artifacts/prep_cek_legacy/"

cp -R "$BLASTER_NIX_DEPS/vendor" "$project/vendor"
chmod -R u+w "$project/vendor"
cp "$BLASTER_NIX_DEPS/lake-manifest.json" "$project/lake-manifest.json"
[ -f "$BLASTER_NIX_DEPS/lean-toolchain" ] && \
  cp "$BLASTER_NIX_DEPS/lean-toolchain" "$project/lean-toolchain"
cp "$FIXTURE_ROOT/lakefile.lean" "$project/lakefile.lean"

plutus_core="$project/vendor/PlutusCore"
prep="$plutus_core/PlutusCore/UPLC/PreProcess.lean"
upstream_prep="$workdir/PreProcess.upstream.lean"
cp "$prep" "$upstream_prep"

run_mutant() {
  local mutant=$1
  local kind=$2
  local profile=$3
  local target=$4
  local theorem=$5
  local mutant_patch="$workdir/$mutant.patch"
  local log="$workdir/$mutant.log"

  case "$target" in
    CabolBlaster.PrepCekDifferential)
      grep -qF "theorem $theorem" "$FIXTURE_ROOT/PrepCekDifferential.lean" ||
        fail "$mutant names missing base theorem: $theorem"
      ;;
    CabolBlaster.LegacyDifferential)
      grep -qF "theorem $theorem" "$FIXTURE_ROOT/LegacyDifferential.lean" ||
        fail "$mutant names missing legacy theorem: $theorem"
      ;;
    *) fail "$mutant has forbidden target: $target" ;;
  esac

  cp "$upstream_prep" "$prep"
  case "$kind" in
    base)
      [ "$profile" = "-" ] || fail "$mutant base profile must be '-'"
      python3 "$FIXTURE_ROOT/mutate_prep.py" \
        patch "$mutant" "$BASE_PATCH" "$mutant_patch"
      git apply --numstat "$mutant_patch" >/dev/null ||
        fail "$mutant did not produce a valid unified diff: $mutant"
      if ! (cd "$plutus_core" && git apply --unidiff-zero --check "$mutant_patch"); then
        fail "$mutant patch did not apply to pinned upstream: $mutant"
      fi
      (cd "$plutus_core" && git apply --unidiff-zero "$mutant_patch")
      ;;
    legacy)
      case "$profile" in full|data-only) ;; *) fail "$mutant has forbidden legacy profile: $profile" ;; esac
      if ! (cd "$plutus_core" && git apply --unidiff-zero --check "$BASE_PATCH"); then
        fail "committed base patch did not apply before legacy mutant: $mutant"
      fi
      (cd "$plutus_core" && git apply --unidiff-zero "$BASE_PATCH")
      python3 "$FIXTURE_ROOT/apply_legacy_profile.py" "$profile" "$prep"
      python3 "$FIXTURE_ROOT/mutate_prep.py" legacy "$mutant" "$prep" "$prep"
      ;;
    *) fail "$mutant has forbidden kind: $kind" ;;
  esac

  grep -qF 'cabolOptimizePrepSpecialized' "$prep" ||
    fail "$mutant did not reach specialized preparation source: $mutant"
  printf '[mutation] %-34s -> %s\n' "$mutant" "$theorem" >&2
  set +e
  (
    cd "$project"
    "$REPO_ROOT/scripts/run_lake_timeout.sh" "$MUTANT_LAKE_SECONDS" -- \
      "$LAKE" build "$target"
  ) >"$log" 2>&1
  status=$?
  set -e

  if [ "$status" -eq 0 ]; then
    sed -n '1,260p' "$log" >&2
    fail "semantic mutant survived its named oracle theorem: $mutant"
  fi
  grep -Fq -- '[cabol-prep-cek] specialized fuel=128' "$log" || {
    sed -n '1,260p' "$log" >&2
    fail "semantic mutant did not reach specialized CEK preparation: $mutant"
  }
  grep -Fq -- "$theorem" "$log" || {
    sed -n '1,260p' "$log" >&2
    fail "semantic mutant failed before its named theorem: $mutant -> $theorem"
  }
  first_named_failure=$(grep -m1 -E '^error: .*: (cell_|legacy_)' "$log" || true)
  case "$first_named_failure" in
    *"$theorem"*) ;;
    *)
      sed -n '1,260p' "$log" >&2
      fail "semantic mutant first failed an unrelated theorem: $mutant"
      ;;
  esac
  if grep -Eq 'patch did not apply|unknown (constant|identifier)|unexpected token|invalid field' "$log"; then
    sed -n '1,260p' "$log" >&2
    fail "semantic mutant died from a structural failure: $mutant"
  fi
  printf '✓ killed %-34s at %s\n' "$mutant" "$theorem"
}

while IFS=$'\t' read -r mutant kind profile target theorem extra; do
  [ -n "$mutant" ] || continue
  [ -z "${extra:-}" ] || fail "mutant row has extra fields: $mutant"
  run_mutant "$mutant" "$kind" "$profile" "$target" "$theorem"
done < "$FIXTURE_ROOT/mutants.tsv"

printf '✓ all 13 prepared-CEK semantic mutant families reached and failed their named oracle theorems\n'
