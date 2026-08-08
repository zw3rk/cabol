#!/usr/bin/env bash
# Durable UniversalLift rebuild for residual banks (U1).
#
# Clean-checkout path to rebuild the residual-bank CabolBlaster.UniversalLift
# oleans + honest receipts WITHOUT depending on a SCRATCH-only workdir. For each
# residual bank this:
#   1. Generates a fresh Blaster project from the committed CABOL source.
#   2. Copies the committed test/blaster_bankNN_deep_pin/*.lean modules in.
#   3. Builds CabolBlaster.UniversalLift via run_blaster_manifest.sh, reusing
#      the nix-built Lean dependency closure + proof tools (no network).
#   4. Writes an honest receipt under test/blaster_evidence/<fid>-universallift.json
#      (success records oleanSha256 + logDigest; failure records the real result).
#
# Honesty policy: a bank is only "rebuilt" if lake reports Build completed and
# the UniversalLift olean is present. Any failure (timeout, error, missing
# olean) is recorded as deferred with the true outcome — never faked green.
#
# Usage:
#   scripts/rebuild_blaster_universal_lift.sh                 # all 7 residual banks
#   scripts/rebuild_blaster_universal_lift.sh 01 04           # allowlist by bank num
#   UL_REBUILD_WORKDIR=/path scripts/rebuild_blaster_universal_lift.sh
#   CABOL_UL_REBUILD_SKIP_LAKE=1 scripts/rebuild_blaster_universal_lift.sh  # scaffolding-only
#   UL_REBUILD_PREP_CEK=1 scripts/rebuild_blaster_universal_lift.sh 09      # CEK fast path
#
# Environment:
#   UL_REBUILD_WORKDIR        Stable workdir (default: $TMPDIR/cabol-ul-rebuild).
#   BLASTER_LAKE_TIMEOUT_SECONDS  Per-lake-command wall-clock cap (default 1500).
#   CABOL_UL_REBUILD_SKIP_LAKE   If 1, generate + copy deep_pin + verify
#                              structural receipt fields only (no lake build).
#                              Used to prove the scaffolding without the slow
#                              lake rebuild; receipts are marked deferred.
#   UL_REBUILD_PREP_CEK       If 1, enable the experimental CABOL CEK
#                             preparation fast path (BLASTER_LAKE_PREP_CEK=1).
#                             This is REQUIRED to rebuild bank-09, whose
#                             #prep_uplc … 10000 stalls the default DataList
#                             prep path (2026-08-07 prep-hang science). CEK
#                             makes fuel-10000 prep <1s. The CEK path patches
#                             PlutusCore source, so it is incompatible with the
#                             shared-workspace cache; this script therefore
#                             switches to project-local (BLASTER_LAKE_REUSE=0)
#                             and disables product bridges
#                             (BLASTER_LAKE_PRODUCT_BRIDGES=0) when CEK is on.
#                             Wave-5 caveat: CEK + default product bridges
#                             both edit CekMachine.lean (syntax conflict); the
#                             PRODUCT_BRIDGES=0 workaround is safe for the A1 /
#                             UniversalLift composition path.
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
EVIDENCE="$REPO_ROOT/test/blaster_evidence"
RUNNER="$REPO_ROOT/scripts/run_blaster_manifest.sh"

fail() { echo -e "${RED}FAIL:${NC} $*" >&2; exit 1; }
pass() { echo -e "${GREEN}ok:${NC} $*"; }
warn() { echo -e "${YELLOW}warn:${NC} $*" >&2; }

# Residual bank registry: bank_num | fixture_id | cabol_source (relative)
RESIDUAL_BANKS=(
  "01|bank-01-deposit|bank_01_deposit_owner_takeover_defect.cabol"
  "04|bank-04-lifecycle|bank_04_lifecycle_forged_account_defect.cabol"
  "05|bank-05-misconfiguration|bank_05_misconfiguration_fake_config_defect.cabol"
  "07|bank-07-no-mint-no-problem|bank_07_no_mint_no_problem_token_escape_defect.cabol"
  "08|bank-08-self-collision|bank_08_self_collision_token_escape_defect.cabol"
  "09|bank-09-twin-bank|bank_09_twin_bank_double_satisfaction_defect.cabol"
  "10|bank-10-transfer|bank_10_transfer_negative_second_output_defect.cabol"
)

