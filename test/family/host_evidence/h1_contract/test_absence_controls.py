"""Parse-valid typing refusals are separate from positive CMT evidence."""
import copy
import json
from pathlib import Path
import tempfile
import unittest

from source_oracle import HERE
from stage2_controls import compile_probe, observe_source, observe_absence


class AbsenceControls(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-stage2-absence-pairs-")
        cls.addClassCleanup(cls.temporary.cleanup)
        cls.scratch = Path(cls.temporary.name)
        cls.probe = compile_probe(cls.scratch)

    def test_every_registered_absence_has_an_independent_positive(self):
        from stage2_controls import validate_absence_control
        facts = json.loads((HERE / "stage2_absence_decisions.json").read_bytes())
        self.assertEqual(len(facts["controls"]), 10)
        for spec in facts["controls"]:
            with self.subTest(decision=spec["decision_id"]):
                negative = observe_absence(self.probe, HERE / "syntax" / spec["negative"]["file"], self.scratch)
                positive = observe_source(self.probe, HERE / "syntax" / spec["positive"]["file"], self.scratch)
                validate_absence_control(spec, negative, positive)
                self.assertIsNone(negative["typed"])
                self.assertTrue(positive["typed"])
                wrong = copy.deepcopy(spec)
                wrong["diagnostic"] = 'Error: Syntax error\n'
                with self.assertRaisesRegex(ValueError, "PRECISE_ABSENCE_DIAGNOSTIC"):
                    validate_absence_control(wrong, negative, positive)

    def test_wrong_source_use_address_is_not_replaced_by_same_spelling(self):
        from stage2_controls import validate_absence_control
        spec = json.loads((HERE / "stage2_absence_decisions.json").read_bytes())["controls"][0]
        negative = observe_absence(self.probe, HERE / "syntax" / spec["negative"]["file"], self.scratch)
        positive = observe_source(self.probe, HERE / "syntax" / spec["positive"]["file"], self.scratch)
        wrong = copy.deepcopy(spec)
        wrong["negative"]["owner"] = "structure/0/binding/0/rhs/body/argument/1"
        with self.assertRaisesRegex(ValueError, "ABSENCE_SOURCE_ANCHOR"):
            validate_absence_control(wrong, negative, positive)


if __name__ == "__main__":
    unittest.main()
