#!/usr/bin/env python3
"""Unit tests for find_cited_file in check_karda_corpus_records.py.

The checker resolves every cited original file through find_cited_file;
a cold os.walk per call pushes --check past its 300s budget on the
906M originals cache, so the lookup indexes each tree once. These tests
pin the resolution semantics and the single-walk behavior on synthetic
trees.
"""

import os
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parent))
import check_karda_corpus_records as rec  # noqa: E402


def make_tree(root):
    (root / "unique.ak").write_text("unique")
    (root / "src").mkdir()
    (root / "src" / "dup.ak").write_text("near oracle")
    (root / "lib").mkdir()
    (root / "lib" / "dup.ak").write_text("far from oracle")
    (root / "oracle").mkdir()
    (root / "oracle" / "src").mkdir()
    (root / "oracle" / "src" / "dup.ak").write_text("in oracle dir")
    return root


class FindCitedFileTest(unittest.TestCase):
    def setUp(self):
        self.tmp = tempfile.TemporaryDirectory()
        self.tree = str(make_tree(Path(self.tmp.name)))
        rec._CITED_FILE_INDEX.pop(self.tree, None)

    def tearDown(self):
        self.tmp.cleanup()
        rec._CITED_FILE_INDEX.pop(self.tree, None)

    def test_unique_basename_resolves(self):
        self.assertEqual(rec.find_cited_file(self.tree, "unique.ak"),
                         os.path.join(self.tree, "unique.ak"))

    def test_missing_basename_is_none(self):
        self.assertIsNone(rec.find_cited_file(self.tree, "nope.ak"))

    def test_ambiguous_basename_is_none(self):
        # dup.ak lives in src/, lib/ and oracle/src/: no oracle hint, no win.
        self.assertIsNone(rec.find_cited_file(self.tree, "dup.ak"))

    def test_oracle_dir_wins_tie(self):
        self.assertEqual(
            rec.find_cited_file(self.tree, "dup.ak", "oracle/src/main.ak"),
            os.path.join(self.tree, "oracle", "src", "dup.ak"))

    def test_qualified_cite_resolves_directly(self):
        self.assertEqual(rec.find_cited_file(self.tree, "src/dup.ak"),
                         os.path.join(self.tree, "src", "dup.ak"))
        self.assertIsNone(rec.find_cited_file(self.tree, "src/nope.ak"))

    def test_tree_walked_once(self):
        rec.find_cited_file(self.tree, "unique.ak")
        with mock.patch.object(rec.os, "walk",
                               side_effect=AssertionError("re-walk")) as w:
            self.assertEqual(rec.find_cited_file(self.tree, "unique.ak"),
                             os.path.join(self.tree, "unique.ak"))
            self.assertIsNone(rec.find_cited_file(self.tree, "dup.ak"))
            w.assert_not_called()


