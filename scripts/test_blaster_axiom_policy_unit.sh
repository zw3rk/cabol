#!/usr/bin/env bash
# WO-C3 unit tests: role-aware axiom policy v2 (cabol.blaster.axiom-policy/v2)
# and the bounded live-check contract.
#
# Parse-level only: structural positives/negatives on synthetic trees, and the
# print_blaster_product_axioms.sh contract against a fake lake shim under the
# pinned BLASTER_NIX_PROOF_TOOLS resolution path. No real Lake, no Nix, no dune.
set -u

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
POLICY="$REPO_ROOT/scripts/blaster_axiom_policy.json"
CHECKER="$REPO_ROOT/scripts/check_blaster_axiom_allowlist.py"
LIVE="$REPO_ROOT/scripts/print_blaster_product_axioms.sh"
SCRATCH=$(mktemp -d "${TMPDIR:-/tmp}/blaster-axiom-policy-unit.XXXXXX")
trap 'rm -rf "$SCRATCH"' EXIT

PASS=0
FAIL=0

report() { # report <name> <expected:ok|fail> <actual-exit> <logfile>
  local name=$1 expect=$2 rc=$3 log=$4
  if [ "$expect" = ok ] && [ "$rc" -eq 0 ]; then
    PASS=$((PASS + 1)); echo "ok: $name"
  elif [ "$expect" = fail ] && [ "$rc" -ne 0 ]; then
    PASS=$((PASS + 1)); echo "ok: $name (failed as required)"
  else
    FAIL=$((FAIL + 1))
    echo "FAIL: $name (expected $expect, exit $rc)" >&2
    sed 's/^/    | /' "$log" >&2
  fi
}

run_ok() { # run_ok <name> <cmd...>
  local name=$1; shift
  "$@" >"$SCRATCH/out.log" 2>&1
  report "$name" ok $? "$SCRATCH/out.log"
}

run_fail() { # run_fail <name> <cmd...>
  local name=$1; shift
  "$@" >"$SCRATCH/out.log" 2>&1
  report "$name" fail $? "$SCRATCH/out.log"
}

grep_fail() { # grep_fail <name> <pattern> <file> — pattern MUST be present
  local name=$1 pattern=$2 file=$3
  if grep -qE "$pattern" "$file"; then
    PASS=$((PASS + 1)); echo "ok: $name"
  else
    FAIL=$((FAIL + 1)); echo "FAIL: $name (pattern missing: $pattern)" >&2
  fi
}

echo "== A. policy file + structural checker =="
run_ok "A1 checker --self-test" python3 "$CHECKER" --self-test

# A2: plain structural run consumes the policy file and names its version.
python3 "$CHECKER" >"$SCRATCH/a2.log" 2>&1
report "A2 plain structural run over real tree" ok $? "$SCRATCH/a2.log"
grep_fail "A2 plain run records the policy version" \
  "cabol.blaster.axiom-policy/v2" "$SCRATCH/a2.log"

# A3: policy file shape — version string and the five frozen roles.
python3 - "$POLICY" >"$SCRATCH/a3.log" 2>&1 <<'PY'
import json, sys
p = json.load(open(sys.argv[1]))
assert p.get("version") == "cabol.blaster.axiom-policy/v2", p.get("version")
roles = p.get("roles", {})
expected = {"product-final", "pattern-final", "pin-companion", "lift",
            "universal-lift"}
assert set(roles) == expected, set(roles)
assert "requiredDeepPinModules" in p, "missing requiredDeepPinModules"
assert "maxHeartbeats" in p and "sites" in p["maxHeartbeats"]
for role, spec in roles.items():
    assert spec.get("sorryAx") == "forbidden", role
    assert spec.get("undeclaredAxioms") == "forbidden", role
    assert "targets" in spec, role
print("policy shapes ok")
PY
report "A3 policy v2 shape (version, 5 roles, required modules, heartbeat sites)" \
  ok $? "$SCRATCH/a3.log"

