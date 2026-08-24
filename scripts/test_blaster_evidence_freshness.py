#!/usr/bin/env python3
"""Focused regressions for Blaster proof-run provenance sealing."""
from __future__ import annotations

import hashlib
import importlib.util
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT_DIR = Path(__file__).resolve().parent
REPO = SCRIPT_DIR.parent
sys.path.insert(0, str(SCRIPT_DIR))

import blaster_provenance


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def load_status_module():
    spec = importlib.util.spec_from_file_location(
        "blaster_status_under_test", SCRIPT_DIR / "blaster_status.py"
    )
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


class EvidenceFixture:
    def __init__(self, root: Path) -> None:
        self.root = root
        self.source = root / "test/contracts/example.cabol"
        self.project = root / "generated/example.blaster"
        self.uplc = self.project / "artifacts/example.uplc"
        self.cbor = self.project / "artifacts/example.single-cbor.hex"
        self.theorems = self.project / "CabolBlaster/Theorems.lean"
        self.lock = self.project / "lake-manifest.json"
        self.patch = root / "scripts/blaster_prep_cek.patch"
        for directory in (
            self.source.parent,
            self.uplc.parent,
            self.theorems.parent,
            self.patch.parent,
        ):
            directory.mkdir(parents=True, exist_ok=True)
        self.source.write_text("IDENTIFICATION DIVISION.\n", encoding="utf-8")
        self.uplc.write_text("(program 1.1.0 (con unit ()))\n", encoding="utf-8")
        self.cbor.write_text("4d01000033222220051200120011\n", encoding="utf-8")
        self.theorems.write_text("theorem product : True := by trivial\n", encoding="utf-8")
        self.lock.write_text('{"packages":[]}\n', encoding="utf-8")
        self.patch.write_text("diff --git a/PreProcess.lean b/PreProcess.lean\n", encoding="utf-8")
        manifest = {
            "source": {"filename": str(self.source)},
            "artifacts": {
                "uplc": "artifacts/example.uplc",
                "singleCborHex": "artifacts/example.single-cbor.hex",
            },
            "lean": {
                "theorems": "CabolBlaster/Theorems.lean",
                "buildTargets": ["CabolBlaster.Theorems"],
            },
            "blasterDependencies": {
                "Lean-blaster": {
                    "url": "https://example.invalid/Lean-blaster",
                    "rev": "1" * 40,
                },
                "PlutusCoreBlaster": {
                    "url": "https://example.invalid/PlutusCoreBlaster",
                    "rev": "2" * 40,
                },
            },
        }
        (self.project / "manifest.json").write_text(
            json.dumps(manifest), encoding="utf-8"
        )

    def provenance(self) -> dict:
        prep_target = (
            self.project
            / ".lake/packages/PlutusCore/PlutusCore/UPLC/PreProcess.lean"
        )
        prep_target.parent.mkdir(parents=True, exist_ok=True)
        prep_target.write_text(
            "def cabolOptimizePrepSpecialized := true\n", encoding="utf-8"
        )
        return blaster_provenance.build_provenance(
            project_dir=self.project,
            repo=self.root,
            prep_cek_patch=self.patch,
        )

    def log(self, *stamps: dict) -> Path:
        path = self.root / "proof.log"
        lines = ["generation complete"]
        lines.extend(blaster_provenance.format_stamp(stamp) for stamp in stamps)
        lines.append("Build completed successfully")
        path.write_text("\n".join(lines) + "\n", encoding="utf-8")
        return path


