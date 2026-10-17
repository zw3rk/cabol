"""Region attribution: classifier vectors and aggregation on known costs.

The aggregation tests hand-build trace dicts in the shape
``src/tools/cost_trace`` emits, with hand-computed region totals:
CEK steps cost 16000 cpu / 100 mem each (startup 100/100) under the
pinned parameters, and the builtin totals below are the exact pinned
model values for the stated argument sizes.
"""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from cost.costmodel import CostModel  # noqa: E402
from cost import regions  # noqa: E402

MODEL = CostModel()


def trace(steps_by_scope, builtins, stacks):
    steps = {}
    for kinds in steps_by_scope.values():
        for kind, count in kinds.items():
            steps[kind] = steps.get(kind, 0) + count
    return {
        "outcome": "unit",
        "steps": steps,
        "steps_by_scope": steps_by_scope,
        "scope_stacks": stacks,
        "builtins": builtins,
        "budget_used": 0,
    }


class DecodeNameTest(unittest.TestCase):
    def test_hex_runs_decode(self):
        self.assertEqual(
            regions.decode_name("a4g_x73x69x67x6ex65x72_0_1"), "a4g_signer_0_1"
        )

    def test_plain_lowercased(self):
        self.assertEqual(regions.decode_name("UPPER:TX_INFO"), "upper:tx_info")


class ClassifyFrameTest(unittest.TestCase):
    def test_context_markers(self):
        for name in ("v3_ctx_pair", "v3_si_0", "Context_0",
                     "redeemer_constr_tag"):
            self.assertEqual(regions.classify_frame(name), "context_decode",
                             name)

    def test_outputs_list_is_value_region(self):
        # Walking the outputs list reads the value-carrying structure,
        # mirroring script-context_signatories -> signatory_walk.
        self.assertEqual(
            regions.classify_frame("script-context_outputs_0_1"),
            "value_mint",
        )

    def test_datum_markers(self):
        for name in ("datum_bind_0_1", "v3_dt_field",
                     "adabasic-context-claim_datum-beneficiary_datum_bind"):
            self.assertEqual(regions.classify_frame(name), "datum_decode",
                             name)

    def test_signatory_markers(self):
        for name in ("sig_expected", "sig_present", "sig_list",
                     "signer_signer_equal", "pascard.v2.claim.signer_bytes"):
            self.assertEqual(regions.classify_frame(name), "signatory_walk",
                             name)

    def test_validity_markers(self):
        for name in ("ta_bound", "ta_ctx_pair", "v3_iv_lower",
                     "validity_range_tag"):
            self.assertEqual(regions.classify_frame(name), "validity_check",
                             name)

    def test_value_markers(self):
        for name in ("mint1_matches", "lovelace_amount", "v3_mint_tag",
                     "mint-under-current_quantity_ok"):
            self.assertEqual(regions.classify_frame(name), "value_mint",
                             name)

    def test_logic_markers(self):
        for name in ("hash_bound_sha2_256_equal", "htlc_claim_guard",
                     "vesting_deadline_ok"):
            self.assertEqual(regions.classify_frame(name), "program_logic",
                             name)

    def test_source_beats_use(self):
        # Regions are data-source-rooted: a datum signer pipeline is
        # datum_decode, not signatory_walk.
        self.assertEqual(
            regions.classify_frame("datum-signer_signer_bytes"),
            "datum_decode",
        )

    def test_glue_is_transparent(self):
        for name in ("v3_shape_tail_80", "v3_x_tag", "link_record_pair",
                     "choose_data_case_3", "z1_40790", "sr27_24202",
                     "a4g12_24386", "<anon>", "<top>"):
            self.assertIsNone(regions.classify_frame(name), name)

    def test_composite_prefix_not_transparent(self):
        # a4g_<lang>-... composites carry region signal; only the
        # opaque numbered a4g12_... form is glue.
        self.assertEqual(
            regions.classify_frame("a4g_adabasic-context-claim_ctx_pair"),
            "context_decode",
        )


class ResolveScopeTest(unittest.TestCase):
    def test_innermost_meaningful_wins(self):
        stack = ["z15_40797", "z13_40796",
                 "a4g_pascard-claim_datum-shape_datum_is_null_0_41114",
                 "Context_0"]
        region, decider = regions.resolve_scope(stack)
        self.assertEqual(region, "datum_decode")
        self.assertIn("datum", decider)

    def test_opaque_chain_falls_to_context_root(self):
        region, decider = regions.resolve_scope(
            ["z3_40791", "z1_40790", "context_0"])
        self.assertEqual((region, decider), ("context_decode", "context_0"))

    def test_unmatched_is_other(self):
        self.assertEqual(regions.resolve_scope(["qq_1", "<top>"]),
                         ("other", "<none>"))


