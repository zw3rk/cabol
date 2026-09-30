#!/usr/bin/env python3
"""Hermetic synthetic Blaster corpus for blaster_status v3 / UL-v2 tests.

Materializes a fully synthetic repository root (CABOL sources, a generated
Blaster project with manifest/lock/dependency trees, committed deep-pin
modules, runner/provenance/generator identities, a campaign ledger, and the
nix proof-tool tree) and assembles sealed v3 product receipts and sealed
universallift-rebuild-v2 receipts over them with the real
``blaster_provenance`` primitives.

Everything lives under a caller-provided tmpdir; no Nix, no Lake, no network.
The only faked boundary is the pinned Nix proof-tool resolution/store-path law
(``fake_nix_proof_tools``) — the same seam the C4 mutation suite uses; every
other check runs the real library code.

Classification tests consume ``SyntheticRepo.fresh_product_receipt()`` /
``SyntheticRepo.fresh_ul_receipt()`` plus ``mutate`` for the freeze §B1.3
negative classes, and ``restore`` between cases.
"""
from __future__ import annotations

import contextlib
import hashlib
import json
import sys
from pathlib import Path

SCRIPT_DIR = Path(__file__).resolve().parent
if str(SCRIPT_DIR.parent) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR.parent))

import blaster_provenance  # noqa: E402
import blaster_status  # noqa: E402

PROOF_REVISION = "b" * 40
OTHER_REVISION = "c" * 40
AXIOM_MODULE = "CabolBlaster.Theorems"
AXIOM_NAME = "check_theorem"
# Top-level declarations (no namespace block): #print axioms prints the BARE
# declaration name (freeze §4 amendment, Wave-H smoke finding).
AXIOM_THEOREM_ID = AXIOM_NAME
AXIOM_DECLARATIONS = ["blasterProven", "propext"]
UL_TARGET = "CabolBlaster.UniversalLift"

DEPENDENCY_SPECS = {
    "Lean-blaster": ("Blaster", "1" * 40),
    "PlutusCoreBlaster": ("PlutusCore", "2" * 40),
    "CardanoLedgerApiBlaster": ("CardanoLedgerApi", "3" * 40),
}

LEAN_SOURCES = {
    "root": "CabolBlaster.lean",
    "spec": "CabolBlaster/Spec.lean",
    "prepared": "CabolBlaster/Prepared.lean",
    "obligations": "CabolBlaster/Obligations.lean",
    "theorems": "CabolBlaster/Theorems.lean",
    "diagnostics": "CabolBlaster/Diagnostics.lean",
    "optimize": "CabolBlaster/Optimize.lean",
}

BUILD_TARGETS = [
    "CabolBlaster.Spec",
    "CabolBlaster.Prepared",
    "CabolBlaster.Obligations",
    "CabolBlaster.Theorems",
    "CabolBlaster.Diagnostics",
    "CabolBlaster.Optimize",
]


