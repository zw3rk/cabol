#!/usr/bin/env bash
# Audit the local CABOL transcriptions of the Invariant-0 Cardano CTF
# defect corpus. Set CARDANO_CTF_DIR to an upstream checkout to also
# compare the current upstream challenge folder list.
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
CONTRACT_DIR="$REPO_ROOT/test/contracts"
BLASTER_SCRIPT="$REPO_ROOT/scripts/test_blaster.sh"
BLASTER_MANIFEST_VALIDATOR="$REPO_ROOT/scripts/validate_blaster_manifest.py"
CTF_MAPPINGS="$REPO_ROOT/scripts/cardano_ctf_mappings.sh"
CARDANO_CTF_DIR=${CARDANO_CTF_DIR:-}
CABOL=${CABOL:-}
BLASTER_CTF_OPTIMIZATION_LEVEL=${BLASTER_CTF_OPTIMIZATION_LEVEL:-3}
PYTHON3=${PYTHON3:-$(command -v python3 2>/dev/null || true)}

fail() {
  echo -e "${RED}$*${NC}" >&2
  exit 1
}

if [ -z "$PYTHON3" ]; then
  fail "python3 not found; needed to validate generated Blaster manifests"
fi

case "$BLASTER_CTF_OPTIMIZATION_LEVEL" in
  0 | 1 | 2 | 3) ;;
  *)
    fail "BLASTER_CTF_OPTIMIZATION_LEVEL must be 0, 1, 2, or 3"
    ;;
esac

[ -r "$CTF_MAPPINGS" ] ||
  fail "Cardano CTF mapping file not readable: $CTF_MAPPINGS"
# shellcheck source=scripts/cardano_ctf_mappings.sh
. "$CTF_MAPPINGS"

if [ -z "$CABOL" ]; then
  if [ -x "$REPO_ROOT/_build/default/src/cabol.exe" ]; then
    CABOL="$REPO_ROOT/_build/default/src/cabol.exe"
  elif [ -x "$REPO_ROOT/_build/install/default/bin/cabol" ]; then
    CABOL="$REPO_ROOT/_build/install/default/bin/cabol"
  else
    fail "cabol exe not found; run 'dune build src/cabol.exe' first"
  fi
fi

