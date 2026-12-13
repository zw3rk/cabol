"""Plutus V3 cost model: formulas, sizes, and pluc-observed vectors.

Every (cpu, mem) expectation below was observed from the fixed
evaluator (``pluc --costs-stdout``) on the program named in the test.
Step counts are hand-counted from the program text: one CEK charge per
entered term (startup once; delay/lam bodies not entered; builtin
model cost only at saturation; unchosen ifThenElse branches cost
zero). ``CostModel`` must reproduce the observed totals exactly.
"""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from cost.costmodel import (  # noqa: E402
    CostModel,
    CostModelError,
    apply_formula,
    builtin_sizes,
    bytestring_words,
    data_node_count,
    data_size,
    int_words,
    step_cost,
    string_units,
    value_lookup_coin_size,
)
from cost.contexts import Bytes, Constr, Integer, List, Map  # noqa: E402


STARTUP = ("cekStartup",)


def total(model, steps, calls):
    """Full-program total from hand-counted steps and builtin calls.

    ``steps`` maps CEK step kind to count (startup added once).
    ``calls`` lists (builtin, x, y, z).
    """
    cpu, mem = model.cek_cost("cekStartup")
    for step, count in steps.items():
        c, m = model.cek_cost(step)
        cpu += c * count
        mem += m * count
    for name, x, y, z in calls:
        c, m = model.builtin_cost(name, x, y, z)
        cpu += c
        mem += m
    return cpu, mem


class LoaderTest(unittest.TestCase):
    def test_specs_cover_all_pluc_builtins(self) -> None:
        model = CostModel()
        self.assertEqual(len(model.specs), 101)
        self.assertIn("addInteger", model.specs)
        self.assertIn("scaleValue", model.specs)

    def test_spot_values_match_dump(self) -> None:
        model = CostModel()
        self.assertEqual(model.specs["addInteger"]["cpu"]["intercept"], 100788)
        self.assertEqual(model.specs["divideInteger"]["cpu"]["c02"], -900)
        self.assertEqual(model.specs["valueContains"]["cpu"]["c01"], 28258)

    def test_unknown_builtin_names_itself(self) -> None:
        model = CostModel()
        with self.assertRaisesRegex(CostModelError, "noSuchBuiltin"):
            model.builtin_cost("noSuchBuiltin", 1)

    def test_unknown_step_names_itself(self) -> None:
        model = CostModel()
        with self.assertRaisesRegex(CostModelError, "cekNope"):
            model.cek_cost("cekNope")

    def test_changed_parameters_fail_loudly(self) -> None:
        import tempfile

        with tempfile.TemporaryDirectory() as work:
            changed = Path(work) / "protocol-parameters.json"
            changed.write_text('{"costModels": {}}', encoding="utf-8")
            with self.assertRaises(CostModelError):
                CostModel(parameters_path=changed)


class FormulaTest(unittest.TestCase):
    def test_quadratic_negative_c02_and_minimum(self) -> None:
        # divideInteger cpu at (1, 4): sorted quadratic, then max(minimum).
        spec = CostModel().specs["divideInteger"]["cpu"]
        self.assertEqual(apply_formula(spec, 1, 4, 0), 141224)

    def test_const_above_diagonal_takes_constant_below(self) -> None:
        spec = CostModel().specs["quotientInteger"]["cpu"]
        self.assertEqual(apply_formula(spec, 1, 4, 0), 85848)

    def test_linear_on_diagonal_off_constant(self) -> None:
        spec = CostModel().specs["equalsByteString"]["cpu"]
        self.assertEqual(apply_formula(spec, 2, 2, 0), 28755 + 75 * 2)
        self.assertEqual(apply_formula(spec, 2, 3, 0), 30623)

    def test_literal_y_or_linear_z_dead_branch(self) -> None:
        spec = CostModel().specs["integerToByteString"]["mem"]
        self.assertEqual(apply_formula(spec, 0, 2, 0), 2)
        self.assertEqual(apply_formula(spec, 0, 0, 2), 2)