def sha256(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()


def axiom_log_text() -> str:
    """The frozen live-check log shape: Lean #print axioms listing (§4)."""
    joined = ", ".join(AXIOM_DECLARATIONS)
    return f"'{AXIOM_THEOREM_ID}' depends on axioms: [{joined}]\n"


class SyntheticRepo:
    """A synthetic campaign repository with product + UL evidence fixtures."""

    def __init__(self, root: Path) -> None:
        self.root = root
        self.proof_tools_root = root / "nix-fake" / "cabol-blaster-proof-tools"
        self._snapshot: dict[Path, bytes] = {}

        # --- proof-tool tree (fake nix store output) -------------------------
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

        # --- identity scripts + generator ------------------------------------
        self.runner_script = self.root / "scripts" / "run_blaster_manifest.sh"
        self.provenance_script = self.root / "scripts" / "blaster_provenance.py"
        self.generator = self.root / "bin" / "cabol"
        for path, content in (
            (self.runner_script, "#!/bin/bash\n# synthetic runner\n"),
            (self.provenance_script, "# synthetic provenance implementation\n"),
            (self.generator, b"#!/bin/sh\necho synthetic cabol\n"),
        ):
            path.parent.mkdir(parents=True, exist_ok=True)
            mode = "wb" if isinstance(content, bytes) else "w"
            path.write_bytes(content) if mode == "wb" else path.write_text(
                content, encoding="utf-8"
            )
            # The v3 seal requires the generator to be executable.
            path.chmod(0o755)

        # --- CABOL sources ----------------------------------------------------
        self.product_source = self.root / "test" / "contracts" / "product.cabol"
        self.ul_source = (
            self.root / "test" / "contracts" / "bank_01_deposit_defect.cabol"
        )
        self.product_source.parent.mkdir(parents=True, exist_ok=True)
        self.product_source.write_text(
            "IDENTIFICATION DIVISION.\nPROCEDURE DIVISION.\nMAIN.\n REJECT.\n",
            encoding="utf-8",
        )
        self.ul_source.write_text(
            "IDENTIFICATION DIVISION.\nPROCEDURE DIVISION.\nMAIN.\n"
            " BANK-01 REJECT.\n",
            encoding="utf-8",
        )

        # --- generated project ------------------------------------------------
        self.project = self.root / "generated" / "synthetic.blaster"
        self.patch = self.root / "scripts" / "blaster_prep_cek.patch"
        self.patch.parent.mkdir(parents=True, exist_ok=True)
        self.patch.write_text(
            "diff --git a/PreProcess.lean b/PreProcess.lean\n", encoding="utf-8"
        )
        self.artifacts: dict[str, Path] = {}
        for name, suffix in {
            "uplc": ".uplc",
            "flat": ".flat",
            "singleCborHex": ".single-cbor.hex",
        }.items():
            path = self.project / f"artifacts/synthetic{suffix}"
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(f"{name} bytes\n", encoding="utf-8")
            self.artifacts[name] = path
        self.lean_sources: dict[str, Path] = {}
        for key, relative in LEAN_SOURCES.items():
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
        self.toolchain = self.project / "lean-toolchain"
        declared = {}
        locked = []
        for manifest_name, (package_name, revision) in DEPENDENCY_SPECS.items():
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
            package = self.project / ".lake" / "packages" / package_name
            package.mkdir(parents=True, exist_ok=True)
            (package / "lakefile.lean").write_text(
                f"-- {package_name} source\n", encoding="utf-8"
            )
            (package / "Source.lean").write_text(
                f"def {package_name}Source := true\n", encoding="utf-8"
            )
        self.non_prep_dependency = self.project / ".lake/packages/PlutusCore/Source.lean"
        self.prep_target = (
            self.project / ".lake/packages/PlutusCore/PlutusCore/UPLC/PreProcess.lean"
        )
        self.prep_target.parent.mkdir(parents=True, exist_ok=True)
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
            "contract": "synthetic",
            "source": {"filename": str(self.product_source)},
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
                "buildTargets": list(BUILD_TARGETS),
            },
            "blasterDependencies": declared,
            "sourceTheorems": [
                {
                    "theorem": "CHECK-THEOREM",
                    "leanName": AXIOM_NAME,
                    "leanTheorem": {"module": AXIOM_MODULE, "name": AXIOM_NAME},
                }
            ],
        }
        self.manifest_path = self.project / "manifest.json"
        self.manifest_path.write_text(json.dumps(manifest) + "\n", encoding="utf-8")

        # --- committed deep-pin modules (bank 01 required set) -----------------
        self.bank = "01"
        self.fixture_id = "bank-01-deposit"
        self.deep_pin = self.root / f"test/blaster_bank{self.bank}_deep_pin"
        self.deep_pin.mkdir(parents=True, exist_ok=True)
        for module in blaster_status.DEEP_PIN_REQUIRED_MODULES[self.bank]:
            (self.deep_pin / f"{module}.lean").write_text(
                f"-- committed synthetic {module}\n", encoding="utf-8"
            )

        # --- evidence paths -----------------------------------------------------
        self.evidence = self.root / "test" / "blaster_evidence"
        self.evidence.mkdir(parents=True, exist_ok=True)
        self.product_log = self.root / "attempts" / "product-run.log"
        self.product_log.parent.mkdir(parents=True, exist_ok=True)
        self.ul_log = self.root / "attempts" / "ul-run.log"
        self.theorem_olean = (
            self.project / ".lake/build/lib/lean/CabolBlaster/Theorems.olean"
        )
        self.ul_olean = (
            self.project / ".lake/build/lib/lean/CabolBlaster/UniversalLift.olean"
        )
        self.axiom_log = self.root / "attempts" / "product-axioms.log"
        self.product_log_path = "attempts/product-run.log"
        self.ul_log_path = "attempts/ul-run.log"
        self.axiom_log_path = "attempts/product-axioms.log"

        self.write_axiom_log()
        self.write_ledger()
        self.snapshot()

    # -- basic writers ---------------------------------------------------------

    def write_ledger(self, proof_revision: str | None = PROOF_REVISION) -> None:
        ledger = self.root / "lode" / "critical-review" / (
            "blaster-completion-2026-09-30"
        ) / "ledger.json"
        ledger.parent.mkdir(parents=True, exist_ok=True)
        ledger.write_text(
            json.dumps(
                {
                    "campaign": "synthetic-2026-09-30",
                    "proofRevision": proof_revision,
                }
            )
            + "\n",
            encoding="utf-8",
        )

    def write_axiom_log(self, text: str | None = None) -> None:
        self.axiom_log.write_text(
            axiom_log_text() if text is None else text, encoding="utf-8"
        )

    def tool_identity(
        self,
        *,
        revision: str | None = PROOF_REVISION,
        dirty: bool = False,
    ) -> dict:
        return {
            "runner": {
                "path": "scripts/run_blaster_manifest.sh",
                "sha256": sha256(self.runner_script),
            },
            "provenance": {
                "path": "scripts/blaster_provenance.py",
                "sha256": sha256(self.provenance_script),
            },
            "generator": {
                "path": str(self.generator),
                "sha256": sha256(self.generator),
            },
            "generatorRevision": {
                "gitRevision": PROOF_REVISION if revision is None else revision,
                "dirty": dirty,
            },
        }

    # -- snapshot / restore ------------------------------------------------------

    def snapshot(self) -> None:
        self._snapshot = {}
        for path in sorted(self.root.rglob("*")):
            if path.is_file() and not path.is_symlink():
                self._snapshot[path] = path.read_bytes()

    def restore(self) -> None:
        """Restore every file to the pristine snapshot; drop strays."""
        for path in sorted(self.root.rglob("*")):
            if path.is_file() and not path.is_symlink() and path not in self._snapshot:
                path.unlink()
        for path, data in self._snapshot.items():
            path.parent.mkdir(parents=True, exist_ok=True)
            if not path.exists() or path.read_bytes() != data:
                path.write_bytes(data)

    # -- sealed product v3 evidence ------------------------------------------------

    def _core_provenance(self) -> dict:
        with fake_nix_proof_tools(self.proof_tools_root):
            return blaster_provenance.build_provenance(
                project_dir=self.project,
                repo=self.root,
                prep_cek_patch=self.patch,
                proof_tool_identity=self.proof_tool_identity,
                generator=self.generator,
            )

    def _write_theorems_olean(self) -> None:
        self.theorem_olean.parent.mkdir(parents=True, exist_ok=True)
        self.theorem_olean.write_bytes(b"fresh theorem object\n")

    def product_completion(self, provenance: dict) -> dict:
        with fake_nix_proof_tools(self.proof_tools_root):
            self._write_theorems_olean()
            return blaster_provenance.build_completion(
                project_dir=self.project,
                repo=self.root,
                prep_cek_patch=self.patch,
                proof_tool_identity=self.proof_tool_identity,
                generator=self.generator,
                provenance_digest_value=blaster_provenance.provenance_digest(
                    provenance
                ),
                targets=["CabolBlaster.Theorems"],
            )

    def fresh_product_receipt(
        self,
        *,
        tool_identity: dict | None = None,
        axiom_text: str | None = None,
    ) -> dict:
        """Seal a fully valid v3 product receipt (and its log) from scratch."""
        with fake_nix_proof_tools(self.proof_tools_root):
            self.restore()
            provenance = self._core_provenance()
            full_provenance = dict(provenance)
            full_provenance["toolIdentity"] = (
                self.tool_identity() if tool_identity is None else tool_identity
            )
            completion = self.product_completion(provenance)
            full_completion = dict(completion)
            # C1 seals toolIdentity into the stamp BEFORE the completion is
            # bound, so the terminal completion's provenanceDigest covers the
            # full stamped record (extensions included) — emulate that here.
            full_completion["provenanceDigest"] = blaster_provenance.sha256_json(
                full_provenance
            )
            full_completion["toolIdentityDigest"] = blaster_provenance.sha256_json(
                full_provenance["toolIdentity"]
            )
            self.write_axiom_log(axiom_text)
            log_lines = [
                "generation complete",
                blaster_provenance.STAMP_PREFIX
                + blaster_provenance.canonical_json(full_provenance),
                "[305/305] Built CabolBlaster.Theorems",
                blaster_provenance.COMPLETION_PREFIX
                + blaster_provenance.canonical_json(full_completion),
            ]
            self.product_log.write_text("\n".join(log_lines) + "\n", encoding="utf-8")
            log_digest = sha256(self.product_log)
            receipt = {
                "schemaVersion": 3,
                "evidenceFormat": "proof-run-v3",
                "id": "product-fixture",
                "result": "Valid",
                "runnerExit": 0,
                "cabol": str(self.product_source),
                "cabolHash": provenance["source"]["sha256"],
                "wallClockSeconds": 12.5,
                "logPath": self.product_log_path,
                "logDigest": log_digest,
                "digest": log_digest,
                "sealedProvenanceDigest": blaster_provenance.sha256_json(
                    full_provenance
                ),
                "sealedProvenance": full_provenance,
                "sealedCompletionDigest": blaster_provenance.sha256_json(
                    full_completion
                ),
                "sealedCompletion": full_completion,
                "recordedAt": "2026-09-30T00:00:00Z",
                "note": "synthetic sealed v3 receipt",
                "formalMethodsOnly": True,
                "toolIdentity": full_provenance["toolIdentity"],
                "toolIdentityDigest": full_completion["toolIdentityDigest"],
                "theoremRole": "product-final",
                "axiomCheck": {
                    "policyVersion": blaster_status.AXIOM_POLICY_VERSION,
                    "logPath": self.axiom_log_path,
                    "declarationSetDigest": (
                        blaster_status.axiom_declaration_set_digest(
                            blaster_status.parse_axiom_listing(axiom_log_text())[1]
                        )
                    ),
                    "outcome": "pass",
                },
            }
            return receipt

    # -- sealed UL v2 evidence -------------------------------------------------------

    def deep_pin_module_digests(self) -> dict[str, str]:
        return {
            module: sha256(self.deep_pin / f"{module}.lean")
            for module in blaster_status.DEEP_PIN_REQUIRED_MODULES[self.bank]
        }

    def deep_pin_extension(self, *, bank: str | None = None) -> dict:
        module_digests = self.deep_pin_module_digests()
        return {
            "bank": self.bank if bank is None else bank,
            "moduleDigests": module_digests,
            "closureDigest": blaster_status.deep_pin_closure_digest(
                self.bank, module_digests
            ),
        }

    def _write_ul_olean(self) -> None:
        self.ul_olean.parent.mkdir(parents=True, exist_ok=True)
        self.ul_olean.write_bytes(b"fresh universal lift object\n")

    def ul_completion(self, full_provenance: dict) -> dict:
        with fake_nix_proof_tools(self.proof_tools_root):
            self._write_ul_olean()
            completion = {
                "schema": blaster_provenance.COMPLETION_SCHEMA,
                "phase": "terminal-proof",
                "outcome": "Valid",
                "runnerExit": 0,
                "evidenceEligible": True,
                "toolMode": "nix-flake",
                "proofToolDigest": blaster_provenance.proof_tool_digest(
                    full_provenance["proofTool"]
                ),
                "provenanceDigest": blaster_provenance.sha256_json(full_provenance),
                "targets": [UL_TARGET],
                "theoremObject": {
                    "path": str(self.ul_olean),
                    "sha256": sha256(self.ul_olean),
                },
            }
            completion["toolIdentityDigest"] = blaster_provenance.sha256_json(
                full_provenance["toolIdentity"]
            )
            return completion

    def fresh_ul_receipt(
        self,
        *,
        tool_identity: dict | None = None,
        deep_pin: dict | None = None,
    ) -> dict:
        """Seal a fully valid universallift-rebuild-v2 receipt (and its log)."""
        with fake_nix_proof_tools(self.proof_tools_root):
            self.restore()
            provenance = self._core_provenance()
            full_provenance = dict(provenance)
            full_provenance["toolIdentity"] = (
                self.tool_identity() if tool_identity is None else tool_identity
            )
            full_provenance["deepPin"] = (
                self.deep_pin_extension() if deep_pin is None else deep_pin
            )
            completion = self.ul_completion(full_provenance)
            log_lines = [
                "generation complete",
                blaster_provenance.STAMP_PREFIX
                + blaster_provenance.canonical_json(full_provenance),
                "[311/311] Built CabolBlaster.UniversalLift",
                blaster_provenance.COMPLETION_PREFIX
                + blaster_provenance.canonical_json(completion),
            ]
            self.ul_log.write_text("\n".join(log_lines) + "\n", encoding="utf-8")
            log_digest = sha256(self.ul_log)
            receipt = {
                "schemaVersion": 2,
                "evidenceFormat": "universallift-rebuild-v2",
                "theoremRole": "universal-lift",
                "id": self.fixture_id,
                "cabolHash": sha256(self.ul_source),
                "generatedInputs": {
                    "manifest": full_provenance["projectManifest"],
                    "leanSources": full_provenance["leanSources"],
                },
                "deepPinClosure": full_provenance["deepPin"]["closureDigest"],
                "buildInputs": full_provenance["buildInputs"],
                "dependencies": full_provenance["dependencies"],
                "proofTool": full_provenance["proofTool"],
                "toolIdentity": full_provenance["toolIdentity"],
                "commandTarget": UL_TARGET,
                "logPath": self.ul_log_path,
                "logDigest": log_digest,
                "completion": completion,
                "theoremObject": dict(completion["theoremObject"]),
                "recordedAt": "2026-09-30T00:00:00Z",
                "formalMethodsOnly": True,
            }
            return receipt

    def legacy_ul_receipt(self) -> dict:
        """The current trusted-digest-only UL receipt shape (Bank-09 lock era)."""
        return {
            "id": self.fixture_id,
            "target": UL_TARGET,
            "result": "Build completed",
            "workdir": str(self.project),
            "logPath": self.ul_log_path,
            "logDigest": "a" * 64,
            "olean": str(self.ul_olean),
            "oleanPresent": True,
            "oleanSha256": "b" * 64,
            "recordedAt": "2026-09-30T00:00:00Z",
            "formalMethodsOnly": True,
            "note": "legacy digest-only receipt",
        }


