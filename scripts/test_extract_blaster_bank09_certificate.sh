#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
REPO_ROOT=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
cd "$REPO_ROOT"
WORKDIR=$(mktemp -d "$REPO_ROOT/.extract-bank09-test.XXXXXX")
COMMITMENT_BACKUP=""
OUTSIDE_TRACE=""
cleanup() {
  if [[ -n "$COMMITMENT_BACKUP" && -f "$COMMITMENT_BACKUP" ]]; then
    cp "$COMMITMENT_BACKUP" "$REPO_ROOT/test/blaster_bank09_deep_pin/DecisionDagCommittedRoot.json"
  fi
  if [[ -n "$OUTSIDE_TRACE" ]]; then
    rm -f "$OUTSIDE_TRACE"
  fi
  rm -rf "$WORKDIR"
}
trap cleanup EXIT

cat >"$WORKDIR/red_fixture.py" <<'PY'
import copy
import hashlib
import json
import sys
from pathlib import Path

OBS = [
    ("bankInputs", "integer"), ("bankOutputs", "integer"),
    ("accountInputs", "integer"), ("accountOutputs", "integer"),
    ("accountInputTokens", "integer"), ("accountOutputTokens", "integer"),
    ("accountInputBalance", "option-integer"), ("accountOutputBalance", "option-integer"),
    ("attackerPayments", "integer"),
]
BOUNDARY = {
    "kind": "bank09-observation-congruence",
    "observations": [name for name, _ in OBS],
    "arrangement": {"inputs": ["bank", "bank", "account"],
                    "outputs": ["bank-and-attacker-payment", "account"]},
    "connectionStatus": "untrusted-extractor-only",
}

def cj(value):
    return json.dumps(value, ensure_ascii=True, sort_keys=True, separators=(",", ":"))

def add(nodes, node):
    node["identity"] = ""
    nodes.append(node)
    return node["id"]

def children(node):
    if node["kind"] == "operation":
        return list(node["args"])
    if node["kind"] == "branch":
        return [node["predicate"], node["then"], node["else"]]
    return []

def graph():
    nodes = []
    for index, (name, _) in enumerate(OBS):
        add(nodes, {"id": f"observation-{index}", "kind": "observation",
                    "observation": name, "observationIndex": index})
    add(nodes, {"id": "zero", "kind": "constant", "type": "integer", "value": 0})
    add(nodes, {"id": "one", "kind": "constant", "type": "integer", "value": 1})
    # A distinct, reachable transport node with identical structure.  The
    # canonical table must coalesce it with `one` without losing reachability.
    add(nodes, {"id": "one-alias", "kind": "constant", "type": "integer", "value": 1})
    add(nodes, {"id": "none-balance", "kind": "constant", "type": "option-integer",
                "value": {"some": None, "none": True}})
    def op(node_id, operation, args):
        return add(nodes, {"id": node_id, "kind": "operation",
                           "operation": operation, "args": args})
    comparisons = []
    for index in range(6):
        comparisons.append(op(f"compare-{index}", "int-eq",
                               [f"observation-{index}", "zero" if index < 2 else "one"]))
    comparisons.append(op("compare-6", "option-int-eq", ["observation-6", "none-balance"]))
    comparisons.append(op("compare-7", "option-int-eq", ["observation-7", "none-balance"]))
    comparisons.append(op("compare-8", "int-ge", ["observation-8", "one-alias"]))
    current = comparisons[0]
    for index, child in enumerate(comparisons[1:], start=1):
        current = op(f"all-{index}", "bool-and", [current, child])
    left_pred = op("left-predicate", "int-eq", ["observation-2", "one"])
    right_pred = op("right-predicate", "int-eq", ["observation-3", "one"])
    shared_pred = op("shared-predicate", "bool-or", ["compare-0", "compare-1"])
    add(nodes, {"id": "accept", "kind": "terminal", "meaning": "accept"})
    add(nodes, {"id": "reject", "kind": "terminal", "meaning": "reject"})
    add(nodes, {"id": "shared-continuation", "kind": "branch", "predicate": shared_pred,
                "then": "accept", "else": "reject"})
    add(nodes, {"id": "left-sibling", "kind": "branch", "predicate": left_pred,
                "then": "accept", "else": "shared-continuation"})
    add(nodes, {"id": "right-sibling", "kind": "branch", "predicate": right_pred,
                "then": "shared-continuation", "else": "reject"})
    add(nodes, {"id": "root-decision", "kind": "branch", "predicate": current,
                "then": "left-sibling", "else": "right-sibling"})
    return nodes

def postorder(root, by_id):
    result, state = [], {}
    stack = [(root, False)]
    while stack:
        node_id, expanded = stack.pop()
        assert node_id in by_id, node_id
        current = state.get(node_id, 0)
        if expanded:
            assert current == 1
            state[node_id] = 2
            result.append(node_id)
        elif current == 2:
            continue
        elif current == 1:
            raise AssertionError(f"cycle at {node_id}")
        else:
            state[node_id] = 1
            stack.append((node_id, True))
            for child in reversed(children(by_id[node_id])):
                stack.append((child, False))
    return result