class SizeTest(unittest.TestCase):
    def test_int_words_are_64bit_limbs_min_1(self) -> None:
        self.assertEqual(int_words(0), 1)
        self.assertEqual(int_words(1), 1)
        self.assertEqual(int_words(2**64 - 1), 1)
        self.assertEqual(int_words(2**64), 2)
        self.assertEqual(int_words(2**200), 4)
        self.assertEqual(int_words(-(2**200)), 4)

    def test_bytestring_words_min_1(self) -> None:
        self.assertEqual(bytestring_words(0), 1)
        self.assertEqual(bytestring_words(8), 1)
        self.assertEqual(bytestring_words(9), 2)
        self.assertEqual(bytestring_words(32), 4)

    def test_string_units_floor_4(self) -> None:
        self.assertEqual(string_units(b""), 0)
        self.assertEqual(string_units(b"abcd"), 1)
        self.assertEqual(string_units(b"abcde"), 1)
        self.assertEqual(string_units(b"abcdefgh"), 2)

    def test_data_size_rules(self) -> None:
        self.assertEqual(data_size(Integer(1)), 5)
        self.assertEqual(data_size(Bytes(b"\xaa" * 3)), 5)
        self.assertEqual(data_size(Bytes(b"\xaa" * 9)), 6)
        self.assertEqual(data_size(List([])), 4)
        self.assertEqual(
            data_size(Constr(0, (Integer(1), Integer(2)))), 14
        )
        self.assertEqual(
            data_size(List((Integer(1), Integer(2), Integer(3)))), 19
        )
        self.assertEqual(
            data_size(Map(((Integer(1), Bytes(b"\xaa")),))), 14
        )
        self.assertEqual(data_size(Integer(10**38)), 6)


class ObservedVectorTest(unittest.TestCase):
    """Hand-counted steps + CostModel == pluc's reported totals."""

    def check(self, steps, calls, cpu, mem):
        self.assertEqual(total(CostModel(), steps, calls), (cpu, mem))

    def test_const_only(self) -> None:
        # (program 1.1.0 (con integer 42))
        self.check({"cekConst": 1}, [], 16100, 200)

    def test_force_delay_const(self) -> None:
        self.check(
            {"cekForce": 1, "cekDelay": 1, "cekConst": 1}, [], 48100, 400
        )

    def test_apply_lam_var(self) -> None:
        # [(lam x x) (con integer 1)]
        self.check(
            {"cekApply": 1, "cekLam": 1, "cekConst": 1, "cekVar": 1},
            [],
            64100,
            500,
        )

    def test_force_builtin_is_identity(self) -> None:
        # (force (builtin mkCons)): no model cost, unsaturated.
        self.check({"cekForce": 1, "cekBuiltin": 1}, [], 32100, 300)

    def test_add_integers(self) -> None:
        steps = {"cekApply": 2, "cekBuiltin": 1, "cekConst": 2}
        self.check(steps, [("addInteger", 4, 0, 0)], 182568, 605)
        self.check(steps, [("addInteger", 1, 0, 0)], 181308, 602)
        self.check(steps, [("addInteger", 2, 0, 0)], 181728, 603)

    def test_division_family(self) -> None:
        steps = {"cekApply": 2, "cekBuiltin": 1, "cekConst": 2}
        self.check(steps, [("quotientInteger", 1, 4, 0)], 165948, 603)
        self.check(steps, [("divideInteger", 1, 4, 0)], 221324, 603)
        self.check(steps, [("remainderInteger", 1, 4, 0)], 165948, 604)
        self.check(steps, [("modInteger", 1, 4, 0)], 221324, 604)
        self.check(steps, [("multiplyInteger", 4, 4, 0)], 178838, 608)

    def test_sha2_sizes(self) -> None:
        steps = {"cekApply": 1, "cekBuiltin": 1, "cekConst": 1}
        self.check(steps, [("sha2_256", 1, 0, 0)], 341340, 404)
        self.check(steps, [("sha2_256", 2, 0, 0)], 363928, 404)
        self.check(steps, [("sha2_256", 4, 0, 0)], 409104, 404)
        self.check(steps, [("lengthOfByteString", 4, 0, 0)], 70200, 410)

    def test_data_builtins(self) -> None:
        one = {"cekApply": 1, "cekBuiltin": 1, "cekConst": 1}
        two = {"cekApply": 2, "cekBuiltin": 1, "cekConst": 2}
        self.check(one, [("serialiseData", 14, 0, 0)], 3989974, 428)
        self.check(one, [("serialiseData", 4, 0, 0)], 1856854, 408)
        self.check(one, [("serialiseData", 6, 0, 0)], 2283478, 412)
        self.check(two, [("equalsData", 5, 5, 0)], 1114643, 601)

    def test_string_builtins(self) -> None:
        two = {"cekApply": 2, "cekBuiltin": 1, "cekConst": 2}
        one = {"cekApply": 1, "cekBuiltin": 1, "cekConst": 1}
        self.check(two, [("appendString", 2, 0, 0)], 201014, 606)
        self.check(two, [("appendString", 0, 0, 0)], 81100, 604)
        self.check(one, [("encodeUtf8", 2, 0, 0)], 134942, 408)
        self.check(two, [("equalsString", 2, 2, 0)], 202288, 601)
        self.check(two, [("equalsString", 1, 2, 0)], 119284, 601)
        self.check(two, [("equalsByteString", 2, 2, 0)], 109005, 601)

    def test_multi_arg_roles(self) -> None:
        two = {"cekApply": 2, "cekBuiltin": 1, "cekConst": 2}
        three = {"cekApply": 3, "cekBuiltin": 1, "cekConst": 3}
        self.check(two, [("consByteString", 1, 4, 0)], 152822, 605)
        self.check(three, [("andByteString", 1, 2, 4)], 216609, 804)
        self.check(three, [("sliceByteString", 1, 1, 4)], 132571, 804)
        self.check(three, [("integerToByteString", 1, 2, 1)], 1434707, 802)
        self.check(three, [("integerToByteString", 1, 0, 2)], 1463612, 802)
        self.check(two, [("byteStringToInteger", 1, 4, 0)], 1264649, 604)
        self.check(two, [("byteStringToInteger", 1, 1, 0)], 1130015, 601)
        self.check(two, [("replicateByte", 13, 0, 0)], 262361, 614)
        self.check(two, [("shiftByteString", 4, 0, 0)], 274387, 604)

    def test_lazy_branch(self) -> None:
        # ifThenElse skips both branch args; the chosen delay costs
        # force+delay+const. Heavy unchosen branch costs zero.
        steps = {
            "cekForce": 3,
            "cekApply": 3,
            "cekBuiltin": 1,
            "cekConst": 2,
            "cekDelay": 1,
        }
        self.check(steps, [("ifThenElse", 0, 0, 0)], 236149, 1101)

    def test_choose_unit_is_strict(self) -> None:
        steps = {"cekApply": 2, "cekBuiltin": 1, "cekForce": 1, "cekConst": 2}
        self.check(steps, [("chooseUnit", 0, 0, 0)], 157562, 704)


