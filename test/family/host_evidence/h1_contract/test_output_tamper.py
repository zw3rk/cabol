"""Exercise the real tamper test with a read-only temporary output, without Dune."""
import json
from pathlib import Path
import stat
import tempfile
from types import SimpleNamespace
import unittest
from unittest.mock import patch

from identities import canonical
from mutations import relink
from schema import strict_contract
from source_oracle import CapturedFile, HERE, ROOT, PIN, Observations, load_authority
import test_dune_contract
from test_schema import ownership_schema_shape


class ReadOnlyOutputTamper(unittest.TestCase):
    def make_case(self, temporary):
        authority = load_authority(ROOT, PIN, HERE / "fixtures.json")
        scratch = Path(temporary).resolve()
        output = scratch / "unit.cmi"
        output.write_bytes(b"unobserved-structural-output")
        output.chmod(0o444)
        captured = CapturedFile.capture(output)
        observations = Observations(authority.authority_ref, scratch, b"[]", b"{}",
            canonical([{"output": "unit.cmi"}]), (), (captured,))
        wire = ownership_schema_shape().wire()
        artifact = next(row for row in wire["artifacts"] if row["id"] == wire["units"][0]["output_artifact"])
        artifact["relative_path"] = "schema-only/collision_a.cmi"
        positive = strict_contract(relink(wire))
        case = test_dune_contract.DuneContract("test_later_output_tampering_is_not_a_candidate_fact")
        case.s = SimpleNamespace(authority=authority, observations=observations, positive=positive)
        case.subject = authority.config()["subjects"][1]
        return case, captured

    def test_readonly_output_reaches_the_exact_oracle_rejection_and_restores_mode(self):
        with tempfile.TemporaryDirectory() as temporary:
            case, captured = self.make_case(temporary)
            case.test_later_output_tampering_is_not_a_candidate_fact()
            self.assertEqual(captured.path.read_bytes(), captured.data)
            self.assertEqual(stat.S_IMODE(captured.path.stat().st_mode), 0o444)

    def test_write_failure_cannot_be_counted_as_an_oracle_rejection(self):
        with tempfile.TemporaryDirectory() as temporary:
            case, captured = self.make_case(temporary)
            with patch.object(Path, "write_bytes", side_effect=PermissionError("injected write failure")), patch("test_dune_contract.check_dune") as oracle:
                with self.assertRaisesRegex(PermissionError, "injected write failure"):
                    case.test_later_output_tampering_is_not_a_candidate_fact()
                oracle.assert_not_called()
            self.assertEqual(captured.path.read_bytes(), captured.data)
            self.assertEqual(stat.S_IMODE(captured.path.stat().st_mode), 0o444)


if __name__ == "__main__":
    unittest.main()
