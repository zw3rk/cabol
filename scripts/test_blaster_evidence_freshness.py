#!/usr/bin/env python3
"""Hermetic regressions for Blaster proof-run provenance sealing.

WO-G2FIX Lane C (P2-1 corrective, 2026-09-30): the deferred freshness suite
had drifted behind the C-INT evidence stack — ``build_provenance``/
``build_completion`` gained a required ``generator`` argument, the receipt
writer became v3-only with mandatory sealed axiom inputs, and status
classification needs a campaign ledger, a clean git seal, and a manifest
``sourceTheorems`` entry. This suite now converges on the C4/C2 fixture
pattern (``fake_nix_proof_tools`` seam, synthetic repo, synthetic generator):
each fixture materializes a real git repo in production shape, copies the
real ``blaster_provenance.py``, ``blaster_status.py``,
``check_blaster_axiom_allowlist.py``, ``run_blaster_manifest.sh`` and
``write_blaster_evidence_receipt.py`` into it byte-identically, and imports
them from there so every module-level law binds to the synthetic repo exactly
as it binds to the real one. Stamps/completions are built with the real
``blaster_provenance`` primitives (the real ``seal_tool_identity`` law
included: the synthetic repo is a real git repo and ``generatorRevision`` is
sealed from its clean HEAD); receipts are published by the real writer.

Hermeticity: everything lives under ``mktemp -d`` scratch. No Nix, no Lake,
no network. The only faked boundary is the pinned Nix proof-tool resolution
(the C1/C2/C4 ``fake_nix_proof_tools`` seam: the /nix/store path law and the
``nix path-info`` subprocess; shape validation, live lake/flake hashing and
sealed-vs-resolved root equality stay real). The one genuinely nix-dependent
regression — official pinned-Nix tool identity + Makefile wiring — moved to
``scripts/test_blaster_evidence_freshness_nix.py`` (invoked by
``make test-blaster-fast-integration`` after the tools are realized), so this
suite stays in the hermetic fast gates.

Adapted shapes, equal strength (WO-G2FIX common law — no check dropped):
- The writer runs in-process (real ``main()``, argv mocked, stderr captured)
  instead of as a subprocess: the sealed-axiom-input seam of the fake Nix
  proof tools cannot reach a child process. Every fail-closed assertion
  (nonzero exit, exact refusal text) is kept.
- ``test_fake_lake_echo_cannot_create_terminal_proof_completion`` runs the
  copied runner with ``BLASTER_NIX_PROOF_TOOLS`` unset — the runner's own
  pinned-tools gate, the first gate on an evidence-bearing run — because a
  bash subprocess cannot be seamed into accepting the synthetic tools at the
  ``nix path-info`` step. All four negative assertions are kept per case
  (nonzero exit, no fake-lake build output, no terminal completion record,
  "pinned Nix" in stderr), and the LAKE-must-be-the-pinned-root's-lake law is
  additionally asserted directly against ``resolve_official_proof_tool`` —
  the exact function the runner's ``resolve-tool`` step calls.
"""
from __future__ import annotations

import contextlib
import hashlib
import importlib.util
import io
import json
import os
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

SCRIPT_DIR = Path(__file__).resolve().parent

# Byte-identical copies of the real implementations placed at their production
# locations inside each synthetic repo, then imported from there.
COPIED_SCRIPTS = (
    "blaster_provenance.py",
    "blaster_status.py",
    "check_blaster_axiom_allowlist.py",
    "run_blaster_manifest.sh",
    "write_blaster_evidence_receipt.py",
)

AXIOM_MODULE = "CabolBlaster.Theorems"
AXIOM_NAME = "check_theorem"
# Top-level declarations (no namespace): #print axioms prints the bare name
# (freeze §4 amendment, Wave-H smoke finding).
AXIOM_THEOREM_ID = AXIOM_NAME
AXIOM_DECLARATIONS = ["blasterProven", "propext"]


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def axiom_log_text() -> str:
    """The frozen live-check log shape: Lean #print axioms listing (§4)."""
    joined = ", ".join(AXIOM_DECLARATIONS)
    return f"'{AXIOM_THEOREM_ID}' depends on axioms: [{joined}]\n"