def legacy_signature(node, refs):
    kind = node["kind"]
    if kind == "observation":
        return [kind, node["observation"], node["observationIndex"]]
    if kind == "constant":
        value = node["value"]
        if node["type"] == "option-integer":
            value = "none" if value["none"] else f"some:{value['some']}"
        elif isinstance(value, bool):
            value = "true" if value else "false"
        else:
            value = str(value)
        return [kind, node["type"], value]
    if kind == "operation":
        return [kind, node["operation"], list(refs)]
    if kind == "branch":
        return [kind, list(refs)]
    return [kind, node["meaning"]]

def identities(nodes, root="root-decision"):
    by_id = {node["id"]: node for node in nodes}
    order = postorder(root, by_id)
    refs, table, interned = {}, [], {}
    for node_id in order:
        node = by_id[node_id]
        signature = legacy_signature(node, tuple(refs[child] for child in children(node)))
        key = cj(signature)
        ref = interned.setdefault(key, len(table))
        if ref == len(table):
            table.append(signature)
        refs[node_id] = ref
        node["identity"] = key
    root_rep = cj({"version": 1, "root": refs[root], "nodes": table})
    return root_rep, hashlib.sha256(root_rep.encode()).hexdigest()

def write(path):
    nodes = graph()
    root_rep, _ = identities(nodes)
    trace = {"schemaVersion": 1, "traceKind": "bank09-normalized-residual-trace",
             "fixtureId": "bank-09-synthetic-dag",
             "scopeId": "bank09-representative-3x2-observation-congruence",
             "provenance": {"kind": "synthetic-test", "artifactPath": "",
                            "producer": "extractor-unit-test"},
             "semanticBoundary": BOUNDARY, "root": "root-decision",
             "expectedRoot": root_rep, "nodes": nodes}
    trace["provenance"]["artifactPath"] = Path(path).resolve().relative_to(Path.cwd()).as_posix()
    Path(path).write_text(cj(trace) + "\n", encoding="utf-8")

def mutate(source, target, kind):
    trace = json.loads(Path(source).read_text(encoding="utf-8"))
    nodes = trace["nodes"]
    by_id = {node["id"]: node for node in nodes}
    if kind == "terminal":
        by_id["accept"]["meaning"], by_id["reject"]["meaning"] = "reject", "accept"
    elif kind == "edge":
        by_id["root-decision"]["then"], by_id["root-decision"]["else"] = by_id["root-decision"]["else"], by_id["root-decision"]["then"]
    else:
        raise SystemExit(kind)
    trace["expectedRoot"], _ = identities(nodes)
    trace["provenance"]["artifactPath"] = Path(target).resolve().relative_to(Path.cwd()).as_posix()
    Path(target).write_text(cj(trace) + "\n", encoding="utf-8")

def green_entry(node, refs):
    kind = node["kind"]
    if kind == "observation":
        return {"kind": kind, "observation": node["observation"], "observationIndex": node["observationIndex"]}
    if kind == "constant":
        value = node["value"]
        if node["type"] == "option-integer":
            value = "none" if value["none"] else f"some:{value['some']}"
        elif isinstance(value, bool):
            value = "true" if value else "false"
        else:
            value = str(value)
        return {"kind": kind, "type": node["type"], "value": value}
    if kind == "operation":
        return {"kind": kind, "operation": node["operation"], "args": list(refs)}
    if kind == "branch":
        return {"kind": kind, "predicate": refs[0], "then": refs[1], "else": refs[2]}
    return {"kind": kind, "meaning": node["meaning"], "verdict": node["verdict"]}

def green_identities(nodes, root="root-decision"):
    by_id = {node["id"]: node for node in nodes}
    order = postorder(root, by_id)
    heights = {}
    for node_id in order:
        kids = children(by_id[node_id])
        heights[node_id] = 0 if not kids else 1 + max(heights[k] for k in kids)
    refs, table, interned = {}, [], {}
    for height in sorted(set(heights.values())):
        candidates = []
        for node_id in order:
            if heights[node_id] != height:
                continue
            entry = green_entry(by_id[node_id], tuple(refs[c] for c in children(by_id[node_id])))
            candidates.append((cj(entry), node_id, entry))
        for _, node_id, entry in sorted(candidates):
            key = cj(entry)
            if key not in interned:
                interned[key] = len(table)
                table.append(entry)
            refs[node_id] = interned[key]
            by_id[node_id]["identity"] = key
    return {"schemaVersion": 2, "fixtureId": "bank-09-synthetic-dag",
            "scopeId": "bank09-representative-3x2-observation-congruence",
            "semanticBoundary": BOUNDARY, "root": refs[root], "nodes": table}