case "$CABOL" in
  */*)
    [ -x "$CABOL" ] || fail "cabol exe not executable at $CABOL"
    ;;
  *)
    command -v "$CABOL" >/dev/null 2>&1 ||
      fail "cabol command not found: $CABOL"
    ;;
esac

tmpdir=$(mktemp -d "${TMPDIR:-/tmp}/cabol-cardano-ctf-audit.XXXXXX")
cleanup() {
  rm -rf "$tmpdir"
}
trap cleanup EXIT

has_required_mapping() {
  local folder=$1
  local found=1
  while IFS='|' read -r _label upstream _file; do
    if [ "$upstream" = "$folder" ]; then
      found=0
      break
    fi
  done < <(cardano_ctf_mappings)
  return "$found"
}

checked=0
while IFS='|' read -r _label upstream file; do
  path="$CONTRACT_DIR/$file"
  [ -s "$path" ] ||
    fail "missing local CABOL transcription for $upstream: test/contracts/$file"

  grep -qF "Invariant-0/cardano-ctf" "$path" ||
    fail "missing upstream source marker in test/contracts/$file"
  grep -qF "VERIFICATION DIVISION." "$path" ||
    fail "missing VERIFICATION DIVISION in test/contracts/$file"
  grep -qF "BLASTER SECTION." "$path" ||
    fail "missing BLASTER SECTION in test/contracts/$file"
  theorem_count=$(grep -Ec '^[[:space:]]*THEOREM [A-Z0-9-]+\.' "$path" || true)
  [ "$theorem_count" -eq 1 ] ||
    fail "expected exactly one in-source Blaster theorem in test/contracts/$file, got $theorem_count"
  accepts_count=$(grep -Ec '^[[:space:]]*THEN SCRIPT ACCEPTS\.' "$path" || true)
  [ "$accepts_count" -eq 1 ] ||
    fail "expected exactly one defect-direction theorem conclusion in test/contracts/$file, got $accepts_count"
  end_theorem_count=$(grep -Ec '^[[:space:]]*END-THEOREM\.' "$path" || true)
  [ "$end_theorem_count" -eq 1 ] ||
    fail "expected exactly one END-THEOREM in test/contracts/$file, got $end_theorem_count"
  grep -qF "$file" "$BLASTER_SCRIPT" ||
    fail "scripts/test_blaster.sh does not generate test/contracts/$file"

  theorem_name=$(sed -nE 's/^[[:space:]]*THEOREM[[:space:]]+([A-Z0-9-]+)\..*/\1/p' "$path" | head -n 1)
  [ -n "$theorem_name" ] ||
    fail "could not extract theorem name from test/contracts/$file"

  stem=${file%.cabol}
  uplc="$tmpdir/$stem.uplc"
  project="$tmpdir/$stem.blaster"
  compile_log="$tmpdir/$stem.compile.log"
  if ! (cd "$REPO_ROOT" &&
      "$CABOL" compile -O "$BLASTER_CTF_OPTIMIZATION_LEVEL" \
        "test/contracts/$file" -o "$uplc" --blaster "$project" \
        >"$compile_log" 2>&1); then
    sed 's/^/  /' "$compile_log" >&2
    fail "Blaster generation failed for test/contracts/$file"
  fi

  manifest="$project/manifest.json"
  [ -s "$manifest" ] ||
    fail "Blaster generation did not write manifest for test/contracts/$file"
  [ -s "$project/CabolBlaster/Theorems.lean" ] ||
    fail "Blaster generation did not write Theorems.lean for test/contracts/$file"
  [ -s "$project/CabolBlaster/Obligations.lean" ] ||
    fail "Blaster generation did not write Obligations.lean for test/contracts/$file"
  [ -s "$project/CabolBlaster/Optimize.lean" ] ||
    fail "Blaster generation did not write Optimize.lean for test/contracts/$file"
  "$PYTHON3" "$BLASTER_MANIFEST_VALIDATOR" "$manifest" ||
    fail "manifest schema validation failed for test/contracts/$file"
  if ! "$PYTHON3" - "$manifest" "$project" "test/contracts/$file" "$theorem_name" <<'PY'; then
import json
import os
import sys

manifest_path, project_dir, source_filename, theorem_name = sys.argv[1:5]

with open(manifest_path, encoding="utf-8") as fh:
    manifest = json.load(fh)

def fail(message):
    raise SystemExit(message)

source = manifest.get("source")
if not isinstance(source, dict) or source.get("filename") != source_filename:
    fail(f"manifest source filename mismatch: {source!r}")

artifacts = manifest.get("artifacts")
if not isinstance(artifacts, dict) or not isinstance(artifacts.get("uplc"), str):
    fail(f"manifest artifacts.uplc mismatch: {artifacts!r}")
uplc_path = os.path.join(project_dir, artifacts["uplc"])
try:
    with open(uplc_path, "rb") as fh:
        uplc_text = fh.read()
except OSError as exc:
    fail(f"could not read generated UPLC artifact {uplc_path}: {exc}")

proof_preparation = manifest.get("proofPreparation")
if not isinstance(proof_preparation, dict):
    fail(f"manifest proofPreparation mismatch: {proof_preparation!r}")
expected_metrics = {
    "uplcTextBytes": len(uplc_text),
    "uplcTextLines": 0 if not uplc_text else uplc_text.count(b"\n") + 1,
    "uplcBuiltinCount": uplc_text.count(b"builtin "),
}
for key, expected in expected_metrics.items():
    actual = proof_preparation.get(key)
    if actual != expected:
        fail(
            f"manifest proofPreparation {key} mismatch: "
            f"expected {expected}, got {actual}"
        )
if expected_metrics["uplcTextBytes"] <= 0 or expected_metrics["uplcTextLines"] <= 0:
    fail(f"generated UPLC profile is unexpectedly empty: {expected_metrics!r}")

if manifest.get("theorems") != [theorem_name]:
    fail(f"manifest theorem list mismatch: {manifest.get('theorems')!r}")

source_theorems = manifest.get("sourceTheorems")
if not isinstance(source_theorems, list) or len(source_theorems) != 1:
    fail(f"expected exactly one sourceTheorems entry, got {source_theorems!r}")