# A4: tampered policy version must fail closed.
python3 - "$POLICY" "$SCRATCH/bad-policy.json" <<'PY'
import json, sys
p = json.load(open(sys.argv[1]))
p["version"] = "cabol.blaster.axiom-policy/v1-tampered"
json.dump(p, open(sys.argv[2], "w"))
PY
run_fail "A4 tampered policy version fails closed" \
  python3 "$CHECKER" --policy "$SCRATCH/bad-policy.json"

# A5-A9: synthetic tree (one bank zz) exercising required modules, deny-list
# strictness by role, and the exact heartbeat site allowlist.
make_synth_policy() { # $1 dest, $2 heartbeat json fragment for TheoremsDeep value
  python3 - "$1" "$2" <<'PY'
import json, sys
dest, hb_value = sys.argv[1], int(sys.argv[2])
kernel = ["propext", "Classical.choice", "Quot.sound"]
blast = {"names": ["Blaster.Tactic.blasterProven"]}
policy = {
    "version": "cabol.blaster.axiom-policy/v2",
    "permittedAxioms": kernel,
    "roles": {
        "product-final": {
            "targets": ["CabolBlaster.Theorems.*"],
            "sorryAx": "forbidden", "undeclaredAxioms": "forbidden",
            "blasterTacticDeps": dict(blast, mode="recorded-permitted")},
        "pattern-final": {
            "targets": ["CabolBlaster.TheoremsDeep.*"],
            "sorryAx": "forbidden", "undeclaredAxioms": "forbidden",
            "blasterTacticDeps": dict(blast, mode="forbidden")},
        "pin-companion": {
            "targets": ["CabolBlaster.PinSpec.*pin_success_to_model",
                        "CabolBlaster.PinSpecModel.*pin_success_to_model"],
            "sorryAx": "forbidden", "undeclaredAxioms": "forbidden",
            "blasterTacticDeps": dict(blast, mode="recorded-permitted")},
        "lift": {
            "targets": ["CabolBlaster.Lift.*"],
            "sorryAx": "forbidden", "undeclaredAxioms": "forbidden",
            "blasterTacticDeps": dict(blast, mode="recorded-permitted")},
        "universal-lift": {
            "targets": ["CabolBlaster.UniversalLift.*"],
            "sorryAx": "forbidden", "undeclaredAxioms": "forbidden",
            "blasterTacticDeps": dict(blast, mode="recorded-permitted")},
    },
    "requiredDeepPinModules": {
        "zz": ["PinnedConversion", "PreparedDeep", "TheoremsDeep", "Lift"],
    },
    "strictConstructiveModules": ["PinnedConversion", "PreparedDeep",
                                  "TheoremsDeep"],
    "productPathTargets": [],
    "maxHeartbeats": {
        "policy": "exact-site-allowlist",
        "sites": [{"file": "test/blaster_bankzz_deep_pin/TheoremsDeep.lean",
                   "value": hb_value}],
    },
}
json.dump(policy, open(dest, "w"), indent=2)
PY
}

SYNTH="$SCRATCH/synth"
SYN_POLICY="$SCRATCH/synth-policy.json"
make_synth_tree() { # $1 heartbeat value line inside TheoremsDeep
  rm -rf "$SYNTH"
  mkdir -p "$SYNTH/test/blaster_bankzz_deep_pin"
  local hb=$1
  printf 'theorem clean_goal (h : True) : True := by\n  exact h\n' \
    > "$SYNTH/test/blaster_bankzz_deep_pin/PinnedConversion.lean"
  printf 'theorem clean_goal (h : True) : True := by\n  exact h\n' \
    > "$SYNTH/test/blaster_bankzz_deep_pin/PreparedDeep.lean"
  printf 'set_option maxHeartbeats %s\ntheorem clean_goal (h : True) : True := by\n  exact h\n' "$hb" \
    > "$SYNTH/test/blaster_bankzz_deep_pin/TheoremsDeep.lean"
  printf 'theorem lift_goal (h : True) : True := by\n  blaster (timeout: 10)\n' \
    > "$SYNTH/test/blaster_bankzz_deep_pin/Lift.lean"
}