def write_green(path, reorder=False, alpha=False):
    nodes = graph()
    for node in nodes:
        if node["id"] == "compare-8":
            node["operation"] = "int-eq"
        if node["kind"] == "terminal":
            node["verdict"] = "success" if node["meaning"] == "accept" else "failure"
    trace = {"schemaVersion": 1, "traceKind": "bank09-normalized-residual-trace",
             "fixtureId": "bank-09-synthetic-dag", "scopeId": "bank09-representative-3x2-observation-congruence",
             "provenance": {"kind": "synthetic-test", "artifactPath": "",
                            "producer": "extractor-unit-test"},
             "semanticBoundary": BOUNDARY, "root": "root-decision", "nodes": nodes}
    if alpha:
        mapping = {node["id"]: f"alpha-{index}" for index, node in enumerate(sorted(nodes, key=lambda x: x["id"]))}
        for node in nodes:
            node["id"] = mapping[node["id"]]
            for field in ("predicate", "then", "else"):
                if field in node:
                    node[field] = mapping[node[field]]
            if "args" in node:
                node["args"] = [mapping[x] for x in node["args"]]
        trace["root"] = mapping[trace["root"]]
    if reorder:
        trace["nodes"] = list(reversed(trace["nodes"]))
    root = green_identities(trace["nodes"], trace["root"])
    trace["provenance"]["artifactPath"] = Path(path).resolve().relative_to(Path.cwd().resolve()).as_posix()
    Path(path).write_text(cj(trace) + "\n", encoding="utf-8")

def green_mutate(source, target, kind):
    trace = json.loads(Path(source).read_text(encoding="utf-8"))
    by_id = {node["id"]: node for node in trace["nodes"]}
    if kind == "terminal":
        by_id["accept"]["meaning"], by_id["reject"]["meaning"] = "reject", "accept"
        by_id["accept"]["verdict"], by_id["reject"]["verdict"] = "failure", "success"
    elif kind == "edge":
        by_id["root-decision"]["then"], by_id["root-decision"]["else"] = by_id["root-decision"]["else"], by_id["root-decision"]["then"]
    elif kind == "payload":
        by_id["zero"]["value"] = 9
    elif kind == "predicate":
        by_id["root-decision"]["predicate"] = "observation-0"
    else:
        raise SystemExit(kind)
    green_identities(trace["nodes"], trace["root"])
    trace["provenance"]["artifactPath"] = Path(target).resolve().relative_to(Path.cwd().resolve()).as_posix()
    Path(target).write_text(cj(trace) + "\n", encoding="utf-8")

if __name__ == "__main__":
    if sys.argv[1] == "write":
        write(sys.argv[2])
    elif sys.argv[1] == "write-green":
        write_green(sys.argv[2], len(sys.argv) > 3 and sys.argv[3] == "reorder", len(sys.argv) > 4 and sys.argv[4] == "alpha")
    elif sys.argv[1] == "mutate-green":
        green_mutate(sys.argv[2], sys.argv[3], sys.argv[4])
    else:
        mutate(sys.argv[2], sys.argv[3], sys.argv[4])
PY

LEGACY="$WORKDIR/legacy-trace.json"
python3 "$WORKDIR/red_fixture.py" write "$LEGACY"
git show 12213568d990733715e3312cfbe938f32240dcd5:scripts/extract_blaster_bank09_certificate.py >"$WORKDIR/historical-extractor.py"

for mutation in terminal edge; do
  target="$WORKDIR/historical-$mutation.json"
  python3 "$WORKDIR/red_fixture.py" mutate "$LEGACY" "$target" "$mutation"
  python3 - "$LEGACY" "$target" "$mutation" <<'PY'
import json, sys
from pathlib import Path
before, after = [json.loads(Path(p).read_text()) for p in sys.argv[1:3]]
assert len(before["nodes"]) == len(after["nodes"])
assert [node["id"] for node in before["nodes"]] == [node["id"] for node in after["nodes"]]
for field in ("schemaVersion", "fixtureId", "scopeId", "semanticBoundary", "root"):
    assert before[field] == after[field]
assert before["provenance"]["kind"] == after["provenance"]["kind"]
assert before["provenance"]["producer"] == after["provenance"]["producer"]
assert before["expectedRoot"] != after["expectedRoot"]
if sys.argv[3] == "terminal":
    assert [(node["meaning"] if node["id"] in {"accept", "reject"} else None) for node in before["nodes"]] != [
        (node["meaning"] if node["id"] in {"accept", "reject"} else None) for node in after["nodes"]]
else:
    old = next(node for node in before["nodes"] if node["id"] == "root-decision")
    new = next(node for node in after["nodes"] if node["id"] == "root-decision")
    assert (old["then"], old["else"]) == (new["else"], new["then"])
PY
  python3 "$WORKDIR/historical-extractor.py" \
    --repo-root "$REPO_ROOT" \
    --contract test/contracts/bank_09_twin_bank_double_satisfaction_defect.cabol \
    --pinned-fixture test/blaster_bank09_deep_pin/ObsCongruenceProbeBase.lean \
    --trace "${target#"$REPO_ROOT"/}" \
    --output "$WORKDIR/historical-$mutation.out.json" \
    --mode synthetic-test
done
echo "PASS historical red: exact extractor accepted recomputed terminal and root-edge swaps"

if [[ "${HISTORICAL_ONLY:-0}" == 1 ]]; then
  exit 0
