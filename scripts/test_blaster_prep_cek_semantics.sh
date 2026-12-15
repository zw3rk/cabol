#!/usr/bin/env bash
# Compare specialized #prep_uplc output with the pinned upstream CEK machine.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
FIXTURE_ROOT="$REPO_ROOT/test/blaster_prep_cek"
PATCH="$SCRIPT_DIR/blaster_prep_cek.patch"
PROFILE_TRANSFORMER="$SCRIPT_DIR/apply_blaster_prep_cek_legacy_profile.py"
CABOL="$REPO_ROOT/_build/default/src/cabol.exe"
LAKE=${LAKE:-$(command -v lake 2>/dev/null || true)}
SEMANTIC_LAKE_SECONDS=900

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
    fail "official prepared-CEK semantics rejects inherited override: $name"
  fi
done

[ -x "$CABOL" ] || fail "cabol executable is not executable: $CABOL"
[ -n "${BLASTER_NIX_DEPS:-}" ] || fail "BLASTER_NIX_DEPS is required for the focused semantic gate"
[ -d "$BLASTER_NIX_DEPS/vendor" ] || fail "BLASTER_NIX_DEPS has no vendor tree: $BLASTER_NIX_DEPS"
[ -x "$LAKE" ] || fail "lake executable is not executable: $LAKE"
[ -r "$PATCH" ] || fail "specialized CEK patch is not readable: $PATCH"
[ -r "$FIXTURE_ROOT/PrepCekDifferential.lean" ] || fail "missing Lean differential module"
[ -r "$FIXTURE_ROOT/PrepCekSymbolicData.lean" ] || fail "missing symbolic-data differential module"
[ -r "$FIXTURE_ROOT/LegacyDifferential.lean" ] || fail "missing legacy Lean differential module"
[ -r "$PROFILE_TRANSFORMER" ] || fail "missing production legacy profile transformer"
[ "$(find "$FIXTURE_ROOT/fixtures" -maxdepth 1 -name '*.uplc' | wc -l | tr -d ' ')" -eq 51 ] ||
  fail "base semantic gate requires exactly 51 UPLC fixtures"
[ "$(find "$FIXTURE_ROOT/symbolic_fixtures" -maxdepth 1 -name '*.uplc' | wc -l | tr -d ' ')" -eq 8 ] ||
  fail "symbolic-data semantic gate requires exactly eight UPLC fixtures"
[ "$(find "$FIXTURE_ROOT/legacy_fixtures" -maxdepth 1 -name '*.uplc' | wc -l | tr -d ' ')" -eq 6 ] ||
  fail "legacy semantic gate requires exactly six symbolic UPLC fixtures"
[ "$(grep -Ec '^theorem cell_.*_exec_eq_oracle' "$FIXTURE_ROOT/PrepCekDifferential.lean")" -eq 51 ] ||
  fail "base semantic gate requires exactly 51 named exec theorems"
[ "$(grep -Ec '^theorem cell_.*_prop_eq_oracle' "$FIXTURE_ROOT/PrepCekDifferential.lean")" -eq 51 ] ||
  fail "base semantic gate requires exactly 51 named prop theorems"
[ "$(grep -Ec '^theorem cell_symbolic_.*_exec_eq_oracle' "$FIXTURE_ROOT/PrepCekSymbolicData.lean")" -eq 7 ] ||
  fail "symbolic-data semantic gate requires exactly seven named exec theorems"
[ "$(grep -Ec '^theorem cell_symbolic_.*_prop_eq_oracle' "$FIXTURE_ROOT/PrepCekSymbolicData.lean")" -eq 7 ] ||
  fail "symbolic-data semantic gate requires exactly seven named prop theorems"
[ "$(grep -Ec '^#assert_shared_shape_continuations appliedSymbolicUnConstr' "$FIXTURE_ROOT/PrepCekSymbolicData.lean")" -eq 3 ] ||
  fail "symbolic-data semantic gate requires three shared-continuation checks"
[ "$(grep -Ec '^#assert_symbolic_data_fallback appliedSymbolic(UnConstrFallback|UnknownFields)' "$FIXTURE_ROOT/PrepCekSymbolicData.lean")" -eq 2 ] ||
  fail "symbolic-data semantic gate requires mixed-data and unknown-list fallback checks"
[ "$(grep -Ec '^theorem legacy_(datalist|pairdatalist)_(head|tail|null)_exec_eq_oracle' "$FIXTURE_ROOT/LegacyDifferential.lean")" -eq 6 ] ||
  fail "legacy semantic gate requires exactly six named exec theorems"
[ "$(grep -Ec '^theorem legacy_(datalist|pairdatalist)_(head|tail|null)_prop_eq_oracle' "$FIXTURE_ROOT/LegacyDifferential.lean")" -eq 6 ] ||
  fail "legacy semantic gate requires exactly six named prop theorems"
[ "$(grep -Ec '^theorem legacy_datalist_null_(nil|cons)_prop_eq_oracle' "$FIXTURE_ROOT/LegacyDifferential.lean")" -eq 2 ] ||
  fail "legacy semantic gate requires exact nil and cons DataList null witnesses"