class PV11VectorTest(unittest.TestCase):
    """PV11 (protocol version 11): UPLC 1.1.0 ``case`` and ``dropList``.

    Every expectation below was observed from the fixed evaluator
    (``pluc --costs-stdout``, version 0.2.0) on the program named in
    the test. ``case`` enters only the chosen branch (the unchosen
    branch costs zero); ``dropList`` on a short list returns [] and
    never fails.
    """

    def check(self, steps, calls, cpu, mem):
        self.assertEqual(total(CostModel(), steps, calls), (cpu, mem))

    def test_case_bool_true(self) -> None:
        # (program 1.1.0 (case (con bool True) (con integer 10) (con integer 20)))
        self.check({"cekCase": 1, "cekConst": 2}, [], 48100, 400)

    def test_case_bool_false(self) -> None:
        # (program 1.1.0 (case (con bool False) (con integer 10) (con integer 20)))
        self.check({"cekCase": 1, "cekConst": 2}, [], 48100, 400)

    def test_case_delay_branch(self) -> None:
        # (program 1.1.0
        #   (force (case (con bool False)
        #     (delay (con integer 10)) (delay (con integer 20)))))
        steps = {
            "cekForce": 1,
            "cekCase": 1,
            "cekConst": 2,
            "cekDelay": 1,
        }
        self.check(steps, [], 80100, 600)

    def test_case_step_maps_to_cek_case(self) -> None:
        self.assertEqual(step_cost(CostModel(), "case"), (16000, 100))

    def test_drop_list(self) -> None:
        # [(force (builtin dropList)) (con integer N)
        #   (con (list integer) [1,2,3,4])]
        steps = {
            "cekApply": 2,
            "cekBuiltin": 1,
            "cekForce": 1,
            "cekConst": 2,
        }
        self.check(steps, [("dropList", 2, 0, 0)], 216725, 704)
        self.check(steps, [("dropList", 9, 0, 0)], 230424, 704)
        self.check(steps, [("dropList", 0, 0, 0)], 212811, 704)

    def test_drop_list_sizes_use_integer_value(self) -> None:
        # The CPU model scales with the count VALUE, not its limb count.
        self.assertEqual(
            builtin_sizes("dropList", [{"int": "2"}, None]), (2, 0, 0)
        )
        # Negative counts drop nothing and cost by magnitude (n = -1
        # totals exactly like n = 1 on pluc).
        self.assertEqual(
            builtin_sizes("dropList", [{"int": "-3"}, None]), (3, 0, 0)
        )
        self.assertEqual(
            builtin_sizes("dropList", [{"int": "1000000000000"}, None]),
            (1000000000000, 0, 0),
        )

    def test_un_value_data_sizes_use_node_count(self) -> None:
        # [(builtin unValueData) (con data Map [(B #, Map [(B #, I 123)])])]
        # Node count 5 (outer Map, policy B, inner Map, token B, I),
        # while data_size of the same Data is 23; atom payload sizes
        # (32-byte keys, a huge quantity) do not change the count.
        datum = Map([(Bytes(b""), Map([(Bytes(b""), Integer(123))]))])
        self.assertEqual(data_node_count(datum), 5)
        self.assertEqual(data_size(datum), 23)
        big = Map([(Bytes(b"a" * 32),
                    Map([(Bytes(b"b" * 32), Integer(2**100))]))])
        self.assertEqual(data_node_count(big), 5)
        self.assertEqual(
            builtin_sizes("unValueData", [{"size": 5}]), (5, 0, 0))
        with self.assertRaisesRegex(CostModelError, "unValueData"):
            builtin_sizes("unValueData", [None])

    def test_un_value_data_vectors(self) -> None:
        steps = {"cekApply": 1, "cekBuiltin": 1, "cekConst": 1}
        # 1 policy x 1 token (also the 32-byte-key / huge-quantity
        # fixture above: identical total on pluc).
        self.check(steps, [("unValueData", 5, 0, 0)], 528790, 456)
        # 1 policy x 3 tokens: 9 nodes.
        self.check(steps, [("unValueData", 9, 0, 0)], 912578, 500)
        # Empty outer Map: 1 node.
        self.check(steps, [("unValueData", 1, 0, 0)], 145034, 412)

    def test_lookup_coin_size_is_value_max_depth(self) -> None:
        # ValueMaxDepth: bit_length(outer) + bit_length(max inner),
        # each term 0 when the corresponding size is 0.
        self.assertEqual(value_lookup_coin_size(0, 0), 0)
        self.assertEqual(value_lookup_coin_size(1, 1), 2)
        self.assertEqual(value_lookup_coin_size(1, 5), 4)
        self.assertEqual(value_lookup_coin_size(5, 1), 4)
        self.assertEqual(value_lookup_coin_size(2, 2), 4)
        self.assertEqual(value_lookup_coin_size(8, 1), 5)
        self.assertEqual(value_lookup_coin_size(1, 8), 5)
        self.assertEqual(value_lookup_coin_size(100, 1), 8)
        # The trace reports that combined size for argument 2; the
        # bytestring arguments do not enter the formula.
        self.assertEqual(
            builtin_sizes(
                "lookupCoin",
                [{"len": 28}, {"len": 4}, {"size": 4}]),
            (4, 0, 0))
        with self.assertRaisesRegex(CostModelError, "lookupCoin"):
            builtin_sizes("lookupCoin", [{"len": 0}, {"len": 0}, None])

    def test_lookup_coin_direct_vectors(self) -> None:
        steps = {
            "cekApply": 3,
            "cekBuiltin": 1,
            "cekConst": 3,
        }
        # (con value [(#, [(#, 5)])]): present, and absent token
        # under the same policy cost identically.
        self.check(steps, [("lookupCoin", 2, 0, 0)], 350939, 801)
        # 1 policy x 5 tokens (present last token; absent policy
        # identical) and 5 policies x 1 token share size 4.
        self.check(steps, [("lookupCoin", 4, 0, 0)], 369827, 801)
        # Empty Value: size 0.
        self.check(steps, [("lookupCoin", 0, 0, 0)], 332051, 801)

    def test_lookup_coin_un_value_data_vectors(self) -> None:
        # lookupCoin pol tok (unValueData data): present and absent
        # lookups cost identically at each map size.
        steps = {
            "cekApply": 4,
            "cekBuiltin": 2,
            "cekConst": 3,
        }
        # 1x1 present (the c.uplc fixture): 5 nodes, Value size 2.
        self.check(
            steps,
            [("unValueData", 5, 0, 0), ("lookupCoin", 2, 0, 0)],
            863629, 1057)
        # 1 policy x 5 tokens, absent policy: 13 nodes, Value size 4.
        self.check(
            steps,
            [("unValueData", 13, 0, 0), ("lookupCoin", 4, 0, 0)],
            1650125, 1145)
        # 5 policies x 1 token, present last policy: 21 nodes,
        # Value size 4.
        self.check(
            steps,
            [("unValueData", 21, 0, 0), ("lookupCoin", 4, 0, 0)],
            2417861, 1233)
        # 2 policies x 1 token, absent token: 9 nodes, Value size 3.
        self.check(
            steps,
            [("unValueData", 9, 0, 0), ("lookupCoin", 3, 0, 0)],
            1256861, 1101)


if __name__ == "__main__":
    unittest.main()