class BlasterEvidenceFreshnessTests(unittest.TestCase):
    def test_stamp_binds_generated_inputs_and_dependency_lock(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = EvidenceFixture(Path(directory))
            provenance = fixture.provenance()
            self.assertEqual(sha256(fixture.source), provenance["source"]["sha256"])
            self.assertEqual(sha256(fixture.uplc), provenance["artifacts"]["uplc"]["sha256"])
            self.assertEqual(
                sha256(fixture.cbor),
                provenance["artifacts"]["singleCborHex"]["sha256"],
            )
            self.assertEqual(
                sha256(fixture.theorems), provenance["theorems"]["sha256"]
            )
            self.assertEqual("applied", provenance["prepCekPatch"]["state"])
            self.assertEqual(sha256(fixture.patch), provenance["prepCekPatch"]["sha256"])
            self.assertRegex(provenance["prepCekPatch"]["targetPath"], "PreProcess.lean$")
            self.assertEqual(
                sha256(fixture.lock), provenance["dependencies"]["lockSha256"]
            )
            blaster_provenance.verify_live_provenance(
                provenance, repo=fixture.root, require_generated=True
            )

    def test_log_stamp_is_exactly_one_strict_json_record(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = EvidenceFixture(Path(directory))
            provenance = fixture.provenance()
            log = fixture.log(provenance)
            self.assertEqual(provenance, blaster_provenance.parse_log_stamp(log))

            missing = fixture.root / "missing.log"
            missing.write_text("Build completed successfully\n", encoding="utf-8")
            with self.assertRaisesRegex(blaster_provenance.ProvenanceError, "missing"):
                blaster_provenance.parse_log_stamp(missing)

            duplicate = fixture.log(provenance, provenance)
            with self.assertRaisesRegex(blaster_provenance.ProvenanceError, "duplicate"):
                blaster_provenance.parse_log_stamp(duplicate)

            malformed = fixture.root / "malformed.log"
            malformed.write_text(
                blaster_provenance.STAMP_PREFIX + "{broken}\n", encoding="utf-8"
            )
            with self.assertRaisesRegex(blaster_provenance.ProvenanceError, "malformed"):
                blaster_provenance.parse_log_stamp(malformed)

    def test_writer_seals_stamp_and_rejects_live_artifact_mismatch(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = EvidenceFixture(Path(directory))
            log = fixture.log(fixture.provenance())
            env = dict(os.environ, CABOL_BLASTER_REPO_ROOT=str(fixture.root))
            command = [
                sys.executable,
                str(SCRIPT_DIR / "write_blaster_evidence_receipt.py"),
                "example",
                "--result",
                "Valid",
                "--log",
                str(log),
                "--cabol",
                str(fixture.source),
            ]
            written = subprocess.run(command, env=env, text=True, capture_output=True)
            self.assertEqual(0, written.returncode, written.stderr)
            receipt_path = fixture.root / "test/blaster_evidence/example.json"
            receipt = json.loads(receipt_path.read_text(encoding="utf-8"))
            self.assertEqual(2, receipt["schemaVersion"])
            self.assertEqual("proof-run-v2", receipt["evidenceFormat"])
            self.assertEqual(fixture.provenance(), receipt["sealedProvenance"])

            bad_logs = {
                "missing": "Build completed successfully\n",
                "malformed": blaster_provenance.STAMP_PREFIX + "{broken}\n",
                "duplicate": (
                    blaster_provenance.format_stamp(fixture.provenance())
                    + "\n"
                    + blaster_provenance.format_stamp(fixture.provenance())
                    + "\n"
                ),
            }
            for expected, content in bad_logs.items():
                bad_log = fixture.root / f"{expected}.log"
                bad_log.write_text(content, encoding="utf-8")
                bad_command = list(command)
                bad_command[bad_command.index(str(log))] = str(bad_log)
                rejected_log = subprocess.run(
                    bad_command, env=env, text=True, capture_output=True
                )
                self.assertNotEqual(0, rejected_log.returncode)
                self.assertIn(expected, rejected_log.stderr)

            fixture.uplc.write_text("changed generated UPLC\n", encoding="utf-8")
            rejected = subprocess.run(command, env=env, text=True, capture_output=True)
            self.assertNotEqual(0, rejected.returncode)
            self.assertIn("generated artifact hash mismatch", rejected.stderr)

    def test_manifest_runner_emits_one_stamp_between_update_and_build(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = EvidenceFixture(Path(directory))
            fake_lake = fixture.root / "fake-lake"
            fake_lake.write_text(
                "#!/bin/sh\n"
                "set -eu\n"
                "case \"$1\" in\n"
                "  update) printf '%s\\n' '{\"packages\":[]}' > lake-manifest.json; "
                "echo fake-lake-update ;;\n"
                "  build) echo fake-lake-build \"$2\" ;;\n"
                "  *) exit 2 ;;\n"
                "esac\n",
                encoding="utf-8",
            )
            fake_lake.chmod(0o755)
            env = dict(
                os.environ,
                LAKE=str(fake_lake),
                BLASTER_LAKE_REUSE="0",
                BLASTER_LAKE_PRODUCT_OPT="0",
                BLASTER_LAKE_PRODUCT_BRIDGES="0",
                BLASTER_LAKE_TIMEOUT_SECONDS="5",
            )
            run = subprocess.run(
                [
                    "bash",
                    str(SCRIPT_DIR / "run_blaster_manifest.sh"),
                    str(fixture.project),
                    "CabolBlaster.Theorems",
                ],
                env=env,
                text=True,
                capture_output=True,
                timeout=30,
            )
            self.assertEqual(0, run.returncode, run.stderr)
            log = fixture.root / "runner.log"
            log.write_text(run.stdout + run.stderr, encoding="utf-8")
            provenance = blaster_provenance.parse_log_stamp(log)
            self.assertEqual("absent", provenance["prepCekPatch"]["state"])
            self.assertLess(run.stdout.index("fake-lake-update"), run.stdout.index("CABOL_BLASTER_PROVENANCE_V1"))
            self.assertLess(run.stdout.index("CABOL_BLASTER_PROVENANCE_V1"), run.stdout.index("fake-lake-build"))

    def test_changed_source_stays_stale_after_top_level_hash_refresh(self) -> None:
        status = load_status_module()
        with tempfile.TemporaryDirectory() as directory:
            fixture = EvidenceFixture(Path(directory))
            provenance = fixture.provenance()
            log = fixture.log(provenance)
            log_digest = sha256(log)
            receipt = {
                "schemaVersion": 2,
                "evidenceFormat": "proof-run-v2",
                "result": "Valid",
                "cabolHash": provenance["source"]["sha256"],
                "digest": log_digest,
                "logPath": str(log),
                "logDigest": log_digest,
                "sealedProvenanceDigest": blaster_provenance.provenance_digest(
                    provenance
                ),
                "sealedProvenance": provenance,
            }
            positive = status.classify_receipt_evidence(
                receipt, fixture.source, repo=fixture.root
            )
            self.assertEqual("Valid", positive.result)
            self.assertEqual("sealed-v2", positive.evidence_format)

            fixture.source.write_text("changed source after old Valid log\n", encoding="utf-8")
            receipt["cabolHash"] = sha256(fixture.source)  # Reproduce 6bbe67b.
            negative = status.classify_receipt_evidence(
                receipt, fixture.source, repo=fixture.root
            )
            self.assertEqual("stale", negative.result)
            self.assertEqual("sealed provenance source hash mismatch", negative.reason)

    def test_legacy_receipt_is_explicitly_unsealed_even_when_hash_matches(self) -> None:
        status = load_status_module()
        with tempfile.TemporaryDirectory() as directory:
            fixture = EvidenceFixture(Path(directory))
            legacy = {
                "result": "Valid",
                "cabolHash": sha256(fixture.source),
                "digest": "b" * 64,
            }
            classified = status.classify_receipt_evidence(
                legacy, fixture.source, repo=fixture.root
            )
            self.assertEqual("legacy-unsealed", classified.result)
            self.assertEqual("legacy-unsealed", classified.evidence_format)

            malformed_v2 = {
                "schemaVersion": 2,
                "evidenceFormat": "proof-run-v2",
                "result": "Valid",
            }
            rejected = status.classify_receipt_evidence(
                malformed_v2, fixture.source, repo=fixture.root
            )
            self.assertEqual("invalid-evidence", rejected.result)


if __name__ == "__main__":
    unittest.main(verbosity=2)
