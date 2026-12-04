#!/usr/bin/env python3
"""A proposed document snapshot is not an accepted evidence projection."""
import copy
import hashlib
import json
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import check_family_contract_coverage as law
import qualification_preview as preview


class PreviewTests(unittest.TestCase):
    def setUp(self):
        self.manifest = law.load_manifest()
        legacy = law.loads_strict_json(law.EVIDENCE.read_text(), "PREVIEW")
        # Neutral render fixtures only. They contain no artifact/review roots,
        # outcomes or acceptance rows and are never proposed as live evidence.
        self.observations = {"implementations": [
            {"source_path": row["source_path"],
             "source_root": hashlib.sha256(b"cabol.family.source\x1f" +
                 (law.ROOT / row["source_path"]).read_bytes()).hexdigest(),
             "parser_located": True, "checker_located": True}
            for row in legacy["implementations"]]}
        self.rows = [tuple(row[:3]) + (row[4], "L4", "published")
                     for row in self.manifest["implementation_rows"]]

    def render(self, rows=None):
        return preview.render(self.manifest, self.rows if rows is None else rows,
                              self.observations)

    def test_pure_preview_is_repeatable_without_acceptance_loaders(self):
        protected = [law.MANIFEST, law.EVIDENCE, law.REVIEW, law.OVERLAY,
                     law.R3_AUTHORITY, law.REPORT, *law.DOCS]
        before = {path: path.read_bytes() for path in protected}
        with mock.patch.object(law, "promotion_rows", side_effect=AssertionError("acceptance read")), \
                mock.patch.object(law, "load_evidence", side_effect=AssertionError("evidence read")), \
                mock.patch.object(law, "load_accepted_roots", side_effect=AssertionError("review read")):
            first, second = self.render(), self.render()
        self.assertEqual(first, second)
        self.assertEqual(first["status"], "UNACCEPTED")
        self.assertEqual(len(first["files"]), 22)  # manifest plus 21 documents
        self.assertEqual({path: path.read_bytes() for path in protected}, before)
        manifest_path = str(law.MANIFEST.relative_to(law.ROOT))
        projected = json.loads(first["files"][manifest_path])
        self.assertTrue(all(row[4:6] == ["L4", "published"]
                            for row in projected["implementation_rows"]))
        self.assertTrue(all(row[2:4] == ["L4", "published"]
                            for row in projected["cell_rows"]))
        # Preview changes only derived declaration slots.
        for name, slots in (("implementation_rows", (4, 5)), ("cell_rows", (2, 3))):
            for original, proposed in zip(self.manifest[name], projected[name]):
                for index in slots:
                    proposed[index] = original[index]
        self.assertEqual(projected, self.manifest)
        self.assertEqual(first["r3_sha256"], hashlib.sha256(law.R3_AUTHORITY.read_bytes()).hexdigest())

    def test_exact_route_set_and_source_observations_required(self):
        for rows in ([], self.rows[:-1], self.rows + [self.rows[0]],
                     self.rows[:-1] + [self.rows[0]],
                     [("FC99",) + self.rows[0][1:]] + self.rows[1:]):
            with self.subTest(rows=len(rows)), self.assertRaises(ValueError):
                self.render(rows)
        for mutation in ("duplicate", "source", "path"):
            observations = copy.deepcopy(self.observations)
            if mutation == "duplicate":
                observations["implementations"].append(observations["implementations"][0])
            elif mutation == "source":
                observations["implementations"][0]["source_root"] = "0" * 64
            else:
                observations["implementations"][0]["source_path"] = "../borrowed"
            with self.subTest(mutation=mutation), self.assertRaises(ValueError):
                preview.render(self.manifest, self.rows, observations)

    def test_default_rendering_matches_explicit_render_inputs(self):
        promotion = (self.rows, ["fixture support source remains unselected"])
        with mock.patch.object(law, "promotion_rows", return_value=promotion), \
                mock.patch.object(law, "load_evidence", return_value=self.observations):
            self.assertEqual(law.generated_block(self.manifest),
                             law.generated_block(self.manifest, promotion=promotion))
            self.assertEqual(law.report_text(self.manifest), law.report_text(
                self.manifest, promotion=promotion, observations=self.observations))
            self.assertEqual(law.derived_cell_gates(self.manifest),
                             law.derived_cell_gates(self.manifest, promotion=promotion))

    def test_stale_legacy_summary_is_not_requalified(self):
        # Build the stale input here: a temporary copy of the live evidence in
        # which one recorded source root no longer matches its source.  The
        # live file itself may be (and normally is) fresh.
        live = law.loads_strict_json(law.EVIDENCE.read_text(), "PREVIEW")
        live["implementations"][0]["source_root"] = "0" * 64
        with tempfile.TemporaryDirectory() as directory:
            copy_path = Path(directory) / "cell_evidence.json"
            copy_path.write_text(json.dumps(live))
            legacy = law.loads_strict_json(copy_path.read_text(), "PREVIEW")
        with self.assertRaisesRegex(ValueError, "stale observed source"):
            preview.render(self.manifest, self.rows, legacy)

    def test_cell_minimum_and_gate_are_derived(self):
        rows = list(self.rows)
        index = next(i for i, row in enumerate(rows) if row[:3] == ("FC01", "PasCard", "refund"))
        rows[index] = rows[index][:4] + ("L2", "missing review")
        candidate = self.render(rows)
        manifest = json.loads(candidate["files"][str(law.MANIFEST.relative_to(law.ROOT))])
        cell = next(row for row in manifest["cell_rows"] if row[:2] == ["FC01", "PasCard"])
        self.assertEqual(cell[2:], ["L2", "missing review"])

    def test_exclusive_scratch_output_and_complete_manifest(self):
        candidate = self.render()
        with tempfile.TemporaryDirectory() as parent:
            destination = Path(parent).resolve() / "preview"
            preview.write(candidate, destination)
            summary = law.loads_strict_json((destination / "UNACCEPTED.json").read_text(), "PREVIEW")
            self.assertEqual(summary["status"], "UNACCEPTED")
            self.assertEqual(len(summary["files"]), 22)
            for row in summary["files"]:
                self.assertEqual(hashlib.sha256((destination / row["path"]).read_bytes()).hexdigest(), row["sha256"])
            with self.assertRaises(ValueError):
                preview.write(candidate, destination)
        with self.assertRaises(ValueError):
            preview.write(candidate, law.ROOT / "unaccepted-preview")


if __name__ == "__main__":
    unittest.main()
