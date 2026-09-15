"""Lightweight JSON/typed schema tests; no compiler/build invocation."""
import copy
import unittest

from identities import canonical, record_identity
from mutations import assert_one_fact_change, mutate_fact, relink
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
    elif name == "reversed_span":
        wire["nodes"][0]["span"].update(start_byte=2, end_byte=1)
    elif name == "out_of_bounds_span":
        wire["nodes"][0]["span"]["end_byte"] = 999
    elif name == "dangling_fk": wire["hosts"][0]["source_id"] = "0" * 64
    elif name == "wrong_category_fk": wire["hosts"][0]["source_id"] = wire["nodes"][0]["id"]
    elif name == "duplicate_id": wire["nodes"].append(copy.deepcopy(wire["nodes"][0]))
    elif name == "wrong_recomputed_id": wire["physical_sources"][0]["sha256"] = "0" * 64
    else: raise ValueError(name)
    return canonical(relink(wire) if name in ("reversed_span", "out_of_bounds_span") else wire)


def ownership_schema_shape():
    """Structural test double, never passed to a semantic oracle.

    The real contract session still requires fresh compiler/Dune controls. This
    double only lets the identity/foreign-key regression run without a lease.
    """
    import json
    from types import SimpleNamespace
    from dune_oracle import stanza_facts
    from source_oracle import HERE, ROOT, PIN, load_authority
    from stage1 import make_honest_certificate
    authority = load_authority(ROOT, PIN, HERE / "fixtures.json")
    rows = []
    for suffix in "ab":
        rows.append({"source": authority.source("collision_" + suffix).repo_path,
                     "stanza": authority.source("dune_" + suffix).repo_path,
                     "stanza_facts": stanza_facts(authority.source("dune_" + suffix)),
                     "source_unit_name": "A", "compiled_unit_name": "Unobserved_" + suffix,
                     "library_name": "collision_" + suffix, "output": "shape-" + suffix,
                     "dune_output": "schema-only/" + suffix + ".cmi"})
    observation_double = SimpleNamespace(authority_ref=authority.authority_ref,
        dune=canonical(rows), output=lambda _: SimpleNamespace(data=b"schema-only", mode="100644"))
    return make_honest_certificate(authority, observation_double,
                                   json.loads(authority.trusted_files[2].data))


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

    def test_span_attacks_reach_only_the_intended_structural_diagnostic(self):
        for name, code in (("reversed_span", "INVALID_SPAN"),
                           ("out_of_bounds_span", "SPAN_OUT_OF_BOUNDS")):
            wire = load_contract_json(malformed(self.positive.wire(), name))
            for row in wire["nodes"]:
                self.assertEqual(row["id"], record_identity("nodes", row))
                self.assertGreaterEqual(row["span"]["start_byte"], 0)
                self.assertGreaterEqual(row["span"]["end_byte"], 0)
            with self.subTest(case=name), self.assertRaisesRegex(ValueError, "^" + code + "$" ):
                strict_contract(wire)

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

    def test_wrong_owner_retains_two_distinct_units_and_contexts(self):
        positive = ownership_schema_shape()
        strict_contract(load_contract_json(positive.raw))
        mutant = mutate_fact(positive, "S1-DUNE-WRONG-OWNER")
        strict_contract(load_contract_json(mutant.raw))
        assert_one_fact_change(positive, mutant, "S1-DUNE-WRONG-OWNER")
        units = mutant.table("units")
        self.assertEqual(len({unit["id"] for unit in units}), 2)
        self.assertEqual(units[0]["owning_stanza"], units[1]["owning_stanza"])
        self.assertNotEqual(units[0]["compilation_group"], units[1]["compilation_group"])
        contexts = [row for row in mutant.table("contexts") if row["kind"] == "DuneUnit"]
        self.assertEqual({context["unit_id"] for context in contexts}, {unit["id"] for unit in units})
        self.assertEqual(len({context["id"] for context in contexts}), 2)
        self.assertEqual(positive.table("units")[1], units[1])

    def test_unit_implementation_link_requires_the_physical_source_artifact(self):
        # This is a source/foreign-key predicate, not a compiled-output control.
        from authority_inventory import check_common_inventory
        from source_oracle import HERE, ROOT, PIN, load_authority
        authority = load_authority(ROOT, PIN, HERE / "fixtures.json")
        positive = ownership_schema_shape()
        self.assertTrue(check_common_inventory(authority, None, positive))
        wire = positive.wire()
        unit = wire["units"][0]
        physical_id = unit["implementation_artifact"]
        unit["implementation_artifact"] = unit["output_artifact"]
        forged = strict_contract(relink(wire))
        self.assertEqual(positive.table("units")[0]["id"], forged.table("units")[0]["id"])
        self.assertIn(physical_id, {row["id"] for row in forged.table("artifacts")})
        self.assertFalse(check_common_inventory(authority, None, forged))

    def test_stage1_scope_root_and_child_address_are_structural(self):
        wire = self.positive.wire()
        wire["nodes"][0]["children"][0]["target"] = wire["nodes"][4]["id"]
        with self.assertRaisesRegex(ValueError, "CHILD_ADDRESS_MISMATCH"):
            strict_contract(wire)


if __name__ == "__main__":
    unittest.main()
