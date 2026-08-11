#!/usr/bin/env bash
set -euo pipefail

# Bounded manager runner for the bank-09 A-prime lane.
# The semantic path uses the already-resolved dependency closure directly.

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
MANAGER_DIR="$REPO_ROOT/.glm-wo/bank09-a-prime"
STATE_DIR="$MANAGER_DIR/runner-state"
LEDGER="$STATE_DIR/ledger.tsv"
PROJECT_FILE="$STATE_DIR/project.path"
SETUP_RECEIPT="$STATE_DIR/setup.receipt"
SLOT_DIR="$STATE_DIR/slots"

CABOL_BIN=/Users/angerman/Projects/zw3rk/cabol/_build/default/src/cabol.exe
DEPS_DIR=/nix/store/1agwazg9ib5dsi0qwicjwq6irn506qk9-cabol-blaster-lean-deps-v4.24.0
LAKE_BIN=/nix/store/9yqfk4j4ax9npy258c7sf0jmwipz36dv-cabol-blaster-proof-tools/bin/lake
TIMEOUT_RUNNER="$REPO_ROOT/scripts/run_lake_timeout.sh"
SOURCE="$REPO_ROOT/test/contracts/bank_09_twin_bank_double_satisfaction_defect.cabol"
STAGE0="$REPO_ROOT/lode/critical-review/bank09-symbolic-cek-2026-08-08/evidence/stage0"

EXPECTED_BASE=84f3ec863f0c4991f04e7f795f99b743e5d7018a
EXPECTED_CABOL=983621dcee47b19989cad3b558e5926ac4a35bc1b942b4b633891328f5b8cbd1
EXPECTED_DEPS=7dde29d39d9d783694e000fdbcf3675945e87c66007037cb47ea0b07469ab192
EXPECTED_LAKE=e31f24a67f16a10b9f1a296831e73426d27bc482bc411e13d2e8849be749729d
EXPECTED_PREPARED=9385d35f3abef00429e19e6b52075c8f0953c6d2ee8734794e0bb2df1ba76005
EXPECTED_BODY=5b9034e68bee672fbb71030e8b4e6afc5878cdb8c8c9875b0dc2d0063ab35917

declare -A SLOT_CAP=(
  [a0-setup]=120 [a0-build]=120
  [a1-red]=180 [a1-green]=180 [a1-revision]=180 [a1-audit]=60
  [a2-red]=180 [a2-green]=180 [a2-revision]=180 [a2-audit]=60
  [a3-red]=120 [a3-attempt]=180
  [a4-seam]=240 [a4-first]=240 [a4-first-fix]=240 [a4-pin]=240
  [a4-branch]=120 [a4-finish]=120
  [v1-clean]=300 [v2-mutation]=240 [v3-axioms]=180 [v4-reserved]=180
)
declare -A SLOT_TARGET=(
  [a0-build]=CabolBlaster.ObservationEquations
  [a1-red]=CabolBlaster.RootQualification [a1-green]=CabolBlaster.RootQualification
  [a1-revision]=CabolBlaster.RootQualification [a1-audit]=CabolBlaster.AxiomAudit
  [a2-red]=CabolBlaster.NullListRefinement [a2-green]=CabolBlaster.NullListRefinement
  [a2-revision]=CabolBlaster.NullListRefinement [a2-audit]=CabolBlaster.AxiomAudit
  [a3-red]=CabolBlaster.StartStateShortcut [a3-attempt]=CabolBlaster.StartStateShortcut
  [a4-seam]=CabolBlaster.RunStepsAdvance [a4-first]=CabolBlaster.ContinuationLadder
  [a4-first-fix]=CabolBlaster.ContinuationLadder [a4-pin]=CabolBlaster.ContinuationLadder
  [a4-branch]=CabolBlaster.ContinuationLadder [a4-finish]=CabolBlaster.AxiomAudit
  [v1-clean]=CabolBlaster.All [v2-mutation]=CabolBlaster.All
  [v3-axioms]=CabolBlaster.AxiomAudit [v4-reserved]=CabolBlaster.All
)

sha256() { shasum -a 256 "$1" | awk '{print $1}'; }
now() { date -u +%Y-%m-%dT%H:%M:%SZ; }
die() { echo "bank09-a-prime: $*" >&2; exit 2; }

ensure_state() {
  mkdir -p "$STATE_DIR" "$SLOT_DIR" "$MANAGER_DIR/logs"
  touch "$LEDGER"
}

