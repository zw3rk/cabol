#!/usr/bin/env bash
# Always-on structural Blaster product integrity (no Lake / lake-cache required).
set -euo pipefail
SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
SCRATCH=${1:-${CABOL_PRODUCT_INTEGRITY_SCRATCH:-${TMPDIR:-/tmp}/cabol-product-integrity}}
mkdir -p "$SCRATCH"

echo "== axiom allowlist =="
python3 "$REPO_ROOT/scripts/check_blaster_axiom_allowlist.py" --self-test \
  | tee "$SCRATCH/axiom-self-test.log"
python3 "$REPO_ROOT/scripts/check_blaster_axiom_allowlist.py" \
  | tee "$SCRATCH/axiom-check.log"

echo "== productize script hygiene =="
PATCH="$REPO_ROOT/scripts/patch_blaster_optimize_product.py"
if grep -qF '/Users/angerman' "$PATCH"; then
  echo "FAIL: absolute /Users/angerman path in productize" >&2
  exit 1
fi
python3 - <<'PY' "$PATCH" | tee "$SCRATCH/product-complete-unit.log"
import importlib.util, re, sys
from pathlib import Path
spec = importlib.util.spec_from_file_location("p", sys.argv[1])
m = importlib.util.module_from_spec(spec)
spec.loader.exec_module(m)
opts_stale = "optimizeBudget : Nat := 0\nuseLocalRewriteCache : Bool := false\n"
env_stale = """
rootRewriteCache : RewriteCacheMap
def classifyOptimizeCacheTier (a : Expr) : TranslateEnvT OptimizeCacheTier := do
  if !a.hasFVar then
    return .global
  else if (← allFVarsInRoot a) then
    return .root
  else if (← isGlobalContext) then
    return .global
"""
basic_ok = "cabolOptTickBudget\noptimizeTransitionCount\n"
opts_ok = opts_stale + "useRootRewriteCache : Bool := false\n"
env_ok = """
rootRewriteCache : RewriteCacheMap
def classifyOptimizeCacheTier (a : Expr) : TranslateEnvT OptimizeCacheTier := do
  if !a.hasFVar then
    return .global
  else if (← get).optEnv.options.solverOptions.useRootRewriteCache && (← allFVarsInRoot a) then
    return .root
  else if (← isGlobalContext) then
    return .global
useLocalRewriteCache
solverOptions.useRootRewriteCache
"""
env_third = """
rootRewriteCache : RewriteCacheMap
def classifyOptimizeCacheTier (a : Expr) : TranslateEnvT OptimizeCacheTier := do
  if !a.hasFVar then
    return .global
  else if (← allFVarsInRoot a) then
    if (← get).optEnv.options.solverOptions.useRootRewriteCache then
      return .root
    else
      return .none
  else if (← isGlobalContext) then
    return .global
useLocalRewriteCache
solverOptions.useRootRewriteCache
"""
assert not m.product_complete(opts_stale + "useRootRewriteCache : Bool := false\n", env_stale, basic_ok)
assert not m.product_complete(opts_ok, env_third, basic_ok), "third-mode must fail product_complete"
assert m.classifier_is_third_mode(env_third)
assert m.product_complete(opts_ok, env_ok, basic_ok)
up = m.force_upgrade_classifier(env_stale)
assert m.classifier_is_fallthrough_gated(up)
up3 = m.force_upgrade_classifier(env_third)
assert m.classifier_is_fallthrough_gated(up3)
assert not m.classifier_is_third_mode(up3)
print("ok: product_complete rejects uncond+third-mode; force_upgrade fall-through")
PY

echo "== generator heartbeats finite (scans every src/blaster*.ml; facade-honest) =="
# src/blaster_gen.ml is a facade (`include Blaster_scaffold_internal`); the
# heartbeat emissions live in the real generator sources. Scan every
# src/blaster*.ml so further splits stay honest, and require the large finite
# product cap while forbidding maxHeartbeats 0 anywhere in generator sources.
python3 - "$REPO_ROOT" "$SCRATCH" <<'PY' | tee "$SCRATCH/generator-heartbeats.log"
import re, shutil, sys
from pathlib import Path

root = Path(sys.argv[1])
scratch = Path(sys.argv[2])
hb = re.compile(r"set_option\s+maxHeartbeats\s+(\d+)")
PRODUCT_CAP = 80000000

def rel(p):
    try:
        return str(p.relative_to(root))
    except ValueError:
        return str(p)