make_synth_tree 0
make_synth_policy "$SYN_POLICY" 0
run_ok "A5 synthetic approved-role tree passes" \
  python3 "$CHECKER" --repo-root "$SYNTH" --policy "$SYN_POLICY"

make_synth_tree 0
rm "$SYNTH/test/blaster_bankzz_deep_pin/PinnedConversion.lean"
make_synth_policy "$SYN_POLICY" 0
run_fail "A5n missing required deep-pin module fails (not optional)" \
  python3 "$CHECKER" --repo-root "$SYNTH" --policy "$SYN_POLICY"

make_synth_tree 0
printf 'axiom sneaky : Nat\ntheorem t : True := by\n  exact trivial\n' \
  > "$SYNTH/test/blaster_bankzz_deep_pin/PreparedDeep.lean"
make_synth_policy "$SYN_POLICY" 0
run_fail "A6 ^axiom declaration in required module fails" \
  python3 "$CHECKER" --repo-root "$SYNTH" --policy "$SYN_POLICY"

make_synth_tree 0
printf 'theorem t : True := by\n  sorry\n' \
  > "$SYNTH/test/blaster_bankzz_deep_pin/PreparedDeep.lean"
make_synth_policy "$SYN_POLICY" 0
run_fail "A7 sorry in required module fails" \
  python3 "$CHECKER" --repo-root "$SYNTH" --policy "$SYN_POLICY"

make_synth_tree 0
printf 'theorem t : True := by\n  blaster (timeout: 10)\n' \
  > "$SYNTH/test/blaster_bankzz_deep_pin/PreparedDeep.lean"
make_synth_policy "$SYN_POLICY" 0
run_fail "A8 blaster tactic in strict-constructive module fails" \
  python3 "$CHECKER" --repo-root "$SYNTH" --policy "$SYN_POLICY"

# A9: exact-site heartbeat allowlist — drift in both directions fails.
make_synth_tree 0
make_synth_policy "$SYN_POLICY" 4000000
run_fail "A9a stale heartbeat allowlist entry (site value changed) fails" \
  python3 "$CHECKER" --repo-root "$SYNTH" --policy "$SYN_POLICY"

make_synth_tree 0
grep -v maxHeartbeats \
  "$SYNTH/test/blaster_bankzz_deep_pin/TheoremsDeep.lean" \
  > "$SYNTH/tmp.lean" && mv "$SYNTH/tmp.lean" \
    "$SYNTH/test/blaster_bankzz_deep_pin/TheoremsDeep.lean"
make_synth_policy "$SYN_POLICY" 0
run_fail "A9b allowlisted heartbeat site removed (stale entry) fails" \
  python3 "$CHECKER" --repo-root "$SYNTH" --policy "$SYN_POLICY"

make_synth_tree 0
printf 'set_option maxHeartbeats 0\ntheorem extra (h : True) : True := by\n  exact h\n' \
  > "$SYNTH/test/blaster_bankzz_deep_pin/PreparedDeep.lean"
make_synth_policy "$SYN_POLICY" 0
run_fail "A9c unlisted maxHeartbeats site fails" \
  python3 "$CHECKER" --repo-root "$SYNTH" --policy "$SYN_POLICY"

echo "== B. live-check evaluator (synthetic #print axioms logs) =="
lc() { # lc <name> <expect> <role> <theorem> <logbody-file>
  local name=$1 expect=$2 role=$3 thm=$4 body=$5
  python3 "$CHECKER" --live-check --policy "$POLICY" --role "$role" \
    --theorem "$thm" --log "$body" >"$SCRATCH/lc.log" 2>&1
  report "$name" "$expect" $? "$SCRATCH/lc.log"
}

printf "'CabolBlaster.Theorems.thm_ok' depends on axioms: [propext, Classical.choice, Quot.sound, Blaster.Tactic.blasterProven]\n" \
  > "$SCRATCH/lc-product-ok.log"
lc "B1 product-final permits kernel axioms + recorded blasterProven" ok \
  product-final CabolBlaster.Theorems.thm_ok "$SCRATCH/lc-product-ok.log"
