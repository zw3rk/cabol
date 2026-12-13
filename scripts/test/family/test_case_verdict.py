"""PV11 bare Case diagnostics in the family battery readers."""
from pathlib import Path
import subprocess
import sys
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[2] / "cost"))
import battery_lib
import battery_lib_cardalog
import check_karda_corpus_records as karda
import check_adabasic_corpus_records as records
import contexts
import regen_karda_battery_logs as logs


class CaseVerdict(unittest.TestCase):
    def test_case_trap(self):
        trap = "Case out of bounds: Invalid case on builtin constant\n"
        for code, out, err, expected in [
            (6, "", trap, "reject"),
            (3, "", trap, "UNKNOWN"),
            (7, "", trap, "UNKNOWN"),
            (6, "noise", trap, "UNKNOWN"),
            (6, "", trap + "noise", "UNKNOWN"),
            (6, "", "", "UNKNOWN"),
        ]:
            with self.subTest(code=code, stdout=out, stderr=err):
                result = subprocess.CompletedProcess([], code, out, err)
                with patch("subprocess.run", return_value=result):
                    self.assertEqual(logs.pluc_verdict("x", "1")[0],
                                     "reject" if expected == "reject" else "ERROR")
                    self.assertEqual(karda.pluc_reject(err, code, out),
                                     expected == "reject")
                    for v in (battery_lib_cardalog.run("x", contexts.i(1)),
                              battery_lib.run("x", contexts.i(1)),
                              records.pluc_own_verdict("x", "1")):
                        self.assertEqual(v.partition(":")[0], expected)


if __name__ == "__main__":
    unittest.main()
