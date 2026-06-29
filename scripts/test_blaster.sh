#!/usr/bin/env bash
# Generate Blaster verification projects from annotated CABOL
# contracts. The vesting fixture sanity-checks rich generated
# ledger-helper text; the true/deadline theorem fixtures are fully
# proven when Lake is available.
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
NC='\033[0m'
REQUIRE_LAKE=${REQUIRE_LAKE:-0}
USE_NIX_LAKE=${USE_NIX_LAKE:-0}

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)

if [ -n "${CABOL:-}" ]; then
  :
elif [ -x _build/default/src/cabol.exe ]; then
  CABOL=_build/default/src/cabol.exe
elif [ -x _build/install/default/bin/cabol ]; then
  CABOL=_build/install/default/bin/cabol
else
  echo -e "${RED}cabol exe not found; run 'dune build' first${NC}" >&2
  exit 1
fi

if [ ! -x "$CABOL" ]; then
  echo -e "${RED}cabol exe not executable at $CABOL${NC}" >&2
  exit 1
fi

LAKE=${LAKE:-$(command -v lake 2>/dev/null || true)}
PYTHON3=${PYTHON3:-$(command -v python3 2>/dev/null || true)}
BLASTER_MANIFEST_RUNNER="$REPO_ROOT/scripts/run_blaster_manifest.sh"
BLASTER_MANIFEST_VALIDATOR="$REPO_ROOT/scripts/validate_blaster_manifest.py"
LAKE_AVAILABLE=0
if [ "$USE_NIX_LAKE" = "1" ] || [ "$USE_NIX_LAKE" = "true" ]; then
  if command -v nix >/dev/null 2>&1; then
    LAKE_AVAILABLE=1
    export BLASTER_LAKE_QUIET_NIX_FALLBACK=1
    echo -e "${YELLOW}using flake dev shell for Blaster Lake via USE_NIX_LAKE${NC}" >&2
  else
    echo -e "${RED}USE_NIX_LAKE requested but nix is not available${NC}" >&2
    exit 1
  fi
elif [ -n "$LAKE" ]; then
  if [ ! -x "$LAKE" ] && ! command -v "$LAKE" >/dev/null 2>&1; then
    echo -e "${RED}lake executable not found:${NC} $LAKE" >&2
    exit 1
  fi
  LAKE_AVAILABLE=1
elif { [ "$REQUIRE_LAKE" = "1" ] || [ "$REQUIRE_LAKE" = "true" ] || \
       [ "$USE_NIX_LAKE" = "1" ] || [ "$USE_NIX_LAKE" = "true" ]; } \
     && command -v nix >/dev/null 2>&1; then
  LAKE_AVAILABLE=1
  export BLASTER_LAKE_QUIET_NIX_FALLBACK=1
  echo -e "${YELLOW}lake not found on PATH; using flake dev shell via nix develop${NC}" >&2
fi

if [ "$LAKE_AVAILABLE" -eq 0 ]; then
  if [ "$REQUIRE_LAKE" = "1" ] || [ "$REQUIRE_LAKE" = "true" ]; then
    echo -e "${RED}lake not found and nix fallback unavailable; Blaster theorem proof build is required${NC}" >&2
    exit 1
  fi
fi

run_lake_project() {
  local dir=$1
  local target=$2
  "$BLASTER_MANIFEST_RUNNER" "$dir" "$target"
}

run_lake_project_targets() {
  local dir=$1
  shift
  "$BLASTER_MANIFEST_RUNNER" "$dir" "$@"
}

require_nonempty_file() {
  local path=$1
  local label=$2
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty ${label} artifact:${NC} $path" >&2
    exit 1
  fi
}

require_text() {
  local path=$1
  local label=$2
  shift 2
  local expected
  for expected in "$@"; do
    if ! grep -qF -- "$expected" "$path"; then
      echo -e "${RED}missing ${label} text:${NC} $expected" >&2
      sed 's/^/  /' "$path" >&2
      exit 1
    fi
  done
}

reject_text() {
  local path=$1
  local label=$2
  shift 2
  local unexpected
  for unexpected in "$@"; do
    if grep -qF -- "$unexpected" "$path"; then
      echo -e "${RED}unexpected ${label} text:${NC} $unexpected" >&2
      sed 's/^/  /' "$path" >&2
      exit 1
    fi
  done
}

compile_whole_current_accepts_fixture() {
  local label=$1
  local src=$2
  local project=$3
  local artifact=$4
  local contract=$5
  local theorem=$6
  local data_def=$7
  local data_match=$8
  local current_predicate=$9
  local theorem_expr=${10}
  local conclusion=${11}
  local data_opaque=${12}

  local uplc="$TMPDIR/$artifact.uplc"
  local spec="$project/CabolBlaster/Spec.lean"
  local theorems="$project/CabolBlaster/Theorems.lean"
  local manifest="$project/manifest.json"

  "$CABOL" compile "$src" -o "$uplc" --blaster "$project" >/dev/null

  for path in \
    "$project/lakefile.lean" \
    "$project/lean-toolchain" \
    "$project/CabolBlaster.lean" \
    "$project/artifacts/$artifact.uplc" \
    "$project/artifacts/$artifact.flat" \
    "$project/artifacts/$artifact.single-cbor.hex" \
    "$spec" \
    "$theorems" \
    "$manifest"
  do
    require_nonempty_file "$path" "Blaster $label"
  done

  require_text "$spec" "$label Spec.lean" \
    "$data_def" \
    "$data_match" \
    "$current_predicate"
  reject_text "$spec" "$label Spec.lean" \
    "$data_opaque"

  require_text "$theorems" "$label Theorems.lean" \
    "$theorem" \
    "$theorem_expr" \
    "isSuccessful"

  require_text "$manifest" "$label manifest" \
    "\"contract\": \"$contract\"" \
    "\"singleCborHex\": \"artifacts/$artifact.single-cbor.hex\"" \
    "\"conclusion\": \"$conclusion\""

  echo -e "${GREEN}✓ CABOL Blaster $label theorem fixture generation${NC}"
}

validate_manifest_json() {
  local path=$1
  if [ -z "$PYTHON3" ]; then
    echo -e "${RED}python3 not found; cannot validate Blaster manifest JSON${NC}" >&2
    exit 1
  fi
  if ! "$PYTHON3" "$BLASTER_MANIFEST_VALIDATOR" "$path"; then
    echo -e "${RED}invalid Blaster manifest:${NC} $path" >&2
    sed 's/^/  /' "$path" >&2
    exit 1
  fi
}

validate_all_manifest_json() {
  local count=0
  local path
  local project_dir
  local readme
  while IFS= read -r -d '' path; do
    validate_manifest_json "$path"
    project_dir=$(dirname "$path")
    readme="$project_dir/README.md"
    if [ ! -s "$readme" ]; then
      echo -e "${RED}missing or empty Blaster README:${NC} $readme" >&2
      exit 1
    fi
    for expected in \
      '# CABOL Blaster Project' \
      'Source: `' \
      '## Theorem Parameters' \
      'Required tools for proof builds: `lake`, `git`, `cvc5`, and `z3`.' \
      'fall back to `nix develop . --command lake` when ambient `lake` is' \
      'Set `BLASTER_LAKE_TIMEOUT_SECONDS` to adjust the' \
      'scripts/run_blaster_manifest.sh path/to/blaster-project' \
      'The runner reads `lean.buildTargets` from `manifest.json`' \
      'To build the package root that imports every generated module:' \
      'lake build CabolBlaster' \
      'lake build CabolBlaster.Spec' \
      'lake build CabolBlaster.Obligations' \
      'lake build CabolBlaster.Theorems' \
      'lake build CabolBlaster.Diagnostics' \
      'lake build CabolBlaster.Optimize'
    do
      if ! grep -qF -- "$expected" "$readme"; then
        echo -e "${RED}missing Blaster README text:${NC} $expected" >&2
        sed 's/^/  /' "$readme" >&2
        exit 1
      fi
    done
    count=$((count + 1))
  done < <(find "$TMPDIR" -type f -name manifest.json -print0)
  if [ "$count" -eq 0 ]; then
    echo -e "${RED}no Blaster manifests were generated${NC}" >&2
    exit 1
  fi
  echo -e "${GREEN}✓ validated ${count} Blaster manifest JSON files and READMEs${NC}"
}

TMPDIR=$(mktemp -d)
trap 'rm -rf "$TMPDIR"' EXIT

bad_operand_src="$TMPDIR/blaster_bad_operand_cli.cabol"
bad_operand_uplc="$TMPDIR/blaster_bad_operand_cli.uplc"
bad_operand_project="$TMPDIR/blaster-bad-operand"
bad_operand_out="$TMPDIR/blaster_bad_operand_cli.out"
bad_operand_err="$TMPDIR/blaster_bad_operand_cli.err"

cat > "$bad_operand_src" <<'EOF'
       IDENTIFICATION DIVISION.
       CONTRACT-ID. BLASTER-BAD-OPERAND-CLI.
       SCRIPT-PURPOSE. SPENDING.
      *
       ENVIRONMENT DIVISION.
       CONFIGURATION SECTION.
       COMPILER-TARGET. CARDANO-UPLC-V3.
      *
       VERIFICATION DIVISION.
       BLASTER SECTION.
       THEOREM BAD-MISSING-OPERAND.
          FOR SPENDING.
          ASSUME VALID LEDGER CONTEXT.
          IF SCRIPT ACCEPTS
             THEN VALIDITY-RANGE START IS AFTER MISSING-DEADLINE.
       END-THEOREM.
      *
       PROCEDURE DIVISION.
       MAIN.
           ACCEPT.

       END CONTRACT BLASTER-BAD-OPERAND-CLI.
EOF

if "$CABOL" compile "$bad_operand_src" -o "$bad_operand_uplc" \
  --blaster "$bad_operand_project" >"$bad_operand_out" 2>"$bad_operand_err"; then
  echo -e "${RED}expected Blaster generation failure for unsupported theorem operand${NC}" >&2
  exit 1
fi

for expected in \
  'Blaster generation error: Blaster theorem BAD-MISSING-OPERAND: operand MISSING-DEADLINE is used as Integer, but it is not a supported theorem linkage field, selected binding, or literal' \
  'blaster_bad_operand_cli.cabol:'
do
  if ! grep -qF -- "$expected" "$bad_operand_err"; then
    echo -e "${RED}missing Blaster CLI error text:${NC} $expected" >&2
    sed 's/^/  /' "$bad_operand_err" >&2
    exit 1
  fi
done

for unexpected in \
  'Fatal error' \
  'Raised at' \
  'Error: Blaster theorem BAD-MISSING-OPERAND'
do
  if grep -qF -- "$unexpected" "$bad_operand_err"; then
    echo -e "${RED}unexpected Blaster CLI exception text:${NC} $unexpected" >&2
    sed 's/^/  /' "$bad_operand_err" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster CLI theorem error reporting${NC}"

src="test/contracts/blaster_theorem_test.cabol"
uplc="$TMPDIR/blaster_theorem_test.uplc"
project="$TMPDIR/blaster"
spec="$project/CabolBlaster/Spec.lean"
prepared="$project/CabolBlaster/Prepared.lean"
obligations="$project/CabolBlaster/Obligations.lean"
theorems="$project/CabolBlaster/Theorems.lean"
diagnostics="$project/CabolBlaster/Diagnostics.lean"
optimize="$project/CabolBlaster/Optimize.lean"
manifest="$project/manifest.json"

"$CABOL" compile "$src" -o "$uplc" --blaster "$project" >/dev/null

for path in \
  "$project/lakefile.lean" \
  "$project/lean-toolchain" \
  "$project/CabolBlaster.lean" \
  "$project/artifacts/blaster_theorem_test.uplc" \
  "$project/artifacts/blaster_theorem_test.flat" \
  "$project/artifacts/blaster_theorem_test.single-cbor.hex" \
  "$spec" \
  "$prepared" \
  "$obligations" \
  "$theorems" \
  "$diagnostics" \
  "$optimize" \
  "$manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'import CabolBlaster.Spec' \
  'import CabolBlaster.Prepared' \
  'import CabolBlaster.Obligations' \
  'import CabolBlaster.Theorems' \
  'import CabolBlaster.Diagnostics' \
  'import CabolBlaster.Optimize'
do
  if ! grep -qF -- "$expected" "$project/CabolBlaster.lean"; then
    echo -e "${RED}missing CabolBlaster.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$project/CabolBlaster.lean" >&2
    exit 1
  fi
done

for expected in \
  'import CabolBlaster.Obligations' \
  'import PlutusCore.Data' \
  'theorem vesting_success_implies_unlock_conditions' \
  'forall (ctx : ScriptContext),' \
  '(match ctx.scriptContextScriptInfo with | .SpendingScript _ _ => True | _ => False) ->' \
  '(match cabolSpendingDatum ctx with | some (Data.Constr 0 _) => True | _ => False) ->' \
  'cabolCurrentRedeemerPresent ctx ->' \
  'cabolHasTxInputs ctx ->' \
  'cabolValidInputs ctx ->' \
  'cabolValidReferenceInputs ctx ->' \
  'cabolValidOutputs ctx ->' \
  'cabolPositiveFee ctx ->' \
  'cabolValidMintValue ctx ->' \
  'cabolValidWithdrawals ctx ->' \
  'cabolValidRedeemerMap ctx ->' \
  'cabolValidDatumMap ctx ->' \
  'cabolValidVoterMap ctx ->' \
  'cabolValidTreasuryAmount ctx ->' \
  'cabolValidTreasuryDonation ctx ->' \
  'cabolValidScriptInfo ctx ->' \
  'cabolSpendingInputDatumValid ctx ->' \
  'cabolSpendingOwnInputPresent ctx ->' \
  'cabolValidSignatories ctx ->' \
  'cabolValidTxRange ctx ->' \
  '(match cabolDatumBytesPathField [0] ctx with | some _ => True | none => False) ->' \
  '(match cabolDatumIntegerPathField [1] ctx with | some _ => True | none => False) ->' \
  '(match cabolDatumIntegerPathField [2] ctx with | some _ => True | none => False) ->' \
  'isSuccessful (applied_blaster_theorem_test.prop ctx) ->' \
  'cabolBlasterDiagnostic_vesting_success_implies_unlock_conditions_obligation (isSuccessful (applied_blaster_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_vesting_success_implies_unlock_conditions_obligation' \
  'unfold cabolBlasterDiagnostic_vesting_success_implies_unlock_conditions_hypotheses' \
  'unfold cabolBlasterDiagnostic_vesting_success_implies_unlock_conditions_valid_context' \
  'unfold cabolBlasterDiagnostic_vesting_success_implies_unlock_conditions_source_hypotheses' \
  'unfold cabolBlasterDiagnostic_vesting_success_implies_unlock_conditions_goal' \
  'by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$theorems"; then
    echo -e "${RED}missing Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolSpendingDatum' \
  'def cabolDataPathField' \
  'def cabolDatumBytesField' \
  'def cabolRedeemerPathField' \
  'cabolDataPathField path ctx.scriptContextRedeemer' \
  'def cabolPubKeyHash_beneficiary_pkh' \
  'match cabolDatumBytesPathField [0] ctx with' \
  'def cabolInteger_deadline_timestamp' \
  'match cabolDatumIntegerPathField [1] ctx with' \
  'def cabolInteger_expiry_timestamp' \
  'match cabolDatumIntegerPathField [2] ctx with' \
  'def cabolTxInfoDataField (idx : Nat) (ctx : ScriptContext) : Option Data :=' \
  'match IsData.toData ctx.scriptContextTxInfo with' \
  'def cabolValidityRangeEndBefore' \
  '| some finish => cabolBoolHolds (PlutusCore.Integer.lessThanInteger finish deadline)' \
  'def cabolValidityRangeStartAfter'
do
  if ! grep -qF -- "$expected" "$spec"; then
    echo -e "${RED}missing Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$spec" >&2
    exit 1
  fi
done

for expected in \
  'import CabolBlaster.Spec' \
  '#import_uplc blaster_theorem_testObligationValidator PlutusV3 single_cbor_hex "artifacts/blaster_theorem_test.single-cbor.hex"' \
  '#prep_uplc applied_blaster_theorem_test blaster_theorem_testObligationValidator spendingInputs 10000' \
  'def cabolBlasterPrepFuel : Nat := 10000'
do
  if ! grep -qF -- "$expected" "$prepared"; then
    echo -e "${RED}missing Prepared.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$prepared" >&2
    exit 1
  fi
done

for expected in \
  'import CabolBlaster.Spec' \
  'def cabolBlasterDiagnostic_vesting_success_implies_unlock_conditions_valid_context (ctx : ScriptContext) : Prop :=' \
  'def cabolBlasterDiagnostic_vesting_success_implies_unlock_conditions_source_hypotheses (scriptAccepts : Prop) (ctx : ScriptContext) : Prop :=' \
  'def cabolBlasterDiagnostic_vesting_success_implies_unlock_conditions_hypotheses (scriptAccepts : Prop) (ctx : ScriptContext) : Prop :=' \
  'def cabolBlasterDiagnostic_vesting_success_implies_unlock_conditions_goal (ctx : ScriptContext) : Prop :=' \
  'def cabolBlasterDiagnostic_vesting_success_implies_unlock_conditions_obligation (scriptAccepts : Prop) (ctx : ScriptContext) : Prop :='
do
  if ! grep -qF -- "$expected" "$obligations"; then
    echo -e "${RED}missing Obligations.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$obligations" >&2
    exit 1
  fi
done

for expected in \
  'import CabolBlaster.Prepared' \
  'import CabolBlaster.Obligations' \
  'abbrev cabolBlasterDiagnosticPrepFuel : Nat := cabolBlasterPrepFuel' \
  'def cabolBlasterDiagnosticExecState (ctx : ScriptContext) :=' \
  'applied_blaster_theorem_test.exec ctx' \
  'def cabolBlasterDiagnosticExecSuccessful (ctx : ScriptContext) : Prop :=' \
  'def cabolBlasterDiagnosticPropSuccessful (ctx : ScriptContext) : Prop :=' \
  'isSuccessful (applied_blaster_theorem_test.prop ctx)' \
  'returns `State.Error` for a context accepted by `pluc`, increase'
do
  if ! grep -qF -- "$expected" "$diagnostics"; then
    echo -e "${RED}missing Diagnostics.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$diagnostics" >&2
    exit 1
  fi
done

for expected in \
  'import Lean' \
  'import Blaster' \
  'import CabolBlaster.Prepared' \
  'import CabolBlaster.Obligations' \
  '-- Optimized Blaster shape for CABOL theorem `VESTING-SUCCESS-IMPLIES-UNLOCK-CONDITIONS`.' \
  '#blaster (only-optimize: 1)' \
  'cabolBlasterDiagnostic_vesting_success_implies_unlock_conditions_obligation' \
  'isSuccessful (applied_blaster_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$optimize"; then
    echo -e "${RED}missing Optimize.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$optimize" >&2
    exit 1
  fi
done

for expected in \
  '"root": "CabolBlaster.lean"' \
  '"singleCborHex": "artifacts/blaster_theorem_test.single-cbor.hex"' \
  '"toolchain": "leanprover/lean4:v4.24.0"' \
  '"diagnostics": "CabolBlaster/Diagnostics.lean"' \
  '"optimize": "CabolBlaster/Optimize.lean"' \
  '"prepared": "CabolBlaster/Prepared.lean"' \
  '"obligations": "CabolBlaster/Obligations.lean"' \
  '"PlutusCoreBlaster": {' \
  '"rev": "0cc9b4604afc33eb3df9c1d44faeeadf63044869"' \
  '"CardanoLedgerApiBlaster": {' \
  '"rev": "577e3eb03b5be09354cfdb1c0d0c12e9e16541a0"' \
  '"Lean-blaster": {' \
  '"rev": "402f6d22c1fc42e6e26255faac77e15b2450e4ab"' \
  '"spec": "CabolBlaster/Spec.lean"' \
  '"theorems": "CabolBlaster/Theorems.lean"' \
  '"theoremDeclarations": [' \
  '"leanName": "vesting_success_implies_unlock_conditions"' \
  '"theoremDiagnostics": [' \
  '"validContext": "cabolBlasterDiagnostic_vesting_success_implies_unlock_conditions_valid_context"' \
  '"sourceHypotheses": "cabolBlasterDiagnostic_vesting_success_implies_unlock_conditions_source_hypotheses"' \
  '"obligation": "cabolBlasterDiagnostic_vesting_success_implies_unlock_conditions_obligation"'
do
  if ! grep -qF -- "$expected" "$manifest"; then
    echo -e "${RED}missing manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster project generation${NC}"

proof_src="test/contracts/blaster_true_theorem_test.cabol"
proof_uplc="$TMPDIR/blaster_true_theorem_test.uplc"
proof_project="$TMPDIR/blaster-proof"
proof_prepared="$proof_project/CabolBlaster/Prepared.lean"
proof_obligations="$proof_project/CabolBlaster/Obligations.lean"
proof_theorems="$proof_project/CabolBlaster/Theorems.lean"
proof_diagnostics="$proof_project/CabolBlaster/Diagnostics.lean"
proof_manifest="$proof_project/manifest.json"

"$CABOL" compile "$proof_src" -o "$proof_uplc" --blaster "$proof_project" >/dev/null

for path in \
  "$proof_project/lakefile.lean" \
  "$proof_project/lean-toolchain" \
  "$proof_project/CabolBlaster.lean" \
  "$proof_project/artifacts/blaster_true_theorem_test.uplc" \
  "$proof_project/artifacts/blaster_true_theorem_test.flat" \
  "$proof_project/artifacts/blaster_true_theorem_test.single-cbor.hex" \
  "$proof_project/CabolBlaster/Spec.lean" \
  "$proof_prepared" \
  "$proof_obligations" \
  "$proof_theorems" \
  "$proof_diagnostics" \
  "$proof_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster proof artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem accept_success_is_true' \
  'isSuccessful (applied_blaster_true_theorem_test.prop ctx) ->' \
  'cabolBlasterDiagnostic_accept_success_is_true_obligation (isSuccessful (applied_blaster_true_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_accept_success_is_true_obligation' \
  'unfold cabolBlasterDiagnostic_accept_success_is_true_hypotheses' \
  'unfold cabolBlasterDiagnostic_accept_success_is_true_valid_context' \
  'unfold cabolBlasterDiagnostic_accept_success_is_true_source_hypotheses' \
  'unfold cabolBlasterDiagnostic_accept_success_is_true_goal' \
  'True := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$proof_theorems"; then
    echo -e "${RED}missing proof Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proof_theorems" >&2
    exit 1
  fi
done

for expected in \
  '-- `#prep_uplc` fuel bounds the generated CEK evaluator. Too-low' \
  '-- make `SCRIPT ACCEPTS` obligations falsify by evaluator exhaustion even' \
  '-- when the script accepts under a larger budget.' \
  '#prep_uplc applied_blaster_true_theorem_test blaster_true_theorem_testObligationValidator spendingInputs 10000'
do
  if ! grep -qF -- "$expected" "$proof_prepared"; then
    echo -e "${RED}missing proof Prepared.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proof_prepared" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-TRUE-THEOREM-TEST"' \
  '"source": {' \
  '"filename": "test/contracts/blaster_true_theorem_test.cabol"' \
  '"singleCborHex": "artifacts/blaster_true_theorem_test.single-cbor.hex"' \
  '"prepFuel": 10000' \
  '"solverTimeoutSeconds": 10' \
  '"requirements": {' \
  '"runner": "scripts/run_blaster_manifest.sh"' \
  '"requiredCommands": ["lake", "git", "cvc5", "z3"]' \
  '"nixFallback": "nix develop . --command lake"' \
  '"wallClockTimeoutEnv": "BLASTER_LAKE_TIMEOUT_SECONDS"' \
  '"theorems": ["ACCEPT-SUCCESS-IS-TRUE"]' \
  '"theoremParameters": []' \
  '"leanTheorem": {' \
  '"module": "CabolBlaster.Theorems"' \
  '"name": "accept_success_is_true"' \
  '"diagnostics": {' \
  '"module": "CabolBlaster.Obligations"' \
  '"validContext": "cabolBlasterDiagnostic_accept_success_is_true_valid_context"' \
  '"sourceHypotheses": "cabolBlasterDiagnostic_accept_success_is_true_source_hypotheses"' \
  '"hypotheses": "cabolBlasterDiagnostic_accept_success_is_true_hypotheses"' \
  '"goal": "cabolBlasterDiagnostic_accept_success_is_true_goal"' \
  '"theoremDeclarations": [' \
  '"leanName": "accept_success_is_true"' \
  '"obligation": "cabolBlasterDiagnostic_accept_success_is_true_obligation"'
do
  if ! grep -qF -- "$expected" "$proof_manifest"; then
    echo -e "${RED}missing proof manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$proof_manifest" >&2
    exit 1
  fi
done

custom_fuel_project="$TMPDIR/blaster-proof-fuel"
custom_fuel_prepared="$custom_fuel_project/CabolBlaster/Prepared.lean"
custom_fuel_obligations="$custom_fuel_project/CabolBlaster/Obligations.lean"
custom_fuel_theorems="$custom_fuel_project/CabolBlaster/Theorems.lean"
custom_fuel_diagnostics="$custom_fuel_project/CabolBlaster/Diagnostics.lean"
custom_fuel_manifest="$custom_fuel_project/manifest.json"

"$CABOL" compile "$proof_src" -o "$TMPDIR/blaster_true_theorem_test_fuel.uplc" \
  --blaster "$custom_fuel_project" \
  --blaster-prep-fuel 200 \
  --blaster-solver-timeout 3 >/dev/null

for expected in \
  '#prep_uplc applied_blaster_true_theorem_test blaster_true_theorem_testObligationValidator spendingInputs 200' \
  'blaster (timeout: 3)' \
  'abbrev cabolBlasterDiagnosticPrepFuel : Nat := cabolBlasterPrepFuel' \
  'isSuccessful (applied_blaster_true_theorem_test.prop ctx)' \
  'def cabolBlasterPrepFuel : Nat := 200' \
  'def cabolBlasterDiagnostic_accept_success_is_true_goal (ctx : ScriptContext) : Prop :=' \
  'def cabolBlasterDiagnostic_accept_success_is_true_obligation (scriptAccepts : Prop) (ctx : ScriptContext) : Prop :=' \
  '"prepFuel": 200' \
  '"solverTimeoutSeconds": 3'
do
  target="$custom_fuel_theorems"
  if [[ "$expected" == '#prep_uplc applied_blaster_true_theorem_test blaster_true_theorem_testObligationValidator spendingInputs 200' || \
        "$expected" == 'def cabolBlasterPrepFuel : Nat := 200' ]]; then
    target="$custom_fuel_prepared"
  fi
  if [[ "$expected" == 'def cabolBlasterDiagnostic_accept_success_is_true_goal (ctx : ScriptContext) : Prop :=' || \
        "$expected" == 'def cabolBlasterDiagnostic_accept_success_is_true_obligation (scriptAccepts : Prop) (ctx : ScriptContext) : Prop :=' ]]; then
    target="$custom_fuel_obligations"
  fi
  if [[ "$expected" == 'abbrev cabolBlasterDiagnosticPrepFuel : Nat := cabolBlasterPrepFuel' || \
        "$expected" == 'isSuccessful (applied_blaster_true_theorem_test.prop ctx)' ]]; then
    target="$custom_fuel_diagnostics"
  fi
  if [[ "$expected" == '"prepFuel": 200' || \
        "$expected" == '"solverTimeoutSeconds": 3' ]]; then
    target="$custom_fuel_manifest"
  fi
  if ! grep -qF -- "$expected" "$target"; then
    echo -e "${RED}missing custom Blaster prep fuel text:${NC} $expected" >&2
    sed 's/^/  /' "$target" >&2
    exit 1
  fi
done

if grep -qF -- 'spendingInputs 10000' "$custom_fuel_theorems" || \
   grep -qF -- 'spendingInputs 10000' "$custom_fuel_prepared" || \
   grep -qF -- 'spendingInputs 10000' "$custom_fuel_obligations" || \
   grep -qF -- 'spendingInputs 10000' "$custom_fuel_diagnostics"; then
  echo -e "${RED}custom Blaster prep fuel kept default #prep_uplc fuel${NC}" >&2
  sed 's/^/  /' "$custom_fuel_theorems" >&2
  sed 's/^/  /' "$custom_fuel_obligations" >&2
  sed 's/^/  /' "$custom_fuel_diagnostics" >&2
  exit 1
fi

if grep -qF -- 'blaster (timeout: 10)' "$custom_fuel_theorems"; then
  echo -e "${RED}custom Blaster solver timeout kept default timeout${NC}" >&2
  sed 's/^/  /' "$custom_fuel_theorems" >&2
  exit 1
fi

echo -e "${GREEN}✓ CABOL Blaster theorem proof fixture generation${NC}"

accepts_src="test/contracts/blaster_accepts_from_predicates_theorem_test.cabol"
accepts_uplc="$TMPDIR/blaster_accepts_from_predicates_theorem_test.uplc"
accepts_project="$TMPDIR/blaster-accepts-from-predicates"
accepts_spec="$accepts_project/CabolBlaster/Spec.lean"
accepts_theorems="$accepts_project/CabolBlaster/Theorems.lean"
accepts_manifest="$accepts_project/manifest.json"

"$CABOL" compile "$accepts_src" -o "$accepts_uplc" --blaster "$accepts_project" >/dev/null

for path in \
  "$accepts_project/lakefile.lean" \
  "$accepts_project/lean-toolchain" \
  "$accepts_project/CabolBlaster.lean" \
  "$accepts_project/artifacts/blaster_accepts_from_predicates_theorem_test.uplc" \
  "$accepts_project/artifacts/blaster_accepts_from_predicates_theorem_test.flat" \
  "$accepts_project/artifacts/blaster_accepts_from_predicates_theorem_test.single-cbor.hex" \
  "$accepts_spec" \
  "$accepts_theorems" \
  "$accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster accepts-from-predicates artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem unlock_context_implies_accepts' \
  '(match ctx.scriptContextScriptInfo with | .SpendingScript _ _ => True | _ => False) ->' \
  '(match cabolSpendingDatum ctx with | some (Data.Constr 0 _) => True | _ => False) ->' \
  'cabolCurrentRedeemerPresent ctx ->' \
  'cabolHasTxInputs ctx ->' \
  'cabolValidInputs ctx ->' \
  'cabolValidReferenceInputs ctx ->' \
  'cabolValidOutputs ctx ->' \
  'cabolPositiveFee ctx ->' \
  'cabolValidMintValue ctx ->' \
  'cabolValidWithdrawals ctx ->' \
  'cabolValidRedeemerMap ctx ->' \
  'cabolValidDatumMap ctx ->' \
  'cabolValidVoterMap ctx ->' \
  'cabolValidTreasuryAmount ctx ->' \
  'cabolValidTreasuryDonation ctx ->' \
  'cabolValidScriptInfo ctx ->' \
  'cabolSpendingInputDatumValid ctx ->' \
  'cabolSpendingOwnInputPresent ctx ->' \
  'cabolValidSignatories ctx ->' \
  'cabolValidTxRange ctx ->' \
  '(match cabolDatumBytesPathField [0] ctx with | some _ => True | none => False) ->' \
  '(match cabolDatumIntegerPathField [1] ctx with | some _ => True | none => False) ->' \
  'cabolTxSignedByBounded 10 (cabolPubKeyHash_beneficiary_pkh ctx) ctx ->' \
  'cabolValidityRangeStartAfter (cabolInteger_deadline_timestamp ctx) ctx ->' \
  'cabolBlasterDiagnostic_unlock_context_implies_accepts_obligation (isSuccessful (applied_blaster_accepts_from_predicates_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_unlock_context_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_unlock_context_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_unlock_context_implies_accepts_valid_context' \
  'unfold cabolBlasterDiagnostic_unlock_context_implies_accepts_source_hypotheses' \
  'unfold cabolBlasterDiagnostic_unlock_context_implies_accepts_goal' \
  'isSuccessful (applied_blaster_accepts_from_predicates_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$accepts_theorems"; then
    echo -e "${RED}missing accepts-from-predicates Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolPubKeyHash_beneficiary_pkh' \
  'def cabolBoolHolds (b : Bool) : Prop :=' \
  'def cabolDataListContains (needle : Data) : List Data -> Bool' \
  'if equalsData needle head then true else cabolDataListContains needle tail' \
  'def cabolDataListContainsBounded : Nat -> Data -> List Data -> Bool' \
  '@[simp] theorem cabolDataListContains_nil (needle : Data) :' \
  '@[simp] theorem cabolTxInfoSignatoriesToListData_cons' \
  '@[simp] theorem cabolTxInfoDataField_validRange (ctx : ScriptContext) :' \
  '@[simp] theorem cabolTxInfoDataField_signatories (ctx : ScriptContext) :' \
  '@[simp] theorem cabolTxInfoDataField_signatories_contains' \
  '@[simp] theorem cabolTxInfoDataField_signatories_contains_bounded' \
  '@[simp] theorem cabolTxInfoDataField_validRange_start_after' \
  '@[simp] theorem cabolTxInfoDataField_validRange_start_before' \
  '@[simp] theorem cabolTxInfoDataField_validRange_end_after' \
  '@[simp] theorem cabolTxInfoDataField_validRange_end_before' \
  'def cabolTxSignedBy (signer : PubKeyHash) (ctx : ScriptContext) : Prop :=' \
  'CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData' \
  'ctx.scriptContextTxInfo.txInfoSignatories' \
  'match cabolDatumBytesPathField [0] ctx with' \
  'def cabolInteger_deadline_timestamp' \
  'match cabolDatumIntegerPathField [1] ctx with'
do
  if ! grep -qF -- "$expected" "$accepts_spec"; then
    echo -e "${RED}missing accepts-from-predicates Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-ACCEPTS-FROM-PREDICATES-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_accepts_from_predicates_theorem_test.single-cbor.hex"' \
  '"theorems": ["UNLOCK-CONTEXT-IMPLIES-ACCEPTS"]' \
  '"buildTargets": [' \
  '"CabolBlaster.Spec"' \
  '"CabolBlaster.Prepared"' \
  '"CabolBlaster.Obligations"' \
  '"CabolBlaster.Theorems"' \
  '"CabolBlaster.Diagnostics"' \
  '"CabolBlaster.Optimize"' \
  '"sourceTheorems": [' \
  '"forPurpose": "SPENDING"' \
  '"forPurposeSource": "explicit"' \
  '"sourceLocation": {' \
  '"filename": "test/contracts/blaster_accepts_from_predicates_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "TRANSACTION SIGNED BY BENEFICIARY-PKH AND VALIDITY-RANGE START IS AFTER DEADLINE-TIMESTAMP THEN SCRIPT ACCEPTS"' \
  '"predicates": ["TRANSACTION SIGNED BY BENEFICIARY-PKH", "VALIDITY-RANGE START IS AFTER DEADLINE-TIMESTAMP"]' \
  '"theoremDeclarations": [' \
  '"leanName": "unlock_context_implies_accepts"' \
  '"validContext": "cabolBlasterDiagnostic_unlock_context_implies_accepts_valid_context"' \
  '"sourceHypotheses": "cabolBlasterDiagnostic_unlock_context_implies_accepts_source_hypotheses"' \
  '"obligation": "cabolBlasterDiagnostic_unlock_context_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$accepts_manifest"; then
    echo -e "${RED}missing accepts-from-predicates manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster accepts-from-predicates theorem fixture generation${NC}"

range_accepts_src="test/contracts/blaster_range_accepts_theorem_test.cabol"
range_accepts_uplc="$TMPDIR/blaster_range_accepts_theorem_test.uplc"
range_accepts_project="$TMPDIR/blaster-range-accepts"
range_accepts_spec="$range_accepts_project/CabolBlaster/Spec.lean"
range_accepts_theorems="$range_accepts_project/CabolBlaster/Theorems.lean"
range_accepts_manifest="$range_accepts_project/manifest.json"

"$CABOL" compile "$range_accepts_src" -o "$range_accepts_uplc" --blaster "$range_accepts_project" >/dev/null

for path in \
  "$range_accepts_project/lakefile.lean" \
  "$range_accepts_project/lean-toolchain" \
  "$range_accepts_project/CabolBlaster.lean" \
  "$range_accepts_project/artifacts/blaster_range_accepts_theorem_test.uplc" \
  "$range_accepts_project/artifacts/blaster_range_accepts_theorem_test.flat" \
  "$range_accepts_project/artifacts/blaster_range_accepts_theorem_test.single-cbor.hex" \
  "$range_accepts_spec" \
  "$range_accepts_theorems" \
  "$range_accepts_manifest"
do
  require_nonempty_file "$path" "Blaster range-accepts"
done

require_text "$range_accepts_spec" "range-accepts Spec.lean" \
  'def cabolValidityRangeStartAfter (deadline : Integer) (ctx : ScriptContext) : Prop :='

require_text "$range_accepts_theorems" "range-accepts Theorems.lean" \
  'theorem start_after_zero_implies_accepts' \
  'cabolValidityRangeStartAfter (0) ctx ->' \
  'isSuccessful (applied_blaster_range_accepts_theorem_test.prop ctx)' \
  'cabolBlasterDiagnostic_start_after_zero_implies_accepts_obligation'

require_text "$range_accepts_manifest" "range-accepts manifest" \
  '"contract": "BLASTER-RANGE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_range_accepts_theorem_test.single-cbor.hex"' \
  '"conclusion": "VALIDITY-RANGE START IS AFTER 0 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["VALIDITY-RANGE START IS AFTER 0"]'

echo -e "${GREEN}✓ CABOL Blaster range-accepts theorem fixture generation${NC}"

external_parameters_src="test/contracts/blaster_external_parameters_theorem_test.cabol"
external_parameters_uplc="$TMPDIR/blaster_external_parameters_theorem_test.uplc"
external_parameters_project="$TMPDIR/blaster-external-parameters"
external_parameters_spec="$external_parameters_project/CabolBlaster/Spec.lean"
external_parameters_obligations="$external_parameters_project/CabolBlaster/Obligations.lean"
external_parameters_manifest="$external_parameters_project/manifest.json"
external_parameters_readme="$external_parameters_project/README.md"

"$CABOL" compile "$external_parameters_src" -o "$external_parameters_uplc" --blaster "$external_parameters_project" >/dev/null

for path in \
  "$external_parameters_project/lakefile.lean" \
  "$external_parameters_project/lean-toolchain" \
  "$external_parameters_project/CabolBlaster.lean" \
  "$external_parameters_project/artifacts/blaster_external_parameters_theorem_test.uplc" \
  "$external_parameters_project/artifacts/blaster_external_parameters_theorem_test.flat" \
  "$external_parameters_project/artifacts/blaster_external_parameters_theorem_test.single-cbor.hex" \
  "$external_parameters_spec" \
  "$external_parameters_obligations" \
  "$external_parameters_manifest" \
  "$external_parameters_readme"
do
  require_nonempty_file "$path" "Blaster external-parameters"
done

require_text "$external_parameters_spec" "external-parameters Spec.lean" \
  'opaque cabolPubKeyHash_expected_signer : ScriptContext -> PubKeyHash' \
  'opaque cabolInteger_min_fee : ScriptContext -> Integer' \
  'opaque cabolScriptHash_pool_script : ScriptContext -> ScriptHash' \
  'axiom cabolData_expected_datum : ScriptContext -> Data' \
  'opaque cabolDatumHash_expected_datum_hash : ScriptContext -> DatumHash' \
  'axiom cabolData_beneficiary_address : ScriptContext -> Data' \
  'opaque cabolBytes_asset_policy : ScriptContext -> CurrencySymbol' \
  'opaque cabolTokenName_asset_name : ScriptContext -> TokenName' \
  'axiom cabolUtxoRef_expected_utxo : ScriptContext -> TxOutRef'

require_text "$external_parameters_obligations" "external-parameters Obligations.lean" \
  'cabolTxSignedBy (cabolPubKeyHash_expected_signer ctx) ctx' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.notLessThan (cabolInteger_min_fee ctx) ctx' \
  'cabolOutputsAtScriptHashDatumFieldEqualsCount (cabolScriptHash_pool_script ctx) 0 (cabolData_expected_datum ctx) ctx.scriptContextTxInfo.txInfoOutputs' \
  'cabolOutputsAtScriptHashDatumHashCount (cabolScriptHash_pool_script ctx) (cabolDatumHash_expected_datum_hash ctx) ctx.scriptContextTxInfo.txInfoOutputs' \
  'cabolOutputsAtScriptHashAssetCount (cabolScriptHash_pool_script ctx) (cabolBytes_asset_policy ctx) (cabolTokenName_asset_name ctx) ctx.scriptContextTxInfo.txInfoOutputs' \
  'cabolOutputsAtAddressCount (cabolData_beneficiary_address ctx) ctx.scriptContextTxInfo.txInfoOutputs' \
  'cabolCurrentRedeemerIs (cabolData_beneficiary_address ctx) ctx' \
  'cabolConsumedUtxoCount (cabolUtxoRef_expected_utxo ctx) ctx'

require_text "$external_parameters_manifest" "external-parameters manifest" \
  '"contract": "BLASTER-EXTERNAL-PARAMETERS-THEOREM-TEST"' \
  '"source": {' \
  '"filename": "test/contracts/blaster_external_parameters_theorem_test.cabol"' \
  '"singleCborHex": "artifacts/blaster_external_parameters_theorem_test.single-cbor.hex"' \
  '"theoremParameters": [{' \
  '"parameters": [{' \
  '"name": "EXPECTED-SIGNER"' \
  '"usage": "PUBKEY-HASH"' \
  '"leanName": "cabolPubKeyHash_expected_signer"' \
  '"leanType": "PubKeyHash"' \
  '"name": "MIN-FEE"' \
  '"usage": "INTEGER"' \
  '"leanName": "cabolInteger_min_fee"' \
  '"leanType": "Integer"' \
  '"name": "POOL-SCRIPT"' \
  '"usage": "SCRIPT-HASH"' \
  '"leanType": "ScriptHash"' \
  '"name": "EXPECTED-DATUM"' \
  '"usage": "DATA"' \
  '"leanType": "Data"' \
  '"name": "EXPECTED-DATUM-HASH"' \
  '"usage": "DATUM-HASH"' \
  '"leanName": "cabolDatumHash_expected_datum_hash"' \
  '"leanType": "DatumHash"' \
  '"name": "BENEFICIARY-ADDRESS"' \
  '"usage": "ADDRESS"' \
  '"leanName": "cabolData_beneficiary_address"' \
  '"leanType": "Data"' \
  '"name": "ASSET-POLICY"' \
  '"usage": "BYTESTRING"' \
  '"leanType": "CurrencySymbol"' \
  '"name": "ASSET-NAME"' \
  '"usage": "TOKEN-NAME"' \
  '"leanType": "TokenName"' \
  '"name": "EXPECTED-UTXO"' \
  '"usage": "UTXO-REFERENCE"' \
  '"leanType": "TxOutRef"' \
  '"direction": "predicates-imply-accepts"'

require_text "$external_parameters_readme" "external-parameters README" \
  'Source: `test/contracts/blaster_external_parameters_theorem_test.cabol`' \
  '## Theorem Parameters' \
  '- `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS` parameter `EXPECTED-SIGNER` (`USAGE PUBKEY-HASH`, Lean `cabolPubKeyHash_expected_signer : PubKeyHash`)' \
  '- `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS` parameter `EXPECTED-DATUM-HASH` (`USAGE DATUM-HASH`, Lean `cabolDatumHash_expected_datum_hash : DatumHash`)' \
  '- `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS` parameter `BENEFICIARY-ADDRESS` (`USAGE ADDRESS`, Lean `cabolData_beneficiary_address : Data`)' \
  '- `EXTERNAL-PARAMETERS-IMPLY-ACCEPTS` parameter `EXPECTED-UTXO` (`USAGE UTXO-REFERENCE`, Lean `cabolUtxoRef_expected_utxo : TxOutRef`)'

echo -e "${GREEN}✓ CABOL Blaster external-parameters theorem fixture generation${NC}"

signature_src="test/contracts/blaster_signature_accepts_theorem_test.cabol"
signature_uplc="$TMPDIR/blaster_signature_accepts_theorem_test.uplc"
signature_project="$TMPDIR/blaster-signature-accepts"
signature_spec="$signature_project/CabolBlaster/Spec.lean"
signature_prepared="$signature_project/CabolBlaster/Prepared.lean"
signature_theorems="$signature_project/CabolBlaster/Theorems.lean"
signature_manifest="$signature_project/manifest.json"

"$CABOL" compile "$signature_src" -o "$signature_uplc" --blaster "$signature_project" >/dev/null

for path in \
  "$signature_project/lakefile.lean" \
  "$signature_project/lean-toolchain" \
  "$signature_project/CabolBlaster.lean" \
  "$signature_project/artifacts/blaster_signature_accepts_theorem_test.uplc" \
  "$signature_project/artifacts/blaster_signature_accepts_theorem_test.flat" \
  "$signature_project/artifacts/blaster_signature_accepts_theorem_test.single-cbor.hex" \
  "$signature_spec" \
  "$signature_prepared" \
  "$signature_theorems" \
  "$signature_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster signature-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem beneficiary_signature_implies_accepts' \
  '(match ctx.scriptContextScriptInfo with | .SpendingScript _ _ => True | _ => False) ->' \
  'cabolCurrentRedeemerPresent ctx ->' \
  'cabolValidSignatories ctx ->' \
  '(match cabolDatumBytesPathField [0] ctx with | some _ => True | none => False) ->' \
  'cabolTxSignedByBounded 10 (cabolPubKeyHash_beneficiary_pkh ctx) ctx ->' \
  'cabolBlasterDiagnostic_beneficiary_signature_implies_accepts_obligation (isSuccessful (applied_blaster_signature_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_beneficiary_signature_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_beneficiary_signature_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_beneficiary_signature_implies_accepts_goal' \
  'isSuccessful (applied_blaster_signature_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$signature_theorems"; then
    echo -e "${RED}missing signature-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$signature_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolPubKeyHash_beneficiary_pkh' \
  'match cabolDatumBytesPathField [0] ctx with' \
  'def cabolBoolHolds (b : Bool) : Prop :=' \
  'def cabolDataListContains (needle : Data) : List Data -> Bool' \
  'if equalsData needle head then true else cabolDataListContains needle tail' \
  'def cabolDataListContainsBounded : Nat -> Data -> List Data -> Bool' \
  '@[simp] theorem cabolDataListContains_nil (needle : Data) :' \
  '@[simp] theorem cabolTxInfoSignatoriesToListData_cons' \
  '@[simp] theorem cabolTxInfoDataField_validRange (ctx : ScriptContext) :' \
  '@[simp] theorem cabolTxInfoDataField_signatories (ctx : ScriptContext) :' \
  '@[simp] theorem cabolTxInfoDataField_signatories_contains' \
  '@[simp] theorem cabolTxInfoDataField_signatories_contains_bounded' \
  '@[simp] theorem cabolTxInfoDataField_validRange_start_after' \
  '@[simp] theorem cabolTxInfoDataField_validRange_start_before' \
  '@[simp] theorem cabolTxInfoDataField_validRange_end_after' \
  '@[simp] theorem cabolTxInfoDataField_validRange_end_before' \
  'def cabolTxSignedBy (signer : PubKeyHash) (ctx : ScriptContext) : Prop :=' \
  'CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData' \
  'ctx.scriptContextTxInfo.txInfoSignatories'
do
  if ! grep -qF -- "$expected" "$signature_spec"; then
    echo -e "${RED}missing signature-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$signature_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-SIGNATURE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_signature_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["BENEFICIARY-SIGNATURE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"theoremDeclarations": [' \
  '"leanName": "beneficiary_signature_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_beneficiary_signature_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$signature_manifest"; then
    echo -e "${RED}missing signature-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$signature_manifest" >&2
    exit 1
  fi
done

if grep -qF -- 'CABOL proof-preparation profile: this validator contains an inlined' "$signature_prepared"; then
  echo -e "${RED}unexpected recursive signature-accepts Prepared.lean profile${NC}" >&2
  sed 's/^/  /' "$signature_prepared" >&2
  exit 1
fi

echo -e "${GREEN}✓ CABOL Blaster signature-accepts theorem fixture generation${NC}"

signature_predicate_src="test/contracts/blaster_signature_predicate_accepts_theorem_test.cabol"
signature_predicate_uplc="$TMPDIR/blaster_signature_predicate_accepts_theorem_test.uplc"
signature_predicate_project="$TMPDIR/blaster-signature-predicate-accepts"
signature_predicate_spec="$signature_predicate_project/CabolBlaster/Spec.lean"
signature_predicate_theorems="$signature_predicate_project/CabolBlaster/Theorems.lean"
signature_predicate_manifest="$signature_predicate_project/manifest.json"

"$CABOL" compile "$signature_predicate_src" -o "$signature_predicate_uplc" --blaster "$signature_predicate_project" >/dev/null

for path in \
  "$signature_predicate_project/lakefile.lean" \
  "$signature_predicate_project/lean-toolchain" \
  "$signature_predicate_project/CabolBlaster.lean" \
  "$signature_predicate_project/artifacts/blaster_signature_predicate_accepts_theorem_test.uplc" \
  "$signature_predicate_project/artifacts/blaster_signature_predicate_accepts_theorem_test.flat" \
  "$signature_predicate_project/artifacts/blaster_signature_predicate_accepts_theorem_test.single-cbor.hex" \
  "$signature_predicate_spec" \
  "$signature_predicate_theorems" \
  "$signature_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster signature-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem beneficiary_signature_predicate_implies_accepts' \
  '(match ctx.scriptContextScriptInfo with | .SpendingScript _ _ => True | _ => False) ->' \
  'cabolCurrentRedeemerPresent ctx ->' \
  'cabolValidSignatories ctx ->' \
  '(match cabolDatumBytesPathField [0] ctx with | some _ => True | none => False) ->' \
  'cabolTxSignedBy (cabolPubKeyHash_beneficiary_pkh ctx) ctx ->' \
  'cabolBlasterDiagnostic_beneficiary_signature_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_signature_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_beneficiary_signature_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_beneficiary_signature_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_beneficiary_signature_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_signature_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$signature_predicate_theorems"; then
    echo -e "${RED}missing signature-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$signature_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolPubKeyHash_beneficiary_pkh' \
  'match cabolDatumBytesPathField [0] ctx with' \
  'def cabolBoolHolds (b : Bool) : Prop :=' \
  'def cabolDataListContains (needle : Data) : List Data -> Bool' \
  'if equalsData needle head then true else cabolDataListContains needle tail' \
  'def cabolDataListContainsBounded : Nat -> Data -> List Data -> Bool' \
  '@[simp] theorem cabolDataListContains_nil (needle : Data) :' \
  '@[simp] theorem cabolTxInfoSignatoriesToListData_cons' \
  'def cabolTxSignedBy (signer : PubKeyHash) (ctx : ScriptContext) : Prop :=' \
  'CardanoLedgerApi.V1.Contexts.txInfoSignatoriesToListData' \
  'ctx.scriptContextTxInfo.txInfoSignatories'
do
  if ! grep -qF -- "$expected" "$signature_predicate_spec"; then
    echo -e "${RED}missing signature-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$signature_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-SIGNATURE-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_signature_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["BENEFICIARY-SIGNATURE-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"sourceLocation": {' \
  '"filename": "test/contracts/blaster_signature_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "TRANSACTION SIGNED BY BENEFICIARY-PKH THEN SCRIPT ACCEPTS"' \
  '"predicates": ["TRANSACTION SIGNED BY BENEFICIARY-PKH"]' \
  '"theoremDeclarations": [' \
  '"leanName": "beneficiary_signature_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_beneficiary_signature_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$signature_predicate_manifest"; then
    echo -e "${RED}missing signature-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$signature_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster signature-predicate-accepts theorem fixture generation${NC}"

output_count_accepts_src="test/contracts/blaster_output_count_accepts_theorem_test.cabol"
output_count_accepts_uplc="$TMPDIR/blaster_output_count_accepts_theorem_test.uplc"
output_count_accepts_project="$TMPDIR/blaster-output-count-accepts"
output_count_accepts_spec="$output_count_accepts_project/CabolBlaster/Spec.lean"
output_count_accepts_prepared="$output_count_accepts_project/CabolBlaster/Prepared.lean"
output_count_accepts_theorems="$output_count_accepts_project/CabolBlaster/Theorems.lean"
output_count_accepts_manifest="$output_count_accepts_project/manifest.json"

"$CABOL" compile "$output_count_accepts_src" -o "$output_count_accepts_uplc" --blaster "$output_count_accepts_project" >/dev/null

for path in \
  "$output_count_accepts_project/lakefile.lean" \
  "$output_count_accepts_project/lean-toolchain" \
  "$output_count_accepts_project/CabolBlaster.lean" \
  "$output_count_accepts_project/artifacts/blaster_output_count_accepts_theorem_test.uplc" \
  "$output_count_accepts_project/artifacts/blaster_output_count_accepts_theorem_test.flat" \
  "$output_count_accepts_project/artifacts/blaster_output_count_accepts_theorem_test.single-cbor.hex" \
  "$output_count_accepts_spec" \
  "$output_count_accepts_prepared" \
  "$output_count_accepts_theorems" \
  "$output_count_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster output-count-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem one_pool_output_implies_accepts' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT COUNT 1 THEN SCRIPT ACCEPTS' \
  '(match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData1 :: _ => (true = hasScriptAddress cabolScriptHash_pool_script outputData1)) ->' \
  'cabolBlasterDiagnostic_one_pool_output_implies_accepts_obligation (isSuccessful (applied_blaster_output_count_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_one_pool_output_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_one_pool_output_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_one_pool_output_implies_accepts_goal' \
  'isSuccessful (applied_blaster_output_count_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$output_count_accepts_theorems"; then
    echo -e "${RED}missing output-count-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_count_accepts_theorems" >&2
    exit 1
  fi
done

for unexpected in \
  '(match cabolDatumBytesPathField [0] ctx with | some _ => True | none => False) ->' \
  '(match cabolRedeemerBytesPathField [0] ctx with | some _ => True | none => False) ->'
do
  if grep -qF -- "$unexpected" "$output_count_accepts_theorems"; then
    echo -e "${RED}unexpected output-count-accepts Theorems.lean text:${NC} $unexpected" >&2
    sed 's/^/  /' "$output_count_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8 171, Char.ofUInt8 205, Char.ofUInt8 239' \
  'def cabolOutputsAtScriptHashCount (scriptHash : ScriptHash) : List TxOut -> Integer' \
  'def cabolOutputsAtScriptHashCountBounded : Nat -> ScriptHash -> List TxOut -> Integer' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$output_count_accepts_spec"; then
    echo -e "${RED}missing output-count-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_count_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-OUTPUT-COUNT-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_output_count_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["ONE-POOL-OUTPUT-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"theoremDeclarations": [' \
  '"leanName": "one_pool_output_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_one_pool_output_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$output_count_accepts_manifest"; then
    echo -e "${RED}missing output-count-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$output_count_accepts_manifest" >&2
    exit 1
  fi
done

for expected in \
  '#prep_uplc applied_blaster_output_count_accepts_theorem_test blaster_output_count_accepts_theorem_testObligationValidator' \
  'def cabolBlasterPrepFuel : Nat := 10000'
do
  if ! grep -qF -- "$expected" "$output_count_accepts_prepared"; then
    echo -e "${RED}missing output-count-accepts Prepared.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_count_accepts_prepared" >&2
    exit 1
  fi
done

for unexpected in \
  'recursive list walker' \
  'recursive UPLC'
do
  if grep -qF -- "$unexpected" "$output_count_accepts_prepared"; then
    echo -e "${RED}unexpected output-count-accepts Prepared.lean text:${NC} $unexpected" >&2
    sed 's/^/  /' "$output_count_accepts_prepared" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster output-count-accepts theorem fixture generation${NC}"

output_count_predicate_src="test/contracts/blaster_output_count_predicate_accepts_theorem_test.cabol"
output_count_predicate_uplc="$TMPDIR/blaster_output_count_predicate_accepts_theorem_test.uplc"
output_count_predicate_project="$TMPDIR/blaster-output-count-predicate-accepts"
output_count_predicate_spec="$output_count_predicate_project/CabolBlaster/Spec.lean"
output_count_predicate_theorems="$output_count_predicate_project/CabolBlaster/Theorems.lean"
output_count_predicate_manifest="$output_count_predicate_project/manifest.json"

"$CABOL" compile "$output_count_predicate_src" -o "$output_count_predicate_uplc" --blaster "$output_count_predicate_project" >/dev/null

for path in \
  "$output_count_predicate_project/lakefile.lean" \
  "$output_count_predicate_project/lean-toolchain" \
  "$output_count_predicate_project/CabolBlaster.lean" \
  "$output_count_predicate_project/artifacts/blaster_output_count_predicate_accepts_theorem_test.uplc" \
  "$output_count_predicate_project/artifacts/blaster_output_count_predicate_accepts_theorem_test.flat" \
  "$output_count_predicate_project/artifacts/blaster_output_count_predicate_accepts_theorem_test.single-cbor.hex" \
  "$output_count_predicate_spec" \
  "$output_count_predicate_theorems" \
  "$output_count_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster output-count-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem one_pool_output_predicate_implies_accepts' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashCount cabolScriptHash_pool_script ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolBlasterDiagnostic_one_pool_output_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_output_count_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_one_pool_output_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_one_pool_output_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_one_pool_output_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_output_count_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$output_count_predicate_theorems"; then
    echo -e "${RED}missing output-count-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_count_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolOutputsAtScriptHashCount (scriptHash : ScriptHash) : List TxOut -> Integer' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$output_count_predicate_spec"; then
    echo -e "${RED}missing output-count-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_count_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-OUTPUT-COUNT-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_output_count_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["ONE-POOL-OUTPUT-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"sourceLocation": {' \
  '"filename": "test/contracts/blaster_output_count_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH POOL-SCRIPT COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["OUTPUTS AT SCRIPT-HASH POOL-SCRIPT COUNT 1"]' \
  '"theoremDeclarations": [' \
  '"leanName": "one_pool_output_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_one_pool_output_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$output_count_predicate_manifest"; then
    echo -e "${RED}missing output-count-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$output_count_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster output-count-predicate-accepts theorem fixture generation${NC}"

script_hash_count_predicate_src="test/contracts/blaster_script_hash_count_predicate_accepts_theorem_test.cabol"
script_hash_count_predicate_uplc="$TMPDIR/blaster_script_hash_count_predicate_accepts_theorem_test.uplc"
script_hash_count_predicate_project="$TMPDIR/blaster-script-hash-count-predicate-accepts"
script_hash_count_predicate_spec="$script_hash_count_predicate_project/CabolBlaster/Spec.lean"
script_hash_count_predicate_theorems="$script_hash_count_predicate_project/CabolBlaster/Theorems.lean"
script_hash_count_predicate_manifest="$script_hash_count_predicate_project/manifest.json"

"$CABOL" compile "$script_hash_count_predicate_src" -o "$script_hash_count_predicate_uplc" --blaster "$script_hash_count_predicate_project" >/dev/null

for path in \
  "$script_hash_count_predicate_project/lakefile.lean" \
  "$script_hash_count_predicate_project/lean-toolchain" \
  "$script_hash_count_predicate_project/CabolBlaster.lean" \
  "$script_hash_count_predicate_project/artifacts/blaster_script_hash_count_predicate_accepts_theorem_test.uplc" \
  "$script_hash_count_predicate_project/artifacts/blaster_script_hash_count_predicate_accepts_theorem_test.flat" \
  "$script_hash_count_predicate_project/artifacts/blaster_script_hash_count_predicate_accepts_theorem_test.single-cbor.hex" \
  "$script_hash_count_predicate_spec" \
  "$script_hash_count_predicate_theorems" \
  "$script_hash_count_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster script-hash-count-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem output_script_hash_count_predicate_implies_accepts' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashCount cabolScriptHash_pool_script ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'theorem input_script_hash_count_predicate_implies_accepts' \
  'INPUTS AT SCRIPT-HASH POOL-SCRIPT COUNT 2 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashCount cabolScriptHash_pool_script ctx.scriptContextTxInfo.txInfoInputs) (2) ->' \
  'theorem reference_input_script_hash_count_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT COUNT 3 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashCount cabolScriptHash_pool_script ctx.scriptContextTxInfo.txInfoReferenceInputs) (3) ->' \
  'isSuccessful (applied_blaster_script_hash_count_predicate_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$script_hash_count_predicate_theorems"; then
    echo -e "${RED}missing script-hash-count-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_count_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolInputsAtScriptHashCount (scriptHash : ScriptHash) : List TxInInfo -> Integer' \
  'def cabolOutputsAtScriptHashCount (scriptHash : ScriptHash) : List TxOut -> Integer' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$script_hash_count_predicate_spec"; then
    echo -e "${RED}missing script-hash-count-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_count_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-SCRIPT-HASH-COUNT-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_script_hash_count_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["OUTPUT-SCRIPT-HASH-COUNT-PREDICATE-IMPLIES-ACCEPTS", "INPUT-SCRIPT-HASH-COUNT-PREDICATE-IMPLIES-ACCEPTS", "REFERENCE-INPUT-SCRIPT-HASH-COUNT-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_script_hash_count_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH POOL-SCRIPT COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"conclusion": "REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT COUNT 3 THEN SCRIPT ACCEPTS"' \
  '"leanName": "output_script_hash_count_predicate_implies_accepts"' \
  '"leanName": "reference_input_script_hash_count_predicate_implies_accepts"'
do
  if ! grep -qF -- "$expected" "$script_hash_count_predicate_manifest"; then
    echo -e "${RED}missing script-hash-count-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_count_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster script-hash-count-predicate-accepts theorem fixture generation${NC}"

output_datum_field_predicate_src="test/contracts/blaster_output_datum_field_predicate_accepts_theorem_test.cabol"
output_datum_field_predicate_uplc="$TMPDIR/blaster_output_datum_field_predicate_accepts_theorem_test.uplc"
output_datum_field_predicate_project="$TMPDIR/blaster-output-datum-field-predicate-accepts"
output_datum_field_predicate_spec="$output_datum_field_predicate_project/CabolBlaster/Spec.lean"
output_datum_field_predicate_theorems="$output_datum_field_predicate_project/CabolBlaster/Theorems.lean"
output_datum_field_predicate_manifest="$output_datum_field_predicate_project/manifest.json"

"$CABOL" compile "$output_datum_field_predicate_src" -o "$output_datum_field_predicate_uplc" --blaster "$output_datum_field_predicate_project" >/dev/null

for path in \
  "$output_datum_field_predicate_project/lakefile.lean" \
  "$output_datum_field_predicate_project/lean-toolchain" \
  "$output_datum_field_predicate_project/CabolBlaster.lean" \
  "$output_datum_field_predicate_project/artifacts/blaster_output_datum_field_predicate_accepts_theorem_test.uplc" \
  "$output_datum_field_predicate_project/artifacts/blaster_output_datum_field_predicate_accepts_theorem_test.flat" \
  "$output_datum_field_predicate_project/artifacts/blaster_output_datum_field_predicate_accepts_theorem_test.single-cbor.hex" \
  "$output_datum_field_predicate_spec" \
  "$output_datum_field_predicate_theorems" \
  "$output_datum_field_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster output-datum-field-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem pool_owner_datum_field_predicate_implies_accepts' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 EQUAL TO EXPECTED-OWNER OF POOL-REDEEMER COUNT EXPECTED-COUNT OF POOL-REDEEMER THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_pool_script 0 (cabolData_expected_owner_of_pool_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_expected_count_of_pool_redeemer ctx) ->' \
  'cabolBlasterDiagnostic_pool_owner_datum_field_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_output_datum_field_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_pool_owner_datum_field_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_pool_owner_datum_field_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_pool_owner_datum_field_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_output_datum_field_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$output_datum_field_predicate_theorems"; then
    echo -e "${RED}missing output-datum-field-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_datum_field_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolData_expected_owner_of_pool_redeemer (ctx : ScriptContext) : Data :=' \
  'match cabolRedeemerPathField [0] ctx with' \
  'def cabolInteger_expected_count_of_pool_redeemer (ctx : ScriptContext) : Integer :=' \
  'match cabolRedeemerIntegerPathField [1] ctx with' \
  'def cabolOutputInlineDatumFieldEquals (idx : Nat) (expected : Data) (output : TxOut) : Bool :=' \
  '| .OutputDatum (Data.Constr _ fields) =>' \
  'def cabolOutputsAtScriptHashDatumFieldEqualsCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$output_datum_field_predicate_spec"; then
    echo -e "${RED}missing output-datum-field-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_datum_field_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-OUTPUT-DATUM-FIELD-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_output_datum_field_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["POOL-OWNER-DATUM-FIELD-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_output_datum_field_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 EQUAL TO EXPECTED-OWNER OF POOL-REDEEMER COUNT EXPECTED-COUNT OF POOL-REDEEMER THEN SCRIPT ACCEPTS"' \
  '"predicates": ["OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 EQUAL TO EXPECTED-OWNER OF POOL-REDEEMER COUNT EXPECTED-COUNT OF POOL-REDEEMER"]' \
  '"theoremDeclarations": [' \
  '"leanName": "pool_owner_datum_field_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_pool_owner_datum_field_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$output_datum_field_predicate_manifest"; then
    echo -e "${RED}missing output-datum-field-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$output_datum_field_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster output-datum-field-predicate-accepts theorem fixture generation${NC}"

script_hash_datum_field_predicate_src="test/contracts/blaster_script_hash_datum_field_predicate_accepts_theorem_test.cabol"
script_hash_datum_field_predicate_uplc="$TMPDIR/blaster_script_hash_datum_field_predicate_accepts_theorem_test.uplc"
script_hash_datum_field_predicate_project="$TMPDIR/blaster-script-hash-datum-field-predicate-accepts"
script_hash_datum_field_predicate_spec="$script_hash_datum_field_predicate_project/CabolBlaster/Spec.lean"
script_hash_datum_field_predicate_theorems="$script_hash_datum_field_predicate_project/CabolBlaster/Theorems.lean"
script_hash_datum_field_predicate_manifest="$script_hash_datum_field_predicate_project/manifest.json"

"$CABOL" compile "$script_hash_datum_field_predicate_src" -o "$script_hash_datum_field_predicate_uplc" --blaster "$script_hash_datum_field_predicate_project" >/dev/null

for path in \
  "$script_hash_datum_field_predicate_project/lakefile.lean" \
  "$script_hash_datum_field_predicate_project/lean-toolchain" \
  "$script_hash_datum_field_predicate_project/CabolBlaster.lean" \
  "$script_hash_datum_field_predicate_project/artifacts/blaster_script_hash_datum_field_predicate_accepts_theorem_test.uplc" \
  "$script_hash_datum_field_predicate_project/artifacts/blaster_script_hash_datum_field_predicate_accepts_theorem_test.flat" \
  "$script_hash_datum_field_predicate_project/artifacts/blaster_script_hash_datum_field_predicate_accepts_theorem_test.single-cbor.hex" \
  "$script_hash_datum_field_predicate_spec" \
  "$script_hash_datum_field_predicate_theorems" \
  "$script_hash_datum_field_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster script-hash-datum-field-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem output_script_hash_datum_field_predicate_implies_accepts' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 EQUAL TO EXPECTED-OWNER COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_pool_script 0 (cabolData_expected_owner ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'theorem output_script_hash_datum_field_tag_predicate_implies_accepts' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 CONSTR-TAG IS 0 COUNT 2 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldConstrTagCount cabolScriptHash_pool_script 0 (0) ctx.scriptContextTxInfo.txInfoOutputs) (2) ->' \
  'theorem input_script_hash_datum_field_predicate_implies_accepts' \
  'INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 EQUAL TO EXPECTED-OWNER COUNT 3 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_pool_script 0 (cabolData_expected_owner ctx) ctx.scriptContextTxInfo.txInfoInputs) (3) ->' \
  'theorem input_script_hash_datum_field_tag_predicate_implies_accepts' \
  'INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 CONSTR-TAG IS 0 COUNT 4 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldConstrTagCount cabolScriptHash_pool_script 0 (0) ctx.scriptContextTxInfo.txInfoInputs) (4) ->' \
  'theorem reference_input_script_hash_datum_field_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 EQUAL TO EXPECTED-OWNER COUNT 5 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_pool_script 0 (cabolData_expected_owner ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (5) ->' \
  'theorem reference_input_script_hash_datum_field_tag_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 CONSTR-TAG IS 0 COUNT 6 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldConstrTagCount cabolScriptHash_pool_script 0 (0) ctx.scriptContextTxInfo.txInfoReferenceInputs) (6) ->' \
  'isSuccessful (applied_blaster_script_hash_datum_field_predicate_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$script_hash_datum_field_predicate_theorems"; then
    echo -e "${RED}missing script-hash-datum-field-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_datum_field_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolData_expected_owner (ctx : ScriptContext) : Data :=' \
  'Data.B "owner"' \
  'def cabolOutputInlineDatumFieldEquals (idx : Nat) (expected : Data) (output : TxOut) : Bool :=' \
  'def cabolOutputsAtScriptHashDatumFieldEqualsCount' \
  'def cabolOutputsAtScriptHashDatumFieldConstrTagCount' \
  'def cabolInputsAtScriptHashDatumFieldEqualsCount' \
  'def cabolInputsAtScriptHashDatumFieldConstrTagCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$script_hash_datum_field_predicate_spec"; then
    echo -e "${RED}missing script-hash-datum-field-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_datum_field_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-SCRIPT-HASH-DATUM-FIELD-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_script_hash_datum_field_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["OUTPUT-SCRIPT-HASH-DATUM-FIELD-PREDICATE-IMPLIES-ACCEPTS", "OUTPUT-SCRIPT-HASH-DATUM-FIELD-TAG-PREDICATE-IMPLIES-ACCEPTS", "INPUT-SCRIPT-HASH-DATUM-FIELD-PREDICATE-IMPLIES-ACCEPTS", "INPUT-SCRIPT-HASH-DATUM-FIELD-TAG-PREDICATE-IMPLIES-ACCEPTS", "REFERENCE-INPUT-SCRIPT-HASH-DATUM-FIELD-PREDICATE-IMPLIES-ACCEPTS", "REFERENCE-INPUT-SCRIPT-HASH-DATUM-FIELD-TAG-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_script_hash_datum_field_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 EQUAL TO EXPECTED-OWNER COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"conclusion": "REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 CONSTR-TAG IS 0 COUNT 6 THEN SCRIPT ACCEPTS"' \
  '"leanName": "output_script_hash_datum_field_predicate_implies_accepts"' \
  '"leanName": "reference_input_script_hash_datum_field_tag_predicate_implies_accepts"'
do
  if ! grep -qF -- "$expected" "$script_hash_datum_field_predicate_manifest"; then
    echo -e "${RED}missing script-hash-datum-field-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_datum_field_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster script-hash-datum-field-predicate-accepts theorem fixture generation${NC}"

script_hash_datum_field_compare_predicate_src="test/contracts/blaster_script_hash_datum_field_compare_predicate_accepts_theorem_test.cabol"
script_hash_datum_field_compare_predicate_uplc="$TMPDIR/blaster_script_hash_datum_field_compare_predicate_accepts_theorem_test.uplc"
script_hash_datum_field_compare_predicate_project="$TMPDIR/blaster-script-hash-datum-field-compare-predicate-accepts"
script_hash_datum_field_compare_predicate_spec="$script_hash_datum_field_compare_predicate_project/CabolBlaster/Spec.lean"
script_hash_datum_field_compare_predicate_theorems="$script_hash_datum_field_compare_predicate_project/CabolBlaster/Theorems.lean"
script_hash_datum_field_compare_predicate_manifest="$script_hash_datum_field_compare_predicate_project/manifest.json"

"$CABOL" compile "$script_hash_datum_field_compare_predicate_src" -o "$script_hash_datum_field_compare_predicate_uplc" --blaster "$script_hash_datum_field_compare_predicate_project" >/dev/null

for path in \
  "$script_hash_datum_field_compare_predicate_project/lakefile.lean" \
  "$script_hash_datum_field_compare_predicate_project/lean-toolchain" \
  "$script_hash_datum_field_compare_predicate_project/CabolBlaster.lean" \
  "$script_hash_datum_field_compare_predicate_project/artifacts/blaster_script_hash_datum_field_compare_predicate_accepts_theorem_test.uplc" \
  "$script_hash_datum_field_compare_predicate_project/artifacts/blaster_script_hash_datum_field_compare_predicate_accepts_theorem_test.flat" \
  "$script_hash_datum_field_compare_predicate_project/artifacts/blaster_script_hash_datum_field_compare_predicate_accepts_theorem_test.single-cbor.hex" \
  "$script_hash_datum_field_compare_predicate_spec" \
  "$script_hash_datum_field_compare_predicate_theorems" \
  "$script_hash_datum_field_compare_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster script-hash-datum-field-compare-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem output_script_hash_datum_field_less_predicate_implies_accepts' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 IS LESS THAN 10 COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldIntegerCompareCount cabolScriptHash_pool_script 0 CabolIntegerComparison.lessThan (10) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'theorem output_script_hash_datum_field_not_greater_predicate_implies_accepts' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 IS NOT GREATER THAN 20 COUNT 2 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldIntegerCompareCount cabolScriptHash_pool_script 0 CabolIntegerComparison.notGreaterThan (20) ctx.scriptContextTxInfo.txInfoOutputs) (2) ->' \
  'theorem input_script_hash_datum_field_greater_predicate_implies_accepts' \
  'INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 IS GREATER THAN 30 COUNT 3 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldIntegerCompareCount cabolScriptHash_pool_script 0 CabolIntegerComparison.greaterThan (30) ctx.scriptContextTxInfo.txInfoInputs) (3) ->' \
  'theorem input_script_hash_datum_field_not_less_predicate_implies_accepts' \
  'INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 IS NOT LESS THAN 40 COUNT 4 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldIntegerCompareCount cabolScriptHash_pool_script 0 CabolIntegerComparison.notLessThan (40) ctx.scriptContextTxInfo.txInfoInputs) (4) ->' \
  'theorem reference_input_script_hash_datum_field_less_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 IS LESS THAN 50 COUNT 5 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldIntegerCompareCount cabolScriptHash_pool_script 0 CabolIntegerComparison.lessThan (50) ctx.scriptContextTxInfo.txInfoReferenceInputs) (5) ->' \
  'theorem reference_input_script_hash_datum_field_not_greater_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 IS NOT GREATER THAN 60 COUNT 6 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldIntegerCompareCount cabolScriptHash_pool_script 0 CabolIntegerComparison.notGreaterThan (60) ctx.scriptContextTxInfo.txInfoReferenceInputs) (6) ->' \
  'isSuccessful (applied_blaster_script_hash_datum_field_compare_predicate_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$script_hash_datum_field_compare_predicate_theorems"; then
    echo -e "${RED}missing script-hash-datum-field-compare-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_datum_field_compare_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'inductive CabolIntegerComparison where' \
  'def cabolOutputInlineDatumFieldIntegerCompare' \
  'def cabolOutputsAtScriptHashDatumFieldIntegerCompareCount' \
  'def cabolInputsAtScriptHashDatumFieldIntegerCompareCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$script_hash_datum_field_compare_predicate_spec"; then
    echo -e "${RED}missing script-hash-datum-field-compare-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_datum_field_compare_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-SCRIPT-HASH-DATUM-FIELD-COMPARE-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_script_hash_datum_field_compare_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["OUTPUT-SCRIPT-HASH-DATUM-FIELD-LESS-PREDICATE-IMPLIES-ACCEPTS", "OUTPUT-SCRIPT-HASH-DATUM-FIELD-NOT-GREATER-PREDICATE-IMPLIES-ACCEPTS", "INPUT-SCRIPT-HASH-DATUM-FIELD-GREATER-PREDICATE-IMPLIES-ACCEPTS", "INPUT-SCRIPT-HASH-DATUM-FIELD-NOT-LESS-PREDICATE-IMPLIES-ACCEPTS", "REFERENCE-INPUT-SCRIPT-HASH-DATUM-FIELD-LESS-PREDICATE-IMPLIES-ACCEPTS", "REFERENCE-INPUT-SCRIPT-HASH-DATUM-FIELD-NOT-GREATER-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_script_hash_datum_field_compare_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 IS LESS THAN 10 COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"conclusion": "REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-FIELD 0 IS NOT GREATER THAN 60 COUNT 6 THEN SCRIPT ACCEPTS"' \
  '"leanName": "output_script_hash_datum_field_less_predicate_implies_accepts"' \
  '"leanName": "reference_input_script_hash_datum_field_not_greater_predicate_implies_accepts"'
do
  if ! grep -qF -- "$expected" "$script_hash_datum_field_compare_predicate_manifest"; then
    echo -e "${RED}missing script-hash-datum-field-compare-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_datum_field_compare_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster script-hash-datum-field-compare-predicate-accepts theorem fixture generation${NC}"

output_datum_from_predicate_src="test/contracts/blaster_output_datum_from_predicate_accepts_theorem_test.cabol"
output_datum_from_predicate_uplc="$TMPDIR/blaster_output_datum_from_predicate_accepts_theorem_test.uplc"
output_datum_from_predicate_project="$TMPDIR/blaster-output-datum-from-predicate-accepts"
output_datum_from_predicate_spec="$output_datum_from_predicate_project/CabolBlaster/Spec.lean"
output_datum_from_predicate_theorems="$output_datum_from_predicate_project/CabolBlaster/Theorems.lean"
output_datum_from_predicate_manifest="$output_datum_from_predicate_project/manifest.json"

"$CABOL" compile "$output_datum_from_predicate_src" -o "$output_datum_from_predicate_uplc" --blaster "$output_datum_from_predicate_project" >/dev/null

for path in \
  "$output_datum_from_predicate_project/lakefile.lean" \
  "$output_datum_from_predicate_project/lean-toolchain" \
  "$output_datum_from_predicate_project/CabolBlaster.lean" \
  "$output_datum_from_predicate_project/artifacts/blaster_output_datum_from_predicate_accepts_theorem_test.uplc" \
  "$output_datum_from_predicate_project/artifacts/blaster_output_datum_from_predicate_accepts_theorem_test.flat" \
  "$output_datum_from_predicate_project/artifacts/blaster_output_datum_from_predicate_accepts_theorem_test.single-cbor.hex" \
  "$output_datum_from_predicate_spec" \
  "$output_datum_from_predicate_theorems" \
  "$output_datum_from_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster output-datum-from-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem pool_datum_from_predicate_implies_accepts' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM FROM POOL-DATUM REPLACING RESERVE-A BY NEXT-RESERVE-A OF POOL-REDEEMER COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumEqualsCount cabolScriptHash_pool_script (Data.Constr 0 [cabolData_next_reserve_a_of_pool_redeemer ctx' \
  'match cabolDatumBytesPathField [1] ctx with' \
  'match cabolDatumPathField [2] ctx with' \
  'cabolBlasterDiagnostic_pool_datum_from_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_output_datum_from_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_pool_datum_from_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_pool_datum_from_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_pool_datum_from_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_output_datum_from_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$output_datum_from_predicate_theorems"; then
    echo -e "${RED}missing output-datum-from-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_datum_from_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolData_next_reserve_a_of_pool_redeemer (ctx : ScriptContext) : Data :=' \
  'match cabolRedeemerPathField [0] ctx with' \
  'def cabolDatumBytesPathField (path : List Nat) (ctx : ScriptContext) : Option PubKeyHash :=' \
  'def cabolDatumPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  'def cabolOutputInlineDatumEquals (expected : Data) (output : TxOut) : Bool :=' \
  'def cabolOutputsAtScriptHashDatumEqualsCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$output_datum_from_predicate_spec"; then
    echo -e "${RED}missing output-datum-from-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_datum_from_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-OUTPUT-DATUM-FROM-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_output_datum_from_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["POOL-DATUM-FROM-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_output_datum_from_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM FROM POOL-DATUM REPLACING RESERVE-A BY NEXT-RESERVE-A OF POOL-REDEEMER COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM FROM POOL-DATUM REPLACING RESERVE-A BY NEXT-RESERVE-A OF POOL-REDEEMER COUNT 1"]' \
  '"theoremDeclarations": [' \
  '"leanName": "pool_datum_from_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_pool_datum_from_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$output_datum_from_predicate_manifest"; then
    echo -e "${RED}missing output-datum-from-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$output_datum_from_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster output-datum-from-predicate-accepts theorem fixture generation${NC}"

script_hash_datum_from_predicate_src="test/contracts/blaster_script_hash_datum_from_predicate_accepts_theorem_test.cabol"
script_hash_datum_from_predicate_uplc="$TMPDIR/blaster_script_hash_datum_from_predicate_accepts_theorem_test.uplc"
script_hash_datum_from_predicate_project="$TMPDIR/blaster-script-hash-datum-from-predicate-accepts"
script_hash_datum_from_predicate_spec="$script_hash_datum_from_predicate_project/CabolBlaster/Spec.lean"
script_hash_datum_from_predicate_theorems="$script_hash_datum_from_predicate_project/CabolBlaster/Theorems.lean"
script_hash_datum_from_predicate_manifest="$script_hash_datum_from_predicate_project/manifest.json"

"$CABOL" compile "$script_hash_datum_from_predicate_src" -o "$script_hash_datum_from_predicate_uplc" --blaster "$script_hash_datum_from_predicate_project" >/dev/null

for path in \
  "$script_hash_datum_from_predicate_project/lakefile.lean" \
  "$script_hash_datum_from_predicate_project/lean-toolchain" \
  "$script_hash_datum_from_predicate_project/CabolBlaster.lean" \
  "$script_hash_datum_from_predicate_project/artifacts/blaster_script_hash_datum_from_predicate_accepts_theorem_test.uplc" \
  "$script_hash_datum_from_predicate_project/artifacts/blaster_script_hash_datum_from_predicate_accepts_theorem_test.flat" \
  "$script_hash_datum_from_predicate_project/artifacts/blaster_script_hash_datum_from_predicate_accepts_theorem_test.single-cbor.hex" \
  "$script_hash_datum_from_predicate_spec" \
  "$script_hash_datum_from_predicate_theorems" \
  "$script_hash_datum_from_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster script-hash-datum-from-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem output_script_hash_datum_from_predicate_implies_accepts' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM FROM POOL-DATUM REPLACING RESERVE-A BY NEXT-RESERVE-A OF POOL-REDEEMER COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumEqualsCount cabolScriptHash_pool_script (Data.Constr 0 [cabolData_next_reserve_a_of_pool_redeemer ctx' \
  'ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'theorem input_script_hash_datum_from_predicate_implies_accepts' \
  'INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM FROM POOL-DATUM REPLACING RESERVE-A BY NEXT-RESERVE-A OF POOL-REDEEMER COUNT 2 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumEqualsCount cabolScriptHash_pool_script (Data.Constr 0 [cabolData_next_reserve_a_of_pool_redeemer ctx' \
  'ctx.scriptContextTxInfo.txInfoInputs) (2) ->' \
  'theorem reference_input_script_hash_datum_from_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM FROM POOL-DATUM REPLACING RESERVE-A BY NEXT-RESERVE-A OF POOL-REDEEMER COUNT 3 THEN SCRIPT ACCEPTS' \
  'ctx.scriptContextTxInfo.txInfoReferenceInputs) (3) ->' \
  'isSuccessful (applied_blaster_script_hash_datum_from_predicate_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$script_hash_datum_from_predicate_theorems"; then
    echo -e "${RED}missing script-hash-datum-from-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_datum_from_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolData_next_reserve_a_of_pool_redeemer (ctx : ScriptContext) : Data :=' \
  'match cabolRedeemerPathField [0] ctx with' \
  'def cabolOutputInlineDatumEquals (expected : Data) (output : TxOut) : Bool :=' \
  'def cabolOutputsAtScriptHashDatumEqualsCount' \
  'def cabolInputsAtScriptHashDatumEqualsCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$script_hash_datum_from_predicate_spec"; then
    echo -e "${RED}missing script-hash-datum-from-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_datum_from_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-SCRIPT-HASH-DATUM-FROM-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_script_hash_datum_from_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["OUTPUT-SCRIPT-HASH-DATUM-FROM-PREDICATE-IMPLIES-ACCEPTS", "INPUT-SCRIPT-HASH-DATUM-FROM-PREDICATE-IMPLIES-ACCEPTS", "REFERENCE-INPUT-SCRIPT-HASH-DATUM-FROM-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_script_hash_datum_from_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM FROM POOL-DATUM REPLACING RESERVE-A BY NEXT-RESERVE-A OF POOL-REDEEMER COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"conclusion": "REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM FROM POOL-DATUM REPLACING RESERVE-A BY NEXT-RESERVE-A OF POOL-REDEEMER COUNT 3 THEN SCRIPT ACCEPTS"' \
  '"leanName": "output_script_hash_datum_from_predicate_implies_accepts"' \
  '"leanName": "reference_input_script_hash_datum_from_predicate_implies_accepts"'
do
  if ! grep -qF -- "$expected" "$script_hash_datum_from_predicate_manifest"; then
    echo -e "${RED}missing script-hash-datum-from-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_datum_from_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster script-hash-datum-from-predicate-accepts theorem fixture generation${NC}"

output_datum_hash_predicate_src="test/contracts/blaster_output_datum_hash_predicate_accepts_theorem_test.cabol"
output_datum_hash_predicate_uplc="$TMPDIR/blaster_output_datum_hash_predicate_accepts_theorem_test.uplc"
output_datum_hash_predicate_project="$TMPDIR/blaster-output-datum-hash-predicate-accepts"
output_datum_hash_predicate_spec="$output_datum_hash_predicate_project/CabolBlaster/Spec.lean"
output_datum_hash_predicate_theorems="$output_datum_hash_predicate_project/CabolBlaster/Theorems.lean"
output_datum_hash_predicate_manifest="$output_datum_hash_predicate_project/manifest.json"

"$CABOL" compile "$output_datum_hash_predicate_src" -o "$output_datum_hash_predicate_uplc" --blaster "$output_datum_hash_predicate_project" >/dev/null

for path in \
  "$output_datum_hash_predicate_project/lakefile.lean" \
  "$output_datum_hash_predicate_project/lean-toolchain" \
  "$output_datum_hash_predicate_project/CabolBlaster.lean" \
  "$output_datum_hash_predicate_project/artifacts/blaster_output_datum_hash_predicate_accepts_theorem_test.uplc" \
  "$output_datum_hash_predicate_project/artifacts/blaster_output_datum_hash_predicate_accepts_theorem_test.flat" \
  "$output_datum_hash_predicate_project/artifacts/blaster_output_datum_hash_predicate_accepts_theorem_test.single-cbor.hex" \
  "$output_datum_hash_predicate_spec" \
  "$output_datum_hash_predicate_theorems" \
  "$output_datum_hash_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster output-datum-hash-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem pool_datum_hash_predicate_implies_accepts' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-HASH EXPECTED-DATUM-HASH COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumHashCount cabolScriptHash_pool_script (cabolDatumHash_expected_datum_hash) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolBlasterDiagnostic_pool_datum_hash_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_output_datum_hash_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_pool_datum_hash_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_pool_datum_hash_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_pool_datum_hash_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_output_datum_hash_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$output_datum_hash_predicate_theorems"; then
    echo -e "${RED}missing output-datum-hash-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_datum_hash_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolDatumHash_expected_datum_hash : DatumHash :=' \
  '{ data := String.mk [Char.ofUInt8' \
  'def cabolOutputDatumHashIs (expected : DatumHash) (output : TxOut) : Bool :=' \
  '| .OutputDatumHash actual => actual = expected' \
  'def cabolOutputsAtScriptHashDatumHashCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$output_datum_hash_predicate_spec"; then
    echo -e "${RED}missing output-datum-hash-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_datum_hash_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-OUTPUT-DATUM-HASH-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_output_datum_hash_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["POOL-DATUM-HASH-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_output_datum_hash_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-HASH EXPECTED-DATUM-HASH COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-HASH EXPECTED-DATUM-HASH COUNT 1"]' \
  '"theoremDeclarations": [' \
  '"leanName": "pool_datum_hash_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_pool_datum_hash_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$output_datum_hash_predicate_manifest"; then
    echo -e "${RED}missing output-datum-hash-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$output_datum_hash_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster output-datum-hash-predicate-accepts theorem fixture generation${NC}"

script_hash_datum_hash_predicate_src="test/contracts/blaster_script_hash_datum_hash_predicate_accepts_theorem_test.cabol"
script_hash_datum_hash_predicate_uplc="$TMPDIR/blaster_script_hash_datum_hash_predicate_accepts_theorem_test.uplc"
script_hash_datum_hash_predicate_project="$TMPDIR/blaster-script-hash-datum-hash-predicate-accepts"
script_hash_datum_hash_predicate_spec="$script_hash_datum_hash_predicate_project/CabolBlaster/Spec.lean"
script_hash_datum_hash_predicate_theorems="$script_hash_datum_hash_predicate_project/CabolBlaster/Theorems.lean"
script_hash_datum_hash_predicate_manifest="$script_hash_datum_hash_predicate_project/manifest.json"

"$CABOL" compile "$script_hash_datum_hash_predicate_src" -o "$script_hash_datum_hash_predicate_uplc" --blaster "$script_hash_datum_hash_predicate_project" >/dev/null

for path in \
  "$script_hash_datum_hash_predicate_project/lakefile.lean" \
  "$script_hash_datum_hash_predicate_project/lean-toolchain" \
  "$script_hash_datum_hash_predicate_project/CabolBlaster.lean" \
  "$script_hash_datum_hash_predicate_project/artifacts/blaster_script_hash_datum_hash_predicate_accepts_theorem_test.uplc" \
  "$script_hash_datum_hash_predicate_project/artifacts/blaster_script_hash_datum_hash_predicate_accepts_theorem_test.flat" \
  "$script_hash_datum_hash_predicate_project/artifacts/blaster_script_hash_datum_hash_predicate_accepts_theorem_test.single-cbor.hex" \
  "$script_hash_datum_hash_predicate_spec" \
  "$script_hash_datum_hash_predicate_theorems" \
  "$script_hash_datum_hash_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster script-hash-datum-hash-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem output_script_hash_datum_hash_predicate_implies_accepts' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-HASH EXPECTED-DATUM-HASH COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumHashCount cabolScriptHash_pool_script (cabolDatumHash_expected_datum_hash) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'theorem input_script_hash_datum_hash_predicate_implies_accepts' \
  'INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-HASH EXPECTED-DATUM-HASH COUNT 2 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumHashCount cabolScriptHash_pool_script (cabolDatumHash_expected_datum_hash) ctx.scriptContextTxInfo.txInfoInputs) (2) ->' \
  'theorem reference_input_script_hash_datum_hash_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-HASH EXPECTED-DATUM-HASH COUNT 3 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumHashCount cabolScriptHash_pool_script (cabolDatumHash_expected_datum_hash) ctx.scriptContextTxInfo.txInfoReferenceInputs) (3) ->' \
  'isSuccessful (applied_blaster_script_hash_datum_hash_predicate_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$script_hash_datum_hash_predicate_theorems"; then
    echo -e "${RED}missing script-hash-datum-hash-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_datum_hash_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolDatumHash_expected_datum_hash : DatumHash :=' \
  '{ data := String.mk [Char.ofUInt8' \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolOutputDatumHashIs (expected : DatumHash) (output : TxOut) : Bool :=' \
  'def cabolOutputsAtScriptHashDatumHashCount' \
  'def cabolInputsAtScriptHashDatumHashCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$script_hash_datum_hash_predicate_spec"; then
    echo -e "${RED}missing script-hash-datum-hash-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_datum_hash_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-SCRIPT-HASH-DATUM-HASH-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_script_hash_datum_hash_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["OUTPUT-SCRIPT-HASH-DATUM-HASH-PREDICATE-IMPLIES-ACCEPTS", "INPUT-SCRIPT-HASH-DATUM-HASH-PREDICATE-IMPLIES-ACCEPTS", "REFERENCE-INPUT-SCRIPT-HASH-DATUM-HASH-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_script_hash_datum_hash_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-HASH EXPECTED-DATUM-HASH COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"conclusion": "REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-HASH EXPECTED-DATUM-HASH COUNT 3 THEN SCRIPT ACCEPTS"' \
  '"leanName": "output_script_hash_datum_hash_predicate_implies_accepts"' \
  '"leanName": "reference_input_script_hash_datum_hash_predicate_implies_accepts"'
do
  if ! grep -qF -- "$expected" "$script_hash_datum_hash_predicate_manifest"; then
    echo -e "${RED}missing script-hash-datum-hash-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_datum_hash_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster script-hash-datum-hash-predicate-accepts theorem fixture generation${NC}"

function_datum_hash_src="test/contracts/blaster_function_datum_hash_theorem_test.cabol"
function_datum_hash_uplc="$TMPDIR/blaster_function_datum_hash_theorem_test.uplc"
function_datum_hash_project="$TMPDIR/blaster-function-datum-hash"
function_datum_hash_spec="$function_datum_hash_project/CabolBlaster/Spec.lean"
function_datum_hash_theorems="$function_datum_hash_project/CabolBlaster/Theorems.lean"
function_datum_hash_manifest="$function_datum_hash_project/manifest.json"

"$CABOL" compile "$function_datum_hash_src" -o "$function_datum_hash_uplc" --blaster "$function_datum_hash_project" >/dev/null

for path in \
  "$function_datum_hash_project/lakefile.lean" \
  "$function_datum_hash_project/lean-toolchain" \
  "$function_datum_hash_project/CabolBlaster.lean" \
  "$function_datum_hash_project/artifacts/blaster_function_datum_hash_theorem_test.uplc" \
  "$function_datum_hash_project/artifacts/blaster_function_datum_hash_theorem_test.flat" \
  "$function_datum_hash_project/artifacts/blaster_function_datum_hash_theorem_test.single-cbor.hex" \
  "$function_datum_hash_spec" \
  "$function_datum_hash_theorems" \
  "$function_datum_hash_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster function-datum-hash artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolSerialiseData (d : Data) : CurrencySymbol :=' \
  'def cabolData_beneficiary_pkh (ctx : ScriptContext) : Data :=' \
  'def cabolBytes_function_serialise_data_beneficiary_pkh_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'cabolSerialiseData (cabolData_beneficiary_pkh ctx)' \
  'def cabolDatumHash_function_blake2b_256_function_serialise_data_beneficiary_pkh__ (ctx : ScriptContext) : DatumHash :=' \
  'blake2b_256 (cabolBytes_function_serialise_data_beneficiary_pkh_ ctx)'
do
  if ! grep -qF -- "$expected" "$function_datum_hash_spec"; then
    echo -e "${RED}missing function-datum-hash Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$function_datum_hash_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem function_datum_hash_predicate_implies_accepts' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-HASH FUNCTION BLAKE2B-256(FUNCTION SERIALISE-DATA(BENEFICIARY-PKH)) COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumHashCount cabolScriptHash_pool_script (cabolDatumHash_function_blake2b_256_function_serialise_data_beneficiary_pkh__ ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->'
do
  if ! grep -qF -- "$expected" "$function_datum_hash_theorems"; then
    echo -e "${RED}missing function-datum-hash Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$function_datum_hash_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-FUNCTION-DATUM-HASH-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_function_datum_hash_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_function_datum_hash_theorem_test.cabol"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-HASH FUNCTION BLAKE2B-256(FUNCTION SERIALISE-DATA(BENEFICIARY-PKH)) COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"leanName": "function_datum_hash_predicate_implies_accepts"'
do
  if ! grep -qF -- "$expected" "$function_datum_hash_manifest"; then
    echo -e "${RED}missing function-datum-hash manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$function_datum_hash_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster function-datum-hash theorem fixture generation${NC}"

function_token_name_src="test/contracts/blaster_function_token_name_theorem_test.cabol"
function_token_name_uplc="$TMPDIR/blaster_function_token_name_theorem_test.uplc"
function_token_name_project="$TMPDIR/blaster-function-token-name"
function_token_name_spec="$function_token_name_project/CabolBlaster/Spec.lean"
function_token_name_theorems="$function_token_name_project/CabolBlaster/Theorems.lean"
function_token_name_manifest="$function_token_name_project/manifest.json"

"$CABOL" compile "$function_token_name_src" -o "$function_token_name_uplc" --blaster "$function_token_name_project" >/dev/null

for path in \
  "$function_token_name_project/lakefile.lean" \
  "$function_token_name_project/lean-toolchain" \
  "$function_token_name_project/CabolBlaster.lean" \
  "$function_token_name_project/artifacts/blaster_function_token_name_theorem_test.uplc" \
  "$function_token_name_project/artifacts/blaster_function_token_name_theorem_test.flat" \
  "$function_token_name_project/artifacts/blaster_function_token_name_theorem_test.single-cbor.hex" \
  "$function_token_name_spec" \
  "$function_token_name_theorems" \
  "$function_token_name_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster function-token-name artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolTokenName_function_blake2b_224_beneficiary_pkh_ (ctx : ScriptContext) : TokenName :=' \
  'blake2b_224 (cabolBytes_beneficiary_pkh ctx)' \
  'def cabolBytes_beneficiary_pkh (ctx : ScriptContext) : CurrencySymbol :='
do
  if ! grep -qF -- "$expected" "$function_token_name_spec"; then
    echo -e "${RED}missing function-token-name Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$function_token_name_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem function_token_name_predicate_implies_accepts' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET "abcd" FUNCTION BLAKE2B-224(BENEFICIARY-PKH) COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashAssetCount cabolScriptHash_pool_script ("abcd") (cabolTokenName_function_blake2b_224_beneficiary_pkh_ ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->'
do
  if ! grep -qF -- "$expected" "$function_token_name_theorems"; then
    echo -e "${RED}missing function-token-name Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$function_token_name_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-FUNCTION-TOKEN-NAME-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_function_token_name_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_function_token_name_theorem_test.cabol"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET \"abcd\" FUNCTION BLAKE2B-224(BENEFICIARY-PKH) COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"leanName": "function_token_name_predicate_implies_accepts"'
do
  if ! grep -qF -- "$expected" "$function_token_name_manifest"; then
    echo -e "${RED}missing function-token-name manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$function_token_name_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster function-token-name theorem fixture generation${NC}"

function_pubkey_hash_src="test/contracts/blaster_function_pubkey_hash_theorem_test.cabol"
function_pubkey_hash_uplc="$TMPDIR/blaster_function_pubkey_hash_theorem_test.uplc"
function_pubkey_hash_project="$TMPDIR/blaster-function-pubkey-hash"
function_pubkey_hash_spec="$function_pubkey_hash_project/CabolBlaster/Spec.lean"
function_pubkey_hash_theorems="$function_pubkey_hash_project/CabolBlaster/Theorems.lean"
function_pubkey_hash_manifest="$function_pubkey_hash_project/manifest.json"

"$CABOL" compile "$function_pubkey_hash_src" -o "$function_pubkey_hash_uplc" --blaster "$function_pubkey_hash_project" >/dev/null

for path in \
  "$function_pubkey_hash_project/lakefile.lean" \
  "$function_pubkey_hash_project/lean-toolchain" \
  "$function_pubkey_hash_project/CabolBlaster.lean" \
  "$function_pubkey_hash_project/artifacts/blaster_function_pubkey_hash_theorem_test.uplc" \
  "$function_pubkey_hash_project/artifacts/blaster_function_pubkey_hash_theorem_test.flat" \
  "$function_pubkey_hash_project/artifacts/blaster_function_pubkey_hash_theorem_test.single-cbor.hex" \
  "$function_pubkey_hash_spec" \
  "$function_pubkey_hash_theorems" \
  "$function_pubkey_hash_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster function-pubkey-hash artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolPubKeyHash_function_keccak_256_beneficiary_pkh_ (ctx : ScriptContext) : PubKeyHash :=' \
  'keccak_256 (cabolBytes_beneficiary_pkh ctx)' \
  'def cabolBytes_beneficiary_pkh (ctx : ScriptContext) : CurrencySymbol :='
do
  if ! grep -qF -- "$expected" "$function_pubkey_hash_spec"; then
    echo -e "${RED}missing function-pubkey-hash Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$function_pubkey_hash_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem function_pubkey_hash_predicate_implies_accepts' \
  'TRANSACTION SIGNED BY FUNCTION KECCAK-256(BENEFICIARY-PKH) THEN SCRIPT ACCEPTS' \
  'cabolTxSignedBy (cabolPubKeyHash_function_keccak_256_beneficiary_pkh_ ctx) ctx ->'
do
  if ! grep -qF -- "$expected" "$function_pubkey_hash_theorems"; then
    echo -e "${RED}missing function-pubkey-hash Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$function_pubkey_hash_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-FUNCTION-PUBKEY-HASH-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_function_pubkey_hash_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_function_pubkey_hash_theorem_test.cabol"' \
  '"conclusion": "TRANSACTION SIGNED BY FUNCTION KECCAK-256(BENEFICIARY-PKH) THEN SCRIPT ACCEPTS"' \
  '"leanName": "function_pubkey_hash_predicate_implies_accepts"'
do
  if ! grep -qF -- "$expected" "$function_pubkey_hash_manifest"; then
    echo -e "${RED}missing function-pubkey-hash manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$function_pubkey_hash_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster function-pubkey-hash theorem fixture generation${NC}"

function_integer_src="test/contracts/blaster_function_integer_theorem_test.cabol"
function_integer_uplc="$TMPDIR/blaster_function_integer_theorem_test.uplc"
function_integer_project="$TMPDIR/blaster-function-integer"
function_integer_spec="$function_integer_project/CabolBlaster/Spec.lean"
function_integer_theorems="$function_integer_project/CabolBlaster/Theorems.lean"
function_integer_manifest="$function_integer_project/manifest.json"

"$CABOL" compile "$function_integer_src" -o "$function_integer_uplc" --blaster "$function_integer_project" >/dev/null

for path in \
  "$function_integer_project/lakefile.lean" \
  "$function_integer_project/lean-toolchain" \
  "$function_integer_project/CabolBlaster.lean" \
  "$function_integer_project/artifacts/blaster_function_integer_theorem_test.uplc" \
  "$function_integer_project/artifacts/blaster_function_integer_theorem_test.flat" \
  "$function_integer_project/artifacts/blaster_function_integer_theorem_test.single-cbor.hex" \
  "$function_integer_spec" \
  "$function_integer_theorems" \
  "$function_integer_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster function-integer artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolDataConstrTag (data : Data) : Integer :=' \
  'def cabolData_expected_redeemer_of_spend_redeemer (ctx : ScriptContext) : Data :=' \
  'def cabolInteger_function_data_constr_tag_expected_redeemer_of_spend_redeemer_ (ctx : ScriptContext) : Integer :=' \
  'cabolDataConstrTag (cabolData_expected_redeemer_of_spend_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$function_integer_spec"; then
    echo -e "${RED}missing function-integer Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$function_integer_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem function_derived_redeemer_tag_accepts' \
  'CURRENT-REDEEMER CONSTR-TAG IS FUNCTION DATA-CONSTR-TAG(EXPECTED-REDEEMER OF SPEND-REDEEMER) THEN SCRIPT ACCEPTS' \
  'cabolCurrentRedeemerConstrTagIs (cabolInteger_function_data_constr_tag_expected_redeemer_of_spend_redeemer_ ctx) ctx ->'
do
  if ! grep -qF -- "$expected" "$function_integer_theorems"; then
    echo -e "${RED}missing function-integer Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$function_integer_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-FUNCTION-INTEGER-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_function_integer_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_function_integer_theorem_test.cabol"' \
  '"conclusion": "CURRENT-REDEEMER CONSTR-TAG IS FUNCTION DATA-CONSTR-TAG(EXPECTED-REDEEMER OF SPEND-REDEEMER) THEN SCRIPT ACCEPTS"' \
  '"leanName": "function_derived_redeemer_tag_accepts"'
do
  if ! grep -qF -- "$expected" "$function_integer_manifest"; then
    echo -e "${RED}missing function-integer manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$function_integer_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster function-integer theorem fixture generation${NC}"

value_of_mint_asset_function_src="test/contracts/blaster_value_of_mint_asset_function_theorem_test.cabol"
value_of_mint_asset_function_uplc="$TMPDIR/blaster_value_of_mint_asset_function_theorem_test.uplc"
value_of_mint_asset_function_project="$TMPDIR/blaster-value-of-mint-asset-function"
value_of_mint_asset_function_spec="$value_of_mint_asset_function_project/CabolBlaster/Spec.lean"
value_of_mint_asset_function_theorems="$value_of_mint_asset_function_project/CabolBlaster/Theorems.lean"
value_of_mint_asset_function_manifest="$value_of_mint_asset_function_project/manifest.json"

"$CABOL" compile "$value_of_mint_asset_function_src" -o "$value_of_mint_asset_function_uplc" --blaster "$value_of_mint_asset_function_project" >/dev/null

for path in \
  "$value_of_mint_asset_function_project/lakefile.lean" \
  "$value_of_mint_asset_function_project/lean-toolchain" \
  "$value_of_mint_asset_function_project/CabolBlaster.lean" \
  "$value_of_mint_asset_function_project/artifacts/blaster_value_of_mint_asset_function_theorem_test.uplc" \
  "$value_of_mint_asset_function_project/artifacts/blaster_value_of_mint_asset_function_theorem_test.flat" \
  "$value_of_mint_asset_function_project/artifacts/blaster_value_of_mint_asset_function_theorem_test.single-cbor.hex" \
  "$value_of_mint_asset_function_spec" \
  "$value_of_mint_asset_function_theorems" \
  "$value_of_mint_asset_function_manifest"
do
  require_nonempty_file "$path" "Blaster value-of-mint-asset-function"
done

require_text "$value_of_mint_asset_function_spec" "value-of-mint-asset-function Spec.lean" \
  'def cabolBytes_expected_policy_id_of_spend_redeemer (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolTokenName_expected_asset_name_of_spend_redeemer (ctx : ScriptContext) : TokenName :=' \
  'def cabolInteger_function_value_of_mint_asset_expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_ (ctx : ScriptContext) : Integer :=' \
  'cabolAssetQuantityInValue (cabolBytes_expected_policy_id_of_spend_redeemer ctx) (cabolTokenName_expected_asset_name_of_spend_redeemer ctx) ctx.scriptContextTxInfo.txInfoMint'

reject_text "$value_of_mint_asset_function_spec" "value-of-mint-asset-function Spec.lean" \
  'opaque cabolBytes_expected_policy_id_of_spend_redeemer' \
  'opaque cabolTokenName_expected_asset_name_of_spend_redeemer' \
  'opaque cabolInteger_function_value_of_mint_asset_expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_'

require_text "$value_of_mint_asset_function_theorems" "value-of-mint-asset-function Theorems.lean" \
  'theorem value_of_mint_asset_function_predicate_accepts' \
  'TRANSACTION FEE IS LESS THAN FUNCTION VALUE-OF-MINT-ASSET(EXPECTED-POLICY-ID OF SPEND-REDEEMER, EXPECTED-ASSET-NAME OF SPEND-REDEEMER) THEN SCRIPT ACCEPTS' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.lessThan (cabolInteger_function_value_of_mint_asset_expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_ ctx) ctx ->'

require_text "$value_of_mint_asset_function_manifest" "value-of-mint-asset-function manifest" \
  '"contract": "BLASTER-VALUE-OF-MINT-ASSET-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_value_of_mint_asset_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_value_of_mint_asset_function_theorem_test.cabol"' \
  '"conclusion": "TRANSACTION FEE IS LESS THAN FUNCTION VALUE-OF-MINT-ASSET(EXPECTED-POLICY-ID OF SPEND-REDEEMER, EXPECTED-ASSET-NAME OF SPEND-REDEEMER) THEN SCRIPT ACCEPTS"' \
  '"leanName": "value_of_mint_asset_function_predicate_accepts"'

echo -e "${GREEN}✓ CABOL Blaster value-of-mint-asset-function theorem fixture generation${NC}"

value_of_output_asset_function_src="test/contracts/blaster_value_of_output_asset_function_theorem_test.cabol"
value_of_output_asset_function_uplc="$TMPDIR/blaster_value_of_output_asset_function_theorem_test.uplc"
value_of_output_asset_function_project="$TMPDIR/blaster-value-of-output-asset-function"
value_of_output_asset_function_spec="$value_of_output_asset_function_project/CabolBlaster/Spec.lean"
value_of_output_asset_function_theorems="$value_of_output_asset_function_project/CabolBlaster/Theorems.lean"
value_of_output_asset_function_manifest="$value_of_output_asset_function_project/manifest.json"

"$CABOL" compile "$value_of_output_asset_function_src" -o "$value_of_output_asset_function_uplc" --blaster "$value_of_output_asset_function_project" >/dev/null

for path in \
  "$value_of_output_asset_function_project/lakefile.lean" \
  "$value_of_output_asset_function_project/lean-toolchain" \
  "$value_of_output_asset_function_project/CabolBlaster.lean" \
  "$value_of_output_asset_function_project/artifacts/blaster_value_of_output_asset_function_theorem_test.uplc" \
  "$value_of_output_asset_function_project/artifacts/blaster_value_of_output_asset_function_theorem_test.flat" \
  "$value_of_output_asset_function_project/artifacts/blaster_value_of_output_asset_function_theorem_test.single-cbor.hex" \
  "$value_of_output_asset_function_spec" \
  "$value_of_output_asset_function_theorems" \
  "$value_of_output_asset_function_manifest"
do
  require_nonempty_file "$path" "Blaster value-of-output-asset-function"
done

require_text "$value_of_output_asset_function_spec" "value-of-output-asset-function Spec.lean" \
  'def cabolBytes_expected_policy_id_of_spend_redeemer (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolTokenName_expected_asset_name_of_spend_redeemer (ctx : ScriptContext) : TokenName :=' \
  'def cabolInteger_function_value_of_output_asset_0__expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_ (ctx : ScriptContext) : Integer :=' \
  'match ctx.scriptContextTxInfo.txInfoOutputs[0]? with' \
  'cabolAssetQuantityInValue (cabolBytes_expected_policy_id_of_spend_redeemer ctx) (cabolTokenName_expected_asset_name_of_spend_redeemer ctx) output.txOutValue'

reject_text "$value_of_output_asset_function_spec" "value-of-output-asset-function Spec.lean" \
  'opaque cabolBytes_expected_policy_id_of_spend_redeemer' \
  'opaque cabolTokenName_expected_asset_name_of_spend_redeemer' \
  'opaque cabolInteger_function_value_of_output_asset_0__expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_'

require_text "$value_of_output_asset_function_theorems" "value-of-output-asset-function Theorems.lean" \
  'theorem value_of_output_asset_function_predicate_accepts' \
  'TRANSACTION FEE IS LESS THAN FUNCTION VALUE-OF-OUTPUT-ASSET(0, EXPECTED-POLICY-ID OF SPEND-REDEEMER, EXPECTED-ASSET-NAME OF SPEND-REDEEMER) THEN SCRIPT ACCEPTS' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.lessThan (cabolInteger_function_value_of_output_asset_0__expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_ ctx) ctx ->'

require_text "$value_of_output_asset_function_manifest" "value-of-output-asset-function manifest" \
  '"contract": "BLASTER-VALUE-OF-OUTPUT-ASSET-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_value_of_output_asset_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_value_of_output_asset_function_theorem_test.cabol"' \
  '"conclusion": "TRANSACTION FEE IS LESS THAN FUNCTION VALUE-OF-OUTPUT-ASSET(0, EXPECTED-POLICY-ID OF SPEND-REDEEMER, EXPECTED-ASSET-NAME OF SPEND-REDEEMER) THEN SCRIPT ACCEPTS"' \
  '"leanName": "value_of_output_asset_function_predicate_accepts"'

echo -e "${GREEN}✓ CABOL Blaster value-of-output-asset-function theorem fixture generation${NC}"

value_spent_of_asset_function_src="test/contracts/blaster_value_spent_of_asset_function_theorem_test.cabol"
value_spent_of_asset_function_uplc="$TMPDIR/blaster_value_spent_of_asset_function_theorem_test.uplc"
value_spent_of_asset_function_project="$TMPDIR/blaster-value-spent-of-asset-function"
value_spent_of_asset_function_spec="$value_spent_of_asset_function_project/CabolBlaster/Spec.lean"
value_spent_of_asset_function_theorems="$value_spent_of_asset_function_project/CabolBlaster/Theorems.lean"
value_spent_of_asset_function_manifest="$value_spent_of_asset_function_project/manifest.json"

"$CABOL" compile "$value_spent_of_asset_function_src" -o "$value_spent_of_asset_function_uplc" --blaster "$value_spent_of_asset_function_project" >/dev/null

for path in \
  "$value_spent_of_asset_function_project/lakefile.lean" \
  "$value_spent_of_asset_function_project/lean-toolchain" \
  "$value_spent_of_asset_function_project/CabolBlaster.lean" \
  "$value_spent_of_asset_function_project/artifacts/blaster_value_spent_of_asset_function_theorem_test.uplc" \
  "$value_spent_of_asset_function_project/artifacts/blaster_value_spent_of_asset_function_theorem_test.flat" \
  "$value_spent_of_asset_function_project/artifacts/blaster_value_spent_of_asset_function_theorem_test.single-cbor.hex" \
  "$value_spent_of_asset_function_spec" \
  "$value_spent_of_asset_function_theorems" \
  "$value_spent_of_asset_function_manifest"
do
  require_nonempty_file "$path" "Blaster value-spent-of-asset-function"
done

require_text "$value_spent_of_asset_function_spec" "value-spent-of-asset-function Spec.lean" \
  'def cabolInputsAssetTotalQuantity' \
  'def cabolBytes_expected_policy_id_of_spend_redeemer (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolTokenName_expected_asset_name_of_spend_redeemer (ctx : ScriptContext) : TokenName :=' \
  'def cabolInteger_function_value_spent_of_asset_expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_ (ctx : ScriptContext) : Integer :=' \
  'cabolInputsAssetTotalQuantity (cabolBytes_expected_policy_id_of_spend_redeemer ctx) (cabolTokenName_expected_asset_name_of_spend_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs'

reject_text "$value_spent_of_asset_function_spec" "value-spent-of-asset-function Spec.lean" \
  'opaque cabolBytes_expected_policy_id_of_spend_redeemer' \
  'opaque cabolTokenName_expected_asset_name_of_spend_redeemer' \
  'opaque cabolInteger_function_value_spent_of_asset_expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_'

require_text "$value_spent_of_asset_function_theorems" "value-spent-of-asset-function Theorems.lean" \
  'theorem value_spent_of_asset_function_operands_are_actionable' \
  'SCRIPT ACCEPTS THEN TRANSACTION FEE IS LESS THAN FUNCTION VALUE-SPENT-OF-ASSET(EXPECTED-POLICY-ID OF SPEND-REDEEMER, EXPECTED-ASSET-NAME OF SPEND-REDEEMER)' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.lessThan (cabolInteger_function_value_spent_of_asset_expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_ ctx) ctx'

require_text "$value_spent_of_asset_function_manifest" "value-spent-of-asset-function manifest" \
  '"contract": "BLASTER-VALUE-SPENT-OF-ASSET-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_value_spent_of_asset_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_value_spent_of_asset_function_theorem_test.cabol"' \
  '"conclusion": "SCRIPT ACCEPTS THEN TRANSACTION FEE IS LESS THAN FUNCTION VALUE-SPENT-OF-ASSET(EXPECTED-POLICY-ID OF SPEND-REDEEMER, EXPECTED-ASSET-NAME OF SPEND-REDEEMER)"' \
  '"leanName": "value_spent_of_asset_function_operands_are_actionable"'

echo -e "${GREEN}✓ CABOL Blaster value-spent-of-asset-function theorem fixture generation${NC}"

value_spent_of_asset_accepts_src="test/contracts/blaster_value_spent_of_asset_function_accepts_theorem_test.cabol"
value_spent_of_asset_accepts_uplc="$TMPDIR/blaster_value_spent_of_asset_function_accepts_theorem_test.uplc"
value_spent_of_asset_accepts_project="$TMPDIR/blaster-value-spent-of-asset-accepts"
value_spent_of_asset_accepts_spec="$value_spent_of_asset_accepts_project/CabolBlaster/Spec.lean"
value_spent_of_asset_accepts_theorems="$value_spent_of_asset_accepts_project/CabolBlaster/Theorems.lean"
value_spent_of_asset_accepts_manifest="$value_spent_of_asset_accepts_project/manifest.json"

"$CABOL" compile "$value_spent_of_asset_accepts_src" -o "$value_spent_of_asset_accepts_uplc" --blaster "$value_spent_of_asset_accepts_project" >/dev/null

for path in \
  "$value_spent_of_asset_accepts_project/lakefile.lean" \
  "$value_spent_of_asset_accepts_project/lean-toolchain" \
  "$value_spent_of_asset_accepts_project/CabolBlaster.lean" \
  "$value_spent_of_asset_accepts_project/artifacts/blaster_value_spent_of_asset_function_accepts_theorem_test.uplc" \
  "$value_spent_of_asset_accepts_project/artifacts/blaster_value_spent_of_asset_function_accepts_theorem_test.flat" \
  "$value_spent_of_asset_accepts_project/artifacts/blaster_value_spent_of_asset_function_accepts_theorem_test.single-cbor.hex" \
  "$value_spent_of_asset_accepts_spec" \
  "$value_spent_of_asset_accepts_theorems" \
  "$value_spent_of_asset_accepts_manifest"
do
  require_nonempty_file "$path" "Blaster value-spent-of-asset accepts"
done

require_text "$value_spent_of_asset_accepts_spec" "value-spent-of-asset accepts Spec.lean" \
  'def cabolInputsAssetTotalQuantity' \
  'def cabolInteger_function_value_spent_of_asset_expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_ (ctx : ScriptContext) : Integer :=' \
  'cabolInputsAssetTotalQuantity (cabolBytes_expected_policy_id_of_spend_redeemer ctx) (cabolTokenName_expected_asset_name_of_spend_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs'

reject_text "$value_spent_of_asset_accepts_spec" "value-spent-of-asset accepts Spec.lean" \
  'opaque cabolBytes_expected_policy_id_of_spend_redeemer' \
  'opaque cabolTokenName_expected_asset_name_of_spend_redeemer' \
  'opaque cabolInteger_function_value_spent_of_asset_expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_'

require_text "$value_spent_of_asset_accepts_theorems" "value-spent-of-asset accepts Theorems.lean" \
  'theorem value_spent_of_asset_implies_accepts' \
  'TRANSACTION FEE IS LESS THAN FUNCTION VALUE-SPENT-OF-ASSET(EXPECTED-POLICY-ID OF SPEND-REDEEMER, EXPECTED-ASSET-NAME OF SPEND-REDEEMER) THEN SCRIPT ACCEPTS' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.lessThan (cabolInteger_function_value_spent_of_asset_expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_ ctx) ctx ->' \
  'isSuccessful (applied_blaster_value_spent_of_asset_function_accepts_theorem_test.prop ctx)'

require_text "$value_spent_of_asset_accepts_manifest" "value-spent-of-asset accepts manifest" \
  '"contract": "BLASTER-VALUE-SPENT-OF-ASSET-FUNCTION-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_value_spent_of_asset_function_accepts_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_value_spent_of_asset_function_accepts_theorem_test.cabol"' \
  '"theorems": ["VALUE-SPENT-OF-ASSET-IMPLIES-ACCEPTS"]' \
  '"direction": "predicates-imply-accepts"'

echo -e "${GREEN}✓ CABOL Blaster value-spent-of-asset accepts theorem fixture generation${NC}"

value_paid_to_pubkey_function_src="test/contracts/blaster_value_paid_to_pubkey_function_theorem_test.cabol"
value_paid_to_pubkey_function_uplc="$TMPDIR/blaster_value_paid_to_pubkey_function_theorem_test.uplc"
value_paid_to_pubkey_function_project="$TMPDIR/blaster-value-paid-to-pubkey-function"
value_paid_to_pubkey_function_spec="$value_paid_to_pubkey_function_project/CabolBlaster/Spec.lean"
value_paid_to_pubkey_function_theorems="$value_paid_to_pubkey_function_project/CabolBlaster/Theorems.lean"
value_paid_to_pubkey_function_manifest="$value_paid_to_pubkey_function_project/manifest.json"

"$CABOL" compile "$value_paid_to_pubkey_function_src" -o "$value_paid_to_pubkey_function_uplc" --blaster "$value_paid_to_pubkey_function_project" >/dev/null

for path in \
  "$value_paid_to_pubkey_function_project/lakefile.lean" \
  "$value_paid_to_pubkey_function_project/lean-toolchain" \
  "$value_paid_to_pubkey_function_project/CabolBlaster.lean" \
  "$value_paid_to_pubkey_function_project/artifacts/blaster_value_paid_to_pubkey_function_theorem_test.uplc" \
  "$value_paid_to_pubkey_function_project/artifacts/blaster_value_paid_to_pubkey_function_theorem_test.flat" \
  "$value_paid_to_pubkey_function_project/artifacts/blaster_value_paid_to_pubkey_function_theorem_test.single-cbor.hex" \
  "$value_paid_to_pubkey_function_spec" \
  "$value_paid_to_pubkey_function_theorems" \
  "$value_paid_to_pubkey_function_manifest"
do
  require_nonempty_file "$path" "Blaster value-paid-to-pubkey-function"
done

require_text "$value_paid_to_pubkey_function_spec" "value-paid-to-pubkey-function Spec.lean" \
  'def cabolOutputsAtPubKeyAssetTotalQuantity' \
  'hasPubKeyAddress pkh output' \
  'def cabolPubKeyHash_seller_pkh_of_spend_redeemer (ctx : ScriptContext) : PubKeyHash :=' \
  'def cabolBytes_expected_policy_id_of_spend_redeemer (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolTokenName_expected_asset_name_of_spend_redeemer (ctx : ScriptContext) : TokenName :=' \
  'def cabolInteger_function_value_paid_to_pubkey_seller_pkh_of_spend_redeemer__expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_ (ctx : ScriptContext) : Integer :=' \
  'cabolOutputsAtPubKeyAssetTotalQuantity (cabolPubKeyHash_seller_pkh_of_spend_redeemer ctx) (cabolBytes_expected_policy_id_of_spend_redeemer ctx) (cabolTokenName_expected_asset_name_of_spend_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs'

reject_text "$value_paid_to_pubkey_function_spec" "value-paid-to-pubkey-function Spec.lean" \
  'opaque cabolPubKeyHash_seller_pkh_of_spend_redeemer' \
  'opaque cabolBytes_expected_policy_id_of_spend_redeemer' \
  'opaque cabolTokenName_expected_asset_name_of_spend_redeemer' \
  'opaque cabolInteger_function_value_paid_to_pubkey_seller_pkh_of_spend_redeemer__expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_'

require_text "$value_paid_to_pubkey_function_theorems" "value-paid-to-pubkey-function Theorems.lean" \
  'theorem value_paid_to_pubkey_function_operands_are_actionable' \
  'SCRIPT ACCEPTS THEN TRANSACTION FEE IS LESS THAN FUNCTION VALUE-PAID-TO-PUBKEY(SELLER-PKH OF SPEND-REDEEMER, EXPECTED-POLICY-ID OF SPEND-REDEEMER, EXPECTED-ASSET-NAME OF SPEND-REDEEMER)' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.lessThan (cabolInteger_function_value_paid_to_pubkey_seller_pkh_of_spend_redeemer__expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_ ctx) ctx'

require_text "$value_paid_to_pubkey_function_manifest" "value-paid-to-pubkey-function manifest" \
  '"contract": "BLASTER-VALUE-PAID-TO-PUBKEY-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_value_paid_to_pubkey_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_value_paid_to_pubkey_function_theorem_test.cabol"' \
  '"conclusion": "SCRIPT ACCEPTS THEN TRANSACTION FEE IS LESS THAN FUNCTION VALUE-PAID-TO-PUBKEY(SELLER-PKH OF SPEND-REDEEMER, EXPECTED-POLICY-ID OF SPEND-REDEEMER, EXPECTED-ASSET-NAME OF SPEND-REDEEMER)"' \
  '"leanName": "value_paid_to_pubkey_function_operands_are_actionable"'

echo -e "${GREEN}✓ CABOL Blaster value-paid-to-pubkey-function theorem fixture generation${NC}"

value_paid_to_pubkey_accepts_src="test/contracts/blaster_value_paid_to_pubkey_function_accepts_theorem_test.cabol"
value_paid_to_pubkey_accepts_uplc="$TMPDIR/blaster_value_paid_to_pubkey_function_accepts_theorem_test.uplc"
value_paid_to_pubkey_accepts_project="$TMPDIR/blaster-value-paid-to-pubkey-accepts"
value_paid_to_pubkey_accepts_spec="$value_paid_to_pubkey_accepts_project/CabolBlaster/Spec.lean"
value_paid_to_pubkey_accepts_theorems="$value_paid_to_pubkey_accepts_project/CabolBlaster/Theorems.lean"
value_paid_to_pubkey_accepts_manifest="$value_paid_to_pubkey_accepts_project/manifest.json"

"$CABOL" compile "$value_paid_to_pubkey_accepts_src" -o "$value_paid_to_pubkey_accepts_uplc" --blaster "$value_paid_to_pubkey_accepts_project" >/dev/null

for path in \
  "$value_paid_to_pubkey_accepts_project/lakefile.lean" \
  "$value_paid_to_pubkey_accepts_project/lean-toolchain" \
  "$value_paid_to_pubkey_accepts_project/CabolBlaster.lean" \
  "$value_paid_to_pubkey_accepts_project/artifacts/blaster_value_paid_to_pubkey_function_accepts_theorem_test.uplc" \
  "$value_paid_to_pubkey_accepts_project/artifacts/blaster_value_paid_to_pubkey_function_accepts_theorem_test.flat" \
  "$value_paid_to_pubkey_accepts_project/artifacts/blaster_value_paid_to_pubkey_function_accepts_theorem_test.single-cbor.hex" \
  "$value_paid_to_pubkey_accepts_spec" \
  "$value_paid_to_pubkey_accepts_theorems" \
  "$value_paid_to_pubkey_accepts_manifest"
do
  require_nonempty_file "$path" "Blaster value-paid-to-pubkey accepts"
done

require_text "$value_paid_to_pubkey_accepts_spec" "value-paid-to-pubkey accepts Spec.lean" \
  'def cabolOutputsAtPubKeyAssetTotalQuantity' \
  'def cabolInteger_function_value_paid_to_pubkey_seller_pkh_of_spend_redeemer__expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_ (ctx : ScriptContext) : Integer :=' \
  'cabolOutputsAtPubKeyAssetTotalQuantity (cabolPubKeyHash_seller_pkh_of_spend_redeemer ctx) (cabolBytes_expected_policy_id_of_spend_redeemer ctx) (cabolTokenName_expected_asset_name_of_spend_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs'

reject_text "$value_paid_to_pubkey_accepts_spec" "value-paid-to-pubkey accepts Spec.lean" \
  'opaque cabolPubKeyHash_seller_pkh_of_spend_redeemer' \
  'opaque cabolBytes_expected_policy_id_of_spend_redeemer' \
  'opaque cabolTokenName_expected_asset_name_of_spend_redeemer' \
  'opaque cabolInteger_function_value_paid_to_pubkey_seller_pkh_of_spend_redeemer__expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_'

require_text "$value_paid_to_pubkey_accepts_theorems" "value-paid-to-pubkey accepts Theorems.lean" \
  'theorem value_paid_to_pubkey_implies_accepts' \
  'TRANSACTION FEE IS LESS THAN FUNCTION VALUE-PAID-TO-PUBKEY(SELLER-PKH OF SPEND-REDEEMER, EXPECTED-POLICY-ID OF SPEND-REDEEMER, EXPECTED-ASSET-NAME OF SPEND-REDEEMER) THEN SCRIPT ACCEPTS' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.lessThan (cabolInteger_function_value_paid_to_pubkey_seller_pkh_of_spend_redeemer__expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_ ctx) ctx ->' \
  'isSuccessful (applied_blaster_value_paid_to_pubkey_function_accepts_theorem_test.prop ctx)'

require_text "$value_paid_to_pubkey_accepts_manifest" "value-paid-to-pubkey accepts manifest" \
  '"contract": "BLASTER-VALUE-PAID-TO-PUBKEY-FUNCTION-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_value_paid_to_pubkey_function_accepts_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_value_paid_to_pubkey_function_accepts_theorem_test.cabol"' \
  '"theorems": ["VALUE-PAID-TO-PUBKEY-IMPLIES-ACCEPTS"]' \
  '"direction": "predicates-imply-accepts"'

echo -e "${GREEN}✓ CABOL Blaster value-paid-to-pubkey accepts theorem fixture generation${NC}"

value_function_nested_src="test/contracts/blaster_value_function_nested_operands_theorem_test.cabol"
value_function_nested_uplc="$TMPDIR/blaster_value_function_nested_operands_theorem_test.uplc"
value_function_nested_project="$TMPDIR/blaster-value-function-nested-operands"
value_function_nested_spec="$value_function_nested_project/CabolBlaster/Spec.lean"
value_function_nested_theorems="$value_function_nested_project/CabolBlaster/Theorems.lean"
value_function_nested_manifest="$value_function_nested_project/manifest.json"

"$CABOL" compile "$value_function_nested_src" -o "$value_function_nested_uplc" --blaster "$value_function_nested_project" >/dev/null

for path in \
  "$value_function_nested_project/lakefile.lean" \
  "$value_function_nested_project/lean-toolchain" \
  "$value_function_nested_project/CabolBlaster.lean" \
  "$value_function_nested_project/artifacts/blaster_value_function_nested_operands_theorem_test.uplc" \
  "$value_function_nested_project/artifacts/blaster_value_function_nested_operands_theorem_test.flat" \
  "$value_function_nested_project/artifacts/blaster_value_function_nested_operands_theorem_test.single-cbor.hex" \
  "$value_function_nested_spec" \
  "$value_function_nested_theorems" \
  "$value_function_nested_manifest"
do
  require_nonempty_file "$path" "Blaster value-function-nested-operands"
done

require_text "$value_function_nested_spec" "value-function-nested-operands Spec.lean" \
  'def cabolBytes_function_sha_256_beneficiary_pkh_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolTokenName_function_integer_to_bytestring_true__4__deadline_timestamp_ (ctx : ScriptContext) : TokenName :=' \
  'cabolAssetQuantityInValue (cabolBytes_function_sha_256_beneficiary_pkh_ ctx) (cabolTokenName_function_integer_to_bytestring_true__4__deadline_timestamp_ ctx) ctx.scriptContextTxInfo.txInfoMint' \
  'def cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolTokenName_function_slice_bytestring_0__2__beneficiary_pkh_ (ctx : ScriptContext) : TokenName :=' \
  'cabolAssetQuantityInValue (cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ ctx) (cabolTokenName_function_slice_bytestring_0__2__beneficiary_pkh_ ctx) output.txOutValue' \
  'def cabolBytes_function_blake2b_224_beneficiary_pkh_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolTokenName_function_cons_bytestring_1__beneficiary_pkh_ (ctx : ScriptContext) : TokenName :=' \
  'cabolInputsAssetTotalQuantity (cabolBytes_function_blake2b_224_beneficiary_pkh_ ctx) (cabolTokenName_function_cons_bytestring_1__beneficiary_pkh_ ctx) ctx.scriptContextTxInfo.txInfoInputs' \
  'def cabolPubKeyHash_function_append_bytestring__pk___beneficiary_pkh_ (ctx : ScriptContext) : PubKeyHash :=' \
  'def cabolBytes_function_sha3_256_beneficiary_pkh_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolTokenName_function_replicate_byte_2__7_ (ctx : ScriptContext) : TokenName :=' \
  'cabolOutputsAtPubKeyAssetTotalQuantity (cabolPubKeyHash_function_append_bytestring__pk___beneficiary_pkh_ ctx) (cabolBytes_function_sha3_256_beneficiary_pkh_ ctx) (cabolTokenName_function_replicate_byte_2__7_ ctx) ctx.scriptContextTxInfo.txInfoOutputs' \
  'def cabolScriptHash_function_keccak_256_beneficiary_pkh_ (ctx : ScriptContext) : ScriptHash :=' \
  'def cabolBytes_function_sha_256_function_append_bytestring__bb___beneficiary_pkh__ (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolTokenName_function_integer_to_bytestring_false__4__deadline_timestamp_ (ctx : ScriptContext) : TokenName :=' \
  'cabolOutputsAtScriptHashAssetTotalQuantity (cabolScriptHash_function_keccak_256_beneficiary_pkh_ ctx) (cabolBytes_function_sha_256_function_append_bytestring__bb___beneficiary_pkh__ ctx) (cabolTokenName_function_integer_to_bytestring_false__4__deadline_timestamp_ ctx) ctx.scriptContextTxInfo.txInfoOutputs'

reject_text "$value_function_nested_spec" "value-function-nested-operands Spec.lean" \
  'opaque cabolBytes_function_sha_256_beneficiary_pkh_' \
  'opaque cabolTokenName_function_integer_to_bytestring_true__4__deadline_timestamp_' \
  'opaque cabolPubKeyHash_function_append_bytestring__pk___beneficiary_pkh_' \
  'opaque cabolScriptHash_function_keccak_256_beneficiary_pkh_'

require_text "$value_function_nested_theorems" "value-function-nested-operands Theorems.lean" \
  'theorem value_function_nested_operands_are_actionable' \
  'SCRIPT ACCEPTS THEN TRANSACTION FEE IS LESS THAN FUNCTION VALUE-OF-MINT-ASSET(FUNCTION SHA-256(BENEFICIARY-PKH), FUNCTION INTEGER-TO-BYTESTRING(TRUE, 4, DEADLINE-TIMESTAMP))' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.lessThan (cabolInteger_function_value_of_mint_asset_function_sha_256_beneficiary_pkh___function_integer_to_bytestring_true__4__deadline_timestamp__ ctx) ctx' \
  'cabolValidityRangeStartBefore (cabolInteger_function_value_of_output_asset_0__function_append_bytestring__aa___beneficiary_pkh___function_slice_bytestring_0__2__beneficiary_pkh__ ctx) ctx' \
  'cabolValidityRangeEndAfter (cabolInteger_function_value_spent_of_asset_function_blake2b_224_beneficiary_pkh___function_cons_bytestring_1__beneficiary_pkh__ ctx) ctx' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.notLessThan (cabolInteger_function_value_paid_to_pubkey_function_append_bytestring__pk___beneficiary_pkh___function_sha3_256_beneficiary_pkh___function_replicate_byte_2__7__ ctx) ctx' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.notGreaterThan (cabolInteger_function_sum_output_value_at_script_function_keccak_256_beneficiary_pkh___function_sha_256_function_append_bytestring__bb___beneficiary_pkh____function_integer_to_bytestring_false__4__deadline_timestamp__ ctx) ctx'

require_text "$value_function_nested_manifest" "value-function-nested-operands manifest" \
  '"contract": "BLASTER-VALUE-FUNCTION-NESTED-OPERANDS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_value_function_nested_operands_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_value_function_nested_operands_theorem_test.cabol"' \
  '"theorems": ["VALUE-FUNCTION-NESTED-OPERANDS-ARE-ACTIONABLE"]' \
  '"leanName": "value_function_nested_operands_are_actionable"'

echo -e "${GREEN}✓ CABOL Blaster value-function-nested-operands theorem fixture generation${NC}"

sum_value_at_script_function_src="test/contracts/blaster_sum_value_at_script_function_theorem_test.cabol"
sum_value_at_script_function_uplc="$TMPDIR/blaster_sum_value_at_script_function_theorem_test.uplc"
sum_value_at_script_function_project="$TMPDIR/blaster-sum-value-at-script-function"
sum_value_at_script_function_spec="$sum_value_at_script_function_project/CabolBlaster/Spec.lean"
sum_value_at_script_function_theorems="$sum_value_at_script_function_project/CabolBlaster/Theorems.lean"
sum_value_at_script_function_manifest="$sum_value_at_script_function_project/manifest.json"

"$CABOL" compile "$sum_value_at_script_function_src" -o "$sum_value_at_script_function_uplc" --blaster "$sum_value_at_script_function_project" >/dev/null

for path in \
  "$sum_value_at_script_function_project/lakefile.lean" \
  "$sum_value_at_script_function_project/lean-toolchain" \
  "$sum_value_at_script_function_project/CabolBlaster.lean" \
  "$sum_value_at_script_function_project/artifacts/blaster_sum_value_at_script_function_theorem_test.uplc" \
  "$sum_value_at_script_function_project/artifacts/blaster_sum_value_at_script_function_theorem_test.flat" \
  "$sum_value_at_script_function_project/artifacts/blaster_sum_value_at_script_function_theorem_test.single-cbor.hex" \
  "$sum_value_at_script_function_spec" \
  "$sum_value_at_script_function_theorems" \
  "$sum_value_at_script_function_manifest"
do
  require_nonempty_file "$path" "Blaster sum-value-at-script-function"
done

require_text "$sum_value_at_script_function_spec" "sum-value-at-script-function Spec.lean" \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolBytes_expected_policy_id_of_spend_redeemer (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolTokenName_expected_asset_name_of_spend_redeemer (ctx : ScriptContext) : TokenName :=' \
  'def cabolInteger_function_sum_input_value_at_script_pool_script__expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_ (ctx : ScriptContext) : Integer :=' \
  'cabolInputsAtScriptHashAssetTotalQuantity cabolScriptHash_pool_script (cabolBytes_expected_policy_id_of_spend_redeemer ctx) (cabolTokenName_expected_asset_name_of_spend_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs' \
  'def cabolInteger_function_sum_output_value_at_script_pool_script__expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_ (ctx : ScriptContext) : Integer :=' \
  'cabolOutputsAtScriptHashAssetTotalQuantity cabolScriptHash_pool_script (cabolBytes_expected_policy_id_of_spend_redeemer ctx) (cabolTokenName_expected_asset_name_of_spend_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs'

reject_text "$sum_value_at_script_function_spec" "sum-value-at-script-function Spec.lean" \
  'opaque cabolScriptHash_pool_script' \
  'opaque cabolTokenName_expected_asset_name_of_spend_redeemer' \
  'opaque cabolInteger_function_sum_input_value_at_script_pool_script__expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_' \
  'opaque cabolInteger_function_sum_output_value_at_script_pool_script__expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_'

require_text "$sum_value_at_script_function_theorems" "sum-value-at-script-function Theorems.lean" \
  'theorem sum_value_at_script_function_predicate_accepts' \
  'VALIDITY-RANGE START IS AFTER FUNCTION SUM-INPUT-VALUE-AT-SCRIPT(POOL-SCRIPT, EXPECTED-POLICY-ID OF SPEND-REDEEMER, EXPECTED-ASSET-NAME OF SPEND-REDEEMER) AND TRANSACTION FEE IS LESS THAN FUNCTION SUM-OUTPUT-VALUE-AT-SCRIPT(POOL-SCRIPT, EXPECTED-POLICY-ID OF SPEND-REDEEMER, EXPECTED-ASSET-NAME OF SPEND-REDEEMER) THEN SCRIPT ACCEPTS' \
  'cabolValidityRangeStartAfter (cabolInteger_function_sum_input_value_at_script_pool_script__expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_ ctx) ctx ->' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.lessThan (cabolInteger_function_sum_output_value_at_script_pool_script__expected_policy_id_of_spend_redeemer__expected_asset_name_of_spend_redeemer_ ctx) ctx ->'

require_text "$sum_value_at_script_function_manifest" "sum-value-at-script-function manifest" \
  '"contract": "BLASTER-SUM-VALUE-AT-SCRIPT-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_sum_value_at_script_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_sum_value_at_script_function_theorem_test.cabol"' \
  '"conclusion": "VALIDITY-RANGE START IS AFTER FUNCTION SUM-INPUT-VALUE-AT-SCRIPT(POOL-SCRIPT, EXPECTED-POLICY-ID OF SPEND-REDEEMER, EXPECTED-ASSET-NAME OF SPEND-REDEEMER) AND TRANSACTION FEE IS LESS THAN FUNCTION SUM-OUTPUT-VALUE-AT-SCRIPT(POOL-SCRIPT, EXPECTED-POLICY-ID OF SPEND-REDEEMER, EXPECTED-ASSET-NAME OF SPEND-REDEEMER) THEN SCRIPT ACCEPTS"' \
  '"leanName": "sum_value_at_script_function_predicate_accepts"'

echo -e "${GREEN}✓ CABOL Blaster sum-value-at-script-function theorem fixture generation${NC}"

address_value_function_src="test/contracts/blaster_address_value_function_theorem_test.cabol"
address_value_function_uplc="$TMPDIR/blaster_address_value_function_theorem_test.uplc"
address_value_function_project="$TMPDIR/blaster-address-value-function"
address_value_function_spec="$address_value_function_project/CabolBlaster/Spec.lean"
address_value_function_theorems="$address_value_function_project/CabolBlaster/Theorems.lean"
address_value_function_manifest="$address_value_function_project/manifest.json"

"$CABOL" compile "$address_value_function_src" -o "$address_value_function_uplc" --blaster "$address_value_function_project" >/dev/null

for path in \
  "$address_value_function_project/lakefile.lean" \
  "$address_value_function_project/lean-toolchain" \
  "$address_value_function_project/CabolBlaster.lean" \
  "$address_value_function_project/artifacts/blaster_address_value_function_theorem_test.uplc" \
  "$address_value_function_project/artifacts/blaster_address_value_function_theorem_test.flat" \
  "$address_value_function_project/artifacts/blaster_address_value_function_theorem_test.single-cbor.hex" \
  "$address_value_function_spec" \
  "$address_value_function_theorems" \
  "$address_value_function_manifest"
do
  require_nonempty_file "$path" "Blaster address-value-function"
done

require_text "$address_value_function_spec" "address-value-function Spec.lean" \
  'def cabolData_seller_address (ctx : ScriptContext) : Data :=' \
  'def cabolInteger_function_sum_output_value_at_address_seller_address__expected_policy_id_of_spend_datum__expected_asset_name_of_spend_datum_ (ctx : ScriptContext) : Integer :=' \
  'cabolOutputsAtAddressAssetTotalQuantity (cabolData_seller_address ctx) (cabolBytes_expected_policy_id_of_spend_datum ctx) (cabolTokenName_expected_asset_name_of_spend_datum ctx) ctx.scriptContextTxInfo.txInfoOutputs' \
  'def cabolInteger_function_sum_input_value_at_address_seller_address__expected_policy_id_of_spend_datum__expected_asset_name_of_spend_datum_ (ctx : ScriptContext) : Integer :=' \
  'cabolInputsAtAddressAssetTotalQuantity (cabolData_seller_address ctx) (cabolBytes_expected_policy_id_of_spend_datum ctx) (cabolTokenName_expected_asset_name_of_spend_datum ctx) ctx.scriptContextTxInfo.txInfoInputs' \
  'def cabolInteger_function_count_tx_outputs_at_address_with_lovelace_at_least_seller_address__min_lovelace_of_spend_datum_ (ctx : ScriptContext) : Integer :=' \
  'cabolOutputsAtAddressLovelaceAtLeastCount (cabolData_seller_address ctx) (cabolInteger_min_lovelace_of_spend_datum ctx) ctx.scriptContextTxInfo.txInfoOutputs' \
  'def cabolInteger_function_count_tx_inputs_at_address_with_lovelace_at_least_seller_address__min_lovelace_of_spend_datum_ (ctx : ScriptContext) : Integer :=' \
  'cabolInputsAtAddressLovelaceAtLeastCount (cabolData_seller_address ctx) (cabolInteger_min_lovelace_of_spend_datum ctx) ctx.scriptContextTxInfo.txInfoInputs'

reject_text "$address_value_function_spec" "address-value-function Spec.lean" \
  'opaque cabolData_seller_address' \
  'opaque cabolInteger_function_sum_output_value_at_address_seller_address__expected_policy_id_of_spend_datum__expected_asset_name_of_spend_datum_' \
  'opaque cabolInteger_function_sum_input_value_at_address_seller_address__expected_policy_id_of_spend_datum__expected_asset_name_of_spend_datum_' \
  'opaque cabolInteger_function_count_tx_outputs_at_address_with_lovelace_at_least_seller_address__min_lovelace_of_spend_datum_' \
  'opaque cabolInteger_function_count_tx_inputs_at_address_with_lovelace_at_least_seller_address__min_lovelace_of_spend_datum_'

require_text "$address_value_function_theorems" "address-value-function Theorems.lean" \
  'theorem address_value_function_operands_are_actionable' \
  'TRANSACTION FEE IS LESS THAN FUNCTION SUM-OUTPUT-VALUE-AT-ADDRESS(SELLER-ADDRESS, EXPECTED-POLICY-ID OF SPEND-DATUM, EXPECTED-ASSET-NAME OF SPEND-DATUM) AND TRANSACTION FEE IS LESS THAN FUNCTION SUM-INPUT-VALUE-AT-ADDRESS(SELLER-ADDRESS, EXPECTED-POLICY-ID OF SPEND-DATUM, EXPECTED-ASSET-NAME OF SPEND-DATUM) AND TRANSACTION FEE IS NOT LESS THAN FUNCTION COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST(SELLER-ADDRESS, MIN-LOVELACE OF SPEND-DATUM) AND TRANSACTION FEE IS NOT LESS THAN FUNCTION COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST(SELLER-ADDRESS, MIN-LOVELACE OF SPEND-DATUM) THEN SCRIPT ACCEPTS' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.lessThan (cabolInteger_function_sum_output_value_at_address_seller_address__expected_policy_id_of_spend_datum__expected_asset_name_of_spend_datum_ ctx) ctx' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.lessThan (cabolInteger_function_sum_input_value_at_address_seller_address__expected_policy_id_of_spend_datum__expected_asset_name_of_spend_datum_ ctx) ctx' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.notLessThan (cabolInteger_function_count_tx_outputs_at_address_with_lovelace_at_least_seller_address__min_lovelace_of_spend_datum_ ctx) ctx' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.notLessThan (cabolInteger_function_count_tx_inputs_at_address_with_lovelace_at_least_seller_address__min_lovelace_of_spend_datum_ ctx) ctx' \
  'isSuccessful (applied_blaster_address_value_function_theorem_test.prop ctx)'

require_text "$address_value_function_manifest" "address-value-function manifest" \
  '"contract": "BLASTER-ADDRESS-VALUE-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_address_value_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_address_value_function_theorem_test.cabol"' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "TRANSACTION FEE IS LESS THAN FUNCTION SUM-OUTPUT-VALUE-AT-ADDRESS(SELLER-ADDRESS, EXPECTED-POLICY-ID OF SPEND-DATUM, EXPECTED-ASSET-NAME OF SPEND-DATUM) AND TRANSACTION FEE IS LESS THAN FUNCTION SUM-INPUT-VALUE-AT-ADDRESS(SELLER-ADDRESS, EXPECTED-POLICY-ID OF SPEND-DATUM, EXPECTED-ASSET-NAME OF SPEND-DATUM) AND TRANSACTION FEE IS NOT LESS THAN FUNCTION COUNT-TX-OUTPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST(SELLER-ADDRESS, MIN-LOVELACE OF SPEND-DATUM) AND TRANSACTION FEE IS NOT LESS THAN FUNCTION COUNT-TX-INPUTS-AT-ADDRESS-WITH-LOVELACE-AT-LEAST(SELLER-ADDRESS, MIN-LOVELACE OF SPEND-DATUM) THEN SCRIPT ACCEPTS"' \
  '"leanName": "address_value_function_operands_are_actionable"'

echo -e "${GREEN}✓ CABOL Blaster address-value-function theorem fixture generation${NC}"

count_tx_at_script_function_src="test/contracts/blaster_count_tx_at_script_function_theorem_test.cabol"
count_tx_at_script_function_uplc="$TMPDIR/blaster_count_tx_at_script_function_theorem_test.uplc"
count_tx_at_script_function_project="$TMPDIR/blaster-count-tx-at-script-function"
count_tx_at_script_function_spec="$count_tx_at_script_function_project/CabolBlaster/Spec.lean"
count_tx_at_script_function_theorems="$count_tx_at_script_function_project/CabolBlaster/Theorems.lean"
count_tx_at_script_function_manifest="$count_tx_at_script_function_project/manifest.json"

"$CABOL" compile "$count_tx_at_script_function_src" -o "$count_tx_at_script_function_uplc" --blaster "$count_tx_at_script_function_project" >/dev/null

for path in \
  "$count_tx_at_script_function_project/lakefile.lean" \
  "$count_tx_at_script_function_project/lean-toolchain" \
  "$count_tx_at_script_function_project/CabolBlaster.lean" \
  "$count_tx_at_script_function_project/artifacts/blaster_count_tx_at_script_function_theorem_test.uplc" \
  "$count_tx_at_script_function_project/artifacts/blaster_count_tx_at_script_function_theorem_test.flat" \
  "$count_tx_at_script_function_project/artifacts/blaster_count_tx_at_script_function_theorem_test.single-cbor.hex" \
  "$count_tx_at_script_function_spec" \
  "$count_tx_at_script_function_theorems" \
  "$count_tx_at_script_function_manifest"
do
  require_nonempty_file "$path" "Blaster count-tx-at-script-function"
done

require_text "$count_tx_at_script_function_spec" "count-tx-at-script-function Spec.lean" \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolInteger_function_count_tx_inputs_at_script_pool_script_ (ctx : ScriptContext) : Integer :=' \
  'cabolInputsAtScriptHashCount cabolScriptHash_pool_script ctx.scriptContextTxInfo.txInfoInputs' \
  'def cabolInteger_function_count_tx_outputs_at_script_pool_script_ (ctx : ScriptContext) : Integer :=' \
  'cabolOutputsAtScriptHashCount cabolScriptHash_pool_script ctx.scriptContextTxInfo.txInfoOutputs'

reject_text "$count_tx_at_script_function_spec" "count-tx-at-script-function Spec.lean" \
  'opaque cabolScriptHash_pool_script' \
  'opaque cabolInteger_function_count_tx_inputs_at_script_pool_script_' \
  'opaque cabolInteger_function_count_tx_outputs_at_script_pool_script_'

require_text "$count_tx_at_script_function_theorems" "count-tx-at-script-function Theorems.lean" \
  'theorem count_tx_at_script_function_predicate_accepts' \
  'VALIDITY-RANGE START IS AFTER FUNCTION COUNT-TX-INPUTS-AT-SCRIPT(POOL-SCRIPT) AND TRANSACTION FEE IS LESS THAN FUNCTION COUNT-TX-OUTPUTS-AT-SCRIPT(POOL-SCRIPT) THEN SCRIPT ACCEPTS' \
  'cabolValidityRangeStartAfter (cabolInteger_function_count_tx_inputs_at_script_pool_script_ ctx) ctx ->' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.lessThan (cabolInteger_function_count_tx_outputs_at_script_pool_script_ ctx) ctx ->'

require_text "$count_tx_at_script_function_manifest" "count-tx-at-script-function manifest" \
  '"contract": "BLASTER-COUNT-TX-AT-SCRIPT-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_count_tx_at_script_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_count_tx_at_script_function_theorem_test.cabol"' \
  '"conclusion": "VALIDITY-RANGE START IS AFTER FUNCTION COUNT-TX-INPUTS-AT-SCRIPT(POOL-SCRIPT) AND TRANSACTION FEE IS LESS THAN FUNCTION COUNT-TX-OUTPUTS-AT-SCRIPT(POOL-SCRIPT) THEN SCRIPT ACCEPTS"' \
  '"leanName": "count_tx_at_script_function_predicate_accepts"'

echo -e "${GREEN}✓ CABOL Blaster count-tx-at-script-function theorem fixture generation${NC}"

length_bytestring_function_src="test/contracts/blaster_length_bytestring_function_theorem_test.cabol"
length_bytestring_function_uplc="$TMPDIR/blaster_length_bytestring_function_theorem_test.uplc"
length_bytestring_function_project="$TMPDIR/blaster-length-bytestring-function"
length_bytestring_function_spec="$length_bytestring_function_project/CabolBlaster/Spec.lean"
length_bytestring_function_theorems="$length_bytestring_function_project/CabolBlaster/Theorems.lean"
length_bytestring_function_manifest="$length_bytestring_function_project/manifest.json"

"$CABOL" compile "$length_bytestring_function_src" -o "$length_bytestring_function_uplc" --blaster "$length_bytestring_function_project" >/dev/null

for path in \
  "$length_bytestring_function_project/lakefile.lean" \
  "$length_bytestring_function_project/lean-toolchain" \
  "$length_bytestring_function_project/CabolBlaster.lean" \
  "$length_bytestring_function_project/artifacts/blaster_length_bytestring_function_theorem_test.uplc" \
  "$length_bytestring_function_project/artifacts/blaster_length_bytestring_function_theorem_test.flat" \
  "$length_bytestring_function_project/artifacts/blaster_length_bytestring_function_theorem_test.single-cbor.hex" \
  "$length_bytestring_function_spec" \
  "$length_bytestring_function_theorems" \
  "$length_bytestring_function_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster length-bytestring-function artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'import PlutusCore.ByteString' \
  'open PlutusCore.ByteString (appendByteString lengthOfByteString indexByteString sliceByteString consByteStringV2 equalsByteString lessThanByteString lessThanEqualsByteString)' \
  'def cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'appendByteString ("aa") (cabolBytes_beneficiary_pkh ctx)' \
  'def cabolInteger_function_length_bytestring_function_append_bytestring__aa___beneficiary_pkh__ (ctx : ScriptContext) : Integer :=' \
  'lengthOfByteString (cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ ctx)' \
  'def cabolBytes_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'cabolDataConstrFieldBytes (cabolData_expected_redeemer_of_spend_redeemer ctx) 0' \
  'def cabolInteger_function_length_bytestring_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0__ (ctx : ScriptContext) : Integer :=' \
  'lengthOfByteString (cabolBytes_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0_ ctx)'
do
  if ! grep -qF -- "$expected" "$length_bytestring_function_spec"; then
    echo -e "${RED}missing length-bytestring-function Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$length_bytestring_function_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem length_derived_integers_accept' \
  'VALIDITY-RANGE START IS AFTER FUNCTION LENGTH-BYTESTRING(FUNCTION APPEND-BYTESTRING("aa", BENEFICIARY-PKH)) AND CURRENT-DATUM DATA-FIELD 1 IS NOT LESS THAN FUNCTION LENGTH-BYTESTRING(FUNCTION DATA-CONSTR-FIELD-BYTES(EXPECTED-REDEEMER OF SPEND-REDEEMER, 0)) THEN SCRIPT ACCEPTS' \
  'cabolValidityRangeStartAfter (cabolInteger_function_length_bytestring_function_append_bytestring__aa___beneficiary_pkh__ ctx) ctx ->' \
  'cabolCurrentDatumDataFieldIntegerCompare 1 CabolIntegerComparison.notLessThan (cabolInteger_function_length_bytestring_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0__ ctx) ctx ->'
do
  if ! grep -qF -- "$expected" "$length_bytestring_function_theorems"; then
    echo -e "${RED}missing length-bytestring-function Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$length_bytestring_function_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-LENGTH-BYTESTRING-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_length_bytestring_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_length_bytestring_function_theorem_test.cabol"' \
  '"conclusion": "VALIDITY-RANGE START IS AFTER FUNCTION LENGTH-BYTESTRING(FUNCTION APPEND-BYTESTRING(\"aa\", BENEFICIARY-PKH)) AND CURRENT-DATUM DATA-FIELD 1 IS NOT LESS THAN FUNCTION LENGTH-BYTESTRING(FUNCTION DATA-CONSTR-FIELD-BYTES(EXPECTED-REDEEMER OF SPEND-REDEEMER, 0)) THEN SCRIPT ACCEPTS"' \
  '"leanName": "length_derived_integers_accept"'
do
  if ! grep -qF -- "$expected" "$length_bytestring_function_manifest"; then
    echo -e "${RED}missing length-bytestring-function manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$length_bytestring_function_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster length-bytestring-function theorem fixture generation${NC}"

index_bytestring_function_src="test/contracts/blaster_index_bytestring_function_theorem_test.cabol"
index_bytestring_function_uplc="$TMPDIR/blaster_index_bytestring_function_theorem_test.uplc"
index_bytestring_function_project="$TMPDIR/blaster-index-bytestring-function"
index_bytestring_function_spec="$index_bytestring_function_project/CabolBlaster/Spec.lean"
index_bytestring_function_theorems="$index_bytestring_function_project/CabolBlaster/Theorems.lean"
index_bytestring_function_manifest="$index_bytestring_function_project/manifest.json"

"$CABOL" compile "$index_bytestring_function_src" -o "$index_bytestring_function_uplc" --blaster "$index_bytestring_function_project" >/dev/null

for path in \
  "$index_bytestring_function_project/lakefile.lean" \
  "$index_bytestring_function_project/lean-toolchain" \
  "$index_bytestring_function_project/CabolBlaster.lean" \
  "$index_bytestring_function_project/artifacts/blaster_index_bytestring_function_theorem_test.uplc" \
  "$index_bytestring_function_project/artifacts/blaster_index_bytestring_function_theorem_test.flat" \
  "$index_bytestring_function_project/artifacts/blaster_index_bytestring_function_theorem_test.single-cbor.hex" \
  "$index_bytestring_function_spec" \
  "$index_bytestring_function_theorems" \
  "$index_bytestring_function_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster index-bytestring-function artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'import PlutusCore.ByteString' \
  'open PlutusCore.ByteString (appendByteString lengthOfByteString indexByteString sliceByteString consByteStringV2 equalsByteString lessThanByteString lessThanEqualsByteString)' \
  'def cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'appendByteString ("aa") (cabolBytes_beneficiary_pkh ctx)' \
  'def cabolInteger_function_index_bytestring_function_append_bytestring__aa___beneficiary_pkh___0_ (ctx : ScriptContext) : Integer :=' \
  'match indexByteString (cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ ctx) (0) with' \
  'def cabolBytes_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'cabolDataConstrFieldBytes (cabolData_expected_redeemer_of_spend_redeemer ctx) 0' \
  'def cabolInteger_function_data_constr_field_int_expected_redeemer_of_spend_redeemer__1_ (ctx : ScriptContext) : Integer :=' \
  'cabolDataConstrFieldInteger (cabolData_expected_redeemer_of_spend_redeemer ctx) 1' \
  'def cabolInteger_function_index_bytestring_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0___function_data_constr_field_int_expected_redeemer_of_spend_redeemer__1__ (ctx : ScriptContext) : Integer :=' \
  'match indexByteString (cabolBytes_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0_ ctx) (cabolInteger_function_data_constr_field_int_expected_redeemer_of_spend_redeemer__1_ ctx) with'
do
  if ! grep -qF -- "$expected" "$index_bytestring_function_spec"; then
    echo -e "${RED}missing index-bytestring-function Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$index_bytestring_function_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem index_derived_integers_accept' \
  'VALIDITY-RANGE START IS AFTER FUNCTION INDEX-BYTESTRING(FUNCTION APPEND-BYTESTRING("aa", BENEFICIARY-PKH), 0) AND CURRENT-DATUM DATA-FIELD 1 IS NOT LESS THAN FUNCTION INDEX-BYTESTRING(FUNCTION DATA-CONSTR-FIELD-BYTES(EXPECTED-REDEEMER OF SPEND-REDEEMER, 0), FUNCTION DATA-CONSTR-FIELD-INT(EXPECTED-REDEEMER OF SPEND-REDEEMER, 1)) THEN SCRIPT ACCEPTS' \
  'cabolValidityRangeStartAfter (cabolInteger_function_index_bytestring_function_append_bytestring__aa___beneficiary_pkh___0_ ctx) ctx ->' \
  'cabolCurrentDatumDataFieldIntegerCompare 1 CabolIntegerComparison.notLessThan (cabolInteger_function_index_bytestring_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0___function_data_constr_field_int_expected_redeemer_of_spend_redeemer__1__ ctx) ctx ->'
do
  if ! grep -qF -- "$expected" "$index_bytestring_function_theorems"; then
    echo -e "${RED}missing index-bytestring-function Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$index_bytestring_function_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-INDEX-BYTESTRING-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_index_bytestring_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_index_bytestring_function_theorem_test.cabol"' \
  '"conclusion": "VALIDITY-RANGE START IS AFTER FUNCTION INDEX-BYTESTRING(FUNCTION APPEND-BYTESTRING(\"aa\", BENEFICIARY-PKH), 0) AND CURRENT-DATUM DATA-FIELD 1 IS NOT LESS THAN FUNCTION INDEX-BYTESTRING(FUNCTION DATA-CONSTR-FIELD-BYTES(EXPECTED-REDEEMER OF SPEND-REDEEMER, 0), FUNCTION DATA-CONSTR-FIELD-INT(EXPECTED-REDEEMER OF SPEND-REDEEMER, 1)) THEN SCRIPT ACCEPTS"' \
  '"leanName": "index_derived_integers_accept"'
do
  if ! grep -qF -- "$expected" "$index_bytestring_function_manifest"; then
    echo -e "${RED}missing index-bytestring-function manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$index_bytestring_function_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster index-bytestring-function theorem fixture generation${NC}"

bytestring_to_integer_function_src="test/contracts/blaster_bytestring_to_integer_function_theorem_test.cabol"
bytestring_to_integer_function_uplc="$TMPDIR/blaster_bytestring_to_integer_function_theorem_test.uplc"
bytestring_to_integer_function_project="$TMPDIR/blaster-bytestring-to-integer-function"
bytestring_to_integer_function_spec="$bytestring_to_integer_function_project/CabolBlaster/Spec.lean"
bytestring_to_integer_function_theorems="$bytestring_to_integer_function_project/CabolBlaster/Theorems.lean"
bytestring_to_integer_function_manifest="$bytestring_to_integer_function_project/manifest.json"

"$CABOL" compile "$bytestring_to_integer_function_src" -o "$bytestring_to_integer_function_uplc" --blaster "$bytestring_to_integer_function_project" >/dev/null

for path in \
  "$bytestring_to_integer_function_project/lakefile.lean" \
  "$bytestring_to_integer_function_project/lean-toolchain" \
  "$bytestring_to_integer_function_project/CabolBlaster.lean" \
  "$bytestring_to_integer_function_project/artifacts/blaster_bytestring_to_integer_function_theorem_test.uplc" \
  "$bytestring_to_integer_function_project/artifacts/blaster_bytestring_to_integer_function_theorem_test.flat" \
  "$bytestring_to_integer_function_project/artifacts/blaster_bytestring_to_integer_function_theorem_test.single-cbor.hex" \
  "$bytestring_to_integer_function_spec" \
  "$bytestring_to_integer_function_theorems" \
  "$bytestring_to_integer_function_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster bytestring-to-integer-function artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'import PlutusCore.Bitwise' \
  'open PlutusCore.Bitwise (byteStringToInteger integerToByteString replicateByte andByteString orByteString xorByteString complementByteString shiftByteString rotateByteString readBit writeBits)' \
  'def cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'appendByteString ("aa") (cabolBytes_beneficiary_pkh ctx)' \
  'def cabolInteger_function_bytestring_to_integer_true__function_append_bytestring__aa___beneficiary_pkh__ (ctx : ScriptContext) : Integer :=' \
  'byteStringToInteger true ((cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ ctx).data)' \
  'def cabolBytes_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'cabolDataConstrFieldBytes (cabolData_expected_redeemer_of_spend_redeemer ctx) 0' \
  'def cabolInteger_function_bytestring_to_integer_false__function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0__ (ctx : ScriptContext) : Integer :=' \
  'byteStringToInteger false ((cabolBytes_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0_ ctx).data)'
do
  if ! grep -qF -- "$expected" "$bytestring_to_integer_function_spec"; then
    echo -e "${RED}missing bytestring-to-integer-function Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bytestring_to_integer_function_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem bytestring_derived_integers_accept' \
  'VALIDITY-RANGE START IS AFTER FUNCTION BYTESTRING-TO-INTEGER(TRUE, FUNCTION APPEND-BYTESTRING("aa", BENEFICIARY-PKH)) AND CURRENT-DATUM DATA-FIELD 1 IS NOT LESS THAN FUNCTION BYTESTRING-TO-INTEGER(FALSE, FUNCTION DATA-CONSTR-FIELD-BYTES(EXPECTED-REDEEMER OF SPEND-REDEEMER, 0)) THEN SCRIPT ACCEPTS' \
  'cabolValidityRangeStartAfter (cabolInteger_function_bytestring_to_integer_true__function_append_bytestring__aa___beneficiary_pkh__ ctx) ctx ->' \
  'cabolCurrentDatumDataFieldIntegerCompare 1 CabolIntegerComparison.notLessThan (cabolInteger_function_bytestring_to_integer_false__function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0__ ctx) ctx ->'
do
  if ! grep -qF -- "$expected" "$bytestring_to_integer_function_theorems"; then
    echo -e "${RED}missing bytestring-to-integer-function Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bytestring_to_integer_function_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-BYTESTRING-TO-INTEGER-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_bytestring_to_integer_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_bytestring_to_integer_function_theorem_test.cabol"' \
  '"conclusion": "VALIDITY-RANGE START IS AFTER FUNCTION BYTESTRING-TO-INTEGER(TRUE, FUNCTION APPEND-BYTESTRING(\"aa\", BENEFICIARY-PKH)) AND CURRENT-DATUM DATA-FIELD 1 IS NOT LESS THAN FUNCTION BYTESTRING-TO-INTEGER(FALSE, FUNCTION DATA-CONSTR-FIELD-BYTES(EXPECTED-REDEEMER OF SPEND-REDEEMER, 0)) THEN SCRIPT ACCEPTS"' \
  '"leanName": "bytestring_derived_integers_accept"'
do
  if ! grep -qF -- "$expected" "$bytestring_to_integer_function_manifest"; then
    echo -e "${RED}missing bytestring-to-integer-function manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$bytestring_to_integer_function_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster bytestring-to-integer-function theorem fixture generation${NC}"

integer_arithmetic_function_src="test/contracts/blaster_integer_arithmetic_function_theorem_test.cabol"
integer_arithmetic_function_uplc="$TMPDIR/blaster_integer_arithmetic_function_theorem_test.uplc"
integer_arithmetic_function_project="$TMPDIR/blaster-integer-arithmetic-function"
integer_arithmetic_function_spec="$integer_arithmetic_function_project/CabolBlaster/Spec.lean"
integer_arithmetic_function_theorems="$integer_arithmetic_function_project/CabolBlaster/Theorems.lean"
integer_arithmetic_function_manifest="$integer_arithmetic_function_project/manifest.json"

"$CABOL" compile "$integer_arithmetic_function_src" -o "$integer_arithmetic_function_uplc" --blaster "$integer_arithmetic_function_project" >/dev/null

for path in \
  "$integer_arithmetic_function_project/lakefile.lean" \
  "$integer_arithmetic_function_project/lean-toolchain" \
  "$integer_arithmetic_function_project/CabolBlaster.lean" \
  "$integer_arithmetic_function_project/artifacts/blaster_integer_arithmetic_function_theorem_test.uplc" \
  "$integer_arithmetic_function_project/artifacts/blaster_integer_arithmetic_function_theorem_test.flat" \
  "$integer_arithmetic_function_project/artifacts/blaster_integer_arithmetic_function_theorem_test.single-cbor.hex" \
  "$integer_arithmetic_function_spec" \
  "$integer_arithmetic_function_theorems" \
  "$integer_arithmetic_function_manifest"
do
  require_nonempty_file "$path" "Blaster integer-arithmetic-function"
done

require_text "$integer_arithmetic_function_spec" "integer-arithmetic-function Spec.lean" \
  'open PlutusCore.Integer (Integer addInteger subtractInteger multiplyInteger divideInteger quotientInteger remainderInteger modInteger)' \
  'def cabolInteger_function_length_bytestring_beneficiary_pkh_ (ctx : ScriptContext) : Integer :=' \
  'lengthOfByteString (cabolBytes_beneficiary_pkh ctx)' \
  'def cabolInteger_function_divide_integer_deadline_timestamp__2_ (ctx : ScriptContext) : Integer :=' \
  '(match divideInteger (cabolInteger_deadline_timestamp ctx) (2) with' \
  '| .ok value => value' \
  '| .error _ => 0)' \
  'def cabolInteger_function_quotient_integer_deadline_timestamp__function_length_bytestring_beneficiary_pkh__ (ctx : ScriptContext) : Integer :=' \
  '(match quotientInteger (cabolInteger_deadline_timestamp ctx) (cabolInteger_function_length_bytestring_beneficiary_pkh_ ctx) with' \
  '| .ok value => value' \
  '| .error _ => 0)' \
  'def cabolInteger_function_add_integer_function_divide_integer_deadline_timestamp__2___function_quotient_integer_deadline_timestamp__function_length_bytestring_beneficiary_pkh___ (ctx : ScriptContext) : Integer :=' \
  'addInteger (cabolInteger_function_divide_integer_deadline_timestamp__2_ ctx) (cabolInteger_function_quotient_integer_deadline_timestamp__function_length_bytestring_beneficiary_pkh__ ctx)' \
  'def cabolInteger_function_remainder_integer_deadline_timestamp__97_ (ctx : ScriptContext) : Integer :=' \
  '(match remainderInteger (cabolInteger_deadline_timestamp ctx) (97) with' \
  '| .ok value => value' \
  '| .error _ => 0)' \
  'def cabolInteger_function_subtract_integer_function_remainder_integer_deadline_timestamp__97___1_ (ctx : ScriptContext) : Integer :=' \
  'subtractInteger (cabolInteger_function_remainder_integer_deadline_timestamp__97_ ctx) (1)' \
  'def cabolInteger_function_data_constr_tag_vesting_redeemer_ (ctx : ScriptContext) : Integer :=' \
  'cabolDataConstrTag (cabolData_vesting_redeemer ctx)' \
  'def cabolInteger_function_mod_integer_function_data_constr_tag_vesting_redeemer___2_ (ctx : ScriptContext) : Integer :=' \
  '(match modInteger (cabolInteger_function_data_constr_tag_vesting_redeemer_ ctx) (2) with' \
  '| .ok value => value' \
  '| .error _ => 0)' \
  'def cabolInteger_function_multiply_integer_function_mod_integer_function_data_constr_tag_vesting_redeemer___2___2_ (ctx : ScriptContext) : Integer :=' \
  'multiplyInteger (cabolInteger_function_mod_integer_function_data_constr_tag_vesting_redeemer___2_ ctx) (2)'

reject_text "$integer_arithmetic_function_spec" "integer-arithmetic-function Spec.lean" \
  'opaque cabolInteger_function_add_integer_function_divide_integer_deadline_timestamp__2___function_quotient_integer_deadline_timestamp__function_length_bytestring_beneficiary_pkh___' \
  'opaque cabolInteger_function_quotient_integer_deadline_timestamp__function_length_bytestring_beneficiary_pkh__' \
  'opaque cabolInteger_function_mod_integer_function_data_constr_tag_vesting_redeemer___2_' \
  'opaque cabolInteger_function_multiply_integer_function_mod_integer_function_data_constr_tag_vesting_redeemer___2___2_'

require_text "$integer_arithmetic_function_theorems" "integer-arithmetic-function Theorems.lean" \
  'theorem integer_arithmetic_function_operands_are_actionable' \
  'SCRIPT ACCEPTS THEN TRANSACTION FEE IS LESS THAN FUNCTION ADD-INTEGER(FUNCTION DIVIDE-INTEGER(DEADLINE-TIMESTAMP, 2), FUNCTION QUOTIENT-INTEGER(DEADLINE-TIMESTAMP, FUNCTION LENGTH-BYTESTRING(BENEFICIARY-PKH)))' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.lessThan (cabolInteger_function_add_integer_function_divide_integer_deadline_timestamp__2___function_quotient_integer_deadline_timestamp__function_length_bytestring_beneficiary_pkh___ ctx) ctx' \
  'cabolValidityRangeStartAfter (cabolInteger_function_subtract_integer_function_remainder_integer_deadline_timestamp__97___1_ ctx) ctx' \
  'cabolValidityRangeEndBefore (cabolInteger_function_multiply_integer_function_mod_integer_function_data_constr_tag_vesting_redeemer___2___2_ ctx) ctx'

require_text "$integer_arithmetic_function_manifest" "integer-arithmetic-function manifest" \
  '"contract": "BLASTER-INTEGER-ARITHMETIC-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_integer_arithmetic_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_integer_arithmetic_function_theorem_test.cabol"' \
  '"theorems": ["INTEGER-ARITHMETIC-FUNCTION-OPERANDS-ARE-ACTIONABLE"]' \
  '"leanName": "integer_arithmetic_function_operands_are_actionable"'

echo -e "${GREEN}✓ CABOL Blaster integer-arithmetic-function theorem fixture generation${NC}"

integer_arithmetic_accepts_src="test/contracts/blaster_integer_arithmetic_function_accepts_theorem_test.cabol"
integer_arithmetic_accepts_uplc="$TMPDIR/blaster_integer_arithmetic_function_accepts_theorem_test.uplc"
integer_arithmetic_accepts_project="$TMPDIR/blaster-integer-arithmetic-function-accepts"
integer_arithmetic_accepts_spec="$integer_arithmetic_accepts_project/CabolBlaster/Spec.lean"
integer_arithmetic_accepts_theorems="$integer_arithmetic_accepts_project/CabolBlaster/Theorems.lean"
integer_arithmetic_accepts_manifest="$integer_arithmetic_accepts_project/manifest.json"

"$CABOL" compile "$integer_arithmetic_accepts_src" -o "$integer_arithmetic_accepts_uplc" --blaster "$integer_arithmetic_accepts_project" >/dev/null

for path in \
  "$integer_arithmetic_accepts_project/lakefile.lean" \
  "$integer_arithmetic_accepts_project/lean-toolchain" \
  "$integer_arithmetic_accepts_project/CabolBlaster.lean" \
  "$integer_arithmetic_accepts_project/artifacts/blaster_integer_arithmetic_function_accepts_theorem_test.uplc" \
  "$integer_arithmetic_accepts_project/artifacts/blaster_integer_arithmetic_function_accepts_theorem_test.flat" \
  "$integer_arithmetic_accepts_project/artifacts/blaster_integer_arithmetic_function_accepts_theorem_test.single-cbor.hex" \
  "$integer_arithmetic_accepts_spec" \
  "$integer_arithmetic_accepts_theorems" \
  "$integer_arithmetic_accepts_manifest"
do
  require_nonempty_file "$path" "Blaster integer-arithmetic accepts"
done

require_text "$integer_arithmetic_accepts_spec" "integer-arithmetic accepts Spec.lean" \
  'def cabolInteger_function_divide_integer_deadline_timestamp__2_ (ctx : ScriptContext) : Integer :=' \
  '(match divideInteger (cabolInteger_deadline_timestamp ctx) (2) with' \
  '| .ok value => value' \
  '| .error _ => 0)' \
  'def cabolInteger_function_quotient_integer_deadline_timestamp__function_length_bytestring_beneficiary_pkh__ (ctx : ScriptContext) : Integer :=' \
  '(match quotientInteger (cabolInteger_deadline_timestamp ctx) (cabolInteger_function_length_bytestring_beneficiary_pkh_ ctx) with' \
  'def cabolInteger_function_remainder_integer_deadline_timestamp__97_ (ctx : ScriptContext) : Integer :=' \
  '(match remainderInteger (cabolInteger_deadline_timestamp ctx) (97) with' \
  'def cabolInteger_function_mod_integer_function_data_constr_tag_vesting_redeemer___2_ (ctx : ScriptContext) : Integer :=' \
  '(match modInteger (cabolInteger_function_data_constr_tag_vesting_redeemer_ ctx) (2) with' \
  'addInteger (cabolInteger_function_divide_integer_deadline_timestamp__2_ ctx) (cabolInteger_function_quotient_integer_deadline_timestamp__function_length_bytestring_beneficiary_pkh__ ctx)' \
  'subtractInteger (cabolInteger_function_remainder_integer_deadline_timestamp__97_ ctx) (1)' \
  'multiplyInteger (cabolInteger_function_mod_integer_function_data_constr_tag_vesting_redeemer___2_ ctx) (2)'

require_text "$integer_arithmetic_accepts_theorems" "integer-arithmetic accepts Theorems.lean" \
  'theorem integer_arithmetic_function_predicate_accepts' \
  'TRANSACTION FEE IS LESS THAN FUNCTION ADD-INTEGER(FUNCTION DIVIDE-INTEGER(DEADLINE-TIMESTAMP, 2), FUNCTION QUOTIENT-INTEGER(DEADLINE-TIMESTAMP, FUNCTION LENGTH-BYTESTRING(BENEFICIARY-PKH))) AND VALIDITY-RANGE START IS AFTER FUNCTION SUBTRACT-INTEGER(FUNCTION REMAINDER-INTEGER(DEADLINE-TIMESTAMP, 97), 1) AND VALIDITY-RANGE END IS BEFORE FUNCTION MULTIPLY-INTEGER(FUNCTION MOD-INTEGER(FUNCTION DATA-CONSTR-TAG(VESTING-REDEEMER), 2), 2) THEN SCRIPT ACCEPTS' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.lessThan (cabolInteger_function_add_integer_function_divide_integer_deadline_timestamp__2___function_quotient_integer_deadline_timestamp__function_length_bytestring_beneficiary_pkh___ ctx) ctx' \
  'cabolValidityRangeStartAfter (cabolInteger_function_subtract_integer_function_remainder_integer_deadline_timestamp__97___1_ ctx) ctx' \
  'cabolValidityRangeEndBefore (cabolInteger_function_multiply_integer_function_mod_integer_function_data_constr_tag_vesting_redeemer___2___2_ ctx) ctx' \
  'isSuccessful (applied_blaster_integer_arithmetic_function_accepts_theorem_test.prop ctx)'

require_text "$integer_arithmetic_accepts_manifest" "integer-arithmetic accepts manifest" \
  '"contract": "BLASTER-INTEGER-ARITHMETIC-FUNCTION-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_integer_arithmetic_function_accepts_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_integer_arithmetic_function_accepts_theorem_test.cabol"' \
  '"theorems": ["INTEGER-ARITHMETIC-FUNCTION-PREDICATE-ACCEPTS"]' \
  '"leanName": "integer_arithmetic_function_predicate_accepts"' \
  '"direction": "predicates-imply-accepts"'

echo -e "${GREEN}✓ CABOL Blaster integer-arithmetic accepts theorem fixture generation${NC}"

data_wrapper_function_src="test/contracts/blaster_data_wrapper_function_theorem_test.cabol"
data_wrapper_function_uplc="$TMPDIR/blaster_data_wrapper_function_theorem_test.uplc"
data_wrapper_function_project="$TMPDIR/blaster-data-wrapper-function"
data_wrapper_function_spec="$data_wrapper_function_project/CabolBlaster/Spec.lean"
data_wrapper_function_theorems="$data_wrapper_function_project/CabolBlaster/Theorems.lean"
data_wrapper_function_manifest="$data_wrapper_function_project/manifest.json"

"$CABOL" compile "$data_wrapper_function_src" -o "$data_wrapper_function_uplc" --blaster "$data_wrapper_function_project" >/dev/null

for path in \
  "$data_wrapper_function_project/lakefile.lean" \
  "$data_wrapper_function_project/lean-toolchain" \
  "$data_wrapper_function_project/CabolBlaster.lean" \
  "$data_wrapper_function_project/artifacts/blaster_data_wrapper_function_theorem_test.uplc" \
  "$data_wrapper_function_project/artifacts/blaster_data_wrapper_function_theorem_test.flat" \
  "$data_wrapper_function_project/artifacts/blaster_data_wrapper_function_theorem_test.single-cbor.hex" \
  "$data_wrapper_function_spec" \
  "$data_wrapper_function_theorems" \
  "$data_wrapper_function_manifest"
do
  require_nonempty_file "$path" "Blaster data-wrapper-function"
done

require_text "$data_wrapper_function_spec" "data-wrapper-function Spec.lean" \
  'def cabolUnIData : Data -> Integer' \
  'def cabolUnBData : Data -> CurrencySymbol' \
  'def cabolData_function_i_data_deadline_timestamp_ (ctx : ScriptContext) : Data :=' \
  'Data.I (cabolInteger_deadline_timestamp ctx)' \
  'def cabolData_function_b_data_beneficiary_pkh_ (ctx : ScriptContext) : Data :=' \
  'Data.B (cabolBytes_beneficiary_pkh ctx)' \
  'def cabolInteger_function_un_i_data_vesting_redeemer_ (ctx : ScriptContext) : Integer :=' \
  'cabolUnIData (cabolData_vesting_redeemer ctx)' \
  'def cabolPubKeyHash_function_un_b_data_vesting_redeemer_ (ctx : ScriptContext) : PubKeyHash :=' \
  'cabolUnBData (cabolData_vesting_redeemer ctx)'

reject_text "$data_wrapper_function_spec" "data-wrapper-function Spec.lean" \
  'opaque cabolData_function_i_data_deadline_timestamp_' \
  'opaque cabolPubKeyHash_function_un_b_data_vesting_redeemer_'

require_text "$data_wrapper_function_theorems" "data-wrapper-function Theorems.lean" \
  'theorem data_wrapper_function_operands_are_actionable' \
  'SCRIPT ACCEPTS THEN CURRENT-REDEEMER IS FUNCTION I-DATA(DEADLINE-TIMESTAMP)' \
  'cabolCurrentRedeemerIs (cabolData_function_i_data_deadline_timestamp_ ctx) ctx' \
  'cabolCurrentDatumIs (cabolData_function_b_data_beneficiary_pkh_ ctx) ctx' \
  'cabolValidityRangeStartAfter (cabolInteger_function_un_i_data_vesting_redeemer_ ctx) ctx' \
  'cabolTxSignedByBounded 10 (cabolPubKeyHash_function_un_b_data_vesting_redeemer_ ctx) ctx'

require_text "$data_wrapper_function_manifest" "data-wrapper-function manifest" \
  '"contract": "BLASTER-DATA-WRAPPER-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_data_wrapper_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_data_wrapper_function_theorem_test.cabol"' \
  '"theorems": ["DATA-WRAPPER-FUNCTION-OPERANDS-ARE-ACTIONABLE"]' \
  '"leanName": "data_wrapper_function_operands_are_actionable"'

echo -e "${GREEN}✓ CABOL Blaster data-wrapper-function theorem fixture generation${NC}"

data_wrapper_function_accepts_src="test/contracts/blaster_data_wrapper_function_accepts_theorem_test.cabol"
data_wrapper_function_accepts_uplc="$TMPDIR/blaster_data_wrapper_function_accepts_theorem_test.uplc"
data_wrapper_function_accepts_project="$TMPDIR/blaster-data-wrapper-function-accepts"
data_wrapper_function_accepts_spec="$data_wrapper_function_accepts_project/CabolBlaster/Spec.lean"
data_wrapper_function_accepts_theorems="$data_wrapper_function_accepts_project/CabolBlaster/Theorems.lean"
data_wrapper_function_accepts_manifest="$data_wrapper_function_accepts_project/manifest.json"

"$CABOL" compile "$data_wrapper_function_accepts_src" -o "$data_wrapper_function_accepts_uplc" --blaster "$data_wrapper_function_accepts_project" >/dev/null

for path in \
  "$data_wrapper_function_accepts_project/lakefile.lean" \
  "$data_wrapper_function_accepts_project/lean-toolchain" \
  "$data_wrapper_function_accepts_project/CabolBlaster.lean" \
  "$data_wrapper_function_accepts_project/artifacts/blaster_data_wrapper_function_accepts_theorem_test.uplc" \
  "$data_wrapper_function_accepts_project/artifacts/blaster_data_wrapper_function_accepts_theorem_test.flat" \
  "$data_wrapper_function_accepts_project/artifacts/blaster_data_wrapper_function_accepts_theorem_test.single-cbor.hex" \
  "$data_wrapper_function_accepts_spec" \
  "$data_wrapper_function_accepts_theorems" \
  "$data_wrapper_function_accepts_manifest"
do
  require_nonempty_file "$path" "Blaster data-wrapper-function accepts"
done

require_text "$data_wrapper_function_accepts_spec" "data-wrapper-function accepts Spec.lean" \
  'def cabolUnIData : Data -> Integer' \
  'def cabolUnBData : Data -> CurrencySymbol' \
  'def cabolData_function_i_data_deadline_timestamp_ (ctx : ScriptContext) : Data :=' \
  'Data.I (cabolInteger_deadline_timestamp ctx)' \
  'def cabolData_function_b_data_beneficiary_pkh_ (ctx : ScriptContext) : Data :=' \
  'Data.B (cabolBytes_beneficiary_pkh ctx)' \
  'def cabolInteger_function_un_i_data_vesting_redeemer_ (ctx : ScriptContext) : Integer :=' \
  'cabolUnIData (cabolData_vesting_redeemer ctx)' \
  'def cabolPubKeyHash_function_un_b_data_vesting_redeemer_ (ctx : ScriptContext) : PubKeyHash :=' \
  'cabolUnBData (cabolData_vesting_redeemer ctx)'

reject_text "$data_wrapper_function_accepts_spec" "data-wrapper-function accepts Spec.lean" \
  'opaque cabolData_function_i_data_deadline_timestamp_' \
  'opaque cabolPubKeyHash_function_un_b_data_vesting_redeemer_'

require_text "$data_wrapper_function_accepts_theorems" "data-wrapper-function accepts Theorems.lean" \
  'theorem data_wrapper_function_predicate_accepts' \
  'CURRENT-REDEEMER IS FUNCTION I-DATA(DEADLINE-TIMESTAMP) AND CURRENT-DATUM IS FUNCTION B-DATA(BENEFICIARY-PKH) AND VALIDITY-RANGE START IS AFTER FUNCTION UN-I-DATA(VESTING-REDEEMER) AND TRANSACTION SIGNED BY FUNCTION UN-B-DATA(VESTING-REDEEMER) THEN SCRIPT ACCEPTS' \
  'cabolCurrentRedeemerIs (cabolData_function_i_data_deadline_timestamp_ ctx) ctx' \
  'cabolCurrentDatumIs (cabolData_function_b_data_beneficiary_pkh_ ctx) ctx' \
  'cabolValidityRangeStartAfter (cabolInteger_function_un_i_data_vesting_redeemer_ ctx) ctx' \
  'cabolTxSignedBy (cabolPubKeyHash_function_un_b_data_vesting_redeemer_ ctx) ctx' \
  'isSuccessful (applied_blaster_data_wrapper_function_accepts_theorem_test.prop ctx)'

require_text "$data_wrapper_function_accepts_manifest" "data-wrapper-function accepts manifest" \
  '"contract": "BLASTER-DATA-WRAPPER-FUNCTION-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_data_wrapper_function_accepts_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_data_wrapper_function_accepts_theorem_test.cabol"' \
  '"theorems": ["DATA-WRAPPER-FUNCTION-PREDICATE-ACCEPTS"]' \
  '"leanName": "data_wrapper_function_predicate_accepts"' \
  '"direction": "predicates-imply-accepts"'

echo -e "${GREEN}✓ CABOL Blaster data-wrapper-function accepts theorem fixture generation${NC}"

list_data_function_src="test/contracts/blaster_list_data_function_theorem_test.cabol"
list_data_function_uplc="$TMPDIR/blaster_list_data_function_theorem_test.uplc"
list_data_function_project="$TMPDIR/blaster-list-data-function"
list_data_function_spec="$list_data_function_project/CabolBlaster/Spec.lean"
list_data_function_theorems="$list_data_function_project/CabolBlaster/Theorems.lean"
list_data_function_manifest="$list_data_function_project/manifest.json"

"$CABOL" compile "$list_data_function_src" -o "$list_data_function_uplc" --blaster "$list_data_function_project" >/dev/null

for path in \
  "$list_data_function_project/lakefile.lean" \
  "$list_data_function_project/lean-toolchain" \
  "$list_data_function_project/CabolBlaster.lean" \
  "$list_data_function_project/artifacts/blaster_list_data_function_theorem_test.uplc" \
  "$list_data_function_project/artifacts/blaster_list_data_function_theorem_test.flat" \
  "$list_data_function_project/artifacts/blaster_list_data_function_theorem_test.single-cbor.hex" \
  "$list_data_function_spec" \
  "$list_data_function_theorems" \
  "$list_data_function_manifest"
do
  require_nonempty_file "$path" "Blaster list-data-function"
done

require_text "$list_data_function_spec" "list-data-function Spec.lean" \
  'def cabolData_function_b_data_beneficiary_pkh_ (ctx : ScriptContext) : Data :=' \
  'Data.B (cabolBytes_beneficiary_pkh ctx)' \
  'def cabolData_function_i_data_deadline_timestamp_ (ctx : ScriptContext) : Data :=' \
  'Data.I (cabolInteger_deadline_timestamp ctx)' \
  'def cabolData_function_list_data_beneficiary_pkh__deadline_timestamp__function_i_data_deadline_timestamp___function_b_data_beneficiary_pkh__ (ctx : ScriptContext) : Data :=' \
  'Data.List [cabolData_beneficiary_pkh ctx, cabolData_deadline_timestamp ctx, cabolData_function_i_data_deadline_timestamp_ ctx, cabolData_function_b_data_beneficiary_pkh_ ctx]'

reject_text "$list_data_function_spec" "list-data-function Spec.lean" \
  'opaque cabolData_function_list_data_beneficiary_pkh__deadline_timestamp__function_i_data_deadline_timestamp___function_b_data_beneficiary_pkh__'

require_text "$list_data_function_theorems" "list-data-function Theorems.lean" \
  'theorem list_data_function_operands_are_actionable' \
  'CURRENT-REDEEMER IS FUNCTION LIST-DATA(BENEFICIARY-PKH, DEADLINE-TIMESTAMP, FUNCTION I-DATA(DEADLINE-TIMESTAMP), FUNCTION B-DATA(BENEFICIARY-PKH)) THEN SCRIPT ACCEPTS' \
  'cabolCurrentRedeemerIs (cabolData_function_list_data_beneficiary_pkh__deadline_timestamp__function_i_data_deadline_timestamp___function_b_data_beneficiary_pkh__ ctx) ctx' \
  'isSuccessful (applied_blaster_list_data_function_theorem_test.prop ctx)'

require_text "$list_data_function_manifest" "list-data-function manifest" \
  '"contract": "BLASTER-LIST-DATA-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_list_data_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_list_data_function_theorem_test.cabol"' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "CURRENT-REDEEMER IS FUNCTION LIST-DATA(BENEFICIARY-PKH, DEADLINE-TIMESTAMP, FUNCTION I-DATA(DEADLINE-TIMESTAMP), FUNCTION B-DATA(BENEFICIARY-PKH)) THEN SCRIPT ACCEPTS"' \
  '"leanName": "list_data_function_operands_are_actionable"'

echo -e "${GREEN}✓ CABOL Blaster list-data-function theorem fixture generation${NC}"

constr_data_function_src="test/contracts/blaster_constr_data_function_theorem_test.cabol"
constr_data_function_uplc="$TMPDIR/blaster_constr_data_function_theorem_test.uplc"
constr_data_function_project="$TMPDIR/blaster-constr-data-function"
constr_data_function_spec="$constr_data_function_project/CabolBlaster/Spec.lean"
constr_data_function_theorems="$constr_data_function_project/CabolBlaster/Theorems.lean"
constr_data_function_manifest="$constr_data_function_project/manifest.json"

"$CABOL" compile "$constr_data_function_src" -o "$constr_data_function_uplc" --blaster "$constr_data_function_project" >/dev/null

for path in \
  "$constr_data_function_project/lakefile.lean" \
  "$constr_data_function_project/lean-toolchain" \
  "$constr_data_function_project/CabolBlaster.lean" \
  "$constr_data_function_project/artifacts/blaster_constr_data_function_theorem_test.uplc" \
  "$constr_data_function_project/artifacts/blaster_constr_data_function_theorem_test.flat" \
  "$constr_data_function_project/artifacts/blaster_constr_data_function_theorem_test.single-cbor.hex" \
  "$constr_data_function_spec" \
  "$constr_data_function_theorems" \
  "$constr_data_function_manifest"
do
  require_nonempty_file "$path" "Blaster constr-data-function"
done

require_text "$constr_data_function_spec" "constr-data-function Spec.lean" \
  'def cabolDataListFields : Data -> List Data' \
  '| Data.List fields => fields' \
  'def cabolData_function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp___function_b_data_beneficiary_pkh__ (ctx : ScriptContext) : Data :=' \
  'Data.List [cabolData_beneficiary_pkh ctx, cabolData_function_i_data_deadline_timestamp_ ctx, cabolData_function_b_data_beneficiary_pkh_ ctx]' \
  'def cabolData_function_constr_data_2__function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp___function_b_data_beneficiary_pkh___ (ctx : ScriptContext) : Data :=' \
  'Data.Constr (2) (cabolDataListFields (cabolData_function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp___function_b_data_beneficiary_pkh__ ctx))'

reject_text "$constr_data_function_spec" "constr-data-function Spec.lean" \
  'opaque cabolData_function_constr_data_2__function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp___function_b_data_beneficiary_pkh___'

require_text "$constr_data_function_theorems" "constr-data-function Theorems.lean" \
  'theorem constr_data_function_operands_are_actionable' \
  'CURRENT-REDEEMER IS FUNCTION CONSTR-DATA(2, FUNCTION LIST-DATA(BENEFICIARY-PKH, FUNCTION I-DATA(DEADLINE-TIMESTAMP), FUNCTION B-DATA(BENEFICIARY-PKH))) THEN SCRIPT ACCEPTS' \
  'cabolCurrentRedeemerIs (cabolData_function_constr_data_2__function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp___function_b_data_beneficiary_pkh___ ctx) ctx' \
  'isSuccessful (applied_blaster_constr_data_function_theorem_test.prop ctx)'

require_text "$constr_data_function_manifest" "constr-data-function manifest" \
  '"contract": "BLASTER-CONSTR-DATA-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_constr_data_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_constr_data_function_theorem_test.cabol"' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "CURRENT-REDEEMER IS FUNCTION CONSTR-DATA(2, FUNCTION LIST-DATA(BENEFICIARY-PKH, FUNCTION I-DATA(DEADLINE-TIMESTAMP), FUNCTION B-DATA(BENEFICIARY-PKH))) THEN SCRIPT ACCEPTS"' \
  '"leanName": "constr_data_function_operands_are_actionable"'

echo -e "${GREEN}✓ CABOL Blaster constr-data-function theorem fixture generation${NC}"

list_accessor_function_src="test/contracts/blaster_list_accessor_function_theorem_test.cabol"
list_accessor_function_uplc="$TMPDIR/blaster_list_accessor_function_theorem_test.uplc"
list_accessor_function_project="$TMPDIR/blaster-list-accessor-function"
list_accessor_function_spec="$list_accessor_function_project/CabolBlaster/Spec.lean"
list_accessor_function_theorems="$list_accessor_function_project/CabolBlaster/Theorems.lean"
list_accessor_function_manifest="$list_accessor_function_project/manifest.json"

"$CABOL" compile "$list_accessor_function_src" -o "$list_accessor_function_uplc" --blaster "$list_accessor_function_project" >/dev/null

for path in \
  "$list_accessor_function_project/lakefile.lean" \
  "$list_accessor_function_project/lean-toolchain" \
  "$list_accessor_function_project/CabolBlaster.lean" \
  "$list_accessor_function_project/artifacts/blaster_list_accessor_function_theorem_test.uplc" \
  "$list_accessor_function_project/artifacts/blaster_list_accessor_function_theorem_test.flat" \
  "$list_accessor_function_project/artifacts/blaster_list_accessor_function_theorem_test.single-cbor.hex" \
  "$list_accessor_function_spec" \
  "$list_accessor_function_theorems" \
  "$list_accessor_function_manifest"
do
  require_nonempty_file "$path" "Blaster list-accessor-function"
done

require_text "$list_accessor_function_spec" "list-accessor-function Spec.lean" \
  'def cabolDataListHead : Data -> Data' \
  '| Data.List (head :: _) => head' \
  'def cabolDataListTail : Data -> Data' \
  '| Data.List (_ :: tail) => Data.List tail' \
  'def cabolDataListNull : Data -> Bool' \
  '| Data.List [] => true' \
  'def cabolData_function_head_list_function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp___ (ctx : ScriptContext) : Data :=' \
  'cabolDataListHead (cabolData_function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp__ ctx)' \
  'def cabolData_function_tail_list_function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp___ (ctx : ScriptContext) : Data :=' \
  'cabolDataListTail (cabolData_function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp__ ctx)'

reject_text "$list_accessor_function_spec" "list-accessor-function Spec.lean" \
  'opaque cabolData_function_head_list_function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp___'

require_text "$list_accessor_function_theorems" "list-accessor-function Theorems.lean" \
  'theorem list_accessor_function_operands_are_actionable' \
  'CURRENT-REDEEMER IS FUNCTION HEAD-LIST(FUNCTION LIST-DATA(BENEFICIARY-PKH, FUNCTION I-DATA(DEADLINE-TIMESTAMP))) AND CURRENT-DATUM IS FUNCTION TAIL-LIST(FUNCTION LIST-DATA(BENEFICIARY-PKH, FUNCTION I-DATA(DEADLINE-TIMESTAMP))) AND FUNCTION NULL-LIST(FUNCTION TAIL-LIST(FUNCTION LIST-DATA(BENEFICIARY-PKH))) IS TRUE THEN SCRIPT ACCEPTS' \
  'cabolCurrentRedeemerIs (cabolData_function_head_list_function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp___ ctx) ctx' \
  'cabolCurrentDatumIs (cabolData_function_tail_list_function_list_data_beneficiary_pkh__function_i_data_deadline_timestamp___ ctx) ctx' \
  'cabolBoolHolds (cabolDataListNull (cabolData_function_tail_list_function_list_data_beneficiary_pkh__ ctx))' \
  'isSuccessful (applied_blaster_list_accessor_function_theorem_test.prop ctx)'

require_text "$list_accessor_function_manifest" "list-accessor-function manifest" \
  '"contract": "BLASTER-LIST-ACCESSOR-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_list_accessor_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_list_accessor_function_theorem_test.cabol"' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "CURRENT-REDEEMER IS FUNCTION HEAD-LIST(FUNCTION LIST-DATA(BENEFICIARY-PKH, FUNCTION I-DATA(DEADLINE-TIMESTAMP))) AND CURRENT-DATUM IS FUNCTION TAIL-LIST(FUNCTION LIST-DATA(BENEFICIARY-PKH, FUNCTION I-DATA(DEADLINE-TIMESTAMP))) AND FUNCTION NULL-LIST(FUNCTION TAIL-LIST(FUNCTION LIST-DATA(BENEFICIARY-PKH))) IS TRUE THEN SCRIPT ACCEPTS"' \
  '"leanName": "list_accessor_function_operands_are_actionable"'

echo -e "${GREEN}✓ CABOL Blaster list-accessor-function theorem fixture generation${NC}"

integer_to_bytestring_function_src="test/contracts/blaster_integer_to_bytestring_function_theorem_test.cabol"
integer_to_bytestring_function_uplc="$TMPDIR/blaster_integer_to_bytestring_function_theorem_test.uplc"
integer_to_bytestring_function_project="$TMPDIR/blaster-integer-to-bytestring-function"
integer_to_bytestring_function_spec="$integer_to_bytestring_function_project/CabolBlaster/Spec.lean"
integer_to_bytestring_function_theorems="$integer_to_bytestring_function_project/CabolBlaster/Theorems.lean"
integer_to_bytestring_function_manifest="$integer_to_bytestring_function_project/manifest.json"

"$CABOL" compile "$integer_to_bytestring_function_src" -o "$integer_to_bytestring_function_uplc" --blaster "$integer_to_bytestring_function_project" >/dev/null

for path in \
  "$integer_to_bytestring_function_project/lakefile.lean" \
  "$integer_to_bytestring_function_project/lean-toolchain" \
  "$integer_to_bytestring_function_project/CabolBlaster.lean" \
  "$integer_to_bytestring_function_project/artifacts/blaster_integer_to_bytestring_function_theorem_test.uplc" \
  "$integer_to_bytestring_function_project/artifacts/blaster_integer_to_bytestring_function_theorem_test.flat" \
  "$integer_to_bytestring_function_project/artifacts/blaster_integer_to_bytestring_function_theorem_test.single-cbor.hex" \
  "$integer_to_bytestring_function_spec" \
  "$integer_to_bytestring_function_theorems" \
  "$integer_to_bytestring_function_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster integer-to-bytestring-function artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'import PlutusCore.Bitwise' \
  'open PlutusCore.Bitwise (byteStringToInteger integerToByteString replicateByte andByteString orByteString xorByteString complementByteString shiftByteString rotateByteString readBit writeBits)' \
  'def cabolInteger_function_data_constr_field_int_expected_redeemer_of_spend_redeemer__0_ (ctx : ScriptContext) : Integer :=' \
  'cabolDataConstrFieldInteger (cabolData_expected_redeemer_of_spend_redeemer ctx) 0' \
  'def cabolInteger_function_length_bytestring_beneficiary_pkh_ (ctx : ScriptContext) : Integer :=' \
  'lengthOfByteString (cabolBytes_beneficiary_pkh ctx)' \
  'def cabolScriptHash_function_integer_to_bytestring_true__8__function_data_constr_field_int_expected_redeemer_of_spend_redeemer__0__ (ctx : ScriptContext) : ScriptHash :=' \
  'match integerToByteString true (8) (cabolInteger_function_data_constr_field_int_expected_redeemer_of_spend_redeemer__0_ ctx) with' \
  'def cabolBytes_function_integer_to_bytestring_true__8__function_data_constr_field_int_expected_redeemer_of_spend_redeemer__0__ (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolScriptHash_function_sha_256_function_integer_to_bytestring_true__8__function_data_constr_field_int_expected_redeemer_of_spend_redeemer__0___ (ctx : ScriptContext) : ScriptHash :=' \
  'sha2_256 (cabolBytes_function_integer_to_bytestring_true__8__function_data_constr_field_int_expected_redeemer_of_spend_redeemer__0__ ctx)' \
  'def cabolPubKeyHash_function_integer_to_bytestring_false__function_length_bytestring_beneficiary_pkh___7_ (ctx : ScriptContext) : PubKeyHash :=' \
  'match integerToByteString false (cabolInteger_function_length_bytestring_beneficiary_pkh_ ctx) (7) with' \
  '| .ok value => value' \
  '| .error _ => ""'
do
  if ! grep -qF -- "$expected" "$integer_to_bytestring_function_spec"; then
    echo -e "${RED}missing integer-to-bytestring-function Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$integer_to_bytestring_function_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem integer_derived_bytes_accept' \
  'OUTPUTS AT SCRIPT-HASH FUNCTION INTEGER-TO-BYTESTRING(TRUE, 8, FUNCTION DATA-CONSTR-FIELD-INT(EXPECTED-REDEEMER OF SPEND-REDEEMER, 0)) COUNT 1 AND OUTPUTS AT SCRIPT-HASH FUNCTION SHA-256(FUNCTION INTEGER-TO-BYTESTRING(TRUE, 8, FUNCTION DATA-CONSTR-FIELD-INT(EXPECTED-REDEEMER OF SPEND-REDEEMER, 0))) COUNT 1 AND TRANSACTION SIGNED BY FUNCTION INTEGER-TO-BYTESTRING(FALSE, FUNCTION LENGTH-BYTESTRING(BENEFICIARY-PKH), 7) THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashCount (cabolScriptHash_function_integer_to_bytestring_true__8__function_data_constr_field_int_expected_redeemer_of_spend_redeemer__0__ ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashCount (cabolScriptHash_function_sha_256_function_integer_to_bytestring_true__8__function_data_constr_field_int_expected_redeemer_of_spend_redeemer__0___ ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolTxSignedBy (cabolPubKeyHash_function_integer_to_bytestring_false__function_length_bytestring_beneficiary_pkh___7_ ctx) ctx ->'
do
  if ! grep -qF -- "$expected" "$integer_to_bytestring_function_theorems"; then
    echo -e "${RED}missing integer-to-bytestring-function Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$integer_to_bytestring_function_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-INTEGER-TO-BYTESTRING-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_integer_to_bytestring_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_integer_to_bytestring_function_theorem_test.cabol"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH FUNCTION INTEGER-TO-BYTESTRING(TRUE, 8, FUNCTION DATA-CONSTR-FIELD-INT(EXPECTED-REDEEMER OF SPEND-REDEEMER, 0)) COUNT 1 AND OUTPUTS AT SCRIPT-HASH FUNCTION SHA-256(FUNCTION INTEGER-TO-BYTESTRING(TRUE, 8, FUNCTION DATA-CONSTR-FIELD-INT(EXPECTED-REDEEMER OF SPEND-REDEEMER, 0))) COUNT 1 AND TRANSACTION SIGNED BY FUNCTION INTEGER-TO-BYTESTRING(FALSE, FUNCTION LENGTH-BYTESTRING(BENEFICIARY-PKH), 7) THEN SCRIPT ACCEPTS"' \
  '"leanName": "integer_derived_bytes_accept"'
do
  if ! grep -qF -- "$expected" "$integer_to_bytestring_function_manifest"; then
    echo -e "${RED}missing integer-to-bytestring-function manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$integer_to_bytestring_function_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster integer-to-bytestring-function theorem fixture generation${NC}"

construct_bytes_function_src="test/contracts/blaster_construct_bytes_function_theorem_test.cabol"
construct_bytes_function_uplc="$TMPDIR/blaster_construct_bytes_function_theorem_test.uplc"
construct_bytes_function_project="$TMPDIR/blaster-construct-bytes-function"
construct_bytes_function_spec="$construct_bytes_function_project/CabolBlaster/Spec.lean"
construct_bytes_function_theorems="$construct_bytes_function_project/CabolBlaster/Theorems.lean"
construct_bytes_function_manifest="$construct_bytes_function_project/manifest.json"

"$CABOL" compile "$construct_bytes_function_src" -o "$construct_bytes_function_uplc" --blaster "$construct_bytes_function_project" >/dev/null

for path in \
  "$construct_bytes_function_project/lakefile.lean" \
  "$construct_bytes_function_project/lean-toolchain" \
  "$construct_bytes_function_project/CabolBlaster.lean" \
  "$construct_bytes_function_project/artifacts/blaster_construct_bytes_function_theorem_test.uplc" \
  "$construct_bytes_function_project/artifacts/blaster_construct_bytes_function_theorem_test.flat" \
  "$construct_bytes_function_project/artifacts/blaster_construct_bytes_function_theorem_test.single-cbor.hex" \
  "$construct_bytes_function_spec" \
  "$construct_bytes_function_theorems" \
  "$construct_bytes_function_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster construct-bytes-function artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'import PlutusCore.ByteString' \
  'import PlutusCore.Bitwise' \
  'open PlutusCore.ByteString (appendByteString lengthOfByteString indexByteString sliceByteString consByteStringV2 equalsByteString lessThanByteString lessThanEqualsByteString)' \
  'open PlutusCore.Bitwise (byteStringToInteger integerToByteString replicateByte andByteString orByteString xorByteString complementByteString shiftByteString rotateByteString readBit writeBits)' \
  'def cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'appendByteString ("aa") (cabolBytes_beneficiary_pkh ctx)' \
  'def cabolInteger_function_data_constr_field_int_expected_redeemer_of_spend_redeemer__0_ (ctx : ScriptContext) : Integer :=' \
  'cabolDataConstrFieldInteger (cabolData_expected_redeemer_of_spend_redeemer ctx) 0' \
  'def cabolInteger_function_length_bytestring_beneficiary_pkh_ (ctx : ScriptContext) : Integer :=' \
  'lengthOfByteString (cabolBytes_beneficiary_pkh ctx)' \
  'def cabolScriptHash_function_cons_bytestring_function_data_constr_field_int_expected_redeemer_of_spend_redeemer__0___function_append_bytestring__aa___beneficiary_pkh__ (ctx : ScriptContext) : ScriptHash :=' \
  'match consByteStringV2 (cabolInteger_function_data_constr_field_int_expected_redeemer_of_spend_redeemer__0_ ctx) (cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ ctx) with' \
  'def cabolPubKeyHash_function_replicate_byte_function_length_bytestring_beneficiary_pkh___7_ (ctx : ScriptContext) : PubKeyHash :=' \
  'match replicateByte (cabolInteger_function_length_bytestring_beneficiary_pkh_ ctx) (7) with' \
  '| .ok value => value' \
  '| .error _ => ""'
do
  if ! grep -qF -- "$expected" "$construct_bytes_function_spec"; then
    echo -e "${RED}missing construct-bytes-function Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$construct_bytes_function_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem constructed_bytes_accept' \
  'OUTPUTS AT SCRIPT-HASH FUNCTION CONS-BYTESTRING(FUNCTION DATA-CONSTR-FIELD-INT(EXPECTED-REDEEMER OF SPEND-REDEEMER, 0), FUNCTION APPEND-BYTESTRING("aa", BENEFICIARY-PKH)) COUNT 1 AND TRANSACTION SIGNED BY FUNCTION REPLICATE-BYTE(FUNCTION LENGTH-BYTESTRING(BENEFICIARY-PKH), 7) THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashCount (cabolScriptHash_function_cons_bytestring_function_data_constr_field_int_expected_redeemer_of_spend_redeemer__0___function_append_bytestring__aa___beneficiary_pkh__ ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolTxSignedBy (cabolPubKeyHash_function_replicate_byte_function_length_bytestring_beneficiary_pkh___7_ ctx) ctx ->'
do
  if ! grep -qF -- "$expected" "$construct_bytes_function_theorems"; then
    echo -e "${RED}missing construct-bytes-function Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$construct_bytes_function_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-CONSTRUCT-BYTES-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_construct_bytes_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_construct_bytes_function_theorem_test.cabol"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH FUNCTION CONS-BYTESTRING(FUNCTION DATA-CONSTR-FIELD-INT(EXPECTED-REDEEMER OF SPEND-REDEEMER, 0), FUNCTION APPEND-BYTESTRING(\"aa\", BENEFICIARY-PKH)) COUNT 1 AND TRANSACTION SIGNED BY FUNCTION REPLICATE-BYTE(FUNCTION LENGTH-BYTESTRING(BENEFICIARY-PKH), 7) THEN SCRIPT ACCEPTS"' \
  '"leanName": "constructed_bytes_accept"'
do
  if ! grep -qF -- "$expected" "$construct_bytes_function_manifest"; then
    echo -e "${RED}missing construct-bytes-function manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$construct_bytes_function_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster construct-bytes-function theorem fixture generation${NC}"

slice_bytestring_function_src="test/contracts/blaster_slice_bytestring_function_theorem_test.cabol"
slice_bytestring_function_uplc="$TMPDIR/blaster_slice_bytestring_function_theorem_test.uplc"
slice_bytestring_function_project="$TMPDIR/blaster-slice-bytestring-function"
slice_bytestring_function_spec="$slice_bytestring_function_project/CabolBlaster/Spec.lean"
slice_bytestring_function_theorems="$slice_bytestring_function_project/CabolBlaster/Theorems.lean"
slice_bytestring_function_manifest="$slice_bytestring_function_project/manifest.json"

"$CABOL" compile "$slice_bytestring_function_src" -o "$slice_bytestring_function_uplc" --blaster "$slice_bytestring_function_project" >/dev/null

for path in \
  "$slice_bytestring_function_project/lakefile.lean" \
  "$slice_bytestring_function_project/lean-toolchain" \
  "$slice_bytestring_function_project/CabolBlaster.lean" \
  "$slice_bytestring_function_project/artifacts/blaster_slice_bytestring_function_theorem_test.uplc" \
  "$slice_bytestring_function_project/artifacts/blaster_slice_bytestring_function_theorem_test.flat" \
  "$slice_bytestring_function_project/artifacts/blaster_slice_bytestring_function_theorem_test.single-cbor.hex" \
  "$slice_bytestring_function_spec" \
  "$slice_bytestring_function_theorems" \
  "$slice_bytestring_function_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster slice-bytestring-function artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'import PlutusCore.ByteString' \
  'open PlutusCore.ByteString (appendByteString lengthOfByteString indexByteString sliceByteString consByteStringV2 equalsByteString lessThanByteString lessThanEqualsByteString)' \
  'def cabolInteger_start_offset_of_spend_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolInteger_function_length_bytestring_beneficiary_pkh_ (ctx : ScriptContext) : Integer :=' \
  'def cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolScriptHash_function_slice_bytestring_start_offset_of_spend_redeemer__function_length_bytestring_beneficiary_pkh___function_append_bytestring__aa___beneficiary_pkh__ (ctx : ScriptContext) : ScriptHash :=' \
  'sliceByteString (cabolInteger_start_offset_of_spend_redeemer ctx) (cabolInteger_function_length_bytestring_beneficiary_pkh_ ctx) (cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ ctx)' \
  'def cabolInteger_signer_length_of_spend_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolBytes_signer_bytes_of_spend_redeemer (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolPubKeyHash_function_slice_bytestring_0__signer_length_of_spend_redeemer__signer_bytes_of_spend_redeemer_ (ctx : ScriptContext) : PubKeyHash :=' \
  'sliceByteString (0) (cabolInteger_signer_length_of_spend_redeemer ctx) (cabolBytes_signer_bytes_of_spend_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$slice_bytestring_function_spec"; then
    echo -e "${RED}missing slice-bytestring-function Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$slice_bytestring_function_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem sliced_bytes_accept' \
  'OUTPUTS AT SCRIPT-HASH FUNCTION SLICE-BYTESTRING(START-OFFSET OF SPEND-REDEEMER, FUNCTION LENGTH-BYTESTRING(BENEFICIARY-PKH), FUNCTION APPEND-BYTESTRING("aa", BENEFICIARY-PKH)) COUNT 1 AND TRANSACTION SIGNED BY FUNCTION SLICE-BYTESTRING(0, SIGNER-LENGTH OF SPEND-REDEEMER, SIGNER-BYTES OF SPEND-REDEEMER) THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashCount (cabolScriptHash_function_slice_bytestring_start_offset_of_spend_redeemer__function_length_bytestring_beneficiary_pkh___function_append_bytestring__aa___beneficiary_pkh__ ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1)' \
  'cabolTxSignedBy (cabolPubKeyHash_function_slice_bytestring_0__signer_length_of_spend_redeemer__signer_bytes_of_spend_redeemer_ ctx) ctx ->'
do
  if ! grep -qF -- "$expected" "$slice_bytestring_function_theorems"; then
    echo -e "${RED}missing slice-bytestring-function Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$slice_bytestring_function_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-SLICE-BYTESTRING-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_slice_bytestring_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_slice_bytestring_function_theorem_test.cabol"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH FUNCTION SLICE-BYTESTRING(START-OFFSET OF SPEND-REDEEMER, FUNCTION LENGTH-BYTESTRING(BENEFICIARY-PKH), FUNCTION APPEND-BYTESTRING(\"aa\", BENEFICIARY-PKH)) COUNT 1 AND TRANSACTION SIGNED BY FUNCTION SLICE-BYTESTRING(0, SIGNER-LENGTH OF SPEND-REDEEMER, SIGNER-BYTES OF SPEND-REDEEMER) THEN SCRIPT ACCEPTS"' \
  '"leanName": "sliced_bytes_accept"'
do
  if ! grep -qF -- "$expected" "$slice_bytestring_function_manifest"; then
    echo -e "${RED}missing slice-bytestring-function manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$slice_bytestring_function_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster slice-bytestring-function theorem fixture generation${NC}"

bitwise_bytestring_function_src="test/contracts/blaster_bitwise_bytestring_function_theorem_test.cabol"
bitwise_bytestring_function_uplc="$TMPDIR/blaster_bitwise_bytestring_function_theorem_test.uplc"
bitwise_bytestring_function_project="$TMPDIR/blaster-bitwise-bytestring-function"
bitwise_bytestring_function_spec="$bitwise_bytestring_function_project/CabolBlaster/Spec.lean"
bitwise_bytestring_function_theorems="$bitwise_bytestring_function_project/CabolBlaster/Theorems.lean"
bitwise_bytestring_function_manifest="$bitwise_bytestring_function_project/manifest.json"

"$CABOL" compile "$bitwise_bytestring_function_src" -o "$bitwise_bytestring_function_uplc" --blaster "$bitwise_bytestring_function_project" >/dev/null

for path in \
  "$bitwise_bytestring_function_project/lakefile.lean" \
  "$bitwise_bytestring_function_project/lean-toolchain" \
  "$bitwise_bytestring_function_project/CabolBlaster.lean" \
  "$bitwise_bytestring_function_project/artifacts/blaster_bitwise_bytestring_function_theorem_test.uplc" \
  "$bitwise_bytestring_function_project/artifacts/blaster_bitwise_bytestring_function_theorem_test.flat" \
  "$bitwise_bytestring_function_project/artifacts/blaster_bitwise_bytestring_function_theorem_test.single-cbor.hex" \
  "$bitwise_bytestring_function_spec" \
  "$bitwise_bytestring_function_theorems" \
  "$bitwise_bytestring_function_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster bitwise-bytestring-function artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'open PlutusCore.Bitwise (byteStringToInteger integerToByteString replicateByte andByteString orByteString xorByteString complementByteString shiftByteString rotateByteString readBit writeBits)' \
  'def cabolBytes_mask_bytes_of_spend_redeemer (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolInteger_shift_amount_of_spend_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolInteger_bit_index_of_spend_redeemer (ctx : ScriptContext) : Integer :=' \
  'complementByteString ((cabolBytes_beneficiary_pkh ctx).data)' \
  'orByteString true ((cabolBytes_beneficiary_pkh ctx).data) ("bb")' \
  'rotateByteString ((cabolBytes_beneficiary_pkh ctx).data) (1)' \
  'shiftByteString ((cabolBytes_function_complement_bytestring_beneficiary_pkh_ ctx).data) (cabolInteger_shift_amount_of_spend_redeemer ctx)' \
  'xorByteString false ((cabolBytes_function_or_bytestring_true__beneficiary_pkh___bb__ ctx).data) ((cabolBytes_beneficiary_pkh ctx).data)' \
  '(match writeBits ((cabolBytes_function_replicate_byte_2__255_ ctx).data) [cabolInteger_bit_index_of_spend_redeemer ctx] false with' \
  'andByteString true ((cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ ctx).data) ((cabolBytes_mask_bytes_of_spend_redeemer ctx).data)'
do
  if ! grep -qF -- "$expected" "$bitwise_bytestring_function_spec"; then
    echo -e "${RED}missing bitwise-bytestring-function Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bitwise_bytestring_function_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem bitwise_bytes_accept' \
  'OUTPUTS AT SCRIPT-HASH FUNCTION AND-BYTESTRING(TRUE, FUNCTION APPEND-BYTESTRING("aa", BENEFICIARY-PKH), MASK-BYTES OF SPEND-REDEEMER) COUNT 1 AND OUTPUTS AT SCRIPT-HASH "abcd" WITH DATUM-HASH FUNCTION BLAKE2B-256(FUNCTION SHIFT-BYTESTRING(FUNCTION COMPLEMENT-BYTESTRING(BENEFICIARY-PKH), SHIFT-AMOUNT OF SPEND-REDEEMER)) COUNT 1 AND OUTPUTS AT SCRIPT-HASH "abcd" CONTAINING ASSET FUNCTION ROTATE-BYTESTRING(BENEFICIARY-PKH, 1) FUNCTION WRITE-BIT-BYTESTRING(FUNCTION REPLICATE-BYTE(2, 255), BIT-INDEX OF SPEND-REDEEMER, FALSE) COUNT 1 AND TRANSACTION SIGNED BY FUNCTION XOR-BYTESTRING(FALSE, FUNCTION OR-BYTESTRING(TRUE, BENEFICIARY-PKH, "bb"), BENEFICIARY-PKH) THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashCount (cabolScriptHash_function_and_bytestring_true__function_append_bytestring__aa___beneficiary_pkh___mask_bytes_of_spend_redeemer_ ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1)' \
  'cabolOutputsAtScriptHashDatumHashCount "abcd" (cabolDatumHash_function_blake2b_256_function_shift_bytestring_function_complement_bytestring_beneficiary_pkh___shift_amount_of_spend_redeemer__ ctx) ctx.scriptContextTxInfo.txInfoOutputs' \
  'cabolTxSignedBy (cabolPubKeyHash_function_xor_bytestring_false__function_or_bytestring_true__beneficiary_pkh___bb____beneficiary_pkh_ ctx) ctx ->'
do
  if ! grep -qF -- "$expected" "$bitwise_bytestring_function_theorems"; then
    echo -e "${RED}missing bitwise-bytestring-function Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bitwise_bytestring_function_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-BITWISE-BYTESTRING-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_bitwise_bytestring_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_bitwise_bytestring_function_theorem_test.cabol"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH FUNCTION AND-BYTESTRING(TRUE, FUNCTION APPEND-BYTESTRING(\"aa\", BENEFICIARY-PKH), MASK-BYTES OF SPEND-REDEEMER) COUNT 1 AND OUTPUTS AT SCRIPT-HASH \"abcd\" WITH DATUM-HASH FUNCTION BLAKE2B-256(FUNCTION SHIFT-BYTESTRING(FUNCTION COMPLEMENT-BYTESTRING(BENEFICIARY-PKH), SHIFT-AMOUNT OF SPEND-REDEEMER)) COUNT 1 AND OUTPUTS AT SCRIPT-HASH \"abcd\" CONTAINING ASSET FUNCTION ROTATE-BYTESTRING(BENEFICIARY-PKH, 1) FUNCTION WRITE-BIT-BYTESTRING(FUNCTION REPLICATE-BYTE(2, 255), BIT-INDEX OF SPEND-REDEEMER, FALSE) COUNT 1 AND TRANSACTION SIGNED BY FUNCTION XOR-BYTESTRING(FALSE, FUNCTION OR-BYTESTRING(TRUE, BENEFICIARY-PKH, \"bb\"), BENEFICIARY-PKH) THEN SCRIPT ACCEPTS"' \
  '"leanName": "bitwise_bytes_accept"'
do
  if ! grep -qF -- "$expected" "$bitwise_bytestring_function_manifest"; then
    echo -e "${RED}missing bitwise-bytestring-function manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$bitwise_bytestring_function_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster bitwise-bytestring-function theorem fixture generation${NC}"

bool_function_predicate_src="test/contracts/blaster_bool_function_predicate_theorem_test.cabol"
bool_function_predicate_uplc="$TMPDIR/blaster_bool_function_predicate_theorem_test.uplc"
bool_function_predicate_project="$TMPDIR/blaster-bool-function-predicate"
bool_function_predicate_spec="$bool_function_predicate_project/CabolBlaster/Spec.lean"
bool_function_predicate_theorems="$bool_function_predicate_project/CabolBlaster/Theorems.lean"
bool_function_predicate_manifest="$bool_function_predicate_project/manifest.json"

"$CABOL" compile "$bool_function_predicate_src" -o "$bool_function_predicate_uplc" --blaster "$bool_function_predicate_project" >/dev/null

for path in \
  "$bool_function_predicate_project/lakefile.lean" \
  "$bool_function_predicate_project/lean-toolchain" \
  "$bool_function_predicate_project/CabolBlaster.lean" \
  "$bool_function_predicate_project/artifacts/blaster_bool_function_predicate_theorem_test.uplc" \
  "$bool_function_predicate_project/artifacts/blaster_bool_function_predicate_theorem_test.flat" \
  "$bool_function_predicate_project/artifacts/blaster_bool_function_predicate_theorem_test.single-cbor.hex" \
  "$bool_function_predicate_spec" \
  "$bool_function_predicate_theorems" \
  "$bool_function_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster bool-function-predicate artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'open PlutusCore.Bitwise (byteStringToInteger integerToByteString replicateByte andByteString orByteString xorByteString complementByteString shiftByteString rotateByteString readBit writeBits)' \
  'def cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'appendByteString ("aa") (cabolBytes_beneficiary_pkh ctx)' \
  'def cabolBytes_mask_bytes_of_spend_redeemer (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolInteger_bit_index_of_spend_redeemer (ctx : ScriptContext) : Integer :='
do
  if ! grep -qF -- "$expected" "$bool_function_predicate_spec"; then
    echo -e "${RED}missing bool-function-predicate Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bool_function_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem bit_predicates_imply_accepts' \
  'FUNCTION TEST-BIT-BYTESTRING(FUNCTION APPEND-BYTESTRING("aa", BENEFICIARY-PKH), BIT-INDEX OF SPEND-REDEEMER) IS TRUE AND FUNCTION TEST-BIT-BYTESTRING(MASK-BYTES OF SPEND-REDEEMER, 0) IS FALSE THEN SCRIPT ACCEPTS' \
  'match PlutusCore.Bitwise.readBit ((cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ ctx).data) (cabolInteger_bit_index_of_spend_redeemer ctx) with' \
  '| .ok value => cabolBoolHolds value' \
  'match PlutusCore.Bitwise.readBit ((cabolBytes_mask_bytes_of_spend_redeemer ctx).data) (0) with' \
  '| .ok value => if value then False else True' \
  '| .error _ => False' \
  'isSuccessful (applied_blaster_bool_function_predicate_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$bool_function_predicate_theorems"; then
    echo -e "${RED}missing bool-function-predicate Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bool_function_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-BOOL-FUNCTION-PREDICATE-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_bool_function_predicate_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_bool_function_predicate_theorem_test.cabol"' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "FUNCTION TEST-BIT-BYTESTRING(FUNCTION APPEND-BYTESTRING(\"aa\", BENEFICIARY-PKH), BIT-INDEX OF SPEND-REDEEMER) IS TRUE AND FUNCTION TEST-BIT-BYTESTRING(MASK-BYTES OF SPEND-REDEEMER, 0) IS FALSE THEN SCRIPT ACCEPTS"' \
  '"leanName": "bit_predicates_imply_accepts"'
do
  if ! grep -qF -- "$expected" "$bool_function_predicate_manifest"; then
    echo -e "${RED}missing bool-function-predicate manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$bool_function_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster bool-function-predicate theorem fixture generation${NC}"

bytestring_bool_function_predicate_src="test/contracts/blaster_bytestring_bool_function_predicate_theorem_test.cabol"
bytestring_bool_function_predicate_uplc="$TMPDIR/blaster_bytestring_bool_function_predicate_theorem_test.uplc"
bytestring_bool_function_predicate_project="$TMPDIR/blaster-bytestring-bool-function-predicate"
bytestring_bool_function_predicate_spec="$bytestring_bool_function_predicate_project/CabolBlaster/Spec.lean"
bytestring_bool_function_predicate_theorems="$bytestring_bool_function_predicate_project/CabolBlaster/Theorems.lean"
bytestring_bool_function_predicate_manifest="$bytestring_bool_function_predicate_project/manifest.json"

"$CABOL" compile "$bytestring_bool_function_predicate_src" -o "$bytestring_bool_function_predicate_uplc" --blaster "$bytestring_bool_function_predicate_project" >/dev/null

for path in \
  "$bytestring_bool_function_predicate_project/lakefile.lean" \
  "$bytestring_bool_function_predicate_project/lean-toolchain" \
  "$bytestring_bool_function_predicate_project/CabolBlaster.lean" \
  "$bytestring_bool_function_predicate_project/artifacts/blaster_bytestring_bool_function_predicate_theorem_test.uplc" \
  "$bytestring_bool_function_predicate_project/artifacts/blaster_bytestring_bool_function_predicate_theorem_test.flat" \
  "$bytestring_bool_function_predicate_project/artifacts/blaster_bytestring_bool_function_predicate_theorem_test.single-cbor.hex" \
  "$bytestring_bool_function_predicate_spec" \
  "$bytestring_bool_function_predicate_theorems" \
  "$bytestring_bool_function_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster bytestring-bool-function-predicate artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'open PlutusCore.ByteString (appendByteString lengthOfByteString indexByteString sliceByteString consByteStringV2 equalsByteString lessThanByteString lessThanEqualsByteString)' \
  'def cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'appendByteString ("aa") (cabolBytes_beneficiary_pkh ctx)' \
  'def cabolBytes_mask_bytes_of_spend_redeemer (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolBytes_function_append_bytestring_beneficiary_pkh___ff__ (ctx : ScriptContext) : CurrencySymbol :=' \
  'appendByteString (cabolBytes_beneficiary_pkh ctx) ("ff")'
do
  if ! grep -qF -- "$expected" "$bytestring_bool_function_predicate_spec"; then
    echo -e "${RED}missing bytestring-bool-function-predicate Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bytestring_bool_function_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem bytestring_predicates_imply_accepts' \
  'FUNCTION EQ-BYTESTRING(FUNCTION APPEND-BYTESTRING("aa", BENEFICIARY-PKH), FUNCTION APPEND-BYTESTRING("aa", BENEFICIARY-PKH)) IS TRUE AND FUNCTION LESS-THAN-BYTESTRING(MASK-BYTES OF SPEND-REDEEMER, BENEFICIARY-PKH) IS FALSE AND FUNCTION LESS-THAN-EQUALS-BYTESTRING(BENEFICIARY-PKH, FUNCTION APPEND-BYTESTRING(BENEFICIARY-PKH, "ff")) IS TRUE THEN SCRIPT ACCEPTS' \
  'cabolBoolHolds (equalsByteString (cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ ctx) (cabolBytes_function_append_bytestring__aa___beneficiary_pkh_ ctx))' \
  'if lessThanByteString (cabolBytes_mask_bytes_of_spend_redeemer ctx) (cabolBytes_beneficiary_pkh ctx) then False else True' \
  'cabolBoolHolds (lessThanEqualsByteString (cabolBytes_beneficiary_pkh ctx) (cabolBytes_function_append_bytestring_beneficiary_pkh___ff__ ctx))' \
  'isSuccessful (applied_blaster_bytestring_bool_function_predicate_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$bytestring_bool_function_predicate_theorems"; then
    echo -e "${RED}missing bytestring-bool-function-predicate Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bytestring_bool_function_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-BYTESTRING-BOOL-FUNCTION-PREDICATE-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_bytestring_bool_function_predicate_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_bytestring_bool_function_predicate_theorem_test.cabol"' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "FUNCTION EQ-BYTESTRING(FUNCTION APPEND-BYTESTRING(\"aa\", BENEFICIARY-PKH), FUNCTION APPEND-BYTESTRING(\"aa\", BENEFICIARY-PKH)) IS TRUE AND FUNCTION LESS-THAN-BYTESTRING(MASK-BYTES OF SPEND-REDEEMER, BENEFICIARY-PKH) IS FALSE AND FUNCTION LESS-THAN-EQUALS-BYTESTRING(BENEFICIARY-PKH, FUNCTION APPEND-BYTESTRING(BENEFICIARY-PKH, \"ff\")) IS TRUE THEN SCRIPT ACCEPTS"' \
  '"leanName": "bytestring_predicates_imply_accepts"'
do
  if ! grep -qF -- "$expected" "$bytestring_bool_function_predicate_manifest"; then
    echo -e "${RED}missing bytestring-bool-function-predicate manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$bytestring_bool_function_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster bytestring-bool-function-predicate theorem fixture generation${NC}"

bytes_alias_function_src="test/contracts/blaster_bytes_alias_function_theorem_test.cabol"
bytes_alias_function_uplc="$TMPDIR/blaster_bytes_alias_function_theorem_test.uplc"
bytes_alias_function_project="$TMPDIR/blaster-bytes-alias-function"
bytes_alias_function_spec="$bytes_alias_function_project/CabolBlaster/Spec.lean"
bytes_alias_function_theorems="$bytes_alias_function_project/CabolBlaster/Theorems.lean"
bytes_alias_function_manifest="$bytes_alias_function_project/manifest.json"

"$CABOL" compile "$bytes_alias_function_src" -o "$bytes_alias_function_uplc" --blaster "$bytes_alias_function_project" >/dev/null

for path in \
  "$bytes_alias_function_project/lakefile.lean" \
  "$bytes_alias_function_project/lean-toolchain" \
  "$bytes_alias_function_project/CabolBlaster.lean" \
  "$bytes_alias_function_project/artifacts/blaster_bytes_alias_function_theorem_test.uplc" \
  "$bytes_alias_function_project/artifacts/blaster_bytes_alias_function_theorem_test.flat" \
  "$bytes_alias_function_project/artifacts/blaster_bytes_alias_function_theorem_test.single-cbor.hex" \
  "$bytes_alias_function_spec" \
  "$bytes_alias_function_theorems" \
  "$bytes_alias_function_manifest"
do
  require_nonempty_file "$path" "Blaster bytes-alias-function"
done

require_text "$bytes_alias_function_spec" "bytes-alias-function Spec.lean" \
  'def cabolBytes_function_append_bytes__aa___beneficiary_pkh_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolInteger_function_bytes_to_integer_true__function_append_bytes__aa___beneficiary_pkh__ (ctx : ScriptContext) : Integer :=' \
  'def cabolInteger_function_length_bytes_beneficiary_pkh_ (ctx : ScriptContext) : Integer :=' \
  'def cabolBytes_function_slice_bytes_0__1__beneficiary_pkh_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolBytes_function_cons_bytes_1__beneficiary_pkh_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolBytes_function_integer_to_bytes_false__function_length_bytes_beneficiary_pkh___7_ (ctx : ScriptContext) : CurrencySymbol :='

require_text "$bytes_alias_function_theorems" "bytes-alias-function Theorems.lean" \
  'theorem bytes_alias_functions_are_actionable' \
  'FUNCTION BYTES-TO-INTEGER(TRUE, FUNCTION APPEND-BYTES("aa", BENEFICIARY-PKH))' \
  'FUNCTION TEST-BIT-BYTES(FUNCTION APPEND-BYTES("aa", BENEFICIARY-PKH), FUNCTION LENGTH-BYTES(BENEFICIARY-PKH)) IS TRUE' \
  'FUNCTION EQ-BYTES(FUNCTION SLICE-BYTES(0, 1, BENEFICIARY-PKH), FUNCTION CONS-BYTES(1, BENEFICIARY-PKH)) IS FALSE' \
  'FUNCTION LE-BYTES(BENEFICIARY-PKH, FUNCTION INTEGER-TO-BYTES(FALSE, FUNCTION LENGTH-BYTES(BENEFICIARY-PKH), 7)) IS TRUE' \
  'isSuccessful (applied_blaster_bytes_alias_function_theorem_test.prop ctx)'

require_text "$bytes_alias_function_manifest" "bytes-alias-function manifest" \
  '"contract": "BLASTER-BYTES-ALIAS-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_bytes_alias_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_bytes_alias_function_theorem_test.cabol"' \
  '"direction": "predicates-imply-accepts"' \
  '"leanName": "bytes_alias_functions_are_actionable"'

echo -e "${GREEN}✓ CABOL Blaster bytes-alias-function theorem fixture generation${NC}"

integer_bool_function_predicate_src="test/contracts/blaster_integer_bool_function_predicate_theorem_test.cabol"
integer_bool_function_predicate_uplc="$TMPDIR/blaster_integer_bool_function_predicate_theorem_test.uplc"
integer_bool_function_predicate_project="$TMPDIR/blaster-integer-bool-function-predicate"
integer_bool_function_predicate_spec="$integer_bool_function_predicate_project/CabolBlaster/Spec.lean"
integer_bool_function_predicate_theorems="$integer_bool_function_predicate_project/CabolBlaster/Theorems.lean"
integer_bool_function_predicate_manifest="$integer_bool_function_predicate_project/manifest.json"

"$CABOL" compile "$integer_bool_function_predicate_src" -o "$integer_bool_function_predicate_uplc" --blaster "$integer_bool_function_predicate_project" >/dev/null

for path in \
  "$integer_bool_function_predicate_project/lakefile.lean" \
  "$integer_bool_function_predicate_project/lean-toolchain" \
  "$integer_bool_function_predicate_project/CabolBlaster.lean" \
  "$integer_bool_function_predicate_project/artifacts/blaster_integer_bool_function_predicate_theorem_test.uplc" \
  "$integer_bool_function_predicate_project/artifacts/blaster_integer_bool_function_predicate_theorem_test.flat" \
  "$integer_bool_function_predicate_project/artifacts/blaster_integer_bool_function_predicate_theorem_test.single-cbor.hex" \
  "$integer_bool_function_predicate_spec" \
  "$integer_bool_function_predicate_theorems" \
  "$integer_bool_function_predicate_manifest"
do
  require_nonempty_file "$path" "Blaster integer-bool-function-predicate"
done

require_text "$integer_bool_function_predicate_spec" "integer-bool-function-predicate Spec.lean" \
  'open PlutusCore.Integer (Integer addInteger subtractInteger multiplyInteger divideInteger quotientInteger remainderInteger modInteger)' \
  'def cabolInteger_function_length_bytestring_beneficiary_pkh_ (ctx : ScriptContext) : Integer :=' \
  'lengthOfByteString (cabolBytes_beneficiary_pkh ctx)' \
  'def cabolInteger_lower_bound_of_spend_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolInteger_upper_bound_of_spend_redeemer (ctx : ScriptContext) : Integer :='

reject_text "$integer_bool_function_predicate_spec" "integer-bool-function-predicate Spec.lean" \
  'opaque cabolInteger_function_length_bytestring_beneficiary_pkh_'

require_text "$integer_bool_function_predicate_theorems" "integer-bool-function-predicate Theorems.lean" \
  'theorem integer_predicates_imply_accepts' \
  'FUNCTION EQ-INTEGER(FUNCTION LENGTH-BYTESTRING(BENEFICIARY-PKH), FUNCTION LENGTH-BYTESTRING(BENEFICIARY-PKH)) IS TRUE AND FUNCTION LESS-THAN-INTEGER(LOWER-BOUND OF SPEND-REDEEMER, DEADLINE-TIMESTAMP) IS TRUE AND FUNCTION EQ-INTEGER(LOWER-BOUND OF SPEND-REDEEMER, UPPER-BOUND OF SPEND-REDEEMER) IS FALSE AND FUNCTION LE-INTEGER(DEADLINE-TIMESTAMP, UPPER-BOUND OF SPEND-REDEEMER) IS FALSE THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInteger_function_length_bytestring_beneficiary_pkh_ ctx) (cabolInteger_function_length_bytestring_beneficiary_pkh_ ctx)' \
  'cabolBoolHolds (PlutusCore.Integer.lessThanInteger (cabolInteger_lower_bound_of_spend_redeemer ctx) (cabolInteger_deadline_timestamp ctx))' \
  'Not (cabolIntegerEquals (cabolInteger_lower_bound_of_spend_redeemer ctx) (cabolInteger_upper_bound_of_spend_redeemer ctx))' \
  'if PlutusCore.Integer.lessThanEqualsInteger (cabolInteger_deadline_timestamp ctx) (cabolInteger_upper_bound_of_spend_redeemer ctx) then False else True' \
  'isSuccessful (applied_blaster_integer_bool_function_predicate_theorem_test.prop ctx)'

require_text "$integer_bool_function_predicate_manifest" "integer-bool-function-predicate manifest" \
  '"contract": "BLASTER-INTEGER-BOOL-FUNCTION-PREDICATE-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_integer_bool_function_predicate_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_integer_bool_function_predicate_theorem_test.cabol"' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "FUNCTION EQ-INTEGER(FUNCTION LENGTH-BYTESTRING(BENEFICIARY-PKH), FUNCTION LENGTH-BYTESTRING(BENEFICIARY-PKH)) IS TRUE AND FUNCTION LESS-THAN-INTEGER(LOWER-BOUND OF SPEND-REDEEMER, DEADLINE-TIMESTAMP) IS TRUE AND FUNCTION EQ-INTEGER(LOWER-BOUND OF SPEND-REDEEMER, UPPER-BOUND OF SPEND-REDEEMER) IS FALSE AND FUNCTION LE-INTEGER(DEADLINE-TIMESTAMP, UPPER-BOUND OF SPEND-REDEEMER) IS FALSE THEN SCRIPT ACCEPTS"' \
  '"leanName": "integer_predicates_imply_accepts"'

echo -e "${GREEN}✓ CABOL Blaster integer-bool-function-predicate theorem fixture generation${NC}"

data_bool_function_predicate_src="test/contracts/blaster_data_bool_function_predicate_theorem_test.cabol"
data_bool_function_predicate_uplc="$TMPDIR/blaster_data_bool_function_predicate_theorem_test.uplc"
data_bool_function_predicate_project="$TMPDIR/blaster-data-bool-function-predicate"
data_bool_function_predicate_spec="$data_bool_function_predicate_project/CabolBlaster/Spec.lean"
data_bool_function_predicate_theorems="$data_bool_function_predicate_project/CabolBlaster/Theorems.lean"
data_bool_function_predicate_manifest="$data_bool_function_predicate_project/manifest.json"

"$CABOL" compile "$data_bool_function_predicate_src" -o "$data_bool_function_predicate_uplc" --blaster "$data_bool_function_predicate_project" >/dev/null

for path in \
  "$data_bool_function_predicate_project/lakefile.lean" \
  "$data_bool_function_predicate_project/lean-toolchain" \
  "$data_bool_function_predicate_project/CabolBlaster.lean" \
  "$data_bool_function_predicate_project/artifacts/blaster_data_bool_function_predicate_theorem_test.uplc" \
  "$data_bool_function_predicate_project/artifacts/blaster_data_bool_function_predicate_theorem_test.flat" \
  "$data_bool_function_predicate_project/artifacts/blaster_data_bool_function_predicate_theorem_test.single-cbor.hex" \
  "$data_bool_function_predicate_spec" \
  "$data_bool_function_predicate_theorems" \
  "$data_bool_function_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster data-bool-function-predicate artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'import PlutusCore.Data' \
  'def cabolData_spend_redeemer (ctx : ScriptContext) : Data :=' \
  'ctx.scriptContextRedeemer' \
  'def cabolData_function_data_constr_field_data_spend_redeemer__0_ (ctx : ScriptContext) : Data :=' \
  'cabolDataConstrFieldData (cabolData_spend_redeemer ctx) 0' \
  'def cabolData_expected_data_of_spend_redeemer (ctx : ScriptContext) : Data :=' \
  'def cabolData_function_sha_256_beneficiary_pkh_of_spend_datum_ (ctx : ScriptContext) : Data :=' \
  'Data.B (sha2_256 (cabolBytes_beneficiary_pkh_of_spend_datum ctx))' \
  'def cabolData_function_data_constr_tag_spend_redeemer_ (ctx : ScriptContext) : Data :=' \
  'Data.I (cabolDataConstrTag (cabolData_spend_redeemer ctx))'
do
  if ! grep -qF -- "$expected" "$data_bool_function_predicate_spec"; then
    echo -e "${RED}missing data-bool-function-predicate Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$data_bool_function_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem data_boolean_function_predicates_are_actionable' \
  'FUNCTION EQUALS-DATA(SPEND-REDEEMER, SPEND-REDEEMER) IS TRUE AND FUNCTION EQ-DATA(FUNCTION DATA-CONSTR-FIELD-DATA(SPEND-REDEEMER, 0), EXPECTED-DATA OF SPEND-REDEEMER) IS FALSE AND FUNCTION EQUALS-DATA(FUNCTION SHA-256(BENEFICIARY-PKH OF SPEND-DATUM), "hash") IS FALSE AND FUNCTION EQ-DATA(FUNCTION DATA-CONSTR-TAG(SPEND-REDEEMER), 0) IS FALSE THEN SCRIPT ACCEPTS' \
  'cabolBoolHolds (equalsData (cabolData_spend_redeemer ctx) (cabolData_spend_redeemer ctx))' \
  'if equalsData (cabolData_function_data_constr_field_data_spend_redeemer__0_ ctx) (cabolData_expected_data_of_spend_redeemer ctx) then False else True' \
  'if equalsData (cabolData_function_sha_256_beneficiary_pkh_of_spend_datum_ ctx) (Data.B "hash") then False else True' \
  'if equalsData (cabolData_function_data_constr_tag_spend_redeemer_ ctx) (Data.I 0) then False else True' \
  'isSuccessful (applied_blaster_data_bool_function_predicate_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$data_bool_function_predicate_theorems"; then
    echo -e "${RED}missing data-bool-function-predicate Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$data_bool_function_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-DATA-BOOL-FUNCTION-PREDICATE-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_data_bool_function_predicate_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_data_bool_function_predicate_theorem_test.cabol"' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "FUNCTION EQUALS-DATA(SPEND-REDEEMER, SPEND-REDEEMER) IS TRUE AND FUNCTION EQ-DATA(FUNCTION DATA-CONSTR-FIELD-DATA(SPEND-REDEEMER, 0), EXPECTED-DATA OF SPEND-REDEEMER) IS FALSE AND FUNCTION EQUALS-DATA(FUNCTION SHA-256(BENEFICIARY-PKH OF SPEND-DATUM), \"hash\") IS FALSE AND FUNCTION EQ-DATA(FUNCTION DATA-CONSTR-TAG(SPEND-REDEEMER), 0) IS FALSE THEN SCRIPT ACCEPTS"' \
  '"leanName": "data_boolean_function_predicates_are_actionable"'
do
  if ! grep -qF -- "$expected" "$data_bool_function_predicate_manifest"; then
    echo -e "${RED}missing data-bool-function-predicate manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$data_bool_function_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster data-bool-function-predicate theorem fixture generation${NC}"

signature_bool_function_predicate_src="test/contracts/blaster_signature_bool_function_predicate_theorem_test.cabol"
signature_bool_function_predicate_uplc="$TMPDIR/blaster_signature_bool_function_predicate_theorem_test.uplc"
signature_bool_function_predicate_project="$TMPDIR/blaster-signature-bool-function-predicate"
signature_bool_function_predicate_spec="$signature_bool_function_predicate_project/CabolBlaster/Spec.lean"
signature_bool_function_predicate_theorems="$signature_bool_function_predicate_project/CabolBlaster/Theorems.lean"
signature_bool_function_predicate_manifest="$signature_bool_function_predicate_project/manifest.json"

"$CABOL" compile "$signature_bool_function_predicate_src" -o "$signature_bool_function_predicate_uplc" --blaster "$signature_bool_function_predicate_project" >/dev/null

for path in \
  "$signature_bool_function_predicate_project/lakefile.lean" \
  "$signature_bool_function_predicate_project/lean-toolchain" \
  "$signature_bool_function_predicate_project/CabolBlaster.lean" \
  "$signature_bool_function_predicate_project/artifacts/blaster_signature_bool_function_predicate_theorem_test.uplc" \
  "$signature_bool_function_predicate_project/artifacts/blaster_signature_bool_function_predicate_theorem_test.flat" \
  "$signature_bool_function_predicate_project/artifacts/blaster_signature_bool_function_predicate_theorem_test.single-cbor.hex" \
  "$signature_bool_function_predicate_spec" \
  "$signature_bool_function_predicate_theorems" \
  "$signature_bool_function_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster signature-bool-function-predicate artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'import PlutusCore.Crypto.Ed25519' \
  'import PlutusCore.Crypto.Secp256k1' \
  'def cabolBytes_beneficiary_pkh (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolBytes_message_bytes_of_spend_redeemer (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolBytes_ed25519_sig_of_spend_redeemer (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolBytes_ecdsa_pk_of_spend_redeemer (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolBytes_ecdsa_sig_of_spend_redeemer (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolBytes_schnorr_pk_of_spend_redeemer (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolBytes_schnorr_sig_of_spend_redeemer (ctx : ScriptContext) : CurrencySymbol :='
do
  if ! grep -qF -- "$expected" "$signature_bool_function_predicate_spec"; then
    echo -e "${RED}missing signature-bool-function-predicate Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$signature_bool_function_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem signature_predicates_imply_accepts' \
  'FUNCTION VERIFY-ED25519(BENEFICIARY-PKH, MESSAGE-BYTES OF SPEND-REDEEMER, ED25519-SIG OF SPEND-REDEEMER) IS TRUE AND FUNCTION VERIFY-ECDSA-SECP256K1-SIGNATURE(ECDSA-PK OF SPEND-REDEEMER, MESSAGE-BYTES OF SPEND-REDEEMER, ECDSA-SIG OF SPEND-REDEEMER) IS FALSE AND FUNCTION VERIFY-SCHNORR-SECP256K1-SIGNATURE(SCHNORR-PK OF SPEND-REDEEMER, MESSAGE-BYTES OF SPEND-REDEEMER, SCHNORR-SIG OF SPEND-REDEEMER) IS TRUE THEN SCRIPT ACCEPTS' \
  'match PlutusCore.Crypto.Ed25519.verifyEd25519Signature (cabolBytes_beneficiary_pkh ctx) (cabolBytes_message_bytes_of_spend_redeemer ctx) (cabolBytes_ed25519_sig_of_spend_redeemer ctx) with' \
  '| .ok value => cabolBoolHolds value' \
  'match PlutusCore.Crypto.Secp256k1.verifyEcdsaSecp256k1Signature (cabolBytes_ecdsa_pk_of_spend_redeemer ctx) (cabolBytes_message_bytes_of_spend_redeemer ctx) (cabolBytes_ecdsa_sig_of_spend_redeemer ctx) with' \
  '| .ok value => if value then False else True' \
  'match PlutusCore.Crypto.Secp256k1.verifySchnorrSecp256k1Signature (cabolBytes_schnorr_pk_of_spend_redeemer ctx) (cabolBytes_message_bytes_of_spend_redeemer ctx) (cabolBytes_schnorr_sig_of_spend_redeemer ctx) with' \
  '| .error _ => False' \
  'isSuccessful (applied_blaster_signature_bool_function_predicate_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$signature_bool_function_predicate_theorems"; then
    echo -e "${RED}missing signature-bool-function-predicate Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$signature_bool_function_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-SIGNATURE-BOOL-FUNCTION-PREDICATE-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_signature_bool_function_predicate_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_signature_bool_function_predicate_theorem_test.cabol"' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "FUNCTION VERIFY-ED25519(BENEFICIARY-PKH, MESSAGE-BYTES OF SPEND-REDEEMER, ED25519-SIG OF SPEND-REDEEMER) IS TRUE AND FUNCTION VERIFY-ECDSA-SECP256K1-SIGNATURE(ECDSA-PK OF SPEND-REDEEMER, MESSAGE-BYTES OF SPEND-REDEEMER, ECDSA-SIG OF SPEND-REDEEMER) IS FALSE AND FUNCTION VERIFY-SCHNORR-SECP256K1-SIGNATURE(SCHNORR-PK OF SPEND-REDEEMER, MESSAGE-BYTES OF SPEND-REDEEMER, SCHNORR-SIG OF SPEND-REDEEMER) IS TRUE THEN SCRIPT ACCEPTS"' \
  '"leanName": "signature_predicates_imply_accepts"'
do
  if ! grep -qF -- "$expected" "$signature_bool_function_predicate_manifest"; then
    echo -e "${RED}missing signature-bool-function-predicate manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$signature_bool_function_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster signature-bool-function-predicate theorem fixture generation${NC}"

bls_bool_function_predicate_src="test/contracts/blaster_bls_bool_function_predicate_theorem_test.cabol"
bls_bool_function_predicate_uplc="$TMPDIR/blaster_bls_bool_function_predicate_theorem_test.uplc"
bls_bool_function_predicate_project="$TMPDIR/blaster-bls-bool-function-predicate"
bls_bool_function_predicate_spec="$bls_bool_function_predicate_project/CabolBlaster/Spec.lean"
bls_bool_function_predicate_theorems="$bls_bool_function_predicate_project/CabolBlaster/Theorems.lean"
bls_bool_function_predicate_manifest="$bls_bool_function_predicate_project/manifest.json"

"$CABOL" compile "$bls_bool_function_predicate_src" -o "$bls_bool_function_predicate_uplc" --blaster "$bls_bool_function_predicate_project" >/dev/null

for path in \
  "$bls_bool_function_predicate_project/lakefile.lean" \
  "$bls_bool_function_predicate_project/lean-toolchain" \
  "$bls_bool_function_predicate_project/CabolBlaster.lean" \
  "$bls_bool_function_predicate_project/artifacts/blaster_bls_bool_function_predicate_theorem_test.uplc" \
  "$bls_bool_function_predicate_project/artifacts/blaster_bls_bool_function_predicate_theorem_test.flat" \
  "$bls_bool_function_predicate_project/artifacts/blaster_bls_bool_function_predicate_theorem_test.single-cbor.hex" \
  "$bls_bool_function_predicate_spec" \
  "$bls_bool_function_predicate_theorems" \
  "$bls_bool_function_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster BLS-bool-function-predicate artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'import PlutusCore.Crypto.BLS12_381' \
  'def cabolBytes_g1_bytes (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolBytes_g2_bytes (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolBytes_message_bytes (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolBytes_dst_bytes (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolInteger_factor_of_spend_redeemer (ctx : ScriptContext) : Integer :='
do
  if ! grep -qF -- "$expected" "$bls_bool_function_predicate_spec"; then
    echo -e "${RED}missing BLS-bool-function-predicate Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bls_bool_function_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem bls_predicates_imply_accepts' \
  'match PlutusCore.Crypto.BLS12_381.G1.bls12_381_G1_uncompress (cabolBytes_g1_bytes ctx) with' \
  'Except.ok (PlutusCore.Crypto.BLS12_381.G1.bls12_381_G1_scalarMul (cabolInteger_factor_of_spend_redeemer ctx) value)' \
  'Except.ok (PlutusCore.Crypto.BLS12_381.G1.bls12_381_G1_equal left right)' \
  'Except.ok (PlutusCore.Crypto.BLS12_381.G2.bls12_381_G2_neg value)' \
  'Except.ok (PlutusCore.Crypto.BLS12_381.G2.bls12_381_G2_equal left right)' \
  'PlutusCore.Crypto.BLS12_381.Pairing.bls12_381_millerLoop left right' \
  'PlutusCore.Crypto.BLS12_381.Pairing.bls12_381_mulMlResult left right' \
  'Except.ok (PlutusCore.Crypto.BLS12_381.Pairing.bls12_381_finalVerify left right)' \
  '| Except.error _ => False' \
  'isSuccessful (applied_blaster_bls_bool_function_predicate_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$bls_bool_function_predicate_theorems"; then
    echo -e "${RED}missing BLS-bool-function-predicate Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bls_bool_function_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-BLS-BOOL-FUNCTION-PREDICATE-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_bls_bool_function_predicate_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_bls_bool_function_predicate_theorem_test.cabol"' \
  '"direction": "predicates-imply-accepts"' \
  '"leanName": "bls_predicates_imply_accepts"'
do
  if ! grep -qF -- "$expected" "$bls_bool_function_predicate_manifest"; then
    echo -e "${RED}missing BLS-bool-function-predicate manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$bls_bool_function_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster BLS-bool-function-predicate theorem fixture generation${NC}"

data_field_function_src="test/contracts/blaster_data_field_function_theorem_test.cabol"
data_field_function_uplc="$TMPDIR/blaster_data_field_function_theorem_test.uplc"
data_field_function_project="$TMPDIR/blaster-data-field-function"
data_field_function_spec="$data_field_function_project/CabolBlaster/Spec.lean"
data_field_function_theorems="$data_field_function_project/CabolBlaster/Theorems.lean"
data_field_function_manifest="$data_field_function_project/manifest.json"

"$CABOL" compile "$data_field_function_src" -o "$data_field_function_uplc" --blaster "$data_field_function_project" >/dev/null

for path in \
  "$data_field_function_project/lakefile.lean" \
  "$data_field_function_project/lean-toolchain" \
  "$data_field_function_project/CabolBlaster.lean" \
  "$data_field_function_project/artifacts/blaster_data_field_function_theorem_test.uplc" \
  "$data_field_function_project/artifacts/blaster_data_field_function_theorem_test.flat" \
  "$data_field_function_project/artifacts/blaster_data_field_function_theorem_test.single-cbor.hex" \
  "$data_field_function_spec" \
  "$data_field_function_theorems" \
  "$data_field_function_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster data-field-function artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolDataConstrFieldData (data : Data) (index : Nat) : Data :=' \
  'def cabolDataConstrFieldInteger (data : Data) (index : Nat) : Integer :=' \
  'def cabolData_function_data_constr_field_data_expected_redeemer_of_spend_redeemer__0_ (ctx : ScriptContext) : Data :=' \
  'cabolDataConstrFieldData (cabolData_expected_redeemer_of_spend_redeemer ctx) 0' \
  'def cabolInteger_function_data_constr_field_int_expected_redeemer_of_spend_redeemer__1_ (ctx : ScriptContext) : Integer :=' \
  'cabolDataConstrFieldInteger (cabolData_expected_redeemer_of_spend_redeemer ctx) 1' \
  'def cabolInteger_function_data_constr_tag_function_data_constr_field_data_expected_redeemer_of_spend_redeemer__2__ (ctx : ScriptContext) : Integer :=' \
  'cabolDataConstrTag (cabolData_function_data_constr_field_data_expected_redeemer_of_spend_redeemer__2_ ctx)'
do
  if ! grep -qF -- "$expected" "$data_field_function_spec"; then
    echo -e "${RED}missing data-field-function Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$data_field_function_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem function_derived_data_fields_accept' \
  'CURRENT-DATUM DATA-FIELD 0 EQUAL TO FUNCTION DATA-CONSTR-FIELD-DATA(EXPECTED-REDEEMER OF SPEND-REDEEMER, 0) AND CURRENT-DATUM DATA-FIELD 1 IS NOT LESS THAN FUNCTION DATA-CONSTR-FIELD-INT(EXPECTED-REDEEMER OF SPEND-REDEEMER, 1) AND CURRENT-REDEEMER CONSTR-TAG IS FUNCTION DATA-CONSTR-TAG(FUNCTION DATA-CONSTR-FIELD-DATA(EXPECTED-REDEEMER OF SPEND-REDEEMER, 2)) THEN SCRIPT ACCEPTS' \
  'cabolCurrentDatumDataFieldEquals 0 (cabolData_function_data_constr_field_data_expected_redeemer_of_spend_redeemer__0_ ctx) ctx ->' \
  'cabolCurrentDatumDataFieldIntegerCompare 1 CabolIntegerComparison.notLessThan (cabolInteger_function_data_constr_field_int_expected_redeemer_of_spend_redeemer__1_ ctx) ctx ->' \
  'cabolCurrentRedeemerConstrTagIs (cabolInteger_function_data_constr_tag_function_data_constr_field_data_expected_redeemer_of_spend_redeemer__2__ ctx) ctx ->'
do
  if ! grep -qF -- "$expected" "$data_field_function_theorems"; then
    echo -e "${RED}missing data-field-function Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$data_field_function_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-DATA-FIELD-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_data_field_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_data_field_function_theorem_test.cabol"' \
  '"conclusion": "CURRENT-DATUM DATA-FIELD 0 EQUAL TO FUNCTION DATA-CONSTR-FIELD-DATA(EXPECTED-REDEEMER OF SPEND-REDEEMER, 0) AND CURRENT-DATUM DATA-FIELD 1 IS NOT LESS THAN FUNCTION DATA-CONSTR-FIELD-INT(EXPECTED-REDEEMER OF SPEND-REDEEMER, 1) AND CURRENT-REDEEMER CONSTR-TAG IS FUNCTION DATA-CONSTR-TAG(FUNCTION DATA-CONSTR-FIELD-DATA(EXPECTED-REDEEMER OF SPEND-REDEEMER, 2)) THEN SCRIPT ACCEPTS"' \
  '"leanName": "function_derived_data_fields_accept"'
do
  if ! grep -qF -- "$expected" "$data_field_function_manifest"; then
    echo -e "${RED}missing data-field-function manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$data_field_function_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster data-field-function theorem fixture generation${NC}"

byte_field_function_src="test/contracts/blaster_byte_field_function_theorem_test.cabol"
byte_field_function_uplc="$TMPDIR/blaster_byte_field_function_theorem_test.uplc"
byte_field_function_project="$TMPDIR/blaster-byte-field-function"
byte_field_function_spec="$byte_field_function_project/CabolBlaster/Spec.lean"
byte_field_function_theorems="$byte_field_function_project/CabolBlaster/Theorems.lean"
byte_field_function_manifest="$byte_field_function_project/manifest.json"

"$CABOL" compile "$byte_field_function_src" -o "$byte_field_function_uplc" --blaster "$byte_field_function_project" >/dev/null

for path in \
  "$byte_field_function_project/lakefile.lean" \
  "$byte_field_function_project/lean-toolchain" \
  "$byte_field_function_project/CabolBlaster.lean" \
  "$byte_field_function_project/artifacts/blaster_byte_field_function_theorem_test.uplc" \
  "$byte_field_function_project/artifacts/blaster_byte_field_function_theorem_test.flat" \
  "$byte_field_function_project/artifacts/blaster_byte_field_function_theorem_test.single-cbor.hex" \
  "$byte_field_function_spec" \
  "$byte_field_function_theorems" \
  "$byte_field_function_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster byte-field-function artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolDataConstrFieldBytes (data : Data) (index : Nat) : CurrencySymbol :=' \
  'def cabolBytes_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__1_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'cabolDataConstrFieldBytes (cabolData_expected_redeemer_of_spend_redeemer ctx) 1' \
  'def cabolBytes_function_blake2b_224_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__1__ (ctx : ScriptContext) : CurrencySymbol :=' \
  'blake2b_224 (cabolBytes_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__1_ ctx)' \
  'def cabolScriptHash_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0_ (ctx : ScriptContext) : ScriptHash :=' \
  'def cabolTokenName_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__2_ (ctx : ScriptContext) : TokenName :=' \
  'def cabolDatumHash_function_blake2b_256_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__3__ (ctx : ScriptContext) : DatumHash :=' \
  'def cabolPubKeyHash_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__4_ (ctx : ScriptContext) : PubKeyHash :='
do
  if ! grep -qF -- "$expected" "$byte_field_function_spec"; then
    echo -e "${RED}missing byte-field-function Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$byte_field_function_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem function_derived_byte_fields_accept' \
  'OUTPUTS AT SCRIPT-HASH FUNCTION DATA-CONSTR-FIELD-BYTES(EXPECTED-REDEEMER OF SPEND-REDEEMER, 0) CONTAINING ASSET FUNCTION BLAKE2B-224(FUNCTION DATA-CONSTR-FIELD-BYTES(EXPECTED-REDEEMER OF SPEND-REDEEMER, 1)) FUNCTION DATA-CONSTR-FIELD-BYTES(EXPECTED-REDEEMER OF SPEND-REDEEMER, 2) COUNT 1 AND OUTPUTS AT SCRIPT-HASH "abcd" WITH DATUM-HASH FUNCTION BLAKE2B-256(FUNCTION DATA-CONSTR-FIELD-BYTES(EXPECTED-REDEEMER OF SPEND-REDEEMER, 3)) COUNT 1 AND TRANSACTION SIGNED BY FUNCTION DATA-CONSTR-FIELD-BYTES(EXPECTED-REDEEMER OF SPEND-REDEEMER, 4) THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashAssetCount (cabolScriptHash_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0_ ctx) (cabolBytes_function_blake2b_224_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__1__ ctx) (cabolTokenName_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__2_ ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumHashCount "abcd" (cabolDatumHash_function_blake2b_256_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__3__ ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolTxSignedBy (cabolPubKeyHash_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__4_ ctx) ctx ->'
do
  if ! grep -qF -- "$expected" "$byte_field_function_theorems"; then
    echo -e "${RED}missing byte-field-function Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$byte_field_function_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-BYTE-FIELD-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_byte_field_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_byte_field_function_theorem_test.cabol"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH FUNCTION DATA-CONSTR-FIELD-BYTES(EXPECTED-REDEEMER OF SPEND-REDEEMER, 0) CONTAINING ASSET FUNCTION BLAKE2B-224(FUNCTION DATA-CONSTR-FIELD-BYTES(EXPECTED-REDEEMER OF SPEND-REDEEMER, 1)) FUNCTION DATA-CONSTR-FIELD-BYTES(EXPECTED-REDEEMER OF SPEND-REDEEMER, 2) COUNT 1 AND OUTPUTS AT SCRIPT-HASH \"abcd\" WITH DATUM-HASH FUNCTION BLAKE2B-256(FUNCTION DATA-CONSTR-FIELD-BYTES(EXPECTED-REDEEMER OF SPEND-REDEEMER, 3)) COUNT 1 AND TRANSACTION SIGNED BY FUNCTION DATA-CONSTR-FIELD-BYTES(EXPECTED-REDEEMER OF SPEND-REDEEMER, 4) THEN SCRIPT ACCEPTS"' \
  '"leanName": "function_derived_byte_fields_accept"'
do
  if ! grep -qF -- "$expected" "$byte_field_function_manifest"; then
    echo -e "${RED}missing byte-field-function manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$byte_field_function_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster byte-field-function theorem fixture generation${NC}"

append_bytestring_function_src="test/contracts/blaster_append_bytestring_function_theorem_test.cabol"
append_bytestring_function_uplc="$TMPDIR/blaster_append_bytestring_function_theorem_test.uplc"
append_bytestring_function_project="$TMPDIR/blaster-append-bytestring-function"
append_bytestring_function_spec="$append_bytestring_function_project/CabolBlaster/Spec.lean"
append_bytestring_function_theorems="$append_bytestring_function_project/CabolBlaster/Theorems.lean"
append_bytestring_function_manifest="$append_bytestring_function_project/manifest.json"

"$CABOL" compile "$append_bytestring_function_src" -o "$append_bytestring_function_uplc" --blaster "$append_bytestring_function_project" >/dev/null

for path in \
  "$append_bytestring_function_project/lakefile.lean" \
  "$append_bytestring_function_project/lean-toolchain" \
  "$append_bytestring_function_project/CabolBlaster.lean" \
  "$append_bytestring_function_project/artifacts/blaster_append_bytestring_function_theorem_test.uplc" \
  "$append_bytestring_function_project/artifacts/blaster_append_bytestring_function_theorem_test.flat" \
  "$append_bytestring_function_project/artifacts/blaster_append_bytestring_function_theorem_test.single-cbor.hex" \
  "$append_bytestring_function_spec" \
  "$append_bytestring_function_theorems" \
  "$append_bytestring_function_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster append-bytestring-function artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'import PlutusCore.ByteString' \
  'open PlutusCore.ByteString (appendByteString lengthOfByteString indexByteString sliceByteString consByteStringV2 equalsByteString lessThanByteString lessThanEqualsByteString)' \
  'def cabolScriptHash_function_append_bytestring__aa___beneficiary_pkh_ (ctx : ScriptContext) : ScriptHash :=' \
  'appendByteString ("aa") (cabolBytes_beneficiary_pkh ctx)' \
  'def cabolBytes_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'cabolDataConstrFieldBytes (cabolData_expected_redeemer_of_spend_redeemer ctx) 0' \
  'def cabolBytes_function_append_bytestring__bb___function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0__ (ctx : ScriptContext) : CurrencySymbol :=' \
  'appendByteString ("bb") (cabolBytes_function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0_ ctx)' \
  'def cabolTokenName_function_append_bytestring__cc___beneficiary_pkh_ (ctx : ScriptContext) : TokenName :=' \
  'appendByteString ("cc") (cabolBytes_beneficiary_pkh ctx)' \
  'def cabolDatumHash_function_blake2b_256_function_append_bytestring_beneficiary_pkh___ee___ (ctx : ScriptContext) : DatumHash :=' \
  'blake2b_256 (cabolBytes_function_append_bytestring_beneficiary_pkh___ee__ ctx)' \
  'def cabolPubKeyHash_function_append_bytestring__ff___beneficiary_pkh_ (ctx : ScriptContext) : PubKeyHash :='
do
  if ! grep -qF -- "$expected" "$append_bytestring_function_spec"; then
    echo -e "${RED}missing append-bytestring-function Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$append_bytestring_function_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem appended_byte_operands_accept' \
  'OUTPUTS AT SCRIPT-HASH FUNCTION APPEND-BYTESTRING("aa", BENEFICIARY-PKH) CONTAINING ASSET FUNCTION APPEND-BYTESTRING("bb", FUNCTION DATA-CONSTR-FIELD-BYTES(EXPECTED-REDEEMER OF SPEND-REDEEMER, 0)) FUNCTION APPEND-BYTESTRING("cc", BENEFICIARY-PKH) COUNT 1 AND OUTPUTS AT SCRIPT-HASH "abcd" WITH DATUM-HASH FUNCTION BLAKE2B-256(FUNCTION APPEND-BYTESTRING(BENEFICIARY-PKH, "ee")) COUNT 1 AND TRANSACTION SIGNED BY FUNCTION APPEND-BYTESTRING("ff", BENEFICIARY-PKH) THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashAssetCount (cabolScriptHash_function_append_bytestring__aa___beneficiary_pkh_ ctx) (cabolBytes_function_append_bytestring__bb___function_data_constr_field_bytes_expected_redeemer_of_spend_redeemer__0__ ctx) (cabolTokenName_function_append_bytestring__cc___beneficiary_pkh_ ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumHashCount "abcd" (cabolDatumHash_function_blake2b_256_function_append_bytestring_beneficiary_pkh___ee___ ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolTxSignedBy (cabolPubKeyHash_function_append_bytestring__ff___beneficiary_pkh_ ctx) ctx ->'
do
  if ! grep -qF -- "$expected" "$append_bytestring_function_theorems"; then
    echo -e "${RED}missing append-bytestring-function Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$append_bytestring_function_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-APPEND-BYTESTRING-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_append_bytestring_function_theorem_test.single-cbor.hex"' \
  '"filename": "test/contracts/blaster_append_bytestring_function_theorem_test.cabol"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH FUNCTION APPEND-BYTESTRING(\"aa\", BENEFICIARY-PKH) CONTAINING ASSET FUNCTION APPEND-BYTESTRING(\"bb\", FUNCTION DATA-CONSTR-FIELD-BYTES(EXPECTED-REDEEMER OF SPEND-REDEEMER, 0)) FUNCTION APPEND-BYTESTRING(\"cc\", BENEFICIARY-PKH) COUNT 1 AND OUTPUTS AT SCRIPT-HASH \"abcd\" WITH DATUM-HASH FUNCTION BLAKE2B-256(FUNCTION APPEND-BYTESTRING(BENEFICIARY-PKH, \"ee\")) COUNT 1 AND TRANSACTION SIGNED BY FUNCTION APPEND-BYTESTRING(\"ff\", BENEFICIARY-PKH) THEN SCRIPT ACCEPTS"' \
  '"leanName": "appended_byte_operands_accept"'
do
  if ! grep -qF -- "$expected" "$append_bytestring_function_manifest"; then
    echo -e "${RED}missing append-bytestring-function manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$append_bytestring_function_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster append-bytestring-function theorem fixture generation${NC}"

output_asset_predicate_src="test/contracts/blaster_output_asset_predicate_accepts_theorem_test.cabol"
output_asset_predicate_uplc="$TMPDIR/blaster_output_asset_predicate_accepts_theorem_test.uplc"
output_asset_predicate_project="$TMPDIR/blaster-output-asset-predicate-accepts"
output_asset_predicate_spec="$output_asset_predicate_project/CabolBlaster/Spec.lean"
output_asset_predicate_theorems="$output_asset_predicate_project/CabolBlaster/Theorems.lean"
output_asset_predicate_manifest="$output_asset_predicate_project/manifest.json"

"$CABOL" compile "$output_asset_predicate_src" -o "$output_asset_predicate_uplc" --blaster "$output_asset_predicate_project" >/dev/null

for path in \
  "$output_asset_predicate_project/lakefile.lean" \
  "$output_asset_predicate_project/lean-toolchain" \
  "$output_asset_predicate_project/CabolBlaster.lean" \
  "$output_asset_predicate_project/artifacts/blaster_output_asset_predicate_accepts_theorem_test.uplc" \
  "$output_asset_predicate_project/artifacts/blaster_output_asset_predicate_accepts_theorem_test.flat" \
  "$output_asset_predicate_project/artifacts/blaster_output_asset_predicate_accepts_theorem_test.single-cbor.hex" \
  "$output_asset_predicate_spec" \
  "$output_asset_predicate_theorems" \
  "$output_asset_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster output-asset-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem pool_asset_predicate_implies_accepts' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashAssetCount cabolScriptHash_pool_script (cabolBytes_expected_policy ctx) (cabolTokenName_expected_asset ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolBlasterDiagnostic_pool_asset_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_output_asset_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_pool_asset_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_pool_asset_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_pool_asset_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_output_asset_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$output_asset_predicate_theorems"; then
    echo -e "${RED}missing output-asset-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_asset_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolBytes_expected_policy (ctx : ScriptContext) : CurrencySymbol :=' \
  '{ data := String.mk [Char.ofUInt8' \
  'def cabolTokenName_expected_asset (ctx : ScriptContext) : TokenName :=' \
  '"POOL"' \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolAssetPresentInTokens' \
  'def cabolAssetPresentInValue' \
  'def cabolOutputsAtScriptHashAssetCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$output_asset_predicate_spec"; then
    echo -e "${RED}missing output-asset-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_asset_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-OUTPUT-ASSET-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_output_asset_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["POOL-ASSET-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_output_asset_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["OUTPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET COUNT 1"]' \
  '"theoremDeclarations": [' \
  '"leanName": "pool_asset_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_pool_asset_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$output_asset_predicate_manifest"; then
    echo -e "${RED}missing output-asset-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$output_asset_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster output-asset-predicate-accepts theorem fixture generation${NC}"

script_hash_asset_total_predicate_src="test/contracts/blaster_script_hash_asset_total_predicate_accepts_theorem_test.cabol"
script_hash_asset_total_predicate_uplc="$TMPDIR/blaster_script_hash_asset_total_predicate_accepts_theorem_test.uplc"
script_hash_asset_total_predicate_project="$TMPDIR/blaster-script-hash-asset-total-predicate-accepts"
script_hash_asset_total_predicate_spec="$script_hash_asset_total_predicate_project/CabolBlaster/Spec.lean"
script_hash_asset_total_predicate_theorems="$script_hash_asset_total_predicate_project/CabolBlaster/Theorems.lean"
script_hash_asset_total_predicate_manifest="$script_hash_asset_total_predicate_project/manifest.json"

"$CABOL" compile "$script_hash_asset_total_predicate_src" -o "$script_hash_asset_total_predicate_uplc" --blaster "$script_hash_asset_total_predicate_project" >/dev/null

for path in \
  "$script_hash_asset_total_predicate_project/lakefile.lean" \
  "$script_hash_asset_total_predicate_project/lean-toolchain" \
  "$script_hash_asset_total_predicate_project/CabolBlaster.lean" \
  "$script_hash_asset_total_predicate_project/artifacts/blaster_script_hash_asset_total_predicate_accepts_theorem_test.uplc" \
  "$script_hash_asset_total_predicate_project/artifacts/blaster_script_hash_asset_total_predicate_accepts_theorem_test.flat" \
  "$script_hash_asset_total_predicate_project/artifacts/blaster_script_hash_asset_total_predicate_accepts_theorem_test.single-cbor.hex" \
  "$script_hash_asset_total_predicate_spec" \
  "$script_hash_asset_total_predicate_theorems" \
  "$script_hash_asset_total_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster script-hash-asset-total-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem output_script_hash_asset_total_predicate_implies_accepts' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET TOTAL-QUANTITY 200 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashAssetTotalQuantity cabolScriptHash_pool_script (cabolBytes_expected_policy ctx) (cabolTokenName_expected_asset ctx) ctx.scriptContextTxInfo.txInfoOutputs) (200) ->' \
  'theorem input_script_hash_asset_total_predicate_implies_accepts' \
  'INPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET TOTAL-QUANTITY 300 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashAssetTotalQuantity cabolScriptHash_pool_script (cabolBytes_expected_policy ctx) (cabolTokenName_expected_asset ctx) ctx.scriptContextTxInfo.txInfoInputs) (300) ->' \
  'theorem reference_input_script_hash_asset_total_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET TOTAL-QUANTITY 400 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashAssetTotalQuantity cabolScriptHash_pool_script (cabolBytes_expected_policy ctx) (cabolTokenName_expected_asset ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (400) ->' \
  'isSuccessful (applied_blaster_script_hash_asset_total_predicate_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$script_hash_asset_total_predicate_theorems"; then
    echo -e "${RED}missing script-hash-asset-total-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_asset_total_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolBytes_expected_policy (ctx : ScriptContext) : CurrencySymbol :=' \
  '{ data := String.mk [Char.ofUInt8' \
  'def cabolTokenName_expected_asset (ctx : ScriptContext) : TokenName :=' \
  '"POOL"' \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolOutputsAtScriptHashAssetTotalQuantity' \
  'def cabolInputsAtScriptHashAssetTotalQuantity' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$script_hash_asset_total_predicate_spec"; then
    echo -e "${RED}missing script-hash-asset-total-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_asset_total_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-SCRIPT-HASH-ASSET-TOTAL-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_script_hash_asset_total_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["OUTPUT-SCRIPT-HASH-ASSET-TOTAL-PREDICATE-IMPLIES-ACCEPTS", "INPUT-SCRIPT-HASH-ASSET-TOTAL-PREDICATE-IMPLIES-ACCEPTS", "REFERENCE-INPUT-SCRIPT-HASH-ASSET-TOTAL-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_script_hash_asset_total_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET TOTAL-QUANTITY 200 THEN SCRIPT ACCEPTS"' \
  '"conclusion": "REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET TOTAL-QUANTITY 400 THEN SCRIPT ACCEPTS"' \
  '"leanName": "output_script_hash_asset_total_predicate_implies_accepts"' \
  '"leanName": "reference_input_script_hash_asset_total_predicate_implies_accepts"'
do
  if ! grep -qF -- "$expected" "$script_hash_asset_total_predicate_manifest"; then
    echo -e "${RED}missing script-hash-asset-total-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_asset_total_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster script-hash-asset-total-predicate-accepts theorem fixture generation${NC}"

output_address_asset_predicate_src="test/contracts/blaster_output_address_asset_predicate_accepts_theorem_test.cabol"
output_address_asset_predicate_uplc="$TMPDIR/blaster_output_address_asset_predicate_accepts_theorem_test.uplc"
output_address_asset_predicate_project="$TMPDIR/blaster-output-address-asset-predicate-accepts"
output_address_asset_predicate_spec="$output_address_asset_predicate_project/CabolBlaster/Spec.lean"
output_address_asset_predicate_theorems="$output_address_asset_predicate_project/CabolBlaster/Theorems.lean"
output_address_asset_predicate_manifest="$output_address_asset_predicate_project/manifest.json"

"$CABOL" compile "$output_address_asset_predicate_src" -o "$output_address_asset_predicate_uplc" --blaster "$output_address_asset_predicate_project" >/dev/null

for path in \
  "$output_address_asset_predicate_project/lakefile.lean" \
  "$output_address_asset_predicate_project/lean-toolchain" \
  "$output_address_asset_predicate_project/CabolBlaster.lean" \
  "$output_address_asset_predicate_project/artifacts/blaster_output_address_asset_predicate_accepts_theorem_test.uplc" \
  "$output_address_asset_predicate_project/artifacts/blaster_output_address_asset_predicate_accepts_theorem_test.flat" \
  "$output_address_asset_predicate_project/artifacts/blaster_output_address_asset_predicate_accepts_theorem_test.single-cbor.hex" \
  "$output_address_asset_predicate_spec" \
  "$output_address_asset_predicate_theorems" \
  "$output_address_asset_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster output-address-asset-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem seller_output_address_asset_predicate_implies_accepts' \
  'OUTPUTS AT ADDRESS SELLER-ADDRESS CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtAddressAssetCount (cabolData_seller_address ctx) (cabolBytes_expected_policy ctx) (cabolTokenName_expected_asset ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolBlasterDiagnostic_seller_output_address_asset_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_output_address_asset_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_seller_output_address_asset_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_seller_output_address_asset_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_seller_output_address_asset_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_output_address_asset_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$output_address_asset_predicate_theorems"; then
    echo -e "${RED}missing output-address-asset-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_address_asset_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolBytes_expected_policy (ctx : ScriptContext) : CurrencySymbol :=' \
  '{ data := String.mk [Char.ofUInt8' \
  'def cabolTokenName_expected_asset (ctx : ScriptContext) : TokenName :=' \
  '"POOL"' \
  'def cabolData_seller_address (ctx : ScriptContext) : Data :=' \
  'Data.Constr 0 [Data.Constr 1 [Data.B { data := String.mk [Char.ofUInt8' \
  'def cabolAssetPresentInTokens' \
  'def cabolAssetPresentInValue' \
  'def cabolOutputsAtAddressAssetCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$output_address_asset_predicate_spec"; then
    echo -e "${RED}missing output-address-asset-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_address_asset_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-OUTPUT-ADDRESS-ASSET-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_output_address_asset_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["SELLER-OUTPUT-ADDRESS-ASSET-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_output_address_asset_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT ADDRESS SELLER-ADDRESS CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["OUTPUTS AT ADDRESS SELLER-ADDRESS CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET COUNT 1"]' \
  '"theoremDeclarations": [' \
  '"leanName": "seller_output_address_asset_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_seller_output_address_asset_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$output_address_asset_predicate_manifest"; then
    echo -e "${RED}missing output-address-asset-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$output_address_asset_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster output-address-asset-predicate-accepts theorem fixture generation${NC}"

address_asset_total_predicate_src="test/contracts/blaster_address_asset_total_predicate_accepts_theorem_test.cabol"
address_asset_total_predicate_uplc="$TMPDIR/blaster_address_asset_total_predicate_accepts_theorem_test.uplc"
address_asset_total_predicate_project="$TMPDIR/blaster-address-asset-total-predicate-accepts"
address_asset_total_predicate_spec="$address_asset_total_predicate_project/CabolBlaster/Spec.lean"
address_asset_total_predicate_theorems="$address_asset_total_predicate_project/CabolBlaster/Theorems.lean"
address_asset_total_predicate_manifest="$address_asset_total_predicate_project/manifest.json"

"$CABOL" compile "$address_asset_total_predicate_src" -o "$address_asset_total_predicate_uplc" --blaster "$address_asset_total_predicate_project" >/dev/null

for path in \
  "$address_asset_total_predicate_project/lakefile.lean" \
  "$address_asset_total_predicate_project/lean-toolchain" \
  "$address_asset_total_predicate_project/CabolBlaster.lean" \
  "$address_asset_total_predicate_project/artifacts/blaster_address_asset_total_predicate_accepts_theorem_test.uplc" \
  "$address_asset_total_predicate_project/artifacts/blaster_address_asset_total_predicate_accepts_theorem_test.flat" \
  "$address_asset_total_predicate_project/artifacts/blaster_address_asset_total_predicate_accepts_theorem_test.single-cbor.hex" \
  "$address_asset_total_predicate_spec" \
  "$address_asset_total_predicate_theorems" \
  "$address_asset_total_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster address-asset-total-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem output_address_asset_total_predicate_implies_accepts' \
  'OUTPUTS AT ADDRESS OWNER-ADDRESS CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET TOTAL-QUANTITY 200 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtAddressAssetTotalQuantity (cabolData_owner_address ctx) (cabolBytes_expected_policy ctx) (cabolTokenName_expected_asset ctx) ctx.scriptContextTxInfo.txInfoOutputs) (200) ->' \
  'theorem input_address_asset_total_predicate_implies_accepts' \
  'INPUTS AT ADDRESS OWNER-ADDRESS CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET TOTAL-QUANTITY 300 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressAssetTotalQuantity (cabolData_owner_address ctx) (cabolBytes_expected_policy ctx) (cabolTokenName_expected_asset ctx) ctx.scriptContextTxInfo.txInfoInputs) (300) ->' \
  'theorem reference_input_address_asset_total_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT ADDRESS OWNER-ADDRESS CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET TOTAL-QUANTITY 400 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressAssetTotalQuantity (cabolData_owner_address ctx) (cabolBytes_expected_policy ctx) (cabolTokenName_expected_asset ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (400) ->' \
  'isSuccessful (applied_blaster_address_asset_total_predicate_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$address_asset_total_predicate_theorems"; then
    echo -e "${RED}missing address-asset-total-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$address_asset_total_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolBytes_expected_policy (ctx : ScriptContext) : CurrencySymbol :=' \
  '{ data := String.mk [Char.ofUInt8' \
  'def cabolTokenName_expected_asset (ctx : ScriptContext) : TokenName :=' \
  '"POOL"' \
  'def cabolData_owner_address (ctx : ScriptContext) : Data :=' \
  'Data.Constr 0 [Data.Constr 1 [Data.B { data := String.mk [Char.ofUInt8' \
  'def cabolOutputsAtAddressAssetTotalQuantity' \
  'def cabolInputsAtAddressAssetTotalQuantity' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$address_asset_total_predicate_spec"; then
    echo -e "${RED}missing address-asset-total-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$address_asset_total_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-ADDRESS-ASSET-TOTAL-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_address_asset_total_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["OUTPUT-ADDRESS-ASSET-TOTAL-PREDICATE-IMPLIES-ACCEPTS", "INPUT-ADDRESS-ASSET-TOTAL-PREDICATE-IMPLIES-ACCEPTS", "REFERENCE-INPUT-ADDRESS-ASSET-TOTAL-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_address_asset_total_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT ADDRESS OWNER-ADDRESS CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET TOTAL-QUANTITY 200 THEN SCRIPT ACCEPTS"' \
  '"conclusion": "REFERENCE-INPUTS AT ADDRESS OWNER-ADDRESS CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET TOTAL-QUANTITY 400 THEN SCRIPT ACCEPTS"' \
  '"leanName": "output_address_asset_total_predicate_implies_accepts"' \
  '"leanName": "reference_input_address_asset_total_predicate_implies_accepts"'
do
  if ! grep -qF -- "$expected" "$address_asset_total_predicate_manifest"; then
    echo -e "${RED}missing address-asset-total-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$address_asset_total_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster address-asset-total-predicate-accepts theorem fixture generation${NC}"

address_datum_hash_predicate_src="test/contracts/blaster_address_datum_hash_predicate_accepts_theorem_test.cabol"
address_datum_hash_predicate_uplc="$TMPDIR/blaster_address_datum_hash_predicate_accepts_theorem_test.uplc"
address_datum_hash_predicate_project="$TMPDIR/blaster-address-datum-hash-predicate-accepts"
address_datum_hash_predicate_spec="$address_datum_hash_predicate_project/CabolBlaster/Spec.lean"
address_datum_hash_predicate_theorems="$address_datum_hash_predicate_project/CabolBlaster/Theorems.lean"
address_datum_hash_predicate_manifest="$address_datum_hash_predicate_project/manifest.json"

"$CABOL" compile "$address_datum_hash_predicate_src" -o "$address_datum_hash_predicate_uplc" --blaster "$address_datum_hash_predicate_project" >/dev/null

for path in \
  "$address_datum_hash_predicate_project/lakefile.lean" \
  "$address_datum_hash_predicate_project/lean-toolchain" \
  "$address_datum_hash_predicate_project/CabolBlaster.lean" \
  "$address_datum_hash_predicate_project/artifacts/blaster_address_datum_hash_predicate_accepts_theorem_test.uplc" \
  "$address_datum_hash_predicate_project/artifacts/blaster_address_datum_hash_predicate_accepts_theorem_test.flat" \
  "$address_datum_hash_predicate_project/artifacts/blaster_address_datum_hash_predicate_accepts_theorem_test.single-cbor.hex" \
  "$address_datum_hash_predicate_spec" \
  "$address_datum_hash_predicate_theorems" \
  "$address_datum_hash_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster address-datum-hash-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem output_address_datum_hash_predicate_implies_accepts' \
  'OUTPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-HASH EXPECTED-DATUM-HASH COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtAddressDatumHashCount (cabolData_owner_address ctx) (cabolDatumHash_expected_datum_hash) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'theorem input_address_datum_hash_predicate_implies_accepts' \
  'INPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-HASH EXPECTED-DATUM-HASH COUNT 2 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressDatumHashCount (cabolData_owner_address ctx) (cabolDatumHash_expected_datum_hash) ctx.scriptContextTxInfo.txInfoInputs) (2) ->' \
  'theorem reference_input_address_datum_hash_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-HASH EXPECTED-DATUM-HASH COUNT 3 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressDatumHashCount (cabolData_owner_address ctx) (cabolDatumHash_expected_datum_hash) ctx.scriptContextTxInfo.txInfoReferenceInputs) (3) ->' \
  'isSuccessful (applied_blaster_address_datum_hash_predicate_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$address_datum_hash_predicate_theorems"; then
    echo -e "${RED}missing address-datum-hash-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$address_datum_hash_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolDatumHash_expected_datum_hash : DatumHash :=' \
  '{ data := String.mk [Char.ofUInt8' \
  'def cabolData_owner_address (ctx : ScriptContext) : Data :=' \
  'Data.Constr 0 [Data.Constr 1 [Data.B { data := String.mk [Char.ofUInt8' \
  'def cabolOutputsAtAddressDatumHashCount' \
  'def cabolInputsAtAddressDatumHashCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$address_datum_hash_predicate_spec"; then
    echo -e "${RED}missing address-datum-hash-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$address_datum_hash_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-ADDRESS-DATUM-HASH-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_address_datum_hash_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["OUTPUT-ADDRESS-DATUM-HASH-PREDICATE-IMPLIES-ACCEPTS", "INPUT-ADDRESS-DATUM-HASH-PREDICATE-IMPLIES-ACCEPTS", "REFERENCE-INPUT-ADDRESS-DATUM-HASH-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_address_datum_hash_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-HASH EXPECTED-DATUM-HASH COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"conclusion": "REFERENCE-INPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-HASH EXPECTED-DATUM-HASH COUNT 3 THEN SCRIPT ACCEPTS"' \
  '"leanName": "output_address_datum_hash_predicate_implies_accepts"' \
  '"leanName": "reference_input_address_datum_hash_predicate_implies_accepts"'
do
  if ! grep -qF -- "$expected" "$address_datum_hash_predicate_manifest"; then
    echo -e "${RED}missing address-datum-hash-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$address_datum_hash_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster address-datum-hash-predicate-accepts theorem fixture generation${NC}"

address_datum_field_predicate_src="test/contracts/blaster_address_datum_field_predicate_accepts_theorem_test.cabol"
address_datum_field_predicate_uplc="$TMPDIR/blaster_address_datum_field_predicate_accepts_theorem_test.uplc"
address_datum_field_predicate_project="$TMPDIR/blaster-address-datum-field-predicate-accepts"
address_datum_field_predicate_spec="$address_datum_field_predicate_project/CabolBlaster/Spec.lean"
address_datum_field_predicate_theorems="$address_datum_field_predicate_project/CabolBlaster/Theorems.lean"
address_datum_field_predicate_manifest="$address_datum_field_predicate_project/manifest.json"

"$CABOL" compile "$address_datum_field_predicate_src" -o "$address_datum_field_predicate_uplc" --blaster "$address_datum_field_predicate_project" >/dev/null

for path in \
  "$address_datum_field_predicate_project/lakefile.lean" \
  "$address_datum_field_predicate_project/lean-toolchain" \
  "$address_datum_field_predicate_project/CabolBlaster.lean" \
  "$address_datum_field_predicate_project/artifacts/blaster_address_datum_field_predicate_accepts_theorem_test.uplc" \
  "$address_datum_field_predicate_project/artifacts/blaster_address_datum_field_predicate_accepts_theorem_test.flat" \
  "$address_datum_field_predicate_project/artifacts/blaster_address_datum_field_predicate_accepts_theorem_test.single-cbor.hex" \
  "$address_datum_field_predicate_spec" \
  "$address_datum_field_predicate_theorems" \
  "$address_datum_field_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster address-datum-field-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem output_address_datum_field_predicate_implies_accepts' \
  'OUTPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-FIELD 0 EQUAL TO EXPECTED-OWNER COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtAddressDatumFieldEqualsCount (cabolData_owner_address ctx) 0 (cabolData_expected_owner ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'theorem output_address_datum_field_tag_predicate_implies_accepts' \
  'OUTPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-FIELD 0 CONSTR-TAG IS 0 COUNT 2 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtAddressDatumFieldConstrTagCount (cabolData_owner_address ctx) 0 (0) ctx.scriptContextTxInfo.txInfoOutputs) (2) ->' \
  'theorem input_address_datum_field_predicate_implies_accepts' \
  'INPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-FIELD 0 EQUAL TO EXPECTED-OWNER COUNT 3 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressDatumFieldEqualsCount (cabolData_owner_address ctx) 0 (cabolData_expected_owner ctx) ctx.scriptContextTxInfo.txInfoInputs) (3) ->' \
  'theorem input_address_datum_field_tag_predicate_implies_accepts' \
  'INPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-FIELD 0 CONSTR-TAG IS 0 COUNT 4 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressDatumFieldConstrTagCount (cabolData_owner_address ctx) 0 (0) ctx.scriptContextTxInfo.txInfoInputs) (4) ->' \
  'theorem reference_input_address_datum_field_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-FIELD 0 EQUAL TO EXPECTED-OWNER COUNT 5 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressDatumFieldEqualsCount (cabolData_owner_address ctx) 0 (cabolData_expected_owner ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (5) ->' \
  'theorem reference_input_address_datum_field_tag_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-FIELD 0 CONSTR-TAG IS 0 COUNT 6 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressDatumFieldConstrTagCount (cabolData_owner_address ctx) 0 (0) ctx.scriptContextTxInfo.txInfoReferenceInputs) (6) ->' \
  'isSuccessful (applied_blaster_address_datum_field_predicate_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$address_datum_field_predicate_theorems"; then
    echo -e "${RED}missing address-datum-field-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$address_datum_field_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_expected_owner (ctx : ScriptContext) : Data :=' \
  'Data.B "owner"' \
  'def cabolData_owner_address (ctx : ScriptContext) : Data :=' \
  'Data.Constr 0 [Data.Constr 1 [Data.B { data := String.mk [Char.ofUInt8' \
  'def cabolOutputsAtAddressDatumFieldEqualsCount' \
  'def cabolOutputsAtAddressDatumFieldConstrTagCount' \
  'def cabolInputsAtAddressDatumFieldEqualsCount' \
  'def cabolInputsAtAddressDatumFieldConstrTagCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$address_datum_field_predicate_spec"; then
    echo -e "${RED}missing address-datum-field-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$address_datum_field_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-ADDRESS-DATUM-FIELD-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_address_datum_field_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["OUTPUT-ADDRESS-DATUM-FIELD-PREDICATE-IMPLIES-ACCEPTS", "OUTPUT-ADDRESS-DATUM-FIELD-TAG-PREDICATE-IMPLIES-ACCEPTS", "INPUT-ADDRESS-DATUM-FIELD-PREDICATE-IMPLIES-ACCEPTS", "INPUT-ADDRESS-DATUM-FIELD-TAG-PREDICATE-IMPLIES-ACCEPTS", "REFERENCE-INPUT-ADDRESS-DATUM-FIELD-PREDICATE-IMPLIES-ACCEPTS", "REFERENCE-INPUT-ADDRESS-DATUM-FIELD-TAG-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_address_datum_field_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-FIELD 0 EQUAL TO EXPECTED-OWNER COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"conclusion": "REFERENCE-INPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-FIELD 0 CONSTR-TAG IS 0 COUNT 6 THEN SCRIPT ACCEPTS"' \
  '"leanName": "output_address_datum_field_predicate_implies_accepts"' \
  '"leanName": "reference_input_address_datum_field_tag_predicate_implies_accepts"'
do
  if ! grep -qF -- "$expected" "$address_datum_field_predicate_manifest"; then
    echo -e "${RED}missing address-datum-field-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$address_datum_field_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster address-datum-field-predicate-accepts theorem fixture generation${NC}"

address_datum_field_compare_predicate_src="test/contracts/blaster_address_datum_field_compare_predicate_accepts_theorem_test.cabol"
address_datum_field_compare_predicate_uplc="$TMPDIR/blaster_address_datum_field_compare_predicate_accepts_theorem_test.uplc"
address_datum_field_compare_predicate_project="$TMPDIR/blaster-address-datum-field-compare-predicate-accepts"
address_datum_field_compare_predicate_spec="$address_datum_field_compare_predicate_project/CabolBlaster/Spec.lean"
address_datum_field_compare_predicate_theorems="$address_datum_field_compare_predicate_project/CabolBlaster/Theorems.lean"
address_datum_field_compare_predicate_manifest="$address_datum_field_compare_predicate_project/manifest.json"

"$CABOL" compile "$address_datum_field_compare_predicate_src" -o "$address_datum_field_compare_predicate_uplc" --blaster "$address_datum_field_compare_predicate_project" >/dev/null

for path in \
  "$address_datum_field_compare_predicate_project/lakefile.lean" \
  "$address_datum_field_compare_predicate_project/lean-toolchain" \
  "$address_datum_field_compare_predicate_project/CabolBlaster.lean" \
  "$address_datum_field_compare_predicate_project/artifacts/blaster_address_datum_field_compare_predicate_accepts_theorem_test.uplc" \
  "$address_datum_field_compare_predicate_project/artifacts/blaster_address_datum_field_compare_predicate_accepts_theorem_test.flat" \
  "$address_datum_field_compare_predicate_project/artifacts/blaster_address_datum_field_compare_predicate_accepts_theorem_test.single-cbor.hex" \
  "$address_datum_field_compare_predicate_spec" \
  "$address_datum_field_compare_predicate_theorems" \
  "$address_datum_field_compare_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster address-datum-field-compare-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem output_address_datum_field_less_predicate_implies_accepts' \
  'OUTPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-FIELD 0 IS LESS THAN 10 COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtAddressDatumFieldIntegerCompareCount (cabolData_owner_address ctx) 0 CabolIntegerComparison.lessThan (10) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'theorem output_address_datum_field_not_greater_predicate_implies_accepts' \
  'OUTPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-FIELD 0 IS NOT GREATER THAN 20 COUNT 2 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtAddressDatumFieldIntegerCompareCount (cabolData_owner_address ctx) 0 CabolIntegerComparison.notGreaterThan (20) ctx.scriptContextTxInfo.txInfoOutputs) (2) ->' \
  'theorem input_address_datum_field_greater_predicate_implies_accepts' \
  'INPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-FIELD 0 IS GREATER THAN 30 COUNT 3 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressDatumFieldIntegerCompareCount (cabolData_owner_address ctx) 0 CabolIntegerComparison.greaterThan (30) ctx.scriptContextTxInfo.txInfoInputs) (3) ->' \
  'theorem input_address_datum_field_not_less_predicate_implies_accepts' \
  'INPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-FIELD 0 IS NOT LESS THAN 40 COUNT 4 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressDatumFieldIntegerCompareCount (cabolData_owner_address ctx) 0 CabolIntegerComparison.notLessThan (40) ctx.scriptContextTxInfo.txInfoInputs) (4) ->' \
  'theorem reference_input_address_datum_field_less_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-FIELD 0 IS LESS THAN 50 COUNT 5 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressDatumFieldIntegerCompareCount (cabolData_owner_address ctx) 0 CabolIntegerComparison.lessThan (50) ctx.scriptContextTxInfo.txInfoReferenceInputs) (5) ->' \
  'theorem reference_input_address_datum_field_not_greater_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-FIELD 0 IS NOT GREATER THAN 60 COUNT 6 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressDatumFieldIntegerCompareCount (cabolData_owner_address ctx) 0 CabolIntegerComparison.notGreaterThan (60) ctx.scriptContextTxInfo.txInfoReferenceInputs) (6) ->' \
  'isSuccessful (applied_blaster_address_datum_field_compare_predicate_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$address_datum_field_compare_predicate_theorems"; then
    echo -e "${RED}missing address-datum-field-compare-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$address_datum_field_compare_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_owner_address (ctx : ScriptContext) : Data :=' \
  'inductive CabolIntegerComparison where' \
  'def cabolOutputInlineDatumFieldIntegerCompare' \
  'def cabolOutputsAtAddressDatumFieldIntegerCompareCount' \
  'def cabolInputsAtAddressDatumFieldIntegerCompareCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$address_datum_field_compare_predicate_spec"; then
    echo -e "${RED}missing address-datum-field-compare-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$address_datum_field_compare_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-ADDRESS-DATUM-FIELD-COMPARE-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_address_datum_field_compare_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["OUTPUT-ADDRESS-DATUM-FIELD-LESS-PREDICATE-IMPLIES-ACCEPTS", "OUTPUT-ADDRESS-DATUM-FIELD-NOT-GREATER-PREDICATE-IMPLIES-ACCEPTS", "INPUT-ADDRESS-DATUM-FIELD-GREATER-PREDICATE-IMPLIES-ACCEPTS", "INPUT-ADDRESS-DATUM-FIELD-NOT-LESS-PREDICATE-IMPLIES-ACCEPTS", "REFERENCE-INPUT-ADDRESS-DATUM-FIELD-LESS-PREDICATE-IMPLIES-ACCEPTS", "REFERENCE-INPUT-ADDRESS-DATUM-FIELD-NOT-GREATER-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_address_datum_field_compare_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-FIELD 0 IS LESS THAN 10 COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"conclusion": "REFERENCE-INPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM-FIELD 0 IS NOT GREATER THAN 60 COUNT 6 THEN SCRIPT ACCEPTS"' \
  '"leanName": "output_address_datum_field_less_predicate_implies_accepts"' \
  '"leanName": "reference_input_address_datum_field_not_greater_predicate_implies_accepts"'
do
  if ! grep -qF -- "$expected" "$address_datum_field_compare_predicate_manifest"; then
    echo -e "${RED}missing address-datum-field-compare-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$address_datum_field_compare_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster address-datum-field-compare-predicate-accepts theorem fixture generation${NC}"

address_datum_from_predicate_src="test/contracts/blaster_address_datum_from_predicate_accepts_theorem_test.cabol"
address_datum_from_predicate_uplc="$TMPDIR/blaster_address_datum_from_predicate_accepts_theorem_test.uplc"
address_datum_from_predicate_project="$TMPDIR/blaster-address-datum-from-predicate-accepts"
address_datum_from_predicate_spec="$address_datum_from_predicate_project/CabolBlaster/Spec.lean"
address_datum_from_predicate_theorems="$address_datum_from_predicate_project/CabolBlaster/Theorems.lean"
address_datum_from_predicate_manifest="$address_datum_from_predicate_project/manifest.json"

"$CABOL" compile "$address_datum_from_predicate_src" -o "$address_datum_from_predicate_uplc" --blaster "$address_datum_from_predicate_project" >/dev/null

for path in \
  "$address_datum_from_predicate_project/lakefile.lean" \
  "$address_datum_from_predicate_project/lean-toolchain" \
  "$address_datum_from_predicate_project/CabolBlaster.lean" \
  "$address_datum_from_predicate_project/artifacts/blaster_address_datum_from_predicate_accepts_theorem_test.uplc" \
  "$address_datum_from_predicate_project/artifacts/blaster_address_datum_from_predicate_accepts_theorem_test.flat" \
  "$address_datum_from_predicate_project/artifacts/blaster_address_datum_from_predicate_accepts_theorem_test.single-cbor.hex" \
  "$address_datum_from_predicate_spec" \
  "$address_datum_from_predicate_theorems" \
  "$address_datum_from_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster address-datum-from-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem output_address_datum_from_predicate_implies_accepts' \
  'OUTPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM FROM POOL-DATUM REPLACING RESERVE-A BY NEXT-RESERVE-A OF POOL-REDEEMER COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtAddressDatumEqualsCount (cabolData_owner_address ctx) (Data.Constr 0 [cabolData_next_reserve_a_of_pool_redeemer ctx' \
  'ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'theorem input_address_datum_from_predicate_implies_accepts' \
  'INPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM FROM POOL-DATUM REPLACING RESERVE-A BY NEXT-RESERVE-A OF POOL-REDEEMER COUNT 2 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressDatumEqualsCount (cabolData_owner_address ctx) (Data.Constr 0 [cabolData_next_reserve_a_of_pool_redeemer ctx' \
  'ctx.scriptContextTxInfo.txInfoInputs) (2) ->' \
  'theorem reference_input_address_datum_from_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM FROM POOL-DATUM REPLACING RESERVE-A BY NEXT-RESERVE-A OF POOL-REDEEMER COUNT 3 THEN SCRIPT ACCEPTS' \
  'ctx.scriptContextTxInfo.txInfoReferenceInputs) (3) ->' \
  'isSuccessful (applied_blaster_address_datum_from_predicate_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$address_datum_from_predicate_theorems"; then
    echo -e "${RED}missing address-datum-from-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$address_datum_from_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_next_reserve_a_of_pool_redeemer (ctx : ScriptContext) : Data :=' \
  'def cabolData_owner_address (ctx : ScriptContext) : Data :=' \
  'Data.Constr 0 [Data.Constr 1 [Data.B { data := String.mk [Char.ofUInt8' \
  'def cabolOutputsAtAddressDatumEqualsCount' \
  'def cabolInputsAtAddressDatumEqualsCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$address_datum_from_predicate_spec"; then
    echo -e "${RED}missing address-datum-from-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$address_datum_from_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-ADDRESS-DATUM-FROM-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_address_datum_from_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["OUTPUT-ADDRESS-DATUM-FROM-PREDICATE-IMPLIES-ACCEPTS", "INPUT-ADDRESS-DATUM-FROM-PREDICATE-IMPLIES-ACCEPTS", "REFERENCE-INPUT-ADDRESS-DATUM-FROM-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_address_datum_from_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM FROM POOL-DATUM REPLACING RESERVE-A BY NEXT-RESERVE-A OF POOL-REDEEMER COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"conclusion": "REFERENCE-INPUTS AT ADDRESS OWNER-ADDRESS WITH DATUM FROM POOL-DATUM REPLACING RESERVE-A BY NEXT-RESERVE-A OF POOL-REDEEMER COUNT 3 THEN SCRIPT ACCEPTS"' \
  '"leanName": "output_address_datum_from_predicate_implies_accepts"' \
  '"leanName": "reference_input_address_datum_from_predicate_implies_accepts"'
do
  if ! grep -qF -- "$expected" "$address_datum_from_predicate_manifest"; then
    echo -e "${RED}missing address-datum-from-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$address_datum_from_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster address-datum-from-predicate-accepts theorem fixture generation${NC}"

output_address_lovelace_predicate_src="test/contracts/blaster_output_address_lovelace_predicate_accepts_theorem_test.cabol"
output_address_lovelace_predicate_uplc="$TMPDIR/blaster_output_address_lovelace_predicate_accepts_theorem_test.uplc"
output_address_lovelace_predicate_project="$TMPDIR/blaster-output-address-lovelace-predicate-accepts"
output_address_lovelace_predicate_spec="$output_address_lovelace_predicate_project/CabolBlaster/Spec.lean"
output_address_lovelace_predicate_theorems="$output_address_lovelace_predicate_project/CabolBlaster/Theorems.lean"
output_address_lovelace_predicate_manifest="$output_address_lovelace_predicate_project/manifest.json"

"$CABOL" compile "$output_address_lovelace_predicate_src" -o "$output_address_lovelace_predicate_uplc" --blaster "$output_address_lovelace_predicate_project" >/dev/null

for path in \
  "$output_address_lovelace_predicate_project/lakefile.lean" \
  "$output_address_lovelace_predicate_project/lean-toolchain" \
  "$output_address_lovelace_predicate_project/CabolBlaster.lean" \
  "$output_address_lovelace_predicate_project/artifacts/blaster_output_address_lovelace_predicate_accepts_theorem_test.uplc" \
  "$output_address_lovelace_predicate_project/artifacts/blaster_output_address_lovelace_predicate_accepts_theorem_test.flat" \
  "$output_address_lovelace_predicate_project/artifacts/blaster_output_address_lovelace_predicate_accepts_theorem_test.single-cbor.hex" \
  "$output_address_lovelace_predicate_spec" \
  "$output_address_lovelace_predicate_theorems" \
  "$output_address_lovelace_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster output-address-lovelace-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem seller_output_address_lovelace_predicate_implies_accepts' \
  'OUTPUTS AT ADDRESS SELLER-ADDRESS WITH LOVELACE AT LEAST 2000000 COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtAddressLovelaceAtLeastCount (cabolData_seller_address ctx) (2000000) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolBlasterDiagnostic_seller_output_address_lovelace_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_output_address_lovelace_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_seller_output_address_lovelace_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_seller_output_address_lovelace_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_seller_output_address_lovelace_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_output_address_lovelace_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$output_address_lovelace_predicate_theorems"; then
    echo -e "${RED}missing output-address-lovelace-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_address_lovelace_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_seller_address (ctx : ScriptContext) : Data :=' \
  'Data.Constr 0 [Data.Constr 0 [Data.B { data := String.mk [Char.ofUInt8' \
  'def cabolOutputsAtAddressLovelaceAtLeastCount' \
  'lovelaceOf output.txOutValue >= minimum' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$output_address_lovelace_predicate_spec"; then
    echo -e "${RED}missing output-address-lovelace-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_address_lovelace_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-OUTPUT-ADDRESS-LOVELACE-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_output_address_lovelace_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["SELLER-OUTPUT-ADDRESS-LOVELACE-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_output_address_lovelace_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT ADDRESS SELLER-ADDRESS WITH LOVELACE AT LEAST 2000000 COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["OUTPUTS AT ADDRESS SELLER-ADDRESS WITH LOVELACE AT LEAST 2000000 COUNT 1"]' \
  '"theoremDeclarations": [' \
  '"leanName": "seller_output_address_lovelace_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_seller_output_address_lovelace_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$output_address_lovelace_predicate_manifest"; then
    echo -e "${RED}missing output-address-lovelace-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$output_address_lovelace_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster output-address-lovelace-predicate-accepts theorem fixture generation${NC}"

output_address_count_predicate_src="test/contracts/blaster_output_address_count_predicate_accepts_theorem_test.cabol"
output_address_count_predicate_uplc="$TMPDIR/blaster_output_address_count_predicate_accepts_theorem_test.uplc"
output_address_count_predicate_project="$TMPDIR/blaster-output-address-count-predicate-accepts"
output_address_count_predicate_spec="$output_address_count_predicate_project/CabolBlaster/Spec.lean"
output_address_count_predicate_theorems="$output_address_count_predicate_project/CabolBlaster/Theorems.lean"
output_address_count_predicate_manifest="$output_address_count_predicate_project/manifest.json"

"$CABOL" compile "$output_address_count_predicate_src" -o "$output_address_count_predicate_uplc" --blaster "$output_address_count_predicate_project" >/dev/null

for path in \
  "$output_address_count_predicate_project/lakefile.lean" \
  "$output_address_count_predicate_project/lean-toolchain" \
  "$output_address_count_predicate_project/CabolBlaster.lean" \
  "$output_address_count_predicate_project/artifacts/blaster_output_address_count_predicate_accepts_theorem_test.uplc" \
  "$output_address_count_predicate_project/artifacts/blaster_output_address_count_predicate_accepts_theorem_test.flat" \
  "$output_address_count_predicate_project/artifacts/blaster_output_address_count_predicate_accepts_theorem_test.single-cbor.hex" \
  "$output_address_count_predicate_spec" \
  "$output_address_count_predicate_theorems" \
  "$output_address_count_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster output-address-count-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem seller_output_address_count_predicate_implies_accepts' \
  'OUTPUTS AT ADDRESS SELLER-ADDRESS COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtAddressCount (cabolData_seller_address ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolBlasterDiagnostic_seller_output_address_count_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_output_address_count_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_seller_output_address_count_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_seller_output_address_count_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_seller_output_address_count_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_output_address_count_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$output_address_count_predicate_theorems"; then
    echo -e "${RED}missing output-address-count-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_address_count_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_seller_address (ctx : ScriptContext) : Data :=' \
  'Data.Constr 0 [Data.Constr 0 [Data.B { data := String.mk [Char.ofUInt8' \
  'def cabolOutputsAtAddressCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$output_address_count_predicate_spec"; then
    echo -e "${RED}missing output-address-count-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_address_count_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-OUTPUT-ADDRESS-COUNT-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_output_address_count_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["SELLER-OUTPUT-ADDRESS-COUNT-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_output_address_count_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT ADDRESS SELLER-ADDRESS COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["OUTPUTS AT ADDRESS SELLER-ADDRESS COUNT 1"]' \
  '"theoremDeclarations": [' \
  '"leanName": "seller_output_address_count_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_seller_output_address_count_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$output_address_count_predicate_manifest"; then
    echo -e "${RED}missing output-address-count-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$output_address_count_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster output-address-count-predicate-accepts theorem fixture generation${NC}"

output_address_lovelace_total_predicate_src="test/contracts/blaster_output_address_lovelace_total_predicate_accepts_theorem_test.cabol"
output_address_lovelace_total_predicate_uplc="$TMPDIR/blaster_output_address_lovelace_total_predicate_accepts_theorem_test.uplc"
output_address_lovelace_total_predicate_project="$TMPDIR/blaster-output-address-lovelace-total-predicate-accepts"
output_address_lovelace_total_predicate_spec="$output_address_lovelace_total_predicate_project/CabolBlaster/Spec.lean"
output_address_lovelace_total_predicate_theorems="$output_address_lovelace_total_predicate_project/CabolBlaster/Theorems.lean"
output_address_lovelace_total_predicate_manifest="$output_address_lovelace_total_predicate_project/manifest.json"

"$CABOL" compile "$output_address_lovelace_total_predicate_src" -o "$output_address_lovelace_total_predicate_uplc" --blaster "$output_address_lovelace_total_predicate_project" >/dev/null

for path in \
  "$output_address_lovelace_total_predicate_project/lakefile.lean" \
  "$output_address_lovelace_total_predicate_project/lean-toolchain" \
  "$output_address_lovelace_total_predicate_project/CabolBlaster.lean" \
  "$output_address_lovelace_total_predicate_project/artifacts/blaster_output_address_lovelace_total_predicate_accepts_theorem_test.uplc" \
  "$output_address_lovelace_total_predicate_project/artifacts/blaster_output_address_lovelace_total_predicate_accepts_theorem_test.flat" \
  "$output_address_lovelace_total_predicate_project/artifacts/blaster_output_address_lovelace_total_predicate_accepts_theorem_test.single-cbor.hex" \
  "$output_address_lovelace_total_predicate_spec" \
  "$output_address_lovelace_total_predicate_theorems" \
  "$output_address_lovelace_total_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster output-address-lovelace-total-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem seller_output_address_lovelace_total_predicate_implies_accepts' \
  'OUTPUTS AT ADDRESS SELLER-ADDRESS WITH LOVELACE TOTAL-QUANTITY 2000000 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtAddressLovelaceTotalQuantity (cabolData_seller_address ctx) ctx.scriptContextTxInfo.txInfoOutputs) (2000000) ->' \
  'cabolBlasterDiagnostic_seller_output_address_lovelace_total_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_output_address_lovelace_total_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_seller_output_address_lovelace_total_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_seller_output_address_lovelace_total_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_seller_output_address_lovelace_total_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_output_address_lovelace_total_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$output_address_lovelace_total_predicate_theorems"; then
    echo -e "${RED}missing output-address-lovelace-total-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_address_lovelace_total_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_seller_address (ctx : ScriptContext) : Data :=' \
  'Data.Constr 0 [Data.Constr 0 [Data.B { data := String.mk [Char.ofUInt8' \
  'def cabolOutputsAtAddressLovelaceTotalQuantity' \
  'lovelaceOf output.txOutValue' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$output_address_lovelace_total_predicate_spec"; then
    echo -e "${RED}missing output-address-lovelace-total-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$output_address_lovelace_total_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-OUTPUT-ADDRESS-LOVELACE-TOTAL-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_output_address_lovelace_total_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["SELLER-OUTPUT-ADDRESS-LOVELACE-TOTAL-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_output_address_lovelace_total_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT ADDRESS SELLER-ADDRESS WITH LOVELACE TOTAL-QUANTITY 2000000 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["OUTPUTS AT ADDRESS SELLER-ADDRESS WITH LOVELACE TOTAL-QUANTITY 2000000"]' \
  '"theoremDeclarations": [' \
  '"leanName": "seller_output_address_lovelace_total_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_seller_output_address_lovelace_total_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$output_address_lovelace_total_predicate_manifest"; then
    echo -e "${RED}missing output-address-lovelace-total-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$output_address_lovelace_total_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster output-address-lovelace-total-predicate-accepts theorem fixture generation${NC}"

input_asset_predicate_src="test/contracts/blaster_input_asset_predicate_accepts_theorem_test.cabol"
input_asset_predicate_uplc="$TMPDIR/blaster_input_asset_predicate_accepts_theorem_test.uplc"
input_asset_predicate_project="$TMPDIR/blaster-input-asset-predicate-accepts"
input_asset_predicate_spec="$input_asset_predicate_project/CabolBlaster/Spec.lean"
input_asset_predicate_theorems="$input_asset_predicate_project/CabolBlaster/Theorems.lean"
input_asset_predicate_manifest="$input_asset_predicate_project/manifest.json"

"$CABOL" compile "$input_asset_predicate_src" -o "$input_asset_predicate_uplc" --blaster "$input_asset_predicate_project" >/dev/null

for path in \
  "$input_asset_predicate_project/lakefile.lean" \
  "$input_asset_predicate_project/lean-toolchain" \
  "$input_asset_predicate_project/CabolBlaster.lean" \
  "$input_asset_predicate_project/artifacts/blaster_input_asset_predicate_accepts_theorem_test.uplc" \
  "$input_asset_predicate_project/artifacts/blaster_input_asset_predicate_accepts_theorem_test.flat" \
  "$input_asset_predicate_project/artifacts/blaster_input_asset_predicate_accepts_theorem_test.single-cbor.hex" \
  "$input_asset_predicate_spec" \
  "$input_asset_predicate_theorems" \
  "$input_asset_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster input-asset-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem pool_input_asset_predicate_implies_accepts' \
  'INPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashAssetCount cabolScriptHash_pool_script (cabolBytes_expected_policy ctx) (cabolTokenName_expected_asset ctx) ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolBlasterDiagnostic_pool_input_asset_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_input_asset_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_pool_input_asset_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_pool_input_asset_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_pool_input_asset_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_input_asset_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$input_asset_predicate_theorems"; then
    echo -e "${RED}missing input-asset-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$input_asset_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolBytes_expected_policy (ctx : ScriptContext) : CurrencySymbol :=' \
  '{ data := String.mk [Char.ofUInt8' \
  'def cabolTokenName_expected_asset (ctx : ScriptContext) : TokenName :=' \
  '"POOL"' \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolAssetPresentInTokens' \
  'def cabolAssetPresentInValue' \
  'def cabolInputsAtScriptHashAssetCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$input_asset_predicate_spec"; then
    echo -e "${RED}missing input-asset-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$input_asset_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-INPUT-ASSET-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_input_asset_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["POOL-INPUT-ASSET-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_input_asset_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "INPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["INPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET COUNT 1"]' \
  '"theoremDeclarations": [' \
  '"leanName": "pool_input_asset_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_pool_input_asset_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$input_asset_predicate_manifest"; then
    echo -e "${RED}missing input-asset-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$input_asset_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster input-asset-predicate-accepts theorem fixture generation${NC}"

input_address_count_predicate_src="test/contracts/blaster_input_address_count_predicate_accepts_theorem_test.cabol"
input_address_count_predicate_uplc="$TMPDIR/blaster_input_address_count_predicate_accepts_theorem_test.uplc"
input_address_count_predicate_project="$TMPDIR/blaster-input-address-count-predicate-accepts"
input_address_count_predicate_spec="$input_address_count_predicate_project/CabolBlaster/Spec.lean"
input_address_count_predicate_theorems="$input_address_count_predicate_project/CabolBlaster/Theorems.lean"
input_address_count_predicate_manifest="$input_address_count_predicate_project/manifest.json"

"$CABOL" compile "$input_address_count_predicate_src" -o "$input_address_count_predicate_uplc" --blaster "$input_address_count_predicate_project" >/dev/null

for path in \
  "$input_address_count_predicate_project/lakefile.lean" \
  "$input_address_count_predicate_project/lean-toolchain" \
  "$input_address_count_predicate_project/CabolBlaster.lean" \
  "$input_address_count_predicate_project/artifacts/blaster_input_address_count_predicate_accepts_theorem_test.uplc" \
  "$input_address_count_predicate_project/artifacts/blaster_input_address_count_predicate_accepts_theorem_test.flat" \
  "$input_address_count_predicate_project/artifacts/blaster_input_address_count_predicate_accepts_theorem_test.single-cbor.hex" \
  "$input_address_count_predicate_spec" \
  "$input_address_count_predicate_theorems" \
  "$input_address_count_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster input-address-count-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem owner_input_address_count_predicate_implies_accepts' \
  'INPUTS AT ADDRESS OWNER-ADDRESS COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressCount (cabolData_owner_address ctx) ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolBlasterDiagnostic_owner_input_address_count_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_input_address_count_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_owner_input_address_count_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_owner_input_address_count_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_owner_input_address_count_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_input_address_count_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$input_address_count_predicate_theorems"; then
    echo -e "${RED}missing input-address-count-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$input_address_count_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_owner_address (ctx : ScriptContext) : Data :=' \
  'Data.Constr 0 [Data.Constr 1 [Data.B { data := String.mk [Char.ofUInt8' \
  'def cabolInputsAtAddressCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$input_address_count_predicate_spec"; then
    echo -e "${RED}missing input-address-count-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$input_address_count_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-INPUT-ADDRESS-COUNT-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_input_address_count_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["OWNER-INPUT-ADDRESS-COUNT-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_input_address_count_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "INPUTS AT ADDRESS OWNER-ADDRESS COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["INPUTS AT ADDRESS OWNER-ADDRESS COUNT 1"]' \
  '"theoremDeclarations": [' \
  '"leanName": "owner_input_address_count_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_owner_input_address_count_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$input_address_count_predicate_manifest"; then
    echo -e "${RED}missing input-address-count-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$input_address_count_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster input-address-count-predicate-accepts theorem fixture generation${NC}"

input_address_lovelace_total_predicate_src="test/contracts/blaster_input_address_lovelace_total_predicate_accepts_theorem_test.cabol"
input_address_lovelace_total_predicate_uplc="$TMPDIR/blaster_input_address_lovelace_total_predicate_accepts_theorem_test.uplc"
input_address_lovelace_total_predicate_project="$TMPDIR/blaster-input-address-lovelace-total-predicate-accepts"
input_address_lovelace_total_predicate_spec="$input_address_lovelace_total_predicate_project/CabolBlaster/Spec.lean"
input_address_lovelace_total_predicate_theorems="$input_address_lovelace_total_predicate_project/CabolBlaster/Theorems.lean"
input_address_lovelace_total_predicate_manifest="$input_address_lovelace_total_predicate_project/manifest.json"

"$CABOL" compile "$input_address_lovelace_total_predicate_src" -o "$input_address_lovelace_total_predicate_uplc" --blaster "$input_address_lovelace_total_predicate_project" >/dev/null

for path in \
  "$input_address_lovelace_total_predicate_project/lakefile.lean" \
  "$input_address_lovelace_total_predicate_project/lean-toolchain" \
  "$input_address_lovelace_total_predicate_project/CabolBlaster.lean" \
  "$input_address_lovelace_total_predicate_project/artifacts/blaster_input_address_lovelace_total_predicate_accepts_theorem_test.uplc" \
  "$input_address_lovelace_total_predicate_project/artifacts/blaster_input_address_lovelace_total_predicate_accepts_theorem_test.flat" \
  "$input_address_lovelace_total_predicate_project/artifacts/blaster_input_address_lovelace_total_predicate_accepts_theorem_test.single-cbor.hex" \
  "$input_address_lovelace_total_predicate_spec" \
  "$input_address_lovelace_total_predicate_theorems" \
  "$input_address_lovelace_total_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster input-address-lovelace-total-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem owner_input_address_lovelace_total_predicate_implies_accepts' \
  'INPUTS AT ADDRESS OWNER-ADDRESS WITH LOVELACE TOTAL-QUANTITY 3000000 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressLovelaceTotalQuantity (cabolData_owner_address ctx) ctx.scriptContextTxInfo.txInfoInputs) (3000000) ->' \
  'cabolBlasterDiagnostic_owner_input_address_lovelace_total_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_input_address_lovelace_total_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_owner_input_address_lovelace_total_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_owner_input_address_lovelace_total_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_owner_input_address_lovelace_total_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_input_address_lovelace_total_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$input_address_lovelace_total_predicate_theorems"; then
    echo -e "${RED}missing input-address-lovelace-total-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$input_address_lovelace_total_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_owner_address (ctx : ScriptContext) : Data :=' \
  'Data.Constr 0 [Data.Constr 1 [Data.B { data := String.mk [Char.ofUInt8' \
  'def cabolInputsAtAddressLovelaceTotalQuantity' \
  'lovelaceOf input.txInInfoResolved.txOutValue' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$input_address_lovelace_total_predicate_spec"; then
    echo -e "${RED}missing input-address-lovelace-total-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$input_address_lovelace_total_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-INPUT-ADDRESS-LOVELACE-TOTAL-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_input_address_lovelace_total_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["OWNER-INPUT-ADDRESS-LOVELACE-TOTAL-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_input_address_lovelace_total_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "INPUTS AT ADDRESS OWNER-ADDRESS WITH LOVELACE TOTAL-QUANTITY 3000000 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["INPUTS AT ADDRESS OWNER-ADDRESS WITH LOVELACE TOTAL-QUANTITY 3000000"]' \
  '"theoremDeclarations": [' \
  '"leanName": "owner_input_address_lovelace_total_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_owner_input_address_lovelace_total_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$input_address_lovelace_total_predicate_manifest"; then
    echo -e "${RED}missing input-address-lovelace-total-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$input_address_lovelace_total_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster input-address-lovelace-total-predicate-accepts theorem fixture generation${NC}"

input_address_asset_predicate_src="test/contracts/blaster_input_address_asset_predicate_accepts_theorem_test.cabol"
input_address_asset_predicate_uplc="$TMPDIR/blaster_input_address_asset_predicate_accepts_theorem_test.uplc"
input_address_asset_predicate_project="$TMPDIR/blaster-input-address-asset-predicate-accepts"
input_address_asset_predicate_spec="$input_address_asset_predicate_project/CabolBlaster/Spec.lean"
input_address_asset_predicate_theorems="$input_address_asset_predicate_project/CabolBlaster/Theorems.lean"
input_address_asset_predicate_manifest="$input_address_asset_predicate_project/manifest.json"

"$CABOL" compile "$input_address_asset_predicate_src" -o "$input_address_asset_predicate_uplc" --blaster "$input_address_asset_predicate_project" >/dev/null

for path in \
  "$input_address_asset_predicate_project/lakefile.lean" \
  "$input_address_asset_predicate_project/lean-toolchain" \
  "$input_address_asset_predicate_project/CabolBlaster.lean" \
  "$input_address_asset_predicate_project/artifacts/blaster_input_address_asset_predicate_accepts_theorem_test.uplc" \
  "$input_address_asset_predicate_project/artifacts/blaster_input_address_asset_predicate_accepts_theorem_test.flat" \
  "$input_address_asset_predicate_project/artifacts/blaster_input_address_asset_predicate_accepts_theorem_test.single-cbor.hex" \
  "$input_address_asset_predicate_spec" \
  "$input_address_asset_predicate_theorems" \
  "$input_address_asset_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster input-address-asset-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem owner_input_address_asset_predicate_implies_accepts' \
  'INPUTS AT ADDRESS OWNER-ADDRESS CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressAssetCount (cabolData_owner_address ctx) (cabolBytes_expected_policy ctx) (cabolTokenName_expected_asset ctx) ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolBlasterDiagnostic_owner_input_address_asset_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_input_address_asset_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_owner_input_address_asset_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_owner_input_address_asset_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_owner_input_address_asset_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_input_address_asset_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$input_address_asset_predicate_theorems"; then
    echo -e "${RED}missing input-address-asset-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$input_address_asset_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolBytes_expected_policy (ctx : ScriptContext) : CurrencySymbol :=' \
  '{ data := String.mk [Char.ofUInt8' \
  'def cabolTokenName_expected_asset (ctx : ScriptContext) : TokenName :=' \
  '"POOL"' \
  'def cabolData_owner_address (ctx : ScriptContext) : Data :=' \
  'Data.Constr 0 [Data.Constr 1 [Data.B { data := String.mk [Char.ofUInt8' \
  'def cabolAssetPresentInTokens' \
  'def cabolAssetPresentInValue' \
  'def cabolInputsAtAddressAssetCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$input_address_asset_predicate_spec"; then
    echo -e "${RED}missing input-address-asset-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$input_address_asset_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-INPUT-ADDRESS-ASSET-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_input_address_asset_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["OWNER-INPUT-ADDRESS-ASSET-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_input_address_asset_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "INPUTS AT ADDRESS OWNER-ADDRESS CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["INPUTS AT ADDRESS OWNER-ADDRESS CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET COUNT 1"]' \
  '"theoremDeclarations": [' \
  '"leanName": "owner_input_address_asset_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_owner_input_address_asset_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$input_address_asset_predicate_manifest"; then
    echo -e "${RED}missing input-address-asset-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$input_address_asset_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster input-address-asset-predicate-accepts theorem fixture generation${NC}"

input_address_lovelace_predicate_src="test/contracts/blaster_input_address_lovelace_predicate_accepts_theorem_test.cabol"
input_address_lovelace_predicate_uplc="$TMPDIR/blaster_input_address_lovelace_predicate_accepts_theorem_test.uplc"
input_address_lovelace_predicate_project="$TMPDIR/blaster-input-address-lovelace-predicate-accepts"
input_address_lovelace_predicate_spec="$input_address_lovelace_predicate_project/CabolBlaster/Spec.lean"
input_address_lovelace_predicate_theorems="$input_address_lovelace_predicate_project/CabolBlaster/Theorems.lean"
input_address_lovelace_predicate_manifest="$input_address_lovelace_predicate_project/manifest.json"

"$CABOL" compile "$input_address_lovelace_predicate_src" -o "$input_address_lovelace_predicate_uplc" --blaster "$input_address_lovelace_predicate_project" >/dev/null

for path in \
  "$input_address_lovelace_predicate_project/lakefile.lean" \
  "$input_address_lovelace_predicate_project/lean-toolchain" \
  "$input_address_lovelace_predicate_project/CabolBlaster.lean" \
  "$input_address_lovelace_predicate_project/artifacts/blaster_input_address_lovelace_predicate_accepts_theorem_test.uplc" \
  "$input_address_lovelace_predicate_project/artifacts/blaster_input_address_lovelace_predicate_accepts_theorem_test.flat" \
  "$input_address_lovelace_predicate_project/artifacts/blaster_input_address_lovelace_predicate_accepts_theorem_test.single-cbor.hex" \
  "$input_address_lovelace_predicate_spec" \
  "$input_address_lovelace_predicate_theorems" \
  "$input_address_lovelace_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster input-address-lovelace-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem owner_input_address_lovelace_predicate_implies_accepts' \
  'INPUTS AT ADDRESS OWNER-ADDRESS WITH LOVELACE AT LEAST 3000000 COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressLovelaceAtLeastCount (cabolData_owner_address ctx) (3000000) ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_input_address_lovelace_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_input_address_lovelace_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$input_address_lovelace_predicate_theorems"; then
    echo -e "${RED}missing input-address-lovelace-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$input_address_lovelace_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_owner_address (ctx : ScriptContext) : Data :=' \
  'Data.Constr 0 [Data.Constr 0 [Data.B { data := String.mk [Char.ofUInt8' \
  'def cabolInputsAtAddressLovelaceAtLeastCount' \
  'lovelaceOf input.txInInfoResolved.txOutValue >= minimum' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$input_address_lovelace_predicate_spec"; then
    echo -e "${RED}missing input-address-lovelace-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$input_address_lovelace_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-INPUT-ADDRESS-LOVELACE-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_input_address_lovelace_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["OWNER-INPUT-ADDRESS-LOVELACE-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_input_address_lovelace_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "INPUTS AT ADDRESS OWNER-ADDRESS WITH LOVELACE AT LEAST 3000000 COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["INPUTS AT ADDRESS OWNER-ADDRESS WITH LOVELACE AT LEAST 3000000 COUNT 1"]' \
  '"theoremDeclarations": [' \
  '"leanName": "owner_input_address_lovelace_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_owner_input_address_lovelace_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$input_address_lovelace_predicate_manifest"; then
    echo -e "${RED}missing input-address-lovelace-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$input_address_lovelace_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster input-address-lovelace-predicate-accepts theorem fixture generation${NC}"

reference_input_asset_predicate_src="test/contracts/blaster_reference_input_asset_predicate_accepts_theorem_test.cabol"
reference_input_asset_predicate_uplc="$TMPDIR/blaster_reference_input_asset_predicate_accepts_theorem_test.uplc"
reference_input_asset_predicate_project="$TMPDIR/blaster-reference-input-asset-predicate-accepts"
reference_input_asset_predicate_spec="$reference_input_asset_predicate_project/CabolBlaster/Spec.lean"
reference_input_asset_predicate_theorems="$reference_input_asset_predicate_project/CabolBlaster/Theorems.lean"
reference_input_asset_predicate_manifest="$reference_input_asset_predicate_project/manifest.json"

"$CABOL" compile "$reference_input_asset_predicate_src" -o "$reference_input_asset_predicate_uplc" --blaster "$reference_input_asset_predicate_project" >/dev/null

for path in \
  "$reference_input_asset_predicate_project/lakefile.lean" \
  "$reference_input_asset_predicate_project/lean-toolchain" \
  "$reference_input_asset_predicate_project/CabolBlaster.lean" \
  "$reference_input_asset_predicate_project/artifacts/blaster_reference_input_asset_predicate_accepts_theorem_test.uplc" \
  "$reference_input_asset_predicate_project/artifacts/blaster_reference_input_asset_predicate_accepts_theorem_test.flat" \
  "$reference_input_asset_predicate_project/artifacts/blaster_reference_input_asset_predicate_accepts_theorem_test.single-cbor.hex" \
  "$reference_input_asset_predicate_spec" \
  "$reference_input_asset_predicate_theorems" \
  "$reference_input_asset_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster reference-input-asset-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem pool_reference_input_asset_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashAssetCount cabolScriptHash_pool_script (cabolBytes_expected_policy ctx) (cabolTokenName_expected_asset ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (1) ->' \
  'cabolBlasterDiagnostic_pool_reference_input_asset_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_reference_input_asset_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_pool_reference_input_asset_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_pool_reference_input_asset_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_pool_reference_input_asset_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_reference_input_asset_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$reference_input_asset_predicate_theorems"; then
    echo -e "${RED}missing reference-input-asset-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_asset_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolBytes_expected_policy (ctx : ScriptContext) : CurrencySymbol :=' \
  '{ data := String.mk [Char.ofUInt8' \
  'def cabolTokenName_expected_asset (ctx : ScriptContext) : TokenName :=' \
  '"POOL"' \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolAssetPresentInTokens' \
  'def cabolAssetPresentInValue' \
  'def cabolInputsAtScriptHashAssetCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$reference_input_asset_predicate_spec"; then
    echo -e "${RED}missing reference-input-asset-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_asset_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-REFERENCE-INPUT-ASSET-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_reference_input_asset_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["POOL-REFERENCE-INPUT-ASSET-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_reference_input_asset_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET COUNT 1"]' \
  '"theoremDeclarations": [' \
  '"leanName": "pool_reference_input_asset_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_pool_reference_input_asset_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$reference_input_asset_predicate_manifest"; then
    echo -e "${RED}missing reference-input-asset-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_asset_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster reference-input-asset-predicate-accepts theorem fixture generation${NC}"

reference_input_address_count_predicate_src="test/contracts/blaster_reference_input_address_count_predicate_accepts_theorem_test.cabol"
reference_input_address_count_predicate_uplc="$TMPDIR/blaster_reference_input_address_count_predicate_accepts_theorem_test.uplc"
reference_input_address_count_predicate_project="$TMPDIR/blaster-reference-input-address-count-predicate-accepts"
reference_input_address_count_predicate_spec="$reference_input_address_count_predicate_project/CabolBlaster/Spec.lean"
reference_input_address_count_predicate_theorems="$reference_input_address_count_predicate_project/CabolBlaster/Theorems.lean"
reference_input_address_count_predicate_manifest="$reference_input_address_count_predicate_project/manifest.json"

"$CABOL" compile "$reference_input_address_count_predicate_src" -o "$reference_input_address_count_predicate_uplc" --blaster "$reference_input_address_count_predicate_project" >/dev/null

for path in \
  "$reference_input_address_count_predicate_project/lakefile.lean" \
  "$reference_input_address_count_predicate_project/lean-toolchain" \
  "$reference_input_address_count_predicate_project/CabolBlaster.lean" \
  "$reference_input_address_count_predicate_project/artifacts/blaster_reference_input_address_count_predicate_accepts_theorem_test.uplc" \
  "$reference_input_address_count_predicate_project/artifacts/blaster_reference_input_address_count_predicate_accepts_theorem_test.flat" \
  "$reference_input_address_count_predicate_project/artifacts/blaster_reference_input_address_count_predicate_accepts_theorem_test.single-cbor.hex" \
  "$reference_input_address_count_predicate_spec" \
  "$reference_input_address_count_predicate_theorems" \
  "$reference_input_address_count_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster reference-input-address-count-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem oracle_reference_input_address_count_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT ADDRESS ORACLE-ADDRESS COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressCount (cabolData_oracle_address ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (1) ->' \
  'cabolBlasterDiagnostic_oracle_reference_input_address_count_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_reference_input_address_count_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_oracle_reference_input_address_count_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_oracle_reference_input_address_count_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_oracle_reference_input_address_count_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_reference_input_address_count_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$reference_input_address_count_predicate_theorems"; then
    echo -e "${RED}missing reference-input-address-count-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_address_count_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_oracle_address (ctx : ScriptContext) : Data :=' \
  'Data.Constr 0 [Data.Constr 0 [Data.B { data := String.mk [Char.ofUInt8' \
  'def cabolInputsAtAddressCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$reference_input_address_count_predicate_spec"; then
    echo -e "${RED}missing reference-input-address-count-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_address_count_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-REFERENCE-INPUT-ADDRESS-COUNT-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_reference_input_address_count_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["ORACLE-REFERENCE-INPUT-ADDRESS-COUNT-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_reference_input_address_count_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "REFERENCE-INPUTS AT ADDRESS ORACLE-ADDRESS COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["REFERENCE-INPUTS AT ADDRESS ORACLE-ADDRESS COUNT 1"]' \
  '"theoremDeclarations": [' \
  '"leanName": "oracle_reference_input_address_count_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_oracle_reference_input_address_count_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$reference_input_address_count_predicate_manifest"; then
    echo -e "${RED}missing reference-input-address-count-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_address_count_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster reference-input-address-count-predicate-accepts theorem fixture generation${NC}"

reference_input_address_lovelace_total_predicate_src="test/contracts/blaster_reference_input_address_lovelace_total_predicate_accepts_theorem_test.cabol"
reference_input_address_lovelace_total_predicate_uplc="$TMPDIR/blaster_reference_input_address_lovelace_total_predicate_accepts_theorem_test.uplc"
reference_input_address_lovelace_total_predicate_project="$TMPDIR/blaster-reference-input-address-lovelace-total-predicate-accepts"
reference_input_address_lovelace_total_predicate_spec="$reference_input_address_lovelace_total_predicate_project/CabolBlaster/Spec.lean"
reference_input_address_lovelace_total_predicate_theorems="$reference_input_address_lovelace_total_predicate_project/CabolBlaster/Theorems.lean"
reference_input_address_lovelace_total_predicate_manifest="$reference_input_address_lovelace_total_predicate_project/manifest.json"

"$CABOL" compile "$reference_input_address_lovelace_total_predicate_src" -o "$reference_input_address_lovelace_total_predicate_uplc" --blaster "$reference_input_address_lovelace_total_predicate_project" >/dev/null

for path in \
  "$reference_input_address_lovelace_total_predicate_project/lakefile.lean" \
  "$reference_input_address_lovelace_total_predicate_project/lean-toolchain" \
  "$reference_input_address_lovelace_total_predicate_project/CabolBlaster.lean" \
  "$reference_input_address_lovelace_total_predicate_project/artifacts/blaster_reference_input_address_lovelace_total_predicate_accepts_theorem_test.uplc" \
  "$reference_input_address_lovelace_total_predicate_project/artifacts/blaster_reference_input_address_lovelace_total_predicate_accepts_theorem_test.flat" \
  "$reference_input_address_lovelace_total_predicate_project/artifacts/blaster_reference_input_address_lovelace_total_predicate_accepts_theorem_test.single-cbor.hex" \
  "$reference_input_address_lovelace_total_predicate_spec" \
  "$reference_input_address_lovelace_total_predicate_theorems" \
  "$reference_input_address_lovelace_total_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster reference-input-address-lovelace-total-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem oracle_reference_input_address_lovelace_total_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT ADDRESS ORACLE-ADDRESS WITH LOVELACE TOTAL-QUANTITY 4000000 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressLovelaceTotalQuantity (cabolData_oracle_address ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (4000000) ->' \
  'cabolBlasterDiagnostic_oracle_reference_input_address_lovelace_total_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_reference_input_address_lovelace_total_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_oracle_reference_input_address_lovelace_total_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_oracle_reference_input_address_lovelace_total_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_oracle_reference_input_address_lovelace_total_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_reference_input_address_lovelace_total_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$reference_input_address_lovelace_total_predicate_theorems"; then
    echo -e "${RED}missing reference-input-address-lovelace-total-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_address_lovelace_total_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_oracle_address (ctx : ScriptContext) : Data :=' \
  'Data.Constr 0 [Data.Constr 0 [Data.B { data := String.mk [Char.ofUInt8' \
  'def cabolInputsAtAddressLovelaceTotalQuantity' \
  'lovelaceOf input.txInInfoResolved.txOutValue' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$reference_input_address_lovelace_total_predicate_spec"; then
    echo -e "${RED}missing reference-input-address-lovelace-total-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_address_lovelace_total_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-REFERENCE-INPUT-ADDRESS-LOVELACE-TOTAL-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_reference_input_address_lovelace_total_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["ORACLE-REFERENCE-INPUT-ADDRESS-LOVELACE-TOTAL-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_reference_input_address_lovelace_total_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "REFERENCE-INPUTS AT ADDRESS ORACLE-ADDRESS WITH LOVELACE TOTAL-QUANTITY 4000000 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["REFERENCE-INPUTS AT ADDRESS ORACLE-ADDRESS WITH LOVELACE TOTAL-QUANTITY 4000000"]' \
  '"theoremDeclarations": [' \
  '"leanName": "oracle_reference_input_address_lovelace_total_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_oracle_reference_input_address_lovelace_total_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$reference_input_address_lovelace_total_predicate_manifest"; then
    echo -e "${RED}missing reference-input-address-lovelace-total-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_address_lovelace_total_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster reference-input-address-lovelace-total-predicate-accepts theorem fixture generation${NC}"

reference_input_address_asset_predicate_src="test/contracts/blaster_reference_input_address_asset_predicate_accepts_theorem_test.cabol"
reference_input_address_asset_predicate_uplc="$TMPDIR/blaster_reference_input_address_asset_predicate_accepts_theorem_test.uplc"
reference_input_address_asset_predicate_project="$TMPDIR/blaster-reference-input-address-asset-predicate-accepts"
reference_input_address_asset_predicate_spec="$reference_input_address_asset_predicate_project/CabolBlaster/Spec.lean"
reference_input_address_asset_predicate_theorems="$reference_input_address_asset_predicate_project/CabolBlaster/Theorems.lean"
reference_input_address_asset_predicate_manifest="$reference_input_address_asset_predicate_project/manifest.json"

"$CABOL" compile "$reference_input_address_asset_predicate_src" -o "$reference_input_address_asset_predicate_uplc" --blaster "$reference_input_address_asset_predicate_project" >/dev/null

for path in \
  "$reference_input_address_asset_predicate_project/lakefile.lean" \
  "$reference_input_address_asset_predicate_project/lean-toolchain" \
  "$reference_input_address_asset_predicate_project/CabolBlaster.lean" \
  "$reference_input_address_asset_predicate_project/artifacts/blaster_reference_input_address_asset_predicate_accepts_theorem_test.uplc" \
  "$reference_input_address_asset_predicate_project/artifacts/blaster_reference_input_address_asset_predicate_accepts_theorem_test.flat" \
  "$reference_input_address_asset_predicate_project/artifacts/blaster_reference_input_address_asset_predicate_accepts_theorem_test.single-cbor.hex" \
  "$reference_input_address_asset_predicate_spec" \
  "$reference_input_address_asset_predicate_theorems" \
  "$reference_input_address_asset_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster reference-input-address-asset-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem oracle_reference_input_address_asset_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT ADDRESS ORACLE-ADDRESS CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressAssetCount (cabolData_oracle_address ctx) (cabolBytes_expected_policy ctx) (cabolTokenName_expected_asset ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (1) ->' \
  'cabolBlasterDiagnostic_oracle_reference_input_address_asset_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_reference_input_address_asset_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_oracle_reference_input_address_asset_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_oracle_reference_input_address_asset_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_oracle_reference_input_address_asset_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_reference_input_address_asset_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$reference_input_address_asset_predicate_theorems"; then
    echo -e "${RED}missing reference-input-address-asset-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_address_asset_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolBytes_expected_policy (ctx : ScriptContext) : CurrencySymbol :=' \
  '{ data := String.mk [Char.ofUInt8' \
  'def cabolTokenName_expected_asset (ctx : ScriptContext) : TokenName :=' \
  '"POOL"' \
  'def cabolData_oracle_address (ctx : ScriptContext) : Data :=' \
  'Data.Constr 0 [Data.Constr 1 [Data.B { data := String.mk [Char.ofUInt8' \
  'def cabolAssetPresentInTokens' \
  'def cabolAssetPresentInValue' \
  'def cabolInputsAtAddressAssetCount' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$reference_input_address_asset_predicate_spec"; then
    echo -e "${RED}missing reference-input-address-asset-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_address_asset_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-REFERENCE-INPUT-ADDRESS-ASSET-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_reference_input_address_asset_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["ORACLE-REFERENCE-INPUT-ADDRESS-ASSET-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_reference_input_address_asset_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "REFERENCE-INPUTS AT ADDRESS ORACLE-ADDRESS CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["REFERENCE-INPUTS AT ADDRESS ORACLE-ADDRESS CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET COUNT 1"]' \
  '"theoremDeclarations": [' \
  '"leanName": "oracle_reference_input_address_asset_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_oracle_reference_input_address_asset_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$reference_input_address_asset_predicate_manifest"; then
    echo -e "${RED}missing reference-input-address-asset-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_address_asset_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster reference-input-address-asset-predicate-accepts theorem fixture generation${NC}"

reference_input_address_lovelace_predicate_src="test/contracts/blaster_reference_input_address_lovelace_predicate_accepts_theorem_test.cabol"
reference_input_address_lovelace_predicate_uplc="$TMPDIR/blaster_reference_input_address_lovelace_predicate_accepts_theorem_test.uplc"
reference_input_address_lovelace_predicate_project="$TMPDIR/blaster-reference-input-address-lovelace-predicate-accepts"
reference_input_address_lovelace_predicate_spec="$reference_input_address_lovelace_predicate_project/CabolBlaster/Spec.lean"
reference_input_address_lovelace_predicate_theorems="$reference_input_address_lovelace_predicate_project/CabolBlaster/Theorems.lean"
reference_input_address_lovelace_predicate_manifest="$reference_input_address_lovelace_predicate_project/manifest.json"

"$CABOL" compile "$reference_input_address_lovelace_predicate_src" -o "$reference_input_address_lovelace_predicate_uplc" --blaster "$reference_input_address_lovelace_predicate_project" >/dev/null

for path in \
  "$reference_input_address_lovelace_predicate_project/lakefile.lean" \
  "$reference_input_address_lovelace_predicate_project/lean-toolchain" \
  "$reference_input_address_lovelace_predicate_project/CabolBlaster.lean" \
  "$reference_input_address_lovelace_predicate_project/artifacts/blaster_reference_input_address_lovelace_predicate_accepts_theorem_test.uplc" \
  "$reference_input_address_lovelace_predicate_project/artifacts/blaster_reference_input_address_lovelace_predicate_accepts_theorem_test.flat" \
  "$reference_input_address_lovelace_predicate_project/artifacts/blaster_reference_input_address_lovelace_predicate_accepts_theorem_test.single-cbor.hex" \
  "$reference_input_address_lovelace_predicate_spec" \
  "$reference_input_address_lovelace_predicate_theorems" \
  "$reference_input_address_lovelace_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster reference-input-address-lovelace-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem oracle_reference_input_address_lovelace_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT ADDRESS ORACLE-ADDRESS WITH LOVELACE AT LEAST 4000000 COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtAddressLovelaceAtLeastCount (cabolData_oracle_address ctx) (4000000) ctx.scriptContextTxInfo.txInfoReferenceInputs) (1) ->' \
  'cabolBlasterDiagnostic_oracle_reference_input_address_lovelace_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_reference_input_address_lovelace_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_oracle_reference_input_address_lovelace_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_oracle_reference_input_address_lovelace_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_oracle_reference_input_address_lovelace_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_reference_input_address_lovelace_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$reference_input_address_lovelace_predicate_theorems"; then
    echo -e "${RED}missing reference-input-address-lovelace-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_address_lovelace_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_oracle_address (ctx : ScriptContext) : Data :=' \
  'Data.Constr 0 [Data.Constr 0 [Data.B { data := String.mk [Char.ofUInt8' \
  'def cabolInputsAtAddressLovelaceAtLeastCount' \
  'lovelaceOf input.txInInfoResolved.txOutValue >= minimum' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$reference_input_address_lovelace_predicate_spec"; then
    echo -e "${RED}missing reference-input-address-lovelace-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_address_lovelace_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-REFERENCE-INPUT-ADDRESS-LOVELACE-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_reference_input_address_lovelace_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["ORACLE-REFERENCE-INPUT-ADDRESS-LOVELACE-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_reference_input_address_lovelace_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "REFERENCE-INPUTS AT ADDRESS ORACLE-ADDRESS WITH LOVELACE AT LEAST 4000000 COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["REFERENCE-INPUTS AT ADDRESS ORACLE-ADDRESS WITH LOVELACE AT LEAST 4000000 COUNT 1"]' \
  '"theoremDeclarations": [' \
  '"leanName": "oracle_reference_input_address_lovelace_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_oracle_reference_input_address_lovelace_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$reference_input_address_lovelace_predicate_manifest"; then
    echo -e "${RED}missing reference-input-address-lovelace-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_address_lovelace_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster reference-input-address-lovelace-predicate-accepts theorem fixture generation${NC}"

script_hash_lovelace_predicate_src="test/contracts/blaster_script_hash_lovelace_predicate_accepts_theorem_test.cabol"
script_hash_lovelace_predicate_uplc="$TMPDIR/blaster_script_hash_lovelace_predicate_accepts_theorem_test.uplc"
script_hash_lovelace_predicate_project="$TMPDIR/blaster-script-hash-lovelace-predicate-accepts"
script_hash_lovelace_predicate_spec="$script_hash_lovelace_predicate_project/CabolBlaster/Spec.lean"
script_hash_lovelace_predicate_theorems="$script_hash_lovelace_predicate_project/CabolBlaster/Theorems.lean"
script_hash_lovelace_predicate_manifest="$script_hash_lovelace_predicate_project/manifest.json"

"$CABOL" compile "$script_hash_lovelace_predicate_src" -o "$script_hash_lovelace_predicate_uplc" --blaster "$script_hash_lovelace_predicate_project" >/dev/null

for path in \
  "$script_hash_lovelace_predicate_project/lakefile.lean" \
  "$script_hash_lovelace_predicate_project/lean-toolchain" \
  "$script_hash_lovelace_predicate_project/CabolBlaster.lean" \
  "$script_hash_lovelace_predicate_project/artifacts/blaster_script_hash_lovelace_predicate_accepts_theorem_test.uplc" \
  "$script_hash_lovelace_predicate_project/artifacts/blaster_script_hash_lovelace_predicate_accepts_theorem_test.flat" \
  "$script_hash_lovelace_predicate_project/artifacts/blaster_script_hash_lovelace_predicate_accepts_theorem_test.single-cbor.hex" \
  "$script_hash_lovelace_predicate_spec" \
  "$script_hash_lovelace_predicate_theorems" \
  "$script_hash_lovelace_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster script-hash-lovelace-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolOutputsAtScriptHashLovelaceTotalQuantity' \
  'def cabolInputsAtScriptHashLovelaceTotalQuantity' \
  'def cabolOutputsAtScriptHashLovelaceAtLeastCount' \
  'def cabolInputsAtScriptHashLovelaceAtLeastCount' \
  'lovelaceOf output.txOutValue' \
  'lovelaceOf input.txInInfoResolved.txOutValue' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$script_hash_lovelace_predicate_spec"; then
    echo -e "${RED}missing script-hash-lovelace-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_lovelace_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem output_script_hash_lovelace_predicate_implies_accepts' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH LOVELACE AT LEAST 2000000 COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashLovelaceAtLeastCount cabolScriptHash_pool_script (2000000) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'theorem output_script_hash_lovelace_total_predicate_implies_accepts' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH LOVELACE TOTAL-QUANTITY 2000000 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashLovelaceTotalQuantity cabolScriptHash_pool_script ctx.scriptContextTxInfo.txInfoOutputs) (2000000) ->' \
  'theorem input_script_hash_lovelace_predicate_implies_accepts' \
  'INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH LOVELACE AT LEAST 3000000 COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashLovelaceAtLeastCount cabolScriptHash_pool_script (3000000) ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'theorem input_script_hash_lovelace_total_predicate_implies_accepts' \
  'INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH LOVELACE TOTAL-QUANTITY 3000000 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashLovelaceTotalQuantity cabolScriptHash_pool_script ctx.scriptContextTxInfo.txInfoInputs) (3000000) ->' \
  'theorem reference_input_script_hash_lovelace_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH LOVELACE AT LEAST 4000000 COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashLovelaceAtLeastCount cabolScriptHash_pool_script (4000000) ctx.scriptContextTxInfo.txInfoReferenceInputs) (1) ->' \
  'theorem reference_input_script_hash_lovelace_total_predicate_implies_accepts' \
  'REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH LOVELACE TOTAL-QUANTITY 4000000 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolInputsAtScriptHashLovelaceTotalQuantity cabolScriptHash_pool_script ctx.scriptContextTxInfo.txInfoReferenceInputs) (4000000) ->' \
  'isSuccessful (applied_blaster_script_hash_lovelace_predicate_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$script_hash_lovelace_predicate_theorems"; then
    echo -e "${RED}missing script-hash-lovelace-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_lovelace_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-SCRIPT-HASH-LOVELACE-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_script_hash_lovelace_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["OUTPUT-SCRIPT-HASH-LOVELACE-PREDICATE-IMPLIES-ACCEPTS", "OUTPUT-SCRIPT-HASH-LOVELACE-TOTAL-PREDICATE-IMPLIES-ACCEPTS", "INPUT-SCRIPT-HASH-LOVELACE-PREDICATE-IMPLIES-ACCEPTS", "INPUT-SCRIPT-HASH-LOVELACE-TOTAL-PREDICATE-IMPLIES-ACCEPTS", "REFERENCE-INPUT-SCRIPT-HASH-LOVELACE-PREDICATE-IMPLIES-ACCEPTS", "REFERENCE-INPUT-SCRIPT-HASH-LOVELACE-TOTAL-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_script_hash_lovelace_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH LOVELACE AT LEAST 2000000 COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"conclusion": "REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH LOVELACE TOTAL-QUANTITY 4000000 THEN SCRIPT ACCEPTS"' \
  '"leanName": "output_script_hash_lovelace_predicate_implies_accepts"' \
  '"leanName": "reference_input_script_hash_lovelace_total_predicate_implies_accepts"'
do
  if ! grep -qF -- "$expected" "$script_hash_lovelace_predicate_manifest"; then
    echo -e "${RED}missing script-hash-lovelace-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$script_hash_lovelace_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster script-hash-lovelace-predicate-accepts theorem fixture generation${NC}"

redeemer_tag_accepts_src="test/contracts/blaster_redeemer_tag_accepts_theorem_test.cabol"
redeemer_tag_accepts_uplc="$TMPDIR/blaster_redeemer_tag_accepts_theorem_test.uplc"
redeemer_tag_accepts_project="$TMPDIR/blaster-redeemer-tag-accepts"
redeemer_tag_accepts_spec="$redeemer_tag_accepts_project/CabolBlaster/Spec.lean"
redeemer_tag_accepts_theorems="$redeemer_tag_accepts_project/CabolBlaster/Theorems.lean"
redeemer_tag_accepts_manifest="$redeemer_tag_accepts_project/manifest.json"

"$CABOL" compile "$redeemer_tag_accepts_src" -o "$redeemer_tag_accepts_uplc" --blaster "$redeemer_tag_accepts_project" >/dev/null

for path in \
  "$redeemer_tag_accepts_project/lakefile.lean" \
  "$redeemer_tag_accepts_project/lean-toolchain" \
  "$redeemer_tag_accepts_project/CabolBlaster.lean" \
  "$redeemer_tag_accepts_project/artifacts/blaster_redeemer_tag_accepts_theorem_test.uplc" \
  "$redeemer_tag_accepts_project/artifacts/blaster_redeemer_tag_accepts_theorem_test.flat" \
  "$redeemer_tag_accepts_project/artifacts/blaster_redeemer_tag_accepts_theorem_test.single-cbor.hex" \
  "$redeemer_tag_accepts_spec" \
  "$redeemer_tag_accepts_theorems" \
  "$redeemer_tag_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster redeemer-tag-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem tag_one_implies_accepts' \
  'CURRENT-REDEEMER CONSTR-TAG IS 1 THEN SCRIPT ACCEPTS' \
  'cabolCurrentRedeemerConstrTagIs (1) ctx ->' \
  'cabolBlasterDiagnostic_tag_one_implies_accepts_obligation (isSuccessful (applied_blaster_redeemer_tag_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_tag_one_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_tag_one_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_tag_one_implies_accepts_goal' \
  'isSuccessful (applied_blaster_redeemer_tag_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$redeemer_tag_accepts_theorems"; then
    echo -e "${RED}missing redeemer-tag-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_tag_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolDataConstrTagIs (expected : Integer) (data : Data) : Prop :=' \
  '| Data.Constr tag _ => tag = expected' \
  'def cabolCurrentRedeemerConstrTagIs (expected : Integer) (ctx : ScriptContext) : Prop :=' \
  'cabolDataConstrTagIs expected ctx.scriptContextRedeemer'
do
  if ! grep -qF -- "$expected" "$redeemer_tag_accepts_spec"; then
    echo -e "${RED}missing redeemer-tag-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_tag_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-REDEEMER-TAG-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_redeemer_tag_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["TAG-ONE-IMPLIES-ACCEPTS"]' \
  '"theoremDeclarations": [' \
  '"leanName": "tag_one_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_tag_one_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$redeemer_tag_accepts_manifest"; then
    echo -e "${RED}missing redeemer-tag-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_tag_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster redeemer-tag-accepts theorem fixture generation${NC}"

redeemer_field_tag_accepts_src="test/contracts/blaster_redeemer_field_tag_accepts_theorem_test.cabol"
redeemer_field_tag_accepts_uplc="$TMPDIR/blaster_redeemer_field_tag_accepts_theorem_test.uplc"
redeemer_field_tag_accepts_project="$TMPDIR/blaster-redeemer-field-tag-accepts"
redeemer_field_tag_accepts_spec="$redeemer_field_tag_accepts_project/CabolBlaster/Spec.lean"
redeemer_field_tag_accepts_theorems="$redeemer_field_tag_accepts_project/CabolBlaster/Theorems.lean"
redeemer_field_tag_accepts_manifest="$redeemer_field_tag_accepts_project/manifest.json"

"$CABOL" compile "$redeemer_field_tag_accepts_src" -o "$redeemer_field_tag_accepts_uplc" \
  --blaster "$redeemer_field_tag_accepts_project" \
  --blaster-solver-timeout 3 >/dev/null

for path in \
  "$redeemer_field_tag_accepts_project/lakefile.lean" \
  "$redeemer_field_tag_accepts_project/lean-toolchain" \
  "$redeemer_field_tag_accepts_project/CabolBlaster.lean" \
  "$redeemer_field_tag_accepts_project/artifacts/blaster_redeemer_field_tag_accepts_theorem_test.uplc" \
  "$redeemer_field_tag_accepts_project/artifacts/blaster_redeemer_field_tag_accepts_theorem_test.flat" \
  "$redeemer_field_tag_accepts_project/artifacts/blaster_redeemer_field_tag_accepts_theorem_test.single-cbor.hex" \
  "$redeemer_field_tag_accepts_spec" \
  "$redeemer_field_tag_accepts_theorems" \
  "$redeemer_field_tag_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster redeemer-field-tag-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem payload_tag_implies_accepts' \
  'CURRENT-REDEEMER DATA-FIELD 1 CONSTR-TAG IS 2 THEN SCRIPT ACCEPTS' \
  'cabolCurrentRedeemerDataFieldConstrTagIs 1 (2) ctx ->' \
  'cabolBlasterDiagnostic_payload_tag_implies_accepts_obligation (isSuccessful (applied_blaster_redeemer_field_tag_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_payload_tag_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_payload_tag_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_payload_tag_implies_accepts_goal' \
  'isSuccessful (applied_blaster_redeemer_field_tag_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 3)'
do
  if ! grep -qF -- "$expected" "$redeemer_field_tag_accepts_theorems"; then
    echo -e "${RED}missing redeemer-field-tag-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_field_tag_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolCurrentRedeemerDataFieldConstrTagIs (idx : Nat) (expected : Integer) (ctx : ScriptContext) : Prop :=' \
  'match cabolRedeemerPathField [idx] ctx with' \
  '| some value => cabolDataConstrTagIs expected value'
do
  if ! grep -qF -- "$expected" "$redeemer_field_tag_accepts_spec"; then
    echo -e "${RED}missing redeemer-field-tag-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_field_tag_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-REDEEMER-FIELD-TAG-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_redeemer_field_tag_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["PAYLOAD-TAG-IMPLIES-ACCEPTS"]' \
  '"theoremDeclarations": [' \
  '"leanName": "payload_tag_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_payload_tag_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$redeemer_field_tag_accepts_manifest"; then
    echo -e "${RED}missing redeemer-field-tag-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_field_tag_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster redeemer-field-tag-accepts theorem fixture generation${NC}"

redeemer_field_equals_accepts_src="test/contracts/blaster_redeemer_field_equals_accepts_theorem_test.cabol"
redeemer_field_equals_accepts_uplc="$TMPDIR/blaster_redeemer_field_equals_accepts_theorem_test.uplc"
redeemer_field_equals_accepts_project="$TMPDIR/blaster-redeemer-field-equals-accepts"
redeemer_field_equals_accepts_spec="$redeemer_field_equals_accepts_project/CabolBlaster/Spec.lean"
redeemer_field_equals_accepts_theorems="$redeemer_field_equals_accepts_project/CabolBlaster/Theorems.lean"
redeemer_field_equals_accepts_manifest="$redeemer_field_equals_accepts_project/manifest.json"

"$CABOL" compile "$redeemer_field_equals_accepts_src" -o "$redeemer_field_equals_accepts_uplc" \
  --blaster "$redeemer_field_equals_accepts_project" \
  --blaster-solver-timeout 3 >/dev/null

for path in \
  "$redeemer_field_equals_accepts_project/lakefile.lean" \
  "$redeemer_field_equals_accepts_project/lean-toolchain" \
  "$redeemer_field_equals_accepts_project/CabolBlaster.lean" \
  "$redeemer_field_equals_accepts_project/artifacts/blaster_redeemer_field_equals_accepts_theorem_test.uplc" \
  "$redeemer_field_equals_accepts_project/artifacts/blaster_redeemer_field_equals_accepts_theorem_test.flat" \
  "$redeemer_field_equals_accepts_project/artifacts/blaster_redeemer_field_equals_accepts_theorem_test.single-cbor.hex" \
  "$redeemer_field_equals_accepts_spec" \
  "$redeemer_field_equals_accepts_theorems" \
  "$redeemer_field_equals_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster redeemer-field-equals-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem payload_equals_implies_accepts' \
  'CURRENT-REDEEMER DATA-FIELD 1 EQUAL TO EXPECTED-PAYLOAD OF EQ-REDEEMER THEN SCRIPT ACCEPTS' \
  'cabolCurrentRedeemerDataFieldEquals 1 (cabolData_expected_payload_of_eq_redeemer ctx) ctx ->' \
  'cabolBlasterDiagnostic_payload_equals_implies_accepts_obligation (isSuccessful (applied_blaster_redeemer_field_equals_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_payload_equals_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_payload_equals_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_payload_equals_implies_accepts_goal' \
  'isSuccessful (applied_blaster_redeemer_field_equals_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 3)'
do
  if ! grep -qF -- "$expected" "$redeemer_field_equals_accepts_theorems"; then
    echo -e "${RED}missing redeemer-field-equals-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_field_equals_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolCurrentRedeemerDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'match cabolRedeemerPathField [idx] ctx with' \
  '| some value => value = expected'
do
  if ! grep -qF -- "$expected" "$redeemer_field_equals_accepts_spec"; then
    echo -e "${RED}missing redeemer-field-equals-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_field_equals_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-REDEEMER-FIELD-EQUALS-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_redeemer_field_equals_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["PAYLOAD-EQUALS-IMPLIES-ACCEPTS"]' \
  '"theoremDeclarations": [' \
  '"leanName": "payload_equals_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_payload_equals_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$redeemer_field_equals_accepts_manifest"; then
    echo -e "${RED}missing redeemer-field-equals-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_field_equals_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster redeemer-field-equals-accepts theorem fixture generation${NC}"

redeemer_field_compare_accepts_src="test/contracts/blaster_redeemer_field_compare_accepts_theorem_test.cabol"
redeemer_field_compare_accepts_uplc="$TMPDIR/blaster_redeemer_field_compare_accepts_theorem_test.uplc"
redeemer_field_compare_accepts_project="$TMPDIR/blaster-redeemer-field-compare-accepts"
redeemer_field_compare_accepts_spec="$redeemer_field_compare_accepts_project/CabolBlaster/Spec.lean"
redeemer_field_compare_accepts_theorems="$redeemer_field_compare_accepts_project/CabolBlaster/Theorems.lean"
redeemer_field_compare_accepts_manifest="$redeemer_field_compare_accepts_project/manifest.json"

"$CABOL" compile "$redeemer_field_compare_accepts_src" -o "$redeemer_field_compare_accepts_uplc" \
  --blaster "$redeemer_field_compare_accepts_project" \
  --blaster-solver-timeout 3 >/dev/null

for path in \
  "$redeemer_field_compare_accepts_project/lakefile.lean" \
  "$redeemer_field_compare_accepts_project/lean-toolchain" \
  "$redeemer_field_compare_accepts_project/CabolBlaster.lean" \
  "$redeemer_field_compare_accepts_project/artifacts/blaster_redeemer_field_compare_accepts_theorem_test.uplc" \
  "$redeemer_field_compare_accepts_project/artifacts/blaster_redeemer_field_compare_accepts_theorem_test.flat" \
  "$redeemer_field_compare_accepts_project/artifacts/blaster_redeemer_field_compare_accepts_theorem_test.single-cbor.hex" \
  "$redeemer_field_compare_accepts_spec" \
  "$redeemer_field_compare_accepts_theorems" \
  "$redeemer_field_compare_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster redeemer-field-compare-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem payload_bound_implies_accepts' \
  'CURRENT-REDEEMER DATA-FIELD 1 IS NOT LESS THAN LOWER-BOUND OF CMP-REDEEMER THEN SCRIPT ACCEPTS' \
  'cabolCurrentRedeemerDataFieldIntegerCompare 1 CabolIntegerComparison.notLessThan (cabolInteger_lower_bound_of_cmp_redeemer ctx) ctx ->' \
  'cabolBlasterDiagnostic_payload_bound_implies_accepts_obligation (isSuccessful (applied_blaster_redeemer_field_compare_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_payload_bound_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_payload_bound_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_payload_bound_implies_accepts_goal' \
  'isSuccessful (applied_blaster_redeemer_field_compare_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 3)'
do
  if ! grep -qF -- "$expected" "$redeemer_field_compare_accepts_theorems"; then
    echo -e "${RED}missing redeemer-field-compare-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_field_compare_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolCurrentRedeemerDataFieldIntegerCompare' \
  '(cmp : CabolIntegerComparison)' \
  '(expected : Integer)' \
  'match cabolRedeemerPathField [idx] ctx with' \
  '| some value => cabolDataIntegerCompare cmp expected value' \
  'def cabolInteger_lower_bound_of_cmp_redeemer (ctx : ScriptContext) : Integer :='
do
  if ! grep -qF -- "$expected" "$redeemer_field_compare_accepts_spec"; then
    echo -e "${RED}missing redeemer-field-compare-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_field_compare_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-REDEEMER-FIELD-COMPARE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_redeemer_field_compare_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["PAYLOAD-BOUND-IMPLIES-ACCEPTS"]' \
  '"theoremDeclarations": [' \
  '"leanName": "payload_bound_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_payload_bound_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$redeemer_field_compare_accepts_manifest"; then
    echo -e "${RED}missing redeemer-field-compare-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_field_compare_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster redeemer-field-compare-accepts theorem fixture generation${NC}"

redeemer_field_upper_bound_accepts_src="test/contracts/blaster_redeemer_field_upper_bound_accepts_theorem_test.cabol"
redeemer_field_upper_bound_accepts_uplc="$TMPDIR/blaster_redeemer_field_upper_bound_accepts_theorem_test.uplc"
redeemer_field_upper_bound_accepts_project="$TMPDIR/blaster-redeemer-field-upper-bound-accepts"
redeemer_field_upper_bound_accepts_spec="$redeemer_field_upper_bound_accepts_project/CabolBlaster/Spec.lean"
redeemer_field_upper_bound_accepts_theorems="$redeemer_field_upper_bound_accepts_project/CabolBlaster/Theorems.lean"
redeemer_field_upper_bound_accepts_manifest="$redeemer_field_upper_bound_accepts_project/manifest.json"

"$CABOL" compile "$redeemer_field_upper_bound_accepts_src" -o "$redeemer_field_upper_bound_accepts_uplc" \
  --blaster "$redeemer_field_upper_bound_accepts_project" \
  --blaster-solver-timeout 3 >/dev/null

for path in \
  "$redeemer_field_upper_bound_accepts_project/lakefile.lean" \
  "$redeemer_field_upper_bound_accepts_project/lean-toolchain" \
  "$redeemer_field_upper_bound_accepts_project/CabolBlaster.lean" \
  "$redeemer_field_upper_bound_accepts_project/artifacts/blaster_redeemer_field_upper_bound_accepts_theorem_test.uplc" \
  "$redeemer_field_upper_bound_accepts_project/artifacts/blaster_redeemer_field_upper_bound_accepts_theorem_test.flat" \
  "$redeemer_field_upper_bound_accepts_project/artifacts/blaster_redeemer_field_upper_bound_accepts_theorem_test.single-cbor.hex" \
  "$redeemer_field_upper_bound_accepts_spec" \
  "$redeemer_field_upper_bound_accepts_theorems" \
  "$redeemer_field_upper_bound_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster redeemer-field-upper-bound-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem payload_upper_bound_implies_accepts' \
  'CURRENT-REDEEMER DATA-FIELD 1 IS NOT GREATER THAN UPPER-BOUND OF BOUND-REDEEMER THEN SCRIPT ACCEPTS' \
  'cabolCurrentRedeemerDataFieldIntegerCompare 1 CabolIntegerComparison.notGreaterThan (cabolInteger_upper_bound_of_bound_redeemer ctx) ctx ->' \
  'cabolBlasterDiagnostic_payload_upper_bound_implies_accepts_obligation (isSuccessful (applied_blaster_redeemer_field_upper_bound_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_payload_upper_bound_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_payload_upper_bound_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_payload_upper_bound_implies_accepts_goal' \
  'isSuccessful (applied_blaster_redeemer_field_upper_bound_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 3)'
do
  if ! grep -qF -- "$expected" "$redeemer_field_upper_bound_accepts_theorems"; then
    echo -e "${RED}missing redeemer-field-upper-bound-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_field_upper_bound_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolCurrentRedeemerDataFieldIntegerCompare' \
  '(cmp : CabolIntegerComparison)' \
  '(expected : Integer)' \
  'match cabolRedeemerPathField [idx] ctx with' \
  '| some value => cabolDataIntegerCompare cmp expected value' \
  'def cabolInteger_upper_bound_of_bound_redeemer (ctx : ScriptContext) : Integer :='
do
  if ! grep -qF -- "$expected" "$redeemer_field_upper_bound_accepts_spec"; then
    echo -e "${RED}missing redeemer-field-upper-bound-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_field_upper_bound_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-REDEEMER-FIELD-UPPER-BOUND-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_redeemer_field_upper_bound_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["PAYLOAD-UPPER-BOUND-IMPLIES-ACCEPTS"]' \
  '"theoremDeclarations": [' \
  '"leanName": "payload_upper_bound_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_payload_upper_bound_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$redeemer_field_upper_bound_accepts_manifest"; then
    echo -e "${RED}missing redeemer-field-upper-bound-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_field_upper_bound_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster redeemer-field-upper-bound-accepts theorem fixture generation${NC}"

redeemer_equals_accepts_src="test/contracts/blaster_redeemer_equals_accepts_theorem_test.cabol"
redeemer_equals_accepts_uplc="$TMPDIR/blaster_redeemer_equals_accepts_theorem_test.uplc"
redeemer_equals_accepts_project="$TMPDIR/blaster-redeemer-equals-accepts"
redeemer_equals_accepts_spec="$redeemer_equals_accepts_project/CabolBlaster/Spec.lean"
redeemer_equals_accepts_theorems="$redeemer_equals_accepts_project/CabolBlaster/Theorems.lean"
redeemer_equals_accepts_manifest="$redeemer_equals_accepts_project/manifest.json"

"$CABOL" compile "$redeemer_equals_accepts_src" -o "$redeemer_equals_accepts_uplc" \
  --blaster "$redeemer_equals_accepts_project" \
  --blaster-prep-fuel 10000 \
  --blaster-solver-timeout 3 >/dev/null

for path in \
  "$redeemer_equals_accepts_project/lakefile.lean" \
  "$redeemer_equals_accepts_project/lean-toolchain" \
  "$redeemer_equals_accepts_project/CabolBlaster.lean" \
  "$redeemer_equals_accepts_project/artifacts/blaster_redeemer_equals_accepts_theorem_test.uplc" \
  "$redeemer_equals_accepts_project/artifacts/blaster_redeemer_equals_accepts_theorem_test.flat" \
  "$redeemer_equals_accepts_project/artifacts/blaster_redeemer_equals_accepts_theorem_test.single-cbor.hex" \
  "$redeemer_equals_accepts_spec" \
  "$redeemer_equals_accepts_theorems" \
  "$redeemer_equals_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster redeemer-equals-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem accepts_implies_redeemer_equals' \
  'SCRIPT ACCEPTS THEN CURRENT-REDEEMER IS EQ-DATUM' \
  'cabolCurrentRedeemerIs (cabolData_eq_datum ctx) ctx' \
  'cabolBlasterDiagnostic_accepts_implies_redeemer_equals_obligation (isSuccessful (applied_blaster_redeemer_equals_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_accepts_implies_redeemer_equals_obligation' \
  'unfold cabolBlasterDiagnostic_accepts_implies_redeemer_equals_hypotheses' \
  'unfold cabolBlasterDiagnostic_accepts_implies_redeemer_equals_goal' \
  'blaster (timeout: 3)'
do
  if ! grep -qF -- "$expected" "$redeemer_equals_accepts_theorems"; then
    echo -e "${RED}missing redeemer-equals-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_equals_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_eq_datum (ctx : ScriptContext) : Data :=' \
  'match cabolSpendingDatum ctx with' \
  '| some datum => datum' \
  'def cabolCurrentRedeemerIs (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'ctx.scriptContextRedeemer = expected'
do
  if ! grep -qF -- "$expected" "$redeemer_equals_accepts_spec"; then
    echo -e "${RED}missing redeemer-equals-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_equals_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-REDEEMER-EQUALS-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_redeemer_equals_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["ACCEPTS-IMPLIES-REDEEMER-EQUALS"]' \
  '"theoremDeclarations": [' \
  '"leanName": "accepts_implies_redeemer_equals"' \
  '"obligation": "cabolBlasterDiagnostic_accepts_implies_redeemer_equals_obligation"'
do
  if ! grep -qF -- "$expected" "$redeemer_equals_accepts_manifest"; then
    echo -e "${RED}missing redeemer-equals-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_equals_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster redeemer-equals-accepts theorem fixture generation${NC}"

current_datum_accepts_src="test/contracts/blaster_current_datum_accepts_theorem_test.cabol"
current_datum_accepts_uplc="$TMPDIR/blaster_current_datum_accepts_theorem_test.uplc"
current_datum_accepts_project="$TMPDIR/blaster-current-datum-accepts"
current_datum_accepts_spec="$current_datum_accepts_project/CabolBlaster/Spec.lean"
current_datum_accepts_theorems="$current_datum_accepts_project/CabolBlaster/Theorems.lean"
current_datum_accepts_manifest="$current_datum_accepts_project/manifest.json"

"$CABOL" compile "$current_datum_accepts_src" -o "$current_datum_accepts_uplc" \
  --blaster "$current_datum_accepts_project" \
  --blaster-prep-fuel 10000 \
  --blaster-solver-timeout 3 >/dev/null

for path in \
  "$current_datum_accepts_project/lakefile.lean" \
  "$current_datum_accepts_project/lean-toolchain" \
  "$current_datum_accepts_project/CabolBlaster.lean" \
  "$current_datum_accepts_project/artifacts/blaster_current_datum_accepts_theorem_test.uplc" \
  "$current_datum_accepts_project/artifacts/blaster_current_datum_accepts_theorem_test.flat" \
  "$current_datum_accepts_project/artifacts/blaster_current_datum_accepts_theorem_test.single-cbor.hex" \
  "$current_datum_accepts_spec" \
  "$current_datum_accepts_theorems" \
  "$current_datum_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster current-datum-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem accepts_implies_datum_equals' \
  'SCRIPT ACCEPTS THEN CURRENT-DATUM IS EQ-REDEEMER' \
  'cabolCurrentDatumIs (cabolData_eq_redeemer ctx) ctx' \
  'cabolBlasterDiagnostic_accepts_implies_datum_equals_obligation (isSuccessful (applied_blaster_current_datum_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_accepts_implies_datum_equals_obligation' \
  'unfold cabolBlasterDiagnostic_accepts_implies_datum_equals_hypotheses' \
  'unfold cabolBlasterDiagnostic_accepts_implies_datum_equals_goal' \
  'blaster (timeout: 3)'
do
  if ! grep -qF -- "$expected" "$current_datum_accepts_theorems"; then
    echo -e "${RED}missing current-datum-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$current_datum_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_eq_redeemer (ctx : ScriptContext) : Data :=' \
  'ctx.scriptContextRedeemer' \
  'def cabolCurrentDatumIs (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'match cabolSpendingDatum ctx with' \
  '| some datum => datum = expected'
do
  if ! grep -qF -- "$expected" "$current_datum_accepts_spec"; then
    echo -e "${RED}missing current-datum-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$current_datum_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-CURRENT-DATUM-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_current_datum_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["ACCEPTS-IMPLIES-DATUM-EQUALS"]' \
  '"theoremDeclarations": [' \
  '"leanName": "accepts_implies_datum_equals"' \
  '"obligation": "cabolBlasterDiagnostic_accepts_implies_datum_equals_obligation"'
do
  if ! grep -qF -- "$expected" "$current_datum_accepts_manifest"; then
    echo -e "${RED}missing current-datum-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$current_datum_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster current-datum-accepts theorem fixture generation${NC}"

current_datum_fields_accepts_src="test/contracts/blaster_current_datum_fields_accepts_theorem_test.cabol"
current_datum_fields_accepts_uplc="$TMPDIR/blaster_current_datum_fields_accepts_theorem_test.uplc"
current_datum_fields_accepts_project="$TMPDIR/blaster-current-datum-fields-accepts"
current_datum_fields_accepts_spec="$current_datum_fields_accepts_project/CabolBlaster/Spec.lean"
current_datum_fields_accepts_theorems="$current_datum_fields_accepts_project/CabolBlaster/Theorems.lean"
current_datum_fields_accepts_manifest="$current_datum_fields_accepts_project/manifest.json"

"$CABOL" compile "$current_datum_fields_accepts_src" -o "$current_datum_fields_accepts_uplc" \
  --blaster "$current_datum_fields_accepts_project" \
  --blaster-prep-fuel 10000 \
  --blaster-solver-timeout 3 >/dev/null

for path in \
  "$current_datum_fields_accepts_project/lakefile.lean" \
  "$current_datum_fields_accepts_project/lean-toolchain" \
  "$current_datum_fields_accepts_project/CabolBlaster.lean" \
  "$current_datum_fields_accepts_project/artifacts/blaster_current_datum_fields_accepts_theorem_test.uplc" \
  "$current_datum_fields_accepts_project/artifacts/blaster_current_datum_fields_accepts_theorem_test.flat" \
  "$current_datum_fields_accepts_project/artifacts/blaster_current_datum_fields_accepts_theorem_test.single-cbor.hex" \
  "$current_datum_fields_accepts_spec" \
  "$current_datum_fields_accepts_theorems" \
  "$current_datum_fields_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster current-datum-fields-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem accepts_implies_current_datum_fields' \
  'SCRIPT ACCEPTS THEN CURRENT-DATUM DATA-FIELD 1 EQUAL TO EXPECTED-PAYLOAD OF FIELD-DATUM AND CURRENT-DATUM DATA-FIELD 2 IS NOT LESS THAN LOWER-BOUND OF FIELD-REDEEMER AND CURRENT-DATUM DATA-FIELD 3 CONSTR-TAG IS 2' \
  'cabolCurrentDatumDataFieldEquals 1 (cabolData_expected_payload_of_field_datum ctx) ctx' \
  'cabolCurrentDatumDataFieldIntegerCompare 2 CabolIntegerComparison.notLessThan (cabolInteger_lower_bound_of_field_redeemer ctx) ctx' \
  'cabolCurrentDatumDataFieldConstrTagIs 3 (2) ctx' \
  'cabolBlasterDiagnostic_accepts_implies_current_datum_fields_obligation (isSuccessful (applied_blaster_current_datum_fields_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_accepts_implies_current_datum_fields_obligation' \
  'unfold cabolBlasterDiagnostic_accepts_implies_current_datum_fields_hypotheses' \
  'unfold cabolBlasterDiagnostic_accepts_implies_current_datum_fields_goal' \
  'blaster (timeout: 3)'
do
  if ! grep -qF -- "$expected" "$current_datum_fields_accepts_theorems"; then
    echo -e "${RED}missing current-datum-fields-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$current_datum_fields_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_expected_payload_of_field_datum (ctx : ScriptContext) : Data :=' \
  'def cabolInteger_lower_bound_of_field_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolCurrentDatumDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'def cabolCurrentDatumDataFieldIntegerCompare' \
  'def cabolCurrentDatumDataFieldConstrTagIs (idx : Nat) (expected : Integer) (ctx : ScriptContext) : Prop :='
do
  if ! grep -qF -- "$expected" "$current_datum_fields_accepts_spec"; then
    echo -e "${RED}missing current-datum-fields-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$current_datum_fields_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-CURRENT-DATUM-FIELDS-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_current_datum_fields_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["ACCEPTS-IMPLIES-CURRENT-DATUM-FIELDS"]' \
  '"theoremDeclarations": [' \
  '"leanName": "accepts_implies_current_datum_fields"' \
  '"obligation": "cabolBlasterDiagnostic_accepts_implies_current_datum_fields_obligation"'
do
  if ! grep -qF -- "$expected" "$current_datum_fields_accepts_manifest"; then
    echo -e "${RED}missing current-datum-fields-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$current_datum_fields_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster current-datum-fields-accepts theorem fixture generation${NC}"

deadline_src="test/contracts/blaster_deadline_accepts_theorem_test.cabol"
deadline_uplc="$TMPDIR/blaster_deadline_accepts_theorem_test.uplc"
deadline_project="$TMPDIR/blaster-deadline-accepts"
deadline_spec="$deadline_project/CabolBlaster/Spec.lean"
deadline_prepared="$deadline_project/CabolBlaster/Prepared.lean"
deadline_obligations="$deadline_project/CabolBlaster/Obligations.lean"
deadline_theorems="$deadline_project/CabolBlaster/Theorems.lean"
deadline_manifest="$deadline_project/manifest.json"

"$CABOL" compile "$deadline_src" -o "$deadline_uplc" \
  --blaster "$deadline_project" \
  --blaster-prep-fuel 10000 \
  --blaster-solver-timeout 3 >/dev/null

for path in \
  "$deadline_project/lakefile.lean" \
  "$deadline_project/lean-toolchain" \
  "$deadline_project/CabolBlaster.lean" \
  "$deadline_project/artifacts/blaster_deadline_accepts_theorem_test.uplc" \
  "$deadline_project/artifacts/blaster_deadline_accepts_theorem_test.flat" \
  "$deadline_project/artifacts/blaster_deadline_accepts_theorem_test.single-cbor.hex" \
  "$deadline_spec" \
  "$deadline_prepared" \
  "$deadline_obligations" \
  "$deadline_theorems" \
  "$deadline_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster deadline-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem start_after_deadline_implies_accepts' \
  'Source-level statement:' \
  'VALIDITY-RANGE START IS AFTER DEADLINE-TIMESTAMP THEN SCRIPT ACCEPTS' \
  '(match ctx.scriptContextScriptInfo with | .SpendingScript _ _ => True | _ => False) ->' \
  'cabolSpendingOwnInputPresent ctx ->' \
  'cabolSpendingInputDatumValid ctx ->' \
  '(match cabolDatumIntegerPathField [0] ctx with | some _ => True | none => False) ->' \
  'cabolValidityRangeStartAfter (cabolInteger_deadline_timestamp ctx) ctx ->' \
  'cabolBlasterDiagnostic_start_after_deadline_implies_accepts_obligation (isSuccessful (applied_blaster_deadline_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_start_after_deadline_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_start_after_deadline_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_start_after_deadline_implies_accepts_goal' \
  'isSuccessful (applied_blaster_deadline_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 3)'
do
  if ! grep -qF -- "$expected" "$deadline_theorems"; then
    echo -e "${RED}missing deadline-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$deadline_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_deadline_timestamp' \
  'match cabolDatumIntegerPathField [0] ctx with' \
  'def cabolValidityRangeStartAfter (deadline : Integer) (ctx : ScriptContext) : Prop :=' \
  'match cabolFiniteLowerBoundStartFromData ctx.scriptContextTxInfo.txInfoValidRange with'
do
  if ! grep -qF -- "$expected" "$deadline_spec"; then
    echo -e "${RED}missing deadline-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$deadline_spec" >&2
    exit 1
  fi
done

for expected in \
  '#prep_uplc applied_blaster_deadline_accepts_theorem_test blaster_deadline_accepts_theorem_testObligationValidator spendingInputs 10000' \
  'def cabolBlasterPrepFuel : Nat := 10000'
do
  if ! grep -qF -- "$expected" "$deadline_prepared"; then
    echo -e "${RED}missing deadline-accepts Prepared.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$deadline_prepared" >&2
    exit 1
  fi
done

for expected in \
  'def cabolBlasterDiagnostic_start_after_deadline_implies_accepts_hypotheses (ctx : ScriptContext) : Prop :=' \
  'def cabolBlasterDiagnostic_start_after_deadline_implies_accepts_goal (scriptAccepts : Prop) (ctx : ScriptContext) : Prop :=' \
  'def cabolBlasterDiagnostic_start_after_deadline_implies_accepts_obligation (scriptAccepts : Prop) (ctx : ScriptContext) : Prop :='
do
  if ! grep -qF -- "$expected" "$deadline_obligations"; then
    echo -e "${RED}missing deadline-accepts Obligations.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$deadline_obligations" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-DEADLINE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_deadline_accepts_theorem_test.single-cbor.hex"' \
  '"prepFuel": 10000' \
  '"solverTimeoutSeconds": 3' \
  '"theorems": ["START-AFTER-DEADLINE-IMPLIES-ACCEPTS"]' \
  '"theoremDeclarations": [' \
  '"leanName": "start_after_deadline_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_start_after_deadline_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$deadline_manifest"; then
    echo -e "${RED}missing deadline-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$deadline_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster deadline-accepts theorem fixture generation${NC}"

threshold_src="test/contracts/blaster_threshold_signatures_theorem_test.cabol"
threshold_uplc="$TMPDIR/blaster_threshold_signatures_theorem_test.uplc"
threshold_project="$TMPDIR/blaster-threshold-signatures"
threshold_spec="$threshold_project/CabolBlaster/Spec.lean"
threshold_theorems="$threshold_project/CabolBlaster/Theorems.lean"
threshold_manifest="$threshold_project/manifest.json"

"$CABOL" compile "$threshold_src" -o "$threshold_uplc" --blaster "$threshold_project" >/dev/null

for path in \
  "$threshold_project/lakefile.lean" \
  "$threshold_project/lean-toolchain" \
  "$threshold_project/CabolBlaster.lean" \
  "$threshold_project/artifacts/blaster_threshold_signatures_theorem_test.uplc" \
  "$threshold_project/artifacts/blaster_threshold_signatures_theorem_test.flat" \
  "$threshold_project/artifacts/blaster_threshold_signatures_theorem_test.single-cbor.hex" \
  "$threshold_spec" \
  "$threshold_theorems" \
  "$threshold_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster threshold-signatures artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolPubKeyHash_signer_0_of_multisig_datum' \
  'match cabolDatumBytesPathField [0] ctx with' \
  'def cabolPubKeyHash_signer_1_of_multisig_datum' \
  'match cabolDatumBytesPathField [1] ctx with' \
  'def cabolPubKeyHash_signer_2_of_multisig_redeemer' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolInteger_threshold_of_multisig_redeemer' \
  'match cabolRedeemerIntegerPathField [1] ctx with' \
  'def cabolTransactionSignedByCount' \
  'if txSignedBy signer txInfo then 1 else 0'
do
  if ! grep -qF -- "$expected" "$threshold_spec"; then
    echo -e "${RED}missing threshold-signatures Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$threshold_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolPubKeyHash_signer_0_of_multisig_datum' \
  'opaque cabolPubKeyHash_signer_2_of_multisig_redeemer' \
  'opaque cabolInteger_threshold_of_multisig_redeemer'
do
  if grep -qF -- "$forbidden" "$threshold_spec"; then
    echo -e "${RED}unexpected threshold-signatures Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$threshold_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem multisig_success_has_threshold' \
  'cabolIntegerAtLeast (cabolTransactionSignedByCount [(cabolPubKeyHash_signer_0_of_multisig_datum ctx), (cabolPubKeyHash_signer_1_of_multisig_datum ctx), (cabolPubKeyHash_signer_2_of_multisig_redeemer ctx)] ctx.scriptContextTxInfo) (cabolInteger_threshold_of_multisig_redeemer ctx)' \
  'isSuccessful (applied_blaster_threshold_signatures_theorem_test.prop ctx) ->'
do
  if ! grep -qF -- "$expected" "$threshold_theorems"; then
    echo -e "${RED}missing threshold-signatures Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$threshold_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-THRESHOLD-SIGNATURES-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_threshold_signatures_theorem_test.single-cbor.hex"' \
  '"theorems": ["MULTISIG-SUCCESS-HAS-THRESHOLD"]'
do
  if ! grep -qF -- "$expected" "$threshold_manifest"; then
    echo -e "${RED}missing threshold-signatures manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$threshold_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster threshold-signatures theorem fixture generation${NC}"

threshold_predicate_accepts_src="test/contracts/blaster_threshold_signatures_predicate_accepts_theorem_test.cabol"
threshold_predicate_accepts_uplc="$TMPDIR/blaster_threshold_signatures_predicate_accepts_theorem_test.uplc"
threshold_predicate_accepts_project="$TMPDIR/blaster-threshold-signatures-predicate-accepts"
threshold_predicate_accepts_spec="$threshold_predicate_accepts_project/CabolBlaster/Spec.lean"
threshold_predicate_accepts_theorems="$threshold_predicate_accepts_project/CabolBlaster/Theorems.lean"
threshold_predicate_accepts_manifest="$threshold_predicate_accepts_project/manifest.json"

"$CABOL" compile "$threshold_predicate_accepts_src" -o "$threshold_predicate_accepts_uplc" --blaster "$threshold_predicate_accepts_project" >/dev/null

for path in \
  "$threshold_predicate_accepts_project/lakefile.lean" \
  "$threshold_predicate_accepts_project/lean-toolchain" \
  "$threshold_predicate_accepts_project/CabolBlaster.lean" \
  "$threshold_predicate_accepts_project/artifacts/blaster_threshold_signatures_predicate_accepts_theorem_test.uplc" \
  "$threshold_predicate_accepts_project/artifacts/blaster_threshold_signatures_predicate_accepts_theorem_test.flat" \
  "$threshold_predicate_accepts_project/artifacts/blaster_threshold_signatures_predicate_accepts_theorem_test.single-cbor.hex" \
  "$threshold_predicate_accepts_spec" \
  "$threshold_predicate_accepts_theorems" \
  "$threshold_predicate_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster threshold-signatures-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolPubKeyHash_signer_0 (ctx : ScriptContext) : PubKeyHash :=' \
  'def cabolPubKeyHash_signer_1 (ctx : ScriptContext) : PubKeyHash :=' \
  'def cabolPubKeyHash_signer_2 (ctx : ScriptContext) : PubKeyHash :=' \
  'def cabolTransactionSignedByCount' \
  'def cabolIntegerAtLeast (actual minimum : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$threshold_predicate_accepts_spec"; then
    echo -e "${RED}missing threshold-signatures-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$threshold_predicate_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem threshold_signatures_predicate_implies_accepts' \
  'TRANSACTION SIGNED BY SIGNER-0, SIGNER-1, SIGNER-2 AT LEAST 2 THEN SCRIPT ACCEPTS' \
  'cabolIntegerAtLeast (cabolTransactionSignedByCount [(cabolPubKeyHash_signer_0 ctx), (cabolPubKeyHash_signer_1 ctx), (cabolPubKeyHash_signer_2 ctx)] ctx.scriptContextTxInfo) (2) ->' \
  'isSuccessful (applied_blaster_threshold_signatures_predicate_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$threshold_predicate_accepts_theorems"; then
    echo -e "${RED}missing threshold-signatures-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$threshold_predicate_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-THRESHOLD-SIGNATURES-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_threshold_signatures_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["THRESHOLD-SIGNATURES-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_threshold_signatures_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "TRANSACTION SIGNED BY SIGNER-0, SIGNER-1, SIGNER-2 AT LEAST 2 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["TRANSACTION SIGNED BY SIGNER-0, SIGNER-1, SIGNER-2 AT LEAST 2"]' \
  '"leanName": "threshold_signatures_predicate_implies_accepts"'
do
  if ! grep -qF -- "$expected" "$threshold_predicate_accepts_manifest"; then
    echo -e "${RED}missing threshold-signatures-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$threshold_predicate_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster threshold-signatures-predicate-accepts theorem fixture generation${NC}"

count_signatures_function_src="test/contracts/blaster_count_signatures_in_function_theorem_test.cabol"
count_signatures_function_uplc="$TMPDIR/blaster_count_signatures_in_function_theorem_test.uplc"
count_signatures_function_project="$TMPDIR/blaster-count-signatures-in-function"
count_signatures_function_spec="$count_signatures_function_project/CabolBlaster/Spec.lean"
count_signatures_function_theorems="$count_signatures_function_project/CabolBlaster/Theorems.lean"
count_signatures_function_manifest="$count_signatures_function_project/manifest.json"

"$CABOL" compile "$count_signatures_function_src" -o "$count_signatures_function_uplc" --blaster "$count_signatures_function_project" >/dev/null

for path in \
  "$count_signatures_function_project/lakefile.lean" \
  "$count_signatures_function_project/lean-toolchain" \
  "$count_signatures_function_project/CabolBlaster.lean" \
  "$count_signatures_function_project/artifacts/blaster_count_signatures_in_function_theorem_test.uplc" \
  "$count_signatures_function_project/artifacts/blaster_count_signatures_in_function_theorem_test.flat" \
  "$count_signatures_function_project/artifacts/blaster_count_signatures_in_function_theorem_test.single-cbor.hex" \
  "$count_signatures_function_spec" \
  "$count_signatures_function_theorems" \
  "$count_signatures_function_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster count-signatures-in-function artifact:${NC} $path" >&2
    exit 1
  fi
done

require_text "$count_signatures_function_spec" "count-signatures-in-function Spec.lean" \
  'def cabolCountSignaturesIn' \
  'if PlutusCore.Integer.equalsInteger present 1 then' \
  'def cabolInteger_function_count_signatures_in_present_0_of_multisig_datum__signer_0_of_multisig_datum__present_1_of_multisig_datum__signer_1_of_multisig_datum_ (ctx : ScriptContext) : Integer :=' \
  'cabolCountSignaturesIn [(cabolInteger_present_0_of_multisig_datum ctx, cabolPubKeyHash_signer_0_of_multisig_datum ctx), (cabolInteger_present_1_of_multisig_datum ctx, cabolPubKeyHash_signer_1_of_multisig_datum ctx)] ctx.scriptContextTxInfo'

reject_text "$count_signatures_function_spec" "count-signatures-in-function Spec.lean" \
  'opaque cabolInteger_function_count_signatures_in_present_0_of_multisig_datum__signer_0_of_multisig_datum__present_1_of_multisig_datum__signer_1_of_multisig_datum_' \
  'opaque cabolPubKeyHash_signer_0_of_multisig_datum'

require_text "$count_signatures_function_theorems" "count-signatures-in-function Theorems.lean" \
  'theorem count_signatures_in_function_operand_is_actionable' \
  'TRANSACTION FEE IS NOT LESS THAN FUNCTION COUNT-SIGNATURES-IN(PRESENT-0 OF MULTISIG-DATUM, SIGNER-0 OF MULTISIG-DATUM, PRESENT-1 OF MULTISIG-DATUM, SIGNER-1 OF MULTISIG-DATUM) THEN SCRIPT ACCEPTS' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.notLessThan (cabolInteger_function_count_signatures_in_present_0_of_multisig_datum__signer_0_of_multisig_datum__present_1_of_multisig_datum__signer_1_of_multisig_datum_ ctx) ctx' \
  'isSuccessful (applied_blaster_count_signatures_in_function_theorem_test.prop ctx)'

require_text "$count_signatures_function_manifest" "count-signatures-in-function manifest" \
  '"contract": "BLASTER-COUNT-SIGNATURES-IN-FUNCTION-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_count_signatures_in_function_theorem_test.single-cbor.hex"' \
  '"theorems": ["COUNT-SIGNATURES-IN-FUNCTION-OPERAND-IS-ACTIONABLE"]' \
  '"filename": "test/contracts/blaster_count_signatures_in_function_theorem_test.cabol"' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "TRANSACTION FEE IS NOT LESS THAN FUNCTION COUNT-SIGNATURES-IN(PRESENT-0 OF MULTISIG-DATUM, SIGNER-0 OF MULTISIG-DATUM, PRESENT-1 OF MULTISIG-DATUM, SIGNER-1 OF MULTISIG-DATUM) THEN SCRIPT ACCEPTS"' \
  '"leanName": "count_signatures_in_function_operand_is_actionable"'

echo -e "${GREEN}✓ CABOL Blaster count-signatures-in-function theorem fixture generation${NC}"

transaction_fee_src="test/contracts/blaster_transaction_fee_theorem_test.cabol"
transaction_fee_uplc="$TMPDIR/blaster_transaction_fee_theorem_test.uplc"
transaction_fee_project="$TMPDIR/blaster-transaction-fee"
transaction_fee_spec="$transaction_fee_project/CabolBlaster/Spec.lean"
transaction_fee_theorems="$transaction_fee_project/CabolBlaster/Theorems.lean"
transaction_fee_manifest="$transaction_fee_project/manifest.json"

"$CABOL" compile "$transaction_fee_src" -o "$transaction_fee_uplc" --blaster "$transaction_fee_project" >/dev/null

for path in \
  "$transaction_fee_project/lakefile.lean" \
  "$transaction_fee_project/lean-toolchain" \
  "$transaction_fee_project/CabolBlaster.lean" \
  "$transaction_fee_project/artifacts/blaster_transaction_fee_theorem_test.uplc" \
  "$transaction_fee_project/artifacts/blaster_transaction_fee_theorem_test.flat" \
  "$transaction_fee_project/artifacts/blaster_transaction_fee_theorem_test.single-cbor.hex" \
  "$transaction_fee_spec" \
  "$transaction_fee_theorems" \
  "$transaction_fee_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster transaction-fee artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_fee_of_fee_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolInteger_min_fee_of_fee_redeemer' \
  'match cabolRedeemerIntegerPathField [1] ctx with' \
  'def cabolTransactionFeeIntegerCompare' \
  'if cabolCompareInteger cmp ctx.scriptContextTxInfo.txInfoFee expected then True else False'
do
  if ! grep -qF -- "$expected" "$transaction_fee_spec"; then
    echo -e "${RED}missing transaction-fee Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$transaction_fee_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolInteger_expected_fee_of_fee_redeemer' \
  'opaque cabolInteger_min_fee_of_fee_redeemer'
do
  if grep -qF -- "$forbidden" "$transaction_fee_spec"; then
    echo -e "${RED}unexpected transaction-fee Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$transaction_fee_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_uses_expected_fee' \
  'TRANSACTION FEE IS EXPECTED-FEE OF FEE-REDEEMER' \
  'cabolIntegerEquals (ctx.scriptContextTxInfo.txInfoFee) (cabolInteger_expected_fee_of_fee_redeemer ctx)' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.notLessThan (cabolInteger_min_fee_of_fee_redeemer ctx) ctx' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.greaterThan (0) ctx'
do
  if ! grep -qF -- "$expected" "$transaction_fee_theorems"; then
    echo -e "${RED}missing transaction-fee Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$transaction_fee_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-TRANSACTION-FEE-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_transaction_fee_theorem_test.single-cbor.hex"' \
  '"theorems": ["SPEND-SUCCESS-USES-EXPECTED-FEE"]'
do
  if ! grep -qF -- "$expected" "$transaction_fee_manifest"; then
    echo -e "${RED}missing transaction-fee manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$transaction_fee_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster transaction-fee theorem fixture generation${NC}"

transaction_fee_accepts_src="test/contracts/blaster_transaction_fee_accepts_theorem_test.cabol"
transaction_fee_accepts_uplc="$TMPDIR/blaster_transaction_fee_accepts_theorem_test.uplc"
transaction_fee_accepts_project="$TMPDIR/blaster-transaction-fee-accepts"
transaction_fee_accepts_spec="$transaction_fee_accepts_project/CabolBlaster/Spec.lean"
transaction_fee_accepts_theorems="$transaction_fee_accepts_project/CabolBlaster/Theorems.lean"
transaction_fee_accepts_manifest="$transaction_fee_accepts_project/manifest.json"

"$CABOL" compile "$transaction_fee_accepts_src" -o "$transaction_fee_accepts_uplc" --blaster "$transaction_fee_accepts_project" >/dev/null

for path in \
  "$transaction_fee_accepts_project/lakefile.lean" \
  "$transaction_fee_accepts_project/lean-toolchain" \
  "$transaction_fee_accepts_project/CabolBlaster.lean" \
  "$transaction_fee_accepts_project/artifacts/blaster_transaction_fee_accepts_theorem_test.uplc" \
  "$transaction_fee_accepts_project/artifacts/blaster_transaction_fee_accepts_theorem_test.flat" \
  "$transaction_fee_accepts_project/artifacts/blaster_transaction_fee_accepts_theorem_test.single-cbor.hex" \
  "$transaction_fee_accepts_spec" \
  "$transaction_fee_accepts_theorems" \
  "$transaction_fee_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster transaction-fee accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_fee_of_fee_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolTransactionFeeIntegerCompare'
do
  if ! grep -qF -- "$expected" "$transaction_fee_accepts_spec"; then
    echo -e "${RED}missing transaction-fee accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$transaction_fee_accepts_spec" >&2
    exit 1
  fi
done

if grep -qF -- 'opaque cabolInteger_expected_fee_of_fee_redeemer' "$transaction_fee_accepts_spec"; then
  echo -e "${RED}unexpected transaction-fee accepts Spec.lean opaque fee accessor${NC}" >&2
  sed 's/^/  /' "$transaction_fee_accepts_spec" >&2
  exit 1
fi

for expected in \
  'theorem fee_match_implies_accepts' \
  'TRANSACTION FEE IS EXPECTED-FEE OF FEE-REDEEMER THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (ctx.scriptContextTxInfo.txInfoFee) (cabolInteger_expected_fee_of_fee_redeemer ctx) ->' \
  'isSuccessful (applied_blaster_transaction_fee_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$transaction_fee_accepts_theorems"; then
    echo -e "${RED}missing transaction-fee accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$transaction_fee_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-TRANSACTION-FEE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_transaction_fee_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["FEE-MATCH-IMPLIES-ACCEPTS"]' \
  '"direction": "predicates-imply-accepts"'
do
  if ! grep -qF -- "$expected" "$transaction_fee_accepts_manifest"; then
    echo -e "${RED}missing transaction-fee accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$transaction_fee_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster transaction-fee accepts theorem fixture generation${NC}"

transaction_fee_compare_accepts_src="test/contracts/blaster_transaction_fee_compare_accepts_theorem_test.cabol"
transaction_fee_compare_accepts_uplc="$TMPDIR/blaster_transaction_fee_compare_accepts_theorem_test.uplc"
transaction_fee_compare_accepts_project="$TMPDIR/blaster-transaction-fee-compare-accepts"
transaction_fee_compare_accepts_spec="$transaction_fee_compare_accepts_project/CabolBlaster/Spec.lean"
transaction_fee_compare_accepts_theorems="$transaction_fee_compare_accepts_project/CabolBlaster/Theorems.lean"
transaction_fee_compare_accepts_manifest="$transaction_fee_compare_accepts_project/manifest.json"

"$CABOL" compile "$transaction_fee_compare_accepts_src" -o "$transaction_fee_compare_accepts_uplc" --blaster "$transaction_fee_compare_accepts_project" >/dev/null

for path in \
  "$transaction_fee_compare_accepts_project/lakefile.lean" \
  "$transaction_fee_compare_accepts_project/lean-toolchain" \
  "$transaction_fee_compare_accepts_project/CabolBlaster.lean" \
  "$transaction_fee_compare_accepts_project/artifacts/blaster_transaction_fee_compare_accepts_theorem_test.uplc" \
  "$transaction_fee_compare_accepts_project/artifacts/blaster_transaction_fee_compare_accepts_theorem_test.flat" \
  "$transaction_fee_compare_accepts_project/artifacts/blaster_transaction_fee_compare_accepts_theorem_test.single-cbor.hex" \
  "$transaction_fee_compare_accepts_spec" \
  "$transaction_fee_compare_accepts_theorems" \
  "$transaction_fee_compare_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster transaction-fee compare-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_min_fee_of_fee_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolTransactionFeeIntegerCompare' \
  'if cabolCompareInteger cmp ctx.scriptContextTxInfo.txInfoFee expected then True else False'
do
  if ! grep -qF -- "$expected" "$transaction_fee_compare_accepts_spec"; then
    echo -e "${RED}missing transaction-fee compare-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$transaction_fee_compare_accepts_spec" >&2
    exit 1
  fi
done

if grep -qF -- 'opaque cabolInteger_min_fee_of_fee_redeemer' "$transaction_fee_compare_accepts_spec"; then
  echo -e "${RED}unexpected transaction-fee compare-accepts Spec.lean opaque fee accessor${NC}" >&2
  sed 's/^/  /' "$transaction_fee_compare_accepts_spec" >&2
  exit 1
fi

for expected in \
  'theorem min_fee_implies_accepts' \
  'TRANSACTION FEE IS NOT LESS THAN MIN-FEE OF FEE-REDEEMER THEN SCRIPT ACCEPTS' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.notLessThan (cabolInteger_min_fee_of_fee_redeemer ctx) ctx ->' \
  'isSuccessful (applied_blaster_transaction_fee_compare_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$transaction_fee_compare_accepts_theorems"; then
    echo -e "${RED}missing transaction-fee compare-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$transaction_fee_compare_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-TRANSACTION-FEE-COMPARE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_transaction_fee_compare_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["MIN-FEE-IMPLIES-ACCEPTS"]' \
  '"direction": "predicates-imply-accepts"'
do
  if ! grep -qF -- "$expected" "$transaction_fee_compare_accepts_manifest"; then
    echo -e "${RED}missing transaction-fee compare-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$transaction_fee_compare_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster transaction-fee compare-accepts theorem fixture generation${NC}"

transaction_fee_upper_bound_accepts_src="test/contracts/blaster_transaction_fee_upper_bound_accepts_theorem_test.cabol"
transaction_fee_upper_bound_accepts_uplc="$TMPDIR/blaster_transaction_fee_upper_bound_accepts_theorem_test.uplc"
transaction_fee_upper_bound_accepts_project="$TMPDIR/blaster-transaction-fee-upper-bound-accepts"
transaction_fee_upper_bound_accepts_spec="$transaction_fee_upper_bound_accepts_project/CabolBlaster/Spec.lean"
transaction_fee_upper_bound_accepts_theorems="$transaction_fee_upper_bound_accepts_project/CabolBlaster/Theorems.lean"
transaction_fee_upper_bound_accepts_manifest="$transaction_fee_upper_bound_accepts_project/manifest.json"

"$CABOL" compile "$transaction_fee_upper_bound_accepts_src" -o "$transaction_fee_upper_bound_accepts_uplc" --blaster "$transaction_fee_upper_bound_accepts_project" >/dev/null

for path in \
  "$transaction_fee_upper_bound_accepts_project/lakefile.lean" \
  "$transaction_fee_upper_bound_accepts_project/lean-toolchain" \
  "$transaction_fee_upper_bound_accepts_project/CabolBlaster.lean" \
  "$transaction_fee_upper_bound_accepts_project/artifacts/blaster_transaction_fee_upper_bound_accepts_theorem_test.uplc" \
  "$transaction_fee_upper_bound_accepts_project/artifacts/blaster_transaction_fee_upper_bound_accepts_theorem_test.flat" \
  "$transaction_fee_upper_bound_accepts_project/artifacts/blaster_transaction_fee_upper_bound_accepts_theorem_test.single-cbor.hex" \
  "$transaction_fee_upper_bound_accepts_spec" \
  "$transaction_fee_upper_bound_accepts_theorems" \
  "$transaction_fee_upper_bound_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster transaction-fee upper-bound-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_max_fee_of_fee_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolTransactionFeeIntegerCompare' \
  'if cabolCompareInteger cmp ctx.scriptContextTxInfo.txInfoFee expected then True else False'
do
  if ! grep -qF -- "$expected" "$transaction_fee_upper_bound_accepts_spec"; then
    echo -e "${RED}missing transaction-fee upper-bound-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$transaction_fee_upper_bound_accepts_spec" >&2
    exit 1
  fi
done

if grep -qF -- 'opaque cabolInteger_max_fee_of_fee_redeemer' "$transaction_fee_upper_bound_accepts_spec"; then
  echo -e "${RED}unexpected transaction-fee upper-bound-accepts Spec.lean opaque fee accessor${NC}" >&2
  sed 's/^/  /' "$transaction_fee_upper_bound_accepts_spec" >&2
  exit 1
fi

for expected in \
  'theorem max_fee_implies_accepts' \
  'TRANSACTION FEE IS NOT GREATER THAN MAX-FEE OF FEE-REDEEMER THEN SCRIPT ACCEPTS' \
  'cabolTransactionFeeIntegerCompare CabolIntegerComparison.notGreaterThan (cabolInteger_max_fee_of_fee_redeemer ctx) ctx ->' \
  'isSuccessful (applied_blaster_transaction_fee_upper_bound_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$transaction_fee_upper_bound_accepts_theorems"; then
    echo -e "${RED}missing transaction-fee upper-bound-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$transaction_fee_upper_bound_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-TRANSACTION-FEE-UPPER-BOUND-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_transaction_fee_upper_bound_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["MAX-FEE-IMPLIES-ACCEPTS"]' \
  '"direction": "predicates-imply-accepts"'
do
  if ! grep -qF -- "$expected" "$transaction_fee_upper_bound_accepts_manifest"; then
    echo -e "${RED}missing transaction-fee upper-bound-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$transaction_fee_upper_bound_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster transaction-fee upper-bound-accepts theorem fixture generation${NC}"

ctf_sell_nft_src="test/contracts/ctf_01_sell_nft_shared_payment_defect.cabol"
ctf_sell_nft_uplc="$TMPDIR/ctf_01_sell_nft_shared_payment_defect.uplc"
ctf_sell_nft_project="$TMPDIR/blaster-ctf-01-sell-nft"
ctf_sell_nft_spec="$ctf_sell_nft_project/CabolBlaster/Spec.lean"
ctf_sell_nft_prepared="$ctf_sell_nft_project/CabolBlaster/Prepared.lean"
ctf_sell_nft_theorems="$ctf_sell_nft_project/CabolBlaster/Theorems.lean"
ctf_sell_nft_manifest="$ctf_sell_nft_project/manifest.json"

"$CABOL" compile "$ctf_sell_nft_src" -o "$ctf_sell_nft_uplc" --blaster "$ctf_sell_nft_project" >/dev/null

for path in \
  "$ctf_sell_nft_project/lakefile.lean" \
  "$ctf_sell_nft_project/lean-toolchain" \
  "$ctf_sell_nft_project/CabolBlaster.lean" \
  "$ctf_sell_nft_project/artifacts/ctf_01_sell_nft_shared_payment_defect.uplc" \
  "$ctf_sell_nft_project/artifacts/ctf_01_sell_nft_shared_payment_defect.flat" \
  "$ctf_sell_nft_project/artifacts/ctf_01_sell_nft_shared_payment_defect.single-cbor.hex" \
  "$ctf_sell_nft_spec" \
  "$ctf_sell_nft_prepared" \
  "$ctf_sell_nft_theorems" \
  "$ctf_sell_nft_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty CTF sell-nft Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem one_payment_can_witness_sale' \
  '(match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData1 :: _ => (true = cabolOutputAddressMatches (cabolData_seller_address_of_sale_datum ctx) outputData1 && lovelaceOf outputData1.txOutValue >= (cabolInteger_price_lovelace_of_sale_datum ctx))) ->' \
  'isSuccessful (applied_ctf_01_sell_nft_shared_payment_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$ctf_sell_nft_theorems"; then
    echo -e "${RED}missing CTF sell-nft Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_sell_nft_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolOutputAddressMatches' \
  'match (IsData.fromData expected : Option Address) with' \
  'def cabolOutputsAtAddressLovelaceAtLeastCount' \
  'def cabolOutputsAtAddressLovelaceAtLeastCountBounded' \
  'lovelaceOf output.txOutValue >= minimum' \
  'def cabolData_seller_address_of_sale_datum' \
  'def cabolInteger_price_lovelace_of_sale_datum'
do
  if ! grep -qF -- "$expected" "$ctf_sell_nft_spec"; then
    echo -e "${RED}missing CTF sell-nft Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_sell_nft_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "CTF-01-SELL-NFT-SHARED-PAYMENT-DEFECT"' \
  '"singleCborHex": "artifacts/ctf_01_sell_nft_shared_payment_defect.single-cbor.hex"' \
  '"theorems": ["ONE-PAYMENT-CAN-WITNESS-SALE"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"'
do
  if ! grep -qF -- "$expected" "$ctf_sell_nft_manifest"; then
    echo -e "${RED}missing CTF sell-nft manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_sell_nft_manifest" >&2
    exit 1
  fi
done

for expected in \
  '#prep_uplc applied_ctf_01_sell_nft_shared_payment_defect ctf_01_sell_nft_shared_payment_defectObligationValidator' \
  'def cabolBlasterPrepFuel : Nat := 10000'
do
  if ! grep -qF -- "$expected" "$ctf_sell_nft_prepared"; then
    echo -e "${RED}missing CTF sell-nft Prepared.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_sell_nft_prepared" >&2
    exit 1
  fi
done

for unexpected in \
  'recursive list walker' \
  'recursive UPLC'
do
  if grep -qF -- "$unexpected" "$ctf_sell_nft_prepared"; then
    echo -e "${RED}unexpected CTF sell-nft Prepared.lean text:${NC} $unexpected" >&2
    sed 's/^/  /' "$ctf_sell_nft_prepared" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster CTF sell-nft defect fixture generation${NC}"

ctf_vesting_src="test/contracts/ctf_02_vesting_defect.cabol"
ctf_vesting_uplc="$TMPDIR/ctf_02_vesting_defect.uplc"
ctf_vesting_project="$TMPDIR/blaster-ctf-02-vesting"
ctf_vesting_spec="$ctf_vesting_project/CabolBlaster/Spec.lean"
ctf_vesting_theorems="$ctf_vesting_project/CabolBlaster/Theorems.lean"
ctf_vesting_manifest="$ctf_vesting_project/manifest.json"

"$CABOL" compile "$ctf_vesting_src" -o "$ctf_vesting_uplc" --blaster "$ctf_vesting_project" >/dev/null

for path in \
  "$ctf_vesting_project/lakefile.lean" \
  "$ctf_vesting_project/lean-toolchain" \
  "$ctf_vesting_project/CabolBlaster.lean" \
  "$ctf_vesting_project/artifacts/ctf_02_vesting_defect.uplc" \
  "$ctf_vesting_project/artifacts/ctf_02_vesting_defect.flat" \
  "$ctf_vesting_project/artifacts/ctf_02_vesting_defect.single-cbor.hex" \
  "$ctf_vesting_spec" \
  "$ctf_vesting_theorems" \
  "$ctf_vesting_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty CTF vesting Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem early_window_can_unlock' \
  'cabolTxSignedByBounded 10 (cabolPubKeyHash_beneficiary_pkh ctx) ctx ->' \
  'cabolValidityRangeStartBefore (cabolInteger_lock_until_timestamp ctx) ctx ->' \
  'cabolValidityRangeEndAfter (cabolInteger_lock_until_timestamp ctx) ctx ->' \
  'isSuccessful (applied_ctf_02_vesting_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$ctf_vesting_theorems"; then
    echo -e "${RED}missing CTF vesting Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_vesting_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolValidityRangeStartBefore' \
  '| some start => cabolBoolHolds (PlutusCore.Integer.lessThanInteger start deadline)' \
  'def cabolValidityRangeEndAfter' \
  '| some finish => cabolBoolHolds (PlutusCore.Integer.lessThanInteger deadline finish)' \
  'def cabolInteger_lock_until_timestamp'
do
  if ! grep -qF -- "$expected" "$ctf_vesting_spec"; then
    echo -e "${RED}missing CTF vesting Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_vesting_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "CTF-02-VESTING-DEFECT"' \
  '"singleCborHex": "artifacts/ctf_02_vesting_defect.single-cbor.hex"' \
  '"theorems": ["EARLY-WINDOW-CAN-UNLOCK"]'
do
  if ! grep -qF -- "$expected" "$ctf_vesting_manifest"; then
    echo -e "${RED}missing CTF vesting manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_vesting_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster CTF vesting defect fixture generation${NC}"

ctf_treasury_src="test/contracts/ctf_03_multisig_treasury_forged_multisig_defect.cabol"
ctf_treasury_uplc="$TMPDIR/ctf_03_multisig_treasury_forged_multisig_defect.uplc"
ctf_treasury_project="$TMPDIR/blaster-ctf-03-multisig-treasury"
ctf_treasury_spec="$ctf_treasury_project/CabolBlaster/Spec.lean"
ctf_treasury_theorems="$ctf_treasury_project/CabolBlaster/Theorems.lean"
ctf_treasury_manifest="$ctf_treasury_project/manifest.json"

"$CABOL" compile "$ctf_treasury_src" -o "$ctf_treasury_uplc" --blaster "$ctf_treasury_project" >/dev/null

for path in \
  "$ctf_treasury_project/lakefile.lean" \
  "$ctf_treasury_project/lean-toolchain" \
  "$ctf_treasury_project/CabolBlaster.lean" \
  "$ctf_treasury_project/artifacts/ctf_03_multisig_treasury_forged_multisig_defect.uplc" \
  "$ctf_treasury_project/artifacts/ctf_03_multisig_treasury_forged_multisig_defect.flat" \
  "$ctf_treasury_project/artifacts/ctf_03_multisig_treasury_forged_multisig_defect.single-cbor.hex" \
  "$ctf_treasury_spec" \
  "$ctf_treasury_theorems" \
  "$ctf_treasury_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty CTF multisig-treasury Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem forged_multisig_input_can_unlock_treasury' \
  '(match ctx.scriptContextTxInfo.txInfoInputs with | [] => False | inputData1 :: _ => (true = hasScriptAddress cabolScriptHash_multisig_script inputData1.txInInfoResolved && cabolOutputInlineDatumFieldEquals 0 (cabolData_release_value_of_treasury_redeemer ctx) inputData1.txInInfoResolved))' \
  '(match ctx.scriptContextTxInfo.txInfoInputs with | [] => False | inputData1 :: _ => (true = hasScriptAddress cabolScriptHash_multisig_script inputData1.txInInfoResolved && cabolOutputInlineDatumFieldEquals 1 (cabolData_beneficiary_address_of_treasury_redeemer ctx) inputData1.txInInfoResolved))' \
  '(match ctx.scriptContextTxInfo.txInfoInputs with | [] => False | inputData1 :: _ => (true = hasScriptAddress cabolScriptHash_multisig_script inputData1.txInInfoResolved && cabolOutputInlineDatumFieldEquals 3 (cabolData_owners_of_treasury_datum ctx) inputData1.txInInfoResolved))' \
  '(match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData1 :: _ => (true = cabolOutputAddressMatches (cabolData_beneficiary_address_of_treasury_redeemer ctx) outputData1 && lovelaceOf outputData1.txOutValue >= (cabolInteger_release_value_of_treasury_redeemer ctx)))' \
  'isSuccessful (applied_ctf_03_multisig_treasury_forged_multisig_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$ctf_treasury_theorems"; then
    echo -e "${RED}missing CTF multisig-treasury Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_treasury_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInputsAtScriptHashDatumFieldEqualsCount' \
  'input.txInInfoResolved' \
  'def cabolData_release_value_of_treasury_redeemer' \
  'def cabolData_beneficiary_address_of_treasury_redeemer' \
  'def cabolData_owners_of_treasury_datum' \
  'def cabolInteger_release_value_of_treasury_redeemer' \
  'def cabolOutputsAtAddressLovelaceAtLeastCount'
do
  if ! grep -qF -- "$expected" "$ctf_treasury_spec"; then
    echo -e "${RED}missing CTF multisig-treasury Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_treasury_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "CTF-03-MULTISIG-TREASURY-FORGED-MULTISIG-DEFECT"' \
  '"singleCborHex": "artifacts/ctf_03_multisig_treasury_forged_multisig_defect.single-cbor.hex"' \
  '"theorems": ["FORGED-MULTISIG-INPUT-CAN-UNLOCK-TREASURY"]'
do
  if ! grep -qF -- "$expected" "$ctf_treasury_manifest"; then
    echo -e "${RED}missing CTF multisig-treasury manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_treasury_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster CTF multisig-treasury defect fixture generation${NC}"

ctf_tipjar_src="test/contracts/ctf_04_tipjar_unbounded_message_defect.cabol"
ctf_tipjar_uplc="$TMPDIR/ctf_04_tipjar_unbounded_message_defect.uplc"
ctf_tipjar_project="$TMPDIR/blaster-ctf-04-tipjar"
ctf_tipjar_spec="$ctf_tipjar_project/CabolBlaster/Spec.lean"
ctf_tipjar_theorems="$ctf_tipjar_project/CabolBlaster/Theorems.lean"
ctf_tipjar_manifest="$ctf_tipjar_project/manifest.json"

"$CABOL" compile "$ctf_tipjar_src" -o "$ctf_tipjar_uplc" --blaster "$ctf_tipjar_project" >/dev/null

for path in \
  "$ctf_tipjar_project/lakefile.lean" \
  "$ctf_tipjar_project/lean-toolchain" \
  "$ctf_tipjar_project/CabolBlaster.lean" \
  "$ctf_tipjar_project/artifacts/ctf_04_tipjar_unbounded_message_defect.uplc" \
  "$ctf_tipjar_project/artifacts/ctf_04_tipjar_unbounded_message_defect.flat" \
  "$ctf_tipjar_project/artifacts/ctf_04_tipjar_unbounded_message_defect.single-cbor.hex" \
  "$ctf_tipjar_spec" \
  "$ctf_tipjar_theorems" \
  "$ctf_tipjar_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty CTF tipjar Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem unbounded_message_can_continue_tipjar' \
  '(match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData1 :: _ => (true = hasScriptAddress cabolScriptHash_tipjar_script outputData1))' \
  '(match ctx.scriptContextTxInfo.txInfoInputs with | [] => False | inputData1 :: _ => (true = hasScriptAddress cabolScriptHash_tipjar_script inputData1.txInInfoResolved))' \
  'cabolIntegerEquals ((match ctx.scriptContextTxInfo.txInfoInputs with | [] => 0 | inputData1 :: _ => (if hasScriptAddress cabolScriptHash_tipjar_script inputData1.txInInfoResolved then lovelaceOf inputData1.txInInfoResolved.txOutValue else 0) + 0)) (cabolInteger_function_subtract_integer_required_lovelace_of_tip_redeemer__5000000_ ctx)' \
  'cabolOutputInlineDatumEquals (Data.Constr 0 [' \
  'cabolIntegerEquals ((match ctx.scriptContextTxInfo.txInfoOutputs with | [] => 0 | outputData1 :: _ => (if hasScriptAddress cabolScriptHash_tipjar_script outputData1 then lovelaceOf outputData1.txOutValue else 0) + 0)) (cabolInteger_required_lovelace_of_tip_redeemer ctx)' \
  'isSuccessful (applied_ctf_04_tipjar_unbounded_message_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$ctf_tipjar_theorems"; then
    echo -e "${RED}missing CTF tipjar Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_tipjar_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_tipjar_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolDatumBytesPathField' \
  'def cabolData_updated_messages' \
  'def cabolInteger_required_lovelace_of_tip_redeemer' \
  'def cabolOutputsAtScriptHashCount' \
  'def cabolOutputsAtScriptHashDatumFieldEqualsCount' \
  'def cabolOutputsAtScriptHashAssetTotalQuantity'
do
  if ! grep -qF -- "$expected" "$ctf_tipjar_spec"; then
    echo -e "${RED}missing CTF tipjar Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_tipjar_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "CTF-04-TIPJAR-UNBOUNDED-MESSAGE-DEFECT"' \
  '"singleCborHex": "artifacts/ctf_04_tipjar_unbounded_message_defect.single-cbor.hex"' \
  '"theorems": ["UNBOUNDED-MESSAGE-CAN-CONTINUE-TIPJAR"]'
do
  if ! grep -qF -- "$expected" "$ctf_tipjar_manifest"; then
    echo -e "${RED}missing CTF tipjar manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_tipjar_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster CTF tipjar defect fixture generation${NC}"

ctf_purchase_offer_src="test/contracts/ctf_05_purchase_offer_shared_sale_defect.cabol"
ctf_purchase_offer_uplc="$TMPDIR/ctf_05_purchase_offer_shared_sale_defect.uplc"
ctf_purchase_offer_project="$TMPDIR/blaster-ctf-05-purchase-offer"
ctf_purchase_offer_spec="$ctf_purchase_offer_project/CabolBlaster/Spec.lean"
ctf_purchase_offer_theorems="$ctf_purchase_offer_project/CabolBlaster/Theorems.lean"
ctf_purchase_offer_manifest="$ctf_purchase_offer_project/manifest.json"

"$CABOL" compile "$ctf_purchase_offer_src" -o "$ctf_purchase_offer_uplc" --blaster "$ctf_purchase_offer_project" >/dev/null

for path in \
  "$ctf_purchase_offer_project/lakefile.lean" \
  "$ctf_purchase_offer_project/lean-toolchain" \
  "$ctf_purchase_offer_project/CabolBlaster.lean" \
  "$ctf_purchase_offer_project/artifacts/ctf_05_purchase_offer_shared_sale_defect.uplc" \
  "$ctf_purchase_offer_project/artifacts/ctf_05_purchase_offer_shared_sale_defect.flat" \
  "$ctf_purchase_offer_project/artifacts/ctf_05_purchase_offer_shared_sale_defect.single-cbor.hex" \
  "$ctf_purchase_offer_spec" \
  "$ctf_purchase_offer_theorems" \
  "$ctf_purchase_offer_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty CTF purchase-offer Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem one_sale_output_can_witness_offer' \
  'cabolIntegerEquals ((match ctx.scriptContextTxInfo.txInfoOutputs with | [] => 0 | outputData1 :: _ => ((if cabolOutputAddressMatches (cabolData_owner_address_of_offer_datum ctx) outputData1 then' \
  '(cabolBytes_sold_policy_id_of_sold_asset_of_offer_redeemer ctx) == policyKey1' \
  '(cabolTokenName_sold_asset_name_of_sold_asset_of_offer_redeemer ctx) == tokenKey1' \
  'isSuccessful (applied_ctf_05_purchase_offer_shared_sale_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$ctf_purchase_offer_theorems"; then
    echo -e "${RED}missing CTF purchase-offer Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_purchase_offer_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolOutputsAtAddressAssetTotalQuantity' \
  'cabolAssetQuantityInValue cs name output.txOutValue' \
  'def cabolData_owner_address_of_offer_datum' \
  'def cabolBytes_sold_policy_id_of_sold_asset_of_offer_redeemer' \
  'def cabolTokenName_sold_asset_name_of_sold_asset_of_offer_redeemer'
do
  if ! grep -qF -- "$expected" "$ctf_purchase_offer_spec"; then
    echo -e "${RED}missing CTF purchase-offer Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_purchase_offer_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "CTF-05-PURCHASE-OFFER-SHARED-SALE-DEFECT"' \
  '"singleCborHex": "artifacts/ctf_05_purchase_offer_shared_sale_defect.single-cbor.hex"' \
  '"theorems": ["ONE-SALE-OUTPUT-CAN-WITNESS-OFFER"]'
do
  if ! grep -qF -- "$expected" "$ctf_purchase_offer_manifest"; then
    echo -e "${RED}missing CTF purchase-offer manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_purchase_offer_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster CTF purchase-offer defect fixture generation${NC}"

ctf_tipjar_v2_src="test/contracts/ctf_06_tipjar_v2_token_bloat_defect.cabol"
ctf_tipjar_v2_uplc="$TMPDIR/ctf_06_tipjar_v2_token_bloat_defect.uplc"
ctf_tipjar_v2_project="$TMPDIR/blaster-ctf-06-tipjar-v2"
ctf_tipjar_v2_spec="$ctf_tipjar_v2_project/CabolBlaster/Spec.lean"
ctf_tipjar_v2_theorems="$ctf_tipjar_v2_project/CabolBlaster/Theorems.lean"
ctf_tipjar_v2_manifest="$ctf_tipjar_v2_project/manifest.json"

"$CABOL" compile "$ctf_tipjar_v2_src" -o "$ctf_tipjar_v2_uplc" --blaster "$ctf_tipjar_v2_project" >/dev/null

for path in \
  "$ctf_tipjar_v2_project/lakefile.lean" \
  "$ctf_tipjar_v2_project/lean-toolchain" \
  "$ctf_tipjar_v2_project/CabolBlaster.lean" \
  "$ctf_tipjar_v2_project/artifacts/ctf_06_tipjar_v2_token_bloat_defect.uplc" \
  "$ctf_tipjar_v2_project/artifacts/ctf_06_tipjar_v2_token_bloat_defect.flat" \
  "$ctf_tipjar_v2_project/artifacts/ctf_06_tipjar_v2_token_bloat_defect.single-cbor.hex" \
  "$ctf_tipjar_v2_spec" \
  "$ctf_tipjar_v2_theorems" \
  "$ctf_tipjar_v2_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty CTF tipjar-v2 Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem token_bloat_can_continue_tipjar' \
  '(match ctx.scriptContextTxInfo.txInfoInputs with | [] => False | inputData1 :: _ => (true = hasScriptAddress cabolScriptHash_tipjar_script inputData1.txInInfoResolved))' \
  '(match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData1 :: _ => (true = hasScriptAddress cabolScriptHash_tipjar_script outputData1))' \
  'cabolIntegerEquals ((match ctx.scriptContextTxInfo.txInfoInputs with | [] => 0 | inputData1 :: _ => (if hasScriptAddress cabolScriptHash_tipjar_script inputData1.txInInfoResolved then lovelaceOf inputData1.txInInfoResolved.txOutValue else 0) + 0)) (cabolInteger_function_subtract_integer_required_lovelace_of_tip_redeemer__5000000_ ctx)' \
  'cabolOutputInlineDatumEquals (Data.Constr 0 [' \
  'cabolIntegerEquals ((match ctx.scriptContextTxInfo.txInfoOutputs with | [] => 0 | outputData1 :: _ => (if hasScriptAddress cabolScriptHash_tipjar_script outputData1 then lovelaceOf outputData1.txOutValue else 0) + 0)) (cabolInteger_required_lovelace_of_tip_redeemer ctx)' \
  '(cabolBytes_junk_policy_id_of_tip_redeemer ctx) == policyKey2' \
  '(cabolTokenName_junk_asset_name_of_tip_redeemer ctx) == tokenKey1' \
  '(cabolInteger_junk_quantity_of_tip_redeemer ctx)' \
  'isSuccessful (applied_ctf_06_tipjar_v2_token_bloat_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$ctf_tipjar_v2_theorems"; then
    echo -e "${RED}missing CTF tipjar-v2 Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_tipjar_v2_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_tipjar_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolBytes_junk_policy_id_of_tip_redeemer' \
  'def cabolTokenName_junk_asset_name_of_tip_redeemer' \
  'def cabolInteger_junk_quantity_of_tip_redeemer' \
  'def cabolInteger_required_lovelace_of_tip_redeemer' \
  'def cabolDatumBytesPathField' \
  'def cabolData_updated_messages' \
  'def cabolOutputsAtScriptHashAssetTotalQuantity'
do
  if ! grep -qF -- "$expected" "$ctf_tipjar_v2_spec"; then
    echo -e "${RED}missing CTF tipjar-v2 Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_tipjar_v2_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "CTF-06-TIPJAR-V2-TOKEN-BLOAT-DEFECT"' \
  '"singleCborHex": "artifacts/ctf_06_tipjar_v2_token_bloat_defect.single-cbor.hex"' \
  '"theorems": ["TOKEN-BLOAT-CAN-CONTINUE-TIPJAR"]'
do
  if ! grep -qF -- "$expected" "$ctf_tipjar_v2_manifest"; then
    echo -e "${RED}missing CTF tipjar-v2 manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_tipjar_v2_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster CTF tipjar-v2 defect fixture generation${NC}"

ctf_multisig_v2_src="test/contracts/ctf_07_multisig_treasury_v2_token_escape_defect.cabol"
ctf_multisig_v2_uplc="$TMPDIR/ctf_07_multisig_treasury_v2_token_escape_defect.uplc"
ctf_multisig_v2_project="$TMPDIR/blaster-ctf-07-multisig-treasury-v2"
ctf_multisig_v2_spec="$ctf_multisig_v2_project/CabolBlaster/Spec.lean"
ctf_multisig_v2_theorems="$ctf_multisig_v2_project/CabolBlaster/Theorems.lean"
ctf_multisig_v2_manifest="$ctf_multisig_v2_project/manifest.json"

"$CABOL" compile "$ctf_multisig_v2_src" -o "$ctf_multisig_v2_uplc" --blaster "$ctf_multisig_v2_project" >/dev/null

for path in \
  "$ctf_multisig_v2_project/lakefile.lean" \
  "$ctf_multisig_v2_project/lean-toolchain" \
  "$ctf_multisig_v2_project/CabolBlaster.lean" \
  "$ctf_multisig_v2_project/artifacts/ctf_07_multisig_treasury_v2_token_escape_defect.uplc" \
  "$ctf_multisig_v2_project/artifacts/ctf_07_multisig_treasury_v2_token_escape_defect.flat" \
  "$ctf_multisig_v2_project/artifacts/ctf_07_multisig_treasury_v2_token_escape_defect.single-cbor.hex" \
  "$ctf_multisig_v2_spec" \
  "$ctf_multisig_v2_theorems" \
  "$ctf_multisig_v2_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty CTF multisig-v2 Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem validation_token_can_escape_multisig' \
  'cabolTxSignedByBounded 1 (cabolPubKeyHash_attacker_pkh_of_multisig_redeemer ctx) ctx' \
  'true = hasScriptAddress cabolScriptHash_multisig_script inputData2.txInInfoResolved' \
  'true = hasScriptAddress cabolScriptHash_treasury_script inputData2.txInInfoResolved' \
  '(match ctx.scriptContextTxInfo.txInfoOutputs with | [] => True | outputData1 :: _ => (false = hasScriptAddress cabolScriptHash_multisig_script outputData1))' \
  '(cabolBytes_validation_policy_id_of_multisig_redeemer ctx) == policyKey1' \
  '(cabolTokenName_validation_token_name_of_multisig_redeemer ctx) == tokenKey1' \
  'isSuccessful (applied_ctf_07_multisig_treasury_v2_token_escape_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$ctf_multisig_v2_theorems"; then
    echo -e "${RED}missing CTF multisig-v2 Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_multisig_v2_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_multisig_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolScriptHash_treasury_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolPubKeyHash_attacker_pkh_of_multisig_redeemer' \
  'def cabolData_attacker_address_of_multisig_redeemer' \
  'def cabolBytes_validation_policy_id_of_multisig_redeemer' \
  'def cabolTokenName_validation_token_name_of_multisig_redeemer' \
  'def cabolInputsAtScriptHashCount' \
  'def cabolOutputsAtScriptHashCount' \
  'def cabolOutputsAtAddressAssetTotalQuantity'
do
  if ! grep -qF -- "$expected" "$ctf_multisig_v2_spec"; then
    echo -e "${RED}missing CTF multisig-v2 Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_multisig_v2_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "CTF-07-MULTISIG-TREASURY-V2-TOKEN-ESCAPE-DEFECT"' \
  '"singleCborHex": "artifacts/ctf_07_multisig_treasury_v2_token_escape_defect.single-cbor.hex"' \
  '"theorems": ["VALIDATION-TOKEN-CAN-ESCAPE-MULTISIG"]'
do
  if ! grep -qF -- "$expected" "$ctf_multisig_v2_manifest"; then
    echo -e "${RED}missing CTF multisig-v2 manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_multisig_v2_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster CTF multisig-v2 defect fixture generation${NC}"

ctf_lending_src="test/contracts/ctf_08_lending_missing_borrower_payment_defect.cabol"
ctf_lending_uplc="$TMPDIR/ctf_08_lending_missing_borrower_payment_defect.uplc"
ctf_lending_project="$TMPDIR/blaster-ctf-08-lending"
ctf_lending_spec="$ctf_lending_project/CabolBlaster/Spec.lean"
ctf_lending_prepared="$ctf_lending_project/CabolBlaster/Prepared.lean"
ctf_lending_theorems="$ctf_lending_project/CabolBlaster/Theorems.lean"
ctf_lending_manifest="$ctf_lending_project/manifest.json"

"$CABOL" compile "$ctf_lending_src" -o "$ctf_lending_uplc" --blaster "$ctf_lending_project" >/dev/null

for path in \
  "$ctf_lending_project/lakefile.lean" \
  "$ctf_lending_project/lean-toolchain" \
  "$ctf_lending_project/CabolBlaster.lean" \
  "$ctf_lending_project/artifacts/ctf_08_lending_missing_borrower_payment_defect.uplc" \
  "$ctf_lending_project/artifacts/ctf_08_lending_missing_borrower_payment_defect.flat" \
  "$ctf_lending_project/artifacts/ctf_08_lending_missing_borrower_payment_defect.single-cbor.hex" \
  "$ctf_lending_spec" \
  "$ctf_lending_prepared" \
  "$ctf_lending_theorems" \
  "$ctf_lending_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty CTF lending Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem non_first_lend_input_can_skip_borrower_payment' \
  'ctx.scriptContextTxInfo.txInfoInputs' \
  '(true = hasScriptAddress cabolScriptHash_lending_script inputData2.txInInfoResolved)' \
  'ctx.scriptContextTxInfo.txInfoOutputs' \
  '(true = hasScriptAddress cabolScriptHash_lending_script outputData2)' \
  'cabolOutputAddressMatches (cabolData_first_borrower_address_of_lending_redeemer ctx) outputData2 && lovelaceOf outputData2.txOutValue >= (cabolInteger_first_borrowed_amount_of_lending_redeemer ctx)' \
  '(false = cabolOutputAddressMatches (cabolData_skipped_borrower_address_of_lending_redeemer ctx) outputData2 && lovelaceOf outputData2.txOutValue >= (cabolInteger_skipped_borrowed_amount_of_lending_redeemer ctx))' \
  'isSuccessful (applied_ctf_08_lending_missing_borrower_payment_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$ctf_lending_theorems"; then
    echo -e "${RED}missing CTF lending Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_lending_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_lending_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolData_first_borrower_address_of_lending_redeemer' \
  'def cabolInteger_first_borrowed_amount_of_lending_redeemer' \
  'def cabolData_skipped_borrower_address_of_lending_redeemer' \
  'def cabolInteger_skipped_borrowed_amount_of_lending_redeemer' \
  'def cabolInputsAtScriptHashCount' \
  'def cabolInputsAtScriptHashCountBounded' \
  'def cabolOutputsAtScriptHashCount' \
  'def cabolOutputsAtScriptHashCountBounded' \
  'def cabolOutputsAtAddressLovelaceAtLeastCount' \
  'def cabolOutputsAtAddressLovelaceAtLeastCountBounded'
do
  if ! grep -qF -- "$expected" "$ctf_lending_spec"; then
    echo -e "${RED}missing CTF lending Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_lending_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "CTF-08-LENDING-MISSING-BORROWER-PAYMENT-DEFECT"' \
  '"singleCborHex": "artifacts/ctf_08_lending_missing_borrower_payment_defect.single-cbor.hex"' \
  '"theorems": ["NON-FIRST-LEND-INPUT-CAN-SKIP-BORROWER-PAYMENT"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"'
do
  if ! grep -qF -- "$expected" "$ctf_lending_manifest"; then
    echo -e "${RED}missing CTF lending manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_lending_manifest" >&2
    exit 1
  fi
done

for expected in \
  '#prep_uplc applied_ctf_08_lending_missing_borrower_payment_defect ctf_08_lending_missing_borrower_payment_defectObligationValidator' \
  'def cabolBlasterPrepFuel : Nat := 10000'
do
  if ! grep -qF -- "$expected" "$ctf_lending_prepared"; then
    echo -e "${RED}missing CTF lending Prepared.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_lending_prepared" >&2
    exit 1
  fi
done

for unexpected in \
  'recursive list walker' \
  'recursive UPLC'
do
  if grep -qF -- "$unexpected" "$ctf_lending_prepared"; then
    echo -e "${RED}unexpected CTF lending Prepared.lean text:${NC} $unexpected" >&2
    sed 's/^/  /' "$ctf_lending_prepared" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster CTF lending defect fixture generation${NC}"

ctf_multisig_v3_src="test/contracts/ctf_09_multisig_treasury_v3_double_satisfaction_defect.cabol"
ctf_multisig_v3_uplc="$TMPDIR/ctf_09_multisig_treasury_v3_double_satisfaction_defect.uplc"
ctf_multisig_v3_project="$TMPDIR/blaster-ctf-09-multisig-treasury-v3"
ctf_multisig_v3_spec="$ctf_multisig_v3_project/CabolBlaster/Spec.lean"
ctf_multisig_v3_theorems="$ctf_multisig_v3_project/CabolBlaster/Theorems.lean"
ctf_multisig_v3_manifest="$ctf_multisig_v3_project/manifest.json"

"$CABOL" compile "$ctf_multisig_v3_src" -o "$ctf_multisig_v3_uplc" --blaster "$ctf_multisig_v3_project" >/dev/null

for path in \
  "$ctf_multisig_v3_project/lakefile.lean" \
  "$ctf_multisig_v3_project/lean-toolchain" \
  "$ctf_multisig_v3_project/CabolBlaster.lean" \
  "$ctf_multisig_v3_project/artifacts/ctf_09_multisig_treasury_v3_double_satisfaction_defect.uplc" \
  "$ctf_multisig_v3_project/artifacts/ctf_09_multisig_treasury_v3_double_satisfaction_defect.flat" \
  "$ctf_multisig_v3_project/artifacts/ctf_09_multisig_treasury_v3_double_satisfaction_defect.single-cbor.hex" \
  "$ctf_multisig_v3_spec" \
  "$ctf_multisig_v3_theorems" \
  "$ctf_multisig_v3_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty CTF multisig-v3 Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem validation_token_mint_can_be_stolen' \
  'cabolIntegerEquals ((match ownCurrencySymbol ctx with | some cs =>' \
  '(cabolTokenName_validation_token_name_of_token_redeemer ctx) == tokenKey1' \
  '(true = hasScriptAddress cabolScriptHash_multisig_script outputData2 && cabolOutputInlineDatumFieldEquals 3 (cabolData_updated_signed_users_of_token_redeemer ctx) outputData2)' \
  'if hasScriptAddress cabolScriptHash_multisig_script outputData2 then' \
  'if cabolOutputAddressMatches (cabolData_attacker_address_of_token_redeemer ctx) outputData2 then' \
  'isSuccessful (applied_ctf_09_multisig_treasury_v3_double_satisfaction_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$ctf_multisig_v3_theorems"; then
    echo -e "${RED}missing CTF multisig-v3 Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_multisig_v3_theorems" >&2
    exit 1
  fi
done

for expected in \
  'match ownCurrencySymbol ctx with' \
  'def cabolTokenName_validation_token_name_of_token_redeemer' \
  'def cabolScriptHash_multisig_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolData_attacker_address_of_token_redeemer' \
  'def cabolData_updated_signed_users_of_token_redeemer' \
  'def cabolCurrentPolicyIdIs (expected : CurrencySymbol) (ctx : ScriptContext) : Prop :=' \
  'def cabolMintCurrentPolicyAssetTotalQuantity' \
  'def cabolOutputsAtScriptHashDatumFieldEqualsCount' \
  'def cabolOutputsAtScriptHashAssetTotalQuantity' \
  'def cabolOutputsAtAddressAssetTotalQuantity'
do
  if ! grep -qF -- "$expected" "$ctf_multisig_v3_spec"; then
    echo -e "${RED}missing CTF multisig-v3 Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_multisig_v3_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "CTF-09-MULTISIG-TREASURY-V3-DOUBLE-SATISFACTION-DEFECT"' \
  '"singleCborHex": "artifacts/ctf_09_multisig_treasury_v3_double_satisfaction_defect.single-cbor.hex"' \
  '"theorems": ["VALIDATION-TOKEN-MINT-CAN-BE-STOLEN"]'
do
  if ! grep -qF -- "$expected" "$ctf_multisig_v3_manifest"; then
    echo -e "${RED}missing CTF multisig-v3 manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_multisig_v3_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster CTF multisig-v3 defect fixture generation${NC}"

ctf_king_src="test/contracts/ctf_10_king_of_cardano_extra_continuation_defect.cabol"
ctf_king_uplc="$TMPDIR/ctf_10_king_of_cardano_extra_continuation_defect.uplc"
ctf_king_project="$TMPDIR/blaster-ctf-10-king-of-cardano"
ctf_king_spec="$ctf_king_project/CabolBlaster/Spec.lean"
ctf_king_theorems="$ctf_king_project/CabolBlaster/Theorems.lean"
ctf_king_manifest="$ctf_king_project/manifest.json"

"$CABOL" compile "$ctf_king_src" -o "$ctf_king_uplc" --blaster "$ctf_king_project" >/dev/null

for path in \
  "$ctf_king_project/lakefile.lean" \
  "$ctf_king_project/lean-toolchain" \
  "$ctf_king_project/CabolBlaster.lean" \
  "$ctf_king_project/artifacts/ctf_10_king_of_cardano_extra_continuation_defect.uplc" \
  "$ctf_king_project/artifacts/ctf_10_king_of_cardano_extra_continuation_defect.flat" \
  "$ctf_king_project/artifacts/ctf_10_king_of_cardano_extra_continuation_defect.single-cbor.hex" \
  "$ctf_king_spec" \
  "$ctf_king_theorems" \
  "$ctf_king_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty CTF king Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem overthrow_can_create_extra_king_continuation' \
  '(match ctx.scriptContextTxInfo.txInfoOutputs with | [] => False | outputData2 :: outputDataRest2 => (true = hasScriptAddress cabolScriptHash_king_script outputData2)' \
  '(true = hasScriptAddress cabolScriptHash_king_script outputData2 && cabolOutputInlineDatumFieldEquals 0 (cabolData_attacker_address_of_king_redeemer ctx) outputData2)' \
  '(cabolBytes_unique_policy_id_of_king_redeemer ctx) == policyKey1' \
  '(cabolTokenName_unique_token_name_of_king_redeemer ctx) == tokenKey1' \
  '(true = cabolOutputAddressMatches (cabolData_previous_king_address_of_king_redeemer ctx) outputData2 && lovelaceOf outputData2.txOutValue >= (cabolInteger_previous_bid_of_king_redeemer ctx))' \
  'isSuccessful (applied_ctf_10_king_of_cardano_extra_continuation_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$ctf_king_theorems"; then
    echo -e "${RED}missing CTF king Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_king_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_king_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolBytes_unique_policy_id_of_king_redeemer' \
  'def cabolTokenName_unique_token_name_of_king_redeemer' \
  'def cabolInteger_previous_bid_of_king_redeemer' \
  'def cabolData_attacker_address_of_king_redeemer' \
  'def cabolData_previous_king_address_of_king_redeemer' \
  'def cabolOutputsAtScriptHashCount' \
  'def cabolOutputsAtScriptHashDatumFieldEqualsCount' \
  'def cabolOutputsAtScriptHashAssetTotalQuantity' \
  'def cabolOutputsAtAddressLovelaceAtLeastCount'
do
  if ! grep -qF -- "$expected" "$ctf_king_spec"; then
    echo -e "${RED}missing CTF king Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_king_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "CTF-10-KING-OF-CARDANO-EXTRA-CONTINUATION-DEFECT"' \
  '"singleCborHex": "artifacts/ctf_10_king_of_cardano_extra_continuation_defect.single-cbor.hex"' \
  '"theorems": ["OVERTHROW-CAN-CREATE-EXTRA-KING-CONTINUATION"]'
do
  if ! grep -qF -- "$expected" "$ctf_king_manifest"; then
    echo -e "${RED}missing CTF king manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$ctf_king_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster CTF king defect fixture generation${NC}"

bank_core_src="test/contracts/bank_00_core_invariant_overdraw_defect.cabol"
bank_core_uplc="$TMPDIR/bank_00_core_invariant_overdraw_defect.uplc"
bank_core_project="$TMPDIR/blaster-bank-00-core-invariant"
bank_core_spec="$bank_core_project/CabolBlaster/Spec.lean"
bank_core_theorems="$bank_core_project/CabolBlaster/Theorems.lean"
bank_core_manifest="$bank_core_project/manifest.json"

"$CABOL" compile "$bank_core_src" -o "$bank_core_uplc" --blaster "$bank_core_project" >/dev/null

for path in \
  "$bank_core_project/lakefile.lean" \
  "$bank_core_project/lean-toolchain" \
  "$bank_core_project/CabolBlaster.lean" \
  "$bank_core_project/artifacts/bank_00_core_invariant_overdraw_defect.uplc" \
  "$bank_core_project/artifacts/bank_00_core_invariant_overdraw_defect.flat" \
  "$bank_core_project/artifacts/bank_00_core_invariant_overdraw_defect.single-cbor.hex" \
  "$bank_core_spec" \
  "$bank_core_theorems" \
  "$bank_core_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty bank core Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem signed_owner_can_overdraw_account' \
  'cabolTxSignedBy (cabolPubKeyHash_account_owner_pkh_of_bank_redeemer ctx) ctx ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashCount cabolScriptHash_bank_script ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashAssetTotalQuantity cabolScriptHash_bank_script ("") ("") ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_remaining_bank_lovelace_of_bank_redeemer ctx) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 0 (cabolData_negative_balance_of_bank_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 1 (cabolData_account_owner_data_of_bank_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtAddressLovelaceAtLeastCount (cabolData_attacker_address_of_bank_redeemer ctx) (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'isSuccessful (applied_bank_00_core_invariant_overdraw_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$bank_core_theorems"; then
    echo -e "${RED}missing bank core Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_core_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_bank_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolScriptHash_account_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolPubKeyHash_account_owner_pkh_of_bank_redeemer' \
  'def cabolData_account_owner_data_of_bank_redeemer' \
  'def cabolData_attacker_address_of_bank_redeemer' \
  'def cabolData_negative_balance_of_bank_redeemer' \
  'def cabolInteger_remaining_bank_lovelace_of_bank_redeemer' \
  'def cabolInteger_withdrawn_lovelace_of_bank_redeemer' \
  'def cabolOutputsAtScriptHashCount' \
  'def cabolOutputsAtScriptHashAssetTotalQuantity' \
  'def cabolOutputsAtScriptHashDatumFieldEqualsCount' \
  'def cabolOutputsAtAddressLovelaceAtLeastCount'
do
  if ! grep -qF -- "$expected" "$bank_core_spec"; then
    echo -e "${RED}missing bank core Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_core_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BANK-00-CORE-INVARIANT-OVERDRAW-DEFECT"' \
  '"singleCborHex": "artifacts/bank_00_core_invariant_overdraw_defect.single-cbor.hex"' \
  '"theorems": ["SIGNED-OWNER-CAN-OVERDRAW-ACCOUNT"]'
do
  if ! grep -qF -- "$expected" "$bank_core_manifest"; then
    echo -e "${RED}missing bank core manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$bank_core_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster bank core defect fixture generation${NC}"

bank_deposit_src="test/contracts/bank_01_deposit_owner_takeover_defect.cabol"
bank_deposit_uplc="$TMPDIR/bank_01_deposit_owner_takeover_defect.uplc"
bank_deposit_project="$TMPDIR/blaster-bank-01-deposit-owner-takeover"
bank_deposit_spec="$bank_deposit_project/CabolBlaster/Spec.lean"
bank_deposit_theorems="$bank_deposit_project/CabolBlaster/Theorems.lean"
bank_deposit_manifest="$bank_deposit_project/manifest.json"

"$CABOL" compile "$bank_deposit_src" -o "$bank_deposit_uplc" --blaster "$bank_deposit_project" >/dev/null

for path in \
  "$bank_deposit_project/lakefile.lean" \
  "$bank_deposit_project/lean-toolchain" \
  "$bank_deposit_project/CabolBlaster.lean" \
  "$bank_deposit_project/artifacts/bank_01_deposit_owner_takeover_defect.uplc" \
  "$bank_deposit_project/artifacts/bank_01_deposit_owner_takeover_defect.flat" \
  "$bank_deposit_project/artifacts/bank_01_deposit_owner_takeover_defect.single-cbor.hex" \
  "$bank_deposit_spec" \
  "$bank_deposit_theorems" \
  "$bank_deposit_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty bank deposit Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem deposit_can_reassign_account_owner' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 1 (cabolData_victim_owner_data_of_bank_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 0 (cabolData_updated_account_balance_of_bank_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 1 (cabolData_attacker_owner_data_of_bank_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashAssetTotalQuantity cabolScriptHash_bank_script ("") ("") ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_bank_lovelace_after_of_bank_redeemer ctx) ->' \
  'isSuccessful (applied_bank_01_deposit_owner_takeover_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$bank_deposit_theorems"; then
    echo -e "${RED}missing bank deposit Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_deposit_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_bank_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolScriptHash_account_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolData_victim_owner_data_of_bank_redeemer' \
  'def cabolData_attacker_owner_data_of_bank_redeemer' \
  'def cabolData_updated_account_balance_of_bank_redeemer' \
  'def cabolInteger_bank_lovelace_after_of_bank_redeemer' \
  'def cabolInputsAtScriptHashDatumFieldEqualsCount' \
  'def cabolOutputsAtScriptHashDatumFieldEqualsCount' \
  'def cabolOutputsAtScriptHashAssetTotalQuantity'
do
  if ! grep -qF -- "$expected" "$bank_deposit_spec"; then
    echo -e "${RED}missing bank deposit Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_deposit_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BANK-01-DEPOSIT-OWNER-TAKEOVER-DEFECT"' \
  '"singleCborHex": "artifacts/bank_01_deposit_owner_takeover_defect.single-cbor.hex"' \
  '"theorems": ["DEPOSIT-CAN-REASSIGN-ACCOUNT-OWNER"]'
do
  if ! grep -qF -- "$expected" "$bank_deposit_manifest"; then
    echo -e "${RED}missing bank deposit manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$bank_deposit_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster bank deposit defect fixture generation${NC}"

bank_mutual_src="test/contracts/bank_02_mutual_exclusion_increase_branch_defect.cabol"
bank_mutual_uplc="$TMPDIR/bank_02_mutual_exclusion_increase_branch_defect.uplc"
bank_mutual_project="$TMPDIR/blaster-bank-02-mutual-exclusion"
bank_mutual_spec="$bank_mutual_project/CabolBlaster/Spec.lean"
bank_mutual_theorems="$bank_mutual_project/CabolBlaster/Theorems.lean"
bank_mutual_manifest="$bank_mutual_project/manifest.json"

"$CABOL" compile "$bank_mutual_src" -o "$bank_mutual_uplc" --blaster "$bank_mutual_project" >/dev/null

for path in \
  "$bank_mutual_project/lakefile.lean" \
  "$bank_mutual_project/lean-toolchain" \
  "$bank_mutual_project/CabolBlaster.lean" \
  "$bank_mutual_project/artifacts/bank_02_mutual_exclusion_increase_branch_defect.uplc" \
  "$bank_mutual_project/artifacts/bank_02_mutual_exclusion_increase_branch_defect.flat" \
  "$bank_mutual_project/artifacts/bank_02_mutual_exclusion_increase_branch_defect.single-cbor.hex" \
  "$bank_mutual_spec" \
  "$bank_mutual_theorems" \
  "$bank_mutual_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty bank mutual-exclusion Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem increase_branch_can_spend_withdrawal' \
  'cabolCurrentRedeemerConstrTagIs (0) ctx ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 1 (cabolData_owner_pkh_of_account_datum ctx) ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 0 (cabolData_account_balance_after_of_account_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 1 (cabolData_owner_pkh_of_account_datum ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashAssetTotalQuantity cabolScriptHash_bank_script ("") ("") ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_bank_lovelace_after_of_account_redeemer ctx) ->' \
  'cabolIntegerEquals (cabolOutputsAtAddressLovelaceAtLeastCount (cabolData_attacker_address_of_account_redeemer ctx) (cabolInteger_withdrawn_lovelace_of_account_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'isSuccessful (applied_bank_02_mutual_exclusion_increase_branch_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$bank_mutual_theorems"; then
    echo -e "${RED}missing bank mutual-exclusion Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_mutual_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_account_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolScriptHash_bank_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolCurrentRedeemerConstrTagIs (expected : Integer) (ctx : ScriptContext) : Prop :=' \
  'def cabolData_owner_pkh_of_account_datum' \
  'def cabolData_account_balance_after_of_account_redeemer' \
  'def cabolData_attacker_address_of_account_redeemer' \
  'def cabolInteger_bank_lovelace_after_of_account_redeemer' \
  'def cabolInteger_withdrawn_lovelace_of_account_redeemer' \
  'def cabolInputsAtScriptHashDatumFieldEqualsCount' \
  'def cabolOutputsAtScriptHashDatumFieldEqualsCount' \
  'def cabolOutputsAtScriptHashAssetTotalQuantity' \
  'def cabolOutputsAtAddressLovelaceAtLeastCount'
do
  if ! grep -qF -- "$expected" "$bank_mutual_spec"; then
    echo -e "${RED}missing bank mutual-exclusion Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_mutual_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BANK-02-MUTUAL-EXCLUSION-INCREASE-BRANCH-DEFECT"' \
  '"singleCborHex": "artifacts/bank_02_mutual_exclusion_increase_branch_defect.single-cbor.hex"' \
  '"theorems": ["INCREASE-BRANCH-CAN-SPEND-WITHDRAWAL"]'
do
  if ! grep -qF -- "$expected" "$bank_mutual_manifest"; then
    echo -e "${RED}missing bank mutual-exclusion manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$bank_mutual_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster bank mutual-exclusion defect fixture generation${NC}"

bank_increase_src="test/contracts/bank_03_increase_balance_without_deposit_defect.cabol"
bank_increase_uplc="$TMPDIR/bank_03_increase_balance_without_deposit_defect.uplc"
bank_increase_project="$TMPDIR/blaster-bank-03-increase-balance"
bank_increase_spec="$bank_increase_project/CabolBlaster/Spec.lean"
bank_increase_theorems="$bank_increase_project/CabolBlaster/Theorems.lean"
bank_increase_manifest="$bank_increase_project/manifest.json"

"$CABOL" compile "$bank_increase_src" -o "$bank_increase_uplc" --blaster "$bank_increase_project" >/dev/null

for path in \
  "$bank_increase_project/lakefile.lean" \
  "$bank_increase_project/lean-toolchain" \
  "$bank_increase_project/CabolBlaster.lean" \
  "$bank_increase_project/artifacts/bank_03_increase_balance_without_deposit_defect.uplc" \
  "$bank_increase_project/artifacts/bank_03_increase_balance_without_deposit_defect.flat" \
  "$bank_increase_project/artifacts/bank_03_increase_balance_without_deposit_defect.single-cbor.hex" \
  "$bank_increase_spec" \
  "$bank_increase_theorems" \
  "$bank_increase_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty bank increase-balance Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem increase_branch_can_mint_account_balance' \
  'cabolCurrentRedeemerConstrTagIs (0) ctx ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashCount cabolScriptHash_bank_script ctx.scriptContextTxInfo.txInfoInputs) (0) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashCount cabolScriptHash_bank_script ctx.scriptContextTxInfo.txInfoOutputs) (0) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 0 (Data.I 0) ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 1 (cabolData_owner_pkh_of_account_datum ctx) ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 0 (Data.I 70000000) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 1 (cabolData_owner_pkh_of_account_datum ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'isSuccessful (applied_bank_03_increase_balance_without_deposit_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$bank_increase_theorems"; then
    echo -e "${RED}missing bank increase-balance Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_increase_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_account_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolScriptHash_bank_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolCurrentRedeemerConstrTagIs (expected : Integer) (ctx : ScriptContext) : Prop :=' \
  'def cabolData_owner_pkh_of_account_datum' \
  'def cabolInputsAtScriptHashCount' \
  'def cabolOutputsAtScriptHashCount' \
  'def cabolInputsAtScriptHashDatumFieldEqualsCount' \
  'def cabolOutputsAtScriptHashDatumFieldEqualsCount'
do
  if ! grep -qF -- "$expected" "$bank_increase_spec"; then
    echo -e "${RED}missing bank increase-balance Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_increase_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BANK-03-INCREASE-BALANCE-WITHOUT-DEPOSIT-DEFECT"' \
  '"singleCborHex": "artifacts/bank_03_increase_balance_without_deposit_defect.single-cbor.hex"' \
  '"theorems": ["INCREASE-BRANCH-CAN-MINT-ACCOUNT-BALANCE"]'
do
  if ! grep -qF -- "$expected" "$bank_increase_manifest"; then
    echo -e "${RED}missing bank increase-balance manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$bank_increase_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster bank increase-balance defect fixture generation${NC}"

bank_lifecycle_src="test/contracts/bank_04_lifecycle_forged_account_defect.cabol"
bank_lifecycle_uplc="$TMPDIR/bank_04_lifecycle_forged_account_defect.uplc"
bank_lifecycle_project="$TMPDIR/blaster-bank-04-lifecycle"
bank_lifecycle_spec="$bank_lifecycle_project/CabolBlaster/Spec.lean"
bank_lifecycle_theorems="$bank_lifecycle_project/CabolBlaster/Theorems.lean"
bank_lifecycle_manifest="$bank_lifecycle_project/manifest.json"

"$CABOL" compile "$bank_lifecycle_src" -o "$bank_lifecycle_uplc" --blaster "$bank_lifecycle_project" >/dev/null

for path in \
  "$bank_lifecycle_project/lakefile.lean" \
  "$bank_lifecycle_project/lean-toolchain" \
  "$bank_lifecycle_project/CabolBlaster.lean" \
  "$bank_lifecycle_project/artifacts/bank_04_lifecycle_forged_account_defect.uplc" \
  "$bank_lifecycle_project/artifacts/bank_04_lifecycle_forged_account_defect.flat" \
  "$bank_lifecycle_project/artifacts/bank_04_lifecycle_forged_account_defect.single-cbor.hex" \
  "$bank_lifecycle_spec" \
  "$bank_lifecycle_theorems" \
  "$bank_lifecycle_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty bank lifecycle Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem forged_account_can_drain_bank' \
  'cabolIntegerEquals (cabolReferenceInputUtxoCount cabolUtxoRef_config_utxo ctx) (1) ->' \
  'cabolTxSignedBy (cabolPubKeyHash_attacker_pkh_of_bank_redeemer ctx) ctx ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 0 (cabolData_forged_account_balance_of_bank_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 1 (cabolData_attacker_owner_data_of_bank_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashCount cabolScriptHash_bank_script ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashAssetTotalQuantity cabolScriptHash_bank_script ("") ("") ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_bank_lovelace_after_of_bank_redeemer ctx) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 0 (Data.I 0) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 1 (cabolData_attacker_owner_data_of_bank_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtAddressLovelaceAtLeastCount (cabolData_attacker_address_of_bank_redeemer ctx) (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'isSuccessful (applied_bank_04_lifecycle_forged_account_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$bank_lifecycle_theorems"; then
    echo -e "${RED}missing bank lifecycle Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_lifecycle_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolReferenceInputUtxoCount (ref : TxOutRef) (ctx : ScriptContext) : Integer :=' \
  'def cabolPubKeyHash_attacker_pkh_of_bank_redeemer' \
  'def cabolScriptHash_account_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolScriptHash_bank_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolInteger_bank_lovelace_after_of_bank_redeemer' \
  'def cabolInteger_withdrawn_lovelace_of_bank_redeemer' \
  'def cabolData_attacker_address_of_bank_redeemer' \
  'def cabolData_attacker_owner_data_of_bank_redeemer' \
  'def cabolData_forged_account_balance_of_bank_redeemer' \
  'def cabolUtxoRef_config_utxo : TxOutRef := { txOutRefId := { data := String.mk [' \
  'def cabolInputsAtScriptHashDatumFieldEqualsCount' \
  'def cabolOutputsAtScriptHashDatumFieldEqualsCount' \
  'def cabolOutputsAtScriptHashAssetTotalQuantity' \
  'def cabolOutputsAtAddressLovelaceAtLeastCount'
do
  if ! grep -qF -- "$expected" "$bank_lifecycle_spec"; then
    echo -e "${RED}missing bank lifecycle Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_lifecycle_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BANK-04-LIFECYCLE-FORGED-ACCOUNT-DEFECT"' \
  '"singleCborHex": "artifacts/bank_04_lifecycle_forged_account_defect.single-cbor.hex"' \
  '"theorems": ["FORGED-ACCOUNT-CAN-DRAIN-BANK"]'
do
  if ! grep -qF -- "$expected" "$bank_lifecycle_manifest"; then
    echo -e "${RED}missing bank lifecycle manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$bank_lifecycle_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster bank lifecycle defect fixture generation${NC}"

bank_misconfig_src="test/contracts/bank_05_misconfiguration_fake_config_defect.cabol"
bank_misconfig_uplc="$TMPDIR/bank_05_misconfiguration_fake_config_defect.uplc"
bank_misconfig_project="$TMPDIR/blaster-bank-05-misconfiguration"
bank_misconfig_spec="$bank_misconfig_project/CabolBlaster/Spec.lean"
bank_misconfig_theorems="$bank_misconfig_project/CabolBlaster/Theorems.lean"
bank_misconfig_manifest="$bank_misconfig_project/manifest.json"

"$CABOL" compile "$bank_misconfig_src" -o "$bank_misconfig_uplc" --blaster "$bank_misconfig_project" >/dev/null

for path in \
  "$bank_misconfig_project/lakefile.lean" \
  "$bank_misconfig_project/lean-toolchain" \
  "$bank_misconfig_project/CabolBlaster.lean" \
  "$bank_misconfig_project/artifacts/bank_05_misconfiguration_fake_config_defect.uplc" \
  "$bank_misconfig_project/artifacts/bank_05_misconfiguration_fake_config_defect.flat" \
  "$bank_misconfig_project/artifacts/bank_05_misconfiguration_fake_config_defect.single-cbor.hex" \
  "$bank_misconfig_spec" \
  "$bank_misconfig_theorems" \
  "$bank_misconfig_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty bank misconfiguration Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem fake_config_can_drain_bank' \
  'cabolIntegerEquals (cabolReferenceInputUtxoCount cabolUtxoRef_fake_config_utxo ctx) (1) ->' \
  'cabolTxSignedBy (cabolPubKeyHash_attacker_pkh_of_bank_redeemer ctx) ctx ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashCount cabolScriptHash_fake_account_script ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashAssetTotalQuantity cabolScriptHash_fake_account_script ("12121212121212121212121212121212121212121212121212121255") ("A") ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_fake_account_script 0 (cabolData_fake_account_balance_of_bank_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_fake_account_script 1 (cabolData_attacker_owner_data_of_bank_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashCount cabolScriptHash_bank_script ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashAssetTotalQuantity cabolScriptHash_bank_script ("") ("") ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_bank_lovelace_after_of_bank_redeemer ctx) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_fake_account_script 0 (Data.I 0) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_fake_account_script 1 (cabolData_attacker_owner_data_of_bank_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtAddressLovelaceAtLeastCount (cabolData_attacker_address_of_bank_redeemer ctx) (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'isSuccessful (applied_bank_05_misconfiguration_fake_config_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$bank_misconfig_theorems"; then
    echo -e "${RED}missing bank misconfiguration Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_misconfig_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_bank_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolScriptHash_fake_account_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolUtxoRef_fake_config_utxo : TxOutRef := { txOutRefId := { data := String.mk [' \
  'def cabolReferenceInputUtxoCount (ref : TxOutRef) (ctx : ScriptContext) : Integer :=' \
  'def cabolInputsAtScriptHashAssetTotalQuantity' \
  'def cabolInputsAtScriptHashDatumFieldEqualsCount' \
  'def cabolOutputsAtScriptHashDatumFieldEqualsCount' \
  'def cabolOutputsAtScriptHashAssetTotalQuantity' \
  'def cabolOutputsAtAddressLovelaceAtLeastCount' \
  'def cabolPubKeyHash_attacker_pkh_of_bank_redeemer' \
  'def cabolData_attacker_address_of_bank_redeemer' \
  'def cabolData_attacker_owner_data_of_bank_redeemer' \
  'def cabolData_fake_account_balance_of_bank_redeemer' \
  'def cabolInteger_bank_lovelace_after_of_bank_redeemer' \
  'def cabolInteger_withdrawn_lovelace_of_bank_redeemer'
do
  if ! grep -qF -- "$expected" "$bank_misconfig_spec"; then
    echo -e "${RED}missing bank misconfiguration Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_misconfig_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BANK-05-MISCONFIGURATION-FAKE-CONFIG-DEFECT"' \
  '"singleCborHex": "artifacts/bank_05_misconfiguration_fake_config_defect.single-cbor.hex"' \
  '"theorems": ["FAKE-CONFIG-CAN-DRAIN-BANK"]'
do
  if ! grep -qF -- "$expected" "$bank_misconfig_manifest"; then
    echo -e "${RED}missing bank misconfiguration manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$bank_misconfig_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster bank misconfiguration defect fixture generation${NC}"

bank_free_mint_src="test/contracts/bank_06_free_mint_extra_account_token_defect.cabol"
bank_free_mint_uplc="$TMPDIR/bank_06_free_mint_extra_account_token_defect.uplc"
bank_free_mint_project="$TMPDIR/blaster-bank-06-free-mint"
bank_free_mint_spec="$bank_free_mint_project/CabolBlaster/Spec.lean"
bank_free_mint_prepared="$bank_free_mint_project/CabolBlaster/Prepared.lean"
bank_free_mint_theorems="$bank_free_mint_project/CabolBlaster/Theorems.lean"
bank_free_mint_manifest="$bank_free_mint_project/manifest.json"

"$CABOL" compile "$bank_free_mint_src" -o "$bank_free_mint_uplc" --blaster "$bank_free_mint_project" >/dev/null

for path in \
  "$bank_free_mint_project/lakefile.lean" \
  "$bank_free_mint_project/lean-toolchain" \
  "$bank_free_mint_project/CabolBlaster.lean" \
  "$bank_free_mint_project/artifacts/bank_06_free_mint_extra_account_token_defect.uplc" \
  "$bank_free_mint_project/artifacts/bank_06_free_mint_extra_account_token_defect.flat" \
  "$bank_free_mint_project/artifacts/bank_06_free_mint_extra_account_token_defect.single-cbor.hex" \
  "$bank_free_mint_spec" \
  "$bank_free_mint_prepared" \
  "$bank_free_mint_theorems" \
  "$bank_free_mint_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty bank free-mint Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem bank_input_can_mint_extra_account_token' \
  'cabolIntegerEquals (cabolReferenceInputUtxoCount cabolUtxoRef_config_utxo ctx) (1) ->' \
  '(match ctx.scriptContextTxInfo.txInfoInputs with | [] => False | inputData1 :: _ => (true = hasScriptAddress cabolScriptHash_bank_script inputData1.txInInfoResolved)) ->' \
  'cabolIntegerEquals (cabolMintCurrentPolicyAssetTotalQuantity ("A") ctx) (2) ->' \
  'isSuccessful (applied_bank_06_free_mint_extra_account_token_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$bank_free_mint_theorems"; then
    echo -e "${RED}missing bank free-mint Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_free_mint_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_bank_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolUtxoRef_config_utxo : TxOutRef := { txOutRefId := { data := String.mk [' \
  'def cabolReferenceInputUtxoCount (ref : TxOutRef) (ctx : ScriptContext) : Integer :=' \
  'def cabolInputsAtScriptHashCount' \
  'def cabolInputsAtScriptHashCountBounded : Nat -> ScriptHash -> List TxInInfo -> Integer' \
  'def cabolMintCurrentPolicyAssetTotalQuantity (name : TokenName) (ctx : ScriptContext) : Integer :=' \
  'cabolAssetQuantityInValue cs name ctx.scriptContextTxInfo.txInfoMint'
do
  if ! grep -qF -- "$expected" "$bank_free_mint_spec"; then
    echo -e "${RED}missing bank free-mint Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_free_mint_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BANK-06-FREE-MINT-EXTRA-ACCOUNT-TOKEN-DEFECT"' \
  '"singleCborHex": "artifacts/bank_06_free_mint_extra_account_token_defect.single-cbor.hex"' \
  '"theorems": ["BANK-INPUT-CAN-MINT-EXTRA-ACCOUNT-TOKEN"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"'
do
  if ! grep -qF -- "$expected" "$bank_free_mint_manifest"; then
    echo -e "${RED}missing bank free-mint manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$bank_free_mint_manifest" >&2
    exit 1
  fi
done

for expected in \
  '#prep_uplc applied_bank_06_free_mint_extra_account_token_defect bank_06_free_mint_extra_account_token_defectObligationValidator' \
  'def cabolBlasterPrepFuel : Nat := 10000'
do
  if ! grep -qF -- "$expected" "$bank_free_mint_prepared"; then
    echo -e "${RED}missing bank free-mint Prepared.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_free_mint_prepared" >&2
    exit 1
  fi
done

for unexpected in \
  'recursive list walker' \
  'recursive UPLC'
do
  if grep -qF -- "$unexpected" "$bank_free_mint_prepared"; then
    echo -e "${RED}unexpected bank free-mint Prepared.lean text:${NC} $unexpected" >&2
    sed 's/^/  /' "$bank_free_mint_prepared" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster bank free-mint defect fixture generation${NC}"

bank_token_escape_src="test/contracts/bank_07_no_mint_no_problem_token_escape_defect.cabol"
bank_token_escape_uplc="$TMPDIR/bank_07_no_mint_no_problem_token_escape_defect.uplc"
bank_token_escape_project="$TMPDIR/blaster-bank-07-token-escape"
bank_token_escape_spec="$bank_token_escape_project/CabolBlaster/Spec.lean"
bank_token_escape_theorems="$bank_token_escape_project/CabolBlaster/Theorems.lean"
bank_token_escape_manifest="$bank_token_escape_project/manifest.json"

"$CABOL" compile "$bank_token_escape_src" -o "$bank_token_escape_uplc" --blaster "$bank_token_escape_project" >/dev/null

for path in \
  "$bank_token_escape_project/lakefile.lean" \
  "$bank_token_escape_project/lean-toolchain" \
  "$bank_token_escape_project/CabolBlaster.lean" \
  "$bank_token_escape_project/artifacts/bank_07_no_mint_no_problem_token_escape_defect.uplc" \
  "$bank_token_escape_project/artifacts/bank_07_no_mint_no_problem_token_escape_defect.flat" \
  "$bank_token_escape_project/artifacts/bank_07_no_mint_no_problem_token_escape_defect.single-cbor.hex" \
  "$bank_token_escape_spec" \
  "$bank_token_escape_theorems" \
  "$bank_token_escape_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty bank token-escape Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem account_token_can_leave_continuing_account' \
  'cabolIntegerEquals (cabolReferenceInputUtxoCount cabolUtxoRef_config_utxo ctx) (1) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashAssetTotalQuantity cabolScriptHash_account_script ("57575757575757575757575757575757575757575757575757575757") ("A") ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashAssetTotalQuantity cabolScriptHash_account_script ("57575757575757575757575757575757575757575757575757575757") ("A") ctx.scriptContextTxInfo.txInfoOutputs) (0) ->' \
  'cabolIntegerEquals (cabolOutputsAtAddressAssetTotalQuantity (cabolData_attacker_address_of_bank_redeemer ctx) ("57575757575757575757575757575757575757575757575757575757") ("A") ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolMintAssetTotalQuantity ("57575757575757575757575757575757575757575757575757575757") ("A") ctx) (0) ->' \
  'isSuccessful (applied_bank_07_no_mint_no_problem_token_escape_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$bank_token_escape_theorems"; then
    echo -e "${RED}missing bank token-escape Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_token_escape_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_account_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolScriptHash_bank_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolUtxoRef_config_utxo : TxOutRef := { txOutRefId := { data := String.mk [' \
  'def cabolData_account_balance_before_of_bank_redeemer' \
  'def cabolData_account_balance_after_of_bank_redeemer' \
  'def cabolData_account_owner_data_of_bank_redeemer' \
  'def cabolData_attacker_address_of_bank_redeemer' \
  'def cabolInputsAtScriptHashAssetTotalQuantity' \
  'def cabolOutputsAtScriptHashAssetTotalQuantity' \
  'def cabolOutputsAtAddressAssetTotalQuantity' \
  'def cabolMintAssetTotalQuantity (cs : CurrencySymbol) (name : TokenName) (ctx : ScriptContext) : Integer :='
do
  if ! grep -qF -- "$expected" "$bank_token_escape_spec"; then
    echo -e "${RED}missing bank token-escape Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_token_escape_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BANK-07-NO-MINT-NO-PROBLEM-TOKEN-ESCAPE-DEFECT"' \
  '"singleCborHex": "artifacts/bank_07_no_mint_no_problem_token_escape_defect.single-cbor.hex"' \
  '"theorems": ["ACCOUNT-TOKEN-CAN-LEAVE-CONTINUING-ACCOUNT"]'
do
  if ! grep -qF -- "$expected" "$bank_token_escape_manifest"; then
    echo -e "${RED}missing bank token-escape manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$bank_token_escape_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster bank token-escape defect fixture generation${NC}"

bank_self_collision_src="test/contracts/bank_08_self_collision_token_escape_defect.cabol"
bank_self_collision_uplc="$TMPDIR/bank_08_self_collision_token_escape_defect.uplc"
bank_self_collision_project="$TMPDIR/blaster-bank-08-self-collision"
bank_self_collision_spec="$bank_self_collision_project/CabolBlaster/Spec.lean"
bank_self_collision_theorems="$bank_self_collision_project/CabolBlaster/Theorems.lean"
bank_self_collision_manifest="$bank_self_collision_project/manifest.json"

"$CABOL" compile "$bank_self_collision_src" -o "$bank_self_collision_uplc" --blaster "$bank_self_collision_project" >/dev/null

for path in \
  "$bank_self_collision_project/lakefile.lean" \
  "$bank_self_collision_project/lean-toolchain" \
  "$bank_self_collision_project/CabolBlaster.lean" \
  "$bank_self_collision_project/artifacts/bank_08_self_collision_token_escape_defect.uplc" \
  "$bank_self_collision_project/artifacts/bank_08_self_collision_token_escape_defect.flat" \
  "$bank_self_collision_project/artifacts/bank_08_self_collision_token_escape_defect.single-cbor.hex" \
  "$bank_self_collision_spec" \
  "$bank_self_collision_theorems" \
  "$bank_self_collision_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty bank self-collision Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem self_collision_can_escape_account_token' \
  'cabolIntegerEquals (cabolReferenceInputUtxoCount cabolUtxoRef_config_utxo ctx) (1) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashCount cabolScriptHash_account_script ctx.scriptContextTxInfo.txInfoInputs) (2) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashAssetTotalQuantity cabolScriptHash_account_script ("58585858585858585858585858585858585858585858585858585858") ("A") ctx.scriptContextTxInfo.txInfoInputs) (2) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashAssetTotalQuantity cabolScriptHash_account_script ("58585858585858585858585858585858585858585858585858585858") ("A") ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtAddressAssetTotalQuantity (cabolData_attacker_address_of_bank_redeemer ctx) ("58585858585858585858585858585858585858585858585858585858") ("A") ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolMintAssetTotalQuantity ("58585858585858585858585858585858585858585858585858585858") ("A") ctx) (0) ->' \
  'isSuccessful (applied_bank_08_self_collision_token_escape_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$bank_self_collision_theorems"; then
    echo -e "${RED}missing bank self-collision Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_self_collision_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_account_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolScriptHash_bank_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolUtxoRef_config_utxo : TxOutRef := { txOutRefId := { data := String.mk [' \
  'def cabolData_account_balance_before_of_bank_redeemer' \
  'def cabolData_account_balance_after_of_bank_redeemer' \
  'def cabolData_account_owner_data_of_bank_redeemer' \
  'def cabolData_attacker_address_of_bank_redeemer' \
  'def cabolInputsAtScriptHashAssetTotalQuantity' \
  'def cabolOutputsAtScriptHashAssetTotalQuantity' \
  'def cabolOutputsAtAddressAssetTotalQuantity' \
  'def cabolMintAssetTotalQuantity (cs : CurrencySymbol) (name : TokenName) (ctx : ScriptContext) : Integer :='
do
  if ! grep -qF -- "$expected" "$bank_self_collision_spec"; then
    echo -e "${RED}missing bank self-collision Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_self_collision_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BANK-08-SELF-COLLISION-TOKEN-ESCAPE-DEFECT"' \
  '"singleCborHex": "artifacts/bank_08_self_collision_token_escape_defect.single-cbor.hex"' \
  '"theorems": ["SELF-COLLISION-CAN-ESCAPE-ACCOUNT-TOKEN"]'
do
  if ! grep -qF -- "$expected" "$bank_self_collision_manifest"; then
    echo -e "${RED}missing bank self-collision manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$bank_self_collision_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster bank self-collision defect fixture generation${NC}"

bank_twin_src="test/contracts/bank_09_twin_bank_double_satisfaction_defect.cabol"
bank_twin_uplc="$TMPDIR/bank_09_twin_bank_double_satisfaction_defect.uplc"
bank_twin_project="$TMPDIR/blaster-bank-09-twin-bank"
bank_twin_spec="$bank_twin_project/CabolBlaster/Spec.lean"
bank_twin_theorems="$bank_twin_project/CabolBlaster/Theorems.lean"
bank_twin_manifest="$bank_twin_project/manifest.json"

"$CABOL" compile "$bank_twin_src" -o "$bank_twin_uplc" --blaster "$bank_twin_project" >/dev/null

for path in \
  "$bank_twin_project/lakefile.lean" \
  "$bank_twin_project/lean-toolchain" \
  "$bank_twin_project/CabolBlaster.lean" \
  "$bank_twin_project/artifacts/bank_09_twin_bank_double_satisfaction_defect.uplc" \
  "$bank_twin_project/artifacts/bank_09_twin_bank_double_satisfaction_defect.flat" \
  "$bank_twin_project/artifacts/bank_09_twin_bank_double_satisfaction_defect.single-cbor.hex" \
  "$bank_twin_spec" \
  "$bank_twin_theorems" \
  "$bank_twin_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty bank twin-bank Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem twin_bank_can_double_satisfy_withdrawal' \
  'cabolCurrentSpendingUtxoIs cabolUtxoRef_primary_bank_utxo ctx ->' \
  'cabolIntegerEquals (cabolReferenceInputUtxoCount cabolUtxoRef_config_utxo ctx) (1) ->' \
  'cabolIntegerEquals (cabolConsumedUtxoCount cabolUtxoRef_primary_bank_utxo ctx) (1) ->' \
  'cabolIntegerEquals (cabolConsumedUtxoCount cabolUtxoRef_twin_bank_utxo ctx) (1) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashCount cabolScriptHash_bank_script ctx.scriptContextTxInfo.txInfoInputs) (2) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashCount cabolScriptHash_bank_script ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashCount cabolScriptHash_account_script ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashCount cabolScriptHash_account_script ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtAddressLovelaceAtLeastCount (cabolData_attacker_address_of_bank_redeemer ctx) (cabolInteger_withdrawn_lovelace_of_bank_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolMintAssetTotalQuantity ("59595959595959595959595959595959595959595959595959595959") ("A") ctx) (0) ->' \
  'isSuccessful (applied_bank_09_twin_bank_double_satisfaction_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$bank_twin_theorems"; then
    echo -e "${RED}missing bank twin-bank Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_twin_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_account_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolScriptHash_bank_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolUtxoRef_config_utxo : TxOutRef := { txOutRefId := { data := String.mk [' \
  'def cabolUtxoRef_primary_bank_utxo : TxOutRef := { txOutRefId := { data := String.mk [' \
  'def cabolUtxoRef_twin_bank_utxo : TxOutRef := { txOutRefId := { data := String.mk [' \
  'def cabolData_account_balance_before_of_bank_redeemer' \
  'def cabolData_account_balance_after_of_bank_redeemer' \
  'def cabolData_account_owner_data_of_bank_redeemer' \
  'def cabolData_attacker_address_of_bank_redeemer' \
  'def cabolInteger_withdrawn_lovelace_of_bank_redeemer' \
  'def cabolOutputsAtAddressLovelaceAtLeastCount' \
  'def cabolCurrentSpendingUtxoIs (expected : TxOutRef) (ctx : ScriptContext) : Prop :=' \
  'def cabolMintAssetTotalQuantity (cs : CurrencySymbol) (name : TokenName) (ctx : ScriptContext) : Integer :='
do
  if ! grep -qF -- "$expected" "$bank_twin_spec"; then
    echo -e "${RED}missing bank twin-bank Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_twin_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BANK-09-TWIN-BANK-DOUBLE-SATISFACTION-DEFECT"' \
  '"singleCborHex": "artifacts/bank_09_twin_bank_double_satisfaction_defect.single-cbor.hex"' \
  '"theorems": ["TWIN-BANK-CAN-DOUBLE-SATISFY-WITHDRAWAL"]'
do
  if ! grep -qF -- "$expected" "$bank_twin_manifest"; then
    echo -e "${RED}missing bank twin-bank manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$bank_twin_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster bank twin-bank defect fixture generation${NC}"

bank_transfer_src="test/contracts/bank_10_transfer_negative_second_output_defect.cabol"
bank_transfer_uplc="$TMPDIR/bank_10_transfer_negative_second_output_defect.uplc"
bank_transfer_project="$TMPDIR/blaster-bank-10-transfer"
bank_transfer_spec="$bank_transfer_project/CabolBlaster/Spec.lean"
bank_transfer_theorems="$bank_transfer_project/CabolBlaster/Theorems.lean"
bank_transfer_manifest="$bank_transfer_project/manifest.json"

"$CABOL" compile "$bank_transfer_src" -o "$bank_transfer_uplc" --blaster "$bank_transfer_project" >/dev/null

for path in \
  "$bank_transfer_project/lakefile.lean" \
  "$bank_transfer_project/lean-toolchain" \
  "$bank_transfer_project/CabolBlaster.lean" \
  "$bank_transfer_project/artifacts/bank_10_transfer_negative_second_output_defect.uplc" \
  "$bank_transfer_project/artifacts/bank_10_transfer_negative_second_output_defect.flat" \
  "$bank_transfer_project/artifacts/bank_10_transfer_negative_second_output_defect.single-cbor.hex" \
  "$bank_transfer_spec" \
  "$bank_transfer_theorems" \
  "$bank_transfer_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty bank transfer Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem transfer_can_create_negative_second_account' \
  'cabolIntegerEquals (cabolReferenceInputUtxoCount cabolUtxoRef_config_utxo ctx) (1) ->' \
  'cabolTxSignedBy (cabolPubKeyHash_attacker_pkh_of_bank_redeemer ctx) ctx ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashCount cabolScriptHash_bank_script ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashCount cabolScriptHash_bank_script ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashCount cabolScriptHash_account_script ctx.scriptContextTxInfo.txInfoInputs) (2) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashCount cabolScriptHash_account_script ctx.scriptContextTxInfo.txInfoOutputs) (2) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 0 (cabolData_inflated_balance_of_bank_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 0 (cabolData_negative_balance_of_bank_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolMintAssetTotalQuantity ("60606060606060606060606060606060606060606060606060606060") ("A") ctx) (0) ->' \
  'isSuccessful (applied_bank_10_transfer_negative_second_output_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$bank_transfer_theorems"; then
    echo -e "${RED}missing bank transfer Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_transfer_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_account_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolScriptHash_bank_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolUtxoRef_config_utxo : TxOutRef := { txOutRefId := { data := String.mk [' \
  'def cabolPubKeyHash_attacker_pkh_of_bank_redeemer' \
  'def cabolInteger_bank_lovelace_of_bank_redeemer' \
  'def cabolData_attacker_owner_data_of_bank_redeemer' \
  'def cabolData_inflated_balance_of_bank_redeemer' \
  'def cabolData_negative_balance_of_bank_redeemer' \
  'def cabolData_second_owner_data_of_bank_redeemer' \
  'def cabolOutputsAtScriptHashDatumFieldEqualsCount' \
  'def cabolOutputsAtScriptHashAssetTotalQuantity' \
  'def cabolInputsAtScriptHashAssetTotalQuantity' \
  'def cabolMintAssetTotalQuantity (cs : CurrencySymbol) (name : TokenName) (ctx : ScriptContext) : Integer :='
do
  if ! grep -qF -- "$expected" "$bank_transfer_spec"; then
    echo -e "${RED}missing bank transfer Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_transfer_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BANK-10-TRANSFER-NEGATIVE-SECOND-OUTPUT-DEFECT"' \
  '"singleCborHex": "artifacts/bank_10_transfer_negative_second_output_defect.single-cbor.hex"' \
  '"theorems": ["TRANSFER-CAN-CREATE-NEGATIVE-SECOND-ACCOUNT"]'
do
  if ! grep -qF -- "$expected" "$bank_transfer_manifest"; then
    echo -e "${RED}missing bank transfer manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$bank_transfer_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster bank transfer defect fixture generation${NC}"

bank_cheques_src="test/contracts/bank_11_cheques_unbound_key_defect.cabol"
bank_cheques_uplc="$TMPDIR/bank_11_cheques_unbound_key_defect.uplc"
bank_cheques_project="$TMPDIR/blaster-bank-11-cheques"
bank_cheques_spec="$bank_cheques_project/CabolBlaster/Spec.lean"
bank_cheques_theorems="$bank_cheques_project/CabolBlaster/Theorems.lean"
bank_cheques_manifest="$bank_cheques_project/manifest.json"

"$CABOL" compile "$bank_cheques_src" -o "$bank_cheques_uplc" --blaster "$bank_cheques_project" >/dev/null

for path in \
  "$bank_cheques_project/lakefile.lean" \
  "$bank_cheques_project/lean-toolchain" \
  "$bank_cheques_project/CabolBlaster.lean" \
  "$bank_cheques_project/artifacts/bank_11_cheques_unbound_key_defect.uplc" \
  "$bank_cheques_project/artifacts/bank_11_cheques_unbound_key_defect.flat" \
  "$bank_cheques_project/artifacts/bank_11_cheques_unbound_key_defect.single-cbor.hex" \
  "$bank_cheques_spec" \
  "$bank_cheques_theorems" \
  "$bank_cheques_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty bank cheques Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem attacker_cheque_key_can_spend_victim_account' \
  'cabolCurrentRedeemerConstrTagIs (2) ctx ->' \
  'cabolCurrentRedeemerDataFieldEquals 0 (cabolData_cheque_amount_of_account_redeemer ctx) ctx ->' \
  'cabolCurrentRedeemerDataFieldEquals 1 (cabolData_attacker_key_data_of_account_redeemer ctx) ctx ->' \
  'cabolIntegerEquals (cabolReferenceInputUtxoCount cabolUtxoRef_config_utxo ctx) (1) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashCount cabolScriptHash_bank_script ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashCount cabolScriptHash_account_script ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 1 (cabolData_victim_owner_data_of_account_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 0 (cabolData_account_balance_after_of_account_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtAddressLovelaceAtLeastCount (cabolData_attacker_address_of_account_redeemer ctx) (cabolInteger_cheque_amount_of_account_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'isSuccessful (applied_bank_11_cheques_unbound_key_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$bank_cheques_theorems"; then
    echo -e "${RED}missing bank cheques Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_cheques_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_account_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolScriptHash_bank_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolUtxoRef_config_utxo : TxOutRef := { txOutRefId := { data := String.mk [' \
  'def cabolCurrentRedeemerDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'def cabolData_attacker_key_data_of_account_redeemer' \
  'def cabolData_cheque_amount_of_account_redeemer' \
  'def cabolData_victim_owner_data_of_account_redeemer' \
  'def cabolInteger_cheque_amount_of_account_redeemer' \
  'def cabolInteger_bank_lovelace_after_of_account_redeemer' \
  'def cabolOutputsAtAddressLovelaceAtLeastCount'
do
  if ! grep -qF -- "$expected" "$bank_cheques_spec"; then
    echo -e "${RED}missing bank cheques Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_cheques_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BANK-11-CHEQUES-UNBOUND-KEY-DEFECT"' \
  '"singleCborHex": "artifacts/bank_11_cheques_unbound_key_defect.single-cbor.hex"' \
  '"theorems": ["ATTACKER-CHEQUE-KEY-CAN-SPEND-VICTIM-ACCOUNT"]'
do
  if ! grep -qF -- "$expected" "$bank_cheques_manifest"; then
    echo -e "${RED}missing bank cheques manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$bank_cheques_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster bank cheques defect fixture generation${NC}"

bank_replay_src="test/contracts/bank_12_free_pass_replay_defect.cabol"
bank_replay_uplc="$TMPDIR/bank_12_free_pass_replay_defect.uplc"
bank_replay_project="$TMPDIR/blaster-bank-12-replay"
bank_replay_spec="$bank_replay_project/CabolBlaster/Spec.lean"
bank_replay_theorems="$bank_replay_project/CabolBlaster/Theorems.lean"
bank_replay_manifest="$bank_replay_project/manifest.json"

"$CABOL" compile "$bank_replay_src" -o "$bank_replay_uplc" --blaster "$bank_replay_project" >/dev/null

for path in \
  "$bank_replay_project/lakefile.lean" \
  "$bank_replay_project/lean-toolchain" \
  "$bank_replay_project/CabolBlaster.lean" \
  "$bank_replay_project/artifacts/bank_12_free_pass_replay_defect.uplc" \
  "$bank_replay_project/artifacts/bank_12_free_pass_replay_defect.flat" \
  "$bank_replay_project/artifacts/bank_12_free_pass_replay_defect.single-cbor.hex" \
  "$bank_replay_spec" \
  "$bank_replay_theorems" \
  "$bank_replay_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty bank replay Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem replayed_cheque_can_withdraw_again' \
  'cabolCurrentRedeemerConstrTagIs (2) ctx ->' \
  'cabolCurrentRedeemerDataFieldEquals 0 (cabolData_cheque_amount_of_account_redeemer ctx) ctx ->' \
  'cabolCurrentRedeemerDataFieldEquals 1 (cabolData_cheque_key_of_account_redeemer ctx) ctx ->' \
  'cabolIntegerEquals (cabolReferenceInputUtxoCount cabolUtxoRef_config_utxo ctx) (1) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashCount cabolScriptHash_bank_script ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashCount cabolScriptHash_account_script ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 1 (cabolData_owner_data_of_account_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 0 (cabolData_account_balance_after_of_account_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtAddressLovelaceAtLeastCount (cabolData_attacker_address_of_account_redeemer ctx) (cabolInteger_cheque_amount_of_account_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'isSuccessful (applied_bank_12_free_pass_replay_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$bank_replay_theorems"; then
    echo -e "${RED}missing bank replay Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_replay_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_account_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolScriptHash_bank_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolUtxoRef_config_utxo : TxOutRef := { txOutRefId := { data := String.mk [' \
  'def cabolCurrentRedeemerDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'def cabolData_cheque_amount_of_account_redeemer' \
  'def cabolData_cheque_key_of_account_redeemer' \
  'def cabolData_owner_data_of_account_redeemer' \
  'def cabolInteger_cheque_amount_of_account_redeemer' \
  'def cabolInteger_bank_lovelace_after_of_account_redeemer' \
  'def cabolOutputsAtAddressLovelaceAtLeastCount'
do
  if ! grep -qF -- "$expected" "$bank_replay_spec"; then
    echo -e "${RED}missing bank replay Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_replay_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BANK-12-FREE-PASS-REPLAY-DEFECT"' \
  '"singleCborHex": "artifacts/bank_12_free_pass_replay_defect.single-cbor.hex"' \
  '"theorems": ["REPLAYED-CHEQUE-CAN-WITHDRAW-AGAIN"]'
do
  if ! grep -qF -- "$expected" "$bank_replay_manifest"; then
    echo -e "${RED}missing bank replay manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$bank_replay_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster bank replay defect fixture generation${NC}"

bank_cheque_id_src="test/contracts/bank_13_almost_there_cheque_id_defect.cabol"
bank_cheque_id_uplc="$TMPDIR/bank_13_almost_there_cheque_id_defect.uplc"
bank_cheque_id_project="$TMPDIR/blaster-bank-13-cheque-id"
bank_cheque_id_spec="$bank_cheque_id_project/CabolBlaster/Spec.lean"
bank_cheque_id_theorems="$bank_cheque_id_project/CabolBlaster/Theorems.lean"
bank_cheque_id_manifest="$bank_cheque_id_project/manifest.json"

"$CABOL" compile "$bank_cheque_id_src" -o "$bank_cheque_id_uplc" --blaster "$bank_cheque_id_project" >/dev/null

for path in \
  "$bank_cheque_id_project/lakefile.lean" \
  "$bank_cheque_id_project/lean-toolchain" \
  "$bank_cheque_id_project/CabolBlaster.lean" \
  "$bank_cheque_id_project/artifacts/bank_13_almost_there_cheque_id_defect.uplc" \
  "$bank_cheque_id_project/artifacts/bank_13_almost_there_cheque_id_defect.flat" \
  "$bank_cheque_id_project/artifacts/bank_13_almost_there_cheque_id_defect.single-cbor.hex" \
  "$bank_cheque_id_spec" \
  "$bank_cheque_id_theorems" \
  "$bank_cheque_id_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty bank cheque-id Blaster artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem amount_signature_can_use_different_cheque_id' \
  'cabolCurrentRedeemerConstrTagIs (2) ctx ->' \
  'cabolCurrentRedeemerDataFieldEquals 0 (cabolData_redeemed_cheque_id_of_account_redeemer ctx) ctx ->' \
  'cabolCurrentRedeemerDataFieldEquals 1 (cabolData_cheque_amount_of_account_redeemer ctx) ctx ->' \
  'cabolCurrentRedeemerDataFieldEquals 2 (cabolData_cheque_key_of_account_redeemer ctx) ctx ->' \
  'cabolIntegerEquals (cabolReferenceInputUtxoCount cabolUtxoRef_config_utxo ctx) (1) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashCount cabolScriptHash_bank_script ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 2 (cabolData_valid_cheque_ids_before_of_account_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_account_script 2 (cabolData_valid_cheque_ids_after_of_account_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'cabolIntegerEquals (cabolOutputsAtAddressLovelaceAtLeastCount (cabolData_attacker_address_of_account_redeemer ctx) (cabolInteger_cheque_amount_of_account_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1) ->' \
  'isSuccessful (applied_bank_13_almost_there_cheque_id_defect.prop ctx) := by'
do
  if ! grep -qF -- "$expected" "$bank_cheque_id_theorems"; then
    echo -e "${RED}missing bank cheque-id Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_cheque_id_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_account_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolScriptHash_bank_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolUtxoRef_config_utxo : TxOutRef := { txOutRefId := { data := String.mk [' \
  'def cabolCurrentRedeemerDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'def cabolData_redeemed_cheque_id_of_account_redeemer' \
  'def cabolData_cheque_amount_of_account_redeemer' \
  'def cabolData_cheque_key_of_account_redeemer' \
  'def cabolData_valid_cheque_ids_before_of_account_redeemer' \
  'def cabolData_valid_cheque_ids_after_of_account_redeemer' \
  'def cabolOutputsAtAddressLovelaceAtLeastCount'
do
  if ! grep -qF -- "$expected" "$bank_cheque_id_spec"; then
    echo -e "${RED}missing bank cheque-id Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$bank_cheque_id_spec" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BANK-13-ALMOST-THERE-CHEQUE-ID-DEFECT"' \
  '"singleCborHex": "artifacts/bank_13_almost_there_cheque_id_defect.single-cbor.hex"' \
  '"theorems": ["AMOUNT-SIGNATURE-CAN-USE-DIFFERENT-CHEQUE-ID"]'
do
  if ! grep -qF -- "$expected" "$bank_cheque_id_manifest"; then
    echo -e "${RED}missing bank cheque-id manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$bank_cheque_id_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster bank cheque-id defect fixture generation${NC}"

redeemer_src="test/contracts/blaster_redeemer_theorem_test.cabol"
redeemer_uplc="$TMPDIR/blaster_redeemer_theorem_test.uplc"
redeemer_project="$TMPDIR/blaster-redeemer"
redeemer_spec="$redeemer_project/CabolBlaster/Spec.lean"

"$CABOL" compile "$redeemer_src" -o "$redeemer_uplc" --blaster "$redeemer_project" >/dev/null

for path in \
  "$redeemer_project/lakefile.lean" \
  "$redeemer_project/lean-toolchain" \
  "$redeemer_project/CabolBlaster.lean" \
  "$redeemer_project/artifacts/blaster_redeemer_theorem_test.uplc" \
  "$redeemer_project/artifacts/blaster_redeemer_theorem_test.flat" \
  "$redeemer_project/artifacts/blaster_redeemer_theorem_test.single-cbor.hex" \
  "$redeemer_spec" \
  "$redeemer_project/CabolBlaster/Theorems.lean" \
  "$redeemer_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster redeemer artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolRedeemerPathField' \
  'cabolDataPathField path ctx.scriptContextRedeemer' \
  'def cabolPubKeyHash_beneficiary_pkh_of_claim_datum' \
  'match cabolDatumBytesPathField [0] ctx with' \
  'def cabolInteger_claim_after_timestamp_of_claim_of_claim_redeemer' \
  'match cabolRedeemerIntegerPathField [0, 0] ctx with'
do
  if ! grep -qF -- "$expected" "$redeemer_spec"; then
    echo -e "${RED}missing redeemer Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_spec" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster redeemer theorem fixture generation${NC}"

redeemer_tag_src="test/contracts/blaster_current_redeemer_tag_theorem_test.cabol"
redeemer_tag_uplc="$TMPDIR/blaster_current_redeemer_tag_theorem_test.uplc"
redeemer_tag_project="$TMPDIR/blaster-current-redeemer-tag"
redeemer_tag_spec="$redeemer_tag_project/CabolBlaster/Spec.lean"
redeemer_tag_theorems="$redeemer_tag_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$redeemer_tag_src" -o "$redeemer_tag_uplc" --blaster "$redeemer_tag_project" >/dev/null

for path in \
  "$redeemer_tag_project/lakefile.lean" \
  "$redeemer_tag_project/lean-toolchain" \
  "$redeemer_tag_project/CabolBlaster.lean" \
  "$redeemer_tag_project/artifacts/blaster_current_redeemer_tag_theorem_test.uplc" \
  "$redeemer_tag_project/artifacts/blaster_current_redeemer_tag_theorem_test.flat" \
  "$redeemer_tag_project/artifacts/blaster_current_redeemer_tag_theorem_test.single-cbor.hex" \
  "$redeemer_tag_spec" \
  "$redeemer_tag_theorems" \
  "$redeemer_tag_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster current-redeemer-tag artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_redeemer_tag_of_spend_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolCurrentRedeemerConstrTagIs (expected : Integer) (ctx : ScriptContext) : Prop :=' \
  'cabolDataConstrTagIs expected ctx.scriptContextRedeemer'
do
  if ! grep -qF -- "$expected" "$redeemer_tag_spec"; then
    echo -e "${RED}missing current-redeemer-tag Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_tag_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_uses_current_redeemer_tag' \
  'cabolCurrentRedeemerConstrTagIs (cabolInteger_expected_redeemer_tag_of_spend_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$redeemer_tag_theorems"; then
    echo -e "${RED}missing current-redeemer-tag Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_tag_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster current-redeemer-tag theorem fixture generation${NC}"

redeemer_data_src="test/contracts/blaster_current_redeemer_data_field_theorem_test.cabol"
redeemer_data_uplc="$TMPDIR/blaster_current_redeemer_data_field_theorem_test.uplc"
redeemer_data_project="$TMPDIR/blaster-current-redeemer-data-field"
redeemer_data_spec="$redeemer_data_project/CabolBlaster/Spec.lean"
redeemer_data_theorems="$redeemer_data_project/CabolBlaster/Theorems.lean"
redeemer_data_manifest="$redeemer_data_project/manifest.json"

"$CABOL" compile "$redeemer_data_src" -o "$redeemer_data_uplc" --blaster "$redeemer_data_project" >/dev/null

for path in \
  "$redeemer_data_project/lakefile.lean" \
  "$redeemer_data_project/lean-toolchain" \
  "$redeemer_data_project/CabolBlaster.lean" \
  "$redeemer_data_project/artifacts/blaster_current_redeemer_data_field_theorem_test.uplc" \
  "$redeemer_data_project/artifacts/blaster_current_redeemer_data_field_theorem_test.flat" \
  "$redeemer_data_project/artifacts/blaster_current_redeemer_data_field_theorem_test.single-cbor.hex" \
  "$redeemer_data_spec" \
  "$redeemer_data_theorems" \
  "$redeemer_data_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster current-redeemer-data-field artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolCurrentRedeemerDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'def cabolCurrentRedeemerDataFieldConstrTagIs (idx : Nat) (expected : Integer) (ctx : ScriptContext) : Prop :=' \
  'match cabolRedeemerPathField [idx] ctx with' \
  'def cabolData_expected_payload_of_spend_redeemer' \
  'match cabolRedeemerPathField [0] ctx with' \
  'def cabolInteger_expected_payload_tag_of_spend_redeemer' \
  'match cabolRedeemerIntegerPathField [1] ctx with'
do
  if ! grep -qF -- "$expected" "$redeemer_data_spec"; then
    echo -e "${RED}missing current-redeemer-data-field Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_data_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_uses_current_redeemer_fields' \
  'cabolCurrentRedeemerDataFieldEquals 1 (cabolData_expected_payload_of_spend_redeemer ctx) ctx' \
  'cabolCurrentRedeemerDataFieldConstrTagIs 2 (cabolInteger_expected_payload_tag_of_spend_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$redeemer_data_theorems"; then
    echo -e "${RED}missing current-redeemer-data-field Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_data_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-CURRENT-REDEEMER-DATA-FIELD-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_current_redeemer_data_field_theorem_test.single-cbor.hex"' \
  '"theorems": ["SPEND-SUCCESS-USES-CURRENT-REDEEMER-FIELDS"]'
do
  if ! grep -qF -- "$expected" "$redeemer_data_manifest"; then
    echo -e "${RED}missing current-redeemer-data-field manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_data_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster current-redeemer-data-field theorem fixture generation${NC}"

redeemer_selected_datum_src="test/contracts/blaster_current_redeemer_selected_datum_theorem_test.cabol"
redeemer_selected_datum_uplc="$TMPDIR/blaster_current_redeemer_selected_datum_theorem_test.uplc"
redeemer_selected_datum_project="$TMPDIR/blaster-current-redeemer-selected-datum"
redeemer_selected_datum_spec="$redeemer_selected_datum_project/CabolBlaster/Spec.lean"
redeemer_selected_datum_theorems="$redeemer_selected_datum_project/CabolBlaster/Theorems.lean"
redeemer_selected_datum_manifest="$redeemer_selected_datum_project/manifest.json"

"$CABOL" compile "$redeemer_selected_datum_src" -o "$redeemer_selected_datum_uplc" --blaster "$redeemer_selected_datum_project" >/dev/null

for path in \
  "$redeemer_selected_datum_project/lakefile.lean" \
  "$redeemer_selected_datum_project/lean-toolchain" \
  "$redeemer_selected_datum_project/CabolBlaster.lean" \
  "$redeemer_selected_datum_project/artifacts/blaster_current_redeemer_selected_datum_theorem_test.uplc" \
  "$redeemer_selected_datum_project/artifacts/blaster_current_redeemer_selected_datum_theorem_test.flat" \
  "$redeemer_selected_datum_project/artifacts/blaster_current_redeemer_selected_datum_theorem_test.single-cbor.hex" \
  "$redeemer_selected_datum_spec" \
  "$redeemer_selected_datum_theorems" \
  "$redeemer_selected_datum_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster current-redeemer-selected-datum artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolCurrentRedeemerDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'def cabolCurrentRedeemerIs (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'ctx.scriptContextRedeemer = expected' \
  'def cabolData_expected_payload (ctx : ScriptContext) : Data :=' \
  'Data.B "payload"' \
  'def cabolBytes_beneficiary_pkh_of_spend_datum (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolData_spend_redeemer (ctx : ScriptContext) : Data :=' \
  'def cabolData_function_sha_256_beneficiary_pkh_of_spend_datum_ (ctx : ScriptContext) : Data :=' \
  'Data.B (sha2_256 (cabolBytes_beneficiary_pkh_of_spend_datum ctx))' \
  'def cabolData_function_data_constr_tag_spend_redeemer_ (ctx : ScriptContext) : Data :=' \
  'Data.I (cabolDataConstrTag (cabolData_spend_redeemer ctx))'
do
  if ! grep -qF -- "$expected" "$redeemer_selected_datum_spec"; then
    echo -e "${RED}missing current-redeemer-selected-datum Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_selected_datum_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolData_expected_payload' \
  'opaque cabolData_function_sha_256_beneficiary_pkh_of_spend_datum_' \
  'opaque cabolData_function_data_constr_tag_spend_redeemer_'
do
  if grep -qF -- "$forbidden" "$redeemer_selected_datum_spec"; then
    echo -e "${RED}unexpected current-redeemer-selected-datum Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$redeemer_selected_datum_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_uses_selected_datum' \
  'cabolCurrentRedeemerDataFieldEquals 0 (cabolData_expected_payload ctx) ctx' \
  'theorem spend_success_uses_selected_redeemer' \
  'cabolCurrentRedeemerIs (cabolData_expected_payload ctx) ctx' \
  'theorem spend_success_uses_hashed_datum_field' \
  'cabolCurrentRedeemerIs (cabolData_function_sha_256_beneficiary_pkh_of_spend_datum_ ctx) ctx' \
  'theorem spend_success_uses_redeemer_tag_data' \
  'cabolCurrentRedeemerIs (cabolData_function_data_constr_tag_spend_redeemer_ ctx) ctx'
do
  if ! grep -qF -- "$expected" "$redeemer_selected_datum_theorems"; then
    echo -e "${RED}missing current-redeemer-selected-datum Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_selected_datum_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-CURRENT-REDEEMER-SELECTED-DATUM-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_current_redeemer_selected_datum_theorem_test.single-cbor.hex"' \
  '"theorems": ["SPEND-SUCCESS-USES-SELECTED-DATUM", "SPEND-SUCCESS-USES-SELECTED-REDEEMER", "SPEND-SUCCESS-USES-HASHED-DATUM-FIELD", "SPEND-SUCCESS-USES-REDEEMER-TAG-DATA"]'
do
  if ! grep -qF -- "$expected" "$redeemer_selected_datum_manifest"; then
    echo -e "${RED}missing current-redeemer-selected-datum manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$redeemer_selected_datum_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster current-redeemer-selected-datum theorem fixture generation${NC}"

current_datum_src="test/contracts/blaster_current_datum_theorem_test.cabol"
current_datum_uplc="$TMPDIR/blaster_current_datum_theorem_test.uplc"
current_datum_project="$TMPDIR/blaster-current-datum"
current_datum_spec="$current_datum_project/CabolBlaster/Spec.lean"
current_datum_theorems="$current_datum_project/CabolBlaster/Theorems.lean"
current_datum_manifest="$current_datum_project/manifest.json"

"$CABOL" compile "$current_datum_src" -o "$current_datum_uplc" --blaster "$current_datum_project" >/dev/null

for path in \
  "$current_datum_project/lakefile.lean" \
  "$current_datum_project/lean-toolchain" \
  "$current_datum_project/CabolBlaster.lean" \
  "$current_datum_project/artifacts/blaster_current_datum_theorem_test.uplc" \
  "$current_datum_project/artifacts/blaster_current_datum_theorem_test.flat" \
  "$current_datum_project/artifacts/blaster_current_datum_theorem_test.single-cbor.hex" \
  "$current_datum_spec" \
  "$current_datum_theorems" \
  "$current_datum_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster current-datum artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolCurrentDatumIs (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'def cabolCurrentDatumConstrTagIs (expected : Integer) (ctx : ScriptContext) : Prop :=' \
  'def cabolCurrentDatumDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'def cabolCurrentDatumDataFieldIntegerCompare' \
  'def cabolCurrentDatumDataFieldConstrTagIs (idx : Nat) (expected : Integer) (ctx : ScriptContext) : Prop :=' \
  'def cabolData_expected_payload (ctx : ScriptContext) : Data :=' \
  'Data.B "payload"' \
  'def cabolInteger_limit_value_of_spend_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolInteger_expected_tag_of_spend_redeemer (ctx : ScriptContext) : Integer :='
do
  if ! grep -qF -- "$expected" "$current_datum_spec"; then
    echo -e "${RED}missing current-datum Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$current_datum_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolData_expected_payload' \
  'opaque cabolInteger_limit_value_of_spend_redeemer' \
  'opaque cabolInteger_expected_tag_of_spend_redeemer'
do
  if grep -qF -- "$forbidden" "$current_datum_spec"; then
    echo -e "${RED}unexpected current-datum Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$current_datum_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_uses_current_datum' \
  'CURRENT-DATUM IS EXPECTED-PAYLOAD' \
  'CURRENT-DATUM CONSTR-TAG IS 0' \
  'CURRENT-DATUM DATA-FIELD 0 EQUAL TO EXPECTED-PAYLOAD' \
  'CURRENT-DATUM DATA-FIELD 1 IS LESS THAN LIMIT-VALUE OF SPEND-REDEEMER' \
  'CURRENT-DATUM DATA-FIELD 2 CONSTR-TAG IS EXPECTED-TAG OF SPEND-REDEEMER' \
  'cabolCurrentDatumIs (cabolData_expected_payload ctx) ctx' \
  'cabolCurrentDatumConstrTagIs (0) ctx' \
  'cabolCurrentDatumDataFieldEquals 0 (cabolData_expected_payload ctx) ctx' \
  'cabolCurrentDatumDataFieldIntegerCompare 1 CabolIntegerComparison.lessThan (cabolInteger_limit_value_of_spend_redeemer ctx) ctx' \
  'cabolCurrentDatumDataFieldConstrTagIs 2 (cabolInteger_expected_tag_of_spend_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$current_datum_theorems"; then
    echo -e "${RED}missing current-datum Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$current_datum_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-CURRENT-DATUM-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_current_datum_theorem_test.single-cbor.hex"' \
  '"theorems": ["SPEND-SUCCESS-USES-CURRENT-DATUM"]'
do
  if ! grep -qF -- "$expected" "$current_datum_manifest"; then
    echo -e "${RED}missing current-datum manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$current_datum_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster current-datum theorem fixture generation${NC}"

policy_src="test/contracts/blaster_policy_id_theorem_test.cabol"
policy_uplc="$TMPDIR/blaster_policy_id_theorem_test.uplc"
policy_project="$TMPDIR/blaster-policy-id"
policy_spec="$policy_project/CabolBlaster/Spec.lean"
policy_theorems="$policy_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$policy_src" -o "$policy_uplc" --blaster "$policy_project" >/dev/null

for path in \
  "$policy_project/lakefile.lean" \
  "$policy_project/lean-toolchain" \
  "$policy_project/CabolBlaster.lean" \
  "$policy_project/artifacts/blaster_policy_id_theorem_test.uplc" \
  "$policy_project/artifacts/blaster_policy_id_theorem_test.flat" \
  "$policy_project/artifacts/blaster_policy_id_theorem_test.single-cbor.hex" \
  "$policy_spec" \
  "$policy_theorems" \
  "$policy_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster policy-id artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolBytes_expected_policy_id_of_policy_redeemer' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolCurrentPolicyIdIs' \
  'ownCurrencySymbol ctx = some expected'
do
  if ! grep -qF -- "$expected" "$policy_spec"; then
    echo -e "${RED}missing policy-id Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$policy_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem mint_success_uses_expected_policy' \
  'cabolCurrentPolicyIdIs (cabolBytes_expected_policy_id_of_policy_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$policy_theorems"; then
    echo -e "${RED}missing policy-id Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$policy_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster policy-id theorem fixture generation${NC}"

policy_accepts_src="test/contracts/blaster_policy_id_accepts_theorem_test.cabol"
policy_accepts_uplc="$TMPDIR/blaster_policy_id_accepts_theorem_test.uplc"
policy_accepts_project="$TMPDIR/blaster-policy-id-accepts"
policy_accepts_spec="$policy_accepts_project/CabolBlaster/Spec.lean"
policy_accepts_theorems="$policy_accepts_project/CabolBlaster/Theorems.lean"
policy_accepts_manifest="$policy_accepts_project/manifest.json"

"$CABOL" compile "$policy_accepts_src" -o "$policy_accepts_uplc" --blaster "$policy_accepts_project" >/dev/null

for path in \
  "$policy_accepts_project/lakefile.lean" \
  "$policy_accepts_project/lean-toolchain" \
  "$policy_accepts_project/CabolBlaster.lean" \
  "$policy_accepts_project/artifacts/blaster_policy_id_accepts_theorem_test.uplc" \
  "$policy_accepts_project/artifacts/blaster_policy_id_accepts_theorem_test.flat" \
  "$policy_accepts_project/artifacts/blaster_policy_id_accepts_theorem_test.single-cbor.hex" \
  "$policy_accepts_spec" \
  "$policy_accepts_theorems" \
  "$policy_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster policy-id accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolBytes_expected_policy_id_of_policy_redeemer' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolCurrentPolicyIdIs' \
  'ownCurrencySymbol ctx = some expected'
do
  if ! grep -qF -- "$expected" "$policy_accepts_spec"; then
    echo -e "${RED}missing policy-id accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$policy_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem policy_id_implies_accepts' \
  'cabolCurrentPolicyIdIs (cabolBytes_expected_policy_id_of_policy_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_policy_id_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$policy_accepts_theorems"; then
    echo -e "${RED}missing policy-id accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$policy_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-POLICY-ID-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_policy_id_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["POLICY-ID-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$policy_accepts_manifest"; then
    echo -e "${RED}missing policy-id accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$policy_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster policy-id accepts theorem fixture generation${NC}"

mint_asset_src="test/contracts/blaster_mint_asset_theorem_test.cabol"
mint_asset_uplc="$TMPDIR/blaster_mint_asset_theorem_test.uplc"
mint_asset_project="$TMPDIR/blaster-mint-asset"
mint_asset_spec="$mint_asset_project/CabolBlaster/Spec.lean"
mint_asset_theorems="$mint_asset_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$mint_asset_src" -o "$mint_asset_uplc" --blaster "$mint_asset_project" >/dev/null

for path in \
  "$mint_asset_project/lakefile.lean" \
  "$mint_asset_project/lean-toolchain" \
  "$mint_asset_project/CabolBlaster.lean" \
  "$mint_asset_project/artifacts/blaster_mint_asset_theorem_test.uplc" \
  "$mint_asset_project/artifacts/blaster_mint_asset_theorem_test.flat" \
  "$mint_asset_project/artifacts/blaster_mint_asset_theorem_test.single-cbor.hex" \
  "$mint_asset_spec" \
  "$mint_asset_theorems" \
  "$mint_asset_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster mint-asset artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolTokenName_expected_asset_name_of_mint_redeemer (ctx : ScriptContext) : TokenName :=' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolInteger_expected_quantity_of_mint_redeemer (ctx : ScriptContext) : Integer :=' \
  'match cabolRedeemerIntegerPathField [1] ctx with' \
  'def cabolMintCurrentPolicyAssetTotalQuantity (name : TokenName) (ctx : ScriptContext) : Integer :=' \
  'cabolAssetQuantityInValue cs name ctx.scriptContextTxInfo.txInfoMint'
do
  if ! grep -qF -- "$expected" "$mint_asset_spec"; then
    echo -e "${RED}missing mint-asset Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$mint_asset_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolTokenName_expected_asset_name_of_mint_redeemer' \
  'opaque cabolInteger_expected_quantity_of_mint_redeemer'
do
  if grep -qF -- "$forbidden" "$mint_asset_spec"; then
    echo -e "${RED}unexpected mint-asset Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$mint_asset_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem mint_success_mints_expected_asset' \
  'cabolIntegerEquals (cabolMintCurrentPolicyAssetTotalQuantity (cabolTokenName_expected_asset_name_of_mint_redeemer ctx) ctx) (cabolInteger_expected_quantity_of_mint_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$mint_asset_theorems"; then
    echo -e "${RED}missing mint-asset Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$mint_asset_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster mint-asset theorem fixture generation${NC}"

mint_policy_asset_src="test/contracts/blaster_mint_policy_asset_theorem_test.cabol"
mint_policy_asset_uplc="$TMPDIR/blaster_mint_policy_asset_theorem_test.uplc"
mint_policy_asset_project="$TMPDIR/blaster-mint-policy-asset"
mint_policy_asset_spec="$mint_policy_asset_project/CabolBlaster/Spec.lean"
mint_policy_asset_theorems="$mint_policy_asset_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$mint_policy_asset_src" -o "$mint_policy_asset_uplc" --blaster "$mint_policy_asset_project" >/dev/null

for path in \
  "$mint_policy_asset_project/lakefile.lean" \
  "$mint_policy_asset_project/lean-toolchain" \
  "$mint_policy_asset_project/CabolBlaster.lean" \
  "$mint_policy_asset_project/artifacts/blaster_mint_policy_asset_theorem_test.uplc" \
  "$mint_policy_asset_project/artifacts/blaster_mint_policy_asset_theorem_test.flat" \
  "$mint_policy_asset_project/artifacts/blaster_mint_policy_asset_theorem_test.single-cbor.hex" \
  "$mint_policy_asset_spec" \
  "$mint_policy_asset_theorems" \
  "$mint_policy_asset_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster mint-policy-asset artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolBytes_expected_policy_id_of_mint_redeemer (ctx : ScriptContext) : CurrencySymbol :=' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolTokenName_expected_asset_name_of_mint_redeemer (ctx : ScriptContext) : TokenName :=' \
  'match cabolRedeemerBytesPathField [1] ctx with' \
  'def cabolInteger_expected_quantity_of_mint_redeemer (ctx : ScriptContext) : Integer :=' \
  'match cabolRedeemerIntegerPathField [2] ctx with' \
  'def cabolMintAssetTotalQuantity (cs : CurrencySymbol) (name : TokenName) (ctx : ScriptContext) : Integer :=' \
  'cabolAssetQuantityInValue cs name ctx.scriptContextTxInfo.txInfoMint'
do
  if ! grep -qF -- "$expected" "$mint_policy_asset_spec"; then
    echo -e "${RED}missing mint-policy-asset Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$mint_policy_asset_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolBytes_expected_policy_id_of_mint_redeemer' \
  'opaque cabolTokenName_expected_asset_name_of_mint_redeemer' \
  'opaque cabolInteger_expected_quantity_of_mint_redeemer'
do
  if grep -qF -- "$forbidden" "$mint_policy_asset_spec"; then
    echo -e "${RED}unexpected mint-policy-asset Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$mint_policy_asset_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem mint_success_mints_expected_policy_asset' \
  'cabolIntegerEquals (cabolMintAssetTotalQuantity (cabolBytes_expected_policy_id_of_mint_redeemer ctx) (cabolTokenName_expected_asset_name_of_mint_redeemer ctx) ctx) (cabolInteger_expected_quantity_of_mint_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$mint_policy_asset_theorems"; then
    echo -e "${RED}missing mint-policy-asset Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$mint_policy_asset_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster mint-policy-asset theorem fixture generation${NC}"

mint_selected_policy_asset_src="test/contracts/blaster_mint_selected_policy_asset_total_theorem_test.cabol"
mint_selected_policy_asset_uplc="$TMPDIR/blaster_mint_selected_policy_asset_total_theorem_test.uplc"
mint_selected_policy_asset_project="$TMPDIR/blaster-mint-selected-policy-asset"
mint_selected_policy_asset_spec="$mint_selected_policy_asset_project/CabolBlaster/Spec.lean"
mint_selected_policy_asset_theorems="$mint_selected_policy_asset_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$mint_selected_policy_asset_src" -o "$mint_selected_policy_asset_uplc" --blaster "$mint_selected_policy_asset_project" >/dev/null

for path in \
  "$mint_selected_policy_asset_project/lakefile.lean" \
  "$mint_selected_policy_asset_project/lean-toolchain" \
  "$mint_selected_policy_asset_project/CabolBlaster.lean" \
  "$mint_selected_policy_asset_project/artifacts/blaster_mint_selected_policy_asset_total_theorem_test.uplc" \
  "$mint_selected_policy_asset_project/artifacts/blaster_mint_selected_policy_asset_total_theorem_test.flat" \
  "$mint_selected_policy_asset_project/artifacts/blaster_mint_selected_policy_asset_total_theorem_test.single-cbor.hex" \
  "$mint_selected_policy_asset_spec" \
  "$mint_selected_policy_asset_theorems" \
  "$mint_selected_policy_asset_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster mint-selected-policy-asset artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolBytes_expected_policy (ctx : ScriptContext) : CurrencySymbol :=' \
  '{ data := String.mk [Char.ofUInt8' \
  'def cabolTokenName_expected_asset (ctx : ScriptContext) : TokenName :=' \
  '"POOL"' \
  'def cabolMintAssetTotalQuantity (cs : CurrencySymbol) (name : TokenName) (ctx : ScriptContext) : Integer :='
do
  if ! grep -qF -- "$expected" "$mint_selected_policy_asset_spec"; then
    echo -e "${RED}missing mint-selected-policy-asset Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$mint_selected_policy_asset_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem mint_success_mints_selected_policy_asset' \
  'cabolIntegerEquals (cabolMintAssetTotalQuantity (cabolBytes_expected_policy ctx) (cabolTokenName_expected_asset ctx) ctx) (1)'
do
  if ! grep -qF -- "$expected" "$mint_selected_policy_asset_theorems"; then
    echo -e "${RED}missing mint-selected-policy-asset Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$mint_selected_policy_asset_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster mint selected-policy-asset theorem fixture generation${NC}"

mint_selected_policy_asset_predicate_src="test/contracts/blaster_mint_selected_policy_asset_total_predicate_accepts_theorem_test.cabol"
mint_selected_policy_asset_predicate_uplc="$TMPDIR/blaster_mint_selected_policy_asset_total_predicate_accepts_theorem_test.uplc"
mint_selected_policy_asset_predicate_project="$TMPDIR/blaster-mint-selected-policy-asset-predicate-accepts"
mint_selected_policy_asset_predicate_spec="$mint_selected_policy_asset_predicate_project/CabolBlaster/Spec.lean"
mint_selected_policy_asset_predicate_theorems="$mint_selected_policy_asset_predicate_project/CabolBlaster/Theorems.lean"
mint_selected_policy_asset_predicate_manifest="$mint_selected_policy_asset_predicate_project/manifest.json"

"$CABOL" compile "$mint_selected_policy_asset_predicate_src" -o "$mint_selected_policy_asset_predicate_uplc" --blaster "$mint_selected_policy_asset_predicate_project" >/dev/null

for path in \
  "$mint_selected_policy_asset_predicate_project/lakefile.lean" \
  "$mint_selected_policy_asset_predicate_project/lean-toolchain" \
  "$mint_selected_policy_asset_predicate_project/CabolBlaster.lean" \
  "$mint_selected_policy_asset_predicate_project/artifacts/blaster_mint_selected_policy_asset_total_predicate_accepts_theorem_test.uplc" \
  "$mint_selected_policy_asset_predicate_project/artifacts/blaster_mint_selected_policy_asset_total_predicate_accepts_theorem_test.flat" \
  "$mint_selected_policy_asset_predicate_project/artifacts/blaster_mint_selected_policy_asset_total_predicate_accepts_theorem_test.single-cbor.hex" \
  "$mint_selected_policy_asset_predicate_spec" \
  "$mint_selected_policy_asset_predicate_theorems" \
  "$mint_selected_policy_asset_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster mint selected-policy-asset predicate artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolBytes_expected_policy (ctx : ScriptContext) : CurrencySymbol :=' \
  '{ data := String.mk [Char.ofUInt8' \
  'def cabolTokenName_expected_asset (ctx : ScriptContext) : TokenName :=' \
  '"POOL"' \
  'def cabolMintAssetTotalQuantity (cs : CurrencySymbol) (name : TokenName) (ctx : ScriptContext) : Integer :=' \
  'def cabolMintPolicyAssetCount' \
  'cabolAssetQuantityInValue cs name ctx.scriptContextTxInfo.txInfoMint'
do
  if ! grep -qF -- "$expected" "$mint_selected_policy_asset_predicate_spec"; then
    echo -e "${RED}missing mint selected-policy-asset predicate Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$mint_selected_policy_asset_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem selected_mint_asset_total_predicate_implies_accepts' \
  'MINT CONTAINING ASSET EXPECTED-POLICY EXPECTED-ASSET TOTAL-QUANTITY 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolMintAssetTotalQuantity (cabolBytes_expected_policy ctx) (cabolTokenName_expected_asset ctx) ctx) (1) ->' \
  'theorem selected_mint_asset_count_predicate_implies_accepts' \
  'MINT CONTAINS EXPECTED-POLICY ASSET-COUNT AT LEAST 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerAtLeast (cabolMintPolicyAssetCount (cabolBytes_expected_policy ctx) ctx) (1) ->' \
  'isSuccessful (applied_blaster_mint_selected_policy_asset_total_predicate_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$mint_selected_policy_asset_predicate_theorems"; then
    echo -e "${RED}missing mint selected-policy-asset predicate Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$mint_selected_policy_asset_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-MINT-SELECTED-POLICY-ASSET-TOTAL-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_mint_selected_policy_asset_total_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["SELECTED-MINT-ASSET-TOTAL-PREDICATE-IMPLIES-ACCEPTS", "SELECTED-MINT-ASSET-COUNT-PREDICATE-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$mint_selected_policy_asset_predicate_manifest"; then
    echo -e "${RED}missing mint selected-policy-asset predicate manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$mint_selected_policy_asset_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster mint selected-policy-asset predicate-accepts theorem fixture generation${NC}"

mint_current_policy_predicate_src="test/contracts/blaster_mint_current_policy_predicate_accepts_theorem_test.cabol"
mint_current_policy_predicate_uplc="$TMPDIR/blaster_mint_current_policy_predicate_accepts_theorem_test.uplc"
mint_current_policy_predicate_project="$TMPDIR/blaster-mint-current-policy-predicate-accepts"
mint_current_policy_predicate_spec="$mint_current_policy_predicate_project/CabolBlaster/Spec.lean"
mint_current_policy_predicate_theorems="$mint_current_policy_predicate_project/CabolBlaster/Theorems.lean"
mint_current_policy_predicate_manifest="$mint_current_policy_predicate_project/manifest.json"

"$CABOL" compile "$mint_current_policy_predicate_src" -o "$mint_current_policy_predicate_uplc" --blaster "$mint_current_policy_predicate_project" >/dev/null

for path in \
  "$mint_current_policy_predicate_project/lakefile.lean" \
  "$mint_current_policy_predicate_project/lean-toolchain" \
  "$mint_current_policy_predicate_project/CabolBlaster.lean" \
  "$mint_current_policy_predicate_project/artifacts/blaster_mint_current_policy_predicate_accepts_theorem_test.uplc" \
  "$mint_current_policy_predicate_project/artifacts/blaster_mint_current_policy_predicate_accepts_theorem_test.flat" \
  "$mint_current_policy_predicate_project/artifacts/blaster_mint_current_policy_predicate_accepts_theorem_test.single-cbor.hex" \
  "$mint_current_policy_predicate_spec" \
  "$mint_current_policy_predicate_theorems" \
  "$mint_current_policy_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster mint current-policy predicate artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolTokenName_expected_asset (ctx : ScriptContext) : TokenName :=' \
  '"POOL"' \
  'def cabolMintCurrentPolicyAssetCount (ctx : ScriptContext) : Integer :=' \
  'def cabolMintCurrentPolicyTotalQuantity (ctx : ScriptContext) : Integer :=' \
  'def cabolMintCurrentPolicyAssetTotalQuantity (name : TokenName) (ctx : ScriptContext) : Integer :=' \
  'match ownCurrencySymbol ctx with' \
  'ctx.scriptContextTxInfo.txInfoMint'
do
  if ! grep -qF -- "$expected" "$mint_current_policy_predicate_spec"; then
    echo -e "${RED}missing mint current-policy predicate Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$mint_current_policy_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem current_policy_asset_count_predicate_implies_accepts' \
  'MINT CONTAINS CURRENT-POLICY-ID ASSET-COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolMintCurrentPolicyAssetCount ctx) (1) ->' \
  'theorem current_policy_asset_count_lower_bound_predicate_implies_accepts' \
  'MINT CONTAINS CURRENT-POLICY-ID ASSET-COUNT AT LEAST 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerAtLeast (cabolMintCurrentPolicyAssetCount ctx) (1) ->' \
  'theorem current_policy_total_quantity_predicate_implies_accepts' \
  'MINT CONTAINS CURRENT-POLICY-ID TOTAL-QUANTITY 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolMintCurrentPolicyTotalQuantity ctx) (1) ->' \
  'theorem current_policy_asset_total_predicate_implies_accepts' \
  'MINT CONTAINING ASSET CURRENT-POLICY-ID EXPECTED-ASSET TOTAL-QUANTITY 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolMintCurrentPolicyAssetTotalQuantity (cabolTokenName_expected_asset ctx) ctx) (1) ->' \
  'isSuccessful (applied_blaster_mint_current_policy_predicate_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$mint_current_policy_predicate_theorems"; then
    echo -e "${RED}missing mint current-policy predicate Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$mint_current_policy_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-MINT-CURRENT-POLICY-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_mint_current_policy_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["CURRENT-POLICY-ASSET-COUNT-PREDICATE-IMPLIES-ACCEPTS", "CURRENT-POLICY-ASSET-COUNT-LOWER-BOUND-PREDICATE-IMPLIES-ACCEPTS", "CURRENT-POLICY-TOTAL-QUANTITY-PREDICATE-IMPLIES-ACCEPTS", "CURRENT-POLICY-ASSET-TOTAL-PREDICATE-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$mint_current_policy_predicate_manifest"; then
    echo -e "${RED}missing mint current-policy predicate manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$mint_current_policy_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster mint current-policy predicate-accepts theorem fixture generation${NC}"

input_utxo_src="test/contracts/blaster_input_utxo_redeemer_theorem_test.cabol"
input_utxo_uplc="$TMPDIR/blaster_input_utxo_redeemer_theorem_test.uplc"
input_utxo_project="$TMPDIR/blaster-input-utxo-redeemer"
input_utxo_spec="$input_utxo_project/CabolBlaster/Spec.lean"
input_utxo_theorems="$input_utxo_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$input_utxo_src" -o "$input_utxo_uplc" --blaster "$input_utxo_project" >/dev/null

for path in \
  "$input_utxo_project/lakefile.lean" \
  "$input_utxo_project/lean-toolchain" \
  "$input_utxo_project/CabolBlaster.lean" \
  "$input_utxo_project/artifacts/blaster_input_utxo_redeemer_theorem_test.uplc" \
  "$input_utxo_project/artifacts/blaster_input_utxo_redeemer_theorem_test.flat" \
  "$input_utxo_project/artifacts/blaster_input_utxo_redeemer_theorem_test.single-cbor.hex" \
  "$input_utxo_spec" \
  "$input_utxo_theorems" \
  "$input_utxo_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster input-utxo artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolTxOutRefFromData' \
  'def cabolRedeemerTxOutRefPathField' \
  'def cabolUtxoRef_auth_utxo_of_claim_redeemer' \
  'match cabolRedeemerTxOutRefPathField [0] ctx with' \
  'def cabolInteger_expected_count_of_claim_redeemer' \
  'match cabolRedeemerIntegerPathField [1] ctx with'
do
  if ! grep -qF -- "$expected" "$input_utxo_spec"; then
    echo -e "${RED}missing input-utxo Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$input_utxo_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolUtxoRef_auth_utxo_of_claim_redeemer' \
  'opaque cabolInteger_expected_count_of_claim_redeemer'
do
  if grep -qF -- "$forbidden" "$input_utxo_spec"; then
    echo -e "${RED}unexpected input-utxo Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$input_utxo_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem mint_success_consumes_redeemer_utxo' \
  'cabolIntegerEquals (cabolConsumedUtxoCount (cabolUtxoRef_auth_utxo_of_claim_redeemer ctx) ctx) (cabolInteger_expected_count_of_claim_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$input_utxo_theorems"; then
    echo -e "${RED}missing input-utxo Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$input_utxo_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster input-utxo theorem fixture generation${NC}"

input_utxo_predicate_src="test/contracts/blaster_input_utxo_predicate_accepts_theorem_test.cabol"
input_utxo_predicate_uplc="$TMPDIR/blaster_input_utxo_predicate_accepts_theorem_test.uplc"
input_utxo_predicate_project="$TMPDIR/blaster-input-utxo-predicate-accepts"
input_utxo_predicate_spec="$input_utxo_predicate_project/CabolBlaster/Spec.lean"
input_utxo_predicate_theorems="$input_utxo_predicate_project/CabolBlaster/Theorems.lean"
input_utxo_predicate_manifest="$input_utxo_predicate_project/manifest.json"

"$CABOL" compile "$input_utxo_predicate_src" -o "$input_utxo_predicate_uplc" --blaster "$input_utxo_predicate_project" >/dev/null

for path in \
  "$input_utxo_predicate_project/lakefile.lean" \
  "$input_utxo_predicate_project/lean-toolchain" \
  "$input_utxo_predicate_project/CabolBlaster.lean" \
  "$input_utxo_predicate_project/artifacts/blaster_input_utxo_predicate_accepts_theorem_test.uplc" \
  "$input_utxo_predicate_project/artifacts/blaster_input_utxo_predicate_accepts_theorem_test.flat" \
  "$input_utxo_predicate_project/artifacts/blaster_input_utxo_predicate_accepts_theorem_test.single-cbor.hex" \
  "$input_utxo_predicate_spec" \
  "$input_utxo_predicate_theorems" \
  "$input_utxo_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster input-utxo-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem auth_input_predicate_implies_accepts' \
  'INPUTS CONTAIN AUTH-UTXO COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolConsumedUtxoCount cabolUtxoRef_auth_utxo ctx) (1) ->' \
  'cabolBlasterDiagnostic_auth_input_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_input_utxo_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_auth_input_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_auth_input_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_auth_input_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_input_utxo_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$input_utxo_predicate_theorems"; then
    echo -e "${RED}missing input-utxo-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$input_utxo_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolUtxoRef_auth_utxo : TxOutRef := { txOutRefId := { data := String.mk [' \
  'def cabolConsumedUtxoCount' \
  'ctx.scriptContextTxInfo.txInfoInputs' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$input_utxo_predicate_spec"; then
    echo -e "${RED}missing input-utxo-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$input_utxo_predicate_spec" >&2
    exit 1
  fi
done

if grep -qF -- 'opaque cabolUtxoRef_auth_utxo' "$input_utxo_predicate_spec"; then
  echo -e "${RED}unexpected input-utxo-predicate-accepts Spec.lean opaque reference${NC}" >&2
  sed 's/^/  /' "$input_utxo_predicate_spec" >&2
  exit 1
fi

for expected in \
  '"contract": "BLASTER-INPUT-UTXO-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_input_utxo_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["AUTH-INPUT-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_input_utxo_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "INPUTS CONTAIN AUTH-UTXO COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["INPUTS CONTAIN AUTH-UTXO COUNT 1"]' \
  '"theoremDeclarations": [' \
  '"leanName": "auth_input_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_auth_input_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$input_utxo_predicate_manifest"; then
    echo -e "${RED}missing input-utxo-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$input_utxo_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster input-utxo-predicate-accepts theorem fixture generation${NC}"

inputs_script_datum_src="test/contracts/blaster_inputs_at_script_datum_field_theorem_test.cabol"
inputs_script_datum_uplc="$TMPDIR/blaster_inputs_at_script_datum_field_theorem_test.uplc"
inputs_script_datum_project="$TMPDIR/blaster-inputs-at-script-datum-field"
inputs_script_datum_spec="$inputs_script_datum_project/CabolBlaster/Spec.lean"
inputs_script_datum_theorems="$inputs_script_datum_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$inputs_script_datum_src" -o "$inputs_script_datum_uplc" --blaster "$inputs_script_datum_project" >/dev/null

for path in \
  "$inputs_script_datum_project/lakefile.lean" \
  "$inputs_script_datum_project/lean-toolchain" \
  "$inputs_script_datum_project/CabolBlaster.lean" \
  "$inputs_script_datum_project/artifacts/blaster_inputs_at_script_datum_field_theorem_test.uplc" \
  "$inputs_script_datum_project/artifacts/blaster_inputs_at_script_datum_field_theorem_test.flat" \
  "$inputs_script_datum_project/artifacts/blaster_inputs_at_script_datum_field_theorem_test.single-cbor.hex" \
  "$inputs_script_datum_spec" \
  "$inputs_script_datum_theorems" \
  "$inputs_script_datum_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster inputs-at-script datum-field artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_multisig_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolInputsAtScriptHashCount' \
  'def cabolInputsAtScriptHashDatumFieldEqualsCount' \
  'def cabolInputsAtScriptHashDatumFieldConstrTagCount' \
  'input.txInInfoResolved' \
  'def cabolData_expected_signed_users_of_treasury_redeemer (ctx : ScriptContext) : Data :=' \
  'match cabolRedeemerPathField [0] ctx with' \
  'def cabolInteger_expected_count_of_treasury_redeemer (ctx : ScriptContext) : Integer :=' \
  'match cabolRedeemerIntegerPathField [1] ctx with'
do
  if ! grep -qF -- "$expected" "$inputs_script_datum_spec"; then
    echo -e "${RED}missing inputs-at-script datum-field Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$inputs_script_datum_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolScriptHash_multisig_script' \
  'opaque cabolData_expected_signed_users_of_treasury_redeemer' \
  'opaque cabolInteger_expected_count_of_treasury_redeemer'
do
  if grep -qF -- "$forbidden" "$inputs_script_datum_spec"; then
    echo -e "${RED}unexpected inputs-at-script datum-field Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$inputs_script_datum_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_sees_multisig_signers' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_multisig_script 3 (cabolData_expected_signed_users_of_treasury_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (cabolInteger_expected_count_of_treasury_redeemer ctx)' \
  'theorem spend_success_sees_multisig_signer_list' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldConstrTagCount cabolScriptHash_multisig_script 3 (0) ctx.scriptContextTxInfo.txInfoInputs) (1)'
do
  if ! grep -qF -- "$expected" "$inputs_script_datum_theorems"; then
    echo -e "${RED}missing inputs-at-script datum-field Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$inputs_script_datum_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster inputs-at-script datum-field theorem fixture generation${NC}"

reference_input_utxo_src="test/contracts/blaster_reference_input_utxo_theorem_test.cabol"
reference_input_utxo_uplc="$TMPDIR/blaster_reference_input_utxo_theorem_test.uplc"
reference_input_utxo_project="$TMPDIR/blaster-reference-input-utxo"
reference_input_utxo_spec="$reference_input_utxo_project/CabolBlaster/Spec.lean"
reference_input_utxo_theorems="$reference_input_utxo_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$reference_input_utxo_src" -o "$reference_input_utxo_uplc" --blaster "$reference_input_utxo_project" >/dev/null

for path in \
  "$reference_input_utxo_project/lakefile.lean" \
  "$reference_input_utxo_project/lean-toolchain" \
  "$reference_input_utxo_project/CabolBlaster.lean" \
  "$reference_input_utxo_project/artifacts/blaster_reference_input_utxo_theorem_test.uplc" \
  "$reference_input_utxo_project/artifacts/blaster_reference_input_utxo_theorem_test.flat" \
  "$reference_input_utxo_project/artifacts/blaster_reference_input_utxo_theorem_test.single-cbor.hex" \
  "$reference_input_utxo_spec" \
  "$reference_input_utxo_theorems" \
  "$reference_input_utxo_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster reference-input-utxo artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolUtxoRef_oracle_utxo : TxOutRef := { txOutRefId := { data := String.mk [' \
  'def cabolReferenceInputUtxoCount' \
  'ctx.scriptContextTxInfo.txInfoReferenceInputs'
do
  if ! grep -qF -- "$expected" "$reference_input_utxo_spec"; then
    echo -e "${RED}missing reference-input-utxo Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_utxo_spec" >&2
    exit 1
  fi
done

if grep -qF -- 'opaque cabolUtxoRef_oracle_utxo' "$reference_input_utxo_spec"; then
  echo -e "${RED}unexpected reference-input-utxo Spec.lean opaque reference${NC}" >&2
  sed 's/^/  /' "$reference_input_utxo_spec" >&2
  exit 1
fi

for expected in \
  'theorem spend_success_reads_oracle_reference' \
  'cabolIntegerEquals (cabolReferenceInputUtxoCount cabolUtxoRef_oracle_utxo ctx) (1)'
do
  if ! grep -qF -- "$expected" "$reference_input_utxo_theorems"; then
    echo -e "${RED}missing reference-input-utxo Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_utxo_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster reference-input-utxo theorem fixture generation${NC}"

reference_input_utxo_predicate_src="test/contracts/blaster_reference_input_utxo_predicate_accepts_theorem_test.cabol"
reference_input_utxo_predicate_uplc="$TMPDIR/blaster_reference_input_utxo_predicate_accepts_theorem_test.uplc"
reference_input_utxo_predicate_project="$TMPDIR/blaster-reference-input-utxo-predicate-accepts"
reference_input_utxo_predicate_spec="$reference_input_utxo_predicate_project/CabolBlaster/Spec.lean"
reference_input_utxo_predicate_theorems="$reference_input_utxo_predicate_project/CabolBlaster/Theorems.lean"
reference_input_utxo_predicate_manifest="$reference_input_utxo_predicate_project/manifest.json"

"$CABOL" compile "$reference_input_utxo_predicate_src" -o "$reference_input_utxo_predicate_uplc" --blaster "$reference_input_utxo_predicate_project" >/dev/null

for path in \
  "$reference_input_utxo_predicate_project/lakefile.lean" \
  "$reference_input_utxo_predicate_project/lean-toolchain" \
  "$reference_input_utxo_predicate_project/CabolBlaster.lean" \
  "$reference_input_utxo_predicate_project/artifacts/blaster_reference_input_utxo_predicate_accepts_theorem_test.uplc" \
  "$reference_input_utxo_predicate_project/artifacts/blaster_reference_input_utxo_predicate_accepts_theorem_test.flat" \
  "$reference_input_utxo_predicate_project/artifacts/blaster_reference_input_utxo_predicate_accepts_theorem_test.single-cbor.hex" \
  "$reference_input_utxo_predicate_spec" \
  "$reference_input_utxo_predicate_theorems" \
  "$reference_input_utxo_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster reference-input-utxo-predicate-accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'theorem oracle_reference_predicate_implies_accepts' \
  'REFERENCE-INPUTS CONTAIN ORACLE-UTXO COUNT 1 THEN SCRIPT ACCEPTS' \
  'cabolIntegerEquals (cabolReferenceInputUtxoCount cabolUtxoRef_oracle_utxo ctx) (1) ->' \
  'cabolBlasterDiagnostic_oracle_reference_predicate_implies_accepts_obligation (isSuccessful (applied_blaster_reference_input_utxo_predicate_accepts_theorem_test.prop ctx)) ctx := by' \
  'unfold cabolBlasterDiagnostic_oracle_reference_predicate_implies_accepts_obligation' \
  'unfold cabolBlasterDiagnostic_oracle_reference_predicate_implies_accepts_hypotheses' \
  'unfold cabolBlasterDiagnostic_oracle_reference_predicate_implies_accepts_goal' \
  'isSuccessful (applied_blaster_reference_input_utxo_predicate_accepts_theorem_test.prop ctx) := by' \
  'blaster (timeout: 10)'
do
  if ! grep -qF -- "$expected" "$reference_input_utxo_predicate_theorems"; then
    echo -e "${RED}missing reference-input-utxo-predicate-accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_utxo_predicate_theorems" >&2
    exit 1
  fi
done

for expected in \
  'def cabolUtxoRef_oracle_utxo : TxOutRef := { txOutRefId := { data := String.mk [' \
  'def cabolReferenceInputUtxoCount' \
  'ctx.scriptContextTxInfo.txInfoReferenceInputs' \
  'def cabolIntegerEquals (actual expected : Integer) : Prop :='
do
  if ! grep -qF -- "$expected" "$reference_input_utxo_predicate_spec"; then
    echo -e "${RED}missing reference-input-utxo-predicate-accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_utxo_predicate_spec" >&2
    exit 1
  fi
done

if grep -qF -- 'opaque cabolUtxoRef_oracle_utxo' "$reference_input_utxo_predicate_spec"; then
  echo -e "${RED}unexpected reference-input-utxo-predicate-accepts Spec.lean opaque reference${NC}" >&2
  sed 's/^/  /' "$reference_input_utxo_predicate_spec" >&2
  exit 1
fi

for expected in \
  '"contract": "BLASTER-REFERENCE-INPUT-UTXO-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_reference_input_utxo_predicate_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["ORACLE-REFERENCE-PREDICATE-IMPLIES-ACCEPTS"]' \
  '"recursiveUplc": false' \
  '"recursiveListWalker": false' \
  '"preparedPhase": "nonrecursive"' \
  '"filename": "test/contracts/blaster_reference_input_utxo_predicate_accepts_theorem_test.cabol"' \
  '"assumeValidLedgerContext": true' \
  '"assumptions": ["VALID LEDGER CONTEXT"]' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "REFERENCE-INPUTS CONTAIN ORACLE-UTXO COUNT 1 THEN SCRIPT ACCEPTS"' \
  '"predicates": ["REFERENCE-INPUTS CONTAIN ORACLE-UTXO COUNT 1"]' \
  '"theoremDeclarations": [' \
  '"leanName": "oracle_reference_predicate_implies_accepts"' \
  '"obligation": "cabolBlasterDiagnostic_oracle_reference_predicate_implies_accepts_obligation"'
do
  if ! grep -qF -- "$expected" "$reference_input_utxo_predicate_manifest"; then
    echo -e "${RED}missing reference-input-utxo-predicate-accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$reference_input_utxo_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster reference-input-utxo-predicate-accepts theorem fixture generation${NC}"

reference_inputs_script_src="test/contracts/blaster_reference_inputs_at_script_theorem_test.cabol"
reference_inputs_script_uplc="$TMPDIR/blaster_reference_inputs_at_script_theorem_test.uplc"
reference_inputs_script_project="$TMPDIR/blaster-reference-inputs-at-script"
reference_inputs_script_spec="$reference_inputs_script_project/CabolBlaster/Spec.lean"
reference_inputs_script_theorems="$reference_inputs_script_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$reference_inputs_script_src" -o "$reference_inputs_script_uplc" --blaster "$reference_inputs_script_project" >/dev/null

for path in \
  "$reference_inputs_script_project/lakefile.lean" \
  "$reference_inputs_script_project/lean-toolchain" \
  "$reference_inputs_script_project/CabolBlaster.lean" \
  "$reference_inputs_script_project/artifacts/blaster_reference_inputs_at_script_theorem_test.uplc" \
  "$reference_inputs_script_project/artifacts/blaster_reference_inputs_at_script_theorem_test.flat" \
  "$reference_inputs_script_project/artifacts/blaster_reference_inputs_at_script_theorem_test.single-cbor.hex" \
  "$reference_inputs_script_spec" \
  "$reference_inputs_script_theorems" \
  "$reference_inputs_script_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster reference-inputs-at-script artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_oracle_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolData_expected_price_of_oracle_redeemer (ctx : ScriptContext) : Data :=' \
  'match cabolRedeemerPathField [0] ctx with' \
  'def cabolInteger_expected_tag_of_oracle_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolInteger_expected_count_of_oracle_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolInteger_expected_lovelace_of_oracle_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolBytes_policy_id_of_oracle_redeemer (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolTokenName_asset_name_of_oracle_redeemer (ctx : ScriptContext) : TokenName :=' \
  'def cabolInputsAtScriptHashCount (scriptHash : ScriptHash) : List TxInInfo -> Integer' \
  'def cabolInputsAtScriptHashDatumFieldEqualsCount' \
  'def cabolInputsAtScriptHashDatumFieldConstrTagCount' \
  'def cabolInputsAtScriptHashDatumEqualsCount' \
  'def cabolInputsAtScriptHashAssetTotalQuantity' \
  'def cabolInputsAtScriptHashLovelaceTotalQuantity' \
  'def cabolInputsAtScriptHashLovelaceAtLeastCount' \
  'lovelaceOf input.txInInfoResolved.txOutValue'
do
  if ! grep -qF -- "$expected" "$reference_inputs_script_spec"; then
    echo -e "${RED}missing reference-inputs-at-script Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$reference_inputs_script_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolScriptHash_oracle_script' \
  'opaque cabolData_expected_price_of_oracle_redeemer' \
  'opaque cabolInteger_expected_lovelace_of_oracle_redeemer' \
  'opaque cabolTokenName_asset_name_of_oracle_redeemer'
do
  if grep -qF -- "$forbidden" "$reference_inputs_script_spec"; then
    echo -e "${RED}unexpected reference-inputs-at-script Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$reference_inputs_script_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_reads_oracle_reference' \
  'REFERENCE-INPUTS AT SCRIPT-HASH ORACLE-SCRIPT COUNT EXPECTED-COUNT OF ORACLE-REDEEMER' \
  'cabolIntegerEquals (cabolInputsAtScriptHashCount cabolScriptHash_oracle_script ctx.scriptContextTxInfo.txInfoReferenceInputs) (cabolInteger_expected_count_of_oracle_redeemer ctx)' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_oracle_script 0 (cabolData_expected_price_of_oracle_redeemer ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (cabolInteger_expected_count_of_oracle_redeemer ctx)' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldConstrTagCount cabolScriptHash_oracle_script 2 (cabolInteger_expected_tag_of_oracle_redeemer ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (cabolInteger_expected_count_of_oracle_redeemer ctx)' \
  'cabolInputsAtScriptHashDatumEqualsCount cabolScriptHash_oracle_script (Data.Constr 0 [cabolData_expected_price_of_oracle_redeemer ctx' \
  'cabolIntegerEquals (cabolInputsAtScriptHashAssetTotalQuantity cabolScriptHash_oracle_script (cabolBytes_policy_id_of_oracle_redeemer ctx) (cabolTokenName_asset_name_of_oracle_redeemer ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (cabolInteger_expected_quantity_of_oracle_redeemer ctx)' \
  'cabolIntegerEquals (cabolInputsAtScriptHashLovelaceAtLeastCount cabolScriptHash_oracle_script (cabolInteger_expected_lovelace_of_oracle_redeemer ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (cabolInteger_expected_count_of_oracle_redeemer ctx)' \
  'cabolIntegerEquals (cabolInputsAtScriptHashLovelaceTotalQuantity cabolScriptHash_oracle_script ctx.scriptContextTxInfo.txInfoReferenceInputs) (cabolInteger_expected_lovelace_of_oracle_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$reference_inputs_script_theorems"; then
    echo -e "${RED}missing reference-inputs-at-script Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$reference_inputs_script_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster reference-inputs-at-script theorem fixture generation${NC}"

selected_reference_compare_src="test/contracts/blaster_selected_reference_input_compare_filter_theorem_test.cabol"
selected_reference_compare_uplc="$TMPDIR/blaster_selected_reference_input_compare_filter_theorem_test.uplc"
selected_reference_compare_project="$TMPDIR/blaster-selected-reference-input-compare-filter"
selected_reference_compare_spec="$selected_reference_compare_project/CabolBlaster/Spec.lean"
selected_reference_compare_theorems="$selected_reference_compare_project/CabolBlaster/Theorems.lean"
selected_reference_compare_manifest="$selected_reference_compare_project/manifest.json"

"$CABOL" compile "$selected_reference_compare_src" -o "$selected_reference_compare_uplc" --blaster "$selected_reference_compare_project" >/dev/null

for path in \
  "$selected_reference_compare_project/lakefile.lean" \
  "$selected_reference_compare_project/lean-toolchain" \
  "$selected_reference_compare_project/CabolBlaster.lean" \
  "$selected_reference_compare_project/artifacts/blaster_selected_reference_input_compare_filter_theorem_test.uplc" \
  "$selected_reference_compare_project/artifacts/blaster_selected_reference_input_compare_filter_theorem_test.flat" \
  "$selected_reference_compare_project/artifacts/blaster_selected_reference_input_compare_filter_theorem_test.single-cbor.hex" \
  "$selected_reference_compare_spec" \
  "$selected_reference_compare_theorems" \
  "$selected_reference_compare_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster selected-reference compare-filter artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolReferenceInput_price_feedOutputMatches (scriptHash : ScriptHash) (ctx : ScriptContext) (output : TxOut) : Bool :=' \
  'hasScriptAddress scriptHash output &&' \
  '| some (Data.I actual) =>' \
  'let expected := cabolInteger_min_price_of_lock_redeemer ctx' \
  'if actual >= expected then true else false' \
  'def cabolInteger_min_price_of_lock_redeemer (ctx : ScriptContext) : Integer :=' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolInteger_price_of_price_feed (ctx : ScriptContext) : Integer :=' \
  'match cabolReferenceInput_price_feedIntegerPathField [1] ctx with'
do
  if ! grep -qF -- "$expected" "$selected_reference_compare_spec"; then
    echo -e "${RED}missing selected-reference compare-filter Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$selected_reference_compare_spec" >&2
    exit 1
  fi
done

for unexpected in \
  'opaque cabolInteger_min_price_of_lock_redeemer' \
  'opaque cabolInteger_price_of_price_feed'
do
  if grep -qF -- "$unexpected" "$selected_reference_compare_spec"; then
    echo -e "${RED}unexpected selected-reference compare-filter Spec.lean opaque reference:${NC} $unexpected" >&2
    sed 's/^/  /' "$selected_reference_compare_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_uses_compare_filtered_reference_feed' \
  'SCRIPT ACCEPTS THEN VALIDITY-RANGE START IS AFTER PRICE OF PRICE-FEED' \
  'cabolValidityRangeStartAfter (cabolInteger_price_of_price_feed ctx) ctx' \
  '"contract": "BLASTER-SELECTED-REFERENCE-INPUT-COMPARE-FILTER-THEOREM-TEST"' \
  '"conclusion": "SCRIPT ACCEPTS THEN VALIDITY-RANGE START IS AFTER PRICE OF PRICE-FEED"' \
  '"predicates": ["VALIDITY-RANGE START IS AFTER PRICE OF PRICE-FEED"]'
do
  if ! grep -qF -- "$expected" "$selected_reference_compare_theorems" "$selected_reference_compare_manifest"; then
    echo -e "${RED}missing selected-reference compare-filter generated text:${NC} $expected" >&2
    sed 's/^/  /' "$selected_reference_compare_theorems" >&2
    sed 's/^/  /' "$selected_reference_compare_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster selected-reference compare-filter theorem fixture generation${NC}"

selected_reference_compare_predicate_src="test/contracts/blaster_selected_reference_input_compare_filter_predicate_accepts_theorem_test.cabol"
selected_reference_compare_predicate_uplc="$TMPDIR/blaster_selected_reference_input_compare_filter_predicate_accepts_theorem_test.uplc"
selected_reference_compare_predicate_project="$TMPDIR/blaster-selected-reference-input-compare-filter-predicate-accepts"
selected_reference_compare_predicate_spec="$selected_reference_compare_predicate_project/CabolBlaster/Spec.lean"
selected_reference_compare_predicate_theorems="$selected_reference_compare_predicate_project/CabolBlaster/Theorems.lean"
selected_reference_compare_predicate_manifest="$selected_reference_compare_predicate_project/manifest.json"

"$CABOL" compile "$selected_reference_compare_predicate_src" -o "$selected_reference_compare_predicate_uplc" --blaster "$selected_reference_compare_predicate_project" >/dev/null

for path in \
  "$selected_reference_compare_predicate_project/lakefile.lean" \
  "$selected_reference_compare_predicate_project/lean-toolchain" \
  "$selected_reference_compare_predicate_project/CabolBlaster.lean" \
  "$selected_reference_compare_predicate_project/artifacts/blaster_selected_reference_input_compare_filter_predicate_accepts_theorem_test.uplc" \
  "$selected_reference_compare_predicate_project/artifacts/blaster_selected_reference_input_compare_filter_predicate_accepts_theorem_test.flat" \
  "$selected_reference_compare_predicate_project/artifacts/blaster_selected_reference_input_compare_filter_predicate_accepts_theorem_test.single-cbor.hex" \
  "$selected_reference_compare_predicate_spec" \
  "$selected_reference_compare_predicate_theorems" \
  "$selected_reference_compare_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster selected-reference compare-filter predicate artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolReferenceInput_price_feedOutputMatches (scriptHash : ScriptHash) (ctx : ScriptContext) (output : TxOut) : Bool :=' \
  '| some (Data.I actual) =>' \
  'let expected := cabolInteger_min_price_of_lock_redeemer ctx' \
  'if actual >= expected then true else false' \
  'def cabolInteger_price_of_price_feed (ctx : ScriptContext) : Integer :=' \
  'match cabolReferenceInput_price_feedIntegerPathField [1] ctx with'
do
  if ! grep -qF -- "$expected" "$selected_reference_compare_predicate_spec"; then
    echo -e "${RED}missing selected-reference compare-filter predicate Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$selected_reference_compare_predicate_spec" >&2
    exit 1
  fi
done

for unexpected in \
  'opaque cabolInteger_min_price_of_lock_redeemer' \
  'opaque cabolInteger_price_of_price_feed'
do
  if grep -qF -- "$unexpected" "$selected_reference_compare_predicate_spec"; then
    echo -e "${RED}unexpected selected-reference compare-filter predicate Spec.lean opaque reference:${NC} $unexpected" >&2
    sed 's/^/  /' "$selected_reference_compare_predicate_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem selected_reference_compare_filter_predicate_implies_accepts' \
  'VALIDITY-RANGE START IS AFTER PRICE OF PRICE-FEED THEN SCRIPT ACCEPTS' \
  'cabolValidityRangeStartAfter (cabolInteger_price_of_price_feed ctx) ctx ->' \
  '"contract": "BLASTER-SELECTED-REFERENCE-INPUT-COMPARE-FILTER-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"direction": "predicates-imply-accepts"' \
  '"conclusion": "VALIDITY-RANGE START IS AFTER PRICE OF PRICE-FEED THEN SCRIPT ACCEPTS"' \
  '"predicates": ["VALIDITY-RANGE START IS AFTER PRICE OF PRICE-FEED"]'
do
  if ! grep -qF -- "$expected" "$selected_reference_compare_predicate_theorems" "$selected_reference_compare_predicate_manifest"; then
    echo -e "${RED}missing selected-reference compare-filter predicate generated text:${NC} $expected" >&2
    sed 's/^/  /' "$selected_reference_compare_predicate_theorems" >&2
    sed 's/^/  /' "$selected_reference_compare_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster selected-reference compare-filter predicate theorem fixture generation${NC}"

selected_reference_literal_src="test/contracts/blaster_selected_reference_input_literal_filter_theorem_test.cabol"
selected_reference_literal_uplc="$TMPDIR/blaster_selected_reference_input_literal_filter_theorem_test.uplc"
selected_reference_literal_project="$TMPDIR/blaster-selected-reference-input-literal-filter"
selected_reference_literal_spec="$selected_reference_literal_project/CabolBlaster/Spec.lean"
selected_reference_literal_theorems="$selected_reference_literal_project/CabolBlaster/Theorems.lean"
selected_reference_literal_manifest="$selected_reference_literal_project/manifest.json"

"$CABOL" compile "$selected_reference_literal_src" -o "$selected_reference_literal_uplc" --blaster "$selected_reference_literal_project" >/dev/null

for path in \
  "$selected_reference_literal_project/lakefile.lean" \
  "$selected_reference_literal_project/lean-toolchain" \
  "$selected_reference_literal_project/CabolBlaster.lean" \
  "$selected_reference_literal_project/artifacts/blaster_selected_reference_input_literal_filter_theorem_test.uplc" \
  "$selected_reference_literal_project/artifacts/blaster_selected_reference_input_literal_filter_theorem_test.flat" \
  "$selected_reference_literal_project/artifacts/blaster_selected_reference_input_literal_filter_theorem_test.single-cbor.hex" \
  "$selected_reference_literal_spec" \
  "$selected_reference_literal_theorems" \
  "$selected_reference_literal_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster selected-reference literal-filter artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolReferenceInput_price_feedOutputMatches (scriptHash : ScriptHash) (ctx : ScriptContext) (output : TxOut) : Bool :=' \
  'cabolReferenceInput_price_feedAssetPresentInValue ("feedface") ("price-feed") output.txOutValue' \
  '| some value => value == (Data.B "round-1")' \
  'let expected := 100' \
  'if actual >= expected then true else false' \
  '| some (Data.Constr tag _) => tag = (0)' \
  'def cabolInteger_price_of_price_feed (ctx : ScriptContext) : Integer :=' \
  'match cabolReferenceInput_price_feedIntegerPathField [1] ctx with'
do
  if ! grep -qF -- "$expected" "$selected_reference_literal_spec"; then
    echo -e "${RED}missing selected-reference literal-filter Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$selected_reference_literal_spec" >&2
    exit 1
  fi
done

for unexpected in \
  'opaque cabolBytes_feedface' \
  'opaque cabolTokenName_price_feed' \
  'opaque cabolData_round_1' \
  'opaque cabolInteger_100' \
  'opaque cabolInteger_0' \
  'opaque cabolInteger_price_of_price_feed'
do
  if grep -qF -- "$unexpected" "$selected_reference_literal_spec"; then
    echo -e "${RED}unexpected selected-reference literal-filter Spec.lean opaque reference:${NC} $unexpected" >&2
    sed 's/^/  /' "$selected_reference_literal_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_uses_literal_filtered_reference_feed' \
  'SCRIPT ACCEPTS THEN VALIDITY-RANGE START IS AFTER PRICE OF PRICE-FEED' \
  'cabolValidityRangeStartAfter (cabolInteger_price_of_price_feed ctx) ctx' \
  '"contract": "BLASTER-SELECTED-REFERENCE-INPUT-LITERAL-FILTER-THEOREM-TEST"' \
  '"conclusion": "SCRIPT ACCEPTS THEN VALIDITY-RANGE START IS AFTER PRICE OF PRICE-FEED"' \
  '"predicates": ["VALIDITY-RANGE START IS AFTER PRICE OF PRICE-FEED"]'
do
  if ! grep -qF -- "$expected" "$selected_reference_literal_theorems" "$selected_reference_literal_manifest"; then
    echo -e "${RED}missing selected-reference literal-filter generated text:${NC} $expected" >&2
    sed 's/^/  /' "$selected_reference_literal_theorems" >&2
    sed 's/^/  /' "$selected_reference_literal_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster selected-reference literal-filter theorem fixture generation${NC}"

selected_reference_function_src="test/contracts/blaster_selected_reference_input_function_filter_theorem_test.cabol"
selected_reference_function_uplc="$TMPDIR/blaster_selected_reference_input_function_filter_theorem_test.uplc"
selected_reference_function_project="$TMPDIR/blaster-selected-reference-input-function-filter"
selected_reference_function_spec="$selected_reference_function_project/CabolBlaster/Spec.lean"
selected_reference_function_theorems="$selected_reference_function_project/CabolBlaster/Theorems.lean"
selected_reference_function_manifest="$selected_reference_function_project/manifest.json"

"$CABOL" compile "$selected_reference_function_src" -o "$selected_reference_function_uplc" --blaster "$selected_reference_function_project" >/dev/null

for path in \
  "$selected_reference_function_project/lakefile.lean" \
  "$selected_reference_function_project/lean-toolchain" \
  "$selected_reference_function_project/CabolBlaster.lean" \
  "$selected_reference_function_project/artifacts/blaster_selected_reference_input_function_filter_theorem_test.uplc" \
  "$selected_reference_function_project/artifacts/blaster_selected_reference_input_function_filter_theorem_test.flat" \
  "$selected_reference_function_project/artifacts/blaster_selected_reference_input_function_filter_theorem_test.single-cbor.hex" \
  "$selected_reference_function_spec" \
  "$selected_reference_function_theorems" \
  "$selected_reference_function_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster selected-reference function-filter artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolReferenceInput_price_feedOutputMatches (scriptHash : ScriptHash) (ctx : ScriptContext) (output : TxOut) : Bool :=' \
  'cabolReferenceInput_price_feedAssetPresentInValue (cabolBytes_function_sha_256_function_integer_to_bytestring_true__8__expected_nonce_of_lock_redeemer__ ctx) (cabolTokenName_function_integer_to_bytestring_false__4__expected_asset_id_of_lock_redeemer_ ctx) output.txOutValue' \
  '| some value => value == (cabolData_function_sha_256_payload_seed_of_lock_redeemer_ ctx)' \
  'let expected := cabolInteger_function_length_bytestring_asset_name_of_lock_redeemer_ ctx' \
  'if actual >= expected then true else false' \
  'def cabolBytes_asset_name_of_lock_redeemer (ctx : ScriptContext) : CurrencySymbol :=' \
  'match cabolRedeemerBytesPathField [1] ctx with' \
  'def cabolBytes_payload_seed_of_lock_redeemer (ctx : ScriptContext) : CurrencySymbol :=' \
  'match cabolRedeemerBytesPathField [2] ctx with' \
  'def cabolInteger_expected_nonce_of_lock_redeemer (ctx : ScriptContext) : Integer :=' \
  'match cabolRedeemerIntegerPathField [3] ctx with' \
  'def cabolInteger_expected_asset_id_of_lock_redeemer (ctx : ScriptContext) : Integer :=' \
  'match cabolRedeemerIntegerPathField [4] ctx with' \
  'def cabolData_function_sha_256_payload_seed_of_lock_redeemer_ (ctx : ScriptContext) : Data :=' \
  'Data.B (sha2_256 (cabolBytes_payload_seed_of_lock_redeemer ctx))' \
  'def cabolInteger_function_length_bytestring_asset_name_of_lock_redeemer_ (ctx : ScriptContext) : Integer :=' \
  'lengthOfByteString (cabolBytes_asset_name_of_lock_redeemer ctx)' \
  'def cabolBytes_function_integer_to_bytestring_true__8__expected_nonce_of_lock_redeemer_ (ctx : ScriptContext) : CurrencySymbol :=' \
  'integerToByteString true (8) (cabolInteger_expected_nonce_of_lock_redeemer ctx)' \
  'def cabolBytes_function_sha_256_function_integer_to_bytestring_true__8__expected_nonce_of_lock_redeemer__ (ctx : ScriptContext) : CurrencySymbol :=' \
  'sha2_256 (cabolBytes_function_integer_to_bytestring_true__8__expected_nonce_of_lock_redeemer_ ctx)' \
  'def cabolTokenName_function_integer_to_bytestring_false__4__expected_asset_id_of_lock_redeemer_ (ctx : ScriptContext) : TokenName :=' \
  'integerToByteString false (4) (cabolInteger_expected_asset_id_of_lock_redeemer ctx)' \
  'def cabolData_function_integer_to_bytestring_true__8__expected_nonce_of_lock_redeemer_ (ctx : ScriptContext) : Data :=' \
  'Data.B ((match integerToByteString true (8) (cabolInteger_expected_nonce_of_lock_redeemer ctx) with' \
  '| some value => value == (cabolData_function_integer_to_bytestring_true__8__expected_nonce_of_lock_redeemer_ ctx)' \
  'def cabolInteger_price_of_price_feed (ctx : ScriptContext) : Integer :=' \
  'match cabolReferenceInput_price_feedIntegerPathField [3] ctx with'
do
  if ! grep -qF -- "$expected" "$selected_reference_function_spec"; then
    echo -e "${RED}missing selected-reference function-filter Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$selected_reference_function_spec" >&2
    exit 1
  fi
done

for unexpected in \
  'opaque cabolBytes_function_integer_to_bytestring_true__8__expected_nonce_of_lock_redeemer_' \
  'opaque cabolBytes_function_sha_256_function_integer_to_bytestring_true__8__expected_nonce_of_lock_redeemer__' \
  'opaque cabolBytes_asset_name_of_lock_redeemer' \
  'opaque cabolBytes_payload_seed_of_lock_redeemer' \
  'opaque cabolData_function_sha_256_payload_seed_of_lock_redeemer_' \
  'opaque cabolInteger_expected_nonce_of_lock_redeemer' \
  'opaque cabolInteger_expected_asset_id_of_lock_redeemer' \
  'opaque cabolTokenName_function_integer_to_bytestring_false__4__expected_asset_id_of_lock_redeemer_' \
  'opaque cabolData_function_integer_to_bytestring_true__8__expected_nonce_of_lock_redeemer_' \
  'opaque cabolInteger_function_length_bytestring_asset_name_of_lock_redeemer_' \
  'opaque cabolInteger_price_of_price_feed'
do
  if grep -qF -- "$unexpected" "$selected_reference_function_spec"; then
    echo -e "${RED}unexpected selected-reference function-filter Spec.lean opaque reference:${NC} $unexpected" >&2
    sed 's/^/  /' "$selected_reference_function_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_uses_function_filtered_reference_feed' \
  'SCRIPT ACCEPTS THEN VALIDITY-RANGE START IS AFTER PRICE OF PRICE-FEED' \
  'cabolValidityRangeStartAfter (cabolInteger_price_of_price_feed ctx) ctx' \
  '"contract": "BLASTER-SELECTED-REFERENCE-INPUT-FUNCTION-FILTER-THEOREM-TEST"' \
  '"conclusion": "SCRIPT ACCEPTS THEN VALIDITY-RANGE START IS AFTER PRICE OF PRICE-FEED"' \
  '"predicates": ["VALIDITY-RANGE START IS AFTER PRICE OF PRICE-FEED"]'
do
  if ! grep -qF -- "$expected" "$selected_reference_function_theorems" "$selected_reference_function_manifest"; then
    echo -e "${RED}missing selected-reference function-filter generated text:${NC} $expected" >&2
    sed 's/^/  /' "$selected_reference_function_theorems" >&2
    sed 's/^/  /' "$selected_reference_function_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster selected-reference function-filter theorem fixture generation${NC}"

selected_reference_whole_src="test/contracts/blaster_selected_reference_input_whole_datum_theorem_test.cabol"
selected_reference_whole_uplc="$TMPDIR/blaster_selected_reference_input_whole_datum_theorem_test.uplc"
selected_reference_whole_project="$TMPDIR/blaster-selected-reference-input-whole-datum"
selected_reference_whole_spec="$selected_reference_whole_project/CabolBlaster/Spec.lean"
selected_reference_whole_theorems="$selected_reference_whole_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$selected_reference_whole_src" -o "$selected_reference_whole_uplc" --blaster "$selected_reference_whole_project" >/dev/null

for path in \
  "$selected_reference_whole_project/lakefile.lean" \
  "$selected_reference_whole_project/lean-toolchain" \
  "$selected_reference_whole_project/CabolBlaster.lean" \
  "$selected_reference_whole_project/artifacts/blaster_selected_reference_input_whole_datum_theorem_test.uplc" \
  "$selected_reference_whole_project/artifacts/blaster_selected_reference_input_whole_datum_theorem_test.flat" \
  "$selected_reference_whole_project/artifacts/blaster_selected_reference_input_whole_datum_theorem_test.single-cbor.hex" \
  "$selected_reference_whole_spec" \
  "$selected_reference_whole_theorems" \
  "$selected_reference_whole_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster selected-reference whole-datum artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolReferenceInput_price_feedDatum (ctx : ScriptContext) : Option Data :=' \
  'def cabolData_price_feed (ctx : ScriptContext) : Data :=' \
  'match cabolReferenceInput_price_feedDatum ctx with' \
  '| some datum => datum' \
  '| none => Data.Constr 0 []'
do
  if ! grep -qF -- "$expected" "$selected_reference_whole_spec"; then
    echo -e "${RED}missing selected-reference whole-datum Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$selected_reference_whole_spec" >&2
    exit 1
  fi
done

if grep -qF -- 'opaque cabolData_price_feed' "$selected_reference_whole_spec"; then
  echo -e "${RED}unexpected selected-reference whole-datum Spec.lean opaque reference${NC}" >&2
  sed 's/^/  /' "$selected_reference_whole_spec" >&2
  exit 1
fi

for expected in \
  'theorem spend_success_uses_selected_reference_datum' \
  'CURRENT-REDEEMER IS PRICE-FEED' \
  'cabolCurrentRedeemerIs (cabolData_price_feed ctx) ctx'
do
  if ! grep -qF -- "$expected" "$selected_reference_whole_theorems"; then
    echo -e "${RED}missing selected-reference whole-datum Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$selected_reference_whole_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster selected-reference whole-datum theorem fixture generation${NC}"

selected_reference_whole_predicate_src="test/contracts/blaster_selected_reference_input_whole_datum_predicate_accepts_theorem_test.cabol"
selected_reference_whole_predicate_uplc="$TMPDIR/blaster_selected_reference_input_whole_datum_predicate_accepts_theorem_test.uplc"
selected_reference_whole_predicate_project="$TMPDIR/blaster-selected-reference-input-whole-datum-predicate-accepts"
selected_reference_whole_predicate_spec="$selected_reference_whole_predicate_project/CabolBlaster/Spec.lean"
selected_reference_whole_predicate_theorems="$selected_reference_whole_predicate_project/CabolBlaster/Theorems.lean"
selected_reference_whole_predicate_manifest="$selected_reference_whole_predicate_project/manifest.json"

"$CABOL" compile "$selected_reference_whole_predicate_src" -o "$selected_reference_whole_predicate_uplc" --blaster "$selected_reference_whole_predicate_project" >/dev/null

for path in \
  "$selected_reference_whole_predicate_project/lakefile.lean" \
  "$selected_reference_whole_predicate_project/lean-toolchain" \
  "$selected_reference_whole_predicate_project/CabolBlaster.lean" \
  "$selected_reference_whole_predicate_project/artifacts/blaster_selected_reference_input_whole_datum_predicate_accepts_theorem_test.uplc" \
  "$selected_reference_whole_predicate_project/artifacts/blaster_selected_reference_input_whole_datum_predicate_accepts_theorem_test.flat" \
  "$selected_reference_whole_predicate_project/artifacts/blaster_selected_reference_input_whole_datum_predicate_accepts_theorem_test.single-cbor.hex" \
  "$selected_reference_whole_predicate_spec" \
  "$selected_reference_whole_predicate_theorems" \
  "$selected_reference_whole_predicate_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster selected-reference whole-datum predicate artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolReferenceInput_price_feedDatum (ctx : ScriptContext) : Option Data :=' \
  'def cabolData_price_feed (ctx : ScriptContext) : Data :=' \
  'match cabolReferenceInput_price_feedDatum ctx with' \
  '| some datum => datum' \
  '| none => Data.Constr 0 []'
do
  if ! grep -qF -- "$expected" "$selected_reference_whole_predicate_spec"; then
    echo -e "${RED}missing selected-reference whole-datum predicate Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$selected_reference_whole_predicate_spec" >&2
    exit 1
  fi
done

if grep -qF -- 'opaque cabolData_price_feed' "$selected_reference_whole_predicate_spec"; then
  echo -e "${RED}unexpected selected-reference whole-datum predicate Spec.lean opaque reference${NC}" >&2
  sed 's/^/  /' "$selected_reference_whole_predicate_spec" >&2
  exit 1
fi

for expected in \
  'theorem selected_reference_datum_predicate_implies_accepts' \
  'CURRENT-REDEEMER IS PRICE-FEED THEN SCRIPT ACCEPTS' \
  'cabolCurrentRedeemerIs (cabolData_price_feed ctx) ctx ->' \
  '"contract": "BLASTER-SELECTED-REFERENCE-INPUT-WHOLE-DATUM-PREDICATE-ACCEPTS-THEOREM-TEST"' \
  '"conclusion": "CURRENT-REDEEMER IS PRICE-FEED THEN SCRIPT ACCEPTS"' \
  '"predicates": ["CURRENT-REDEEMER IS PRICE-FEED"]'
do
  if ! grep -qF -- "$expected" "$selected_reference_whole_predicate_theorems" "$selected_reference_whole_predicate_manifest"; then
    echo -e "${RED}missing selected-reference whole-datum predicate generated text:${NC} $expected" >&2
    sed 's/^/  /' "$selected_reference_whole_predicate_theorems" >&2
    sed 's/^/  /' "$selected_reference_whole_predicate_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster selected-reference whole-datum predicate theorem fixture generation${NC}"

spending_utxo_src="test/contracts/blaster_spending_utxo_theorem_test.cabol"
spending_utxo_uplc="$TMPDIR/blaster_spending_utxo_theorem_test.uplc"
spending_utxo_project="$TMPDIR/blaster-spending-utxo"
spending_utxo_spec="$spending_utxo_project/CabolBlaster/Spec.lean"
spending_utxo_theorems="$spending_utxo_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$spending_utxo_src" -o "$spending_utxo_uplc" --blaster "$spending_utxo_project" >/dev/null

for path in \
  "$spending_utxo_project/lakefile.lean" \
  "$spending_utxo_project/lean-toolchain" \
  "$spending_utxo_project/CabolBlaster.lean" \
  "$spending_utxo_project/artifacts/blaster_spending_utxo_theorem_test.uplc" \
  "$spending_utxo_project/artifacts/blaster_spending_utxo_theorem_test.flat" \
  "$spending_utxo_project/artifacts/blaster_spending_utxo_theorem_test.single-cbor.hex" \
  "$spending_utxo_spec" \
  "$spending_utxo_theorems" \
  "$spending_utxo_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster spending-utxo artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolUtxoRef_expected_utxo_of_spend_redeemer' \
  'match cabolRedeemerTxOutRefPathField [0] ctx with' \
  'def cabolCurrentSpendingUtxoIs' \
  '| .SpendingScript ref _ => ref = expected'
do
  if ! grep -qF -- "$expected" "$spending_utxo_spec"; then
    echo -e "${RED}missing spending-utxo Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$spending_utxo_spec" >&2
    exit 1
  fi
done

if grep -qF -- 'opaque cabolUtxoRef_expected_utxo_of_spend_redeemer' "$spending_utxo_spec"; then
  echo -e "${RED}unexpected spending-utxo Spec.lean opaque reference${NC}" >&2
  sed 's/^/  /' "$spending_utxo_spec" >&2
  exit 1
fi

for expected in \
  'theorem spend_success_uses_expected_utxo' \
  'cabolCurrentSpendingUtxoIs (cabolUtxoRef_expected_utxo_of_spend_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$spending_utxo_theorems"; then
    echo -e "${RED}missing spending-utxo Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$spending_utxo_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster spending-utxo theorem fixture generation${NC}"

spending_utxo_accepts_src="test/contracts/blaster_spending_utxo_accepts_theorem_test.cabol"
spending_utxo_accepts_uplc="$TMPDIR/blaster_spending_utxo_accepts_theorem_test.uplc"
spending_utxo_accepts_project="$TMPDIR/blaster-spending-utxo-accepts"
spending_utxo_accepts_spec="$spending_utxo_accepts_project/CabolBlaster/Spec.lean"
spending_utxo_accepts_theorems="$spending_utxo_accepts_project/CabolBlaster/Theorems.lean"
spending_utxo_accepts_manifest="$spending_utxo_accepts_project/manifest.json"

"$CABOL" compile "$spending_utxo_accepts_src" -o "$spending_utxo_accepts_uplc" --blaster "$spending_utxo_accepts_project" >/dev/null

for path in \
  "$spending_utxo_accepts_project/lakefile.lean" \
  "$spending_utxo_accepts_project/lean-toolchain" \
  "$spending_utxo_accepts_project/CabolBlaster.lean" \
  "$spending_utxo_accepts_project/artifacts/blaster_spending_utxo_accepts_theorem_test.uplc" \
  "$spending_utxo_accepts_project/artifacts/blaster_spending_utxo_accepts_theorem_test.flat" \
  "$spending_utxo_accepts_project/artifacts/blaster_spending_utxo_accepts_theorem_test.single-cbor.hex" \
  "$spending_utxo_accepts_spec" \
  "$spending_utxo_accepts_theorems" \
  "$spending_utxo_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster spending-utxo accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolUtxoRef_expected_utxo : TxOutRef := { txOutRefId := { data := String.mk [' \
  'def cabolUtxoRef_function_constr_data_0__function_list_data_function_b_data_expected_tx_id___function_i_data_1___' \
  'def cabolCurrentSpendingUtxoIs' \
  '| .SpendingScript ref _ => ref = expected'
do
  if ! grep -qF -- "$expected" "$spending_utxo_accepts_spec"; then
    echo -e "${RED}missing spending-utxo accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$spending_utxo_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spending_utxo_implies_accepts' \
  'cabolCurrentSpendingUtxoIs cabolUtxoRef_expected_utxo ctx' \
  'theorem spending_function_utxo_implies_accepts' \
  'CURRENT-SPENDING-UTXO IS FUNCTION CONSTR-DATA(0, FUNCTION LIST-DATA(FUNCTION B-DATA(EXPECTED-TX-ID), FUNCTION I-DATA(1))) THEN SCRIPT ACCEPTS' \
  'cabolCurrentSpendingUtxoIs (cabolUtxoRef_function_constr_data_0__function_list_data_function_b_data_expected_tx_id___function_i_data_1___ ctx) ctx' \
  'isSuccessful (applied_blaster_spending_utxo_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$spending_utxo_accepts_theorems"; then
    echo -e "${RED}missing spending-utxo accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$spending_utxo_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-SPENDING-UTXO-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_spending_utxo_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["SPENDING-UTXO-IMPLIES-ACCEPTS", "SPENDING-FUNCTION-UTXO-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$spending_utxo_accepts_manifest"; then
    echo -e "${RED}missing spending-utxo accepts manifest text:${NC} $expected" >&2
    sed 's/^/  /' "$spending_utxo_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster spending-utxo accepts theorem fixture generation${NC}"

outputs_script_src="test/contracts/blaster_outputs_at_script_theorem_test.cabol"
outputs_script_uplc="$TMPDIR/blaster_outputs_at_script_theorem_test.uplc"
outputs_script_project="$TMPDIR/blaster-outputs-at-script"
outputs_script_spec="$outputs_script_project/CabolBlaster/Spec.lean"
outputs_script_theorems="$outputs_script_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$outputs_script_src" -o "$outputs_script_uplc" --blaster "$outputs_script_project" >/dev/null

for path in \
  "$outputs_script_project/lakefile.lean" \
  "$outputs_script_project/lean-toolchain" \
  "$outputs_script_project/CabolBlaster.lean" \
  "$outputs_script_project/artifacts/blaster_outputs_at_script_theorem_test.uplc" \
  "$outputs_script_project/artifacts/blaster_outputs_at_script_theorem_test.flat" \
  "$outputs_script_project/artifacts/blaster_outputs_at_script_theorem_test.single-cbor.hex" \
  "$outputs_script_spec" \
  "$outputs_script_theorems" \
  "$outputs_script_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster outputs-at-script artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolOutputsAtScriptHashCount' \
  'if hasScriptAddress scriptHash output then 1 else 0'
do
  if ! grep -qF -- "$expected" "$outputs_script_spec"; then
    echo -e "${RED}missing outputs-at-script Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$outputs_script_spec" >&2
    exit 1
  fi
done

if grep -qF -- 'opaque cabolScriptHash_pool_script' "$outputs_script_spec"; then
  echo -e "${RED}unexpected outputs-at-script Spec.lean opaque reference${NC}" >&2
  sed 's/^/  /' "$outputs_script_spec" >&2
  exit 1
fi

for expected in \
  'theorem spend_success_preserves_pool_output' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashCount cabolScriptHash_pool_script ctx.scriptContextTxInfo.txInfoOutputs) (1)'
do
  if ! grep -qF -- "$expected" "$outputs_script_theorems"; then
    echo -e "${RED}missing outputs-at-script Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$outputs_script_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster outputs-at-script theorem fixture generation${NC}"

outputs_datum_src="test/contracts/blaster_outputs_at_script_datum_field_theorem_test.cabol"
outputs_datum_uplc="$TMPDIR/blaster_outputs_at_script_datum_field_theorem_test.uplc"
outputs_datum_project="$TMPDIR/blaster-outputs-at-script-datum-field"
outputs_datum_spec="$outputs_datum_project/CabolBlaster/Spec.lean"
outputs_datum_theorems="$outputs_datum_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$outputs_datum_src" -o "$outputs_datum_uplc" --blaster "$outputs_datum_project" >/dev/null

for path in \
  "$outputs_datum_project/lakefile.lean" \
  "$outputs_datum_project/lean-toolchain" \
  "$outputs_datum_project/CabolBlaster.lean" \
  "$outputs_datum_project/artifacts/blaster_outputs_at_script_datum_field_theorem_test.uplc" \
  "$outputs_datum_project/artifacts/blaster_outputs_at_script_datum_field_theorem_test.flat" \
  "$outputs_datum_project/artifacts/blaster_outputs_at_script_datum_field_theorem_test.single-cbor.hex" \
  "$outputs_datum_spec" \
  "$outputs_datum_theorems" \
  "$outputs_datum_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster outputs-at-script datum-field artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolData_expected_owner_of_pool_redeemer (ctx : ScriptContext) : Data :=' \
  'match cabolRedeemerPathField [0] ctx with' \
  'def cabolInteger_expected_count_of_pool_redeemer (ctx : ScriptContext) : Integer :=' \
  'match cabolRedeemerIntegerPathField [1] ctx with' \
  'def cabolOutputInlineDatumFieldEquals (idx : Nat) (expected : Data) (output : TxOut) : Bool :=' \
  '| .OutputDatum (Data.Constr _ fields) =>' \
  'def cabolOutputsAtScriptHashDatumFieldEqualsCount'
do
  if ! grep -qF -- "$expected" "$outputs_datum_spec"; then
    echo -e "${RED}missing outputs-at-script datum-field Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$outputs_datum_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolScriptHash_pool_script' \
  'opaque cabolData_expected_owner_of_pool_redeemer' \
  'opaque cabolInteger_expected_count_of_pool_redeemer'
do
  if grep -qF -- "$forbidden" "$outputs_datum_spec"; then
    echo -e "${RED}unexpected outputs-at-script datum-field Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$outputs_datum_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_preserves_pool_datum_owner' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldEqualsCount cabolScriptHash_pool_script 0 (cabolData_expected_owner_of_pool_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_expected_count_of_pool_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$outputs_datum_theorems"; then
    echo -e "${RED}missing outputs-at-script datum-field Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$outputs_datum_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster outputs-at-script datum-field theorem fixture generation${NC}"

outputs_datum_from_src="test/contracts/blaster_outputs_at_script_datum_from_theorem_test.cabol"
outputs_datum_from_uplc="$TMPDIR/blaster_outputs_at_script_datum_from_theorem_test.uplc"
outputs_datum_from_project="$TMPDIR/blaster-outputs-at-script-datum-from"
outputs_datum_from_spec="$outputs_datum_from_project/CabolBlaster/Spec.lean"
outputs_datum_from_theorems="$outputs_datum_from_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$outputs_datum_from_src" -o "$outputs_datum_from_uplc" --blaster "$outputs_datum_from_project" >/dev/null

for path in \
  "$outputs_datum_from_project/lakefile.lean" \
  "$outputs_datum_from_project/lean-toolchain" \
  "$outputs_datum_from_project/CabolBlaster.lean" \
  "$outputs_datum_from_project/artifacts/blaster_outputs_at_script_datum_from_theorem_test.uplc" \
  "$outputs_datum_from_project/artifacts/blaster_outputs_at_script_datum_from_theorem_test.flat" \
  "$outputs_datum_from_project/artifacts/blaster_outputs_at_script_datum_from_theorem_test.single-cbor.hex" \
  "$outputs_datum_from_spec" \
  "$outputs_datum_from_theorems" \
  "$outputs_datum_from_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster outputs-at-script datum-from artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolData_next_reserve_a_of_pool_redeemer (ctx : ScriptContext) : Data :=' \
  'match cabolRedeemerPathField [0] ctx with' \
  'def cabolInteger_expected_count_of_pool_redeemer (ctx : ScriptContext) : Integer :=' \
  'match cabolRedeemerIntegerPathField [1] ctx with' \
  'def cabolOutputInlineDatumEquals (expected : Data) (output : TxOut) : Bool :=' \
  '| .OutputDatum actual => actual == expected' \
  'def cabolOutputsAtScriptHashDatumEqualsCount'
do
  if ! grep -qF -- "$expected" "$outputs_datum_from_spec"; then
    echo -e "${RED}missing outputs-at-script datum-from Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$outputs_datum_from_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolScriptHash_pool_script' \
  'opaque cabolData_next_reserve_a_of_pool_redeemer' \
  'opaque cabolInteger_expected_count_of_pool_redeemer'
do
  if grep -qF -- "$forbidden" "$outputs_datum_from_spec"; then
    echo -e "${RED}unexpected outputs-at-script datum-from Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$outputs_datum_from_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_preserves_pool_datum' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM FROM POOL-DATUM REPLACING RESERVE-A BY NEXT-RESERVE-A OF POOL-REDEEMER COUNT EXPECTED-COUNT OF POOL-REDEEMER' \
  'cabolOutputsAtScriptHashDatumEqualsCount cabolScriptHash_pool_script (Data.Constr 0 [cabolData_next_reserve_a_of_pool_redeemer ctx, (match cabolDatumBytesPathField [1] ctx with' \
  'ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_expected_count_of_pool_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$outputs_datum_from_theorems"; then
    echo -e "${RED}missing outputs-at-script datum-from Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$outputs_datum_from_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster outputs-at-script datum-from theorem fixture generation${NC}"

inputs_datum_from_src="test/contracts/blaster_inputs_at_script_datum_from_theorem_test.cabol"
inputs_datum_from_uplc="$TMPDIR/blaster_inputs_at_script_datum_from_theorem_test.uplc"
inputs_datum_from_project="$TMPDIR/blaster-inputs-at-script-datum-from"
inputs_datum_from_spec="$inputs_datum_from_project/CabolBlaster/Spec.lean"
inputs_datum_from_theorems="$inputs_datum_from_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$inputs_datum_from_src" -o "$inputs_datum_from_uplc" --blaster "$inputs_datum_from_project" >/dev/null

for path in \
  "$inputs_datum_from_project/lakefile.lean" \
  "$inputs_datum_from_project/lean-toolchain" \
  "$inputs_datum_from_project/CabolBlaster.lean" \
  "$inputs_datum_from_project/artifacts/blaster_inputs_at_script_datum_from_theorem_test.uplc" \
  "$inputs_datum_from_project/artifacts/blaster_inputs_at_script_datum_from_theorem_test.flat" \
  "$inputs_datum_from_project/artifacts/blaster_inputs_at_script_datum_from_theorem_test.single-cbor.hex" \
  "$inputs_datum_from_spec" \
  "$inputs_datum_from_theorems" \
  "$inputs_datum_from_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster inputs-at-script datum-from artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolData_previous_reserve_a_of_pool_redeemer (ctx : ScriptContext) : Data :=' \
  'match cabolRedeemerPathField [0] ctx with' \
  'def cabolInteger_expected_count_of_pool_redeemer (ctx : ScriptContext) : Integer :=' \
  'match cabolRedeemerIntegerPathField [1] ctx with' \
  'def cabolOutputInlineDatumEquals (expected : Data) (output : TxOut) : Bool :=' \
  'def cabolInputsAtScriptHashDatumEqualsCount' \
  'cabolOutputInlineDatumEquals expected input.txInInfoResolved'
do
  if ! grep -qF -- "$expected" "$inputs_datum_from_spec"; then
    echo -e "${RED}missing inputs-at-script datum-from Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$inputs_datum_from_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolScriptHash_pool_script' \
  'opaque cabolData_previous_reserve_a_of_pool_redeemer' \
  'opaque cabolInteger_expected_count_of_pool_redeemer'
do
  if grep -qF -- "$forbidden" "$inputs_datum_from_spec"; then
    echo -e "${RED}unexpected inputs-at-script datum-from Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$inputs_datum_from_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_consumes_pool_datum' \
  'INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM FROM POOL-DATUM REPLACING RESERVE-A BY PREVIOUS-RESERVE-A OF POOL-REDEEMER COUNT EXPECTED-COUNT OF POOL-REDEEMER' \
  'cabolInputsAtScriptHashDatumEqualsCount cabolScriptHash_pool_script (Data.Constr 0 [cabolData_previous_reserve_a_of_pool_redeemer ctx, (match cabolDatumBytesPathField [1] ctx with' \
  'ctx.scriptContextTxInfo.txInfoInputs) (cabolInteger_expected_count_of_pool_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$inputs_datum_from_theorems"; then
    echo -e "${RED}missing inputs-at-script datum-from Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$inputs_datum_from_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster inputs-at-script datum-from theorem fixture generation${NC}"

outputs_datum_tag_src="test/contracts/blaster_outputs_at_script_datum_field_tag_theorem_test.cabol"
outputs_datum_tag_uplc="$TMPDIR/blaster_outputs_at_script_datum_field_tag_theorem_test.uplc"
outputs_datum_tag_project="$TMPDIR/blaster-outputs-at-script-datum-field-tag"
outputs_datum_tag_spec="$outputs_datum_tag_project/CabolBlaster/Spec.lean"
outputs_datum_tag_theorems="$outputs_datum_tag_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$outputs_datum_tag_src" -o "$outputs_datum_tag_uplc" --blaster "$outputs_datum_tag_project" >/dev/null

for path in \
  "$outputs_datum_tag_project/lakefile.lean" \
  "$outputs_datum_tag_project/lean-toolchain" \
  "$outputs_datum_tag_project/CabolBlaster.lean" \
  "$outputs_datum_tag_project/artifacts/blaster_outputs_at_script_datum_field_tag_theorem_test.uplc" \
  "$outputs_datum_tag_project/artifacts/blaster_outputs_at_script_datum_field_tag_theorem_test.flat" \
  "$outputs_datum_tag_project/artifacts/blaster_outputs_at_script_datum_field_tag_theorem_test.single-cbor.hex" \
  "$outputs_datum_tag_spec" \
  "$outputs_datum_tag_theorems" \
  "$outputs_datum_tag_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster outputs-at-script datum-field-tag artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolInteger_expected_owner_tag_of_pool_redeemer (ctx : ScriptContext) : Integer :=' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolInteger_expected_count_of_pool_redeemer (ctx : ScriptContext) : Integer :=' \
  'match cabolRedeemerIntegerPathField [1] ctx with' \
  'def cabolOutputInlineDatumFieldConstrTagIs (idx : Nat) (expected : Integer) (output : TxOut) : Bool :=' \
  '| some (Data.Constr tag _) => tag = expected' \
  'def cabolOutputsAtScriptHashDatumFieldConstrTagCount'
do
  if ! grep -qF -- "$expected" "$outputs_datum_tag_spec"; then
    echo -e "${RED}missing outputs-at-script datum-field-tag Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$outputs_datum_tag_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolScriptHash_pool_script' \
  'opaque cabolInteger_expected_owner_tag_of_pool_redeemer' \
  'opaque cabolInteger_expected_count_of_pool_redeemer'
do
  if grep -qF -- "$forbidden" "$outputs_datum_tag_spec"; then
    echo -e "${RED}unexpected outputs-at-script datum-field-tag Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$outputs_datum_tag_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_preserves_pool_datum_owner_shape' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldConstrTagCount cabolScriptHash_pool_script 0 (cabolInteger_expected_owner_tag_of_pool_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_expected_count_of_pool_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$outputs_datum_tag_theorems"; then
    echo -e "${RED}missing outputs-at-script datum-field-tag Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$outputs_datum_tag_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster outputs-at-script datum-field-tag theorem fixture generation${NC}"

outputs_datum_hash_src="test/contracts/blaster_outputs_at_script_datum_hash_theorem_test.cabol"
outputs_datum_hash_uplc="$TMPDIR/blaster_outputs_at_script_datum_hash_theorem_test.uplc"
outputs_datum_hash_project="$TMPDIR/blaster-outputs-at-script-datum-hash"
outputs_datum_hash_spec="$outputs_datum_hash_project/CabolBlaster/Spec.lean"
outputs_datum_hash_theorems="$outputs_datum_hash_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$outputs_datum_hash_src" -o "$outputs_datum_hash_uplc" --blaster "$outputs_datum_hash_project" >/dev/null

for path in \
  "$outputs_datum_hash_project/lakefile.lean" \
  "$outputs_datum_hash_project/lean-toolchain" \
  "$outputs_datum_hash_project/CabolBlaster.lean" \
  "$outputs_datum_hash_project/artifacts/blaster_outputs_at_script_datum_hash_theorem_test.uplc" \
  "$outputs_datum_hash_project/artifacts/blaster_outputs_at_script_datum_hash_theorem_test.flat" \
  "$outputs_datum_hash_project/artifacts/blaster_outputs_at_script_datum_hash_theorem_test.single-cbor.hex" \
  "$outputs_datum_hash_spec" \
  "$outputs_datum_hash_theorems" \
  "$outputs_datum_hash_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster outputs-at-script datum-hash artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolDatumHash_expected_datum_hash_of_pool_redeemer (ctx : ScriptContext) : DatumHash :=' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolInteger_expected_count_of_pool_redeemer (ctx : ScriptContext) : Integer :=' \
  'match cabolRedeemerIntegerPathField [1] ctx with' \
  'def cabolOutputDatumHashIs (expected : DatumHash) (output : TxOut) : Bool :=' \
  '| .OutputDatumHash actual => actual = expected' \
  'def cabolOutputsAtScriptHashDatumHashCount'
do
  if ! grep -qF -- "$expected" "$outputs_datum_hash_spec"; then
    echo -e "${RED}missing outputs-at-script datum-hash Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$outputs_datum_hash_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolScriptHash_pool_script' \
  'opaque cabolDatumHash_expected_datum_hash_of_pool_redeemer' \
  'opaque cabolInteger_expected_count_of_pool_redeemer'
do
  if grep -qF -- "$forbidden" "$outputs_datum_hash_spec"; then
    echo -e "${RED}unexpected outputs-at-script datum-hash Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$outputs_datum_hash_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_preserves_pool_datum_hash' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumHashCount cabolScriptHash_pool_script (cabolDatumHash_expected_datum_hash_of_pool_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_expected_count_of_pool_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$outputs_datum_hash_theorems"; then
    echo -e "${RED}missing outputs-at-script datum-hash Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$outputs_datum_hash_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster outputs-at-script datum-hash theorem fixture generation${NC}"

outputs_selected_datum_hash_src="test/contracts/blaster_outputs_at_script_selected_datum_hash_theorem_test.cabol"
outputs_selected_datum_hash_uplc="$TMPDIR/blaster_outputs_at_script_selected_datum_hash_theorem_test.uplc"
outputs_selected_datum_hash_project="$TMPDIR/blaster-outputs-at-script-selected-datum-hash"
outputs_selected_datum_hash_spec="$outputs_selected_datum_hash_project/CabolBlaster/Spec.lean"
outputs_selected_datum_hash_theorems="$outputs_selected_datum_hash_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$outputs_selected_datum_hash_src" -o "$outputs_selected_datum_hash_uplc" --blaster "$outputs_selected_datum_hash_project" >/dev/null

for path in \
  "$outputs_selected_datum_hash_project/lakefile.lean" \
  "$outputs_selected_datum_hash_project/lean-toolchain" \
  "$outputs_selected_datum_hash_project/CabolBlaster.lean" \
  "$outputs_selected_datum_hash_project/artifacts/blaster_outputs_at_script_selected_datum_hash_theorem_test.uplc" \
  "$outputs_selected_datum_hash_project/artifacts/blaster_outputs_at_script_selected_datum_hash_theorem_test.flat" \
  "$outputs_selected_datum_hash_project/artifacts/blaster_outputs_at_script_selected_datum_hash_theorem_test.single-cbor.hex" \
  "$outputs_selected_datum_hash_spec" \
  "$outputs_selected_datum_hash_theorems" \
  "$outputs_selected_datum_hash_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster outputs-at-script selected-datum-hash artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolDatumHash_expected_datum_hash : DatumHash :=' \
  '{ data := String.mk [Char.ofUInt8' \
  'def cabolOutputDatumHashIs (expected : DatumHash) (output : TxOut) : Bool :=' \
  'def cabolOutputsAtScriptHashDatumHashCount'
do
  if ! grep -qF -- "$expected" "$outputs_selected_datum_hash_spec"; then
    echo -e "${RED}missing outputs-at-script selected-datum-hash Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$outputs_selected_datum_hash_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolScriptHash_pool_script' \
  'opaque cabolDatumHash_expected_datum_hash' \
  'opaque cabolInteger_1'
do
  if grep -qF -- "$forbidden" "$outputs_selected_datum_hash_spec"; then
    echo -e "${RED}unexpected outputs-at-script selected-datum-hash Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$outputs_selected_datum_hash_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_preserves_selected_datum_hash' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumHashCount cabolScriptHash_pool_script (cabolDatumHash_expected_datum_hash) ctx.scriptContextTxInfo.txInfoOutputs) (1)'
do
  if ! grep -qF -- "$expected" "$outputs_selected_datum_hash_theorems"; then
    echo -e "${RED}missing outputs-at-script selected-datum-hash Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$outputs_selected_datum_hash_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster outputs-at-script selected-datum-hash theorem fixture generation${NC}"

inputs_ref_datum_hash_src="test/contracts/blaster_inputs_reference_inputs_at_script_datum_hash_theorem_test.cabol"
inputs_ref_datum_hash_uplc="$TMPDIR/blaster_inputs_reference_inputs_at_script_datum_hash_theorem_test.uplc"
inputs_ref_datum_hash_project="$TMPDIR/blaster-inputs-reference-inputs-at-script-datum-hash"
inputs_ref_datum_hash_spec="$inputs_ref_datum_hash_project/CabolBlaster/Spec.lean"
inputs_ref_datum_hash_theorems="$inputs_ref_datum_hash_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$inputs_ref_datum_hash_src" -o "$inputs_ref_datum_hash_uplc" --blaster "$inputs_ref_datum_hash_project" >/dev/null

for path in \
  "$inputs_ref_datum_hash_project/lakefile.lean" \
  "$inputs_ref_datum_hash_project/lean-toolchain" \
  "$inputs_ref_datum_hash_project/CabolBlaster.lean" \
  "$inputs_ref_datum_hash_project/artifacts/blaster_inputs_reference_inputs_at_script_datum_hash_theorem_test.uplc" \
  "$inputs_ref_datum_hash_project/artifacts/blaster_inputs_reference_inputs_at_script_datum_hash_theorem_test.flat" \
  "$inputs_ref_datum_hash_project/artifacts/blaster_inputs_reference_inputs_at_script_datum_hash_theorem_test.single-cbor.hex" \
  "$inputs_ref_datum_hash_spec" \
  "$inputs_ref_datum_hash_theorems" \
  "$inputs_ref_datum_hash_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster inputs/reference-inputs datum-hash artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolDatumHash_expected_datum_hash_of_pool_redeemer (ctx : ScriptContext) : DatumHash :=' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolInteger_expected_count_of_pool_redeemer (ctx : ScriptContext) : Integer :=' \
  'match cabolRedeemerIntegerPathField [1] ctx with' \
  'def cabolOutputDatumHashIs (expected : DatumHash) (output : TxOut) : Bool :=' \
  'def cabolInputsAtScriptHashDatumHashCount' \
  'cabolOutputDatumHashIs expected input.txInInfoResolved'
do
  if ! grep -qF -- "$expected" "$inputs_ref_datum_hash_spec"; then
    echo -e "${RED}missing inputs/reference-inputs datum-hash Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$inputs_ref_datum_hash_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolScriptHash_pool_script' \
  'opaque cabolDatumHash_expected_datum_hash_of_pool_redeemer' \
  'opaque cabolInteger_expected_count_of_pool_redeemer'
do
  if grep -qF -- "$forbidden" "$inputs_ref_datum_hash_spec"; then
    echo -e "${RED}unexpected inputs/reference-inputs datum-hash Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$inputs_ref_datum_hash_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_sees_input_datum_hashes' \
  'INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-HASH EXPECTED-DATUM-HASH OF POOL-REDEEMER COUNT EXPECTED-COUNT OF POOL-REDEEMER' \
  'REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT WITH DATUM-HASH EXPECTED-DATUM-HASH OF POOL-REDEEMER COUNT EXPECTED-COUNT OF POOL-REDEEMER' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumHashCount cabolScriptHash_pool_script (cabolDatumHash_expected_datum_hash_of_pool_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (cabolInteger_expected_count_of_pool_redeemer ctx)' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumHashCount cabolScriptHash_pool_script (cabolDatumHash_expected_datum_hash_of_pool_redeemer ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (cabolInteger_expected_count_of_pool_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$inputs_ref_datum_hash_theorems"; then
    echo -e "${RED}missing inputs/reference-inputs datum-hash Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$inputs_ref_datum_hash_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster inputs/reference-inputs datum-hash theorem fixture generation${NC}"

outputs_asset_src="test/contracts/blaster_outputs_at_script_asset_theorem_test.cabol"
outputs_asset_uplc="$TMPDIR/blaster_outputs_at_script_asset_theorem_test.uplc"
outputs_asset_project="$TMPDIR/blaster-outputs-at-script-asset"
outputs_asset_spec="$outputs_asset_project/CabolBlaster/Spec.lean"
outputs_asset_theorems="$outputs_asset_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$outputs_asset_src" -o "$outputs_asset_uplc" --blaster "$outputs_asset_project" >/dev/null

for path in \
  "$outputs_asset_project/lakefile.lean" \
  "$outputs_asset_project/lean-toolchain" \
  "$outputs_asset_project/CabolBlaster.lean" \
  "$outputs_asset_project/artifacts/blaster_outputs_at_script_asset_theorem_test.uplc" \
  "$outputs_asset_project/artifacts/blaster_outputs_at_script_asset_theorem_test.flat" \
  "$outputs_asset_project/artifacts/blaster_outputs_at_script_asset_theorem_test.single-cbor.hex" \
  "$outputs_asset_spec" \
  "$outputs_asset_theorems" \
  "$outputs_asset_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster outputs-at-script asset artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolTokenName_expected_asset_name_of_pool_redeemer (ctx : ScriptContext) : TokenName :=' \
  'def cabolInteger_expected_lovelace_of_pool_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolOutputsAtScriptHashAssetTotalQuantity' \
  'cabolAssetQuantityInValue cs name output.txOutValue' \
  'def cabolOutputsAtScriptHashLovelaceTotalQuantity' \
  'def cabolOutputsAtScriptHashLovelaceAtLeastCount' \
  'lovelaceOf output.txOutValue'
do
  if ! grep -qF -- "$expected" "$outputs_asset_spec"; then
    echo -e "${RED}missing outputs-at-script asset Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$outputs_asset_spec" >&2
    exit 1
  fi
done

if grep -qF -- 'opaque cabolTokenName_expected_asset_name_of_pool_redeemer' "$outputs_asset_spec"; then
  echo -e "${RED}unexpected outputs-at-script asset Spec.lean opaque token-name reference${NC}" >&2
  sed 's/^/  /' "$outputs_asset_spec" >&2
  exit 1
fi
if grep -qF -- 'opaque cabolInteger_expected_lovelace_of_pool_redeemer' "$outputs_asset_spec"; then
  echo -e "${RED}unexpected outputs-at-script asset Spec.lean opaque lovelace reference${NC}" >&2
  sed 's/^/  /' "$outputs_asset_spec" >&2
  exit 1
fi

for expected in \
  'theorem spend_success_preserves_pool_asset' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashAssetTotalQuantity cabolScriptHash_pool_script (cabolBytes_expected_policy_id_of_pool_redeemer ctx) (cabolTokenName_expected_asset_name_of_pool_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_expected_quantity_of_pool_redeemer ctx)' \
  'theorem spend_success_preserves_pool_lovelace' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashLovelaceTotalQuantity cabolScriptHash_pool_script ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_expected_lovelace_of_pool_redeemer ctx)' \
  'theorem spend_success_preserves_pool_min_lovelace' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashLovelaceAtLeastCount cabolScriptHash_pool_script (cabolInteger_expected_lovelace_of_pool_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (1)'
do
  if ! grep -qF -- "$expected" "$outputs_asset_theorems"; then
    echo -e "${RED}missing outputs-at-script asset Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$outputs_asset_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster outputs-at-script asset theorem fixture generation${NC}"

utxo_asset_count_src="test/contracts/blaster_utxo_asset_count_theorem_test.cabol"
utxo_asset_count_uplc="$TMPDIR/blaster_utxo_asset_count_theorem_test.uplc"
utxo_asset_count_project="$TMPDIR/blaster-utxo-asset-count"
utxo_asset_count_spec="$utxo_asset_count_project/CabolBlaster/Spec.lean"
utxo_asset_count_theorems="$utxo_asset_count_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$utxo_asset_count_src" -o "$utxo_asset_count_uplc" --blaster "$utxo_asset_count_project" >/dev/null

for path in \
  "$utxo_asset_count_project/lakefile.lean" \
  "$utxo_asset_count_project/lean-toolchain" \
  "$utxo_asset_count_project/CabolBlaster.lean" \
  "$utxo_asset_count_project/artifacts/blaster_utxo_asset_count_theorem_test.uplc" \
  "$utxo_asset_count_project/artifacts/blaster_utxo_asset_count_theorem_test.flat" \
  "$utxo_asset_count_project/artifacts/blaster_utxo_asset_count_theorem_test.single-cbor.hex" \
  "$utxo_asset_count_spec" \
  "$utxo_asset_count_theorems" \
  "$utxo_asset_count_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster UTxO asset-count artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_pool_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolBytes_expected_policy_id_of_sale_redeemer (ctx : ScriptContext) : CurrencySymbol :=' \
  'def cabolTokenName_expected_asset_name_of_sale_redeemer (ctx : ScriptContext) : TokenName :=' \
  'def cabolInteger_expected_count_of_sale_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolData_owner_address_of_sale_datum (ctx : ScriptContext) : Data :=' \
  'def cabolAssetPresentInTokens' \
  'def cabolAssetPresentInValue' \
  'def cabolInputsAtScriptHashAssetCount' \
  'def cabolOutputsAtScriptHashAssetCount' \
  'def cabolInputsAtAddressAssetCount' \
  'def cabolOutputsAtAddressAssetCount'
do
  if ! grep -qF -- "$expected" "$utxo_asset_count_spec"; then
    echo -e "${RED}missing UTxO asset-count Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$utxo_asset_count_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolBytes_expected_policy_id_of_sale_redeemer' \
  'opaque cabolTokenName_expected_asset_name_of_sale_redeemer' \
  'opaque cabolInteger_expected_count_of_sale_redeemer' \
  'opaque cabolData_owner_address_of_sale_datum'
do
  if grep -qF -- "$forbidden" "$utxo_asset_count_spec"; then
    echo -e "${RED}unexpected UTxO asset-count Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$utxo_asset_count_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_sees_matching_asset_utxos' \
  'INPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET EXPECTED-POLICY-ID OF SALE-REDEEMER EXPECTED-ASSET-NAME OF SALE-REDEEMER COUNT EXPECTED-COUNT OF SALE-REDEEMER' \
  'REFERENCE-INPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET EXPECTED-POLICY-ID OF SALE-REDEEMER EXPECTED-ASSET-NAME OF SALE-REDEEMER COUNT EXPECTED-COUNT OF SALE-REDEEMER' \
  'OUTPUTS AT SCRIPT-HASH POOL-SCRIPT CONTAINING ASSET EXPECTED-POLICY-ID OF SALE-REDEEMER EXPECTED-ASSET-NAME OF SALE-REDEEMER COUNT EXPECTED-COUNT OF SALE-REDEEMER' \
  'INPUTS AT ADDRESS OWNER-ADDRESS OF SALE-DATUM CONTAINING ASSET EXPECTED-POLICY-ID OF SALE-REDEEMER EXPECTED-ASSET-NAME OF SALE-REDEEMER COUNT EXPECTED-COUNT OF SALE-REDEEMER' \
  'REFERENCE-INPUTS AT ADDRESS OWNER-ADDRESS OF SALE-DATUM CONTAINING ASSET EXPECTED-POLICY-ID OF SALE-REDEEMER EXPECTED-ASSET-NAME OF SALE-REDEEMER COUNT EXPECTED-COUNT OF SALE-REDEEMER' \
  'OUTPUTS AT ADDRESS OWNER-ADDRESS OF SALE-DATUM CONTAINING ASSET EXPECTED-POLICY-ID OF SALE-REDEEMER EXPECTED-ASSET-NAME OF SALE-REDEEMER COUNT EXPECTED-COUNT OF SALE-REDEEMER' \
  'cabolIntegerEquals (cabolInputsAtScriptHashAssetCount cabolScriptHash_pool_script (cabolBytes_expected_policy_id_of_sale_redeemer ctx) (cabolTokenName_expected_asset_name_of_sale_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (cabolInteger_expected_count_of_sale_redeemer ctx)' \
  'cabolIntegerEquals (cabolInputsAtScriptHashAssetCount cabolScriptHash_pool_script (cabolBytes_expected_policy_id_of_sale_redeemer ctx) (cabolTokenName_expected_asset_name_of_sale_redeemer ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (cabolInteger_expected_count_of_sale_redeemer ctx)' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashAssetCount cabolScriptHash_pool_script (cabolBytes_expected_policy_id_of_sale_redeemer ctx) (cabolTokenName_expected_asset_name_of_sale_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_expected_count_of_sale_redeemer ctx)' \
  'cabolIntegerEquals (cabolInputsAtAddressAssetCount (cabolData_owner_address_of_sale_datum ctx) (cabolBytes_expected_policy_id_of_sale_redeemer ctx) (cabolTokenName_expected_asset_name_of_sale_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (cabolInteger_expected_count_of_sale_redeemer ctx)' \
  'cabolIntegerEquals (cabolInputsAtAddressAssetCount (cabolData_owner_address_of_sale_datum ctx) (cabolBytes_expected_policy_id_of_sale_redeemer ctx) (cabolTokenName_expected_asset_name_of_sale_redeemer ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (cabolInteger_expected_count_of_sale_redeemer ctx)' \
  'cabolIntegerEquals (cabolOutputsAtAddressAssetCount (cabolData_owner_address_of_sale_datum ctx) (cabolBytes_expected_policy_id_of_sale_redeemer ctx) (cabolTokenName_expected_asset_name_of_sale_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_expected_count_of_sale_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$utxo_asset_count_theorems"; then
    echo -e "${RED}missing UTxO asset-count Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$utxo_asset_count_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster UTxO asset-count theorem fixture generation${NC}"

inputs_asset_src="test/contracts/blaster_inputs_at_script_asset_theorem_test.cabol"
inputs_asset_uplc="$TMPDIR/blaster_inputs_at_script_asset_theorem_test.uplc"
inputs_asset_project="$TMPDIR/blaster-inputs-at-script-asset"
inputs_asset_spec="$inputs_asset_project/CabolBlaster/Spec.lean"
inputs_asset_theorems="$inputs_asset_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$inputs_asset_src" -o "$inputs_asset_uplc" --blaster "$inputs_asset_project" >/dev/null

for path in \
  "$inputs_asset_project/lakefile.lean" \
  "$inputs_asset_project/lean-toolchain" \
  "$inputs_asset_project/CabolBlaster.lean" \
  "$inputs_asset_project/artifacts/blaster_inputs_at_script_asset_theorem_test.uplc" \
  "$inputs_asset_project/artifacts/blaster_inputs_at_script_asset_theorem_test.flat" \
  "$inputs_asset_project/artifacts/blaster_inputs_at_script_asset_theorem_test.single-cbor.hex" \
  "$inputs_asset_spec" \
  "$inputs_asset_theorems" \
  "$inputs_asset_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster inputs-at-script asset artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_account_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolTokenName_expected_asset_name_of_account_redeemer (ctx : ScriptContext) : TokenName :=' \
  'def cabolInteger_expected_lovelace_of_account_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolInputsAtScriptHashAssetTotalQuantity' \
  'cabolAssetQuantityInValue cs name input.txInInfoResolved.txOutValue' \
  'def cabolInputsAtScriptHashLovelaceTotalQuantity' \
  'def cabolInputsAtScriptHashLovelaceAtLeastCount' \
  'lovelaceOf input.txInInfoResolved.txOutValue'
do
  if ! grep -qF -- "$expected" "$inputs_asset_spec"; then
    echo -e "${RED}missing inputs-at-script asset Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$inputs_asset_spec" >&2
    exit 1
  fi
done

if grep -qF -- 'opaque cabolTokenName_expected_asset_name_of_account_redeemer' "$inputs_asset_spec"; then
  echo -e "${RED}unexpected inputs-at-script asset Spec.lean opaque token-name reference${NC}" >&2
  sed 's/^/  /' "$inputs_asset_spec" >&2
  exit 1
fi
if grep -qF -- 'opaque cabolInteger_expected_lovelace_of_account_redeemer' "$inputs_asset_spec"; then
  echo -e "${RED}unexpected inputs-at-script asset Spec.lean opaque lovelace reference${NC}" >&2
  sed 's/^/  /' "$inputs_asset_spec" >&2
  exit 1
fi

for expected in \
  'theorem spend_success_consumes_account_asset' \
  'cabolIntegerEquals (cabolInputsAtScriptHashAssetTotalQuantity cabolScriptHash_account_script (cabolBytes_expected_policy_id_of_account_redeemer ctx) (cabolTokenName_expected_asset_name_of_account_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (cabolInteger_expected_quantity_of_account_redeemer ctx)' \
  'theorem spend_success_consumes_account_lovelace' \
  'cabolIntegerEquals (cabolInputsAtScriptHashLovelaceTotalQuantity cabolScriptHash_account_script ctx.scriptContextTxInfo.txInfoInputs) (cabolInteger_expected_lovelace_of_account_redeemer ctx)' \
  'theorem spend_success_consumes_account_min_lovelace' \
  'cabolIntegerEquals (cabolInputsAtScriptHashLovelaceAtLeastCount cabolScriptHash_account_script (cabolInteger_expected_lovelace_of_account_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (1)'
do
  if ! grep -qF -- "$expected" "$inputs_asset_theorems"; then
    echo -e "${RED}missing inputs-at-script asset Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$inputs_asset_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster inputs-at-script asset theorem fixture generation${NC}"

inputs_address_src="test/contracts/blaster_inputs_at_address_theorem_test.cabol"
inputs_address_uplc="$TMPDIR/blaster_inputs_at_address_theorem_test.uplc"
inputs_address_project="$TMPDIR/blaster-inputs-at-address"
inputs_address_spec="$inputs_address_project/CabolBlaster/Spec.lean"
inputs_address_theorems="$inputs_address_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$inputs_address_src" -o "$inputs_address_uplc" --blaster "$inputs_address_project" >/dev/null

for path in \
  "$inputs_address_project/lakefile.lean" \
  "$inputs_address_project/lean-toolchain" \
  "$inputs_address_project/CabolBlaster.lean" \
  "$inputs_address_project/artifacts/blaster_inputs_at_address_theorem_test.uplc" \
  "$inputs_address_project/artifacts/blaster_inputs_at_address_theorem_test.flat" \
  "$inputs_address_project/artifacts/blaster_inputs_at_address_theorem_test.single-cbor.hex" \
  "$inputs_address_spec" \
  "$inputs_address_theorems" \
  "$inputs_address_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster inputs-at-address artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_owner_address_of_offer_datum (ctx : ScriptContext) : Data :=' \
  'def cabolInteger_min_lovelace_of_offer_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolInteger_expected_lovelace_of_offer_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolTokenName_sold_asset_name_of_offer_redeemer (ctx : ScriptContext) : TokenName :=' \
  'def cabolInputsAtAddressCount' \
  'if cabolOutputAddressMatches expected input.txInInfoResolved then 1 else 0' \
  'def cabolInputsAtAddressLovelaceAtLeastCount' \
  'lovelaceOf input.txInInfoResolved.txOutValue >= minimum' \
  'def cabolInputsAtAddressLovelaceTotalQuantity' \
  'lovelaceOf input.txInInfoResolved.txOutValue' \
  'def cabolInputsAtAddressAssetTotalQuantity' \
  'cabolAssetQuantityInValue cs name input.txInInfoResolved.txOutValue'
do
  if ! grep -qF -- "$expected" "$inputs_address_spec"; then
    echo -e "${RED}missing inputs-at-address Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$inputs_address_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolData_owner_address_of_offer_datum' \
  'opaque cabolInteger_min_lovelace_of_offer_redeemer' \
  'opaque cabolInteger_expected_lovelace_of_offer_redeemer' \
  'opaque cabolTokenName_sold_asset_name_of_offer_redeemer'
do
  if grep -qF -- "$forbidden" "$inputs_address_spec"; then
    echo -e "${RED}unexpected inputs-at-address Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$inputs_address_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_sees_owner_input' \
  'cabolIntegerEquals (cabolInputsAtAddressLovelaceAtLeastCount (cabolData_owner_address_of_offer_datum ctx) (cabolInteger_min_lovelace_of_offer_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (cabolInteger_expected_count_of_offer_redeemer ctx)' \
  'theorem spend_success_counts_owner_input' \
  'cabolIntegerEquals (cabolInputsAtAddressCount (cabolData_owner_address_of_offer_datum ctx) ctx.scriptContextTxInfo.txInfoInputs) (cabolInteger_expected_count_of_offer_redeemer ctx)' \
  'theorem spend_success_sees_owner_lovelace_input' \
  'cabolIntegerEquals (cabolInputsAtAddressLovelaceTotalQuantity (cabolData_owner_address_of_offer_datum ctx) ctx.scriptContextTxInfo.txInfoInputs) (cabolInteger_expected_lovelace_of_offer_redeemer ctx)' \
  'theorem spend_success_sees_owner_asset_input' \
  'cabolIntegerEquals (cabolInputsAtAddressAssetTotalQuantity (cabolData_owner_address_of_offer_datum ctx) (cabolBytes_sold_policy_id_of_offer_redeemer ctx) (cabolTokenName_sold_asset_name_of_offer_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (cabolInteger_expected_quantity_of_offer_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$inputs_address_theorems"; then
    echo -e "${RED}missing inputs-at-address Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$inputs_address_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster inputs-at-address theorem fixture generation${NC}"

selected_address_src="test/contracts/blaster_selected_address_theorem_test.cabol"
selected_address_uplc="$TMPDIR/blaster_selected_address_theorem_test.uplc"
selected_address_project="$TMPDIR/blaster-selected-address"
selected_address_spec="$selected_address_project/CabolBlaster/Spec.lean"
selected_address_theorems="$selected_address_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$selected_address_src" -o "$selected_address_uplc" --blaster "$selected_address_project" >/dev/null

for path in \
  "$selected_address_project/lakefile.lean" \
  "$selected_address_project/lean-toolchain" \
  "$selected_address_project/CabolBlaster.lean" \
  "$selected_address_project/artifacts/blaster_selected_address_theorem_test.uplc" \
  "$selected_address_project/artifacts/blaster_selected_address_theorem_test.flat" \
  "$selected_address_project/artifacts/blaster_selected_address_theorem_test.single-cbor.hex" \
  "$selected_address_spec" \
  "$selected_address_theorems" \
  "$selected_address_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster selected-address artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_seller_address (ctx : ScriptContext) : Data :=' \
  'Data.Constr 0 [Data.Constr 1 [Data.B { data := String.mk [Char.ofUInt8' \
  'def cabolInteger_expected_count_of_sale_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolOutputsAtAddressCount'
do
  if ! grep -qF -- "$expected" "$selected_address_spec"; then
    echo -e "${RED}missing selected-address Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$selected_address_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolData_seller_address' \
  'opaque cabolInteger_expected_count_of_sale_redeemer'
do
  if grep -qF -- "$forbidden" "$selected_address_spec"; then
    echo -e "${RED}unexpected selected-address Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$selected_address_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem sale_success_counts_selected_address' \
  'cabolIntegerEquals (cabolOutputsAtAddressCount (cabolData_seller_address ctx) ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_expected_count_of_sale_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$selected_address_theorems"; then
    echo -e "${RED}missing selected-address Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$selected_address_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster selected-address theorem fixture generation${NC}"

reference_inputs_address_src="test/contracts/blaster_reference_inputs_at_address_theorem_test.cabol"
reference_inputs_address_uplc="$TMPDIR/blaster_reference_inputs_at_address_theorem_test.uplc"
reference_inputs_address_project="$TMPDIR/blaster-reference-inputs-at-address"
reference_inputs_address_spec="$reference_inputs_address_project/CabolBlaster/Spec.lean"
reference_inputs_address_theorems="$reference_inputs_address_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$reference_inputs_address_src" -o "$reference_inputs_address_uplc" --blaster "$reference_inputs_address_project" >/dev/null

for path in \
  "$reference_inputs_address_project/lakefile.lean" \
  "$reference_inputs_address_project/lean-toolchain" \
  "$reference_inputs_address_project/CabolBlaster.lean" \
  "$reference_inputs_address_project/artifacts/blaster_reference_inputs_at_address_theorem_test.uplc" \
  "$reference_inputs_address_project/artifacts/blaster_reference_inputs_at_address_theorem_test.flat" \
  "$reference_inputs_address_project/artifacts/blaster_reference_inputs_at_address_theorem_test.single-cbor.hex" \
  "$reference_inputs_address_spec" \
  "$reference_inputs_address_theorems" \
  "$reference_inputs_address_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster reference-inputs-at-address artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_owner_address_of_offer_datum (ctx : ScriptContext) : Data :=' \
  'def cabolInteger_min_lovelace_of_offer_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolInteger_expected_lovelace_of_offer_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolTokenName_sold_asset_name_of_offer_redeemer (ctx : ScriptContext) : TokenName :=' \
  'def cabolInputsAtAddressCount' \
  'if cabolOutputAddressMatches expected input.txInInfoResolved then 1 else 0' \
  'def cabolInputsAtAddressLovelaceAtLeastCount' \
  'lovelaceOf input.txInInfoResolved.txOutValue >= minimum' \
  'def cabolInputsAtAddressLovelaceTotalQuantity' \
  'lovelaceOf input.txInInfoResolved.txOutValue' \
  'def cabolInputsAtAddressAssetTotalQuantity' \
  'cabolAssetQuantityInValue cs name input.txInInfoResolved.txOutValue'
do
  if ! grep -qF -- "$expected" "$reference_inputs_address_spec"; then
    echo -e "${RED}missing reference-inputs-at-address Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$reference_inputs_address_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolData_owner_address_of_offer_datum' \
  'opaque cabolInteger_min_lovelace_of_offer_redeemer' \
  'opaque cabolInteger_expected_lovelace_of_offer_redeemer' \
  'opaque cabolTokenName_sold_asset_name_of_offer_redeemer'
do
  if grep -qF -- "$forbidden" "$reference_inputs_address_spec"; then
    echo -e "${RED}unexpected reference-inputs-at-address Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$reference_inputs_address_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_sees_owner_reference_input' \
  'cabolIntegerEquals (cabolInputsAtAddressLovelaceAtLeastCount (cabolData_owner_address_of_offer_datum ctx) (cabolInteger_min_lovelace_of_offer_redeemer ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (cabolInteger_expected_count_of_offer_redeemer ctx)' \
  'theorem spend_success_counts_owner_reference_input' \
  'cabolIntegerEquals (cabolInputsAtAddressCount (cabolData_owner_address_of_offer_datum ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (cabolInteger_expected_count_of_offer_redeemer ctx)' \
  'theorem spend_success_sees_owner_lovelace_reference_input' \
  'cabolIntegerEquals (cabolInputsAtAddressLovelaceTotalQuantity (cabolData_owner_address_of_offer_datum ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (cabolInteger_expected_lovelace_of_offer_redeemer ctx)' \
  'theorem spend_success_sees_owner_asset_reference_input' \
  'cabolIntegerEquals (cabolInputsAtAddressAssetTotalQuantity (cabolData_owner_address_of_offer_datum ctx) (cabolBytes_sold_policy_id_of_offer_redeemer ctx) (cabolTokenName_sold_asset_name_of_offer_redeemer ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (cabolInteger_expected_quantity_of_offer_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$reference_inputs_address_theorems"; then
    echo -e "${RED}missing reference-inputs-at-address Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$reference_inputs_address_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster reference-inputs-at-address theorem fixture generation${NC}"

outputs_address_lovelace_total_src="test/contracts/blaster_outputs_at_address_lovelace_total_theorem_test.cabol"
outputs_address_lovelace_total_uplc="$TMPDIR/blaster_outputs_at_address_lovelace_total_theorem_test.uplc"
outputs_address_lovelace_total_project="$TMPDIR/blaster-outputs-at-address-lovelace-total"
outputs_address_lovelace_total_spec="$outputs_address_lovelace_total_project/CabolBlaster/Spec.lean"
outputs_address_lovelace_total_theorems="$outputs_address_lovelace_total_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$outputs_address_lovelace_total_src" -o "$outputs_address_lovelace_total_uplc" --blaster "$outputs_address_lovelace_total_project" >/dev/null

for path in \
  "$outputs_address_lovelace_total_project/lakefile.lean" \
  "$outputs_address_lovelace_total_project/lean-toolchain" \
  "$outputs_address_lovelace_total_project/CabolBlaster.lean" \
  "$outputs_address_lovelace_total_project/artifacts/blaster_outputs_at_address_lovelace_total_theorem_test.uplc" \
  "$outputs_address_lovelace_total_project/artifacts/blaster_outputs_at_address_lovelace_total_theorem_test.flat" \
  "$outputs_address_lovelace_total_project/artifacts/blaster_outputs_at_address_lovelace_total_theorem_test.single-cbor.hex" \
  "$outputs_address_lovelace_total_spec" \
  "$outputs_address_lovelace_total_theorems" \
  "$outputs_address_lovelace_total_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster outputs-at-address lovelace-total artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_seller_address_of_sale_datum (ctx : ScriptContext) : Data :=' \
  'def cabolInteger_expected_lovelace_of_sale_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolInteger_expected_count_of_sale_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolOutputsAtAddressCount' \
  'if cabolOutputAddressMatches expected output then 1 else 0' \
  'def cabolOutputsAtAddressLovelaceTotalQuantity' \
  'lovelaceOf output.txOutValue'
do
  if ! grep -qF -- "$expected" "$outputs_address_lovelace_total_spec"; then
    echo -e "${RED}missing outputs-at-address lovelace-total Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$outputs_address_lovelace_total_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolData_seller_address_of_sale_datum' \
  'opaque cabolInteger_expected_lovelace_of_sale_redeemer' \
  'opaque cabolInteger_expected_count_of_sale_redeemer'
do
  if grep -qF -- "$forbidden" "$outputs_address_lovelace_total_spec"; then
    echo -e "${RED}unexpected outputs-at-address lovelace-total Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$outputs_address_lovelace_total_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem sale_success_pays_seller_total' \
  'cabolIntegerEquals (cabolOutputsAtAddressLovelaceTotalQuantity (cabolData_seller_address_of_sale_datum ctx) ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_expected_lovelace_of_sale_redeemer ctx)' \
  'theorem sale_success_counts_seller_output' \
  'cabolIntegerEquals (cabolOutputsAtAddressCount (cabolData_seller_address_of_sale_datum ctx) ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_expected_count_of_sale_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$outputs_address_lovelace_total_theorems"; then
    echo -e "${RED}missing outputs-at-address lovelace-total Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$outputs_address_lovelace_total_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster outputs-at-address lovelace-total theorem fixture generation${NC}"

outputs_address_datum_field_src="test/contracts/blaster_outputs_at_address_datum_field_theorem_test.cabol"
outputs_address_datum_field_uplc="$TMPDIR/blaster_outputs_at_address_datum_field_theorem_test.uplc"
outputs_address_datum_field_project="$TMPDIR/blaster-outputs-at-address-datum-field"
outputs_address_datum_field_spec="$outputs_address_datum_field_project/CabolBlaster/Spec.lean"
outputs_address_datum_field_theorems="$outputs_address_datum_field_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$outputs_address_datum_field_src" -o "$outputs_address_datum_field_uplc" --blaster "$outputs_address_datum_field_project" >/dev/null

for path in \
  "$outputs_address_datum_field_project/lakefile.lean" \
  "$outputs_address_datum_field_project/lean-toolchain" \
  "$outputs_address_datum_field_project/CabolBlaster.lean" \
  "$outputs_address_datum_field_project/artifacts/blaster_outputs_at_address_datum_field_theorem_test.uplc" \
  "$outputs_address_datum_field_project/artifacts/blaster_outputs_at_address_datum_field_theorem_test.flat" \
  "$outputs_address_datum_field_project/artifacts/blaster_outputs_at_address_datum_field_theorem_test.single-cbor.hex" \
  "$outputs_address_datum_field_spec" \
  "$outputs_address_datum_field_theorems" \
  "$outputs_address_datum_field_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster outputs-at-address datum-field artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_seller_address_of_sale_datum (ctx : ScriptContext) : Data :=' \
  'def cabolData_expected_owner_of_sale_redeemer (ctx : ScriptContext) : Data :=' \
  'def cabolInteger_expected_owner_tag_of_sale_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolInteger_expected_count_of_sale_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolOutputsAtAddressDatumFieldEqualsCount' \
  'def cabolOutputsAtAddressDatumFieldConstrTagCount' \
  '&& cabolOutputInlineDatumFieldEquals idx expectedDatum output then 1 else 0' \
  '&& cabolOutputInlineDatumFieldConstrTagIs idx expectedTag output then 1 else 0'
do
  if ! grep -qF -- "$expected" "$outputs_address_datum_field_spec"; then
    echo -e "${RED}missing outputs-at-address datum-field Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$outputs_address_datum_field_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolData_seller_address_of_sale_datum' \
  'opaque cabolData_expected_owner_of_sale_redeemer' \
  'opaque cabolInteger_expected_owner_tag_of_sale_redeemer' \
  'opaque cabolInteger_expected_count_of_sale_redeemer'
do
  if grep -qF -- "$forbidden" "$outputs_address_datum_field_spec"; then
    echo -e "${RED}unexpected outputs-at-address datum-field Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$outputs_address_datum_field_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem sale_success_pays_seller_datum' \
  'cabolIntegerEquals (cabolOutputsAtAddressDatumFieldEqualsCount (cabolData_seller_address_of_sale_datum ctx) 0 (cabolData_expected_owner_of_sale_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_expected_count_of_sale_redeemer ctx)' \
  'theorem sale_success_pays_seller_datum_tag' \
  'cabolIntegerEquals (cabolOutputsAtAddressDatumFieldConstrTagCount (cabolData_seller_address_of_sale_datum ctx) 0 (cabolInteger_expected_owner_tag_of_sale_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_expected_count_of_sale_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$outputs_address_datum_field_theorems"; then
    echo -e "${RED}missing outputs-at-address datum-field Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$outputs_address_datum_field_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster outputs-at-address datum-field theorem fixture generation${NC}"

inputs_reference_inputs_address_datum_field_src="test/contracts/blaster_inputs_reference_inputs_at_address_datum_field_theorem_test.cabol"
inputs_reference_inputs_address_datum_field_uplc="$TMPDIR/blaster_inputs_reference_inputs_at_address_datum_field_theorem_test.uplc"
inputs_reference_inputs_address_datum_field_project="$TMPDIR/blaster-inputs-reference-inputs-at-address-datum-field"
inputs_reference_inputs_address_datum_field_spec="$inputs_reference_inputs_address_datum_field_project/CabolBlaster/Spec.lean"
inputs_reference_inputs_address_datum_field_theorems="$inputs_reference_inputs_address_datum_field_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$inputs_reference_inputs_address_datum_field_src" -o "$inputs_reference_inputs_address_datum_field_uplc" --blaster "$inputs_reference_inputs_address_datum_field_project" >/dev/null

for path in \
  "$inputs_reference_inputs_address_datum_field_project/lakefile.lean" \
  "$inputs_reference_inputs_address_datum_field_project/lean-toolchain" \
  "$inputs_reference_inputs_address_datum_field_project/CabolBlaster.lean" \
  "$inputs_reference_inputs_address_datum_field_project/artifacts/blaster_inputs_reference_inputs_at_address_datum_field_theorem_test.uplc" \
  "$inputs_reference_inputs_address_datum_field_project/artifacts/blaster_inputs_reference_inputs_at_address_datum_field_theorem_test.flat" \
  "$inputs_reference_inputs_address_datum_field_project/artifacts/blaster_inputs_reference_inputs_at_address_datum_field_theorem_test.single-cbor.hex" \
  "$inputs_reference_inputs_address_datum_field_spec" \
  "$inputs_reference_inputs_address_datum_field_theorems" \
  "$inputs_reference_inputs_address_datum_field_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster inputs/reference-inputs-at-address datum-field artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInputsAtAddressDatumFieldEqualsCount' \
  'def cabolInputsAtAddressDatumFieldConstrTagCount' \
  '&& cabolOutputInlineDatumFieldEquals idx expectedDatum input.txInInfoResolved then 1 else 0' \
  '&& cabolOutputInlineDatumFieldConstrTagIs idx expectedTag input.txInInfoResolved then 1 else 0'
do
  if ! grep -qF -- "$expected" "$inputs_reference_inputs_address_datum_field_spec"; then
    echo -e "${RED}missing inputs/reference-inputs-at-address datum-field Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$inputs_reference_inputs_address_datum_field_spec" >&2
    exit 1
  fi
done

for expected in \
  'cabolIntegerEquals (cabolInputsAtAddressDatumFieldEqualsCount (cabolData_seller_address_of_sale_datum ctx) 0 (cabolData_expected_owner_of_sale_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (cabolInteger_expected_count_of_sale_redeemer ctx)' \
  'cabolIntegerEquals (cabolInputsAtAddressDatumFieldConstrTagCount (cabolData_seller_address_of_sale_datum ctx) 0 (cabolInteger_expected_owner_tag_of_sale_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (cabolInteger_expected_count_of_sale_redeemer ctx)' \
  'cabolIntegerEquals (cabolInputsAtAddressDatumFieldEqualsCount (cabolData_seller_address_of_sale_datum ctx) 0 (cabolData_expected_owner_of_sale_redeemer ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (cabolInteger_expected_count_of_sale_redeemer ctx)' \
  'cabolIntegerEquals (cabolInputsAtAddressDatumFieldConstrTagCount (cabolData_seller_address_of_sale_datum ctx) 0 (cabolInteger_expected_owner_tag_of_sale_redeemer ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (cabolInteger_expected_count_of_sale_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$inputs_reference_inputs_address_datum_field_theorems"; then
    echo -e "${RED}missing inputs/reference-inputs-at-address datum-field Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$inputs_reference_inputs_address_datum_field_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster inputs/reference-inputs-at-address datum-field theorem fixture generation${NC}"

datum_field_compare_src="test/contracts/blaster_datum_field_integer_comparison_theorem_test.cabol"
datum_field_compare_uplc="$TMPDIR/blaster_datum_field_integer_comparison_theorem_test.uplc"
datum_field_compare_project="$TMPDIR/blaster-datum-field-integer-comparison"
datum_field_compare_spec="$datum_field_compare_project/CabolBlaster/Spec.lean"
datum_field_compare_theorems="$datum_field_compare_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$datum_field_compare_src" -o "$datum_field_compare_uplc" --blaster "$datum_field_compare_project" >/dev/null

for path in \
  "$datum_field_compare_project/lakefile.lean" \
  "$datum_field_compare_project/lean-toolchain" \
  "$datum_field_compare_project/CabolBlaster.lean" \
  "$datum_field_compare_project/artifacts/blaster_datum_field_integer_comparison_theorem_test.uplc" \
  "$datum_field_compare_project/artifacts/blaster_datum_field_integer_comparison_theorem_test.flat" \
  "$datum_field_compare_project/artifacts/blaster_datum_field_integer_comparison_theorem_test.single-cbor.hex" \
  "$datum_field_compare_spec" \
  "$datum_field_compare_theorems" \
  "$datum_field_compare_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster datum-field comparison artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'inductive CabolIntegerComparison where' \
  'def cabolCompareInteger' \
  'def cabolOutputInlineDatumFieldIntegerCompare' \
  'def cabolInputsAtScriptHashDatumFieldIntegerCompareCount' \
  'def cabolOutputsAtScriptHashDatumFieldIntegerCompareCount' \
  'def cabolInputsAtAddressDatumFieldIntegerCompareCount' \
  'def cabolOutputsAtAddressDatumFieldIntegerCompareCount' \
  'def cabolScriptHash_account_script : ScriptHash := { data := String.mk [Char.ofUInt8' \
  'def cabolInteger_lower_bound_of_account_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolInteger_upper_bound_of_account_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolInteger_expected_count_of_account_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolData_owner_address_of_account_datum (ctx : ScriptContext) : Data :='
do
  if ! grep -qF -- "$expected" "$datum_field_compare_spec"; then
    echo -e "${RED}missing datum-field comparison Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$datum_field_compare_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolInteger_lower_bound_of_account_redeemer' \
  'opaque cabolInteger_upper_bound_of_account_redeemer' \
  'opaque cabolInteger_expected_count_of_account_redeemer' \
  'opaque cabolData_owner_address_of_account_datum'
do
  if grep -qF -- "$forbidden" "$datum_field_compare_spec"; then
    echo -e "${RED}unexpected datum-field comparison Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$datum_field_compare_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_sees_comparable_balances' \
  'INPUTS AT SCRIPT-HASH ACCOUNT-SCRIPT WITH DATUM-FIELD 0 IS NOT LESS THAN LOWER-BOUND OF ACCOUNT-REDEEMER COUNT EXPECTED-COUNT OF ACCOUNT-REDEEMER' \
  'REFERENCE-INPUTS AT SCRIPT-HASH ACCOUNT-SCRIPT WITH DATUM-FIELD 0 IS GREATER THAN LOWER-BOUND OF ACCOUNT-REDEEMER COUNT EXPECTED-COUNT OF ACCOUNT-REDEEMER' \
  'OUTPUTS AT SCRIPT-HASH ACCOUNT-SCRIPT WITH DATUM-FIELD 0 IS LESS THAN UPPER-BOUND OF ACCOUNT-REDEEMER COUNT EXPECTED-COUNT OF ACCOUNT-REDEEMER' \
  'INPUTS AT ADDRESS OWNER-ADDRESS OF ACCOUNT-DATUM WITH DATUM-FIELD 0 IS NOT GREATER THAN UPPER-BOUND OF ACCOUNT-REDEEMER COUNT EXPECTED-COUNT OF ACCOUNT-REDEEMER' \
  'REFERENCE-INPUTS AT ADDRESS OWNER-ADDRESS OF ACCOUNT-DATUM WITH DATUM-FIELD 0 IS GREATER THAN LOWER-BOUND OF ACCOUNT-REDEEMER COUNT EXPECTED-COUNT OF ACCOUNT-REDEEMER' \
  'OUTPUTS AT ADDRESS OWNER-ADDRESS OF ACCOUNT-DATUM WITH DATUM-FIELD 0 IS LESS THAN 0 COUNT 1' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldIntegerCompareCount cabolScriptHash_account_script 0 CabolIntegerComparison.notLessThan (cabolInteger_lower_bound_of_account_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (cabolInteger_expected_count_of_account_redeemer ctx)' \
  'cabolIntegerEquals (cabolInputsAtScriptHashDatumFieldIntegerCompareCount cabolScriptHash_account_script 0 CabolIntegerComparison.greaterThan (cabolInteger_lower_bound_of_account_redeemer ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (cabolInteger_expected_count_of_account_redeemer ctx)' \
  'cabolIntegerEquals (cabolOutputsAtScriptHashDatumFieldIntegerCompareCount cabolScriptHash_account_script 0 CabolIntegerComparison.lessThan (cabolInteger_upper_bound_of_account_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_expected_count_of_account_redeemer ctx)' \
  'cabolIntegerEquals (cabolInputsAtAddressDatumFieldIntegerCompareCount (cabolData_owner_address_of_account_datum ctx) 0 CabolIntegerComparison.notGreaterThan (cabolInteger_upper_bound_of_account_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (cabolInteger_expected_count_of_account_redeemer ctx)' \
  'cabolIntegerEquals (cabolInputsAtAddressDatumFieldIntegerCompareCount (cabolData_owner_address_of_account_datum ctx) 0 CabolIntegerComparison.greaterThan (cabolInteger_lower_bound_of_account_redeemer ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (cabolInteger_expected_count_of_account_redeemer ctx)' \
  'cabolIntegerEquals (cabolOutputsAtAddressDatumFieldIntegerCompareCount (cabolData_owner_address_of_account_datum ctx) 0 CabolIntegerComparison.lessThan (0) ctx.scriptContextTxInfo.txInfoOutputs) (1)'
do
  if ! grep -qF -- "$expected" "$datum_field_compare_theorems"; then
    echo -e "${RED}missing datum-field comparison Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$datum_field_compare_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster datum-field comparison theorem fixture generation${NC}"

current_data_field_compare_src="test/contracts/blaster_current_data_field_comparison_theorem_test.cabol"
current_data_field_compare_uplc="$TMPDIR/blaster_current_data_field_comparison_theorem_test.uplc"
current_data_field_compare_project="$TMPDIR/blaster-current-data-field-comparison"
current_data_field_compare_spec="$current_data_field_compare_project/CabolBlaster/Spec.lean"
current_data_field_compare_theorems="$current_data_field_compare_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$current_data_field_compare_src" -o "$current_data_field_compare_uplc" --blaster "$current_data_field_compare_project" >/dev/null

for path in \
  "$current_data_field_compare_project/lakefile.lean" \
  "$current_data_field_compare_project/lean-toolchain" \
  "$current_data_field_compare_project/CabolBlaster.lean" \
  "$current_data_field_compare_project/artifacts/blaster_current_data_field_comparison_theorem_test.uplc" \
  "$current_data_field_compare_project/artifacts/blaster_current_data_field_comparison_theorem_test.flat" \
  "$current_data_field_compare_project/artifacts/blaster_current_data_field_comparison_theorem_test.single-cbor.hex" \
  "$current_data_field_compare_spec" \
  "$current_data_field_compare_theorems" \
  "$current_data_field_compare_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster current-data-field comparison artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolDataIntegerCompare' \
  'def cabolCurrentRedeemerDataFieldIntegerCompare' \
  'def cabolInteger_redeemer_lower_bound_of_spend_redeemer (ctx : ScriptContext) : Integer :='
do
  if ! grep -qF -- "$expected" "$current_data_field_compare_spec"; then
    echo -e "${RED}missing current-data-field comparison Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$current_data_field_compare_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolInteger_redeemer_lower_bound_of_spend_redeemer'
do
  if grep -qF -- "$forbidden" "$current_data_field_compare_spec"; then
    echo -e "${RED}unexpected current-data-field comparison Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$current_data_field_compare_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem spend_success_bounds_current_redeemer_field' \
  'CURRENT-REDEEMER DATA-FIELD 0 IS NOT LESS THAN REDEEMER-LOWER-BOUND OF SPEND-REDEEMER' \
  'cabolCurrentRedeemerDataFieldIntegerCompare 0 CabolIntegerComparison.notLessThan (cabolInteger_redeemer_lower_bound_of_spend_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$current_data_field_compare_theorems"; then
    echo -e "${RED}missing current-data-field comparison Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$current_data_field_compare_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster current-data-field comparison theorem fixture generation${NC}"

inputs_reference_outputs_address_datum_from_src="test/contracts/blaster_inputs_reference_outputs_at_address_datum_from_theorem_test.cabol"
inputs_reference_outputs_address_datum_from_uplc="$TMPDIR/blaster_inputs_reference_outputs_at_address_datum_from_theorem_test.uplc"
inputs_reference_outputs_address_datum_from_project="$TMPDIR/blaster-inputs-reference-outputs-at-address-datum-from"
inputs_reference_outputs_address_datum_from_spec="$inputs_reference_outputs_address_datum_from_project/CabolBlaster/Spec.lean"
inputs_reference_outputs_address_datum_from_theorems="$inputs_reference_outputs_address_datum_from_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$inputs_reference_outputs_address_datum_from_src" -o "$inputs_reference_outputs_address_datum_from_uplc" --blaster "$inputs_reference_outputs_address_datum_from_project" >/dev/null

for path in \
  "$inputs_reference_outputs_address_datum_from_project/lakefile.lean" \
  "$inputs_reference_outputs_address_datum_from_project/lean-toolchain" \
  "$inputs_reference_outputs_address_datum_from_project/CabolBlaster.lean" \
  "$inputs_reference_outputs_address_datum_from_project/artifacts/blaster_inputs_reference_outputs_at_address_datum_from_theorem_test.uplc" \
  "$inputs_reference_outputs_address_datum_from_project/artifacts/blaster_inputs_reference_outputs_at_address_datum_from_theorem_test.flat" \
  "$inputs_reference_outputs_address_datum_from_project/artifacts/blaster_inputs_reference_outputs_at_address_datum_from_theorem_test.single-cbor.hex" \
  "$inputs_reference_outputs_address_datum_from_spec" \
  "$inputs_reference_outputs_address_datum_from_theorems" \
  "$inputs_reference_outputs_address_datum_from_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster inputs/reference-inputs/outputs-at-address datum-from artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_seller_address_of_sale_datum (ctx : ScriptContext) : Data :=' \
  'def cabolData_next_reserve_a_of_sale_redeemer (ctx : ScriptContext) : Data :=' \
  'def cabolInteger_expected_count_of_sale_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolOutputInlineDatumEquals (expected : Data) (output : TxOut) : Bool :=' \
  'def cabolInputsAtAddressDatumEqualsCount' \
  'def cabolOutputsAtAddressDatumEqualsCount' \
  '&& cabolOutputInlineDatumEquals expectedDatum input.txInInfoResolved then 1 else 0' \
  '&& cabolOutputInlineDatumEquals expectedDatum output then 1 else 0'
do
  if ! grep -qF -- "$expected" "$inputs_reference_outputs_address_datum_from_spec"; then
    echo -e "${RED}missing inputs/reference-inputs/outputs-at-address datum-from Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$inputs_reference_outputs_address_datum_from_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolData_seller_address_of_sale_datum' \
  'opaque cabolData_next_reserve_a_of_sale_redeemer' \
  'opaque cabolInteger_expected_count_of_sale_redeemer'
do
  if grep -qF -- "$forbidden" "$inputs_reference_outputs_address_datum_from_spec"; then
    echo -e "${RED}unexpected inputs/reference-inputs/outputs-at-address datum-from Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$inputs_reference_outputs_address_datum_from_spec" >&2
    exit 1
  fi
done

for expected in \
  'cabolInputsAtAddressDatumEqualsCount (cabolData_seller_address_of_sale_datum ctx) (Data.Constr 0 [(match cabolDatumPathField [0] ctx with' \
  'cabolData_next_reserve_a_of_sale_redeemer ctx' \
  'ctx.scriptContextTxInfo.txInfoInputs) (cabolInteger_expected_count_of_sale_redeemer ctx)' \
  'ctx.scriptContextTxInfo.txInfoReferenceInputs) (cabolInteger_expected_count_of_sale_redeemer ctx)' \
  'cabolOutputsAtAddressDatumEqualsCount (cabolData_seller_address_of_sale_datum ctx) (Data.Constr 0 [(match cabolDatumPathField [0] ctx with' \
  'ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_expected_count_of_sale_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$inputs_reference_outputs_address_datum_from_theorems"; then
    echo -e "${RED}missing inputs/reference-inputs/outputs-at-address datum-from Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$inputs_reference_outputs_address_datum_from_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster inputs/reference-inputs/outputs-at-address datum-from theorem fixture generation${NC}"

inputs_reference_outputs_address_datum_hash_src="test/contracts/blaster_inputs_reference_outputs_at_address_datum_hash_theorem_test.cabol"
inputs_reference_outputs_address_datum_hash_uplc="$TMPDIR/blaster_inputs_reference_outputs_at_address_datum_hash_theorem_test.uplc"
inputs_reference_outputs_address_datum_hash_project="$TMPDIR/blaster-inputs-reference-outputs-at-address-datum-hash"
inputs_reference_outputs_address_datum_hash_spec="$inputs_reference_outputs_address_datum_hash_project/CabolBlaster/Spec.lean"
inputs_reference_outputs_address_datum_hash_theorems="$inputs_reference_outputs_address_datum_hash_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$inputs_reference_outputs_address_datum_hash_src" -o "$inputs_reference_outputs_address_datum_hash_uplc" --blaster "$inputs_reference_outputs_address_datum_hash_project" >/dev/null

for path in \
  "$inputs_reference_outputs_address_datum_hash_project/lakefile.lean" \
  "$inputs_reference_outputs_address_datum_hash_project/lean-toolchain" \
  "$inputs_reference_outputs_address_datum_hash_project/CabolBlaster.lean" \
  "$inputs_reference_outputs_address_datum_hash_project/artifacts/blaster_inputs_reference_outputs_at_address_datum_hash_theorem_test.uplc" \
  "$inputs_reference_outputs_address_datum_hash_project/artifacts/blaster_inputs_reference_outputs_at_address_datum_hash_theorem_test.flat" \
  "$inputs_reference_outputs_address_datum_hash_project/artifacts/blaster_inputs_reference_outputs_at_address_datum_hash_theorem_test.single-cbor.hex" \
  "$inputs_reference_outputs_address_datum_hash_spec" \
  "$inputs_reference_outputs_address_datum_hash_theorems" \
  "$inputs_reference_outputs_address_datum_hash_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster inputs/reference-inputs/outputs-at-address datum-hash artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_seller_address_of_sale_datum (ctx : ScriptContext) : Data :=' \
  'def cabolDatumHash_expected_datum_hash_of_sale_redeemer (ctx : ScriptContext) : DatumHash :=' \
  'def cabolInteger_expected_count_of_sale_redeemer (ctx : ScriptContext) : Integer :=' \
  'def cabolOutputDatumHashIs (expected : DatumHash) (output : TxOut) : Bool :=' \
  'def cabolInputsAtAddressDatumHashCount' \
  'def cabolOutputsAtAddressDatumHashCount' \
  '&& cabolOutputDatumHashIs expectedHash input.txInInfoResolved then 1 else 0' \
  '&& cabolOutputDatumHashIs expectedHash output then 1 else 0'
do
  if ! grep -qF -- "$expected" "$inputs_reference_outputs_address_datum_hash_spec"; then
    echo -e "${RED}missing inputs/reference-inputs/outputs-at-address datum-hash Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$inputs_reference_outputs_address_datum_hash_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolData_seller_address_of_sale_datum' \
  'opaque cabolDatumHash_expected_datum_hash_of_sale_redeemer' \
  'opaque cabolInteger_expected_count_of_sale_redeemer'
do
  if grep -qF -- "$forbidden" "$inputs_reference_outputs_address_datum_hash_spec"; then
    echo -e "${RED}unexpected inputs/reference-inputs/outputs-at-address datum-hash Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$inputs_reference_outputs_address_datum_hash_spec" >&2
    exit 1
  fi
done

for expected in \
  'cabolIntegerEquals (cabolInputsAtAddressDatumHashCount (cabolData_seller_address_of_sale_datum ctx) (cabolDatumHash_expected_datum_hash_of_sale_redeemer ctx) ctx.scriptContextTxInfo.txInfoInputs) (cabolInteger_expected_count_of_sale_redeemer ctx)' \
  'cabolIntegerEquals (cabolInputsAtAddressDatumHashCount (cabolData_seller_address_of_sale_datum ctx) (cabolDatumHash_expected_datum_hash_of_sale_redeemer ctx) ctx.scriptContextTxInfo.txInfoReferenceInputs) (cabolInteger_expected_count_of_sale_redeemer ctx)' \
  'cabolIntegerEquals (cabolOutputsAtAddressDatumHashCount (cabolData_seller_address_of_sale_datum ctx) (cabolDatumHash_expected_datum_hash_of_sale_redeemer ctx) ctx.scriptContextTxInfo.txInfoOutputs) (cabolInteger_expected_count_of_sale_redeemer ctx)'
do
  if ! grep -qF -- "$expected" "$inputs_reference_outputs_address_datum_hash_theorems"; then
    echo -e "${RED}missing inputs/reference-inputs/outputs-at-address datum-hash Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$inputs_reference_outputs_address_datum_hash_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster inputs/reference-inputs/outputs-at-address datum-hash theorem fixture generation${NC}"

cert_src="test/contracts/blaster_cert_index_theorem_test.cabol"
cert_uplc="$TMPDIR/blaster_cert_index_theorem_test.uplc"
cert_project="$TMPDIR/blaster-cert-index"
cert_spec="$cert_project/CabolBlaster/Spec.lean"
cert_theorems="$cert_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$cert_src" -o "$cert_uplc" --blaster "$cert_project" >/dev/null

for path in \
  "$cert_project/lakefile.lean" \
  "$cert_project/lean-toolchain" \
  "$cert_project/CabolBlaster.lean" \
  "$cert_project/artifacts/blaster_cert_index_theorem_test.uplc" \
  "$cert_project/artifacts/blaster_cert_index_theorem_test.flat" \
  "$cert_project/artifacts/blaster_cert_index_theorem_test.single-cbor.hex" \
  "$cert_spec" \
  "$cert_theorems" \
  "$cert_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster cert-index artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_cert_index_of_cert_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolCurrentCertIndexIs' \
  '| .CertifyingScript idx _ => idx = expected'
do
  if ! grep -qF -- "$expected" "$cert_spec"; then
    echo -e "${RED}missing cert-index Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem cert_success_uses_expected_index' \
  'cabolCurrentCertIndexIs (cabolInteger_expected_cert_index_of_cert_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$cert_theorems"; then
    echo -e "${RED}missing cert-index Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster cert-index theorem fixture generation${NC}"

cert_accepts_src="test/contracts/blaster_cert_index_accepts_theorem_test.cabol"
cert_accepts_uplc="$TMPDIR/blaster_cert_index_accepts_theorem_test.uplc"
cert_accepts_project="$TMPDIR/blaster-cert-index-accepts"
cert_accepts_spec="$cert_accepts_project/CabolBlaster/Spec.lean"
cert_accepts_theorems="$cert_accepts_project/CabolBlaster/Theorems.lean"
cert_accepts_manifest="$cert_accepts_project/manifest.json"

"$CABOL" compile "$cert_accepts_src" -o "$cert_accepts_uplc" --blaster "$cert_accepts_project" >/dev/null

for path in \
  "$cert_accepts_project/lakefile.lean" \
  "$cert_accepts_project/lean-toolchain" \
  "$cert_accepts_project/CabolBlaster.lean" \
  "$cert_accepts_project/artifacts/blaster_cert_index_accepts_theorem_test.uplc" \
  "$cert_accepts_project/artifacts/blaster_cert_index_accepts_theorem_test.flat" \
  "$cert_accepts_project/artifacts/blaster_cert_index_accepts_theorem_test.single-cbor.hex" \
  "$cert_accepts_spec" \
  "$cert_accepts_theorems" \
  "$cert_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster cert-index accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_cert_index_of_cert_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolCurrentCertIndexIs' \
  '| .CertifyingScript idx _ => idx = expected'
do
  if ! grep -qF -- "$expected" "$cert_accepts_spec"; then
    echo -e "${RED}missing cert-index accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem cert_index_implies_accepts' \
  'cabolCurrentCertIndexIs (cabolInteger_expected_cert_index_of_cert_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_cert_index_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$cert_accepts_theorems"; then
    echo -e "${RED}missing cert-index accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-CERT-INDEX-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_cert_index_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["CERT-INDEX-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$cert_accepts_manifest"; then
    echo -e "${RED}missing cert-index accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$cert_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster cert-index accepts theorem fixture generation${NC}"

cert_index_compare_accepts_src="test/contracts/blaster_cert_index_compare_accepts_theorem_test.cabol"
cert_index_compare_accepts_uplc="$TMPDIR/blaster_cert_index_compare_accepts_theorem_test.uplc"
cert_index_compare_accepts_project="$TMPDIR/blaster-cert-index-compare-accepts"
cert_index_compare_accepts_spec="$cert_index_compare_accepts_project/CabolBlaster/Spec.lean"
cert_index_compare_accepts_theorems="$cert_index_compare_accepts_project/CabolBlaster/Theorems.lean"
cert_index_compare_accepts_manifest="$cert_index_compare_accepts_project/manifest.json"

"$CABOL" compile "$cert_index_compare_accepts_src" -o "$cert_index_compare_accepts_uplc" --blaster "$cert_index_compare_accepts_project" >/dev/null

for path in \
  "$cert_index_compare_accepts_project/lakefile.lean" \
  "$cert_index_compare_accepts_project/lean-toolchain" \
  "$cert_index_compare_accepts_project/CabolBlaster.lean" \
  "$cert_index_compare_accepts_project/artifacts/blaster_cert_index_compare_accepts_theorem_test.uplc" \
  "$cert_index_compare_accepts_project/artifacts/blaster_cert_index_compare_accepts_theorem_test.flat" \
  "$cert_index_compare_accepts_project/artifacts/blaster_cert_index_compare_accepts_theorem_test.single-cbor.hex" \
  "$cert_index_compare_accepts_spec" \
  "$cert_index_compare_accepts_theorems" \
  "$cert_index_compare_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster cert-index-compare accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_max_cert_index_of_cert_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolCurrentCertIndexIntegerCompare' \
  '| .CertifyingScript idx _ =>' \
  'if cabolCompareInteger cmp idx expected then True else False'
do
  if ! grep -qF -- "$expected" "$cert_index_compare_accepts_spec"; then
    echo -e "${RED}missing cert-index-compare accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_index_compare_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem cert_index_bound_implies_accepts' \
  'cabolCurrentCertIndexIntegerCompare CabolIntegerComparison.notGreaterThan (cabolInteger_max_cert_index_of_cert_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_cert_index_compare_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$cert_index_compare_accepts_theorems"; then
    echo -e "${RED}missing cert-index-compare accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_index_compare_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-CERT-INDEX-COMPARE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_cert_index_compare_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["CERT-INDEX-BOUND-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$cert_index_compare_accepts_manifest"; then
    echo -e "${RED}missing cert-index-compare accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$cert_index_compare_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster cert-index-compare accepts theorem fixture generation${NC}"

cert_index_compare_src="test/contracts/blaster_cert_index_comparison_theorem_test.cabol"
cert_index_compare_uplc="$TMPDIR/blaster_cert_index_comparison_theorem_test.uplc"
cert_index_compare_project="$TMPDIR/blaster-cert-index-comparison"
cert_index_compare_spec="$cert_index_compare_project/CabolBlaster/Spec.lean"
cert_index_compare_theorems="$cert_index_compare_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$cert_index_compare_src" -o "$cert_index_compare_uplc" --blaster "$cert_index_compare_project" >/dev/null

for path in \
  "$cert_index_compare_project/lakefile.lean" \
  "$cert_index_compare_project/lean-toolchain" \
  "$cert_index_compare_project/CabolBlaster.lean" \
  "$cert_index_compare_project/artifacts/blaster_cert_index_comparison_theorem_test.uplc" \
  "$cert_index_compare_project/artifacts/blaster_cert_index_comparison_theorem_test.flat" \
  "$cert_index_compare_project/artifacts/blaster_cert_index_comparison_theorem_test.single-cbor.hex" \
  "$cert_index_compare_spec" \
  "$cert_index_compare_theorems" \
  "$cert_index_compare_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster cert-index comparison artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_max_cert_index_of_cert_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolCurrentCertIndexIntegerCompare' \
  '| .CertifyingScript idx _ =>' \
  'if cabolCompareInteger cmp idx expected then True else False'
do
  if ! grep -qF -- "$expected" "$cert_index_compare_spec"; then
    echo -e "${RED}missing cert-index comparison Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_index_compare_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem cert_success_bounds_index' \
  'CURRENT-CERT-INDEX IS NOT GREATER THAN MAX-CERT-INDEX OF CERT-REDEEMER' \
  'cabolCurrentCertIndexIntegerCompare CabolIntegerComparison.notGreaterThan (cabolInteger_max_cert_index_of_cert_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$cert_index_compare_theorems"; then
    echo -e "${RED}missing cert-index comparison Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_index_compare_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster cert-index comparison theorem fixture generation${NC}"

cert_tag_src="test/contracts/blaster_cert_tag_theorem_test.cabol"
cert_tag_uplc="$TMPDIR/blaster_cert_tag_theorem_test.uplc"
cert_tag_project="$TMPDIR/blaster-cert-tag"
cert_tag_spec="$cert_tag_project/CabolBlaster/Spec.lean"
cert_tag_theorems="$cert_tag_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$cert_tag_src" -o "$cert_tag_uplc" --blaster "$cert_tag_project" >/dev/null

for path in \
  "$cert_tag_project/lakefile.lean" \
  "$cert_tag_project/lean-toolchain" \
  "$cert_tag_project/CabolBlaster.lean" \
  "$cert_tag_project/artifacts/blaster_cert_tag_theorem_test.uplc" \
  "$cert_tag_project/artifacts/blaster_cert_tag_theorem_test.flat" \
  "$cert_tag_project/artifacts/blaster_cert_tag_theorem_test.single-cbor.hex" \
  "$cert_tag_spec" \
  "$cert_tag_theorems" \
  "$cert_tag_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster cert-tag artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_cert_tag_of_cert_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolDataConstrTagIs' \
  '| Data.Constr tag _ => tag = expected' \
  'def cabolCurrentCertificateConstrTagIs' \
  '| .CertifyingScript _ cert => cabolDataConstrTagIs expected (IsData.toData cert)'
do
  if ! grep -qF -- "$expected" "$cert_tag_spec"; then
    echo -e "${RED}missing cert-tag Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_tag_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem cert_success_uses_expected_tag' \
  'cabolCurrentCertificateConstrTagIs (cabolInteger_expected_cert_tag_of_cert_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$cert_tag_theorems"; then
    echo -e "${RED}missing cert-tag Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_tag_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster cert-tag theorem fixture generation${NC}"

cert_tag_accepts_src="test/contracts/blaster_cert_tag_accepts_theorem_test.cabol"
cert_tag_accepts_uplc="$TMPDIR/blaster_cert_tag_accepts_theorem_test.uplc"
cert_tag_accepts_project="$TMPDIR/blaster-cert-tag-accepts"
cert_tag_accepts_spec="$cert_tag_accepts_project/CabolBlaster/Spec.lean"
cert_tag_accepts_theorems="$cert_tag_accepts_project/CabolBlaster/Theorems.lean"
cert_tag_accepts_manifest="$cert_tag_accepts_project/manifest.json"

"$CABOL" compile "$cert_tag_accepts_src" -o "$cert_tag_accepts_uplc" --blaster "$cert_tag_accepts_project" >/dev/null

for path in \
  "$cert_tag_accepts_project/lakefile.lean" \
  "$cert_tag_accepts_project/lean-toolchain" \
  "$cert_tag_accepts_project/CabolBlaster.lean" \
  "$cert_tag_accepts_project/artifacts/blaster_cert_tag_accepts_theorem_test.uplc" \
  "$cert_tag_accepts_project/artifacts/blaster_cert_tag_accepts_theorem_test.flat" \
  "$cert_tag_accepts_project/artifacts/blaster_cert_tag_accepts_theorem_test.single-cbor.hex" \
  "$cert_tag_accepts_spec" \
  "$cert_tag_accepts_theorems" \
  "$cert_tag_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster cert-tag accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_cert_tag_of_cert_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolDataConstrTagIs' \
  '| Data.Constr tag _ => tag = expected' \
  'def cabolCurrentCertificateConstrTagIs' \
  '| .CertifyingScript _ cert => cabolDataConstrTagIs expected (IsData.toData cert)'
do
  if ! grep -qF -- "$expected" "$cert_tag_accepts_spec"; then
    echo -e "${RED}missing cert-tag accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_tag_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem cert_tag_implies_accepts' \
  'cabolCurrentCertificateConstrTagIs (cabolInteger_expected_cert_tag_of_cert_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_cert_tag_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$cert_tag_accepts_theorems"; then
    echo -e "${RED}missing cert-tag accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_tag_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-CERT-TAG-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_cert_tag_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["CERT-TAG-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$cert_tag_accepts_manifest"; then
    echo -e "${RED}missing cert-tag accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$cert_tag_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster cert-tag accepts theorem fixture generation${NC}"

cert_data_src="test/contracts/blaster_cert_data_field_theorem_test.cabol"
cert_data_uplc="$TMPDIR/blaster_cert_data_field_theorem_test.uplc"
cert_data_project="$TMPDIR/blaster-cert-data-field"
cert_data_spec="$cert_data_project/CabolBlaster/Spec.lean"
cert_data_theorems="$cert_data_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$cert_data_src" -o "$cert_data_uplc" --blaster "$cert_data_project" >/dev/null

for path in \
  "$cert_data_project/lakefile.lean" \
  "$cert_data_project/lean-toolchain" \
  "$cert_data_project/CabolBlaster.lean" \
  "$cert_data_project/artifacts/blaster_cert_data_field_theorem_test.uplc" \
  "$cert_data_project/artifacts/blaster_cert_data_field_theorem_test.flat" \
  "$cert_data_project/artifacts/blaster_cert_data_field_theorem_test.single-cbor.hex" \
  "$cert_data_spec" \
  "$cert_data_theorems" \
  "$cert_data_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster cert-data-field artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_expected_cert_payload_of_cert_redeemer (ctx : ScriptContext) : Data :=' \
  'match cabolRedeemerPathField [0] ctx with' \
  'def cabolCurrentCertificatePathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .CertifyingScript _ cert => cabolDataPathField path (IsData.toData cert)' \
  'def cabolCurrentCertificateDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :='
do
  if ! grep -qF -- "$expected" "$cert_data_spec"; then
    echo -e "${RED}missing cert-data-field Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_data_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolData_expected_cert_payload_of_cert_redeemer'
do
  if grep -qF -- "$forbidden" "$cert_data_spec"; then
    echo -e "${RED}unexpected cert-data-field Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$cert_data_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem cert_success_uses_expected_payload' \
  'cabolCurrentCertificateDataFieldEquals 0 (cabolData_expected_cert_payload_of_cert_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$cert_data_theorems"; then
    echo -e "${RED}missing cert-data-field Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_data_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster cert-data-field theorem fixture generation${NC}"

cert_data_accepts_src="test/contracts/blaster_cert_data_field_accepts_theorem_test.cabol"
cert_data_accepts_uplc="$TMPDIR/blaster_cert_data_field_accepts_theorem_test.uplc"
cert_data_accepts_project="$TMPDIR/blaster-cert-data-field-accepts"
cert_data_accepts_spec="$cert_data_accepts_project/CabolBlaster/Spec.lean"
cert_data_accepts_theorems="$cert_data_accepts_project/CabolBlaster/Theorems.lean"
cert_data_accepts_manifest="$cert_data_accepts_project/manifest.json"

"$CABOL" compile "$cert_data_accepts_src" -o "$cert_data_accepts_uplc" --blaster "$cert_data_accepts_project" >/dev/null

for path in \
  "$cert_data_accepts_project/lakefile.lean" \
  "$cert_data_accepts_project/lean-toolchain" \
  "$cert_data_accepts_project/CabolBlaster.lean" \
  "$cert_data_accepts_project/artifacts/blaster_cert_data_field_accepts_theorem_test.uplc" \
  "$cert_data_accepts_project/artifacts/blaster_cert_data_field_accepts_theorem_test.flat" \
  "$cert_data_accepts_project/artifacts/blaster_cert_data_field_accepts_theorem_test.single-cbor.hex" \
  "$cert_data_accepts_spec" \
  "$cert_data_accepts_theorems" \
  "$cert_data_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster cert-data-field accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_expected_cert_payload_of_cert_redeemer (ctx : ScriptContext) : Data :=' \
  'match cabolRedeemerPathField [0] ctx with' \
  'def cabolCurrentCertificatePathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .CertifyingScript _ cert => cabolDataPathField path (IsData.toData cert)' \
  'def cabolCurrentCertificateDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :='
do
  if ! grep -qF -- "$expected" "$cert_data_accepts_spec"; then
    echo -e "${RED}missing cert-data-field accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_data_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem cert_payload_implies_accepts' \
  'cabolCurrentCertificateDataFieldEquals 0 (cabolData_expected_cert_payload_of_cert_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_cert_data_field_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$cert_data_accepts_theorems"; then
    echo -e "${RED}missing cert-data-field accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_data_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-CERT-DATA-FIELD-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_cert_data_field_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["CERT-PAYLOAD-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$cert_data_accepts_manifest"; then
    echo -e "${RED}missing cert-data-field accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$cert_data_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster cert-data-field accepts theorem fixture generation${NC}"

cert_data_compare_accepts_src="test/contracts/blaster_cert_data_field_compare_accepts_theorem_test.cabol"
cert_data_compare_accepts_uplc="$TMPDIR/blaster_cert_data_field_compare_accepts_theorem_test.uplc"
cert_data_compare_accepts_project="$TMPDIR/blaster-cert-data-field-compare-accepts"
cert_data_compare_accepts_spec="$cert_data_compare_accepts_project/CabolBlaster/Spec.lean"
cert_data_compare_accepts_theorems="$cert_data_compare_accepts_project/CabolBlaster/Theorems.lean"
cert_data_compare_accepts_manifest="$cert_data_compare_accepts_project/manifest.json"

"$CABOL" compile "$cert_data_compare_accepts_src" -o "$cert_data_compare_accepts_uplc" --blaster "$cert_data_compare_accepts_project" >/dev/null

for path in \
  "$cert_data_compare_accepts_project/lakefile.lean" \
  "$cert_data_compare_accepts_project/lean-toolchain" \
  "$cert_data_compare_accepts_project/CabolBlaster.lean" \
  "$cert_data_compare_accepts_project/artifacts/blaster_cert_data_field_compare_accepts_theorem_test.uplc" \
  "$cert_data_compare_accepts_project/artifacts/blaster_cert_data_field_compare_accepts_theorem_test.flat" \
  "$cert_data_compare_accepts_project/artifacts/blaster_cert_data_field_compare_accepts_theorem_test.single-cbor.hex" \
  "$cert_data_compare_accepts_spec" \
  "$cert_data_compare_accepts_theorems" \
  "$cert_data_compare_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster cert-data-field-compare accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_min_cert_value_of_cert_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolCurrentCertificatePathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .CertifyingScript _ cert => cabolDataPathField path (IsData.toData cert)' \
  'def cabolDataIntegerCompare' \
  'def cabolCurrentCertificateDataFieldIntegerCompare'
do
  if ! grep -qF -- "$expected" "$cert_data_compare_accepts_spec"; then
    echo -e "${RED}missing cert-data-field-compare accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_data_compare_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem cert_value_bound_implies_accepts' \
  'cabolCurrentCertificateDataFieldIntegerCompare 0 CabolIntegerComparison.notLessThan (cabolInteger_min_cert_value_of_cert_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_cert_data_field_compare_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$cert_data_compare_accepts_theorems"; then
    echo -e "${RED}missing cert-data-field-compare accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_data_compare_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-CERT-DATA-FIELD-COMPARE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_cert_data_field_compare_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["CERT-VALUE-BOUND-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$cert_data_compare_accepts_manifest"; then
    echo -e "${RED}missing cert-data-field-compare accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$cert_data_compare_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster cert-data-field-compare accepts theorem fixture generation${NC}"

cert_data_tag_accepts_src="test/contracts/blaster_cert_data_field_tag_accepts_theorem_test.cabol"
cert_data_tag_accepts_uplc="$TMPDIR/blaster_cert_data_field_tag_accepts_theorem_test.uplc"
cert_data_tag_accepts_project="$TMPDIR/blaster-cert-data-field-tag-accepts"
cert_data_tag_accepts_spec="$cert_data_tag_accepts_project/CabolBlaster/Spec.lean"
cert_data_tag_accepts_theorems="$cert_data_tag_accepts_project/CabolBlaster/Theorems.lean"
cert_data_tag_accepts_manifest="$cert_data_tag_accepts_project/manifest.json"

"$CABOL" compile "$cert_data_tag_accepts_src" -o "$cert_data_tag_accepts_uplc" --blaster "$cert_data_tag_accepts_project" >/dev/null

for path in \
  "$cert_data_tag_accepts_project/lakefile.lean" \
  "$cert_data_tag_accepts_project/lean-toolchain" \
  "$cert_data_tag_accepts_project/CabolBlaster.lean" \
  "$cert_data_tag_accepts_project/artifacts/blaster_cert_data_field_tag_accepts_theorem_test.uplc" \
  "$cert_data_tag_accepts_project/artifacts/blaster_cert_data_field_tag_accepts_theorem_test.flat" \
  "$cert_data_tag_accepts_project/artifacts/blaster_cert_data_field_tag_accepts_theorem_test.single-cbor.hex" \
  "$cert_data_tag_accepts_spec" \
  "$cert_data_tag_accepts_theorems" \
  "$cert_data_tag_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster cert-data-field-tag accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_cert_payload_tag_of_cert_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolDataConstrTagIs' \
  '| Data.Constr tag _ => tag = expected' \
  'def cabolCurrentCertificatePathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .CertifyingScript _ cert => cabolDataPathField path (IsData.toData cert)' \
  'def cabolCurrentCertificateDataFieldConstrTagIs (idx : Nat) (expected : Integer) (ctx : ScriptContext) : Prop :='
do
  if ! grep -qF -- "$expected" "$cert_data_tag_accepts_spec"; then
    echo -e "${RED}missing cert-data-field-tag accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_data_tag_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem cert_payload_tag_implies_accepts' \
  'cabolCurrentCertificateDataFieldConstrTagIs 0 (cabolInteger_expected_cert_payload_tag_of_cert_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_cert_data_field_tag_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$cert_data_tag_accepts_theorems"; then
    echo -e "${RED}missing cert-data-field-tag accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_data_tag_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-CERT-DATA-FIELD-TAG-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_cert_data_field_tag_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["CERT-PAYLOAD-TAG-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$cert_data_tag_accepts_manifest"; then
    echo -e "${RED}missing cert-data-field-tag accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$cert_data_tag_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster cert-data-field-tag accepts theorem fixture generation${NC}"

cert_current_src="test/contracts/blaster_cert_current_certificate_fields_theorem_test.cabol"
cert_current_uplc="$TMPDIR/blaster_cert_current_certificate_fields_theorem_test.uplc"
cert_current_project="$TMPDIR/blaster-cert-current-certificate-fields"
cert_current_spec="$cert_current_project/CabolBlaster/Spec.lean"
cert_current_theorems="$cert_current_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$cert_current_src" -o "$cert_current_uplc" --blaster "$cert_current_project" >/dev/null

for path in \
  "$cert_current_project/lakefile.lean" \
  "$cert_current_project/lean-toolchain" \
  "$cert_current_project/CabolBlaster.lean" \
  "$cert_current_project/artifacts/blaster_cert_current_certificate_fields_theorem_test.uplc" \
  "$cert_current_project/artifacts/blaster_cert_current_certificate_fields_theorem_test.flat" \
  "$cert_current_project/artifacts/blaster_cert_current_certificate_fields_theorem_test.single-cbor.hex" \
  "$cert_current_spec" \
  "$cert_current_theorems" \
  "$cert_current_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster cert-current-certificate artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_cert_certificate (ctx : ScriptContext) : Data :=' \
  '| .CertifyingScript _ cert => IsData.toData cert' \
  'def cabolCurrentCertificateIs (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'def cabolData_expected_cert_payload_of_cert_certificate (ctx : ScriptContext) : Data :=' \
  'match cabolCurrentCertificatePathField [0] ctx with' \
  'def cabolInteger_expected_cert_payload_tag_of_cert_certificate (ctx : ScriptContext) : Integer :=' \
  'match cabolCurrentCertificateIntegerPathField [1] ctx with' \
  'def cabolCurrentCertificateIntegerPathField (path : List Nat) (ctx : ScriptContext) : Option Integer :='
do
  if ! grep -qF -- "$expected" "$cert_current_spec"; then
    echo -e "${RED}missing cert-current-certificate Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_current_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolData_expected_cert_payload_of_cert_certificate' \
  'opaque cabolInteger_expected_cert_payload_tag_of_cert_certificate'
do
  if grep -qF -- "$forbidden" "$cert_current_spec"; then
    echo -e "${RED}unexpected cert-current-certificate Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$cert_current_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem cert_success_uses_current_certificate_fields' \
  'cabolCurrentCertificateIs (cabolData_cert_certificate ctx) ctx' \
  'cabolCurrentCertificateDataFieldEquals 0 (cabolData_expected_cert_payload_of_cert_certificate ctx) ctx' \
  'cabolCurrentCertificateDataFieldConstrTagIs 0 (cabolInteger_expected_cert_payload_tag_of_cert_certificate ctx) ctx'
do
  if ! grep -qF -- "$expected" "$cert_current_theorems"; then
    echo -e "${RED}missing cert-current-certificate Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$cert_current_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster cert-current-certificate theorem fixture generation${NC}"

cert_current_accepts_src="test/contracts/blaster_cert_current_certificate_accepts_theorem_test.cabol"
cert_current_accepts_project="$TMPDIR/blaster-cert-current-certificate-accepts"

compile_whole_current_accepts_fixture \
  "cert-current-certificate accepts" \
  "$cert_current_accepts_src" \
  "$cert_current_accepts_project" \
  "blaster_cert_current_certificate_accepts_theorem_test" \
  "BLASTER-CERT-CURRENT-CERTIFICATE-ACCEPTS-THEOREM-TEST" \
  "theorem cert_success_uses_current_certificate" \
  "def cabolData_cert_certificate (ctx : ScriptContext) : Data :=" \
  "| .CertifyingScript _ cert => IsData.toData cert" \
  "def cabolCurrentCertificateIs (expected : Data) (ctx : ScriptContext) : Prop :=" \
  "cabolCurrentCertificateIs (cabolData_cert_certificate ctx) ctx" \
  "SCRIPT ACCEPTS THEN CURRENT-CERTIFICATE IS CERT-CERTIFICATE" \
  "opaque cabolData_cert_certificate"

proposal_src="test/contracts/blaster_proposal_index_theorem_test.cabol"
proposal_uplc="$TMPDIR/blaster_proposal_index_theorem_test.uplc"
proposal_project="$TMPDIR/blaster-proposal-index"
proposal_spec="$proposal_project/CabolBlaster/Spec.lean"
proposal_theorems="$proposal_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$proposal_src" -o "$proposal_uplc" --blaster "$proposal_project" >/dev/null

for path in \
  "$proposal_project/lakefile.lean" \
  "$proposal_project/lean-toolchain" \
  "$proposal_project/CabolBlaster.lean" \
  "$proposal_project/artifacts/blaster_proposal_index_theorem_test.uplc" \
  "$proposal_project/artifacts/blaster_proposal_index_theorem_test.flat" \
  "$proposal_project/artifacts/blaster_proposal_index_theorem_test.single-cbor.hex" \
  "$proposal_spec" \
  "$proposal_theorems" \
  "$proposal_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster proposal-index artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_proposal_index_of_proposal_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolCurrentProposalIndexIs' \
  '| .ProposingScript idx _ => idx = expected'
do
  if ! grep -qF -- "$expected" "$proposal_spec"; then
    echo -e "${RED}missing proposal-index Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem proposal_success_uses_expected_index' \
  'cabolCurrentProposalIndexIs (cabolInteger_expected_proposal_index_of_proposal_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$proposal_theorems"; then
    echo -e "${RED}missing proposal-index Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster proposal-index theorem fixture generation${NC}"

proposal_accepts_src="test/contracts/blaster_proposal_index_accepts_theorem_test.cabol"
proposal_accepts_uplc="$TMPDIR/blaster_proposal_index_accepts_theorem_test.uplc"
proposal_accepts_project="$TMPDIR/blaster-proposal-index-accepts"
proposal_accepts_spec="$proposal_accepts_project/CabolBlaster/Spec.lean"
proposal_accepts_theorems="$proposal_accepts_project/CabolBlaster/Theorems.lean"
proposal_accepts_manifest="$proposal_accepts_project/manifest.json"

"$CABOL" compile "$proposal_accepts_src" -o "$proposal_accepts_uplc" --blaster "$proposal_accepts_project" >/dev/null

for path in \
  "$proposal_accepts_project/lakefile.lean" \
  "$proposal_accepts_project/lean-toolchain" \
  "$proposal_accepts_project/CabolBlaster.lean" \
  "$proposal_accepts_project/artifacts/blaster_proposal_index_accepts_theorem_test.uplc" \
  "$proposal_accepts_project/artifacts/blaster_proposal_index_accepts_theorem_test.flat" \
  "$proposal_accepts_project/artifacts/blaster_proposal_index_accepts_theorem_test.single-cbor.hex" \
  "$proposal_accepts_spec" \
  "$proposal_accepts_theorems" \
  "$proposal_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster proposal-index accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_proposal_index_of_proposal_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolCurrentProposalIndexIs' \
  '| .ProposingScript idx _ => idx = expected'
do
  if ! grep -qF -- "$expected" "$proposal_accepts_spec"; then
    echo -e "${RED}missing proposal-index accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem proposal_index_implies_accepts' \
  'cabolCurrentProposalIndexIs (cabolInteger_expected_proposal_index_of_proposal_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_proposal_index_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$proposal_accepts_theorems"; then
    echo -e "${RED}missing proposal-index accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-PROPOSAL-INDEX-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_proposal_index_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["PROPOSAL-INDEX-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$proposal_accepts_manifest"; then
    echo -e "${RED}missing proposal-index accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster proposal-index accepts theorem fixture generation${NC}"

proposal_index_compare_accepts_src="test/contracts/blaster_proposal_index_compare_accepts_theorem_test.cabol"
proposal_index_compare_accepts_uplc="$TMPDIR/blaster_proposal_index_compare_accepts_theorem_test.uplc"
proposal_index_compare_accepts_project="$TMPDIR/blaster-proposal-index-compare-accepts"
proposal_index_compare_accepts_spec="$proposal_index_compare_accepts_project/CabolBlaster/Spec.lean"
proposal_index_compare_accepts_theorems="$proposal_index_compare_accepts_project/CabolBlaster/Theorems.lean"
proposal_index_compare_accepts_manifest="$proposal_index_compare_accepts_project/manifest.json"

"$CABOL" compile "$proposal_index_compare_accepts_src" -o "$proposal_index_compare_accepts_uplc" --blaster "$proposal_index_compare_accepts_project" >/dev/null

for path in \
  "$proposal_index_compare_accepts_project/lakefile.lean" \
  "$proposal_index_compare_accepts_project/lean-toolchain" \
  "$proposal_index_compare_accepts_project/CabolBlaster.lean" \
  "$proposal_index_compare_accepts_project/artifacts/blaster_proposal_index_compare_accepts_theorem_test.uplc" \
  "$proposal_index_compare_accepts_project/artifacts/blaster_proposal_index_compare_accepts_theorem_test.flat" \
  "$proposal_index_compare_accepts_project/artifacts/blaster_proposal_index_compare_accepts_theorem_test.single-cbor.hex" \
  "$proposal_index_compare_accepts_spec" \
  "$proposal_index_compare_accepts_theorems" \
  "$proposal_index_compare_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster proposal-index-compare accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_min_proposal_index_of_proposal_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolCurrentProposalIndexIntegerCompare' \
  '| .ProposingScript idx _ =>' \
  'if cabolCompareInteger cmp idx expected then True else False'
do
  if ! grep -qF -- "$expected" "$proposal_index_compare_accepts_spec"; then
    echo -e "${RED}missing proposal-index-compare accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_index_compare_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem proposal_index_bound_implies_accepts' \
  'cabolCurrentProposalIndexIntegerCompare CabolIntegerComparison.notLessThan (cabolInteger_min_proposal_index_of_proposal_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_proposal_index_compare_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$proposal_index_compare_accepts_theorems"; then
    echo -e "${RED}missing proposal-index-compare accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_index_compare_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-PROPOSAL-INDEX-COMPARE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_proposal_index_compare_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["PROPOSAL-INDEX-BOUND-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$proposal_index_compare_accepts_manifest"; then
    echo -e "${RED}missing proposal-index-compare accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_index_compare_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster proposal-index-compare accepts theorem fixture generation${NC}"

proposal_tag_src="test/contracts/blaster_proposal_tag_theorem_test.cabol"
proposal_tag_uplc="$TMPDIR/blaster_proposal_tag_theorem_test.uplc"
proposal_tag_project="$TMPDIR/blaster-proposal-tag"
proposal_tag_spec="$proposal_tag_project/CabolBlaster/Spec.lean"
proposal_tag_theorems="$proposal_tag_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$proposal_tag_src" -o "$proposal_tag_uplc" --blaster "$proposal_tag_project" >/dev/null

for path in \
  "$proposal_tag_project/lakefile.lean" \
  "$proposal_tag_project/lean-toolchain" \
  "$proposal_tag_project/CabolBlaster.lean" \
  "$proposal_tag_project/artifacts/blaster_proposal_tag_theorem_test.uplc" \
  "$proposal_tag_project/artifacts/blaster_proposal_tag_theorem_test.flat" \
  "$proposal_tag_project/artifacts/blaster_proposal_tag_theorem_test.single-cbor.hex" \
  "$proposal_tag_spec" \
  "$proposal_tag_theorems" \
  "$proposal_tag_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster proposal-tag artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_proposal_tag_of_proposal_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolCurrentProposalConstrTagIs' \
  '| .ProposingScript _ proposal => cabolDataConstrTagIs expected (IsData.toData proposal)'
do
  if ! grep -qF -- "$expected" "$proposal_tag_spec"; then
    echo -e "${RED}missing proposal-tag Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_tag_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem proposal_success_uses_expected_proposal' \
  'cabolCurrentProposalConstrTagIs (cabolInteger_expected_proposal_tag_of_proposal_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$proposal_tag_theorems"; then
    echo -e "${RED}missing proposal-tag Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_tag_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster proposal-tag theorem fixture generation${NC}"

proposal_tag_accepts_src="test/contracts/blaster_proposal_tag_accepts_theorem_test.cabol"
proposal_tag_accepts_uplc="$TMPDIR/blaster_proposal_tag_accepts_theorem_test.uplc"
proposal_tag_accepts_project="$TMPDIR/blaster-proposal-tag-accepts"
proposal_tag_accepts_spec="$proposal_tag_accepts_project/CabolBlaster/Spec.lean"
proposal_tag_accepts_theorems="$proposal_tag_accepts_project/CabolBlaster/Theorems.lean"
proposal_tag_accepts_manifest="$proposal_tag_accepts_project/manifest.json"

"$CABOL" compile "$proposal_tag_accepts_src" -o "$proposal_tag_accepts_uplc" --blaster "$proposal_tag_accepts_project" >/dev/null

for path in \
  "$proposal_tag_accepts_project/lakefile.lean" \
  "$proposal_tag_accepts_project/lean-toolchain" \
  "$proposal_tag_accepts_project/CabolBlaster.lean" \
  "$proposal_tag_accepts_project/artifacts/blaster_proposal_tag_accepts_theorem_test.uplc" \
  "$proposal_tag_accepts_project/artifacts/blaster_proposal_tag_accepts_theorem_test.flat" \
  "$proposal_tag_accepts_project/artifacts/blaster_proposal_tag_accepts_theorem_test.single-cbor.hex" \
  "$proposal_tag_accepts_spec" \
  "$proposal_tag_accepts_theorems" \
  "$proposal_tag_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster proposal-tag accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_proposal_tag_of_proposal_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolDataConstrTagIs' \
  '| Data.Constr tag _ => tag = expected' \
  'def cabolCurrentProposalConstrTagIs' \
  '| .ProposingScript _ proposal => cabolDataConstrTagIs expected (IsData.toData proposal)'
do
  if ! grep -qF -- "$expected" "$proposal_tag_accepts_spec"; then
    echo -e "${RED}missing proposal-tag accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_tag_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem proposal_tag_implies_accepts' \
  'cabolCurrentProposalConstrTagIs (cabolInteger_expected_proposal_tag_of_proposal_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_proposal_tag_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$proposal_tag_accepts_theorems"; then
    echo -e "${RED}missing proposal-tag accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_tag_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-PROPOSAL-TAG-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_proposal_tag_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["PROPOSAL-TAG-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$proposal_tag_accepts_manifest"; then
    echo -e "${RED}missing proposal-tag accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_tag_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster proposal-tag accepts theorem fixture generation${NC}"

proposal_action_src="test/contracts/blaster_proposal_action_tag_theorem_test.cabol"
proposal_action_uplc="$TMPDIR/blaster_proposal_action_tag_theorem_test.uplc"
proposal_action_project="$TMPDIR/blaster-proposal-action-tag"
proposal_action_spec="$proposal_action_project/CabolBlaster/Spec.lean"
proposal_action_theorems="$proposal_action_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$proposal_action_src" -o "$proposal_action_uplc" --blaster "$proposal_action_project" >/dev/null

for path in \
  "$proposal_action_project/lakefile.lean" \
  "$proposal_action_project/lean-toolchain" \
  "$proposal_action_project/CabolBlaster.lean" \
  "$proposal_action_project/artifacts/blaster_proposal_action_tag_theorem_test.uplc" \
  "$proposal_action_project/artifacts/blaster_proposal_action_tag_theorem_test.flat" \
  "$proposal_action_project/artifacts/blaster_proposal_action_tag_theorem_test.single-cbor.hex" \
  "$proposal_action_spec" \
  "$proposal_action_theorems" \
  "$proposal_action_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster proposal-action artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_action_tag_of_proposal_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolCurrentProposalActionConstrTagIs' \
  '| .ProposingScript _ proposal => cabolDataConstrTagIs expected proposal.ppGovernanceAction'
do
  if ! grep -qF -- "$expected" "$proposal_action_spec"; then
    echo -e "${RED}missing proposal-action Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_action_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem proposal_success_uses_expected_action' \
  'cabolCurrentProposalActionConstrTagIs (cabolInteger_expected_action_tag_of_proposal_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$proposal_action_theorems"; then
    echo -e "${RED}missing proposal-action Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_action_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster proposal-action theorem fixture generation${NC}"

proposal_action_accepts_src="test/contracts/blaster_proposal_action_tag_accepts_theorem_test.cabol"
proposal_action_accepts_uplc="$TMPDIR/blaster_proposal_action_tag_accepts_theorem_test.uplc"
proposal_action_accepts_project="$TMPDIR/blaster-proposal-action-tag-accepts"
proposal_action_accepts_spec="$proposal_action_accepts_project/CabolBlaster/Spec.lean"
proposal_action_accepts_theorems="$proposal_action_accepts_project/CabolBlaster/Theorems.lean"
proposal_action_accepts_manifest="$proposal_action_accepts_project/manifest.json"

"$CABOL" compile "$proposal_action_accepts_src" -o "$proposal_action_accepts_uplc" --blaster "$proposal_action_accepts_project" >/dev/null

for path in \
  "$proposal_action_accepts_project/lakefile.lean" \
  "$proposal_action_accepts_project/lean-toolchain" \
  "$proposal_action_accepts_project/CabolBlaster.lean" \
  "$proposal_action_accepts_project/artifacts/blaster_proposal_action_tag_accepts_theorem_test.uplc" \
  "$proposal_action_accepts_project/artifacts/blaster_proposal_action_tag_accepts_theorem_test.flat" \
  "$proposal_action_accepts_project/artifacts/blaster_proposal_action_tag_accepts_theorem_test.single-cbor.hex" \
  "$proposal_action_accepts_spec" \
  "$proposal_action_accepts_theorems" \
  "$proposal_action_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster proposal-action accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_action_tag_of_proposal_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolDataConstrTagIs' \
  '| Data.Constr tag _ => tag = expected' \
  'def cabolCurrentProposalActionConstrTagIs' \
  '| .ProposingScript _ proposal => cabolDataConstrTagIs expected proposal.ppGovernanceAction'
do
  if ! grep -qF -- "$expected" "$proposal_action_accepts_spec"; then
    echo -e "${RED}missing proposal-action accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_action_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem proposal_action_tag_implies_accepts' \
  'cabolCurrentProposalActionConstrTagIs (cabolInteger_expected_action_tag_of_proposal_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_proposal_action_tag_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$proposal_action_accepts_theorems"; then
    echo -e "${RED}missing proposal-action accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_action_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-PROPOSAL-ACTION-TAG-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_proposal_action_tag_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["PROPOSAL-ACTION-TAG-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$proposal_action_accepts_manifest"; then
    echo -e "${RED}missing proposal-action accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_action_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster proposal-action accepts theorem fixture generation${NC}"

proposal_action_data_src="test/contracts/blaster_proposal_action_data_field_theorem_test.cabol"
proposal_action_data_uplc="$TMPDIR/blaster_proposal_action_data_field_theorem_test.uplc"
proposal_action_data_project="$TMPDIR/blaster-proposal-action-data-field"
proposal_action_data_spec="$proposal_action_data_project/CabolBlaster/Spec.lean"
proposal_action_data_theorems="$proposal_action_data_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$proposal_action_data_src" -o "$proposal_action_data_uplc" --blaster "$proposal_action_data_project" >/dev/null

for path in \
  "$proposal_action_data_project/lakefile.lean" \
  "$proposal_action_data_project/lean-toolchain" \
  "$proposal_action_data_project/CabolBlaster.lean" \
  "$proposal_action_data_project/artifacts/blaster_proposal_action_data_field_theorem_test.uplc" \
  "$proposal_action_data_project/artifacts/blaster_proposal_action_data_field_theorem_test.flat" \
  "$proposal_action_data_project/artifacts/blaster_proposal_action_data_field_theorem_test.single-cbor.hex" \
  "$proposal_action_data_spec" \
  "$proposal_action_data_theorems" \
  "$proposal_action_data_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster proposal-action-data-field artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_expected_action_destination_of_proposal_redeemer (ctx : ScriptContext) : Data :=' \
  'match cabolRedeemerPathField [0] ctx with' \
  'def cabolCurrentProposalActionPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .ProposingScript _ proposal => cabolDataPathField path proposal.ppGovernanceAction' \
  'def cabolCurrentProposalActionDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :='
do
  if ! grep -qF -- "$expected" "$proposal_action_data_spec"; then
    echo -e "${RED}missing proposal-action-data-field Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_action_data_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolData_expected_action_destination_of_proposal_redeemer'
do
  if grep -qF -- "$forbidden" "$proposal_action_data_spec"; then
    echo -e "${RED}unexpected proposal-action-data-field Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$proposal_action_data_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem proposal_success_uses_expected_action_destination' \
  'cabolCurrentProposalActionDataFieldEquals 0 (cabolData_expected_action_destination_of_proposal_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$proposal_action_data_theorems"; then
    echo -e "${RED}missing proposal-action-data-field Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_action_data_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster proposal-action-data-field theorem fixture generation${NC}"

proposal_action_data_accepts_src="test/contracts/blaster_proposal_action_data_field_accepts_theorem_test.cabol"
proposal_action_data_accepts_uplc="$TMPDIR/blaster_proposal_action_data_field_accepts_theorem_test.uplc"
proposal_action_data_accepts_project="$TMPDIR/blaster-proposal-action-data-field-accepts"
proposal_action_data_accepts_spec="$proposal_action_data_accepts_project/CabolBlaster/Spec.lean"
proposal_action_data_accepts_theorems="$proposal_action_data_accepts_project/CabolBlaster/Theorems.lean"
proposal_action_data_accepts_manifest="$proposal_action_data_accepts_project/manifest.json"

"$CABOL" compile "$proposal_action_data_accepts_src" -o "$proposal_action_data_accepts_uplc" --blaster "$proposal_action_data_accepts_project" >/dev/null

for path in \
  "$proposal_action_data_accepts_project/lakefile.lean" \
  "$proposal_action_data_accepts_project/lean-toolchain" \
  "$proposal_action_data_accepts_project/CabolBlaster.lean" \
  "$proposal_action_data_accepts_project/artifacts/blaster_proposal_action_data_field_accepts_theorem_test.uplc" \
  "$proposal_action_data_accepts_project/artifacts/blaster_proposal_action_data_field_accepts_theorem_test.flat" \
  "$proposal_action_data_accepts_project/artifacts/blaster_proposal_action_data_field_accepts_theorem_test.single-cbor.hex" \
  "$proposal_action_data_accepts_spec" \
  "$proposal_action_data_accepts_theorems" \
  "$proposal_action_data_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster proposal-action-data-field accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_expected_action_destination_of_proposal_redeemer (ctx : ScriptContext) : Data :=' \
  'match cabolRedeemerPathField [0] ctx with' \
  'def cabolCurrentProposalActionPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .ProposingScript _ proposal => cabolDataPathField path proposal.ppGovernanceAction' \
  'def cabolCurrentProposalActionDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'match cabolCurrentProposalActionPathField [idx] ctx with'
do
  if ! grep -qF -- "$expected" "$proposal_action_data_accepts_spec"; then
    echo -e "${RED}missing proposal-action-data-field accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_action_data_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem proposal_action_destination_implies_accepts' \
  'cabolCurrentProposalActionDataFieldEquals 0 (cabolData_expected_action_destination_of_proposal_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_proposal_action_data_field_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$proposal_action_data_accepts_theorems"; then
    echo -e "${RED}missing proposal-action-data-field accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_action_data_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-PROPOSAL-ACTION-DATA-FIELD-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_proposal_action_data_field_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["PROPOSAL-ACTION-DESTINATION-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$proposal_action_data_accepts_manifest"; then
    echo -e "${RED}missing proposal-action-data-field accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_action_data_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster proposal-action-data-field accepts theorem fixture generation${NC}"

proposal_action_data_compare_accepts_src="test/contracts/blaster_proposal_action_data_field_compare_accepts_theorem_test.cabol"
proposal_action_data_compare_accepts_uplc="$TMPDIR/blaster_proposal_action_data_field_compare_accepts_theorem_test.uplc"
proposal_action_data_compare_accepts_project="$TMPDIR/blaster-proposal-action-data-field-compare-accepts"
proposal_action_data_compare_accepts_spec="$proposal_action_data_compare_accepts_project/CabolBlaster/Spec.lean"
proposal_action_data_compare_accepts_theorems="$proposal_action_data_compare_accepts_project/CabolBlaster/Theorems.lean"
proposal_action_data_compare_accepts_manifest="$proposal_action_data_compare_accepts_project/manifest.json"

"$CABOL" compile "$proposal_action_data_compare_accepts_src" -o "$proposal_action_data_compare_accepts_uplc" --blaster "$proposal_action_data_compare_accepts_project" >/dev/null

for path in \
  "$proposal_action_data_compare_accepts_project/lakefile.lean" \
  "$proposal_action_data_compare_accepts_project/lean-toolchain" \
  "$proposal_action_data_compare_accepts_project/CabolBlaster.lean" \
  "$proposal_action_data_compare_accepts_project/artifacts/blaster_proposal_action_data_field_compare_accepts_theorem_test.uplc" \
  "$proposal_action_data_compare_accepts_project/artifacts/blaster_proposal_action_data_field_compare_accepts_theorem_test.flat" \
  "$proposal_action_data_compare_accepts_project/artifacts/blaster_proposal_action_data_field_compare_accepts_theorem_test.single-cbor.hex" \
  "$proposal_action_data_compare_accepts_spec" \
  "$proposal_action_data_compare_accepts_theorems" \
  "$proposal_action_data_compare_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster proposal-action-data-field-compare accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_action_lower_bound_of_proposal_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolCurrentProposalActionPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .ProposingScript _ proposal => cabolDataPathField path proposal.ppGovernanceAction' \
  'def cabolDataIntegerCompare' \
  'def cabolCurrentProposalActionDataFieldIntegerCompare'
do
  if ! grep -qF -- "$expected" "$proposal_action_data_compare_accepts_spec"; then
    echo -e "${RED}missing proposal-action-data-field-compare accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_action_data_compare_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem proposal_action_value_bound_implies_accepts' \
  'cabolCurrentProposalActionDataFieldIntegerCompare 0 CabolIntegerComparison.greaterThan (cabolInteger_action_lower_bound_of_proposal_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_proposal_action_data_field_compare_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$proposal_action_data_compare_accepts_theorems"; then
    echo -e "${RED}missing proposal-action-data-field-compare accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_action_data_compare_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-PROPOSAL-ACTION-DATA-FIELD-COMPARE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_proposal_action_data_field_compare_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["PROPOSAL-ACTION-VALUE-BOUND-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$proposal_action_data_compare_accepts_manifest"; then
    echo -e "${RED}missing proposal-action-data-field-compare accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_action_data_compare_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster proposal-action-data-field-compare accepts theorem fixture generation${NC}"

proposal_action_data_tag_src="test/contracts/blaster_proposal_action_data_field_tag_theorem_test.cabol"
proposal_action_data_tag_uplc="$TMPDIR/blaster_proposal_action_data_field_tag_theorem_test.uplc"
proposal_action_data_tag_project="$TMPDIR/blaster-proposal-action-data-field-tag"
proposal_action_data_tag_spec="$proposal_action_data_tag_project/CabolBlaster/Spec.lean"
proposal_action_data_tag_theorems="$proposal_action_data_tag_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$proposal_action_data_tag_src" -o "$proposal_action_data_tag_uplc" --blaster "$proposal_action_data_tag_project" >/dev/null

for path in \
  "$proposal_action_data_tag_project/lakefile.lean" \
  "$proposal_action_data_tag_project/lean-toolchain" \
  "$proposal_action_data_tag_project/CabolBlaster.lean" \
  "$proposal_action_data_tag_project/artifacts/blaster_proposal_action_data_field_tag_theorem_test.uplc" \
  "$proposal_action_data_tag_project/artifacts/blaster_proposal_action_data_field_tag_theorem_test.flat" \
  "$proposal_action_data_tag_project/artifacts/blaster_proposal_action_data_field_tag_theorem_test.single-cbor.hex" \
  "$proposal_action_data_tag_spec" \
  "$proposal_action_data_tag_theorems" \
  "$proposal_action_data_tag_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster proposal-action-data-field-tag artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_action_destination_tag_of_proposal_redeemer (ctx : ScriptContext) : Integer :=' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolCurrentProposalActionPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .ProposingScript _ proposal => cabolDataPathField path proposal.ppGovernanceAction' \
  'def cabolCurrentProposalActionDataFieldConstrTagIs (idx : Nat) (expected : Integer) (ctx : ScriptContext) : Prop :='
do
  if ! grep -qF -- "$expected" "$proposal_action_data_tag_spec"; then
    echo -e "${RED}missing proposal-action-data-field-tag Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_action_data_tag_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolInteger_expected_action_destination_tag_of_proposal_redeemer'
do
  if grep -qF -- "$forbidden" "$proposal_action_data_tag_spec"; then
    echo -e "${RED}unexpected proposal-action-data-field-tag Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$proposal_action_data_tag_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem proposal_success_uses_expected_action_destination_shape' \
  'cabolCurrentProposalActionDataFieldConstrTagIs 0 (cabolInteger_expected_action_destination_tag_of_proposal_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$proposal_action_data_tag_theorems"; then
    echo -e "${RED}missing proposal-action-data-field-tag Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_action_data_tag_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster proposal-action-data-field-tag theorem fixture generation${NC}"

proposal_action_data_tag_accepts_src="test/contracts/blaster_proposal_action_data_field_tag_accepts_theorem_test.cabol"
proposal_action_data_tag_accepts_uplc="$TMPDIR/blaster_proposal_action_data_field_tag_accepts_theorem_test.uplc"
proposal_action_data_tag_accepts_project="$TMPDIR/blaster-proposal-action-data-field-tag-accepts"
proposal_action_data_tag_accepts_spec="$proposal_action_data_tag_accepts_project/CabolBlaster/Spec.lean"
proposal_action_data_tag_accepts_theorems="$proposal_action_data_tag_accepts_project/CabolBlaster/Theorems.lean"
proposal_action_data_tag_accepts_manifest="$proposal_action_data_tag_accepts_project/manifest.json"

"$CABOL" compile "$proposal_action_data_tag_accepts_src" -o "$proposal_action_data_tag_accepts_uplc" --blaster "$proposal_action_data_tag_accepts_project" >/dev/null

for path in \
  "$proposal_action_data_tag_accepts_project/lakefile.lean" \
  "$proposal_action_data_tag_accepts_project/lean-toolchain" \
  "$proposal_action_data_tag_accepts_project/CabolBlaster.lean" \
  "$proposal_action_data_tag_accepts_project/artifacts/blaster_proposal_action_data_field_tag_accepts_theorem_test.uplc" \
  "$proposal_action_data_tag_accepts_project/artifacts/blaster_proposal_action_data_field_tag_accepts_theorem_test.flat" \
  "$proposal_action_data_tag_accepts_project/artifacts/blaster_proposal_action_data_field_tag_accepts_theorem_test.single-cbor.hex" \
  "$proposal_action_data_tag_accepts_spec" \
  "$proposal_action_data_tag_accepts_theorems" \
  "$proposal_action_data_tag_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster proposal-action-data-field-tag accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_action_destination_tag_of_proposal_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolDataConstrTagIs' \
  '| Data.Constr tag _ => tag = expected' \
  'def cabolCurrentProposalActionPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .ProposingScript _ proposal => cabolDataPathField path proposal.ppGovernanceAction' \
  'def cabolCurrentProposalActionDataFieldConstrTagIs (idx : Nat) (expected : Integer) (ctx : ScriptContext) : Prop :='
do
  if ! grep -qF -- "$expected" "$proposal_action_data_tag_accepts_spec"; then
    echo -e "${RED}missing proposal-action-data-field-tag accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_action_data_tag_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem proposal_action_destination_tag_implies_accepts' \
  'cabolCurrentProposalActionDataFieldConstrTagIs 0 (cabolInteger_expected_action_destination_tag_of_proposal_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_proposal_action_data_field_tag_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$proposal_action_data_tag_accepts_theorems"; then
    echo -e "${RED}missing proposal-action-data-field-tag accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_action_data_tag_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-PROPOSAL-ACTION-DATA-FIELD-TAG-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_proposal_action_data_field_tag_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["PROPOSAL-ACTION-DESTINATION-TAG-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$proposal_action_data_tag_accepts_manifest"; then
    echo -e "${RED}missing proposal-action-data-field-tag accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_action_data_tag_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster proposal-action-data-field-tag accepts theorem fixture generation${NC}"

proposal_data_src="test/contracts/blaster_proposal_data_field_theorem_test.cabol"
proposal_data_uplc="$TMPDIR/blaster_proposal_data_field_theorem_test.uplc"
proposal_data_project="$TMPDIR/blaster-proposal-data-field"
proposal_data_spec="$proposal_data_project/CabolBlaster/Spec.lean"
proposal_data_theorems="$proposal_data_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$proposal_data_src" -o "$proposal_data_uplc" --blaster "$proposal_data_project" >/dev/null

for path in \
  "$proposal_data_project/lakefile.lean" \
  "$proposal_data_project/lean-toolchain" \
  "$proposal_data_project/CabolBlaster.lean" \
  "$proposal_data_project/artifacts/blaster_proposal_data_field_theorem_test.uplc" \
  "$proposal_data_project/artifacts/blaster_proposal_data_field_theorem_test.flat" \
  "$proposal_data_project/artifacts/blaster_proposal_data_field_theorem_test.single-cbor.hex" \
  "$proposal_data_spec" \
  "$proposal_data_theorems" \
  "$proposal_data_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster proposal-data-field artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_expected_return_address_of_proposal_redeemer (ctx : ScriptContext) : Data :=' \
  'match cabolRedeemerPathField [0] ctx with' \
  'def cabolCurrentProposalPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .ProposingScript _ proposal => cabolDataPathField path (IsData.toData proposal)' \
  'def cabolCurrentProposalDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :='
do
  if ! grep -qF -- "$expected" "$proposal_data_spec"; then
    echo -e "${RED}missing proposal-data-field Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_data_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolData_expected_return_address_of_proposal_redeemer'
do
  if grep -qF -- "$forbidden" "$proposal_data_spec"; then
    echo -e "${RED}unexpected proposal-data-field Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$proposal_data_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem proposal_success_uses_expected_return_address' \
  'cabolCurrentProposalDataFieldEquals 1 (cabolData_expected_return_address_of_proposal_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$proposal_data_theorems"; then
    echo -e "${RED}missing proposal-data-field Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_data_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster proposal-data-field theorem fixture generation${NC}"

proposal_data_accepts_src="test/contracts/blaster_proposal_data_field_accepts_theorem_test.cabol"
proposal_data_accepts_uplc="$TMPDIR/blaster_proposal_data_field_accepts_theorem_test.uplc"
proposal_data_accepts_project="$TMPDIR/blaster-proposal-data-field-accepts"
proposal_data_accepts_spec="$proposal_data_accepts_project/CabolBlaster/Spec.lean"
proposal_data_accepts_theorems="$proposal_data_accepts_project/CabolBlaster/Theorems.lean"
proposal_data_accepts_manifest="$proposal_data_accepts_project/manifest.json"

"$CABOL" compile "$proposal_data_accepts_src" -o "$proposal_data_accepts_uplc" --blaster "$proposal_data_accepts_project" >/dev/null

for path in \
  "$proposal_data_accepts_project/lakefile.lean" \
  "$proposal_data_accepts_project/lean-toolchain" \
  "$proposal_data_accepts_project/CabolBlaster.lean" \
  "$proposal_data_accepts_project/artifacts/blaster_proposal_data_field_accepts_theorem_test.uplc" \
  "$proposal_data_accepts_project/artifacts/blaster_proposal_data_field_accepts_theorem_test.flat" \
  "$proposal_data_accepts_project/artifacts/blaster_proposal_data_field_accepts_theorem_test.single-cbor.hex" \
  "$proposal_data_accepts_spec" \
  "$proposal_data_accepts_theorems" \
  "$proposal_data_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster proposal-data-field accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_expected_return_address_of_proposal_redeemer (ctx : ScriptContext) : Data :=' \
  'match cabolRedeemerPathField [0] ctx with' \
  'def cabolCurrentProposalPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .ProposingScript _ proposal => cabolDataPathField path (IsData.toData proposal)' \
  'def cabolCurrentProposalDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'match cabolCurrentProposalPathField [idx] ctx with'
do
  if ! grep -qF -- "$expected" "$proposal_data_accepts_spec"; then
    echo -e "${RED}missing proposal-data-field accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_data_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem proposal_return_address_implies_accepts' \
  'cabolCurrentProposalDataFieldEquals 1 (cabolData_expected_return_address_of_proposal_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_proposal_data_field_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$proposal_data_accepts_theorems"; then
    echo -e "${RED}missing proposal-data-field accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_data_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-PROPOSAL-DATA-FIELD-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_proposal_data_field_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["PROPOSAL-RETURN-ADDRESS-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$proposal_data_accepts_manifest"; then
    echo -e "${RED}missing proposal-data-field accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_data_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster proposal-data-field accepts theorem fixture generation${NC}"

proposal_data_compare_accepts_src="test/contracts/blaster_proposal_data_field_compare_accepts_theorem_test.cabol"
proposal_data_compare_accepts_uplc="$TMPDIR/blaster_proposal_data_field_compare_accepts_theorem_test.uplc"
proposal_data_compare_accepts_project="$TMPDIR/blaster-proposal-data-field-compare-accepts"
proposal_data_compare_accepts_spec="$proposal_data_compare_accepts_project/CabolBlaster/Spec.lean"
proposal_data_compare_accepts_theorems="$proposal_data_compare_accepts_project/CabolBlaster/Theorems.lean"
proposal_data_compare_accepts_manifest="$proposal_data_compare_accepts_project/manifest.json"

"$CABOL" compile "$proposal_data_compare_accepts_src" -o "$proposal_data_compare_accepts_uplc" --blaster "$proposal_data_compare_accepts_project" >/dev/null

for path in \
  "$proposal_data_compare_accepts_project/lakefile.lean" \
  "$proposal_data_compare_accepts_project/lean-toolchain" \
  "$proposal_data_compare_accepts_project/CabolBlaster.lean" \
  "$proposal_data_compare_accepts_project/artifacts/blaster_proposal_data_field_compare_accepts_theorem_test.uplc" \
  "$proposal_data_compare_accepts_project/artifacts/blaster_proposal_data_field_compare_accepts_theorem_test.flat" \
  "$proposal_data_compare_accepts_project/artifacts/blaster_proposal_data_field_compare_accepts_theorem_test.single-cbor.hex" \
  "$proposal_data_compare_accepts_spec" \
  "$proposal_data_compare_accepts_theorems" \
  "$proposal_data_compare_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster proposal-data-field-compare accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_proposal_upper_bound_of_proposal_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolCurrentProposalPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .ProposingScript _ proposal => cabolDataPathField path (IsData.toData proposal)' \
  'def cabolDataIntegerCompare' \
  'def cabolCurrentProposalDataFieldIntegerCompare'
do
  if ! grep -qF -- "$expected" "$proposal_data_compare_accepts_spec"; then
    echo -e "${RED}missing proposal-data-field-compare accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_data_compare_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem proposal_value_bound_implies_accepts' \
  'cabolCurrentProposalDataFieldIntegerCompare 1 CabolIntegerComparison.notGreaterThan (cabolInteger_proposal_upper_bound_of_proposal_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_proposal_data_field_compare_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$proposal_data_compare_accepts_theorems"; then
    echo -e "${RED}missing proposal-data-field-compare accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_data_compare_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-PROPOSAL-DATA-FIELD-COMPARE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_proposal_data_field_compare_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["PROPOSAL-VALUE-BOUND-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$proposal_data_compare_accepts_manifest"; then
    echo -e "${RED}missing proposal-data-field-compare accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_data_compare_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster proposal-data-field-compare accepts theorem fixture generation${NC}"

proposal_data_tag_accepts_src="test/contracts/blaster_proposal_data_field_tag_accepts_theorem_test.cabol"
proposal_data_tag_accepts_uplc="$TMPDIR/blaster_proposal_data_field_tag_accepts_theorem_test.uplc"
proposal_data_tag_accepts_project="$TMPDIR/blaster-proposal-data-field-tag-accepts"
proposal_data_tag_accepts_spec="$proposal_data_tag_accepts_project/CabolBlaster/Spec.lean"
proposal_data_tag_accepts_theorems="$proposal_data_tag_accepts_project/CabolBlaster/Theorems.lean"
proposal_data_tag_accepts_manifest="$proposal_data_tag_accepts_project/manifest.json"

"$CABOL" compile "$proposal_data_tag_accepts_src" -o "$proposal_data_tag_accepts_uplc" --blaster "$proposal_data_tag_accepts_project" >/dev/null

for path in \
  "$proposal_data_tag_accepts_project/lakefile.lean" \
  "$proposal_data_tag_accepts_project/lean-toolchain" \
  "$proposal_data_tag_accepts_project/CabolBlaster.lean" \
  "$proposal_data_tag_accepts_project/artifacts/blaster_proposal_data_field_tag_accepts_theorem_test.uplc" \
  "$proposal_data_tag_accepts_project/artifacts/blaster_proposal_data_field_tag_accepts_theorem_test.flat" \
  "$proposal_data_tag_accepts_project/artifacts/blaster_proposal_data_field_tag_accepts_theorem_test.single-cbor.hex" \
  "$proposal_data_tag_accepts_spec" \
  "$proposal_data_tag_accepts_theorems" \
  "$proposal_data_tag_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster proposal-data-field-tag accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_return_address_tag_of_proposal_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolDataConstrTagIs' \
  '| Data.Constr tag _ => tag = expected' \
  'def cabolCurrentProposalPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .ProposingScript _ proposal => cabolDataPathField path (IsData.toData proposal)' \
  'def cabolCurrentProposalDataFieldConstrTagIs (idx : Nat) (expected : Integer) (ctx : ScriptContext) : Prop :='
do
  if ! grep -qF -- "$expected" "$proposal_data_tag_accepts_spec"; then
    echo -e "${RED}missing proposal-data-field-tag accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_data_tag_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem proposal_return_address_tag_implies_accepts' \
  'cabolCurrentProposalDataFieldConstrTagIs 1 (cabolInteger_expected_return_address_tag_of_proposal_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_proposal_data_field_tag_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$proposal_data_tag_accepts_theorems"; then
    echo -e "${RED}missing proposal-data-field-tag accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_data_tag_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-PROPOSAL-DATA-FIELD-TAG-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_proposal_data_field_tag_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["PROPOSAL-RETURN-ADDRESS-TAG-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$proposal_data_tag_accepts_manifest"; then
    echo -e "${RED}missing proposal-data-field-tag accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_data_tag_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster proposal-data-field-tag accepts theorem fixture generation${NC}"

proposal_current_src="test/contracts/blaster_proposal_current_fields_theorem_test.cabol"
proposal_current_uplc="$TMPDIR/blaster_proposal_current_fields_theorem_test.uplc"
proposal_current_project="$TMPDIR/blaster-proposal-current-fields"
proposal_current_spec="$proposal_current_project/CabolBlaster/Spec.lean"
proposal_current_theorems="$proposal_current_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$proposal_current_src" -o "$proposal_current_uplc" --blaster "$proposal_current_project" >/dev/null

for path in \
  "$proposal_current_project/lakefile.lean" \
  "$proposal_current_project/lean-toolchain" \
  "$proposal_current_project/CabolBlaster.lean" \
  "$proposal_current_project/artifacts/blaster_proposal_current_fields_theorem_test.uplc" \
  "$proposal_current_project/artifacts/blaster_proposal_current_fields_theorem_test.flat" \
  "$proposal_current_project/artifacts/blaster_proposal_current_fields_theorem_test.single-cbor.hex" \
  "$proposal_current_spec" \
  "$proposal_current_theorems" \
  "$proposal_current_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster proposal-current-fields artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_proposal (ctx : ScriptContext) : Data :=' \
  '| .ProposingScript _ proposal => IsData.toData proposal' \
  'def cabolData_proposal_action (ctx : ScriptContext) : Data :=' \
  '| .ProposingScript _ proposal => proposal.ppGovernanceAction' \
  'def cabolCurrentProposalIs (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'def cabolCurrentProposalActionIs (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'def cabolData_expected_action_destination_of_proposal_action (ctx : ScriptContext) : Data :=' \
  'match cabolCurrentProposalActionPathField [0] ctx with' \
  'def cabolInteger_expected_action_destination_tag_of_proposal_action (ctx : ScriptContext) : Integer :=' \
  'match cabolCurrentProposalActionIntegerPathField [1] ctx with' \
  'def cabolData_expected_return_address_of_proposal (ctx : ScriptContext) : Data :=' \
  'match cabolCurrentProposalPathField [1] ctx with'
do
  if ! grep -qF -- "$expected" "$proposal_current_spec"; then
    echo -e "${RED}missing proposal-current-fields Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_current_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolData_expected_action_destination_of_proposal_action' \
  'opaque cabolData_proposal_action' \
  'opaque cabolInteger_expected_action_destination_tag_of_proposal_action' \
  'opaque cabolData_expected_return_address_of_proposal'
do
  if grep -qF -- "$forbidden" "$proposal_current_spec"; then
    echo -e "${RED}unexpected proposal-current-fields Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$proposal_current_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem proposal_success_uses_current_fields' \
  'cabolCurrentProposalIs (cabolData_proposal ctx) ctx' \
  'cabolCurrentProposalActionIs (cabolData_proposal_action ctx) ctx' \
  'cabolCurrentProposalActionDataFieldEquals 0 (cabolData_expected_action_destination_of_proposal_action ctx) ctx' \
  'cabolCurrentProposalActionDataFieldConstrTagIs 0 (cabolInteger_expected_action_destination_tag_of_proposal_action ctx) ctx' \
  'cabolCurrentProposalDataFieldEquals 1 (cabolData_expected_return_address_of_proposal ctx) ctx'
do
  if ! grep -qF -- "$expected" "$proposal_current_theorems"; then
    echo -e "${RED}missing proposal-current-fields Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$proposal_current_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster proposal-current-fields theorem fixture generation${NC}"

proposal_current_accepts_src="test/contracts/blaster_proposal_current_proposal_accepts_theorem_test.cabol"
proposal_current_accepts_project="$TMPDIR/blaster-proposal-current-proposal-accepts"

compile_whole_current_accepts_fixture \
  "proposal-current-proposal accepts" \
  "$proposal_current_accepts_src" \
  "$proposal_current_accepts_project" \
  "blaster_proposal_current_proposal_accepts_theorem_test" \
  "BLASTER-PROPOSAL-CURRENT-PROPOSAL-ACCEPTS-THEOREM-TEST" \
  "theorem proposal_success_uses_current_proposal" \
  "def cabolData_proposal (ctx : ScriptContext) : Data :=" \
  "| .ProposingScript _ proposal => IsData.toData proposal" \
  "def cabolCurrentProposalIs (expected : Data) (ctx : ScriptContext) : Prop :=" \
  "cabolCurrentProposalIs (cabolData_proposal ctx) ctx" \
  "SCRIPT ACCEPTS THEN CURRENT-PROPOSAL IS PROPOSAL" \
  "opaque cabolData_proposal"

stake_src="test/contracts/blaster_stake_credential_theorem_test.cabol"
stake_uplc="$TMPDIR/blaster_stake_credential_theorem_test.uplc"
stake_project="$TMPDIR/blaster-stake-credential"
stake_spec="$stake_project/CabolBlaster/Spec.lean"
stake_theorems="$stake_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$stake_src" -o "$stake_uplc" --blaster "$stake_project" >/dev/null

for path in \
  "$stake_project/lakefile.lean" \
  "$stake_project/lean-toolchain" \
  "$stake_project/CabolBlaster.lean" \
  "$stake_project/artifacts/blaster_stake_cred_theorem_test.uplc" \
  "$stake_project/artifacts/blaster_stake_cred_theorem_test.flat" \
  "$stake_project/artifacts/blaster_stake_cred_theorem_test.single-cbor.hex" \
  "$stake_spec" \
  "$stake_theorems" \
  "$stake_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster stake-credential artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_expected_stake_script_hash_of_reward_redeemer' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolCurrentStakeCredentialScriptHashIs' \
  '| .RewardingScript (.ScriptCredential sh) => sh = expected'
do
  if ! grep -qF -- "$expected" "$stake_spec"; then
    echo -e "${RED}missing stake-credential Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem reward_success_uses_expected_stake_script' \
  'cabolCurrentStakeCredentialScriptHashIs ((cabolScriptHash_expected_stake_script_hash_of_reward_redeemer ctx)) ctx'
do
  if ! grep -qF -- "$expected" "$stake_theorems"; then
    echo -e "${RED}missing stake-credential Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster stake-credential theorem fixture generation${NC}"

stake_external_script_src="test/contracts/blaster_stake_credential_external_script_hash_theorem_test.cabol"
stake_external_script_uplc="$TMPDIR/blaster_stake_credential_external_script_hash_theorem_test.uplc"
stake_external_script_project="$TMPDIR/blaster-stake-credential-external-script-hash"
stake_external_script_spec="$stake_external_script_project/CabolBlaster/Spec.lean"
stake_external_script_theorems="$stake_external_script_project/CabolBlaster/Theorems.lean"
stake_external_script_manifest="$stake_external_script_project/manifest.json"
stake_external_script_readme="$stake_external_script_project/README.md"

"$CABOL" compile "$stake_external_script_src" -o "$stake_external_script_uplc" --blaster "$stake_external_script_project" >/dev/null

for path in \
  "$stake_external_script_project/lakefile.lean" \
  "$stake_external_script_project/lean-toolchain" \
  "$stake_external_script_project/CabolBlaster.lean" \
  "$stake_external_script_project/artifacts/blaster_stake_cred_external_script_hash_theorem_test.uplc" \
  "$stake_external_script_project/artifacts/blaster_stake_cred_external_script_hash_theorem_test.flat" \
  "$stake_external_script_project/artifacts/blaster_stake_cred_external_script_hash_theorem_test.single-cbor.hex" \
  "$stake_external_script_spec" \
  "$stake_external_script_theorems" \
  "$stake_external_script_manifest" \
  "$stake_external_script_readme"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster stake-credential external-script-hash artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'opaque cabolScriptHash_stake_script : ScriptContext -> ScriptHash' \
  'def cabolCurrentStakeCredentialScriptHashIs' \
  '| .RewardingScript (.ScriptCredential sh) => sh = expected'
do
  if ! grep -qF -- "$expected" "$stake_external_script_spec"; then
    echo -e "${RED}missing stake-credential external-script-hash Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_external_script_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem reward_success_uses_external_stake_script' \
  'cabolCurrentStakeCredentialScriptHashIs ((cabolScriptHash_stake_script ctx)) ctx'
do
  if ! grep -qF -- "$expected" "$stake_external_script_theorems"; then
    echo -e "${RED}missing stake-credential external-script-hash Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_external_script_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-STAKE-CRED-EXTERNAL-SCRIPT-HASH-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_stake_cred_external_script_hash_theorem_test.single-cbor.hex"' \
  '"theorems": ["REWARD-SUCCESS-USES-EXTERNAL-STAKE-SCRIPT"]' \
  '"name": "STAKE-SCRIPT"' \
  '"usage": "SCRIPT-HASH"' \
  '"leanName": "cabolScriptHash_stake_script"' \
  '"leanType": "ScriptHash"'
do
  if ! grep -qF -- "$expected" "$stake_external_script_manifest"; then
    echo -e "${RED}missing stake-credential external-script-hash manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$stake_external_script_manifest" >&2
    exit 1
  fi
done

for expected in \
  'Source: `test/contracts/blaster_stake_credential_external_script_hash_theorem_test.cabol`' \
  '## Theorem Parameters' \
  '- `REWARD-SUCCESS-USES-EXTERNAL-STAKE-SCRIPT` parameter `STAKE-SCRIPT` (`USAGE SCRIPT-HASH`, Lean `cabolScriptHash_stake_script : ScriptHash`)'
do
  if ! grep -qF -- "$expected" "$stake_external_script_readme"; then
    echo -e "${RED}missing stake-credential external-script-hash README text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_external_script_readme" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster stake-credential external-script-hash theorem fixture generation${NC}"

stake_key_src="test/contracts/blaster_stake_credential_key_hash_theorem_test.cabol"
stake_key_uplc="$TMPDIR/blaster_stake_credential_key_hash_theorem_test.uplc"
stake_key_project="$TMPDIR/blaster-stake-credential-key-hash"
stake_key_spec="$stake_key_project/CabolBlaster/Spec.lean"
stake_key_theorems="$stake_key_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$stake_key_src" -o "$stake_key_uplc" --blaster "$stake_key_project" >/dev/null

for path in \
  "$stake_key_project/lakefile.lean" \
  "$stake_key_project/lean-toolchain" \
  "$stake_key_project/CabolBlaster.lean" \
  "$stake_key_project/artifacts/blaster_stake_cred_key_hash_theorem_test.uplc" \
  "$stake_key_project/artifacts/blaster_stake_cred_key_hash_theorem_test.flat" \
  "$stake_key_project/artifacts/blaster_stake_cred_key_hash_theorem_test.single-cbor.hex" \
  "$stake_key_spec" \
  "$stake_key_theorems" \
  "$stake_key_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster stake-credential-key-hash artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolPubKeyHash_expected_stake_key_hash_of_reward_redeemer' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolCurrentStakeCredentialKeyHashIs' \
  '| .RewardingScript (.PubKeyCredential pkh) => pkh = expected'
do
  if ! grep -qF -- "$expected" "$stake_key_spec"; then
    echo -e "${RED}missing stake-credential-key-hash Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_key_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem reward_success_uses_expected_stake_key' \
  'cabolCurrentStakeCredentialKeyHashIs (cabolPubKeyHash_expected_stake_key_hash_of_reward_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$stake_key_theorems"; then
    echo -e "${RED}missing stake-credential-key-hash Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_key_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster stake-credential-key-hash theorem fixture generation${NC}"

stake_external_key_src="test/contracts/blaster_stake_credential_external_key_hash_theorem_test.cabol"
stake_external_key_uplc="$TMPDIR/blaster_stake_credential_external_key_hash_theorem_test.uplc"
stake_external_key_project="$TMPDIR/blaster-stake-credential-external-key-hash"
stake_external_key_spec="$stake_external_key_project/CabolBlaster/Spec.lean"
stake_external_key_theorems="$stake_external_key_project/CabolBlaster/Theorems.lean"
stake_external_key_manifest="$stake_external_key_project/manifest.json"
stake_external_key_readme="$stake_external_key_project/README.md"

"$CABOL" compile "$stake_external_key_src" -o "$stake_external_key_uplc" --blaster "$stake_external_key_project" >/dev/null

for path in \
  "$stake_external_key_project/lakefile.lean" \
  "$stake_external_key_project/lean-toolchain" \
  "$stake_external_key_project/CabolBlaster.lean" \
  "$stake_external_key_project/artifacts/blaster_stake_cred_external_key_hash_theorem_test.uplc" \
  "$stake_external_key_project/artifacts/blaster_stake_cred_external_key_hash_theorem_test.flat" \
  "$stake_external_key_project/artifacts/blaster_stake_cred_external_key_hash_theorem_test.single-cbor.hex" \
  "$stake_external_key_spec" \
  "$stake_external_key_theorems" \
  "$stake_external_key_manifest" \
  "$stake_external_key_readme"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster stake-credential external-key-hash artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'opaque cabolPubKeyHash_stake_pkh : ScriptContext -> PubKeyHash' \
  'def cabolCurrentStakeCredentialKeyHashIs' \
  '| .RewardingScript (.PubKeyCredential pkh) => pkh = expected'
do
  if ! grep -qF -- "$expected" "$stake_external_key_spec"; then
    echo -e "${RED}missing stake-credential external-key-hash Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_external_key_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem reward_success_uses_external_stake_key' \
  'cabolCurrentStakeCredentialKeyHashIs (cabolPubKeyHash_stake_pkh ctx) ctx'
do
  if ! grep -qF -- "$expected" "$stake_external_key_theorems"; then
    echo -e "${RED}missing stake-credential external-key-hash Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_external_key_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-STAKE-CRED-EXTERNAL-KEY-HASH-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_stake_cred_external_key_hash_theorem_test.single-cbor.hex"' \
  '"theorems": ["REWARD-SUCCESS-USES-EXTERNAL-STAKE-KEY"]' \
  '"name": "STAKE-PKH"' \
  '"usage": "PUBKEY-HASH"' \
  '"leanName": "cabolPubKeyHash_stake_pkh"' \
  '"leanType": "PubKeyHash"'
do
  if ! grep -qF -- "$expected" "$stake_external_key_manifest"; then
    echo -e "${RED}missing stake-credential external-key-hash manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$stake_external_key_manifest" >&2
    exit 1
  fi
done

for expected in \
  'Source: `test/contracts/blaster_stake_credential_external_key_hash_theorem_test.cabol`' \
  '## Theorem Parameters' \
  '- `REWARD-SUCCESS-USES-EXTERNAL-STAKE-KEY` parameter `STAKE-PKH` (`USAGE PUBKEY-HASH`, Lean `cabolPubKeyHash_stake_pkh : PubKeyHash`)'
do
  if ! grep -qF -- "$expected" "$stake_external_key_readme"; then
    echo -e "${RED}missing stake-credential external-key-hash README text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_external_key_readme" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster stake-credential external-key-hash theorem fixture generation${NC}"

stake_key_accepts_src="test/contracts/blaster_stake_credential_key_hash_accepts_theorem_test.cabol"
stake_key_accepts_uplc="$TMPDIR/blaster_stake_credential_key_hash_accepts_theorem_test.uplc"
stake_key_accepts_project="$TMPDIR/blaster-stake-credential-key-hash-accepts"
stake_key_accepts_spec="$stake_key_accepts_project/CabolBlaster/Spec.lean"
stake_key_accepts_theorems="$stake_key_accepts_project/CabolBlaster/Theorems.lean"
stake_key_accepts_manifest="$stake_key_accepts_project/manifest.json"

"$CABOL" compile "$stake_key_accepts_src" -o "$stake_key_accepts_uplc" --blaster "$stake_key_accepts_project" >/dev/null

for path in \
  "$stake_key_accepts_project/lakefile.lean" \
  "$stake_key_accepts_project/lean-toolchain" \
  "$stake_key_accepts_project/CabolBlaster.lean" \
  "$stake_key_accepts_project/artifacts/blaster_stake_cred_key_hash_accepts_theorem_test.uplc" \
  "$stake_key_accepts_project/artifacts/blaster_stake_cred_key_hash_accepts_theorem_test.flat" \
  "$stake_key_accepts_project/artifacts/blaster_stake_cred_key_hash_accepts_theorem_test.single-cbor.hex" \
  "$stake_key_accepts_spec" \
  "$stake_key_accepts_theorems" \
  "$stake_key_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster stake-credential-key-hash accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolPubKeyHash_expected_stake_key_hash_of_reward_redeemer' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolCurrentStakeCredentialKeyHashIs' \
  '| .RewardingScript (.PubKeyCredential pkh) => pkh = expected'
do
  if ! grep -qF -- "$expected" "$stake_key_accepts_spec"; then
    echo -e "${RED}missing stake-credential-key-hash accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_key_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem stake_key_hash_implies_accepts' \
  'cabolCurrentStakeCredentialKeyHashIs (cabolPubKeyHash_expected_stake_key_hash_of_reward_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_stake_cred_key_hash_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$stake_key_accepts_theorems"; then
    echo -e "${RED}missing stake-credential-key-hash accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_key_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-STAKE-CRED-KEY-HASH-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_stake_cred_key_hash_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["STAKE-KEY-HASH-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$stake_key_accepts_manifest"; then
    echo -e "${RED}missing stake-credential-key-hash accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$stake_key_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster stake-credential-key-hash accepts theorem fixture generation${NC}"

stake_script_accepts_src="test/contracts/blaster_stake_credential_script_hash_accepts_theorem_test.cabol"
stake_script_accepts_uplc="$TMPDIR/blaster_stake_credential_script_hash_accepts_theorem_test.uplc"
stake_script_accepts_project="$TMPDIR/blaster-stake-credential-script-hash-accepts"
stake_script_accepts_spec="$stake_script_accepts_project/CabolBlaster/Spec.lean"
stake_script_accepts_theorems="$stake_script_accepts_project/CabolBlaster/Theorems.lean"
stake_script_accepts_manifest="$stake_script_accepts_project/manifest.json"

"$CABOL" compile "$stake_script_accepts_src" -o "$stake_script_accepts_uplc" --blaster "$stake_script_accepts_project" >/dev/null

for path in \
  "$stake_script_accepts_project/lakefile.lean" \
  "$stake_script_accepts_project/lean-toolchain" \
  "$stake_script_accepts_project/CabolBlaster.lean" \
  "$stake_script_accepts_project/artifacts/blaster_stake_cred_script_hash_accepts_theorem_test.uplc" \
  "$stake_script_accepts_project/artifacts/blaster_stake_cred_script_hash_accepts_theorem_test.flat" \
  "$stake_script_accepts_project/artifacts/blaster_stake_cred_script_hash_accepts_theorem_test.single-cbor.hex" \
  "$stake_script_accepts_spec" \
  "$stake_script_accepts_theorems" \
  "$stake_script_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster stake-credential-script-hash accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_expected_stake_script_hash_of_reward_redeemer' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolCurrentStakeCredentialScriptHashIs' \
  '| .RewardingScript (.ScriptCredential sh) => sh = expected'
do
  if ! grep -qF -- "$expected" "$stake_script_accepts_spec"; then
    echo -e "${RED}missing stake-credential-script-hash accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_script_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem stake_script_hash_implies_accepts' \
  'cabolCurrentStakeCredentialScriptHashIs ((cabolScriptHash_expected_stake_script_hash_of_reward_redeemer ctx)) ctx' \
  'isSuccessful (applied_blaster_stake_cred_script_hash_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$stake_script_accepts_theorems"; then
    echo -e "${RED}missing stake-credential-script-hash accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_script_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-STAKE-CRED-SCRIPT-HASH-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_stake_cred_script_hash_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["STAKE-SCRIPT-HASH-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$stake_script_accepts_manifest"; then
    echo -e "${RED}missing stake-credential-script-hash accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$stake_script_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster stake-credential-script-hash accepts theorem fixture generation${NC}"

stake_tag_src="test/contracts/blaster_stake_credential_tag_theorem_test.cabol"
stake_tag_uplc="$TMPDIR/blaster_stake_credential_tag_theorem_test.uplc"
stake_tag_project="$TMPDIR/blaster-stake-credential-tag"
stake_tag_spec="$stake_tag_project/CabolBlaster/Spec.lean"
stake_tag_theorems="$stake_tag_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$stake_tag_src" -o "$stake_tag_uplc" --blaster "$stake_tag_project" >/dev/null

for path in \
  "$stake_tag_project/lakefile.lean" \
  "$stake_tag_project/lean-toolchain" \
  "$stake_tag_project/CabolBlaster.lean" \
  "$stake_tag_project/artifacts/blaster_stake_cred_tag_theorem_test.uplc" \
  "$stake_tag_project/artifacts/blaster_stake_cred_tag_theorem_test.flat" \
  "$stake_tag_project/artifacts/blaster_stake_cred_tag_theorem_test.single-cbor.hex" \
  "$stake_tag_spec" \
  "$stake_tag_theorems" \
  "$stake_tag_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster stake-credential-tag artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_stake_cred_tag_of_reward_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolCurrentStakeCredentialConstrTagIs' \
  '| .RewardingScript cred => cabolDataConstrTagIs expected (IsData.toData cred)'
do
  if ! grep -qF -- "$expected" "$stake_tag_spec"; then
    echo -e "${RED}missing stake-credential-tag Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_tag_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem reward_success_uses_expected_stake_cred' \
  'cabolCurrentStakeCredentialConstrTagIs (cabolInteger_expected_stake_cred_tag_of_reward_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$stake_tag_theorems"; then
    echo -e "${RED}missing stake-credential-tag Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_tag_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster stake-credential-tag theorem fixture generation${NC}"

stake_tag_accepts_src="test/contracts/blaster_stake_credential_tag_accepts_theorem_test.cabol"
stake_tag_accepts_uplc="$TMPDIR/blaster_stake_credential_tag_accepts_theorem_test.uplc"
stake_tag_accepts_project="$TMPDIR/blaster-stake-credential-tag-accepts"
stake_tag_accepts_spec="$stake_tag_accepts_project/CabolBlaster/Spec.lean"
stake_tag_accepts_theorems="$stake_tag_accepts_project/CabolBlaster/Theorems.lean"
stake_tag_accepts_manifest="$stake_tag_accepts_project/manifest.json"

"$CABOL" compile "$stake_tag_accepts_src" -o "$stake_tag_accepts_uplc" --blaster "$stake_tag_accepts_project" >/dev/null

for path in \
  "$stake_tag_accepts_project/lakefile.lean" \
  "$stake_tag_accepts_project/lean-toolchain" \
  "$stake_tag_accepts_project/CabolBlaster.lean" \
  "$stake_tag_accepts_project/artifacts/blaster_stake_cred_tag_accepts_theorem_test.uplc" \
  "$stake_tag_accepts_project/artifacts/blaster_stake_cred_tag_accepts_theorem_test.flat" \
  "$stake_tag_accepts_project/artifacts/blaster_stake_cred_tag_accepts_theorem_test.single-cbor.hex" \
  "$stake_tag_accepts_spec" \
  "$stake_tag_accepts_theorems" \
  "$stake_tag_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster stake-credential-tag accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_stake_cred_tag_of_reward_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolDataConstrTagIs' \
  '| Data.Constr tag _ => tag = expected' \
  'def cabolCurrentStakeCredentialConstrTagIs' \
  '| .RewardingScript cred => cabolDataConstrTagIs expected (IsData.toData cred)'
do
  if ! grep -qF -- "$expected" "$stake_tag_accepts_spec"; then
    echo -e "${RED}missing stake-credential-tag accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_tag_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem stake_cred_tag_implies_accepts' \
  'cabolCurrentStakeCredentialConstrTagIs (cabolInteger_expected_stake_cred_tag_of_reward_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_stake_cred_tag_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$stake_tag_accepts_theorems"; then
    echo -e "${RED}missing stake-credential-tag accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_tag_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-STAKE-CRED-TAG-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_stake_cred_tag_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["STAKE-CRED-TAG-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$stake_tag_accepts_manifest"; then
    echo -e "${RED}missing stake-credential-tag accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$stake_tag_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster stake-credential-tag accepts theorem fixture generation${NC}"

stake_data_src="test/contracts/blaster_stake_credential_data_field_theorem_test.cabol"
stake_data_uplc="$TMPDIR/blaster_stake_credential_data_field_theorem_test.uplc"
stake_data_project="$TMPDIR/blaster-stake-credential-data-field"
stake_data_spec="$stake_data_project/CabolBlaster/Spec.lean"
stake_data_theorems="$stake_data_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$stake_data_src" -o "$stake_data_uplc" --blaster "$stake_data_project" >/dev/null

for path in \
  "$stake_data_project/lakefile.lean" \
  "$stake_data_project/lean-toolchain" \
  "$stake_data_project/CabolBlaster.lean" \
  "$stake_data_project/artifacts/blaster_stake_cred_data_field_theorem_test.uplc" \
  "$stake_data_project/artifacts/blaster_stake_cred_data_field_theorem_test.flat" \
  "$stake_data_project/artifacts/blaster_stake_cred_data_field_theorem_test.single-cbor.hex" \
  "$stake_data_spec" \
  "$stake_data_theorems" \
  "$stake_data_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster stake-credential-data-field artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_expected_stake_credential_of_reward_redeemer (ctx : ScriptContext) : Data :=' \
  'match cabolRedeemerPathField [0] ctx with' \
  'def cabolCurrentStakeCredentialPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .RewardingScript cred => cabolDataPathField path (IsData.toData cred)' \
  'def cabolCurrentStakeCredentialDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :='
do
  if ! grep -qF -- "$expected" "$stake_data_spec"; then
    echo -e "${RED}missing stake-credential-data-field Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_data_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolData_expected_stake_credential_of_reward_redeemer'
do
  if grep -qF -- "$forbidden" "$stake_data_spec"; then
    echo -e "${RED}unexpected stake-credential-data-field Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$stake_data_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem reward_success_uses_expected_stake_credential' \
  'cabolCurrentStakeCredentialDataFieldEquals 0 (cabolData_expected_stake_credential_of_reward_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$stake_data_theorems"; then
    echo -e "${RED}missing stake-credential-data-field Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_data_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster stake-credential-data-field theorem fixture generation${NC}"

stake_data_accepts_src="test/contracts/blaster_stake_credential_data_field_accepts_theorem_test.cabol"
stake_data_accepts_uplc="$TMPDIR/blaster_stake_credential_data_field_accepts_theorem_test.uplc"
stake_data_accepts_project="$TMPDIR/blaster-stake-credential-data-field-accepts"
stake_data_accepts_spec="$stake_data_accepts_project/CabolBlaster/Spec.lean"
stake_data_accepts_theorems="$stake_data_accepts_project/CabolBlaster/Theorems.lean"
stake_data_accepts_manifest="$stake_data_accepts_project/manifest.json"

"$CABOL" compile "$stake_data_accepts_src" -o "$stake_data_accepts_uplc" --blaster "$stake_data_accepts_project" >/dev/null

for path in \
  "$stake_data_accepts_project/lakefile.lean" \
  "$stake_data_accepts_project/lean-toolchain" \
  "$stake_data_accepts_project/CabolBlaster.lean" \
  "$stake_data_accepts_project/artifacts/blaster_stake_cred_data_field_accepts_theorem_test.uplc" \
  "$stake_data_accepts_project/artifacts/blaster_stake_cred_data_field_accepts_theorem_test.flat" \
  "$stake_data_accepts_project/artifacts/blaster_stake_cred_data_field_accepts_theorem_test.single-cbor.hex" \
  "$stake_data_accepts_spec" \
  "$stake_data_accepts_theorems" \
  "$stake_data_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster stake-credential-data-field accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_expected_stake_credential_of_reward_redeemer (ctx : ScriptContext) : Data :=' \
  'match cabolRedeemerPathField [0] ctx with' \
  'def cabolCurrentStakeCredentialPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .RewardingScript cred => cabolDataPathField path (IsData.toData cred)' \
  'def cabolCurrentStakeCredentialDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :='
do
  if ! grep -qF -- "$expected" "$stake_data_accepts_spec"; then
    echo -e "${RED}missing stake-credential-data-field accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_data_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem stake_credential_implies_accepts' \
  'cabolCurrentStakeCredentialDataFieldEquals 0 (cabolData_expected_stake_credential_of_reward_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_stake_cred_data_field_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$stake_data_accepts_theorems"; then
    echo -e "${RED}missing stake-credential-data-field accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_data_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-STAKE-CRED-DATA-FIELD-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_stake_cred_data_field_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["STAKE-CREDENTIAL-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$stake_data_accepts_manifest"; then
    echo -e "${RED}missing stake-credential-data-field accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$stake_data_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster stake-credential-data-field accepts theorem fixture generation${NC}"

stake_data_compare_accepts_src="test/contracts/blaster_stake_credential_data_field_compare_accepts_theorem_test.cabol"
stake_data_compare_accepts_uplc="$TMPDIR/blaster_stake_credential_data_field_compare_accepts_theorem_test.uplc"
stake_data_compare_accepts_project="$TMPDIR/blaster-stake-credential-data-field-compare-accepts"
stake_data_compare_accepts_spec="$stake_data_compare_accepts_project/CabolBlaster/Spec.lean"
stake_data_compare_accepts_theorems="$stake_data_compare_accepts_project/CabolBlaster/Theorems.lean"
stake_data_compare_accepts_manifest="$stake_data_compare_accepts_project/manifest.json"

"$CABOL" compile "$stake_data_compare_accepts_src" -o "$stake_data_compare_accepts_uplc" --blaster "$stake_data_compare_accepts_project" >/dev/null

for path in \
  "$stake_data_compare_accepts_project/lakefile.lean" \
  "$stake_data_compare_accepts_project/lean-toolchain" \
  "$stake_data_compare_accepts_project/CabolBlaster.lean" \
  "$stake_data_compare_accepts_project/artifacts/blaster_stake_cred_data_field_compare_accepts_theorem_test.uplc" \
  "$stake_data_compare_accepts_project/artifacts/blaster_stake_cred_data_field_compare_accepts_theorem_test.flat" \
  "$stake_data_compare_accepts_project/artifacts/blaster_stake_cred_data_field_compare_accepts_theorem_test.single-cbor.hex" \
  "$stake_data_compare_accepts_spec" \
  "$stake_data_compare_accepts_theorems" \
  "$stake_data_compare_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster stake-credential-data-field-compare accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_stake_credential_lower_bound_of_reward_redeemer (ctx : ScriptContext) : Integer :=' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolCurrentStakeCredentialPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .RewardingScript cred => cabolDataPathField path (IsData.toData cred)' \
  'def cabolDataIntegerCompare' \
  'def cabolCurrentStakeCredentialDataFieldIntegerCompare'
do
  if ! grep -qF -- "$expected" "$stake_data_compare_accepts_spec"; then
    echo -e "${RED}missing stake-credential-data-field-compare accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_data_compare_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem stake_credential_value_bound_implies_accepts' \
  'cabolCurrentStakeCredentialDataFieldIntegerCompare 0 CabolIntegerComparison.greaterThan (cabolInteger_stake_credential_lower_bound_of_reward_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_stake_cred_data_field_compare_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$stake_data_compare_accepts_theorems"; then
    echo -e "${RED}missing stake-credential-data-field-compare accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_data_compare_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-STAKE-CRED-DATA-FIELD-COMPARE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_stake_cred_data_field_compare_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["STAKE-CREDENTIAL-VALUE-BOUND-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$stake_data_compare_accepts_manifest"; then
    echo -e "${RED}missing stake-credential-data-field-compare accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$stake_data_compare_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster stake-credential-data-field-compare accepts theorem fixture generation${NC}"

stake_data_tag_accepts_src="test/contracts/blaster_stake_credential_data_field_tag_accepts_theorem_test.cabol"
stake_data_tag_accepts_uplc="$TMPDIR/blaster_stake_credential_data_field_tag_accepts_theorem_test.uplc"
stake_data_tag_accepts_project="$TMPDIR/blaster-stake-credential-data-field-tag-accepts"
stake_data_tag_accepts_spec="$stake_data_tag_accepts_project/CabolBlaster/Spec.lean"
stake_data_tag_accepts_theorems="$stake_data_tag_accepts_project/CabolBlaster/Theorems.lean"
stake_data_tag_accepts_manifest="$stake_data_tag_accepts_project/manifest.json"

"$CABOL" compile "$stake_data_tag_accepts_src" -o "$stake_data_tag_accepts_uplc" --blaster "$stake_data_tag_accepts_project" >/dev/null

for path in \
  "$stake_data_tag_accepts_project/lakefile.lean" \
  "$stake_data_tag_accepts_project/lean-toolchain" \
  "$stake_data_tag_accepts_project/CabolBlaster.lean" \
  "$stake_data_tag_accepts_project/artifacts/blaster_stake_cred_data_field_tag_accepts_theorem_test.uplc" \
  "$stake_data_tag_accepts_project/artifacts/blaster_stake_cred_data_field_tag_accepts_theorem_test.flat" \
  "$stake_data_tag_accepts_project/artifacts/blaster_stake_cred_data_field_tag_accepts_theorem_test.single-cbor.hex" \
  "$stake_data_tag_accepts_spec" \
  "$stake_data_tag_accepts_theorems" \
  "$stake_data_tag_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster stake-credential-data-field-tag accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_stake_credential_tag_of_reward_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolDataConstrTagIs' \
  '| Data.Constr tag _ => tag = expected' \
  'def cabolCurrentStakeCredentialPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .RewardingScript cred => cabolDataPathField path (IsData.toData cred)' \
  'def cabolCurrentStakeCredentialDataFieldConstrTagIs (idx : Nat) (expected : Integer) (ctx : ScriptContext) : Prop :='
do
  if ! grep -qF -- "$expected" "$stake_data_tag_accepts_spec"; then
    echo -e "${RED}missing stake-credential-data-field-tag accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_data_tag_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem stake_credential_tag_implies_accepts' \
  'cabolCurrentStakeCredentialDataFieldConstrTagIs 0 (cabolInteger_expected_stake_credential_tag_of_reward_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_stake_cred_data_field_tag_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$stake_data_tag_accepts_theorems"; then
    echo -e "${RED}missing stake-credential-data-field-tag accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_data_tag_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-STAKE-CRED-DATA-FIELD-TAG-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_stake_cred_data_field_tag_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["STAKE-CREDENTIAL-TAG-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$stake_data_tag_accepts_manifest"; then
    echo -e "${RED}missing stake-credential-data-field-tag accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$stake_data_tag_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster stake-credential-data-field-tag accepts theorem fixture generation${NC}"

stake_current_src="test/contracts/blaster_stake_credential_current_fields_theorem_test.cabol"
stake_current_uplc="$TMPDIR/blaster_stake_credential_current_fields_theorem_test.uplc"
stake_current_project="$TMPDIR/blaster-stake-credential-current-fields"
stake_current_spec="$stake_current_project/CabolBlaster/Spec.lean"
stake_current_theorems="$stake_current_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$stake_current_src" -o "$stake_current_uplc" --blaster "$stake_current_project" >/dev/null

for path in \
  "$stake_current_project/lakefile.lean" \
  "$stake_current_project/lean-toolchain" \
  "$stake_current_project/CabolBlaster.lean" \
  "$stake_current_project/artifacts/blaster_stake_cred_current_fields_theorem_test.uplc" \
  "$stake_current_project/artifacts/blaster_stake_cred_current_fields_theorem_test.flat" \
  "$stake_current_project/artifacts/blaster_stake_cred_current_fields_theorem_test.single-cbor.hex" \
  "$stake_current_spec" \
  "$stake_current_theorems" \
  "$stake_current_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster stake-credential-current-fields artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_reward_stake_cred (ctx : ScriptContext) : Data :=' \
  '| .RewardingScript cred => IsData.toData cred' \
  'def cabolCurrentStakeCredentialIs (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'def cabolScriptHash_expected_stake_script_hash_of_reward_stake_cred (ctx : ScriptContext) : ScriptHash :=' \
  'match cabolCurrentStakeCredentialBytesPathField [0] ctx with' \
  'def cabolData_expected_stake_credential_of_reward_stake_cred (ctx : ScriptContext) : Data :=' \
  'match cabolCurrentStakeCredentialPathField [1] ctx with'
do
  if ! grep -qF -- "$expected" "$stake_current_spec"; then
    echo -e "${RED}missing stake-credential-current-fields Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_current_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolScriptHash_expected_stake_script_hash_of_reward_stake_cred' \
  'opaque cabolData_expected_stake_credential_of_reward_stake_cred'
do
  if grep -qF -- "$forbidden" "$stake_current_spec"; then
    echo -e "${RED}unexpected stake-credential-current-fields Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$stake_current_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem reward_success_uses_current_stake_fields' \
  'cabolCurrentStakeCredentialIs (cabolData_reward_stake_cred ctx) ctx' \
  'cabolCurrentStakeCredentialScriptHashIs ((cabolScriptHash_expected_stake_script_hash_of_reward_stake_cred ctx)) ctx' \
  'cabolCurrentStakeCredentialDataFieldEquals 0 (cabolData_expected_stake_credential_of_reward_stake_cred ctx) ctx'
do
  if ! grep -qF -- "$expected" "$stake_current_theorems"; then
    echo -e "${RED}missing stake-credential-current-fields Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_current_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster stake-credential-current-fields theorem fixture generation${NC}"

stake_current_accepts_src="test/contracts/blaster_stake_credential_current_stake_accepts_theorem_test.cabol"
stake_current_accepts_project="$TMPDIR/blaster-stake-credential-current-stake-accepts"

compile_whole_current_accepts_fixture \
  "stake-credential-current-stake accepts" \
  "$stake_current_accepts_src" \
  "$stake_current_accepts_project" \
  "blaster_stake_cred_current_stake_accepts_theorem_test" \
  "BLASTER-STAKE-CRED-CURRENT-STAKE-ACCEPTS-THEOREM-TEST" \
  "theorem reward_success_uses_current_stake_cred" \
  "def cabolData_reward_stake_cred (ctx : ScriptContext) : Data :=" \
  "| .RewardingScript cred => IsData.toData cred" \
  "def cabolCurrentStakeCredentialIs (expected : Data) (ctx : ScriptContext) : Prop :=" \
  "cabolCurrentStakeCredentialIs (cabolData_reward_stake_cred ctx) ctx" \
  "SCRIPT ACCEPTS THEN CURRENT-STAKE-CRED IS REWARD-STAKE-CRED" \
  "opaque cabolData_reward_stake_cred"

voter_src="test/contracts/blaster_voter_drep_theorem_test.cabol"
voter_uplc="$TMPDIR/blaster_voter_drep_theorem_test.uplc"
voter_project="$TMPDIR/blaster-voter-drep"
voter_spec="$voter_project/CabolBlaster/Spec.lean"
voter_theorems="$voter_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$voter_src" -o "$voter_uplc" --blaster "$voter_project" >/dev/null

for path in \
  "$voter_project/lakefile.lean" \
  "$voter_project/lean-toolchain" \
  "$voter_project/CabolBlaster.lean" \
  "$voter_project/artifacts/blaster_voter_drep_theorem_test.uplc" \
  "$voter_project/artifacts/blaster_voter_drep_theorem_test.flat" \
  "$voter_project/artifacts/blaster_voter_drep_theorem_test.single-cbor.hex" \
  "$voter_spec" \
  "$voter_theorems" \
  "$voter_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter DRep artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_expected_drep_script_hash_of_vote_redeemer' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolCurrentVoterDRepScriptHashIs' \
  '| .VotingScript (.DRepVoter (.ScriptCredential sh)) => sh = expected'
do
  if ! grep -qF -- "$expected" "$voter_spec"; then
    echo -e "${RED}missing voter DRep Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem vote_success_uses_expected_drep_script' \
  'cabolCurrentVoterDRepScriptHashIs ((cabolScriptHash_expected_drep_script_hash_of_vote_redeemer ctx)) ctx'
do
  if ! grep -qF -- "$expected" "$voter_theorems"; then
    echo -e "${RED}missing voter DRep Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter DRep theorem fixture generation${NC}"

voter_drep_selected_src="test/contracts/blaster_voter_drep_selected_script_theorem_test.cabol"
voter_drep_selected_uplc="$TMPDIR/blaster_voter_drep_selected_script_theorem_test.uplc"
voter_drep_selected_project="$TMPDIR/blaster-voter-drep-selected-script"
voter_drep_selected_spec="$voter_drep_selected_project/CabolBlaster/Spec.lean"
voter_drep_selected_theorems="$voter_drep_selected_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$voter_drep_selected_src" -o "$voter_drep_selected_uplc" --blaster "$voter_drep_selected_project" >/dev/null

for path in \
  "$voter_drep_selected_project/lakefile.lean" \
  "$voter_drep_selected_project/lean-toolchain" \
  "$voter_drep_selected_project/CabolBlaster.lean" \
  "$voter_drep_selected_project/artifacts/blaster_voter_drep_selected_script_theorem_test.uplc" \
  "$voter_drep_selected_project/artifacts/blaster_voter_drep_selected_script_theorem_test.flat" \
  "$voter_drep_selected_project/artifacts/blaster_voter_drep_selected_script_theorem_test.single-cbor.hex" \
  "$voter_drep_selected_spec" \
  "$voter_drep_selected_theorems" \
  "$voter_drep_selected_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter DRep selected-script artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_drep_script : ScriptHash :=' \
  '{ data := String.mk [Char.ofUInt8' \
  'def cabolCurrentVoterDRepScriptHashIs' \
  '| .VotingScript (.DRepVoter (.ScriptCredential sh)) => sh = expected'
do
  if ! grep -qF -- "$expected" "$voter_drep_selected_spec"; then
    echo -e "${RED}missing voter DRep selected-script Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_selected_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem vote_success_uses_selected_drep_script' \
  'cabolCurrentVoterDRepScriptHashIs (cabolScriptHash_drep_script) ctx'
do
  if ! grep -qF -- "$expected" "$voter_drep_selected_theorems"; then
    echo -e "${RED}missing voter DRep selected-script Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_selected_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter DRep selected-script theorem fixture generation${NC}"

voter_drep_external_script_src="test/contracts/blaster_voter_drep_external_script_hash_theorem_test.cabol"
voter_drep_external_script_uplc="$TMPDIR/blaster_voter_drep_external_script_hash_theorem_test.uplc"
voter_drep_external_script_project="$TMPDIR/blaster-voter-drep-external-script-hash"
voter_drep_external_script_spec="$voter_drep_external_script_project/CabolBlaster/Spec.lean"
voter_drep_external_script_theorems="$voter_drep_external_script_project/CabolBlaster/Theorems.lean"
voter_drep_external_script_manifest="$voter_drep_external_script_project/manifest.json"
voter_drep_external_script_readme="$voter_drep_external_script_project/README.md"

"$CABOL" compile "$voter_drep_external_script_src" -o "$voter_drep_external_script_uplc" --blaster "$voter_drep_external_script_project" >/dev/null

for path in \
  "$voter_drep_external_script_project/lakefile.lean" \
  "$voter_drep_external_script_project/lean-toolchain" \
  "$voter_drep_external_script_project/CabolBlaster.lean" \
  "$voter_drep_external_script_project/artifacts/blaster_voter_drep_external_script_hash_theorem_test.uplc" \
  "$voter_drep_external_script_project/artifacts/blaster_voter_drep_external_script_hash_theorem_test.flat" \
  "$voter_drep_external_script_project/artifacts/blaster_voter_drep_external_script_hash_theorem_test.single-cbor.hex" \
  "$voter_drep_external_script_spec" \
  "$voter_drep_external_script_theorems" \
  "$voter_drep_external_script_manifest" \
  "$voter_drep_external_script_readme"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter DRep external-script-hash artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'opaque cabolScriptHash_drep_script : ScriptContext -> ScriptHash' \
  'def cabolCurrentVoterDRepScriptHashIs' \
  '| .VotingScript (.DRepVoter (.ScriptCredential sh)) => sh = expected'
do
  if ! grep -qF -- "$expected" "$voter_drep_external_script_spec"; then
    echo -e "${RED}missing voter DRep external-script-hash Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_external_script_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem vote_success_uses_external_drep_script' \
  'cabolCurrentVoterDRepScriptHashIs ((cabolScriptHash_drep_script ctx)) ctx'
do
  if ! grep -qF -- "$expected" "$voter_drep_external_script_theorems"; then
    echo -e "${RED}missing voter DRep external-script-hash Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_external_script_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-VOTER-DREP-EXTERNAL-SCRIPT-HASH-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_voter_drep_external_script_hash_theorem_test.single-cbor.hex"' \
  '"theorems": ["VOTE-SUCCESS-USES-EXTERNAL-DREP-SCRIPT"]' \
  '"name": "DREP-SCRIPT"' \
  '"usage": "SCRIPT-HASH"' \
  '"leanName": "cabolScriptHash_drep_script"' \
  '"leanType": "ScriptHash"'
do
  if ! grep -qF -- "$expected" "$voter_drep_external_script_manifest"; then
    echo -e "${RED}missing voter DRep external-script-hash manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_external_script_manifest" >&2
    exit 1
  fi
done

for expected in \
  'Source: `test/contracts/blaster_voter_drep_external_script_hash_theorem_test.cabol`' \
  '## Theorem Parameters' \
  '- `VOTE-SUCCESS-USES-EXTERNAL-DREP-SCRIPT` parameter `DREP-SCRIPT` (`USAGE SCRIPT-HASH`, Lean `cabolScriptHash_drep_script : ScriptHash`)'
do
  if ! grep -qF -- "$expected" "$voter_drep_external_script_readme"; then
    echo -e "${RED}missing voter DRep external-script-hash README text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_external_script_readme" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter DRep external-script-hash theorem fixture generation${NC}"

voter_drep_script_accepts_src="test/contracts/blaster_voter_drep_script_hash_accepts_theorem_test.cabol"
voter_drep_script_accepts_uplc="$TMPDIR/blaster_voter_drep_script_hash_accepts_theorem_test.uplc"
voter_drep_script_accepts_project="$TMPDIR/blaster-voter-drep-script-hash-accepts"
voter_drep_script_accepts_spec="$voter_drep_script_accepts_project/CabolBlaster/Spec.lean"
voter_drep_script_accepts_theorems="$voter_drep_script_accepts_project/CabolBlaster/Theorems.lean"
voter_drep_script_accepts_manifest="$voter_drep_script_accepts_project/manifest.json"

"$CABOL" compile "$voter_drep_script_accepts_src" -o "$voter_drep_script_accepts_uplc" --blaster "$voter_drep_script_accepts_project" >/dev/null

for path in \
  "$voter_drep_script_accepts_project/lakefile.lean" \
  "$voter_drep_script_accepts_project/lean-toolchain" \
  "$voter_drep_script_accepts_project/CabolBlaster.lean" \
  "$voter_drep_script_accepts_project/artifacts/blaster_voter_drep_script_hash_accepts_theorem_test.uplc" \
  "$voter_drep_script_accepts_project/artifacts/blaster_voter_drep_script_hash_accepts_theorem_test.flat" \
  "$voter_drep_script_accepts_project/artifacts/blaster_voter_drep_script_hash_accepts_theorem_test.single-cbor.hex" \
  "$voter_drep_script_accepts_spec" \
  "$voter_drep_script_accepts_theorems" \
  "$voter_drep_script_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter DRep script-hash accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_expected_drep_script_hash_of_vote_redeemer' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolCurrentVoterDRepScriptHashIs' \
  '| .VotingScript (.DRepVoter (.ScriptCredential sh)) => sh = expected'
do
  if ! grep -qF -- "$expected" "$voter_drep_script_accepts_spec"; then
    echo -e "${RED}missing voter DRep script-hash accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_script_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem drep_script_hash_implies_accepts' \
  'cabolCurrentVoterDRepScriptHashIs ((cabolScriptHash_expected_drep_script_hash_of_vote_redeemer ctx)) ctx' \
  'isSuccessful (applied_blaster_voter_drep_script_hash_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$voter_drep_script_accepts_theorems"; then
    echo -e "${RED}missing voter DRep script-hash accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_script_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-VOTER-DREP-SCRIPT-HASH-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_voter_drep_script_hash_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["DREP-SCRIPT-HASH-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$voter_drep_script_accepts_manifest"; then
    echo -e "${RED}missing voter DRep script-hash accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_script_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter DRep script-hash accepts theorem fixture generation${NC}"

voter_drep_key_src="test/contracts/blaster_voter_drep_key_hash_theorem_test.cabol"
voter_drep_key_uplc="$TMPDIR/blaster_voter_drep_key_hash_theorem_test.uplc"
voter_drep_key_project="$TMPDIR/blaster-voter-drep-key-hash"
voter_drep_key_spec="$voter_drep_key_project/CabolBlaster/Spec.lean"
voter_drep_key_theorems="$voter_drep_key_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$voter_drep_key_src" -o "$voter_drep_key_uplc" --blaster "$voter_drep_key_project" >/dev/null

for path in \
  "$voter_drep_key_project/lakefile.lean" \
  "$voter_drep_key_project/lean-toolchain" \
  "$voter_drep_key_project/CabolBlaster.lean" \
  "$voter_drep_key_project/artifacts/blaster_voter_drep_key_hash_theorem_test.uplc" \
  "$voter_drep_key_project/artifacts/blaster_voter_drep_key_hash_theorem_test.flat" \
  "$voter_drep_key_project/artifacts/blaster_voter_drep_key_hash_theorem_test.single-cbor.hex" \
  "$voter_drep_key_spec" \
  "$voter_drep_key_theorems" \
  "$voter_drep_key_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter DRep key-hash artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolPubKeyHash_expected_drep_key_hash_of_vote_redeemer' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolCurrentVoterDRepKeyHashIs' \
  '| .VotingScript (.DRepVoter (.PubKeyCredential pkh)) => pkh = expected'
do
  if ! grep -qF -- "$expected" "$voter_drep_key_spec"; then
    echo -e "${RED}missing voter DRep key-hash Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_key_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem vote_success_uses_expected_drep_key' \
  'cabolCurrentVoterDRepKeyHashIs (cabolPubKeyHash_expected_drep_key_hash_of_vote_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$voter_drep_key_theorems"; then
    echo -e "${RED}missing voter DRep key-hash Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_key_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter DRep key-hash theorem fixture generation${NC}"

voter_drep_external_key_src="test/contracts/blaster_voter_drep_external_key_hash_theorem_test.cabol"
voter_drep_external_key_uplc="$TMPDIR/blaster_voter_drep_external_key_hash_theorem_test.uplc"
voter_drep_external_key_project="$TMPDIR/blaster-voter-drep-external-key-hash"
voter_drep_external_key_spec="$voter_drep_external_key_project/CabolBlaster/Spec.lean"
voter_drep_external_key_theorems="$voter_drep_external_key_project/CabolBlaster/Theorems.lean"
voter_drep_external_key_manifest="$voter_drep_external_key_project/manifest.json"
voter_drep_external_key_readme="$voter_drep_external_key_project/README.md"

"$CABOL" compile "$voter_drep_external_key_src" -o "$voter_drep_external_key_uplc" --blaster "$voter_drep_external_key_project" >/dev/null

for path in \
  "$voter_drep_external_key_project/lakefile.lean" \
  "$voter_drep_external_key_project/lean-toolchain" \
  "$voter_drep_external_key_project/CabolBlaster.lean" \
  "$voter_drep_external_key_project/artifacts/blaster_voter_drep_external_key_hash_theorem_test.uplc" \
  "$voter_drep_external_key_project/artifacts/blaster_voter_drep_external_key_hash_theorem_test.flat" \
  "$voter_drep_external_key_project/artifacts/blaster_voter_drep_external_key_hash_theorem_test.single-cbor.hex" \
  "$voter_drep_external_key_spec" \
  "$voter_drep_external_key_theorems" \
  "$voter_drep_external_key_manifest" \
  "$voter_drep_external_key_readme"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter DRep external-key-hash artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'opaque cabolPubKeyHash_drep_pkh : ScriptContext -> PubKeyHash' \
  'def cabolCurrentVoterDRepKeyHashIs' \
  '| .VotingScript (.DRepVoter (.PubKeyCredential pkh)) => pkh = expected'
do
  if ! grep -qF -- "$expected" "$voter_drep_external_key_spec"; then
    echo -e "${RED}missing voter DRep external-key-hash Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_external_key_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem vote_success_uses_external_drep_key' \
  'cabolCurrentVoterDRepKeyHashIs (cabolPubKeyHash_drep_pkh ctx) ctx'
do
  if ! grep -qF -- "$expected" "$voter_drep_external_key_theorems"; then
    echo -e "${RED}missing voter DRep external-key-hash Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_external_key_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-VOTER-DREP-EXTERNAL-KEY-HASH-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_voter_drep_external_key_hash_theorem_test.single-cbor.hex"' \
  '"theorems": ["VOTE-SUCCESS-USES-EXTERNAL-DREP-KEY"]' \
  '"name": "DREP-PKH"' \
  '"usage": "PUBKEY-HASH"' \
  '"leanName": "cabolPubKeyHash_drep_pkh"' \
  '"leanType": "PubKeyHash"'
do
  if ! grep -qF -- "$expected" "$voter_drep_external_key_manifest"; then
    echo -e "${RED}missing voter DRep external-key-hash manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_external_key_manifest" >&2
    exit 1
  fi
done

for expected in \
  'Source: `test/contracts/blaster_voter_drep_external_key_hash_theorem_test.cabol`' \
  '## Theorem Parameters' \
  '- `VOTE-SUCCESS-USES-EXTERNAL-DREP-KEY` parameter `DREP-PKH` (`USAGE PUBKEY-HASH`, Lean `cabolPubKeyHash_drep_pkh : PubKeyHash`)'
do
  if ! grep -qF -- "$expected" "$voter_drep_external_key_readme"; then
    echo -e "${RED}missing voter DRep external-key-hash README text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_external_key_readme" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter DRep external-key-hash theorem fixture generation${NC}"

voter_drep_key_accepts_src="test/contracts/blaster_voter_drep_key_hash_accepts_theorem_test.cabol"
voter_drep_key_accepts_uplc="$TMPDIR/blaster_voter_drep_key_hash_accepts_theorem_test.uplc"
voter_drep_key_accepts_project="$TMPDIR/blaster-voter-drep-key-hash-accepts"
voter_drep_key_accepts_spec="$voter_drep_key_accepts_project/CabolBlaster/Spec.lean"
voter_drep_key_accepts_theorems="$voter_drep_key_accepts_project/CabolBlaster/Theorems.lean"
voter_drep_key_accepts_manifest="$voter_drep_key_accepts_project/manifest.json"

"$CABOL" compile "$voter_drep_key_accepts_src" -o "$voter_drep_key_accepts_uplc" --blaster "$voter_drep_key_accepts_project" >/dev/null

for path in \
  "$voter_drep_key_accepts_project/lakefile.lean" \
  "$voter_drep_key_accepts_project/lean-toolchain" \
  "$voter_drep_key_accepts_project/CabolBlaster.lean" \
  "$voter_drep_key_accepts_project/artifacts/blaster_voter_drep_key_hash_accepts_theorem_test.uplc" \
  "$voter_drep_key_accepts_project/artifacts/blaster_voter_drep_key_hash_accepts_theorem_test.flat" \
  "$voter_drep_key_accepts_project/artifacts/blaster_voter_drep_key_hash_accepts_theorem_test.single-cbor.hex" \
  "$voter_drep_key_accepts_spec" \
  "$voter_drep_key_accepts_theorems" \
  "$voter_drep_key_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter DRep key-hash accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolPubKeyHash_expected_drep_key_hash_of_vote_redeemer' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolCurrentVoterDRepKeyHashIs' \
  '| .VotingScript (.DRepVoter (.PubKeyCredential pkh)) => pkh = expected'
do
  if ! grep -qF -- "$expected" "$voter_drep_key_accepts_spec"; then
    echo -e "${RED}missing voter DRep key-hash accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_key_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem drep_key_hash_implies_accepts' \
  'cabolCurrentVoterDRepKeyHashIs (cabolPubKeyHash_expected_drep_key_hash_of_vote_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_voter_drep_key_hash_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$voter_drep_key_accepts_theorems"; then
    echo -e "${RED}missing voter DRep key-hash accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_key_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-VOTER-DREP-KEY-HASH-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_voter_drep_key_hash_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["DREP-KEY-HASH-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$voter_drep_key_accepts_manifest"; then
    echo -e "${RED}missing voter DRep key-hash accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_key_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter DRep key-hash accepts theorem fixture generation${NC}"

voter_stake_pool_accepts_src="test/contracts/blaster_voter_stake_pool_key_hash_accepts_theorem_test.cabol"
voter_stake_pool_accepts_uplc="$TMPDIR/blaster_voter_stake_pool_key_hash_accepts_theorem_test.uplc"
voter_stake_pool_accepts_project="$TMPDIR/blaster-voter-stake-pool-key-hash-accepts"
voter_stake_pool_accepts_spec="$voter_stake_pool_accepts_project/CabolBlaster/Spec.lean"
voter_stake_pool_accepts_theorems="$voter_stake_pool_accepts_project/CabolBlaster/Theorems.lean"
voter_stake_pool_accepts_manifest="$voter_stake_pool_accepts_project/manifest.json"

"$CABOL" compile "$voter_stake_pool_accepts_src" -o "$voter_stake_pool_accepts_uplc" --blaster "$voter_stake_pool_accepts_project" >/dev/null

for path in \
  "$voter_stake_pool_accepts_project/lakefile.lean" \
  "$voter_stake_pool_accepts_project/lean-toolchain" \
  "$voter_stake_pool_accepts_project/CabolBlaster.lean" \
  "$voter_stake_pool_accepts_project/artifacts/blaster_voter_stake_pool_key_hash_accepts_theorem_test.uplc" \
  "$voter_stake_pool_accepts_project/artifacts/blaster_voter_stake_pool_key_hash_accepts_theorem_test.flat" \
  "$voter_stake_pool_accepts_project/artifacts/blaster_voter_stake_pool_key_hash_accepts_theorem_test.single-cbor.hex" \
  "$voter_stake_pool_accepts_spec" \
  "$voter_stake_pool_accepts_theorems" \
  "$voter_stake_pool_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter stake-pool key-hash accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolPubKeyHash_expected_stake_pool_key_hash_of_vote_redeemer' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolCurrentVoterStakePoolKeyHashIs' \
  '| .VotingScript (.StakePoolVoter pkh) => pkh = expected'
do
  if ! grep -qF -- "$expected" "$voter_stake_pool_accepts_spec"; then
    echo -e "${RED}missing voter stake-pool key-hash accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_stake_pool_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem stake_pool_key_hash_implies_accepts' \
  'cabolCurrentVoterStakePoolKeyHashIs (cabolPubKeyHash_expected_stake_pool_key_hash_of_vote_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_voter_stake_pool_key_hash_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$voter_stake_pool_accepts_theorems"; then
    echo -e "${RED}missing voter stake-pool key-hash accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_stake_pool_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-VOTER-STAKE-POOL-KEY-HASH-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_voter_stake_pool_key_hash_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["STAKE-POOL-KEY-HASH-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$voter_stake_pool_accepts_manifest"; then
    echo -e "${RED}missing voter stake-pool key-hash accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$voter_stake_pool_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter stake-pool key-hash accepts theorem fixture generation${NC}"

voter_drep_selected_key_src="test/contracts/blaster_voter_drep_selected_key_hash_theorem_test.cabol"
voter_drep_selected_key_uplc="$TMPDIR/blaster_voter_drep_selected_key_hash_theorem_test.uplc"
voter_drep_selected_key_project="$TMPDIR/blaster-voter-drep-selected-key-hash"
voter_drep_selected_key_spec="$voter_drep_selected_key_project/CabolBlaster/Spec.lean"
voter_drep_selected_key_theorems="$voter_drep_selected_key_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$voter_drep_selected_key_src" -o "$voter_drep_selected_key_uplc" --blaster "$voter_drep_selected_key_project" >/dev/null

for path in \
  "$voter_drep_selected_key_project/lakefile.lean" \
  "$voter_drep_selected_key_project/lean-toolchain" \
  "$voter_drep_selected_key_project/CabolBlaster.lean" \
  "$voter_drep_selected_key_project/artifacts/blaster_voter_drep_selected_key_hash_theorem_test.uplc" \
  "$voter_drep_selected_key_project/artifacts/blaster_voter_drep_selected_key_hash_theorem_test.flat" \
  "$voter_drep_selected_key_project/artifacts/blaster_voter_drep_selected_key_hash_theorem_test.single-cbor.hex" \
  "$voter_drep_selected_key_spec" \
  "$voter_drep_selected_key_theorems" \
  "$voter_drep_selected_key_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter DRep selected-key-hash artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolPubKeyHash_signer_pkh (ctx : ScriptContext) : PubKeyHash :=' \
  '{ data := String.mk [Char.ofUInt8' \
  'def cabolPubKeyHash_drep_pkh (ctx : ScriptContext) : PubKeyHash :=' \
  '{ data := String.mk [Char.ofUInt8' \
  'def cabolCurrentVoterDRepKeyHashIs' \
  '| .VotingScript (.DRepVoter (.PubKeyCredential pkh)) => pkh = expected'
do
  if ! grep -qF -- "$expected" "$voter_drep_selected_key_spec"; then
    echo -e "${RED}missing voter DRep selected-key-hash Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_selected_key_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem vote_success_uses_selected_keys' \
  'cabolTxSignedBy (cabolPubKeyHash_signer_pkh ctx) ctx' \
  'cabolCurrentVoterDRepKeyHashIs (cabolPubKeyHash_drep_pkh ctx) ctx'
do
  if ! grep -qF -- "$expected" "$voter_drep_selected_key_theorems"; then
    echo -e "${RED}missing voter DRep selected-key-hash Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_drep_selected_key_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter DRep selected-key-hash theorem fixture generation${NC}"

voter_tag_src="test/contracts/blaster_voter_tag_theorem_test.cabol"
voter_tag_uplc="$TMPDIR/blaster_voter_tag_theorem_test.uplc"
voter_tag_project="$TMPDIR/blaster-voter-tag"
voter_tag_spec="$voter_tag_project/CabolBlaster/Spec.lean"
voter_tag_theorems="$voter_tag_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$voter_tag_src" -o "$voter_tag_uplc" --blaster "$voter_tag_project" >/dev/null

for path in \
  "$voter_tag_project/lakefile.lean" \
  "$voter_tag_project/lean-toolchain" \
  "$voter_tag_project/CabolBlaster.lean" \
  "$voter_tag_project/artifacts/blaster_voter_tag_theorem_test.uplc" \
  "$voter_tag_project/artifacts/blaster_voter_tag_theorem_test.flat" \
  "$voter_tag_project/artifacts/blaster_voter_tag_theorem_test.single-cbor.hex" \
  "$voter_tag_spec" \
  "$voter_tag_theorems" \
  "$voter_tag_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter-tag artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_voter_tag_of_vote_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolCurrentVoterConstrTagIs' \
  '| .VotingScript voter => cabolDataConstrTagIs expected (IsData.toData voter)'
do
  if ! grep -qF -- "$expected" "$voter_tag_spec"; then
    echo -e "${RED}missing voter-tag Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_tag_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem vote_success_uses_expected_voter' \
  'cabolCurrentVoterConstrTagIs (cabolInteger_expected_voter_tag_of_vote_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$voter_tag_theorems"; then
    echo -e "${RED}missing voter-tag Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_tag_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter-tag theorem fixture generation${NC}"

voter_tag_accepts_src="test/contracts/blaster_voter_tag_accepts_theorem_test.cabol"
voter_tag_accepts_uplc="$TMPDIR/blaster_voter_tag_accepts_theorem_test.uplc"
voter_tag_accepts_project="$TMPDIR/blaster-voter-tag-accepts"
voter_tag_accepts_spec="$voter_tag_accepts_project/CabolBlaster/Spec.lean"
voter_tag_accepts_theorems="$voter_tag_accepts_project/CabolBlaster/Theorems.lean"
voter_tag_accepts_manifest="$voter_tag_accepts_project/manifest.json"

"$CABOL" compile "$voter_tag_accepts_src" -o "$voter_tag_accepts_uplc" --blaster "$voter_tag_accepts_project" >/dev/null

for path in \
  "$voter_tag_accepts_project/lakefile.lean" \
  "$voter_tag_accepts_project/lean-toolchain" \
  "$voter_tag_accepts_project/CabolBlaster.lean" \
  "$voter_tag_accepts_project/artifacts/blaster_voter_tag_accepts_theorem_test.uplc" \
  "$voter_tag_accepts_project/artifacts/blaster_voter_tag_accepts_theorem_test.flat" \
  "$voter_tag_accepts_project/artifacts/blaster_voter_tag_accepts_theorem_test.single-cbor.hex" \
  "$voter_tag_accepts_spec" \
  "$voter_tag_accepts_theorems" \
  "$voter_tag_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter-tag accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_voter_tag_of_vote_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolDataConstrTagIs' \
  '| Data.Constr tag _ => tag = expected' \
  'def cabolCurrentVoterConstrTagIs' \
  '| .VotingScript voter => cabolDataConstrTagIs expected (IsData.toData voter)'
do
  if ! grep -qF -- "$expected" "$voter_tag_accepts_spec"; then
    echo -e "${RED}missing voter-tag accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_tag_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem voter_tag_implies_accepts' \
  'cabolCurrentVoterConstrTagIs (cabolInteger_expected_voter_tag_of_vote_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_voter_tag_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$voter_tag_accepts_theorems"; then
    echo -e "${RED}missing voter-tag accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_tag_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-VOTER-TAG-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_voter_tag_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["VOTER-TAG-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$voter_tag_accepts_manifest"; then
    echo -e "${RED}missing voter-tag accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$voter_tag_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter-tag accepts theorem fixture generation${NC}"

voter_data_src="test/contracts/blaster_voter_data_field_theorem_test.cabol"
voter_data_uplc="$TMPDIR/blaster_voter_data_field_theorem_test.uplc"
voter_data_project="$TMPDIR/blaster-voter-data-field"
voter_data_spec="$voter_data_project/CabolBlaster/Spec.lean"
voter_data_theorems="$voter_data_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$voter_data_src" -o "$voter_data_uplc" --blaster "$voter_data_project" >/dev/null

for path in \
  "$voter_data_project/lakefile.lean" \
  "$voter_data_project/lean-toolchain" \
  "$voter_data_project/CabolBlaster.lean" \
  "$voter_data_project/artifacts/blaster_voter_data_field_theorem_test.uplc" \
  "$voter_data_project/artifacts/blaster_voter_data_field_theorem_test.flat" \
  "$voter_data_project/artifacts/blaster_voter_data_field_theorem_test.single-cbor.hex" \
  "$voter_data_spec" \
  "$voter_data_theorems" \
  "$voter_data_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter-data-field artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_expected_voter_credential_of_vote_redeemer (ctx : ScriptContext) : Data :=' \
  'match cabolRedeemerPathField [0] ctx with' \
  'def cabolCurrentVoterPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .VotingScript voter => cabolDataPathField path (IsData.toData voter)' \
  'def cabolCurrentVoterDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :='
do
  if ! grep -qF -- "$expected" "$voter_data_spec"; then
    echo -e "${RED}missing voter-data-field Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_data_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolData_expected_voter_credential_of_vote_redeemer'
do
  if grep -qF -- "$forbidden" "$voter_data_spec"; then
    echo -e "${RED}unexpected voter-data-field Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$voter_data_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem vote_success_uses_expected_voter_credential' \
  'cabolCurrentVoterDataFieldEquals 0 (cabolData_expected_voter_credential_of_vote_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$voter_data_theorems"; then
    echo -e "${RED}missing voter-data-field Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_data_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter-data-field theorem fixture generation${NC}"

voter_data_accepts_src="test/contracts/blaster_voter_data_field_accepts_theorem_test.cabol"
voter_data_accepts_uplc="$TMPDIR/blaster_voter_data_field_accepts_theorem_test.uplc"
voter_data_accepts_project="$TMPDIR/blaster-voter-data-field-accepts"
voter_data_accepts_spec="$voter_data_accepts_project/CabolBlaster/Spec.lean"
voter_data_accepts_theorems="$voter_data_accepts_project/CabolBlaster/Theorems.lean"
voter_data_accepts_manifest="$voter_data_accepts_project/manifest.json"

"$CABOL" compile "$voter_data_accepts_src" -o "$voter_data_accepts_uplc" --blaster "$voter_data_accepts_project" >/dev/null

for path in \
  "$voter_data_accepts_project/lakefile.lean" \
  "$voter_data_accepts_project/lean-toolchain" \
  "$voter_data_accepts_project/CabolBlaster.lean" \
  "$voter_data_accepts_project/artifacts/blaster_voter_data_field_accepts_theorem_test.uplc" \
  "$voter_data_accepts_project/artifacts/blaster_voter_data_field_accepts_theorem_test.flat" \
  "$voter_data_accepts_project/artifacts/blaster_voter_data_field_accepts_theorem_test.single-cbor.hex" \
  "$voter_data_accepts_spec" \
  "$voter_data_accepts_theorems" \
  "$voter_data_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter-data-field accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_expected_voter_credential_of_vote_redeemer (ctx : ScriptContext) : Data :=' \
  'match cabolRedeemerPathField [0] ctx with' \
  'def cabolCurrentVoterPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .VotingScript voter => cabolDataPathField path (IsData.toData voter)' \
  'def cabolCurrentVoterDataFieldEquals (idx : Nat) (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'match cabolCurrentVoterPathField [idx] ctx with'
do
  if ! grep -qF -- "$expected" "$voter_data_accepts_spec"; then
    echo -e "${RED}missing voter-data-field accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_data_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem voter_credential_implies_accepts' \
  'cabolCurrentVoterDataFieldEquals 0 (cabolData_expected_voter_credential_of_vote_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_voter_data_field_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$voter_data_accepts_theorems"; then
    echo -e "${RED}missing voter-data-field accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_data_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-VOTER-DATA-FIELD-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_voter_data_field_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["VOTER-CREDENTIAL-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$voter_data_accepts_manifest"; then
    echo -e "${RED}missing voter-data-field accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$voter_data_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter-data-field accepts theorem fixture generation${NC}"

voter_data_compare_accepts_src="test/contracts/blaster_voter_data_field_compare_accepts_theorem_test.cabol"
voter_data_compare_accepts_uplc="$TMPDIR/blaster_voter_data_field_compare_accepts_theorem_test.uplc"
voter_data_compare_accepts_project="$TMPDIR/blaster-voter-data-field-compare-accepts"
voter_data_compare_accepts_spec="$voter_data_compare_accepts_project/CabolBlaster/Spec.lean"
voter_data_compare_accepts_theorems="$voter_data_compare_accepts_project/CabolBlaster/Theorems.lean"
voter_data_compare_accepts_manifest="$voter_data_compare_accepts_project/manifest.json"

"$CABOL" compile "$voter_data_compare_accepts_src" -o "$voter_data_compare_accepts_uplc" --blaster "$voter_data_compare_accepts_project" >/dev/null

for path in \
  "$voter_data_compare_accepts_project/lakefile.lean" \
  "$voter_data_compare_accepts_project/lean-toolchain" \
  "$voter_data_compare_accepts_project/CabolBlaster.lean" \
  "$voter_data_compare_accepts_project/artifacts/blaster_voter_data_field_compare_accepts_theorem_test.uplc" \
  "$voter_data_compare_accepts_project/artifacts/blaster_voter_data_field_compare_accepts_theorem_test.flat" \
  "$voter_data_compare_accepts_project/artifacts/blaster_voter_data_field_compare_accepts_theorem_test.single-cbor.hex" \
  "$voter_data_compare_accepts_spec" \
  "$voter_data_compare_accepts_theorems" \
  "$voter_data_compare_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter-data-field-compare accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_voter_credential_lower_bound_of_vote_redeemer (ctx : ScriptContext) : Integer :=' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolCurrentVoterPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .VotingScript voter => cabolDataPathField path (IsData.toData voter)' \
  'def cabolDataIntegerCompare' \
  'def cabolCurrentVoterDataFieldIntegerCompare'
do
  if ! grep -qF -- "$expected" "$voter_data_compare_accepts_spec"; then
    echo -e "${RED}missing voter-data-field-compare accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_data_compare_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem voter_credential_value_bound_implies_accepts' \
  'cabolCurrentVoterDataFieldIntegerCompare 0 CabolIntegerComparison.notLessThan (cabolInteger_voter_credential_lower_bound_of_vote_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_voter_data_field_compare_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$voter_data_compare_accepts_theorems"; then
    echo -e "${RED}missing voter-data-field-compare accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_data_compare_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-VOTER-DATA-FIELD-COMPARE-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_voter_data_field_compare_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["VOTER-CREDENTIAL-VALUE-BOUND-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$voter_data_compare_accepts_manifest"; then
    echo -e "${RED}missing voter-data-field-compare accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$voter_data_compare_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter-data-field-compare accepts theorem fixture generation${NC}"

voter_data_tag_accepts_src="test/contracts/blaster_voter_data_field_tag_accepts_theorem_test.cabol"
voter_data_tag_accepts_uplc="$TMPDIR/blaster_voter_data_field_tag_accepts_theorem_test.uplc"
voter_data_tag_accepts_project="$TMPDIR/blaster-voter-data-field-tag-accepts"
voter_data_tag_accepts_spec="$voter_data_tag_accepts_project/CabolBlaster/Spec.lean"
voter_data_tag_accepts_theorems="$voter_data_tag_accepts_project/CabolBlaster/Theorems.lean"
voter_data_tag_accepts_manifest="$voter_data_tag_accepts_project/manifest.json"

"$CABOL" compile "$voter_data_tag_accepts_src" -o "$voter_data_tag_accepts_uplc" --blaster "$voter_data_tag_accepts_project" >/dev/null

for path in \
  "$voter_data_tag_accepts_project/lakefile.lean" \
  "$voter_data_tag_accepts_project/lean-toolchain" \
  "$voter_data_tag_accepts_project/CabolBlaster.lean" \
  "$voter_data_tag_accepts_project/artifacts/blaster_voter_data_field_tag_accepts_theorem_test.uplc" \
  "$voter_data_tag_accepts_project/artifacts/blaster_voter_data_field_tag_accepts_theorem_test.flat" \
  "$voter_data_tag_accepts_project/artifacts/blaster_voter_data_field_tag_accepts_theorem_test.single-cbor.hex" \
  "$voter_data_tag_accepts_spec" \
  "$voter_data_tag_accepts_theorems" \
  "$voter_data_tag_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter-data-field-tag accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolInteger_expected_voter_credential_tag_of_vote_redeemer' \
  'match cabolRedeemerIntegerPathField [0] ctx with' \
  'def cabolDataConstrTagIs' \
  '| Data.Constr tag _ => tag = expected' \
  'def cabolCurrentVoterPathField (path : List Nat) (ctx : ScriptContext) : Option Data :=' \
  '| .VotingScript voter => cabolDataPathField path (IsData.toData voter)' \
  'def cabolCurrentVoterDataFieldConstrTagIs (idx : Nat) (expected : Integer) (ctx : ScriptContext) : Prop :='
do
  if ! grep -qF -- "$expected" "$voter_data_tag_accepts_spec"; then
    echo -e "${RED}missing voter-data-field-tag accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_data_tag_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem voter_credential_tag_implies_accepts' \
  'cabolCurrentVoterDataFieldConstrTagIs 0 (cabolInteger_expected_voter_credential_tag_of_vote_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_voter_data_field_tag_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$voter_data_tag_accepts_theorems"; then
    echo -e "${RED}missing voter-data-field-tag accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_data_tag_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-VOTER-DATA-FIELD-TAG-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_voter_data_field_tag_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["VOTER-CREDENTIAL-TAG-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$voter_data_tag_accepts_manifest"; then
    echo -e "${RED}missing voter-data-field-tag accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$voter_data_tag_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter-data-field-tag accepts theorem fixture generation${NC}"

voter_current_src="test/contracts/blaster_voter_current_fields_theorem_test.cabol"
voter_current_uplc="$TMPDIR/blaster_voter_current_fields_theorem_test.uplc"
voter_current_project="$TMPDIR/blaster-voter-current-fields"
voter_current_spec="$voter_current_project/CabolBlaster/Spec.lean"
voter_current_theorems="$voter_current_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$voter_current_src" -o "$voter_current_uplc" --blaster "$voter_current_project" >/dev/null

for path in \
  "$voter_current_project/lakefile.lean" \
  "$voter_current_project/lean-toolchain" \
  "$voter_current_project/CabolBlaster.lean" \
  "$voter_current_project/artifacts/blaster_voter_current_fields_theorem_test.uplc" \
  "$voter_current_project/artifacts/blaster_voter_current_fields_theorem_test.flat" \
  "$voter_current_project/artifacts/blaster_voter_current_fields_theorem_test.single-cbor.hex" \
  "$voter_current_spec" \
  "$voter_current_theorems" \
  "$voter_current_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter-current-fields artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolData_vote_voter (ctx : ScriptContext) : Data :=' \
  '| .VotingScript voter => IsData.toData voter' \
  'def cabolCurrentVoterIs (expected : Data) (ctx : ScriptContext) : Prop :=' \
  'def cabolScriptHash_expected_drep_script_hash_of_vote_voter (ctx : ScriptContext) : ScriptHash :=' \
  'match cabolCurrentVoterBytesPathField [0] ctx with' \
  'def cabolData_expected_voter_credential_of_vote_voter (ctx : ScriptContext) : Data :=' \
  'match cabolCurrentVoterPathField [1] ctx with'
do
  if ! grep -qF -- "$expected" "$voter_current_spec"; then
    echo -e "${RED}missing voter-current-fields Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_current_spec" >&2
    exit 1
  fi
done

for forbidden in \
  'opaque cabolScriptHash_expected_drep_script_hash_of_vote_voter' \
  'opaque cabolData_expected_voter_credential_of_vote_voter'
do
  if grep -qF -- "$forbidden" "$voter_current_spec"; then
    echo -e "${RED}unexpected voter-current-fields Spec.lean text:${NC} $forbidden" >&2
    sed 's/^/  /' "$voter_current_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem vote_success_uses_current_voter_fields' \
  'cabolCurrentVoterIs (cabolData_vote_voter ctx) ctx' \
  'cabolCurrentVoterDRepScriptHashIs ((cabolScriptHash_expected_drep_script_hash_of_vote_voter ctx)) ctx' \
  'cabolCurrentVoterDataFieldEquals 0 (cabolData_expected_voter_credential_of_vote_voter ctx) ctx'
do
  if ! grep -qF -- "$expected" "$voter_current_theorems"; then
    echo -e "${RED}missing voter-current-fields Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$voter_current_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter-current-fields theorem fixture generation${NC}"

voter_current_accepts_src="test/contracts/blaster_voter_current_voter_accepts_theorem_test.cabol"
voter_current_accepts_project="$TMPDIR/blaster-voter-current-voter-accepts"

compile_whole_current_accepts_fixture \
  "voter-current-voter accepts" \
  "$voter_current_accepts_src" \
  "$voter_current_accepts_project" \
  "blaster_voter_current_voter_accepts_theorem_test" \
  "BLASTER-VOTER-CURRENT-VOTER-ACCEPTS-THEOREM-TEST" \
  "theorem vote_success_uses_current_voter" \
  "def cabolData_vote_voter (ctx : ScriptContext) : Data :=" \
  "| .VotingScript voter => IsData.toData voter" \
  "def cabolCurrentVoterIs (expected : Data) (ctx : ScriptContext) : Prop :=" \
  "cabolCurrentVoterIs (cabolData_vote_voter ctx) ctx" \
  "SCRIPT ACCEPTS THEN CURRENT-VOTER IS VOTE-VOTER" \
  "opaque cabolData_vote_voter"

committee_script_accepts_src="test/contracts/blaster_voter_committee_script_hash_accepts_theorem_test.cabol"
committee_script_accepts_uplc="$TMPDIR/blaster_voter_committee_script_hash_accepts_theorem_test.uplc"
committee_script_accepts_project="$TMPDIR/blaster-voter-committee-script-hash-accepts"
committee_script_accepts_spec="$committee_script_accepts_project/CabolBlaster/Spec.lean"
committee_script_accepts_theorems="$committee_script_accepts_project/CabolBlaster/Theorems.lean"
committee_script_accepts_manifest="$committee_script_accepts_project/manifest.json"

"$CABOL" compile "$committee_script_accepts_src" -o "$committee_script_accepts_uplc" --blaster "$committee_script_accepts_project" >/dev/null

for path in \
  "$committee_script_accepts_project/lakefile.lean" \
  "$committee_script_accepts_project/lean-toolchain" \
  "$committee_script_accepts_project/CabolBlaster.lean" \
  "$committee_script_accepts_project/artifacts/blaster_voter_committee_script_hash_accepts_theorem_test.uplc" \
  "$committee_script_accepts_project/artifacts/blaster_voter_committee_script_hash_accepts_theorem_test.flat" \
  "$committee_script_accepts_project/artifacts/blaster_voter_committee_script_hash_accepts_theorem_test.single-cbor.hex" \
  "$committee_script_accepts_spec" \
  "$committee_script_accepts_theorems" \
  "$committee_script_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter committee script-hash accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_expected_committee_script_hash_of_vote_redeemer' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolCurrentVoterCommitteeScriptHashIs' \
  '| .VotingScript (.CommitteeVoter (.ScriptCredential sh)) => sh = expected'
do
  if ! grep -qF -- "$expected" "$committee_script_accepts_spec"; then
    echo -e "${RED}missing voter committee script-hash accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$committee_script_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem committee_script_hash_implies_accepts' \
  'cabolCurrentVoterCommitteeScriptHashIs ((cabolScriptHash_expected_committee_script_hash_of_vote_redeemer ctx)) ctx' \
  'isSuccessful (applied_blaster_voter_committee_script_hash_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$committee_script_accepts_theorems"; then
    echo -e "${RED}missing voter committee script-hash accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$committee_script_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-VOTER-COMMITTEE-SCRIPT-HASH-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_voter_committee_script_hash_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["COMMITTEE-SCRIPT-HASH-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$committee_script_accepts_manifest"; then
    echo -e "${RED}missing voter committee script-hash accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$committee_script_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter committee script-hash accepts theorem fixture generation${NC}"

committee_key_accepts_src="test/contracts/blaster_voter_committee_key_hash_accepts_theorem_test.cabol"
committee_key_accepts_uplc="$TMPDIR/blaster_voter_committee_key_hash_accepts_theorem_test.uplc"
committee_key_accepts_project="$TMPDIR/blaster-voter-committee-key-hash-accepts"
committee_key_accepts_spec="$committee_key_accepts_project/CabolBlaster/Spec.lean"
committee_key_accepts_theorems="$committee_key_accepts_project/CabolBlaster/Theorems.lean"
committee_key_accepts_manifest="$committee_key_accepts_project/manifest.json"

"$CABOL" compile "$committee_key_accepts_src" -o "$committee_key_accepts_uplc" --blaster "$committee_key_accepts_project" >/dev/null

for path in \
  "$committee_key_accepts_project/lakefile.lean" \
  "$committee_key_accepts_project/lean-toolchain" \
  "$committee_key_accepts_project/CabolBlaster.lean" \
  "$committee_key_accepts_project/artifacts/blaster_voter_committee_key_hash_accepts_theorem_test.uplc" \
  "$committee_key_accepts_project/artifacts/blaster_voter_committee_key_hash_accepts_theorem_test.flat" \
  "$committee_key_accepts_project/artifacts/blaster_voter_committee_key_hash_accepts_theorem_test.single-cbor.hex" \
  "$committee_key_accepts_spec" \
  "$committee_key_accepts_theorems" \
  "$committee_key_accepts_manifest"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter committee key-hash accepts artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolPubKeyHash_expected_committee_key_hash_of_vote_redeemer' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolCurrentVoterCommitteeKeyHashIs' \
  '| .VotingScript (.CommitteeVoter (.PubKeyCredential pkh)) => pkh = expected'
do
  if ! grep -qF -- "$expected" "$committee_key_accepts_spec"; then
    echo -e "${RED}missing voter committee key-hash accepts Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$committee_key_accepts_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem committee_key_hash_implies_accepts' \
  'cabolCurrentVoterCommitteeKeyHashIs (cabolPubKeyHash_expected_committee_key_hash_of_vote_redeemer ctx) ctx' \
  'isSuccessful (applied_blaster_voter_committee_key_hash_accepts_theorem_test.prop ctx)'
do
  if ! grep -qF -- "$expected" "$committee_key_accepts_theorems"; then
    echo -e "${RED}missing voter committee key-hash accepts Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$committee_key_accepts_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-VOTER-COMMITTEE-KEY-HASH-ACCEPTS-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_voter_committee_key_hash_accepts_theorem_test.single-cbor.hex"' \
  '"theorems": ["COMMITTEE-KEY-HASH-IMPLIES-ACCEPTS"]'
do
  if ! grep -qF -- "$expected" "$committee_key_accepts_manifest"; then
    echo -e "${RED}missing voter committee key-hash accepts manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$committee_key_accepts_manifest" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter committee key-hash accepts theorem fixture generation${NC}"

committee_src="test/contracts/blaster_voter_committee_theorem_test.cabol"
committee_uplc="$TMPDIR/blaster_voter_committee_theorem_test.uplc"
committee_project="$TMPDIR/blaster-voter-committee"
committee_spec="$committee_project/CabolBlaster/Spec.lean"
committee_theorems="$committee_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$committee_src" -o "$committee_uplc" --blaster "$committee_project" >/dev/null

for path in \
  "$committee_project/lakefile.lean" \
  "$committee_project/lean-toolchain" \
  "$committee_project/CabolBlaster.lean" \
  "$committee_project/artifacts/blaster_voter_committee_theorem_test.uplc" \
  "$committee_project/artifacts/blaster_voter_committee_theorem_test.flat" \
  "$committee_project/artifacts/blaster_voter_committee_theorem_test.single-cbor.hex" \
  "$committee_spec" \
  "$committee_theorems" \
  "$committee_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter committee artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolScriptHash_expected_committee_script_hash_of_vote_redeemer' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolCurrentVoterCommitteeScriptHashIs' \
  '| .VotingScript (.CommitteeVoter (.ScriptCredential sh)) => sh = expected'
do
  if ! grep -qF -- "$expected" "$committee_spec"; then
    echo -e "${RED}missing voter committee Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$committee_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem vote_success_uses_expected_committee_script' \
  'cabolCurrentVoterCommitteeScriptHashIs ((cabolScriptHash_expected_committee_script_hash_of_vote_redeemer ctx)) ctx'
do
  if ! grep -qF -- "$expected" "$committee_theorems"; then
    echo -e "${RED}missing voter committee Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$committee_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter committee theorem fixture generation${NC}"

committee_external_script_src="test/contracts/blaster_voter_committee_external_script_hash_theorem_test.cabol"
committee_external_script_uplc="$TMPDIR/blaster_voter_committee_external_script_hash_theorem_test.uplc"
committee_external_script_project="$TMPDIR/blaster-voter-committee-external-script-hash"
committee_external_script_spec="$committee_external_script_project/CabolBlaster/Spec.lean"
committee_external_script_theorems="$committee_external_script_project/CabolBlaster/Theorems.lean"
committee_external_script_manifest="$committee_external_script_project/manifest.json"
committee_external_script_readme="$committee_external_script_project/README.md"

"$CABOL" compile "$committee_external_script_src" -o "$committee_external_script_uplc" --blaster "$committee_external_script_project" >/dev/null

for path in \
  "$committee_external_script_project/lakefile.lean" \
  "$committee_external_script_project/lean-toolchain" \
  "$committee_external_script_project/CabolBlaster.lean" \
  "$committee_external_script_project/artifacts/blaster_voter_committee_external_script_hash_theorem_test.uplc" \
  "$committee_external_script_project/artifacts/blaster_voter_committee_external_script_hash_theorem_test.flat" \
  "$committee_external_script_project/artifacts/blaster_voter_committee_external_script_hash_theorem_test.single-cbor.hex" \
  "$committee_external_script_spec" \
  "$committee_external_script_theorems" \
  "$committee_external_script_manifest" \
  "$committee_external_script_readme"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter committee external-script-hash artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'opaque cabolScriptHash_committee_script : ScriptContext -> ScriptHash' \
  'def cabolCurrentVoterCommitteeScriptHashIs' \
  '| .VotingScript (.CommitteeVoter (.ScriptCredential sh)) => sh = expected'
do
  if ! grep -qF -- "$expected" "$committee_external_script_spec"; then
    echo -e "${RED}missing voter committee external-script-hash Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$committee_external_script_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem vote_success_uses_external_committee_script' \
  'cabolCurrentVoterCommitteeScriptHashIs ((cabolScriptHash_committee_script ctx)) ctx'
do
  if ! grep -qF -- "$expected" "$committee_external_script_theorems"; then
    echo -e "${RED}missing voter committee external-script-hash Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$committee_external_script_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-VOTER-COMMITTEE-EXTERNAL-SCRIPT-HASH-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_voter_committee_external_script_hash_theorem_test.single-cbor.hex"' \
  '"theorems": ["VOTE-SUCCESS-USES-EXTERNAL-COMMITTEE-SCRIPT"]' \
  '"name": "COMMITTEE-SCRIPT"' \
  '"usage": "SCRIPT-HASH"' \
  '"leanName": "cabolScriptHash_committee_script"' \
  '"leanType": "ScriptHash"'
do
  if ! grep -qF -- "$expected" "$committee_external_script_manifest"; then
    echo -e "${RED}missing voter committee external-script-hash manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$committee_external_script_manifest" >&2
    exit 1
  fi
done

for expected in \
  'Source: `test/contracts/blaster_voter_committee_external_script_hash_theorem_test.cabol`' \
  '## Theorem Parameters' \
  '- `VOTE-SUCCESS-USES-EXTERNAL-COMMITTEE-SCRIPT` parameter `COMMITTEE-SCRIPT` (`USAGE SCRIPT-HASH`, Lean `cabolScriptHash_committee_script : ScriptHash`)'
do
  if ! grep -qF -- "$expected" "$committee_external_script_readme"; then
    echo -e "${RED}missing voter committee external-script-hash README text:${NC} $expected" >&2
    sed 's/^/  /' "$committee_external_script_readme" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter committee external-script-hash theorem fixture generation${NC}"

committee_key_src="test/contracts/blaster_voter_committee_key_hash_theorem_test.cabol"
committee_key_uplc="$TMPDIR/blaster_voter_committee_key_hash_theorem_test.uplc"
committee_key_project="$TMPDIR/blaster-voter-committee-key-hash"
committee_key_spec="$committee_key_project/CabolBlaster/Spec.lean"
committee_key_theorems="$committee_key_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$committee_key_src" -o "$committee_key_uplc" --blaster "$committee_key_project" >/dev/null

for path in \
  "$committee_key_project/lakefile.lean" \
  "$committee_key_project/lean-toolchain" \
  "$committee_key_project/CabolBlaster.lean" \
  "$committee_key_project/artifacts/blaster_voter_committee_key_hash_theorem_test.uplc" \
  "$committee_key_project/artifacts/blaster_voter_committee_key_hash_theorem_test.flat" \
  "$committee_key_project/artifacts/blaster_voter_committee_key_hash_theorem_test.single-cbor.hex" \
  "$committee_key_spec" \
  "$committee_key_theorems" \
  "$committee_key_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter committee key-hash artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolPubKeyHash_expected_committee_key_hash_of_vote_redeemer' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolCurrentVoterCommitteeKeyHashIs' \
  '| .VotingScript (.CommitteeVoter (.PubKeyCredential pkh)) => pkh = expected'
do
  if ! grep -qF -- "$expected" "$committee_key_spec"; then
    echo -e "${RED}missing voter committee key-hash Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$committee_key_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem vote_success_uses_expected_committee_key' \
  'cabolCurrentVoterCommitteeKeyHashIs (cabolPubKeyHash_expected_committee_key_hash_of_vote_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$committee_key_theorems"; then
    echo -e "${RED}missing voter committee key-hash Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$committee_key_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter committee key-hash theorem fixture generation${NC}"

committee_external_key_src="test/contracts/blaster_voter_committee_external_key_hash_theorem_test.cabol"
committee_external_key_uplc="$TMPDIR/blaster_voter_committee_external_key_hash_theorem_test.uplc"
committee_external_key_project="$TMPDIR/blaster-voter-committee-external-key-hash"
committee_external_key_spec="$committee_external_key_project/CabolBlaster/Spec.lean"
committee_external_key_theorems="$committee_external_key_project/CabolBlaster/Theorems.lean"
committee_external_key_manifest="$committee_external_key_project/manifest.json"
committee_external_key_readme="$committee_external_key_project/README.md"

"$CABOL" compile "$committee_external_key_src" -o "$committee_external_key_uplc" --blaster "$committee_external_key_project" >/dev/null

for path in \
  "$committee_external_key_project/lakefile.lean" \
  "$committee_external_key_project/lean-toolchain" \
  "$committee_external_key_project/CabolBlaster.lean" \
  "$committee_external_key_project/artifacts/blaster_voter_committee_external_key_hash_theorem_test.uplc" \
  "$committee_external_key_project/artifacts/blaster_voter_committee_external_key_hash_theorem_test.flat" \
  "$committee_external_key_project/artifacts/blaster_voter_committee_external_key_hash_theorem_test.single-cbor.hex" \
  "$committee_external_key_spec" \
  "$committee_external_key_theorems" \
  "$committee_external_key_manifest" \
  "$committee_external_key_readme"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter committee external-key-hash artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'opaque cabolPubKeyHash_committee_pkh : ScriptContext -> PubKeyHash' \
  'def cabolCurrentVoterCommitteeKeyHashIs' \
  '| .VotingScript (.CommitteeVoter (.PubKeyCredential pkh)) => pkh = expected'
do
  if ! grep -qF -- "$expected" "$committee_external_key_spec"; then
    echo -e "${RED}missing voter committee external-key-hash Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$committee_external_key_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem vote_success_uses_external_committee_key' \
  'cabolCurrentVoterCommitteeKeyHashIs (cabolPubKeyHash_committee_pkh ctx) ctx'
do
  if ! grep -qF -- "$expected" "$committee_external_key_theorems"; then
    echo -e "${RED}missing voter committee external-key-hash Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$committee_external_key_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-VOTER-COMMITTEE-EXTERNAL-KEY-HASH-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_voter_committee_external_key_hash_theorem_test.single-cbor.hex"' \
  '"theorems": ["VOTE-SUCCESS-USES-EXTERNAL-COMMITTEE-KEY"]' \
  '"name": "COMMITTEE-PKH"' \
  '"usage": "PUBKEY-HASH"' \
  '"leanName": "cabolPubKeyHash_committee_pkh"' \
  '"leanType": "PubKeyHash"'
do
  if ! grep -qF -- "$expected" "$committee_external_key_manifest"; then
    echo -e "${RED}missing voter committee external-key-hash manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$committee_external_key_manifest" >&2
    exit 1
  fi
done

for expected in \
  'Source: `test/contracts/blaster_voter_committee_external_key_hash_theorem_test.cabol`' \
  '## Theorem Parameters' \
  '- `VOTE-SUCCESS-USES-EXTERNAL-COMMITTEE-KEY` parameter `COMMITTEE-PKH` (`USAGE PUBKEY-HASH`, Lean `cabolPubKeyHash_committee_pkh : PubKeyHash`)'
do
  if ! grep -qF -- "$expected" "$committee_external_key_readme"; then
    echo -e "${RED}missing voter committee external-key-hash README text:${NC} $expected" >&2
    sed 's/^/  /' "$committee_external_key_readme" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter committee external-key-hash theorem fixture generation${NC}"

stake_pool_src="test/contracts/blaster_voter_stake_pool_theorem_test.cabol"
stake_pool_uplc="$TMPDIR/blaster_voter_stake_pool_theorem_test.uplc"
stake_pool_project="$TMPDIR/blaster-voter-stake-pool"
stake_pool_spec="$stake_pool_project/CabolBlaster/Spec.lean"
stake_pool_theorems="$stake_pool_project/CabolBlaster/Theorems.lean"

"$CABOL" compile "$stake_pool_src" -o "$stake_pool_uplc" --blaster "$stake_pool_project" >/dev/null

for path in \
  "$stake_pool_project/lakefile.lean" \
  "$stake_pool_project/lean-toolchain" \
  "$stake_pool_project/CabolBlaster.lean" \
  "$stake_pool_project/artifacts/blaster_voter_stake_pool_theorem_test.uplc" \
  "$stake_pool_project/artifacts/blaster_voter_stake_pool_theorem_test.flat" \
  "$stake_pool_project/artifacts/blaster_voter_stake_pool_theorem_test.single-cbor.hex" \
  "$stake_pool_spec" \
  "$stake_pool_theorems" \
  "$stake_pool_project/manifest.json"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter stake-pool artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'def cabolPubKeyHash_expected_stake_pool_key_hash_of_vote_redeemer' \
  'match cabolRedeemerBytesPathField [0] ctx with' \
  'def cabolCurrentVoterStakePoolKeyHashIs' \
  '| .VotingScript (.StakePoolVoter pkh) => pkh = expected'
do
  if ! grep -qF -- "$expected" "$stake_pool_spec"; then
    echo -e "${RED}missing voter stake-pool Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_pool_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem vote_success_uses_expected_stake_pool' \
  'cabolCurrentVoterStakePoolKeyHashIs (cabolPubKeyHash_expected_stake_pool_key_hash_of_vote_redeemer ctx) ctx'
do
  if ! grep -qF -- "$expected" "$stake_pool_theorems"; then
    echo -e "${RED}missing voter stake-pool Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_pool_theorems" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter stake-pool theorem fixture generation${NC}"

stake_pool_external_key_src="test/contracts/blaster_voter_stake_pool_external_key_hash_theorem_test.cabol"
stake_pool_external_key_uplc="$TMPDIR/blaster_voter_stake_pool_external_key_hash_theorem_test.uplc"
stake_pool_external_key_project="$TMPDIR/blaster-voter-stake-pool-external-key-hash"
stake_pool_external_key_spec="$stake_pool_external_key_project/CabolBlaster/Spec.lean"
stake_pool_external_key_theorems="$stake_pool_external_key_project/CabolBlaster/Theorems.lean"
stake_pool_external_key_manifest="$stake_pool_external_key_project/manifest.json"
stake_pool_external_key_readme="$stake_pool_external_key_project/README.md"

"$CABOL" compile "$stake_pool_external_key_src" -o "$stake_pool_external_key_uplc" --blaster "$stake_pool_external_key_project" >/dev/null

for path in \
  "$stake_pool_external_key_project/lakefile.lean" \
  "$stake_pool_external_key_project/lean-toolchain" \
  "$stake_pool_external_key_project/CabolBlaster.lean" \
  "$stake_pool_external_key_project/artifacts/blaster_voter_stake_pool_external_key_hash_theorem_test.uplc" \
  "$stake_pool_external_key_project/artifacts/blaster_voter_stake_pool_external_key_hash_theorem_test.flat" \
  "$stake_pool_external_key_project/artifacts/blaster_voter_stake_pool_external_key_hash_theorem_test.single-cbor.hex" \
  "$stake_pool_external_key_spec" \
  "$stake_pool_external_key_theorems" \
  "$stake_pool_external_key_manifest" \
  "$stake_pool_external_key_readme"
do
  if [ ! -s "$path" ]; then
    echo -e "${RED}missing or empty Blaster voter stake-pool external-key-hash artifact:${NC} $path" >&2
    exit 1
  fi
done

for expected in \
  'opaque cabolPubKeyHash_stake_pool_pkh : ScriptContext -> PubKeyHash' \
  'def cabolCurrentVoterStakePoolKeyHashIs' \
  '| .VotingScript (.StakePoolVoter pkh) => pkh = expected'
do
  if ! grep -qF -- "$expected" "$stake_pool_external_key_spec"; then
    echo -e "${RED}missing voter stake-pool external-key-hash Spec.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_pool_external_key_spec" >&2
    exit 1
  fi
done

for expected in \
  'theorem vote_success_uses_external_stake_pool' \
  'cabolCurrentVoterStakePoolKeyHashIs (cabolPubKeyHash_stake_pool_pkh ctx) ctx'
do
  if ! grep -qF -- "$expected" "$stake_pool_external_key_theorems"; then
    echo -e "${RED}missing voter stake-pool external-key-hash Theorems.lean text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_pool_external_key_theorems" >&2
    exit 1
  fi
done

for expected in \
  '"contract": "BLASTER-VOTER-STAKE-POOL-EXTERNAL-KEY-HASH-THEOREM-TEST"' \
  '"singleCborHex": "artifacts/blaster_voter_stake_pool_external_key_hash_theorem_test.single-cbor.hex"' \
  '"theorems": ["VOTE-SUCCESS-USES-EXTERNAL-STAKE-POOL"]' \
  '"name": "STAKE-POOL-PKH"' \
  '"usage": "PUBKEY-HASH"' \
  '"leanName": "cabolPubKeyHash_stake_pool_pkh"' \
  '"leanType": "PubKeyHash"'
do
  if ! grep -qF -- "$expected" "$stake_pool_external_key_manifest"; then
    echo -e "${RED}missing voter stake-pool external-key-hash manifest field:${NC} $expected" >&2
    sed 's/^/  /' "$stake_pool_external_key_manifest" >&2
    exit 1
  fi
done

for expected in \
  'Source: `test/contracts/blaster_voter_stake_pool_external_key_hash_theorem_test.cabol`' \
  '## Theorem Parameters' \
  '- `VOTE-SUCCESS-USES-EXTERNAL-STAKE-POOL` parameter `STAKE-POOL-PKH` (`USAGE PUBKEY-HASH`, Lean `cabolPubKeyHash_stake_pool_pkh : PubKeyHash`)'
do
  if ! grep -qF -- "$expected" "$stake_pool_external_key_readme"; then
    echo -e "${RED}missing voter stake-pool external-key-hash README text:${NC} $expected" >&2
    sed 's/^/  /' "$stake_pool_external_key_readme" >&2
    exit 1
  fi
done

echo -e "${GREEN}✓ CABOL Blaster voter stake-pool external-key-hash theorem fixture generation${NC}"

validate_all_manifest_json

if [ "$LAKE_AVAILABLE" -eq 0 ]; then
  echo -e "${YELLOW}⚠ lake not found; skipped Blaster theorem proof build${NC}"
  exit 0
fi

if [ ! -x "$BLASTER_MANIFEST_RUNNER" ]; then
  echo -e "${RED}Blaster manifest runner not executable:${NC} $BLASTER_MANIFEST_RUNNER" >&2
  exit 1
fi

run_lake_project_targets "$project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake rich predicate spec/obligations build${NC}"

run_lake_project_targets "$accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake accepts-from-predicates spec/obligations build${NC}"

run_lake_project_targets "$range_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake range-accepts spec/obligations build${NC}"

run_lake_project_targets "$external_parameters_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake external-parameters spec/obligations build${NC}"

run_lake_project_targets "$stake_external_script_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake stake external-script-hash spec/obligations build${NC}"

run_lake_project_targets "$stake_external_key_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake stake external-key-hash spec/obligations build${NC}"

run_lake_project_targets "$voter_drep_external_script_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake voter DRep external-script-hash spec/obligations build${NC}"

run_lake_project_targets "$voter_drep_external_key_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake voter DRep external-key-hash spec/obligations build${NC}"

run_lake_project_targets "$committee_external_script_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake voter committee external-script-hash spec/obligations build${NC}"

run_lake_project_targets "$committee_external_key_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake voter committee external-key-hash spec/obligations build${NC}"

run_lake_project_targets "$stake_pool_external_key_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake voter stake-pool external-key-hash spec/obligations build${NC}"

run_lake_project_targets "$deadline_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake deadline-accepts spec/obligations build${NC}"

run_lake_project_targets "$threshold_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake threshold-signatures spec/obligations build${NC}"

run_lake_project_targets "$threshold_predicate_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake threshold-signatures-predicate-accepts spec/obligations build${NC}"

run_lake_project_targets "$transaction_fee_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake transaction-fee spec/obligations build${NC}"

run_lake_project_targets "$transaction_fee_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake transaction-fee accepts spec/obligations build${NC}"

run_lake_project_targets "$transaction_fee_compare_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake transaction-fee compare-accepts spec/obligations build${NC}"

run_lake_project_targets "$transaction_fee_upper_bound_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake transaction-fee upper-bound-accepts spec/obligations build${NC}"

run_lake_project_targets "$ctf_sell_nft_project" \
  CabolBlaster.Prepared \
  CabolBlaster.Obligations \
  CabolBlaster.Theorems \
  CabolBlaster.Diagnostics

echo -e "${GREEN}✓ Blaster Lake CTF sell-nft proof build${NC}"

run_lake_project_targets "$ctf_vesting_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake CTF vesting spec/obligations build${NC}"

run_lake_project_targets "$ctf_treasury_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake CTF multisig-treasury spec/obligations build${NC}"

run_lake_project_targets "$ctf_tipjar_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake CTF tipjar spec/obligations build${NC}"

run_lake_project_targets "$ctf_purchase_offer_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake CTF purchase-offer spec/obligations build${NC}"

run_lake_project_targets "$ctf_tipjar_v2_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake CTF tipjar-v2 spec/obligations build${NC}"

run_lake_project_targets "$ctf_multisig_v2_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake CTF multisig-v2 spec/obligations build${NC}"

run_lake_project_targets "$ctf_lending_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake CTF lending spec/obligations build${NC}"

run_lake_project_targets "$ctf_multisig_v3_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake CTF multisig-v3 spec/obligations build${NC}"

run_lake_project_targets "$ctf_king_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake CTF king spec/obligations build${NC}"

run_lake_project_targets "$bank_core_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake bank core spec/obligations build${NC}"

run_lake_project_targets "$bank_deposit_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake bank deposit spec/obligations build${NC}"

run_lake_project_targets "$bank_mutual_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake bank mutual-exclusion spec/obligations build${NC}"

run_lake_project_targets "$bank_increase_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake bank increase-balance spec/obligations build${NC}"

run_lake_project_targets "$bank_lifecycle_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake bank lifecycle spec/obligations build${NC}"

run_lake_project_targets "$bank_misconfig_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake bank misconfiguration spec/obligations build${NC}"

run_lake_project_targets "$bank_free_mint_project" \
  CabolBlaster.Prepared \
  CabolBlaster.Obligations \
  CabolBlaster.Theorems \
  CabolBlaster.Diagnostics

echo -e "${GREEN}✓ Blaster Lake bank free-mint proof build${NC}"

run_lake_project_targets "$bank_token_escape_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake bank token-escape spec/obligations build${NC}"

run_lake_project_targets "$bank_self_collision_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake bank self-collision spec/obligations build${NC}"

run_lake_project_targets "$bank_twin_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake bank twin-bank spec/obligations build${NC}"

run_lake_project_targets "$bank_transfer_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake bank transfer spec/obligations build${NC}"

run_lake_project_targets "$bank_cheques_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake bank cheques spec/obligations build${NC}"

run_lake_project_targets "$bank_replay_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake bank replay spec/obligations build${NC}"

run_lake_project_targets "$bank_cheque_id_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake bank cheque-id spec/obligations build${NC}"

run_lake_project_targets "$redeemer_tag_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake current-redeemer-tag spec/obligations build${NC}"

run_lake_project_targets "$redeemer_data_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake current-redeemer-data-field spec/obligations build${NC}"

run_lake_project_targets "$mint_asset_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake mint-asset spec/obligations build${NC}"

run_lake_project_targets "$mint_policy_asset_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake mint-policy-asset spec/obligations build${NC}"

run_lake_project_targets "$mint_selected_policy_asset_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake mint selected-policy-asset spec/obligations build${NC}"

run_lake_project_targets "$mint_selected_policy_asset_predicate_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake mint selected-policy-asset predicate-accepts spec/obligations build${NC}"

run_lake_project_targets "$mint_current_policy_predicate_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake mint current-policy predicate-accepts spec/obligations build${NC}"

run_lake_project_targets "$input_utxo_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake input-utxo spec/obligations build${NC}"

run_lake_project_targets "$inputs_script_datum_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake inputs-at-script datum-field spec/obligations build${NC}"

run_lake_project_targets "$reference_input_utxo_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake reference-input-utxo spec/obligations build${NC}"

run_lake_project_targets "$reference_inputs_script_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake reference-inputs-at-script spec/obligations build${NC}"

run_lake_project_targets "$selected_reference_compare_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake selected-reference compare-filter spec/obligations build${NC}"

run_lake_project_targets "$selected_reference_compare_predicate_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake selected-reference compare-filter predicate-accepts spec/obligations build${NC}"

run_lake_project_targets "$selected_reference_literal_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake selected-reference literal-filter spec/obligations build${NC}"

run_lake_project_targets "$selected_reference_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake selected-reference function-filter spec/obligations build${NC}"

run_lake_project_targets "$spending_utxo_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake spending-utxo spec/obligations build${NC}"

run_lake_project_targets "$spending_utxo_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake spending-utxo accepts spec/obligations build${NC}"

run_lake_project_targets "$outputs_script_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake outputs-at-script spec/obligations build${NC}"

run_lake_project_targets "$output_count_accepts_project" \
  CabolBlaster.Prepared \
  CabolBlaster.Obligations \
  CabolBlaster.Theorems \
  CabolBlaster.Diagnostics

echo -e "${GREEN}✓ Blaster Lake output-count-accepts proof build${NC}"

run_lake_project_targets "$script_hash_count_predicate_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake script-hash-count-predicate-accepts spec/obligations build${NC}"

run_lake_project_targets "$outputs_datum_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake outputs-at-script datum-field spec/obligations build${NC}"

run_lake_project_targets "$script_hash_datum_field_predicate_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake script-hash-datum-field-predicate-accepts spec/obligations build${NC}"

run_lake_project_targets "$script_hash_datum_field_compare_predicate_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake script-hash-datum-field-compare-predicate-accepts spec/obligations build${NC}"

run_lake_project_targets "$outputs_datum_from_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake outputs-at-script datum-from spec/obligations build${NC}"

run_lake_project_targets "$script_hash_datum_from_predicate_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake script-hash-datum-from-predicate-accepts spec/obligations build${NC}"

run_lake_project_targets "$inputs_datum_from_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake inputs-at-script datum-from spec/obligations build${NC}"

run_lake_project_targets "$outputs_datum_tag_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake outputs-at-script datum-field-tag spec/obligations build${NC}"

run_lake_project_targets "$outputs_datum_hash_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake outputs-at-script datum-hash spec/obligations build${NC}"

run_lake_project_targets "$script_hash_datum_hash_predicate_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake script-hash-datum-hash-predicate-accepts spec/obligations build${NC}"

run_lake_project_targets "$function_datum_hash_project" \
  CabolBlaster.Prepared \
  CabolBlaster.Obligations \
  CabolBlaster.Theorems \
  CabolBlaster.Diagnostics

echo -e "${GREEN}✓ Blaster Lake function-datum-hash proof build${NC}"

run_lake_project_targets "$function_token_name_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake function-token-name spec/obligations build${NC}"

run_lake_project_targets "$function_pubkey_hash_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake function-pubkey-hash spec/obligations build${NC}"

run_lake_project_targets "$function_integer_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake function-integer spec/obligations build${NC}"

run_lake_project_targets "$value_of_mint_asset_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake value-of-mint-asset-function spec/obligations build${NC}"

run_lake_project_targets "$value_of_output_asset_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake value-of-output-asset-function spec/obligations build${NC}"

run_lake_project_targets "$value_spent_of_asset_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake value-spent-of-asset-function spec/obligations build${NC}"

run_lake_project_targets "$value_spent_of_asset_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake value-spent-of-asset accepts spec/obligations build${NC}"

run_lake_project_targets "$value_paid_to_pubkey_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake value-paid-to-pubkey-function spec/obligations build${NC}"

run_lake_project_targets "$value_paid_to_pubkey_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake value-paid-to-pubkey accepts spec/obligations build${NC}"

run_lake_project_targets "$value_function_nested_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake value-function-nested-operands spec/obligations build${NC}"

run_lake_project_targets "$sum_value_at_script_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake sum-value-at-script-function spec/obligations build${NC}"

run_lake_project_targets "$address_value_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake address-value-function spec/obligations build${NC}"

run_lake_project_targets "$count_tx_at_script_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake count-tx-at-script-function spec/obligations build${NC}"

run_lake_project_targets "$length_bytestring_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake length-bytestring-function spec/obligations build${NC}"

run_lake_project_targets "$index_bytestring_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake index-bytestring-function spec/obligations build${NC}"

run_lake_project_targets "$bytestring_to_integer_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake bytestring-to-integer-function spec/obligations build${NC}"

run_lake_project_targets "$integer_arithmetic_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake integer-arithmetic-function spec/obligations build${NC}"

run_lake_project_targets "$data_wrapper_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake data-wrapper-function spec/obligations build${NC}"

run_lake_project_targets "$list_data_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake list-data-function spec/obligations build${NC}"

run_lake_project_targets "$constr_data_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake constr-data-function spec/obligations build${NC}"

run_lake_project_targets "$list_accessor_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake list-accessor-function spec/obligations build${NC}"

run_lake_project_targets "$integer_to_bytestring_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake integer-to-bytestring-function spec/obligations build${NC}"

run_lake_project_targets "$construct_bytes_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake construct-bytes-function spec/obligations build${NC}"

run_lake_project_targets "$slice_bytestring_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake slice-bytestring-function spec/obligations build${NC}"

run_lake_project_targets "$bitwise_bytestring_function_project" \
  CabolBlaster.Prepared \
  CabolBlaster.Obligations \
  CabolBlaster.Theorems \
  CabolBlaster.Diagnostics

echo -e "${GREEN}✓ Blaster Lake bitwise-bytestring-function proof build${NC}"

run_lake_project_targets "$bool_function_predicate_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake bool-function-predicate spec/obligations build${NC}"

run_lake_project_targets "$bytestring_bool_function_predicate_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake bytestring-bool-function-predicate spec/obligations build${NC}"

run_lake_project_targets "$integer_bool_function_predicate_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake integer-bool-function-predicate spec/obligations build${NC}"

run_lake_project_targets "$signature_bool_function_predicate_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake signature-bool-function-predicate spec/obligations build${NC}"

run_lake_project_targets "$data_field_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake data-field-function spec/obligations build${NC}"

run_lake_project_targets "$byte_field_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake byte-field-function spec/obligations build${NC}"

run_lake_project_targets "$append_bytestring_function_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake append-bytestring-function spec/obligations build${NC}"

run_lake_project_targets "$outputs_selected_datum_hash_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake outputs-at-script selected-datum-hash spec/obligations build${NC}"

run_lake_project_targets "$inputs_ref_datum_hash_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake inputs/reference-inputs datum-hash spec/obligations build${NC}"

run_lake_project_targets "$outputs_asset_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake outputs-at-script asset spec/obligations build${NC}"

run_lake_project_targets "$script_hash_asset_total_predicate_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake script-hash-asset-total-predicate-accepts spec/obligations build${NC}"

run_lake_project_targets "$utxo_asset_count_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake UTxO asset-count spec/obligations build${NC}"

run_lake_project_targets "$inputs_asset_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake inputs-at-script asset spec/obligations build${NC}"

run_lake_project_targets "$inputs_address_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake inputs-at-address spec/obligations build${NC}"

run_lake_project_targets "$selected_address_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake selected-address spec/obligations build${NC}"

run_lake_project_targets "$reference_inputs_address_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake reference-inputs-at-address spec/obligations build${NC}"

run_lake_project_targets "$address_asset_total_predicate_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake address-asset-total-predicate-accepts spec/obligations build${NC}"

run_lake_project_targets "$address_datum_hash_predicate_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake address-datum-hash-predicate-accepts spec/obligations build${NC}"

run_lake_project_targets "$address_datum_field_predicate_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake address-datum-field-predicate-accepts spec/obligations build${NC}"

run_lake_project_targets "$address_datum_field_compare_predicate_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake address-datum-field-compare-predicate-accepts spec/obligations build${NC}"

run_lake_project_targets "$address_datum_from_predicate_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake address-datum-from-predicate-accepts spec/obligations build${NC}"

run_lake_project_targets "$outputs_address_lovelace_total_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake outputs-at-address lovelace-total spec/obligations build${NC}"

run_lake_project_targets "$script_hash_lovelace_predicate_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake script-hash-lovelace-predicate-accepts spec/obligations build${NC}"

run_lake_project_targets "$datum_field_compare_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake datum-field comparison spec/obligations build${NC}"

run_lake_project_targets "$current_data_field_compare_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake current-data-field comparison spec/obligations build${NC}"

run_lake_project_targets "$redeemer_field_compare_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake redeemer-field comparison accepts spec/obligations build${NC}"

run_lake_project_targets "$redeemer_field_upper_bound_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake redeemer-field upper-bound accepts spec/obligations build${NC}"

run_lake_project_targets "$cert_index_compare_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake cert-index comparison spec/obligations build${NC}"

run_lake_project_targets "$cert_index_compare_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake cert-index-compare accepts spec/obligations build${NC}"

run_lake_project_targets "$proposal_index_compare_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake proposal-index-compare accepts spec/obligations build${NC}"

run_lake_project_targets "$cert_data_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake cert-data-field spec/obligations build${NC}"

run_lake_project_targets "$cert_data_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake cert-data-field accepts spec/obligations build${NC}"

run_lake_project_targets "$cert_data_compare_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake cert-data-field-compare accepts spec/obligations build${NC}"

run_lake_project_targets "$cert_data_tag_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake cert-data-field-tag accepts spec/obligations build${NC}"

run_lake_project_targets "$cert_current_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake cert-current-certificate spec/obligations build${NC}"

run_lake_project_targets "$cert_current_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake cert-current-certificate accepts spec/obligations build${NC}"

run_lake_project_targets "$proposal_action_data_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake proposal-action-data-field spec/obligations build${NC}"

run_lake_project_targets "$proposal_action_data_compare_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake proposal-action-data-field-compare accepts spec/obligations build${NC}"

run_lake_project_targets "$proposal_action_data_tag_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake proposal-action-data-field-tag spec/obligations build${NC}"

run_lake_project_targets "$proposal_data_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake proposal-data-field spec/obligations build${NC}"

run_lake_project_targets "$proposal_data_compare_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake proposal-data-field-compare accepts spec/obligations build${NC}"

run_lake_project_targets "$proposal_data_tag_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake proposal-data-field-tag accepts spec/obligations build${NC}"

run_lake_project_targets "$proposal_current_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake proposal-current-fields spec/obligations build${NC}"

run_lake_project_targets "$proposal_current_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake proposal-current-proposal accepts spec/obligations build${NC}"

run_lake_project_targets "$stake_data_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake stake-credential-data-field spec/obligations build${NC}"

run_lake_project_targets "$stake_data_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake stake-credential-data-field accepts spec/obligations build${NC}"

run_lake_project_targets "$stake_data_compare_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake stake-credential-data-field-compare accepts spec/obligations build${NC}"

run_lake_project_targets "$stake_data_tag_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake stake-credential-data-field-tag accepts spec/obligations build${NC}"

run_lake_project_targets "$stake_current_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake stake-credential-current-fields spec/obligations build${NC}"

run_lake_project_targets "$stake_current_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake stake-credential-current-stake accepts spec/obligations build${NC}"

run_lake_project_targets "$voter_data_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake voter-data-field spec/obligations build${NC}"

run_lake_project_targets "$voter_data_compare_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake voter-data-field-compare accepts spec/obligations build${NC}"

run_lake_project_targets "$voter_data_tag_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake voter-data-field-tag accepts spec/obligations build${NC}"

run_lake_project_targets "$voter_current_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake voter-current-fields spec/obligations build${NC}"

run_lake_project_targets "$voter_current_accepts_project" CabolBlaster.Spec CabolBlaster.Obligations

echo -e "${GREEN}✓ Blaster Lake voter-current-voter accepts spec/obligations build${NC}"

run_lake_project "$custom_fuel_project" CabolBlaster

echo -e "${GREEN}✓ Blaster Lake theorem proof build with custom prep fuel${NC}"

run_lake_project "$custom_fuel_project" CabolBlaster.Diagnostics

echo -e "${GREEN}✓ Blaster Lake diagnostics build with custom prep fuel${NC}"

run_lake_project "$deadline_project" CabolBlaster

echo -e "${GREEN}✓ Blaster Lake deadline-accepts theorem proof build${NC}"

run_lake_project "$deadline_project" CabolBlaster.Diagnostics

echo -e "${GREEN}✓ Blaster Lake deadline-accepts diagnostics build${NC}"