def scan(files):
    """Heartbeat policy over generator sources: every
    `set_option maxHeartbeats N` emission must be finite (N != 0), and the
    large finite product cap must be present at least once. Returns
    (ok, failure_msgs, finite_emissions_per_file)."""
    msgs = []
    finite = {}
    big = 0
    for f in files:
        text = f.read_text(encoding="utf-8")
        for m in hb.finditer(text):
            val = int(m.group(1))
            if val == 0:
                msgs.append("%s: emits maxHeartbeats 0 (unbounded, forbidden in generator sources)" % rel(f))
            else:
                finite[f] = finite.get(f, 0) + 1
        big += len(re.findall(r"set_option\s+maxHeartbeats\s+%d\b" % PRODUCT_CAP, text))
    if big == 0:
        scanned = ", ".join(rel(f) for f in files) or "<none>"
        note = ""
        facade = root / "src" / "blaster_gen.ml"
        if facade.exists() and "include Blaster_" in facade.read_text(encoding="utf-8"):
            note = (" (src/blaster_gen.ml is a facade — include Blaster_scaffold_internal — "
                    "and is not an emission site)")
        msgs.append(
            "no set_option maxHeartbeats %d emission found in scanned generator sources: %s%s; "
            "if the emission sites moved to new files, repoint this check at their new home"
            % (PRODUCT_CAP, scanned, note))
    return (not msgs, msgs, finite)

gen_files = sorted((root / "src").glob("blaster*.ml"))
if not gen_files:
    print("FAIL: no src/blaster*.ml generator sources found", file=sys.stderr)
    sys.exit(1)

ok, msgs, finite = scan(gen_files)
for f in gen_files:
    print("  scanned %s: %d finite maxHeartbeats emission(s)" % (rel(f), finite.get(f, 0)))
if not ok:
    print("FAIL generator heartbeats finite:", file=sys.stderr)
    for m in msgs:
        print("  %s" % m, file=sys.stderr)
    sys.exit(1)
print("ok: generator sources emit only finite maxHeartbeats incl. the %d product cap" % PRODUCT_CAP)

# Negative coverage on scratch copies (the real tree is never touched): the
# scan must fail when pointed only at the heartbeat-less facade, and when a
# copy of the real emitter loses or alters its finite cap.
negatives = []
facade = root / "src" / "blaster_gen.ml"
if facade.exists():
    ftext = facade.read_text(encoding="utf-8")
    if "include Blaster_" in ftext and not hb.search(ftext):
        fcopy = scratch / "blaster_gen.facade-copy.ml"
        shutil.copyfile(facade, fcopy)
        ok_f, _, _ = scan([fcopy])
        negatives.append(("facade-only copy (no heartbeat) must fail the scan", not ok_f))
scaffold = root / "src" / "blaster_scaffold_internal.ml"
if scaffold.exists():
    text = scaffold.read_text(encoding="utf-8")
    altered = scratch / "blaster_scaffold_internal.altered-copy.ml"
    altered.write_text(
        text.replace("set_option maxHeartbeats %d" % PRODUCT_CAP, "set_option maxHeartbeats 0"),
        encoding="utf-8")
    ok_a, _, _ = scan([altered])
    negatives.append(("copy with cap altered to 0 must fail the scan", not ok_a))
    removed = scratch / "blaster_scaffold_internal.removed-copy.ml"
    removed.write_text(hb.sub("-- heartbeat removed", text), encoding="utf-8")
    ok_r, _, _ = scan([removed])
    negatives.append(("copy with heartbeat lines removed must fail the scan", not ok_r))
bad = [name for name, failed_as_required in negatives if not failed_as_required]
if bad:
    print("FAIL negative heartbeat coverage (scan passed where it must fail):", file=sys.stderr)
    for b in bad:
        print("  %s" % b, file=sys.stderr)
    sys.exit(1)
for name, _ in negatives:
    print("ok negative: %s" % name)
PY

echo "== flake blaster-source-pins replicated (grep + lock assertions, no nix) =="
# Replicates what nix would run in checks.blaster-source-pins: the three
# generator dependency revs must be greppable in the source file flake.nix
# names (the real rev-definition file, not the blaster_gen.ml facade), and the
# flake.lock pin assertion must hold. Same grep+jq logic, bounded bash/python.
python3 - "$REPO_ROOT" "$SCRATCH" <<'PY' | tee "$SCRATCH/flake-source-pins.log"
import json, re, sys
from pathlib import Path

root = Path(sys.argv[1])
scratch = Path(sys.argv[2])
flake_path = root / "flake.nix"
lock_path = root / "flake.lock"
scaffold = root / "src" / "blaster_scaffold_internal.ml"
EXPECTED_VARS = [
    "plutus_core_blaster_rev",
    "cardano_ledger_api_blaster_rev",
    "lean_blaster_rev",
]
def_re = re.compile(r'let\s+(\w+_rev)\s*=\s*\n?\s*"([0-9a-f]{40})"')
grep_re = re.compile(r'grep -q "([0-9a-f]{40})" \$\{([^}]+)\}')

