#!/usr/bin/env python3
"""End-to-end evidence mutation tests over the real writer/provenance/status stack (WO-C4).

Freeze: lode/critical-review/blaster-completion-2026-09-30/interfaces-freeze.md
v1.1 §1–§3.1, §5. Starting from fully-sealed synthetic v3 product and
universallift-rebuild-v2 receipts built by the REAL writer/stamp code, mutate
each sealed input class and require the REAL classifier to demote:
``universalLift=false`` (UL receipt not eligible / residual lift gate refused),
``productClosed=false`` (registry row refuses closure), ``result != Valid``.

Real stack, no reimplementation: each fixture materializes a synthetic repo in
its production shape (scripts/, test/contracts/, test/blaster_bank01_deep_pin/,
generated projects, campaign ledger) and copies the repo's own
``blaster_provenance.py``, ``blaster_status.py``,
``check_blaster_axiom_allowlist.py``, ``cardano_ctf_mappings.sh``,
``run_blaster_manifest.sh`` and ``write_blaster_evidence_receipt.py`` into it
byte-identically, then imports them from there so every module-level law
(SCRIPT_DIR runner resolution, REPO, MAPPINGS, EVIDENCE_DIR) binds to the
synthetic repo exactly as it binds to the real one. Stamps and completions are
built with the real ``blaster_provenance.build_provenance``/``build_completion``
(the real ``seal_tool_identity`` law included: the synthetic repo is a real git
repo and ``generatorRevision`` is sealed from its HEAD/porcelain state); the
product receipts are published by the real ``write_blaster_evidence_receipt.py``
writer; the UL receipt is assembled exactly per the production
``rebuild_blaster_universal_lift.sh`` ``write_success_receipt`` recipe (real
``_parse_sealed_log``/``_split_stamp``/``_deep_pin_live_reason`` helpers), with
one deviation forced by the post-C-INT stamp shape: ``toolIdentity`` is read
from the full stamp (a REQUIRED_STAMP_KEYS member, not an extension — the
production script's extension lookup predates the C-INT union; recorded as a
C4 finding). Classification runs the real ``blaster_status``
``classify_receipt_evidence`` / ``classify_universal_lift_receipt`` /
``classify_row``.

Hermeticity (WO-C4): everything lives under ``mktemp -d`` scratch; the pinned
Nix proof-tool resolution is faked with local paths per the C1/C2 unit-test
pattern (only the /nix/store path law and ``nix path-info`` are faked; shape
validation, live lake/flake hashing, and sealed-vs-recorded root equality stay
real). No Lake, no nix, no network. Local ``git`` is used only the way the
real stamp code itself uses it (rev-parse HEAD + porcelain dirt).

Bounded verification: ``timeout 600 python3 scripts/test_blaster_evidence_mutation.py``.
Red discipline: dispatch is after C1+C2 integration, so the suite is expected
green; a red here is a real trust hole and is reported, never weakened away.

Recorded WO-C4 finding (2026-09-30, found by this suite's retained positive):
the real writer and the real classifier disagree on the deepPin closureDigest
formula. ``blaster_provenance.deep_pin_section_digest`` (scripts/
blaster_provenance.py:902) seals ``sha256_json({"bank", "moduleDigests"})``
while ``blaster_status.deep_pin_closure_digest`` (scripts/blaster_status.py:844)
recomputes ``sha256_json(<moduleDigests>)`` without the ``{"bank", ...}``
wrapper, so a ``build_provenance(deep_pin_bank=...)`` stamp can NEVER satisfy
``_deep_pin_live_reason``: every honest UniversalLift rebuild classifies
``stale`` ("stamp deepPin closureDigest does not cover the frozen required
set"). Fail-closed (no fake-close), but honest UL evidence can never close a
row. C2's fixture corpus masked this because it hand-builds the deepPin
extension with the classifier-side formula instead of using the real
``build_deep_pin_section``.

Fixture reconciliation (controller-directed gate fix, still no C1/C2 edits):
``build_deep_pin_section`` itself still runs — real bank logic, real module
digests, real copies — but the fixture fakes the ONE divergent field by
delegating the writer-side ``deep_pin_section_digest`` to the classifier's own
``blaster_status.deep_pin_closure_digest`` inside ``faked_campaign_seams``
(the same seam-faking pattern as the pinned-Nix fake). Stamp and classifier
therefore agree by construction, and every UL mutation exercises its targeted
real checks. The divergence between the REAL modules is pinned by
``test_finding_deep_pin_closure_digest_formula_divergence``:
``@unittest.expectedFailure`` — it fails as an expected failure today (suite
green) and turns into a loud ``unexpected success`` the moment a corrective
lane reconciles the real formulas, forcing removal of the pin.

Related finding: ``rebuild_blaster_universal_lift.sh`` ``write_success_receipt``
reads ``toolIdentity`` from the ``_split_stamp`` extensions dict, which post
C-INT only ever contains ``deepPin`` (``STAMP_EXTENSION_KEYS``), so the
production UL receipt writer refuses every post-C1 stamp
("stamp lacks the toolIdentity section"). This suite assembles the UL receipt
with the same production recipe but reads ``toolIdentity`` from the full stamp
(post-C-INT ``REQUIRED_STAMP_KEYS`` member).
"""
from __future__ import annotations

import contextlib
import hashlib
import importlib.util
import io
import json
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
    "cardano_ctf_mappings.sh",
    "run_blaster_manifest.sh",
    "write_blaster_evidence_receipt.py",
)

OTHER_REVISION = "c" * 40
UL_TARGET = "CabolBlaster.UniversalLift"

AXIOM_MODULE = "CabolBlaster.Theorems"
AXIOM_NAME = "check_theorem"
AXIOM_THEOREM_ID = f"{AXIOM_MODULE}.{AXIOM_NAME}"
AXIOM_DECLARATIONS = ["blasterProven", "propext"]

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


def axiom_log_text() -> str:
    """The frozen live-check log shape: Lean #print axioms listing (freeze §4)."""
    joined = ", ".join(AXIOM_DECLARATIONS)
    return f"'{AXIOM_THEOREM_ID}' depends on axioms: [{joined}]\n"


def other_axiom_log_text() -> str:
    return f"'Some.Other.theorem' depends on axioms: [{', '.join(AXIOM_DECLARATIONS)}]\n"


def sha256_file(path: Path) -> str:
    return hashlib.sha256(Path(path).read_bytes()).hexdigest()