# Optional allowlist of bank numbers (positional args).
allowlist=()
for a in "$@"; do allowlist+=("$a"); done

bank_allowed() {
  local num=$1
  [ "${#allowlist[@]}" -eq 0 ] && return 0
  for n in "${allowlist[@]}"; do [ "$n" = "$num" ] && return 0; done
  return 1
}

# Resolve cabol executable.
if [ -n "${CABOL:-}" ]; then
  :
elif [ -x "$REPO_ROOT/_build/default/src/cabol.exe" ]; then
  CABOL="$REPO_ROOT/_build/default/src/cabol.exe"
elif [ -x "$REPO_ROOT/_build/install/default/bin/cabol" ]; then
  CABOL="$REPO_ROOT/_build/install/default/bin/cabol"
else
  fail "cabol exe not found; run 'dune build src/cabol.exe' first"
fi
[ -x "$CABOL" ] || fail "cabol exe not executable at $CABOL"
[ -x "$RUNNER" ] || fail "manifest runner not executable: $RUNNER"

WORKDIR="${UL_REBUILD_WORKDIR:-${TMPDIR:-/tmp}/cabol-ul-rebuild}"
mkdir -p "$WORKDIR"
LAKE_TIMEOUT="${BLASTER_LAKE_TIMEOUT_SECONDS:-1500}"
SKIP_LAKE="${CABOL_UL_REBUILD_SKIP_LAKE:-0}"

# CEK fast path: unblocks bank-09's fuel-10000 prep stall. When on, the runner
# must use project-local builds (BLASTER_LAKE_REUSE=0) and the product-bridges
# patch must be off (wave-5 CekMachine.lean syntax-conflict workaround).
truthy() { [ "${1:-0}" = "1" ] || [ "${1:-0}" = "true" ]; }
PREP_CEK_ON=0
if truthy "${UL_REBUILD_PREP_CEK:-0}" || truthy "${BLASTER_LAKE_PREP_CEK:-0}"; then
  PREP_CEK_ON=1
fi

# Resolve nix-built dependency closure + proof tools (no-network rebuild).
# Prefer explicit env overrides; fall back to a local nix build.
resolve_nix_tools() {
  if [ -n "${CABOL_BLASTER_LEAN_DEPS:-}" ] && [ -n "${CABOL_BLASTER_PROOF_TOOLS:-}" ]; then
    NIX_DEPS="$CABOL_BLASTER_LEAN_DEPS"
    PROOF_TOOLS="$CABOL_BLASTER_PROOF_TOOLS"
    return 0
  fi
  if ! command -v nix >/dev/null 2>&1; then
    warn "nix not found; lake will resolve deps over the network (slow/fragile)"
    NIX_DEPS=""
    PROOF_TOOLS=""
    return 0
  fi
  echo "resolving nix blaster-lean-deps + proof-tools (cached after first build)…" >&2
  NIX_DEPS=$(nix build "$REPO_ROOT#blaster-lean-deps" --no-link --print-out-paths 2>/dev/null || true)
  PROOF_TOOLS=$(nix build "$REPO_ROOT#blaster-proof-tools" --no-link --print-out-paths 2>/dev/null || true)
  if [ -z "$NIX_DEPS" ] || [ -z "$PROOF_TOOLS" ]; then
    warn "nix build of deps/tools failed; falling back to bare lake (network)"
    NIX_DEPS=""
    PROOF_TOOLS=""
  fi
}

