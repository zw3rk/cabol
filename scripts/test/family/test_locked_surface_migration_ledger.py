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

        installed_api = ledger.classify_candidate(
            Path("test/pascard/installed_api_baseline/example.mli"),
            b"val compile : string -> unit",
        )
        self.assertIsNotNone(installed_api)
        self.assertEqual(installed_api.languages, ["pascard"])
        self.assertEqual(installed_api.kind, "consumer")

        parser = ledger.classify_candidate(
            Path("src/parser/error_report.ml"), b"let format error = error"
        )
        self.assertIsNotNone(parser)
        self.assertEqual(parser.languages, ["cabol"])

        makefile = ledger.classify_candidate(Path("Makefile"), b"test-frontends:")
        self.assertIsNotNone(makefile)
        self.assertEqual(len(makefile.languages), 5)

        editor = ledger.classify_candidate(
            Path("editors/vscode/language-configuration.json"), b"{}"
        )
        self.assertIsNotNone(editor)
        self.assertEqual(editor.languages, ["cabol"])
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

    def test_shared_consumer_has_one_controller_owned_row(self) -> None:
        document = ledger.build_document(
            {Path("Makefile"): b"test-frontends:"}, "base", "census"
        )
        self.assertEqual(len(document["rows"]), 1)
        row = document["rows"][0]
        self.assertEqual(row["id"], "shared:Makefile")
        self.assertEqual(row["owner"], "controller")
        self.assertEqual(len(row["affected_languages"]), 5)

    def test_regeneration_preserves_measured_evidence(self) -> None:
        expected = ledger.build_document(
            {Path("examples/a.abas"): b"CONTRACT A"}, "base", "census"
        )
        actual = ledger.build_document(
            {Path("examples/a.abas"): b"CONTRACT A"}, "base", "census"
        )
        actual["rows"][0]["baseline_status"] = "measured"
        actual["rows"][0]["public_invocation"] = "adabasic check examples/a.abas"
        merged = ledger.merge_evidence(expected, actual)
        self.assertEqual(merged["rows"][0]["baseline_status"], "measured")
        self.assertEqual(
            merged["rows"][0]["public_invocation"],
            "adabasic check examples/a.abas",
        )

    def test_validation_detects_rewritten_or_removed_baseline_rows(self) -> None:
        expected = ledger.build_document(
            {Path("examples/a.abas"): b"old"}, "base", "census"
        )
        rewritten = ledger.build_document(
            {Path("examples/a.abas"): b"new"}, "base", "census"
        )
        self.assertTrue(
            any("old_sha256" in error for error in ledger.validate_document(expected, rewritten))
        )
        removed = ledger.build_document({}, "base", "census")
        self.assertIn(
            "migration ledger census id set drifted",
            ledger.validate_document(expected, removed),
        )

    def test_stage0_audit_rejects_unidentified_embedded_programs(self) -> None:
        document = ledger.build_document(
            {
                Path("docs/source.md"): (
                    b"program V;\nplutus v3;\nparams ctx\nbegin\nend."
                )
            },
            "base",
            "census",
        )
        errors = ledger.audit_document(document)
        self.assertEqual(len(errors), 1)
        self.assertIn("embedded source programs are not inventoried", errors[0])

        row = document["rows"][0]
        row["embedded_inventory_reviews"] = {
            "pascard": {
                "status": "reviewed",
                "finding": "one program",
                "program_ids": ["program-1"],
            }
        }
        row["embedded_inventory_status"] = "reviewed"
        row["embedded_programs"] = [
            {
                "local_id": "program-1",
                "language": "pascard",
                "sha256": "0" * 64,
                "bytes": 10,
                "host_line_start": 1,
                "host_line_end": 5,
                "completeness": "complete-source",
                "disposition": "supported-positive",
                "required_features": ["program"],
            }
        ]
        self.assertEqual(ledger.audit_document(document), [])

        # An exact inventory can prove that a fragment exercises no language
        # feature.  Keep the empty set distinct from a missing or malformed
        # required_features field.
        row["embedded_programs"][0]["required_features"] = []
        self.assertEqual(ledger.audit_document(document), [])
        del row["embedded_programs"][0]["required_features"]
        self.assertIn(
            f"{row['id']}: malformed embedded program",
            ledger.audit_document(document),
        )


if __name__ == "__main__":
    unittest.main()
