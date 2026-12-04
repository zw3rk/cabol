"""Stage 1 manifest and authority checks. No claim about later H1 stages."""
import json
from pathlib import Path
import tempfile
import unittest

from checker_contract import Accepted
from identities import canonical
from source_oracle import HERE, ROOT, PIN, load_authority
from test_schema import SCHEMA_NEGATIVES


class Stage1Authority(unittest.TestCase):
    def test_exact_git_pin_tree_mode_blob_length_and_bytes(self):
        authority = load_authority(ROOT, PIN, HERE / "fixtures.json")
        self.assertEqual(authority.commit, PIN)
        self.assertEqual(len(authority.sources), 8)
        for source in authority.sources:
            self.assertEqual((ROOT / source.repo_path).read_bytes(), source.data)
            self.assertEqual(source.git_mode, "100644")

    def test_each_pinned_identity_component_is_enforced(self):
        manifest = json.loads((HERE / "fixtures.json").read_bytes())
        attacks = [("commit", "0" * 40), ("tree", "0" * 40), ("git_mode", "100755"),
                   ("git_oid", "0" * 40), ("sha256", "0" * 64), ("bytes", 0)]
        with tempfile.TemporaryDirectory() as temporary:
            path = Path(temporary) / "manifest.json"
            for field, value in attacks:
                candidate = json.loads(canonical(manifest))
                target = candidate["pin"] if field in ("commit", "tree") else candidate["sources"]["direct"]["identity"]
                target[field] = value
                path.write_bytes(canonical(candidate))
                with self.subTest(field=field), self.assertRaises(ValueError):
                    load_authority(ROOT, PIN, path)

    def test_authority_carries_no_contract_verdict_or_mutation_metadata(self):
        authority = load_authority(ROOT, PIN, HERE / "fixtures.json")
        forbidden = {"mutations", "mutation_id", "code", "positive", "expected", "adapters", "transports", "counts"}
        def inspect(value):
            if isinstance(value, dict):
                self.assertFalse(set(value) & forbidden)
                for child in value.values():
                    inspect(child)
            elif isinstance(value, list):
                for child in value:
                    inspect(child)
        inspect(authority.config())
        for file in authority.trusted_files:
            inspect(json.loads(file.data))

    def test_rejection_phase_uses_only_the_frozen_three_phases(self):
        from checker_contract import Rejected
        for phase in ("schema", "selection", "semantic"):
            self.assertEqual(Rejected(phase, "CODE", "subject", "fact").phase, phase)
        with self.assertRaises(ValueError):
            Rejected("authority", "CODE", "subject", "fact")

    def test_typed_witness_registers_the_actual_selected_environment(self):
        facts = json.loads((HERE / "source_facts.json").read_bytes())
        self.assertEqual(facts["typed"].get("environment"), [
            {"name": "direct", "declaration": [4, 10, False]},
            {"name": "other", "declaration": [19, 24, False]},
        ])

    def test_aggregate_supervisor_stops_later_tests_after_timeout(self):
        import sys
        from run import supervise
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            sentinel = root / "later-test-ran"
            normal = [sys.executable, "-c", "from pathlib import Path; Path('positive').write_text('ok')"]
            self.assertEqual(supervise(normal, 5, cwd=root), 0)
            self.assertTrue((root / "positive").exists())
            worker = root / "swallowing_worker.py"
            worker.write_text("""import signal, time, unittest
from pathlib import Path
class SwallowsTimeout(unittest.TestCase):
    def test_a_wait(self):
        signal.signal(signal.SIGTERM, lambda *_: None)
        signal.signal(signal.SIGALRM, lambda *_: (_ for _ in ()).throw(TimeoutError()))
        signal.alarm(1)
        time.sleep(10)
    def test_z_sentinel(self):
        Path('later-test-ran').write_text('ran')
unittest.main()
""")
            self.assertEqual(supervise([sys.executable, str(worker)], 0.2, cwd=root, grace_seconds=0.1), 124)
            self.assertFalse(sentinel.exists())

    def test_control_evidence_is_retained_once_without_updating_expectations(self):
        from source_oracle import CapturedFile, CommandObservation, Observations, retain_controls
        authority = load_authority(ROOT, PIN, HERE / "fixtures.json")
        before = {file.path: file.data for file in authority.trusted_files}
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            scratch = root / "controls"
            scratch.mkdir()
            artifact = scratch / "unit.cmi"
            artifact.write_bytes(b"schema-only-output")
            command = CommandObservation(("test-double", "argument"), str(scratch), b"raw stdout", b"raw stderr", 0)
            observations = Observations(authority.authority_ref, scratch, b"[]", b"{}", b"[]",
                                        (command,), (CapturedFile.capture(artifact),))
            destination = root / "controller-selected-evidence"
            retain_controls(authority, observations, destination)
            self.assertEqual((destination / "files/unit.cmi").read_bytes(), artifact.read_bytes())
            self.assertEqual((destination / "commands/000.stdout").read_bytes(), b"raw stdout")
            self.assertEqual((destination / "commands/000.stderr").read_bytes(), b"raw stderr")
            receipt = json.loads((destination / "receipt.json").read_bytes())
            self.assertEqual(receipt["commands"][0]["argv"], ["test-double", "argument"])
            self.assertEqual(receipt["commands"][0]["returncode"], 0)
            self.assertEqual(receipt.get("evidence_kind"), "raw-controls")
            self.assertEqual(receipt.get("qualification"), "not-evaluated")
            self.assertNotIn("accepted", receipt)
            self.assertNotIn("contract_verdict", receipt)
            with self.assertRaises(FileExistsError):
                retain_controls(authority, observations, destination)
            for path, raw in before.items():
                self.assertEqual(path.read_bytes(), raw)

    def test_stage1_manifest_counts_are_separate_and_explicit(self):
        manifest = json.loads((HERE / "stage1_manifest.json").read_bytes())
        self.assertEqual(manifest["stage"], 1)
        self.assertIs(manifest["complete_h1"], False)
        self.assertEqual(len(manifest["subjects"]), 2)
        self.assertEqual(len(manifest["mutations"]), 2)
        self.assertEqual(manifest["counts"], {"registered_decisions": 2, "positives": 2,
            "semantic_negatives": 2, "schema_negative_cases": len(SCHEMA_NEGATIVES),
            "transport_plans": 3, "adapters": 16, "classified_product_gaps": 0})
        self.assertEqual({row["decision_id"] for row in manifest["subjects"]},
                         {row["decision_id"] for row in manifest["mutations"]})


if __name__ == "__main__":
    unittest.main()
