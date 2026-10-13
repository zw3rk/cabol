#!/usr/bin/env python3
"""Unit tests for lode/language-family/residual-closure-2026-10-05/apply-dispositions.py.

Synthetic ledger and lane files in a temp directory; the script runs as a
subprocess with --ledger/--lanes-dir. Run:
  python3 scripts/test/family/test_apply_dispositions.py
"""
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = (Path(__file__).resolve().parents[3] /
          "lode/language-family/residual-closure-2026-10-05/apply-dispositions.py")
DATE = "2026-10-13"


def row(unit, lang, state, note="old note", rev="r1 (2026-10-07)"):
    ext = {"karda": "karda", "cabol": "cabol", "pascard": "pascard"}[lang]
    return {"artifact": f"ex/{unit}/{unit}.{ext}", "date": "2026-10-07",
            "language": lang, "note": note, "parse_exit": 1,
            "parse_state": "x", "revision": rev, "state": state, "unit_id": unit}


def entry(r, disp="recorded-gap", note="new", prov="prov"):
    return {"unit_id": r["unit_id"], "artifact": r["artifact"],
            "disposition": disp, "note": note, "provenance": prov}


class Base(unittest.TestCase):
    def setUp(self):
        self.td = tempfile.TemporaryDirectory()
        self.dir = Path(self.td.name)
        (self.dir / "lanes").mkdir()
        self.rows = [row("CU-001", "karda", "recorded-gap"),
                     row("CU-002", "karda", "recorded-gap"),
                     row("CU-003", "karda", "recorded-gap"),
                     row("CU-004", "cabol", "accepted"),
                     row("CU-005", "pascard", "accepted")]
        self.write_ledger(self.rows)

    def tearDown(self):
        self.td.cleanup()

    @property
    def ledger(self):
        return self.dir / "coverage.jsonl"

    def write_ledger(self, rows):
        self.ledger.write_text("".join(json.dumps(r) + "\n" for r in rows))

    def lane(self, slug, entries):
        p = self.dir / "lanes" / f"{slug}-dispositions.json"
        p.write_text(json.dumps(entries))
        return str(p)

    def run_script(self, *args):
        return subprocess.run(
            [sys.executable, str(SCRIPT), "--ledger", str(self.ledger),
             "--lanes-dir", str(self.dir / "lanes"), "--date", DATE, *args],
            capture_output=True, text=True)

    def read(self):
        return [json.loads(l) for l in self.ledger.read_text().splitlines()]


class OldStyle(Base):
    def test_old_invocation_unchanged(self):
        f = self.lane("RX", [entry(self.rows[0], note="n1", prov="p1")])
        before = self.ledger.read_text().splitlines()
        r = self.run_script(f, "--wave", "RX")
        self.assertEqual(r.returncode, 0, r.stderr)
        after = self.ledger.read_text().splitlines()
        self.assertEqual(after[1:], before[1:])  # other rows byte-identical
        got = json.loads(after[0])
        self.assertEqual(got["note"], "RX (2026-10-13): recorded-gap — n1 | provenance: p1")
        self.assertEqual(got["revision"], "r1 (2026-10-07) rx (2026-10-13)")
        self.assertEqual(got["date"], DATE)
        self.assertEqual(got["state"], "recorded-gap")

    def test_old_refuses_accepted_row(self):
        f = self.lane("RX", [entry(self.rows[3], disp="accepted")])
        before = self.ledger.read_text()
        r = self.run_script(f)
        self.assertEqual(r.returncode, 2)
        self.assertEqual(self.ledger.read_text(), before)

    def test_old_refuses_duplicate_across_files(self):
        a = self.lane("RA", [entry(self.rows[0])])
        b = self.lane("RB", [entry(self.rows[0])])
        self.assertEqual(self.run_script(a, b).returncode, 2)

    def test_old_refuses_bare_and_nonterminal_and_mismatch(self):
        for bad in ({"note": "an honest residual"}, {"disposition": "open"},
                    {"unit_id": "CU-999"}):
            f = self.lane("RX", [{**entry(self.rows[0]), **bad}])
            self.assertEqual(self.run_script(f).returncode, 2, bad)


