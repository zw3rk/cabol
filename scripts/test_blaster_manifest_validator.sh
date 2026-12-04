#!/usr/bin/env bash
# Validate CABOL Blaster manifest schema checks.
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
VALIDATOR="$REPO_ROOT/scripts/validate_blaster_manifest.py"
PYTHON3=${PYTHON3:-$(command -v python3 2>/dev/null || true)}

fail() {
  echo -e "${RED}✗ $*${NC}" >&2
  exit 1
}

assert_contains() {
  local haystack=$1
  local needle=$2
  if [[ "$haystack" != *"$needle"* ]]; then
    fail "expected output to contain: $needle"
  fi
}

if [ -z "$PYTHON3" ]; then
  fail "python3 not found; cannot test Blaster manifest validator"
fi

tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT

valid_manifest="$tmpdir/valid.json"
cat > "$valid_manifest" <<'JSON'
{
  "theorems": ["ACCEPT-SUCCESS-IS-TRUE"],
  "source": {
    "filename": "test/contracts/blaster_test.cabol"
  },
  "artifacts": {
    "uplc": "artifacts/blaster_test.uplc",
    "flat": "artifacts/blaster_test.flat",
    "singleCborHex": "artifacts/blaster_test.single-cbor.hex"
  },
  "lean": {
    "rootTarget": "CabolBlaster",
    "buildTargets": [
      "CabolBlaster.Spec",
      "CabolBlaster.Prepared",
      "CabolBlaster.Obligations",
      "CabolBlaster.Theorems",
      "CabolBlaster.Diagnostics",
      "CabolBlaster.Optimize"
    ]
  },
  "requirements": {
    "runner": "scripts/run_blaster_manifest.sh",
    "requiredCommands": ["lake", "git", "cvc5", "z3"],
    "nixFallback": "nix develop . --command lake",
    "wallClockTimeoutEnv": "BLASTER_LAKE_TIMEOUT_SECONDS"
  },
  "proofPreparation": {
    "recursiveUplc": false,
    "recursiveListWalker": false,
    "preparedPhase": "nonrecursive",
    "uplcTextBytes": 123,
    "uplcTextLines": 4,
    "uplcBuiltinCount": 9
  },
  "blasterDependencies": {
    "PlutusCoreBlaster": {
      "url": "https://github.com/input-output-hk/PlutusCoreBlaster",
      "rev": "0cc9b4604afc33eb3df9c1d44faeeadf63044869"
    },
    "CardanoLedgerApiBlaster": {
      "url": "https://github.com/input-output-hk/CardanoLedgerApiBlaster",
      "rev": "577e3eb03b5be09354cfdb1c0d0c12e9e16541a0"
    },
    "Lean-blaster": {
      "url": "https://github.com/input-output-hk/Lean-blaster",
      "rev": "402f6d22c1fc42e6e26255faac77e15b2450e4ab"
    }
  },
  "sourceTheorems": [
    {
      "theorem": "ACCEPT-SUCCESS-IS-TRUE",
      "leanName": "accept_success_is_true",
      "sourceLocation": {
        "filename": "test/contracts/blaster_test.cabol",
        "lineStart": 10,
        "lineEnd": 14,
        "columnStart": 1,
        "columnEnd": 13
      },
      "leanTheorem": {
        "module": "CabolBlaster.Theorems",
        "name": "accept_success_is_true"
      },
      "diagnostics": {
        "module": "CabolBlaster.Obligations",
        "validContext": "cabolBlasterDiagnostic_accept_success_is_true_valid_context",
        "sourceHypotheses": "cabolBlasterDiagnostic_accept_success_is_true_source_hypotheses",
        "hypotheses": "cabolBlasterDiagnostic_accept_success_is_true_hypotheses",
        "goal": "cabolBlasterDiagnostic_accept_success_is_true_goal",
        "obligation": "cabolBlasterDiagnostic_accept_success_is_true_obligation"
      },
      "parameters": [
        {
          "name": "EXPECTED-SIGNER",
          "usage": "PUBKEY-HASH",
          "leanName": "cabolPubKeyHash_expected_signer",
          "leanType": "PubKeyHash"
        }
      ]
    }
  ],
  "theoremParameters": [
    {
      "name": "EXPECTED-SIGNER",
      "usage": "PUBKEY-HASH",
      "leanName": "cabolPubKeyHash_expected_signer",
      "leanType": "PubKeyHash"
    }
  ],
  "theoremDeclarations": [
    {
      "theorem": "ACCEPT-SUCCESS-IS-TRUE",
      "sourceLocation": {
        "filename": "test/contracts/blaster_test.cabol",
        "lineStart": 10,
        "lineEnd": 14,
        "columnStart": 1,
        "columnEnd": 13
      },
      "module": "CabolBlaster.Theorems",
      "name": "accept_success_is_true",
      "leanName": "accept_success_is_true"
    }
  ],
  "theoremDiagnostics": [
    {
      "theorem": "ACCEPT-SUCCESS-IS-TRUE",
      "sourceLocation": {
        "filename": "test/contracts/blaster_test.cabol",
        "lineStart": 10,
        "lineEnd": 14,
        "columnStart": 1,
        "columnEnd": 13
      },
      "module": "CabolBlaster.Obligations",
      "validContext": "cabolBlasterDiagnostic_accept_success_is_true_valid_context",
      "sourceHypotheses": "cabolBlasterDiagnostic_accept_success_is_true_source_hypotheses",
      "hypotheses": "cabolBlasterDiagnostic_accept_success_is_true_hypotheses",
      "goal": "cabolBlasterDiagnostic_accept_success_is_true_goal",
      "obligation": "cabolBlasterDiagnostic_accept_success_is_true_obligation"
    }
  ]
}
JSON

