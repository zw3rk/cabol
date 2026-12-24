#!/usr/bin/env python3
"""Hermetic unit suite for blaster_status v3 / UL-v2 classification (WO-C2).

Freeze: lode/critical-review/blaster-completion-2026-09-30/interfaces-freeze.md
v1.1 §1–§3.1. Mutation negatives per §B1.3 classes for BOTH paths, each forcing
``productClosed=false`` (product receipts cannot classify Valid) and
``universalLift=false`` (UL receipts cannot classify eligible), plus one
fully-sealed synthetic v3 positive and one synthetic UL-v2 positive.

Hermeticity: everything lives under a tmpdir via
``test_blaster_status_fixtures.synthetic_corpus``; only the pinned-Nix
resolution/store-path law is faked (the C4 seam). No Lake, no Nix, no network.
"""
from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT_DIR = Path(__file__).resolve().parent
FIXTURE_DIR = SCRIPT_DIR / "test_blaster_status_fixtures"
for _path in (str(SCRIPT_DIR), str(FIXTURE_DIR)):
    if _path not in sys.path:
        sys.path.insert(0, _path)

import blaster_provenance  # noqa: E402
import blaster_status  # noqa: E402
from synthetic_corpus import (  # noqa: E402
    AXIOM_DECLARATIONS,
    AXIOM_THEOREM_ID,
    OTHER_REVISION,
    SyntheticRepo,
    axiom_log_text,
    fake_nix_proof_tools,
)


def other_axiom_text() -> str:
    return f"'Some.Other.theorem' depends on axioms: [{', '.join(AXIOM_DECLARATIONS)}]\n"


def rebind_ul_stamp_source(repo, receipt: dict) -> dict:
    """Re-bind the UL stamp's sealed source to the fixture's UL CABOL source.

    G2 P3-2: the amended classifier cross-checks the receipt's ``cabolHash``
    against the hash sealed in the stamp's ``source`` record (the product-path
    law, mirrored). The shared synthetic corpus generates ONE project whose
    manifest names the product source, so its UL stamp seals the product file
    while the receipt binds the UL file — a fixture shortcut the §2-era
    classifier never inspected. Re-bind the stamp source to the UL source and
    re-derive the bound digests so every UL case starts from the honest sealed
    shape a production UL run produces (stamp source == receipt source == UL
    file). Fixture module is shared and outside this suite's ownership, so the
    rebind lives at this seam.
    """
    lines = repo.ul_log.read_text(encoding="utf-8").splitlines()
    stamp_at = completion_at = None
    for index, line in enumerate(lines):
        if line.startswith(blaster_provenance.STAMP_PREFIX):
            stamp_at = index
            stamp = json.loads(line[len(blaster_provenance.STAMP_PREFIX):])
        elif line.startswith(blaster_provenance.COMPLETION_PREFIX):
            completion_at = index
            completion = json.loads(
                line[len(blaster_provenance.COMPLETION_PREFIX):]
            )
    if stamp_at is None or completion_at is None:
        raise AssertionError("UL log lacks the sealed stamp/completion records")
    stamp["source"] = {
        "path": str(repo.ul_source.relative_to(repo.root)),
        "sha256": blaster_status.sha256_file(repo.ul_source),
    }
    completion["provenanceDigest"] = blaster_provenance.sha256_json(stamp)
    lines[stamp_at] = blaster_provenance.STAMP_PREFIX + (
        blaster_provenance.canonical_json(stamp)
    )
    lines[completion_at] = blaster_provenance.COMPLETION_PREFIX + (
        blaster_provenance.canonical_json(completion)
    )
    repo.ul_log.write_text("\n".join(lines) + "\n", encoding="utf-8")
    receipt["completion"] = completion
    receipt["logDigest"] = blaster_status.sha256_file(repo.ul_log)
    return receipt


