#!/usr/bin/env bash
# Validate manifest-driven Blaster Lake runner behavior without requiring Lake.
#
# Copyright (c) Moritz Angermann <moritz@zw3rk.com>, zw3rk pte. ltd.
# Licensed under Apache 2.0

set -euo pipefail

GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m'

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
RUNNER="$REPO_ROOT/scripts/run_blaster_manifest.sh"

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

assert_not_contains() {
  local haystack=$1
  local needle=$2
  if [[ "$haystack" == *"$needle"* ]]; then
    fail "expected output not to contain: $needle"
  fi
}

tmpdir=$(mktemp -d)
trap 'rm -rf "$tmpdir"' EXIT

project="$tmpdir/project"
mkdir -p "$project"
cat > "$project/manifest.json" <<'JSON'
{
  "lean": {
    "rootTarget": "CabolBlaster",
    "buildTargets": [
      "CabolBlaster.Spec",
      "CabolBlaster.Obligations",
      "CabolBlaster.Theorems",
      "CabolBlaster.Diagnostics",
      "CabolBlaster.Optimize"
    ]
  }
}
JSON

output=$(BLASTER_RUN_DRY_RUN=1 "$RUNNER" "$project")
assert_contains "$output" "DRY-RUN update: lake update"
assert_contains "$output" "DRY-RUN build CabolBlaster.Spec: lake build CabolBlaster.Spec"
assert_contains "$output" "DRY-RUN build CabolBlaster.Obligations: lake build CabolBlaster.Obligations"
assert_contains "$output" "DRY-RUN build CabolBlaster.Theorems: lake build CabolBlaster.Theorems"
assert_contains "$output" "DRY-RUN build CabolBlaster.Optimize: lake build CabolBlaster.Optimize"

override_output=$("$RUNNER" --dry-run "$project" CabolBlaster.Diagnostics)
assert_contains "$override_output" "DRY-RUN update: lake update"
assert_contains "$override_output" "DRY-RUN build CabolBlaster.Diagnostics: lake build CabolBlaster.Diagnostics"

root_output=$("$RUNNER" --dry-run "$project" CabolBlaster)
assert_contains "$root_output" "DRY-RUN update: lake update"
assert_contains "$root_output" "DRY-RUN build CabolBlaster: lake build CabolBlaster"

