"""Controller-side adversarial probes for the C32 R6 candidate.

Runs independently of the lane's own unit tests. Each probe states the
acceptance obligation it targets.
"""
import importlib.util, sys, copy, json
from pathlib import Path

WT = Path("/Users/angerman/Projects/zw3rk/cabol-c32-census-cleanroom-r6-20260814")
spec = importlib.util.spec_from_file_location(
    "chk", WT / "scripts/test/family/check_family_contract_coverage.py")
chk = importlib.util.module_from_spec(spec)
sys.modules["chk"] = chk          # frozen dataclass needs the module registered
spec.loader.exec_module(chk)

fails = []
def probe(name, ok, detail=""):
    print(("PASS " if ok else "FAIL ") + name + (("  -- " + detail) if detail and not ok else ""))
    if not ok: fails.append(name)

# --- Obligation: Karda classifier is syntax-aware (R5 rejection reason) -----
K = lambda s: chk.is_karda_table("x.karda", s)
probe("karda: exact compat fixture exempt", not K('ASSERT "ben" IN SIGNERS'))
probe("karda: whitespace-normalised compat fixture exempt", not K('  ASSERT   "ben"   IN   SIGNERS  '))
probe("karda: different name is table syntax", K('ASSERT "other" IN SIGNERS'))
probe("karda: trailing token defeats exemption", K('ASSERT "ben" IN SIGNERS EXTRA'))
probe("karda: comment mentioning TABLE does not trigger", not K('# TABLE ROW SCHEMA THRESHOLD\nx: 1+1'))
probe("karda: percent comment does not trigger", not K('% ASSERT "other" IN SIGNERS\nx: 1'))
probe("karda: string containing TABLE does not trigger", not K('x: "TABLE ROW CONSTRAINT"'))
probe("karda: string containing ASSERT does not trigger", not K('x: "ASSERT foo IN SIGNERS"'))
probe("karda: identifier containing TABLE does not trigger", not K('TABLENAME: 1'))
probe("karda: identifier TABLE_X does not trigger", not K('TABLE_X: 1'))
probe("karda: mid-statement TABLE word does not trigger", not K('x: f TABLE'))
probe("karda: statement-leading TABLE triggers", K('TABLE t (a b)'))
probe("karda: leading ROW/SCHEMA/THRESHOLD/CONSTRAINT trigger",
      all(K(w + " x") for w in ("ROW", "SCHEMA", "THRESHOLD", "CONSTRAINT")))
probe("karda: SUM ( ident ) triggers", K('x: SUM ( col )'))
probe("karda: SUM of non-identifier does not trigger", not K('x: SUM ( 1 )'))
probe("karda: escaped quote keeps string intact", not K(r'x: "he said \"TABLE\" once"'))
probe("karda: real array syntax stays clean",
      not K('avg: {(+/x) % #x}\ntotal: +/prices\nok: &/ (signers = ben)'))
probe("karda: semicolon separates statements", K('x: 1; TABLE t'))
probe("karda: non-karda extension never classified", not chk.is_karda_table("x.clog", "TABLE t"))

# --- Obligation: evaluator is authority; expected labels cannot drive it ----
rows = chk.semantic_rows()
probe("semantic: 76 rows", len(rows) == 76, str(len(rows)))
probe("semantic: every observed == expected",
      all(r["observed"] == r["expected"] for r in rows),
      str([r["id"] for r in rows if r["observed"] != r["expected"]][:5]))
probe("semantic: both outcomes actually occur",
      {r["observed"] for r in rows} == {"success-unit", "validator-failure"})
abi = chk.abi_rows()
probe("abi: 54 rows all validator-failure",
      len(abi) == 54 and all(r["observed"] == "validator-failure" for r in abi))

# Every declared base must genuinely evaluate to success.
base_ok = True
for variant_entry in chk.VARIANTS:
    policy, variant = variant_entry.split(":")
    base = chk.BASE_FOR_VARIANT[variant]
    if chk.evaluate(policy, variant, copy.deepcopy(chk.BASES[base])) != "success-unit":
        base_ok = False; print("   base not accepting:", variant_entry)
probe("bases: all 9 variant bases genuinely accept", base_ok)

# --- Obligation: semantic root binds inputs/outcomes/policies/ABI ----------
chk.semantic_root = lambda: chk.root_bundle()["semantic_root"]
actual = chk.semantic_root()
probe("root: constant matches recomputation", actual == chk.EXPECTED_SEMANTIC_ROOT, str(actual))

def root_changes_when(mutate, label):
    """Mutate module state; the lock must either move the root or hard-fail."""
    before = chk.semantic_root()
    undo = mutate()
    try:
        after = chk.semantic_root()
        detected, how = (after != before), "root moved"
    except ValueError as exc:
        detected, how = True, f"hard fail ({exc})"
    finally:
        undo()
    probe(f"lock: detects {label} [{how}]", detected)
    probe("lock: restored after " + label, chk.semantic_root() == before)

# 1. expected-label flip with unchanged input
def flip_label():
    case = chk.CASES[0]                     # fc00-accept, expected success-unit
    old = case.expected
    flipped = "validator-failure" if old == "success-unit" else "success-unit"
    object.__setattr__(case, "expected", flipped)   # Case is a frozen dataclass
    return lambda: object.__setattr__(case, "expected", old)
root_changes_when(flip_label, "expected-label flip")

# 2. frozen policy constant mutation (FC03 authorized set)
def mutate_authorized():
    old = chk.AUTHORIZED_SET
    chk.AUTHORIZED_SET = ("a1", "a2", "other")
    return lambda: setattr(chk, "AUTHORIZED_SET", old)
root_changes_when(mutate_authorized, "authorized-set mutation")

# 3. policy description mutation
def mutate_policy_text():
    old = json.loads(json.dumps(chk.POLICIES))
    key = next(iter(chk.POLICIES))
    entry = chk.POLICIES[key]
    field = next(k for k, v in entry.items() if isinstance(v, str))
    entry[field] = entry[field] + " (tampered)"
    return lambda: chk.POLICIES.update(old)
root_changes_when(mutate_policy_text, "policy-description mutation")

# 4. base input mutation
def mutate_base():
    old = copy.deepcopy(chk.BASES["FC07"])
    chk.BASES["FC07"] = copy.deepcopy(old)
    chk.put(chk.BASES["FC07"], chk.SIGNERS_PATH, chk.L())
    return lambda: chk.BASES.__setitem__("FC07", old)
root_changes_when(mutate_base, "base-input mutation")

# --- Obligation: evaluator logic is load-bearing (policy conjuncts) --------
# Weaken FC03 threshold: the census must stop agreeing with itself.
import types
orig_eval = chk.evaluate
def weakened(policy, variant, raw):
    if policy == "FC03":
        try:
            tx, redeemer, script = chk.parse_context(raw)
            return "success-unit"          # accept everything
        except Exception:
            return "validator-failure"
    return orig_eval(policy, variant, raw)
chk.evaluate = weakened
try:
    rows2 = chk.semantic_rows()
    mismatches = [r["id"] for r in rows2 if r["observed"] != r["expected"]]
    probe("evaluator: weakening FC03 breaks agreement", len(mismatches) > 0, "no mismatch")
finally:
    chk.evaluate = orig_eval

print()
print("FAILURES:", fails if fails else "none")
sys.exit(1 if fails else 0)