class StrictTieTest(unittest.TestCase):
    """Lane 90 r42 (review r42): only a kinds-exact tie exempts a row
    from the kind-prefix reason check.

    A loose kind-less tie (bare tag or arity mention) still satisfies
    the tie rule itself, but the row's non_wire reason is verified.
    These tests pin the loose/strict split on synthetic blocks.
    """

    def test_exact_kinds_tie_is_strict(self):
        blocks = ["Constr 0 [B, I] is the disclosed datum class; "
                  "the row verdict matches."]
        shape = {"tag": 0, "fields": ["B", "I"]}
        self.assertTrue(rec.row_tied_to_disclosure(
            blocks, shape, "reject", "reject"))
        self.assertTrue(rec.row_tied_to_disclosure(
            blocks, shape, "reject", "reject", require_kinds=True))

    def test_kindless_arity_tie_is_loose_only(self):
        # "2-field" ties any 2-field shape loosely, but states no
        # kinds, so a kind-mismatched forgery keeps facing the
        # kind-prefix rule.
        blocks = ["8 disclosed DIFFs (tag-1/4-field/2-field datums, "
                  "all fail-closed); the row verdict matches."]
        shape = {"tag": 0, "fields": ["B", "B"]}
        self.assertTrue(rec.row_tied_to_disclosure(
            blocks, shape, "reject", "reject"))
        self.assertFalse(rec.row_tied_to_disclosure(
            blocks, shape, "reject", "reject", require_kinds=True))

    def test_kindless_tag_tie_is_loose_only(self):
        blocks = ["tag-1 datums are disclosed, all fail-closed; "
                  "the row verdict matches."]
        shape = {"tag": 1, "fields": ["B", "B"]}
        self.assertTrue(rec.row_tied_to_disclosure(
            blocks, shape, "reject", "reject"))
        self.assertFalse(rec.row_tied_to_disclosure(
            blocks, shape, "reject", "reject", require_kinds=True))

    def test_novel_tag_ties_neither(self):
        # Lane 90 r44 (review r43 B1): "three-field" no longer ties the
        # novel tag-3 shape at all (arity-only never ties a novel tag),
        # so both the loose and the strict tie refuse it.
        blocks = ["8 disclosed DIFFs (tag-1/4-field/three-field datums, "
                  "all fail-closed); the row verdict matches."]
        shape = {"tag": 3, "fields": ["I", "B", "B"]}
        derived = [{"tag": 0, "fields": ["I", "B", "B"]}]
        self.assertFalse(rec.row_tied_to_disclosure(
            blocks, shape, "reject", "reject", 0, derived=derived))
        self.assertFalse(rec.row_tied_to_disclosure(
            blocks, shape, "reject", "reject", 0, require_kinds=True,
            derived=derived))

    def test_r43_f1_same_arity_kinds_change_ties_neither(self):
        # Lane 90 r44 (review r43 B1 F1): arity-only "three-field"
        # never ties the same-arity kinds change Constr 0 [B,B,B]
        # against derived Constr 0 [I,B,B].
        blocks = ["8 disclosed DIFFs (tag-1/4-field/three-field datums, "
                  "all fail-closed); the row verdict matches."]
        shape = {"tag": 0, "fields": ["B", "B", "B"]}
        derived = [{"tag": 0, "fields": ["I", "B", "B"]}]
        self.assertFalse(rec.row_tied_to_disclosure(
            blocks, shape, "reject", "reject", 0, derived=derived))
        self.assertFalse(rec.row_tied_to_disclosure(
            blocks, shape, "reject", "reject", 0, require_kinds=True,
            derived=derived))

    def test_r43_f2_novel_tag_ties_neither(self):
        # Lane 90 r44 (review r43 B1 F2): arity-only "three-field"
        # never ties the novel tag-3 shape with wire kinds.
        blocks = ["8 disclosed DIFFs (tag-1/4-field/three-field datums, "
                  "all fail-closed); the row verdict matches."]
        shape = {"tag": 3, "fields": ["I", "B", "B"]}
        derived = [{"tag": 0, "fields": ["I", "B", "B"]}]
        self.assertFalse(rec.row_tied_to_disclosure(
            blocks, shape, "accept", "accept", 0, derived=derived))
        self.assertFalse(rec.row_tied_to_disclosure(
            blocks, shape, "accept", "accept", 0, require_kinds=True,
            derived=derived))

    def test_verdict_mismatch_ties_neither(self):
        blocks = ["Constr 0 [B, I] is the disclosed datum class; "
                  "all fail-closed."]
        shape = {"tag": 0, "fields": ["B", "I"]}
        # MATCH row (expect == artifact) needs match language.
        self.assertFalse(rec.row_tied_to_disclosure(
            blocks, shape, "reject", "reject"))
        self.assertFalse(rec.row_tied_to_disclosure(
            blocks, shape, "reject", "reject", require_kinds=True))


class CommentedWireSpanTest(unittest.TestCase):
    """Lane 90 r42 (review r42): a declaration that only exists inside
    a comment anchors no wire span — the cite derives no shapes.
    """

    def test_commented_scala_case_class_anchors_nothing(self):
        full = ("class BettingValidatorTest extends AnyFunSuite:\n"
                "    /*\n"
                "    case class TestCase(\n"
                "        expiration: PosixTime\n"
                "    ):\n"
                "     */\n"
                "    test(\"init\"):\n")
        frag = "    case class TestCase(\n"
        self.assertIsNone(rec.wire_decl_span(full, frag, ".scala"))
        ok, _ = rec.derive_datum_shapes(
            rec._strip_comments(frag, ".scala"), ".scala")
        self.assertFalse(ok)

    def test_live_scala_case_class_still_spans(self):
        full = ("case class VestingDatum(\n"
                "    lockUntil: PosixTime,\n"
                "    owner: PubKeyHash,\n"
                "    beneficiary: PubKeyHash\n"
                ")\n")
        frag = "    case class VestingDatum(\n"
        span = rec.wire_decl_span(full, frag, ".scala")
        self.assertIsNotNone(span)
        ok, shapes = rec.derive_datum_shapes(span, ".scala")
        self.assertTrue(ok)
        self.assertEqual(shapes, [{"tag": 0, "fields": ["I", "B", "B"]}])