python3 "$CHECKER" --live-check --policy "$POLICY" --role product-final \
  --theorem CabolBlaster.Theorems.thm_ok --log "$SCRATCH/lc-product-ok.log" \
  >"$SCRATCH/lc-digest.log" 2>&1
grep_fail "B1 recorded blaster-tactic dependency is named, not hidden" \
  "Blaster.Tactic.blasterProven" "$SCRATCH/lc-digest.log"
grep_fail "B1 declarationSetDigest bound" "declarationSetDigest=[0-9a-f]{64}" \
  "$SCRATCH/lc-digest.log"
grep_fail "B1 policyVersion bound" "policyVersion=cabol.blaster.axiom-policy/v2" \
  "$SCRATCH/lc-digest.log"

cp "$SCRATCH/lc-product-ok.log" "$SCRATCH/lc-pattern-blast.log"
lc "B2 pattern-final forbids blaster-tactic dependency (strict constructive)" fail \
  pattern-final CabolBlaster.TheoremsDeep.thm_deep "$SCRATCH/lc-pattern-blast.log"

printf "'T' depends on axioms: [propext, sorryAx]\n" > "$SCRATCH/lc-sorry.log"
lc "B3 sorryAx fails" fail product-final CabolBlaster.Theorems.T "$SCRATCH/lc-sorry.log"

# Synthetic import chain: chain_top proved via imported module that leans on a
# non-allowlisted axiom — the transitive dependency must fail the gate.
printf "'CabolBlaster.Theorems.chain_top' depends on axioms: [propext, Classical.choice, Quot.sound, Synthetic.Chain.Axiom]\n" \
  > "$SCRATCH/lc-chain.log"
lc "B4 unexpected transitive axiom via synthetic import chain fails" fail \
  product-final CabolBlaster.Theorems.chain_top "$SCRATCH/lc-chain.log"

printf "info: some unrelated build line\n" > "$SCRATCH/lc-missing.log"
lc "B5 missing depends-on declaration fails" fail \
  product-final CabolBlaster.Theorems.thm_ok "$SCRATCH/lc-missing.log"

printf "'CabolBlaster.Theorems.thm_ok' depends on axioms: [propext, Classical.choi\n" \
  > "$SCRATCH/lc-partial.log"
lc "B6 partial (unterminated) axiom listing fails" fail \
  product-final CabolBlaster.Theorems.thm_ok "$SCRATCH/lc-partial.log"

printf "'CabolBlaster.Theorems.thm_clean' does not depend on any axioms\n" \
  > "$SCRATCH/lc-clean.log"
lc "B7 axiom-free theorem passes" ok \
  product-final CabolBlaster.Theorems.thm_clean "$SCRATCH/lc-clean.log"

printf "'Some.Other.Theorem' depends on axioms: [propext]\n" > "$SCRATCH/lc-other.log"
lc "B8 depends-on line for a different declaration fails" fail \
  product-final CabolBlaster.Theorems.thm_ok "$SCRATCH/lc-other.log"

lc "B9 theorem outside role target globs fails closed" fail \
  pattern-final CabolBlaster.Theorems.thm_ok "$SCRATCH/lc-product-ok.log"

printf "'CabolBlaster.Lift.lift_main' depends on axioms: [propext, Blaster.Tactic.blasterProven]\n" \
  > "$SCRATCH/lc-lift.log"
lc "B10 lift role records+permits blaster-tactic dependency" ok \
  lift CabolBlaster.Lift.lift_main "$SCRATCH/lc-lift.log"

# G2 P3-3: declaration-set parser unification — the checker dedupes repeated
# identical listings and duplicates inside one listing (same law as
# blaster_status.parse_axiom_listing), so the declarationSetDigest is the
# digest of the sorted axiom SET; only conflicting listings fail.
lc_digest() { # lc_digest <logfile> — the bound declarationSetDigest= line
  grep -oE 'declarationSetDigest=[0-9a-f]{64}' "$1" | head -1
}
expect_digest() { # expect_digest <name> <logfile> <reference-logfile>
  local name=$1 log=$2 ref=$3 d1 d2
  d1=$(lc_digest "$log")
  d2=$(lc_digest "$ref")
  if [ -n "$d1" ] && [ "$d1" = "$d2" ]; then
    PASS=$((PASS + 1)); echo "ok: $name"
  else
    FAIL=$((FAIL + 1)); echo "FAIL: $name (digest mismatch: ${d1:-none} vs ${d2:-none})" >&2
  fi
}

