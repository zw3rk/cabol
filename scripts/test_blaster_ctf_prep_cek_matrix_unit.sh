#!/usr/bin/env bash
# Verify the sealed prepared-CEK matrix without compiling any Lean project.

# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
MATRIX="$REPO_ROOT/test/blaster_prep_cek/ctf-matrix.tsv"
EXECUTOR="$REPO_ROOT/test/blaster_prep_cek/run_ctf_matrix.sh"
FAKE_DRIVER="$REPO_ROOT/test/blaster_prep_cek/fake_ctf_driver.sh"
PRODUCT="$SCRIPT_DIR/test_blaster_ctf_prep_cek_matrix.sh"
MAPPINGS="$SCRIPT_DIR/cardano_ctf_mappings.sh"

fail() {
  printf '✗ %s\n' "$*" >&2
  exit 1
}

for path in "$MATRIX" "$EXECUTOR" "$FAKE_DRIVER" "$PRODUCT" "$MAPPINGS"; do
  [ -r "$path" ] || fail "required matrix test input is missing: $path"
done
[ -x "$EXECUTOR" ] && [ -x "$FAKE_DRIVER" ] && [ -x "$PRODUCT" ] ||
  fail "matrix test executables are not executable"

workdir=$(mktemp -d)
cleanup() {
  rm -rf -- "$workdir"
}
trap cleanup EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

labels="$workdir/matrix.labels"
mapped="$workdir/mapped.labels"
record="$workdir/matrix.actual"
: > "$record"
cut -f1 "$MATRIX" > "$labels"
# shellcheck source=scripts/cardano_ctf_mappings.sh
. "$MAPPINGS"
cardano_ctf_mappings | cut -d '|' -f1 > "$mapped"
diff -u "$mapped" "$labels" || fail "matrix labels/order differ from all 24 committed CTF mappings"

[ "$(wc -l < "$MATRIX" | tr -d ' ')" -eq 24 ] || fail "matrix TSV must have exactly 24 rows"
[ "$(awk -F '\t' '$2 == "plain" && $3 == "3600" { n++ } END { print n+0 }' "$MATRIX")" -eq 20 ] || fail "unexpected plain/3600 row count (19 former-1200 + bank-13; Wave-H measured amendment)"
[ "$(awk -F '\t' '$2 == "legacy-list" && $3 == "3600" { n++ } END { print n+0 }' "$MATRIX")" -eq 3 ] || fail "unexpected legacy-list/3600 row count (ctf-06/07/09; Wave-H measured amendment)"
grep -Fqx $'ctf-07-multisig-treasury-v2\tlegacy-list\t3600' "$MATRIX" || fail "CTF-07 profile or cap drifted"
grep -Fqx $'bank-04-lifecycle\tlegacy-list-data-only\t3600' "$MATRIX" || fail "bank-04 profile or cap drifted (Wave-H measured amendment)"
grep -Fqx $'bank-13-almost-there\tplain\t3600' "$MATRIX" || fail "bank-13 profile or cap drifted"

BLASTER_NIX_DEPS=/sealed/nix-deps \
BLASTER_NIX_PROOF_TOOLS=/sealed/proof-tools \
LAKE=/sealed/proof-tools/bin/lake \
  "$EXECUTOR" "$MATRIX" "$FAKE_DRIVER" "$REPO_ROOT" "$record" \
  >"$workdir/executor.stdout" 2>"$workdir/executor.stderr"

if grep -Fq 'prepared-CEK product matrix complete' "$workdir/executor.stdout" "$workdir/executor.stderr"; then
  fail "unit executor printed the official product completion claim"
fi
[ "$(wc -l < "$record" | tr -d ' ')" -eq 24 ] || fail "fake driver did not execute 24 rows"

expected_targets=CabolBlaster.Prepared,CabolBlaster.Obligations,CabolBlaster.Theorems,CabolBlaster.Diagnostics
awk -F '\t' \
  -v cabol="$REPO_ROOT/_build/default/src/cabol.exe" \
  -v runner="$REPO_ROOT/scripts/run_blaster_manifest.sh" \
  -v targets="$expected_targets" '
  $6 != "0" || $7 != "1" || $8 != cabol || $9 != runner ||
  $10 != targets || $11 != "3" || $12 != "10000" || $13 != "10" ||
  $14 != "unset" { bad=1 }
  END { exit bad }
