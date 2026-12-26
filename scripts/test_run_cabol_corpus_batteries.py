#!/usr/bin/env python3
"""Fast unit tests for run_cabol_corpus_batteries.resume_filter (R2).

Pins: completion tracked per (unit, level, battery) triple, and a
slice-scoped (--resume with --unit/--levels) rewrite preserves rows
outside the slice verbatim instead of deleting unrelated failures.

Run: python3 scripts/test_run_cabol_corpus_batteries.py
"""

import importlib.util
import json
import os
import sys
import unittest

HERE = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location(
    "run_cabol_corpus_batteries",
    os.path.join(HERE, "run_cabol_corpus_batteries.py"))
mod = importlib.util.module_from_spec(spec)
sys.modules["run_cabol_corpus_batteries"] = mod
spec.loader.exec_module(mod)


def row(uid, level, battery, match):
    return json.dumps({"unit_id": uid, "level": level,
                       "battery": battery, "match": match})


class ResumeFilterTest(unittest.TestCase):
    def test_completion_is_per_battery_triple(self):
        lines = [row("U1", "default", "b1", True),
                 row("U1", "default", "b2", False)]
        kept, done = mod.resume_filter(lines, ["U1"], ["default"])
        self.assertEqual(kept, [lines[0]])
        self.assertEqual(done, {("U1", "default", "b1")})

    def test_slice_scope_preserves_unrelated_failed_rows(self):
        lines = [row("U1", "default", "b1", True),
                 row("U1", "default", "b2", False),
                 row("U2", "default", "b1", False),
                 row("U1", "O2", "b9", False)]
        kept, done = mod.resume_filter(lines, ["U1"], ["default"])
        # In-slice failure (U1/default/b2) dropped for re-run;
        # out-of-slice failures (U2, O2) preserved verbatim.
        self.assertEqual(kept, [lines[0], lines[2], lines[3]])
        self.assertEqual(done, {("U1", "default", "b1")})

    def test_full_scope_drops_all_failed_rows(self):
        lines = [row("U1", "default", "b1", False),
                 row("U2", "O1", "b1", False),
                 row("U2", "O1", "b2", True)]
        kept, done = mod.resume_filter(lines, ["U1", "U2"],
                                       ["default", "O1"])
        self.assertEqual(kept, [lines[2]])
        self.assertEqual(done, {("U2", "O1", "b2")})

    def test_malformed_and_blank_lines_dropped(self):
        lines = ["", "not json", row("U1", "default", "b1", True)]
        kept, done = mod.resume_filter(lines, ["U1"], ["default"])
        self.assertEqual(kept, [lines[2]])
        self.assertEqual(done, {("U1", "default", "b1")})


if __name__ == "__main__":
    unittest.main()