class NewOptions(Base):
    def test_skip_list_and_state_conflict(self):
        f = self.lane("RM", [entry(self.rows[0]),
                             entry(self.rows[3], disp="accepted"),   # plain skip
                             entry(self.rows[4], disp="recorded-gap")])  # conflict
        r = self.run_script(f, "--only-recorded-gap", "--wave", "W")
        self.assertEqual(r.returncode, 0, r.stderr)
        out = r.stdout
        self.assertIn("skipped (ledger row not recorded-gap): 2", out)
        self.assertIn("skip-count RM state=accepted lang=cabol: 1", out)
        self.assertIn("skip-count RM state=accepted lang=pascard: 1", out)
        self.assertIn("STATE CONFLICTS (entry disposition != ledger state; never applied): 1", out)
        self.assertIn("conflict RM CU-005 pascard: entry 'recorded-gap', ledger 'accepted'", out)
        self.assertNotIn("conflict RM CU-004", out)
        rows = self.read()
        self.assertEqual(rows[3], self.rows[3])  # accepted rows untouched
        self.assertEqual(rows[4], self.rows[4])
        self.assertTrue(rows[0]["note"].startswith("W (2026-10-13): recorded-gap — "))

    def test_without_flag_accepted_entry_still_aborts(self):
        f = self.lane("RM", [entry(self.rows[3], disp="accepted")])
        self.assertEqual(self.run_script(f, "--combine").returncode, 2)

    def test_combined_note_of_three_lanes_and_unchanged_rows(self):
        a = self.lane("RA", [entry(self.rows[0], note="na", prov="pa")])
        b = self.lane("RB", [entry(self.rows[0], note="nb", prov="pb"),
                             entry(self.rows[1], note="only-b", prov="pb2")])
        c = self.lane("RC", [entry(self.rows[0], note="nc", prov="pc")])
        before = self.ledger.read_text().splitlines()
        r = self.run_script(a, b, c, "--only-recorded-gap", "--combine", "--wave", "CEN")
        self.assertEqual(r.returncode, 0, r.stderr)
        after = self.ledger.read_text().splitlines()
        # rows CU-003..CU-005 byte-identical
        self.assertEqual(after[2:], before[2:])
        got = json.loads(after[0])
        self.assertEqual(
            got["note"],
            "CEN (2026-10-13): recorded-gap — [RA] na | provenance: pa || "
            "[RB] nb | provenance: pb || [RC] nc | provenance: pc")
        self.assertEqual(got["revision"], "r1 (2026-10-07) cen (2026-10-13)")  # one stamp
        single = json.loads(after[1])
        self.assertEqual(single["note"],
                         "CEN (2026-10-13): recorded-gap — [RB] only-b | provenance: pb2")

    def test_lane_order_follows_command_line(self):
        a = self.lane("RA", [entry(self.rows[0], note="na")])
        b = self.lane("RB", [entry(self.rows[0], note="nb")])
        self.assertEqual(self.run_script(b, a, "--combine", "--wave", "W").returncode, 0)
        note = self.read()[0]["note"]
        self.assertLess(note.index("[RB]"), note.index("[RA]"))

    def test_combine_disagreement_is_error(self):
        a = self.lane("RA", [entry(self.rows[0], disp="recorded-gap")])
        b = self.lane("RB", [entry(self.rows[0], disp="accepted")])
        before = self.ledger.read_text()
        r = self.run_script(a, b, "--only-recorded-gap", "--combine")
        self.assertEqual(r.returncode, 2)
        self.assertIn("disagree", r.stderr)
        self.assertEqual(self.ledger.read_text(), before)

    def test_same_row_twice_without_combine_is_error(self):
        a = self.lane("RA", [entry(self.rows[0])])
        b = self.lane("RB", [entry(self.rows[0])])
        self.assertEqual(self.run_script(a, b, "--only-recorded-gap").returncode, 2)

    def test_same_lane_twice_even_with_combine_is_error(self):
        a = self.lane("RA", [entry(self.rows[0]), entry(self.rows[0])])
        self.assertEqual(self.run_script(a, "--combine").returncode, 2)

    def test_dry_run_writes_nothing_and_prints_plan(self):
        a = self.lane("RA", [entry(self.rows[0], note="na", prov="pa")])
        b = self.lane("RB", [entry(self.rows[0], note="nb", prov="pb")])
        before = self.ledger.read_bytes()
        r = self.run_script(a, b, "--only-recorded-gap", "--combine", "--dry-run",
                            "--wave", "CEN")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(self.ledger.read_bytes(), before)
        self.assertEqual([p.name for p in self.dir.iterdir() if p.name.startswith("tmp")], [])
        self.assertIn("DRY RUN: 1 rows would change", r.stdout)
        self.assertIn("--- CU-001 karda lanes=RA+RB", r.stdout)
        self.assertIn("OLD: old note", r.stdout)
        self.assertIn("NEW: CEN (2026-10-13): recorded-gap — [RA] na", r.stdout)

    def test_dry_run_still_validates(self):
        f = self.lane("RA", [{**entry(self.rows[0]), "note": "honest residual"}])
        self.assertEqual(self.run_script(f, "--dry-run").returncode, 2)

    def test_second_identical_apply(self):
        a = self.lane("RA", [entry(self.rows[0], note="na")])
        b = self.lane("RB", [entry(self.rows[0], note="nb")])
        args = (a, b, "--only-recorded-gap", "--combine", "--wave", "CEN")
        self.assertEqual(self.run_script(*args).returncode, 0)
        first = self.ledger.read_bytes()
        self.assertEqual(self.run_script(*args).returncode, 0)
        # stamp logic: the same revision stamp is not stacked, so the ledger
        # is byte-identical after the second apply (old style would append it)
        self.assertEqual(self.ledger.read_bytes(), first)

    def test_second_identical_apply_old_style_only_appends_stamp(self):
        f = self.lane("RX", [entry(self.rows[0])])
        self.run_script(f, "--wave", "RX")
        first = self.read()
        self.run_script(f, "--wave", "RX")
        second = self.read()
        self.assertEqual(second[0]["revision"], first[0]["revision"] + " rx (2026-10-13)")
        second[0]["revision"] = first[0]["revision"]
        self.assertEqual(second, first)

    def test_combined_agreeing_accepted_flips_state(self):
        rows = [row("CU-010", "karda", "recorded-gap", note="honest residual")]
        self.write_ledger(rows)
        a = self.lane("RA", [entry(rows[0], disp="accepted", note="na")])
        b = self.lane("RB", [entry(rows[0], disp="accepted", note="nb")])
        self.assertEqual(self.run_script(a, b, "--only-recorded-gap", "--combine").returncode, 0)
        got = self.read()[0]
        self.assertEqual((got["state"], got["parse_state"], got["parse_exit"]),
                         ("accepted", "parsed-clean", 0))