' "$record" || fail "fake driver observed an unsealed product control"

[ "$(awk -F '\t' '$2 == "plain" && $3 == "3600" && $4 == "unset" && $5 == "unset" { n++ } END { print n+0 }' "$record")" -eq 20 ] || fail "plain profile leaked legacy variables (20 plain rows after the Wave-H amendment)"
grep -Fqx $'ctf-07-multisig-treasury-v2\tlegacy-list\t3600\t1\tunset\t0\t1\t'"$REPO_ROOT/_build/default/src/cabol.exe"$'\t'"$REPO_ROOT/scripts/run_blaster_manifest.sh"$'\t'"$expected_targets"$'\t3\t10000\t10\tunset\t/sealed/proof-tools\t/sealed/proof-tools/bin/lake\tunset\tunset' "$record" || fail "CTF-07 sealed environment drifted"
grep -Fqx $'bank-04-lifecycle\tlegacy-list-data-only\t3600\t1\t1\t0\t1\t'"$REPO_ROOT/_build/default/src/cabol.exe"$'\t'"$REPO_ROOT/scripts/run_blaster_manifest.sh"$'\t'"$expected_targets"$'\t3\t10000\t10\tunset\t/sealed/proof-tools\t/sealed/proof-tools/bin/lake\tunset\tunset' "$record" || fail "bank-04 sealed environment drifted"

# WO-B-ENV positive: the approved Nix proof-tool identity and its matching
# Lake must cross the sealed boundary byte-identical in every one of the 24
# rows (every row targets CabolBlaster.Theorems, so every row is
# evidence-bearing), while non-whitelisted inherited variables stay unset.
awk -F '\t' \
  -v tools=/sealed/proof-tools \
  -v lake=/sealed/proof-tools/bin/lake '
  $15 != tools || $16 != lake || $17 != "unset" || $18 != "unset" { bad=1 }
  END { exit bad }
' "$record" ||
  fail "fake driver did not observe the byte-equal BLASTER_NIX_PROOF_TOOLS/LAKE pair at the runner boundary"

# WO-B-ENV negative: a missing or empty BLASTER_NIX_PROOF_TOOLS must fail
# closed before any row executes, so the fake driver writes nothing and the
# shim Lake is never invoked.
shim_bin="$workdir/shim-bin"
mkdir "$shim_bin"
cat > "$shim_bin/lake" <<'EOF'
#!/usr/bin/env bash
touch "$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)/lake.invoked"
exit 99
EOF
chmod +x "$shim_bin/lake"
shim_path="$shim_bin:$PATH"
negative_record="$workdir/matrix.negative"
: > "$negative_record"

set +e
env -u BLASTER_NIX_PROOF_TOOLS \
  PATH="$shim_path" \
  BLASTER_NIX_DEPS=/sealed/nix-deps \
  LAKE="$shim_bin/lake" \
  "$EXECUTOR" "$MATRIX" "$FAKE_DRIVER" "$REPO_ROOT" "$negative_record" \
  >"$workdir/negative-missing.stdout" 2>"$workdir/negative-missing.stderr"
missing_status=$?
set -e
[ "$missing_status" -ne 0 ] ||
  fail "matrix accepted a missing BLASTER_NIX_PROOF_TOOLS"
grep -Fq 'BLASTER_NIX_PROOF_TOOLS is required' "$workdir/negative-missing.stderr" ||
  fail "missing BLASTER_NIX_PROOF_TOOLS failed for an unexpected reason"

set +e
env PATH="$shim_path" \
  BLASTER_NIX_DEPS=/sealed/nix-deps \
  BLASTER_NIX_PROOF_TOOLS= \
  LAKE="$shim_bin/lake" \
  "$EXECUTOR" "$MATRIX" "$FAKE_DRIVER" "$REPO_ROOT" "$negative_record" \
  >"$workdir/negative-empty.stdout" 2>"$workdir/negative-empty.stderr"
empty_status=$?
set -e
[ "$empty_status" -ne 0 ] ||
  fail "matrix accepted an empty BLASTER_NIX_PROOF_TOOLS"