printf "'CabolBlaster.Theorems.thm_ok' depends on axioms: [propext, propext, Classical.choice, Quot.sound, Blaster.Tactic.blasterProven]\n" \
  > "$SCRATCH/lc-dup-in-list.log"
python3 "$CHECKER" --live-check --policy "$POLICY" --role product-final \
  --theorem CabolBlaster.Theorems.thm_ok --log "$SCRATCH/lc-dup-in-list.log" \
  >"$SCRATCH/lc-dup.log" 2>&1
report "B11 duplicate axiom inside one listing dedupes (P3-3 unified parser)" \
  ok $? "$SCRATCH/lc-dup.log"
expect_digest "B12 duplicated-listing digest equals deduped-listing digest" \
  "$SCRATCH/lc-dup.log" "$SCRATCH/lc-digest.log"

printf "'CabolBlaster.Theorems.thm_ok' depends on axioms: [propext, Classical.choice, Quot.sound, Blaster.Tactic.blasterProven]\n'CabolBlaster.Theorems.thm_ok' depends on axioms: [propext, Classical.choice, Quot.sound, Blaster.Tactic.blasterProven]\n" \
  > "$SCRATCH/lc-repeat-lines.log"
python3 "$CHECKER" --live-check --policy "$POLICY" --role product-final \
  --theorem CabolBlaster.Theorems.thm_ok --log "$SCRATCH/lc-repeat-lines.log" \
  >"$SCRATCH/lc-repeat.log" 2>&1
report "B13 repeated identical listing dedupes (P3-3 unified parser)" \
  ok $? "$SCRATCH/lc-repeat.log"
expect_digest "B14 repeated-listing digest equals single-listing digest" \
  "$SCRATCH/lc-repeat.log" "$SCRATCH/lc-digest.log"

printf "'CabolBlaster.Theorems.thm_ok' depends on axioms: [propext]\n'CabolBlaster.Theorems.thm_ok' depends on axioms: [propext, sorryAx]\n" \
  > "$SCRATCH/lc-conflict.log"
lc "B15 conflicting repeated listings still fail" fail product-final \
  CabolBlaster.Theorems.thm_ok "$SCRATCH/lc-conflict.log"

# Cross-side unification: the checker's declarationSetDigest equals the
# blaster_status digest over the same listing (the status validator re-derives
# it from the live-check log and must agree).
python3 - "$SCRIPT_DIR" "$SCRATCH/lc-digest.log" >"$SCRATCH/b16.log" 2>&1 <<'PY'
import re
import sys
sys.path.insert(0, sys.argv[1])
import blaster_status

bound = re.search(
    r"declarationSetDigest=([0-9a-f]{64})", open(sys.argv[2]).read()
).group(1)
listing = (
    "'CabolBlaster.Theorems.thm_ok' depends on axioms: "
    "[propext, Classical.choice, Quot.sound, Blaster.Tactic.blasterProven]\n"
)
_theorem, declarations = blaster_status.parse_axiom_listing(listing)
assert blaster_status.axiom_declaration_set_digest(declarations) == bound, (
    "checker declarationSetDigest != blaster_status digest (P3-3 broken)"
)
print("checker/status declarationSetDigest unified")
PY
report "B16 checker digest equals blaster_status digest" ok $? "$SCRATCH/b16.log"

echo "== C. live-check shell contract (fake lake shim, no real Lake) =="
grep_fail "C1 script runs the check under run_lake_timeout.sh" \
  "run_lake_timeout.sh" "$LIVE"
if grep -qE "command -v lake" "$LIVE"; then
  FAIL=$((FAIL + 1)); echo "FAIL: C1b bare-PATH lake probe still present" >&2