@contextlib.contextmanager
def fake_nix_proof_tools(proof_tools_root: Path):
    """Fake only the pinned-Nix resolution/store-path law for hermetic tests.

    Real behaviour kept: proof-tool shape validation, live lake/flake file
    hashing, and the sealed-vs-resolved root equality. Faked: the /nix/store
    parent-string law and the ``nix path-info`` subprocess (C4 seam).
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

    original_validate = blaster_provenance.validate_proof_tool
    original_current = blaster_provenance.current_official_proof_tools
    original_verify = blaster_provenance.verify_live_proof_tool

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
            raise blaster_provenance.ProvenanceError(
                "sealed pinned Nix proof tool is missing or changed"
            )
        if (
            not resolved.is_file()
            or resolved.is_symlink()
            or blaster_provenance.sha256_file(resolved) != identity["lakeSha256"]
        ):
            raise blaster_provenance.ProvenanceError(
                "sealed pinned Lake binary is missing or changed"
            )
        verification_root = (
            repo.resolve(strict=True) if repo is not None else Path.cwd().resolve()
        )
        blaster_provenance._verify_file(
            identity["flakeNix"], verification_root, "proofTool.flakeNix"
        )
        blaster_provenance._verify_file(
            identity["flakeLock"], verification_root, "proofTool.flakeLock"
        )
        if proof_tools_root != root:
            raise blaster_provenance.ProvenanceError(
                "sealed proof tool is not the current pinned Nix flake output"
            )
        return identity

    blaster_provenance.validate_proof_tool = relaxed_validate
    blaster_provenance.current_official_proof_tools = fake_current
    blaster_provenance.verify_live_proof_tool = relaxed_verify
    try:
        yield
    finally:
        blaster_provenance.validate_proof_tool = original_validate
        blaster_provenance.current_official_proof_tools = original_current
        blaster_provenance.verify_live_proof_tool = original_verify