class KeepOld(Base):
    def test_prior_part_first_and_verbatim(self):
        a = self.lane("RA", [entry(self.rows[0], note="na", prov="pa")])
        b = self.lane("RB", [entry(self.rows[0], note="nb", prov="pb"),
                             entry(self.rows[1], note="n2", prov="p2")])
        r = self.run_script(a, b, "--only-recorded-gap", "--combine", "--wave", "CEN",
                            "--keep-old", "CU-001:karda")
        self.assertEqual(r.returncode, 0, r.stderr)
        rows = self.read()
        self.assertEqual(
            rows[0]["note"],
            "CEN (2026-10-13): recorded-gap — [prior] old note || "
            "[RA] na | provenance: pa || [RB] nb | provenance: pb")
        self.assertEqual(rows[0]["revision"], "r1 (2026-10-07) cen (2026-10-13)")
        # row not named keeps the plain format
        self.assertNotIn("[prior]", rows[1]["note"])

    def test_typo_is_error_and_writes_nothing(self):
        a = self.lane("RA", [entry(self.rows[0])])
        before = self.ledger.read_bytes()
        for spec in ("CU-0O1:karda", "CU-001:cabol", "CU-003:karda", "CU-004:cabol", "nocolon"):
            r = self.run_script(a, "--combine", "--keep-old", spec)
            self.assertEqual(r.returncode, 2, spec)
            self.assertIn("--keep-old", r.stderr)
        self.assertEqual(self.ledger.read_bytes(), before)

    def test_requires_combine(self):
        a = self.lane("RA", [entry(self.rows[0])])
        self.assertEqual(self.run_script(a, "--keep-old", "CU-001:karda").returncode, 2)

    def test_second_apply_idempotent_no_nesting(self):
        a = self.lane("RA", [entry(self.rows[0], note="na")])
        b = self.lane("RB", [entry(self.rows[0], note="nb")])
        args = (a, b, "--only-recorded-gap", "--combine", "--wave", "CEN",
                "--keep-old", "CU-001:karda")
        self.assertEqual(self.run_script(*args).returncode, 0)
        first = self.ledger.read_bytes()
        self.assertEqual(self.run_script(*args).returncode, 0)
        self.assertEqual(self.ledger.read_bytes(), first)
        self.assertEqual(self.read()[0]["note"].count("[prior]"), 1)

    def test_dry_run_with_keep_old_writes_nothing(self):
        a = self.lane("RA", [entry(self.rows[0])])
        before = self.ledger.read_bytes()
        r = self.run_script(a, "--combine", "--dry-run", "--keep-old", "CU-001:karda")
        self.assertEqual(r.returncode, 0, r.stderr)
        self.assertEqual(self.ledger.read_bytes(), before)
        self.assertIn("[prior] old note", r.stdout)


if __name__ == "__main__":
    unittest.main()
