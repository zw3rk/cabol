#!/usr/bin/env bash
# Focused Wave-11A controls for the typed Option Integer decision-DAG checker.

set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
CORE="$REPO_ROOT/test/blaster_bank09_deep_pin/DecisionDagCore.lean"
CORE_REL="test/blaster_bank09_deep_pin/DecisionDagCore.lean"
OLD_UNTYPED_COMMIT="ba4a6387e313cb694982bc7aff661409a4bd401a"
TIMEOUT="${BLASTER_DECISION_DAG_TIMEOUT_SECONDS:-120}"
SCRATCH=$(mktemp -d "${TMPDIR:-/tmp}/cabol-decision-dag-test.XXXXXX")
trap 'rm -rf "$SCRATCH"' EXIT

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

case "$TIMEOUT" in
  ''|*[!0-9]*) fail "timeout must be an integer capped at 120 seconds" ;;
esac
[ "$TIMEOUT" -le 120 ] || fail "timeout cap breach: $TIMEOUT > 120"

[ -s "$CORE" ] || fail "missing decision-DAG core"
[ -x "$REPO_ROOT/scripts/run_lake_timeout.sh" ] || fail "missing timeout wrapper"

if grep -Eq '(^|[^[:alnum:]_])(sorry|admit|axiom|unsafe|native_decide|sorryAx|blasterProven|addDeclWithoutChecking)([^[:alnum:]_]|$)' \
  "$CORE"; then
  fail "banned proof token in decision-DAG core"
fi
if grep -Eq 'CabolBlaster\.(Theorems|TheoremsDeep|PropSpecDeep|PreparedDeep)|Isolation-A' \
  "$CORE"; then
  fail "banned import or proof path in decision-DAG core"
fi
grep -q 'namespace Bank09DecisionDag' "$CORE" ||
  fail "missing public namespace"
grep -q 'def schemaVersion' "$CORE" || fail "missing schema version"
grep -q 'inductive Observation' "$CORE" || fail "missing observation API"
grep -q 'def checkCertificate' "$CORE" || fail "missing executable checker"
grep -q 'theorem checked_evaluator_agrees' "$CORE" ||
  fail "missing generic soundness theorem"
grep -q 'BindingType.optionInteger' "$CORE" ||
  fail "missing option-integer binding type mapping"
grep -q 'OptionIntegerOp.optionIntEq' "$CORE" ||
  fail "missing option-int-eq operation mapping"
grep -q 'option-integer' "$CORE" ||
  fail "missing Lane-B option-integer schema tag"
grep -q 'generic internal checker evidence only' "$CORE" ||
  fail "missing generic internal checker boundary"

mkdir -p "$SCRATCH/Bank09DecisionDag"
printf '%s\n' \
  'import Lake' \
  'open Lake DSL' \
  'package «decision_dag» where' \
  '@[default_target]' \
  'lean_lib «Bank09DecisionDag» where' >"$SCRATCH/lakefile.lean"
printf '%s\n' 'leanprover/lean4:v4.24.0' >"$SCRATCH/lean-toolchain"
cp "$CORE" "$SCRATCH/Bank09DecisionDag/Core.lean"
printf '%s\n' 'import Bank09DecisionDag.Core' >"$SCRATCH/Bank09DecisionDag.lean"

# Red evidence starts with the byte-exact historical ba4a6387 checker source,
# then applies the frozen Option-focused contract in that real namespace.
OLD_CORE="$SCRATCH/ba4a6387-DecisionDagCore.lean"
git -C "$REPO_ROOT" show "$OLD_UNTYPED_COMMIT:$CORE_REL" >"$OLD_CORE" ||
  fail "cannot materialize exact ba4a6387 checker source"
cp "$OLD_CORE" "$SCRATCH/OldRedContract.lean"
printf 'RED-PROVENANCE commit=%s source-sha256=%s bytes=%s\n' \
  "$OLD_UNTYPED_COMMIT" \
  "$(shasum -a 256 "$OLD_CORE" | cut -d ' ' -f 1)" \
  "$(wc -c < "$OLD_CORE" | tr -d ' ')"
