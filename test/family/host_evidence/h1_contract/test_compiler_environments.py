"""Generated/copied compiler entries cannot become source declarations."""
import copy
import json
from pathlib import Path
import tempfile
import unittest

from source_oracle import HERE, ROOT
from stage2_controls import compile_probe, observe_source


class CompilerEnvironments(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-stage2-compiler-environments-")
        cls.addClassCleanup(cls.temporary.cleanup)
        cls.scratch = Path(cls.temporary.name)
        cls.probe = compile_probe(cls.scratch)

    def prepared(self, key):
        facts = json.loads((HERE / "stage2_compiler_environments.json").read_bytes())[key]
        return facts, observe_source(self.probe, ROOT / facts["source"], self.scratch)

    def test_reviewed_source_copy_and_generated_origins_are_explicit(self):
        from compiler_environments import validate_compiler_environments
        for key in ("existential", "patterns"):
            facts, observed = self.prepared(key)
            result = validate_compiler_environments(facts, observed)
            kinds = [entry["kind"] for rows in result.values() for entry in rows]
            self.assertIn("CompilerCopy" if key == "existential" else "CompilerGenerated", kinds)

    def test_dropped_copy_reordered_entries_and_changed_origins_are_rejected(self):
        from compiler_environments import validate_compiler_environments
        facts, observed = self.prepared("existential")
        for attack in ("dropped_copy", "reordered", "changed_origin"):
            changed = copy.deepcopy(observed)
            for use in changed["typed"]:
                if use["constructor"] == "Ttyp_constr" and use["token"] == [282,283,False]:
                    if attack == "dropped_copy": use["environment"].pop(7)
                    elif attack == "reordered": use["environment"][1:3] = list(reversed(use["environment"][1:3]))
                    else: use["environment"][-1]["source"] = "unrelated.ml"
            with self.subTest(attack=attack), self.assertRaisesRegex(ValueError, "COMPILER_ENVIRONMENT_ORIGIN"):
                validate_compiler_environments(facts, changed)

    def test_unpack_temporary_value_is_not_the_source_module_binding(self):
        from compiler_environments import validate_compiler_environments
        facts, observed = self.prepared("patterns")
        wrong = copy.deepcopy(facts)
        wrong["environments"]["unpack"][-2] = {"kind":"Source", "binding":"unpack_module"}
        with self.assertRaisesRegex(ValueError, "COMPILER_ENVIRONMENT_ORIGIN"):
            validate_compiler_environments(wrong, observed)


if __name__ == "__main__":
    unittest.main()
