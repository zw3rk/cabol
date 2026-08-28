#!/usr/bin/env python3
"""Focused runtime tests for the C32 semantic authority and Karda boundary."""
import copy
import json
import subprocess
import sys
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
CHECKER = ROOT / "scripts/test/family/check_family_contract_coverage.py"
sys.path.insert(0, str(CHECKER.parent))
import check_family_contract_coverage as law


class CensusTests(unittest.TestCase):
    def run_cli(self, *args):
        return subprocess.run([sys.executable, str(CHECKER), *args], cwd=ROOT,
                              text=True, capture_output=True)

    def _semantic_abi(self, policy, semantic_variant, artifact_digest="a"):
        expectations = law.expected_semantic_outcomes()
        semantic = [
            {"id": sid,
             "observed": expectations[sid] == "success-unit",
             "artifact_digest": artifact_digest, "input_sha256": "0" * 64}
            for sid in law.required_semantic_ids(policy, semantic_variant)]
        abi = [
            {"id": aid, "observed": False,
             "artifact_digest": artifact_digest, "input_sha256": "0" * 64}
            for aid in law.required_abi_ids(semantic_variant)]
        return semantic, abi

    def case(self, case_id):
        return next(c for c in law.CASES if c.id == case_id)

    def tree(self, case_id):
        return law.materialize(self.case(case_id))

    def test_audit(self):
        result = self.run_cli("--audit")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("inventory=151", result.stdout)

    def test_exact_counts_and_outcomes(self):
        rows = law.semantic_rows()
        self.assertEqual(len(rows), 76)
        self.assertEqual({p: sum(row["policy"] == p for row in rows)
                          for p in law.POLICIES},
                         {"FC00": 3, "FC01": 10, "FC02": 8, "FC03": 8,
                          "FC04": 12, "FC05": 13, "FC06": 16, "FC07": 6})
        self.assertTrue(all(row["observed"] == row["expected"] for row in rows))
        abi = law.abi_rows()
        self.assertEqual(len(abi), 54)
        self.assertTrue(all(row["observed"] == "validator-failure" for row in abi))

    def test_every_base_is_an_evaluator_confirmed_accept(self):
        for spec in law.BASE_SPECS:
            raw = law.BASES[spec.base]
            self.assertEqual(law.evaluate(spec.policy, spec.variant, raw),
                             "success-unit", spec.base)

    def test_credentials_and_fc06_digest_are_ledger_shaped(self):
        self.assertEqual({len(v[1]) // 2 for v in law.CREDENTIALS.values()}, {28})
        datum = law.get(self.tree("fc06-claim-accept"), law.DATUM_PATH)
        self.assertEqual(datum[0], "c")
        fields = datum[2]
        self.assertEqual(len(fields[2][1]), 64)
        self.assertEqual(fields[2], law.B(law.HASHLOCK_HEX))
        self.assertEqual(law.HASHLOCK_HEX,
                         __import__("hashlib").sha256(law.PREIMAGE).hexdigest())

    def test_fc01_real_payment_and_noninterference(self):
        self.assertEqual(law.evaluate("FC01", "vesting-claim",
                                     self.tree("fc01-claim-payment-noninterference")),
                         "success-unit")
        payment = law.total_paid_to(self.tree("fc01-claim-payment-noninterference"),
                                    law.CREDENTIALS["ben"])
        self.assertNotEqual(payment, law.FC01_MIN_PAYMENT)
        self.assertEqual(law.evaluate("FC01", "vesting-refund",
                                     self.tree("fc01-refund-payment-noninterference")),
                         "success-unit")

    def test_fc02_uses_real_redeemer_and_owner_signer(self):
        self.assertEqual(law.evaluate("FC02", "hello-owner", self.tree("fc02-accept")),
                         "success-unit")
        for case_id in ("fc02-message-missing-bang", "fc02-message-extra-nul",
                        "fc02-message-wrong", "fc02-redeemer-wrong-data-shape",
                        "fc02-owner-signer"):
            self.assertEqual(law.evaluate("FC02", "hello-owner", self.tree(case_id)),
                             "validator-failure", case_id)

    def test_fc03_fixed_set_and_eight_signer_bound(self):
        for case_id in ("fc03-accept", "fc03-a1-a1-a2-accept",
                        "fc03-a1-a2-other-accept"):
            self.assertEqual(law.evaluate("FC03", "multisig-threshold",
                                          self.tree(case_id)), "success-unit")
        for case_id in ("fc03-a1-a1-reject", "fc03-a1-other-reject",
                        "fc03-one-reject", "fc03-none-reject",
                        "fc03-more-than-eight-reject"):
            self.assertEqual(law.evaluate("FC03", "multisig-threshold",
                                          self.tree(case_id)), "validator-failure")
        a3 = law.clone(law.BASES["FC03"])
        law.put(a3, law.SIGNERS_PATH,
                law.L(law.CREDENTIALS["a1"], law.CREDENTIALS["a3"]))
        self.assertEqual(law.evaluate("FC03", "multisig-threshold", a3), "success-unit")

    def test_fc04_authority_and_nested_value_are_real(self):
        self.assertEqual(law.evaluate("FC04", "nft-mint-one-shot",
                                     self.tree("fc04-accept")), "success-unit")
        for case_id in ("fc04-missing-authority", "fc04-duplicate-authority",
                        "fc04-mint-current-zero", "fc04-mint-current-extra-zero"):
            self.assertEqual(law.evaluate("FC04", "nft-mint-one-shot",
                                          self.tree(case_id)), "validator-failure")
        self.assertEqual(law.total_current_policy_tokens(self.tree("fc04-accept")), 1)

    def test_fc05_dispatch_and_paid_to_sum(self):
        for case_id in ("fc05-claim-accept", "fc05-cancel-accept"):
            self.assertEqual(law.evaluate("FC05", "vault-claim-cancel",
                                          self.tree(case_id)), "success-unit")
        for case_id in ("fc05-claim-wrong-signer", "fc05-claim-early",
                        "fc05-claim-underpayment", "fc05-cancel-wrong-custodian",
                        "fc05-unknown", "fc05-claim-wrong-arity",
                        "fc05-cancel-wrong-arity"):
            self.assertEqual(law.evaluate("FC05", "vault-claim-cancel",
                                          self.tree(case_id)), "validator-failure")
        self.assertEqual(law.total_paid_to(self.tree("fc05-claim-accept"),
                                           law.CREDENTIALS["ben"]), 40)

    def test_fc06_strict_refund_boundary_and_distinct_fields(self):
        self.assertEqual(law.evaluate("FC06", "htlc-claim", self.tree("fc06-claim-accept")),
                         "success-unit")
        self.assertEqual(law.evaluate("FC06", "htlc-refund", self.tree("fc06-refund-accept")),
                         "success-unit")
        for case_id in ("fc06-refund-lower-equal", "fc06-refund-lower-minus-one"):
            self.assertEqual(law.evaluate("FC06", "htlc-refund", self.tree(case_id)),
                             "validator-failure")
        datum = law.get(self.tree("fc06-claim-accept"), law.DATUM_PATH)[2]
        self.assertEqual([len(datum[i][1]) // 2 if datum[i][0] == "b" else datum[i][1]
                          for i in (0, 1, 2)], [28, 28, 32])

    def test_fc07_unused_fields_do_not_change_result(self):
        for case_id in ("fc07-accept", "fc07-wrong-redeemer",
                        "fc07-unrelated-txid-noninterference"):
            self.assertEqual(law.evaluate("FC07", "gift-simple", self.tree(case_id)),
                             "success-unit")
        for case_id in ("fc07-wrong-beneficiary", "fc07-wrong-signer",
                        "fc07-missing-signer"):
            self.assertEqual(law.evaluate("FC07", "gift-simple", self.tree(case_id)),
                             "validator-failure")
        unused_fee = law.clone(law.BASES["FC07"])
        law.put(unused_fee, law.txfield(3), law.I(99))
        self.assertEqual(law.evaluate("FC07", "gift-simple", unused_fee), "success-unit")

    def test_isolated_policy_conjunct_controls(self):
        for policy, variant, case_ids in law.CONJUNCT_CONTROLS:
            for case_id, expected in case_ids:
                self.assertEqual(law.evaluate(policy, variant, self.tree(case_id)),
                                 expected, case_id)

    def test_expected_flip_and_root_components_are_locked(self):
        rows = law.semantic_rows()
        original = law.semantic_root_for(rows, law.abi_rows())
        flipped = copy.deepcopy(rows)
        flipped[0]["expected"] = "validator-failure"
        self.assertNotEqual(original, law.semantic_root_for(flipped, law.abi_rows()))
        manifest = json.loads(law.MANIFEST.read_text())
        bad = copy.deepcopy(manifest)
        bad["semantic_assertion"]["semantic_root"] = "0" * 64
        with self.assertRaises(ValueError): law.check_semantic_lock(bad)

    def test_mutating_input_policy_constant_or_abi_transform_changes_lock(self):
        rows = law.semantic_rows()
        abi = law.abi_rows()
        root = law.semantic_root_for(rows, abi)
        changed = copy.deepcopy(rows)
        changed[0]["input_sha256"] = "f" * 64
        self.assertNotEqual(root, law.semantic_root_for(changed, abi))
        changed_abi = copy.deepcopy(abi)
        changed_abi[0]["transform"]["after"] = law.B("00")
        self.assertNotEqual(root, law.semantic_root_for(rows, changed_abi))
        changed_patch = copy.deepcopy(rows)
        changed_patch[4]["patch"]["after"] = law.I(998)
        self.assertNotEqual(root, law.semantic_root_for(changed_patch, abi))
        changed_observed = copy.deepcopy(rows)
        changed_observed[0]["observed"] = "validator-failure"
        self.assertNotEqual(root, law.semantic_root_for(changed_observed, abi))
        constants = copy.deepcopy(law.POLICIES)
        constants["FC03"]["constants"]["authorized_set"] = constants["FC03"]["constants"]["authorized_set"][:-1]
        self.assertNotEqual(law.policy_roots(), law.policy_roots(constants))
        self.assertNotEqual(root, law.semantic_root_for(rows, abi, constants))
        original_base = law.BASES["FC00"]
        try:
            law.BASES["FC00"] = law.clone(original_base)
            law.put(law.BASES["FC00"], law.DATUM_PATH, law.C(5))
            with self.assertRaises(ValueError): law.semantic_rows()
        finally:
            law.BASES["FC00"] = original_base

    def test_karda_statement_aware_classifier(self):
        table = [
            "TABLE x", "ROW x", "SCHEMA x", "THRESHOLD 2",
            "CONSTRAINT c", "ASSERT x IN TABLE", "SUM (amount)",
            "ASSERT \"ben\" IN SIGNERS extra",
        ]
        for source in table:
            self.assertTrue(law.is_karda_table("x.karda", source), source)
        self.assertFalse(law.is_karda_table("x.karda", 'ASSERT "ben" IN SIGNERS'))
        for source in ('# TABLE\n% ASSERT x\nASSERT "ben" IN SIGNERS',
                       '"TABLE ROW SCHEMA"', 'TABLETOP x',
                       'x ASSERT "ben" IN SIGNERS'):
            self.assertFalse(law.is_karda_table("x.karda", source), source)
        # R5: signer membership is vector syntax for ANY credential, and a
        # string literal's contents never decide the language route.
        for source in ('ASSERT "other" IN SIGNERS', 'ASSERT "cust" IN SIGNERS',
                       'ASSERT "TABLE ROW" IN SIGNERS'):
            self.assertFalse(law.is_karda_table("x.karda", source), source)
        self.assertTrue(law.is_karda_table("x.karda", 'ASSERT "ben" IN SIGNERS trailing'))
        self.assertFalse(law.is_karda_table("x.pascard", "TABLE x"))

    def test_data_rejects_invalid_nested_type(self):
        with self.assertRaises(ValueError): law.validate_data(["z", 0])
        with self.assertRaises(ValueError): law.validate_data(law.M((law.B("aa"), law.I(1)),
                                                                     (law.B("aa"), law.I(2))))

    def test_evaluator_normalizes_malformed_contexts_to_failure(self):
        self.assertEqual(law.evaluate("FC00", "always-accept", law.text_bytes("bad")),
                         "validator-failure")
        malformed = law.clone(law.BASES["FC00"])
        law.put(malformed, law.REDEEMER, law.text_bytes("still-data"))
        self.assertEqual(law.evaluate("FC00", "always-accept", malformed), "success-unit")
        malformed = law.clone(law.BASES["FC00"])
        law.put(malformed, law.txfield(1), law.M())
        self.assertEqual(law.evaluate("FC00", "always-accept", malformed), "validator-failure")

    def test_manifest_shape_and_compactness(self):
        manifest = json.loads(law.MANIFEST.read_text())
        self.assertNotIn("vector_rows", manifest)
        self.assertLess(len(law.MANIFEST.read_bytes()), 180000)
        # Raised from 3000 on 2026-08-18: the census grew by 16 source rows
        # when the cross-language shared corpus landed, at ~16 lines per row
        # in this one-value-per-line layout. Currently 3116. The guard is
        # here to stop the census bloating, not to freeze legitimate corpus
        # growth, so it tracks the corpus with margin rather than being removed.
        self.assertLessEqual(len(law.MANIFEST.read_text().splitlines()), 3600)

    def test_inventory_attacks(self):
        manifest = json.loads(law.MANIFEST.read_text())
        tracked = law.tracked_files()
        bad = copy.deepcopy(manifest)
        bad["source_rows"][0][1] = "examples/adabasic/not-a-real.abas"
        with self.assertRaises(ValueError): law.source_rows(bad, tracked)
        bad = copy.deepcopy(manifest)
        bad["reference_rows"][0][1] = "comparison/not-live.ak"
        with self.assertRaises(ValueError): law.aiken_rows(bad, tracked)

    def test_equality_and_level_attacks(self):
        manifest = json.loads(law.MANIFEST.read_text())
        src = law.source_rows(manifest, law.tracked_files())
        law.equality_check(manifest, src)
        bad = copy.deepcopy(manifest)
        if bad["equivalence_rows"]:
            bad["equivalence_rows"][0][3] = list(reversed(bad["equivalence_rows"][0][3]))
            with self.assertRaises(ValueError):
                law.equality_check(bad, src)
        self.assertEqual(law.derive_level({}, [], {}, {}, [])[0], "L0")
        root = {"source_root": "s", "policy_root": "p", "vector_root": "v",
                "artifact_digest": "a", "adapter_root": "d"}
        implementation = {"policy": "FC00", "language": "PasCard", "variant": "always-accept"}
        semantic, abi = self._semantic_abi("FC00", "always-accept")
        evidence = {"source_root": "s", "policy_root": "p", "vector_root": "v",
                    "review_verdict": "PASS", "reviewer": "independent", "source_bytes": [],
                    "parser_located": True, "checker_located": True, "artifact_digest": "a",
                    "adapter_root": "d", "results": [], "semantic_results": semantic,
                    "abi_results": abi, "l4_facts": {"publication": "receipt-last"}}
        level, reason = law.derive_level(
            implementation, [], evidence,
            {("FC00", "PasCard", "always-accept"): root}, [],
            declared_variant="always-accept",
            semantic_variant="always-accept")
        self.assertEqual(level, "L3")
        self.assertIn("invalid l4_facts schema", reason)
        evidence["l4_facts"] = {
            "schema": law.L4_FACTS_SCHEMA,
            "publication_input_root": "c" * 64,
            "reproducibility_root": "d" * 64,
            "route_enrolled": False,
            "publication_provenance": law.L4_FACTS_TRUSTED_PROVENANCE,
            "diagnostic": {
                "schema": law.DIAGNOSTIC_SCHEMA,
                "code": "PASC-E1001",
                "span": {"line_start": 1, "column_start": 1,
                         "line_end": 1, "column_end": 1},
            },
        }
        evidence["results"] = [
            {"id": "x", "observed": "accept", "expected": "accept",
             "artifact_digest": "a"},
        ]
        level, reason = law.derive_level(
            implementation, [], evidence,
            {("FC00", "PasCard", "always-accept"): root},
            [{"id": "x"}],
            declared_variant="always-accept",
            semantic_variant="always-accept")
        self.assertEqual(level, "L3")
        self.assertIn("route not enrolled", reason)
        synthetic_l4 = {
            "schema": law.L4_FACTS_SCHEMA,
            "publication_input_root": "a" * 64,
            "reproducibility_root": "b" * 64,
            "route_enrolled": True,
            "diagnostic": {
                "schema": law.DIAGNOSTIC_SCHEMA,
                "code": "PASC-E1001",
                "span": {"line_start": 1, "column_start": 1,
                         "line_end": 1, "column_end": 1},
            },
        }
        level, reason = law.derive_level(
            implementation, [], dict(evidence, l4_facts=synthetic_l4),
            {("FC00", "PasCard", "always-accept"): root},
            [{"id": "x", "observed": True, "expected": True,
              "artifact_digest": "a"}],
            declared_variant="always-accept",
            semantic_variant="always-accept")
        self.assertEqual(level, "L3")
        self.assertIn("synthetic l4_facts retired", reason)
        merged = law.merge_l4_facts_field({"l4_facts": {"old": True}, "x": 1}, {"new": True})
        self.assertEqual(merged, {"x": 1, "l4_facts": {"new": True}})
        self.assertEqual(
            law.merge_l4_facts_field(merged, {"new": True}),
            {"x": 1, "l4_facts": {"new": True}})
        with self.assertRaises(ValueError):
            law.loads_strict_json('{"l4_facts":1,"l4_facts":2}', "TEST")
        karda_evidence = {
            "source_root": "s", "policy_root": "p", "vector_root": "v",
            "review_verdict": "PASS", "reviewer": "independent", "source_bytes": [],
            "parser_located": True, "checker_located": True, "artifact_digest": "a",
            "adapter_root": "d",
            "results": [{"id": "x", "observed": True, "expected": True,
                         "artifact_digest": "a"}],
            "l4_facts": None,
        }
        level, reason = law.derive_level(
            {"policy": "FC00", "language": "Karda", "variant": "always-accept"},
            [], karda_evidence,
            {("FC00", "Karda", "always-accept"): root},
            [{"id": "x", "observed": True, "expected": True,
              "artifact_digest": "a"}],
            declared_variant="always-accept",
            semantic_variant="always-accept")
        self.assertEqual(level, "L2")
        self.assertEqual(reason, "semantic execution missing")
        manifest_path = law.MANIFEST
        original = manifest_path.read_bytes()
        try:
            mutated = json.loads(original)
            mutated["cell_rows"][0][2] = "L0"
            manifest_path.write_text(json.dumps(mutated, indent=2) + "\n")
            result = self.run_cli("--audit")
            self.assertEqual(result.returncode, 2)
            self.assertIn("AUDIT-ERROR", result.stdout)
            self.assertNotIn("EXPECTED-INCOMPLETE", result.stdout)
        finally:
            manifest_path.write_bytes(original)

    def test_review_ledger_overlay_binding(self):
        manifest = json.loads(law.MANIFEST.read_text())
        law.check_review_ledger_overlay(manifest)
        borrowed = {"FC01/PasCard/port": {"schema": law.L4_FACTS_SCHEMA,
                                          "route_enrolled": True}}
        overlay_path = law.OVERLAY
        original_overlay = overlay_path.read_bytes()
        original_review = law.REVIEW.read_bytes()
        try:
            overlay_path.write_text(json.dumps(borrowed) + "\n")
            with self.assertRaises(ValueError) as borrowed_err:
                law.load_l4_facts_overlay(manifest)
            self.assertIn("OVERLAY-UNDECLARED", str(borrowed_err.exception))
            review = json.loads(law.REVIEW.read_text())
            review["accepted"][0]["l4_facts"] = {"schema": law.L4_FACTS_SCHEMA}
            law.REVIEW.write_text(json.dumps(review) + "\n")
            overlay_path.write_text("{}\n")
            with self.assertRaises(ValueError) as ledger_err:
                law.check_review_ledger_overlay(manifest)
            self.assertIn("LEDGER-WITHOUT-OVERLAY", str(ledger_err.exception))
        finally:
            overlay_path.write_bytes(original_overlay)
            law.REVIEW.write_bytes(original_review)

    def test_semantic_variant_scopes_required_cases(self):
        claim_ids = law.required_semantic_ids("FC01", "vesting-claim")
        refund_ids = law.required_semantic_ids("FC01", "vesting-refund")
        self.assertTrue(claim_ids and refund_ids)
        self.assertEqual(claim_ids & refund_ids, set())
        self.assertEqual(law.semantic_variant_for("FC01", "claim"), "vesting-claim")
        self.assertEqual(law.semantic_variant_for("FC01", "refund"), "vesting-refund")

    def test_semantic_abi_promotion_mutants(self):
        """Each conjunct in derive_level must fail with a distinct reason."""
        root = {"source_root": "s", "policy_root": "p", "vector_root": "v",
                "artifact_digest": "a", "adapter_root": "d"}
        implementation = {"policy": "FC00", "language": "PasCard",
                          "variant": "always-accept"}
        accepted = {("FC00", "PasCard", "always-accept"): root}
        vectors = [{"id": "signed-late-paid", "observed": True,
                      "expected": True, "artifact_digest": "a"}]
        required = [{"id": "signed-late-paid"}]
        semantic, abi = self._semantic_abi("FC00", "always-accept")
        base = {
            "source_root": "s", "policy_root": "p", "vector_root": "v",
            "review_verdict": "PASS", "reviewer": "independent",
            "source_bytes": [], "parser_located": True, "checker_located": True,
            "artifact_digest": "a", "adapter_root": "d", "results": vectors,
        }

        level, reason = law.derive_level(
            implementation, [], base, accepted, required,
            declared_variant="always-accept", semantic_variant="always-accept")
        self.assertEqual((level, reason), ("L2", "semantic execution missing"))

        level, reason = law.derive_level(
            implementation, [], dict(base, semantic_results=[], abi_results=[]),
            accepted, required,
            declared_variant="always-accept", semantic_variant="always-accept")
        self.assertEqual((level, reason), ("L2", "semantic case set incomplete"))

        partial = semantic[:1]
        level, reason = law.derive_level(
            implementation, [], dict(base, semantic_results=partial, abi_results=abi),
            accepted, required,
            declared_variant="always-accept", semantic_variant="always-accept")
        self.assertEqual((level, reason), ("L2", "semantic case set incomplete"))

        wrong_sem = copy.deepcopy(semantic)
        wrong_sem[0] = dict(wrong_sem[0], observed=not wrong_sem[0]["observed"])
        level, reason = law.derive_level(
            implementation, [], dict(base, semantic_results=wrong_sem, abi_results=abi),
            accepted, required,
            declared_variant="always-accept", semantic_variant="always-accept")
        self.assertEqual(level, "L2")
        self.assertTrue(reason.startswith("semantic outcome mismatch ("))

        level, reason = law.derive_level(
            implementation, [], dict(base, semantic_results=semantic),
            accepted, required,
            declared_variant="always-accept", semantic_variant="always-accept")
        self.assertEqual((level, reason), ("L2", "abi execution missing"))

        wrong_abi = copy.deepcopy(abi)
        wrong_abi[0] = dict(wrong_abi[0], observed=True)
        level, reason = law.derive_level(
            implementation, [], dict(base, semantic_results=semantic,
                                     abi_results=wrong_abi),
            accepted, required,
            declared_variant="always-accept", semantic_variant="always-accept")
        self.assertEqual(level, "L2")
        self.assertTrue(reason.startswith("abi outcome mismatch ("))

    def test_live_fe_semantic_gaps_stay_demoted(self):
        """Executed FE gaps on FC01/FC02/FC07 must not be relabelled as L3."""
        manifest = json.loads(law.MANIFEST.read_text())
        rows, _ = law.promotion_rows(manifest)
        for policy in ("FC01", "FC02", "FC07"):
            policy_rows = [row for row in rows if row[0] == policy]
            self.assertTrue(policy_rows, f"missing promotion rows for {policy}")
            for row in policy_rows:
                self.assertNotEqual(row[4], "L3",
                                    f"{row} must not paper over FE semantic gaps")
                self.assertNotEqual(row[4], "L4", f"{row} must not reach L4")
            mismatches = [row for row in policy_rows
                          if row[4] == "L2"
                          and row[5].startswith("semantic outcome mismatch")]
            self.assertEqual(len(mismatches), len(policy_rows),
                             f"{policy} rows should demote on semantic mismatch")

    def test_completeness_honest_demotion(self):
        result = self.run_cli("--completeness")
        self.assertEqual(result.returncode, 1)
        self.assertIn("EXPECTED-INCOMPLETE", result.stdout)
        self.assertIn("L4=0", result.stdout)

    def test_generated_subprocess_contract(self):
        path = law.DOCS[0]
        original = path.read_bytes()
        try:
            path.write_bytes(original.replace(b"C32-GENERATED-BEGIN",
                                              b"C32-GENERATED-MUTATED", 1))
            result = self.run_cli("--check-generated")
            self.assertEqual(result.returncode, 2)
            self.assertIn("AUDIT-ERROR", result.stdout)
        finally:
            path.write_bytes(original)
        original = path.read_bytes()
        try:
            path.write_bytes(original.replace(b"CABOL family", b"CABOL mutated", 1))
            result = self.run_cli("--check-generated")
            self.assertEqual(result.returncode, 2)
            self.assertIn("AUDIT-ERROR", result.stdout)
        finally:
            path.write_bytes(original)


if __name__ == "__main__":
    unittest.main()