fi
EXTRACTOR="$REPO_ROOT/scripts/extract_blaster_bank09_certificate.py"
COMMITMENT="$REPO_ROOT/test/blaster_bank09_deep_pin/DecisionDagCommittedRoot.json"
test -f "$EXTRACTOR"
COMMITMENT_SHA_BEFORE=$(shasum -a 256 "$COMMITMENT" | awk '{print $1}')

run_extract() {
  local trace=$1
  local output=$2
  shift 2
  python3 "$EXTRACTOR" --repo-root "$REPO_ROOT" \
    --contract test/contracts/bank_09_twin_bank_double_satisfaction_defect.cabol \
    --pinned-fixture test/blaster_bank09_deep_pin/ObsCongruenceProbeBase.lean \
    --trace "${trace#"$REPO_ROOT"/}" --output "$output" --mode synthetic-test "$@"
}

TRACE="$WORKDIR/trace.json"
python3 "$WORKDIR/red_fixture.py" write-green "$TRACE"
OUTPUT1="$WORKDIR/certificate-1.json"
OUTPUT2="$WORKDIR/certificate-2.json"
run_extract "$TRACE" "$OUTPUT1"
run_extract "$TRACE" "$OUTPUT2"
cmp -s "$OUTPUT1" "$OUTPUT2"

python3 - "$OUTPUT1" "$COMMITMENT" <<'PY'
import hashlib, importlib.util, json, sys
from pathlib import Path
certificate = json.loads(Path(sys.argv[1]).read_text())
commitment = json.loads(Path(sys.argv[2]).read_text())
spec = importlib.util.spec_from_file_location(
    "extractor", Path.cwd() / "scripts/extract_blaster_bank09_certificate.py")
extractor = importlib.util.module_from_spec(spec); spec.loader.exec_module(extractor)
assert extractor.OP_TYPES == {
    "int-add": ("integer", ("integer", "integer")),
    "int-sub": ("integer", ("integer", "integer")),
    "bool-and": ("boolean", ("boolean", "boolean")),
    "bool-or": ("boolean", ("boolean", "boolean")),
    "int-eq": ("boolean", ("integer", "integer")),
    "int-lt": ("boolean", ("integer", "integer")),
    "option-int-eq": ("boolean", ("option-integer", "option-integer")),
}
assert certificate["schemaVersion"] == 2
assert certificate["provenance"]["classification"] == "untrusted-extractor-only"
assert certificate["provenance"]["genuine"] is False
assert certificate["sourceIdentity"]["pinnedFixture"]["path"] == \
    "test/blaster_bank09_deep_pin/ObsCongruenceProbeBase.lean"
assert certificate["sourceIdentity"]["checkerSource"]["path"] == \
    "test/blaster_bank09_deep_pin/DecisionDagCore.lean"
assert certificate["sourceIdentity"]["pinnedFixture"]["path"] != \
    certificate["sourceIdentity"]["checkerSource"]["path"]
assert certificate["sourceIdentity"]["pinnedFixture"]["sha256"] != \
    certificate["sourceIdentity"]["checkerSource"]["sha256"]
for source_name in ("pinnedFixture", "checkerSource"):
    source = certificate["sourceIdentity"][source_name]
    assert source["sha256"] == hashlib.sha256(Path(source["path"]).read_bytes()).hexdigest()
assert certificate["root"] == commitment["root"]
assert certificate["committedRoot"] == commitment
assert certificate["rootRepresentation"] == json.dumps(commitment, sort_keys=True, separators=(",", ":"))
canonical = certificate["sourceIdentity"]["canonicalRoot"]
assert canonical["bytes"] == certificate["rootRepresentation"]
assert canonical["sha256"] == hashlib.sha256(canonical["bytes"].encode()).hexdigest()
assert canonical["byteCount"] == len(canonical["bytes"].encode())
assert [b["observation"] for b in certificate["bindings"] if "observation" in b] == [
    "bankInputs", "bankOutputs", "accountInputs", "accountOutputs", "accountInputTokens",
    "accountOutputTokens", "accountInputBalance", "accountOutputBalance", "attackerPayments"
]
assert {n["verdict"] for n in certificate["nodes"] if n["kind"] == "terminal"} == {"success", "failure"}
assert {n["operation"] for n in certificate["nodes"] if n["kind"] == "operation"} <= {
    "int-add", "int-sub", "bool-and", "bool-or", "int-eq", "int-lt", "option-int-eq"
}
trace = json.loads(Path(certificate["sourceIdentity"]["rawTrace"]["path"]).read_text())
assert "expectedRoot" not in trace
assert len(trace["nodes"]) > certificate["nodeCount"]
assert sum(node.get("id") in {"one", "one-alias"} for node in trace["nodes"]) == 2
assert sum(node.get("kind") == "constant" and node.get("type") == "integer" and
           node.get("value") == "1" for node in commitment["nodes"]) == 1
print("PASS positive schema, complete root, observations, terminal verdicts, and provenance")
print("PASS reachable exact structural aliases coalesce to one committed entry")
PY

