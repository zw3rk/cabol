"""Source-record structure only; these doubles never qualify semantic facts."""
import copy
import unittest

from identities import identity, record
from schema import strict_contract
from test_support import source_only_certificate


def import_shape():
    wire = source_only_certificate().wire()
    fields = dict(source_module_name="Stdlib", compiled_unit_name="Stdlib", compiler_interface_digest="5" * 32, source_interface={"path": "/controlled/stdlib.mli",
        "sha256": "1" * 64, "bytes": 100, "mode": "100644"},
        compiled_interface={"path": "/controlled/stdlib.cmi", "sha256": "2" * 64, "bytes": 200, "mode": "100644"},
        toolchain_id=wire["toolchain_ref"], descriptor_digest="3" * 64)
    imported = {"id": identity("imports", fields), **fields}
    wire["imports"] = [imported]
    return wire


class SourceRecordSchema(unittest.TestCase):
    def test_import_records_are_typed_and_recomputed(self):
        wire = import_shape()
        self.assertEqual(strict_contract(wire).wire(), wire)
        for attack in ("unknown", "identity", "wrong_type"):
            changed = copy.deepcopy(wire)
            if attack == "unknown": changed["imports"][0]["source_interface"]["extra"] = True
            elif attack == "identity": changed["imports"][0]["compiled_interface"]["sha256"] = "4" * 64
            else: changed["imports"][0]["compiled_interface"]["bytes"] = True
            with self.subTest(attack=attack), self.assertRaises(ValueError):
                strict_contract(changed)

    def test_source_views_exposures_and_events_have_typed_links(self):
        wire = import_shape()
        exposure = record("exposures", kind="Direct", declaration=wire["declarations"][0]["id"])
        view = record("views", owner={"kind": "ImportedDescriptor", "import_id": wire["imports"][0]["id"],
                                     "signature_path": []}, namespace_members=[exposure["id"]])
        wire["exposures"] = [exposure]
        wire["views"] = [view]
        self.assertEqual(strict_contract(wire).wire(), wire)
        wire["views"][0]["namespace_members"] = [wire["declarations"][0]["id"]]
        with self.assertRaisesRegex(ValueError, "FOREIGN_KEY: exposures"):
            strict_contract(wire)

    def test_later_dune_derivations_remain_unsupported(self):
        wire = source_only_certificate().wire()
        wire["derivations"] = [{"id": "0" * 64, "kind": "Literal", "value": "not Stage 2"}]
        with self.assertRaisesRegex(ValueError, "UNSUPPORTED_STAGE1_TABLE: derivations"):
            strict_contract(wire)


if __name__ == "__main__":
    unittest.main()
