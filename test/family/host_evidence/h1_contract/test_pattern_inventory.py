"""The installed compiler, rather than a copied list, defines pattern_desc."""
from dataclasses import replace
import json
from pathlib import Path
import tempfile
import unittest

from source_controls import prepare_source_controls
from source_oracle import HERE, ROOT
from stage2_authority import PIN, load_source_authority


class PatternInventory(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-pattern-inventory-")
        cls.addClassCleanup(cls.temporary.cleanup)
        cls.authority = load_source_authority(ROOT, PIN, HERE / "stage2_authority.json")
        cls.observations = prepare_source_controls(cls.authority, Path(cls.temporary.name) / "controls")

    def test_fresh_parsed_pattern_desc_matches_schema_and_all_enrolled_sources(self):
        from pattern_inventory import compiler_constructors, validate_constructor_inventory
        from source_schema import CONSTRUCTORS
        parsed = json.loads(self.observations.pattern_inventory)
        rows = compiler_constructors(parsed)
        enrolled = {n["constructor"] for key, fixture in self.authority.config()["fixtures"].items()
                    if fixture["mode"] in ("patterns", "pattern_blocker")
                    for n in self.observations.fixture(key)["parse"]["nodes"] if n["constructor"].startswith("Ppat_")}
        admitted = {n for n in CONSTRUCTORS if n.startswith("Ppat_")}
        validate_constructor_inventory(parsed, admitted, enrolled)
        self.assertEqual({r["name"] for r in rows}, admitted)
        pins = self.authority.config()["toolchain"]
        commands = [c for c in self.observations.commands if c.argv[-2:] == ("parse", pins["parsetree"]["path"])]
        self.assertEqual(len(commands), 1)
        self.assertEqual(commands[0].stdout, self.observations.pattern_inventory)
        self.assertEqual(commands[0].argv[0], pins["ocamlrun"]["path"])
        self.assertTrue(self.observations.unchanged())
        self.assertFalse(replace(self.observations, pattern_inventory=b"[]").unchanged())

    def test_schema_and_enrollment_omission_and_same_size_substitution_are_rejected(self):
        from pattern_inventory import compiler_constructors, validate_constructor_inventory
        parsed = json.loads(self.observations.pattern_inventory)
        actual = {r["name"] for r in compiler_constructors(parsed)}
        removed = sorted(actual)[0]
        for wrong in (actual - {removed}, (actual - {removed}) | {"Ppat_invented"}):
            with self.assertRaisesRegex(ValueError, "^PINNED_PATTERN_SCHEMA_INVENTORY$"):
                validate_constructor_inventory(parsed, wrong, actual)
            with self.assertRaisesRegex(ValueError, "^PINNED_PATTERN_FIXTURE_INVENTORY$"):
                validate_constructor_inventory(parsed, actual, wrong)

    def test_preparation_cannot_omit_the_only_extension_fixture(self):
        config = self.authority.config()
        del config["fixtures"]["pattern_blocker"]
        altered = replace(self.authority, manifest=json.dumps(config).encode())
        with tempfile.TemporaryDirectory(prefix="h1-pattern-inventory-omission-") as tmp:
            with self.assertRaisesRegex(ValueError, "^PINNED_PATTERN_FIXTURE_INVENTORY$"):
                prepare_source_controls(altered, tmp)


if __name__ == "__main__":
    unittest.main()
