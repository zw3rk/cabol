#!/usr/bin/env python3
"""Unit tests for find_cited_file in check_karda_corpus_records.py.

The checker resolves every cited original file through find_cited_file;
a cold os.walk per call pushes --check past its 300s budget on the
906M originals cache, so the lookup indexes each tree once. These tests
pin the resolution semantics and the single-walk behavior on synthetic
trees.
"""

import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent))
import check_karda_corpus_records as rec  # noqa: E402


def make_tree(root):
    (root / "unique.ak").write_text("unique")
    (root / "src").mkdir()
    (root / "src" / "dup.ak").write_text("near oracle")
    (root / "lib").mkdir()
    (root / "lib" / "dup.ak").write_text("far from oracle")
    (root / "oracle").mkdir()
    (root / "oracle" / "src").mkdir()
    (root / "oracle" / "src" / "dup.ak").write_text("in oracle dir")
    return root


class FindCitedFileTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.tree = str(make_tree(Path(self.tmp.name)))
        rec._CITED_FILE_INDEX.pop(self.tree, None)

    def tearDown(self):
        self.tmp.cleanup()
        rec._CITED_FILE_INDEX.pop(self.tree, None)

    def test_unique_basename_resolves(self):
        self.assertEqual(rec.find_cited_file(self.tree, "unique.ak"),
                         os.path.join(self.tree, "unique.ak"))

    def test_missing_basename_is_none(self):
        self.assertIsNone(rec.find_cited_file(self.tree, "nope.ak"))

    def test_ambiguous_basename_is_none(self):
        # dup.ak lives in src/, lib/ and oracle/src/: no oracle hint, no win.
        self.assertIsNone(rec.find_cited_file(self.tree, "dup.ak"))

    def test_oracle_dir_wins_tie(self):
        self.assertEqual(
            rec.find_cited_file(self.tree, "dup.ak", "oracle/src/main.ak"),
            os.path.join(self.tree, "oracle", "src", "dup.ak"))

    def test_qualified_cite_resolves_directly(self):
        self.assertEqual(rec.find_cited_file(self.tree, "src/dup.ak"),
                         os.path.join(self.tree, "src", "dup.ak"))
        self.assertIsNone(rec.find_cited_file(self.tree, "src/nope.ak"))

    def test_tree_walked_once(self):
        rec.find_cited_file(self.tree, "unique.ak")
        with mock.patch.object(rec.os, "walk",
                               side_effect=AssertionError("re-walk")) as w:
            self.assertEqual(rec.find_cited_file(self.tree, "unique.ak"),
                             os.path.join(self.tree, "unique.ak"))
            self.assertIsNone(rec.find_cited_file(self.tree, "dup.ak"))
            w.assert_not_called()


if __name__ == "__main__":
    unittest.main()
