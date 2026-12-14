#!/usr/bin/env python3
"""Tests for report_wave4e.py's --comparison-out all-compiler table.

Uses the saved wave4e JSON files read-only; tampered copies keep their
original basenames in a temp directory.

Run: timeout 120 python3 -m unittest discover -s scripts/test -p 'test_report_wave4e.py' -v
     (or) timeout 120 python3 scripts/test/test_report_wave4e.py
"""

import json
import shutil
import sys
import tempfile
import unittest
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.path.insert(0, str(HERE))

import report_wave4e as report  # noqa: E402

WAVE4E = report.COMPARISON_DIR
TOTALS = {"auction": 30, "vesting": 9, "escrow": 13, "minting": 10}
ALL_COMPILERS = set(report.LANGS) | set(report.EXTERNAL_LANGS)


def parse_rows(text):
    rows = []
    for line in text.splitlines():
        if not line.startswith("| ") or "Contract" in line or line.startswith("|---"):
            continue
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) != 9:
            continue
        contract, rank, level, compiler, matched, flat, cpu, mem, fee = cells
        rows.append({
            "contract": contract, "rank": int(rank), "level": level,
            "compiler": compiler, "matched": matched,
            "flat": int(flat.replace(",", "")), "cpu": int(cpu.replace(",", "")),
            "mem": int(mem.replace(",", "")), "fee": int(fee.replace(",", "")),
        })
    return rows