grep -Fq 'BLASTER_NIX_PROOF_TOOLS is required' "$workdir/negative-empty.stderr" ||
  fail "empty BLASTER_NIX_PROOF_TOOLS failed for an unexpected reason"

# WO-B-ENV negative: a Lake outside the exported proof tools must also fail
# closed at the boundary (evidence law: LAKE is $BLASTER_NIX_PROOF_TOOLS/bin/lake).
set +e
env PATH="$shim_path" \
  BLASTER_NIX_DEPS=/sealed/nix-deps \
  BLASTER_NIX_PROOF_TOOLS=/sealed/other-proof-tools \
  LAKE="$shim_bin/lake" \
  "$EXECUTOR" "$MATRIX" "$FAKE_DRIVER" "$REPO_ROOT" "$negative_record" \
  >"$workdir/negative-lake.stdout" 2>"$workdir/negative-lake.stderr"
lake_status=$?
set -e
[ "$lake_status" -ne 0 ] ||
  fail 'matrix accepted a Lake that is not $BLASTER_NIX_PROOF_TOOLS/bin/lake'
grep -Fq 'LAKE must be' "$workdir/negative-lake.stderr" ||
  fail "mismatched Lake failed for an unexpected reason"

[ "$(wc -l < "$negative_record" | tr -d ' ')" -eq 0 ] ||
  fail "matrix executed driver rows despite the rejected proof-tool environment"
[ ! -e "$shim_bin/lake.invoked" ] ||
  fail "Lake was invoked despite the rejected proof-tool environment"

# WO-B-ENV negative: inherited non-whitelisted variables must still not leak
# across the boundary even when the proof-tool passthrough is active.
sealed_record="$workdir/matrix.sealed"
: > "$sealed_record"
set +e
env PATH="$PATH" \
  BLASTER_NIX_DEPS=/sealed/nix-deps \
  BLASTER_NIX_PROOF_TOOLS=/sealed/proof-tools \
  LAKE=/sealed/proof-tools/bin/lake \
  BLASTER_CTF_WORKDIR=/poison/workdir \
  BLASTER_CTF_MATRIX_DRIVER=/poison/driver \
  BLASTER_LAKE_PREP_CEK_PATCH=/poison/patch \
  "$EXECUTOR" "$MATRIX" "$FAKE_DRIVER" "$REPO_ROOT" "$sealed_record" \
  >"$workdir/sealed.stdout" 2>"$workdir/sealed.stderr"
sealed_status=$?
set -e
[ "$sealed_status" -eq 0 ] ||
  fail "matrix rejected a sealed proof-tool environment"
[ "$(wc -l < "$sealed_record" | tr -d ' ')" -eq 24 ] ||
  fail "sealed-environment matrix did not execute 24 rows"
awk -F '\t' \
  -v tools=/sealed/proof-tools \
  -v lake=/sealed/proof-tools/bin/lake '
  $14 != "unset" || $15 != tools || $16 != lake ||
  $17 != "unset" || $18 != "unset" { bad=1 }
  END { exit bad }
' "$sealed_record" ||
  fail "inherited non-whitelisted environment leaked across the sealed matrix boundary"

for name in \
  BLASTER_CTF_MATRIX_DRIVER BLASTER_CTF_MATRIX_TIMEOUT_SECONDS \
  BLASTER_LAKE_TIMEOUT_SECONDS BLASTER_LAKE_PREP_CEK_PATCH CABOL \
  BLASTER_MANIFEST_RUNNER BLASTER_CTF_CASES BLASTER_CTF_TARGETS \
  BLASTER_CTF_OPTIMIZATION_LEVEL BLASTER_CTF_PREP_FUEL \
  BLASTER_CTF_SOLVER_TIMEOUT BLASTER_CTF_WORKDIR BLASTER_CTF_KEEP_WORKDIR; do
  if env "$name=poison" "$PRODUCT" >"$workdir/reject.stdout" 2>"$workdir/reject.stderr"; then
    fail "official product matrix accepted forbidden override: $name"
  fi
  grep -Fq "rejects inherited override: $name" "$workdir/reject.stderr" ||
    fail "official product matrix rejected $name for an unexpected reason"
done

printf '✓ sealed exact 24-row matrix, caps, paths, controls, proof-tool passthrough, and environment isolation\n'