class OpenWorldWireDerivationTest(unittest.TestCase):
    """Aiken bare `type`, hebi constructor 0, and positional Haskell data."""

    def test_aiken_bare_type_datum(self):
        cited = ("type Datum {\n"
                 "  payouts: List<Payout>,\n"
                 "  owner: VerificationKeyHash,\n"
                 "}\n")
        ok, shapes = rec.derive_datum_shapes(cited, ".ak")
        self.assertTrue(ok)
        self.assertEqual(shapes, [{"tag": 0, "fields": ["List", "B"]}])
        self.assertIn("Datum", rec.wire_decl_names(cited))

    def test_aiken_two_bare_types_fail(self):
        cited = ("type Datum { owner: VerificationKeyHash }\n"
                 "type Redeemer { Buy { payout_outputs_offset: Int } }\n")
        ok, reason = rec.derive_datum_shapes(cited, ".ak")
        self.assertFalse(ok)
        self.assertIn("several aiken decls", reason)

    def test_pub_type_still_derives(self):
        cited = "pub type EscrowDatum { amount: Int, owner: PubKeyHash }\n"
        ok, shapes = rec.derive_datum_shapes(cited, ".ak")
        self.assertTrue(ok)
        self.assertEqual(shapes, [{"tag": 0, "fields": ["I", "B"]}])

    def test_hebi_record_without_constr_id_is_tag_0(self):
        full = ("from hebi.prelude import *\n"
                "class Listing(PlutusData):\n"
                "    price: int\n"
                "    vendor: Address\n"
                "    owner: PubKeyHash\n")
        ok, shapes = rec.derive_datum_shapes(full, ".py", full)
        self.assertTrue(ok)
        self.assertEqual(shapes, [{"tag": 0, "fields": ["I", "Constr", "B"]}])

    def test_opshin_nonprimitive_without_constr_id_fails(self):
        # A source that calls check_integrity reads the tag: the sha256
        # default tag needs the field class text, so derivation fails.
        full = ("from opshin.prelude import *\n"
                "class Registration(PlutusData):\n"
                "    subject: Token\n"
                "    signer: PubKeyHash\n"
                "def validator(d: Registration):\n"
                "    d.check_integrity()\n")
        ok, reason = rec.derive_datum_shapes(full, ".py", full)
        self.assertFalse(ok)
        self.assertIn("non-primitive", reason)

    def test_opshin_nonprimitive_without_check_integrity_is_unread(self):
        # No check_integrity: opshin reads the datum positionally and
        # never compares the constructor tag, so the wire tag is "unread".
        full = ("from opshin.prelude import *\n"
                "class Registration(PlutusData):\n"
                "    subject: Token\n"
                "    signer: PubKeyHash\n"
                "    live: bool\n")
        ok, shapes = rec.derive_datum_shapes(full, ".py", full)
        self.assertTrue(ok, shapes)
        self.assertEqual(
            shapes, [{"tag": "unread", "fields": ["Constr", "B", "Constr"]}])
        self.assertTrue(rec._tag_is("unread", 5))
        self.assertFalse(rec._tag_is("unread", "I"))
        self.assertFalse(rec._tag_is(0, 5))

    def test_positional_haskell_gamestate(self):
        src = (
            "newtype HashedString = HashedString BuiltinByteString\n"
            "    deriving newtype (Eq, PlutusTx.ToData, PlutusTx.FromData)\n"
            "data GameState =\n"
            "    Initialised MintingPolicyHash TokenName HashedString\n"
            "    | Locked MintingPolicyHash TokenName HashedString\n"
            "    | Finished\n"
            "    deriving stock (Haskell.Show)\n"
            "PlutusTx.unstableMakeIsData ''GameState\n")
        cited = (
            "data GameState =\n"
            "    Initialised MintingPolicyHash TokenName HashedString\n"
            "    | Locked MintingPolicyHash TokenName HashedString\n"
            "    | Finished\n")
        ok, shapes = rec.derive_datum_shapes(cited, ".hs", src)
        self.assertTrue(ok, shapes)
        self.assertEqual(shapes, [
            {"tag": 0, "fields": ["B", "B", "B"]},
            {"tag": 1, "fields": ["B", "B", "B"]},
            {"tag": 2, "fields": []},
        ])


