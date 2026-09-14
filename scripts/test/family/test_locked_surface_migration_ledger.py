from __future__ import annotations

import importlib.util
from pathlib import Path
import unittest


SCRIPT = Path(__file__).with_name("check_locked_surface_migration_ledger.py")
SPEC = importlib.util.spec_from_file_location(
    "check_locked_surface_migration_ledger", SCRIPT
)
if SPEC is None or SPEC.loader is None:
    raise RuntimeError(f"cannot load {SCRIPT}")
ledger = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(ledger)


class LockedSurfaceMigrationLedgerTest(unittest.TestCase):
    def test_source_extensions_select_exact_language(self) -> None:
        cases = {
            "examples/x.cabol": ["cabol"],
            "copybooks/x.cpy": ["cabol"],
            "examples/x.pascard": ["pascard"],
            "examples/x.abas": ["adabasic"],
            "examples/x.clog": ["cardalog"],
            "examples/x.karda": ["karda"],
        }
        for raw_path, expected in cases.items():
            candidate = ledger.classify_candidate(Path(raw_path), b"source")
            self.assertIsNotNone(candidate)
            self.assertEqual(candidate.languages, expected)
            self.assertEqual(candidate.kind, "source")

    def test_embedded_sources_are_language_specific_consumers(self) -> None:
        text = b'''let pas = "program V;\\nplutus v3;\\nparams ctx"\nlet log = ":- module(v,[claim/1])."'''
        candidate = ledger.classify_candidate(Path("test/example.ml"), text)
        self.assertIsNotNone(candidate)
        self.assertEqual(candidate.kind, "consumer")
        self.assertEqual(candidate.languages, ["cardalog", "pascard"])

    def test_legacy_and_corpus_roles_do_not_depend_on_source_text(self) -> None:
        candidate = ledger.classify_candidate(
            Path("examples/karda/legacy/old.karda"), b"TABLE T"
        )
        self.assertIsNotNone(candidate)
        self.assertEqual(candidate.disposition, "legacy-migration-input")
        self.assertEqual(candidate.corpus_role, "deprecated-or-duplicate")

        family = ledger.classify_candidate(
            Path("examples/family/contracts/FC01-vesting/karda/claim.karda"),
            b"claimLogic:{[tx;datum] 1b}",
        )
        self.assertIsNotNone(family)
        self.assertEqual(family.corpus_role, "canonical-family")
        self.assertEqual(family.disposition, "supported-positive")

        malformed = ledger.classify_candidate(
            Path("test/karda/array_showcase_malformed.karda"), b"bad source"
        )
        self.assertIsNotNone(malformed)
        self.assertEqual(malformed.disposition, "supported-negative")

    def test_historical_review_packages_and_generator_are_excluded(self) -> None:
        self.assertIsNone(
            ledger.classify_candidate(
                Path("lode/critical-review/old/review.md"), b"program V; plutus v3"
            )
        )

    def test_generated_artifacts_and_shared_family_evidence_are_owned(self) -> None:
        artifact = ledger.classify_candidate(
            Path("test/golden/vesting.uplc"), b"(program 1.1.0 ... )"
        )
        self.assertIsNotNone(artifact)
        self.assertEqual(artifact.languages, ["cabol"])
        self.assertEqual(artifact.kind, "artifact")

        vector = ledger.classify_candidate(
            Path("test/kernel/fixtures/ox-d04-live-chain/a.cborhex"), b"d87980"
        )
        self.assertIsNotNone(vector)
        self.assertEqual(
            vector.languages,
            ["adabasic", "cabol", "cardalog", "karda", "pascard"],
        )

        evidence = ledger.classify_candidate(
            Path("test/family/frozen_semantic_cases.json"), b"{}"
        )
        self.assertIsNotNone(evidence)
        self.assertEqual(len(evidence.languages), 5)
        self.assertIsNone(
            ledger.classify_candidate(
                Path("scripts/test/family/check_locked_surface_migration_ledger.py"),
                b".cabol",
            )
        )

    def test_rows_are_sorted_unique_and_audit_accepts_owned_dispositions(self) -> None:
        files = {
            Path("examples/z.karda"): b"purpose:`spending;",
            Path("examples/a.abas"): b"CONTRACT A\nTARGET PlutusV3",
        }
        document = ledger.build_document(files, "abc123")
        ids = [row["id"] for row in document["rows"]]
        self.assertEqual(ids, sorted(ids))
        self.assertEqual(len(ids), len(set(ids)))
        self.assertEqual(ledger.audit_document(document), [])


if __name__ == "__main__":
    unittest.main()