# Write a SUCCESS receipt ONLY for a genuine Build completed with a live olean.
# This is the canonical test/blaster_evidence/<fid>-universallift.json that the
# status registry validates. Never call this for a deferred/failed outcome.
#
# The built olean is COPIED to a stable per-bank path ($WORKDIR/oleans/<fid>.olean)
# before hashing, because run_blaster_manifest.sh builds every fixture in ONE
# shared lake workspace and swaps in each fixture's CabolBlaster/ — so the
# workspace olean path is overwritten by the next bank's build. Pointing a
# receipt at the mutable workspace path would make it mismatch as soon as a
# later bank rebuilds. The per-bank copy is stable and not overwritten.
# Args: fid olean_path log_path workdir note
write_success_receipt() {
  local fid=$1 olean=$2 log=$3 workdir=$4 note=$5
  local log_digest=""
  [ -f "$olean" ] || { warn "write_success_receipt: olean missing ($olean)"; return 1; }
  # Stable per-bank olean copy (not overwritten by subsequent shared-workspace builds).
  local stable_dir="$WORKDIR/oleans"
  mkdir -p "$stable_dir"
  local stable_olean="$stable_dir/$fid.UniversalLift.olean"
  cp "$olean" "$stable_olean"
  local olean_sha; olean_sha=$(shasum -a 256 "$stable_olean" | cut -d' ' -f1)
  # Stable per-bank log copy (same reason).
  local stable_log="$stable_dir/$fid-universallift.log"
  cp "$log" "$stable_log"
  [ -f "$stable_log" ] && log_digest=$(shasum -a 256 "$stable_log" | cut -d' ' -f1)
  python3 - "$EVIDENCE/$fid-universallift.json" "$fid" \
    "$stable_olean" "$olean_sha" "$stable_log" "$log_digest" \
    "$workdir" "$note" <<'PY'
import json, sys
from datetime import datetime, timezone
out, fid, olean, olean_sha, log, log_digest, workdir, note = sys.argv[1:9]
rec = {
    "id": fid,
    "target": "CabolBlaster.UniversalLift",
    "result": "Build completed",
    "workdir": workdir,
    "logPath": log,
    "logDigest": log_digest or None,
    "olean": olean,
    "oleanPresent": True,
    "oleanSha256": olean_sha,
    "recordedAt": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
    "formalMethodsOnly": True,
    "note": note,
}
with open(out, "w", encoding="utf-8") as fh:
    json.dump(rec, fh, indent=2)
    fh.write("\n")
print(f"receipt: {out} result=Build completed oleanSha256={olean_sha[:12]}…")
PY
}

# Record a deferred/failed outcome WITHOUT touching the canonical receipt.
# A bank that previously rebuilt stays rebuilt; a deferred attempt is logged to
# the workdir (and the U1 deferred list) so progress is honest and recoverable.
# Args: fid outcome olean_path log_path workdir note
record_deferred() {
  local fid=$1 outcome=$2 olean=$3 log=$4 workdir=$5 note=$6
  local olean_present=false olean_sha="" log_digest=""
  [ -f "$olean" ] && { olean_present=true; olean_sha=$(shasum -a 256 "$olean" | cut -d' ' -f1); }
  [ -f "$log" ] && log_digest=$(shasum -a 256 "$log" | cut -d' ' -f1)
  # Sidecar deferred record under the workdir (never the canonical evidence path).
  python3 - "$WORKDIR/$fid-deferred.json" "$fid" "$outcome" \
    "$olean" "$olean_present" "$olean_sha" "$log" "$log_digest" \
    "$workdir" "$note" <<'PY'
import json, sys
from datetime import datetime, timezone
out, fid, outcome, olean, olean_present, olean_sha, log, log_digest, workdir, note = sys.argv[1:11]
rec = {
    "id": fid,
    "target": "CabolBlaster.UniversalLift",
    "deferredOutcome": outcome,
    "workdir": workdir,
    "logPath": log,
    "logDigest": log_digest or None,
    "olean": olean,
    "oleanPresent": olean_present == "true",
    "oleanSha256": olean_sha or None,
    "recordedAt": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
    "formalMethodsOnly": True,
    "note": note,
}
with open(out, "w", encoding="utf-8") as fh:
    json.dump(rec, fh, indent=2)
    fh.write("\n")
print(f"deferred: {fid} outcome={outcome} (canonical receipt untouched)")
PY
}

resolve_nix_tools