class ComparisonTest(unittest.TestCase):
    def assert_complete_and_ranked(self, text, unchecked=False):
        per_contract = 22 if unchecked else 17
        expected_compilers = ALL_COMPILERS | (
            {f"{lang} (--unchecked)" for lang in report.LANGS} if unchecked else set())
        overview = text.split("## Fee scores in lovelace")[1].split("## Rankings by contract")[0]
        lines = [line for line in overview.splitlines() if line.startswith("| ")]
        workloads = [name.strip().lower() for name in lines[0].split("|")[2:-1]]
        self.assertCountEqual(workloads, TOTALS)
        scores = {}
        for line in lines[1:]:
            compiler, *cells = [c.strip() for c in line.strip("|").split("|")]
            scores[compiler.lower()] = dict(zip(workloads, cells, strict=True))
        self.assertEqual(len(lines), 18 if unchecked else 13)
        self.assertEqual(set(scores), {c.lower() for c in expected_compilers})
        rows = parse_rows(text)
        self.assertEqual(len(rows), 68 + (20 if unchecked else 0))
        for contract, total in TOTALS.items():
            mine = [r for r in rows if r["contract"] == contract]
            self.assertEqual(len(mine), per_contract, contract)
            self.assertEqual({r["compiler"] for r in mine}, ALL_COMPILERS, contract)
            self.assertEqual(len(ALL_COMPILERS), 12)
            levels = {}
            for r in mine:
                levels[r["level"]] = levels.get(r["level"], 0) + 1
                self.assertEqual(r["matched"], f"{total}/{total}", r)
                self.assertGreater(r["flat"], 0)
                self.assertGreater(r["cpu"], 0)
                self.assertGreater(r["mem"], 0)
                self.assertGreater(r["fee"], 0)
            expected_levels = {"O1": 5, "O3": 5, "external": 7}
            if unchecked:
                expected_levels["O3-unchecked"] = 5
            self.assertEqual(levels, expected_levels, contract)
            self.assertEqual([r["rank"] for r in mine], list(range(1, per_contract + 1)), contract)
            overview_rows = [r for r in mine if r["level"] != "O1"]
            low = min(r["fee"] for r in overview_rows)
            for r in overview_rows:
                fee = f"{r['fee']:,}"
                expected = f"**{fee}**" if r["fee"] == low else fee
                key = r["compiler"] + (" (--unchecked)" if r["level"] == "O3-unchecked" else "")
                self.assertEqual(scores[key][contract], expected)
            fees = [r["fee"] for r in mine]
            self.assertEqual(fees, sorted(fees), contract)
        return rows

    def old_argv(self, tmp, **overrides):
        paths = {
            "before-o1": WAVE4E / "before-o1.json",
            "before-o3": WAVE4E / "before-o3.json",
            "after-o1": WAVE4E / "after-o1.json",
            "after-o3": WAVE4E / "after-o3.json",
            "reference": WAVE4E / "external.json",
        }
        paths.update(overrides)
        argv = []
        for name, path in paths.items():
            argv += [f"--{name}", str(path)]
        argv += ["--out", str(tmp / "REPORT.md")]
        return argv

    def tampered_copy(self, tmp, filename, mutate):
        dest = tmp / filename
        data = json.loads((WAVE4E / filename).read_text(encoding="utf-8"))
        mutate(data)
        dest.write_text(json.dumps(data), encoding="utf-8")
        return dest

    def assert_rejected(self, argv, cmp_out):
        self.assertEqual(report.main(argv), 2)
        self.assertFalse(Path(cmp_out).exists())

    def test_standalone_comparison_out(self):
        with tempfile.TemporaryDirectory() as td:
            out = Path(td) / "comparison.md"
            self.assertEqual(report.main(["--comparison-out", str(out)]), 0)
            has_unchecked = (WAVE4E / "after-o3-unchecked.json").is_file()
            self.assert_complete_and_ranked(
                out.read_text(encoding="utf-8"), unchecked=has_unchecked)

    def test_unchecked_track_shown_when_passed(self):
        unchecked_path = WAVE4E / "after-o3-unchecked.json"
        if not unchecked_path.is_file():
            self.skipTest("after-o3-unchecked.json not saved")
        with tempfile.TemporaryDirectory() as td:
            tmp = Path(td)
            cmp_out = tmp / "comparison.md"
            argv = self.old_argv(tmp) + [
                "--after-o3-unchecked", str(unchecked_path),
                "--comparison-out", str(cmp_out)]
            self.assertEqual(report.main(argv), 0)
            self.assert_complete_and_ranked(
                cmp_out.read_text(encoding="utf-8"), unchecked=True)
            report_text = (tmp / "REPORT.md").read_text(encoding="utf-8")
            self.assertIn("## O3 checked vs O3 --unchecked", report_text)

    def test_unchecked_without_flag_rejected(self):
        unchecked_path = WAVE4E / "after-o3-unchecked.json"
        if not unchecked_path.is_file():
            self.skipTest("after-o3-unchecked.json not saved")
        with tempfile.TemporaryDirectory() as td:
            tmp = Path(td)
            bad = self.tampered_copy(
                tmp, "after-o3-unchecked.json",
                lambda d: d["env"].pop("check_mode", None))
            cmp_out = tmp / "comparison.md"
            argv = self.old_argv(tmp) + [
                "--after-o3-unchecked", str(bad),
                "--comparison-out", str(cmp_out)]
            self.assert_rejected(argv, cmp_out)

    def test_old_invocation_intact_and_combined(self):
        with tempfile.TemporaryDirectory() as td:
            tmp = Path(td)
            cmp_out = tmp / "comparison.md"
            argv = self.old_argv(tmp) + ["--comparison-out", str(cmp_out)]
            self.assertEqual(report.main(argv), 0)
            old_text = (tmp / "REPORT.md").read_text(encoding="utf-8")
            self.assertIn("# Wave 4e Cardano IR benchmark report", old_text)
            self.assertIn("## O1 before and after", old_text)
            self.assert_complete_and_ranked(cmp_out.read_text(encoding="utf-8"))

    def test_swapped_level_rejected(self):
        with tempfile.TemporaryDirectory() as td:
            tmp = Path(td)
            shutil.copyfile(WAVE4E / "after-o3.json", tmp / "after-o1.json")
            cmp_out = tmp / "comparison.md"
            argv = self.old_argv(tmp, **{"after-o1": tmp / "after-o1.json"})
            argv += ["--comparison-out", str(cmp_out)]
            self.assert_rejected(argv, cmp_out)

    def test_evaluator_mismatch_rejected(self):
        with tempfile.TemporaryDirectory() as td:
            tmp = Path(td)
            bad = self.tampered_copy(
                tmp, "external.json",
                lambda d: d["env"].__setitem__("pluc_sha256", "0" * 64))
            cmp_out = tmp / "comparison.md"
            argv = self.old_argv(tmp, reference=bad) + ["--comparison-out", str(cmp_out)]
            self.assert_rejected(argv, cmp_out)

    def test_verdict_mismatch_rejected(self):
        def flip(data):
            first = data["cells"][0]["results"][0]
            first["verdict"] = "reject" if first["verdict"] == "accept" else "accept"
        with tempfile.TemporaryDirectory() as td:
            tmp = Path(td)
            bad = self.tampered_copy(tmp, "after-o1.json", flip)
            cmp_out = tmp / "comparison.md"
            argv = self.old_argv(tmp, **{"after-o1": bad}) + ["--comparison-out", str(cmp_out)]
            self.assert_rejected(argv, cmp_out)

    def test_missing_external_cell_rejected(self):
        def drop(data):
            data["cells"] = [c for c in data["cells"]
                              if not (c.get("workload") == "minting" and c.get("lang") == "scalus")]
        with tempfile.TemporaryDirectory() as td:
            tmp = Path(td)
            bad = self.tampered_copy(tmp, "external.json", drop)
            cmp_out = tmp / "comparison.md"
            argv = self.old_argv(tmp, reference=bad) + ["--comparison-out", str(cmp_out)]
            self.assert_rejected(argv, cmp_out)

    def test_renamed_lang_rejected(self):
        def rename(data):
            for cell in data["cells"]:
                if cell.get("lang") == "pebble":
                    cell["lang"] = "moist"
        with tempfile.TemporaryDirectory() as td:
            tmp = Path(td)
            bad = self.tampered_copy(tmp, "external.json", rename)
            cmp_out = tmp / "comparison.md"
            argv = self.old_argv(tmp, reference=bad) + ["--comparison-out", str(cmp_out)]
            self.assert_rejected(argv, cmp_out)


if __name__ == "__main__":
    unittest.main()
