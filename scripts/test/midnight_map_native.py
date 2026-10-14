#!/usr/bin/env python3
"""M5 map-native matrix driver: enrolled-shape audit plus gated runtime matrix.

Phase A (always runs, stdlib python3 only): structural enrolled-shape audit
over the committed map exec-IR goldens. map_read_js (C1), map_insert_twice
(repeated inserts) and map_insert_abi must satisfy the exact C1
Map<Bytes<32>, Uint<64>> audit shape; map_data_insert (Map<Bytes<32>, Field>)
must be refused as outside the enrolled subset. In-memory mutations (wrong
cell, scalar-zero map initial, non-enrolled map shape, read-modify write,
key/value wire swap, missing write semantics, descriptor/cell mismatch) must
each violate the audit rule. This documents the rule; qualification itself is
owned by Direct_executor_template.validate_map_audit through the gated
OCaml/Node runs below, never by this script.

Phase C (only with --bundle/--runtime-root/--private-dir): runs the scoped
Node runtime matrix against a controller-built C1 audit bundle and records
digests/sizes of the private SDK /check capture files. Capture bytes are
written only into the private directory (required to live outside any
checkout) using the upstream SDK serializer; payloads, witnesses, and
preimages never enter the report, logs, or Git. Proof-server logging stays
INFO, never DEBUG.

Heavy commands (dune build/test, bundle build, proof-server runs) are not
executed here; the controller schedules them through the shared heavy gate.
"""
# Copyright 2026 Moritz Angermann, zw3rk pte. ltd. SPDX-License-Identifier: Apache-2.0
import argparse
import copy
import hashlib
import json
import os
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
GOLDENS = ROOT / "test/golden/midnight"
MATRIX = Path(__file__).with_name("midnight_map_native_matrix.test.mjs")

ENROLLED = "Map<Bytes<32>, Uint<64>>"
ENROLLED_KEY = "Bytes<32>"
ENROLLED_VALUE = "Uint<64>"

ACCEPT = ("map_read_js", "map_insert_twice", "map_insert_abi")
REFUSE_SHAPE = ("map_data_insert",)


class AuditFailure(Exception):
    pass


def check(condition, message):
    if not condition:
        raise AuditFailure(message)


def load_exec(name):
    return json.loads((GOLDENS / name / "contract.midnight-exec.json.golden").read_text())


def audit_enrolled_shapes(exec_ir, *, name):
    """Assert the exact C1 enrolled audit shape; raise AuditFailure otherwise."""
    by_id = {d["id"]: d for d in exec_ir["descriptors"]}
    for d in exec_ir["descriptors"]:
        if d.get("kind") != "map":
            continue
        check(d.get("compactType") == ENROLLED,
              f"{name}: map descriptor {d['id']} is outside the enrolled subset")
        for role, expected in (("key", ENROLLED_KEY), ("value", ENROLLED_VALUE)):
            ref = d.get(role)
            check(isinstance(ref, dict), f"{name}: map descriptor {d['id']} lacks {role} ref")
            check(ref.get("compactType") == expected,
                  f"{name}: map descriptor {d['id']} {role} is not {expected}")
            target = by_id.get(ref.get("descriptor"))
            check(target is not None and target.get("compactType") == expected,
                  f"{name}: map descriptor {d['id']} {role} ref dangles or mismatches")
        for scalar_field in ("bits", "max", "length"):
            check(d.get(scalar_field) is None,
                  f"{name}: map descriptor {d['id']} carries scalar field {scalar_field}")
    cells = {c["index"]: c for c in exec_ir["cells"]}
    for c in exec_ir["cells"]:
        desc = by_id[c["descriptor"]]
        if desc.get("kind") == "map":
            check(c.get("initial") == {"kind": "map-initial"},
                  f"{name}: map cell {c['index']} lacks the empty-map constructor initial")
    for circuit in exec_ir["circuits"]:
        wires = {w["id"]: by_id[w["descriptor"]]["compactType"]
                 for w in circuit["wires"]}
        for s in circuit["body"]:
            step = s.get("step")
            if step not in ("query-map-read", "query-map-insert"):
                continue
            check(s.get("cell") in cells, f"{name}: map step targets unknown cell")
            check(s.get("descriptor") == cells[s["cell"]]["descriptor"],
                  f"{name}: map step descriptor is not its cell descriptor")
            check(by_id[s["descriptor"]].get("compactType") == ENROLLED,
                  f"{name}: map step uses a non-enrolled descriptor")
            check(wires.get(s.get("keyWire")) == ENROLLED_KEY,
                  f"{name}: map step key wire is not {ENROLLED_KEY}")
            if step == "query-map-read":
                check(wires.get(s.get("into")) == ENROLLED_VALUE,
                      f"{name}: map read result wire is not {ENROLLED_VALUE}")
            else:
                check(wires.get(s.get("valueWire")) == ENROLLED_VALUE,
                      f"{name}: map insert value wire is not {ENROLLED_VALUE}")
                check(isinstance(s.get("disclosure"), bool),
                      f"{name}: map insert lacks its disclosure flag")
                semantics = s.get("mapWrite")
                check(isinstance(semantics, dict), f"{name}: map insert lacks write semantics")
                check(semantics.get("operation") == "insert",
                      f"{name}: audit admits insert operations only")
                check(semantics.get("readModifyWrite") is False,
                      f"{name}: audit admits plain inserts only")


def mutate(exec_ir, path, value):
    """Set (possibly deleting with value=None) a dotted path of keys/indices."""
    target = exec_ir
    *parents, leaf = path
    for part in parents:
        target = target[part]
    if value is None:
        del target[leaf]
    else:
        target[leaf] = value
    return exec_ir


