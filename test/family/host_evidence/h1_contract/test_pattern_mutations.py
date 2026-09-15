"""Coherent source-addressed attacks against the selected immutable subject."""
from copy import deepcopy
from dataclasses import replace
import json
from pathlib import Path
import tempfile
import unittest

from checker_contract import Accepted, Rejected
from identities import record
from mutations import relink
from schema import strict_contract
from source_certificate import make_source_certificate
from source_controls import prepare_source_controls
from source_mutations import without_derived_ids
from source_oracle import HERE, ROOT
from source_semantics import check_source_certificate, decision_fact_id, address
from stage2_authority import PIN, load_source_authority


class PatternMutations(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.authority = load_source_authority(ROOT, PIN, HERE / "stage2_authority.json")
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-pattern-mutants-")
        cls.addClassCleanup(cls.temporary.cleanup)
        cls.observations = prepare_source_controls(cls.authority, cls.temporary.name)
        cls.certificates = {key: make_source_certificate(cls.authority, cls.observations, key)
                            for key in ("pattern_matrix", "pattern_additions", "pattern_unpack_use", "pattern_scope_leaks", "predefined_shadow", "pattern_blocker")}

    def facts(self, key):
        fixture = self.authority.config()["fixtures"][key]
        return json.loads(self.authority.source(fixture["witness"]).data)

    def subject(self, key):
        return self.authority.source(self.authority.config()["fixtures"][key]["source"]).wire()["id"]

    def check(self, key, certificate):
        return check_source_certificate(self.authority, self.observations, certificate, self.subject(key))

    def attack(self, key, mutate, code, decision="inventory"):
        positive = self.certificates[key]
        raw = positive.raw
        self.assertEqual(self.check(key, positive), Accepted(self.subject(key), tuple(sorted(
            decision_fact_id(self.subject(key), d) for d in self.facts(key)["decisions"]))))
        wire = positive.wire()
        mutate(wire)
        intended = without_derived_ids(wire)
        mutant = strict_contract(relink(wire))
        # Relinking may change every dependent ID; no second semantic edit is
        # permitted in that closure. The original candidate stays immutable.
        self.assertEqual(without_derived_ids(mutant.wire()), intended)
        self.assertNotEqual(mutant.raw, raw)
        self.assertEqual(self.check(key, mutant), Rejected("semantic", code, self.subject(key), decision_fact_id(self.subject(key), decision)))
        self.assertEqual(positive.raw, raw)
        self.assertTrue(self.observations.unchanged())

    @staticmethod
    def declaration(wire, name, origin="source", owner=None):
        rows = [d for d in wire["declarations"] if d["name"] == name and d["origin"]["kind"] == origin]
        if owner:
            ids = {n["id"] for n in wire["nodes"] if address(n["path"]) == owner}
            rows = [d for d in rows if d["origin"]["owner"] in ids]
        if len(rows) != 1:
            raise AssertionError((name, origin, len(rows)))
        return rows[0]

    def test_or_occurrences_and_logical_group_cannot_be_changed(self):
        owner = "structure/7/binding/0/rhs/case/0/pattern"
        self.attack("pattern_additions", lambda w: self.declaration(w,"n",owner=owner)["origin"]["names"].pop(), "PATTERN_BINDING_OCCURRENCES")
        def associate(w):
            d=self.declaration(w,"n",owner=owner)
            old=next(g for g in w["binding_groups"] if g["id"]==d["binding_group"])
            new=next(g for g in w["binding_groups"] if g is not old and g["declarations"])
            old["declarations"].remove(d["id"]);new["declarations"].append(d["id"]);d["binding_group"]=new["id"]
        self.attack("pattern_additions", associate, "PATTERN_LOGICAL_ASSOCIATION")

    def test_wildcard_does_not_create_a_source_declaration(self):
        def invent(w):
            node=next(n for n in w["nodes"] if n["constructor"]=="Ppat_any")
            group=next(g for g in w["binding_groups"] if not g["declarations"])
            d=record("declarations", namespace="value",name="invented", origin={"kind":"source","owner":node["id"],"names":[
                {"owner":node["id"],"field_path":[{"kind":"Field","name":"name"}],"span":node["span"],"decoded_name":"invented"}]},
                binding_group=group["id"],role="case",declared_type={"kind":"Unannotated"})
            w["declarations"].append(d);group["declarations"].append(d["id"])
        self.attack("pattern_additions", invent, "PATTERN_DECLARATION_INVENTORY")

    def test_unpack_keeps_the_module_namespace(self):
        owner="structure/1/binding/0/rhs/parameter/0/pattern/pattern"
        self.attack("pattern_unpack_use",lambda w:self.declaration(w,"M",owner=owner).update(namespace="value"),"PATTERN_DECLARATION_IDENTITY")

    def test_loop_effect_and_existential_binders_cannot_leak(self):
        facts=self.facts("pattern_scope_leaks")
        for name in ("index","continuation","a"):
            ds=[d for d in facts["declarations"] if d["names"][0]["name"]==name]
            outer,inner=ds
            reference=next(r for r in reversed(facts["references"]) if r["target"]=={"kind":"source","key":outer["key"]})
            def leak(w,name=name,inner=inner,reference=reference):
                target=self.declaration(w,name,owner=inner["owner"])
                ids={n["id"]:address(n["path"]) for n in w["nodes"]}
                row=next(r for r in w["references"] if ids[r["occurrence"]]==reference["owner"] and address(r["occurrence_field"])==reference["field"])
                row["result"]["target"]=target["id"]
            with self.subTest(name=name):self.attack("pattern_scope_leaks",leak,"PATTERN_REFERENCE_TARGET",reference["decision"])

    def test_predefined_and_real_same_name_alternatives_cannot_be_substituted(self):
        for key,name,origins in (("predefined_shadow","Some",("source","compiler_predefined")),("pattern_matrix","::",("imported_signature","compiler_predefined"))):
            facts=self.facts(key)
            for origin in origins:
                target_kind={"source":"source","imported_signature":"imported","compiler_predefined":"predefined"}[origin]
                selected=next(r for r in facts["references"] if r["name"]==name and r["target"]["kind"]==target_kind)
                other=next(o for o in origins if o!=origin)
                def substitute(w,selected=selected,name=name,other=other):
                    alternatives=[d for d in w["declarations"] if d["name"]==name and d["origin"]["kind"]==other]
                    if other=="imported_signature":
                        imported=next(i for i in w["imports"] if i["source_module_name"]=="List")
                        alternatives=[d for d in alternatives if d["origin"]["import_id"]==imported["id"]]
                    alternative,=alternatives
                    ids={n["id"]:address(n["path"]) for n in w["nodes"]}
                    row=next(r for r in w["references"] if ids[r["occurrence"]]==selected["owner"] and address(r["occurrence_field"])==selected["field"])
                    row["result"]["target"]=alternative["id"]
                with self.subTest(key=key,origin=origin):self.attack(key,substitute,"PATTERN_REFERENCE_TARGET",selected["decision"])

    def test_catalogue_descriptor_identity_and_inventory_are_exact(self):
        for field,value in (("uid",{"kind":"Predef","name":"None"}),("catalogue_digest","0"*64),("toolchain_id","0"*64)):
            self.attack("pattern_additions",lambda w,f=field,v=value:self.declaration(w,"Some","compiler_predefined")["origin"].update({f:v}),"PREDEFINED_DESCRIPTOR_IDENTITY")
        for field,value in (("arity",7),("tag",{"kind":"Block","index":7}),
                            ("parent",{"namespace":"type","name":"list","uid":{"kind":"Predef","name":"list"}})):
            self.attack("pattern_additions",lambda w,f=field,v=value:self.declaration(w,"Some","compiler_predefined")["origin"]["descriptor"].update({f:v}),"PREDEFINED_DESCRIPTOR_IDENTITY")
        self.attack("pattern_additions",lambda w:self.declaration(w,"Some","compiler_predefined").update(namespace="type"),"PREDEFINED_DECLARATION_INVENTORY")
        self.attack("pattern_additions",lambda w:self.declaration(w,"Some","compiler_predefined").update(binding_group=w["binding_groups"][0]["id"]),"PREDEFINED_DECLARATION_ORIGIN")
        self.attack("pattern_additions",lambda w:w["declarations"].remove(self.declaration(w,"floatarray","compiler_predefined")),"PREDEFINED_DECLARATION_INVENTORY")
        def extra(w):
            d=deepcopy(self.declaration(w,"floatarray","compiler_predefined"));d["id"]="f"*64;d["name"]="invented";d["origin"]["key"]["name"]="invented";d["origin"]["uid"]["name"]="invented";d["declared_type"]["key"]["name"]="invented";w["declarations"].append(d)
        self.attack("pattern_additions",extra,"PREDEFINED_DECLARATION_INVENTORY")

    def test_predefined_records_cannot_claim_source_or_imported_origins(self):
        def source(w):
            d=self.declaration(w,"Some","compiler_predefined");d["origin"]=deepcopy(self.declaration(w,"whole")["origin"])
        self.attack("pattern_additions",source,"PREDEFINED_DECLARATION_INVENTORY")
        def imported(w):
            d=self.declaration(w,"Some","compiler_predefined");d["origin"]=deepcopy(next(x for x in w["declarations"] if x["origin"]["kind"]=="imported_signature")["origin"])
        self.attack("pattern_additions",imported,"SOURCE_FACT_MISMATCH")

    def test_correct_target_requires_the_exact_proof_and_environment(self):
        selected=next(r for r in self.facts("pattern_additions")["references"] if r["target"]["kind"]=="predefined")
        def row(w):
            ids={n["id"]:address(n["path"]) for n in w["nodes"]}
            return next(r for r in w["references"] if ids[r["occurrence"]]==selected["owner"] and address(r["occurrence_field"])==selected["field"])
        self.attack("pattern_additions",lambda w:row(w)["result"]["proof"][0].update(descriptor_key={"namespace":"type","name":"float"}),"PATTERN_LOOKUP_PROOF",selected["decision"])
        self.attack("pattern_additions",lambda w:w["contexts"][0].update(toolchain_id="0"*64),"SOURCE_FACT_MISMATCH")
        selected=next(r for r in self.facts("pattern_additions")["references"] if r["target"]["kind"]=="source" and len(r["events"])>=2)
        self.attack("pattern_additions",lambda w:next(e for e in w["environments"] if e["id"]==row(w)["environment"])["ordered_delta_ids"].reverse(),"PATTERN_SCOPE_ENVIRONMENT",selected["decision"])

    def test_real_addresses_constructors_and_spans_remain_exact(self):
        for change in (lambda n:n.update(constructor="Ppat_any"),lambda n:n["span"].update(ghost=True)):
            self.attack("pattern_additions",lambda w,c=change:c(next(n for n in w["nodes"] if n["constructor"]=="Ppat_var")),"SOURCE_FACT_MISMATCH")
        self.attack("pattern_additions",lambda w:w["references"][0].update(occurrence=next(n["id"] for n in w["nodes"] if n["constructor"]=="Pexp_constant")),"PATTERN_REFERENCE_INVENTORY")
        self.attack("pattern_blocker",lambda w:w["obligations"].clear(),"SOURCE_FACT_MISMATCH")

    def test_raw_catalogue_and_explicit_toolchain_commands_are_retained(self):
        from predefined import catalogue_facts
        self.assertEqual(len(catalogue_facts(self.observations.predefined)),39)
        self.assertEqual((len(self.observations.imports),len(self.observations.support_units)),(7,7))
        toolchain=self.authority.config()["toolchain"]
        build,=[c for c in self.observations.commands if "stage2_probe.ml" in c.argv]
        self.assertIn(toolchain["compiler_library"]["path"],build.argv)
        catalogue,=[c for c in self.observations.commands if c.argv[-1:]==("predefined",)]
        self.assertEqual(catalogue.argv[0],toolchain["ocamlrun"]["path"])
        self.assertEqual(catalogue.stdout,self.observations.predefined)
        forged=replace(self.observations,predefined=self.observations.predefined+b" ")
        self.assertFalse(forged.unchanged())
        wire=self.certificates["pattern_matrix"].wire()
        predefined={d["id"] for d in wire["declarations"] if d["origin"]["kind"]=="compiler_predefined"}
        self.assertFalse(predefined & {d for g in wire["binding_groups"] for d in g["declarations"]})
        self.assertFalse(predefined & {e["declaration"] for e in wire["exposures"]})

    def test_name_only_resolution_and_compiler_partition_corruption_are_refused(self):
        from pattern_controls import validate_pattern_facts
        imports={name:json.loads(raw) for name,raw in self.observations.imports}
        facts=self.facts("predefined_shadow")
        observed=self.observations.fixture("predefined_shadow")
        validate_pattern_facts(facts,observed,imports)
        selected=next(r for r in observed["typed"] if r["constructor"]=="Tpat_construct" and r["name"]=="Some" and r["identity"]["uid"]["kind"]=="Predef")
        local=next(r for r in observed["typed"] if r["constructor"]=="Tpat_construct" and r["name"]=="Some" and r["identity"]["uid"]["kind"]=="Item")
        selected["identity"]=deepcopy(local["identity"])
        with self.assertRaisesRegex(ValueError,"^PATTERN_TYPED_ASSOCIATION$"):
            validate_pattern_facts(facts,observed,imports)
        facts=self.facts("pattern_additions")
        observed=self.observations.fixture("pattern_additions")
        validate_pattern_facts(facts,observed,imports)
        next(group for group in observed["bindings"] if len(group)==2 and group[0]["name"]=="n").pop()
        with self.assertRaisesRegex(ValueError,"^PATTERN_COMPILER_BINDING_PARTITION$"):
            validate_pattern_facts(facts,observed,imports)
        observed=self.observations.fixture("pattern_additions")
        omitted=next(r for r in facts["references"] if r["constructor"]=="Ppat_construct" and r["name"]=="Some")
        facts["references"].remove(omitted)
        occurrence=next(n for n in facts["raw_names"] if n["owner"]==omitted["owner"] and n["field"]==omitted["field"])
        facts["exclusions"].append({"occurrence":occurrence,"reason":"invented_skip"})
        with self.assertRaisesRegex(ValueError,"^PATTERN_CONTAINED_REFERENCE_REQUIRED$"):
            validate_pattern_facts(facts,observed,imports)

    def test_changed_catalogue_output_is_retained_and_refused_during_preparation(self):
        from unittest import mock
        import source_controls
        run=source_controls.subprocess.run
        def corrupt(argv,**kwargs):
            result=run(argv,**kwargs)
            if argv[-1:]==["predefined"]:
                rows=json.loads(result.stdout)
                next(r for r in rows if r["key"]=={"namespace":"constructor","name":"Some"})["descriptor"]["arity"]=7
                result.stdout=json.dumps(rows).encode()
            return result
        with tempfile.TemporaryDirectory(prefix="h1-corrupt-catalogue-") as tmp:
            with mock.patch.object(source_controls.subprocess,"run",side_effect=corrupt):
                with self.assertRaisesRegex(ValueError,"^PREDEFINED_CATALOGUE_FACTS$"):
                    prepare_source_controls(self.authority,tmp)
            logs=Path(tmp)/"commands"
            records=[(p,json.loads(p.read_bytes())) for p in logs.glob("*.json")]
            record,= [(p,r) for p,r in records if r["argv"][-1:]==["predefined"]]
            raw=record[0].with_suffix(".stdout").read_bytes()
            self.assertEqual(next(r for r in json.loads(raw) if r["key"]=={"namespace":"constructor","name":"Some"})["descriptor"]["arity"],7)


if __name__ == "__main__":unittest.main()