else
  PASS=$((PASS + 1)); echo "ok: C1b no bare-PATH lake resolution"
fi

all_args=(--workdir "$SCRATCH" --module CabolBlaster.Theorems --theorem thm_ok --role product-final --out "$SCRATCH/x.log")
for miss in --workdir --module --theorem --role --out; do
  args=()
  skip=0
  for a in "${all_args[@]}"; do
    if [ "$skip" -eq 1 ]; then skip=0; continue; fi
    if [ "$a" = "$miss" ]; then skip=1; continue; fi
    args+=("$a")
  done
  run_fail "C2 argv validation rejects missing $miss" bash "$LIVE" "${args[@]}"
done
# (bare-name acceptance is exercised by the fake-lake section below, where
# the workdir has the packages dir; the argv loop above only proves refusal)
run_fail "C2b unknown flag rejected" \
  bash "$LIVE" --frobnicate

FAKE_WD="$SCRATCH/fakewd"
TOOLS="$SCRATCH/tools"
mkdir -p "$FAKE_WD/.lake/packages/PlutusCore" "$FAKE_WD/CabolBlaster" "$TOOLS/bin"
cat > "$TOOLS/bin/lake" <<'SHIM'
#!/usr/bin/env bash
# fake lake: records invocation, emits canned #print axioms body
rec="${LIVECHECK_SHIM_DIR}/record"
{
  echo "argv: $*"
  echo "invoked-as: $0"
} > "$rec"
if [ -f "${LIVECHECK_WORKDIR}/CabolBlaster/PrintAxiomsLive.lean" ]; then
  echo "-- print-file:" >> "$rec"
  cat "${LIVECHECK_WORKDIR}/CabolBlaster/PrintAxiomsLive.lean" >> "$rec"
fi
cat "${LIVECHECK_SHIM_DIR}/body.txt"
exit "${LIVECHECK_SHIM_RC:-0}"
SHIM
chmod +x "$TOOLS/bin/lake"
mkdir -p "$SCRATCH/shim"
: > "$SCRATCH/shim/body.txt"

shim_case() { # shim_case <name> <expect> <role> <theorem> <rc> <body-file> [extra args...]
  local name=$1 expect=$2 role=$3 thm=$4 rc=$5 body=$6; shift 6
  mkdir -p "$SCRATCH/shim"
  cp "$body" "$SCRATCH/shim/body.txt"
  LIVECHECK_SHIM_DIR="$SCRATCH/shim" \
  LIVECHECK_WORKDIR="$FAKE_WD" \
  LIVECHECK_SHIM_RC="$rc" \
  BLASTER_NIX_PROOF_TOOLS="$TOOLS" \
    bash "$LIVE" --workdir "$FAKE_WD" --module CabolBlaster.Theorems --theorem "$thm" --role "$role" \
      --policy "$POLICY" --out "$SCRATCH/live-out.log" "$@" \
    >"$SCRATCH/live-run.log" 2>&1
  report "$name" "$expect" $? "$SCRATCH/live-run.log"
}

printf "'CabolBlaster.Theorems.thm_ok' depends on axioms: [propext, Classical.choice, Quot.sound]\n" \
  > "$SCRATCH/body-ok.log"
shim_case "C3 fake-lake success path exits 0" ok product-final \
  CabolBlaster.Theorems.thm_ok 0 "$SCRATCH/body-ok.log"
grep_fail "C3 out log carries the depends-on listing" \
  "depends on axioms" "$SCRATCH/live-out.log"
grep_fail "C3 default bound is 600s via run_lake_timeout" \
  "wall=600s" "$SCRATCH/live-out.log"
grep_fail "C3 shim was invoked through the pinned tools path" \
  "invoked-as: $TOOLS/bin/lake" "$SCRATCH/shim/record"
grep_fail "C3 print file targets the requested theorem" \
  "#print axioms CabolBlaster.Theorems.thm_ok" "$SCRATCH/shim/record"
