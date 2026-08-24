#!/usr/bin/env python3
"""Focused regressions for Blaster proof-run provenance sealing."""
from __future__ import annotations

import hashlib
import functools
import importlib.util
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(SCRIPT_DIR))

import blaster_provenance


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


@functools.cache
def official_proof_tool() -> tuple[Path, dict]:
    root = blaster_provenance.current_official_proof_tools(SCRIPT_DIR.parent)
    return root, blaster_provenance.resolve_official_proof_tool(
        repo=SCRIPT_DIR.parent,
        proof_tools_root=root,
        lake_path=root / "bin/lake",
    )


def load_status_module():
    spec = importlib.util.spec_from_file_location(
        "blaster_status_under_test", SCRIPT_DIR / "blaster_status.py"
    )
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


class EvidenceFixture:
    dependency_specs = {
        "Lean-blaster": ("Blaster", "1" * 40),
        "PlutusCoreBlaster": ("PlutusCore", "2" * 40),
        "CardanoLedgerApiBlaster": ("CardanoLedgerApi", "3" * 40),
    }

    def __init__(self, root: Path) -> None:
        self.root = root
        self.source = root / "test/contracts/example.cabol"
        self.project = root / "generated/example.blaster"
        self.patch = root / "scripts/blaster_prep_cek.patch"
        self.log_path = root / "proof.log"
        self.olean = (
            self.project / ".lake/build/lib/lean/CabolBlaster/Theorems.olean"
        )
        self.source.parent.mkdir(parents=True)
        self.project.mkdir(parents=True)
        self.patch.parent.mkdir(parents=True)
        self.source.write_text("IDENTIFICATION DIVISION.\n", encoding="utf-8")
        self.patch.write_text(
            "diff --git a/PreProcess.lean b/PreProcess.lean\n", encoding="utf-8"
        )

        self.artifacts: dict[str, Path] = {}
        for name, suffix in {
            "uplc": ".uplc",
            "flat": ".flat",
            "singleCborHex": ".single-cbor.hex",
        }.items():
            path = self.project / f"artifacts/example{suffix}"
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(f"{name} bytes\n", encoding="utf-8")
            self.artifacts[name] = path

        self.lean_sources: dict[str, Path] = {}
        for key, relative in {
            "root": "CabolBlaster.lean",
            "spec": "CabolBlaster/Spec.lean",
            "prepared": "CabolBlaster/Prepared.lean",
            "obligations": "CabolBlaster/Obligations.lean",
            "theorems": "CabolBlaster/Theorems.lean",
            "diagnostics": "CabolBlaster/Diagnostics.lean",
            "optimize": "CabolBlaster/Optimize.lean",
        }.items():
            path = self.project / relative
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(f"def {key}Input := true\n", encoding="utf-8")
            self.lean_sources[key] = path

        (self.project / "lakefile.lean").write_text(
            "import Lake\nopen Lake DSL\n", encoding="utf-8"
        )
        (self.project / "lean-toolchain").write_text(
            "leanprover/lean4:v4.24.0\n", encoding="utf-8"
        )

        declared = {}
        locked = []
        for manifest_name, (package_name, revision) in self.dependency_specs.items():
            url = f"https://example.invalid/{manifest_name}"
            declared[manifest_name] = {"url": url, "rev": revision}
            locked.append(
                {
                    "url": url,
                    "type": "git",
                    "subDir": None,
                    "scope": "",
                    "rev": revision,
                    "name": package_name,
                    "manifestFile": "lake-manifest.json",
                    "inputRev": revision,
                    "inherited": False,
                    "configFile": "lakefile.lean",
                }
            )
            package = self.project / ".lake/packages" / package_name
            package.mkdir(parents=True)
            (package / "lakefile.lean").write_text(
                f"-- {package_name} source\n", encoding="utf-8"
            )
            (package / "Source.lean").write_text(
                f"def {package_name}Source := true\n", encoding="utf-8"
            )
        self.non_prep_dependency = (
            self.project / ".lake/packages/PlutusCore/Source.lean"
        )
        self.prep_target = (
            self.project
            / ".lake/packages/PlutusCore/PlutusCore/UPLC/PreProcess.lean"
        )
        self.prep_target.parent.mkdir(parents=True)
        self.prep_target.write_text(
            "def cabolOptimizePrepSpecialized := true\n", encoding="utf-8"
        )

        self.lock = self.project / "lake-manifest.json"
        self.lock.write_text(
            json.dumps(
                {
                    "version": "1.1.0",
                    "packagesDir": ".lake/packages",
                    "packages": locked,
                    "name": "cabol_blaster",
                    "lakeDir": ".lake",
                }
            )
            + "\n",
            encoding="utf-8",
        )
        manifest = {
            "source": {"filename": str(self.source)},
            "artifacts": {
                key: str(path.relative_to(self.project))
                for key, path in self.artifacts.items()
            },
            "lean": {
                "toolchain": "leanprover/lean4:v4.24.0",
                **{
                    key: str(path.relative_to(self.project))
                    for key, path in self.lean_sources.items()
                },
                "rootTarget": "CabolBlaster",
                "buildTargets": [
                    "CabolBlaster.Spec",
                    "CabolBlaster.Prepared",
                    "CabolBlaster.Obligations",
                    "CabolBlaster.Theorems",
                    "CabolBlaster.Diagnostics",
                    "CabolBlaster.Optimize",
                ],
            },
            "blasterDependencies": declared,
        }
        (self.project / "manifest.json").write_text(
            json.dumps(manifest) + "\n", encoding="utf-8"
        )
        self.proof_tools_root, self.proof_tool_identity = official_proof_tool()

    def provenance(self, *, prep: bool = True) -> dict:
        return blaster_provenance.build_provenance(
            project_dir=self.project,
            repo=self.root,
            prep_cek_patch=self.patch if prep else None,
            proof_tool_identity=self.proof_tool_identity,
        )

    def completion(self, provenance: dict) -> dict:
        self.olean.parent.mkdir(parents=True, exist_ok=True)
        self.olean.write_bytes(b"fresh theorem object\n")
        return blaster_provenance.build_completion(
            project_dir=self.project,
            repo=self.root,
            prep_cek_patch=self.patch,
            proof_tool_identity=self.proof_tool_identity,
            provenance_digest_value=blaster_provenance.provenance_digest(provenance),
            targets=["CabolBlaster.Theorems"],
        )

    def use_path_lock(self) -> None:
        vendor = self.project / "vendor"
        vendor.mkdir()
        lock = json.loads(self.lock.read_text(encoding="utf-8"))
        for package in lock["packages"]:
            name = package["name"]
            source = self.project / ".lake/packages" / name
            destination = vendor / name
            source.rename(destination)
            package.clear()
            package.update(
                {
                    "type": "path",
                    "scope": "",
                    "name": name,
                    "manifestFile": "lake-manifest.json",
                    "inherited": False,
                    "dir": f"vendor/{name}",
                    "configFile": "lakefile.lean",
                }
            )
        self.lock.write_text(json.dumps(lock) + "\n", encoding="utf-8")
        self.non_prep_dependency = self.project / "vendor/PlutusCore/Source.lean"
        self.prep_target = (
            self.project / "vendor/PlutusCore/PlutusCore/UPLC/PreProcess.lean"
        )

    def log(self, provenance: dict, completion: dict | None = None) -> Path:
        lines = [
            "generation complete",
            blaster_provenance.format_stamp(provenance),
            "[305/305] Built CabolBlaster.Theorems",
        ]
        if completion is not None:
            lines.append(blaster_provenance.format_completion(completion))
        self.log_path.write_text("\n".join(lines) + "\n", encoding="utf-8")
        return self.log_path

    def writer(self, log: Path, *, declared: str = "Valid", runner_exit: int = 0):
        env = dict(os.environ, CABOL_BLASTER_REPO_ROOT=str(self.root))
        return subprocess.run(
            [
                sys.executable,
                str(SCRIPT_DIR / "write_blaster_evidence_receipt.py"),
                "example",
                "--result",
                declared,
                "--runner-exit",
                str(runner_exit),
                "--log",
                str(log),
                "--cabol",
                str(self.source),
            ],
            env=env,
            text=True,
            capture_output=True,
        )


