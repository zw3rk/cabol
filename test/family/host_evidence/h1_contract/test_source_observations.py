"""Explicit compiler-only source observation preparation controls."""
from pathlib import Path
from dataclasses import replace
import json
import tempfile
import unittest
from unittest import mock

import source_controls

from source_controls import prepare_source_controls
from source_oracle import HERE, ROOT
from stage2_authority import PIN, load_source_authority


class SourceObservationControls(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.authority = load_source_authority(ROOT, PIN, HERE / "stage2_authority.json")
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-stage2-pinned-")
        cls.addClassCleanup(cls.temporary.cleanup)
        cls.scratch = Path(cls.temporary.name)
        cls.observations = prepare_source_controls(cls.authority, cls.scratch)

    def test_all_commands_and_raw_outputs_precede_any_candidate(self):
        observations = self.observations
        self.assertTrue(observations.unchanged())
        self.assertEqual(observations.authority_ref, self.authority.authority_ref)
        self.assertEqual(len(observations.imports), 7)
        self.assertEqual(len(observations.support_units), 7)
        self.assertTrue(observations.commands)
        self.assertTrue(all(command.returncode in (0, 2) for command in observations.commands))
        self.assertEqual(sum(command.returncode == 2 for command in observations.commands), 12)
        self.assertEqual(len(observations.pattern_blockers), 1)
        self.assertFalse(any("dune" in Path(command.argv[0]).name for command in observations.commands))
        first = observations.fixture("scope")
        first["typed"].clear()
        self.assertTrue(observations.fixture("scope")["typed"])

    def test_every_fixture_retains_its_compiled_interface_and_support_closure(self):
        from compilation_inputs import compiled_unit_index, validate_compilation_imports
        units = compiled_unit_index({name: json.loads(raw) for name, raw in self.observations.imports},
                                    {name: json.loads(raw) for name, raw in self.observations.support_units})
        for fixture in self.observations.fixtures:
            with self.subTest(fixture=fixture.key):
                validate_compilation_imports(json.loads(fixture.compilation), json.loads(fixture.emitted_interface), units)
        incomplete = replace(self.authority, support_units=tuple(
            unit for unit in self.authority.support_units if unit.name != "Stdlib__Seq"))
        with tempfile.TemporaryDirectory(prefix="h1-missing-support-") as tmp:
            with self.assertRaisesRegex(ValueError, "^UNPINNED_COMPILER_IMPORT: .*Stdlib__Seq$"):
                prepare_source_controls(incomplete, tmp)

    def test_preparation_rejects_corrupted_cmt_support_evidence(self):
        run = source_controls.subprocess.run

        def corrupt_observation(argv, **kwargs):
            result = run(argv, **kwargs)
            if argv[-2:] == ["compilation", "import_references.cmt"]:
                observed = json.loads(result.stdout)
                next(row for row in observed["imports"] if row["unit_name"] == "CamlinternalFormatBasics")["interface_digest"] = "0" * 32
                result.stdout = json.dumps(observed).encode()
            return result

        # The real compiler and probe run. Only one returned observation is
        # corrupted; the independently emitted CMI and installed pins stay exact.
        with tempfile.TemporaryDirectory(prefix="h1-corrupt-cmt-") as tmp:
            with mock.patch.object(source_controls.subprocess, "run", side_effect=corrupt_observation):
                with self.assertRaisesRegex(ValueError, "^COMPILATION_IMPORT_DIGEST: CamlinternalFormatBasics$"):
                    prepare_source_controls(self.authority, tmp)

    def test_preparation_rejects_witness_for_a_different_source(self):
        source = self.authority.source("import_decisions")
        facts = json.loads(source.data)
        facts["source"] = "syntax/scope_cases.ml"
        substituted = replace(self.authority, sources=tuple(
            (key, replace(value, data=json.dumps(facts).encode()) if key == "import_decisions" else value)
            for key, value in self.authority.sources))
        with tempfile.TemporaryDirectory(prefix="h1-wrong-witness-source-") as tmp:
            with self.assertRaisesRegex(ValueError, "^SOURCE_WITNESS_SELECTION$"):
                prepare_source_controls(substituted, tmp)

    def test_later_output_change_is_detected_and_empty_scratch_is_required(self):
        output = self.scratch / "scope/scope_cases.cmt"
        before = output.read_bytes()
        try:
            output.write_bytes(before + b"tampered")
            self.assertFalse(self.observations.unchanged())
        finally:
            output.write_bytes(before)
        self.assertTrue(self.observations.unchanged())
        with self.assertRaisesRegex(ValueError, "FRESH_SCRATCH_REQUIRED"):
            prepare_source_controls(self.authority, self.scratch)

    def test_installed_interface_parse_is_separate_from_cmi_locations(self):
        parsed = json.loads(dict(self.observations.installed_sources)["Stdlib"])
        installed = [row for row in parsed["nodes"] if row["path"] == "signature/2/value"]
        self.assertEqual(len(installed), 1)
        self.assertEqual(installed[0]["constructor"], "value_description")
        self.assertEqual(installed[0]["span"], [1585, 1622, False])
        imported = json.loads(dict(self.observations.imports)["Stdlib"])
        descriptors = [row for row in imported["descriptors"] if row["path"] == "signature/0"]
        self.assertEqual(len(descriptors), 1)
        self.assertEqual(descriptors[0]["origin"], {"source": "stdlib.mli", "span": [1602, 1639, False]})
        self.assertNotEqual(installed[0]["span"], descriptors[0]["origin"]["span"])

    def test_pinned_absence_observations_are_not_typed_successes(self):
        self.assertEqual(len(self.observations.absences), 10)
        for absence in self.observations.absences:
            self.assertEqual(absence.returncode, 2)
            self.assertEqual(absence.stdout, b"")
            self.assertTrue(absence.stderr)
            self.assertTrue(json.loads(absence.parsed)["nodes"])
            self.assertFalse(hasattr(absence, "typed"))
        refused = [command for command in self.observations.commands if command.returncode == 2 and Path(command.cwd).parent.name == "absences"]
        self.assertEqual(len(refused), 10)
        self.assertTrue(all(not list((self.scratch / "absences" / str(index)).glob("*.cmt")) for index in range(10)))


if __name__ == "__main__":
    unittest.main()