def fail(msgs):
    print("FAIL flake blaster-source-pins replication:", file=sys.stderr)
    for m in msgs:
        print("  %s" % m, file=sys.stderr)
    sys.exit(1)

def parse_defs(text):
    return dict(def_re.findall(text))

def grep_ok(rev, path):
    return rev in Path(path).read_text(encoding="utf-8")

defs = parse_defs(scaffold.read_text(encoding="utf-8"))
missing = [v for v in EXPECTED_VARS if v not in defs]
if missing:
    msgs = ["generator rev definitions missing from src/blaster_scaffold_internal.ml: %s" % missing]
    homes = []
    for f in sorted((root / "src").glob("blaster*.ml")):
        hits = [v for v in EXPECTED_VARS if v in parse_defs(f.read_text(encoding="utf-8"))]
        if hits:
            homes.append("%s: %s" % (f.relative_to(root), ", ".join(hits)))
    if homes:
        msgs += ["definitions now live in %s" % h for h in homes]
    else:
        msgs.append("no src/blaster*.ml carries the rev definitions — repoint this check")
    fail(msgs)
unexpected = sorted(set(defs) - set(EXPECTED_VARS))
if unexpected:
    fail(["unexpected _rev definitions in src/blaster_scaffold_internal.ml "
          "(update this check): %s" % unexpected])

greps = grep_re.findall(flake_path.read_text(encoding="utf-8"))
if not greps:
    fail(["no source-pin greps found in flake.nix checks.blaster-source-pins — "
          "check reshaped; update this replication"])
msgs = []
grep_map = {}
for rev, path in greps:
    if rev in grep_map and grep_map[rev] != path:
        msgs.append("rev %s grepped against two files: %s and %s" % (rev, grep_map[rev], path))
    grep_map[rev] = path
for var in EXPECTED_VARS:
    rev = defs[var]
    if rev not in grep_map:
        msgs.append("flake.nix never greps %s rev %s against any source file" % (var, rev))
        continue
    target = root / grep_map[rev]
    if not target.exists():
        msgs.append("flake.nix greps rev %s (%s) against missing file %s" % (rev, var, grep_map[rev]))
    elif not grep_ok(rev, target):
        homes = [f.relative_to(root) for f in sorted((root / "src").glob("blaster*.ml"))
                 if grep_ok(rev, f)]
        m = "flake.nix grep target %s does not contain rev %s (%s)" % (grep_map[rev], rev, var)
        m += (" — rev now lives in: %s" % ", ".join(str(h) for h in homes)) if homes \
            else " — rev not in any src/blaster*.ml"
        msgs.append(m)
extra = sorted(set(grep_map) - set(defs[v] for v in EXPECTED_VARS))
if extra:
    msgs.append("flake.nix greps rev(s) with no generator definition: %s" % extra)
if msgs:
    fail(msgs)
print("ok: flake.nix greps all %d generator revs against their real definition file"
      % len(EXPECTED_VARS))

def lock_msgs(lock_obj):
    msgs = []
    for var in EXPECTED_VARS:
        rev = defs[var]
        node = var.removesuffix("_rev").replace("_", "-")
        try:
            got = lock_obj["nodes"][node]["locked"]["rev"]
        except KeyError:
            msgs.append("flake.lock missing nodes.%s.locked.rev (for %s)" % (node, var))
            continue
        if got != rev:
            msgs.append("flake.lock nodes.%s.locked.rev = %s != generator rev %s (%s)"
                        % (node, got, rev, var))
    return msgs

lock = json.loads(lock_path.read_text(encoding="utf-8"))
msgs = lock_msgs(lock)
if msgs:
    fail(msgs)
print("ok: flake.lock pinned revs match the generator rev definitions")

# Negative coverage on scratch copies: both assertions must be able to fail.
tampered_rev = "f" * 40
victim = EXPECTED_VARS[0]
tc = scratch / "blaster_scaffold_internal.tampered-copy.ml"
tc.write_text(scaffold.read_text(encoding="utf-8").replace(defs[victim], tampered_rev),
              encoding="utf-8")
negatives = [
    ("scaffold copy with a tampered rev must fail the source grep",
     not grep_ok(defs[victim], tc)),
]
lock2 = json.loads(json.dumps(lock))
lock2["nodes"][victim.removesuffix("_rev").replace("_", "-")]["locked"]["rev"] = tampered_rev
negatives.append(("flake.lock copy with a tampered rev must fail the lock assertion",
                  lock_msgs(lock2) != []))
bad = [name for name, failed_as_required in negatives if not failed_as_required]
if bad:
    print("FAIL negative pin coverage (assertion passed where it must fail):", file=sys.stderr)
    for b in bad:
        print("  %s" % b, file=sys.stderr)
    sys.exit(1)