dry_profile_output=$(BLASTER_LAKE_PROFILE=1 \
  "$RUNNER" --dry-run "$project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$dry_profile_output" "DRY-RUN update: lake update"
assert_contains "$dry_profile_output" "PROFILE update: status=dry-run elapsed_ms=0 command: lake update"
assert_contains "$dry_profile_output" "PROFILE build CabolBlaster.Diagnostics: status=dry-run elapsed_ms=0 command: lake build CabolBlaster.Diagnostics"

dry_trace_output=$(BLASTER_LAKE_PREP_TRACE=1 \
  "$RUNNER" --dry-run "$project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$dry_trace_output" "DRY-RUN update: lake update"
assert_contains "$dry_trace_output" "DRY-RUN build CabolBlaster.Diagnostics: lake build CabolBlaster.Diagnostics"

dry_opt_trace_output=$(BLASTER_LAKE_OPT_TRACE=1 \
  "$RUNNER" --dry-run "$project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$dry_opt_trace_output" "DRY-RUN update: lake update"
assert_contains "$dry_opt_trace_output" "DRY-RUN build CabolBlaster.Diagnostics: lake build CabolBlaster.Diagnostics"

dry_checkpoint_output=$(BLASTER_LAKE_PREP_CHECKPOINT_CHUNK=100 \
  "$RUNNER" --dry-run "$project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$dry_checkpoint_output" "DRY-RUN update: lake update"
assert_contains "$dry_checkpoint_output" "DRY-RUN build CabolBlaster.Diagnostics: lake build CabolBlaster.Diagnostics"

dry_cek_output=$(BLASTER_LAKE_PREP_CEK=1 \
  "$RUNNER" --dry-run "$project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$dry_cek_output" "DRY-RUN update: lake update"
assert_contains "$dry_cek_output" "DRY-RUN build CabolBlaster.Diagnostics: lake build CabolBlaster.Diagnostics"

dry_cek_trace_output=$(BLASTER_LAKE_PREP_CEK_TRACE=1 \
  "$RUNNER" --dry-run "$project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$dry_cek_trace_output" "DRY-RUN update: lake update"
assert_contains "$dry_cek_trace_output" "DRY-RUN build CabolBlaster.Diagnostics: lake build CabolBlaster.Diagnostics"

dry_match_fastpath_output=$(BLASTER_LAKE_MATCH_FASTPATH=1 \
  "$RUNNER" --dry-run "$project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$dry_match_fastpath_output" "DRY-RUN update: lake update"
assert_contains "$dry_match_fastpath_output" "DRY-RUN build CabolBlaster.Diagnostics: lake build CabolBlaster.Diagnostics"

dry_proof_fastpath_output=$(BLASTER_LAKE_PROOF_FASTPATH=1 \
  "$RUNNER" --dry-run "$project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$dry_proof_fastpath_output" "DRY-RUN update: lake update"
assert_contains "$dry_proof_fastpath_output" "DRY-RUN build CabolBlaster.Diagnostics: lake build CabolBlaster.Diagnostics"

dry_smt_compat_output=$(BLASTER_LAKE_SMT_COMPAT=1 \
  "$RUNNER" --dry-run "$project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$dry_smt_compat_output" "DRY-RUN update: lake update"
assert_contains "$dry_smt_compat_output" "DRY-RUN build CabolBlaster.Diagnostics: lake build CabolBlaster.Diagnostics"

fakebin="$tmpdir/fakebin"
mkdir -p "$fakebin"
cat > "$fakebin/nix" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$NIX_LOG"
SH
cat > "$fakebin/lake" <<'SH'
#!/usr/bin/env bash
echo "ambient lake should not be used when USE_NIX_LAKE=1" >&2
exit 42
SH
chmod +x "$fakebin/nix" "$fakebin/lake"

nix_output=$(USE_NIX_LAKE=1 \
  BLASTER_LAKE_REUSE=0 \
  PATH="$fakebin:$PATH" \
  NIX_LOG="$tmpdir/nix.log" \
  "$RUNNER" "$project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$nix_output" "using flake dev shell for Blaster Lake via USE_NIX_LAKE"
assert_contains "$nix_output" "Blaster manifest Lake targets complete:"
assert_contains "$nix_output" "CabolBlaster.Diagnostics"
nix_log=$(cat "$tmpdir/nix.log")
assert_contains "$nix_log" "develop $REPO_ROOT --command lake update"
assert_contains "$nix_log" "develop $REPO_ROOT --command lake build CabolBlaster.Diagnostics"
if [[ "$nix_output" == *"ambient lake should not be used"* ]]; then
  fail "runner used ambient lake despite USE_NIX_LAKE=1"
fi

profile_lake="$tmpdir/profile-lake"
cat > "$profile_lake" <<'SH'
#!/usr/bin/env bash
printf '%s\n' "$*" >> "$PROFILE_LAKE_LOG"
SH
chmod +x "$profile_lake"

profile_file="$tmpdir/blaster-profile.tsv"
profile_output=$(BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_PROFILE_FILE="$profile_file" \
  LAKE="$profile_lake" \
  PROFILE_LAKE_LOG="$tmpdir/profile-lake.log" \
  "$RUNNER" "$project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$profile_output" "PROFILE update: status=0 elapsed_ms="
assert_contains "$profile_output" "PROFILE build CabolBlaster.Diagnostics: status=0 elapsed_ms="
assert_contains "$profile_output" "Blaster manifest Lake targets complete:"
profile_lake_log=$(cat "$tmpdir/profile-lake.log")
assert_contains "$profile_lake_log" "update"
assert_contains "$profile_lake_log" "build CabolBlaster.Diagnostics"
[ -s "$profile_file" ] || fail "expected non-empty profile file"
profile_rows=$(cat "$profile_file")
assert_contains "$profile_rows" $'update\t0\t'
assert_contains "$profile_rows" $'build CabolBlaster.Diagnostics\t0\t'

stack_project="$tmpdir/stack-project"
mkdir -p "$stack_project"
cp "$project/manifest.json" "$stack_project/manifest.json"
cat > "$stack_project/lakefile.lean" <<'LEAN'
import Lake
open Lake DSL

package «cabol_blaster» where

@[default_target]
lean_lib «CabolBlaster» where
LEAN

stack_output=$(BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_TSTACK_KB=65520 \
  LAKE="$profile_lake" \
  PROFILE_LAKE_LOG="$tmpdir/stack-lake.log" \
  "$RUNNER" "$stack_project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$stack_output" "enabled Lean thread stack: 65520 KiB"
stack_lakefile=$(cat "$stack_project/lakefile.lean")
assert_contains "$stack_lakefile" 'moreLeanArgs := #["--tstack=65520"]'

stack_again_output=$(BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_TSTACK_KB=65520 \
  LAKE="$profile_lake" \
  PROFILE_LAKE_LOG="$tmpdir/stack-again-lake.log" \
  "$RUNNER" "$stack_project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$stack_again_output" "enabled Lean thread stack: 65520 KiB"
stack_arg_count=$(grep -o -- '--tstack=65520' "$stack_project/lakefile.lean" | wc -l | tr -d ' ')
[ "$stack_arg_count" = "1" ] || fail "runner duplicated the Lean thread-stack argument"

if BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_TSTACK_KB=not-a-number \
  LAKE="$profile_lake" \
  "$RUNNER" "$stack_project" CabolBlaster.Diagnostics >"$tmpdir/stack-invalid.out" 2>&1; then
  fail "runner accepted a nonnumeric Lean thread stack"
fi
stack_invalid_output=$(cat "$tmpdir/stack-invalid.out")
assert_contains "$stack_invalid_output" "BLASTER_LAKE_TSTACK_KB must be a positive integer:"

if BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_TSTACK_KB=0 \
  LAKE="$profile_lake" \
  "$RUNNER" "$stack_project" CabolBlaster.Diagnostics >"$tmpdir/stack-zero.out" 2>&1; then
  fail "runner accepted a zero Lean thread stack"
fi
stack_zero_output=$(cat "$tmpdir/stack-zero.out")
assert_contains "$stack_zero_output" "BLASTER_LAKE_TSTACK_KB must be a positive integer:"

if BLASTER_LAKE_TSTACK_KB=65520 \
  LAKE="$profile_lake" \
  "$RUNNER" "$stack_project" CabolBlaster.Diagnostics >"$tmpdir/stack-reuse.out" 2>&1; then
  fail "runner allowed a root Lake stack patch against the shared workspace"
fi
stack_reuse_output=$(cat "$tmpdir/stack-reuse.out")
assert_contains "$stack_reuse_output" "Blaster source patching requires BLASTER_LAKE_REUSE=0"

if BLASTER_LAKE_PREP_TRACE=1 \
  LAKE="$profile_lake" \
  "$RUNNER" "$project" CabolBlaster.Diagnostics >"$tmpdir/prep-trace-reuse.out" 2>&1; then
  fail "runner allowed #prep_uplc trace patching against the shared workspace"
fi
prep_trace_reuse_output=$(cat "$tmpdir/prep-trace-reuse.out")
assert_contains "$prep_trace_reuse_output" "Blaster source patching requires BLASTER_LAKE_REUSE=0"

if BLASTER_LAKE_PREP_CHECKPOINT_CHUNK=100 \
  LAKE="$profile_lake" \
  "$RUNNER" "$project" CabolBlaster.Diagnostics >"$tmpdir/prep-checkpoint-reuse.out" 2>&1; then
  fail "runner allowed #prep_uplc checkpointing against the shared workspace"
fi
prep_checkpoint_reuse_output=$(cat "$tmpdir/prep-checkpoint-reuse.out")
assert_contains "$prep_checkpoint_reuse_output" "Blaster source patching requires BLASTER_LAKE_REUSE=0"

if BLASTER_LAKE_PREP_CEK=1 \
  LAKE="$profile_lake" \
  "$RUNNER" "$project" CabolBlaster.Diagnostics >"$tmpdir/prep-cek-reuse.out" 2>&1; then
  fail "runner allowed #prep_uplc CEK patching against the shared workspace"
fi
prep_cek_reuse_output=$(cat "$tmpdir/prep-cek-reuse.out")
assert_contains "$prep_cek_reuse_output" "Blaster source patching requires BLASTER_LAKE_REUSE=0"

if BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1 \
  LAKE="$profile_lake" \
  "$RUNNER" "$project" CabolBlaster.Diagnostics >"$tmpdir/prep-cek-legacy-list-reuse.out" 2>&1; then
  fail "runner allowed legacy #prep_uplc list-case patching against the shared workspace"
fi
prep_cek_legacy_list_reuse_output=$(cat "$tmpdir/prep-cek-legacy-list-reuse.out")
assert_contains "$prep_cek_legacy_list_reuse_output" "Blaster source patching requires BLASTER_LAKE_REUSE=0"

if BLASTER_LAKE_PREP_CEK_TRACE=1 \
  LAKE="$profile_lake" \
  "$RUNNER" "$project" CabolBlaster.Diagnostics >"$tmpdir/prep-cek-trace-reuse.out" 2>&1; then
  fail "runner allowed #prep_uplc CEK trace patching against the shared workspace"
fi
prep_cek_trace_reuse_output=$(cat "$tmpdir/prep-cek-trace-reuse.out")
assert_contains "$prep_cek_trace_reuse_output" "Blaster source patching requires BLASTER_LAKE_REUSE=0"

if BLASTER_LAKE_MATCH_FASTPATH=1 \
  LAKE="$profile_lake" \
  "$RUNNER" "$project" CabolBlaster.Diagnostics >"$tmpdir/match-fastpath-reuse.out" 2>&1; then
  fail "runner allowed Blaster match fast-path patching against the shared workspace"
fi
match_fastpath_reuse_output=$(cat "$tmpdir/match-fastpath-reuse.out")
assert_contains "$match_fastpath_reuse_output" "Blaster source patching requires BLASTER_LAKE_REUSE=0"

if BLASTER_LAKE_PROOF_FASTPATH=1 \
  LAKE="$profile_lake" \
  "$RUNNER" "$project" CabolBlaster.Diagnostics >"$tmpdir/proof-fastpath-reuse.out" 2>&1; then
  fail "runner allowed Blaster theorem fast-path patching against the shared workspace"
fi
proof_fastpath_reuse_output=$(cat "$tmpdir/proof-fastpath-reuse.out")
assert_contains "$proof_fastpath_reuse_output" "Blaster source patching requires BLASTER_LAKE_REUSE=0"

if BLASTER_LAKE_SMT_COMPAT=1 \
  LAKE="$profile_lake" \
  "$RUNNER" "$project" CabolBlaster.Diagnostics >"$tmpdir/smt-compat-reuse.out" 2>&1; then
  fail "runner allowed Blaster SMT compatibility patching against the shared workspace"
fi
smt_compat_reuse_output=$(cat "$tmpdir/smt-compat-reuse.out")
assert_contains "$smt_compat_reuse_output" "Blaster source patching requires BLASTER_LAKE_REUSE=0"

if BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_PREP_CEK=1 \
  BLASTER_LAKE_PREP_TRACE=1 \
  LAKE="$profile_lake" \
  PROFILE_LAKE_LOG="$tmpdir/prep-cek-conflict-lake.log" \
  "$RUNNER" "$project" CabolBlaster.Diagnostics >"$tmpdir/prep-cek-conflict.out" 2>&1; then
  fail "runner allowed conflicting #prep_uplc CEK and trace patches"
fi
prep_cek_conflict_output=$(cat "$tmpdir/prep-cek-conflict.out")
assert_contains "$prep_cek_conflict_output" "BLASTER_LAKE_PREP_CEK is incompatible"

if BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_PREP_CHECKPOINT_CHUNK=abc \
  LAKE="$profile_lake" \
  PROFILE_LAKE_LOG="$tmpdir/prep-checkpoint-bad-lake.log" \
  "$RUNNER" "$project" CabolBlaster.Diagnostics >"$tmpdir/prep-checkpoint-bad.out" 2>&1; then
  fail "runner accepted a nonnumeric #prep_uplc checkpoint chunk"
fi
prep_checkpoint_bad_output=$(cat "$tmpdir/prep-checkpoint-bad.out")
assert_contains "$prep_checkpoint_bad_output" "BLASTER_LAKE_PREP_CHECKPOINT_CHUNK must be a positive integer:"

if BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_PREP_CHECKPOINT_CHUNK=0 \
  LAKE="$profile_lake" \
  PROFILE_LAKE_LOG="$tmpdir/prep-checkpoint-zero-lake.log" \
  "$RUNNER" "$project" CabolBlaster.Diagnostics >"$tmpdir/prep-checkpoint-zero.out" 2>&1; then
  fail "runner accepted a zero #prep_uplc checkpoint chunk"
fi
prep_checkpoint_zero_output=$(cat "$tmpdir/prep-checkpoint-zero.out")
assert_contains "$prep_checkpoint_zero_output" "BLASTER_LAKE_PREP_CHECKPOINT_CHUNK must be positive:"

trace_project="$tmpdir/trace-project"
mkdir -p "$trace_project/.lake/packages/PlutusCore/PlutusCore/UPLC"
cp "$project/manifest.json" "$trace_project/manifest.json"
cat > "$trace_project/.lake/packages/PlutusCore/PlutusCore/UPLC/PreProcess.lean" <<'LEAN'
import Lean

def preprocessImp : CommandElab := fun stx => do
  let (propDecl, execDecl, structDef, structDescr, structInst) ←
      withoutModifyingEnv $ runTermElabM fun _ => do
        let plutusScript ← validUplcProg stx[2]
        let app ← mkUplcApply stx plutusScript
        let (e, _) ← Optimize.main app|>.run default
        let t ← inferType e
        let baseName ← validNewDef stx[1]
        let propName := Name.append baseName `prop
        let execName := Name.append baseName `exec
        let propDef := createDefinition propName t e
        let execDef := createDefinition execName t app
        let structName := Name.append `PrepUPLC baseName
        let structCtor := Name.append structName `mk
        let (structDef, structDescr) := createStructure structName structCtor t
        let structInst := fake
        return (propDef, execDef, structDef, structDescr, structInst)
  modifyEnv (addNoncomputable · propDecl.definitionVal!.name)
  liftCoreM <| addDecl propDecl
  liftCoreM <| addAndCompile execDecl
  liftCoreM <| addAndCompile structDef
  liftCoreM <| modifyEnv (λ env => registerStructure env structDescr)
  modifyEnv (addNoncomputable · structInst.definitionVal!.name)
  liftCoreM <| addDecl structInst
LEAN

trace_output=$(BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_PREP_TRACE=1 \
  LAKE="$profile_lake" \
  PROFILE_LAKE_LOG="$tmpdir/trace-lake.log" \
  "$RUNNER" "$trace_project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$trace_output" "enabled #prep_uplc phase trace:"
assert_contains "$trace_output" "Blaster manifest Lake targets complete:"
trace_patch=$(cat "$trace_project/.lake/packages/PlutusCore/PlutusCore/UPLC/PreProcess.lean")
assert_contains "$trace_patch" "[cabol-prep-profile] begin Optimize.main"
assert_contains "$trace_patch" "[cabol-prep-profile] compiling executable declaration"

checkpoint_project="$tmpdir/checkpoint-project"
mkdir -p "$checkpoint_project/.lake/packages/PlutusCore/PlutusCore/UPLC"
cp "$project/manifest.json" "$checkpoint_project/manifest.json"
cat > "$checkpoint_project/.lake/packages/PlutusCore/PlutusCore/UPLC/PreProcess.lean" <<'LEAN'
import Lean

def parseMaxSteps : TSyntax `uplcMaxSteps → TermElabM Nat
  | `(uplcMaxSteps | $n:num) => return n.getNat
  | _ => throwUnsupportedSyntax

def preprocessImp : CommandElab := fun stx => do
  let (propDecl, execDecl, structDef, structDescr, structInst) ←
      withoutModifyingEnv $ runTermElabM fun _ => do
        let plutusScript ← validUplcProg stx[2]
        let app ← mkUplcApply stx plutusScript
        let (e, _) ← Optimize.main app|>.run default
        let t ← inferType e
        let baseName ← validNewDef stx[1]
        let propName := Name.append baseName `prop
        let execName := Name.append baseName `exec
        let propDef := createDefinition propName t e
        let execDef := createDefinition execName t app
        let structName := Name.append `PrepUPLC baseName
        let structCtor := Name.append structName `mk
        let (structDef, structDescr) := createStructure structName structCtor t
        let structInst := fake
        return (propDef, execDef, structDef, structDescr, structInst)
  modifyEnv (addNoncomputable · propDecl.definitionVal!.name)
  liftCoreM <| addDecl propDecl

  where
    mkUplcApply (stx : Syntax) (plutusScript : Expr) : TermElabM Expr := do
      let unit ← parseMaxSteps ⟨stx[4]⟩
      -- validate that Type(f) := α₁ → .. → αₙ → List Term` ∧
      --  ∀ i ∈ [1..inputs.size], Type(inputs[i]!) = αᵢ
      let cekExec := Lean.mkConst ``cekExecuteProgram
      let termType := Lean.mkConst ``UPLC.Term.Term
      let uplcProg := mkProj ``PlutusScript 1 plutusScript
      match (← validConversionFun stx[3]) with
      | none => return mkApp3 cekExec uplcProg (mkApp (Lean.mkConst ``List.nil) termType) (mkNatLit unit)
      | some f =>
           Meta.lambdaTelescope (← Meta.etaExpand f) fun xs _ =>
             mkLambdaFVars xs (mkApp3 cekExec uplcProg (mkAppN f xs) (mkNatLit unit))
LEAN

checkpoint_output=$(BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_PREP_CHECKPOINT_CHUNK=100 \
  LAKE="$profile_lake" \
  PROFILE_LAKE_LOG="$tmpdir/checkpoint-lake.log" \
  "$RUNNER" "$checkpoint_project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$checkpoint_output" "enabled #prep_uplc checkpointing:"
assert_contains "$checkpoint_output" "Blaster manifest Lake targets complete:"
checkpoint_patch=$(cat "$checkpoint_project/.lake/packages/PlutusCore/PlutusCore/UPLC/PreProcess.lean")
assert_contains "$checkpoint_patch" "def cabolPrepCheckpointChunk : Nat := 100"
assert_contains "$checkpoint_patch" "def cabolRunStepsDefault"
assert_contains "$checkpoint_patch" "def cabolRunStepsCheckpoint"
assert_contains "$checkpoint_patch" "| 0, _ => sigma"
assert_contains "$checkpoint_patch" "def cabolInitialProgramState"
assert_contains "$checkpoint_patch" "def cabolMkUplcApplyWithFuel"
assert_contains "$checkpoint_patch" "def cabolMkInitialCekState"
assert_contains "$checkpoint_patch" "cabolMkUplcApplyWithFuel stx plutusScript unit"
assert_contains "$checkpoint_patch" "def cabolWrapCheckpointRunStepsOverResult"
assert_contains "$checkpoint_patch" "cabolWrapCheckpointRunStepsOverResult initial cabolPrepCheckpointChunk"
assert_contains "$checkpoint_patch" "if remaining <= cabolPrepCheckpointChunk then"
assert_contains "$checkpoint_patch" "def cabolResetPrepChunkEnv"
assert_contains "$checkpoint_patch" "localRewriteCache := Std.HashMap.emptyWithCapacity"
assert_contains "$checkpoint_patch" "rootRewriteCache := Std.HashMap.emptyWithCapacity"
assert_contains "$checkpoint_patch" "optimizeTransitionCount := 0"
assert_contains "$checkpoint_patch" "hypothesisContext := default"
assert_contains "$checkpoint_patch" "matchInContext := Std.HashMap.emptyWithCapacity"
assert_contains "$checkpoint_patch" "Optimize.main next|>.run (cabolResetPrepChunkEnv env)"
assert_contains "$checkpoint_patch" "cabolOptimizePrepLoop (remaining - step) optimized env"
assert_contains "$checkpoint_patch" "cabolOptimizePrepWithCheckpoints"
assert_contains "$checkpoint_patch" "[cabol-prep-checkpoint] chunk="

legacy_list_project="$tmpdir/legacy-list-project"
mkdir -p "$legacy_list_project/.lake/packages/PlutusCore/PlutusCore/UPLC"
cp "$project/manifest.json" "$legacy_list_project/manifest.json"
cat > "$legacy_list_project/.lake/packages/PlutusCore/PlutusCore/UPLC/PreProcess.lean" <<'LEAN'
import Lean

inductive cabolCekAction where
  | done (result : Expr)

def cabolCekNext (remaining : Nat) (sigma : Expr) : TermElabM cabolCekAction :=
  return .done sigma

partial def cabolRunCek (remaining : Nat) (sigma : Expr) : TermElabM Expr := pure sigma
partial def cabolOptimizePrepSpecialized (stx : Syntax) (plutusScript : Expr) (totalFuel : Nat) : TermElabM Expr := pure plutusScript

partial def cabolRunDataListOp (remaining : Nat) (stack xs : Expr) (op : String) : TermElabM cabolCekAction := do
  match (← cabolListViewOf xs) with
  | .cons h t =>
      if op == "head" then
        cabolCekNext remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstData h)))
      else if op == "tail" then
        cabolCekNext remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstDataList t)))
      else
        cabolCekNext remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstBool (mkConst ``Bool.false))))
  | .nil =>
      if op == "null" then
        cabolCekNext remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstBool (mkConst ``Bool.true))))
      else
        return .done cabolMkStateError
  | .unknown xs =>
      let some opCode := cabolListOpCode? op
        | cabolSelectedError remaining s!"unsupported DataList op {op}" (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstDataList xs)))
      return .done (cabolMkResidualOp ``cabolRunDataListOpResidual remaining stack opCode xs)

partial def cabolRunPairDataListOp (remaining : Nat) (stack xs : Expr) (op : String) : TermElabM cabolCekAction := do
  match (← cabolListViewOf xs) with
  | .cons h t =>
      if op == "head" then
        cabolCekNext remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstPairData h)))
      else if op == "tail" then
        cabolCekNext remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstPairDataList t)))
      else
        cabolCekNext remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstBool (mkConst ``Bool.false))))
  | .nil =>
      if op == "null" then
        cabolCekNext remaining (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstBool (mkConst ``Bool.true))))
      else
        return .done cabolMkStateError
  | .unknown xs =>
      let some opCode := cabolListOpCode? op
        | cabolSelectedError remaining s!"unsupported PairDataList op {op}" (cabolMkStateReturn stack (cabolMkVCon (cabolMkConstPairDataList xs)))
      return .done (cabolMkResidualOp ``cabolRunPairDataListOpResidual remaining stack opCode xs)
LEAN

legacy_list_output=$(BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_PREP_CEK_LEGACY_LIST_CASES=1 \
  LAKE="$profile_lake" \
  PROFILE_LAKE_LOG="$tmpdir/legacy-list-lake.log" \
  "$RUNNER" "$legacy_list_project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$legacy_list_output" "enabled #prep_uplc legacy DataList/PairDataList case preparation:"
assert_contains "$legacy_list_output" "Blaster manifest Lake targets complete:"
legacy_list_patch=$(cat "$legacy_list_project/.lake/packages/PlutusCore/PlutusCore/UPLC/PreProcess.lean")
assert_contains "$legacy_list_patch" "return .done (cabolMkDataListCaseState xs onCons onNil)"
assert_contains "$legacy_list_patch" "return .done (cabolMkPairDataListCaseState xs onCons onNil)"
assert_not_contains "$legacy_list_patch" 'return .done (cabolMkResidualOp ``cabolRunDataListOpResidual remaining stack opCode xs)'
assert_not_contains "$legacy_list_patch" 'return .done (cabolMkResidualOp ``cabolRunPairDataListOpResidual remaining stack opCode xs)'

prep_cek_trace_project="$tmpdir/prep-cek-trace-project"
mkdir -p "$prep_cek_trace_project/.lake/packages/PlutusCore/PlutusCore/UPLC"
cp "$project/manifest.json" "$prep_cek_trace_project/manifest.json"
cat > "$prep_cek_trace_project/.lake/packages/PlutusCore/PlutusCore/UPLC/PreProcess.lean" <<'LEAN'
import Lean

inductive cabolCekAction where
  | done (result : Expr)

def cabolResumeStep (remaining : Nat) (step : Expr) : TermElabM cabolCekAction := do
  return .done (mkApp2 (Lean.mkConst ``cabolRunStepsDefault) step (mkNatLit remaining))

partial def cabolRunCekStep (remaining : Nat) (sigma : Expr) : TermElabM cabolCekAction := do
  let sigma ← whnf sigma
  return .done sigma

def cabolRunCek (_remaining : Nat) (sigma : Expr) : TermElabM Expr :=
  return sigma

partial def cabolOptimizePrepSpecialized (stx : Syntax) (plutusScript : Expr) (totalFuel : Nat) : TermElabM Expr := do
  logInfo s!"[cabol-prep-cek] specialized fuel={totalFuel}"
  let initial ← cabolMkInitialCekStateSpecialized stx plutusScript
  let result ← do
    let t ← inferType initial
    match t with
    | Expr.forallE .. =>
        Meta.lambdaTelescope (← Meta.etaExpand initial) fun xs body => do
          let result ← cabolRunCek totalFuel body
          mkLambdaFVars xs result
    | _ => cabolRunCek totalFuel initial
  return result
LEAN

prep_cek_trace_output=$(BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_PREP_CEK_TRACE=1 \
  LAKE="$profile_lake" \
  PROFILE_LAKE_LOG="$tmpdir/prep-cek-trace-lake.log" \
  "$RUNNER" "$prep_cek_trace_project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$prep_cek_trace_output" "enabled #prep_uplc specialized CEK trace:"
assert_contains "$prep_cek_trace_output" "Blaster manifest Lake targets complete:"
prep_cek_trace_patch=$(cat "$prep_cek_trace_project/.lake/packages/PlutusCore/PlutusCore/UPLC/PreProcess.lean")
assert_contains "$prep_cek_trace_patch" "[cabol-prep-cek-trace] init_ms="
assert_contains "$prep_cek_trace_patch" "[cabol-prep-cek-trace] run_ms="
assert_contains "$prep_cek_trace_patch" "[cabol-prep-cek-trace] residual="
assert_contains "$prep_cek_trace_patch" "[cabol-prep-cek-trace] step remaining="
assert_contains "$prep_cek_trace_patch" "[cabol-prep-cek-trace] building initial state"
assert_contains "$prep_cek_trace_patch" "[cabol-prep-cek-trace] entering run binders="
assert_contains "$prep_cek_trace_patch" "[cabol-prep-cek-trace] finished run head="

opt_trace_project="$tmpdir/opt-trace-project"
mkdir -p \
  "$opt_trace_project/.lake/packages/Blaster/Blaster/Optimize/Rewriting"
cp "$project/manifest.json" "$opt_trace_project/manifest.json"
cat > "$opt_trace_project/.lake/packages/Blaster/Blaster/Optimize/Env.lean" <<'LEAN'
structure TranslateEnv where
  /-- Environment used when translating to Smt-ling. -/
  smtEnv : SmtEnv
  /-- Environment used when optimization a lean expression. -/
  optEnv : OptimizeEnv

instance : Inhabited TranslateEnv where
  default :=
    { smtEnv := default,
      optEnv := default
    }

abbrev TranslateEnvT := StateRefT TranslateEnv MetaM

LEAN
cat > "$opt_trace_project/.lake/packages/Blaster/Blaster/Optimize/OptimizeStack.lean" <<'LEAN'
def stackContinuity (stack : List OptimizeStack) (optExpr : Expr) (skipCache := false) : TranslateEnvT OptimizeContinuity := do
  match stack with
  | .InitOptimizeReturn e isGlobal :: xs =>
       if !skipCache then updateOptimizeEnvCache e optExpr isGlobal
       match xs with

@[always_inline, inline]
def isInOptimizeEnvCache (a : Expr) (stack : List OptimizeStack) : TranslateEnvT (Sum (List OptimizeStack) OptimizeContinuity) := do
  -- NOTE: Always consider global context when `a` does not contain any FVar.
  let isGlobal := !a.hasFVar || (← isGlobalContext)
  match (← isInOptimizeCache? a isGlobal) with
  | some b => Sum.inr <$> stackContinuity stack b
  | none => return Sum.inl (.InitOptimizeReturn a isGlobal :: stack)
LEAN
cat > "$opt_trace_project/.lake/packages/Blaster/Blaster/Optimize/Basic.lean" <<'LEAN'
partial def optimizeExprAux (stack : List OptimizeStack) : TranslateEnvT Expr := do
  match stack with
  | .InitOptimizeExpr e :: xs =>
      match (← isInOptimizeEnvCache e xs) with
          | Expr.app .. =>
             let (f, ras) := getAppFnWithArgs e
             if f.isLambda then
               -- perform beta reduction and apply optimization
               optimizeExprAux (.InitOptimizeExpr (betaLambda f ras) :: i_stack)
  | .AppOptimizeImplicitArgs f args idx startIdx stopIdx pInfo :: xs =>
       if idx ≥ stopIdx then
         else if let some mInfo ← isMatcher? f then
            -- try match reduction rule first to avoid unnecessary optimization on discriminators
            if let some r ← matchReduction? f args mInfo then
              optimizeExprAux (.InitOptimizeExpr r :: xs)
            else
         else if let some r ← funPropagation? f args (reorderArgs := true) then
           optimizeExprAux (.InitOptimizeExpr r :: xs)
  | .AppOptimizeExplicitArgs f args idx stopIdx pInfo mInfo :: xs =>
       if idx ≥ stopIdx then
         if let some re ← normChoiceApplication? f args then
           -- trace[Optimize.normChoiceApp] "normalizing choice application {reprStr f} {reprStr args} => {reprStr re}"
           optimizeExprAux (.InitOptimizeExpr re :: xs)
           match (← optimizeMatch f args argInfo xs) with
           | Sum.inr e' => return e'
           | Sum.inl stack' => optimizeExprAux stack'
           match (← optimizeIfThenElse? f args xs) with
           | Sum.inr e' => return e'
           | Sum.inl stack' => optimizeExprAux stack'
         else if let some re ← reduceApp? f args then
           -- trace[Optimize.reduceApp] "application reduction {reprStr f} {reprStr args} => {reprStr re}"
           optimizeExprAux (.InitOptimizeExpr re :: xs)
         else if let some fdef ← getUnfoldFunDef? f args then
           -- trace[Optimize.unfoldDef] "unfolding function definition {reprStr f} {reprStr args} => {reprStr fdef}"
           optimizeExprAux (.InitOptimizeExpr fdef :: xs)
         else if let some pe ← normPartialFun? f args then
           -- trace[Optimize.normPartial] "normalizing partial function {reprStr f} {reprStr args} => {reprStr pe}"
           optimizeExprAux (.InitOptimizeExpr pe :: xs)
         -- applying optimization on opaque rec function and app and proceed with fun propagation rules
         else optimizeExprAux (.InitOpaqueRecExpr f args :: xs)
  | .MatchChoiceOptimizeDiscrs f args pInfo startArgIdx idx mInfo :: xs =>
        if idx ≥ mInfo.getFirstAltPos then
  | .MatchRhsLambdaNext next :: xs =>
      match next with

def Optimize.main (e : Expr) : TranslateEnvT Expr := do
  -- set start local context
  updateLocalContext (← mkLocalContext)
  -- populate recFunInstCache with recursive function definition.
  cacheOpaqueRecFun
  optimizeExpr e
LEAN
cat > "$opt_trace_project/.lake/packages/Blaster/Blaster/Optimize/Rewriting/OptimizeMatch.lean" <<'LEAN'
open Lean Meta Elab
namespace Blaster.Optimize

def reduceMatch? (f : Expr) (args : Array Expr) (mInfo : MatchInfo) : TranslateEnvT (Option Expr) := do
 if !(← allMatchDiscrsAreCtor args mInfo.getFirstDiscrPos mInfo.getFirstAltPos) then return none
 let m := mkAppN f args
 match (← get).optEnv.whnfCache.get? m with
 | some b => return b
 | none =>
     let res ← tryReduction? args
     modify (fun env => { env with optEnv.whnfCache := env.optEnv.whnfCache.insert m res})
     return res

   where

    commonMatchReduction?
      (auxApp : Expr) (args : Array Expr) (hs : Array Expr) : TranslateEnvT (Option Expr) := do
        let auxApp ← whnf (mkAppN auxApp hs)
        let auxAppFn := auxApp.getAppFn
        let mut idx := mInfo.getFirstAltPos
        for h in hs do
          if auxAppFn == h then
            let result := mkAppN args[idx]! auxApp.getAppArgs
            return headBeta' result
          idx := idx + 1
        return none

def constMatchPropagation?
  (cm : Expr) (cargs : Array Expr) (mInfo : MatchInfo) : TranslateEnvT (Option Expr) := do
  if !(← allDiscrsAreCstMatch mInfo.getFirstDiscrPos mInfo.getFirstAltPos)
  then return none
  else loop mInfo.getFirstDiscrPos mInfo.getFirstAltPos

@[always_inline, inline]
def matchReduction? (f : Expr) (args : Array Expr) (mInfo : MatchInfo) : TranslateEnvT (Option Expr) :=
  withLocalContext $ do
    -- try match reduction first
    if let some r ← reduceMatch? f args mInfo then return r
    -- try to apply match constant propagation rules
    constMatchPropagation? f args mInfo

def optimizeMatchAlt
  (args : Array Expr) (mInfo : MatchInfo) (altIdx : Nat) (rhs : Expr)
  (stack : List OptimizeStack) : TranslateEnvT (List OptimizeStack) := withLocalContext $ do
 let currIdx := altIdx - mInfo.getFirstAltPos

end Blaster.Optimize
LEAN
cat > "$opt_trace_project/.lake/packages/Blaster/Blaster/Optimize/Rewriting/FunPropagation.lean" <<'LEAN'
def funPropagation? (cf : Expr) (cargs : Array Expr) (skipPropCheck := false) (reorderArgs := false) : TranslateEnvT (Option Expr) :=
 withLocalContext $ do
  match cf with
  | Expr.const n _ =>
      if skipPropCheck then loop 0 cargs
      else
        if n == ``Blaster.dite' || (← isNotFun cf) then return none
        if !(← propagate cf n cargs) then return none
        if reorderArgs
        then loop 0 (← reorderOperands cf cargs)
        else loop 0 cargs
  | _ => return none

    loop (idx : Nat) (args : Array Expr) : TranslateEnvT (Option Expr) := do
      if idx ≥ args.size then return none
      else if let some re ← diteCstProp? cf args idx then return re
      else if let some re ← matchCstProp? cf args idx then return re
      else loop (idx + 1) args
LEAN

opt_trace_output=$(BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_PRODUCT_OPT=0 \
  BLASTER_LAKE_OPT_TRACE=1 \
  LAKE="$profile_lake" \
  PROFILE_LAKE_LOG="$tmpdir/opt-trace-lake.log" \
  "$RUNNER" "$opt_trace_project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$opt_trace_output" "enabled Blaster optimizer RCA counters:"
assert_contains "$opt_trace_output" "Blaster manifest Lake targets complete:"
opt_trace_env=$(cat "$opt_trace_project/.lake/packages/Blaster/Blaster/Optimize/Env.lean")
opt_trace_stack=$(cat "$opt_trace_project/.lake/packages/Blaster/Blaster/Optimize/OptimizeStack.lean")
opt_trace_basic=$(cat "$opt_trace_project/.lake/packages/Blaster/Blaster/Optimize/Basic.lean")
opt_trace_match=$(cat "$opt_trace_project/.lake/packages/Blaster/Blaster/Optimize/Rewriting/OptimizeMatch.lean")
opt_trace_fun=$(cat "$opt_trace_project/.lake/packages/Blaster/Blaster/Optimize/Rewriting/FunPropagation.lean")
assert_contains "$opt_trace_env" "[cabol-opt-profile]"
assert_contains "$opt_trace_env" "cabolProfileCounters"
assert_contains "$opt_trace_env" "cabolProfileLog"
assert_contains "$opt_trace_env" "cabol-opt-profile.log"
assert_contains "$opt_trace_env" "cabolReduceMatchEvents"
assert_contains "$opt_trace_env" "cabol-reduce-match.log"
assert_contains "$opt_trace_env" "cabol-reduce-match-current.log"
assert_contains "$opt_trace_env" "cabolOpaqueFallbackEvents"
assert_contains "$opt_trace_env" "cabol-opaque-fallback.log"
assert_contains "$opt_trace_env" "cabolAppTraversalEvents"
assert_contains "$opt_trace_env" "cabol-app-traversal.log"
assert_contains "$opt_trace_env" "cabolStructuralCacheEvents"
assert_contains "$opt_trace_env" "cabol-struct-cache.log"
assert_contains "$opt_trace_env" "exprNodeCountBounded"
assert_contains "$opt_trace_env" "summarizeCekState"
assert_contains "$opt_trace_env" "summarizeUplcTerm"
assert_contains "$opt_trace_env" "summarizeCekEnvLookup"
assert_contains "$opt_trace_env" "assignedFVarArgs"
assert_contains "$opt_trace_env" "bindings="
assert_contains "$opt_trace_env" "PlutusCore.UPLC.CekMachine.State.Eval"
assert_contains "$opt_trace_env" "emitReduceMatchCandidate"
assert_contains "$opt_trace_env" "emitAppTraversalSample"
assert_contains "$opt_trace_env" "Literal.natVal"
assert_contains "$opt_trace_env" "IO.FS.writeFile"
assert_contains "$opt_trace_env" "cabolOptProfileVersion : Nat := 10"
assert_contains "$opt_trace_stack" "emitStructuralCacheProbe \"stackContinuity\" \"store\""
assert_contains "$opt_trace_stack" "emitStructuralCacheProbe \"isInOptimizeEnvCache\" \"hit\""
assert_contains "$opt_trace_stack" "emitStructuralCacheProbe \"isInOptimizeEnvCache\" \"miss\""
assert_contains "$opt_trace_basic" "bumpOptimizeTotalAndMaybeReport"
assert_contains "$opt_trace_basic" "emitAppTraversalSample \"init-app\""
assert_contains "$opt_trace_basic" "emitAppTraversalSample \"implicit\""
assert_contains "$opt_trace_basic" "emitAppTraversalSample \"explicit\""
assert_contains "$opt_trace_basic" "emitOpaqueFallbackSample f args"
assert_contains "$opt_trace_match" "reduceMatch.cacheHit"
assert_contains "$opt_trace_match" "emitReduceMatchCandidate \"before-whnf\""
assert_contains "$opt_trace_fun" "funPropagation.matchHit"

opt_trace_fastpath_output=$(BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_PRODUCT_OPT=0 \
  BLASTER_LAKE_MATCH_FASTPATH=1 \
  LAKE="$profile_lake" \
  PROFILE_LAKE_LOG="$tmpdir/opt-trace-fastpath-lake.log" \
  "$RUNNER" "$opt_trace_project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$opt_trace_fastpath_output" "enabled Blaster match-reduction constructor fast path:"
assert_contains "$opt_trace_fastpath_output" "Blaster manifest Lake targets complete:"
opt_trace_fastpath_match=$(cat "$opt_trace_project/.lake/packages/Blaster/Blaster/Optimize/Rewriting/OptimizeMatch.lean")
assert_contains "$opt_trace_fastpath_match" "directCtorMatchReduction?"
assert_contains "$opt_trace_fastpath_match" "CtorPatternMatch"
assert_contains "$opt_trace_fastpath_match" "if let some r ← directCtorMatchReduction? args mInfo then"
assert_contains "$opt_trace_fastpath_match" "discard <| bumpProfileCounter \"reduceMatch.try\""

match_fastpath_project="$tmpdir/match-fastpath-project"
mkdir -p \
  "$match_fastpath_project/.lake/packages/Blaster/Blaster/Optimize/Rewriting"
cp "$project/manifest.json" "$match_fastpath_project/manifest.json"
cat > "$match_fastpath_project/.lake/packages/Blaster/Blaster/Optimize/Rewriting/OptimizeMatch.lean" <<'LEAN'
open Lean Meta Elab
namespace Blaster.Optimize

def reduceMatch? (f : Expr) (args : Array Expr) (mInfo : MatchInfo) : TranslateEnvT (Option Expr) := do
 if !(← allMatchDiscrsAreCtor args mInfo.getFirstDiscrPos mInfo.getFirstAltPos) then return none
 let m := mkAppN f args
 match (← get).optEnv.whnfCache.get? m with
 | some b => return b
 | none =>
     let res ← tryReduction? args
     modify (fun env => { env with optEnv.whnfCache := env.optEnv.whnfCache.insert m res})
     return res

   where

    allMatchDiscrsAreCtor (args : Array Expr) (idx : Nat) (stop : Nat) : TranslateEnvT Bool := do
     if idx ≥ stop then return true
     else if !(← isConstructor args[idx]!) then return false
     else allMatchDiscrsAreCtor args (idx + 1) stop

    commonMatchReduction?
      (auxApp : Expr) (args : Array Expr) (hs : Array Expr) : TranslateEnvT (Option Expr) := do
        let auxApp ← whnf (mkAppN auxApp hs)
        let auxAppFn := auxApp.getAppFn
        let mut idx := mInfo.getFirstAltPos
        for h in hs do
          if auxAppFn == h then
            let result := mkAppN args[idx]! auxApp.getAppArgs
            return headBeta' result
          idx := idx + 1
        return none

end Blaster.Optimize
LEAN

match_fastpath_output=$(BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_PRODUCT_OPT=0 \
  BLASTER_LAKE_MATCH_FASTPATH=1 \
  LAKE="$profile_lake" \
  PROFILE_LAKE_LOG="$tmpdir/match-fastpath-lake.log" \
  "$RUNNER" "$match_fastpath_project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$match_fastpath_output" "enabled Blaster match-reduction constructor fast path:"
assert_contains "$match_fastpath_output" "Blaster manifest Lake targets complete:"
match_fastpath_patch=$(cat "$match_fastpath_project/.lake/packages/Blaster/Blaster/Optimize/Rewriting/OptimizeMatch.lean")
assert_contains "$match_fastpath_patch" "private inductive CtorPatternMatch"
assert_contains "$match_fastpath_patch" "private inductive CtorAltMatch"
assert_contains "$match_fastpath_patch" "private def ctorAppInfo?"
assert_contains "$match_fastpath_patch" "private def directCtorMatchReduction?"
assert_contains "$match_fastpath_patch" "if let some r ← directCtorMatchReduction? args mInfo then"
assert_contains "$match_fastpath_patch" "match natLit? args[idx]!"
assert_contains "$match_fastpath_patch" "betaReduceRhs args[altIdx]! altArgs"
assert_contains "$match_fastpath_patch" "betaReduceRhs args[idx]! auxApp.getAppArgs"
assert_contains "$match_fastpath_patch" "return some r"

match_fastpath_again_output=$(BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_PRODUCT_OPT=0 \
  BLASTER_LAKE_MATCH_FASTPATH=1 \
  LAKE="$profile_lake" \
  PROFILE_LAKE_LOG="$tmpdir/match-fastpath-again-lake.log" \
  "$RUNNER" "$match_fastpath_project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$match_fastpath_again_output" "BLASTER_LAKE_MATCH_FASTPATH already present:"
assert_contains "$match_fastpath_again_output" "Blaster manifest Lake targets complete:"

proof_fastpath_project="$tmpdir/proof-fastpath-project"
mkdir -p \
  "$proof_fastpath_project/.lake/packages/Blaster/Blaster/Optimize/Rewriting" \
  "$proof_fastpath_project/.lake/packages/Blaster/Blaster/Optimize" \
  "$proof_fastpath_project/.lake/packages/Blaster/Blaster/Smt" \
  "$proof_fastpath_project/.lake/packages/CardanoLedgerApi/CardanoLedgerApi/V1" \
  "$proof_fastpath_project/.lake/packages/CardanoLedgerApi/CardanoLedgerApi/V2" \
  "$proof_fastpath_project/.lake/packages/CardanoLedgerApi/CardanoLedgerApi/V3"
cp "$project/manifest.json" "$proof_fastpath_project/manifest.json"
cat > "$proof_fastpath_project/.lake/packages/CardanoLedgerApi/CardanoLedgerApi/V1/Contexts.lean" <<'LEAN'
def txInfoWdrlToListData (xs : Withdrawals) : List Data :=
  Recursor.map x in xs with IsData.toData x

def txInfoDataToListData (xs : DatumMap) : List Data :=
  Recursor.map x in xs with IsData.toData x

def txInfoInputsToListData (xs : List TxInInfo) : List Data :=
  Recursor.map x in xs with IsData.toData x

def txInfoOutputsToListData (xs : List TxOut) : List Data :=
  Recursor.map x in xs with IsData.toData x

def txInfoDCertsToListData (xs : List DCert) : List Data :=
  Recursor.map x in xs with IsData.toData x

def txInfoSignatoriesToListData (xs : List PubKeyHash) : List Data :=
  Recursor.map x in xs with Data.B x
LEAN
cat > "$proof_fastpath_project/.lake/packages/CardanoLedgerApi/CardanoLedgerApi/V2/Contexts.lean" <<'LEAN'
def txInfoWdrlToListPairData (xs : Withdrawals) : List (Data × Data) :=
  Recursor.map x in xs with (IsData.toData x.1, Data.I x.2)

def txInfoDataToListPairData (xs : DatumMap) : List (Data × Data):=
  Recursor.map x in xs with (Data.B x.1, x.2)

def txInfoRedeemersToListPairData (xs : RedeemerMap) : List (Data × Data) :=
  Recursor.map x in xs with (IsData.toData x.1, x.2)

def txInfoInputsToListData (xs : List TxInInfo) : List Data :=
  Recursor.map x in xs with IsData.toData x

def txInfoOutputsToListData (xs : List TxOut) : List Data :=
  Recursor.map x in xs with IsData.toData x
LEAN
cat > "$proof_fastpath_project/.lake/packages/CardanoLedgerApi/CardanoLedgerApi/V3/Contexts.lean" <<'LEAN'
def withdrawalsToListPairData (xs : Withdrawals) : List (Data × Data) :=
  Recursor.map x in xs with (IsData.toData x.1, Data.I x.2)

def txInfoRedeemersToListPairData (xs : RedeemerMap) : List (Data × Data) :=
  Recursor.map x in xs with (IsData.toData x.1, x.2)

def governanceVoteMapToListPairData (xs : GovernanceVoteMap) : List (Data × Data) :=
  Recursor.map x in xs with (IsData.toData x.1, IsData.toData x.2)

def voterMapToListPairData (xs : VoterMap) : List (Data × Data) :=
  Recursor.map x in xs with (IsData.toData x.1, IsData.toData x.2)

def txInfoInputsToListData (xs : List TxInInfo) : List Data :=
  Recursor.map x in xs with IsData.toData x

def txInfoProposalProcsToListData (xs : List ProposalProcedure) : List Data :=
  Recursor.map x in xs with IsData.toData x

def txInfoTxCertsToListData (xs : List TxCert) : List Data :=
  Recursor.map x in xs with IsData.toData x
LEAN
cat > "$proof_fastpath_project/.lake/packages/Blaster/Blaster/Optimize/Rewriting/OptimizeApp.lean" <<'LEAN'
import Lean
open Lean Meta
namespace Blaster.Optimize

def optimizeAppAux (f : Expr) (args: Array Expr) : TranslateEnvT Expr := do
  let args ← reorderOperands f args
  if let some e ← optimizePropNot? f args then return e
  if let some e ← optimizePropBinary? f args then return e
  let appExpr := mkAppN f args
  if (← isResolvableType appExpr) then return (← resolveTypeAbbrev appExpr)
  return appExpr

end Blaster.Optimize
LEAN
cat > "$proof_fastpath_project/.lake/packages/Blaster/Blaster/Optimize/Hypotheses.lean" <<'LEAN'
import Lean

open Lean Meta

namespace Blaster.Optimize

abbrev UpdatedHypContext := Bool × HypothesisContext
-- flag Bool is set to true only when the context has been updated.

@[inline] partial def addHypotheses
    (e : Expr) (h : Expr) : TranslateEnvT UpdatedHypContext := do
  let hyps := (← get).optEnv.hypothesisContext
  let rec
    updateHypMap
      (h : Bool × HypothesisMap) (e : Expr) (fv : Expr) : Bool × HypothesisMap :=
        match h.2.get? e with
        | none => (true, h.2.insert e fv)
        | _ => h

    @[always_inline, inline]
    updateHypContext (h : UpdatedHypContext) (e : Expr) (fv : Expr) : UpdatedHypContext :=
      let (b, hyps) := updateHypMap (h.1, h.2.1) e fv
      (b, {h.2 with hypothesisMap := hyps})

    visit (es : List (Expr × Expr)) (h : UpdatedHypContext) : TranslateEnvT UpdatedHypContext := do
      pure h

  visit [(e, h)] (updateHypContext (false, hyps) e h)

end Blaster.Optimize
LEAN
cat > "$proof_fastpath_project/.lake/packages/Blaster/Blaster/Optimize/Rewriting/OptimizeRelational.lean" <<'LEAN'
import Lean
import Blaster.Optimize.Hypotheses

open Lean Meta
namespace Blaster.Optimize

def isOneNat (e : Expr) : Bool :=
  match isNatValue? e with
  | some 1 => true
  | _ => false

def optimizeLT (f : Expr) (args: Array Expr) : TranslateEnvT Expr := do
 if !(← isOpaqueRelational f.constName args) then return (mkAppN f args)
 if args.size != 4 then return (mkAppN f args)
 let op1 := args[2]!
 let op2 := args[3]!
 if (exprEq op1 op2) then return (← mkPropFalse)
 return mkAppN f args

end Blaster.Optimize
LEAN
cat > "$proof_fastpath_project/.lake/packages/Blaster/Blaster/Optimize/Rewriting/NormalizeMatch.lean" <<'LEAN'
import Lean

open Lean Meta

namespace Blaster.Optimize

def betaReduceRhs (alt : Expr) (altArgs : Array Expr) : Expr :=
  if altArgs.size == 0
  then getLambdaBody alt
  else Expr.beta alt altArgs

def isCtorPattern (p : Expr) : TranslateEnvT (Option (Name × Array Expr)) := do
 match p.getAppFn' with
 | Expr.const n _ =>
     match (← getConstEnvInfo n) with
     | ConstantInfo.ctorInfo info =>
         let args := p.getAppArgs
         return (n, args[info.numParams:args.size].toArray)
     | _ => return none
 | _ => return none

mutual

 private partial def mkCstLet
   (e : Expr) (t : Expr) (k : Expr → TranslateEnvT Expr) := do
   if isCstLiteral e then return (← k t) -- case: isIntNatStrCst(e)
   match e with
   | Expr.app (Expr.app (Expr.const ``Int.ofNat _) pe) =>
      mkCstLet pe t k
   | _ => throwError "fixture"

end

end Blaster.Optimize
LEAN
cat > "$proof_fastpath_project/.lake/packages/Blaster/Blaster/Smt/Translate.lean" <<'LEAN'
namespace Blaster.Smt

def Translate.main (e : Expr) (logUndetermined := true) : TranslateEnvT (Result × Expr) := do
    let e' ← addAxioms (← toPropExpr e) (← findLocalAxioms)
    let optExpr ← profileTask "Optimization" $ Optimize.main e'
    trace[Translate.optExpr] "optimized expression: {← ppExpr optExpr}"
    pure (.True, optExpr)

end Blaster.Smt
LEAN
cat > "$proof_fastpath_project/.lake/packages/Blaster/Blaster/Optimize/Basic.lean" <<'LEAN'
partial def optimizeExprAux (stack : List OptimizeStack) : TranslateEnvT Expr := do
  match stack with
  | .InitOptimizeExpr e :: i_stack =>
      match e with
      | Expr.app .. =>
          let (f, ras) := getAppFnWithArgs e
          -- check if f is a lambda term
          if f.isLambda then
            optimizeExprAux (.InitOptimizeExpr (betaLambda f ras) :: i_stack)
          else
            optimizeExprAux (.AppWaitForConst ras :: i_stack)
      | _ => throwEnvError "fixture"

  | .AppOptimizeImplicitArgs f args idx startIdx stopIdx pInfo :: xs =>
       if idx ≥ stopIdx then
         if isBlasterDiteConst f && args.size ≥ 2 then
           -- applying choice reduction to avoid optimizing unreachable arguments in Blaster.dite'
           let condOpt := .InitOptimizeExpr args[1]!
           optimizeExprAux (condOpt :: .DiteChoiceWaitForCond f args pInfo startIdx :: xs)
         else if let some mInfo ← isMatcher? f then
            -- try match reduction rule first to avoid unnecessary optimization on discriminators
            if let some r ← matchReduction? f args mInfo then
              optimizeExprAux (.InitOptimizeExpr r :: xs)
            else
              optimizeExprAux (.MatchChoiceOptimizeDiscrs f args pInfo startIdx mInfo.getFirstDiscrPos mInfo :: xs)
         else optimizeExprAux (.AppOptimizeExplicitArgs f args startIdx args.size pInfo none :: xs)
       else optimizeExprAux (.AppOptimizeImplicitArgs f args (idx + 1) startIdx stopIdx pInfo :: xs)

  | .AppOptimizeExplicitArgs f args idx stopIdx pInfo mInfo :: xs =>
       if idx ≥ stopIdx then
         if let some re ← normChoiceApplication? f args then
           optimizeExprAux (.InitOptimizeExpr re :: xs)
         else if let some argInfo := mInfo then
           match (← optimizeMatch f args argInfo xs) with
           | Sum.inr e' => return e'
           | Sum.inl stack' => optimizeExprAux stack'
         else if let some re ← reduceApp? f args then
           -- trace[Optimize.reduceApp] "application reduction {reprStr f} {reprStr args} => {reprStr re}"
           optimizeExprAux (.InitOptimizeExpr re :: xs)
         else optimizeExprAux (.InitOpaqueRecExpr f args :: xs)
       else optimizeExprAux (.AppOptimizeExplicitArgs f args (idx + 1) stopIdx pInfo mInfo :: xs)

  | .MatchChoiceOptimizeDiscrs f args pInfo startArgIdx idx mInfo :: xs =>
        if idx ≥ mInfo.getFirstAltPos then
          if let some r ← matchReduction? f args mInfo then
            optimizeExprAux (.InitOptimizeExpr r :: xs)
          else
            optimizeExprAux (.AppOptimizeExplicitArgs f args startArgIdx args.size pInfo mInfo :: xs)
        else optimizeExprAux (.InitOptimizeExpr args[idx]! :: stack)

  | _ => throwEnvError "optimizeExprAux: unexpected optimize stack continuity {reprStr stack} !!!"
LEAN

proof_fastpath_output=$(BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_PRODUCT_OPT=0 \
  BLASTER_LAKE_PROOF_FASTPATH=1 \
  LAKE="$profile_lake" \
  PROFILE_LAKE_LOG="$tmpdir/proof-fastpath-lake.log" \
  "$RUNNER" "$proof_fastpath_project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$proof_fastpath_output" "enabled CardanoLedgerApi structural TxInfo mappers:"
assert_contains "$proof_fastpath_output" "enabled Blaster theorem optimizer fast path:"
assert_contains "$proof_fastpath_output" "Blaster manifest Lake targets complete:"
proof_fastpath_opt_app=$(cat "$proof_fastpath_project/.lake/packages/Blaster/Blaster/Optimize/Rewriting/OptimizeApp.lean")
proof_fastpath_normalize_match=$(cat "$proof_fastpath_project/.lake/packages/Blaster/Blaster/Optimize/Rewriting/NormalizeMatch.lean")
proof_fastpath_hypotheses=$(cat "$proof_fastpath_project/.lake/packages/Blaster/Blaster/Optimize/Hypotheses.lean")
proof_fastpath_relational=$(cat "$proof_fastpath_project/.lake/packages/Blaster/Blaster/Optimize/Rewriting/OptimizeRelational.lean")
proof_fastpath_basic=$(cat "$proof_fastpath_project/.lake/packages/Blaster/Blaster/Optimize/Basic.lean")
proof_fastpath_translate=$(cat "$proof_fastpath_project/.lake/packages/Blaster/Blaster/Smt/Translate.lean")
proof_fastpath_v1_contexts=$(cat "$proof_fastpath_project/.lake/packages/CardanoLedgerApi/CardanoLedgerApi/V1/Contexts.lean")
proof_fastpath_v2_contexts=$(cat "$proof_fastpath_project/.lake/packages/CardanoLedgerApi/CardanoLedgerApi/V2/Contexts.lean")
proof_fastpath_v3_contexts=$(cat "$proof_fastpath_project/.lake/packages/CardanoLedgerApi/CardanoLedgerApi/V3/Contexts.lean")
assert_not_contains "$proof_fastpath_v1_contexts" "Recursor.map"
assert_not_contains "$proof_fastpath_v2_contexts" "Recursor.map"
assert_not_contains "$proof_fastpath_v3_contexts" "Recursor.map"
assert_contains "$proof_fastpath_v1_contexts" "| x :: xs => IsData.toData x :: txInfoInputsToListData xs"
assert_contains "$proof_fastpath_v1_contexts" "| x :: xs => Data.B x :: txInfoSignatoriesToListData xs"
assert_contains "$proof_fastpath_v2_contexts" "| x :: xs => (Data.B x.1, x.2) :: txInfoDataToListPairData xs"
assert_contains "$proof_fastpath_v2_contexts" "| x :: xs => IsData.toData x :: txInfoOutputsToListData xs"
assert_contains "$proof_fastpath_v3_contexts" "| x :: xs => (IsData.toData x.1, IsData.toData x.2) :: voterMapToListPairData xs"
assert_contains "$proof_fastpath_v3_contexts" "| x :: xs => IsData.toData x :: txInfoTxCertsToListData xs"
assert_contains "$proof_fastpath_opt_app" "def cabolReduceKnownCaseApp?"
assert_contains "$proof_fastpath_opt_app" "def cabolKnownToData?"
assert_contains "$proof_fastpath_opt_app" "def cabolKnownAtomicToData?"
assert_contains "$proof_fastpath_opt_app" "def cabolKnownValueToData?"
assert_contains "$proof_fastpath_opt_app" "private def cabolLedgerMkDataConstrName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV1TxInfoInputsToListDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV1TxInfoOutputsToListDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV1TxInfoDCertsToListDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV1TxInfoWdrlToListDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV1TxInfoDataToListDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV1TxInfoSignatoriesToListDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV2TxInfoInputsToListDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV2TxInfoOutputsToListDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV2TxInfoWdrlToListPairDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV2TxInfoDataToListPairDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV2TxInfoRedeemersToListPairDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV3TxInfoInputsToListDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV3TxInfoReferenceInputsToListDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV3TxInfoOutputsToListDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV3TxInfoProposalProcsToListDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV3TxInfoTxCertsToListDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV3WithdrawalsToListPairDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV3TxInfoRedeemersToListPairDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV3GovernanceVoteMapToListPairDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolV3VoterMapToListPairDataName"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolNameHasPrefix"
assert_contains "$proof_fastpath_opt_app" "private def cabolIsKnownTxInfoDataListMapper"
assert_contains "$proof_fastpath_opt_app" "private def cabolIsKnownTxInfoPairDataListMapper"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolKnownTxInfoDataListHead?"
assert_contains "$proof_fastpath_opt_app" "cabolIsNamedType ty cabolTxOutTypeName"
assert_contains "$proof_fastpath_opt_app" "cabolIsNamedType ty cabolV3TxInInfoTypeName"
assert_contains "$proof_fastpath_opt_app" "let some headData ← cabolKnownTxInfoDataListHead? head | return none"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolKnownToDataListElems?"
assert_contains "$proof_fastpath_opt_app" "let some resolvedData ← cabolKnownTxInfoDataListHead? resolved | return none"
assert_contains "$proof_fastpath_opt_app" "cabolNameHasPrefix n cabolV1TxInfoWdrlToListDataName"
assert_contains "$proof_fastpath_opt_app" "cabolNameHasPrefix n cabolV1TxInfoDataToListDataName"
assert_contains "$proof_fastpath_opt_app" "cabolNameHasPrefix n cabolV1TxInfoSignatoriesToListDataName"
assert_contains "$proof_fastpath_opt_app" "cabolNameHasPrefix n cabolV2TxInfoInputsToListDataName"
assert_contains "$proof_fastpath_opt_app" "cabolNameHasPrefix n cabolV2TxInfoWdrlToListPairDataName"
assert_contains "$proof_fastpath_opt_app" "cabolNameHasPrefix n cabolV2TxInfoDataToListPairDataName"
assert_contains "$proof_fastpath_opt_app" "cabolNameHasPrefix n cabolV2TxInfoRedeemersToListPairDataName"
assert_contains "$proof_fastpath_opt_app" "cabolNameHasPrefix n cabolV3TxInfoReferenceInputsToListDataName"
assert_contains "$proof_fastpath_opt_app" "cabolNameHasPrefix n cabolV3TxInfoOutputsToListDataName"
assert_contains "$proof_fastpath_opt_app" "cabolNameHasPrefix n cabolV3TxInfoProposalProcsToListDataName"
assert_contains "$proof_fastpath_opt_app" "cabolNameHasPrefix n cabolV3TxInfoTxCertsToListDataName"
assert_contains "$proof_fastpath_opt_app" "cabolNameHasPrefix n cabolV3WithdrawalsToListPairDataName"
assert_contains "$proof_fastpath_opt_app" "cabolNameHasPrefix n cabolV3TxInfoRedeemersToListPairDataName"
assert_contains "$proof_fastpath_opt_app" "cabolNameHasPrefix n cabolV3GovernanceVoteMapToListPairDataName"
assert_contains "$proof_fastpath_opt_app" "cabolNameHasPrefix n cabolV3VoterMapToListPairDataName"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolKnownTxInfoDataList?"
assert_contains "$proof_fastpath_opt_app" "private def cabolReduceKnownTxInfoDataListApp?"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolKnownTxInfoPairDataList?"
assert_contains "$proof_fastpath_opt_app" "def cabolReduceKnownTxInfoPairDataListApp?"
assert_contains "$proof_fastpath_opt_app" 'mkProj ``Prod 0 head'
assert_contains "$proof_fastpath_opt_app" 'mkProj ``Prod 1 head'
assert_contains "$proof_fastpath_opt_app" "private def cabolKnownCredentialToData?"
assert_contains "$proof_fastpath_opt_app" "private def cabolKnownTxOutToData?"
assert_contains "$proof_fastpath_opt_app" "private def cabolKnownTxInInfoToData?"
assert_contains "$proof_fastpath_opt_app" "private def cabolKnownTxInfoToData?"
assert_contains "$proof_fastpath_opt_app" "private def cabolKnownScriptContextToData?"
assert_contains "$proof_fastpath_opt_app" "private def cabolKnownToDataTxOutValue?"
assert_contains "$proof_fastpath_opt_app" "private def cabolKnownToDataTxInInfoResolvedValue?"
assert_contains "$proof_fastpath_opt_app" "private def cabolKnownDataMapPairs?"
assert_contains "$proof_fastpath_opt_app" "private def cabolTermSecondConstrFieldSource?"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolTermKnownTxOutValueData?"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolTermKnownTxInInfoResolvedValueData?"
assert_contains "$proof_fastpath_opt_app" "cabolKnownToDataTxOutValue? d"
assert_contains "$proof_fastpath_opt_app" "cabolKnownToDataTxInInfoResolvedValue? d"
assert_contains "$proof_fastpath_opt_app" "match cabolKnownDataMapPairs? d with"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolKnownToDataListElems?"
assert_contains "$proof_fastpath_opt_app" "def cabolReduceKnownEncodedCaseApp?"
assert_contains "$proof_fastpath_opt_app" "else if cabolHasHead d cabolLedgerMkDataConstrName then"
assert_contains "$proof_fastpath_opt_app" "else if cabolHasHead f \`\`List.casesOn && args.size == 3"
assert_contains "$proof_fastpath_opt_app" "def cabolOptimizeSuccessState?"
assert_contains "$proof_fastpath_opt_app" "def cabolOptimizeSuccessStateSimplified?"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolEvalTermSuccess"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolApplyBuiltinSuccess?"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolContinueValueSuccess?"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolContinueValueSuccess"
assert_contains "$proof_fastpath_opt_app" "match cabolContinueValueSuccess? eqs remaining stack value with"
assert_contains "$proof_fastpath_opt_app" "cabolMkIsSuccessful (cabolMkContinueValueState remaining stack value)"
assert_contains "$proof_fastpath_opt_app" "if cabolHasHead state cabolContinueValueName then"
assert_contains "$proof_fastpath_opt_app" "cabolContinueValueSuccess? eqs remaining stack value"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolResidualListCasesProp"
assert_contains "$proof_fastpath_opt_app" "some (cabolResidualListCasesProp eqs cabolDataType xs nilCase consProp)"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead b cabolBuiltinFunIfThenElseName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead frame cabolFrameRightApplicationOfValueName"
assert_contains "$proof_fastpath_opt_app" "cabolExpectedArgsNeedsQuote? eta"
assert_contains "$proof_fastpath_opt_app" "private def cabolFrameCaseScrutineeName"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolExprListGet?"
assert_contains "$proof_fastpath_opt_app" "private def cabolCaseScrutineeBoolBranch?"
assert_contains "$proof_fastpath_opt_app" "else if cabolHasHead frame cabolFrameCaseScrutineeName then"
assert_contains "$proof_fastpath_opt_app" "match frame.getAppArgs[0]?, frame.getAppArgs[1]?, cabolConstBoolOfValue? value with"
assert_contains "$proof_fastpath_opt_app" "match cabolCaseScrutineeBoolBranch? branches cond with"
assert_contains "$proof_fastpath_opt_app" "cabolEvalTermSuccess eqs remaining rest env branch"
assert_contains "$proof_fastpath_opt_app" "def cabolReduceCaseDiscriminator?"
assert_contains "$proof_fastpath_opt_app" "partial def cabolNormalizeProjectionSpine"
assert_contains "$proof_fastpath_opt_app" "partial def cabolSimplifyKnownCases"
assert_contains "$proof_fastpath_opt_app" "matchReduction? discrFn discrArgs mInfo"
assert_contains "$proof_fastpath_opt_app" "if app.hasLooseBVars then"
assert_contains "$proof_fastpath_opt_app" "if discr.hasLooseBVars then"
assert_contains "$proof_fastpath_opt_app" "if let some reduced ← cabolReduceKnownTxInfoDataListApp? discrFn discrArgs then"
assert_contains "$proof_fastpath_opt_app" "if let some reduced ← cabolReduceKnownTxInfoPairDataListApp? discrFn discrArgs then"
assert_contains "$proof_fastpath_opt_app" "if let some reduced ← cabolKnownToData? discr then"
assert_contains "$proof_fastpath_opt_app" "else if let some reduced ← cabolKnownAtomicToData? app then"
assert_contains "$proof_fastpath_opt_app" "else if let some reduced ← cabolReduceKnownTxInfoDataListApp? f args then"
assert_contains "$proof_fastpath_opt_app" "else if let some reduced ← cabolReduceKnownTxInfoPairDataListApp? f args then"
assert_contains "$proof_fastpath_opt_app" "return Expr.lam n (← cabolSimplifyKnownCases t) (← cabolSimplifyKnownCases b) bi"
assert_contains "$proof_fastpath_opt_app" "return Expr.forallE n (← cabolSimplifyKnownCases t) (← cabolSimplifyKnownCases b) bi"
assert_contains "$proof_fastpath_opt_app" "if b.hasLooseBVars then"
assert_contains "$proof_fastpath_opt_app" "if s.hasLooseBVars then"
assert_contains "$proof_fastpath_opt_app" "getUnfoldFunDef? f args"
assert_contains "$proof_fastpath_opt_app" "optimizeProjection? n idx s'"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolApplyUnitThunk?"
assert_contains "$proof_fastpath_opt_app" "cabolBoolIfThenElseName"
assert_contains "$proof_fastpath_opt_app" "def cabolKeepCaseAppCompact?"
assert_contains "$proof_fastpath_opt_app" "args.any cabolPropMotive?"
assert_contains "$proof_fastpath_opt_app" "hasEqualityHypotheses"
assert_contains "$proof_fastpath_opt_app" "hypothesisContext.equalityMap.size != 0"
assert_contains "$proof_fastpath_opt_app" "private def cabolStateTypeName"
assert_contains "$proof_fastpath_opt_app" "private def cabolRunStepsName"
assert_contains "$proof_fastpath_opt_app" "private def cabolStepName"
assert_contains "$proof_fastpath_opt_app" "private def cabolAddIntegerName"
assert_contains "$proof_fastpath_opt_app" "private def cabolSubtractIntegerName"
assert_contains "$proof_fastpath_opt_app" "private def cabolEqualsIntegerName"
assert_contains "$proof_fastpath_opt_app" "private def cabolLessThanIntegerName"
assert_contains "$proof_fastpath_opt_app" "private def cabolLessThanEqualsIntegerName"
assert_contains "$proof_fastpath_opt_app" "def cabolReducePlutusIntegerBuiltin?"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolWhnfObservedBuiltinEta?"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead b cabolBuiltinFunBDataName ||"
assert_contains "$proof_fastpath_opt_app" "partial def cabolWhnfReturnDispatchState?"
assert_contains "$proof_fastpath_opt_app" "partial def cabolReduceCekArgGuardApp?"
assert_contains "$proof_fastpath_opt_app" "partial def cabolReduceStepMatchAppWhnf?"
assert_contains "$proof_fastpath_opt_app" "partial def cabolReduceStepApp?"
assert_contains "$proof_fastpath_opt_app" "def cabolReduceRunStepsMatchIfThenElseState?"
assert_contains "$proof_fastpath_opt_app" "if !cabolRunStepsMotiveReturnsState? motive then"
assert_contains "$proof_fastpath_opt_app" "(mkAppN f (args.set! 2 thenState))"
assert_contains "$proof_fastpath_opt_app" "(mkAppN f (args.set! 2 elseState))"
assert_contains "$proof_fastpath_opt_app" "some (headBeta' (mkApp2 h fuel value))"
assert_contains "$proof_fastpath_opt_app" "some (headBeta' (mkApp2 h (mkNatLit pred) state))"
assert_contains "$proof_fastpath_opt_app" "partial def cabolReduceRunStepsMatchAppWhnf?"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolRunStepsReducerLimit : Nat := 24"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolReduceRunStepsAppOnce?"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolReduceRunStepsExprBounded?"
assert_contains "$proof_fastpath_opt_app" "cabolReduceRunStepsExprBounded? cabolRunStepsReducerLimit (mkAppN f args)"
assert_contains "$proof_fastpath_opt_app" "partial def cabolReduceRunStepsApp?"
assert_contains "$proof_fastpath_opt_app" "partial def cabolReduceEvaluateBuiltinFunctionMatchApp?"
assert_contains "$proof_fastpath_opt_app" "match ← reduceMatcher? dispatch with"
assert_contains "$proof_fastpath_opt_app" "if cabolHasHead b cabolBuiltinFunHeadListName then"
assert_contains "$proof_fastpath_opt_app" "unless tag.getPrefix == cabolName"
assert_contains "$proof_fastpath_opt_app" "| .reduced branch => return some branch"
assert_contains "$proof_fastpath_opt_app" "partial def cabolReduceEvalBuiltinApp?"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolTermKnownData?"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolEvalKnownTermValue?"
assert_contains "$proof_fastpath_opt_app" "private def cabolTermIntegerArgsWithEqualityMap?"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolKnownCekStep?"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolEvalBuiltinValue?"
assert_contains "$proof_fastpath_opt_app" "private def cabolBuiltinFunctionsListHeadListName"
assert_contains "$proof_fastpath_opt_app" "private def cabolBuiltinFunctionsListTailListName"
assert_contains "$proof_fastpath_opt_app" "private def cabolBuiltinFunctionsListNullListName"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolOptionSomeCekValue"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolKnownEmptyCekListInput?"
assert_contains "$proof_fastpath_opt_app" "partial def cabolReduceListBuiltinFunctionApp?"
assert_contains "$proof_fastpath_opt_app" "if cabolHasHead f cabolBuiltinFunctionsListHeadListName then"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead f cabolBuiltinFunctionsListNullListName"
assert_contains "$proof_fastpath_opt_app" "mkConst cabolBuiltinFunNullListName"
assert_contains "$proof_fastpath_opt_app" "some (cabolOptionSomeCekValue result)"
assert_contains "$proof_fastpath_opt_app" "partial def cabolReduceOptionCasesOnApp?"
assert_contains "$proof_fastpath_opt_app" 'cabolHasHead f ``Option.casesOn && args.size == 5'
assert_contains "$proof_fastpath_opt_app" "cabolReduceKnownOptionDiscriminator? discr"
assert_contains "$proof_fastpath_opt_app" "cabolReduceOptionCasesOnApp? stateFn stateArgs"
assert_contains "$proof_fastpath_opt_app" 'Expr.const ``OfNat.ofNat'
assert_contains "$proof_fastpath_opt_app" 'if cabolHasHead ty ``Nat then some n else none'
assert_contains "$proof_fastpath_opt_app" "Expr.mdata _ body => cabolNatLit? body"
assert_contains "$proof_fastpath_opt_app" "private def cabolFinalPairDataProjection?"
assert_contains "$proof_fastpath_opt_app" "(b values eta value : Expr) : Option Expr"
assert_contains "$proof_fastpath_opt_app" "if !cabolHasHead eta cabolExpectedBuiltinArgsOneName then"
assert_contains "$proof_fastpath_opt_app" "if oldValues.size != 0 then"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead b cabolBuiltinFunFstPairName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead b cabolBuiltinFunSndPairName"
assert_contains "$proof_fastpath_opt_app" "some (cabolMkVCon (cabolMkConstData left))"
assert_contains "$proof_fastpath_opt_app" "some (cabolMkVCon (cabolMkConstData right))"
assert_contains "$proof_fastpath_opt_app" "private def cabolFreshVBuiltinFun?"
assert_contains "$proof_fastpath_opt_app" "valueArray.size == 0 && exprEq eta (cabolMkExpectedArgs b)"
assert_contains "$proof_fastpath_opt_app" "private def cabolRightApplicationFreshBuiltinFrame?"
assert_contains "$proof_fastpath_opt_app" "private def cabolPopFreshBuiltinRightFrame?"
assert_contains "$proof_fastpath_opt_app" "private def cabolPopBank08TxInInfoCredentialPrefix?"
assert_contains "$proof_fastpath_opt_app" "cabolPopFreshBuiltinRightFrame? stack cabolBuiltinFunUnConstrDataName"
assert_contains "$proof_fastpath_opt_app" "cabolPopFreshBuiltinRightFrame? s2 cabolBuiltinFunTailListName"
assert_contains "$proof_fastpath_opt_app" "cabolPopFreshBuiltinRightFrame? s9 cabolBuiltinFunHeadListName"
assert_contains "$proof_fastpath_opt_app" "private def cabolDataConstrField?"
assert_contains "$proof_fastpath_opt_app" "private def cabolBank08TxInInfoCredentialData?"
assert_contains "$proof_fastpath_opt_app" "match ← cabolKnownToData? d with"
assert_contains "$proof_fastpath_opt_app" "cabolDataConstrField? d 1"
assert_contains "$proof_fastpath_opt_app" "cabolDataConstrField? resolvedTxOut 0"
assert_contains "$proof_fastpath_opt_app" "cabolDataConstrField? address 0"
assert_contains "$proof_fastpath_opt_app" "private def cabolReduceBank08TxInInfoCredentialReturn?"
assert_contains "$proof_fastpath_opt_app" "match cabolPopBank08TxInInfoCredentialPrefix? stack, cabolConstData? value with"
assert_contains "$proof_fastpath_opt_app" "private def cabolTermFreshBuiltinFun?"
assert_contains "$proof_fastpath_opt_app" "| some value => cabolFreshVBuiltinFun? value"
assert_contains "$proof_fastpath_opt_app" "(env term : Expr) (builtin : Name)"
assert_contains "$proof_fastpath_opt_app" "match cabolTermFreshBuiltinFun? env fn with"
assert_not_contains "$proof_fastpath_opt_app" "_env term : Expr) (builtin : Name)"
assert_not_contains "$proof_fastpath_opt_app" "match cabolTermBuiltinFun? env fn with"
assert_contains "$proof_fastpath_opt_app" "cabolRunDataListOpResidualSuccess? eqs remaining stack (mkNatLit 0) xs"
assert_contains "$proof_fastpath_opt_app" "cabolRunDataListOpResidualSuccess? eqs remaining stack (mkNatLit 1) xs"
assert_contains "$proof_fastpath_opt_app" "cabolRunPairDataListOpResidualSuccess? eqs remaining stack (mkNatLit 0) xs"
assert_contains "$proof_fastpath_opt_app" "cabolRunPairDataListOpResidualSuccess? eqs remaining stack (mkNatLit 1) xs"
assert_contains "$proof_fastpath_opt_app" "cabolRunConstListOpResidualSuccess? eqs remaining stack (mkNatLit 0) xs"
assert_contains "$proof_fastpath_opt_app" "cabolRunConstListOpResidualSuccess? eqs remaining stack (mkNatLit 1) xs"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolMkBoolIfThenElseState"
assert_contains "$proof_fastpath_opt_app" "mkApp4 (mkConst cabolBoolIfThenElseName [levelZero])"
assert_contains "$proof_fastpath_opt_app" "cabolMkBoolIfThenElseState cond"
assert_contains "$proof_fastpath_opt_app" "(cabolMkStateReturn stack trueCase)"
assert_contains "$proof_fastpath_opt_app" "(cabolMkStateReturn stack falseCase)"
assert_contains "$proof_fastpath_opt_app" "(cabolMkRunSteps semantics thenState fuel)"
assert_contains "$proof_fastpath_opt_app" "(cabolMkRunSteps semantics elseState fuel)"
assert_contains "$proof_fastpath_opt_app" "private def cabolFirstPolicyFirstToken?"
assert_contains "$proof_fastpath_opt_app" "private def cabolFirstPolicyFirstTokenAmount?"
assert_contains "$proof_fastpath_opt_app" "private def cabolKnownPairDataListCons?"
assert_contains "$proof_fastpath_opt_app" "private def cabolKnownPairDataListFirstAsset?"
assert_contains "$proof_fastpath_opt_app" "private def cabolRewriteNativeAssetAmountWithEqualityMap"
assert_contains "$proof_fastpath_opt_app" "private def cabolRewriteIntegerPairWithEqualityMap"
assert_contains "$proof_fastpath_opt_app" "private def cabolByteStringMkName"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolByteStringEmpty?"
assert_contains "$proof_fastpath_opt_app" "private def cabolDataBEmpty?"
assert_contains "$proof_fastpath_opt_app" "private def cabolTermKnownByteString?"
assert_contains "$proof_fastpath_opt_app" "private def cabolSymbolicAdaValueOfAssetElse?"
assert_contains "$proof_fastpath_opt_app" "cabolTermKnownByteString? env args[0]!"
assert_contains "$proof_fastpath_opt_app" "cabolTermUnMapDataSndPairVar?"
assert_contains "$proof_fastpath_opt_app" "cabolTermUnIDataSndPairVar?"
assert_contains "$proof_fastpath_opt_app" "cabolEqualsDataFieldVarAndExpected?"
assert_contains "$proof_fastpath_opt_app" "some (mkApp (mkConst cabolLovelaceOfName) xs)"
assert_contains "$proof_fastpath_opt_app" "match cabolSymbolicAdaValueOfAssetElse? falseTerm falseEnv xs with"
assert_contains "$proof_fastpath_opt_app" 'cabolHasHead policyPair ``Prod.mk'
assert_contains "$proof_fastpath_opt_app" "cabolHasHead policyData cabolDataBName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead tokenMapData cabolDataMapName"
assert_contains "$proof_fastpath_opt_app" "cabolExprListCons? tokenMap"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead tokenData cabolDataBName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead amountData cabolDataIName"
assert_contains "$proof_fastpath_opt_app" "amountData.getAppArgs[0]?"
assert_contains "$proof_fastpath_opt_app" "private def cabolIfThenElseDelayStack?"
assert_contains "$proof_fastpath_opt_app" "private def cabolBoundedValueOfAssetElse?"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolBoundedValueOfAssetNullListSuccess?"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead frame cabolFrameRightApplicationOfValueName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead b cabolBuiltinFunIfThenElseName"
assert_contains "$proof_fastpath_opt_app" "cabolTermDelay? falseDelay"
assert_contains "$proof_fastpath_opt_app" "cabolBuiltinFunNullListName"
assert_contains "$proof_fastpath_opt_app" "cabolBuiltinFunHeadListName"
assert_contains "$proof_fastpath_opt_app" "cabolBuiltinFunFstPairName"
assert_contains "$proof_fastpath_opt_app" "cabolBuiltinFunSndPairName"
assert_contains "$proof_fastpath_opt_app" "cabolBuiltinFunUnMapDataName"
assert_contains "$proof_fastpath_opt_app" "cabolBuiltinFunUnIDataName"
assert_contains "$proof_fastpath_opt_app" "cabolBuiltinFunEqualsDataName"
assert_contains "$proof_fastpath_opt_app" "match cabolBoundedValueOfAssetNullListSuccess? eqs remaining stack xs with"
assert_contains "$proof_fastpath_opt_app" "let a := (← rewriteUsingEqualityMap? args[0]!).getD args[0]!"
assert_contains "$proof_fastpath_opt_app" "let b := (← rewriteUsingEqualityMap? args[1]!).getD args[1]!"
assert_contains "$proof_fastpath_opt_app" "if cabolHasHead f cabolAddIntegerName then"
assert_contains "$proof_fastpath_opt_app" "cabolRewriteNativeAssetAmountWithEqualityMap eqs lhsInt"
assert_contains "$proof_fastpath_opt_app" "cabolRewriteNativeAssetAmountWithEqualityMap eqs rhsInt"
lhs_native_rewrite_count=$( { grep -oF "cabolRewriteNativeAssetAmountWithEqualityMap eqs lhsInt" <<<"$proof_fastpath_opt_app" || true; } | wc -l | tr -d ' ' )
rhs_native_rewrite_count=$( { grep -oF "cabolRewriteNativeAssetAmountWithEqualityMap eqs rhsInt" <<<"$proof_fastpath_opt_app" || true; } | wc -l | tr -d ' ' )
if [ "$lhs_native_rewrite_count" -lt 5 ]; then
  fail "expected all CEK integer builtin lhs branches to use native-asset equality rewrite"
fi
if [ "$rhs_native_rewrite_count" -lt 5 ]; then
  fail "expected all CEK integer builtin rhs branches to use native-asset equality rewrite"
fi
assert_contains "$proof_fastpath_opt_app" "private partial def cabolSuccessExpr (eqs : EqualityMap)"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolContinueValueSuccessWhnf?"
assert_contains "$proof_fastpath_opt_app" "let frame' ← cabolWhnfCekFrameDispatch frame"
assert_contains "$proof_fastpath_opt_app" "let eqs := (← get).optEnv.hypothesisContext.equalityMap"
assert_contains "$proof_fastpath_opt_app" "let state := (← rewriteUsingEqualityMap? args[0]!).getD args[0]!"
assert_contains "$proof_fastpath_opt_app" "if let some e := cabolSuccessState? eqs state then"
assert_contains "$proof_fastpath_opt_app" "if let some state' ← cabolReduceRunStepsMatchAppWhnf? stateFn stateArgs then"
assert_contains "$proof_fastpath_opt_app" "else if let some state' := cabolReduceRunStepsApp? stateFn stateArgs then"
assert_contains "$proof_fastpath_opt_app" "else if let some state' ← cabolReduceRunStepsReturnWhnfApp? stateFn stateArgs then"
assert_contains "$proof_fastpath_opt_app" "private def cabolUnderBinders"
assert_contains "$proof_fastpath_opt_app" "body.liftLooseBVars 0 n"
assert_contains "$proof_fastpath_opt_app" "cabolUnderBinders (cabolSuccessExpr eqs thenState) 1"
assert_contains "$proof_fastpath_opt_app" "cabolUnderBinders (cabolSuccessExpr eqs elseState) 1"
assert_contains "$proof_fastpath_opt_app" "cabolApply2 (cabolUnderBinders onCons 2) (mkBVar 1) (mkBVar 0)"
assert_contains "$proof_fastpath_opt_app" 'mkConst ``List.casesOn [levelOne, levelZero]'
assert_contains "$proof_fastpath_opt_app" "mkConst cabolDataCasesOnName [levelOne]"
assert_contains "$proof_fastpath_opt_app" "if cabolMotiveReturns? motive cabolStateType then"
assert_contains "$proof_fastpath_opt_app" "cabolDataCaseState"
assert_contains "$proof_fastpath_opt_app" "cabolDataListCaseState"
assert_contains "$proof_fastpath_opt_app" "cabolPairDataListCaseState"
assert_contains "$proof_fastpath_opt_app" "cabolConstListCaseState"
assert_contains "$proof_fastpath_opt_app" "if let some e ← cabolReducePlutusIntegerBuiltin? f args then return e"
assert_contains "$proof_fastpath_opt_app" "if let some e ← cabolKnownAtomicToData? (mkAppN f args) then return e"
assert_contains "$proof_fastpath_opt_app" "if let some e ← cabolReduceStepMatchAppWhnf? f args then return e"
assert_contains "$proof_fastpath_opt_app" "if let some e := cabolReduceStepApp? f args then return e"
assert_contains "$proof_fastpath_opt_app" "if let some e ← cabolReduceRunStepsMatchAppWhnf? f args then return e"
assert_contains "$proof_fastpath_opt_app" "else if let some reduced := cabolReduceRunStepsMatchIfThenElseState? f args then"
assert_contains "$proof_fastpath_opt_app" "some (cabolMkRunSteps semantics state' fuel)"
assert_contains "$proof_fastpath_opt_app" "if let some e := cabolReduceRunStepsApp? f args then return e"
assert_contains "$proof_fastpath_opt_app" "def cabolNormalizeCekDataValue?"
assert_contains "$proof_fastpath_opt_app" "def cabolNormalizeCekDataListValue?"
assert_contains "$proof_fastpath_opt_app" "private def cabolStackConsumesConstructorData?"
assert_contains "$proof_fastpath_opt_app" $'cabolHasHead b cabolBuiltinFunUnConstrDataName ||\n            cabolHasHead b cabolBuiltinFunUnMapDataName ||\n            cabolHasHead b cabolBuiltinFunUnListDataName'
assert_contains "$proof_fastpath_opt_app" "private def cabolStackConsumesListData?"
assert_contains "$proof_fastpath_opt_app" $'cabolHasHead b cabolBuiltinFunHeadListName ||\n            cabolHasHead b cabolBuiltinFunTailListName ||\n            cabolHasHead b cabolBuiltinFunNullListName'
assert_contains "$proof_fastpath_opt_app" "def cabolNormalizeCekDataListValueForStack?"
assert_contains "$proof_fastpath_opt_app" "if cabolStackConsumesConstructorData? stack then"
assert_contains "$proof_fastpath_opt_app" "match ← cabolNormalizeCekDataValue? value with"
assert_contains "$proof_fastpath_opt_app" "match ← cabolNormalizeCekDataListValueForStack? stack value with"
assert_contains "$proof_fastpath_opt_app" "match ← cabolNormalizeCekDataListValueForStack? stackNorm value' with"
assert_contains "$proof_fastpath_opt_app" "match ← cabolNormalizeCekDataListValueForStack? stack'' value' with"
assert_contains "$proof_fastpath_opt_app" "def cabolReduceRunStepsReturnWhnfApp?"
assert_contains "$proof_fastpath_opt_app" "match ← cabolReduceBank08TxInInfoCredentialReturn? stack value with"
assert_contains "$proof_fastpath_opt_app" "(cabolMkStateReturn rest value') fuel"
assert_contains "$proof_fastpath_opt_app" "if let some e ← cabolReduceRunStepsReturnWhnfApp? f args then return e"
assert_contains "$proof_fastpath_opt_app" "if let some e := cabolReduceListBuiltinFunctionApp? f args then return e"
assert_contains "$proof_fastpath_opt_app" "if let some e := cabolReduceOptionCasesOnApp? f args then return e"
assert_contains "$proof_fastpath_opt_app" "if let some e ← cabolReduceEvaluateBuiltinFunctionMatchApp? f args then return e"
assert_contains "$proof_fastpath_opt_app" "if let some e := cabolReduceEvalBuiltinApp? f args then return e"
assert_contains "$proof_fastpath_opt_app" "if let some e ← cabolReduceKnownTxInfoDataListApp? f args then return e"
assert_contains "$proof_fastpath_opt_app" "if let some e ← cabolReduceKnownTxInfoPairDataListApp? f args then return e"
assert_contains "$proof_fastpath_opt_app" "if let some e := cabolReduceKnownCaseApp? f args then return e"
assert_contains "$proof_fastpath_opt_app" "if let some e ← cabolReduceKnownEncodedCaseApp? f args then return e"
assert_contains "$proof_fastpath_opt_app" "if let some e ← cabolOptimizeSuccessStateSimplified? f args then return e"
assert_contains "$proof_fastpath_opt_app" "private def cabolReduceKnownTxInfoDataListExpr?"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolNormalizeDataListResidualState?"
assert_contains "$proof_fastpath_opt_app" "match ← cabolNormalizeDataListResidualState? state with"
assert_contains "$proof_fastpath_opt_app" "mkAppN (mkConst cabolRunDataListOpResidualName)"
assert_contains "$proof_fastpath_opt_app" "private def cabolIsKnownSignatoryDataListMapper"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolNormalizeKnownSignatoryDataList?"
assert_contains "$proof_fastpath_opt_app" "def cabolKnownMappedDataListEmpty?"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolNameHasComponent"
assert_contains "$proof_fastpath_opt_app" "private def cabolIsKnownTxInfoDataListPrivateWorkerName"
assert_contains "$proof_fastpath_opt_app" "private def cabolKnownTxInfoDataListPrivateWorkerEmpty?"
assert_contains "$proof_fastpath_opt_app" "private def cabolIsKnownTxInfoDataListExpr"
assert_contains "$proof_fastpath_opt_app" "private def cabolIsKnownTxInfoPairDataListExpr"
assert_contains "$proof_fastpath_opt_app" "def cabolKeepTxInfoSerializationAppCompact?"
assert_contains "$proof_fastpath_opt_app" "def cabolKeepCekFrameListAppCompact?"
assert_contains "$proof_fastpath_opt_app" "def cabolKeepCekEnvironmentAppCompact?"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead f cabolDataListName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead f cabolTermConstDataListName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead f cabolDataMapName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead f cabolTermConstPairDataListName"
assert_contains "$proof_fastpath_opt_app" 'cabolHasHead f ``List.cons && args.size == 3'
assert_contains "$proof_fastpath_opt_app" 'exprEq args[0]! cabolFrameType'
assert_contains "$proof_fastpath_opt_app" "cabolHasHead f cabolEnvironmentEmptyName && args.size == 0"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead f cabolEnvironmentNonEmptyName && args.size == 3"
assert_contains "$proof_fastpath_opt_app" 'cabolNameHasComponent n "go"'
assert_contains "$proof_fastpath_opt_app" 'cabolNameHasComponent n "txInfoInputsToListData"'
assert_contains "$proof_fastpath_opt_app" "args.size == 1 && cabolIsKnownTxInfoDataListPrivateWorkerName n"
assert_contains "$proof_fastpath_opt_app" "match cabolKnownTxInfoDataListPrivateWorkerEmpty? xs with"
assert_contains "$proof_fastpath_opt_app" "private def cabolKnownMappedPairDataListEmpty?"
assert_contains "$proof_fastpath_opt_app" "let xs := (cabolNormalizeKnownSignatoryDataList? xs).getD xs"
assert_contains "$proof_fastpath_opt_app" "match cabolKnownMappedDataListEmpty? xs with"
assert_contains "$proof_fastpath_opt_app" "match cabolKnownMappedPairDataListEmpty? xs with"
assert_contains "$proof_fastpath_opt_app" "remaining.hasLooseBVars || stack.hasLooseBVars"
assert_contains "$proof_fastpath_opt_app" "private def cabolFrameLeftApplicationToValueName"
assert_contains "$proof_fastpath_opt_app" "private def cabolCekValueVLamName"
assert_contains "$proof_fastpath_opt_app" "private def cabolBuiltinFunHeadListName"
assert_contains "$proof_fastpath_opt_app" "private def cabolBuiltinFunMapDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolBuiltinFunListDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolBuiltinFunIDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolBuiltinFunBDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolBuiltinFunUnConstrDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolBuiltinFunUnMapDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolBuiltinFunUnListDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolBuiltinFunAddIntegerName"
assert_contains "$proof_fastpath_opt_app" "private def cabolBuiltinFunSubtractIntegerName"
assert_contains "$proof_fastpath_opt_app" "private def cabolBuiltinFunUnIDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolBuiltinFunUnBDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolBuiltinFunMkConsName"
assert_contains "$proof_fastpath_opt_app" "private def cabolBuiltinFunConstrDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolBuiltinFunMkNilDataName"
assert_contains "$proof_fastpath_opt_app" "private def cabolRunUnMapDataResidualName"
assert_contains "$proof_fastpath_opt_app" "private def cabolPlutusEqualsDataName"
assert_contains "$proof_fastpath_opt_app" 'cabolName ["PlutusCore", "Data", "PlutusCore", "DataInternal", "equalsData"]'
assert_not_contains "$proof_fastpath_opt_app" 'cabolName ["PlutusCore", "Data", "equalsData"]'
assert_contains "$proof_fastpath_opt_app" "private def cabolIfBoundOtherwiseErrorMatch1Name"
assert_contains "$proof_fastpath_opt_app" "private def cabolExpectedBuiltinArgArgVName"
assert_contains "$proof_fastpath_opt_app" "private def cabolTermErrorName"
assert_contains "$proof_fastpath_opt_app" "private def cabolBuiltinFunLessThanIntegerName"
assert_contains "$proof_fastpath_opt_app" "match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunLessThanEqualsIntegerName"
assert_contains "$proof_fastpath_opt_app" "match cabolEvalKnownTermValueWithEqualityMap? eqs env term"
assert_contains "$proof_fastpath_opt_app" "private def cabolMkVLam"
assert_contains "$proof_fastpath_opt_app" "private def cabolVLam?"
assert_contains "$proof_fastpath_opt_app" "private def cabolExpandExpectedArgs?"
assert_contains "$proof_fastpath_opt_app" "private def cabolExpectedArgsNeedsValue?"
assert_contains "$proof_fastpath_opt_app" "match cabolTermBuiltinAppArgsByName? env term cabolBuiltinFunMapDataName"
assert_contains "$proof_fastpath_opt_app" "match cabolTermKnownPairDataList? env args[0]!"
assert_contains "$proof_fastpath_opt_app" "some (cabolMkDataMap xs)"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolEvalBuiltinSuccess?"
assert_contains "$proof_fastpath_opt_app" "(eqs : EqualityMap) (remaining stack b : Expr) (values : List Expr) : Option Expr"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead b cabolBuiltinFunMapDataName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead b cabolBuiltinFunListDataName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead b cabolBuiltinFunIDataName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead b cabolBuiltinFunBDataName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead b cabolBuiltinFunMkConsName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead b cabolBuiltinFunConstrDataName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead b cabolBuiltinFunMkNilDataName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead b cabolBuiltinFunUnMapDataName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead b cabolBuiltinFunUnListDataName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead b cabolBuiltinFunAddIntegerName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead b cabolBuiltinFunSubtractIntegerName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead b cabolBuiltinFunUnIDataName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead b cabolBuiltinFunUnBDataName"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead b cabolBuiltinFunLessThanIntegerName"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolRunUnMapDataResidualSuccess?"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolRunUnConstrDataResidualSuccess?"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolRunUnIDataResidualSuccess?"
assert_contains "$proof_fastpath_opt_app" "private partial def cabolRunUnMapDataBuiltinResidualSuccess?"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead state cabolRunUnMapDataResidualName"
assert_contains "$proof_fastpath_opt_app" "let etaView := (cabolExpandExpectedArgs? eta).getD eta"
assert_contains "$proof_fastpath_opt_app" "if !cabolExpectedArgsNeedsValue? etaView then"
assert_contains "$proof_fastpath_opt_app" "match cabolFinalPairDataProjection? b values etaView value with"
assert_contains "$proof_fastpath_opt_app" "some projected => some (cabolMkStateReturn stack projected)"
assert_contains "$proof_fastpath_opt_app" "some (cabolContinueValueSuccess eqs remaining stack projected)"
assert_contains "$proof_fastpath_opt_app" "cabolEvalBuiltinSuccess? eqs remaining stack b newValues"
assert_contains "$proof_fastpath_opt_app" "if cabolHasHead term cabolTermErrorName then"
assert_contains "$proof_fastpath_opt_app" "some (mkConst cabolStateErrorName)"
assert_contains "$proof_fastpath_opt_app" 'if cabolHasHead term cabolTermErrorName then some (mkConst ``False) else none'
assert_contains "$proof_fastpath_opt_app" "cabolHasHead f cabolIfBoundOtherwiseErrorMatch1Name && args.size == 4"
assert_contains "$proof_fastpath_opt_app" "some (headBeta' (mkApp onEmpty cabolUnitUnit))"
assert_contains "$proof_fastpath_opt_app" "some (headBeta' (mkAppN onNonEmpty #[parent, name, value]))"
assert_contains "$proof_fastpath_opt_app" "cabolHasHead frame cabolFrameLeftApplicationToValueName"
assert_contains "$proof_fastpath_opt_app" "cabolApplyBuiltinSuccess? eqs remaining rest fn value"
assert_contains "$proof_fastpath_opt_app" "cabolEvalTermSuccess eqs remaining rest (cabolMkEnvCons env name value) body"
assert_contains "$proof_fastpath_opt_app" "cabolEvalTermSuccess eqs remaining rest (cabolMkEnvCons env name argValue) body"
assert_contains "$proof_fastpath_normalize_match" 'then if isCasesOn then alt else (mkApp alt (mkConst ``Unit.unit)).headBeta'
assert_contains "$proof_fastpath_normalize_match" "private def cabolIsOfNatLiteral"
assert_contains "$proof_fastpath_normalize_match" 'Expr.const ``OfNat.ofNat'
assert_contains "$proof_fastpath_normalize_match" "isNatType ty || isIntType ty"
assert_contains "$proof_fastpath_normalize_match" "if isCstLiteral e || cabolIsOfNatLiteral e then"
assert_contains "$proof_fastpath_opt_app" "def cabolReduceRunStepsStateHeadApp?"
assert_contains "$proof_fastpath_opt_app" "match cabolReduceRunStepsStateHeadApp? state with"
assert_contains "$proof_fastpath_opt_app" "cabolReduceIfBoundOtherwiseErrorApp? stateFn stateArgs"
assert_contains "$proof_fastpath_basic" "if let some r := cabolReduceRunStepsApp? f ras then"
assert_contains "$proof_fastpath_basic" "else if let some r ← cabolReduceRunStepsReturnWhnfApp? f ras then"
assert_contains "$proof_fastpath_basic" "if let some r ← cabolReduceRunStepsMatchAppWhnf? f ras then"
assert_contains "$proof_fastpath_basic" "if let some r := cabolReduceStepApp? f ras then"
assert_contains "$proof_fastpath_basic" "if let some r ← cabolReduceStepMatchAppWhnf? f ras then"
assert_contains "$proof_fastpath_basic" "if let some r := cabolReduceListBuiltinFunctionApp? f ras then"
assert_contains "$proof_fastpath_basic" "if let some r := cabolReduceOptionCasesOnApp? f ras then"
assert_contains "$proof_fastpath_basic" "if let some r ← cabolReduceEvaluateBuiltinFunctionMatchApp? f ras then"
assert_contains "$proof_fastpath_basic" "if let some r := cabolReduceEvalBuiltinApp? f ras then"
assert_contains "$proof_fastpath_basic" "if let some r := cabolReduceKnownCaseApp? f ras then"
assert_contains "$proof_fastpath_basic" "optimizeExprAux (.InitOptimizeExpr r :: i_stack)"
assert_contains "$proof_fastpath_basic" "else if cabolKeepTxInfoSerializationAppCompact? f ras then"
assert_contains "$proof_fastpath_basic" "else if cabolKeepCekFrameListAppCompact? f ras then"
assert_contains "$proof_fastpath_basic" "else if cabolKeepCekEnvironmentAppCompact? f ras then"
assert_contains "$proof_fastpath_basic" "stackContinuity i_stack (mkAppN f ras)"
assert_contains "$proof_fastpath_basic" "else if let some r ← cabolOptimizeSuccessStateSimplified? f args then"
assert_contains "$proof_fastpath_basic" "optimizeExprAux (.InitOptimizeExpr r :: xs)"
assert_contains "$proof_fastpath_basic" "else if let some r := cabolReduceRunStepsApp? f args then"
assert_contains "$proof_fastpath_basic" "else if let some r ← cabolReduceRunStepsReturnWhnfApp? f args then"
assert_contains "$proof_fastpath_basic" "else if let some r ← cabolReduceRunStepsMatchAppWhnf? f args then"
assert_contains "$proof_fastpath_basic" "else if let some r := cabolReduceStepApp? f args then"
assert_contains "$proof_fastpath_basic" "else if let some r ← cabolReduceStepMatchAppWhnf? f args then"
assert_contains "$proof_fastpath_basic" "else if let some r := cabolReduceListBuiltinFunctionApp? f args then"
assert_contains "$proof_fastpath_basic" "else if let some r := cabolReduceOptionCasesOnApp? f args then"
assert_contains "$proof_fastpath_basic" "else if let some r ← cabolReduceEvaluateBuiltinFunctionMatchApp? f args then"
assert_contains "$proof_fastpath_basic" "else if let some r := cabolReduceEvalBuiltinApp? f args then"
assert_contains "$proof_fastpath_basic" $'else if let some r := cabolReduceListBuiltinFunctionApp? f args then\n           optimizeExprAux (.InitOptimizeExpr r :: xs)\n         else if let some r := cabolReduceOptionCasesOnApp? f args then\n           optimizeExprAux (.InitOptimizeExpr r :: xs)\n         else if let some r ← cabolReduceEvaluateBuiltinFunctionMatchApp? f args then\n           optimizeExprAux (.InitOptimizeExpr r :: xs)\n         else if let some r := cabolReduceEvalBuiltinApp? f args then\n           optimizeExprAux (.InitOptimizeExpr r :: xs)\n         else if let some r ← cabolReduceStepMatchAppWhnf? f args then\n           optimizeExprAux (.InitOptimizeExpr r :: xs)\n         else if let some r := cabolReduceStepApp? f args then\n           optimizeExprAux (.InitOptimizeExpr r :: xs)\n         else if let some r ← cabolReduceRunStepsMatchAppWhnf? f args then\n           optimizeExprAux (.InitOptimizeExpr r :: xs)\n         else if let some r := cabolReduceRunStepsApp? f args then\n           optimizeExprAux (.InitOptimizeExpr r :: xs)\n         else if let some r ← cabolReduceRunStepsReturnWhnfApp? f args then\n           optimizeExprAux (.InitOptimizeExpr r :: xs)\n         else if let some re ← reduceApp? f args then'
assert_contains "$proof_fastpath_basic" "else if let some r := cabolReduceKnownCaseApp? f args then"
assert_contains "$proof_fastpath_basic" "else if let some r ← cabolReduceKnownEncodedCaseApp? f args then"
assert_contains "$proof_fastpath_basic" "else if cabolKeepTxInfoSerializationAppCompact? f args then"
assert_contains "$proof_fastpath_basic" "else if cabolKeepCekFrameListAppCompact? f args then"
assert_contains "$proof_fastpath_basic" "else if cabolKeepCekEnvironmentAppCompact? f args then"
assert_contains "$proof_fastpath_basic" "if ← cabolKeepCaseAppCompact? f args then"
assert_contains "$proof_fastpath_basic" "stackContinuity xs (mkAppN f args)"
assert_contains "$proof_fastpath_basic" "else if let some r ← matchReduction? f args mInfo then"
assert_contains "$proof_fastpath_hypotheses" "def rewriteUsingEqualityMap?"
assert_contains "$proof_fastpath_hypotheses" "private def cabolPlutusIntegerTypeName"
assert_contains "$proof_fastpath_hypotheses" 'n == ``Nat || n == ``Int || n == cabolPlutusIntegerTypeName'
assert_contains "$proof_fastpath_hypotheses" "private def orientedHypothesisEquality?"
assert_contains "$proof_fastpath_hypotheses" "let (eqUpdated, eqs) := updateEqualityMap h.2.equalityMap e"
assert_contains "$proof_fastpath_relational" "def rewriteRelationalOperands?"
assert_contains "$proof_fastpath_relational" "rewriteUsingEqualityMap? op1"
assert_contains "$proof_fastpath_relational" "if let some (op1', op2') ← rewriteRelationalOperands? op1 op2 then"
assert_contains "$proof_fastpath_translate" "CABOL known-case sweep"
assert_contains "$proof_fastpath_translate" "toPropExpr (← instantiateMVars e)"
assert_contains "$proof_fastpath_translate" "solverOptions.onlyOptimize"
assert_contains "$proof_fastpath_translate" "pure optExpr"
assert_contains "$proof_fastpath_translate" "cabolSimplifyKnownCases optExpr"

proof_fastpath_again_output=$(BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_PRODUCT_OPT=0 \
  BLASTER_LAKE_PROOF_FASTPATH=1 \
  LAKE="$profile_lake" \
  PROFILE_LAKE_LOG="$tmpdir/proof-fastpath-again-lake.log" \
  "$RUNNER" "$proof_fastpath_project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$proof_fastpath_again_output" "BLASTER_LAKE_PROOF_FASTPATH already present:"
assert_contains "$proof_fastpath_again_output" "Blaster manifest Lake targets complete:"

smt_compat_project="$tmpdir/smt-compat-project"
mkdir -p \
  "$smt_compat_project/.lake/packages/Blaster/Blaster/Smt" \
  "$smt_compat_project/.lake/packages/Blaster/Blaster/Smt/Translate" \
  "$smt_compat_project/.lake/packages/Blaster/Blaster/Optimize"
cp "$project/manifest.json" "$smt_compat_project/manifest.json"
cat > "$smt_compat_project/.lake/packages/Blaster/Blaster/Smt/Syntax.lean" <<'LEAN'
namespace Blaster.Smt

mutual
inductive SmtAttribute where
  | Pattern
  | Qid

inductive SmtTerm where
 | AnnotatedTerm (t : SmtTerm) (annot : Array SmtAttribute)
end

mutual
@[inline] private partial def SmtAttribute.toString (a : SmtAttribute) : String :=
  match a with
  | .Pattern => ":pattern ()"
  | .Qid => ":qid q"

@[inline] private partial def SmtTerm.toString (e : SmtTerm) : String :=
   match e with
   | .AnnotatedTerm t annot =>
       let sannot := Array.foldl (fun acc a => s!"{acc} {a.toString}") "" annot
       s!"(!{t.toString} {sannot})\n"
end

end Blaster.Smt
LEAN
cat > "$smt_compat_project/.lake/packages/Blaster/Blaster/Smt/EmitCommand.lean" <<'LEAN'
namespace Blaster.Smt

def SmtTerm.emit (e : SmtTerm) : TranslateEnvT Unit := do
  match e with
   | .AnnotatedTerm t annot =>
       h.putStr "(!"
       t.emit
       h.putStr " "
       Array.forM
         (λ a => do
           h.putStr " "
           a.emit
         ) annot
       h.putStr ")\n"

end Blaster.Smt
LEAN
cat > "$smt_compat_project/.lake/packages/Blaster/Blaster/Smt/Translate/Application.lean" <<'LEAN'
import Lean
open Lean Meta Blaster.Optimize
namespace Blaster.Smt

def translateOpaqueFun (f : Expr) (n : Name) (args : Array Expr) : TranslateEnvT SmtQualifiedIdent := do
  match n with
  | ``Blaster.dite' => getOpaqueSmtEquivFun f iteSymbol
  | ``LE.le
  | ``Nat.ble => getOpaqueSmtEquivFun f leqSymbol
  | ``LT.lt =>
        if Nat.blt args.size 2 then throwEnvError "translateOpaqueFun: at least two arguments expected for Lt.lt"
        if isStringType args[0]!
        then return .SimpleIdent strLtSymbol
        else getOpaqueSmtEquivFun f ltSymbol
  | _ => throwEnvError "translateOpaqueFun: unexpected opaque operator {n}"

def generateUndeclaredFun
  (f : Expr) (s : SmtSymbol) (params : ImplicitParameters)
  (termTranslator : Expr -> TranslateEnvT SmtTerm) : TranslateEnvT Unit := do
  let pInfo ← getFunEnvInfo f
  let funType := inferUndeclFunType pInfo.type params
  Optimize.forallTelescope funType fun fvars retType => do
    let xsyms := Array.ofFn (λ f : Fin fvars.size => mkReservedSymbol s!"@x{f.val}")
    let mut pargs := (#[] : Array SortExpr)
    let mut co_quantifiers := (#[] : SortedVars)
    let ret ← translateFunLambdaParamType retType termTranslator
    declareFun s pargs ret
    if fvars.size > 0 then
      let xIds := Array.map (λ v => smtSimpleVarId v) xsyms
      let f_applyTerm := mkSimpleSmtAppN s xIds
      let forallBody ← createPredQualifierAppAux f_applyTerm retType
      let qidName := mkQid $ appendSymbol s "cstr"
      let pattern := some #[mkPattern #[f_applyTerm], qidName]
      assertTerm (mkForallTerm none co_quantifiers forallBody pattern)
    else
      assertTerm (← createPredQualifierAppAux (smtSimpleVarId s) retType)

partial def translateRecFun
  (f : Expr) (args : Array Expr)
  (termTranslator : Expr -> TranslateEnvT SmtTerm) : TranslateEnvT SmtTerm := do
  let params ← getImplicitParameters f args
  let instApp ← getInstApp f params
  match (← get).smtEnv.funInstCache.get? instApp with
  | none =>
      let Expr.const n l := f
        | throwEnvError "translateRecFun: name expression expected but got {reprStr f}"
      let ConstantInfo.defnInfo dInfo ← getConstEnvInfo n
        | throwEnvError "translateRecFun: no defnInfo for {n}"
      generateRecFunDefinitions dInfo.all l params
      let some smtId := (← get).smtEnv.funInstCache.get? instApp
        | throwEnvError "translateRecFun: instance function name expected for {reprStr instApp}"
      createAppN f (Sum.inl smtId) args termTranslator
  | some smtId =>
      createAppN f (Sum.inl smtId) args termTranslator

  where
    replaceGenericRecFun (f : Expr) (params : ImplicitParameters) (e : Expr) : Option Expr :=
      none

    generateRecFunDefinitions
      (funs : List Name) (us : List Level) (params : ImplicitParameters) : TranslateEnvT Unit := do
      let env ← get
      let mut funDefs := { (default : FunctionDefinitions) with isRec := true }
      let mut finfos := #[]
      for f in funs do
        let auxApp := mkConst f us
        let smtId ← generateFunInst auxApp params
        finfos := finfos.push (auxApp, smtId)
      for i in [:finfos.size] do
        let auxApp := finfos[i]!.1
        let smtId := finfos[i]!.2
        let instApp ← getInstApp auxApp params
        let some fbody := env.optEnv.recFunInstCache.get? instApp
          | throwEnvError "translateRecFun: function body expected for {reprStr instApp}"
        let fbody' := fbody.replace (replaceGenericRecFun auxApp params)
        let genFVars ← retrieveGenericFVars params
        funDefs ← updateFunDefinitions smtId (Expr.beta fbody' genFVars) funDefs
      defineFunctions funDefs

def translateConst
  (e : Expr) (termTranslator : Expr -> TranslateEnvT SmtTerm) : TranslateEnvT SmtTerm := do
  let Expr.const n _ := e | throwEnvError "translateConst: name expression expected but got {reprStr e}"
  match n with
  | ``false
  | ``False => return falseSmt
  | ``true
  | ``True => return trueSmt
  | ``Int.ofNat => return (← termTranslator (← Optimize.etaExpand e))
  | _ =>
    if let some r ← translateAxiomOrOpaque? n then return r
    if let some r ← translateIndTypeExpr? e termTranslator then return r
    throwEnvError "translateConst: only inductive type/opaque/recursive functions and theorems expected but got {reprStr e}"

  where
    translateAxiomOrOpaque? (n : Name) : TranslateEnvT (Option SmtTerm) := do
       return none

    translateTheorem? (n : Name) : TranslateEnvT (Option SmtTerm) := do
      return none

def translateApp
  (e : Expr) (termTranslator : Expr -> TranslateEnvT SmtTerm) : TranslateEnvT SmtTerm := do
  if isForbiddenConstExpr e then throwEnvError "unexpected name expression {reprStr e}"
  Expr.withApp e fun f args => do
    match f with
    | Expr.const n _ =>
         if let some r ← translateFullyApplied? f n args then return r
         if let some r ← translateEq? f n args then return r
         if let some r ← translateRelational? f n args then return r
         if let some r ← translateDITE? f n args then return r
         if let some r ← translateOfNat? n args then return r
         if let some r ← translateDecide? n args then return r
         if let some r ← translateMatch? f args termTranslator then return r
         if let some r ← translateExists? n args then return r
         if let some r ← translateRecFun? f n args then return r
         if let some r ← translateAppliedCtor? f n args then return r
         if let some r ← translateAxiomOrUndeclFun? f n args then return r
         if let some r ← translateTheorem n args then return r
         if let some r ← translateInductivePredicate? f n args then return r
         if let some r ← translateIndTypeExpr? e termTranslator then return r
         throwEnvError "translateApp: unexpected application {reprStr e}"
    | _ => throwEnvError "translateApp: unexpected application {reprStr e}"

  where
    translateEq? (f : Expr) (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do
      return none

    translateDITE? (f : Expr) (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do
      match n with
       | ``Blaster.dite' =>
            if args.size != 4 then
               throwEnvError "translateDITE?: unexpected partially applied dite' got {reprStr args}"
            createAppN f (← Sum.inl <$> translateOpaqueFun f n args) args termTranslator
       | _ => return none

    translateOfNat? (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do
      match n with
       | ``Int.ofNat =>
            if args.size != 1 then
               throwEnvError "translateOfNat?: exaclty one argument expected"
            termTranslator args[0]!
       | _ => return none

    translateDecide? (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do
      match n with
       | ``Blaster.decide' =>
            if args.size != 1 then
               throwEnvError "translateDecide?: unexpected partially applied {n} got {reprStr args}"
            termTranslator args[0]!
       | _ => return none

    translateRelational? (f : Expr) (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do
      match n with
       | ``BEq.beq
       | ``LE.le
       | ``LT.lt =>
            if (← isOpaqueRelational n args) then
              if args.size == 3 then
                throwEnvError "translateRelational?: unexpected partially applied {n} got {reprStr args}"
              if args.size == 2 then return (← termTranslator (← Optimize.etaExpand e))
              createAppN f (← Sum.inl <$> translateOpaqueFun f n args) args termTranslator
            else return none -- undefined fun class case
       | _ => return none

    getUndeclFunAppInst (f : Expr) (params : ImplicitParameters) : TranslateEnvT Expr := do
      let instAux ← getInstApp f params
      let genericArgs ← retrieveGenericFVars params
      mkLambdaFVars genericArgs instAux (usedOnly := true)

    translateAxiomOrUndeclFun? (f : Expr) (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do
      return none

    translateAppliedCtor? (f : Expr) (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do
      let ConstantInfo.ctorInfo info ← getConstEnvInfo n | return none
      if args.size < info.numParams + info.numFields
      then termTranslator (← Optimize.etaExpand e)
      else
        let st ← translateType termTranslator (← inferTypeEnv e)
        if info.numFields == 0 then
          return (smtQualifiedVarId (nameToSmtSymbol n) st)
        else
          createAppN f (Sum.inl $ .QualifiedIdent (nameToSmtSymbol n) st) args termTranslator

    translateFullyApplied? (f : Expr) (n : Name) (args : Array Expr) : TranslateEnvT (Option SmtTerm) := do
      return none

def translateProj
  (n : Name) (idx : Nat) (p : Expr)
  (termTranslator : Expr → TranslateEnvT SmtTerm) : TranslateEnvT SmtTerm := do
 let selectorSym := mkCtorSelectorSymbol (← getProjectionCtor n) idx
 return (mkSimpleSmtAppN selectorSym #[← termTranslator p])

end Blaster.Smt
LEAN
cat > "$smt_compat_project/.lake/packages/Blaster/Blaster/Smt/Translate/Match.lean" <<'LEAN'
import Lean
open Lean Meta Blaster.Optimize
namespace Blaster.Smt

structure MatchResult where
  iteTerm : Option SmtTerm

private partial def mkLet
  (se : SmtTerm) (p : Expr) (rhs : SmtTerm)
  (k : SmtTerm → TranslateEnvT SmtTerm) : TranslateEnvT SmtTerm := do
  match p with
  | _ =>
     let some (n, args) ← isCtorPattern p
       | throwEnvError "mkLet: unexpected pattern expression: {reprStr p}"
     if args.size == 0 then
       -- case: p = C (i.e., nullary constructor)
       k rhs
     else
       -- case: p' = C x₁ ... xₖ
       mkLetCtors n (args.size - 1) args se rhs k

private partial def mkLetCtors
  (c : Name) (idx : Nat) (args : Array Expr) (se : SmtTerm) (rhs : SmtTerm)
  (k : SmtTerm → TranslateEnvT SmtTerm) : TranslateEnvT SmtTerm := do
  let selectorTerm := mkSimpleSmtAppN (mkCtorSelectorSymbol c idx) #[se]
  if idx == 0 then
    mkLet selectorTerm args[idx]! rhs k
  else
    mkLet selectorTerm args[idx]! rhs
      fun rhs' => mkLetCtors c (idx - 1) args se rhs' k

private partial def mkCond
  (se : SmtTerm) (pp : Expr) (andTerms : Array SmtTerm)
  (termTranslator : Expr → TranslateEnvT SmtTerm) : TranslateEnvT (Array SmtTerm) := do
  let p' ← removeAndOptNamedPatternExpr pp
  match p' with
  | _ =>
     let some (n, args) ← isCtorPattern p'
       | throwEnvError "mkCond: unexpected pattern expression: {reprStr p'}"
     let mut mand := andTerms.push (mkCtorTestorTerm n se)
     for i in [:args.size] do
       let selectorTerm := mkSimpleSmtAppN (mkCtorSelectorSymbol n i) #[se]
       mand ← mkCond selectorTerm args[i]! mand termTranslator
     return mand

def translateMatchAux?
  (termTranslator : Expr → TranslateEnvT SmtTerm)
  (idx : Nat) (discrs : Array Expr) (lhs : Array Expr)
  (alt : Expr) (matchType : Expr) (acc : Option MatchResult) :
  TranslateEnvT (Option MatchResult) := do
  pure acc

/-- Translate a `match` expression to an smt if-then-else term s.t.:
-/
def translateMatch?
  (f : Expr) (args : Array Expr)
  (termTranslator : Expr → TranslateEnvT SmtTerm) : TranslateEnvT (Option SmtTerm) := do
  let some mInfo ← isMatcher? f | return none
  let some r ← matchExprRewriter mInfo args (translateMatchAux? termTranslator) | return none
  return r.iteTerm

end Blaster.Smt
LEAN
cat > "$smt_compat_project/.lake/packages/Blaster/Blaster/Smt/Translate/Quantifier.lean" <<'LEAN'
import Lean
open Lean Meta Blaster.Optimize
namespace Blaster.Smt

/-- Translate opaque sorts to their Smt counterpart.
    An error is triggered when `e` does not correspond to a name expression.
    TODO: update function when opacifying other Lean inductive types (e.g., BitVector, Char, etc).
-/
def translateOpaqueType (e : Expr) : TranslateEnvT (Option SortExpr) := do
 match e with
 | Expr.const n _ =>
    match n with
    | ``Bool => translateSmtEquivType e boolSymbol boolSort
    | ``Empty => translateEmptyType e
    | ``Int => translateSmtEquivType e intSymbol intSort
    | ``Nat => translateNatType e
    | ``PEmpty => translatePEmptyType e
    | ``String => translateSmtEquivType e stringSymbol stringSort
    | _ => return none
 | _ => throwEnvError "translateOpaqueType: name expression expected but got {reprStr e}"

partial def translateTypeAux
  (termTranslator : Expr → TranslateEnvT SmtTerm)
  (t : Expr) (topts := (default : TypeOptions)) :
  TranslateEnvT SortExpr := do
   let e := t.getAppFn
   match e with
   | Expr.const .. =>
      if let some r ← translateOpaqueType e then return r
      translateNonOpaqueType e t.getAppArgs
        (λ a b => translateTypeAux termTranslator a b)
        termTranslator topts
   | Expr.fvar v =>
      let t ← inferTypeEnv e
      if !(isTypeUniverse t) then throwEnvError "translateType: sort type expected but got {reprStr t}"
      return .SymbolSort (← typeParamNameToSmtSymbol v false)
   | Expr.sort .zero =>
        let decl ← generateSortInstDecl e
        return decl.instSort
   | Expr.sort .. => throwEnvError "translateType: unexpected sort type {reprStr e}"
   | _ => throwEnvError "translateType: type expression expected but got {reprStr e}"

def createPredQualifierAppAux'
  (st : SmtTerm) (t : Expr) (decl : IndTypeDeclaration)
  (inPredQualifier := false) : TranslateEnvT SmtTerm := do
  if decl.instInstanceSort.isNone then
    return mkSimpleSmtAppN decl.instName #[st]
  else
    let Expr.fvar v := t
         | throwEnvError "createPredQualifierAppAux: FVarExpr expected for polymorphic type but got {reprStr t}"
    return (mkSimpleSmtAppN decl.instName #[st, smtSimpleVarId (← typeParamNameToSmtSymbol v (unique := !inPredQualifier))])

def createPredQualifierAppAux (st : SmtTerm) (t : Expr) (inPredQualifier := false) : TranslateEnvT SmtTerm := do
  let some decl ← getPredicateDeclaration t
    | throwEnvError "createPredQualifierAppAux: predicate declaration expected for {reprStr t}"
  createPredQualifierAppAux' st t decl inPredQualifier

end Blaster.Smt
LEAN
cat > "$smt_compat_project/.lake/packages/Blaster/Blaster/Optimize/Env.lean" <<'LEAN'
import Lean
open Lean Meta
namespace Blaster.Optimize

partial def isGenericParam (e : Expr) : TranslateEnvT Bool := do
 match e with
 | Expr.sort .zero => return false
 | Expr.bvar _ => throwEnvError "isGenericParam: unexpected bound variable {reprStr e}"
 | Expr.mvar .. => throwEnvError "isGenericParam: unexpected meta variable {reprStr e}"
 | _ => return false

end Blaster.Optimize
LEAN
cat > "$smt_compat_project/.lake/packages/Blaster/Blaster/Optimize/Opaque.lean" <<'LEAN'
import Lean
open Lean Meta
namespace Blaster.Optimize

/-- list of types for which:
     - LT instance is guaranteed to be irrelexive, anti-symmetric and transitive.
     - LE instance is guaranteed to be reflexive, symmetric and transitive.
TODO: add other basic lean types (e.g., Char, etc)
-/
def relationalCompatibleTypes : NameHashSet :=
  List.foldr (fun c s => s.insert c) Std.HashSet.emptyWithCapacity
  [ ``Nat,
    ``Int,
    ``Bool,
    ``String
  ]

end Blaster.Optimize
LEAN

smt_compat_output=$(BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_PRODUCT_OPT=0 \
  BLASTER_LAKE_SMT_COMPAT=1 \
  LAKE="$profile_lake" \
  PROFILE_LAKE_LOG="$tmpdir/smt-compat-lake.log" \
  "$RUNNER" "$smt_compat_project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$smt_compat_output" "enabled Blaster SMT translation compatibility patch:"
assert_contains "$smt_compat_output" "Blaster manifest Lake targets complete:"
smt_compat_patch=$(cat "$smt_compat_project/.lake/packages/Blaster/Blaster/Smt/Translate/Application.lean")
smt_compat_match_patch=$(cat "$smt_compat_project/.lake/packages/Blaster/Blaster/Smt/Translate/Match.lean")
smt_compat_syntax_patch=$(cat "$smt_compat_project/.lake/packages/Blaster/Blaster/Smt/Syntax.lean")
smt_compat_emit_patch=$(cat "$smt_compat_project/.lake/packages/Blaster/Blaster/Smt/EmitCommand.lean")
assert_contains "$smt_compat_patch" '| ``ite => getOpaqueSmtEquivFun f iteSymbol'
assert_contains "$smt_compat_patch" "let retType' ← removeTypeAbbrev retType"
assert_contains "$smt_compat_patch" "createPredQualifierAppAux f_applyTerm retType'"
assert_contains "$smt_compat_patch" "createPredQualifierAppAux (smtSimpleVarId s) retType'"
assert_contains "$smt_compat_patch" "translateDefConstant?"
assert_contains "$smt_compat_patch" "let ConstantInfo.defnInfo info ← getConstEnvInfo n | return none"
assert_contains "$smt_compat_patch" "declareConst smtSym smtType"
assert_contains "$smt_compat_patch" "def cabolIsStringLikeRelationalType"
assert_contains "$smt_compat_patch" "n == cabolByteStringTypeName"
assert_contains "$smt_compat_patch" "then return .SimpleIdent strLeqSymbol"
assert_contains "$smt_compat_patch" "then return .SimpleIdent strLtSymbol"
assert_contains "$smt_compat_patch" "cabolIsStringLikeRelationalType args[0]!"
assert_contains "$smt_compat_patch" "translateITE?"
assert_contains "$smt_compat_patch" "translateITE?: unexpected partially applied ite"
assert_contains "$smt_compat_patch" '``OfNat.ofNat'
assert_contains "$smt_compat_patch" "let mut lit? : Option Nat := none"
assert_contains "$smt_compat_patch" 'Expr.const ``Int _ => return intLitSmt (Int.ofNat lit)'
assert_contains "$smt_compat_patch" 'Expr.const ``Nat _ => return natLitSmt lit'
assert_contains "$smt_compat_patch" '| ``Decidable.decide =>'
assert_contains "$smt_compat_patch" "if args.size != 2 then"
assert_contains "$smt_compat_patch" "termTranslator args[0]!"
assert_contains "$smt_compat_patch" "let some lhs := args[args.size - 2]?"
assert_contains "$smt_compat_patch" "return mkSmtAppN smtId #[← termTranslator lhs, ← termTranslator rhs]"
assert_contains "$smt_compat_patch" "if n == cabolByteStringMkName && args.size == 1 then"
assert_contains "$smt_compat_patch" "return some (← termTranslator args[0]!)"
assert_contains "$smt_compat_patch" "if n == cabolFinMkName && args.size >= info.numParams + info.numFields then"
assert_contains "$smt_compat_patch" "return some (← termTranslator args[info.numParams]!)"
assert_contains "$smt_compat_patch" "if n == cabolByteStringTypeName && idx == 0 then"
assert_contains "$smt_compat_patch" "if n == cabolFinTypeName && idx == 0 then"
assert_contains "$smt_compat_patch" "return (← termTranslator p)"
assert_contains "$smt_compat_patch" "isOpaqueExternalTypeExpr receiverType"
assert_contains "$smt_compat_patch" "Name.str n \"opaque_ctor\""
assert_contains "$smt_compat_patch" "declareFun (nameToSmtSymbol n) fieldTypes st"
assert_contains "$smt_compat_patch" "createAppN f (Sum.inl $ .SimpleIdent (nameToSmtSymbol n)) args termTranslator"
assert_contains "$smt_compat_patch" "declareFun selectorSym #[domain] range"
assert_contains "$smt_compat_patch" "updateFunInstCacheBase selectorKey (.SimpleIdent selectorSym)"
assert_contains "$smt_compat_patch" "translateUninterpretedDefApp?"
assert_contains "$smt_compat_patch" "if isForbiddenConst n then return none"
assert_contains "$smt_compat_patch" "if (← isOpaqueFun n args) then return none"
assert_contains "$smt_compat_patch" "if ← isRecursiveFun n then return none"
assert_contains "$smt_compat_patch" "return ← termTranslator (← Optimize.etaExpand e)"
assert_contains "$smt_compat_patch" "generateUndeclaredFun f s params termTranslator"
assert_contains "$smt_compat_patch" "recoverRecFunBody"
assert_contains "$smt_compat_patch" "let unsafeName := Name.str n \"_unsafe_rec\""
assert_contains "$smt_compat_patch" "generalizeRecCall (mkConst unsafeName us) params rawBody"
assert_contains "$smt_compat_patch" "cacheFunName instApp"
assert_contains "$smt_compat_patch" "Optimize.main already ran"
assert_contains "$smt_compat_patch" "let optimized := generalized"
assert_contains "$smt_compat_patch" "storeRecFunDef instApp params optimized"
assert_contains "$smt_compat_match_patch" "def cabolGetMatchInfo?"
assert_contains "$smt_compat_match_patch" "getMatcherRecInfo? n l"
assert_contains "$smt_compat_match_patch" "instantiateValueLevelParams cInfo l"
assert_contains "$smt_compat_match_patch" "updateIsMatcherCache n mInfo"
assert_contains "$smt_compat_match_patch" "let some mInfo ← cabolGetMatchInfo? f | return none"
assert_contains "$smt_compat_match_patch" "mkLet se args[0]! rhs k"
assert_contains "$smt_compat_match_patch" "mkCond se args[0]! andTerms termTranslator"
assert_contains "$smt_compat_syntax_patch" 's!"(! {t.toString} {sannot})\n"'
assert_contains "$smt_compat_emit_patch" 'h.putStr "(! "'
smt_compat_quantifier_patch=$(cat "$smt_compat_project/.lake/packages/Blaster/Blaster/Smt/Translate/Quantifier.lean")
smt_compat_env_patch=$(cat "$smt_compat_project/.lake/packages/Blaster/Blaster/Optimize/Env.lean")
smt_compat_opaque_patch=$(cat "$smt_compat_project/.lake/packages/Blaster/Blaster/Optimize/Opaque.lean")
assert_contains "$smt_compat_quantifier_patch" "def opaqueExternalTypeNames : NameHashSet :="
assert_contains "$smt_compat_quantifier_patch" "def cabolByteStringTypeName : Name :="
assert_contains "$smt_compat_quantifier_patch" "def cabolByteStringMkName : Name :="
assert_contains "$smt_compat_quantifier_patch" 'def cabolFinTypeName : Name := ``Fin'
assert_contains "$smt_compat_quantifier_patch" 'def cabolFinMkName : Name := ``Fin.mk'
assert_contains "$smt_compat_quantifier_patch" "def cabolIsFinTypeExpr"
assert_contains "$smt_compat_quantifier_patch" "def translateByteStringType"
assert_contains "$smt_compat_quantifier_patch" "def translateFinType"
assert_contains "$smt_compat_quantifier_patch" "n == cabolByteStringTypeName"
assert_contains "$smt_compat_quantifier_patch" "translateByteStringType e"
assert_contains "$smt_compat_quantifier_patch" "if cabolIsFinTypeExpr t then"
assert_contains "$smt_compat_quantifier_patch" "translateFinType t"
assert_contains "$smt_compat_quantifier_patch" 'translateNatType (mkConst ``Nat)'
assert_contains "$smt_compat_quantifier_patch" 'translateSmtEquivType (mkConst ``String) stringSymbol stringSort'
assert_contains "$smt_compat_quantifier_patch" '"CardanoLedgerApi.V3.Contexts.ScriptContext".toName'
assert_contains "$smt_compat_quantifier_patch" "def translateOpaqueExternalType"
assert_contains "$smt_compat_quantifier_patch" "definePredQualifier decl.instName #[sort] (some true)"
assert_contains "$smt_compat_quantifier_patch" "if isOpaqueExternalTypeName n then"
assert_contains "$smt_compat_quantifier_patch" "let t := headBeta' t"
assert_contains "$smt_compat_quantifier_patch" "let t ← removeTypeAbbrev (headBeta' t)"
assert_contains "$smt_compat_quantifier_patch" "if t.isForall then"
assert_contains "$smt_compat_quantifier_patch" "return (← translateArrowType t topts)"
assert_contains "$smt_compat_quantifier_patch" "let decl ← generateSortInstDecl e"
assert_contains "$smt_compat_quantifier_patch" "return trueSmt"
assert_contains "$smt_compat_quantifier_patch" "match ← getPredicateDeclaration t with"
assert_contains "$smt_compat_quantifier_patch" "| Expr.fvar _ => return trueSmt"
assert_contains "$smt_compat_env_patch" "| Expr.bvar _ => return false"
assert_contains "$smt_compat_opaque_patch" "def cabolOpaqueByteStringTypeName : Name :="
assert_contains "$smt_compat_opaque_patch" "cabolOpaqueByteStringTypeName"

smt_compat_again_output=$(BLASTER_LAKE_REUSE=0 \
  BLASTER_LAKE_PRODUCT_OPT=0 \
  BLASTER_LAKE_SMT_COMPAT=1 \
  LAKE="$profile_lake" \
  PROFILE_LAKE_LOG="$tmpdir/smt-compat-again-lake.log" \
  "$RUNNER" "$smt_compat_project" CabolBlaster.Diagnostics 2>&1)
assert_contains "$smt_compat_again_output" "BLASTER_LAKE_SMT_COMPAT already present:"
assert_contains "$smt_compat_again_output" "Blaster manifest Lake targets complete:"

if "$RUNNER" --dry-run "$project" CabolBlaster.Unknown >"$tmpdir/unknown.out" 2>&1; then
  fail "runner accepted an undeclared target override"
fi
unknown_output=$(cat "$tmpdir/unknown.out")
assert_contains "$unknown_output" "Blaster Lake target is not declared by manifest:"
assert_contains "$unknown_output" "CabolBlaster.Unknown"
assert_contains "$unknown_output" "allowed targets: CabolBlaster.Spec CabolBlaster.Obligations CabolBlaster.Theorems CabolBlaster.Diagnostics CabolBlaster.Optimize CabolBlaster"

extra_output=$(BLASTER_ALLOW_EXTRA_TARGETS=1 "$RUNNER" --dry-run "$project" CabolBlaster.Unknown)
assert_contains "$extra_output" "DRY-RUN build CabolBlaster.Unknown: lake build CabolBlaster.Unknown"

bad_project="$tmpdir/bad-project"
mkdir -p "$bad_project"
cat > "$bad_project/manifest.json" <<'JSON'
{
  "lean": {}
}
JSON

if BLASTER_RUN_DRY_RUN=1 "$RUNNER" "$bad_project" >"$tmpdir/bad.out" 2>&1; then
  fail "runner accepted a manifest without lean.buildTargets"
fi
bad_output=$(cat "$tmpdir/bad.out")
assert_contains "$bad_output" "manifest lean.buildTargets is missing or empty"

invalid_project="$tmpdir/invalid-project"
mkdir -p "$invalid_project"
printf '{bad json\n' > "$invalid_project/manifest.json"

if BLASTER_RUN_DRY_RUN=1 "$RUNNER" "$invalid_project" >"$tmpdir/invalid.out" 2>&1; then
  fail "runner accepted invalid manifest JSON"
fi
invalid_output=$(cat "$tmpdir/invalid.out")
assert_contains "$invalid_output" "invalid Blaster manifest JSON:"
if [[ "$invalid_output" == *"Traceback"* ]]; then
  fail "runner printed a Python traceback for invalid manifest JSON"
fi
if [[ "$invalid_output" == *"no Blaster Lake targets selected"* ]]; then
  fail "runner hid invalid manifest JSON behind an empty-target error"
fi

echo -e "${GREEN}✓ CABOL Blaster manifest runner${NC}"