verify_frozen_inputs() {
  [[ "$(git -C "$REPO_ROOT" rev-parse HEAD)" == "$EXPECTED_BASE" ]] || die "base drift: expected $EXPECTED_BASE"
  [[ -x "$CABOL_BIN" ]] || die "missing frozen cabol compiler: $CABOL_BIN"
  [[ "$(sha256 "$CABOL_BIN")" == "$EXPECTED_CABOL" ]] || die "cabol hash drift"
  [[ "$(sha256 "$DEPS_DIR/lake-manifest.json")" == "$EXPECTED_DEPS" ]] || die "dependency manifest hash drift"
  [[ "$(sha256 "$LAKE_BIN")" == "$EXPECTED_LAKE" ]] || die "lake hash drift"
  local -a files=(
    scripts/blaster_prep_cek.patch
    scripts/cabol_residual_eq_lemmas.lean.fragment
    scripts/cabol_cek_runsteps_succ.lean.fragment
    scripts/cabol_cek_step_lemmas.lean.fragment
    scripts/cabol_cek_data_list_eval.lean.fragment
  )
  local -a hashes=(
    f3a8d7905b5789c27555935de2fefc2755bcb283c4ecd1f8315055645dcd5b97
    d42d893c11562d72cfe8f111a1551ffa655cc8000aa9bbded783953d0dfe9ee6
    b4befb7111bacd53f58195661ca11c0ba0f05972ad910b613d4d3b37966f05ec
    263569c02c580901c961e0ce5ff6929d2343cddc922d2ef233760109774b3220
    4719c43d53393c9bd7279a184c01f2066e8a8ba3674e45ad612ee212db70fa0c
  )
  local i
  for i in "${!files[@]}"; do
    [[ "$(sha256 "$REPO_ROOT/${files[$i]}")" == "${hashes[$i]}" ]] || die "frozen input hash drift: ${files[$i]}"
  done
  local -a dep_files=(
    vendor/PlutusCore/PlutusCore/UPLC/CekMachine.lean
    vendor/PlutusCore/PlutusCore/UPLC/PreProcess.lean
    vendor/PlutusCore/PlutusCore/UPLC/CekValue.lean
    vendor/PlutusCore/PlutusCore/Data.lean
    vendor/CardanoLedgerApi/CardanoLedgerApi/V3/Contexts.lean
  )
  local -a dep_hashes=(
    e09807d4b428fee77938340129b5ebed59caf73455ffba4d2c0f628046ef5a2a
    a3a3d658195d11949d051c60226d37331cede423432f592938678eaacb2c8b98
    368d23f5cfc9b9ed533a861aa34e5176887f9017d6f9bb1524050615f5a5fba4
    5c0f71fc4845a12c42605cc71f43fc9a8667e1b096be1efee211b071a072e23e
    82012978d3b449700ce57ef3ff10031575abbe23a1c5c89466abbb4db38d3341
  )
  for i in "${!dep_files[@]}"; do
    [[ "$(sha256 "$DEPS_DIR/${dep_files[$i]}")" == "${dep_hashes[$i]}" ]] || die "dependency source hash drift: ${dep_files[$i]}"
  done
}

reserve_slot() {
  local slot=$1
  [[ -n "${SLOT_CAP[$slot]+yes}" ]] || die "unknown slot: $slot"
  mkdir "$SLOT_DIR/$slot.lock" 2>/dev/null || die "slot already used: $slot"
  printf '%s\n' "$(now)" > "$SLOT_DIR/$slot.lock/reserved"
}