class BlasterEvidenceFreshnessTests(unittest.TestCase):
    def test_stamp_seals_every_generated_input_and_final_dependency_trees(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = EvidenceFixture(Path(directory))
            provenance = fixture.provenance()
            self.assertEqual(set(fixture.artifacts), set(provenance["artifacts"]))
            self.assertEqual(set(fixture.lean_sources), set(provenance["leanSources"]))
            self.assertEqual(
                {"lakefile", "leanToolchain", "lakeManifest"},
                set(provenance["buildInputs"]),
            )
            self.assertEqual(
                {"Blaster", "CardanoLedgerApi", "PlutusCore"},
                {record["name"] for record in provenance["dependencies"]["trees"]},
            )
            self.assertEqual(
                "reject", provenance["dependencies"]["treePolicy"]["symlinks"]
            )
            self.assertIn(
                ".git",
                provenance["dependencies"]["treePolicy"]["excludedDirectories"],
            )
            self.assertIn(
                ".olean",
                provenance["dependencies"]["treePolicy"]["excludedSuffixes"],
            )
            blaster_provenance.verify_live_provenance(provenance, repo=fixture.root)

            fixture.non_prep_dependency.write_text(
                "mutated after provenance stamp\n", encoding="utf-8"
            )
            with self.assertRaisesRegex(
                blaster_provenance.ProvenanceError, "dependency tree"
            ):
                blaster_provenance.verify_live_provenance(
                    provenance, repo=fixture.root
                )
            with self.assertRaisesRegex(
                blaster_provenance.ProvenanceError, "proof inputs changed"
            ):
                fixture.completion(provenance)

    def test_lock_must_match_every_declared_dependency_revision(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = EvidenceFixture(Path(directory))
            lock = json.loads(fixture.lock.read_text(encoding="utf-8"))
            lock["packages"][0]["rev"] = "f" * 40
            fixture.lock.write_text(json.dumps(lock) + "\n", encoding="utf-8")
            with self.assertRaisesRegex(
                blaster_provenance.ProvenanceError, "lock.*revision"
            ):
                fixture.provenance()

    def test_vendor_path_lock_is_bound_to_manifest_pins_and_tree_bytes(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = EvidenceFixture(Path(directory))
            fixture.prep_target.write_text("def basePrep := true\n", encoding="utf-8")
            fixture.use_path_lock()
            provenance = fixture.provenance(prep=False)
            trees = {tree["name"]: tree for tree in provenance["dependencies"]["trees"]}
            self.assertEqual("path", trees["Blaster"]["lockType"])
            self.assertEqual("Lean-blaster", trees["Blaster"]["declaredName"])
            self.assertEqual("1" * 40, trees["Blaster"]["rev"])
            self.assertRegex(trees["Blaster"]["path"], r"vendor/Blaster$")
            blaster_provenance.verify_live_provenance(provenance, repo=fixture.root)

            fixture.non_prep_dependency.write_text(
                "changed vendored source\n", encoding="utf-8"
            )
            with self.assertRaisesRegex(
                blaster_provenance.ProvenanceError, "dependency tree"
            ):
                blaster_provenance.verify_live_provenance(
                    provenance, repo=fixture.root
                )

    def test_log_records_are_canonical_single_line_bounded_strict_utf8(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = EvidenceFixture(Path(directory))
            provenance = fixture.provenance()
            log = fixture.log(provenance)
            self.assertEqual(provenance, blaster_provenance.parse_log_stamp(log))

            noncanonical = fixture.root / "noncanonical.log"
            noncanonical.write_text(
                blaster_provenance.STAMP_PREFIX + json.dumps(provenance) + "\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(
                blaster_provenance.ProvenanceError, "canonical"
            ):
                blaster_provenance.parse_log_stamp(noncanonical)

            huge = fixture.root / "huge.log"
            huge.write_text(
                blaster_provenance.STAMP_PREFIX
                + '{"field":"'
                + ("x" * (2 * 1024 * 1024))
                + '"}\n',
                encoding="utf-8",
            )
            with self.assertRaisesRegex(blaster_provenance.ProvenanceError, "size"):
                blaster_provenance.parse_log_stamp(huge)

            too_deep = json.loads(json.dumps(provenance))
            nested: object = "leaf"
            for _ in range(blaster_provenance.MAX_JSON_DEPTH + 2):
                nested = [nested]
            too_deep["source"]["path"] = nested
            deep_log = fixture.root / "deep.log"
            deep_log.write_text(
                blaster_provenance.STAMP_PREFIX
                + blaster_provenance.canonical_json(too_deep)
                + "\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(blaster_provenance.ProvenanceError, "depth"):
                blaster_provenance.parse_log_stamp(deep_log)

            invalid_utf8 = fixture.root / "invalid-utf8.log"
            invalid_utf8.write_bytes(b"ordinary\n\xff\n")
            with self.assertRaisesRegex(blaster_provenance.ProvenanceError, "UTF-8"):
                blaster_provenance.parse_log_stamp(invalid_utf8)

            duplicate = fixture.root / "duplicate.log"
            stamp = blaster_provenance.format_stamp(provenance)
            duplicate.write_text(stamp + "\n" + stamp + "\n", encoding="utf-8")
            with self.assertRaisesRegex(blaster_provenance.ProvenanceError, "duplicate"):
                blaster_provenance.parse_log_stamp(duplicate)

            completion = fixture.completion(provenance)
            completion["runnerExit"] = False
            with self.assertRaisesRegex(
                blaster_provenance.ProvenanceError, "outcome"
            ):
                blaster_provenance.validate_completion(completion)

    def test_valid_is_derived_from_same_log_completion_not_caller(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = EvidenceFixture(Path(directory))
            provenance = fixture.provenance()
            fake_success = fixture.log(provenance)
            rejected = fixture.writer(fake_success, declared="Valid", runner_exit=0)
            self.assertNotEqual(0, rejected.returncode)
            self.assertIn("completion", rejected.stderr)

            completion = fixture.completion(provenance)
            valid_log = fixture.log(provenance, completion)
            written = fixture.writer(valid_log, declared="Valid", runner_exit=0)
            self.assertEqual(0, written.returncode, written.stderr)
            receipt_path = fixture.root / "test/blaster_evidence/example.json"
            receipt = json.loads(receipt_path.read_text(encoding="utf-8"))
            self.assertEqual("Valid", receipt["result"])
            self.assertEqual(completion, receipt["sealedCompletion"])

            lied_about_exit = fixture.writer(
                valid_log, declared="Valid", runner_exit=12
            )
            self.assertNotEqual(0, lied_about_exit.returncode)
            self.assertIn("runner exit", lied_about_exit.stderr)

    def test_official_nix_tool_identity_and_make_wiring_are_accepted(self) -> None:
        root, identity = official_proof_tool()
        self.assertEqual("nix-flake", identity["authority"])
        self.assertEqual(str(root), identity["proofToolsPath"])
        self.assertEqual(str(root / "bin/lake"), identity["lakePath"])
        blaster_provenance.verify_live_proof_tool(identity)
        makefile = (SCRIPT_DIR.parent / "Makefile").read_text(encoding="utf-8")
        self.assertIn(
            'BLASTER_NIX_PROOF_TOOLS="$$TOOLS" LAKE="$$TOOLS/bin/lake"',
            makefile,
        )

    def test_fake_lake_echo_cannot_create_terminal_proof_completion(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = EvidenceFixture(Path(directory))
            fixture.prep_target.write_text("def basePrep := true\n", encoding="utf-8")
            fake_lake = fixture.root / "lake"
            fake_lake.write_text(
                "#!/bin/sh\n"
                "set -eu\n"
                "case \"$1\" in\n"
                "  update) echo fake-lake-update ;;\n"
                "  build) echo fake-lake-build \"$2\" ;;\n"
                "  *) exit 2 ;;\n"
                "esac\n",
                encoding="utf-8",
            )
            fake_lake.chmod(0o755)
            base_env = dict(
                os.environ,
                BLASTER_LAKE_REUSE="0",
                BLASTER_LAKE_PRODUCT_OPT="0",
                BLASTER_LAKE_PRODUCT_BRIDGES="0",
                BLASTER_LAKE_TIMEOUT_SECONDS="5",
                BLASTER_NIX_PROOF_TOOLS=str(fixture.proof_tools_root),
            )
            command = [
                "bash",
                str(SCRIPT_DIR / "run_blaster_manifest.sh"),
                str(fixture.project),
                "CabolBlaster.Theorems",
            ]
            explicit_env = dict(base_env, LAKE=str(fake_lake))
            explicit = subprocess.run(
                command,
                env=explicit_env,
                text=True,
                capture_output=True,
                timeout=30,
            )
            self.assertNotEqual(0, explicit.returncode)
            self.assertNotIn("fake-lake-build", explicit.stdout)
            self.assertNotIn(blaster_provenance.COMPLETION_PREFIX, explicit.stdout)
            self.assertIn("pinned Nix", explicit.stderr)

            path_env = dict(base_env)
            path_env.pop("LAKE", None)
            path_env["PATH"] = f"{fixture.root}:{path_env['PATH']}"
            via_path = subprocess.run(
                command,
                env=path_env,
                text=True,
                capture_output=True,
                timeout=30,
            )
            self.assertNotEqual(0, via_path.returncode)
            self.assertNotIn("fake-lake-build", via_path.stdout)
            self.assertNotIn(blaster_provenance.COMPLETION_PREFIX, via_path.stdout)
            self.assertIn("pinned Nix", via_path.stderr)

    def test_status_requires_same_live_log_and_all_sealed_files(self) -> None:
        status = load_status_module()
        with tempfile.TemporaryDirectory() as directory:
            fixture = EvidenceFixture(Path(directory))
            provenance = fixture.provenance()
            completion = fixture.completion(provenance)
            log = fixture.log(provenance, completion)
            written = fixture.writer(log)
            self.assertEqual(0, written.returncode, written.stderr)
            receipt = json.loads(
                (fixture.root / "test/blaster_evidence/example.json").read_text(
                    encoding="utf-8"
                )
            )
            positive = status.classify_receipt_evidence(
                receipt, fixture.source, repo=fixture.root
            )
            self.assertEqual("Valid", positive.result)

            log.unlink()
            missing_log = status.classify_receipt_evidence(
                receipt, fixture.source, repo=fixture.root
            )
            self.assertEqual("stale", missing_log.result)
            self.assertIn("log", missing_log.reason)

            fixture.log(provenance, completion)
            fixture.artifacts["flat"].unlink()
            missing_artifact = status.classify_receipt_evidence(
                receipt, fixture.source, repo=fixture.root
            )
            self.assertEqual("stale", missing_artifact.result)
            self.assertIn("missing", missing_artifact.reason)

    def test_changed_source_stays_stale_after_top_level_hash_refresh(self) -> None:
        status = load_status_module()
        with tempfile.TemporaryDirectory() as directory:
            fixture = EvidenceFixture(Path(directory))
            provenance = fixture.provenance()
            completion = fixture.completion(provenance)
            log = fixture.log(provenance, completion)
            self.assertEqual(0, fixture.writer(log).returncode)
            receipt_path = fixture.root / "test/blaster_evidence/example.json"
            receipt = json.loads(receipt_path.read_text(encoding="utf-8"))

            fixture.source.write_text("changed source after old Valid log\n", encoding="utf-8")
            receipt["cabolHash"] = sha256(fixture.source)  # Reproduce 6bbe67b.
            negative = status.classify_receipt_evidence(
                receipt, fixture.source, repo=fixture.root
            )
            self.assertEqual("stale", negative.result)
            self.assertEqual(
                "sealed provenance source hash mismatch", negative.reason
            )

    def test_failed_attempt_is_archived_without_overwriting_canonical_receipt(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = EvidenceFixture(Path(directory))
            canonical = fixture.root / "test/blaster_evidence/example.json"
            canonical.parent.mkdir(parents=True)
            old_bytes = b'{"old":"canonical-valid"}\n'
            canonical.write_bytes(old_bytes)
            provenance = fixture.provenance()
            timeout_log = fixture.log(provenance)
            with timeout_log.open("a", encoding="utf-8") as handle:
                handle.write("Blaster Lake build timed out after 5s\n")
            recorded = fixture.writer(
                timeout_log, declared="timeout", runner_exit=124
            )
            self.assertEqual(0, recorded.returncode, recorded.stderr)
            self.assertEqual(old_bytes, canonical.read_bytes())
            attempts = list(
                (canonical.parent / "attempts/example").glob("*.json")
            )
            self.assertEqual(1, len(attempts))
            self.assertEqual("timeout", json.loads(attempts[0].read_text())["result"])

    def test_valid_atomic_publish_archives_prior_receipt_by_content_hash(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = EvidenceFixture(Path(directory))
            canonical = fixture.root / "test/blaster_evidence/example.json"
            canonical.parent.mkdir(parents=True)
            old_bytes = b'{"old":"receipt"}\n'
            canonical.write_bytes(old_bytes)
            provenance = fixture.provenance()
            log = fixture.log(provenance, fixture.completion(provenance))
            written = fixture.writer(log)
            self.assertEqual(0, written.returncode, written.stderr)
            archived = (
                canonical.parent
                / "archive/example"
                / f"{hashlib.sha256(old_bytes).hexdigest()}.json"
            )
            self.assertEqual(old_bytes, archived.read_bytes())
            self.assertEqual("Valid", json.loads(canonical.read_text())["result"])

    def test_receipt_loader_rejects_duplicates_and_oversized_fields(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            duplicate = root / "duplicate.json"
            duplicate.write_text('{"result":"Valid","result":"error"}\n')
            with self.assertRaisesRegex(blaster_provenance.ProvenanceError, "duplicate"):
                blaster_provenance.load_bounded_json_file(
                    duplicate, purpose="evidence receipt"
                )
            oversized = root / "oversized.json"
            oversized.write_text(json.dumps({"note": "x" * (2 * 1024 * 1024)}))
            with self.assertRaisesRegex(blaster_provenance.ProvenanceError, "size"):
                blaster_provenance.load_bounded_json_file(
                    oversized, purpose="evidence receipt"
                )

    def test_legacy_receipt_and_drift_projection_are_honest(self) -> None:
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
            projected = status._drift_fixture_projection(
                {
                    "id": "example",
                    "result": "stale",
                    "evidenceFormat": "legacy-unsealed",
                    "openReasons": ["legacy receipt has no sealed provenance"],
                }
            )
            self.assertEqual("legacy-unsealed", projected["evidenceFormat"])
            self.assertEqual(
                ["legacy receipt has no sealed provenance"],
                projected["openReasons"],
            )


if __name__ == "__main__":
    unittest.main(verbosity=2)