python3 "$WORKDIR/red_fixture.py" write-green "$WORKDIR/alpha-trace.json" reorder alpha
run_extract "$WORKDIR/alpha-trace.json" "$WORKDIR/alpha.out.json"
python3 - "$OUTPUT1" "$WORKDIR/alpha.out.json" <<'PY'
import json, sys
from pathlib import Path
a, b = [json.loads(Path(p).read_text()) for p in sys.argv[1:]]
for item in (a, b):
    item["sourceIdentity"].pop("rawTrace")
    item.pop("provenance")
assert a == b
assert a["sourceIdentity"]["canonicalRoot"] == b["sourceIdentity"]["canonicalRoot"]
print("PASS alpha-renaming and record reordering preserve canonical certificate data")
PY

cat >"$WORKDIR/green_mutate.py" <<'PY'
import copy
import json
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).parent))
import red_fixture

source, target, kind = sys.argv[1:]
trace = json.loads(Path(source).read_text())
nodes = trace["nodes"]
by_id = {node["id"]: node for node in nodes}
if kind == "remove-observation":
    trace["nodes"] = [node for node in nodes if node["id"] != "observation-8"]
elif kind == "unreachable-alias":
    alias = copy.deepcopy(by_id["compare-0"])
    alias["id"] = "unreachable-alias"
    nodes.append(alias)
elif kind == "stale":
    by_id["root-decision"]["identity"] = "stale"
elif kind == "forward":
    by_id["root-decision"]["then"] = "forward-child"
elif kind == "cycle":
    by_id["root-decision"]["then"] = "root-decision"
elif kind == "duplicate":
    nodes.append(copy.deepcopy(nodes[0]))
elif kind == "wrong-op":
    by_id["compare-0"]["operation"] = "int-add"
    by_id["compare-0"]["args"] = ["observation-0"]
elif kind.startswith("unknown-op-"):
    by_id["compare-0"]["operation"] = kind.removeprefix("unknown-op-")
elif kind == "bad-fixture":
    trace["fixtureId"] = "other-fixture"
elif kind == "source-spoof":
    trace["sourceIdentity"] = {"contract":{"sha256":"00"}}
elif kind == "commitment-spoof":
    trace["committedRootPath"] = "alternate.json"
elif kind == "expected-root":
    trace["expectedRoot"] = "legacy-selector"
elif kind == "missing-verdict":
    del by_id["accept"]["verdict"]
elif kind == "observation-identity":
    left, right = by_id["observation-0"], by_id["observation-1"]
    left["observation"], right["observation"] = right["observation"], left["observation"]
    left["observationIndex"], right["observationIndex"] = right["observationIndex"], left["observationIndex"]
elif kind == "branch-predicate-swap":
    left, right = by_id["left-sibling"], by_id["right-sibling"]
    left["predicate"], right["predicate"] = right["predicate"], left["predicate"]
elif kind == "wrong-predicate-type":
    nodes.append({"id":"preserve-left-predicate","kind":"operation","operation":"bool-or",
                  "args":[by_id["root-decision"]["predicate"], by_id["left-sibling"]["predicate"]],
                  "identity":""})
    by_id["root-decision"]["predicate"] = "preserve-left-predicate"
    by_id["left-sibling"]["predicate"] = "observation-0"
elif kind == "binding-ceiling":
    last = "all-8"
    for index in range(130):
        cid, oid, aid = f"ceiling-c-{index}", f"ceiling-o-{index}", f"ceiling-a-{index}"
        nodes.append({"id":cid,"kind":"constant","type":"integer","value":index+100,"identity":""})
        nodes.append({"id":oid,"kind":"operation","operation":"int-eq","args":["observation-0",cid],"identity":""})
        nodes.append({"id":aid,"kind":"operation","operation":"bool-and","args":[last,oid],"identity":""})
        last = aid
    by_id["root-decision"]["predicate"] = last
elif kind == "deep":
    last = "all-8"
    for index in range(1100):
        aid = f"deep-{index}"
        nodes.append({"id":aid,"kind":"operation","operation":"bool-and","args":[last,"compare-1"],"identity":""})
        last = aid
    by_id["root-decision"]["predicate"] = last
elif kind == "raw-records":
    for index in range(2049):
        nodes.append({"id":f"raw-{index}","kind":"constant","type":"integer","value":index,"identity":""})
elif kind == "raw-bytes":
    trace["provenance"]["producer"] = "x" * (4 * 1024 * 1024)
else:
    raise SystemExit(kind)
if kind in {"observation-identity", "branch-predicate-swap", "wrong-predicate-type",
            "binding-ceiling", "deep"}:
    red_fixture.green_identities(nodes, trace["root"])
trace["provenance"]["artifactPath"] = Path(target).resolve().relative_to(Path.cwd()).as_posix()
Path(target).write_text(red_fixture.cj(trace) + "\n")
PY

