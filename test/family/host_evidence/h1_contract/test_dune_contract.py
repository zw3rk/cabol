"""The real collision A ownership pair, with B as an observed alternate owner."""
import json
import stat
import unittest

from checker_contract import Accepted, Rejected
from dune_oracle import check_dune, stanza_facts
from mutations import assert_one_fact_change, mutate_fact, relink
from schema import strict_contract
from source_oracle import sha
from test_support import session


class DuneContract(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.s = session()
        cls.subject = cls.s.authority.config()["subjects"][1]

    def test_real_ownership_positive_and_one_fact_negative(self):
        subject, fact = self.subject["subject_id"], self.subject["fact_id"]
        check = lambda cert: check_dune(self.s.authority, self.s.observations, cert, subject)
        self.assertEqual(check(self.s.positive), Accepted(subject, (fact,)))
        mutant = mutate_fact(self.s.positive, "S1-DUNE-WRONG-OWNER")
        assert_one_fact_change(self.s.positive, mutant, "S1-DUNE-WRONG-OWNER")
        self.assertNotEqual(mutant.table("units")[0]["id"], self.s.positive.table("units")[0]["id"])
        self.assertNotEqual(mutant.table("contexts")[1]["id"], self.s.positive.table("contexts")[1]["id"])
        self.assertEqual(check(mutant), Rejected("semantic", "WRONG_UNIT_OWNER", subject, fact))

    def test_unit_cannot_use_its_compiled_output_as_its_implementation(self):
        subject, fact = self.subject["subject_id"], self.subject["fact_id"]
        self.assertEqual(check_dune(self.s.authority, self.s.observations, self.s.positive, subject), Accepted(subject, (fact,)))
        wire = self.s.positive.wire()
        wire["units"][0]["implementation_artifact"] = wire["units"][0]["output_artifact"]
        forged = strict_contract(relink(wire))
        self.assertEqual(check_dune(self.s.authority, self.s.observations, forged, subject),
                         Rejected("semantic", "SOURCE_FACT_MISMATCH", subject, fact))

    def test_dune_bytes_and_actual_compiled_units_are_observed(self):
        self.assertEqual(self.s.authority.source("dune_a").data, b"(library (name collision_a) (modules a))\n")
        observed = json.loads(self.s.observations.dune)
        self.assertEqual([row["compiled_unit_name"] for row in observed], ["Collision_a__A", "A"])
        self.assertEqual([row["stanza_facts"]["wrapped"] for row in observed], [True, False])
        for row in observed:
            self.assertGreater(len(self.s.observations.output(row["output"]).data), 0)
        commands = self.s.observations.commands
        self.assertTrue(any("build" in command.argv and "-j1" in command.argv for command in commands))
        self.assertTrue(any("rules" in command.argv for command in commands))

    def test_later_output_tampering_is_not_a_candidate_fact(self):
        output = self.s.observations.output(json.loads(self.s.observations.dune)[0]["output"])
        original_mode = stat.S_IMODE(output.path.stat().st_mode)
        tampered = output.data + b"tamper"
        try:
            # Dune outputs can be 0444. Only this isolated control artifact is
            # made owner-writable; restore its exact permissions after the probe.
            output.path.chmod(original_mode | stat.S_IWUSR)
            output.path.write_bytes(tampered)
            self.assertEqual(output.path.read_bytes(), tampered)
            # The candidate coherently adopts the forged output digest and IDs;
            # the separately captured pre-candidate bytes still expose the edit.
            wire = self.s.positive.wire()
            artifact = next(row for row in wire["artifacts"] if row["logical_root"] == "build" and "collision_a" in row["relative_path"])
            artifact["sha256"] = sha(output.path.read_bytes())
            artifact["bytes"] = len(output.path.read_bytes())
            forged = strict_contract(relink(wire))
            result = check_dune(self.s.authority, self.s.observations, forged, self.subject["subject_id"])
            self.assertEqual(result, Rejected("semantic", "OBSERVATION_CHANGED", self.subject["subject_id"], self.subject["fact_id"]))
        finally:
            try:
                if output.path.read_bytes() != output.data:
                    output.path.write_bytes(output.data)
            finally:
                output.path.chmod(original_mode)
        self.assertEqual(output.path.read_bytes(), output.data)
        self.assertEqual(stat.S_IMODE(output.path.stat().st_mode), original_mode)

    def test_source_root_tampering_is_detected_despite_coherent_candidate(self):
        from dataclasses import replace
        from pathlib import Path
        import tempfile
        with tempfile.TemporaryDirectory() as temporary:
            root = Path(temporary)
            for source in self.s.authority.sources:
                path = root / source.repo_path
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(source.data)
            authority = replace(self.s.authority, repo=root)
            direct = authority.source("direct")
            path = root / direct.repo_path
            path.write_bytes(direct.data.replace(b"= 1", b"= 9"))
            wire = self.s.positive.wire()
            physical = next(row for row in wire["physical_sources"] if row["repo_path"] == direct.repo_path)
            physical["sha256"] = sha(path.read_bytes())
            forged = strict_contract(relink(wire))
            result = check_dune(authority, self.s.observations, forged, self.subject["subject_id"])
            self.assertEqual(result, Rejected("semantic", "AUTHORITY_SOURCE_CHANGED", self.subject["subject_id"], self.subject["fact_id"]))


if __name__ == "__main__":
    unittest.main()