class StatusV3ClassificationTests(unittest.TestCase):
    """Classification law over synthetic fixtures (freeze v1.1)."""

    def setUp(self) -> None:
        self._tmp = tempfile.TemporaryDirectory()
        self.repo = SyntheticRepo(Path(self._tmp.name))
        self.addCleanup(self._tmp.cleanup)
        # G2 P3-2 seam (see rebind_ul_stamp_source): every UL case starts from
        # the honest sealed shape (stamp source == receipt source == UL file).
        def fresh_ul_receipt(**kwargs):
            return rebind_ul_stamp_source(
                self.repo, SyntheticRepo.fresh_ul_receipt(self.repo, **kwargs)
            )

        self.repo.fresh_ul_receipt = fresh_ul_receipt

    # -- helpers -------------------------------------------------------------

    def classify_product(self, receipt: dict, *, mutate=None):
        if mutate is not None:
            mutate()
        with fake_nix_proof_tools(self.repo.proof_tools_root):
            return blaster_status.classify_receipt_evidence(
                receipt, self.repo.product_source, repo=self.repo.root
            )

    def classify_ul(self, receipt: dict | None = None, *, mutate=None):
        if mutate is not None:
            mutate()
        with fake_nix_proof_tools(self.repo.proof_tools_root):
            return blaster_status.classify_universal_lift_receipt(
                self.repo.fixture_id,
                cabol_path=self.repo.ul_source,
                repo=self.repo.root,
                receipt=receipt,
            )

    # -- positives -----------------------------------------------------------

    def test_fully_sealed_v3_receipt_is_valid(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        verdict = self.classify_product(receipt)
        self.assertEqual("Valid", verdict.result, verdict.reason)
        self.assertEqual("sealed-v3", verdict.evidence_format)
        self.assertIsNone(verdict.reason)
        self.assertEqual(receipt["logDigest"], verdict.digest)

    def test_fully_sealed_ul_v2_receipt_is_eligible(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        state = self.classify_ul(receipt)
        self.assertTrue(state.eligible, state.reason)
        self.assertEqual("eligible", state.classification)
        self.assertIsNone(state.reason)

    def test_recorded_product_is_not_live_and_needs_real_log_and_manifest(self):
        r = self.repo.fresh_product_receipt()
        root = self.repo.root
        def classify():
            with fake_nix_proof_tools(self.repo.proof_tools_root):
                return blaster_status._classify_product_v3(
                    r, self.repo.product_source, repo=root, recorded=True
                )
        (root / r["sealedCompletion"]["theoremObject"]["path"]).unlink()
        self.assertEqual("stale", self.classify_product(r).result)
        self.assertEqual("recorded", classify().result, classify().reason)
        manifest = root / r["sealedProvenance"]["projectManifest"]["path"]
        data = manifest.read_bytes()
        manifest.write_bytes(data + b" ")
        self.assertEqual("stale", classify().result)
        manifest.write_bytes(data)
        (root / r["axiomCheck"]["logPath"]).unlink()
        self.assertEqual("stale", classify().result)

    def test_recorded_lift_is_not_eligible_and_needs_unchanged_log(self):
        r = self.repo.fresh_ul_receipt()
        fid = self.repo.fixture_id
        def classify():
            with fake_nix_proof_tools(self.repo.proof_tools_root):
                return blaster_status._validate_ul_v2_receipt(
                    r, fid, blaster_status.DEEP_PIN_BANK[fid], self.repo.ul_source,
                    self.repo.root, recorded=True
                )
        (self.repo.root / r["completion"]["theoremObject"]["path"]).unlink()
        self.assertFalse(self.classify_ul(r).eligible)
        self.assertEqual(("recorded", None), classify())
        with self.repo.ul_log.open("ab") as log:
            log.write(b" ")
        self.assertEqual("stale", classify()[0])

    def test_absent_ul_receipt_classifies_none(self) -> None:
        state = self.classify_ul()
        self.assertEqual("none", state.classification)
        self.assertFalse(state.eligible)

    # -- product path: schema classes -----------------------------------------

    def test_v2_receipt_classifies_unsupported_evidence(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        v2 = dict(receipt)
        v2["schemaVersion"] = 2
        v2["evidenceFormat"] = "proof-run-v2"
        for extra in ("toolIdentity", "toolIdentityDigest", "theoremRole", "axiomCheck"):
            v2.pop(extra, None)
        verdict = self.classify_product(v2)
        self.assertEqual("unsupported-evidence", verdict.result)
        self.assertNotEqual("Valid", verdict.result)

    def test_wrong_schema_or_format_rejected(self) -> None:
        receipt = self.repo.fresh_product_receipt()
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
                verdict = self.classify_product(mutated)
                self.assertNotEqual("Valid", verdict.result)

    def test_missing_required_field_rejected(self) -> None:
        receipt = self.repo.fresh_product_receipt()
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
                verdict = self.classify_product(mutated)
                self.assertNotEqual("Valid", verdict.result)

    def test_tool_identity_digest_binding_enforced(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        receipt["toolIdentityDigest"] = "a" * 64
        verdict = self.classify_product(receipt)
        self.assertNotEqual("Valid", verdict.result)

    def test_theorem_role_must_be_product_final(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        receipt["theoremRole"] = "universal-lift"
        verdict = self.classify_product(receipt)
        self.assertNotEqual("Valid", verdict.result)

    # -- product path: sealed-input mutation classes ---------------------------

    def test_cabol_source_mutation_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        verdict = self.classify_product(
            receipt,
            mutate=lambda: self.repo.product_source.write_text(
                "IDENTIFICATION DIVISION.\nPROCEDURE DIVISION.\nMAIN.\n ACCEPT.\n",
                encoding="utf-8",
            ),
        )
        self.assertEqual("stale", verdict.result)

    def test_generated_lean_mutation_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        verdict = self.classify_product(
            receipt,
            mutate=lambda: self.repo.lean_sources["theorems"].write_text(
                "def tampered := true\n", encoding="utf-8"
            ),
        )
        self.assertEqual("stale", verdict.result)

    def test_toolchain_mutation_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        verdict = self.classify_product(
            receipt,
            mutate=lambda: self.repo.toolchain.write_text(
                "leanprover/lean4:v4.99.0\n", encoding="utf-8"
            ),
        )
        self.assertEqual("stale", verdict.result)

    def test_dependency_tree_mutation_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        verdict = self.classify_product(
            receipt,
            mutate=lambda: self.repo.non_prep_dependency.write_text(
                "def mutatedDependency := true\n", encoding="utf-8"
            ),
        )
        self.assertEqual("stale", verdict.result)

    def test_runner_identity_mutation_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        verdict = self.classify_product(
            receipt,
            mutate=lambda: self.repo.runner_script.write_text(
                "#!/bin/bash\n# mutated runner\n", encoding="utf-8"
            ),
        )
        self.assertEqual("stale", verdict.result)

    def test_provenance_identity_mutation_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        verdict = self.classify_product(
            receipt,
            mutate=lambda: self.repo.provenance_script.write_text(
                "# mutated provenance implementation\n", encoding="utf-8"
            ),
        )
        self.assertEqual("stale", verdict.result)

    def test_generator_binary_mutation_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        verdict = self.classify_product(
            receipt,
            mutate=lambda: self.repo.generator.write_bytes(b"mutated generator\n"),
        )
        self.assertEqual("stale", verdict.result)

    def test_generator_absent_accepts_sealed_digest_with_eligibility(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        verdict = self.classify_product(
            receipt, mutate=lambda: self.repo.generator.unlink()
        )
        self.assertEqual(
            "Valid", verdict.result, "§1: absent generator path defers to the seal"
        )

    def test_completion_record_mutation_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        receipt["sealedCompletion"] = dict(
            receipt["sealedCompletion"], wallClockFake=True
        )
        verdict = self.classify_product(receipt)
        self.assertNotEqual("Valid", verdict.result)

    def test_log_mutation_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        verdict = self.classify_product(
            receipt,
            mutate=lambda: self.repo.product_log.write_text(
                "tampered log bytes\n", encoding="utf-8"
            ),
        )
        self.assertEqual("stale", verdict.result)

    def test_product_log_append_only_tamper_stale(self) -> None:
        """G2 P3-1: the sealed logDigest is re-verified live — an appended
        line demotes even though stamp and completion records still parse."""
        receipt = self.repo.fresh_product_receipt()
        verdict = self.classify_product(
            receipt,
            mutate=lambda: self.repo.product_log.open(
                "a", encoding="utf-8"
            ).write("appended tamper line (records intact)\n"),
        )
        self.assertEqual("stale", verdict.result)
        self.assertIn("log digest", verdict.reason or "")

    def test_theorem_object_mutation_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        verdict = self.classify_product(
            receipt,
            mutate=lambda: self.repo.theorem_olean.write_bytes(b"tampered olean\n"),
        )
        self.assertEqual("stale", verdict.result)

    def test_mixed_run_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        # Seal a completion from a DIFFERENT run: its provenanceDigest points
        # at another run's sealed record, so it cannot match this run's stamp.
        other = dict(receipt["sealedCompletion"])
        other["provenanceDigest"] = blaster_provenance.sha256_json(
            {"other-run": "second provenance"}
        )
        receipt["sealedCompletion"] = other
        receipt["sealedCompletionDigest"] = blaster_provenance.sha256_json(other)
        verdict = self.classify_product(receipt)
        self.assertEqual("stale", verdict.result)

    def test_copied_receipt_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        # Present receipt A's sealed digests as fixture B (the UL source row).
        verdict = self.classify_product(
            receipt, mutate=lambda: None
        )  # sanity: positive first
        self.assertEqual("Valid", verdict.result)
        with fake_nix_proof_tools(self.repo.proof_tools_root):
            copied = blaster_status.classify_receipt_evidence(
                receipt, self.repo.ul_source, repo=self.repo.root
            )
        self.assertEqual("stale", copied.result)

    # -- product path: closure eligibility (§1) ---------------------------------

    def test_dirty_tree_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt(
            tool_identity=self.repo.tool_identity(dirty=True)
        )
        verdict = self.classify_product(receipt)
        self.assertEqual("stale", verdict.result)
        self.assertIn("dirty", (verdict.reason or ""))

    def test_unknown_revision_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt(
            tool_identity=self.repo.tool_identity(revision="unknown")
        )
        verdict = self.classify_product(receipt)
        self.assertEqual("stale", verdict.result)

    def test_wrong_proof_revision_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        self.repo.write_ledger(proof_revision=OTHER_REVISION)
        verdict = self.classify_product(receipt)
        self.assertEqual("stale", verdict.result)

    def test_null_proof_revision_never_valid(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        self.repo.write_ledger(proof_revision=None)
        verdict = self.classify_product(receipt)
        self.assertEqual("stale", verdict.result)

    def test_missing_ledger_never_valid(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        (self.repo.root / blaster_status.CAMPAIGN_LEDGER_RELPATH).unlink()
        verdict = self.classify_product(receipt)
        self.assertEqual("stale", verdict.result)

    # -- product path: axiom check (§2/§4) ---------------------------------------

    def test_missing_axiom_check_rejected(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        del receipt["axiomCheck"]
        verdict = self.classify_product(receipt)
        self.assertNotEqual("Valid", verdict.result)

    def test_axiom_outcome_not_pass_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        receipt["axiomCheck"] = dict(receipt["axiomCheck"], outcome="fail")
        verdict = self.classify_product(receipt)
        self.assertEqual("stale", verdict.result)

    def test_axiom_policy_version_mismatch_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        receipt["axiomCheck"] = dict(
            receipt["axiomCheck"], policyVersion="cabol.blaster.axiom-policy/v1"
        )
        verdict = self.classify_product(receipt)
        self.assertNotEqual("Valid", verdict.result)

    def test_tampered_axiom_log_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        verdict = self.classify_product(
            receipt,
            mutate=lambda: self.repo.write_axiom_log(
                axiom_log_text().replace("propext", "sorryAx")
            ),
        )
        self.assertEqual("stale", verdict.result)

    def test_axiom_log_missing_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        verdict = self.classify_product(
            receipt, mutate=lambda: self.repo.axiom_log.unlink()
        )
        self.assertEqual("stale", verdict.result)

    def test_axiom_declaration_set_mismatch_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        receipt["axiomCheck"] = dict(
            receipt["axiomCheck"],
            declarationSetDigest=blaster_status.axiom_declaration_set_digest(
                ["propext"]
            ),
        )
        verdict = self.classify_product(receipt)
        self.assertEqual("stale", verdict.result)

    def test_axiom_theorem_object_disagreement_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        verdict = self.classify_product(
            receipt, mutate=lambda: self.repo.write_axiom_log(other_axiom_text())
        )
        self.assertEqual("stale", verdict.result)

    def resealed_completion_receipt(self, receipt: dict, completion: dict) -> dict:
        """Seal a mutated completion into BOTH the log and the receipt (the
        runner writes the completion record into the same proof log)."""
        lines = self.repo.product_log.read_text(encoding="utf-8").splitlines()
        hit = False
        for index, line in enumerate(lines):
            if line.startswith(blaster_provenance.COMPLETION_PREFIX):
                lines[index] = blaster_provenance.COMPLETION_PREFIX + (
                    blaster_provenance.canonical_json(completion)
                )
                hit = True
        self.assertTrue(hit, "product log has no completion record to re-seal")
        self.repo.product_log.write_text(
            "\n".join(lines) + "\n", encoding="utf-8"
        )
        log_digest = blaster_status.sha256_file(self.repo.product_log)
        receipt["sealedCompletion"] = completion
        receipt["sealedCompletionDigest"] = blaster_provenance.sha256_json(
            completion
        )
        receipt["logDigest"] = log_digest
        receipt["digest"] = log_digest
        return receipt

    def test_extra_target_completion_stale(self) -> None:
        """G2 P1-1 amended freeze: a manifest-declared extra target is honest;
        an UNDECLARED extra target is stale (zero undeclared extras)."""
        receipt = self.repo.fresh_product_receipt()
        completion = dict(receipt["sealedCompletion"])
        completion["targets"] = [
            "CabolBlaster.Theorems",
            "CabolBlaster.NotManifestDeclared",
        ]
        receipt = self.resealed_completion_receipt(receipt, completion)
        verdict = self.classify_product(receipt)
        self.assertEqual("stale", verdict.result)
        self.assertIn("manifest-declared", verdict.reason or "")

    def test_multi_target_declared_completion_valid(self) -> None:
        """G2 P1-1 positive: a manifest-declared multi-target completion is the
        pipeline's honest default (≥1 *.Theorems, all declared) and classifies
        Valid — the shape every real strict-default product run seals."""
        receipt = self.repo.fresh_product_receipt()
        completion = dict(receipt["sealedCompletion"])
        multi = ["CabolBlaster.Theorems", "CabolBlaster.Spec"]
        completion["targets"] = multi
        self.assertNotEqual(
            multi, ["CabolBlaster.Theorems"], "positive must be multi-target"
        )
        receipt = self.resealed_completion_receipt(receipt, completion)
        verdict = self.classify_product(receipt)
        self.assertEqual("Valid", verdict.result, verdict.reason)
        self.assertIsNone(verdict.reason)
        self.assertEqual(receipt["logDigest"], verdict.digest)

    def test_theorems_less_completion_stale(self) -> None:
        """G2 P1-1: declared-but-no-Theorems completions never close (the
        fresh theorem object is the evidence anchor)."""
        receipt = self.repo.fresh_product_receipt()
        completion = dict(receipt["sealedCompletion"])
        completion["targets"] = ["CabolBlaster.Spec", "CabolBlaster.Prepared"]
        receipt = self.resealed_completion_receipt(receipt, completion)
        verdict = self.classify_product(receipt)
        self.assertEqual("stale", verdict.result)
        self.assertIn("*.Theorems", verdict.reason or "")

    def test_undeclared_theorems_target_stale(self) -> None:
        receipt = self.repo.fresh_product_receipt()
        completion = dict(receipt["sealedCompletion"])
        completion["targets"] = ["CabolBlaster.Other.Theorems"]
        receipt["sealedCompletion"] = completion
        receipt["sealedCompletionDigest"] = blaster_provenance.sha256_json(completion)
        verdict = self.classify_product(receipt)
        self.assertEqual("stale", verdict.result)

    # -- UL path: schema + binding classes ----------------------------------------

    def test_ul_legacy_digest_only_classifies_legacy_unsealed(self) -> None:
        receipt = self.repo.legacy_ul_receipt()
        state = self.classify_ul(receipt)
        self.assertEqual("legacy-unsealed", state.classification)
        self.assertFalse(state.eligible)

    def test_ul_legacy_receipt_cannot_support_product_close(self) -> None:
        state = self.classify_ul(self.repo.legacy_ul_receipt())
        self.assertFalse(state.eligible)
        self.assertFalse(
            blaster_status.universal_lift_receipt_sealed_eligible(
                self.repo.fixture_id,
                cabol_path=self.repo.ul_source,
                repo=self.repo.root,
                receipt=state.receipt,
            )
        )

    def test_ul_wrong_schema_rejected(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        for patch in (
            {"schemaVersion": 3},
            {"evidenceFormat": "proof-run-v3"},
            {"evidenceFormat": "universallift-rebuild-v1"},
            {"schemaVersion": "2"},
        ):
            mutated = dict(receipt)
            mutated.update(patch)
            with self.subTest(**patch):
                state = self.classify_ul(mutated)
                self.assertNotEqual("eligible", state.classification)

    def test_ul_missing_required_field_rejected(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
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
                state = self.classify_ul(mutated)
                self.assertFalse(state.eligible)

    def test_ul_command_target_must_be_universal_lift(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        receipt["commandTarget"] = "CabolBlaster.Theorems"
        state = self.classify_ul(receipt)
        self.assertFalse(state.eligible)

    def test_ul_extra_target_completion_stale(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        completion = dict(receipt["completion"])
        completion["targets"] = [blaster_status.UNIVERSAL_LIFT_TARGET, "CabolBlaster.Theorems"]
        receipt["completion"] = completion
        receipt["theoremObject"] = dict(completion["theoremObject"])
        state = self.classify_ul(receipt)
        self.assertFalse(state.eligible)

    def test_ul_cabol_source_mutation_stale(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        state = self.classify_ul(
            receipt,
            mutate=lambda: self.repo.ul_source.write_text(
                "IDENTIFICATION DIVISION.\n", encoding="utf-8"
            ),
        )
        self.assertEqual("stale", state.classification)

    def test_ul_generated_lean_mutation_stale(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        state = self.classify_ul(
            receipt,
            mutate=lambda: self.repo.lean_sources["obligations"].write_text(
                "def tampered := true\n", encoding="utf-8"
            ),
        )
        self.assertEqual("stale", state.classification)

    def test_ul_toolchain_mutation_stale(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        state = self.classify_ul(
            receipt,
            mutate=lambda: self.repo.toolchain.write_text(
                "leanprover/lean4:v4.99.0\n", encoding="utf-8"
            ),
        )
        self.assertEqual("stale", state.classification)

    def test_ul_dependency_tree_mutation_stale(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        state = self.classify_ul(
            receipt,
            mutate=lambda: self.repo.non_prep_dependency.write_text(
                "def mutatedDependency := true\n", encoding="utf-8"
            ),
        )
        self.assertEqual("stale", state.classification)

    def test_ul_runner_identity_mutation_stale(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        state = self.classify_ul(
            receipt,
            mutate=lambda: self.repo.runner_script.write_text(
                "#!/bin/bash\n# mutated\n", encoding="utf-8"
            ),
        )
        self.assertEqual("stale", state.classification)

    def test_ul_completion_record_mutation_stale(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        receipt["completion"] = dict(receipt["completion"], runnerExit=0)
        receipt["completion"]["evidenceEligible"] = True
        receipt["completion"]["phase"] = "not-terminal"
        state = self.classify_ul(receipt)
        self.assertFalse(state.eligible)

    def test_ul_log_mutation_stale(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        state = self.classify_ul(
            receipt,
            mutate=lambda: self.repo.ul_log.write_text("tampered\n", encoding="utf-8"),
        )
        self.assertEqual("stale", state.classification)

    def test_ul_theorem_object_mutation_stale(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        state = self.classify_ul(
            receipt,
            mutate=lambda: self.repo.ul_olean.write_bytes(b"tampered olean\n"),
        )
        self.assertEqual("stale", state.classification)

    def test_ul_mixed_run_stale(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        completion = dict(receipt["completion"])
        completion["provenanceDigest"] = "d" * 64
        receipt["completion"] = completion
        state = self.classify_ul(receipt)
        self.assertFalse(state.eligible)

    def test_ul_copied_receipt_stale(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        receipt["cabolHash"] = blaster_status.sha256_file(self.repo.product_source)
        state = self.classify_ul(receipt)
        self.assertFalse(state.eligible)

    def test_ul_cabol_hash_stamp_source_cross_check_stale(self) -> None:
        """G2 P3-2: the receipt's mutable top-level cabolHash is cross-checked
        against the hash sealed in the stamp (mirror of the product path) —
        a swapped top-level hash demotes on the sealed-stamp disagreement,
        with every sealed file intact. (The synthetic corpus seals the product
        source as the stamp source, so any other hash disagrees.)"""
        receipt = self.repo.fresh_ul_receipt()
        receipt["cabolHash"] = blaster_status.sha256_text(
            "swapped top-level source hash"
        )
        state = self.classify_ul(receipt)
        self.assertEqual("stale", state.classification)
        self.assertIn("sealed stamp source", state.reason or "")

    # -- UL path: deep-pin closure -------------------------------------------------

    def test_ul_deep_pin_module_tamper_stale(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        target = self.repo.deep_pin / "Lift.lean"
        state = self.classify_ul(
            receipt, mutate=lambda: target.write_text("-- mutated\n", encoding="utf-8")
        )
        self.assertEqual("stale", state.classification)

    def test_ul_pin_companion_tamper_stale(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        target = self.repo.deep_pin / "PinSpec.lean"
        state = self.classify_ul(
            receipt,
            mutate=lambda: target.write_text("-- mutated companion\n", encoding="utf-8"),
        )
        self.assertEqual("stale", state.classification)

    def test_ul_missing_required_deep_pin_module_fails_closed(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        state = self.classify_ul(
            receipt,
            mutate=lambda: (self.repo.deep_pin / "LiftKernel.lean").unlink(),
        )
        self.assertEqual("stale", state.classification)
        self.assertIn("LiftKernel", (state.reason or ""))
        # Required-set coverage: a stamp that omits a required module from its
        # sealed closure fails closed even when every sealed file verifies.
        self.repo.restore()
        pruned = dict(self.repo.deep_pin_extension())
        pruned["moduleDigests"] = {
            name: digest
            for name, digest in pruned["moduleDigests"].items()
            if name != "LiftKernel"
        }
        pruned["closureDigest"] = "f" * 64  # placeholder; the required-set
        # coverage check must fire before any closureDigest agreement.
        receipt = self.repo.fresh_ul_receipt(deep_pin=pruned)
        state = self.classify_ul(receipt)
        self.assertEqual("stale", state.classification)
        self.assertIn("required", (state.reason or ""))

    def test_ul_stamp_missing_deep_pin_section_stale(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        # Rewrite the log with a stamp that lacks the deepPin extension: the
        # receipt can then not bind its closure to the sealed module set.
        lines = self.repo.ul_log.read_text(encoding="utf-8").splitlines()
        rewritten = []
        for line in lines:
            if line.startswith(blaster_provenance.STAMP_PREFIX):
                record = json.loads(line[len(blaster_provenance.STAMP_PREFIX) :])
                record.pop("deepPin", None)
                line = blaster_provenance.STAMP_PREFIX + (
                    blaster_provenance.canonical_json(record)
                )
            rewritten.append(line)
        self.repo.ul_log.write_text("\n".join(rewritten) + "\n", encoding="utf-8")
        receipt["logDigest"] = blaster_status.sha256_file(self.repo.ul_log)
        state = self.classify_ul(receipt)
        self.assertFalse(state.eligible)
        self.assertIn("deepPin", (state.reason or ""))

    def test_ul_deep_pin_closure_digest_mismatch_stale(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        receipt["deepPinClosure"] = "e" * 64
        state = self.classify_ul(receipt)
        self.assertFalse(state.eligible)

    def test_ul_wrong_bank_in_stamp_stale(self) -> None:
        receipt = self.repo.fresh_ul_receipt(deep_pin=self.repo.deep_pin_extension(bank="09"))
        state = self.classify_ul(receipt)
        self.assertFalse(state.eligible)

    # -- UL path: eligibility --------------------------------------------------------

    def test_ul_dirty_tree_stale(self) -> None:
        receipt = self.repo.fresh_ul_receipt(
            tool_identity=self.repo.tool_identity(dirty=True)
        )
        state = self.classify_ul(receipt)
        self.assertFalse(state.eligible)

    def test_ul_unknown_revision_stale(self) -> None:
        receipt = self.repo.fresh_ul_receipt(
            tool_identity=self.repo.tool_identity(revision="unknown")
        )
        state = self.classify_ul(receipt)
        self.assertFalse(state.eligible)

    def test_ul_wrong_proof_revision_stale(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        self.repo.write_ledger(proof_revision=OTHER_REVISION)
        state = self.classify_ul(receipt)
        self.assertFalse(state.eligible)

    def test_ul_null_proof_revision_never_eligible(self) -> None:
        receipt = self.repo.fresh_ul_receipt()
        self.repo.write_ledger(proof_revision=None)
        state = self.classify_ul(receipt)
        self.assertFalse(state.eligible)

    # -- shared parsing helpers -------------------------------------------------------

    def test_axiom_listing_parser_and_digest_rule(self) -> None:
        theorem, declarations = blaster_status.parse_axiom_listing(axiom_log_text())
        self.assertEqual(AXIOM_THEOREM_ID, theorem)
        self.assertEqual(sorted(set(AXIOM_DECLARATIONS)), declarations)
        digest = blaster_status.axiom_declaration_set_digest(declarations)
        self.assertEqual(64, len(digest))
        with self.assertRaises(ValueError):
            blaster_status.parse_axiom_listing("no listing here\n")

    def test_live_residual_rows_cannot_close_on_legacy_receipts(self) -> None:
        """Check all seven rows, including those with a new sealed lift."""
        repo = blaster_status.REPO
        self.assertEqual(7, len(blaster_status.RESIDUAL_IDS))
        for fid in sorted(blaster_status.RESIDUAL_IDS):
            with self.subTest(fixture=fid):
                path = repo / "test" / "blaster_evidence" / f"{fid}-universallift.json"
                receipt = json.loads(path.read_text(encoding="utf-8"))
                if "schemaVersion" in receipt:
                    self.assertEqual(2, receipt["schemaVersion"])
                    self.assertEqual("universallift-rebuild-v2", receipt["evidenceFormat"])
                    current = blaster_status.classify_universal_lift_receipt(fid, repo=repo)
                    self.assertIn(current.classification, {"eligible", "stale"}, current.reason)
                    self.assertEqual(current.classification == "eligible", current.eligible)
                    # Even a current lift must lose eligibility without its seal.
                    receipt.pop("schemaVersion")
                legacy = blaster_status.classify_universal_lift_receipt(
                    fid, repo=repo, receipt=receipt
                )
                self.assertEqual("legacy-unsealed", legacy.classification)
                self.assertFalse(legacy.eligible)


class LiftConclusionTrueImpostorTests(unittest.TestCase):
    """Wave 5B 4b: the UL classifier must inspect the theorem conclusion.

    A lift-shaped theorem concluding in `True` (binds a real pin Success
    hyp, mentions it in the body, uses a constructive tactic) must NOT
    classify as a universal lift. The same body with a real Success
    conclusion must.
    """

    IMPOSTOR = (
        "import CabolBlaster.Obligations\n"
        "theorem bank01_universal_lift (hPin : isSuccessful (DeepPinnedCtx)) : True := by\n"
        "  have hUsed := hPin\n"
        "  exact trivial\n"
    )
    GENUINE = (
        "import CabolBlaster.Obligations\n"
        "theorem bank01_universal_lift (hPin : isSuccessful (DeepPinnedCtx)) : isSuccessful ctx := by\n"
        "  exact product_success_congr hPin\n"
    )

    def test_true_impostor_rejected(self):
        self.assertFalse(blaster_status.analyze_lift_source(self.IMPOSTOR))

    def test_genuine_success_conclusion_accepted(self):
        self.assertTrue(blaster_status.analyze_lift_source(self.GENUINE))

    def test_implication_to_true_rejected(self):
        src = self.IMPOSTOR.replace(": True :=", ": isSuccessful ctx -> True :=")
        self.assertFalse(blaster_status.analyze_lift_source(src))

    def test_conclusion_extraction_units(self):
        f = blaster_status._lift_conclusion_is_trivial
        self.assertTrue(f(" (hPin : isSuccessful x) : True"))
        self.assertFalse(f(" (hPin : isSuccessful x) : isSuccessful ctx"))
        self.assertTrue(f(" (hPin : isSuccessful x) : P -> True"))
        self.assertFalse(f(" : Prop"))
        self.assertTrue(f(" (hPin : isSuccessful x)"))


if __name__ == "__main__":
    unittest.main(verbosity=2)
