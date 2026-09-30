#!/usr/bin/env python3
"""Hermetic unit regressions for provenance v2 (toolIdentity, deepPin, UL evidence).

WO-C1 lane gate. Everything runs in tmpdirs with fake tool paths — no nix,
no Lake, no real proof run. The Nix proof-tool subsystem itself is covered by
test_blaster_evidence_freshness.py; here its identity is a shape-valid fake
and live verification is stubbed to pure shape validation.
"""
from __future__ import annotations

import importlib.util
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

SCRIPT_DIR = Path(__file__).resolve().parent
sys.path.insert(0, str(SCRIPT_DIR))

import blaster_provenance

FAKE_STORE = (
    "/nix/store/"
    + "0" * 64
    + "-cabol-blaster-proof-tools"
)
FAKE_PROOF_TOOL = {
    "authority": "nix-flake",
    "proofToolsPath": FAKE_STORE,
    "lakePath": FAKE_STORE + "/bin/lake",
    "lakeResolvedPath": FAKE_STORE + "/bin/lake",
    "lakeSha256": "a" * 64,
    "flakeNix": {"path": FAKE_STORE + "/flake.nix", "sha256": "b" * 64},
    "flakeLock": {"path": FAKE_STORE + "/flake.lock", "sha256": "c" * 64},
}

BANK04_MODULES = (
    "Lift",
    "PinnedConversion",
    "PinSpec",
    "PreparedDeep",
    "PropSpecDeep",
    "PropSpecDeepNC",
    "TheoremsDeep",
    "UniversalLift",
)

DECLARATION_SET_DIGEST = "d" * 64
POLICY_VERSION = "cabol.blaster.axiom-policy/v2"


def _stub_verify_live_proof_tool(identity, repo=None):
    return blaster_provenance.validate_proof_tool(identity)


def setUpModule() -> None:
    """Keep the whole suite hermetic: no nix store, no live proof-tool resolution.

    The Nix proof-tool subsystem itself is covered by the (nix-backed)
    test_blaster_evidence_freshness.py suite; here the identity is a
    shape-valid fake and live verification degrades to pure shape validation.
    """
    patcher = mock.patch.object(
        blaster_provenance,
        "verify_live_proof_tool",
        side_effect=_stub_verify_live_proof_tool,
    )
    patcher.start()
    unittest.addModuleCleanup(patcher.stop)


