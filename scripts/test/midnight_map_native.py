#!/usr/bin/env python3
"""M5 map-native matrix driver: structural-shape audit plus gated runtime matrix.

Phase A (always runs, stdlib python3 only): structural enrolled-shape audit
over the committed map exec-IR goldens plus nested ABI map boundaries where
an ABI golden exists. map_read_js (C1 exec-only, no ABI golden),
map_insert_twice (repeated inserts) and map_insert_abi must satisfy the C1
Map<Bytes<32>, Uint<64>> audit shape with disclosure=true on inserts and no
scalar query carrying map state; map_data_insert (Map<Bytes<32>, Field>)
must be refused as outside the enrolled subset. In-memory mutations (wrong
cell, scalar-zero map initial, non-enrolled map shape, read-modify write,
key/value wire swap, missing write semantics, descriptor/cell mismatch,
disclosure-false, scalar query carrying map state, empty mapOf {},
contradictory key/value widths/types) must each violate the audit rule. This
documents the rule (structural shape only, not C1 artifact/circuit
enrollment); qualification itself is owned by
Direct_executor_template.validate_map_audit through the gated OCaml/Node
runs below, never by this script. A nonzero Node matrix exit propagates as a
nonzero driver exit; failure metadata is sanitized (no stderr text, no
payloads) and only files created by the run are recorded.

Phase C (only with --bundle/--runtime-root/--private-dir): runs the scoped
Node runtime matrix against a controller-built C1 audit bundle and records
digests/sizes of the private SDK /check capture files. Capture bytes are
written only into the private directory (required to live outside any
checkout) using the upstream SDK serializer; payloads, witnesses, and
preimages never enter the report, logs, or Git. Proof-server logging stays
INFO, never DEBUG.

Phase D (only with --profile/--capture-metadata alongside the Phase C trio):
runs scripts/test/midnight_map_native_capture.mjs, the standalone bounded
capture+proof harness. It drives the enrolled C1 insert_and_read call through
the actual pinned SDK serializer and proof provider, captures the exact SDK
/check request body off the wire through a bounded ephemeral localhost proxy
(raw bytes are saved only in the private directory, atomic write, mode 600,
BEFORE forwarding exact unchanged bytes upstream), runs the actual SDK
check (same preimage bytes as prove) then /prove, and finishes with a local
ledger verification with contract/native proofs enforced. The harness writes
a public metadata file (source/artifact identities, key hashes, ledger
layout, full-contract-state digest, publicInitialState entries, call-argument
strings, sanitized stage, observed check/prove/verify outcome); this driver
embeds that public metadata only. A nonzero harness exit propagates as a
nonzero driver exit with sanitized failure metadata (no stderr text, no
payloads).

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
CAPTURE = Path(__file__).with_name("midnight_map_native_capture.mjs")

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
    """Assert the C1 enrolled audit shape (structural only); raise otherwise.

    This documents the rule; qualification itself is owned by
    Direct_executor_template.validate_map_audit, never by this script.
    """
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
            if step in ("query-read", "query-write"):
                # Runtime scalar state codecs cannot handle StateMap, even in
                # audit mode: scalar steps must never carry map descriptors.
                desc_id = s.get("descriptor")
                check(desc_id is not None and by_id.get(desc_id, {}).get("compactType") != ENROLLED,
                      f"{name}: scalar {step} carries map state")
                cell = cells.get(s.get("cell"))
                if cell is not None:
                    check(by_id.get(cell["descriptor"], {}).get("compactType") != ENROLLED,
                          f"{name}: scalar {step} targets a map cell")
                continue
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
                check(s.get("disclosure") is True,
                      f"{name}: map insert requires disclosure=true")
                semantics = s.get("mapWrite")
                check(isinstance(semantics, dict), f"{name}: map insert lacks write semantics")
                check(semantics.get("operation") == "insert",
                      f"{name}: audit admits insert operations only")
                check(semantics.get("readModifyWrite") is False,
                      f"{name}: audit admits plain inserts only")


def audit_abi_map_shapes(abi, *, name):
    """Assert exact nested ABI map key/value boundaries; raise otherwise.

    Key must be Bytes<32> with exact width 32 / bytes kind / exact policy;
    value must be Uint<64> with uint kind and minimum 0; mapOf must declare
    BYTESTRING/INTEGER consistently with the descriptor. Empty mapOf {} or
    contradictory widths/types refuse. Structural only, mirroring
    Direct_executor_template.validate_map_audit.
    """
    storage = abi.get("declarationAbi", {}).get("storage", [])
    for row in storage:
        if row.get("compactType") != ENROLLED:
            continue
        check(row.get("boundaryKind") == "map",
              f"{name}: map storage row lacks the map boundary kind")
        for width_field in ("exactByteLength", "byteLengthPolicy", "minimumInteger"):
            check(row.get(width_field) is None,
                  f"{name}: map storage row carries scalar width {width_field}")
        map_of = row.get("mapOf")
        check(isinstance(map_of, dict), f"{name}: map row lacks its map declaration")
        check(map_of.get("key_type") == "BYTESTRING",
              f"{name}: map declaration key is not BYTESTRING")
        check(map_of.get("value_type") == "INTEGER",
              f"{name}: map declaration value is not INTEGER")
        boundary = row.get("mapBoundary")
        check(isinstance(boundary, dict), f"{name}: map row lacks its key/value boundary")
        key = boundary.get("key")
        check(isinstance(key, dict), f"{name}: map boundary lacks its key boundary")
        check(key.get("compactType") == ENROLLED_KEY,
              f"{name}: map key is not {ENROLLED_KEY}")
        check(key.get("boundaryKind") == "bytes",
              f"{name}: map key lacks the bytes boundary kind")
        check(key.get("exactByteLength") == 32,
              f"{name}: map key lacks exact width 32")
        check(key.get("byteLengthPolicy") == "exact",
              f"{name}: map key lacks the exact byte policy")
        check(key.get("mapType") == "BYTESTRING",
              f"{name}: map key is not BYTESTRING")
        value = boundary.get("value")
        check(isinstance(value, dict), f"{name}: map boundary lacks its value boundary")
        check(value.get("compactType") == ENROLLED_VALUE,
              f"{name}: map value is not {ENROLLED_VALUE}")
        check(value.get("boundaryKind") == "uint",
              f"{name}: map value lacks the uint boundary kind")
        check(value.get("minimumInteger") == 0,
              f"{name}: map value lacks minimum 0")
        check(value.get("exactByteLength") is None,
              f"{name}: map value carries byte width")
        check(value.get("byteLengthPolicy") is None,
              f"{name}: map value carries byte policy")
        check(value.get("mapType") == "INTEGER",
              f"{name}: map value is not INTEGER")


def load_abi(name):
    path = GOLDENS / name / "contract.midnight-abi.json.golden"
    if not path.exists():
        return None
    return json.loads(path.read_text())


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
        ("disclosure-false", ("circuits", ci, "body", si, "disclosure"), False),
    ]
    for label, path, value in cases:
        mutated.append((label, mutate(copy.deepcopy(base_c1()), path, value)))
    scalar_smuggled = copy.deepcopy(base_c1())
    smuggled = scalar_smuggled["circuits"][ci]["body"][si]
    smuggled["step"] = "query-write"
    smuggled["valueWire"] = smuggled.pop("valueWire")
    smuggled.pop("mapWrite", None)
    smuggled.pop("keyWire", None)
    mutated.append(("scalar-query-carries-map-state", scalar_smuggled))
    return mutated


def abi_mutations():
    base = load_abi("map_insert_twice")
    if base is None:
        raise AuditFailure("map_insert_twice ABI golden is missing")
    cases = []
    empty_map_of = copy.deepcopy(base)
    empty_map_of["declarationAbi"]["storage"][0]["mapOf"] = {}
    cases.append(("empty-mapOf", empty_map_of))
    narrow_key = copy.deepcopy(base)
    narrow_key["declarationAbi"]["storage"][0]["mapBoundary"]["key"]["exactByteLength"] = 16
    narrow_key["declarationAbi"]["storage"][0]["mapBoundary"]["key"]["compactType"] = "Bytes<16>"
    cases.append(("contradictory-key-width", narrow_key))
    narrow_value = copy.deepcopy(base)
    narrow_value["declarationAbi"]["storage"][0]["mapBoundary"]["value"]["compactType"] = "Uint<32>"
    narrow_value["declarationAbi"]["storage"][0]["mapOf"]["value_type"] = "DATA"
    cases.append(("contradictory-value-type", narrow_value))
    return cases


def phase_a():
    rows = []
    for name in ACCEPT:
        audit_enrolled_shapes(load_exec(name), name=name)
        abi = load_abi(name)
        if abi is None:
            rows.append({"golden": name, "audit": "accept-exec-only-no-abi-golden"})
        else:
            audit_abi_map_shapes(abi, name=name)
            rows.append({"golden": name, "audit": "accept"})
    for name in REFUSE_SHAPE:
        refused = False
        try:
            audit_enrolled_shapes(load_exec(name), name=name)
        except AuditFailure:
            refused = True
        abi = load_abi(name)
        if abi is not None:
            try:
                audit_abi_map_shapes(abi, name=name)
            except AuditFailure:
                refused = True
        if refused:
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
    for label, mutated_abi in abi_mutations():
        try:
            audit_abi_map_shapes(mutated_abi, name=f"map_insert_twice+{label}")
        except AuditFailure:
            rows.append({"mutation": label, "audit": "refuse"})
        else:
            raise AuditFailure(f"mutation {label}: malformed ABI passed the audit")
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
    before = {p.name for p in private_dir.iterdir()} if private_dir.exists() else set()
    full_env = dict(os.environ)
    full_env.update({
        "CABOL_MIDNIGHT_MAP_AUDIT_BUNDLE": str(bundle),
        "CABOL_MIDNIGHT_SDK_ROOT": str(runtime_root),
        "CABOL_MIDNIGHT_MAP_PRIVATE_DIR": str(private_dir),
    })
    completed = subprocess.run(["node", "--test", str(MATRIX)], cwd=ROOT,
                               env=full_env, capture_output=True, text=True, timeout=600)
    # Record only files this run created; never sweep preexisting contents.
    # The report carries digests/sizes only — no payloads, no stderr text.
    captures = []
    for path in sorted(private_dir.iterdir()):
        if path.name in before or not path.is_file():
            continue
        digest = hashlib.sha256(path.read_bytes()).hexdigest()
        captures.append({"file": path.name, "sha256": digest, "size": path.stat().st_size})
    return {"returncode": completed.returncode,
            "captures": captures,
            "failure": None if completed.returncode == 0 else {
                "kind": "node-matrix-nonzero",
                "returncode": completed.returncode,
                "stdoutBytes": len(completed.stdout or ""),
                "stderrBytes": len(completed.stderr or ""),
                "newCaptures": len(captures)}}


def phase_d(bundle, runtime_root, private_dir, profile, metadata_out,
             circuit="insert_and_read", call_value=None):
    """Run the standalone bounded capture+proof harness (controller-scheduled).

    The harness writes raw /check and /prove bytes only into the private
    directory and a public metadata file to metadata_out. Only the public
    metadata (parsed JSON, never payloads) is embedded below; stderr text is
    never recorded. Each run proves exactly one desired circuit:
    insert_and_read from the empty state, or read_balance seeded by an
    authentic direct-provider insert (seed bodies never enter the capture).
    """
    if not outside_checkout(private_dir):
        raise AuditFailure("private capture directory must live outside any checkout")
    if circuit not in ("insert_and_read", "read_balance"):
        raise AuditFailure("capture circuit is outside the enrolled subset")
    if call_value is not None:
        if not call_value.isdigit() or int(call_value) < 0 or int(call_value) > 2**64 - 1:
            raise AuditFailure("capture call value is outside exact Uint64")
    cmd = ["node", str(CAPTURE), str(bundle), str(runtime_root), str(private_dir),
           "--profile", str(profile), "--metadata-out", str(metadata_out),
           "--circuit", circuit]
    if call_value is not None:
        cmd += ["--call-value", call_value]
    completed = subprocess.run(cmd, cwd=ROOT, capture_output=True, text=True, timeout=600)
    metadata = None
    try:
        metadata = json.loads(Path(metadata_out).read_text())
        if not isinstance(metadata, dict):
            metadata = None
    except (OSError, ValueError):
        metadata = None
    # The public metadata carries identities/shape/outcome only by
    # construction; drop anything unexpected rather than propagating it.
    if isinstance(metadata, dict):
        allowed = {"format", "version", "enrolled", "circuit", "bundleExecSha256",
                   "bzkir", "keySizes", "keyHashes", "sourceSha256", "initialState",
                   "stateValueType", "bundleCircuits", "bundleOperations",
                   "ledgerLayout", "publicInitialState", "call", "callArguments",
                   "callInputs", "callValue", "checkObserved", "checkCount", "check",
                   "proveObserved", "proveCount", "prove", "bindingOverride",
                   "seedApplied", "proveOk", "responseCaptured", "responseCount",
                   "response",
                   "verifyOk", "outcome", "stage", "proofServerHost", "endpoints",
                   "errorLocations"}
        metadata = {key: metadata[key] for key in allowed if key in metadata}
    return {"returncode": completed.returncode, "metadata": metadata,
            "failure": None if completed.returncode == 0 else {
                "kind": "capture-harness-nonzero",
                "returncode": completed.returncode,
                "stdoutBytes": len(completed.stdout or ""),
                "stderrBytes": len(completed.stderr or ""),
                "checkObserved": bool(isinstance(metadata, dict)
                                      and metadata.get("checkObserved"))}}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--report", type=Path, required=True)
    parser.add_argument("--bundle", type=Path)
    parser.add_argument("--runtime-root", type=Path)
    parser.add_argument("--private-dir", type=Path)
    parser.add_argument("--profile", type=Path)
    parser.add_argument("--capture-metadata", type=Path)
    parser.add_argument("--capture-circuit", default="insert_and_read")
    parser.add_argument("--call-value", default=None)
    options = parser.parse_args()
    rows = phase_a()
    print(f"phase A: enrolled-shape audit over {len(rows)} golden/mutation cases passed",
          flush=True)
    matrix = {"status": "not-run-awaiting-controller-heavy-gate"}
    matrix_failed = False
    if options.bundle or options.runtime_root or options.private_dir:
        if not (options.bundle and options.runtime_root and options.private_dir):
            raise AuditFailure("--bundle, --runtime-root and --private-dir are required together")
        matrix = phase_c(options.bundle, options.runtime_root, options.private_dir)
        print(f"phase C: node matrix returncode={matrix['returncode']} "
              f"newCaptures={len(matrix['captures'])}", flush=True)
        matrix_failed = matrix["returncode"] != 0
    capture = {"status": "not-run-awaiting-controller-heavy-gate"}
    capture_failed = False
    if options.profile or options.capture_metadata:
        if not (options.bundle and options.runtime_root and options.private_dir
                and options.profile and options.capture_metadata):
            raise AuditFailure("--profile and --capture-metadata require "
                               "--bundle, --runtime-root and --private-dir together")
        capture = phase_d(options.bundle, options.runtime_root, options.private_dir,
                          options.profile, options.capture_metadata,
                          circuit=options.capture_circuit, call_value=options.call_value)
        print(f"phase D: capture harness circuit={options.capture_circuit} "
              f"returncode={capture['returncode']} "
              f"checkObserved={bool(isinstance(capture.get('metadata'), dict) and capture['metadata'].get('checkObserved'))}",
              flush=True)
        capture_failed = capture["returncode"] != 0
    candidate = subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT,
                                        text=True).strip()
    report = {"format": "cabol-midnight-map-native-m5", "version": 1,
              "candidate": candidate, "enrolled": ENROLLED,
              "phaseA": rows, "matrix": matrix, "capture": capture,
              "limits": {"mapProductAdmission": "refused",
                         "promotion": "controller-decision-after-N2-N3",
                         "payloadsInReport": "never"}}
    options.report.parent.mkdir(parents=True, exist_ok=True)
    options.report.write_text(json.dumps(report, indent=2) + "\n")
    failing = matrix_failed or capture_failed
    if failing:
        code = (matrix["returncode"] if matrix_failed else 0) or \
            (capture["returncode"] if capture_failed else 0) or 1
        print(f"midnight_map_native: FAIL returncode={code}", file=sys.stderr)
        sys.exit(code)


if __name__ == "__main__":
    try:
        main()
    except AuditFailure as error:
        print(f"midnight_map_native: FAIL {error}", file=sys.stderr)
        sys.exit(1)