expect_invalid() {
  local name=$1
  local expected=$2
  local target="$WORKDIR/$name.json"
  if [[ "$name" == payload || "$name" == predicate ]]; then
    python3 "$WORKDIR/red_fixture.py" mutate-green "$TRACE" "$target" "$name"
  else
    python3 "$WORKDIR/green_mutate.py" "$TRACE" "$target" "$name"
  fi
  if run_extract "$target" "$WORKDIR/$name.out.json" >"$WORKDIR/$name.log" 2>&1; then
    echo "accepted unexpected mutation: $name" >&2
    exit 1
  fi
  grep -Fq "INVALID CERTIFICATE:" "$WORKDIR/$name.log"
  grep -Fq "$expected" "$WORKDIR/$name.log" || { cat "$WORKDIR/$name.log" >&2; exit 1; }
  echo "PASS negative $name"
}

for mutation in terminal edge; do
  target="$WORKDIR/$mutation.json"
  python3 "$WORKDIR/red_fixture.py" mutate-green "$TRACE" "$target" "$mutation"
  python3 - "$TRACE" "$target" "$mutation" <<'PY'
import copy, importlib.util, json, sys
from pathlib import Path
spec = importlib.util.spec_from_file_location("fixture", Path(sys.argv[1]).parent / "red_fixture.py")
fixture = importlib.util.module_from_spec(spec); spec.loader.exec_module(fixture)
before = json.loads(Path(sys.argv[1]).read_text())
after = json.loads(Path(sys.argv[2]).read_text())
assert [n["id"] for n in before["nodes"]] == [n["id"] for n in after["nodes"]]
for field in ("schemaVersion", "traceKind", "fixtureId", "scopeId", "semanticBoundary", "root"):
    assert before[field] == after[field]
assert before["provenance"]["kind"] == after["provenance"]["kind"]
assert before["provenance"]["producer"] == after["provenance"]["producer"]
if sys.argv[3] == "terminal":
    for old, new in zip(before["nodes"], after["nodes"]):
        if old["id"] in {"accept", "reject"}:
            old_clean, new_clean = dict(old), dict(new)
            old_clean.pop("identity"); new_clean.pop("identity")
            changed_fields = {key for key in old_clean if old_clean[key] != new_clean[key]}
            assert changed_fields == {"meaning", "verdict"}
            expected_old = ("accept", "success") if old["id"] == "accept" else ("reject", "failure")
            expected_new = ("reject", "failure") if old["id"] == "accept" else ("accept", "success")
            assert (old["meaning"], old["verdict"]) == expected_old
            assert (new["meaning"], new["verdict"]) == expected_new
        else:
            old_clean, new_clean = dict(old), dict(new)
            old_clean.pop("identity"); new_clean.pop("identity")
            assert old_clean == new_clean
else:
    old = next(n for n in before["nodes"] if n["id"] == "root-decision")
    new = next(n for n in after["nodes"] if n["id"] == "root-decision")
    assert old["predicate"] == new["predicate"]
    assert (old["then"], old["else"]) == (new["else"], new["then"])
    for old_node, new_node in zip(before["nodes"], after["nodes"]):
        old_clean, new_clean = dict(old_node), dict(new_node)
        old_clean.pop("identity"); new_clean.pop("identity")
        if old_node["id"] == "root-decision":
            assert {key for key in old_clean if old_clean[key] != new_clean[key]} == {"then", "else"}
        else:
            assert old_clean == new_clean
old_root = fixture.green_identities(before["nodes"], before["root"])
new_root = fixture.green_identities(after["nodes"], after["root"])
assert old_root != new_root
# Recompute from deliberately blank identities and require byte-for-byte the
# same identities as the mutation supplied.  This proves identities were
# freshly derived rather than selectively carried over.
blank = copy.deepcopy(after)
for node in blank["nodes"]:
    node["identity"] = ""
fixture.green_identities(blank["nodes"], blank["root"])
assert [node["identity"] for node in blank["nodes"]] == [node["identity"] for node in after["nodes"]]
old_ids = {n["id"]: n["identity"] for n in before["nodes"]}
new_ids = {n["id"]: n["identity"] for n in after["nodes"]}
changed = {node_id for node_id in old_ids if old_ids[node_id] != new_ids[node_id]}
expected = ({"accept", "reject", "shared-continuation", "left-sibling", "right-sibling"}
            if sys.argv[3] == "terminal" else {"root-decision"})
assert expected <= changed, (changed, expected)
# Exercise the actual extractor canonicalizer and type checker independently of
# the fixed commitment comparison.  Both swapped traces are structurally valid
# and canonicalize; only their complete root bytes differ.
extractor_spec = importlib.util.spec_from_file_location(
    "extractor", Path.cwd() / "scripts/extract_blaster_bank09_certificate.py")
extractor = importlib.util.module_from_spec(extractor_spec); extractor_spec.loader.exec_module(extractor)
def actual_root(value, path):
    relative = Path(path).resolve().relative_to(Path.cwd().resolve()).as_posix()
    _, by_id, root_id = extractor.validate_trace(value, relative, "synthetic-test")
    refs, table, root_ref, order = extractor.canonicalize(by_id, root_id)
    extractor.type_check(by_id, order)
    root = {"schemaVersion": 2, "fixtureId": extractor.FIXTURE_ID,
            "scopeId": extractor.SCOPE_ID, "semanticBoundary": extractor.SEMANTIC_BOUNDARY,
            "root": root_ref, "nodes": table}
    return extractor.canonical_json(root).encode()
