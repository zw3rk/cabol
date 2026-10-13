"""Script-context shapes against src/common/plutus_v3.ml."""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from cost import contexts


ROOT = Path(__file__).resolve().parents[3]
PLUTUS_V3 = (ROOT / "src" / "common" / "plutus_v3.ml").read_text(encoding="utf-8")


class PlutusV3ShapeTest(unittest.TestCase):
    def test_tags_match_the_ocaml_source(self) -> None:
        self.assertIn("let constr_tag = 0", PLUTUS_V3)
        self.assertIn("let spending_tag = 1", PLUTUS_V3)
        self.assertIn("let minting_tag = 0", PLUTUS_V3)
        self.assertIn("let rewarding_tag = 2", PLUTUS_V3)
        self.assertIn("let certifying_tag = 3", PLUTUS_V3)
        self.assertIn("let voting_tag = 4", PLUTUS_V3)
        self.assertIn("let proposing_tag = 5", PLUTUS_V3)
        self.assertIn("let just_tag = 0", PLUTUS_V3)
        self.assertIn("let nothing_tag = 1", PLUTUS_V3)
        self.assertEqual(contexts.SPENDING_TAG, 1)
        self.assertEqual(contexts.MINTING_TAG, 0)
        self.assertEqual(contexts.JUST_TAG, 0)
        self.assertEqual(contexts.NOTHING_TAG, 1)

    def test_each_purpose_has_the_script_info_shape(self) -> None:
        for purpose, (tag, count) in contexts.PURPOSE_FIELD_COUNTS.items():
            if purpose == "minting":
                ctx = contexts.purpose_context(purpose, currency=b"p" * 28)
            else:
                ctx = contexts.purpose_context(purpose)
            self.assertIsInstance(ctx, contexts.Constr)
            self.assertEqual(ctx.tag, contexts.SCRIPT_CONTEXT_TAG)
            self.assertEqual(len(ctx.fields), 3)
            info = ctx.fields[0]
            self.assertIsInstance(info, contexts.Constr)
            self.assertEqual(info.tag, contexts.TX_INFO_TAG)
            self.assertEqual(len(info.fields), 16)
            for index in contexts.TX_INFO_MAP_FIELDS:
                self.assertIsInstance(info.fields[index], contexts.Map, index)
            script = ctx.fields[2]
            self.assertIsInstance(script, contexts.Constr)
            self.assertEqual(script.tag, tag, purpose)
            self.assertEqual(len(script.fields), count, purpose)

    def test_spending_context_carries_the_requested_fields(self) -> None:
        datum = contexts.vesting_datum()
        ctx = contexts.spending_context(
            signatories=(b"a" * 28, b"b" * 28),
            lower=2000,
            datum=datum,
            inputs=(contexts.tx_in(b"t" * 32, 0, b"a" * 28, 5),),
            outputs=(contexts.tx_out(b"b" * 28, 9),),
            mint=contexts.mint_value(b"p" * 28, b"n", 1),
        )
        info = ctx.fields[0]
        self.assertEqual(len(info.fields[0].items), 1)
        self.assertEqual(len(info.fields[2].items), 1)
        self.assertIsInstance(info.fields[4], contexts.Map)
        self.assertEqual(len(info.fields[8].items), 2)
        self.assertEqual(info.fields[7].tag, contexts.INTERVAL_TAG)
        script = ctx.fields[2]
        self.assertEqual(script.tag, contexts.SPENDING_TAG)
        self.assertEqual(script.fields[1].tag, contexts.JUST_TAG)
        self.assertEqual(script.fields[1].fields[0], datum)

    def test_render_uses_capital_constructors(self) -> None:
        data = contexts.Constr(
            0,
            (contexts.Integer(1), contexts.Bytes(b"\xab"), contexts.List(()), contexts.Map(())),
        )
        self.assertEqual(contexts.render(data), "Constr 0 [I 1, B #ab, List [], Map []]")
        self.assertEqual(
            contexts.render_arg(data),
            "(con data (Constr 0 [I 1, B #ab, List [], Map []]))",
        )

    def test_purpose_seeds_match_v3_payloads_field_by_field(self) -> None:
        def script_of(purpose: str) -> contexts.Constr:
            return contexts.purpose_context(purpose).fields[2]

        def tx_id_of(purpose: str) -> bytes:
            return contexts.purpose_context(purpose).fields[0].fields[11].value

        for purpose in contexts.PURPOSES:
            self.assertEqual(len(tx_id_of(purpose)), 32, purpose)

        mint = script_of("minting")
        self.assertEqual(mint.tag, contexts.MINTING_TAG)
        self.assertEqual(mint.fields[0].value, b"p" * 28)

        spend = script_of("spending")
        ref = spend.fields[0]
        self.assertEqual(ref.tag, 0)
        self.assertEqual(len(ref.fields[0].value), 32)
        self.assertIsInstance(ref.fields[1], contexts.Integer)
        self.assertEqual(spend.fields[1].tag, contexts.NOTHING_TAG)
        self.assertEqual(len(spend.fields[1].fields), 0)
        self.assertEqual(
            contexts.spending_script_info().fields[0].fields[0].value,
            b"c01tx",
        )
        vesting = contexts.vesting_context()
        self.assertEqual(vesting.fields[2].fields[0].fields[0].value, b"c01tx")

        reward = script_of("rewarding").fields[0]
        self.assertEqual(reward.tag, 0)
        self.assertEqual(reward.fields[0].value, b"r" * 28)

        cert = script_of("certifying")
        self.assertIsInstance(cert.fields[0], contexts.Integer)
        certificate = cert.fields[1]
        self.assertEqual(certificate.tag, contexts.REG_STAKING_TAG)
        self.assertEqual(len(certificate.fields), 2)
        self.assertEqual(certificate.fields[0].tag, 0)
        self.assertEqual(certificate.fields[0].fields[0].value, b"c" * 28)
        self.assertEqual(certificate.fields[1].tag, contexts.NOTHING_TAG)
        self.assertEqual(len(certificate.fields[1].fields), 0)

        voter = script_of("voting").fields[0]
        self.assertEqual(voter.tag, contexts.COMMITTEE_VOTER_TAG)
        self.assertEqual(len(voter.fields), 1)
        self.assertEqual(voter.fields[0].tag, 0)
        self.assertEqual(voter.fields[0].fields[0].value, b"v" * 28)

        prop = script_of("proposing")
        self.assertIsInstance(prop.fields[0], contexts.Integer)
        procedure = prop.fields[1]
        self.assertEqual(procedure.tag, contexts.PROPOSAL_PROCEDURE_TAG)
        self.assertEqual(len(procedure.fields), 3)
        self.assertIsInstance(procedure.fields[0], contexts.Integer)
        self.assertEqual(procedure.fields[1].tag, 0)
        self.assertEqual(procedure.fields[1].fields[0].value, b"g" * 28)
        self.assertEqual(procedure.fields[2].tag, contexts.INFO_ACTION_TAG)
        self.assertEqual(len(procedure.fields[2].fields), 0)

    def test_thirteen_malformed_shapes_are_named_and_local(self) -> None:
        base = contexts.vesting_context()
        shapes = contexts.malformed_vesting(base)
        self.assertEqual(tuple(name for name, _ in shapes), contexts.MALFORMED_NAMES)
        self.assertEqual(len(shapes), 13)
        by_name = dict(shapes)
        extra = by_name["datum_extra_field"]
        datum = extra.fields[2].fields[1].fields[0]
        self.assertEqual(len(datum.fields), 3)
        self.assertIsInstance(by_name["datum_integer"].fields[2].fields[1].fields[0], contexts.Integer)
        self.assertIsInstance(by_name["reference_integer"].fields[2].fields[0], contexts.Integer)
        self.assertEqual(by_name["maybe_nothing"].fields[2].fields[1].tag, contexts.NOTHING_TAG)
        self.assertEqual(by_name["maybe_tag_2"].fields[2].fields[1].tag, 2)
        self.assertEqual(len(by_name["datum_missing_field"].fields[2].fields[1].fields[0].fields), 1)


if __name__ == "__main__":
    unittest.main()