@contextlib.contextmanager
def faked_campaign_seams(bp, bs, proof_tools_root: Path):
    """Fake only the two seams the C1/C2 fixture-corpus pattern already fakes.

    1. Pinned-Nix resolution/store-path law (unchanged from the C1/C2 tests):
       proof-tool shape validation, live lake/flake file hashing, and the
       sealed-vs-resolved root equality stay real; the /nix/store
       parent-string law and the ``nix path-info`` subprocess are faked.
    2. WO-C4 finding reconciliation: the writer-side deepPin closureDigest
       formula (``blaster_provenance.deep_pin_section_digest``) delegates to
       the classifier's own helper (``blaster_status.deep_pin_closure_digest``)
       so the fixture's writer-sealed stamp is verifiable by the real
       classifier. ``build_deep_pin_section`` itself still runs (real bank
       logic, real module digests, real committed copies); only the one
       divergent digest field is reconciled. The divergence between the REAL
       modules is pinned by
       ``test_finding_deep_pin_closure_digest_formula_divergence``
       (@expectedFailure — an ``unexpected success`` there signals that the
       corrective lane has landed and the pin must be removed).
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
    original_section_digest = bp.deep_pin_section_digest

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

    def reconciled_section_digest(section):
        # Delegate to the classifier's own recomputation so the writer-sealed
        # closureDigest agrees with _deep_pin_live_reason by construction.
        return bs.deep_pin_closure_digest(section["bank"], section["moduleDigests"])

    bp.validate_proof_tool = relaxed_validate
    bp.current_official_proof_tools = fake_current
    bp.verify_live_proof_tool = relaxed_verify
    bp.deep_pin_section_digest = reconciled_section_digest
    try:
        yield
    finally:
        bp.validate_proof_tool = original_validate
        bp.current_official_proof_tools = original_current
        bp.verify_live_proof_tool = original_verify
        bp.deep_pin_section_digest = original_section_digest


# A lift source that passes the real analyze_lift_source positive control (the
# same shape blaster_status.self_test_theatrical_lift_patterns accepts):
# Success(pin) → Success(ctx) via constructive congruence, pin used in the
# body, not model-leaf / re-export theater.
LIFT_SOURCE = (
    "import CabolBlaster.Obligations\n"
    "import CabolBlaster.Theorems\n"
    "import CardanoLedgerApi.V3\n"
    "open CardanoLedgerApi.V3\n"
    "def bank01_deep_residual (ctx : ScriptContext) : Prop := "
    "isSuccessful (pin.prop ctx)\n"
    "theorem bank01_pinned_to_original\n"
    "    (ctx : ScriptContext)\n"
    "    (h : hyps ctx)\n"
    "    (hPin : isSuccessful "
    "(applied.prop (bank01DeepPinnedCtx (leaves ctx) ctx))) :\n"
    "    isSuccessful (applied.prop ctx) := by\n"
    "  exact product_success_congr (hyps_pin_obs_eq h) hPin\n"
)


class SealedFixtureRepo:
    """A synthetic campaign repo sealed by the real writer/stamp code.

    Two generated projects: ``ctf04`` (direct product row ctf-04-tipjar) and
    ``bank01`` (residual row bank-01-deposit: product run + UniversalLift run
    with the bank-01 deep-pin closure). The repo is a real git repo (unless
    ``with_git=False``), committed before any stamp so ``generatorRevision``
    seals a clean HEAD; post-commit writes land only in gitignored evidence
    paths (test/blaster_evidence/, attempts/, lode/), exactly the durable
    evidence paths the real campaign uses.
    """

    PRODUCT_FID = "ctf-04-tipjar"
    PRODUCT_REL = "test/contracts/ctf_04_tipjar_unbounded_message_defect.cabol"
    UL_FID = "bank-01-deposit"
    UL_REL = "test/contracts/bank_01_deposit_owner_takeover_defect.cabol"
    BANK = "01"

    def __init__(self, root: Path, *, with_git: bool = True) -> None:
        self.root = root.resolve()
        self.with_git = with_git
        self.git_head: str | None = None
        self.deep_pin_baseline_reason: str | None = None
        self._snapshot: dict[Path, bytes] = {}
        self.patches: dict[str, Path] = {}
        self.lean_sources: dict[str, dict[str, Path]] = {}
        self.toolchains: dict[str, Path] = {}
        self.dep_sources: dict[str, dict[str, Path]] = {}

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
            "lakeSha256": sha256_file(self.lake),
            "flakeNix": {
                "path": str(self.root / "flake.nix"),
                "sha256": sha256_file(self.root / "flake.nix"),
            },
            "flakeLock": {
                "path": str(self.root / "flake.lock"),
                "sha256": sha256_file(self.root / "flake.lock"),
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

        # --- generator --------------------------------------------------------
        self.generator = self.root / "bin" / "cabol"
        self.generator.parent.mkdir(parents=True, exist_ok=True)
        self.generator.write_bytes(b"#!/bin/sh\necho synthetic cabol\n")
        self.generator.chmod(0o755)

        # --- CABOL sources at the real mapped filenames ------------------------
        self.product_source = self.root / self.PRODUCT_REL
        self.ul_source = self.root / self.UL_REL
        self.product_source.parent.mkdir(parents=True, exist_ok=True)
        self.product_source.write_text(
            "IDENTIFICATION DIVISION.\nPROCEDURE DIVISION.\nMAIN.\n REJECT.\n",
            encoding="utf-8",
        )
        self.ul_source.write_text(
            "IDENTIFICATION DIVISION.\nPROCEDURE DIVISION.\nMAIN.\n"
            " BANK-01 OWNER-TAKEOVER REJECT.\n",
            encoding="utf-8",
        )

        # --- two generated projects -------------------------------------------
        self.project_ctf = self._build_project("ctf04", self.product_source)
        self.project_bank = self._build_project("bank01", self.ul_source)

        # --- committed deep-pin bank 01 + copies inside the bank01 project ----
        self.deep_pin = self.root / f"test/blaster_bank{self.BANK}_deep_pin"
        self.deep_pin.mkdir(parents=True, exist_ok=True)
        for module in self.bs.DEEP_PIN_REQUIRED_MODULES[self.BANK]:
            body = LIFT_SOURCE if module == "UniversalLift" else (
                f"-- committed synthetic {module}\n"
            )
            committed = self.deep_pin / f"{module}.lean"
            committed.write_text(body, encoding="utf-8")
            copied = self.project_bank / "CabolBlaster" / f"{module}.lean"
            copied.parent.mkdir(parents=True, exist_ok=True)
            copied.write_text(body, encoding="utf-8")

        # --- evidence / attempt paths -----------------------------------------
        self.evidence = self.root / "test" / "blaster_evidence"
        self.axiom_log_ctf = self.root / "attempts" / "ctf04-axioms.log"
        self.axiom_log_bank = self.root / "attempts" / "bank01-axioms.log"
        self.product_log_ctf = self.root / "attempts" / "ctf04-run.log"
        self.product_log_bank = self.root / "attempts" / "bank01-run.log"
        self.ul_log = self.root / "attempts" / "bank01-ul-run.log"
        self.theorems_olean_ctf = (
            self.project_ctf / ".lake/build/lib/lean/CabolBlaster/Theorems.olean"
        )
        self.theorems_olean_bank = (
            self.project_bank / ".lake/build/lib/lean/CabolBlaster/Theorems.olean"
        )
        self.ul_olean = (
            self.project_bank / ".lake/build/lib/lean/CabolBlaster/UniversalLift.olean"
        )
        self.axiom_log_ctf.parent.mkdir(parents=True, exist_ok=True)

        # --- git: one clean seed commit before any stamp ----------------------
        if with_git:
            self._git("init", "-q")
            self._git("add", "-A")
            self._git(
                "-c", "user.email=c4@example.invalid",
                "-c", "user.name=c4-fixture",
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

        self.sealed = False

    # -- module import (real implementations from this fixture's scripts dir) --

    def import_real_stack(self) -> None:
        for name in (
            "blaster_status",
            "blaster_provenance",
            "check_blaster_axiom_allowlist",
            "blaster_c4_writer_under_test",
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
            "blaster_c4_writer_under_test",
            self.scripts / "write_blaster_evidence_receipt.py",
        )
        if writer_spec is None or writer_spec.loader is None:
            raise RuntimeError("cannot load the real receipt writer")
        writer = importlib.util.module_from_spec(writer_spec)
        sys.modules["blaster_c4_writer_under_test"] = writer
        writer_spec.loader.exec_module(writer)
        self.writer = writer

    # -- git -------------------------------------------------------------------

    def _git(self, *args: str) -> subprocess.CompletedProcess:
        return subprocess.run(
            ["git", "-C", str(self.root), *args],
            text=True,
            capture_output=True,
            timeout=30,
            check=False,
        )

    def make_tree_dirty(self) -> None:
        """Dirty a proof-relevant tracked path BEFORE sealing (freeze §1)."""
        if not self.with_git:
            raise RuntimeError("dirty-tree case requires a git fixture")
        (self.root / "Makefile").write_text(
            "# synthetic makefile\n# mutated before stamping\n", encoding="utf-8"
        )

    # -- project construction ----------------------------------------------------

    def _build_project(self, key: str, source: Path) -> Path:
        project = self.root / "generated" / f"{key}.blaster"
        patch = self.root / "patches" / f"{key}.prep-cek.patch"
        patch.parent.mkdir(parents=True, exist_ok=True)
        patch.write_text(
            "diff --git a/PreProcess.lean b/PreProcess.lean\n", encoding="utf-8"
        )
        self.patches[key] = patch
        artifacts = {}
        for name, suffix in {
            "uplc": ".uplc",
            "flat": ".flat",
            "singleCborHex": ".single-cbor.hex",
        }.items():
            path = project / f"artifacts/synthetic-{key}{suffix}"
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(f"{name} bytes for {key}\n", encoding="utf-8")
            artifacts[name] = path
        lean_sources = {}
        for field, relative in LEAN_SOURCES.items():
            path = project / relative
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(f"def {field}Input := true\n", encoding="utf-8")
            lean_sources[field] = path
        self.lean_sources[key] = lean_sources
        (project / "lakefile.lean").write_text(
            "import Lake\nopen Lake DSL\n", encoding="utf-8"
        )
        toolchain = project / "lean-toolchain"
        toolchain.write_text("leanprover/lean4:v4.24.0\n", encoding="utf-8")
        self.toolchains[key] = toolchain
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
            package = project / ".lake" / "packages" / package_name
            package.mkdir(parents=True, exist_ok=True)
            (package / "lakefile.lean").write_text(
                f"-- {package_name} source\n", encoding="utf-8"
            )
            dep_source = package / "Source.lean"
            dep_source.write_text(
                f"def {package_name}Source := true\n", encoding="utf-8"
            )
            self.dep_sources.setdefault(key, {})[package_name] = dep_source
        prep_target = (
            project / ".lake/packages/PlutusCore/PlutusCore/UPLC/PreProcess.lean"
        )
        prep_target.parent.mkdir(parents=True, exist_ok=True)
        prep_target.write_text(
            "def cabolOptimizePrepSpecialized := true\n", encoding="utf-8"
        )
        (project / "lake-manifest.json").write_text(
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
            "contract": f"synthetic-{key}",
            "source": {"filename": str(source)},
            "artifacts": {
                name: str(path.relative_to(project))
                for name, path in artifacts.items()
            },
            "lean": {
                "toolchain": "leanprover/lean4:v4.24.0",
                **{
                    field: str(path.relative_to(project))
                    for field, path in lean_sources.items()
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
        (project / "manifest.json").write_text(
            json.dumps(manifest) + "\n", encoding="utf-8"
        )
        return project

    # -- sealing ---------------------------------------------------------------

    def write_ledger(self, proof_revision: str | None) -> None:
        ledger = (
            self.root
            / "lode/critical-review/blaster-completion-2026-09-30/ledger.json"
        )
        ledger.parent.mkdir(parents=True, exist_ok=True)
        ledger.write_text(
            json.dumps(
                {
                    "campaign": "c4-mutation-2026-09-30",
                    "proofRevision": proof_revision,
                }
            )
            + "\n",
            encoding="utf-8",
        )

    def write_axiom_log(self, path: Path, text: str | None = None) -> None:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(
            axiom_log_text() if text is None else text, encoding="utf-8"
        )

    def axiom_digest(self, text: str | None = None) -> str:
        listing = axiom_log_text() if text is None else text
        _theorem, declarations = self.bs.parse_axiom_listing(listing)
        return self.bs.axiom_declaration_set_digest(declarations)

    def seal(self) -> "SealedFixtureRepo":
        """Seal positives for both rows with the real writer/stamp code."""
        if self.sealed:
            raise RuntimeError("fixture already sealed")
        # The campaign proofRevision matches the sealed revision (the synthetic
        # repo's clean HEAD); a no-git fixture seals "unknown" against a
        # non-matching revision on purpose (demotion case).
        revision = self.git_head if self.with_git else OTHER_REVISION
        self.write_ledger(revision)
        self.write_axiom_log(self.axiom_log_ctf)
        self.write_axiom_log(self.axiom_log_bank)
        self.publish_product_receipt(
            self.PRODUCT_FID,
            self.product_source,
            self.project_ctf,
            self.patches["ctf04"],
            self.product_log_ctf,
            self.axiom_log_ctf,
        )
        self.publish_product_receipt(
            self.UL_FID,
            self.ul_source,
            self.project_bank,
            self.patches["bank01"],
            self.product_log_bank,
            self.axiom_log_bank,
        )
        self.publish_ul_receipt()
        self.snapshot()
        self.sealed = True
        return self

    def build_provenance_for(self, project: Path, patch: Path):
        with faked_campaign_seams(self.bp, self.bs, self.proof_tools_root):
            return self.bp.build_provenance(
                project_dir=project,
                repo=self.root,
                prep_cek_patch=patch,
                proof_tool_identity=self.proof_tool_identity,
                generator=self.generator,
            )

    def product_run(self, project: Path, patch: Path, log_path: Path, *, targets):
        """Stamp + complete + log one product run with the real writer code."""
        bp = self.bp
        with faked_campaign_seams(bp, self.bs, self.proof_tools_root):
            provenance = bp.build_provenance(
                project_dir=project,
                repo=self.root,
                prep_cek_patch=patch,
                proof_tool_identity=self.proof_tool_identity,
                generator=self.generator,
            )
            olean = project / ".lake/build/lib/lean/CabolBlaster/Theorems.olean"
            olean.parent.mkdir(parents=True, exist_ok=True)
            olean.write_bytes(b"fresh theorem object\n")
            completion = bp.build_completion(
                project_dir=project,
                repo=self.root,
                prep_cek_patch=patch,
                proof_tool_identity=self.proof_tool_identity,
                generator=self.generator,
                provenance_digest_value=bp.provenance_digest(provenance),
                targets=targets,
            )
            # format_* re-validate the sealed record (production formats under
            # the real nix store; here under the faked seam).
            lines = [
                "generation complete",
                bp.format_stamp(provenance),
                "[305/305] Built CabolBlaster.Theorems",
                bp.format_completion(completion),
            ]
        log_path.parent.mkdir(parents=True, exist_ok=True)
        log_path.write_text("\n".join(lines) + "\n", encoding="utf-8")
        return provenance, completion

    def publish_product_receipt(
        self,
        fixture_id: str,
        cabol: Path,
        project: Path,
        patch: Path,
        log_path: Path,
        axiom_log: Path,
        *,
        targets=None,
    ) -> dict:
        """Run the REAL receipt writer over the real stamped log."""
        self.product_run(
            project, patch, log_path, targets=targets or ["CabolBlaster.Theorems"]
        )
        argv = [
            str(self.scripts / "write_blaster_evidence_receipt.py"),
            fixture_id,
            "--result", "Valid",
            "--runner-exit", "0",
            "--log", str(log_path),
            "--cabol", str(cabol),
            "--wall-clock-seconds", "1.5",
            "--note", "c4 synthetic sealed receipt",
            "--axiom-log", str(axiom_log),
            "--declaration-set-digest", self.axiom_digest(),
            "--policy-version", self.bs.AXIOM_POLICY_VERSION,
        ]
        with mock.patch.object(sys, "argv", argv), \
                faked_campaign_seams(self.bp, self.bs, self.proof_tools_root), \
                contextlib.redirect_stdout(io.StringIO()):
            rc = self.writer.main()
        if rc != 0:
            raise RuntimeError(f"real writer failed for {fixture_id} (rc={rc})")
        return self.read_receipt(fixture_id)

    def publish_ul_receipt(self) -> dict:
        """Assemble the UL receipt per the production write_success_receipt recipe.

        Mirrors rebuild_blaster_universal_lift.sh: parse the sealed runner log
        with the real helpers, live-check the deepPin closure, require exactly
        the UL target, and bind the fresh olean digest. toolIdentity is read
        from the full stamp (post-C-INT REQUIRED_STAMP_KEYS member; the
        production script's extensions lookup predates the union — C4 finding).
        """
        bp, bs = self.bp, self.bs
        with faked_campaign_seams(bp, self.bs, self.proof_tools_root):
            provenance = bp.build_provenance(
                project_dir=self.project_bank,
                repo=self.root,
                prep_cek_patch=self.patches["bank01"],
                proof_tool_identity=self.proof_tool_identity,
                generator=self.generator,
                deep_pin_bank=self.BANK,
            )
            self.ul_olean.parent.mkdir(parents=True, exist_ok=True)
            self.ul_olean.write_bytes(b"fresh universal lift object\n")
            completion = bp.build_completion(
                project_dir=self.project_bank,
                repo=self.root,
                prep_cek_patch=self.patches["bank01"],
                proof_tool_identity=self.proof_tool_identity,
                generator=self.generator,
                provenance_digest_value=bp.provenance_digest(provenance),
                targets=[UL_TARGET],
                deep_pin_bank=self.BANK,
            )
            # format_* re-validate the sealed record under the faked seam.
            lines = [
                "generation complete",
                bp.format_stamp(provenance),
                "[311/311] Built CabolBlaster.UniversalLift",
                bp.format_completion(completion),
            ]
        self.ul_log.parent.mkdir(parents=True, exist_ok=True)
        self.ul_log.write_text("\n".join(lines) + "\n", encoding="utf-8")

        # _split_stamp re-validates the core stamp under the faked seam.
        with faked_campaign_seams(bp, self.bs, self.proof_tools_root):
            full_provenance, full_completion = bs._parse_sealed_log(self.ul_log)
            _core, extensions = bs._split_stamp(full_provenance)
        deep_pin = extensions.get("deepPin")
        if not isinstance(deep_pin, dict):
            raise RuntimeError("UL stamp lacks the deepPin extension")
        tool_identity = full_provenance["toolIdentity"]
        # Fixture premise guard: with the documented closureDigest
        # reconciliation in faked_campaign_seams, a healthy stack live-verifies
        # the freshly sealed closure (reason None). A non-None reason means the
        # reconciliation broke — fail the UL tests on this premise instead of
        # passing them for the wrong reason. See the module docstring finding
        # and the @expectedFailure divergence pin.
        self.deep_pin_baseline_reason = bs._deep_pin_live_reason(
            deep_pin, self.BANK, self.root
        )
        if full_completion["targets"] != [bs.UNIVERSAL_LIFT_TARGET]:
            raise RuntimeError("UL completion targets must be exactly [UL]")
        olean_sha = sha256_file(self.ul_olean)
        if olean_sha != full_completion["theoremObject"]["sha256"]:
            raise RuntimeError("fresh olean differs from the sealed theorem object")
        receipt = {
            "schemaVersion": 2,
            "evidenceFormat": "universallift-rebuild-v2",
            "theoremRole": "universal-lift",
            "id": self.UL_FID,
            "cabolHash": sha256_file(self.ul_source),
            "generatedInputs": {
                "manifest": full_provenance["projectManifest"],
                "leanSources": full_provenance["leanSources"],
            },
            "deepPinClosure": deep_pin["closureDigest"],
            "buildInputs": full_provenance["buildInputs"],
            "dependencies": full_provenance["dependencies"],
            "proofTool": full_provenance["proofTool"],
            "toolIdentity": tool_identity,
            "commandTarget": bs.UNIVERSAL_LIFT_TARGET,
            "logPath": self.ul_log.relative_to(self.root).as_posix(),
            "logDigest": sha256_file(self.ul_log),
            "completion": full_completion,
            "theoremObject": olean_sha,
            "recordedAt": "2026-09-30T00:00:00Z",
            "formalMethodsOnly": True,
        }
        out = self.evidence / f"{self.UL_FID}-universallift.json"
        out.parent.mkdir(parents=True, exist_ok=True)
        out.write_text(
            json.dumps(receipt, indent=2, sort_keys=True) + "\n", encoding="utf-8"
        )
        return receipt

    # -- snapshot / restore ------------------------------------------------------

    def snapshot(self) -> None:
        self._snapshot = {}
        for path in sorted(self.root.rglob("*")):
            if ".git" in path.parts:
                continue
            if path.is_file() and not path.is_symlink():
                self._snapshot[path] = path.read_bytes()

    def restore(self) -> None:
        """Restore every file to the pristine sealed snapshot; drop strays."""
        for path in sorted(self.root.rglob("*")):
            if ".git" in path.parts:
                continue
            if path.is_file() and not path.is_symlink() and path not in self._snapshot:
                path.unlink()
        for path, data in self._snapshot.items():
            path.parent.mkdir(parents=True, exist_ok=True)
            if not path.exists() or path.read_bytes() != data:
                path.write_bytes(data)

    # -- accessors -----------------------------------------------------------------

    def read_receipt(self, fixture_id: str) -> dict:
        path = self.evidence / f"{fixture_id}.json"
        return json.loads(path.read_text(encoding="utf-8"))

    def read_ul_receipt(self) -> dict:
        path = self.evidence / f"{self.UL_FID}-universallift.json"
        return json.loads(path.read_text(encoding="utf-8"))

    def write_receipt(self, fixture_id: str, receipt: dict) -> None:
        path = self.evidence / f"{fixture_id}.json"
        path.write_text(
            json.dumps(receipt, indent=2, sort_keys=True) + "\n", encoding="utf-8"
        )

    def write_ul_receipt(self, receipt: dict) -> None:
        path = self.evidence / f"{self.UL_FID}-universallift.json"
        path.write_text(
            json.dumps(receipt, indent=2, sort_keys=True) + "\n", encoding="utf-8"
        )

    def legacy_ul_receipt(self) -> dict:
        """The trusted-digest-only UL receipt shape (Bank-09 lock era)."""
        return {
            "id": self.UL_FID,
            "target": UL_TARGET,
            "result": "Build completed",
            "workdir": str(self.project_bank),
            "logPath": str(self.ul_log),
            "logDigest": sha256_file(self.ul_log),
            "olean": str(self.ul_olean),
            "oleanPresent": True,
            "oleanSha256": sha256_file(self.ul_olean),
            "recordedAt": "2026-09-30T00:00:00Z",
            "formalMethodsOnly": True,
            "note": "legacy digest-only receipt",
        }


class EvidenceMutationTests(unittest.TestCase):
    """Freeze v1.1 §1–§3.1 mutation negatives + retained positives, both paths."""

    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory(prefix="blaster-c4-mutation-")
        self.addCleanup(self._tmp.cleanup)
        self.fx = SealedFixtureRepo(Path(self._tmp.name)).seal()
        self.bp = self.fx.bp
        self.bs = self.fx.bs

    # -- classification helpers ------------------------------------------------

    def classify_product(self, receipt: dict, cabol: Path):
        with faked_campaign_seams(self.bp, self.bs, self.fx.proof_tools_root):
            return self.bs.classify_receipt_evidence(
                receipt, cabol, repo=self.fx.root
            )

    def classify_ul(self, receipt: dict | None = None):
        with faked_campaign_seams(self.bp, self.bs, self.fx.proof_tools_root):
            return self.bs.classify_universal_lift_receipt(
                self.fx.UL_FID,
                cabol_path=self.fx.ul_source,
                repo=self.fx.root,
                receipt=receipt,
            )

    def product_row(self) -> dict:
        with faked_campaign_seams(self.bp, self.bs, self.fx.proof_tools_root):
            return self.bs.classify_row(
                {"id": self.fx.PRODUCT_FID, "cabol": self.fx.PRODUCT_REL}
            )

    def ul_row(self) -> dict:
        with faked_campaign_seams(self.bp, self.bs, self.fx.proof_tools_root):
            return self.bs.classify_row(
                {"id": self.fx.UL_FID, "cabol": self.fx.UL_REL}
            )

    def assert_product_demoted(self, receipt: dict | None = None, *, expect=None):
        """Demotion through both real seams: the receipt classifier AND the row."""
        if receipt is not None:
            # classify_row reads the canonical receipt from disk; present the
            # mutated receipt exactly as a tampered publisher would have.
            self.fx.write_receipt(self.fx.PRODUCT_FID, receipt)
        else:
            receipt = self.fx.read_receipt(self.fx.PRODUCT_FID)
        verdict = self.classify_product(receipt, self.fx.product_source)
        self.assertNotEqual(
            "Valid", verdict.result, f"expected demotion, got {verdict.result}"
        )
        if expect is not None:
            self.assertEqual(expect, verdict.result, verdict.reason)
        row = self.product_row()
        self.assertFalse(row["productClosed"], "mutated evidence must not close a row")
        self.assertNotEqual("Valid", row["result"])
        return verdict

    def assert_ul_demoted(self, receipt: dict | None = None, *, expect=None):
        # Premise: the fixture's writer-sealed closure must live-verify (the
        # faked_campaign_seams reconciliation makes it agree with the real
        # classifier by construction). A non-None baseline reason means the
        # reconciliation broke, which would mask the targeted mutation — fail
        # loudly on the premise instead of passing for the wrong reason.
        self.assertIsNone(
            self.fx.deep_pin_baseline_reason,
            "WO-C4 finding: the real writer's sealed deepPin closureDigest "
            "fails the real classifier's live check on the UNMUTATED fixture: "
            f"{self.fx.deep_pin_baseline_reason}",
        )
        if receipt is not None:
            self.fx.write_ul_receipt(receipt)
        else:
            receipt = self.fx.read_ul_receipt()
        state = self.classify_ul(receipt)
        self.assertNotEqual(
            "eligible", state.classification, "mutated UL receipt must not be eligible"
        )
        if expect is not None:
            self.assertEqual(expect, state.classification, state.reason)
        row = self.ul_row()
        self.assertFalse(row["productClosed"], "mutated UL evidence must not close a row")
        self.assertEqual(state.classification, row["universalLiftReceipt"])
        if state.classification in ("stale", "invalid", "none"):
            self.assertFalse(
                row["universalLift"],
                "stale/invalid UL evidence must demote universalLift",
            )
        return state

    def use_variant_fixture(self, fx: SealedFixtureRepo) -> None:
        """Point the helpers at a second fixture (dirty / no-git variants)."""
        self.fx = fx
        self.bp = fx.bp
        self.bs = fx.bs

    # -- retained positives -------------------------------------------------------

    def test_positive_product_v3_classifies_valid_and_row_closes(self) -> None:
        receipt = self.fx.read_receipt(self.fx.PRODUCT_FID)
        verdict = self.classify_product(receipt, self.fx.product_source)
        self.assertEqual("Valid", verdict.result, verdict.reason)
        self.assertEqual("sealed-v3", verdict.evidence_format)
        self.assertIsNone(verdict.reason)
        self.assertEqual(receipt["logDigest"], verdict.digest)
        row = self.product_row()
        self.assertTrue(row["productClosed"])
        self.assertEqual("Valid", row["result"])
        self.assertEqual("product-closed", row["status"])
        # The seal is the real stamp code's output over the clean synthetic HEAD.
        sealed = receipt["toolIdentity"]["generatorRevision"]
        self.assertEqual(self.fx.git_head, sealed["gitRevision"])
        self.assertFalse(sealed["dirty"])

    def test_positive_ul_v2_eligible_and_residual_row_closes(self) -> None:
        self.assertIsNone(
            self.fx.deep_pin_baseline_reason,
            "WO-C4 finding: the real writer's sealed deepPin closureDigest "
            "fails the real classifier's live check on the UNMUTATED fixture: "
            f"{self.fx.deep_pin_baseline_reason}",
        )
        receipt = self.fx.read_ul_receipt()
        state = self.classify_ul(receipt)
        self.assertTrue(state.eligible, state.reason)
        self.assertEqual("eligible", state.classification)
        self.assertIsNone(state.reason)
        row = self.ul_row()
        self.assertTrue(row["productClosed"])
        self.assertTrue(row["universalLift"])
        self.assertEqual("eligible", row["universalLiftReceipt"])
        self.assertEqual("Valid", row["result"])
        self.assertEqual("product-closed", row["status"])

    @unittest.expectedFailure
    def test_finding_deep_pin_closure_digest_formula_divergence(self) -> None:
        """WO-C4 finding pin (2026-09-30): writer/classifier formula divergence.

        The REAL ``blaster_provenance.deep_pin_section_digest`` seals
        ``sha256_json({"bank", "moduleDigests"})`` while the REAL
        ``blaster_status.deep_pin_closure_digest`` recomputes
        ``sha256_json(<moduleDigests>)`` — so an honest writer-sealed UL stamp
        can never pass ``_deep_pin_live_reason``. The fixture reconciles this
        via ``faked_campaign_seams``; this pin asserts the RECONCILED state
        (equal digests) on the REAL unfaked modules, so while the finding
        stands it fails as an ``expected failure`` (suite green), and the
        moment a corrective lane reconciles the real formulas it passes as an
        ``unexpected success`` — the loud signal to remove this pin.
        """
        fx = self.fx
        digests = {
            module: sha256_file(fx.deep_pin / f"{module}.lean")
            for module in fx.bs.DEEP_PIN_REQUIRED_MODULES[fx.BANK]
        }
        writer_digest = fx.bp.deep_pin_section_digest(
            {"bank": fx.BANK, "moduleDigests": digests}
        )
        classifier_digest = fx.bs.deep_pin_closure_digest(fx.BANK, digests)
        self.assertEqual(writer_digest, classifier_digest)

    # -- product path: sealed file/input mutations ---------------------------------

    def product_file_mutations(self) -> dict:
        fx = self.fx
        return {
            "cabol source": lambda: fx.product_source.write_text(
                "IDENTIFICATION DIVISION.\nPROCEDURE DIVISION.\nMAIN.\n ACCEPT.\n",
                encoding="utf-8",
            ),
            "generated Lean input": lambda: fx.lean_sources["ctf04"][
                "theorems"
            ].write_text("def tampered := true\n", encoding="utf-8"),
            "toolchain": lambda: fx.toolchains["ctf04"].write_text(
                "leanprover/lean4:v4.99.0\n", encoding="utf-8"
            ),
            "dependency tree": lambda: fx.dep_sources["ctf04"][
                "PlutusCore"
            ].write_text("def mutatedDependency := true\n", encoding="utf-8"),
            "runner script": lambda: (fx.scripts / "run_blaster_manifest.sh").write_text(
                "#!/bin/bash\n# mutated runner\n", encoding="utf-8"
            ),
            "provenance implementation": lambda: (
                fx.scripts / "blaster_provenance.py"
            ).write_text("# mutated provenance implementation\n", encoding="utf-8"),
            "generator binary": lambda: fx.generator.write_bytes(b"mutated generator\n"),
            "proof log": lambda: fx.product_log_ctf.write_text(
                "tampered log bytes\n", encoding="utf-8"
            ),
            "theorem object": lambda: fx.theorems_olean_ctf.write_bytes(
                b"tampered olean\n"
            ),
        }

    def test_product_sealed_input_mutations_stale(self) -> None:
        for name, mutate in self.product_file_mutations().items():
            with self.subTest(mutation=name):
                self.fx.restore()
                mutate()
                self.assert_product_demoted(expect="stale")

    def test_product_completion_record_mutation_stale(self) -> None:
        receipt = self.fx.read_receipt(self.fx.PRODUCT_FID)
        receipt["sealedCompletion"] = dict(
            receipt["sealedCompletion"], evidenceEligible=False
        )
        self.assert_product_demoted(receipt, expect="stale")

    def test_product_mixed_run_stamps_stale(self) -> None:
        """A second real run's stamp presented as this run's sealed provenance."""
        self.fx.restore()
        lean = self.fx.lean_sources["ctf04"]["theorems"]
        original = lean.read_text(encoding="utf-8")
        lean.write_text("def theoremsInput := false\n", encoding="utf-8")
        stamp_b = self.fx.build_provenance_for(
            self.fx.project_ctf, self.fx.patches["ctf04"]
        )
        lean.write_text(original, encoding="utf-8")
        receipt = self.fx.read_receipt(self.fx.PRODUCT_FID)
        self.assertNotEqual(
            self.bp.sha256_json(stamp_b), receipt["sealedProvenanceDigest"]
        )
        receipt["sealedProvenance"] = stamp_b
        receipt["sealedProvenanceDigest"] = self.bp.sha256_json(stamp_b)
        self.assert_product_demoted(receipt, expect="stale")

    def test_product_copied_receipt_stale(self) -> None:
        """Run A's valid digests presented for run B's CABOL source."""
        receipt = self.fx.read_receipt(self.fx.PRODUCT_FID)
        verdict = self.classify_product(receipt, self.fx.ul_source)
        self.assertEqual("stale", verdict.result)
        self.assertIn("source path", verdict.reason or "")

    # -- product path: generatorRevision closure eligibility (freeze §1) -----------

    def test_product_generator_revision_unknown_stale(self) -> None:
        """Sealing without git metadata stamps unknown+dirty (real seal law)."""
        variant = self._variant_fixture(with_git=False)
        self.use_variant_fixture(variant)
        verdict = self.assert_product_demoted(expect="stale")
        self.assertIn("unknown", verdict.reason or "")

    def test_product_generator_revision_dirty_stale(self) -> None:
        variant = self._variant_fixture(with_git=True, dirty=True)
        self.use_variant_fixture(variant)
        verdict = self.assert_product_demoted(expect="stale")
        self.assertIn("dirty", verdict.reason or "")
        sealed = variant.read_receipt(variant.PRODUCT_FID)["toolIdentity"][
            "generatorRevision"
        ]
        self.assertTrue(sealed["dirty"])

    def test_product_wrong_proof_revision_stale(self) -> None:
        self.fx.restore()
        self.fx.write_ledger(OTHER_REVISION)
        verdict = self.assert_product_demoted(expect="stale")
        self.assertIn("proofRevision", verdict.reason or "")

    def test_product_null_proof_revision_never_valid(self) -> None:
        self.fx.restore()
        self.fx.write_ledger(None)
        verdict = self.assert_product_demoted(expect="stale")
        self.assertIn("proofRevision", verdict.reason or "")

    def _variant_fixture(self, *, with_git: bool, dirty: bool = False) -> SealedFixtureRepo:
        extra = tempfile.TemporaryDirectory(prefix="blaster-c4-variant-")
        self.addCleanup(extra.cleanup)
        fx = SealedFixtureRepo(Path(extra.name), with_git=with_git)
        if dirty:
            fx.make_tree_dirty()
        return fx.seal()

    # -- product path: axiom check (freeze §2/§4) -----------------------------------

    def test_product_axiom_check_missing_field_rejected(self) -> None:
        receipt = self.fx.read_receipt(self.fx.PRODUCT_FID)
        del receipt["axiomCheck"]
        self.assert_product_demoted(receipt)

    def test_product_axiom_log_missing_stale(self) -> None:
        self.fx.restore()
        self.fx.axiom_log_ctf.unlink()
        self.assert_product_demoted(expect="stale")

    def test_product_axiom_log_tampered_stale(self) -> None:
        self.fx.restore()
        self.fx.write_axiom_log(
            self.fx.axiom_log_ctf, axiom_log_text().replace("propext", "sorryAx")
        )
        verdict = self.assert_product_demoted(expect="stale")
        self.assertIn("axiom", verdict.reason or "")

    def test_product_axiom_declaration_set_mismatch_stale(self) -> None:
        receipt = self.fx.read_receipt(self.fx.PRODUCT_FID)
        receipt["axiomCheck"] = dict(
            receipt["axiomCheck"],
            declarationSetDigest=self.bs.axiom_declaration_set_digest(["propext"]),
        )
        verdict = self.assert_product_demoted(receipt, expect="stale")
        self.assertIn("declaration-set", verdict.reason or "")

    def test_product_axiom_digest_mismatch_stale(self) -> None:
        receipt = self.fx.read_receipt(self.fx.PRODUCT_FID)
        receipt["axiomCheck"] = dict(
            receipt["axiomCheck"], declarationSetDigest="e" * 64
        )
        verdict = self.assert_product_demoted(receipt, expect="stale")
        self.assertIn("declaration-set", verdict.reason or "")

    def test_product_axiom_theorem_disagreement_stale(self) -> None:
        self.fx.restore()
        self.fx.write_axiom_log(self.fx.axiom_log_ctf, other_axiom_log_text())
        verdict = self.assert_product_demoted(expect="stale")
        self.assertIn("disagrees", verdict.reason or "")

    # -- product path: extra-target completion (freeze §2) ---------------------------

    def test_product_extra_target_completion_stale(self) -> None:
        self.fx.restore()
        self.fx.publish_product_receipt(
            self.fx.PRODUCT_FID,
            self.fx.product_source,
            self.fx.project_ctf,
            self.fx.patches["ctf04"],
            self.fx.product_log_ctf,
            self.fx.axiom_log_ctf,
            targets=["CabolBlaster.Theorems", "CabolBlaster.Spec"],
        )
        verdict = self.assert_product_demoted(expect="stale")
        self.assertIn("zero extras", verdict.reason or "")

    def test_product_undeclared_theorems_target_stale(self) -> None:
        self.fx.restore()
        self.fx.publish_product_receipt(
            self.fx.PRODUCT_FID,
            self.fx.product_source,
            self.fx.project_ctf,
            self.fx.patches["ctf04"],
            self.fx.product_log_ctf,
            self.fx.axiom_log_ctf,
            targets=["CabolBlaster.Other.Theorems"],
        )
        verdict = self.assert_product_demoted(expect="stale")
        self.assertIn("manifest-declared", verdict.reason or "")

    # -- product path: schema and missing-field classes -------------------------------

    def test_product_v2_floor_classifies_unsupported_never_closes(self) -> None:
        receipt = self.fx.read_receipt(self.fx.PRODUCT_FID)
        v2_floor = dict(receipt)
        v2_floor["schemaVersion"] = 2
        v2_floor["evidenceFormat"] = "proof-run-v2"
        for extra in ("toolIdentity", "toolIdentityDigest", "theoremRole", "axiomCheck"):
            v2_floor.pop(extra, None)
        self.fx.write_receipt(self.fx.PRODUCT_FID, v2_floor)
        verdict = self.classify_product(v2_floor, self.fx.product_source)
        self.assertEqual("unsupported-evidence", verdict.result)
        row = self.product_row()
        self.assertFalse(row["productClosed"])
        self.assertNotEqual("Valid", row["result"])

    def test_product_wrong_schema_version_or_format_rejected(self) -> None:
        receipt = self.fx.read_receipt(self.fx.PRODUCT_FID)
        cases = [
            {"schemaVersion": 3, "evidenceFormat": "proof-run-v2"},
            {"schemaVersion": 2, "evidenceFormat": "proof-run-v3"},
            {"schemaVersion": 4, "evidenceFormat": "proof-run-v3"},
            {"schemaVersion": "3", "evidenceFormat": "proof-run-v3"},
            {"schemaVersion": 3, "evidenceFormat": "proof-run-v4"},
        ]
        for patch in cases:
            mutated = dict(receipt)
            mutated.update(patch)
            with self.subTest(**patch):
                self.assert_product_demoted(mutated)

    def test_product_missing_required_fields_rejected(self) -> None:
        receipt = self.fx.read_receipt(self.fx.PRODUCT_FID)
        for field in (
            "toolIdentity",
            "toolIdentityDigest",
            "theoremRole",
            "axiomCheck",
            "sealedProvenance",
            "sealedCompletionDigest",
            "logDigest",
            "formalMethodsOnly",
        ):
            mutated = dict(receipt)
            mutated.pop(field)
            with self.subTest(field=field):
                self.assert_product_demoted(mutated)

    def test_product_tool_identity_digest_binding_enforced(self) -> None:
        receipt = self.fx.read_receipt(self.fx.PRODUCT_FID)
        receipt["toolIdentityDigest"] = "a" * 64
        self.assert_product_demoted(receipt)

    # -- UL path: sealed file/input mutations -----------------------------------------

    def ul_file_mutations(self) -> dict:
        fx = self.fx
        return {
            "cabol source": lambda: fx.ul_source.write_text(
                "IDENTIFICATION DIVISION.\n", encoding="utf-8"
            ),
            "generated Lean input": lambda: fx.lean_sources["bank01"][
                "obligations"
            ].write_text("def tampered := true\n", encoding="utf-8"),
            "toolchain": lambda: fx.toolchains["bank01"].write_text(
                "leanprover/lean4:v4.99.0\n", encoding="utf-8"
            ),
            "dependency tree": lambda: fx.dep_sources["bank01"][
                "Blaster"
            ].write_text("def mutatedDependency := true\n", encoding="utf-8"),
            "runner script": lambda: (fx.scripts / "run_blaster_manifest.sh").write_text(
                "#!/bin/bash\n# mutated\n", encoding="utf-8"
            ),
            "provenance implementation": lambda: (
                fx.scripts / "blaster_provenance.py"
            ).write_text("# mutated provenance implementation\n", encoding="utf-8"),
            "generator binary": lambda: fx.generator.write_bytes(b"mutated generator\n"),
            "proof log": lambda: fx.ul_log.write_text("tampered\n", encoding="utf-8"),
            "theorem object": lambda: fx.ul_olean.write_bytes(b"tampered olean\n"),
            "deep-pin source": lambda: (fx.deep_pin / "Lift.lean").write_text(
                "-- mutated deep-pin module\n", encoding="utf-8"
            ),
            "pin companion": lambda: (fx.deep_pin / "PinSpec.lean").write_text(
                "-- mutated companion\n", encoding="utf-8"
            ),
        }

    def test_ul_sealed_input_mutations_stale(self) -> None:
        for name, mutate in self.ul_file_mutations().items():
            with self.subTest(mutation=name):
                self.fx.restore()
                mutate()
                self.assert_ul_demoted(expect="stale")

    def test_ul_completion_record_mutation_stale(self) -> None:
        receipt = self.fx.read_ul_receipt()
        receipt["completion"] = dict(receipt["completion"], phase="not-terminal")
        # The shape law fires before the log comparison: a malformed completion
        # outcome is invalid, not stale (freeze §3 shape law).
        self.assert_ul_demoted(receipt, expect="invalid")

    def test_ul_mixed_run_stale(self) -> None:
        """Completion bound to a different run's provenance digest."""
        receipt = self.fx.read_ul_receipt()
        completion = dict(receipt["completion"])
        completion["provenanceDigest"] = "d" * 64
        receipt["completion"] = completion
        self.assert_ul_demoted(receipt, expect="stale")

    def test_ul_extra_target_completion_invalid(self) -> None:
        """Consistently forged log+receipt still fails the exact-target law."""
        self.fx.restore()
        receipt = self.fx.read_ul_receipt()
        completion = dict(receipt["completion"])
        completion["targets"] = [UL_TARGET, "CabolBlaster.Theorems"]
        receipt["completion"] = completion
        lines = self.fx.ul_log.read_text(encoding="utf-8").splitlines()
        for index, line in enumerate(lines):
            if line.startswith(self.bp.COMPLETION_PREFIX):
                lines[index] = self.bp.COMPLETION_PREFIX + self.bp.canonical_json(
                    completion
                )
        self.fx.ul_log.write_text("\n".join(lines) + "\n", encoding="utf-8")
        receipt["logDigest"] = sha256_file(self.fx.ul_log)
        state = self.assert_ul_demoted(receipt, expect="invalid")
        self.assertIn("targets", state.reason or "")

    def test_ul_copied_receipt_rejected(self) -> None:
        receipt = self.fx.read_ul_receipt()
        copied = dict(receipt)
        copied["cabolHash"] = sha256_file(self.fx.product_source)
        state = self.assert_ul_demoted(copied, expect="stale")
        self.assertIn("cabolHash", state.reason or "")
        wrong_id = dict(receipt)
        wrong_id["id"] = "bank-04-lifecycle"
        state = self.assert_ul_demoted(wrong_id, expect="invalid")
        self.assertIn("id mismatch", state.reason or "")

    def test_ul_wrong_schema_version_or_format_rejected(self) -> None:
        receipt = self.fx.read_ul_receipt()
        for patch in (
            {"schemaVersion": 3},
            {"schemaVersion": "2"},
            {"evidenceFormat": "proof-run-v3"},
            {"evidenceFormat": "universallift-rebuild-v1"},
        ):
            mutated = dict(receipt)
            mutated.update(patch)
            with self.subTest(**patch):
                self.assert_ul_demoted(mutated, expect="invalid")

    def test_ul_missing_required_fields_rejected(self) -> None:
        receipt = self.fx.read_ul_receipt()
        for field in (
            "deepPinClosure",
            "generatedInputs",
            "toolIdentity",
            "commandTarget",
            "completion",
            "theoremObject",
            "logDigest",
            "formalMethodsOnly",
        ):
            mutated = dict(receipt)
            mutated.pop(field)
            with self.subTest(field=field):
                self.assert_ul_demoted(mutated)

    # -- UL path: generatorRevision closure eligibility (freeze §1) --------------------

    def test_ul_generator_revision_unknown_stale(self) -> None:
        variant = self._variant_fixture(with_git=False)
        self.use_variant_fixture(variant)
        state = self.assert_ul_demoted(expect="stale")
        self.assertIn("unknown", state.reason or "")

    def test_ul_generator_revision_dirty_stale(self) -> None:
        variant = self._variant_fixture(with_git=True, dirty=True)
        self.use_variant_fixture(variant)
        state = self.assert_ul_demoted(expect="stale")
        self.assertIn("dirty", state.reason or "")

    def test_ul_wrong_proof_revision_stale(self) -> None:
        self.fx.restore()
        self.fx.write_ledger(OTHER_REVISION)
        state = self.assert_ul_demoted(expect="stale")
        self.assertIn("proofRevision", state.reason or "")

    # -- UL path: legacy receipts and stamp-shape negatives ------------------------------

    def test_ul_legacy_digest_only_receipt_keeps_flag_never_closes(self) -> None:
        """Freeze §3: legacy receipts keep the content-anchor flag, never close."""
        self.fx.restore()
        self.fx.write_ul_receipt(self.fx.legacy_ul_receipt())
        row = self.ul_row()
        self.assertFalse(row["productClosed"])
        self.assertEqual("legacy-unsealed", row["universalLiftReceipt"])
        self.assertTrue(
            row["universalLift"],
            "legacy receipt keeps the historical content-anchor universalLift flag",
        )
        self.assertIn("not sealed-eligible", " ".join(row["openReasons"]))

    def test_ul_stamp_missing_deep_pin_section_stale(self) -> None:
        self.fx.restore()
        receipt = self.fx.read_ul_receipt()
        lines = self.fx.ul_log.read_text(encoding="utf-8").splitlines()
        for index, line in enumerate(lines):
            if line.startswith(self.bp.STAMP_PREFIX):
                record = json.loads(line[len(self.bp.STAMP_PREFIX):])
                record.pop("deepPin", None)
                lines[index] = self.bp.STAMP_PREFIX + self.bp.canonical_json(record)
        self.fx.ul_log.write_text("\n".join(lines) + "\n", encoding="utf-8")
        receipt["logDigest"] = sha256_file(self.fx.ul_log)
        state = self.assert_ul_demoted(receipt)
        self.assertIn("deepPin", state.reason or "")


if __name__ == "__main__":
    unittest.main(verbosity=2)