class AttributeTraceTest(unittest.TestCase):
    def test_known_cost_split(self):
        # 3 apply steps in a datum scope (3*16000=48000 cpu, 300 mem),
        # 2 var steps in a context scope (32000/200), one
        # equalsInteger(1 limb,1 limb): cpu 172 apart from steps?
        # pinned model: equalsInteger min_size cpu 1399? compute below
        # via the model itself is circular; instead assert structure:
        # region totals equal scope sums, shares sum to 100, residual 0.
        t = trace(
            {"datum_bind_0_1": {"apply": 3}, "Context_0": {"var": 2}},
            [{"name": "equalsInteger",
              "sizes": [{"int": "5"}, {"int": "7"}],
              "scope": ["sig_expected", "sig_list"]}],
            {"datum_bind_0_1": ["datum_bind_0_1", "Context_0"],
             "Context_0": ["Context_0"]},
        )
        attr = regions.attribute_trace(t, MODEL)
        self.assertEqual(attr["residual"], (0, 0))
        regions_total_cpu = sum(d["cpu"] for d in attr["regions"].values())
        self.assertEqual(regions_total_cpu, attr["total"][0])
        # datum scope holds exactly its 3 steps; nothing else lands there.
        self.assertEqual(attr["regions"]["datum_decode"]["cpu"], 48000)
        self.assertEqual(attr["regions"]["datum_decode"]["mem"], 300)
        self.assertEqual(attr["regions"]["context_decode"]["cpu"], 32000)
        # the comparison sits in the signatory stack.
        self.assertEqual(attr["scope_deciders"]["Context_0"], "Context_0")
        self.assertGreater(attr["regions"]["signatory_walk"]["cpu"], 0)
        pct = sum(d["cpu_pct"] for d in attr["regions"].values())
        self.assertAlmostEqual(pct, 100.0, places=6)

    def test_logic_builtin_override(self):
        # sha2_256 hosted in a signer scope still counts as logic.
        t = trace(
            {},
            [{"name": "sha2_256", "sizes": [{"len": 32}],
              "scope": ["signer_signer_equal", "sig_list"]}],
            {},
        )
        attr = regions.attribute_trace(t, MODEL)
        self.assertGreater(attr["regions"]["program_logic"]["cpu"], 0)
        self.assertEqual(attr["regions"]["signatory_walk"]["cpu"], 0)
        # Pinned sha2_256 over 32 bytes = 4 words: the observed vector in
        # test_costmodel (409104/404 total) minus its 3 steps + startup
        # (48100/400) leaves builtin 361004/4.
        self.assertEqual(attr["regions"]["program_logic"]["cpu"], 361004)
        self.assertEqual(attr["regions"]["program_logic"]["mem"], 4)

    def test_builtin_totals_aggregate_every_call_before_ranking(self):
        # Five cheap tailList calls (5*81663=408315 cpu) outrank one
        # costly sha2_256 over 32 bytes (361004 cpu) in the aggregate
        # ranking, while the individual-call ranking still leads with
        # the single sha2_256 call. A truncated individual-call list
        # would report the ranking backwards.
        cheap = {"name": "tailList", "sizes": [None],
                 "scope": ["datum_bind_0_1"]}
        costly = {"name": "sha2_256", "sizes": [{"len": 32}],
                  "scope": ["datum_bind_0_1"]}
        t = trace(
            {},
            [dict(cheap) for _ in range(5)] + [costly],
            {"datum_bind_0_1": ["datum_bind_0_1"]},
        )
        attr = regions.attribute_trace(t, MODEL)
        totals = attr["builtin_totals"]
        self.assertEqual(totals["tailList"]["count"], 5)
        self.assertEqual(totals["sha2_256"]["count"], 1)
        self.assertEqual(totals["tailList"]["cpu"], 5 * 81663)
        self.assertEqual(totals["sha2_256"]["cpu"], 361004)
        self.assertEqual(attr["top_builtin_totals_cpu"][0][1], "tailList")
        self.assertEqual(attr["top_builtins_cpu"][0][1], "sha2_256")

    def test_startup_lands_in_other(self):
        attr = regions.attribute_trace(
            trace({}, [], {}), MODEL)
        self.assertEqual(
            (attr["regions"]["other"]["cpu"],
             attr["regions"]["other"]["mem"]), (100, 100))
        self.assertEqual(attr["residual"], (0, 0))