@contextlib.contextmanager
def fake_nix_proof_tools(bp, proof_tools_root: Path):
    """Fake only the pinned-Nix resolution/store-path law (the C1/C2/C4 seam).

    Real behaviour kept: proof-tool shape validation, live lake/flake file
    hashing, and the sealed-vs-resolved root equality. Faked: the /nix/store
    parent-string law and the ``nix path-info`` subprocess.
    """
    fake_store = Path("/nix/store") / (
        "00000000000000000000000000000000-cabol-blaster-proof-tools"
    )

    def doctored(identity):
        clone = json.loads(json.dumps(identity))
        clone["proofToolsPath"] = str(fake_store)
        clone["lakePath"] = str(fake_store / "bin/lake")
        clone["lakeResolvedPath"] = str(fake_store / "bin/lake")
        return clone

    original_validate = bp.validate_proof_tool
    original_current = bp.current_official_proof_tools
    original_verify = bp.verify_live_proof_tool

    def relaxed_validate(identity):
        return original_validate(doctored(identity))

    def fake_current(repo):
        return proof_tools_root

    def relaxed_verify(identity, *, repo=None):
        relaxed_validate(identity)
        root = Path(identity["proofToolsPath"])
        lake = Path(identity["lakePath"])
        resolved = Path(identity["lakeResolvedPath"])
        if not root.is_dir() or lake.resolve() != resolved:
            raise bp.ProvenanceError(
                "sealed pinned Nix proof tool is missing or changed"
            )
        if (
            not resolved.is_file()
            or resolved.is_symlink()
            or bp.sha256_file(resolved) != identity["lakeSha256"]
        ):
            raise bp.ProvenanceError("sealed pinned Lake binary is missing or changed")
        verification_root = (
            repo.resolve(strict=True) if repo is not None else Path.cwd().resolve()
        )
        bp._verify_file(identity["flakeNix"], verification_root, "proofTool.flakeNix")
        bp._verify_file(identity["flakeLock"], verification_root, "proofTool.flakeLock")
        if proof_tools_root != root:
            raise bp.ProvenanceError(
                "sealed proof tool is not the current pinned Nix flake output"
            )
        return identity

    bp.validate_proof_tool = relaxed_validate
    bp.current_official_proof_tools = fake_current
    bp.verify_live_proof_tool = relaxed_verify
    try:
        yield
    finally:
        bp.validate_proof_tool = original_validate
        bp.current_official_proof_tools = original_current
        bp.verify_live_proof_tool = original_verify


