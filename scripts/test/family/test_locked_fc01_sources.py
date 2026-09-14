from __future__ import annotations

import importlib.util
import json
from pathlib import Path
import shutil
import tempfile
import unittest


SCRIPT = Path(__file__).with_name("check_locked_fc01_sources.py")
SPEC = importlib.util.spec_from_file_location("check_locked_fc01_sources", SCRIPT)
if SPEC is None or SPEC.loader is None:
    raise RuntimeError(f"cannot load {SCRIPT}")
locked = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(locked)


REPO = Path(__file__).resolve().parents[3]


class LockedFc01SourcesTest(unittest.TestCase):
    def test_authority_contains_all_five_locked_sources(self) -> None:
        sources = locked.extract_sources((REPO / locked.AUTHORITY).read_text())
        self.assertEqual(
            set(sources), {"cabol", "pascard", "adabasic", "cardalog", "karda"}
        )
        self.assertTrue(sources["cabol"].startswith("       IDENTIFICATION DIVISION."))
        self.assertTrue(sources["pascard"].endswith("end."))
        self.assertIn(":- module(family_vesting_claim, [claim/1]).", sources["cardalog"])
        self.assertIn("PlutusV3.exportValidator", sources["karda"])

    def test_generated_tree_detects_drift_and_missing_files(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            authority = root / locked.AUTHORITY
            authority.parent.mkdir(parents=True)
            shutil.copyfile(REPO / locked.AUTHORITY, authority)

            locked.write_generated(root)
            self.assertEqual(locked.check_generated(root), [])

            cabol = root / locked.FIXTURES["cabol"]
            cabol.write_text(cabol.read_text() + "\n")
            errors = locked.check_generated(root)
            self.assertTrue(any("content differs" in error for error in errors))

            locked.write_generated(root)
            (root / locked.FIXTURES["karda"]).unlink()
            errors = locked.check_generated(root)
            self.assertTrue(any("missing fixture" in error for error in errors))

    def test_manifest_hashes_the_authority_and_exact_fixture_bytes(self) -> None:
        sources = locked.extract_sources((REPO / locked.AUTHORITY).read_text())
        manifest = locked.build_manifest(REPO / locked.AUTHORITY, sources)
        self.assertEqual(manifest["schema"], "cabol.locked-fc01-sources.v1")
        self.assertEqual(set(manifest["fixtures"]), set(sources))
        for language, item in manifest["fixtures"].items():
            self.assertEqual(item["path"], locked.FIXTURES[language].as_posix())
            self.assertEqual(len(item["sha256"]), 64)
            self.assertEqual(item["bytes"], len(sources[language].encode()))

        encoded = json.dumps(manifest, sort_keys=True)
        self.assertNotIn(str(REPO), encoded)


if __name__ == "__main__":
    unittest.main()
