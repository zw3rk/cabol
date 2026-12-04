"""Explicit source annotations must remain declaration facts."""
import json
from pathlib import Path
import tempfile
import unittest

from checker_contract import Accepted, Rejected
from mutations import relink
from schema import strict_contract
from source_certificate import make_source_certificate
from source_controls import prepare_source_controls
from source_oracle import HERE, ROOT
from source_semantics import address, check_source_certificate, decision_fact_id
from stage2_authority import PIN, load_source_authority
from stage2_controls import compile_probe, observe_source


class PatternAnnotations(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.temporary = tempfile.TemporaryDirectory(prefix="h1-pattern-annotations-")
        cls.addClassCleanup(cls.temporary.cleanup)
        cls.authority = load_source_authority(ROOT, PIN, HERE / "stage2_authority.json")
        cls.observations = prepare_source_controls(cls.authority, Path(cls.temporary.name) / "controls")

    def certificate(self, key):
        candidate = make_source_certificate(self.authority, self.observations, key)
        subject = self.authority.source(self.authority.config()["fixtures"][key]["source"]).wire()["id"]
        result = check_source_certificate(self.authority, self.observations, candidate, subject)
        self.assertIsInstance(result, Accepted)
        return candidate, subject

    @staticmethod
    def declaration(wire, name, namespace=None):
        result, = [d for d in wire["declarations"] if d["origin"]["kind"] == "source" and d["name"] == name
                   and (namespace is None or d["namespace"] == namespace)]
        return result

    def test_binding_constraint_has_its_actual_annotation_address_and_span(self):
        for key, name, path, span in (
            ("pattern_additions", "local", "structure/5/binding/0/rhs/body/binding/0/constraint/type", [282,283,False]),
            ("pattern_scope_leaks", "outside", "structure/10/binding/0/constraint/type", [448,449,False])):
            with self.subTest(fixture=key):
                candidate, _ = self.certificate(key)
                wire = candidate.wire()
                node, = [n for n in wire["nodes"] if address(n["path"]) == path]
                self.assertEqual(self.declaration(wire, name)["declared_type"], {"kind": "Annotation", "node": node["id"]})
                self.assertEqual(node["span"], dict(start_byte=span[0], end_byte=span[1], ghost=span[2]))

    def test_direct_annotations_and_genuine_unannotated_binders_are_distinct(self):
        for key, name, namespace in (("pattern_matrix", "y", "value"), ("pattern_matrix", "M", "module"),
                          ("pattern_matrix", "left", "record_label"), ("pattern_matrix", "right", "record_label"),
                          ("pattern_unpack_use", "value", "value")):
            candidate, _ = self.certificate(key)
            wire = candidate.wire()
            annotation = self.declaration(wire, name, namespace)["declared_type"]
            self.assertEqual(annotation["kind"], "Annotation")
            node, = [n for n in wire["nodes"] if n["id"] == annotation["node"]]
            self.assertTrue(node["constructor"].startswith("Ptyp_"))
        candidate, _ = self.certificate("pattern_additions")
        self.assertEqual(self.declaration(candidate.wire(), "whole")["declared_type"], {"kind": "Unannotated"})

    def test_false_unannotated_wrong_real_annotation_and_invented_annotation_are_rejected(self):
        positive, subject = self.certificate("pattern_additions")
        raw = positive.raw
        nodes = [n for n in positive.wire()["nodes"] if n["constructor"].startswith("Ptyp_")]
        correct = self.declaration(positive.wire(), "local")["declared_type"]
        wrong = next(n for n in nodes if n["id"] != correct.get("node"))
        for name, annotation in (("local", {"kind": "Unannotated"}),
                                 ("local", {"kind": "Annotation", "node": wrong["id"]}),
                                 ("whole", {"kind": "Annotation", "node": wrong["id"]})):
            with self.subTest(name=name, annotation=annotation):
                wire = positive.wire()
                self.declaration(wire, name)["declared_type"] = annotation
                mutant = strict_contract(relink(wire))
                before = mutant.raw
                self.assertEqual(check_source_certificate(self.authority, self.observations, mutant, subject),
                    Rejected("semantic", "PATTERN_DECLARATION_ANNOTATION", subject, decision_fact_id(subject, "inventory")))
                self.assertEqual(mutant.raw, before)
                self.assertEqual(positive.raw, raw)
                self.assertTrue(self.observations.unchanged())

    def test_frozen_annotation_association_is_checked_against_actual_parse(self):
        from pattern_controls import validate_pattern_facts
        facts = json.loads(self.authority.source("pattern_additions_decisions").data)
        next(d for d in facts["declarations"] if d["names"][0]["name"] == "local")["annotation"] = None
        with self.assertRaisesRegex(ValueError, "^PATTERN_ANNOTATION_ASSOCIATION$"):
            validate_pattern_facts(facts, self.observations.fixture("pattern_additions"),
                                   {n: json.loads(raw) for n, raw in self.observations.imports})

    def test_composite_annotations_do_not_become_component_types(self):
        from pattern_annotations import source_annotations
        with tempfile.TemporaryDirectory(prefix="h1-annotation-components-") as tmp:
            scratch = Path(tmp)
            source = scratch / "annotation_components.ml"
            source.write_text("let direct (x : int) = x\nlet constrained : int = 1\n"
                "let pair ((left, right) : int * int) = left, right\n"
                "let aliased (((a, b) as whole) : int * int) = a, b, whole\n"
                "let nested ((first : int), second) = first, second\n"
                "let identity : type t. t -> t = fun value -> value\n"
                "let coerced : int :> int = 1\n")
            observed = observe_source(compile_probe(scratch), source, scratch)
            annotations = source_annotations(observed["parse"])
            names = {n["name"]: (n["owner"], n["field"]) for n in observed["parse"]["names"] if n["role"] == "binding"}
            for name in ("x", "constrained", "whole", "first", "identity", "coerced"):
                self.assertIsNotNone(annotations[names[name]], name)
            for name in ("left", "right", "a", "b", "second", "t", "value", "pair", "aliased", "nested"):
                self.assertIsNone(annotations[names[name]], name)


if __name__ == "__main__":
    unittest.main()
