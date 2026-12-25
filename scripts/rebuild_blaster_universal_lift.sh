#!/usr/bin/env bash
# Durable UniversalLift rebuild for residual banks (U1).
#
# Clean-checkout path to rebuild the residual-bank CabolBlaster.UniversalLift
# oleans + honest receipts WITHOUT depending on a SCRATCH-only workdir. For each
# residual bank this:
#   1. Generates a fresh Blaster project from the committed CABOL source.
#   2. Copies the committed test/blaster_bankNN_deep_pin/*.lean modules in.
#   3. Builds CabolBlaster.UniversalLift via run_blaster_manifest.sh,
#      project-local (BLASTER_LAKE_REUSE=0, G2-r2 P1), with the nix-built
#      proof tools; dependency resolution happens per project.
#   4. Writes an honest receipt under test/blaster_evidence/<fid>-universallift.json.
#
# Receipt law (interfaces-freeze.md v1.1 §3/§3.1): the canonical receipt is the
# fully sealed universallift-rebuild-v2 shape, assembled from the runner log's
# provenance stamp (with its toolIdentity + deepPin sections) and terminal
# completion. A build whose log lacks the sealed UL v2 records (e.g. a
# pre-C1 runner) is DEFERRED honestly — the canonical receipt is never
# downgraded to a legacy digest-only shape, and no digest-only receipt can
# product-close a row (blaster_status.py classifies those legacy-unsealed).
#
# Honesty policy: a bank is only "rebuilt" if lake reports Build completed, the
# UniversalLift olean is present, AND the log seals the v2 evidence. Any
# failure (timeout, error, missing olean, unsealed log) is recorded as deferred
# with the true outcome — never faked green. Evidence-bearing runs never set
# BLASTER_ALLOW_EXTRA_TARGETS: the runner refuses extra targets on evidence
# runs, and CabolBlaster.UniversalLift must be runner-allowlisted (post-C1).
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
#                             makes fuel-10000 prep <1s. All UL evidence builds
#                             are project-local (BLASTER_LAKE_REUSE=0, G2-r2
#                             P1: the shared workspace cache lives outside the
#                             retained attempt tree, freeze §5); the CEK path
#                             patches PlutusCore source and would be
#                             incompatible with the shared-workspace cache
#                             regardless. Default product bridges remain
#                             enabled: wave-6 S1 repaired the independent
#                             double-docstring bug and disproved the old
#                             patch-conflict diagnosis.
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

# CEK fast path: unblocks bank-09's fuel-10000 prep stall. When on, it adds
# BLASTER_LAKE_PREP_CEK=1 on top of the always-project-local UL evidence
# build (BLASTER_LAKE_REUSE=0, G2-r2 P1). Product bridges stay on;
# wave-6 S1 repaired the unrelated step-lemmas injector bug.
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

