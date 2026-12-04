"""Real compiler source addresses at the structural declaration boundary."""
import copy
from pathlib import Path
import tempfile
import unittest

from identities import SCHEMA, record
from schema import TABLES, strict_contract
from source_certificate import location, source_edges
from source_oracle import HERE, ROOT, git, sha
from stage2_controls import compile_probe, exactly_one, observe_source


class UnivarBoundary(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-stage2-univar-")
        cls.addClassCleanup(cls.temporary.cleanup)
        scratch = Path(cls.temporary.name)
        source = HERE / "syntax/binding_constraints.ml"
        observed = observe_source(compile_probe(scratch), source, scratch)
        owner = "structure/4/binding/0"
        cls.name = exactly_one([row for row in observed["parse"]["names"]
                               if row["owner"] == owner and row["field"] == "constraint/univar/0/name"],
                              "UNIVAR_SOURCE_NAME")
        node = exactly_one([row for row in observed["parse"]["nodes"] if row["path"] == owner], "UNIVAR_SOURCE_OWNER")
        # This is a structure-only certificate, not a semantic qualification.
        wire = {"schema": SCHEMA, "authority_ref": "1" * 64, "toolchain_ref": "2" * 64,
                **{table: [] for table in TABLES}}
        data = source.read_bytes()
        physical = record("physical_sources", repo_path=str(source.relative_to(ROOT)), git_mode="100644",
                          git_oid=git(ROOT, "hash-object", str(source)).decode().strip(), sha256=sha(data), bytes=len(data))
        host = record("hosts", source_id=physical["id"], kind="implementation")
        owning = record("nodes", host=host["id"], path=source_edges(owner), constructor=node["constructor"],
                        span=location(node["span"]), children=[])
        group = record("binding_groups", owner=owning["id"], recursive=False, declarations=[])
        declaration = record("declarations", namespace="type", name="a", role="existential", declared_type={"kind": "Unannotated"},
                             binding_group=group["id"], origin={"kind": "source", "owner": owning["id"], "names": [{
                                 "owner": owning["id"], "field_path": source_edges(cls.name["field"]),
                                 "span": location(cls.name["span"]), "decoded_name": "a"}]})
        group["declarations"] = [declaration["id"]]
        for table, row in (("physical_sources", physical), ("hosts", host), ("nodes", owning),
                           ("binding_groups", group), ("declarations", declaration)):
            wire[table] = [row]
        cls.wire = wire

    def test_exact_univar_field_retains_the_real_value_binding_owner(self):
        self.assertEqual(self.name, {"owner": "structure/4/binding/0", "field": "constraint/univar/0/name",
                                   "namespace": "type", "role": "binding", "name": "a", "span": [140,141,False]})
        self.assertEqual(self.wire["nodes"][0]["constructor"], "value_binding")
        self.assertEqual(strict_contract(self.wire).wire(), self.wire)

    def test_invented_univar_list_entry_owner_is_rejected(self):
        changed = copy.deepcopy(self.wire)
        invented = record("nodes", **{**{key: value for key, value in changed["nodes"][0].items() if key != "id"},
                                     "path": source_edges("structure/4/binding/0/constraint/univar/0")})
        origin = changed["declarations"][0]["origin"]
        origin["names"][0]["owner"] = invented["id"]
        changed["declarations"][0] = record("declarations", **{key: value for key, value in changed["declarations"][0].items() if key != "id"})
        changed["binding_groups"][0]["declarations"] = [changed["declarations"][0]["id"]]
        with self.assertRaisesRegex(ValueError, "^FOREIGN_KEY: nodes$"):
            strict_contract(changed)


if __name__ == "__main__":
    unittest.main()