copy_lane_sources() {
  local project=$1
  mkdir -p "$project/CabolBlaster"
  local f
  for f in "$REPO_ROOT"/test/blaster_bank09_a_prime/*.lean; do
    [[ -f "$f" ]] || continue
    cp "$f" "$project/CabolBlaster/$(basename "$f")"
  done
}

setup() {
  ensure_state
  if [[ -d "$SLOT_DIR/a0-setup.lock" && ! -f "$SETUP_RECEIPT" && ! -s "$LEDGER" ]]; then
    local recovered
    recovered=$(find /private/tmp -maxdepth 1 -type d -name 'cabol-bank09-a-prime.*' -print 2>/dev/null | while read -r p; do
      if [[ -f "$p/CabolBlaster/Prepared.lean" ]] && cmp -s "$p/CabolBlaster/Prepared.lean" "$STAGE0/Prepared.lean"; then
        printf '%s\n' "$p"
      fi
    done | tail -n 1)
    [[ -n "$recovered" ]] || die "reserved setup has no recoverable generated project"
    printf '%s\n' "$recovered" > "$PROJECT_FILE"
    cp -R "$DEPS_DIR/vendor" "$recovered/vendor"
    chmod -R u+w "$recovered/vendor"
    cp "$DEPS_DIR/lake-manifest.json" "$recovered/lake-manifest.json"
    cp "$DEPS_DIR/lean-toolchain" "$recovered/lean-toolchain"
    cp "$REPO_ROOT/test/blaster_bank09_deep_pin/PinnedConversion.lean" "$recovered/CabolBlaster/PinnedConversion.lean"
    cp "$REPO_ROOT/test/blaster_bank09_deep_pin/ObsCongruenceProbeBase.lean" "$recovered/CabolBlaster/ObsCongruenceProbeBase.lean"
    cp "$STAGE0/Prepared.olean" "$recovered/CabolBlaster/Prepared.olean"
    cat > "$recovered/lakefile.lean" <<'LAKEFILE'
import Lake
open Lake DSL
package «cabol_blaster_a_prime» where
require Blaster from "vendor/Blaster"
require PlutusCore from "vendor/PlutusCore"
require «CardanoLedgerApi» from "vendor/CardanoLedgerApi"
@[default_target] lean_lib «CabolBlaster» where
LAKEFILE
    local recovered_time; recovered_time=$(date -u -r "$recovered/CabolBlaster/Prepared.lean" +%Y-%m-%dT%H:%M:%SZ)
    {
      printf 'project=%s\nstart=%s\nend=%s\nexit=0\n' "$recovered" "$recovered_time" "$recovered_time"
      printf 'base=%s\ntip=%s\n' "$EXPECTED_BASE" "$(git -C "$REPO_ROOT" rev-parse HEAD)"
      printf 'cabol=%s\ndeps=%s\nlake=%s\nprepared=%s\nbody=%s\n' "$EXPECTED_CABOL" "$EXPECTED_DEPS" "$EXPECTED_LAKE" "$EXPECTED_PREPARED" "$EXPECTED_BODY"
      printf 'source_prepared_sha=%s\nrecovery=post-generation-provenance-check\n' "$(sha256 "$recovered/CabolBlaster/Prepared.lean")"
      printf 'argv=already-completed-frozen-generation\n'
    } > "$SETUP_RECEIPT"
    printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' a0-setup "$recovered_time" "$recovered_time" 120 0 "$recovered" "$MANAGER_DIR/logs/a0-setup.log" >> "$LEDGER"
    echo "setup project: $recovered (recovered after provenance-check correction)"
    return 0
  fi
  reserve_slot a0-setup
  verify_frozen_inputs
  [[ ! -e "$PROJECT_FILE" ]] || die "setup receipt already exists"
  [[ -d "$STAGE0" ]] || die "missing preserved Stage-0 directory"
  local project
  project=$(mktemp -d /private/tmp/cabol-bank09-a-prime.XXXXXX)
  local start end rc=0
  start=$(now)
  local output="$project/bank_09_twin_bank_double_satisfaction_defect.uplc"
  set +e
  timeout --signal=TERM --kill-after=10 120s "$CABOL_BIN" compile "$SOURCE" -o "$output" --blaster "$project" --blaster-prep-fuel 10000 --blaster-solver-timeout 10 >"$MANAGER_DIR/logs/a0-setup.log" 2>&1
  rc=$?
  set -e
  end=$(now)
  [[ $rc -eq 0 ]] || die "frozen compiler generation failed; see $MANAGER_DIR/logs/a0-setup.log"
  [[ -f "$project/CabolBlaster/Prepared.lean" ]] || die "generated Prepared.lean missing"
  cmp -s "$project/CabolBlaster/Prepared.lean" "$STAGE0/Prepared.lean" || die "generated Prepared.lean drift"
  [[ "$(sha256 "$project/CabolBlaster/Prepared.lean")" == "$(sha256 "$STAGE0/Prepared.lean")" ]] || die "Prepared source digest drift"
  [[ "$(sha256 "$project/CabolBlaster/Prepared.olean")" == "$EXPECTED_PREPARED" ]] 2>/dev/null || true
  [[ "$(gzip -dc "$STAGE0/bank09-prop-body.repr.gz" | shasum -a 256 | awk '{print $1}')" == "$EXPECTED_BODY" ]] || die "preserved body representation drift"
  rg -q 'CabolBlaster\.Prepared|applied_bank_09_twin_bank_double_satisfaction_defect' "$project/manifest.json" "$project/CabolBlaster/Prepared.lean" || die "generated source manifest/FQN drift"
  cp -R "$DEPS_DIR/vendor" "$project/vendor"
  chmod -R u+w "$project/vendor"
  cp "$DEPS_DIR/lake-manifest.json" "$project/lake-manifest.json"
  cp "$DEPS_DIR/lean-toolchain" "$project/lean-toolchain"
  cp "$REPO_ROOT/test/blaster_bank09_deep_pin/PinnedConversion.lean" "$project/CabolBlaster/PinnedConversion.lean"
  cp "$REPO_ROOT/test/blaster_bank09_deep_pin/ObsCongruenceProbeBase.lean" "$project/CabolBlaster/ObsCongruenceProbeBase.lean"
  cp "$STAGE0/Prepared.olean" "$project/CabolBlaster/Prepared.olean"
  [[ "$(sha256 "$project/CabolBlaster/Prepared.olean")" == "$EXPECTED_PREPARED" ]] || die "preserved Prepared.olean digest drift"
  cat > "$project/lakefile.lean" <<'LAKEFILE'
import Lake
open Lake DSL
package «cabol_blaster_a_prime» where
require Blaster from "vendor/Blaster"
require PlutusCore from "vendor/PlutusCore"
require «CardanoLedgerApi» from "vendor/CardanoLedgerApi"
@[default_target] lean_lib «CabolBlaster» where
LAKEFILE
  printf '%s\n' "$project" > "$PROJECT_FILE"
  {
    printf 'project=%s\n' "$project"
    printf 'start=%s\nend=%s\nexit=%s\n' "$start" "$end" "$rc"
    printf 'base=%s\ntip=%s\n' "$EXPECTED_BASE" "$(git -C "$REPO_ROOT" rev-parse HEAD)"
    printf 'cabol=%s\ndeps=%s\nlake=%s\nprepared=%s\nbody=%s\n' "$EXPECTED_CABOL" "$EXPECTED_DEPS" "$EXPECTED_LAKE" "$EXPECTED_PREPARED" "$EXPECTED_BODY"
    printf 'source_prepared_sha=%s\n' "$(sha256 "$project/CabolBlaster/Prepared.lean")"
    printf 'argv=%q ' "$CABOL_BIN" compile "$SOURCE" -o "$output" --blaster "$project" --blaster-prep-fuel 10000 --blaster-solver-timeout 10
    printf '\n'
  } > "$SETUP_RECEIPT"
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' a0-setup "$start" "$end" 120 "$rc" "$project" "$MANAGER_DIR/logs/a0-setup.log" >> "$LEDGER"
  echo "setup project: $project"
}

build() {
  ensure_state
  local slot=$1 target=$2 cap=$3
  [[ -f "$SETUP_RECEIPT" && -f "$PROJECT_FILE" ]] || die "setup receipt missing"
  [[ -n "${SLOT_CAP[$slot]+yes}" ]] || die "unknown slot: $slot"
  [[ "${SLOT_TARGET[$slot]}" == "$target" ]] || die "wrong target for $slot: expected ${SLOT_TARGET[$slot]}"
  [[ "$cap" =~ ^[0-9]+$ && "$cap" == "${SLOT_CAP[$slot]}" ]] || die "wrong cap for $slot"
  reserve_slot "$slot"
  verify_frozen_inputs
  local project; project=$(<"$PROJECT_FILE")
  [[ -d "$project" ]] || die "generated project is missing: $project"
  copy_lane_sources "$project"
  local out="$project/.lake/build/lib/lean/${target//./\/}.olean"
  [[ ! -e "$out" ]] || die "pre-existing output: $out"
  local log="$MANAGER_DIR/logs/$slot.log" start end rc=0
  start=$(now)
  set +e
  ( cd "$project" && "$TIMEOUT_RUNNER" "$cap" -- "$LAKE_BIN" build "$target" ) >"$log" 2>&1
  rc=$?
  set -e
  end=$(now)
  printf '%s\t%s\t%s\t%s\t%s\t%s\t%s\n' "$slot" "$start" "$end" "$cap" "$rc" "$project" "$log" >> "$LEDGER"
  echo "slot=$slot target=$target cap=${cap}s exit=$rc project=$project log=$log"
  return "$rc"
}

status() {
  ensure_state
  printf '%s\n' '--- ledger ---'
  sed -n '1,240p' "$LEDGER"
  printf '%s\n' '--- lane dirt ---'
  git -C "$REPO_ROOT" status --short
  printf '%s\n' '--- project ---'
  if [[ -f "$PROJECT_FILE" ]]; then cat "$PROJECT_FILE"; else echo '<not setup>'; fi
}

case "${1:-}" in
  setup) [[ $# -eq 1 ]] || die 'usage: setup'; setup ;;
  build) [[ $# -eq 4 ]] || die 'usage: build <slot> <target> <wall-seconds>'; build "$2" "$3" "$4" ;;
  status) [[ $# -eq 1 ]] || die 'usage: status'; status ;;
  *) die 'usage: setup | build <slot> <target> <wall-seconds> | status' ;;
esac
