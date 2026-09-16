from __future__ import annotations

import importlib.util
import hashlib
import json
import os
import tempfile
from unittest import mock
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
    def complete_stage0_baseline(self, row: dict[str, object]) -> None:
        row.update(
            {
                "old_public_route": "language check",
                "public_invocation": "language check source",
                "purpose": "SPENDING",
                "abi": "Plutus V3 ScriptContext Data -> Unit",
                "behavior": "the checked source accepts its documented positive vector",
                "required_features": [],
                "required_features_basis": "source review found no special feature",
                "baseline_evidence": [
                    {"kind": "source-review", "reference": "census blob"}
                ],
                "baseline_status": "measured",
                "open_dependencies": [],
            }
        )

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

    def test_audit_rejects_an_invented_corpus_role(self) -> None:
        document = ledger.build_document(
            {Path("examples/a.abas"): b"CONTRACT A"}, "base", "census"
        )
        self.complete_stage0_baseline(document["rows"][0])
        document["rows"][0]["corpus_role"] = "generated-artifact"
        self.assertTrue(
            any(
                "corpus role is not one of the accepted roles" in error
                for error in ledger.audit_document(document)
            )
        )

    def test_structured_positive_and_negative_behavior_is_accepted(self) -> None:
        document = ledger.build_document(
            {Path("examples/a.abas"): b"CONTRACT A"}, "base", "census"
        )
        row = document["rows"][0]
        self.complete_stage0_baseline(row)
        row["behavior"] = {
            "positive": "accepts a valid signer",
            "negative": "rejects a missing signer",
            "evidence": ["pinned source assertion"],
        }
        self.assertEqual(ledger.audit_document(document), [])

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
        self.assertTrue(ledger.audit_document(document))
        for row in document["rows"]:
            self.complete_stage0_baseline(row)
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

    def test_explicit_live_consumers_and_map_goldens_are_enrolled(self) -> None:
        files = {
            Path("README.md"): b"project guide",
            Path("USAGE.md"): b"public commands",
            Path("src/backend/compile.ml"): b"let compile = ()",
            Path("src/common/ast_pp.mli"): b"val print : unit",
            Path("scripts/test/family/test_common_findlib_link.sh"): b"#!/bin/sh",
            Path("test/golden/sample.uplc.map.golden"): b"{}",
        }
        document = ledger.build_document(files, "base", "census")
        self.assertEqual(
            {row["id"] for row in document["rows"]},
            {
                "shared:README.md",
                "shared:USAGE.md",
                "shared:src/backend/compile.ml",
                "cabol:src/common/ast_pp.mli",
                "shared:scripts/test/family/test_common_findlib_link.sh",
                "shared:test/golden/sample.uplc.map.golden",
            },
        )

    def test_owned_host_with_source_markers_requires_inventory(self) -> None:
        document = ledger.build_document(
            {
                Path("test/adabasic/test_gen2_datum_records.ml"): (
                    b'let source = "CONTRACT C\\nTARGET PlutusV3\\n'
                    b'VALIDATOR Claim\\n    SPENDING CONTEXT Ctx\\n'
                    b'END VALIDATOR"'
                )
            },
            "base",
            "census",
        )
        self.assertEqual(
            document["rows"][0]["embedded_inventory_status"], "open"
        )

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

    def test_regeneration_opens_newly_detected_owned_embedded_source(self) -> None:
        path = Path("test/adabasic/host.ml")
        data = b'let s = "CONTRACT A\\nTARGET PlutusV3\\nVALIDATOR V"'
        expected = ledger.build_document({path: data}, "base", "census")
        actual = ledger.build_document({path: b"let old = 1"}, "base", "census")
        # Model the same frozen row from an older scanner that called the host
        # not applicable. The source hash is irrelevant to merge_evidence.
        actual["rows"][0]["id"] = expected["rows"][0]["id"]
        actual["rows"][0]["embedded_inventory_status"] = "not-applicable"
        merged = ledger.merge_evidence(expected, actual)
        self.assertEqual(merged["rows"][0]["embedded_inventory_status"], "open")

    def test_regeneration_preserves_partial_embedded_reviews(self) -> None:
        path = Path("docs/family.md")
        data = b"program V;\nplutus v3;\nparams ctx\nbegin\nend."
        expected = ledger.build_document({path: data}, "base", "census")
        actual = ledger.build_document({path: data}, "base", "census")
        actual["rows"][0]["embedded_inventory_reviews"] = {
            "pascard": {
                "status": "reviewed",
                "finding": "one program",
                "program_ids": ["v"],
            }
        }
        actual["rows"][0]["embedded_programs"] = [
            {"language": "pascard", "local_id": "v"}
        ]
        merged = ledger.merge_evidence(expected, actual)
        self.assertEqual(
            merged["rows"][0]["embedded_inventory_reviews"],
            actual["rows"][0]["embedded_inventory_reviews"],
        )
        self.assertEqual(
            merged["rows"][0]["embedded_programs"],
            actual["rows"][0]["embedded_programs"],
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
        self.assertEqual(
            1,
            sum("embedded source programs are not inventoried" in e for e in errors),
        )

        row = document["rows"][0]
        self.complete_stage0_baseline(row)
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

    def test_final_audit_requires_disposition_specific_replacement_evidence(self) -> None:
        document = ledger.build_document(
            {Path("examples/a.abas"): b"CONTRACT A\nTARGET PlutusV3"},
            "base",
            "census",
        )
        row = document["rows"][0]
        row.update(
            {
                "baseline_status": "measured",
                "open_dependencies": [],
                "old_public_route": "adabasic check",
                "public_invocation": "adabasic check examples/a.abas",
                "purpose": "SPENDING",
                "abi": "Plutus V3 ScriptContext Data -> Unit",
                "behavior": "the public checker accepts the documented validator",
                "required_features": ["CONTRACT"],
                "required_features_basis": "source declaration inventory",
                "baseline_evidence": [{"kind": "command", "reference": "log"}],
                "review": [{"kind": "astra", "reference": "review"}],
            }
        )
        errors = ledger.audit_document(document, final=True)
        self.assertTrue(any("replacement artifact evidence" in e for e in errors))
        row["replacement_sha256"] = "1" * 64
        row["replacement_evidence"] = [
            {"kind": "artifact", "reference": "result.uplc"}
        ]
        self.assertEqual(ledger.audit_document(document, final=True), [])
        row["disposition"] = "supported-negative"
        row["replacement_sha256"] = None
        row["replacement_evidence"] = [
            {"kind": "diagnostic", "reference": "stderr.log"}
        ]
        errors = ledger.audit_document(document, final=True)
        self.assertTrue(any("diagnostic/no-artifact" in e for e in errors))
        row["replacement_evidence"].append(
            {"kind": "no-artifact", "reference": "publication check"}
        )
        self.assertEqual(ledger.audit_document(document, final=True), [])

    def reconciliation_row(self) -> tuple[dict[str, object], dict[str, object]]:
        document = ledger.build_document(
            {Path("README.md"): b"consumer"}, "base", "census"
        )
        row = document["rows"][0]
        self.complete_stage0_baseline(row)
        row["reconciliation"] = {
            "sink_registry": {"version": "r1", "sha256": "a" * 64},
            "consumers": [
                {
                    "id": "literal-sink",
                    "resolution": {"kind": "assembly", "id": "assembly-1", "program_id": "program-1"},
                    "classifications": ["component", "path"],
                    "outcome": {"status": "positive"},
                    "source_evidence": "pinned-host:1",
                    "compatibility": "PlutusV3",
                }
            ],
            "assemblies": [
                {
                    "id": "assembly-1",
                    "recipe": [{"op": "concat", "components": ["literal", "concat", "replace"], "separator": ""}],
                    "components": [
                        {"id": "literal", "kind": "literal", "data": "YQ==", "sha256": "ca978112ca1bbdcafac231b39a23dc4da786eff8147c4e72b9807785afee48bb", "bytes": 1},
                        {"id": "concat", "kind": "literal", "data": "Yg==", "sha256": "3e23e8160039594a33894f6564e1b1348bbd7a0088d42c4acb73eeaed59c009d", "bytes": 1},
                        {"id": "replace", "kind": "literal", "data": "Yw==", "sha256": "2e7d2c03a9507ae265ecf5b5356885a53393a2029d241394997265a1a25aefc6", "bytes": 1},
                    ],
                    "result_sha256": "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
                    "result_bytes": 3,
                }
            ],
        }
        row["embedded_programs"] = [{
            "local_id": "program-1", "sha256": "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad", "bytes": 3,
            "consumer_ids": ["literal-sink"],
        }]
        occurrences = [{
            "id": row["id"], "path": row["path"],
            "sha256": row["old_sha256"], "bytes": row["old_bytes"],
        }]
        registry_bytes = json.dumps(
            {"version": "r1", "occurrences": occurrences},
            sort_keys=True, separators=(",", ":"),
        ).encode()
        row["reconciliation"]["sink_registry"]["sha256"] = hashlib.sha256(registry_bytes).hexdigest()
        document["reconciliation_manifest"] = [{
            "row_id": row["id"], "occurrences": occurrences,
        }]
        return document, row

    def test_reconciliation_rejects_omitted_sink_registry(self) -> None:
        document, row = self.reconciliation_row()
        del row["reconciliation"]["sink_registry"]
        self.assertTrue(any("sink registry" in e for e in ledger.audit_document(document)))

    def test_reconciliation_authority_reference_is_required(self) -> None:
        document, row = self.reconciliation_row()
        expected = {"occurrence_authority_path": "authority.json",
                    "occurrence_authority_sha256": "a" * 64,
                    "rows": document["rows"]}
        self.assertTrue(any("authority" in e for e in ledger.validate_document(expected, document)))

    def test_reconciliation_rejects_empty_consumers(self) -> None:
        document, row = self.reconciliation_row()
        row["reconciliation"]["consumers"] = []
        self.assertTrue(any("consumers must be a list" in e for e in ledger.audit_document(document)))

    def test_authority_loader_uses_repo_and_checks_canonical_registry(self) -> None:
        occurrence = {
            "occurrence_id": "sink:test:1",
            "row_id": "cardalog:test.ml",
            "host": {"path": "test.ml", "byte_start": 0, "byte_end": 4},
            "sink_id": "syntax.parse",
            "resolved_sink": "Cabol_cardalog.Syntax.parse",
            "wrapper_chain": ["Syntax.parse"],
            "source_argument": {"kind": "expression", "span": {"byte_start": 0, "byte_end": 4}},
            "expression_span": {"byte_start": 0, "byte_end": 4},
            "expected": {"kind": "program", "program_ids": ["p1"]},
        }
        authority = {
            "schema": "cabol.cardalog-consumer-occurrences.v1",
            "census_commit": ledger.OCCURRENCE_CENSUS_COMMIT,
            "source_report_sha256": ledger.OCCURRENCE_SOURCE_REPORT_SHA256,
            "sink_registry": {"sinks": [{
                "sink_id": "syntax.parse",
                "resolved_callee": "Cabol_cardalog.Syntax.parse",
            }]},
            "occurrences": [occurrence],
        }
        authority["registry_sha256"] = ledger._canonical_registry_digest(authority)
        with tempfile.TemporaryDirectory() as root:
            path = Path(root) / "authority.json"
            path.write_text(json.dumps(authority), encoding="utf-8")
            with mock.patch.object(ledger, "OCCURRENCE_AUTHORITY", Path("authority.json")), \
                 mock.patch.object(ledger, "OCCURRENCE_AUTHORITY_SHA256", hashlib.sha256(path.read_bytes()).hexdigest()):
                with mock.patch.dict(os.environ, {}, clear=False):
                    with mock.patch("pathlib.Path.cwd", return_value=Path("/definitely/elsewhere")):
                        loaded, errors = ledger._load_occurrence_authority(Path(root))
            self.assertIsNotNone(loaded)
            self.assertEqual(errors, [])

    def authority_occurrence(self) -> dict[str, object]:
        return {
            "occurrence_id": "sink:test:1",
            "row_id": "cardalog:test.ml",
            "host": {"path": "test.ml", "byte_start": 10, "byte_end": 30},
            "sink_id": "syntax.parse",
            "resolved_sink": "Cabol_cardalog.Syntax.parse",
            "wrapper_chain": ["Syntax.parse"],
            "source_argument": {
                "kind": "expression",
                "span": {"byte_start": 20, "byte_end": 28},
            },
            "expression_span": {"byte_start": 12, "byte_end": 18},
            "expected": {"kind": "program", "program_ids": ["p1"]},
        }

    def test_authority_rejects_row_host_path_mismatch(self) -> None:
        occurrence = self.authority_occurrence()
        occurrence["row_id"] = "cardalog:other.ml"
        errors: list[str] = []
        ledger._validate_authority_occurrence(
            occurrence, errors,
            {"syntax.parse": "Cabol_cardalog.Syntax.parse"},
        )
        self.assertTrue(any("invalid host mapping" in error for error in errors))

    def test_authority_rejects_expression_outside_host(self) -> None:
        occurrence = self.authority_occurrence()
        occurrence["expression_span"] = {"byte_start": 5, "byte_end": 18}
        errors: list[str] = []
        ledger._validate_authority_occurrence(
            occurrence, errors,
            {"syntax.parse": "Cabol_cardalog.Syntax.parse"},
        )
        self.assertTrue(any("outside its host" in error for error in errors))

    def test_authority_rejects_unknown_sink(self) -> None:
        occurrence = self.authority_occurrence()
        occurrence["sink_id"] = "invented.parse"
        errors: list[str] = []
        ledger._validate_authority_occurrence(
            occurrence, errors,
            {"syntax.parse": "Cabol_cardalog.Syntax.parse"},
        )
        self.assertTrue(any("unknown sink" in error for error in errors))

    def test_authority_rejects_program_without_program_ids(self) -> None:
        occurrence = self.authority_occurrence()
        occurrence["expected"] = {"kind": "program"}
        errors: list[str] = []
        ledger._validate_authority_occurrence(
            occurrence, errors,
            {"syntax.parse": "Cabol_cardalog.Syntax.parse"},
        )
        self.assertTrue(any("no program ids" in error for error in errors))

    def test_authority_rejects_incomplete_nonprogram_resolutions(self) -> None:
        expected_errors = {
            "assembly": "no assembly id",
            "external": "no contract or reason",
            "non-source-product": "no product id",
        }
        for kind, message in expected_errors.items():
            with self.subTest(kind=kind):
                occurrence = self.authority_occurrence()
                occurrence["expected"] = {"kind": kind}
                errors: list[str] = []
                ledger._validate_authority_occurrence(
                    occurrence, errors,
                    {"syntax.parse": "Cabol_cardalog.Syntax.parse"},
                )
                self.assertTrue(any(message in error for error in errors))

    def test_validate_document_rejects_occurrence_on_unowned_row(self) -> None:
        expected = ledger.build_document(
            {
                Path("examples/a.clog"): b"a.",
                Path("examples/b.clog"): b"b.",
            },
            "base", "census",
        )
        actual = json.loads(json.dumps(expected))
        first, second = actual["rows"]
        occurrence = self.authority_occurrence()
        occurrence["row_id"] = first["id"]
        occurrence["host"]["path"] = first["path"]
        first["consumer_reconciliation"] = {"occurrence_ids": [occurrence]}
        invented = json.loads(json.dumps(occurrence))
        invented["occurrence_id"] = "sink:invented:1"
        invented["row_id"] = second["id"]
        invented["host"]["path"] = second["path"]
        second["consumer_reconciliation"] = {"occurrence_ids": [invented]}
        with mock.patch.object(
            ledger, "_load_occurrence_authority",
            return_value=({"occurrences": [occurrence]}, []),
        ):
            errors = ledger.validate_document(expected, actual)
        self.assertTrue(any("absent from authority" in error for error in errors))

    def test_reconciliation_rejects_dropped_template_invocation(self) -> None:
        document, row = self.reconciliation_row()
        row["reconciliation"]["assemblies"][0]["recipe"][0]["components"] = ["literal", "replace"]
        self.assertTrue(any("consume components" in e for e in ledger.audit_document(document)))

    def test_reconciliation_rejects_reordered_replacement(self) -> None:
        document, row = self.reconciliation_row()
        row["reconciliation"]["assemblies"][0]["recipe"][0]["components"] = ["literal", "replace", "concat"]
        self.assertTrue(any("declared order" in e for e in ledger.audit_document(document)))

    def test_reconciliation_rejects_label_as_program(self) -> None:
        document, row = self.reconciliation_row()
        row["reconciliation"]["consumers"][0]["resolution"] = {
            "kind": "program", "id": "label-only"
        }
        row["embedded_programs"] = []
        self.assertTrue(any("stale program id" in e for e in ledger.audit_document(document)))

    def test_reconciliation_accepts_literal_concat_replace_and_closed_assembly(self) -> None:
        document, _row = self.reconciliation_row()
        self.assertEqual(ledger.audit_document(document), [])

    def test_reconciliation_accepts_closed_program_consumer_link(self) -> None:
        document, row = self.reconciliation_row()
        row["reconciliation"]["consumers"][0] = {
            "id": "program-sink",
            "resolution": {"kind": "program", "id": "program-1"},
            "classifications": ["API"],
            "outcome": {"status": "positive"},
            "source_evidence": "pinned-host:1",
            "compatibility": "PlutusV3",
            "sha256": "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
            "bytes": 3,
        }
        row["embedded_programs"] = [{
            "local_id": "program-1",
            "consumer_ids": ["program-sink"],
            "sha256": "ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad",
            "bytes": 3,
        }]
        row["reconciliation"]["assemblies"] = []
        self.assertEqual(ledger.audit_document(document), [])

    def test_occurrence_mapping_aliases_are_lists_and_must_agree(self) -> None:
        row = {"reconciliation": {"occurrence_ids": ["one"]},
               "consumer_reconciliation": {"sink_occurrences": ["two"]}}
        errors: list[str] = []
        self.assertEqual(ledger._occurrence_mapping("row", row, errors), ["one"])
        self.assertTrue(any("conflict" in error for error in errors))
        errors.clear()
        row["reconciliation"]["sink_occurrences"] = None
        ledger._occurrence_mapping("row", row, errors)
        self.assertTrue(any("must be a list" in error for error in errors))

    def test_authority_expected_ids_must_exist_in_selected_row(self) -> None:
        occurrence = self.authority_occurrence()
        errors: list[str] = []
        ledger._validate_authority_occurrence(
            occurrence, errors,
            {"syntax.parse": "Cabol_cardalog.Syntax.parse"},
            programs=[], assemblies=[], typed_products=[],
        )
        self.assertTrue(any("unknown program id" in error for error in errors))
        occurrence["expected"] = {"kind": "assembly", "assembly_id": "a1"}
        errors.clear()
        ledger._validate_authority_occurrence(
            occurrence, errors,
            {"syntax.parse": "Cabol_cardalog.Syntax.parse"},
            programs=[], assemblies=[], typed_products=[],
        )
        self.assertTrue(any("unknown assembly id" in error for error in errors))

    def test_typed_products_require_unique_exact_provenance(self) -> None:
        errors: list[str] = []
        products = ledger._typed_product_registry(
            [{"id": "p", "type": "Checked.program", "producer_occurrence_id": "o"},
             {"id": "p", "type": "Other", "producer_occurrence_id": "o2"},
             {"id": "q", "type": "", "producer_occurrence_id": "o", "direct_construction_evidence": "x"}],
            errors, "row: reconciliation",
        )
        self.assertIn("p", products)
        self.assertTrue(any("duplicate" in error for error in errors))
        self.assertTrue(any("exact type" in error for error in errors))
        self.assertTrue(any("one producer" in error for error in errors))

    def test_open_occurrence_is_bounded_in_stage0_and_rejected_finally(self) -> None:
        occurrence = self.authority_occurrence()
        occurrence["expected"] = {"kind": "open-dependency", "dependency_id": "dep-1"}
        structural_errors: list[str] = []
        ledger._validate_authority_occurrence(
            occurrence, structural_errors,
            {"syntax.parse": "Cabol_cardalog.Syntax.parse"},
        )
        self.assertEqual(structural_errors, [])
        errors: list[str] = []
        ledger._validate_authority_occurrence(
            occurrence, errors,
            {"syntax.parse": "Cabol_cardalog.Syntax.parse"},
            open_dependencies=[{"id": "dep-1"}],
        )
        self.assertEqual(errors, [])
        ledger._validate_authority_occurrence(
            occurrence, errors,
            {"syntax.parse": "Cabol_cardalog.Syntax.parse"},
            open_dependencies=[{"id": "dep-1"}], final=True,
        )
        self.assertTrue(any("not complete" in error for error in errors))

    def test_manifest_open_consumer_is_rejected_at_final_closure(self) -> None:
        document, row = self.reconciliation_row()
        row["reconciliation"]["consumers"][0]["resolution"] = {
            "kind": "open", "dependency_id": "dep-1",
        }
        row["reconciliation"]["assemblies"] = []
        row["embedded_programs"] = []
        row["open_dependencies"] = [{
            "id": "dep-1",
            "row_id": row["id"],
            "owner": "cardalog",
            "work_package": "cardalog-stage0",
            "question": "Which caller supplies these exact source bytes?",
            "required_evidence": "Pin the caller and its exact bytes.",
            "evidence_source": "pinned consumer expression",
        }]
        errors = ledger.audit_document(document, final=True)
        self.assertTrue(any("not complete" in error for error in errors))

    def test_authority_open_mapping_is_rejected_at_final_closure(self) -> None:
        document, row = self.reconciliation_row()
        occurrence = self.authority_occurrence()
        occurrence["row_id"] = row["id"]
        occurrence["host"]["path"] = row["path"]
        occurrence["expected"] = {
            "kind": "open-dependency", "dependency_id": "dep-1",
        }
        row["reconciliation"]["occurrence_ids"] = [occurrence]
        row["open_dependencies"] = [{
            "id": "dep-1",
            "row_id": row["id"],
            "owner": "cardalog",
            "work_package": "cardalog-stage0",
            "question": "Which caller supplies these exact source bytes?",
            "required_evidence": "Pin the caller and its exact bytes.",
            "evidence_source": "pinned consumer expression",
        }]
        errors = ledger.audit_document(document, final=True)
        self.assertTrue(any("authority occurrence" in error and "not complete" in error for error in errors))

    def test_measured_row_rejects_unbounded_open_dependency(self) -> None:
        document, row = self.reconciliation_row()
        row["open_dependencies"] = [{"id": "dep-1"}]
        self.assertTrue(
            any("malformed open dependency" in error for error in ledger.audit_document(document))
        )

    def test_null_reconciliation_manifest_never_crashes(self) -> None:
        document, _row = self.reconciliation_row()
        document["reconciliation_manifest"] = None
        self.assertIsInstance(ledger.audit_document(document), list)
        self.assertEqual(
            ledger.audit_document({"rows": None, "reconciliation_manifest": []}),
            ["ledger rows must be a list"],
        )

    def test_present_null_target_registries_do_not_bypass_validation(self) -> None:
        occurrence = self.authority_occurrence()
        errors: list[str] = []
        ledger._validate_authority_occurrence(
            occurrence, errors,
            {"syntax.parse": "Cabol_cardalog.Syntax.parse"},
            programs=None,
        )
        self.assertTrue(any("program registry" in error for error in errors))
        occurrence["expected"] = {
            "kind": "open-dependency", "dependency_id": "dep-1",
        }
        errors.clear()
        ledger._validate_authority_occurrence(
            occurrence, errors,
            {"syntax.parse": "Cabol_cardalog.Syntax.parse"},
            open_dependencies=None,
        )
        self.assertTrue(any("unknown open dependency" in error for error in errors))
        document, row = self.reconciliation_row()
        row["embedded_programs"] = None
        self.assertTrue(
            any("programs must be a list" in error for error in ledger.audit_document(document))
        )

    def test_typed_product_cannot_produce_itself(self) -> None:
        occurrence = self.authority_occurrence()
        occurrence["expected"] = {
            "kind": "non-source-product", "product_id": "product-1",
        }
        products = [{
            "id": "product-1",
            "type": "Checked.program",
            "producer_occurrence_id": occurrence["occurrence_id"],
        }]
        errors: list[str] = []
        ledger._validate_authority_occurrence(
            occurrence, errors,
            {"syntax.parse": "Cabol_cardalog.Syntax.parse"},
            typed_products=products,
        )
        self.assertTrue(any("cannot consume a product it produces" in error for error in errors))

    def test_row_typed_product_must_equal_authority_product(self) -> None:
        expected, _expected_row = self.reconciliation_row()
        actual = json.loads(json.dumps(expected))
        row = actual["rows"][0]
        occurrence = self.authority_occurrence()
        occurrence["row_id"] = row["id"]
        occurrence["host"]["path"] = row["path"]
        occurrence["expected"] = {
            "kind": "non-source-product", "product_id": "product-1",
        }
        authority_product = {
            "id": "product-1",
            "type": "Checked.program",
            "direct_construction_evidence": "pinned-host:1",
        }
        row["reconciliation"]["occurrence_ids"] = [occurrence]
        row["reconciliation"]["typed_products"] = [{
            **authority_product,
            "type": "Other.type",
            "direct_construction_evidence": "different-host:99",
        }]
        authority = {
            "occurrences": [occurrence],
            "typed_products": [authority_product],
        }
        with mock.patch.object(
            ledger, "_load_occurrence_authority", return_value=(authority, []),
        ):
            errors = ledger.validate_document(expected, actual)
        self.assertTrue(any("differs from authority" in error for error in errors))

    def test_typed_product_producer_type_and_graph_are_checked(self) -> None:
        occurrences = [
            {
                "occurrence_id": "o1", "sink_id": "parse-a",
                "expected": {"kind": "non-source-product", "product_id": "b"},
            },
            {
                "occurrence_id": "o2", "sink_id": "parse-b",
                "expected": {"kind": "non-source-product", "product_id": "a"},
            },
        ]
        products = {
            "a": {"id": "a", "type": "Wrong", "producer_occurrence_id": "o1"},
            "b": {"id": "b", "type": "TypeB", "producer_occurrence_id": "o2"},
        }
        authority = {"sink_registry": {"sinks": [
            {"sink_id": "parse-a", "result_type": "TypeA"},
            {"sink_id": "parse-b", "result_type": "TypeB"},
        ]}}
        errors: list[str] = []
        ledger._validate_typed_product_provenance(
            products, occurrences, authority, errors, "authority",
        )
        self.assertTrue(any("result type" in error for error in errors))
        self.assertTrue(any("contains a cycle" in error for error in errors))

    def test_source_manifest_does_not_validate_authority_producer_ids(self) -> None:
        document, row = self.reconciliation_row()
        row["reconciliation"]["typed_products"] = [{
            "id": "product-1",
            "type": "Checked.program",
            "producer_occurrence_id": "sink:producer:1",
        }]
        errors = ledger.audit_document(document)
        self.assertFalse(any("unknown producer occurrence" in error for error in errors))

    def test_malformed_occurrence_values_are_reported_without_crashing(self) -> None:
        occurrence = self.authority_occurrence()
        occurrence["occurrence_id"] = []
        occurrence["expected"]["kind"] = []
        occurrence["source_argument"]["span"] = []
        errors: list[str] = []
        ledger._validate_authority_occurrence(occurrence, errors, {})
        self.assertTrue(errors)
        document = {"rows": [{"id": {}}]}
        self.assertTrue(ledger.audit_document(document))

    def test_consumer_reconciliation_is_audited(self) -> None:
        document, row = self.reconciliation_row()
        row["consumer_reconciliation"] = row.pop("reconciliation")
        self.assertEqual(ledger.audit_document(document), [])


if __name__ == "__main__":
    unittest.main()