if grep -Eq '(^|[^[:alnum:]_])(sorry|axiom)([^[:alnum:]_]|$)' \
    "$FIXTURE_ROOT/PrepCekDifferential.lean" \
    "$FIXTURE_ROOT/PrepCekSymbolicData.lean" \
    "$FIXTURE_ROOT/LegacyDifferential.lean"; then
  fail "semantic differential must not contain sorry or axioms"
fi
python3 - "$FIXTURE_ROOT/PrepCekDifferential.lean" <<'PY'
import collections
import pathlib
import re
import sys

source = pathlib.Path(sys.argv[1]).read_text()
if re.search(r"\bsimp_all\b(?!\s+only\s*\[)", source):
    raise SystemExit("semantic differential contains broad simp_all")
calls = [re.sub(r"\s+", "", body) for body in
         re.findall(r"\bsimp_all\s+only\s*\[([^]]*)\]", source)]
expected = collections.Counter({
    "instFunctorOption,Option.map,runSteps,step": 1,
    "runSteps,step": 1,
})
if collections.Counter(calls) != expected:
    raise SystemExit(
        f"semantic differential simp_all sets changed: {calls!r}"
    )
PY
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
cp "$FIXTURE_ROOT/PrepCekSymbolicData.lean" \
  "$project/CabolBlaster/PrepCekSymbolicData.lean"
cp "$FIXTURE_ROOT/LegacyDifferential.lean" \
  "$project/CabolBlaster/LegacyDifferential.lean"
mkdir -p "$project/artifacts/prep_cek"
cp "$FIXTURE_ROOT"/fixtures/*.uplc "$project/artifacts/prep_cek/"
mkdir -p "$project/artifacts/prep_cek_symbolic"
cp "$FIXTURE_ROOT"/symbolic_fixtures/*.uplc \
  "$project/artifacts/prep_cek_symbolic/"
mkdir -p "$project/artifacts/prep_cek_legacy"
cp "$FIXTURE_ROOT"/legacy_fixtures/*.uplc "$project/artifacts/prep_cek_legacy/"

cp -R "$BLASTER_NIX_DEPS/vendor" "$project/vendor"
chmod -R u+w "$project/vendor"
cp "$BLASTER_NIX_DEPS/lake-manifest.json" "$project/lake-manifest.json"
[ -f "$BLASTER_NIX_DEPS/lean-toolchain" ] && \
  cp "$BLASTER_NIX_DEPS/lean-toolchain" "$project/lean-toolchain"
cp "$FIXTURE_ROOT/lakefile.lean" "$project/lakefile.lean"

python3 "$SCRIPT_DIR/patch_blaster_match.py" \
  "$project/vendor/Blaster/Blaster/Optimize/Rewriting/NormalizeMatch.lean"

plutus_core="$project/vendor/PlutusCore"
prep="$plutus_core/PlutusCore/UPLC/PreProcess.lean"
[ -r "$prep" ] || fail "pinned upstream PreProcess.lean is missing: $prep"

if ! (cd "$plutus_core" && git apply --unidiff-zero --check "$PATCH"); then
  fail "specialized CEK patch did not apply to pinned upstream PlutusCore"
fi
(cd "$plutus_core" && git apply --unidiff-zero "$PATCH")
printf 'enabled #prep_uplc specialized CEK preparation: %s\n' "$prep" >&2
base_prep="$workdir/PreProcess.base.lean"
cp "$prep" "$base_prep"

(
  cd "$project"
  "$REPO_ROOT/scripts/run_lake_timeout.sh" \
    "$SEMANTIC_LAKE_SECONDS" -- \
    "$LAKE" build CabolBlaster.PrepCekDifferential
)

(
  cd "$project"
  "$REPO_ROOT/scripts/run_lake_timeout.sh" \
    "$SEMANTIC_LAKE_SECONDS" -- \
    "$LAKE" build CabolBlaster.PrepCekSymbolicData
)

for profile in full data-only; do
  cp "$base_prep" "$prep"
  python3 "$PROFILE_TRANSFORMER" "$profile" "$prep"
  case "$profile" in
    full)
      grep -qF 'cabolMkDataListCaseState xs onCons onNil' "$prep" ||
        fail "full legacy profile lost DataList case preparation"
      grep -qF 'cabolMkPairDataListCaseState xs onCons onNil' "$prep" ||
        fail "full legacy profile lost PairDataList case preparation"
      ;;
    data-only)
      grep -qF 'cabolMkDataListCaseState xs onCons onNil' "$prep" ||
        fail "data-only legacy profile lost DataList case preparation"
      grep -qF 'cabolMkResidualOp ``cabolRunPairDataListOpResidual' "$prep" ||
        fail "data-only legacy profile did not preserve PairDataList base path"
      if grep -qF 'cabolMkPairDataListCaseState xs onCons onNil' "$prep"; then
        fail "data-only legacy profile enabled PairDataList case preparation"
      fi
      ;;
  esac
  printf 'enabled fixed %s legacy-list profile: %s\n' "$profile" "$prep" >&2
  (
    cd "$project"
    "$REPO_ROOT/scripts/run_lake_timeout.sh" \
      "$SEMANTIC_LAKE_SECONDS" -- \
      "$LAKE" build CabolBlaster.LegacyDifferential
  )
done

printf '✓ 51 base, 7 symbolic-data, and 12 legacy-profile prepared-CEK cells match the independent upstream CEK oracle\n'