"$PYTHON3" "$VALIDATOR" "$valid_manifest"

bad_module="$tmpdir/bad-module.json"
sed 's/"module": "CabolBlaster.Theorems"/"module": "Wrong.Module"/' \
  "$valid_manifest" > "$bad_module"
if "$PYTHON3" "$VALIDATOR" "$bad_module" >"$tmpdir/bad-module.out" 2>&1; then
  fail "validator accepted a manifest with a bad theorem module"
fi
bad_module_output=$(cat "$tmpdir/bad-module.out")
assert_contains "$bad_module_output" "bad leanTheorem module"

bad_registry="$tmpdir/bad-registry.json"
"$PYTHON3" - "$valid_manifest" "$bad_registry" <<'PY'
import json
import sys

source, target = sys.argv[1:3]
with open(source, encoding="utf-8") as handle:
    manifest = json.load(handle)
manifest["theoremDiagnostics"] = []
with open(target, "w", encoding="utf-8") as handle:
    json.dump(manifest, handle)
PY
if "$PYTHON3" "$VALIDATOR" "$bad_registry" >"$tmpdir/bad-registry.out" 2>&1; then
  fail "validator accepted a manifest with mismatched registries"
fi
bad_registry_output=$(cat "$tmpdir/bad-registry.out")
assert_contains "$bad_registry_output" "do not match theorems"

bad_diagnostics="$tmpdir/bad-diagnostics.json"
"$PYTHON3" - "$valid_manifest" "$bad_diagnostics" <<'PY'
import json
import sys

source, target = sys.argv[1:3]
with open(source, encoding="utf-8") as handle:
    manifest = json.load(handle)
del manifest["sourceTheorems"][0]["diagnostics"]["sourceHypotheses"]
with open(target, "w", encoding="utf-8") as handle:
    json.dump(manifest, handle)
PY
if "$PYTHON3" "$VALIDATOR" "$bad_diagnostics" >"$tmpdir/bad-diagnostics.out" 2>&1; then
  fail "validator accepted a manifest missing source diagnostic metadata"
fi
bad_diagnostics_output=$(cat "$tmpdir/bad-diagnostics.out")
assert_contains "$bad_diagnostics_output" "diagnostics missing sourceHypotheses"

bad_targets="$tmpdir/bad-targets.json"
"$PYTHON3" - "$valid_manifest" "$bad_targets" <<'PY'
import json
import sys

source, target = sys.argv[1:3]
with open(source, encoding="utf-8") as handle:
    manifest = json.load(handle)
manifest["lean"]["buildTargets"].remove("CabolBlaster.Optimize")
with open(target, "w", encoding="utf-8") as handle:
    json.dump(manifest, handle)
PY
if "$PYTHON3" "$VALIDATOR" "$bad_targets" >"$tmpdir/bad-targets.out" 2>&1; then
  fail "validator accepted a manifest missing a generated Lean build target"
fi
bad_targets_output=$(cat "$tmpdir/bad-targets.out")
assert_contains "$bad_targets_output" "lean.buildTargets missing expected targets"

bad_requirements="$tmpdir/bad-requirements.json"
"$PYTHON3" - "$valid_manifest" "$bad_requirements" <<'PY'
import json
import sys

source, target = sys.argv[1:3]
with open(source, encoding="utf-8") as handle:
    manifest = json.load(handle)
manifest["requirements"]["requiredCommands"] = ["lake", "git"]
with open(target, "w", encoding="utf-8") as handle:
    json.dump(manifest, handle)
PY
if "$PYTHON3" "$VALIDATOR" "$bad_requirements" >"$tmpdir/bad-requirements.out" 2>&1; then
  fail "validator accepted a manifest missing Blaster proof requirements"
fi
bad_requirements_output=$(cat "$tmpdir/bad-requirements.out")
assert_contains "$bad_requirements_output" "requiredCommands missing expected commands"

bad_artifact="$tmpdir/bad-artifact.json"
"$PYTHON3" - "$valid_manifest" "$bad_artifact" <<'PY'
import json
import sys

source, target = sys.argv[1:3]
with open(source, encoding="utf-8") as handle:
    manifest = json.load(handle)
manifest["artifacts"]["uplc"] = "blaster_test.uplc"
with open(target, "w", encoding="utf-8") as handle:
    json.dump(manifest, handle)