# Seal + write the canonical universallift-rebuild-v2 receipt ONLY for a
# genuine Build completed whose runner log carries the sealed v2 UL evidence
# (provenance stamp with toolIdentity + deepPin sections, terminal completion
# for exactly CabolBlaster.UniversalLift). This is the canonical
# test/blaster_evidence/<fid>-universallift.json that blaster_status.py
# validates. Never call this for a deferred/failed outcome.
#
# The built olean is COPIED to a stable per-bank path ($WORKDIR/oleans/<fid>.olean)
# before hashing, so the receipt binds a path that survives the per-bank
# project dir being regenerated by a rerun (and, historically, the shared
# lake workspace that each bank's build overwrote — pre G2-r2 P1). The
# per-bank log copy is stable for the same reason and is the receipt's bound
# log.
#
# On stdout: the sealed receipt path. On failure (unsealed log): the reason on
# stdout with a nonzero exit — the caller defers honestly instead.
# Args: fid bank_num cabol_src olean_path log_path workdir note
write_success_receipt() {
  local fid=$1 bank=$2 cabol_src=$3 olean=$4 log=$5 workdir=$6 note=$7
  [ -f "$olean" ] || { echo "olean missing ($olean)"; return 1; }
  # Stable per-bank olean copy (not overwritten by subsequent shared-workspace builds).
  local stable_dir="$WORKDIR/oleans"
  mkdir -p "$stable_dir"
  local stable_olean="$stable_dir/$fid.UniversalLift.olean"
  cp "$olean" "$stable_olean"
  # Stable per-bank log copy (same reason); the receipt binds THIS copy.
  local stable_log="$stable_dir/$fid-universallift.log"
  cp "$log" "$stable_log"
  python3 - "$REPO_ROOT" "$EVIDENCE/$fid-universallift.json" "$fid" "$bank" \
    "$cabol_src" "$stable_olean" "$stable_log" "$note" <<'PY'
import hashlib
import json
import sys
from datetime import datetime, timezone
from pathlib import Path

repo_root, out, fid, bank, cabol_src, stable_olean, stable_log, note = sys.argv[1:9]
# `note` is retained for the deferral record; the frozen v2 receipt shape has
# no note field.
sys.path.insert(0, str(Path(repo_root) / "scripts"))
import blaster_provenance
import blaster_status


def fail(reason):
    print(reason)
    raise SystemExit(1)


def sha256(path):
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


log_path = Path(stable_log)
try:
    full_provenance, full_completion = blaster_status._parse_sealed_log(log_path)
except blaster_provenance.ProvenanceError as exc:
    fail(
        "runner log lacks sealed UL v2 evidence (pre-C1 runner?): "
        f"{exc}"
    )
if full_completion is None:
    fail("runner log has no terminal completion record")
core, extensions = blaster_status._split_stamp(full_provenance)
deep_pin = extensions.get("deepPin")
# G2 P1-3: toolIdentity is a REQUIRED_STAMP_KEYS member of the full stamp
# (post C-INT the _split_stamp extensions carry only deepPin), so read it from
# the full provenance record like the classifier does.
tool_identity = full_provenance.get("toolIdentity")
if not isinstance(deep_pin, dict):
    fail("runner log stamp lacks the deepPin closure section (pre-C1 runner?)")
if not isinstance(tool_identity, dict):
    fail("runner log stamp lacks the toolIdentity section (pre-C1 runner?)")
reason = blaster_status._deep_pin_live_reason(deep_pin, bank, Path(repo_root))
if reason:
    fail(f"sealed deepPin closure failed live verification: {reason}")
targets = full_completion.get("targets")
if targets != [blaster_status.UNIVERSAL_LIFT_TARGET]:
    fail(f"UL completion targets must be exactly [CabolBlaster.UniversalLift], got {targets!r}")
olean_sha = sha256(stable_olean)
if olean_sha != full_completion["theoremObject"]["sha256"]:
    fail("stable olean copy differs from the sealed completion theorem object")
receipt = {
    "schemaVersion": 2,
    "evidenceFormat": "universallift-rebuild-v2",
    "theoremRole": "universal-lift",
    "id": fid,
    "cabolHash": sha256(Path(repo_root) / "test" / "contracts" / cabol_src),
    "generatedInputs": {
        "manifest": full_provenance["projectManifest"],
        "leanSources": full_provenance["leanSources"],
    },
    "deepPinClosure": deep_pin["closureDigest"],
    "buildInputs": full_provenance["buildInputs"],
    "dependencies": full_provenance["dependencies"],
    "proofTool": full_provenance["proofTool"],
    "toolIdentity": tool_identity,
    "commandTarget": blaster_status.UNIVERSAL_LIFT_TARGET,
    "logPath": (str(Path(stable_log).resolve().relative_to(Path(repo_root).resolve()))
                if Path(stable_log).resolve().is_relative_to(Path(repo_root).resolve())
                else str(Path(stable_log))),
    "logDigest": sha256(stable_log),
    "completion": full_completion,
    "theoremObject": olean_sha,
    "recordedAt": datetime.now(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ"),
    "formalMethodsOnly": True,
}
out_path = Path(out)
out_path.write_text(json.dumps(receipt, indent=2, sort_keys=True) + "\n", encoding="utf-8")
print(f"receipt: {out} schema=universallift-rebuild-v2 oleanSha256={olean_sha[:12]}…")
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
  #
  # Evidence-run law (interfaces-freeze §3.1): BLASTER_ALLOW_EXTRA_TARGETS is
  # never set — CabolBlaster.UniversalLift must be runner-allowlisted as the
  # UL-evidence target (post-C1); a runner that does not allowlist it fails
  # here and the bank defers honestly instead of sealing unallowed evidence.
  #
  # The runner's mandatory UL-evidence env (G2 P1-2): the deep-pin bank being
  # rebuilt (arg $1), the resolved pinned Nix proof tools, and the exact cabol
  # generator executable that produced the staged project. Without these the
  # runner exits before building and every UL rebuild dies fail-closed.
  local bank_num=$1
  local arr=()
  arr+=(BLASTER_LAKE_TIMEOUT_SECONDS="$LAKE_TIMEOUT")
  arr+=(BLASTER_DEEP_PIN_BANK="$bank_num")
  arr+=(BLASTER_NIX_PROOF_TOOLS="$PROOF_TOOLS")
  arr+=(BLASTER_GENERATOR="$CABOL")
  # Project-local for EVERY UL evidence run (G2-r2 P1; freeze §5): the shared
  # workspace cache ($XDG_CACHE_HOME/cabol-blaster/ws-*) lives outside the
  # retained attempt tree, and each subsequent bank's build wipes + re-seeds
  # it, so receipts sealing workspace paths would invalidate every earlier
  # row's sealed evidence. Copy the pinned dependencies into each project.
  if [ -n "$NIX_DEPS" ]; then arr+=(BLASTER_NIX_DEPS="$NIX_DEPS"); fi
  arr+=(BLASTER_LAKE_REUSE=0)
  if [ "$PREP_CEK_ON" = "1" ]; then
    # CEK fast path: patches PlutusCore source (the runner refuses to patch
    # the shared workspace cache — moot here, REUSE is always 0). Keep
    # default product bridges enabled (wave-6 S1).
    arr+=(BLASTER_LAKE_PREP_CEK=1)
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
[ "$PREP_CEK_ON" = "1" ] && echo "  CEK mode: project-local (REUSE=0) + default product bridges"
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
  # runner_env always exports BLASTER_LAKE_REUSE=0 (G2-r2 P1): the runner
  # builds project-local, so the olean lives under the project's own
  # .lake/build. The workspace-log grep below stays only as a fail-closed
  # lookup (a project-local log carries no ws-* path; a mismatching olean is
  # refused by the receipt writer's theoremObject digest check).
  set +e
  mapfile -d '' -t arr < <(runner_env "$num")
  env "${arr[@]}" \
    "$RUNNER" "$project" CabolBlaster.UniversalLift > "$log" 2>&1
  rc=$?
  set -e

  # Locate the workspace olean from the log's lean invocation trace.
  ws=$(grep -oE '/[^ ]*/cabol-blaster/ws-[a-f0-9]+' "$log" 2>/dev/null | head -1 || true)
  if [ -z "$ws" ]; then
    # Project-local build (runner_env always exports BLASTER_LAKE_REUSE=0).
    olean="$project/.lake/build/lib/lean/CabolBlaster/UniversalLift.olean"
  else
    olean="$ws/.lake/build/lib/lean/CabolBlaster/UniversalLift.olean"
  fi

  if [ "$rc" -eq 0 ] && grep -q "Build completed successfully" "$log" && [ -f "$olean" ]; then
    receipt_note="Durable U1 rebuild: clean-checkout cabol compile + committed deep_pin + lake build of CabolBlaster.UniversalLift. Olean reproduced from HEAD (no SCRATCH dependency)."
    [ "$PREP_CEK_ON" = "1" ] && receipt_note="$receipt_note CEK fast path (UL_REBUILD_PREP_CEK=1): project-local build with default product bridges (wave-6 S1). Required for bank-09 fuel-10000 prep; makes #prep_uplc <1s."
    seal_reason=""
    if seal_reason=$(write_success_receipt "$fid" "$num" "$cabol_src" "$olean" "$log" "$project" "$receipt_note" | tail -1) \
       && [ -f "$EVIDENCE/$fid-universallift.json" ] \
       && grep -q '"evidenceFormat": "universallift-rebuild-v2"' "$EVIDENCE/$fid-universallift.json"; then
      olean_sha=$(shasum -a 256 "$olean" | cut -d' ' -f1)
      pass "$fid UniversalLift rebuilt + sealed v2 receipt (olean ${olean_sha:0:12}…)"
      rebuilt=$((rebuilt + 1))
    else
      # Honest unsealed outcome: the build succeeded but the log does not seal
      # v2 UL evidence (e.g. a pre-C1 runner). Defer; canonical receipt untouched.
      outcome="Build completed but log lacks sealed UL v2 evidence ($seal_reason)"
      receipt_note="Durable U1 rebuild DEFERRED: $outcome. Scaffolding (project + deep_pin) is staged; rerun with the sealed runner to retry. Honest record — not product-closing; canonical receipt untouched."
      record_deferred "$fid" "$outcome" "$olean" "$log" "$project" "$receipt_note" || true
      warn "$fid deferred: $outcome"
      deferred=$((deferred + 1))
      deferred_list+=("$fid($outcome)")
    fi
  else
    # Honest failure: record the real outcome to the deferred sidecar only;
    # never overwrite a previously-good canonical receipt.
    if grep -q "Build completed successfully" "$log"; then
      outcome="Build completed but olean missing"
    elif [ "$rc" -eq 124 ] || [ "$rc" -eq 137 ] || grep -qi "timed out" "$log"; then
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