actual_before = actual_root(before, sys.argv[1])
actual_after = actual_root(after, sys.argv[2])
assert actual_before != actual_after
import hashlib
assert hashlib.sha256(actual_before).hexdigest() != hashlib.sha256(actual_after).hexdigest()
print(sys.argv[3] + " mutation delta: actual canonicalization succeeds and complete root bytes/SHA differ")
PY
  if run_extract "$target" "$WORKDIR/$mutation.out.json" >"$WORKDIR/$mutation.log" 2>&1; then
    echo "accepted semantic swap: $mutation" >&2; exit 1
  fi
  grep -Fq "INVALID CERTIFICATE: committed root mismatch" "$WORKDIR/$mutation.log"
  if grep -Fq "node identity mismatch" "$WORKDIR/$mutation.log"; then
    cat "$WORKDIR/$mutation.log" >&2
    exit 1
  fi
  echo "PASS semantic swap $mutation: committed root mismatch only"
done

expect_invalid payload "committed root mismatch"
expect_invalid predicate "unreachable node"
expect_invalid remove-observation "all nine observations"
expect_invalid unreachable-alias "unreachable node"
expect_invalid stale "node identity mismatch"
expect_invalid forward "dangling"
expect_invalid cycle "cycle"
expect_invalid duplicate "duplicate node ID"
expect_invalid wrong-op "wrong arity"
for forbidden_op in int-neg bool-not int-le int-gt int-ge; do
  expect_invalid "unknown-op-$forbidden_op" "unknown operation"
done
expect_invalid bad-fixture "fixture ID"
expect_invalid source-spoof "unknown field"
expect_invalid commitment-spoof "unknown field"
expect_invalid expected-root "unknown field"
expect_invalid missing-verdict "missing field"
expect_invalid observation-identity "committed root mismatch"
expect_invalid branch-predicate-swap "committed root mismatch"
expect_invalid wrong-predicate-type "branch predicate"
expect_invalid binding-ceiling "binding ceiling"

DEEP_START=$(date +%s)
expect_invalid deep "node ceiling"
DEEP_ELAPSED=$(( $(date +%s) - DEEP_START ))
[[ $DEEP_ELAPSED -lt 10 ]]
if grep -Fq Traceback "$WORKDIR/deep.log"; then
  cat "$WORKDIR/deep.log" >&2
  exit 1
fi
echo "PASS approximately 1,100-deep chain: node ceiling in ${DEEP_ELAPSED}s without traceback"
expect_invalid raw-records "raw trace node-record bound"
expect_invalid raw-bytes "raw trace byte bound"

if run_extract "$TRACE" "$WORKDIR/production.out.json" --mode production >"$WORKDIR/production.log" 2>&1; then
  echo "synthetic trace accepted in production mode" >&2
  exit 1
fi
grep -Fq "genuine normalized CEK residual trace producer/artifact unavailable" "$WORKDIR/production.log"
echo "PASS production mode remains fail-closed"

CABOL_FORCE_HASH_BUCKET=1 run_extract "$TRACE" "$WORKDIR/forced.out.json"
cmp -s "$OUTPUT1" "$WORKDIR/forced.out.json"
echo "PASS forced hash bucket: exact structural collision rechecks preserve output"

cat >"$WORKDIR/artifact_mutate.py" <<'PY'
import json, sys
from pathlib import Path
source, target, kind = sys.argv[1:]
raw = Path(source).read_text()
if kind == "duplicate":
    raw = raw.replace('"fixtureId":', '"fixtureId":"duplicate","fixtureId":', 1)
    Path(target).write_text(raw)
    raise SystemExit(0)
value = json.loads(raw)
if kind == "schema":
    value["schemaVersion"] = 1
elif kind == "unknown":
    value["unknown"] = True
elif kind == "forward":
    value["nodes"][value["root"]]["predicate"] = value["root"]
elif kind == "extra":
    value["nodes"].append({"kind":"terminal","meaning":"accept","verdict":"success"})
elif kind == "payload":
    # Preserve the table's canonical structural order so only the independent
    # complete-root comparison rejects this stale payload.
    value["nodes"][1]["value"] = "2"
elif kind == "reorder":
    value["nodes"][0], value["nodes"][1] = value["nodes"][1], value["nodes"][0]
    remap = {0: 1, 1: 0}
    value["root"] = remap.get(value["root"], value["root"])
    for node in value["nodes"]:
        if "args" in node:
            node["args"] = [remap.get(ref, ref) for ref in node["args"]]
        for field in ("predicate", "then", "else"):
            if field in node:
                node[field] = remap.get(node[field], node[field])
elif kind == "noncanonical":
    Path(target).write_text(json.dumps(value, separators=(",", ":")))
    raise SystemExit(0)
Path(target).write_text(json.dumps(value, ensure_ascii=True, sort_keys=True, separators=(",", ":")) + "\n")
PY