cat >>"$SCRATCH/OldRedContract.lean" <<'LEAN'

namespace Bank09DecisionDag

def exactOptionFocusedConstant : Constant :=
  .optionInteger (some 0 : Option Int)

def exactOptionFocusedEquality
    (left right : BindingId) : BindingExpr :=
  .optionIntEq .optionIntEq left right

#check (some 0 : Option Int)

end Bank09DecisionDag
LEAN

cat >"$SCRATCH/Bank09DecisionDag/Controls.lean" <<'LEAN'
import Bank09DecisionDag.Core

open Bank09DecisionDag

def diagnostic (expectedScope : String) (certificate : Certificate) : String :=
  match validationError expectedScope certificate with
  | none => "VALID"
  | some error => "INVALID CERTIFICATE: " ++ renderCheckError error

def positiveDiagnostic : String :=
  match checkCertificate syntheticScope syntheticCertificate with
  | .ok _ => "VALID"
  | .error error => "INVALID CERTIFICATE: " ++ renderCheckError error

def sharedBindingDependencyDiagnostic : String :=
  match checkCertificate syntheticScope syntheticSharedBindingDependencyCertificate with
  | .ok _ => "SHARED-BINDING-VALID"
  | .error error => "SHARED-BINDING-INVALID: " ++ renderCheckError error

def sharedDagDiagnostic : String :=
  match checkCertificate syntheticScope syntheticSharedChildCertificate with
  | .ok _ => "SHARED-DAG-VALID"
  | .error error => "SHARED-DAG-INVALID: " ++ renderCheckError error

def laneCScopeCertificate : Certificate :=
  { syntheticCertificate with scopeId := "representative-3x2" }

def exampleObservations : ObservationEnvironment :=
  syntheticObservations (some 0) (some 0)

def unequalObservations : ObservationEnvironment :=
  syntheticObservations (some 0) (some 1)

def someNoneObservations : ObservationEnvironment :=
  syntheticObservations (some 0) none

def noneNoneObservations : ObservationEnvironment :=
  syntheticObservations none none

def evaluationDiagnostic (observations : ObservationEnvironment) : String :=
  match checkCertificate syntheticScope syntheticCertificate with
  | .error error => "INVALID CERTIFICATE: " ++ renderCheckError error
  | .ok checked =>
      match evaluateChecked checked observations with
      | some .success => "some Success"
      | some .failure => "some Error/Reject"
      | none => "none"

#eval positiveDiagnostic
#eval sharedBindingDependencyDiagnostic
#eval sharedDagDiagnostic
def positiveEvaluation : String :=
  match checkCertificate syntheticScope syntheticCertificate with
  | .error error => "INVALID CERTIFICATE: " ++ renderCheckError error
  | .ok checked =>
      match evaluateChecked checked exampleObservations with
      | some .success => "some success"
      | some .failure => "some failure"
      | none => "none"