runner_env() {
  # Build the env prefix for run_blaster_manifest.sh.
  local arr=()
  arr+=(BLASTER_LAKE_TIMEOUT_SECONDS="$LAKE_TIMEOUT")
  arr+=(BLASTER_ALLOW_EXTRA_TARGETS=1)
  if [ "$PREP_CEK_ON" = "1" ]; then
    # CEK fast path: must patch PlutusCore source, so build project-local
    # (REUSE=0 — the runner refuses to patch the shared workspace cache) and
    # disable product bridges (wave-5 CekMachine.lean syntax-conflict fix).
    arr+=(BLASTER_LAKE_PREP_CEK=1)
    arr+=(BLASTER_LAKE_REUSE=0)
    arr+=(BLASTER_LAKE_PRODUCT_BRIDGES=0)
  else
    arr+=(BLASTER_LAKE_REUSE=1)
    if [ -n "$NIX_DEPS" ]; then arr+=(BLASTER_NIX_DEPS="$NIX_DEPS"); fi
  fi
  if [ -n "$PROOF_TOOLS" ]; then
    arr+=(PATH="$PROOF_TOOLS/bin:${PATH}")
    arr+=(LAKE="$PROOF_TOOLS/bin/lake")
  fi
  printf '%s\0' "${arr[@]}"
}

rebuilt=0
deferred=0
deferred_list=()

echo "== UniversalLift durable rebuild (U1) =="
echo "workdir: $WORKDIR"
echo "lake timeout: ${LAKE_TIMEOUT}s   skip-lake: $SKIP_LAKE   prep-cek: $PREP_CEK_ON"
[ "$PREP_CEK_ON" = "1" ] && echo "  CEK mode: project-local (REUSE=0) + product-bridges off"
[ -n "$NIX_DEPS" ] && echo "nix deps: $NIX_DEPS"
[ -n "$PROOF_TOOLS" ] && echo "proof tools: $PROOF_TOOLS"
echo

