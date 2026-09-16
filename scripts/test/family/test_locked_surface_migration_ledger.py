from __future__ import annotations

import importlib.util
import hashlib
import json
import ast
import copy
import contextlib
import io
import re
import subprocess
import os
import sys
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
                    b'SPENDING VALIDATOR Claim\\nEND VALIDATOR"'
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

    def test_regeneration_rejects_legacy_embedded_inventory_status(self) -> None:
        path = Path("test/adabasic/host.ml")
        data = b'let s = "CONTRACT A\\nTARGET PlutusV3\\nVALIDATOR V"'
        expected = ledger.build_document({path: data}, "base", "census")
        actual = ledger.build_document({path: b"let old = 1"}, "base", "census")
        # Model the same frozen row from an older scanner that called the host
        # not applicable. The source hash is irrelevant to merge_evidence.
        actual["rows"][0]["id"] = expected["rows"][0]["id"]
        actual["rows"][0]["embedded_inventory_status"] = "not-applicable"
        with self.assertRaisesRegex(ValueError, "invalid embedded_inventory_status"):
            ledger.merge_evidence(expected, actual)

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
            catalog_path = Path(root) / ledger.OCCURRENCE_CATALOG
            catalog_path.parent.mkdir(parents=True, exist_ok=True)
            catalog = {"schema": "cabol.family.occurrence-authorities/v1", "entries": [{
                "authority_id": "cardalog", "schema": authority["schema"],
                "path": "authority.json", "sha256": hashlib.sha256(path.read_bytes()).hexdigest(),
                "census_commit": ledger.OCCURRENCE_CENSUS_COMMIT, "languages": ["cardalog"],
                "required_reconciliation_schema": "cabol.family.reconciliation/v1",
                "source_report_sha256": ledger.OCCURRENCE_SOURCE_REPORT_SHA256,
                "review_reference": "test-review",
            }]}
            catalog_path.write_text(json.dumps(catalog), encoding="utf-8")
            with mock.patch.object(ledger, "OCCURRENCE_AUTHORITY", Path("authority.json")), \
                 mock.patch.object(ledger, "OCCURRENCE_AUTHORITY_SHA256", hashlib.sha256(path.read_bytes()).hexdigest()), \
                 mock.patch.object(ledger, "OCCURRENCE_CATALOG_SHA256", hashlib.sha256(catalog_path.read_bytes()).hexdigest()):
                with mock.patch.dict(os.environ, {}, clear=False):
                    with mock.patch("pathlib.Path.cwd", return_value=Path("/definitely/elsewhere")):
                        loaded, errors = ledger._load_occurrence_authority(Path(root))
            self.assertIsNotNone(loaded)
            self.assertEqual(errors, [])

            original = path.read_bytes()
            for member in ("schema", "registry_sha256"):
                raw = b"{" + json.dumps(member).encode() + b':"invalid",' + original[1:]
                self.assertEqual(json.loads(raw), authority)
                path.write_bytes(raw)
                digest = hashlib.sha256(raw).hexdigest()
                catalog["entries"][0]["sha256"] = digest
                catalog_path.write_text(json.dumps(catalog), encoding="utf-8")
                with self.subTest(duplicate_member=member), \
                     mock.patch.object(ledger, "OCCURRENCE_AUTHORITY", Path("authority.json")), \
                     mock.patch.object(ledger, "OCCURRENCE_AUTHORITY_SHA256", digest), \
                     mock.patch.object(ledger, "OCCURRENCE_CATALOG_SHA256", hashlib.sha256(catalog_path.read_bytes()).hexdigest()):
                    loaded, errors = ledger._load_occurrence_authority(Path(root))
                    self.assertIsNone(loaded)
                    self.assertIsInstance(errors, list)
                    self.assertTrue(all(isinstance(error, str) for error in errors))
                    self.assertIn(f"duplicate JSON object member {member!r}", "\n".join(errors))

    def test_metadata_consumers_do_not_coerce_guarded_identifiers(self) -> None:
        sites = {"locked_surface_occurrence_schema.py": {"validate_catalog"}, "check_locked_surface_migration_ledger.py": {"_load_catalog_authority", "_catalog_v2_requirements"}}
        coercions = []
        for filename, functions in sites.items():
            tree = ast.parse(Path(ledger.__file__).with_name(filename).read_text())
            for function in tree.body:
                if not isinstance(function, ast.FunctionDef) or function.name not in functions:
                    continue
                for node in ast.walk(function):
                    if isinstance(node, ast.Call) and isinstance(node.func, ast.Name) and node.func.id == "str" and any(isinstance(arg, ast.Name) and arg.id == "authority_id" for arg in node.args):
                        coercions.append((filename, function.name, node.lineno))
        self.assertEqual(coercions, [])

    def test_catalog_authority_lookup_rejects_non_string_keys(self) -> None:
        catalog = {"schema": ledger.occurrence_schema.CATALOG_SCHEMA, "entries": [{
            "authority_id": "fixture", "schema": ledger.occurrence_schema.AUTHORITY_SCHEMA,
            "path": "authority.json", "sha256": "a" * 64, "census_commit": "fixture",
            "languages": ["cabol"], "required_reconciliation_schema": ledger.occurrence_schema.RECONCILIATION_SCHEMA,
            "source_report_sha256": "f" * 64, "review_reference": "fixture",
        }]}
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            path = root / "catalog.json"
            path.write_bytes(ledger.occurrence_schema.canonical(catalog))
            with mock.patch.object(ledger, "OCCURRENCE_CATALOG", Path("catalog.json")), \
                 mock.patch.object(ledger, "OCCURRENCE_CATALOG_SHA256", hashlib.sha256(path.read_bytes()).hexdigest()):
                self.assertEqual(ledger._load_trusted_authority_catalog(root), (catalog, []))
                for value in (None, True, 1, 1.0, "", [], {}):
                    with self.subTest(lookup=value):
                        loaded, errors = ledger._load_catalog_authority(root, value)
                        self.assertIsNone(loaded)
                        self.assertIsInstance(errors, list)
                        self.assertTrue(all(isinstance(error, str) for error in errors))
                        self.assertIn("trusted catalog authority lookup id must be a non-empty string", errors)
                loaded, errors = ledger._load_catalog_authority(root, "unknown")
                self.assertIsNone(loaded)
                self.assertEqual(errors, ["trusted catalog has no authority unknown"])

    def test_legacy_trusted_loader_errors_block_derivation_and_write(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source_path = root / "test/cardalog/test.ml"
            source_path.parent.mkdir(parents=True)
            source_path.write_bytes(b"x" * 40)
            for command in (["git", "init", "-q", "-b", "master"], ["git", "config", "user.email", "fixture@example.invalid"], ["git", "config", "user.name", "Fixture"], ["git", "add", "."], ["git", "commit", "-qm", "source"]):
                subprocess.run(command, cwd=root, check=True, timeout=30)
            census = subprocess.run(["git", "rev-parse", "HEAD"], cwd=root, check=True, capture_output=True, text=True, timeout=30).stdout.strip()
            occurrence = self.authority_occurrence()
            occurrence.update(row_id="cardalog:test/cardalog/test.ml")
            occurrence["host"]["path"] = "test/cardalog/test.ml"
            authority = {
                "schema": "cabol.cardalog-consumer-occurrences.v1", "census_commit": census,
                "source_report_sha256": ledger.OCCURRENCE_SOURCE_REPORT_SHA256,
                "sink_registry": {"sinks": [{"sink_id": "syntax.parse", "resolved_callee": "Cabol_cardalog.Syntax.parse"}]},
                "occurrences": [occurrence],
            }
            authority["registry_sha256"] = ledger._canonical_registry_digest(authority)
            authority_path, catalog_path, ledger_path = root / "authority.json", root / ledger.OCCURRENCE_CATALOG, root / ledger.LEDGER
            catalog_path.parent.mkdir(parents=True)
            (root / ledger.PREFLIGHT).write_text(json.dumps({"migration_census_commit": census, "controller": {"head": census}}))
            for label, diagnostic in (("valid", None), ("registry", "registry hash drifted or was omitted"), ("source-report", "source report drifted")):
                candidate = copy.deepcopy(authority)
                if label == "registry":
                    candidate["registry_sha256"] = "0" * 64
                elif label == "source-report":
                    candidate["source_report_sha256"] = "0" * 64
                authority_path.write_bytes(ledger.occurrence_schema.canonical(candidate))
                digest = hashlib.sha256(authority_path.read_bytes()).hexdigest()
                catalog_path.write_bytes(ledger.occurrence_schema.canonical({"schema": ledger.occurrence_schema.CATALOG_SCHEMA, "entries": [{
                    "authority_id": "cardalog", "schema": authority["schema"], "path": "authority.json", "sha256": digest,
                    "census_commit": census, "languages": ["cardalog"], "required_reconciliation_schema": "cabol.family.reconciliation/v1",
                    "source_report_sha256": ledger.OCCURRENCE_SOURCE_REPORT_SHA256, "review_reference": "fixture",
                }]}))
                with mock.patch.object(ledger, "OCCURRENCE_AUTHORITY", Path("authority.json")), \
                     mock.patch.object(ledger, "OCCURRENCE_AUTHORITY_SHA256", digest), \
                     mock.patch.object(ledger, "OCCURRENCE_CATALOG_SHA256", hashlib.sha256(catalog_path.read_bytes()).hexdigest()), \
                     mock.patch.object(ledger, "OCCURRENCE_CENSUS_COMMIT", census):
                    if diagnostic is None:
                        expected = ledger.expected_document(root)
                    else:
                        with self.assertRaises(ledger.ExpectedDocumentError) as failure:
                            ledger.expected_document(root)
                        self.assertTrue(all(isinstance(error, str) for error in failure.exception.errors))
                        self.assertIn(diagnostic, "\n".join(failure.exception.errors))
                    for state in ("absent", "existing", "whitespace-sentinel"):
                        if ledger_path.exists():
                            ledger_path.unlink()
                        if state != "absent":
                            ledger_path.write_bytes((b"\n\t" if state == "whitespace-sentinel" else b"") + ledger._encoded(expected))
                        before = ledger_path.read_bytes() if ledger_path.exists() else None
                        inode = ledger_path.stat().st_ino if ledger_path.exists() else None
                        stdout, stderr = io.StringIO(), io.StringIO()
                        with self.subTest(authority=label, output=state), \
                             mock.patch.object(ledger.os, "replace", wraps=ledger.os.replace) as publication, \
                             contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
                            status = ledger.main(["--repo", str(root), "--write"])
                            self.assertIs(type(status), int)
                            if diagnostic is None:
                                self.assertEqual(status, 0, stderr.getvalue())
                                self.assertEqual(publication.call_count, 1)
                            else:
                                self.assertNotEqual(status, 0)
                                self.assertIn(diagnostic, stderr.getvalue())
                                self.assertEqual(publication.call_count, 0)
                                self.assertEqual(ledger_path.read_bytes() if ledger_path.exists() else None, before)
                                self.assertEqual(ledger_path.stat().st_ino if ledger_path.exists() else None, inode)

    def test_v1_catalog_preflight_failures_are_structured_in_real_subprocesses(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            source_path = root / "test/cardalog/test.ml"
            source_path.parent.mkdir(parents=True)
            source_path.write_bytes(b"x" * 40)
            for command in (
                ["git", "init", "-q", "-b", "master"],
                ["git", "config", "user.email", "fixture@example.invalid"],
                ["git", "config", "user.name", "Fixture"],
                ["git", "add", "."], ["git", "commit", "-qm", "source"],
            ):
                subprocess.run(command, cwd=root, check=True, timeout=30)
            census = subprocess.run(
                ["git", "rev-parse", "HEAD"], cwd=root, check=True,
                capture_output=True, text=True, timeout=30,
            ).stdout.strip()
            occurrence = self.authority_occurrence()
            occurrence.update(row_id="cardalog:test/cardalog/test.ml")
            occurrence["host"]["path"] = "test/cardalog/test.ml"
            authority = {
                "schema": "cabol.cardalog-consumer-occurrences.v1",
                "census_commit": census,
                "source_report_sha256": ledger.OCCURRENCE_SOURCE_REPORT_SHA256,
                "sink_registry": {"sinks": [{
                    "sink_id": "syntax.parse",
                    "resolved_callee": "Cabol_cardalog.Syntax.parse",
                }]},
                "occurrences": [occurrence],
            }
            authority["registry_sha256"] = ledger._canonical_registry_digest(authority)
            authority_path = root / "authority.json"
            catalog_path = root / ledger.OCCURRENCE_CATALOG
            ledger_path = root / ledger.LEDGER
            preflight = root / ledger.PREFLIGHT
            catalog_path.parent.mkdir(parents=True, exist_ok=True)
            preflight.parent.mkdir(parents=True, exist_ok=True)

            def write_enrollment(value: dict[str, object]) -> str:
                authority_path.write_bytes(ledger.occurrence_schema.canonical(value))
                digest = hashlib.sha256(authority_path.read_bytes()).hexdigest()
                catalog_path.write_bytes(ledger.occurrence_schema.canonical({
                    "schema": ledger.occurrence_schema.CATALOG_SCHEMA,
                    "entries": [{
                        "authority_id": "cardalog", "schema": value["schema"],
                        "path": "authority.json", "sha256": digest,
                        "census_commit": census, "languages": ["cardalog"],
                        "required_reconciliation_schema": "cabol.family.reconciliation/v1",
                        "source_report_sha256": ledger.OCCURRENCE_SOURCE_REPORT_SHA256,
                        "review_reference": "fixture",
                    }],
                }))
                return digest

            authority_digest = write_enrollment(authority)
            valid_preflight = {"migration_census_commit": census, "controller": {"head": census}}
            preflight.write_text(json.dumps(valid_preflight), encoding="utf-8")
            catalog_digest = hashlib.sha256(catalog_path.read_bytes()).hexdigest()
            with mock.patch.object(ledger, "OCCURRENCE_AUTHORITY", Path("authority.json")), \
                 mock.patch.object(ledger, "OCCURRENCE_AUTHORITY_SHA256", authority_digest), \
                 mock.patch.object(ledger, "OCCURRENCE_CATALOG_SHA256", catalog_digest), \
                 mock.patch.object(ledger, "OCCURRENCE_CENSUS_COMMIT", census):
                expected = ledger.expected_document(root)
            ledger_path.parent.mkdir(parents=True, exist_ok=True)
            encoded = ledger._encoded(expected)

            cli_source = Path(ledger.__file__).read_text(encoding="utf-8")
            cli_source = re.sub(
                r'OCCURRENCE_AUTHORITY = Path\((?:\s*"[^"]+"\s*)+\)',
                'OCCURRENCE_AUTHORITY = Path("authority.json")', cli_source,
            )
            cli_source = re.sub(
                r'OCCURRENCE_AUTHORITY_SHA256 = "[0-9a-f]+"',
                f'OCCURRENCE_AUTHORITY_SHA256 = "{authority_digest}"', cli_source,
            )
            cli_source = re.sub(
                r'OCCURRENCE_CATALOG = Path\(\s*"[^"]+"\s*\)',
                'OCCURRENCE_CATALOG = Path("' + catalog_path.relative_to(root).as_posix() + '")', cli_source,
            )
            cli_source = re.sub(
                r'OCCURRENCE_CATALOG_SHA256 = "[0-9a-f]+"',
                f'OCCURRENCE_CATALOG_SHA256 = "{catalog_digest}"', cli_source,
            )
            cli_source = re.sub(
                r'OCCURRENCE_CENSUS_COMMIT = "[0-9a-f]+"',
                f'OCCURRENCE_CENSUS_COMMIT = "{census}"', cli_source,
            )
            cli_path = root / "checker-cli.py"
            cli_path.write_text(cli_source, encoding="utf-8")
            (root / "locked_surface_occurrence_schema.py").write_text(
                Path(ledger.occurrence_schema.__file__).read_text(encoding="utf-8"), encoding="utf-8"
            )

            def run_case(value: object, *, remove: str | None = None, state: str) -> None:
                candidate = copy.deepcopy(valid_preflight)
                if remove == "root":
                    candidate = value  # type: ignore[assignment]
                elif remove == "controller-missing":
                    candidate.pop("controller")
                elif remove == "controller":
                    candidate["controller"] = value
                elif remove == "head":
                    candidate["controller"].pop("head")
                elif remove == "census":
                    candidate.pop("migration_census_commit")
                elif remove is None:
                    target = candidate["controller"] if field == "head" else candidate
                    target["head" if field == "head" else "migration_census_commit"] = value
                preflight.write_text(json.dumps(candidate), encoding="utf-8")
                if state == "existing":
                    ledger_path.write_bytes(encoded)
                else:
                    ledger_path.unlink(missing_ok=True)
                before = ledger_path.read_bytes() if ledger_path.exists() else None
                inode = ledger_path.stat().st_ino if ledger_path.exists() else None
                for flag in ("--stage0-audit", "--audit", "--write"):
                    completed = subprocess.run(
                        [sys.executable, os.fspath(cli_path), "--repo", os.fspath(root), flag],
                        cwd=root, capture_output=True, text=True, timeout=15,
                    )
                    self.assertEqual(completed.returncode, 1, (field, value, remove, state, flag, completed.stderr))
                    self.assertNotIn("Traceback", completed.stderr)
                    self.assertNotIn("EXCEPTION", completed.stderr)
                self.assertEqual(ledger_path.read_bytes() if ledger_path.exists() else None, before)
                self.assertEqual(ledger_path.stat().st_ino if ledger_path.exists() else None, inode)

            def run_alias_case(alias_value: object) -> None:
                candidate = json.loads(encoded)
                row = candidate["rows"][0]
                row["reconciliation"] = {"occurrence_ids": []}
                row["consumer_reconciliation"] = copy.deepcopy(alias_value)
                alias_encoded = ledger._encoded(candidate)
                preflight.write_text(json.dumps(valid_preflight), encoding="utf-8")

                def snapshot() -> tuple[bytes, str, int, int]:
                    value = ledger_path.read_bytes()
                    stat = ledger_path.stat()
                    return value, hashlib.sha256(value).hexdigest(), stat.st_ino, stat.st_mtime_ns

                for flag in ("--stage0-audit", "--audit", "--write"):
                    ledger_path.write_bytes(alias_encoded)
                    before = snapshot()
                    completed = subprocess.run(
                        [sys.executable, os.fspath(cli_path), "--repo", os.fspath(root), flag],
                        cwd=root, capture_output=True, text=True, timeout=15,
                    )
                    self.assertEqual(completed.returncode, 1, (alias_value, flag, completed.stderr))
                    self.assertIn(
                        f'{row["id"]}: unsupported field consumer_reconciliation; use reconciliation',
                        completed.stderr,
                    )
                    self.assertNotIn("Traceback", completed.stderr)
                    self.assertNotIn("EXCEPTION", completed.stderr)
                    self.assertEqual(snapshot(), before)

            for alias_value in (
                {"occurrence_ids": []},
                None,
                [],
                {},
                {"unexpected": True},
            ):
                with self.subTest(alias_value=alias_value):
                    run_alias_case(alias_value)

            for state in ("existing", "absent"):
                with self.subTest(control=state):
                    preflight.write_text(json.dumps(valid_preflight), encoding="utf-8")
                    if state == "existing":
                        ledger_path.write_bytes(encoded)
                    else:
                        ledger_path.unlink(missing_ok=True)
                    completed = subprocess.run(
                        [sys.executable, os.fspath(cli_path), "--repo", os.fspath(root), "--write"],
                        cwd=root, capture_output=True, text=True, timeout=15,
                    )
                    self.assertEqual(completed.returncode, 0, completed.stderr)
                    self.assertTrue(ledger_path.exists())

            for state in ("existing", "absent"):
                for field, values in (
                    ("head", [None, True, 1, "", [], {}]),
                    ("migration_census_commit", [None, True, 1, "", [], {}]),
                ):
                    for value in values:
                        with self.subTest(field=field, value=value, state=state):
                            run_case(value, state=state)
                for root_value in (None, True, 1, "", [], {}):
                    with self.subTest(root=root_value, state=state):
                        run_case(root_value, remove="root", state=state)
                for controller_value in (None, True, 1, "", [], {}):
                    with self.subTest(controller=controller_value, state=state):
                        run_case(controller_value, remove="controller", state=state)
                for remove in ("controller-missing", "head", "census"):
                    with self.subTest(remove=remove, state=state):
                        run_case(None, remove=remove, state=state)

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
        first["reconciliation"] = {"occurrence_ids": [occurrence]}
        invented = json.loads(json.dumps(occurrence))
        invented["occurrence_id"] = "sink:invented:1"
        invented["row_id"] = second["id"]
        invented["host"]["path"] = second["path"]
        second["reconciliation"] = {"occurrence_ids": [invented]}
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

    def test_final_audit_rejects_unused_open_dependency(self) -> None:
        document, row = self.reconciliation_row()
        row["open_dependencies"] = [{
            "id": "unused", "row_id": row["id"], "owner": "controller",
            "work_package": "stage0", "question": "recover evidence",
            "required_evidence": "receipt", "evidence_source": "fixture",
        }]
        self.assertTrue(any("unresolved open dependencies" in error for error in ledger.audit_document(document, final=True)))

    def test_occurrence_mapping_aliases_are_lists_and_must_agree(self) -> None:
        row = {"reconciliation": {"occurrence_ids": ["one"]},
               "consumer_reconciliation": {"sink_occurrences": ["two"]}}
        errors: list[str] = []
        self.assertEqual(ledger._occurrence_mapping("row", row, errors), ["one"])
        self.assertIn("row: unsupported field consumer_reconciliation; use reconciliation", errors)
        errors.clear()
        row.pop("consumer_reconciliation")
        row["reconciliation"]["sink_occurrences"] = ["two"]
        ledger._occurrence_mapping("row", row, errors)
        self.assertTrue(any("occurrence mappings conflict" in error for error in errors))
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

    def test_row_inventory_is_canonical_before_validation_or_merge(self) -> None:
        expected = ledger.build_document(
            {Path("examples/a.abas"): b"CONTRACT A"}, "base", "census"
        )
        valid = copy.deepcopy(expected)
        self.assertEqual(ledger.occurrence_schema.validate_row_inventory(valid["rows"])[0], [])
        self.assertEqual(ledger.merge_evidence(expected, valid), expected)

        cases: list[object] = [None, True, 1, "bad", {}, [None], [{}]]
        for value in cases:
            with self.subTest(rows=value):
                actual = {"rows": value}
                self.assertTrue(ledger.validate_document(expected, actual))
                with self.assertRaises(ValueError):
                    ledger.merge_evidence(expected, actual)
        for identifier in (None, True, 1, [], {}, ""):
            with self.subTest(identifier=identifier):
                actual = copy.deepcopy(expected)
                actual["rows"][0]["id"] = identifier
                self.assertTrue(ledger.validate_document(expected, actual))
                with self.assertRaises(ValueError):
                    ledger.merge_evidence(expected, actual)

        first = copy.deepcopy(expected["rows"][0])
        second = copy.deepcopy(first)
        second["review"] = [{"kind": "review", "reference": "second"}]
        for rows in ([first, copy.deepcopy(first)], [second, first]):
            with self.subTest(rows=rows):
                actual = {"rows": rows}
                self.assertTrue(ledger.validate_document(expected, actual))
                with self.assertRaises(ValueError):
                    ledger.merge_evidence(expected, actual)

    def test_preflight_metadata_requires_typed_nonempty_strings(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            preflight = root / ledger.PREFLIGHT
            preflight.parent.mkdir(parents=True)
            valid = {"migration_census_commit": "census", "controller": {"head": "head"}}
            preflight.write_text(json.dumps(valid), encoding="utf-8")
            self.assertEqual(ledger._reviewed_base(root), "head")
            self.assertEqual(ledger._census_commit(root), "census")
            for field, values in (
                ("head", [None, True, 1, [], {}, ""]),
                ("migration_census_commit", [None, True, 1, [], {}, ""]),
            ):
                for value in values:
                    with self.subTest(field=field, value=value):
                        candidate = copy.deepcopy(valid)
                        if field == "head":
                            candidate["controller"]["head"] = value
                        else:
                            candidate[field] = value
                        preflight.write_text(json.dumps(candidate), encoding="utf-8")
                        if field == "head":
                            with self.assertRaises(ValueError):
                                ledger._reviewed_base(root)
                        else:
                            with self.assertRaises(ValueError):
                                ledger._census_commit(root)

    def test_competing_reconciliation_fields_never_select_a_winner(self) -> None:
        value = {"schema": ledger.occurrence_schema.RECONCILIATION_SCHEMA, "authority_id": "fixture", "occurrence_ids": ["one"]}
        self.assertEqual(ledger._v2_reconciliations({"reconciliation": value}), [value])
        self.assertEqual(ledger._v2_reconciliations({"reconciliations": [value]}), [value])
        for singular, plural in ((value, [value]), (None, [value]), ({}, [value]), (value, None), (value, []), (value, {})):
            row = {"reconciliation": singular, "reconciliations": plural}
            with self.subTest(singular=singular, plural=plural):
                self.assertEqual(ledger._v2_reconciliations(row), [])
                errors = []
                self.assertIsNone(ledger._occurrence_mapping("row", row, errors))
                self.assertIn("reconciliation and reconciliations are mutually exclusive", "\n".join(errors))

    def test_reconciliation_consumers_share_exclusive_selection(self) -> None:
        paths = {
            "check_locked_surface_migration_ledger.py": {
                "_occurrence_mapping": "check_reconciliation_fields",
                "_audit_reconciliation": "check_reconciliation_fields",
                "_audit_reconciliation_manifest": "check_reconciliation_fields",
                "_v2_reconciliations": "reconciliation_records",
                "audit_document": "reconciliation_records",
                "validate_document": "reconciliation_records",
                "main": "check_reconciliation_fields",
            },
            "locked_surface_occurrence_schema.py": {
                "audit_reconciliation": "check_reconciliation_fields",
                "audit_document": "reconciliation_records",
                "reconciliation_records": "check_reconciliation_fields",
            },
        }
        for filename, required in paths.items():
            tree = ast.parse(Path(ledger.__file__).with_name(filename).read_text())
            functions = {node.name: node for node in tree.body if isinstance(node, ast.FunctionDef)}
            for caller, helper in required.items():
                with self.subTest(file=filename, caller=caller):
                    self.assertIn(caller, functions)
                    calls = [node for node in ast.walk(functions[caller]) if isinstance(node, ast.Call)]
                    self.assertTrue(any((isinstance(node.func, ast.Name) and node.func.id == helper) or (isinstance(node.func, ast.Attribute) and node.func.attr == helper) for node in calls))
            scoped = ("_audit_reconciliation", "_audit_catalog_mappings", "validate_document") if filename.startswith("check_") else ("audit_document",)
            for caller in scoped:
                with self.subTest(file=filename, scoped_caller=caller):
                    self.assertTrue(any(isinstance(node, ast.Call) and ((isinstance(node.func, ast.Attribute) and node.func.attr == "reconciliation_row") or (isinstance(node.func, ast.Name) and node.func.id == "reconciliation_row")) for node in ast.walk(functions[caller])))
            for node in ast.walk(tree):
                if isinstance(node, ast.Call) and isinstance(node.func, ast.Attribute) and node.func.attr == "get" and node.args and isinstance(node.args[0], ast.Constant):
                    self.assertNotEqual(node.args[0].value, "reconciliations", (filename, node.lineno))

    def test_external_json_reads_cannot_restore_last_member_wins(self) -> None:
        bad = []
        for name in ("locked_surface_occurrence_schema.py", "check_locked_surface_migration_ledger.py", "migrate_locked_surface_reconciliation.py"):
            tree = ast.parse(Path(ledger.__file__).with_name(name).read_text())
            for node in ast.walk(tree):
                if not isinstance(node, ast.Call) or not isinstance(node.func, ast.Attribute) or not isinstance(node.func.value, ast.Name) or node.func.value.id != "json" or node.func.attr not in {"load", "loads"}:
                    continue
                internal_copy = bool(node.args) and isinstance(node.args[0], ast.Call) and isinstance(node.args[0].func, ast.Attribute) and isinstance(node.args[0].func.value, ast.Name) and node.args[0].func.value.id == "json" and node.args[0].func.attr == "dumps"
                duplicate_guard = any(keyword.arg == "object_pairs_hook" for keyword in node.keywords)
                if not internal_copy and not duplicate_guard:
                    bad.append((name, node.lineno))
        self.assertEqual(bad, [])

    def test_catalog_rejects_nested_and_escaped_duplicate_members(self) -> None:
        entry = {"authority_id": "fixture", "schema": ledger.occurrence_schema.AUTHORITY_SCHEMA, "path": "authority.json", "sha256": "a" * 64, "census_commit": "fixture", "languages": ["cabol"], "required_reconciliation_schema": ledger.occurrence_schema.RECONCILIATION_SCHEMA, "source_report_sha256": "f" * 64, "review_reference": "fixture"}
        catalog = {"schema": ledger.occurrence_schema.CATALOG_SCHEMA, "entries": [entry, {**entry, "authority_id": "other"}]}
        raw = ledger.occurrence_schema.canonical(catalog)
        nested = ledger.occurrence_schema.canonical(entry).rstrip(b"\n")
        variants = (("canonical", raw, None), ("escaped", b'{"entr\\u0069es":[],' + raw[1:], "entries"), ("nested", raw.replace(nested, b'{"authority_id":"invalid",' + nested[1:], 1), "authority_id"))
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "catalog.json"
            for label, data, member in variants:
                self.assertEqual(json.loads(data), catalog)
                if member is not None:
                    self.assertNotEqual(data, raw)
                path.write_bytes(data)
                with self.subTest(catalog=label):
                    loaded, errors = ledger.occurrence_schema.load_catalog(path, pinned_sha256=hashlib.sha256(data).hexdigest())
                    self.assertIsInstance(errors, list)
                    self.assertTrue(all(isinstance(error, str) for error in errors))
                    if member is None:
                        self.assertEqual((loaded, errors), (catalog, []))
                    else:
                        self.assertIsNone(loaded)
                        self.assertIn(f"duplicate JSON object member {member!r}", "\n".join(errors))

    def test_consumer_reconciliation_is_rejected_by_presence(self) -> None:
        for form in ("canonical", "alternate-only", "equal", "conflicting", "null", "list", "object"):
            document, row = self.reconciliation_row()
            if form != "canonical":
                row["consumer_reconciliation"] = copy.deepcopy(row["reconciliation"]) if form in {"alternate-only", "equal"} else {
                    "conflicting": {"different": True}, "null": None, "list": [], "object": {},
                }[form]
                if form == "alternate-only":
                    row.pop("reconciliation")
            with self.subTest(form=form):
                errors = ledger.audit_document(document)
                self.assertIsInstance(errors, list)
                self.assertTrue(all(isinstance(error, str) for error in errors))
                if form == "canonical":
                    self.assertEqual(errors, [])
                else:
                    self.assertIn(f"{row['id']}: unsupported field consumer_reconciliation; use reconciliation", errors)
                    row["corpus_role"] = "invented"
                    errors = ledger.audit_document(document)
                    self.assertIn(f"{row['id']}: unsupported field consumer_reconciliation; use reconciliation", errors)
                    self.assertTrue(any("corpus role is not one of the accepted roles" in error for error in errors))

    def test_v2_selector_never_reads_consumer_reconciliation(self) -> None:
        canonical = {"schema": ledger.occurrence_schema.RECONCILIATION_SCHEMA, "authority_id": "canonical"}
        alternate = {**canonical, "authority_id": "alternate"}
        for value in (alternate, None, [], {}, 1, True):
            for row, wanted in (
                ({"reconciliation": canonical}, [canonical]),
                ({"consumer_reconciliation": value}, []),
                ({"reconciliation": canonical, "consumer_reconciliation": value}, [canonical]),
                ({"reconciliation": None, "consumer_reconciliation": value}, []),
                ({"reconciliations": [canonical], "consumer_reconciliation": value}, [canonical]),
            ):
                with self.subTest(row=row):
                    self.assertEqual(ledger._v2_reconciliations(row), wanted)
        for form in ("alternate-only", "equal", "conflicting", "null", "list", "object"):
            row = {"reconciliation": {"occurrence_ids": ["canonical"]}}
            row["consumer_reconciliation"] = copy.deepcopy(row["reconciliation"]) if form in {"alternate-only", "equal"} else {
                "conflicting": {"occurrence_ids": ["alternate"]}, "null": None, "list": [], "object": {},
            }[form]
            if form == "alternate-only":
                row.pop("reconciliation")
            errors = []
            with self.subTest(mapping=form):
                self.assertEqual(ledger._occurrence_mapping("row", row, errors), None if form == "alternate-only" else ["canonical"])
                self.assertIn("row: unsupported field consumer_reconciliation; use reconciliation", errors)

    def test_checker_has_no_row_alias_consumers(self) -> None:
        tree = ast.parse(Path(ledger.__file__).read_text())
        parents = {child: node for node in ast.walk(tree) for child in ast.iter_child_nodes(node)}
        bad = []
        for node in ast.walk(tree):
            if isinstance(node, ast.Constant) and node.value == "consumer_reconciliation":
                parent = parents[node]
                presence_check = isinstance(parent, ast.Compare) and parent.left is node and len(parent.ops) == 1 and isinstance(parent.ops[0], ast.In)
                if not presence_check:
                    bad.append(node.lineno)
        self.assertEqual(bad, [])

    def test_v2_audit_preserves_the_original_row_fields(self) -> None:
        reconciliation = {"schema": ledger.occurrence_schema.RECONCILIATION_SCHEMA, "authority_id": "fixture"}
        authority = {"schema": ledger.occurrence_schema.AUTHORITY_SCHEMA, "authority_id": "fixture"}
        original = {"id": "row", "reconciliation": reconciliation, "consumer_reconciliation": None, "retained-marker": "original"}
        errors = []
        with mock.patch.object(ledger, "_load_catalog_authority", return_value=(authority, [])), \
             mock.patch.object(ledger, "_catalog_v2_requirements", return_value=({"fixture": authority}, [])), \
             mock.patch.object(ledger.occurrence_schema, "audit_reconciliation", return_value=[]) as audit:
            ledger._audit_reconciliation("row", reconciliation, [], errors, row_context=original)
        self.assertEqual(audit.call_args.args[0], original)


if __name__ == "__main__":
    unittest.main()