source_theorem = source_theorems[0]
if source_theorem.get("theorem") != theorem_name:
    fail(f"source theorem name mismatch: {source_theorem.get('theorem')!r}")
if source_theorem.get("direction") != "predicates-imply-accepts":
    fail(f"source theorem direction mismatch: {source_theorem.get('direction')!r}")
if "THEN SCRIPT ACCEPTS" not in source_theorem.get("conclusion", ""):
    fail(f"source theorem conclusion is not defect-direction: {source_theorem.get('conclusion')!r}")
if not source_theorem.get("predicates"):
    fail("source theorem has no generated predicates")

location = source_theorem.get("sourceLocation")
if not isinstance(location, dict) or location.get("filename") != source_filename:
    fail(f"source theorem location mismatch: {location!r}")

lean_theorem = source_theorem.get("leanTheorem")
if not isinstance(lean_theorem, dict) or lean_theorem.get("module") != "CabolBlaster.Theorems":
    fail(f"source theorem leanTheorem metadata mismatch: {lean_theorem!r}")
lean_name = lean_theorem.get("name")
if not lean_name:
    fail("source theorem is missing generated Lean name")

declarations = manifest.get("theoremDeclarations")
if not isinstance(declarations, list) or len(declarations) != 1:
    fail(f"theoremDeclarations mismatch: {declarations!r}")
declaration = declarations[0]
if declaration.get("theorem") != theorem_name:
    fail(f"theoremDeclarations name mismatch: {declaration!r}")
if declaration.get("module") != "CabolBlaster.Theorems":
    fail(f"theoremDeclarations module mismatch: {declaration!r}")
if declaration.get("name") != lean_name:
    fail(f"theoremDeclarations Lean name mismatch: {declaration!r}")
if declaration.get("leanName") != lean_name:
    fail(f"theoremDeclarations legacy leanName mismatch: {declaration!r}")
if declaration.get("sourceLocation") != location:
    fail(f"theoremDeclarations location mismatch: {declaration!r}")

diagnostics = manifest.get("theoremDiagnostics")
if not isinstance(diagnostics, list) or len(diagnostics) != 1:
    fail(f"expected exactly one theoremDiagnostics entry, got {diagnostics!r}")
if diagnostics[0].get("theorem") != theorem_name:
    fail(f"theoremDiagnostics name mismatch: {diagnostics[0]!r}")
if diagnostics[0].get("module") != "CabolBlaster.Obligations":
    fail(f"theoremDiagnostics module mismatch: {diagnostics[0]!r}")
if diagnostics[0].get("sourceLocation") != location:
    fail(f"theoremDiagnostics location mismatch: {diagnostics[0]!r}")
for key in (
    "validContext",
    "sourceHypotheses",
    "hypotheses",
    "goal",
    "obligation",
):
    if not diagnostics[0].get(key):
        fail(f"theoremDiagnostics missing {key}: {diagnostics[0]!r}")
PY
    fail "manifest theorem metadata mismatch for test/contracts/$file"
  fi

  if [ -n "$CARDANO_CTF_DIR" ]; then
    [ -d "$CARDANO_CTF_DIR/$upstream" ] ||
      fail "upstream checkout is missing expected challenge folder: $upstream"
  fi

  checked=$((checked + 1))
done < <(cardano_ctf_mappings)

if [ -n "$CARDANO_CTF_DIR" ]; then
  [ -d "$CARDANO_CTF_DIR" ] ||
    fail "CARDANO_CTF_DIR is not a directory: $CARDANO_CTF_DIR"

  while IFS= read -r dir; do
    folder=$(basename "$dir")
    case "$folder" in
      00_hello_world)
        echo -e "${YELLOW}skipping non-defect upstream warmup:${NC} $folder" >&2
        ;;
      [0-9][0-9]_*|bank_[0-9][0-9]_*)
        has_required_mapping "$folder" ||
          fail "upstream challenge folder has no CABOL defect transcription mapping: $folder"
        ;;
    esac
  done <<EOF
$(find "$CARDANO_CTF_DIR" -mindepth 1 -maxdepth 1 -type d | sort)
EOF
fi

echo -e "${GREEN}✓ audited ${checked} Cardano CTF CABOL defect transcriptions and Blaster manifests${NC}"