grep_fail "C3 print file imports the theorem module" \
  "import CabolBlaster.Theorems$" "$SCRATCH/shim/record"
grep_fail "C3 summary binds declarationSetDigest" \
  "declarationSetDigest=[0-9a-f]{64}" "$SCRATCH/live-run.log"

shim_case "C4 failed lake output exits nonzero" fail product-final \
  CabolBlaster.Theorems.thm_ok 1 "$SCRATCH/body-ok.log"

: > "$SCRATCH/body-empty.log"
shim_case "C5 exit-0 output with no declaration listing fails" fail \
  product-final CabolBlaster.Theorems.thm_ok 0 "$SCRATCH/body-empty.log"

printf "'CabolBlaster.Theorems.thm_ok' depends on axioms: [propext\n" \
  > "$SCRATCH/body-partial.log"
shim_case "C6 partial listing fails" fail product-final \
  CabolBlaster.Theorems.thm_ok 0 "$SCRATCH/body-partial.log"

printf "'CabolBlaster.Theorems.thm_ok' depends on axioms: [propext, sorryAx]\n" \
  > "$SCRATCH/body-sorry.log"
shim_case "C7 sorryAx in live output fails" fail product-final \
  CabolBlaster.Theorems.thm_ok 0 "$SCRATCH/body-sorry.log"

printf "'CabolBlaster.Theorems.thm_ok' depends on axioms: [propext, Synthetic.Chain.Axiom]\n" \
  > "$SCRATCH/body-chain.log"
shim_case "C8 unexpected transitive axiom in live output fails" fail \
  product-final CabolBlaster.Theorems.thm_ok 0 "$SCRATCH/body-chain.log"

printf "'CabolBlaster.TheoremsDeep.deep_goal' depends on axioms: [propext, Blaster.Tactic.blasterProven]\n" \
  > "$SCRATCH/body-pattern-blast.log"
shim_case "C9 pattern-final live blaster dependency fails" fail \
  pattern-final CabolBlaster.TheoremsDeep.deep_goal 0 "$SCRATCH/body-pattern-blast.log"

shim_case "C10 role/target mismatch fails closed" fail product-final \
  CabolBlaster.Lift.lift_main 0 "$SCRATCH/body-ok.log"

# C11: pinned-tool law — no BLASTER_NIX_PROOF_TOOLS, no run.
env -u BLASTER_NIX_PROOF_TOOLS -u LAKE PATH="$TOOLS/bin:$PATH" \
  bash "$LIVE" --workdir "$FAKE_WD" --module CabolBlaster.Theorems --theorem CabolBlaster.Theorems.thm_ok \
    --role product-final --policy "$POLICY" --out "$SCRATCH/live-out.log" \
  >"$SCRATCH/c11.log" 2>&1
report "C11 missing BLASTER_NIX_PROOF_TOOLS fails even with lake on PATH" \
  fail $? "$SCRATCH/c11.log"
grep_fail "C11 names the pinned-tools remedy" \
  "BLASTER_NIX_PROOF_TOOLS" "$SCRATCH/c11.log"

LAKE="$TOOLS/bin/other-lake" BLASTER_NIX_PROOF_TOOLS="$TOOLS" \
  bash "$LIVE" --workdir "$FAKE_WD" --module CabolBlaster.Theorems --theorem CabolBlaster.Theorems.thm_ok \
    --role product-final --policy "$POLICY" --out "$SCRATCH/live-out.log" \
  >"$SCRATCH/c12.log" 2>&1
report "C12 LAKE not equal to pinned path fails" fail $? "$SCRATCH/c12.log"

run_fail "C13 unusable workdir (no .lake packages) fails" \
  env BLASTER_NIX_PROOF_TOOLS="$TOOLS" \
    bash "$LIVE" --workdir "$SCRATCH/nowhere" --module CabolBlaster.Theorems \
      --theorem CabolBlaster.Theorems.thm_ok --role product-final \
      --policy "$POLICY" --out "$SCRATCH/live-out.log"

echo
echo "axiom-policy unit: $PASS passed, $FAIL failed"
[ "$FAIL" -eq 0 ]