class EvidenceFixture:
    """A synthetic campaign repo sealed by the real stamp/writer/status code.

    Production shape: scripts/ (byte-identical real implementations),
    test/contracts/, a generated project with manifest + lock + dependency
    trees, a committed campaign ledger, a retained axiom check log, and the
    nix proof-tool stand-in tree. The repo is a real git repo, seeded with one
    clean commit before any stamp, so ``generatorRevision`` seals a real HEAD
    that the ledger pins as ``proofRevision``.
    """

    dependency_specs = {
        "Lean-blaster": ("Blaster", "1" * 40),
        "PlutusCoreBlaster": ("PlutusCore", "2" * 40),
        "CardanoLedgerApiBlaster": ("CardanoLedgerApi", "3" * 40),
    }

    lean_source_layout = {
        "root": "CabolBlaster.lean",
        "spec": "CabolBlaster/Spec.lean",
        "prepared": "CabolBlaster/Prepared.lean",
        "obligations": "CabolBlaster/Obligations.lean",
        "theorems": "CabolBlaster/Theorems.lean",
        "diagnostics": "CabolBlaster/Diagnostics.lean",
        "optimize": "CabolBlaster/Optimize.lean",
    }

    def __init__(self, root: Path) -> None:
        self.root = root.resolve()
        self.source = self.root / "test/contracts/example.cabol"
        self.project = self.root / "generated/example.blaster"
        self.patch = self.root / "scripts/blaster_prep_cek.patch"
        self.log_path = self.root / "attempts/example-run.log"
        self.axiom_log = self.root / "attempts/example-axioms.log"
        self.olean = (
            self.project / ".lake/build/lib/lean/CabolBlaster/Theorems.olean"
        )

        # --- proof-tool tree (local stand-in for the nix store output) -------
        self.proof_tools_root = self.root / "nix-fake" / "cabol-blaster-proof-tools"
        (self.proof_tools_root / "bin").mkdir(parents=True, exist_ok=True)
        self.lake = self.proof_tools_root / "bin" / "lake"
        self.lake.write_bytes(b"#!/bin/sh\necho synthetic pinned lake\n")
        (self.root / "flake.nix").write_text(
            "{\n  # synthetic flake\n}\n", encoding="utf-8"
        )
        (self.root / "flake.lock").write_text(
            '{\n  "synthetic": true\n}\n', encoding="utf-8"
        )
        self.proof_tool_identity = {
            "authority": "nix-flake",
            "proofToolsPath": str(self.proof_tools_root),
            "lakePath": str(self.lake),
            "lakeResolvedPath": str(self.lake.resolve()),
            "lakeSha256": sha256(self.lake),
            "flakeNix": {
                "path": str(self.root / "flake.nix"),
                "sha256": sha256(self.root / "flake.nix"),
            },
            "flakeLock": {
                "path": str(self.root / "flake.lock"),
                "sha256": sha256(self.root / "flake.lock"),
            },
        }

        # --- real implementations at their production locations --------------
        self.scripts = self.root / "scripts"
        self.scripts.mkdir(parents=True, exist_ok=True)
        for name in COPIED_SCRIPTS:
            (self.scripts / name).write_bytes((SCRIPT_DIR / name).read_bytes())
        (self.root / "Makefile").write_text("# synthetic makefile\n", encoding="utf-8")
        (self.root / ".gitignore").write_text(
            "test/blaster_evidence/\nattempts/\nlode/\n", encoding="utf-8"
        )
        self.import_real_stack()

        # --- synthetic generator (the exact sealed executable) ---------------
        self.generator = self.root / "bin" / "cabol"
        self.generator.parent.mkdir(parents=True, exist_ok=True)
        self.generator.write_bytes(b"#!/bin/sh\necho synthetic cabol\n")
        self.generator.chmod(0o755)

        # --- CABOL source + PREP_CEK patch ------------------------------------
        self.source.parent.mkdir(parents=True)
        self.source.write_text("IDENTIFICATION DIVISION.\n", encoding="utf-8")
        self.patch.write_text(
            "diff --git a/PreProcess.lean b/PreProcess.lean\n", encoding="utf-8"
        )

        # --- generated project ------------------------------------------------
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
        for key, relative in self.lean_source_layout.items():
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
            # Freeze §4: the per-row product-final theorem the axiom check
            # must agree with (single sourceTheorems entry, Lean namespace).
            "sourceTheorems": [
                {
                    "theorem": "CHECK-THEOREM",
                    "leanName": AXIOM_NAME,
                    "leanTheorem": {"module": AXIOM_MODULE, "name": AXIOM_NAME},
                }
            ],
        }
        (self.project / "manifest.json").write_text(
            json.dumps(manifest) + "\n", encoding="utf-8"
        )

        # --- retained axiom check log (freeze §2/§4 sealed input) -------------
        self.axiom_log.parent.mkdir(parents=True, exist_ok=True)
        self.axiom_log.write_text(axiom_log_text(), encoding="utf-8")

        # --- git: one clean seed commit before any stamp ----------------------
        self._git("init", "-q")
        self._git("add", "-A")
        self._git(
            "-c", "user.email=freshness@example.invalid",
            "-c", "user.name=freshness-fixture",
            "-c", "commit.gpgsign=false",
            "commit", "-q", "-m", "seed",
        )
        head = self._git("rev-parse", "HEAD")
        if head.returncode != 0:
            raise RuntimeError(f"fixture git seed failed: {head.stderr}")
        self.git_head = head.stdout.strip()
        clean = self._git(
            "status", "--porcelain", "--",
            "Makefile", "scripts", "src", "test", "flake.nix", "flake.lock",
        )
        if clean.stdout.strip():
            raise RuntimeError(
                f"fixture seed tree must be clean for the seal: {clean.stdout!r}"
            )

        # --- campaign ledger pins the sealed revision (freeze §1) --------------
        ledger = (
            self.root
            / "lode/critical-review/blaster-completion-2026-09-30/ledger.json"
        )
        ledger.parent.mkdir(parents=True, exist_ok=True)
        ledger.write_text(
            json.dumps(
                {
                    "campaign": "freshness-2026-09-30",
                    "proofRevision": self.git_head,
                }
            )
            + "\n",
            encoding="utf-8",
        )

    # -- module import (real implementations from this fixture's scripts dir) --

    def import_real_stack(self) -> None:
        for name in (
            "blaster_status",
            "blaster_provenance",
            "check_blaster_axiom_allowlist",
            "blaster_freshness_writer_under_test",
        ):
            sys.modules.pop(name, None)
        if str(self.scripts) not in sys.path:
            sys.path.insert(0, str(self.scripts))
        import blaster_provenance  # noqa: E402
        import blaster_status  # noqa: E402

        self.bp = blaster_provenance
        self.bs = blaster_status
        # The copies are the real files; path constants must bind to this
        # synthetic repo (production layout: scripts/.. == repo root).
        if self.bs.REPO != self.root:
            raise RuntimeError("blaster_status copy did not bind to the fixture repo")
        writer_spec = importlib.util.spec_from_file_location(
            "blaster_freshness_writer_under_test",
            self.scripts / "write_blaster_evidence_receipt.py",
        )
        if writer_spec is None or writer_spec.loader is None:
            raise RuntimeError("cannot load the real receipt writer")
        writer = importlib.util.module_from_spec(writer_spec)
        sys.modules["blaster_freshness_writer_under_test"] = writer
        writer_spec.loader.exec_module(writer)
        self.writer_module = writer

    # -- git -------------------------------------------------------------------

    def _git(self, *args: str) -> subprocess.CompletedProcess:
        return subprocess.run(
            ["git", "-C", str(self.root), *args],
            text=True,
            capture_output=True,
            timeout=30,
            check=False,
        )

    # -- sealing ---------------------------------------------------------------

    def provenance(self, *, prep: bool = True) -> dict:
        with fake_nix_proof_tools(self.bp, self.proof_tools_root):
            return self.bp.build_provenance(
                project_dir=self.project,
                repo=self.root,
                prep_cek_patch=self.patch if prep else None,
                proof_tool_identity=self.proof_tool_identity,
                generator=self.generator,
            )

    def completion(self, provenance: dict) -> dict:
        with fake_nix_proof_tools(self.bp, self.proof_tools_root):
            self.olean.parent.mkdir(parents=True, exist_ok=True)
            self.olean.write_bytes(b"fresh theorem object\n")
            return self.bp.build_completion(
                project_dir=self.project,
                repo=self.root,
                prep_cek_patch=self.patch,
                proof_tool_identity=self.proof_tool_identity,
                generator=self.generator,
                provenance_digest_value=self.bp.provenance_digest(provenance),
                targets=["CabolBlaster.Theorems"],
            )

    def axiom_digest(self) -> str:
        _theorem, declarations = self.bs.parse_axiom_listing(axiom_log_text())
        return self.bs.axiom_declaration_set_digest(declarations)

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
        self.non_prep_dependency = self.root / (
            "generated/example.blaster/vendor/PlutusCore/Source.lean"
        )
        self.prep_target = self.root / (
            "generated/example.blaster/vendor/PlutusCore/PlutusCore/UPLC/"
            "PreProcess.lean"
        )

    def log(self, provenance: dict, completion: dict | None = None) -> Path:
        with fake_nix_proof_tools(self.bp, self.proof_tools_root):
            lines = [
                "generation complete",
                self.bp.format_stamp(provenance),
                "[305/305] Built CabolBlaster.Theorems",
            ]
            if completion is not None:
                lines.append(self.bp.format_completion(completion))
        self.log_path.parent.mkdir(parents=True, exist_ok=True)
        self.log_path.write_text("\n".join(lines) + "\n", encoding="utf-8")
        return self.log_path

    def writer(self, log: Path, *, declared: str = "Valid", runner_exit: int = 0):
        """Run the REAL receipt writer in-process (seam-reachable, C4 pattern).

        Sealed axiom inputs are supplied for every call (the v3 writer refuses
        a Valid receipt without them); non-Valid derivations never consult
        them, so fail-closed refusals keep their original reasons.
        """
        argv = [
            str(self.scripts / "write_blaster_evidence_receipt.py"),
            "example",
            "--result",
            declared,
            "--runner-exit",
            str(runner_exit),
            "--log",
            str(log),
            "--cabol",
            str(self.source),
            "--axiom-log",
            str(self.axiom_log),
            "--declaration-set-digest",
            self.axiom_digest(),
            "--policy-version",
            self.bs.AXIOM_POLICY_VERSION,
        ]
        with mock.patch.object(sys, "argv", argv), \
                fake_nix_proof_tools(self.bp, self.proof_tools_root), \
                contextlib.redirect_stdout(io.StringIO()) as stdout, \
                contextlib.redirect_stderr(io.StringIO()) as stderr:
            rc = self.writer_module.main()
        return subprocess.CompletedProcess(
            argv, rc, stdout=stdout.getvalue(), stderr=stderr.getvalue()
        )

    def classify(self, receipt: dict, cabol: Path | None = None):
        """Classify with the REAL status module under the faked Nix seam."""
        with fake_nix_proof_tools(self.bp, self.proof_tools_root):
            return self.bs.classify_receipt_evidence(
                receipt, cabol if cabol is not None else self.source, repo=self.root
            )

    def verify_live(self, provenance: dict) -> None:
        """Live re-verification under the faked Nix seam (C4 pattern)."""
        with fake_nix_proof_tools(self.bp, self.proof_tools_root):
            self.bp.verify_live_provenance(provenance, repo=self.root)

    def parse_log_stamp(self, log: Path) -> dict:
        """Parse + validate one stamped log under the faked Nix seam."""
        with fake_nix_proof_tools(self.bp, self.proof_tools_root):
            return self.bp.parse_log_stamp(log)

    def format_stamp(self, provenance: dict) -> str:
        """Re-validate + format one stamp under the faked Nix seam."""
        with fake_nix_proof_tools(self.bp, self.proof_tools_root):
            return self.bp.format_stamp(provenance)

    def resolve_proof_tool_with_lake(self, lake_path: Path) -> dict:
        """The exact resolution the runner's ``resolve-tool`` step performs."""
        with fake_nix_proof_tools(self.bp, self.proof_tools_root):
            return self.bp.resolve_official_proof_tool(
                repo=self.root,
                proof_tools_root=self.proof_tools_root,
                lake_path=lake_path,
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
            # Freeze §1: the stamp seals the exact generator executable and a
            # clean revision of the repo that produced it (WO-G2FIX-C: the
            # ``generator`` argument is now required — the old suite TypeErrored
            # here against 9/13 tests).
            self.assertEqual(
                sha256(fixture.generator),
                provenance["toolIdentity"]["generator"]["sha256"],
            )
            self.assertEqual(
                {"gitRevision": fixture.git_head, "dirty": False},
                provenance["toolIdentity"]["generatorRevision"],
            )
            fixture.verify_live(provenance)

            fixture.non_prep_dependency.write_text(
                "mutated after provenance stamp\n", encoding="utf-8"
            )
            with self.assertRaisesRegex(
                fixture.bp.ProvenanceError, "dependency tree"
            ):
                fixture.verify_live(provenance)
            with self.assertRaisesRegex(
                fixture.bp.ProvenanceError, "proof inputs changed"
            ):
                fixture.completion(provenance)

    def test_lock_must_match_every_declared_dependency_revision(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = EvidenceFixture(Path(directory))
            lock = json.loads(fixture.lock.read_text(encoding="utf-8"))
            lock["packages"][0]["rev"] = "f" * 40
            fixture.lock.write_text(json.dumps(lock) + "\n", encoding="utf-8")
            with self.assertRaisesRegex(
                fixture.bp.ProvenanceError, "lock.*revision"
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
            fixture.verify_live(provenance)

            fixture.non_prep_dependency.write_text(
                "changed vendored source\n", encoding="utf-8"
            )
            with self.assertRaisesRegex(
                fixture.bp.ProvenanceError, "dependency tree"
            ):
                fixture.verify_live(provenance)

    def test_log_records_are_canonical_single_line_bounded_strict_utf8(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = EvidenceFixture(Path(directory))
            provenance = fixture.provenance()
            log = fixture.log(provenance)
            self.assertEqual(provenance, fixture.parse_log_stamp(log))

            noncanonical = fixture.root / "noncanonical.log"
            noncanonical.write_text(
                fixture.bp.STAMP_PREFIX + json.dumps(provenance) + "\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(
                fixture.bp.ProvenanceError, "canonical"
            ):
                fixture.parse_log_stamp(noncanonical)

            huge = fixture.root / "huge.log"
            huge.write_text(
                fixture.bp.STAMP_PREFIX
                + '{"field":"'
                + ("x" * (2 * 1024 * 1024))
                + '"}\n',
                encoding="utf-8",
            )
            with self.assertRaisesRegex(fixture.bp.ProvenanceError, "size"):
                fixture.parse_log_stamp(huge)

            too_deep = json.loads(json.dumps(provenance))
            nested: object = "leaf"
            for _ in range(fixture.bp.MAX_JSON_DEPTH + 2):
                nested = [nested]
            too_deep["source"]["path"] = nested
            deep_log = fixture.root / "deep.log"
            deep_log.write_text(
                fixture.bp.STAMP_PREFIX
                + fixture.bp.canonical_json(too_deep)
                + "\n",
                encoding="utf-8",
            )
            with self.assertRaisesRegex(fixture.bp.ProvenanceError, "depth"):
                fixture.parse_log_stamp(deep_log)

            invalid_utf8 = fixture.root / "invalid-utf8.log"
            invalid_utf8.write_bytes(b"ordinary\n\xff\n")
            with self.assertRaisesRegex(fixture.bp.ProvenanceError, "UTF-8"):
                fixture.parse_log_stamp(invalid_utf8)

            duplicate = fixture.root / "duplicate.log"
            stamp = fixture.format_stamp(provenance)
            duplicate.write_text(stamp + "\n" + stamp + "\n", encoding="utf-8")
            with self.assertRaisesRegex(fixture.bp.ProvenanceError, "duplicate"):
                fixture.parse_log_stamp(duplicate)

            completion = fixture.completion(provenance)
            completion["runnerExit"] = False
            with self.assertRaisesRegex(
                fixture.bp.ProvenanceError, "outcome"
            ):
                fixture.bp.validate_completion(completion)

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
            # Hermetic shape (WO-G2FIX-C): the bash runner cannot be seamed at
            # the nix path-info step, so the copied runner is exercised at its
            # own first evidence-run gate — the pinned-Nix proof tools being
            # unset. The LAKE-must-be-the-pinned-root's-lake law is asserted
            # below against resolve_official_proof_tool, the exact function the
            # runner's resolve-tool step calls.
            base_env = {
                key: value
                for key, value in os.environ.items()
                if not key.startswith("BLASTER_")
            }
            base_env.update(
                {
                    "BLASTER_LAKE_REUSE": "0",
                    "BLASTER_LAKE_PRODUCT_OPT": "0",
                    "BLASTER_LAKE_PRODUCT_BRIDGES": "0",
                    "BLASTER_LAKE_TIMEOUT_SECONDS": "5",
                }
            )
            command = [
                "bash",
                str(fixture.scripts / "run_blaster_manifest.sh"),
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
            self.assertNotIn(fixture.bp.COMPLETION_PREFIX, explicit.stdout)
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
            self.assertNotIn(fixture.bp.COMPLETION_PREFIX, via_path.stdout)
            self.assertIn("pinned Nix", via_path.stderr)

            # The pinned-root LAKE law itself: a lake binary that is not
            # $BLASTER_NIX_PROOF_TOOLS/bin/lake is refused by the exact
            # resolution the runner performs before any stamp. (The positive
            # resolution control needs the real Nix store path law and lives
            # in test_blaster_evidence_freshness_nix.py.)
            with self.assertRaisesRegex(
                fixture.bp.ProvenanceError,
                "Lake is not the current pinned Nix proof tool",
            ):
                fixture.resolve_proof_tool_with_lake(fake_lake)

    def test_status_requires_same_live_log_and_all_sealed_files(self) -> None:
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
            positive = fixture.classify(receipt)
            self.assertEqual("Valid", positive.result)

            log.unlink()
            missing_log = fixture.classify(receipt)
            self.assertEqual("stale", missing_log.result)
            self.assertIn("log", missing_log.reason)

            fixture.log(provenance, completion)
            fixture.artifacts["flat"].unlink()
            missing_artifact = fixture.classify(receipt)
            self.assertEqual("stale", missing_artifact.result)
            self.assertIn("missing", missing_artifact.reason)

    def test_changed_source_stays_stale_after_top_level_hash_refresh(self) -> None:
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
            negative = fixture.classify(receipt)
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
            fixture = EvidenceFixture(Path(directory))
            bp = fixture.bp
            duplicate = fixture.root / "duplicate.json"
            duplicate.write_text('{"result":"Valid","result":"error"}\n')
            with self.assertRaisesRegex(bp.ProvenanceError, "duplicate"):
                bp.load_bounded_json_file(
                    duplicate, purpose="evidence receipt"
                )
            oversized = fixture.root / "oversized.json"
            oversized.write_text(json.dumps({"note": "x" * (2 * 1024 * 1024)}))
            with self.assertRaisesRegex(bp.ProvenanceError, "size"):
                bp.load_bounded_json_file(
                    oversized, purpose="evidence receipt"
                )

    def test_legacy_receipt_and_drift_projection_are_honest(self) -> None:
        with tempfile.TemporaryDirectory() as directory:
            fixture = EvidenceFixture(Path(directory))
            legacy = {
                "result": "Valid",
                "cabolHash": sha256(fixture.source),
                "digest": "b" * 64,
            }
            classified = fixture.classify(legacy)
            self.assertEqual("legacy-unsealed", classified.result)
            projected = fixture.bs._drift_fixture_projection(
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