expect_bad_commitment() {
  local name=$1 expected=$2
  local backup="$WORKDIR/committed-root.backup"
  cp "$COMMITMENT" "$backup"
  COMMITMENT_BACKUP="$backup"
  python3 "$WORKDIR/artifact_mutate.py" "$COMMITMENT" "$WORKDIR/$name-root.json" "$name"
  cp "$WORKDIR/$name-root.json" "$COMMITMENT"
  set +e
  run_extract "$TRACE" "$WORKDIR/$name.out.json" >"$WORKDIR/$name.log" 2>&1
  local status=$?
  set -e
  cp "$backup" "$COMMITMENT"
  COMMITMENT_BACKUP=""
  [[ $status -ne 0 ]] || { echo "accepted bad commitment: $name" >&2; exit 1; }
  grep -Fq "INVALID CERTIFICATE:" "$WORKDIR/$name.log"
  grep -Fq "$expected" "$WORKDIR/$name.log" || { cat "$WORKDIR/$name.log" >&2; exit 1; }
  echo "PASS committed-root negative $name"
}

expect_bad_commitment schema "unsupported committed-root schemaVersion"
expect_bad_commitment unknown "unknown field"
expect_bad_commitment forward "structural forward reference"
expect_bad_commitment extra "duplicate structural nodes"
expect_bad_commitment payload "committed root mismatch"
expect_bad_commitment reorder "noncanonical structural order"
expect_bad_commitment noncanonical "not canonical JSON"
expect_bad_commitment duplicate "duplicate JSON object key"

python3 - "$TRACE" "$WORKDIR/duplicate-trace.json" <<'PY'
from pathlib import Path
source, target = __import__("sys").argv[1:]
raw = Path(source).read_text()
Path(target).write_text(raw.replace('"root":', '"root":"root-decision","root":', 1))
PY
if run_extract "$WORKDIR/duplicate-trace.json" "$WORKDIR/duplicate-trace.out.json" >"$WORKDIR/duplicate-trace.log" 2>&1; then
  echo "accepted duplicate trace object key" >&2; exit 1
fi
grep -Fq "duplicate JSON object key" "$WORKDIR/duplicate-trace.log"
echo "PASS duplicate trace JSON object key rejection"

expect_path_rejection() {
  local name=$1 supplied=$2 expected=$3
  if python3 "$EXTRACTOR" --repo-root "$REPO_ROOT" \
      --contract test/contracts/bank_09_twin_bank_double_satisfaction_defect.cabol \
      --pinned-fixture test/blaster_bank09_deep_pin/ObsCongruenceProbeBase.lean \
      --trace "$supplied" --output "$WORKDIR/$name.out.json" --mode synthetic-test \
      >"$WORKDIR/$name.log" 2>&1; then
    echo "accepted escaped trace path: $name" >&2; exit 1
  fi
  grep -Fq "INVALID CERTIFICATE:" "$WORKDIR/$name.log"
  grep -Fq "$expected" "$WORKDIR/$name.log" || { cat "$WORKDIR/$name.log" >&2; exit 1; }
  echo "PASS trace path rejection $name"
}
expect_path_rejection absolute "$TRACE" "must be repository-relative"
expect_path_rejection parent "../outside-trace.json" "must be repository-relative"
OUTSIDE_TRACE=$(mktemp /tmp/cabol-w11b-trace.XXXXXX)
cp "$TRACE" "$OUTSIDE_TRACE"
ln -s "$OUTSIDE_TRACE" "$WORKDIR/symlink-trace.json"
expect_path_rejection symlink "${WORKDIR#"$REPO_ROOT"/}/symlink-trace.json" "outside the repository"
rm -f "$OUTSIDE_TRACE"
OUTSIDE_TRACE=""

missing_backup="$WORKDIR/missing-commitment.backup"
cp "$COMMITMENT" "$missing_backup"
COMMITMENT_BACKUP="$missing_backup"
rm "$COMMITMENT"
if run_extract "$TRACE" "$WORKDIR/missing-commitment.out.json" >"$WORKDIR/missing-commitment.log" 2>&1; then
  echo "accepted missing committed root" >&2; exit 1
fi
grep -Fq "INVALID CERTIFICATE: missing file for committed root" "$WORKDIR/missing-commitment.log"
cp "$missing_backup" "$COMMITMENT"
COMMITMENT_BACKUP=""
echo "PASS missing fixed committed-root rejection"

sentinel="$WORKDIR/atomic.out.json"
printf 'sentinel\n' >"$sentinel"
if run_extract "$WORKDIR/payload.json" "$sentinel" >"$WORKDIR/atomic.log" 2>&1; then
  echo "payload unexpectedly accepted for atomicity check" >&2; exit 1
fi
grep -Fq "committed root mismatch" "$WORKDIR/atomic.log"
[[ $(cat "$sentinel") == sentinel ]] || { echo "failed extraction changed output" >&2; exit 1; }
echo "PASS failed extraction leaves existing output untouched"

[[ $(shasum -a 256 "$COMMITMENT" | awk '{print $1}') == "$COMMITMENT_SHA_BEFORE" ]]
echo "PASS: Wave-11B extractor matrix"
