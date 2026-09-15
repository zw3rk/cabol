#!/usr/bin/env python3
"""Milestone B checks over records emitted by the compiler-libs producer."""
from __future__ import annotations

import hashlib
import json
from pathlib import Path
import subprocess
import tempfile
import unittest

HERE = Path(__file__).resolve().parent
ROOT = HERE.parents[2]
PRODUCER = ROOT / "_build" / "default" / "scripts" / "host_evidence" / "host_evidence_main.exe"
sys_path = ROOT / "scripts" / "host_evidence"
import sys
sys.path.insert(0, str(sys_path))
from contract import host_identity, load_strict_json, strict_bundle, SourceRef


FIXTURES = [fixture for fixture in
            sorted((HERE / "syntax").glob("*.ml")) + sorted((HERE / "syntax").glob("*.mli"))
            if not fixture.name.startswith("negative_")]


def node_id(host: str, node: dict) -> str:
    def enc(value: str) -> str:
        raw = value.encode()
        return f"{len(raw)}:{value}"
    path = "/".join(
        f"field:{edge['name']}" if edge["kind"] == "field"
        else f"element:{edge['name']}:{edge['index']}"
        for edge in node["path"])
    span = node["span"]
    payload = "".join(map(enc, (
        "host-evidence-v1", "node", host, path, node["constructor"],
        str(span["start_byte"]), str(span["end_byte"]), str(span["ghost"]).lower())))
    return hashlib.sha256(payload.encode()).hexdigest()


class MilestoneB(unittest.TestCase):
    def emit(self, fixture: Path) -> dict:
        self.assertTrue(PRODUCER.exists(), "run bounded host-evidence-build first")
        with tempfile.TemporaryDirectory() as directory:
            report = Path(directory) / "bundle.json"
            result = subprocess.run(
                [str(PRODUCER), "generate", str(ROOT), str(report),
                 str(fixture.relative_to(ROOT))],
                text=True, capture_output=True, timeout=30)
            self.assertEqual(result.returncode, 0, result.stderr)
            value = load_strict_json(str(report))
            strict_bundle(value)
            return value["hosts"][0]

    def test_every_compiler_controlled_fixture_has_exact_physical_and_structural_records(self) -> None:
        for fixture in FIXTURES:
            with self.subTest(fixture=fixture.name):
                host = self.emit(fixture)
                source = host["source"]
                raw = fixture.read_bytes()
                self.assertEqual(source["bytes"], len(raw))
                self.assertEqual(source["sha256"], hashlib.sha256(raw).hexdigest())
                self.assertEqual(host["host_id"], host_identity(SourceRef(
                    source["repo_path"], source["git_mode"], source["git_oid"],
                    source["sha256"], source["bytes"])))
                paths = {json.dumps(item["node"]["path"], sort_keys=True): item["node"]
                         for item in host["nodes"]}
                self.assertEqual(len(paths), len(host["nodes"]))
                for item in host["nodes"]:
                    node = item["node"]
                    self.assertEqual(node["host"], host["host_id"])
                    self.assertLessEqual(node["span"]["end_byte"], len(raw))
                    for edge, child in ((x["edge"], x["child"]) for x in item["children"]):
                        child_path = node["path"] + [edge]
                        child_node = paths.get(json.dumps(child_path, sort_keys=True))
                        self.assertIsNotNone(child_node)
                        self.assertEqual(child, node_id(host["host_id"], child_node))

    def test_declarations_and_occurrences_are_actual_source_records(self) -> None:
        host = self.emit(HERE / "syntax" / "pattern_matrix.ml")
        declarations = host["declarations"]
        occurrences = host["pattern_occurrences"]
        self.assertTrue(declarations)
        self.assertTrue(occurrences)
        declaration_ids = {decl["id"] for decl in declarations}
        self.assertTrue(
            {occ["logical_binding"] for occ in occurrences} <= declaration_ids)
        for declaration in declarations:
            origin = declaration["origin"]
            self.assertEqual(origin["kind"], "source")
            self.assertTrue(origin["name_occurrences"])
            self.assertTrue(all(item["host"] == host["host_id"]
                                for item in origin["name_occurrences"]))

    def test_applications_preserve_callee_and_exact_argument_vectors(self) -> None:
        host = self.emit(HERE / "syntax" / "applications_and_metadata.ml")
        applications = host["applications"]
        self.assertGreaterEqual(len(applications), 5)
        vectors = [
            [(item["position"], item["label"]) for item in app["arguments"]]
            for app in applications]
        self.assertIn([(0, ""), (1, "")], vectors)
        self.assertIn([(0, "~f"), (1, "")], vectors)
        self.assertIn([(0, "~pos"), (1, "~len"), (2, "")], vectors)
        for app in applications:
            self.assertEqual(app["callee"]["host"], host["host_id"])
            positions = [item["position"] for item in app["arguments"]]
            self.assertEqual(positions, list(range(len(positions))))
            self.assertEqual(app["callee_resolution"]["kind"], "needs_context")
            self.assertEqual(len(app["callee_resolution"]["context_obligation"]), 64)

    def test_independent_checker_accepts_each_positive_source(self) -> None:
        for fixture in FIXTURES:
            with self.subTest(fixture=fixture.name), tempfile.TemporaryDirectory() as directory:
                report = Path(directory) / "bundle.json"
                relative = str(fixture.relative_to(ROOT))
                result = subprocess.run(
                    [str(PRODUCER), "generate", str(ROOT), str(report), relative],
                    text=True, capture_output=True, timeout=30)
                self.assertEqual(result.returncode, 0, result.stderr)
                result = subprocess.run(
                    [str(PRODUCER), "check", str(ROOT), str(report), relative],
                    text=True, capture_output=True, timeout=30)
                self.assertEqual(result.returncode, 0, result.stderr)


if __name__ == "__main__":
    unittest.main()