#eval positiveEvaluation
#eval ("some0/some0", evaluationDiagnostic exampleObservations)
#eval ("some0/some1", evaluationDiagnostic unequalObservations)
#eval ("some0/none", evaluationDiagnostic someNoneObservations)
#eval ("none/none", evaluationDiagnostic noneNoneObservations)
#eval acceptTerminal.meaning
#eval rejectTerminal.meaning
#eval renderVerdict .success
#eval renderVerdict .failure
#eval laneBSchemaParityDiagnostic
#eval laneBVocabularyParityDiagnostic
#eval diagnostic syntheticScope syntheticBadRoot
#eval diagnostic syntheticScope syntheticBadSchema
#eval diagnostic syntheticScope syntheticBadScope
#eval diagnostic syntheticScope syntheticBadPayload
#eval diagnostic syntheticScope syntheticStaleRootAfterLocalRewrite
#eval diagnostic syntheticScope syntheticMissingObservation
#eval diagnostic syntheticScope syntheticTopologyFailure
#eval diagnostic syntheticScope syntheticDuplicateBinding
#eval diagnostic syntheticScope syntheticCeilingFailure
#eval diagnostic syntheticScope syntheticNodeCeilingFailure
#eval diagnostic syntheticScope syntheticTwoNodeCertificate
#eval diagnostic syntheticScope syntheticTwoNodeStaleRoot
#eval diagnostic syntheticScope syntheticSharedChildCertificate
#eval diagnostic syntheticScope syntheticBadNodeOrder
#eval diagnostic syntheticScope syntheticIllTypedOperation
#eval ("integer-predicate", diagnostic syntheticScope syntheticIntegerPredicate)
#eval diagnostic "representative-3x2" laneCScopeCertificate
#eval diagnostic syntheticScope syntheticUnusedAttackerPayments
#eval diagnostic syntheticScope syntheticRemovedAttackerPayments
#eval diagnostic syntheticScope syntheticSwappedOptionIntegerObservation
#eval diagnostic syntheticScope syntheticDecorativeUnusedBinding
#eval diagnostic syntheticScope syntheticStaleBindingCertificate
#eval diagnostic syntheticScope syntheticWrongOptionOperationCertificate
#eval diagnostic syntheticScope syntheticIntegerOperatorOptionCertificate
#eval diagnostic syntheticScope syntheticUnreachableNodeCertificate
#eval ("option-predicate", diagnostic syntheticScope syntheticOptionPredicateCertificate)
#eval ("option-eq-option-left", diagnostic syntheticScope syntheticWrongOptionOperationCertificate)
#eval ("option-eq-option-right", diagnostic syntheticScope syntheticWrongOptionOperationReverseCertificate)
#eval ("integer-op-option-left", diagnostic syntheticScope syntheticIntegerOperatorOptionCertificate)
#eval ("integer-op-option-right", diagnostic syntheticScope syntheticIntegerOperatorOptionReverseCertificate)

LEAN

{
  printf '%s\n' 'import Bank09DecisionDag.Core' '' 'open Bank09DecisionDag' ''
  sed -n '/^#print axioms /p' "$CORE"
} >"$SCRATCH/Bank09DecisionDag/Axioms.lean"

run_lean() {
  local target="$1"
  local log="$2"
  set +e
  "$REPO_ROOT/scripts/run_lake_timeout.sh" "$TIMEOUT" -- \
    lake env lean "$target" 2>&1 | tee "$log"
  local rc=${PIPESTATUS[0]}
  set -e
  return "$rc"
}

run_lake() {
  local log="$1"
  shift
  set +e
  "$REPO_ROOT/scripts/run_lake_timeout.sh" "$TIMEOUT" -- \
    lake "$@" 2>&1 | tee "$log"
  local rc=${PIPESTATUS[0]}
  set -e
  return "$rc"
}

run_expected_red() {
  local target="$1"
  local log="$2"
  set +e
  "$REPO_ROOT/scripts/run_lake_timeout.sh" "$TIMEOUT" -- \
    lake env lean "$target" 2>&1 | tee "$log"
  local rc=${PIPESTATUS[0]}
  set -e
  if [ "$rc" -eq 0 ]; then
    return 1
  fi
  return 0
}

cd "$SCRATCH"
run_lake "$SCRATCH/build.log" build Bank09DecisionDag ||
  fail "decision-DAG core build failed"
if ! run_expected_red OldRedContract.lean "$SCRATCH/red.log"; then
  fail "untyped ba4a6387 interface unexpectedly accepted Option contract"
fi
grep -Eq 'Unknown constant|unknown constructor|unknown identifier' "$SCRATCH/red.log" ||
  fail "red control did not report missing Option support"