for name, _ in negatives:
    print("ok negative: %s" % name)
PY

echo "== deep-pin maxHeartbeats policy (allowlisted exemption) =="
# Product generator forbids maxHeartbeats 0. Hand deep-pin modules may use 0 for
# heavy native_decide/simp residual collapse; that is an explicit allowlisted
# exemption asserted here (not silent drift). Generator policy remains finite-only.
python3 - "$REPO_ROOT" <<'PY' | tee "$SCRATCH/deep-pin-heartbeats.log"
from pathlib import Path
import re
import sys
root = Path(sys.argv[1])
pat = re.compile(r"set_option\s+maxHeartbeats\s+(\d+)")
deep = list(root.glob("test/blaster_*_deep_pin/**/*.lean"))
product = list(root.glob("test/blaster_product_path/**/*.lean"))
files = deep + product
if not deep:
    print("FAIL: no deep-pin lean files found", file=sys.stderr)
    sys.exit(1)
unbounded_allowlist = set()
finite = []
unknown = []
for f in files:
    text = f.read_text(encoding="utf-8")
    for m in pat.finditer(text):
        val = int(m.group(1))
        rel = str(f.relative_to(root))
        if val == 0:
            if "deep_pin" not in rel:
                unknown.append(f"{rel}: maxHeartbeats 0 outside deep_pin (not allowlisted)")
            else:
                unbounded_allowlist.add(rel)
        elif val > 0:
            finite.append((rel, val))
        else:
            unknown.append(f"{rel}: negative maxHeartbeats")
if unknown:
    print("FAIL deep-pin heartbeats policy:", file=sys.stderr)
    for u in unknown:
        print(f"  {u}", file=sys.stderr)
    sys.exit(1)
print(
    f"ok: deep-pin maxHeartbeats policy — "
    f"{len(unbounded_allowlist)} allowlisted deep-pin files with 0; "
    f"{len(finite)} finite caps (product_path / other)"
)
for rel in sorted(unbounded_allowlist):
    print(f"  allowlist-exemption: {rel} maxHeartbeats 0")
PY

echo "== runner refuses unbounded lake without opt-in =="
if ! grep -qF 'BLASTER_ALLOW_UNBOUNDED_LAKE' "$REPO_ROOT/scripts/run_blaster_manifest.sh"; then
  echo "FAIL: runner missing BLASTER_ALLOW_UNBOUNDED_LAKE hard-error path" >&2
  exit 1
fi
if ! grep -qF 'patch_bundle' "$REPO_ROOT/scripts/run_blaster_manifest.sh"; then
  echo "FAIL: workspace cache key missing patch_bundle digest" >&2
  exit 1
fi
echo "ok: runner watchdog + patch-bundle cache key"

echo "== ad-hoc lake timeout wrapper =="
if [ ! -x "$REPO_ROOT/scripts/run_lake_timeout.sh" ]; then
  echo "FAIL: missing executable scripts/run_lake_timeout.sh" >&2
  exit 1
fi
if ! grep -qF 'run_lake_timeout' "$REPO_ROOT/Agents.md" \
  && ! grep -qF 'run_lake_timeout' "$REPO_ROOT/CLAUDE.md"; then
  echo "FAIL: agent docs missing run_lake_timeout hard rule" >&2
  exit 1
fi
"$REPO_ROOT/scripts/test_run_lake_timeout.sh" | tee "$SCRATCH/run-lake-timeout-selftest.log"
echo "ok: ad-hoc lake timeout wrapper"

echo "== hermetic resmoke (no dated /tmp bank-04 default) =="
if grep -qE 'cabol-bank04-branch-diag|/tmp/cabol-bank04' \
  "$REPO_ROOT/scripts/resmoke_blaster_product_baseline.sh"; then
  echo "FAIL: resmoke still hardcodes dated /tmp bank-04 workdir" >&2
  exit 1
fi
if ! grep -qF 'CABOL_LAKE_WORKDIR' "$REPO_ROOT/scripts/resmoke_blaster_product_baseline.sh"; then
  echo "FAIL: resmoke missing CABOL_LAKE_WORKDIR hermetic path" >&2
  exit 1
fi
echo "ok: resmoke hermetic (no dated /tmp bank-04 default)"

echo "== status registry anti-fake-close present =="
if [ ! -f "$REPO_ROOT/scripts/blaster_status.py" ]; then
  echo "FAIL: missing blaster_status.py" >&2
  exit 1
fi
python3 "$REPO_ROOT/scripts/blaster_status.py" --check-anti-fake-close \
  | tee "$SCRATCH/status-anti-fake-close.log"
echo "ok: status anti-fake-close"

echo "✓ product integrity structural complete"