class UplcMapTest(unittest.TestCase):
    def test_vlq_vectors(self):
        self.assertEqual(regions._vlq_values("A"), [0])
        self.assertEqual(regions._vlq_values("C"), [1])
        self.assertEqual(regions._vlq_values("D"), [-1])
        self.assertEqual(regions._vlq_values("AAAA"), [0, 0, 0, 0])
        self.assertEqual(regions._vlq_values("gB"), [16])

    def test_real_map_parses(self):
        path = (Path(__file__).resolve().parents[3]
                / "lode/critical-review/four-language-post-l4-audit-2026-08-28"
                / "m1-construction-native-red/nested-native/6cd"
                / "nested-if.uplc.map")
        if not path.exists():
            self.skipTest("audit map not checked out")
        uplc_map = regions.load_uplc_map(str(path))
        self.assertEqual(len(uplc_map["sources"]), 1)
        self.assertTrue(uplc_map["sources"][0].endswith("nested-if.cabol"))
        # Named segments resolve: v3_ctx_pair is a recorded name with
        # at least one span in the single source.
        self.assertIn("v3_ctx_pair", uplc_map["names"])
        source, line, col = uplc_map["names"]["v3_ctx_pair"][0]
        self.assertTrue(line >= 1 and col >= 1)
        self.assertIn("nested-if.cabol", source)

    def test_name_index_field_is_an_accumulated_delta(self):
        # The fifth VLQ field is a delta on the running name index,
        # accumulated across segments and generated lines (mirroring
        # src/backend/source_map_v3_reader.ml). This map names a, then
        # b (+1), then c (+1, next generated line), then b again (-1):
        # nonzero, repeated, negative, and cross-line deltas.
        import json
        import tempfile
        import os
        raw = {"version": 3, "sources": ["sample.cabol"],
               "names": ["a", "b", "c"],
               "mappings": "AAAAA,CAAAC;AAAAC,CAAAD"}
        handle, path = tempfile.mkstemp(suffix=".map")
        try:
            with os.fdopen(handle, "w") as handle_file:
                json.dump(raw, handle_file)
            uplc_map = regions.load_uplc_map(path)
        finally:
            os.unlink(path)
        self.assertEqual(
            sorted(uplc_map["names"]),
            ["a", "b", "c"],
        )
        self.assertEqual(len(uplc_map["names"]["a"]), 1)
        self.assertEqual(len(uplc_map["names"]["b"]), 2)
        self.assertEqual(len(uplc_map["names"]["c"]), 1)

    def test_attach_spans_counts(self):
        attr = {"scope_deciders": {"v3_ctx_pair": "v3_ctx_pair",
                                   "nope_0_1": "nope_0_1"}}
        uplc_map = {"sources": ["a.cabol"],
                    "names": {"v3_ctx_pair": [("a.cabol", 3, 5)]}}
        out = regions.attach_spans(attr, uplc_map)
        self.assertEqual((out["spans_resolved"], out["spans_total"]), (1, 2))
        self.assertEqual(out["scope_spans"]["v3_ctx_pair"],
                         [("a.cabol", 3, 5)])

    def test_attach_spans_o3_stem_fallback(self):
        # O3 renames TX_INFO to TX_INFO_29480; the map keeps the stem.
        attr = {"scope_deciders": {"TX_INFO_29480": "TX_INFO_29480",
                                   "<top>": "<top>"}}
        uplc_map = {"sources": ["f.cabol"],
                    "names": {"TX_INFO": [("f.cabol", 9, 2)]}}
        out = regions.attach_spans(attr, uplc_map)
        self.assertEqual((out["spans_resolved"], out["spans_total"]), (1, 2))
        self.assertEqual(out["scope_spans"]["TX_INFO_29480"],
                         [("f.cabol", 9, 2)])
        self.assertEqual(out["span_via"]["TX_INFO_29480"], "stem")
        self.assertEqual(out["span_via"]["<top>"], "none")

    def test_attach_spans_exact_beats_stem(self):
        # A genuinely numbered original (foo_123) keeps its own spans;
        # a renamed binder (foo_456) falls back to the stem.
        attr = {"scope_deciders": {"foo_123": "foo_123",
                                   "foo_456": "foo_456"}}
        uplc_map = {"sources": ["f.cabol"],
                    "names": {"foo_123": [("f.cabol", 1, 1)],
                              "foo": [("f.cabol", 2, 2)]}}
        out = regions.attach_spans(attr, uplc_map)
        self.assertEqual((out["spans_resolved"], out["spans_total"]), (2, 2))
        self.assertEqual(out["scope_spans"]["foo_123"], [("f.cabol", 1, 1)])
        self.assertEqual(out["scope_spans"]["foo_456"], [("f.cabol", 2, 2)])
        self.assertEqual(out["span_via"]["foo_123"], "exact")
        self.assertEqual(out["span_via"]["foo_456"], "stem")


if __name__ == "__main__":
    unittest.main()