grep -q 'optionInteger' "$SCRATCH/red.log" ||
  fail "red control did not name missing optionInteger constructor"
grep -q 'optionIntEq' "$SCRATCH/red.log" ||
  fail "red control did not name missing optionIntEq operation"
grep -q 'Option Int' "$SCRATCH/red.log" ||
  fail "red control did not mention exact Option Int contract"
run_lean Bank09DecisionDag/Controls.lean "$SCRATCH/controls.log" ||
  fail "synthetic controls failed"
run_lean Bank09DecisionDag/Axioms.lean "$SCRATCH/axioms.log" ||
  fail "axiom print module failed"

grep -q '"VALID"' "$SCRATCH/controls.log" ||
  fail "positive certificate did not validate"
grep -q '"some success"' "$SCRATCH/controls.log" ||
  fail "checked evaluator did not produce success"
grep -Fq '("some0/some0", "some Success")' "$SCRATCH/controls.log" ||
  fail "some0/some0 must evaluate to Success"
grep -Fq '("some0/some1", "some Error/Reject")' "$SCRATCH/controls.log" ||
  fail "some0/some1 must evaluate to Error/Reject"
grep -Fq '("some0/none", "some Error/Reject")' "$SCRATCH/controls.log" ||
  fail "some0/none must evaluate to Error/Reject"
grep -Fq '("none/none", "some Success")' "$SCRATCH/controls.log" ||
  fail "none/none must evaluate to Success"
grep -Fq '"LANE-B-SCHEMA-9-EXACT"' "$SCRATCH/controls.log" ||
  fail "exact Lane-B observation schema order/type parity missing"
grep -Fq '"LANE-B-VOCABULARY-EXACT-OPTION-INT-EQ-ARITY-2"' "$SCRATCH/controls.log" ||
  fail "exact Lane-B vocabulary/option-int-eq arity parity missing"
grep -q 'SHARED-BINDING-VALID' "$SCRATCH/controls.log" ||
  fail "shared-binding dependency certificate did not validate"
grep -q 'SHARED-DAG-VALID' "$SCRATCH/controls.log" ||
  fail "root-reachable shared DAG certificate did not validate"
grep -q '"INVALID CERTIFICATE: stale claimed root identity"' "$SCRATCH/controls.log" ||
  fail "transitive root diagnostic missing"
grep -q 'root identity' "$SCRATCH/controls.log" ||
  fail "root diagnostic missing"
grep -q 'schema version' "$SCRATCH/controls.log" ||
  fail "schema diagnostic missing"
grep -q 'INVALID CERTIFICATE: scope' "$SCRATCH/controls.log" ||
  fail "scope diagnostic missing"
grep -q 'stale claimed node identity' "$SCRATCH/controls.log" ||
  fail "node diagnostic missing"
grep -q 'missing required observation' "$SCRATCH/controls.log" ||
  fail "observation-boundary diagnostic missing"
grep -q 'cycle/topology violation' "$SCRATCH/controls.log" ||
  fail "topology diagnostic missing"
grep -q 'duplicate binding ID' "$SCRATCH/controls.log" ||
  fail "duplicate diagnostic missing"
grep -q 'binding ceiling breach' "$SCRATCH/controls.log" ||
  fail "ceiling diagnostic missing"
grep -q 'node ceiling' "$SCRATCH/controls.log" ||
  fail "node ceiling diagnostic missing"
grep -q 'canonical node order' "$SCRATCH/controls.log" ||
  fail "canonical ordering diagnostic missing"
grep -q 'wrong option constant/operation type' "$SCRATCH/controls.log" ||
  fail "binding type diagnostic missing"
grep -Fq '("integer-predicate", "INVALID CERTIFICATE: integer or option value used as branch predicate at node index 0")' "$SCRATCH/controls.log" ||
  fail "integer branch-predicate rejection missing"
grep -Fq '("option-predicate", "INVALID CERTIFICATE: integer or option value used as branch predicate at node index 0")' "$SCRATCH/controls.log" ||
  fail "Option branch-predicate rejection missing"