for entry in "${RESIDUAL_BANKS[@]}"; do
  IFS='|' read -r num fid cabol_src <<< "$entry"
  if ! bank_allowed "$num"; then
    echo "skip $fid (not in allowlist)"
    continue
  fi

  src="$REPO_ROOT/test/contracts/$cabol_src"
  deep_pin="$REPO_ROOT/test/blaster_bank${num}_deep_pin"
  project="$WORKDIR/$fid.blaster"
  uplc="$WORKDIR/$fid.uplc"
  log="$WORKDIR/$fid-universallift.log"
  receipt_note=""

  [ -s "$src" ] || fail "missing CABOL source for $fid: $src"
  [ -d "$deep_pin" ] || fail "missing deep_pin dir: $deep_pin"
  # UniversalLift.lean must exist (the rebuild target).
  [ -f "$deep_pin/UniversalLift.lean" ] || fail "missing UniversalLift.lean in $deep_pin"

  echo "── $fid (bank-$num) ──"
  rm -rf "$project"
  "$CABOL" compile -O 3 "$src" -o "$uplc" --blaster "$project" \
    --blaster-prep-fuel 10000 --blaster-solver-timeout 10 >/dev/null \
    || fail "cabol compile failed for $fid"
  # Swap in the committed deep-pin modules (the UniversalLift closure).
  cp "$deep_pin"/*.lean "$project/CabolBlaster/"

  if [ "$SKIP_LAKE" = "1" ]; then
    receipt_note="scaffolding-only (CABOL_UL_REBUILD_SKIP_LAKE=1): project generated + deep_pin copied; lake build deferred. Canonical receipt untouched."
    record_deferred "$fid" "deferred-scaffold" "" "$log" "$project" "$receipt_note" || true
    deferred=$((deferred + 1))
    deferred_list+=("$fid(skip-lake)")
    echo "  deferred (skip-lake): project + deep_pin staged at $project"
    continue
  fi

  echo "  building CabolBlaster.UniversalLift…"
  # run_blaster_manifest.sh builds in a shared workspace by default
  # (BLASTER_LAKE_REUSE=1); under CEK (UL_REBUILD_PREP_CEK=1) it builds
  # project-local (REUSE=0). In shared mode the olean lives under the
  # workspace's .lake/build (captured from the log); in project-local mode it
  # lives under the project's own .lake/build.
  set +e
  env $(runner_env | xargs -0) \
    "$RUNNER" "$project" CabolBlaster.UniversalLift > "$log" 2>&1
  rc=$?
  set -e

  # Locate the workspace olean from the log's lean invocation trace.
  ws=$(grep -oE '/[^ ]*/cabol-blaster/ws-[a-f0-9]+' "$log" 2>/dev/null | head -1 || true)
  if [ -z "$ws" ]; then
    # Fall back to the project-local build (BLASTER_LAKE_REUSE=0 / CEK mode).
    olean="$project/.lake/build/lib/lean/CabolBlaster/UniversalLift.olean"
  else
    olean="$ws/.lake/build/lib/lean/CabolBlaster/UniversalLift.olean"
  fi

  if [ "$rc" -eq 0 ] && grep -q "Build completed successfully" "$log" && [ -f "$olean" ]; then
    receipt_note="Durable U1 rebuild: clean-checkout cabol compile + committed deep_pin + lake build of CabolBlaster.UniversalLift. Olean reproduced from HEAD (no SCRATCH dependency)."
    [ "$PREP_CEK_ON" = "1" ] && receipt_note="$receipt_note CEK fast path (UL_REBUILD_PREP_CEK=1): project-local build, product bridges off (wave-5 CekMachine workaround). Required for bank-09 fuel-10000 prep; makes #prep_uplc <1s."
    write_success_receipt "$fid" "$olean" "$log" "$project" "$receipt_note"
    olean_sha=$(shasum -a 256 "$olean" | cut -d' ' -f1)
    pass "$fid UniversalLift rebuilt (olean ${olean_sha:0:12}…)"
    rebuilt=$((rebuilt + 1))
  else
    # Honest failure: record the real outcome to the deferred sidecar only;
    # never overwrite a previously-good canonical receipt.
    if grep -q "Build completed successfully" "$log"; then
      outcome="Build completed but olean missing"
    elif [ "$rc" -eq 124 ] || grep -qi "timed out" "$log"; then
      outcome="timeout"
    else
      outcome="error (lake rc=$rc)"
    fi
    receipt_note="Durable U1 rebuild DEFERRED: lake did not complete cleanly ($outcome). See logDigest. Scaffolding (project + deep_pin) is staged; rerun to retry. Honest record — not product-closing; canonical receipt untouched."
    record_deferred "$fid" "$outcome" "$olean" "$log" "$project" "$receipt_note" || true
    warn "$fid deferred: $outcome (see $log)"
    deferred=$((deferred + 1))
    deferred_list+=("$fid($outcome)")
  fi
done

echo
echo "== U1 rebuild summary =="
echo "rebuilt:  $rebuilt"
echo "deferred: $deferred"
[ "${#deferred_list[@]}" -gt 0 ] && printf '  deferred banks: %s\n' "${deferred_list[*]}"

# Honest deferred manifest: durable record of which banks could not be rebuilt
# this run (timeouts/errors). Not product-closing; consumed by the handoff.
python3 - "$WORKDIR/u1-deferred.json" "$rebuilt" "$deferred" \
  "${deferred_list[@]:-}" <<'PY'
import json, sys
from datetime import datetime, timezone
out, rebuilt, deferred = sys.argv[1:4]
items = sys.argv[4:]
rec = {
    "summary": "U1 durable UniversalLift rebuild",
    "rebuilt": int(rebuilt),
    "deferred": int(deferred),
    "deferredBanks": items,
    "recordedAt": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
}
with open(out, "w", encoding="utf-8") as fh:
    json.dump(rec, fh, indent=2)
    fh.write("\n")
print(f"deferred manifest: {out}")
PY

# Exit non-zero only if at least one attempted (non-skip-lake) rebuild failed.
if [ "$SKIP_LAKE" != "1" ] && [ "$deferred" -gt 0 ]; then
  exit 1
fi
exit 0
