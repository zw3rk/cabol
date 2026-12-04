#!/usr/bin/env python3
"""Private qualification joins; neutral fixtures never grant review approval."""
import copy
import contextlib
import io
import json
import tempfile
import unittest
from pathlib import Path
from unittest import mock

import check_family_contract_coverage as law
import test_family_contract_coverage as existing_tests


class QualificationJoinTests(unittest.TestCase):
    def setUp(self):
        self.manifest = law.load_manifest()
        sources = {row[0]: row[1] for row in self.manifest["source_rows"]}
        self.overlay = {}
        self.entries = []
        for policy, language, variant, bindings, *_ in self.manifest["implementation_rows"]:
            selected = bindings[0] if len(bindings) == 1 else next(
                binding for binding in bindings if binding[1] == "action-dispatch")
            path = sources[selected[0]]
            facts = {"neutral_join_fixture": [policy, language, variant]}
            self.overlay[f"{policy}/{language}/{variant}"] = facts
            self.entries.append({"policy": policy, "language": language,
                                 "variant": Path(path).stem, "l4_facts": facts})

    def check_join(self, entries=None, overlay=None, manifest=None):
        with tempfile.TemporaryDirectory() as directory:
            review = Path(directory) / "review.json"
            facts = Path(directory) / "overlay.json"
            review.write_text(json.dumps({"schema": "cabol.family.cell_review/1",
                                          "accepted": self.entries if entries is None else entries}))
            facts.write_text(json.dumps(self.overlay if overlay is None else overlay))
            with mock.patch.object(law, "REVIEW", review), mock.patch.object(law, "OVERLAY", facts):
                law.check_review_ledger_overlay(self.manifest if manifest is None else manifest)

    def test_all_forty_declared_routes_join_selected_source_keys(self):
        self.assertEqual(len(self.entries), 40)
        self.assertEqual(len({(x["policy"], x["language"], x["variant"])
                              for x in self.entries}), 40)
        self.assertEqual(self.entries[0]["variant"], "port")
        self.assertIn("FC00/PasCard/always-accept", self.overlay)
        self.check_join()

    def test_manifest_wrong_source_language_role_and_duplicate_fail(self):
        for mutation in ("language", "role", "duplicate", "route"):
            with self.subTest(mutation=mutation):
                manifest = copy.deepcopy(self.manifest)
                if mutation == "language":
                    manifest["implementation_rows"][0][3] = manifest["implementation_rows"][1][3]
                elif mutation == "role":
                    manifest["implementation_rows"][0][3][0][1] = "claim-support"
                elif mutation == "duplicate":
                    manifest["implementation_rows"][0][3] *= 2
                else:
                    manifest["implementation_rows"][0][2] = "forged"
                with self.assertRaises(ValueError):
                    self.check_join(manifest=manifest)

    def test_dispatch_support_cannot_substitute_for_selected_source(self):
        for policy in ("FC05", "FC06"):
            entries = copy.deepcopy(self.entries)
            selected = next(row for row in entries
                            if row["policy"] == policy and row["language"] == "CardaLog")
            self.assertEqual(selected["variant"], "dispatch")
            selected["variant"] = "claim"
            with self.assertRaises(ValueError):
                self.check_join(entries=entries)

    def test_missing_extra_duplicate_and_conflicting_facts_fail(self):
        for mutation in ("missing", "extra", "duplicate", "conflict", "duplicate_without_facts"):
            with self.subTest(mutation=mutation):
                entries = copy.deepcopy(self.entries)
                if mutation == "missing":
                    entries.pop()
                elif mutation == "extra":
                    entries.append({"policy": "FC99", "language": "PasCard",
                                    "variant": "port", "l4_facts": {}})
                elif mutation == "duplicate":
                    entries.append(copy.deepcopy(entries[0]))
                elif mutation == "conflict":
                    entries[0]["l4_facts"] = {"different": True}
                else:
                    extra = {key: value for key, value in entries[0].items()
                             if key != "l4_facts"}
                    entries = [extra, extra] + entries[1:]
                with self.assertRaises(ValueError):
                    self.check_join(entries=entries)

    def test_strict_json_rejects_duplicates_and_nonfinite_numbers(self):
        self.assertEqual(law.loads_strict_json('{"x":{"y":1}}', "TEST"), {"x": {"y": 1}})
        for text in ('{"x":1,"x":2}', '{"x":{"l4_facts":{},"l4_facts":{}}}',
                     '{"x":NaN}', '{"x":Infinity}', '{"x":-Infinity}'):
            with self.subTest(text=text), self.assertRaises(ValueError):
                law.loads_strict_json(text, "TEST")

    def test_fc01_source_routes_use_frozen_abi_variant(self):
        # Reuse the existing in-memory review fixtures only to reach the ABI
        # gate. No row is written or offered as actual qualifying evidence.
        helper = existing_tests.CensusTests()
        for policy, stem, declared, semantic_variant in (
                ("FC00", "port", "always-accept", "always-accept"),
                ("FC01", "claim", "claim", "vesting-claim"),
                ("FC01", "port", "port", "vesting-claim"),
                ("FC01", "refund", "refund", "vesting-refund")):
            with self.subTest(policy=policy, stem=stem):
                semantic, abi = helper._semantic_abi(policy, semantic_variant)
                signed = helper._signed_review_root(semantic, abi)
                evidence = dict(signed, source_bytes=[], parser_located=True,
                                checker_located=True, results=[],
                                review_verdict="PASS", reviewer="independent-test-fixture",
                                semantic_results=semantic, abi_results=abi)
                implementation = {"policy": policy, "language": "PasCard", "variant": stem}
                roots = {(policy, "PasCard", stem): signed}

                def derive(value):
                    return law.derive_level(implementation, [], value, roots, [],
                                            declared_variant=declared,
                                            semantic_variant=semantic_variant)

                self.assertEqual(derive(evidence), ("L3", "publication facts missing"))
                self.assertEqual(derive(dict(evidence, abi_results=abi[:-1])),
                                 ("L2", "abi case set incomplete"))
                wrong = [dict(row, observed=True) for row in abi]
                level, reason = derive(dict(evidence, abi_results=wrong))
                self.assertEqual(level, "L2")
                self.assertTrue(reason.startswith("abi outcome mismatch"), reason)
                if policy == "FC01":
                    for wrong_route in ("forged", "claim" if stem == "refund" else "refund"):
                        self.assertEqual(law.derive_level(
                            implementation, [], evidence, roots, [],
                            declared_variant=wrong_route,
                            semantic_variant=semantic_variant),
                            ("L2", "abi case set incomplete"))

    def test_json_float_overflow_is_rejected(self):
        self.assertEqual(law.loads_strict_json('{"x":[1.25,-2.5,1e100]}', "TEST"),
                         {"x": [1.25, -2.5, 1e100]})
        for text in ('{"x":1e999}', '{"x":-1e999}', '[{"x":[1e999]}]',
                     '[{"x":1,"\\u0078":2}]'):
            with self.subTest(text=text), self.assertRaises(ValueError):
                law.loads_strict_json(text, "TEST")

    def promotion_fixture(self, stem):
        # Complete route census with an isolated neutral FC01 review fixture.
        # No fixture is persisted as evidence or offered for acceptance.
        evidence = law.loads_strict_json(law.EVIDENCE.read_text(), "FIXTURE")
        source = next(row for row in evidence["implementations"]
                      if (row["policy"], row["language"], row["variant"])
                      == ("FC01", "PasCard", stem))
        helper = existing_tests.CensusTests()
        semantic_variant = "vesting-refund" if stem == "refund" else "vesting-claim"
        semantic, abi = helper._semantic_abi("FC01", semantic_variant)
        signed = helper._signed_review_root(semantic, abi)
        source.update(signed, source_bytes=[], parser_located=True, checker_located=True,
                      semantic_results=semantic, abi_results=abi,
                      results=[{"id": name, "observed": expected, "artifact_digest": "a"}
                               for name, expected in law.CELL_EXPECTATIONS[("FC01", stem)].items()])
        accepted = {("FC01", "PasCard", stem): dict(signed, review_verdict="PASS",
                                                    reviewer="independent-test-fixture")}
        return evidence, accepted, source

    def test_fc01_abi_identity_through_real_promotion_path(self):
        for stem in ("claim", "port", "refund"):
            evidence, accepted, source = self.promotion_fixture(stem)
            original = copy.deepcopy(source["abi_results"])
            for mutation in (None, "missing", "duplicate", "wrong-action", "wrong-outcome"):
                source["abi_results"] = copy.deepcopy(original)
                if mutation == "missing":
                    source["abi_results"].pop()
                elif mutation == "duplicate":
                    source["abi_results"].append(source["abi_results"][0])
                elif mutation == "wrong-action":
                    for row in source["abi_results"]:
                        row["id"] = row["id"].replace("vesting-claim", "vesting-refund") if stem != "refund" else row["id"].replace("vesting-refund", "vesting-claim")
                elif mutation == "wrong-outcome":
                    source["abi_results"][0]["observed"] = not source["abi_results"][0]["observed"]
                with self.subTest(stem=stem, mutation=mutation), \
                        mock.patch.object(law, "load_evidence", return_value=evidence), \
                        mock.patch.object(law, "load_accepted_roots", return_value=accepted):
                    rows, _ = law.promotion_rows(self.manifest)
                    result = next(row for row in rows if row[:3] == ("FC01", "PasCard", stem))
                self.assertEqual(result[4], "L3" if mutation is None else "L2", result)
                if mutation is None:
                    self.assertEqual(result[5], "publication facts missing")

    def test_promotion_rejects_wrong_manifest_role_before_review(self):
        evidence, accepted, _ = self.promotion_fixture("claim")
        manifest = copy.deepcopy(self.manifest)
        target = next(row for row in manifest["implementation_rows"]
                      if row[:3] == ["FC01", "PasCard", "claim"])
        target[3][0][1] = "refund"
        with mock.patch.object(law, "load_evidence", return_value=evidence), \
                mock.patch.object(law, "load_accepted_roots", return_value=accepted), \
                self.assertRaisesRegex(ValueError, "IMPLEMENTATION-SOURCE-ROLE"):
            law.promotion_rows(manifest)

    def test_completion_requires_exact_forty_routes(self):
        # Isolate the final set predicate; these mocked derived rows are not
        # evidence records and never bypass the real audit outside this test.
        complete = [tuple(row[:3]) + ("L4", "L4", "test-only")
                    for row in self.manifest["implementation_rows"]]
        mutations = [([], 1), (complete[:-1], 1),
                     (complete[:-1] + [complete[0]], 1),
                     (complete + [complete[0]], 1),
                     ([tuple(complete[0][:4]) + ("L3", "missing")]
                      + complete[1:], 1), (complete, 0)]
        for rows, expected in mutations:
            with self.subTest(count=len(rows), expected=expected), \
                    mock.patch.object(law, "audit", return_value=0), \
                    mock.patch.object(law, "load_manifest", return_value=self.manifest), \
                    mock.patch.object(law, "promotion_rows", return_value=(rows, [])), \
                    contextlib.redirect_stdout(io.StringIO()) as stdout:
                self.assertEqual(law.completeness(), expected)
                self.assertIn("EXPECTED-COMPLETE:" if expected == 0
                              else "EXPECTED-INCOMPLETE:", stdout.getvalue())


if __name__ == "__main__":
    unittest.main()