def base_c1():
    return load_exec("map_read_js")


def insert_step_index(exec_ir):
    for ci, circuit in enumerate(exec_ir["circuits"]):
        for si, step in enumerate(circuit["body"]):
            if step.get("step") == "query-map-insert":
                return ci, si
    raise AuditFailure("no query-map-insert step to mutate")


def map_descriptor_index(exec_ir):
    for di, desc in enumerate(exec_ir["descriptors"]):
        if desc.get("kind") == "map":
            return di
    raise AuditFailure("no map descriptor to mutate")


def value_wire_id(exec_ir):
    by_id = {d["id"]: d for d in exec_ir["descriptors"]}
    for circuit in exec_ir["circuits"]:
        for wire in circuit["wires"]:
            if by_id[wire["descriptor"]].get("compactType") == ENROLLED_VALUE:
                return wire["id"]
    raise AuditFailure("no value-typed wire to swap in")


def mutations():
    mutated = []
    c1 = base_c1()
    ci, si = insert_step_index(c1)
    di = map_descriptor_index(c1)
    foreign_key_wire = value_wire_id(c1)
    cases = [
        ("wrong-cell-index", ("circuits", ci, "body", si, "cell"), 1),
        ("scalar-zero-map-initial", ("cells", 0, "initial"), {"kind": "uint", "value": "0"}),
        ("non-enrolled-map-shape", ("descriptors", di, "compactType"),
         "Map<Bytes<32>, Uint<32>>"),
        ("read-modify-write", ("circuits", ci, "body", si, "mapWrite", "readModifyWrite"),
         True),
        ("key-wire-holds-value-type", ("circuits", ci, "body", si, "keyWire"),
         foreign_key_wire),
        ("missing-write-semantics", ("circuits", ci, "body", si, "mapWrite"), None),
        ("descriptor-cell-mismatch", ("circuits", ci, "body", si, "descriptor"), "d1"),
    ]
    for label, path, value in cases:
        mutated.append((label, mutate(copy.deepcopy(base_c1()), path, value)))
    return mutated


def phase_a():
    rows = []
    for name in ACCEPT:
        audit_enrolled_shapes(load_exec(name), name=name)
        rows.append({"golden": name, "audit": "accept"})
    for name in REFUSE_SHAPE:
        try:
            audit_enrolled_shapes(load_exec(name), name=name)
        except AuditFailure:
            rows.append({"golden": name, "audit": "refuse-outside-enrolled-subset"})
        else:
            raise AuditFailure(f"{name}: non-enrolled shape passed the audit")
    for label, mutated in mutations():
        try:
            audit_enrolled_shapes(mutated, name=f"map_read_js+{label}")
        except AuditFailure:
            rows.append({"mutation": label, "audit": "refuse"})
        else:
            raise AuditFailure(f"mutation {label}: malformed shape passed the audit")
    return rows


def outside_checkout(path):
    current = path.resolve()
    while True:
        if (current / ".git").exists():
            return False
        parent = current.parent
        if parent == current:
            return True
        current = parent


def phase_c(bundle, runtime_root, private_dir):
    if not outside_checkout(private_dir):
        raise AuditFailure("private capture directory must live outside any checkout")
    full_env = dict(os.environ)
    full_env.update({
        "CABOL_MIDNIGHT_MAP_AUDIT_BUNDLE": str(bundle),
        "CABOL_MIDNIGHT_SDK_ROOT": str(runtime_root),
        "CABOL_MIDNIGHT_MAP_PRIVATE_DIR": str(private_dir),
    })
    completed = subprocess.run(["node", "--test", str(MATRIX)], cwd=ROOT,
                               env=full_env, capture_output=True, text=True, timeout=600)
    captures = []
    for path in sorted(private_dir.iterdir()):
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        captures.append({"file": path.name, "sha256": digest, "size": path.stat().st_size})
    return {"returncode": completed.returncode, "captures": captures,
            "tail": completed.stderr[-2000:] if completed.returncode else ""}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report", type=Path, required=True)
    parser.add_argument("--bundle", type=Path)
    parser.add_argument("--runtime-root", type=Path)
    parser.add_argument("--private-dir", type=Path)
    options = parser.parse_args()
    rows = phase_a()
    print(f"phase A: enrolled-shape audit over {len(rows)} golden/mutation cases passed",
          flush=True)
    matrix = {"status": "not-run-awaiting-controller-heavy-gate"}
    if options.bundle or options.runtime_root or options.private_dir:
        if not (options.bundle and options.runtime_root and options.private_dir):
            raise AuditFailure("--bundle, --runtime-root and --private-dir are required together")
        matrix = phase_c(options.bundle, options.runtime_root, options.private_dir)
        print(f"phase C: node matrix returncode={matrix['returncode']} "
              f"captures={len(matrix['captures'])}", flush=True)
    candidate = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT,
                                        text=True).strip()
    report = {"format": "cabol-midnight-map-native-m5", "version": 1,
              "candidate": candidate, "enrolled": ENROLLED,
              "phaseA": rows, "matrix": matrix,
              "limits": {"mapProductAdmission": "refused",
                         "promotion": "controller-decision-after-N2-N3",
                         "payloadsInReport": "never"}}
    options.report.parent.mkdir(parents=True, exist_ok=True)
    options.report.write_text(json.dumps(report, indent=2) + "\n")


if __name__ == "__main__":
    try:
        main()
    except AuditFailure as error:
        print(f"midnight_map_native: FAIL {error}", file=sys.stderr)
        sys.exit(1)