class UnitsShardingTest(unittest.TestCase):
    """--units filters reverify() exactly like check_row (shard parity).

    Regression: check_row recorded battery specs only for the shard while
    reverify() walked every row, so any sharded --check --reverify run
    failed with "[reverify-battery] no battery spec recorded" for units
    outside the shard.
    """

    def _run_reverify(self, units):
        tmp = tempfile.TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        root = tmp.name
        exe = os.path.join(root, "karda")
        Path(exe).write_text("fake-exe")
        pluc = os.path.join(root, "pluc")
        Path(pluc).write_text("fake-pluc")
        rows = [
            {"unit": "CU-001-alpha", "class": "RECORDED-GAP"},
            {"unit": "CU-002-beta", "class": "RECORDED-GAP"},
        ]
        calls = []
        diag = "x.karda:1:2: error: [KARD-E0001] refused"

        def fake_run_cmd(args, timeout=None):
            calls.append(args)
            return (1, "", diag)

        old_failures = list(rec.FAILURES)
        rec.FAILURES[:] = []
        old_pluc = rec.PLUC
        rec.PLUC = pluc
        old_bin = os.environ.get("KARDA_BIN")
        os.environ["KARDA_BIN"] = exe
        try:
            with mock.patch.object(rec, "run_cmd", side_effect=fake_run_cmd):
                rec.reverify(root, rows, [], units)
            failures = list(rec.FAILURES)
        finally:
            rec.FAILURES[:] = old_failures
            rec.PLUC = old_pluc
            if old_bin is None:
                os.environ.pop("KARDA_BIN", None)
            else:
                os.environ["KARDA_BIN"] = old_bin
        return failures, calls

    def test_shard_skips_outside_units(self):
        failures, calls = self._run_reverify(["CU-001"])
        self.assertEqual(failures, [])
        self.assertEqual(len(calls), 2)  # default + -O1 for the one unit
        for args in calls:
            joined = " ".join(args)
            self.assertIn("CU-001-alpha", joined)
            self.assertNotIn("CU-002-beta", joined)

    def test_no_shard_covers_all_units(self):
        failures, calls = self._run_reverify([])
        self.assertEqual(failures, [])
        touched = {" ".join(a) for a in calls}
        self.assertTrue(any("CU-001-alpha" in t for t in touched))
        self.assertTrue(any("CU-002-beta" in t for t in touched))


class MarloweYamlDefinitionAnchorTest(unittest.TestCase):
    """`Initialize:` / `source:` anchor a cite only in marlowe-cli YAML."""

    SCENARIO = ("testName: Bond\n"
                "operations:\n"
                "- Initialize:\n"
                "    submitter: Guarantor\n"
                "    source:\n"
                "      when:\n"
                "      - case:\n"
                "          deposits: 50000000\n")

    def _write(self, root, rel):
        p = Path(root) / rel
        p.parent.mkdir(parents=True)
        p.write_text(self.SCENARIO)
        return str(p)

    def test_marlowe_scenario_source_block_anchors(self):
        with tempfile.TemporaryDirectory() as d:
            p = self._write(d, "marlowe-cli/test/inline/cli/bond.yaml")
            ok, _ = rec.cited_lines_ok(p, "bond.yaml:6-8")
            self.assertTrue(ok)

    def test_other_yaml_without_definition_word_fails(self):
        with tempfile.TemporaryDirectory() as d:
            p = self._write(d, "other/test/bond.yaml")
            ok, why = rec.cited_lines_ok(p, "bond.yaml:6-8")
            self.assertFalse(ok)
            self.assertIn("no encoder/constructor definition", why)


if __name__ == "__main__":
    unittest.main()