class V2Fixture:
    """Synthetic generated project + committed deep-pin bank, all in a tmpdir."""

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
        self.axiom_log = root / "axiom/example-product-final.log"
        self.generator = root / "bin/cabol"
        self.olean = (
            self.project / ".lake/build/lib/lean/CabolBlaster/Theorems.olean"
        )
        self.ul_olean = (
            self.project
            / ".lake/build/lib/lean/CabolBlaster/UniversalLift.olean"
        )
        self.source.parent.mkdir(parents=True)
        self.project.mkdir(parents=True)
        self.patch.parent.mkdir(parents=True)
        self.generator.parent.mkdir(parents=True)
        self.axiom_log.parent.mkdir(parents=True)
        self.source.write_text("IDENTIFICATION DIVISION.\n", encoding="utf-8")
        self.patch.write_text(
            "diff --git a/PreProcess.lean b/PreProcess.lean\n", encoding="utf-8"
        )
        self.generator.write_text("#!/bin/sh\necho fake-cabol\n", encoding="utf-8")
        self.generator.chmod(0o755)
        self.axiom_log.write_text(
            "#print axioms example.final : sorryAx\n"
            "'example.final' does not depend on any axioms\n",
            encoding="utf-8",
        )

        for name, suffix in {
            "uplc": ".uplc",
            "flat": ".flat",
            "singleCborHex": ".single-cbor.hex",
        }.items():
            path = self.project / f"artifacts/example{suffix}"
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(f"{name} bytes\n", encoding="utf-8")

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
                for key, path in {
                    "uplc": self.project / "artifacts/example.uplc",
                    "flat": self.project / "artifacts/example.flat",
                    "singleCborHex": self.project
                    / "artifacts/example.single-cbor.hex",
                }.items()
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

        # Committed deep-pin bank 04 + the copies inside the generated project.
        self.deep_pin_modules: dict[str, str] = {}
        committed_dir = root / "test/blaster_bank04_deep_pin"
        committed_dir.mkdir(parents=True)
        for name in BANK04_MODULES:
            body = f"theorem {name}.seed : True := trivial\n"
            committed = committed_dir / f"{name}.lean"
            committed.write_text(body, encoding="utf-8")
            copied = self.project / "CabolBlaster" / f"{name}.lean"
            copied.parent.mkdir(parents=True, exist_ok=True)
            copied.write_text(body, encoding="utf-8")
            self.deep_pin_modules[name] = body

    # -- sealing helpers -------------------------------------------------

    def provenance(self, *, deep_pin_bank: str | None = None) -> dict:
        return blaster_provenance.build_provenance(
            project_dir=self.project,
            repo=self.root,
            prep_cek_patch=self.patch,
            proof_tool_identity=FAKE_PROOF_TOOL,
            generator=self.generator,
            deep_pin_bank=deep_pin_bank,
        )

    def completion(self, provenance: dict, *, targets: list[str]) -> dict:
        olean = (
            self.ul_olean
            if any(t == "CabolBlaster.UniversalLift" for t in targets)
            else self.olean
        )
        olean.parent.mkdir(parents=True, exist_ok=True)
        olean.write_bytes(b"fresh theorem object\n")
        return blaster_provenance.build_completion(
            project_dir=self.project,
            repo=self.root,
            prep_cek_patch=self.patch,
            proof_tool_identity=FAKE_PROOF_TOOL,
            generator=self.generator,
            provenance_digest_value=blaster_provenance.provenance_digest(provenance),
            targets=targets,
            deep_pin_bank="04" if any(
                t == "CabolBlaster.UniversalLift" for t in targets
            ) else None,
        )

    def log(
        self,
        provenance: dict,
        completion: dict | None = None,
    ) -> Path:
        lines = [
            "generation complete",
            blaster_provenance.format_stamp(provenance),
            "[305/305] Built CabolBlaster.Theorems",
        ]
        if completion is not None:
            lines.append(blaster_provenance.format_completion(completion))
        self.log_path.write_text("\n".join(lines) + "\n", encoding="utf-8")
        return self.log_path


def load_writer_module():
    spec = importlib.util.spec_from_file_location(
        "write_blaster_evidence_receipt_under_test",
        SCRIPT_DIR / "write_blaster_evidence_receipt.py",
    )
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    return module


