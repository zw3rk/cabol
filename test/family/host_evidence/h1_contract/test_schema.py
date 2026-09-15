"""Lightweight JSON/typed schema tests; no compiler/build invocation."""
import copy
import unittest

from identities import canonical, record_identity
from mutations import relink
from schema import Certificate, load_contract_json, selected_subject, strict_contract
from test_support import source_only_certificate


SCHEMA_NEGATIVES = (
    "duplicate_json_root", "duplicate_json_nested", "unknown_root", "unknown_nested",
    "missing_field", "wrong_scalar", "wrong_container", "bool_as_int", "bad_digest",
    "bad_git_oid", "invalid_enum", "invalid_variant", "reversed_span", "out_of_bounds_span",
    "dangling_fk", "wrong_category_fk", "duplicate_id", "wrong_recomputed_id",
)


def malformed(wire, name):
    if name == "unknown_root": wire["extra"] = True
    elif name == "unknown_nested": wire["nodes"][0]["span"]["extra"] = True
    elif name == "missing_field": del wire["declarations"][0]["origin"]
    elif name == "wrong_scalar": wire["declarations"][0]["name"] = 1
    elif name == "wrong_container": wire["nodes"] = {}
    elif name == "bool_as_int": wire["nodes"][0]["span"]["start_byte"] = False
    elif name == "bad_digest": wire["authority_ref"] = "Z" * 64
    elif name == "bad_git_oid": wire["physical_sources"][0]["git_oid"] = "z" * 40
    elif name == "invalid_enum": wire["hosts"][0]["kind"] = "unknown"
    elif name == "invalid_variant": wire["references"][0]["result"]["kind"] = "Complete"
    elif name == "reversed_span": wire["nodes"][0]["span"]["end_byte"] = -1
    elif name == "out_of_bounds_span": wire["nodes"][0]["span"]["end_byte"] = 999
    elif name == "dangling_fk": wire["hosts"][0]["source_id"] = "0" * 64
    elif name == "wrong_category_fk": wire["hosts"][0]["source_id"] = wire["nodes"][0]["id"]
    elif name == "duplicate_id": wire["nodes"].append(copy.deepcopy(wire["nodes"][0]))
    elif name == "wrong_recomputed_id": wire["physical_sources"][0]["sha256"] = "0" * 64
    else: raise ValueError(name)
    return canonical(wire)


class SchemaContract(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.positive = source_only_certificate()

    def test_source_profile_roundtrips_and_is_an_immutable_snapshot(self):
        self.assertEqual(strict_contract(load_contract_json(self.positive.raw)), self.positive)
        value = self.positive.wire()
        value["physical_sources"].clear()
        self.assertTrue(self.positive.table("physical_sources"))

    def test_registered_schema_negatives(self):
        for name in SCHEMA_NEGATIVES:
            with self.subTest(case=name), self.assertRaises(ValueError):
                if name == "duplicate_json_root":
                    raw = self.positive.raw[:-1] + b',"schema":"host-evidence-h1-contract-v1"}'
                elif name == "duplicate_json_nested":
                    raw = self.positive.raw.replace(b'"ghost":false', b'"ghost":false,"ghost":false', 1)
                else:
                    raw = malformed(self.positive.wire(), name)
                strict_contract(load_contract_json(raw))

    def test_later_stage_tables_have_no_generic_payload_escape(self):
        wire = self.positive.wire()
        wire["derivations"] = [{"id": "a" * 64, "kind": "Run", "data": {"command": "true"}}]
        with self.assertRaisesRegex(ValueError, "UNSUPPORTED_STAGE1_TABLE"):
            strict_contract(wire)

    def test_selection_is_id_only_and_must_exist(self):
        selection = self.positive.table("references")[0]["id"]
        selected_subject(self.positive, selection)
        for wrong in ({"subject": selection, "expected": True}, "0" * 64, "direct"):
            with self.subTest(selection=wrong), self.assertRaises(ValueError):
                selected_subject(self.positive, wrong)

    def test_order_is_identity_significant(self):
        wire = self.positive.wire()
        env = wire["environments"][0]
        prior = env["id"]
        env["ordered_delta_ids"].reverse()
        self.assertNotEqual(record_identity("environments", env), prior)
        with self.assertRaisesRegex(ValueError, "IDENTITY_MISMATCH"):
            strict_contract(wire)
        # Ordering is a semantic claim, not a malformed shape once relinked.
        strict_contract(relink(wire))

    def test_stage1_scope_root_and_child_address_are_structural(self):
        wire = self.positive.wire()
        wire["nodes"][0]["children"][0]["target"] = wire["nodes"][4]["id"]
        with self.assertRaisesRegex(ValueError, "CHILD_ADDRESS_MISMATCH"):
            strict_contract(wire)


if __name__ == "__main__":
    unittest.main()