PY
if "$PYTHON3" "$VALIDATOR" "$bad_artifact" >"$tmpdir/bad-artifact.out" 2>&1; then
  fail "validator accepted a manifest with an artifact outside artifacts/"
fi
bad_artifact_output=$(cat "$tmpdir/bad-artifact.out")
assert_contains "$bad_artifact_output" "artifacts uplc must be under artifacts/"

bad_proof="$tmpdir/bad-proof.json"
"$PYTHON3" - "$valid_manifest" "$bad_proof" <<'PY'
import json
import sys

source, target = sys.argv[1:3]
with open(source, encoding="utf-8") as handle:
    manifest = json.load(handle)
manifest["proofPreparation"]["recursiveListWalker"] = True
with open(target, "w", encoding="utf-8") as handle:
    json.dump(manifest, handle)
PY
if "$PYTHON3" "$VALIDATOR" "$bad_proof" >"$tmpdir/bad-proof.out" 2>&1; then
  fail "validator accepted inconsistent proof-preparation metadata"
fi
bad_proof_output=$(cat "$tmpdir/bad-proof.out")
assert_contains "$bad_proof_output" "recursiveListWalker requires recursiveUplc"

bad_proof_metric="$tmpdir/bad-proof-metric.json"
"$PYTHON3" - "$valid_manifest" "$bad_proof_metric" <<'PY'
import json
import sys

source, target = sys.argv[1:3]
with open(source, encoding="utf-8") as handle:
    manifest = json.load(handle)
manifest["proofPreparation"]["uplcTextBytes"] = -1
with open(target, "w", encoding="utf-8") as handle:
    json.dump(manifest, handle)
PY
if "$PYTHON3" "$VALIDATOR" "$bad_proof_metric" >"$tmpdir/bad-proof-metric.out" 2>&1; then
  fail "validator accepted invalid proof-preparation metric"
fi
bad_proof_metric_output=$(cat "$tmpdir/bad-proof-metric.out")
assert_contains "$bad_proof_metric_output" "uplcTextBytes must be a non-negative integer"

bad_dependency="$tmpdir/bad-dependency.json"
"$PYTHON3" - "$valid_manifest" "$bad_dependency" <<'PY'
import json
import sys

source, target = sys.argv[1:3]
with open(source, encoding="utf-8") as handle:
    manifest = json.load(handle)
manifest["blasterDependencies"]["Lean-blaster"]["rev"] = "bad"
with open(target, "w", encoding="utf-8") as handle:
    json.dump(manifest, handle)
PY
if "$PYTHON3" "$VALIDATOR" "$bad_dependency" >"$tmpdir/bad-dependency.out" 2>&1; then
  fail "validator accepted a manifest with a bad Blaster dependency pin"
fi
bad_dependency_output=$(cat "$tmpdir/bad-dependency.out")
assert_contains "$bad_dependency_output" "Lean-blaster rev mismatch"

bad_parameters="$tmpdir/bad-parameters.json"
"$PYTHON3" - "$valid_manifest" "$bad_parameters" <<'PY'
import json
import sys

source, target = sys.argv[1:3]
with open(source, encoding="utf-8") as handle:
    manifest = json.load(handle)
manifest["theoremParameters"][0]["leanType"] = "Data"
with open(target, "w", encoding="utf-8") as handle:
    json.dump(manifest, handle)
PY
if "$PYTHON3" "$VALIDATOR" "$bad_parameters" >"$tmpdir/bad-parameters.out" 2>&1; then
  fail "validator accepted mismatched theorem parameter metadata"
fi
bad_parameters_output=$(cat "$tmpdir/bad-parameters.out")
assert_contains "$bad_parameters_output" "theoremParameters do not match"

bad_location="$tmpdir/bad-location.json"
"$PYTHON3" - "$valid_manifest" "$bad_location" <<'PY'
import json
import sys

source, target = sys.argv[1:3]
with open(source, encoding="utf-8") as handle:
    manifest = json.load(handle)
manifest["theoremDeclarations"][0]["sourceLocation"]["lineStart"] = 11
with open(target, "w", encoding="utf-8") as handle:
    json.dump(manifest, handle)
PY
if "$PYTHON3" "$VALIDATOR" "$bad_location" >"$tmpdir/bad-location.out" 2>&1; then
  fail "validator accepted a manifest with mismatched source locations"
fi
bad_location_output=$(cat "$tmpdir/bad-location.out")
assert_contains "$bad_location_output" "sourceLocation mismatch"

invalid_json="$tmpdir/invalid.json"
printf '{bad json\n' > "$invalid_json"
if "$PYTHON3" "$VALIDATOR" "$invalid_json" >"$tmpdir/invalid.out" 2>&1; then
  fail "validator accepted invalid JSON"
fi
invalid_output=$(cat "$tmpdir/invalid.out")
assert_contains "$invalid_output" "invalid Blaster manifest JSON:"

echo -e "${GREEN}✓ CABOL Blaster manifest validator${NC}"