grep -q '"INVALID CERTIFICATE: scope"' "$SCRATCH/controls.log" ||
  fail "parameterized scope diagnostic missing"
grep -q '"INVALID CERTIFICATE: observation present but unused by root: attackerPayments"' \
  "$SCRATCH/controls.log" ||
  fail "attackerPayments dependency diagnostic missing"
grep -q '"INVALID CERTIFICATE: forward/dangling binding reference at index 14"' \
  "$SCRATCH/controls.log" ||
  fail "removed attackerPayments diagnostic missing"
grep -q '"INVALID CERTIFICATE: wrong option constant/operation type at index 17"' \
  "$SCRATCH/controls.log" ||
  fail "swapped option/integer diagnostic missing"
grep -q '"INVALID CERTIFICATE: decorative unused binding at index 21"' \
  "$SCRATCH/controls.log" ||
  fail "decorative binding diagnostic missing"
for labeled_control in \
  option-eq-option-left \
  option-eq-option-right \
  integer-op-option-left \
  integer-op-option-right; do
  grep -Fq "(\"$labeled_control\", \"INVALID CERTIFICATE: wrong option constant/operation type at index 22\")" \
    "$SCRATCH/controls.log" ||
    fail "symmetric typed-operation rejection missing: $labeled_control"
done
grep -q 'stale claimed binding identity' "$SCRATCH/controls.log" ||
  fail "stale binding diagnostic missing"
grep -q 'unreachable node' "$SCRATCH/controls.log" ||
  fail "unreachable-node diagnostic missing"
grep -q '^"accepted"$' "$SCRATCH/controls.log" ||
  fail "Success terminal meaning missing"
grep -q '^"rejected"$' "$SCRATCH/controls.log" ||
  fail "Error/Reject terminal meaning missing"
grep -q '^"Success"$' "$SCRATCH/controls.log" ||
  fail "Success verdict rendering missing"
grep -q '^"Error/Reject"$' "$SCRATCH/controls.log" ||
  fail "Error/Reject verdict rendering missing"

if grep -Eq 'sorryAx|blasterProven|native_decide|addDeclWithoutChecking|unsafe' \
  "$SCRATCH/controls.log" "$SCRATCH/axioms.log"; then
  fail "disallowed axiom or oracle in focused output"
fi
theorem_count=0
while IFS= read -r theorem; do
  [ -n "$theorem" ] || continue
  theorem_count=$((theorem_count + 1))
  grep -Fq "#print axioms $theorem" "$SCRATCH/Bank09DecisionDag/Axioms.lean" ||
    fail "missing axiom command for exported theorem: $theorem"
  grep -Eq "^'Bank09DecisionDag\.$theorem' (depends on axioms:|does not depend on any axioms)" \
    "$SCRATCH/axioms.log" ||
    fail "missing parsed axiom result for exported theorem: $theorem"
done < <(sed -n 's/^theorem \([A-Za-z0-9_]*\).*/\1/p' "$CORE")
axiom_result_count=$(grep -Ec \
  "^'Bank09DecisionDag\.[A-Za-z0-9_]+' (depends on axioms:|does not depend on any axioms)" \
  "$SCRATCH/axioms.log")
[ "$axiom_result_count" -eq "$theorem_count" ] ||
  fail "axiom result count mismatch: $axiom_result_count != $theorem_count"
while IFS= read -r axiom; do
  case "$axiom" in
    ''|propext|Classical.choice|Quot.sound) ;;
    *) fail "unapproved theorem axiom: $axiom" ;;
  esac
done < <(sed -n 's/.*depends on axioms: \[\(.*\)\].*/\1/p' "$SCRATCH/axioms.log" |
  tr ',' '\n' | sed 's/^ *//; s/ *$//')

echo "ok: synthetic positive, negative diagnostics, banned-token, and axiom controls"
