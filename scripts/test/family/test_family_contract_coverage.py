#!/usr/bin/env python3
"""Focused runtime tests for the C32 semantic authority and Karda boundary."""
import copy
import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parents[3]
CHECKER = ROOT / "scripts/test/family/check_family_contract_coverage.py"
sys.path.insert(0, str(CHECKER.parent))
import check_family_contract_coverage as law


class CensusTests(unittest.TestCase):
    def run_cli(self, *args):
        return subprocess.run([sys.executable, str(CHECKER), *args], cwd=ROOT,
                              text=True, capture_output=True)

    def _semantic_abi(self, policy, semantic_variant, artifact_digest="a"):
        authority = law.frozen_authority()
        expectations = law.expected_semantic_outcomes()
        semantic = [
            {"id": sid,
             "observed": expectations[sid] == "success-unit",
             "artifact_digest": artifact_digest,
             "input_sha256": authority["by_id"][sid]["input_sha256"]}
            for sid in law.required_semantic_ids(policy, semantic_variant)]
        abi = [
            {"id": aid, "observed": False,
             "artifact_digest": artifact_digest,
             "input_sha256": authority["by_id"][aid]["input_sha256"]}
            for aid in law.required_abi_ids(semantic_variant)]
        return semantic, abi

    def _signed_review_root(self, semantic, abi, **extra):
        checker = law.current_semantic_root()
        root = {
            "source_root": "s", "policy_root": "p", "vector_root": "v",
            "artifact_digest": "a", "adapter_root": "d",
            "semantic_root": checker,
            "semantic_execution_root": law.execution_results_root(
                "cabol.family.semantic-execution", semantic),
            "abi_execution_root": law.execution_results_root(
                "cabol.family.abi-execution", abi),
        }
        root.update(extra)
        return root

    def case(self, case_id):
        return next(c for c in law.CASES if c.id == case_id)

    def tree(self, case_id):
        return law.materialize(self.case(case_id))

    def test_audit(self):
        result = self.run_cli("--audit")
        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)
        self.assertIn("inventory=165", result.stdout)

    def test_source_ids_are_stable(self):
        # B1 (lane-99 r33): census source ids are assigned once and never
        # renumbered. The committed map is the authority; the manifest must
        # agree with it row for row, and the cross-language oracle ids pinned
        # by test/karda/test_enrolled_bounds_purpose.ml must keep resolving
        # to the same enrolled paths.
        import json as _json
        id_map = _json.loads(law.SOURCE_ID_MAP.read_text())
        manifest = law.load_manifest()
        rows = manifest["source_rows"]
        self.assertEqual(len(rows), len(id_map))
        for row in rows:
            self.assertEqual(id_map[row[1]], row[0])
        self.assertEqual(
            {row[0] for row in rows}, set(id_map.values()))
        oracle = {
            "source-038": "examples/family/contracts/FC00-always-accept/karda/port.karda",
            "source-047": "examples/family/contracts/FC01-vesting/karda/claim.karda",
            "source-048": "examples/family/contracts/FC01-vesting/karda/port.karda",
            "source-049": "examples/family/contracts/FC01-vesting/karda/refund.karda",
            "source-056": "examples/family/contracts/FC02-hello-owner/karda/port.karda",
            "source-061": "examples/family/contracts/FC03-multisig-threshold/karda/port.karda",
            "source-066": "examples/family/contracts/FC04-nft-mint-one-shot/karda/port.karda",
            "source-077": "examples/family/contracts/FC05-vault-claim-cancel/karda/port.karda",
            "source-088": "examples/family/contracts/FC06-htlc-hashlock/karda/port.karda",
            "source-094": "examples/family/contracts/FC07-gift-simple/karda/port.karda",
        }
        for sid, path in oracle.items():
            self.assertEqual(id_map[path], sid)
        self.assertIn("inventory=160", result.stdout)
        self.assertIn("inventory=159", result.stdout)

    def test_exact_counts_and_outcomes(self):
        rows = law.semantic_rows()
        self.assertEqual(len(rows), 77)
        self.assertEqual({p: sum(row["policy"] == p for row in rows)
                          for p in law.POLICIES},
                         {"FC00": 3, "FC01": 10, "FC02": 8, "FC03": 8,
                          "FC04": 12, "FC05": 13, "FC06": 17, "FC07": 6})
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
        datum = law.get(self.tree("fc06-claim-accept"), law.V3_DATUM_PATH)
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

    def test_fc03_fc04_frozen_accepts_match_all_public_ports(self):
        """The exact frozen ledger bindings now accept in all four languages."""
        evidence = json.loads(law.EVIDENCE.read_text())
        for policy, case_id in (("FC03", "fc03-accept"), ("FC04", "fc04-accept")):
            observed = []
            for impl in evidence["implementations"]:
                if impl.get("policy") != policy:
                    continue
                for row in impl.get("semantic_results") or []:
                    if row.get("id") == case_id:
                        observed.append((impl["language"], row["observed"]))
            self.assertEqual(
                sorted(lang for lang, _ in observed),
                ["AdaBasic", "CardaLog", "Karda", "PasCard"],
                msg=case_id,
            )
            self.assertTrue(all(val is True for _, val in observed), msg=case_id)
            self.assertEqual(
                law.evaluate(
                    policy,
                    "multisig-threshold" if policy == "FC03" else "nft-mint-one-shot",
                    self.tree(case_id),
                ),
                "success-unit",
            )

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
        self.assertEqual(law.evaluate("FC06", "htlc-hashlock", self.tree("fc06-claim-accept")),
                         "success-unit")
        self.assertEqual(law.evaluate("FC06", "htlc-hashlock", self.tree("fc06-refund-accept")),
                         "success-unit")
        for case_id in ("fc06-refund-lower-equal", "fc06-refund-lower-minus-one"):
            self.assertEqual(law.evaluate("FC06", "htlc-hashlock", self.tree(case_id)),
                             "validator-failure")
        datum = law.get(self.tree("fc06-claim-accept"), law.V3_DATUM_PATH)[2]
        self.assertEqual([len(datum[i][1]) // 2 if datum[i][0] == "b" else datum[i][1]
                          for i in (0, 1, 2)], [28, 28, 32])

    def test_fc06_htlc_hashlock_required_semantic_ids_unite_claim_refund(self):
        ids = law.required_semantic_ids("FC06", "htlc-hashlock")
        expected = {c.id for c in law.CASES if c.policy == "FC06"}
        self.assertEqual(ids, expected)
        self.assertIn("fc06-claim-accept", ids)
        self.assertIn("fc06-refund-accept", ids)
        self.assertTrue(all(c.variant == "htlc-hashlock" for c in law.CASES if c.policy == "FC06"))
        # Legacy split variants cannot qualify: empty id sets and evaluator reject.
        self.assertEqual(law.required_semantic_ids("FC06", "htlc-claim"), set())
        self.assertEqual(law.required_semantic_ids("FC06", "htlc-refund"), set())
        claim = self.tree("fc06-claim-accept")
        refund = self.tree("fc06-refund-accept")
        self.assertEqual(law.evaluate("FC06", "htlc-claim", claim), "validator-failure")
        self.assertEqual(law.evaluate("FC06", "htlc-refund", refund), "validator-failure")
        self.assertEqual(law.evaluate("FC06", "htlc-hashlock", claim), "success-unit")
        self.assertEqual(law.evaluate("FC06", "htlc-hashlock", refund), "success-unit")

    def test_fc06_unknown_redeemer_action_is_frozen_and_executed(self):
        case_id = "fc06-unknown-action"
        case = self.case(case_id)
        self.assertEqual(case.expected, "validator-failure")
        self.assertIn(
            case_id, law.required_semantic_ids("FC06", "htlc-hashlock"))
        self.assertEqual(
            law.evaluate("FC06", "htlc-hashlock", self.tree(case_id)),
            "validator-failure")

        manifest = law.load_manifest()
        bindings = law.implementation_bindings(manifest)
        evidence = law.load_evidence()
        authority = law.frozen_authority()["by_id"][case_id]
        for language in ("PasCard", "AdaBasic", "Karda", "CardaLog"):
            with self.subTest(language=language):
                bound = bindings[("FC06", language, "htlc-hashlock")]
                dispatch_paths = {
                    binding["path"] for binding in bound
                    if binding["role"] == "action-dispatch"
                }
                self.assertEqual(len(dispatch_paths), 1)
                executed = [
                    row for row in evidence["implementations"]
                    if row["policy"] == "FC06"
                    and row["language"] == language
                    and row.get("source_path") in dispatch_paths
                ]
                self.assertEqual(len(executed), 1)
                results = [
                    row for row in executed[0]["semantic_results"]
                    if row["id"] == case_id
                ]
                self.assertEqual(len(results), 1)
                self.assertIs(results[0]["observed"], False)
                self.assertEqual(
                    results[0]["input_sha256"], authority["input_sha256"])

    def test_every_active_base_uses_one_canonical_v3_schema(self):
        nothing = law.maybe_nothing()
        spending_bases = {
            "FC00", "FC01-claim", "FC01-refund", "FC02", "FC03",
            "FC05-claim", "FC05-cancel", "FC06-claim", "FC06-refund",
            "FC07",
        }
        for spec in law.BASE_SPECS:
            base_name = spec.base
            with self.subTest(base=base_name):
                raw = law.BASES[base_name]
                tx, _redeemer, script = law.parse_context(raw)
                tx_fields = law.expect_constr(tx, 0, 16)
                lower_b, upper_b = law.expect_constr(tx_fields[7], 0, 2)
                self.assertEqual(law.expect_constr(lower_b, 0, 2)[1], law.C(1))
                self.assertEqual(law.expect_constr(upper_b, 0, 2)[1], law.C(0))
                self.assertEqual(tx_fields[14], nothing)
                self.assertEqual(tx_fields[15], nothing)
                resolved = []
                for tin in law.expect_list(tx_fields[0]):
                    resolved.append(law.expect_constr(tin, 0, 2)[1])
                resolved.extend(law.expect_list(tx_fields[2]))
                self.assertTrue(resolved)
                for out in resolved:
                    fields = law.expect_constr(out, 0, 4)
                    addr = law.expect_constr(fields[0], 0, 2)
                    self.assertEqual(addr[1], nothing)  # staking credential Maybe Nothing
                    self.assertEqual(fields[2], law.no_output_datum())
                    self.assertEqual(fields[3], nothing)  # reference script Maybe Nothing
                if base_name in spending_bases:
                    fields = law.expect_constr(script, 1, 2)
                    law.expect_constr(fields[0], 0, 2)
                    maybe = fields[1]
                    self.assertEqual(maybe[0:2], ["c", 0])  # Maybe Just
                    self.assertEqual(len(maybe[2]), 1)
                    self.assertEqual(law.get(raw, law.V3_DATUM_PATH)[0], "c")
                else:
                    fields = law.expect_constr(script, 0, 1)
                    law.expect_bytes(fields[0], 28)
        self.assertEqual(law.VECTOR_SCHEMA["script_context"]["spending"],
                         ["Constr", 1, ["TxOutRef", "Maybe Datum"]])
        self.assertNotIn("canonical_fc05_fc06_script_context", law.VECTOR_SCHEMA)
        self.assertNotIn("canonical_fc05_fc06_selectors", law.VECTOR_SCHEMA)
        self.assertEqual(law.VECTOR_SCHEMA["selectors"]["datum"],
                         law.V3_DATUM_PATH)

    def test_active_evaluator_rejects_retired_v3_encodings(self):
        canonical = law.BASES["FC05-claim"]
        datum = law.get(canonical, law.V3_DATUM_PATH)
        cases = (
            ("legacy ScriptInfo resolved TxOut", law.SCRIPTINFO,
             law.C(1, law.outref(),
                   law.C(0, law.address("other"), law.value(0),
                         law.C(0, datum), law.C(1)))),
            ("inverted interval closure", law.txfield(7),
             law.C(0, law.C(0, law.C(1, law.I(1000)), law.C(0)),
                   law.C(0, law.C(1, law.I(2000)), law.C(0)))),
            ("legacy OutputDatum wrapper",
             law.txfield(0) + (1, 0, 2, 1, 2, 2),
             law.C(0, law.C(0))),
            ("legacy treasury integer", law.txfield(14), law.I(0)),
        )
        for label, path, replacement in cases:
            with self.subTest(encoding=label):
                raw = law.clone(law.BASES["FC05-claim"])
                law.put(raw, path, replacement)
                self.assertEqual(
                    law.evaluate("FC05", "vault-claim-cancel", raw),
                    "validator-failure")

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
        manifest = law.load_manifest()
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
        manifest = law.load_manifest()
        self.assertNotIn("vector_rows", manifest)
        self.assertLess(len(law.MANIFEST.read_bytes()), 180000)
        # The census grows by about 16 lines for each source row in this
        # one-value-per-line layout. It currently owns 165 source rows. The guard is
        # one-value-per-line layout. It currently owns 160 source rows. The guard is
        # here to stop the census bloating, not to freeze legitimate corpus
        # growth, so it tracks the corpus with margin rather than being removed.
        self.assertLessEqual(len(law.MANIFEST.read_text().splitlines()), 3900)
        # one-value-per-line layout. It currently owns 159 source rows. The guard is
        self.assertLessEqual(len(law.MANIFEST.read_text().splitlines()), 3800)

    def test_inventory_attacks(self):
        manifest = law.load_manifest()
        tracked = law.tracked_files()
        src = law.source_rows(manifest, tracked)
        live = law.live_inventory_counts(manifest, src)
        self.assertEqual(live["source_total"], 165)
        self.assertEqual(live["implementation_total"], 40)
        self.assertEqual(live["frontend_by_language"], {
            "PasCard": 21, "AdaBasic": 20, "Karda": 15, "CardaLog": 15,
        })
        self.assertEqual(live["frontend_total"], 71)
        self.assertEqual(live["source_total"], 160)
            "PasCard": 15, "AdaBasic": 14, "Karda": 15, "CardaLog": 22,
        self.assertEqual(live["frontend_total"], 66)
        self.assertEqual(live["source_total"], 159)
            "PasCard": 15, "AdaBasic": 14, "Karda": 21, "CardaLog": 15,
        self.assertEqual(live["frontend_total"], 65)
        self.assertEqual(live["showcase_by_language"], {
            "PasCard": 45, "AdaBasic": 17, "Karda": 7, "CardaLog": 17,
        })
        stale_cache = copy.deepcopy(manifest)
        stale_cache["inventory_assertion"]["source_total"] = 999
        with self.assertRaisesRegex(ValueError, "INVENTORY-ASSERTION"):
            law.check_inventory_assertion(stale_cache, src)
        self.assertIn("total source rows: 165", law.report_text(stale_cache))
        self.assertIn("total source rows: 160", law.report_text(stale_cache))
        self.assertIn("total source rows: 159", law.report_text(stale_cache))
        self.assertNotIn("total source rows: 999", law.report_text(stale_cache))
        bad = copy.deepcopy(manifest)
        bad["source_rows"][0][1] = "examples/adabasic/not-a-real.abas"
        with self.assertRaises(ValueError): law.source_rows(bad, tracked)
        bad = copy.deepcopy(manifest)
        bad["reference_rows"][0][1] = "comparison/not-live.ak"
        with self.assertRaises(ValueError): law.aiken_rows(bad, tracked)

    def test_census_excludes_the_idiomatic_corpus_tree(self):
        tracked = [
            "examples/adabasic/sample.abas",
            "examples/corpus-idiomatic/cardano-2026-08-29/CU-001/CU-001.abas",
            "examples/corpus-idiomatic/cardano-2026-08-29/CU-001/CU-001.karda",
        ]
        self.assertEqual(law.source_paths(tracked), ["examples/adabasic/sample.abas"])

    def test_inventory_falls_back_in_a_clean_git_archive(self):
        with tempfile.TemporaryDirectory() as directory:
            root = Path(directory)
            files = [
                "examples/family/contracts/FC00-always-accept/pascard/port.pascard",
                "examples/adabasic/sample.abas",
                "examples/family/contracts/FC00-always-accept/CABOL.md",
                "examples/notes.txt",
                "comparison/reference.ak",
                "comparison/README.md",
            ]
            for relative in files:
                path = root / relative
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text(relative)
            unrelated = root / "_build/generated.karda"
            unrelated.parent.mkdir(parents=True)
            unrelated.write_text("not archive inventory")

            failure = subprocess.CalledProcessError(128, ["git", "ls-files", "-z"])
            with mock.patch.object(law, "ROOT", root), \
                 mock.patch.object(law.subprocess, "check_output", side_effect=failure):
                self.assertEqual(sorted(files), law.tracked_files())

    def test_implementation_source_topology_attacks(self):
        manifest = law.load_manifest()
        src = law.source_rows(manifest, law.tracked_files())

        def implementation(policy, language, variant):
            return next(row for row in manifest["implementation_rows"]
                        if row[:3] == [policy, language, variant])

        def source_id(policy, language=None, *, stem=None,
                      classification="frontend"):
            for path, row_language, _, _, row in src:
                if (language is None or row_language == language) \
                        and row[4] == classification \
                        and row[5] == policy \
                        and (stem is None or Path(path).stem == stem):
                    return row[0]
            self.fail(f"missing fixture source: {policy}/{language}/{stem}")

        law.check_implementation_source_topology(manifest, src)

        empty = copy.deepcopy(manifest)
        next(row for row in empty["implementation_rows"]
             if row[:3] == ["FC00", "PasCard", "always-accept"])[3] = []
        with self.assertRaisesRegex(ValueError, "IMPLEMENTATION-SOURCE-EMPTY"):
            law.check_implementation_source_topology(empty, src)

        wrong_policy = copy.deepcopy(manifest)
        next(row for row in wrong_policy["implementation_rows"]
             if row[:3] == ["FC00", "PasCard", "always-accept"])[3] = [[
                 source_id("FC01", "PasCard", stem="claim"), "primary"]]
        with self.assertRaisesRegex(ValueError, "IMPLEMENTATION-SOURCE-POLICY"):
            law.check_implementation_source_topology(wrong_policy, src)

        wrong_language = copy.deepcopy(manifest)
        next(row for row in wrong_language["implementation_rows"]
             if row[:3] == ["FC00", "PasCard", "always-accept"])[3] = [[
                 source_id("FC00", "AdaBasic", stem="port"), "primary"]]
        with self.assertRaisesRegex(ValueError, "IMPLEMENTATION-SOURCE-LANGUAGE"):
            law.check_implementation_source_topology(wrong_language, src)

        duplicate = copy.deepcopy(manifest)
        duplicate_row = next(row for row in duplicate["implementation_rows"]
                             if row[:3] == ["FC05", "PasCard",
                                           "vault-claim-cancel"])
        duplicate_row[3] = [implementation(
            "FC05", "PasCard", "vault-claim-cancel")[3][0]] * 2
        with self.assertRaisesRegex(ValueError, "IMPLEMENTATION-SOURCE-DUPLICATE"):
            law.check_implementation_source_topology(duplicate, src)

        wrong_role = copy.deepcopy(manifest)
        next(row for row in wrong_role["implementation_rows"]
             if row[:3] == ["FC00", "PasCard", "always-accept"])[3][0][1] = \
            "claim"
        with self.assertRaisesRegex(ValueError, "IMPLEMENTATION-SOURCE-ROLE"):
            law.check_implementation_source_topology(wrong_role, src)

        non_frontend = copy.deepcopy(manifest)
        next(row for row in non_frontend["implementation_rows"]
             if row[:3] == ["FC05", "PasCard", "vault-claim-cancel"])[3] = [[
                 source_id("FC05", classification="reference"),
                 "action-dispatch"]]
        with self.assertRaisesRegex(ValueError, "IMPLEMENTATION-SOURCE-CLASS"):
            law.check_implementation_source_topology(non_frontend, src)

        orphan = copy.deepcopy(manifest)
        next(row for row in orphan["implementation_rows"]
             if row[:3] == ["FC05", "PasCard", "vault-claim-cancel"])[3] = [[
                 source_id("FC05", "PasCard", stem="claim"),
                 "claim-support"]]
        with self.assertRaisesRegex(ValueError, "IMPLEMENTATION-SOURCE-DISPATCH"):
            law.check_implementation_source_topology(orphan, src)

    def test_fc06_requires_one_combined_action_dispatch_source(self):
        """Split claim/refund showcases cannot replace the frozen FC06 port."""
        manifest = law.load_manifest()
        bound = law.implementation_bindings(manifest)
        expected_paths = {
            "PasCard": "examples/family/contracts/FC06-htlc-hashlock/pascard/port.pascard",
            "AdaBasic": "examples/family/contracts/FC06-htlc-hashlock/adabasic/port.abas",
            "Karda": "examples/family/contracts/FC06-htlc-hashlock/karda/port.karda",
            "CardaLog": "examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog",
        }
        for language in ("PasCard", "AdaBasic", "Karda", "CardaLog"):
            with self.subTest(language=language):
                bindings = bound[("FC06", language, "htlc-hashlock")]
                dispatch = [binding for binding in bindings
                            if binding["role"] == "action-dispatch"]
                self.assertEqual(len(dispatch), 1)
                self.assertEqual(dispatch[0]["path"], expected_paths[language])
                self.assertIsNone(
                    law.required_topology_blocker("FC06", bindings))

                split_only = [binding for binding in bindings
                              if binding["role"] != "action-dispatch"]
                self.assertEqual(
                    law.required_topology_blocker("FC06", split_only),
                    "frozen FC06 action-dispatch source missing")

        cardalog = bound[("FC06", "CardaLog", "htlc-hashlock")]
        relabeled_split = [
            dict(binding, role=("action-dispatch"
                                if Path(binding["path"]).stem == "port"
                                else binding["role"]))
            for binding in cardalog
            if Path(binding["path"]).stem != "dispatch"
        ]
        self.assertEqual(
            law.required_topology_blocker("FC06", relabeled_split),
            "frozen FC06 action-dispatch source is not an enrolled combined route")

        duplicate_dispatch = [
            dict(binding, role=("action-dispatch"
                                if Path(binding["path"]).stem == "port"
                                else binding["role"]))
            for binding in cardalog
        ]
        self.assertEqual(
            law.required_topology_blocker("FC06", duplicate_dispatch),
            "frozen FC06 requires exactly one action-dispatch source")

        def mutate_cardalog_bindings(rewrite):
            mutated = copy.deepcopy(manifest)
            row = next(
                row for row in mutated["implementation_rows"]
                if row[:3] == ["FC06", "CardaLog", "htlc-hashlock"])
            row[3] = rewrite(row[3])
            return mutated

        relabeled_manifest = mutate_cardalog_bindings(
            lambda rows: [
                [source_id, ("action-dispatch"
                             if source_id == "source-093" else role)]
                for source_id, role in rows if source_id != "source-092"
            ])
        with self.assertRaisesRegex(
                ValueError,
                "IMPLEMENTATION-SOURCE-DISPATCH:FC06/CardaLog/htlc-hashlock"):
            law.check_implementation_source_topology(
                relabeled_manifest, law.source_rows(
                    relabeled_manifest, law.tracked_files()))

        duplicate_manifest = mutate_cardalog_bindings(
            lambda rows: [
                [source_id, ("action-dispatch"
                             if source_id == "source-093" else role)]
                for source_id, role in rows
            ])
        with self.assertRaisesRegex(
                ValueError,
                "IMPLEMENTATION-SOURCE-DISPATCH:FC06/CardaLog/htlc-hashlock"):
            law.check_implementation_source_topology(
                duplicate_manifest, law.source_rows(
                    duplicate_manifest, law.tracked_files()))

    def test_frozen_topology_roles_cap_promotion(self):
        manifest = law.load_manifest()
        bound = law.implementation_bindings(manifest)
        evidence = law.load_evidence()
        for policy, variant in (("FC05", "vault-claim-cancel"),
                                ("FC06", "htlc-hashlock")):
            for language in ("PasCard", "AdaBasic", "Karda", "CardaLog"):
                with self.subTest(policy=policy, language=language):
                    key = (policy, language, variant)
                    bindings = bound[key]
                    dispatch_paths = {
                        binding["path"] for binding in bindings
                        if binding["role"] == "action-dispatch"
                    }
                    self.assertEqual(len(dispatch_paths), 1)
                    found = law.evidence_for(
                        evidence, *key, {variant}, bindings)
                    self.assertEqual({row["source_path"] for row in found},
                                     dispatch_paths)
                    self.assertIsNone(
                        law.required_topology_blocker(policy, bindings))

        pascard_key = ("FC05", "PasCard", "vault-claim-cancel")
        pair_only = [binding for binding in bound[pascard_key]
                     if binding["role"] in
                     ("claim-support", "cancel-support")]
        pair_found = law.evidence_for(
            evidence, *pascard_key, {"vault-claim-cancel"}, pair_only)
        self.assertEqual({row["variant"] for row in pair_found},
                         {"claim", "cancel"})
        pair_blocker = law.required_topology_blocker("FC05", pair_only)
        self.assertEqual(
            law.apply_topology_cap("L4", "published", pair_blocker),
            ("L2", "frozen FC05 action-dispatch source missing"))

    def test_equality_and_level_attacks(self):
        manifest = law.load_manifest()
        src = law.source_rows(manifest, law.tracked_files())
        law.equality_check(manifest, src)
        bad = copy.deepcopy(manifest)
        if bad["equivalence_rows"]:
            bad["equivalence_rows"][0][3] = list(reversed(bad["equivalence_rows"][0][3]))
            with self.assertRaises(ValueError):
                law.equality_check(bad, src)
        self.assertEqual(law.derive_level({}, [], {}, {}, [])[0], "L0")
        implementation = {"policy": "FC00", "language": "PasCard", "variant": "always-accept"}
        semantic, abi = self._semantic_abi("FC00", "always-accept")
        checker_root = law.current_semantic_root()
        signed_root = self._signed_review_root(semantic, abi)
        evidence = {"source_root": "s", "policy_root": "p", "vector_root": "v",
                    "semantic_root": checker_root,
                    "review_verdict": "PASS", "reviewer": "independent", "source_bytes": [],
                    "parser_located": True, "checker_located": True, "artifact_digest": "a",
                    "adapter_root": "d", "results": [], "semantic_results": semantic,
                    "abi_results": abi, "l4_facts": {"publication": "receipt-last"}}
        level, reason = law.derive_level(
            implementation, [], evidence,
            {("FC00", "PasCard", "always-accept"): signed_root}, [],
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
            {("FC00", "PasCard", "always-accept"): signed_root},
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
            {("FC00", "PasCard", "always-accept"): signed_root},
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
        stale_root = {"source_root": "s", "policy_root": "p", "vector_root": "v",
                      "artifact_digest": "a", "adapter_root": "d"}
        karda_evidence = {
            "source_root": "s", "policy_root": "p", "vector_root": "v",
            "semantic_root": checker_root,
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
            {("FC00", "Karda", "always-accept"): stale_root},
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
            mutated["cell_rows"][0][2] = "L3"
            manifest_path.write_text(json.dumps(mutated, indent=2) + "\n")
            result = self.run_cli("--audit")
            self.assertEqual(result.returncode, 2)
            self.assertIn("AUDIT-ERROR", result.stdout)
            self.assertNotIn("EXPECTED-INCOMPLETE", result.stdout)
        finally:
            manifest_path.write_bytes(original)

    def test_review_ledger_overlay_binding(self):
        manifest = law.load_manifest()
        law.check_review_ledger_overlay(manifest)
        overlay_path = law.OVERLAY
        original_overlay = overlay_path.read_bytes()
        original_review = law.REVIEW.read_bytes()
        self.addCleanup(lambda: overlay_path.write_bytes(original_overlay))
        self.addCleanup(lambda: law.REVIEW.write_bytes(original_review))
        borrowed = {"FC01/PasCard/borrowed-variant": {"schema": law.L4_FACTS_SCHEMA,
                                                        "route_enrolled": True}}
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
        self.assertEqual(overlay_path.read_text().strip(), "{}")

    def test_semantic_variant_scopes_required_cases(self):
        claim_ids = law.required_semantic_ids("FC01", "vesting-claim")
        refund_ids = law.required_semantic_ids("FC01", "vesting-refund")
        self.assertTrue(claim_ids and refund_ids)
        self.assertEqual(claim_ids & refund_ids, set())
        self.assertEqual(law.semantic_variant_for("FC01", "claim"), "vesting-claim")
        self.assertEqual(law.semantic_variant_for("FC01", "refund"), "vesting-refund")

    def test_semantic_abi_promotion_mutants(self):
        """Each conjunct in derive_level must fail with a distinct reason."""
        implementation = {"policy": "FC00", "language": "PasCard",
                          "variant": "always-accept"}
        vectors = [{"id": "signed-late-paid", "observed": True,
                    "expected": True, "artifact_digest": "a"}]
        required = [{"id": "signed-late-paid"}]
        semantic, abi = self._semantic_abi("FC00", "always-accept")
        signed_root = self._signed_review_root(semantic, abi)
        accepted = {("FC00", "PasCard", "always-accept"): signed_root}
        checker_root = law.current_semantic_root()
        base = {
            "source_root": "s", "policy_root": "p", "vector_root": "v",
            "semantic_root": checker_root,
            "review_verdict": "PASS", "reviewer": "independent",
            "source_bytes": [], "parser_located": True, "checker_located": True,
            "artifact_digest": "a", "adapter_root": "d", "results": vectors,
        }

        level, reason = law.derive_level(
            implementation, [], base, accepted, required,
            declared_variant="always-accept", semantic_variant="always-accept")
        self.assertEqual((level, reason), ("L2", "semantic execution missing"))

        signed_empty = self._signed_review_root([], [])
        accepted_empty = {("FC00", "PasCard", "always-accept"): signed_empty}
        level, reason = law.derive_level(
            implementation, [], dict(base, semantic_results=[], abi_results=[]),
            accepted_empty, required,
            declared_variant="always-accept", semantic_variant="always-accept")
        self.assertEqual((level, reason), ("L2", "semantic case set incomplete"))

        partial = semantic[:1]
        signed_partial = self._signed_review_root(partial, abi)
        accepted_partial = {("FC00", "PasCard", "always-accept"): signed_partial}
        level, reason = law.derive_level(
            implementation, [], dict(base, semantic_results=partial, abi_results=abi),
            accepted_partial, required,
            declared_variant="always-accept", semantic_variant="always-accept")
        self.assertEqual((level, reason), ("L2", "semantic case set incomplete"))

        wrong_sem = copy.deepcopy(semantic)
        wrong_sem[0] = dict(wrong_sem[0], observed=not wrong_sem[0]["observed"])
        signed_wrong = self._signed_review_root(wrong_sem, abi)
        accepted_wrong = {("FC00", "PasCard", "always-accept"): signed_wrong}
        level, reason = law.derive_level(
            implementation, [], dict(base, semantic_results=wrong_sem, abi_results=abi),
            accepted_wrong, required,
            declared_variant="always-accept", semantic_variant="always-accept")
        self.assertEqual(level, "L2")
        self.assertTrue(reason.startswith("semantic outcome mismatch ("))

        bad_hash = copy.deepcopy(semantic)
        bad_hash[0] = dict(bad_hash[0], input_sha256="0" * 64)
        signed_bad = self._signed_review_root(bad_hash, abi)
        accepted_bad = {("FC00", "PasCard", "always-accept"): signed_bad}
        level, reason = law.derive_level(
            implementation, [], dict(base, semantic_results=bad_hash, abi_results=abi),
            accepted_bad, required,
            declared_variant="always-accept", semantic_variant="always-accept")
        self.assertEqual(level, "L2")
        self.assertTrue(reason.startswith("semantic input hash mismatch ("))

        level, reason = law.derive_level(
            implementation, [], dict(base, semantic_results=semantic),
            accepted, required,
            declared_variant="always-accept", semantic_variant="always-accept")
        self.assertEqual((level, reason), ("L2", "abi execution missing"))

        wrong_abi = copy.deepcopy(abi)
        wrong_abi[0] = dict(wrong_abi[0], observed=True)
        signed_abi_wrong = self._signed_review_root(semantic, wrong_abi)
        accepted_abi_wrong = {("FC00", "PasCard", "always-accept"): signed_abi_wrong}
        level, reason = law.derive_level(
            implementation, [], dict(base, semantic_results=semantic,
                                     abi_results=wrong_abi),
            accepted_abi_wrong, required,
            declared_variant="always-accept", semantic_variant="always-accept")
        self.assertEqual(level, "L2")
        self.assertTrue(reason.startswith("abi outcome mismatch ("))

        bad_root = dict(base, semantic_root="0" * 64)
        level, reason = law.derive_level(
            implementation, [], bad_root, accepted, required,
            declared_variant="always-accept", semantic_variant="always-accept")
        self.assertEqual((level, reason), ("L2", "semantic root mismatch"))

        signed_full = self._signed_review_root(semantic, abi)
        stale_sem_review = dict(signed_full)
        del stale_sem_review["semantic_root"]
        level, reason = law.derive_level(
            implementation, [], dict(base, semantic_results=semantic, abi_results=abi),
            {("FC00", "PasCard", "always-accept"): stale_sem_review},
            required, declared_variant="always-accept", semantic_variant="always-accept")
        self.assertEqual((level, reason), ("L2", "semantic evidence review missing"))

    def test_frozen_trust_boundary_mutants(self):
        authority = law.authority_frozen_cases()
        good = law.loads_strict_json(law.FROZEN_CASES.read_text(), "FROZEN")
        law.validate_frozen_cases(good)
        bad = copy.deepcopy(good)
        bad["semantic_root"] = "0" * 64
        with self.assertRaises(ValueError) as err:
            law.validate_frozen_cases(bad)
        self.assertIn("FROZEN-SEMANTIC-ROOT", str(err.exception))
        bad = copy.deepcopy(good)
        bad["semantic_cases"] = bad["semantic_cases"][:-1]
        with self.assertRaises(ValueError) as err:
            law.validate_frozen_cases(bad)
        self.assertIn("FROZEN-SEMANTIC_CASES-COUNT", str(err.exception))
        bad = copy.deepcopy(good)
        bad["semantic_cases"][0]["input_sha256"] = "0" * 64
        with self.assertRaises(ValueError) as err:
            law.validate_frozen_cases(bad)
        self.assertIn("FROZEN-CASE-MISMATCH", str(err.exception))
        dup = copy.deepcopy(good)
        dup["semantic_cases"][1]["id"] = dup["semantic_cases"][0]["id"]
        with self.assertRaises(ValueError) as err:
            law.validate_frozen_cases(dup)
        self.assertIn("FROZEN-DUPLICATE-ID", str(err.exception))
        self.assertEqual(
            law.execution_results_root("cabol.family.semantic-execution",
                                       [{"id": "x", "observed": True,
                                         "input_sha256": authority["semantic_cases"][0]["input_sha256"],
                                         "artifact_digest": "a"}]),
            law.execution_results_root("cabol.family.semantic-execution",
                                       [{"id": "x", "observed": True,
                                         "input_sha256": authority["semantic_cases"][0]["input_sha256"],
                                         "artifact_digest": "a"}]))

    def test_stale_reviews_cannot_authorize_l3(self):
        manifest = law.load_manifest()
        rows, _ = law.promotion_rows(manifest)
        self.assertTrue(rows)
        self.assertEqual({row[4] for row in rows}, {"L0"})
        reasons = {row[5] for row in rows}
        self.assertTrue(any("review" in reason for reason in reasons))
        self.assertIn("root mismatch", reasons)

    def test_declared_first_gates_match_derived_evidence(self):
        """Implementation and cell first_gate must equal evidence-derived gates.

        Pins the FC00/Karda cell mismatch: declared ``root mismatch`` while the
        sole always-accept implementation derives ``no accepted source review``.
        FC01 cells follow the primary ``port`` face, not claim/refund lexical
        order.
        """
        manifest = law.load_manifest()
        derived_impl = law.derived_implementation_gates(manifest)
        derived_cell = law.derived_cell_gates(manifest)
        self.assertEqual(
            derived_impl[("FC00", "Karda", "always-accept")],
            ("L0", "no accepted source review"),
        )
        self.assertEqual(
            derived_cell[("FC00", "Karda")],
            ("L0", "no accepted source review"),
        )
        self.assertEqual(
            law.primary_implementation_variant("FC01", "PasCard", manifest),
            "port",
        )
        self.assertEqual(
            derived_cell[("FC01", "PasCard")],
            ("L0", "no accepted source review"),
        )
        for row in manifest["implementation_rows"]:
            key = (row[0], row[1], row[2])
            self.assertEqual(
                (row[4], row[5]),
                derived_impl[key],
                msg=f"implementation first_gate drift at {key}",
            )
        for row in manifest["cell_rows"]:
            key = (row[0], row[1])
            self.assertEqual(
                (row[2], row[3]),
                derived_cell[key],
                msg=f"cell first_gate drift at {key}",
            )
        karda_fc00 = next(
            row for row in manifest["cell_rows"]
            if row[0] == "FC00" and row[1] == "Karda"
        )
        self.assertEqual(karda_fc00[3], "no accepted source review")

    def test_cell_primary_variant_prefers_port_over_claim_refund(self):
        """FC01 cell face is the port variant from manifest topology, not lex-min."""
        manifest = law.load_manifest()
        for language in ("PasCard", "AdaBasic", "Karda", "CardaLog"):
            self.assertEqual(
                law.primary_implementation_variant("FC01", language, manifest),
                "port",
            )
            self.assertEqual(
                law.primary_implementation_variant("FC00", language, manifest),
                "always-accept",
            )
        # Binding role ``primary`` selects the sole FC02 face.
        self.assertEqual(
            law.primary_implementation_variant("FC02", "PasCard", manifest),
            "hello-owner",
        )
        # Combined dispatcher is the FC05/FC06 cell face.
        self.assertEqual(
            law.primary_implementation_variant(
                "FC05", "PasCard", manifest),
            "vault-claim-cancel",
        )
        derived = law.derived_cell_gates(manifest)
        # Port's review gap, not claim's root mismatch.
        self.assertEqual(
            derived[("FC01", "PasCard")][1], "no accepted source review")
        claim = law.derived_implementation_gates(manifest)[
            ("FC01", "PasCard", "claim")]
        self.assertEqual(claim[1], "root mismatch")

    def test_audit_rejects_mutated_implementation_first_gate(self):
        """Public --audit must fail IMPLEMENTATION-GATE when one impl gate drifts."""
        manifest_path = law.MANIFEST
        original = manifest_path.read_bytes()
        self.addCleanup(lambda: manifest_path.write_bytes(original))
        mutated = json.loads(original)
        row = next(
            row for row in mutated["implementation_rows"]
            if row[:3] == ["FC00", "Karda", "always-accept"]
        )
        row[5] = "mutated-implementation-gate"
        manifest_path.write_text(json.dumps(mutated, indent=2) + "\n")
        script = (
            "set -o pipefail; "
            "python3 scripts/test/family/check_family_contract_coverage.py "
            "--audit 2>&1 | tee /tmp/ox-c08-impl-gate.out; "
            "exit ${PIPESTATUS[0]}"
        )
        completed = subprocess.run(
            ["bash", "-lc", script],
            cwd=str(law.ROOT),
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(completed.returncode, 2)
        combined = completed.stdout + completed.stderr
        self.assertIn("AUDIT-ERROR", combined)
        self.assertIn("IMPLEMENTATION-GATE", combined)
        self.assertIn("FC00", combined)
        self.assertIn("Karda", combined)

    def test_audit_rejects_mutated_cell_first_gate(self):
        """Public --audit must fail CELL-GATE when one cell gate drifts."""
        manifest_path = law.MANIFEST
        original = manifest_path.read_bytes()
        self.addCleanup(lambda: manifest_path.write_bytes(original))
        mutated = json.loads(original)
        row = next(
            row for row in mutated["cell_rows"]
            if row[0] == "FC00" and row[1] == "Karda"
        )
        row[3] = "mutated-cell-gate"
        manifest_path.write_text(json.dumps(mutated, indent=2) + "\n")
        script = (
            "set -o pipefail; "
            "python3 scripts/test/family/check_family_contract_coverage.py "
            "--audit 2>&1 | tee /tmp/ox-c08-cell-gate.out; "
            "exit ${PIPESTATUS[0]}"
        )
        completed = subprocess.run(
            ["bash", "-lc", script],
            cwd=str(law.ROOT),
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(completed.returncode, 2)
        combined = completed.stdout + completed.stderr
        self.assertIn("AUDIT-ERROR", combined)
        self.assertIn("CELL-GATE", combined)
        self.assertIn("FC00", combined)
        self.assertIn("Karda", combined)

    def test_audit_rejects_inflated_implementation_without_evidence(self):
        """With no cell_evidence, an L4 implementation claim must fail audit."""
        evidence_path = law.EVIDENCE
        manifest_path = law.MANIFEST
        original_manifest = manifest_path.read_bytes()
        original_evidence = evidence_path.read_bytes()
        hidden = evidence_path.with_suffix(".json.ox-c08-hidden")

        def restore():
            if hidden.exists():
                hidden.replace(evidence_path)
            elif not evidence_path.exists():
                evidence_path.write_bytes(original_evidence)
            manifest_path.write_bytes(original_manifest)

        self.addCleanup(restore)
        if evidence_path.exists():
            evidence_path.replace(hidden)
        mutated = json.loads(original_manifest)
        for row in mutated["cell_rows"]:
            row[2] = "L0"
            row[3] = "census-only"
        for row in mutated["implementation_rows"]:
            row[4] = "L0"
            row[5] = "census-only"
        inflated = next(
            row for row in mutated["implementation_rows"]
            if row[:3] == ["FC00", "Karda", "always-accept"]
        )
        inflated[4] = "L4"
        inflated[5] = "published"
        manifest_path.write_text(json.dumps(mutated, indent=2) + "\n")
        script = (
            "set -o pipefail; "
            "python3 scripts/test/family/check_family_contract_coverage.py "
            "--audit 2>&1 | tee /tmp/ox-c08-no-evidence-impl.out; "
            "exit ${PIPESTATUS[0]}"
        )
        completed = subprocess.run(
            ["bash", "-lc", script],
            cwd=str(law.ROOT),
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(completed.returncode, 2)
        combined = completed.stdout + completed.stderr
        self.assertIn("AUDIT-ERROR", combined)
        self.assertIn("IMPLEMENTATION-LEVEL", combined)
        self.assertIn("FC00", combined)
        self.assertIn("Karda", combined)

    def test_stale_semantic_review_blocks_l3_not_l2_route(self):
        """Missing semantic review roots cap at L2; they must not erase L2 route evidence."""
        implementation = {"policy": "FC00", "language": "PasCard",
                          "variant": "always-accept"}
        semantic, abi = self._semantic_abi("FC00", "always-accept")
        checker_root = law.current_semantic_root()
        stale_review = {
            "source_root": "s", "policy_root": "p", "vector_root": "v",
            "artifact_digest": "a", "adapter_root": "d",
        }
        evidence = {
            "source_root": "s", "policy_root": "p", "vector_root": "v",
            "semantic_root": checker_root,
            "review_verdict": "PASS", "reviewer": "independent",
            "source_bytes": [], "parser_located": True, "checker_located": True,
            "artifact_digest": "a", "adapter_root": "d",
            "results": [{"id": "signed-late-paid", "observed": True,
                         "expected": True, "artifact_digest": "a"}],
            "semantic_results": semantic, "abi_results": abi,
        }
        level, reason = law.derive_level(
            implementation, [], evidence,
            {("FC00", "PasCard", "always-accept"): stale_review},
            [{"id": "signed-late-paid"}],
            declared_variant="always-accept", semantic_variant="always-accept")
        self.assertEqual(level, "L2")
        self.assertEqual(reason, "semantic evidence review missing")

    def test_frozen_authority_cache_invalidates_on_mutation(self):
        authority = law.frozen_authority()
        good = law.loads_strict_json(law.FROZEN_CASES.read_text(), "FROZEN")
        bad = copy.deepcopy(good)
        bad["semantic_root"] = "0" * 64
        original = law.FROZEN_CASES.read_bytes()
        try:
            law.FROZEN_CASES.write_text(law.cjson(bad) + "\n")
            with self.assertRaises(ValueError) as err:
                law.frozen_authority()
            self.assertIn("FROZEN-SEMANTIC-ROOT", str(err.exception))
        finally:
            law.FROZEN_CASES.write_bytes(original)
        self.assertEqual(law.frozen_authority()["semantic_root"],
                         authority["semantic_root"])

    def test_live_fe_semantic_gaps_stay_demoted(self):
        """Executed FE gaps must remain visible at L2.

        The cells are not named here: they are the policies that have a
        recorded semantic mismatch in the live evidence.  The selector used to
        be FC01, FC02 and FC07 (mismatches recorded at b7c25c655); those were
        fixed on purpose and the evidence regenerated at 233e4386c, leaving
        FC05 and FC06.
        """
        evidence = law.load_evidence()
        expectations = law.expected_semantic_outcomes()
        gaps = {}
        for impl in evidence["implementations"]:
            for item in impl["semantic_results"]:
                observed = ("success-unit" if item["observed"]
                            else "validator-failure")
                if observed != expectations[item["id"]]:
                    gaps[impl["policy"]] = gaps.get(impl["policy"], 0) + 1
        self.assertGreater(sum(gaps.values()), 0,
                           "expected recorded FE semantic mismatches")
        manifest = law.load_manifest()
        for policy in gaps:
            for row in manifest["cell_rows"]:
                if row[0] == policy:
                    self.assertLessEqual(
                        law.LEVEL_ORDER.index(row[2]), law.LEVEL_ORDER.index("L2"),
                        f"{policy}/{row[1]} has a recorded mismatch but is declared above L2")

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