class ToolIdentitySealingTests(unittest.TestCase):
    def test_tool_identity_is_sealed_with_repo_paths_and_digests(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = V2Fixture(Path(directory))
            provenance = fixture.provenance()
            identity = provenance["toolIdentity"]
            self.assertEqual(
                {"runner", "provenance", "generator", "generatorRevision"},
                set(identity),
            )
            # runner/provenance are repo-relative and hash the live files.
            # With this fixture's repo (tmpdir) the scripts live outside it, so
            # _stored_path falls back to the absolute path — still ending in
            # the frozen basenames. Against the real script repo the stored
            # path is exactly the frozen repo-relative shape.
            self.assertTrue(
                identity["runner"]["path"].endswith(
                    "scripts/run_blaster_manifest.sh"
                )
            )
            self.assertEqual(
                blaster_provenance.sha256_file(SCRIPT_DIR / "run_blaster_manifest.sh"),
                identity["runner"]["sha256"],
            )
            self.assertTrue(
                identity["provenance"]["path"].endswith(
                    "scripts/blaster_provenance.py"
                )
            )
            self.assertEqual(
                blaster_provenance.sha256_file(SCRIPT_DIR / "blaster_provenance.py"),
                identity["provenance"]["sha256"],
            )
            production = blaster_provenance.seal_tool_identity(
                repo=SCRIPT_DIR.parent,
                generator=fixture.generator,
            )
            self.assertEqual(
                "scripts/run_blaster_manifest.sh", production["runner"]["path"]
            )
            self.assertEqual(
                "scripts/blaster_provenance.py", production["provenance"]["path"]
            )
            # generator is the exact executable that produced the tree.
            self.assertEqual(str(fixture.generator.resolve()), identity["generator"]["path"])
            self.assertEqual(
                blaster_provenance.sha256_file(fixture.generator),
                identity["generator"]["sha256"],
            )
            revision = identity["generatorRevision"]
            self.assertEqual({"gitRevision", "dirty"}, set(revision))
            self.assertTrue(
                revision["gitRevision"] == "unknown"
                or blaster_provenance.HEX_REVISION.fullmatch(
                    revision["gitRevision"]
                )
                is not None
            )
            self.assertIsInstance(revision["dirty"], bool)
            blaster_provenance.validate_tool_identity(identity)
            self.assertEqual(
                blaster_provenance.sha256_json(identity),
                blaster_provenance.tool_identity_digest(identity),
            )
            # validate_provenance accepts the new key set and rejects removal.
            blaster_provenance.validate_provenance(provenance)
            stripped = {k: v for k, v in provenance.items() if k != "toolIdentity"}
            with self.assertRaisesRegex(
                blaster_provenance.ProvenanceError, "provenance"
            ):
                blaster_provenance.validate_provenance(stripped)

    def test_product_stamp_has_no_deep_pin_and_ul_stamp_has_it(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = V2Fixture(Path(directory))
            self.assertNotIn("deepPin", fixture.provenance())
            stamped = fixture.provenance(deep_pin_bank="04")
            section = stamped["deepPin"]
            self.assertEqual(
                {"bank", "moduleDigests", "closureDigest"}, set(section)
            )
            self.assertEqual("04", section["bank"])
            self.assertEqual(set(BANK04_MODULES), set(section["moduleDigests"]))
            for name, digest in section["moduleDigests"].items():
                copied = fixture.project / "CabolBlaster" / f"{name}.lean"
                self.assertEqual(
                    blaster_provenance.sha256_file(copied), digest
                )
            self.assertEqual(
                blaster_provenance.sha256_json(
                    {
                        "bank": section["bank"],
                        "moduleDigests": section["moduleDigests"],
                    }
                ),
                section["closureDigest"],
            )
            blaster_provenance.verify_live_provenance(stamped, repo=fixture.root)

    def test_deep_pin_tampered_copy_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = V2Fixture(Path(directory))
            stamped = fixture.provenance(deep_pin_bank="04")
            mutated = fixture.project / "CabolBlaster" / "Lift.lean"
            mutated.write_text("-- tampered after stamping\n", encoding="utf-8")
            with self.assertRaisesRegex(
                blaster_provenance.ProvenanceError, "deep-pin"
            ):
                blaster_provenance.verify_live_provenance(
                    stamped, repo=fixture.root
                )

    def test_deep_pin_copy_diverging_from_committed_source_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = V2Fixture(Path(directory))
            divergent = fixture.project / "CabolBlaster" / "PinSpec.lean"
            divergent.write_text("-- not the committed bytes\n", encoding="utf-8")
            with self.assertRaisesRegex(
                blaster_provenance.ProvenanceError, "committed"
            ):
                fixture.provenance(deep_pin_bank="04")

    def test_deep_pin_unknown_bank_and_missing_module_are_refused(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = V2Fixture(Path(directory))
            with self.assertRaisesRegex(
                blaster_provenance.ProvenanceError, "deep-pin bank"
            ):
                fixture.provenance(deep_pin_bank="02")
            (fixture.project / "CabolBlaster" / "Lift.lean").unlink()
            with self.assertRaisesRegex(
                blaster_provenance.ProvenanceError, "deep-pin module"
            ):
                fixture.provenance(deep_pin_bank="04")

    def test_deep_pin_stamp_stays_within_the_64kib_line_limit(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = V2Fixture(Path(directory))
            line = blaster_provenance.format_stamp(
                fixture.provenance(deep_pin_bank="04")
            )
            self.assertLessEqual(
                len(line.encode("utf-8")),
                blaster_provenance.MAX_RECORD_LINE_BYTES,
            )


class GeneratorRevisionTests(unittest.TestCase):
    def _git(self, repo: Path, *args: str) -> subprocess.CompletedProcess:
        return subprocess.run(
            ["git", "-C", str(repo), *args],
            text=True,
            capture_output=True,
            timeout=30,
            check=False,
        )

    def _commit_all(self, repo: Path) -> str:
        self._git(repo, "add", "-A")
        self._git(
            repo,
            "-c",
            "user.email=unit@example.invalid",
            "-c",
            "user.name=unit",
            "commit",
            "-m",
            "seed",
        )
        head = self._git(repo, "rev-parse", "HEAD")
        self.assertEqual(0, head.returncode, head.stderr)
        return head.stdout.strip()

    def _seed_repo(self, root: Path) -> Path:
        repo = root / "repo"
        for relative in (
            "Makefile",
            "scripts/tool.sh",
            "src/Main.lean",
            "test/fixture.txt",
            "flake.nix",
            "flake.lock",
        ):
            path = repo / relative
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(f"# {relative}\n", encoding="utf-8")
        self._git(repo, "init", "-q")
        return repo

    def test_clean_tree_is_not_dirty(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            repo = self._seed_repo(Path(directory))
            head = self._commit_all(repo)
            generator = repo / "bin/cabol"
            generator.parent.mkdir(parents=True)
            generator.write_text("x", encoding="utf-8")
            generator.chmod(0o755)
            identity = blaster_provenance.seal_tool_identity(
                repo=repo, generator=generator, runner_repo=repo
            )
            self.assertEqual(head, identity["generatorRevision"]["gitRevision"])
            self.assertFalse(identity["generatorRevision"]["dirty"])

    def test_untracked_proof_relevant_file_makes_tree_dirty(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            repo = self._seed_repo(Path(directory))
            self._commit_all(repo)
            generator = repo / "bin/cabol"
            generator.parent.mkdir(parents=True)
            generator.write_text("x", encoding="utf-8")
            generator.chmod(0o755)
            untracked = repo / "scripts" / "Untracked.lean"
            untracked.write_text("-- untracked\n", encoding="utf-8")
            identity = blaster_provenance.seal_tool_identity(
                repo=repo, generator=generator, runner_repo=repo
            )
            self.assertTrue(identity["generatorRevision"]["dirty"])

    def test_tracked_modification_makes_tree_dirty(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            repo = self._seed_repo(Path(directory))
            self._commit_all(repo)
            generator = repo / "bin/cabol"
            generator.parent.mkdir(parents=True)
            generator.write_text("x", encoding="utf-8")
            generator.chmod(0o755)
            (repo / "flake.nix").write_text("# mutated\n", encoding="utf-8")
            identity = blaster_provenance.seal_tool_identity(
                repo=repo, generator=generator, runner_repo=repo
            )
            self.assertTrue(identity["generatorRevision"]["dirty"])

    def test_missing_git_metadata_is_unknown_and_dirty(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            repo = Path(directory) / "plain"
            repo.mkdir()
            generator = repo / "cabol"
            generator.write_text("x", encoding="utf-8")
            generator.chmod(0o755)
            identity = blaster_provenance.seal_tool_identity(
                repo=repo, generator=generator, runner_repo=repo
            )
            self.assertEqual("unknown", identity["generatorRevision"]["gitRevision"])
            self.assertTrue(identity["generatorRevision"]["dirty"])

    def test_generator_live_rehash_catches_mutation_and_tolerates_absence(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = V2Fixture(Path(directory))
            stamped = fixture.provenance()
            fixture.generator.write_text("#!/bin/sh\necho mutated\n", encoding="utf-8")
            with self.assertRaisesRegex(
                blaster_provenance.ProvenanceError, "generator"
            ):
                blaster_provenance.verify_live_provenance(
                    stamped, repo=fixture.root
                )
            fixture.generator.unlink()
            blaster_provenance.verify_live_provenance(stamped, repo=fixture.root)


class CompletionTests(unittest.TestCase):
    def test_completion_carries_tool_identity_digest(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = V2Fixture(Path(directory))
            provenance = fixture.provenance()
            completion = fixture.completion(
                provenance, targets=["CabolBlaster.Theorems"]
            )
            self.assertEqual(
                blaster_provenance.sha256_json(provenance["toolIdentity"]),
                completion["toolIdentityDigest"],
            )
            blaster_provenance.validate_completion(completion)
            blaster_provenance.verify_live_completion(
                completion, provenance=provenance, repo=fixture.root
            )
            mutated = dict(completion)
            mutated["toolIdentityDigest"] = "e" * 64
            with self.assertRaisesRegex(
                blaster_provenance.ProvenanceError, "tool identity"
            ):
                blaster_provenance.verify_live_completion(
                    mutated, provenance=provenance, repo=fixture.root
                )

    def test_ul_completion_binds_the_fresh_universal_lift_object(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = V2Fixture(Path(directory))
            provenance = fixture.provenance(deep_pin_bank="04")
            completion = fixture.completion(
                provenance, targets=["CabolBlaster.UniversalLift"]
            )
            self.assertEqual(
                fixture.ul_olean.relative_to(fixture.root).as_posix(),
                completion["theoremObject"]["path"],
            )
            blaster_provenance.verify_live_completion(
                completion, provenance=provenance, repo=fixture.root
            )

    def test_completion_refuses_non_evidence_and_mixed_targets(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = V2Fixture(Path(directory))
            provenance = fixture.provenance()
            with self.assertRaisesRegex(
                blaster_provenance.ProvenanceError, "evidence"
            ):
                fixture.completion(
                    provenance, targets=["CabolBlaster.Diagnostics"]
                )
            with self.assertRaisesRegex(
                blaster_provenance.ProvenanceError, "mix"
            ):
                fixture.completion(
                    provenance,
                    targets=["CabolBlaster.Theorems", "CabolBlaster.UniversalLift"],
                )

    def test_product_completion_keeps_manifest_declared_multi_target_runs(self) -> None:
        """The ctf-strict default target list keeps stamping and completing."""
        with tempfile.TemporaryDirectory() as directory:
            fixture = V2Fixture(Path(directory))
            provenance = fixture.provenance()
            completion = fixture.completion(
                provenance,
                targets=[
                    "CabolBlaster.Prepared",
                    "CabolBlaster.Obligations",
                    "CabolBlaster.Theorems",
                    "CabolBlaster.Diagnostics",
                ],
            )
            self.assertEqual(
                "Theorems.olean",
                Path(completion["theoremObject"]["path"]).name,
            )
            self.assertTrue(
                str(completion["theoremObject"]["path"]).endswith(
                    "CabolBlaster/Theorems.olean"
                )
            )
            blaster_provenance.validate_completion(completion)


class WriterV3Tests(unittest.TestCase):
    def setUp(self) -> None:
        patcher = mock.patch.object(
            blaster_provenance,
            "verify_live_proof_tool",
            side_effect=_stub_verify_live_proof_tool,
        )
        patcher.start()
        self.addCleanup(patcher.stop)

    def _writer_argv(self, fixture: V2Fixture, *extra: str) -> list[str]:
        return [
            "write_blaster_evidence_receipt.py",
            "example",
            "--result",
            "Valid",
            "--runner-exit",
            "0",
            "--log",
            str(fixture.log_path),
            "--cabol",
            str(fixture.source),
            "--wall-clock-seconds",
            "1.5",
            *extra,
        ]

    def _run_writer(self, fixture: V2Fixture, argv: list[str]) -> int:
        writer = load_writer_module()
        # Production REPO is resolved at import time; mirror that here (the
        # macOS tmpdir /var/... path resolves to /private/var/...).
        repo = fixture.root.resolve()
        with mock.patch.object(writer, "REPO", repo), \
             mock.patch.object(
                 writer, "EVIDENCE", repo / "test/blaster_evidence"
             ), \
             mock.patch.object(sys, "argv", argv):
            return writer.main()

    def test_valid_receipt_is_v3_with_exact_field_set(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = V2Fixture(Path(directory))
            provenance = fixture.provenance()
            completion = fixture.completion(
                provenance, targets=["CabolBlaster.Theorems"]
            )
            fixture.log(provenance, completion)
            rc = self._run_writer(
                fixture,
                self._writer_argv(
                    fixture,
                    "--axiom-log",
                    str(fixture.axiom_log),
                    "--declaration-set-digest",
                    DECLARATION_SET_DIGEST,
                    "--policy-version",
                    POLICY_VERSION,
                ),
            )
            self.assertEqual(0, rc)
            receipt = json.loads(
                (
                    fixture.root / "test/blaster_evidence/example.json"
                ).read_text(encoding="utf-8")
            )
            self.assertEqual(3, receipt["schemaVersion"])
            self.assertEqual("proof-run-v3", receipt["evidenceFormat"])
            self.assertEqual("product-final", receipt["theoremRole"])
            self.assertEqual(
                {
                    "policyVersion": POLICY_VERSION,
                    "logPath": "axiom/example-product-final.log",
                    "declarationSetDigest": DECLARATION_SET_DIGEST,
                    "outcome": "pass",
                },
                receipt["axiomCheck"],
            )
            self.assertEqual(
                provenance["toolIdentity"], receipt["toolIdentity"]
            )
            self.assertEqual(
                completion["toolIdentityDigest"],
                receipt["toolIdentityDigest"],
            )
            self.assertEqual(
                {
                    "schemaVersion", "evidenceFormat", "id", "result",
                    "runnerExit", "cabol", "cabolHash", "wallClockSeconds",
                    "logPath", "logDigest", "digest",
                    "sealedProvenanceDigest", "sealedProvenance",
                    "sealedCompletionDigest", "sealedCompletion",
                    "recordedAt", "note", "formalMethodsOnly",
                    "toolIdentity", "toolIdentityDigest", "theoremRole",
                    "axiomCheck",
                },
                set(receipt),
            )
            self.assertEqual("Valid", receipt["result"])

    def test_valid_receipt_without_axiom_inputs_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = V2Fixture(Path(directory))
            provenance = fixture.provenance()
            completion = fixture.completion(
                provenance, targets=["CabolBlaster.Theorems"]
            )
            fixture.log(provenance, completion)
            base = self._writer_argv(fixture)
            canonical = fixture.root / "test/blaster_evidence/example.json"
            for drop in ("--axiom-log", "--declaration-set-digest", "--policy-version"):
                argv = []
                skip_next = False
                for item in base:
                    if skip_next:
                        skip_next = False
                        continue
                    if item == drop:
                        skip_next = True
                        continue
                    argv.append(item)
                with self.subTest(missing=drop):
                    self.assertNotEqual(0, self._run_writer(fixture, argv))
                    self.assertFalse(canonical.exists())

    def test_mutated_axiom_inputs_are_refused(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = V2Fixture(Path(directory))
            provenance = fixture.provenance()
            completion = fixture.completion(
                provenance, targets=["CabolBlaster.Theorems"]
            )
            fixture.log(provenance, completion)
            canonical = fixture.root / "test/blaster_evidence/example.json"
            mutations = [
                (
                    "--axiom-log",
                    [str(fixture.root / "axiom/missing.log")],
                ),
                (
                    "--declaration-set-digest",
                    ["not-even-hex"],
                ),
                ("--policy-version", [""]),
            ]
            for flag, value in mutations:
                argv = self._writer_argv(
                    fixture,
                    "--axiom-log",
                    str(fixture.axiom_log),
                    "--declaration-set-digest",
                    DECLARATION_SET_DIGEST,
                    "--policy-version",
                    POLICY_VERSION,
                )
                index = argv.index(flag)
                argv[index + 1 : index + 2] = value
                with self.subTest(flag=flag):
                    self.assertNotEqual(0, self._run_writer(fixture, argv))
                    self.assertFalse(canonical.exists())

    def test_failed_attempt_stays_v1_without_axiom_inputs(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = V2Fixture(Path(directory))
            provenance = fixture.provenance()
            log = fixture.log(provenance)
            with log.open("a", encoding="utf-8") as handle:
                handle.write("Blaster Lake build timed out after 5s\n")
            writer = load_writer_module()
            argv = [
                "write_blaster_evidence_receipt.py",
                "example",
                "--result",
                "timeout",
                "--runner-exit",
                "124",
                "--log",
                str(log),
                "--cabol",
                str(fixture.source),
            ]
            with mock.patch.object(writer, "REPO", fixture.root), \
                 mock.patch.object(
                     writer, "EVIDENCE", fixture.root / "test/blaster_evidence"
                 ), \
                 mock.patch.object(sys, "argv", argv):
                self.assertEqual(0, writer.main())
            canonical = fixture.root / "test/blaster_evidence/example.json"
            self.assertFalse(canonical.exists())
            attempts = list(
                (fixture.root / "test/blaster_evidence/attempts/example").glob(
                    "*.json"
                )
            )
            self.assertEqual(1, len(attempts))
            attempt = json.loads(attempts[0].read_text(encoding="utf-8"))
            self.assertEqual(1, attempt["schemaVersion"])
            self.assertEqual("proof-attempt-v1", attempt["evidenceFormat"])


class RunnerGatingTests(unittest.TestCase):
    """Bash-level gating via the runner's early policy checks and dry-run."""

    def setUp(self) -> None:
        patcher = mock.patch.object(
            blaster_provenance,
            "verify_live_proof_tool",
            side_effect=_stub_verify_live_proof_tool,
        )
        patcher.start()
        self.addCleanup(patcher.stop)
        self._tmp = tempfile.TemporaryDirectory()
        self.addCleanup(self._tmp.cleanup)
        self.root = Path(self._tmp.name)
        self.project = self.root / "generated/example.blaster"
        self.project.mkdir(parents=True)
        (self.project / "manifest.json").write_text(
            json.dumps(
                {
                    "lean": {
                        "toolchain": "leanprover/lean4:v4.24.0",
                        "rootTarget": "CabolBlaster",
                        "buildTargets": [
                            "CabolBlaster.Spec",
                            "CabolBlaster.Theorems",
                        ],
                    }
                }
            )
            + "\n",
            encoding="utf-8",
        )

    def _runner(self, *args: str, env_extra: dict[str, str] | None = None):
        env = dict(os.environ, BLASTER_RUN_DRY_RUN="1")
        if env_extra:
            env.update(env_extra)
        return subprocess.run(
            [
                "bash",
                str(SCRIPT_DIR / "run_blaster_manifest.sh"),
                str(self.project),
                *args,
            ],
            env=env,
            text=True,
            capture_output=True,
            timeout=120,
            check=False,
        )

    def test_theorems_dry_run_still_works(self) -> None:
        result = self._runner("CabolBlaster.Theorems")
        self.assertEqual(0, result.returncode, result.stderr)
        self.assertIn(
            "DRY-RUN build CabolBlaster.Theorems: lake build CabolBlaster.Theorems",
            result.stdout,
        )

    def test_ul_target_is_allowlisted_without_extra_targets(self) -> None:
        result = self._runner(
            "CabolBlaster.UniversalLift",
            env_extra={"BLASTER_DEEP_PIN_BANK": "04"},
        )
        self.assertEqual(0, result.returncode, result.stderr)
        self.assertIn(
            "DRY-RUN build CabolBlaster.UniversalLift: lake build CabolBlaster.UniversalLift",
            result.stdout,
        )

    def test_evidence_run_refuses_allow_extra_targets(self) -> None:
        for target in ("CabolBlaster.Theorems", "CabolBlaster.UniversalLift"):
            with self.subTest(target=target):
                result = self._runner(
                    target,
                    env_extra={
                        "BLASTER_ALLOW_EXTRA_TARGETS": "1",
                        "BLASTER_DEEP_PIN_BANK": "04",
                    },
                )
                self.assertNotEqual(0, result.returncode)
                self.assertIn(
                    "refused on evidence-bearing runs", result.stderr
                )

    def test_non_evidence_extra_target_still_allowed(self) -> None:
        result = self._runner(
            "CabolBlaster.Unknown",
            env_extra={"BLASTER_ALLOW_EXTRA_TARGETS": "1"},
        )
        self.assertEqual(0, result.returncode, result.stderr)
        self.assertIn(
            "DRY-RUN build CabolBlaster.Unknown: lake build CabolBlaster.Unknown",
            result.stdout,
        )

    def test_ul_run_requires_deep_pin_bank(self) -> None:
        result = self._runner("CabolBlaster.UniversalLift")
        self.assertNotEqual(0, result.returncode)
        self.assertIn("BLASTER_DEEP_PIN_BANK", result.stderr)

    def test_ul_run_refuses_unknown_bank(self) -> None:
        result = self._runner(
            "CabolBlaster.UniversalLift",
            env_extra={"BLASTER_DEEP_PIN_BANK": "02"},
        )
        self.assertNotEqual(0, result.returncode)
        self.assertIn("deep-pin bank", result.stderr)


if __name__ == "__main__":
    unittest.main(verbosity=2)
