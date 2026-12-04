"""Fee arithmetic and the CIP-57 double-CBOR size."""

from __future__ import annotations

import json
import sys
import unittest
from decimal import Decimal
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from cost.fee import (
    cbor_bytes_header,
    decimal_text,
    default_parameters_path,
    double_cbor_wrap,
    fee_lovelace,
    load_parameters,
    witness_size,
)


class FeeTest(unittest.TestCase):
    def test_header_matches_cip57_cases(self) -> None:
        self.assertEqual(cbor_bytes_header(0), bytes([0x40]))
        self.assertEqual(cbor_bytes_header(23), bytes([0x57]))
        self.assertEqual(cbor_bytes_header(24), bytes([0x58, 24]))
        self.assertEqual(cbor_bytes_header(255), bytes([0x58, 255]))
        self.assertEqual(cbor_bytes_header(256), bytes([0x59, 0x01, 0x00]))
        self.assertEqual(cbor_bytes_header(65535), bytes([0x59, 0xFF, 0xFF]))
        self.assertEqual(cbor_bytes_header(65536), bytes([0x5A, 0x00, 0x01, 0x00, 0x00]))

    def test_double_wrap_of_a_short_bytestring(self) -> None:
        wrapped = double_cbor_wrap(b"abc")
        self.assertEqual(wrapped, bytes([0x44, 0x43]) + b"abc")
        self.assertEqual(witness_size(b"abc"), 5)

    def test_score_is_exact(self) -> None:
        score = fee_lovelace(
            size_bytes=10,
            memory=100,
            cpu=1000,
            per_byte=44,
            price_memory=Decimal("0.0577"),
            price_steps=Decimal("0.0000721"),
        )
        self.assertEqual(score, "445.8421")
        reference = fee_lovelace(
            size_bytes=10,
            memory=100,
            cpu=1000,
            per_byte=15,
            price_memory=Decimal("0.0577"),
            price_steps=Decimal("0.0000721"),
        )
        self.assertEqual(reference, "155.8421")

    def test_decimal_text_strips_zeros(self) -> None:
        self.assertEqual(decimal_text(Decimal("44")), "44")
        self.assertEqual(decimal_text(Decimal("0.0577")), "0.0577")
        self.assertEqual(decimal_text(Decimal("0")), "0")

    def test_pinned_parameters_parse(self) -> None:
        path = default_parameters_path()
        loaded = load_parameters(path)
        raw = json.loads(path.read_text(encoding="utf-8"))
        self.assertEqual(loaded["txFeePerByte"], Decimal(raw["txFeePerByte"]))
        self.assertEqual(loaded["minFeeRefScriptCostPerByte"], Decimal(15))
        self.assertEqual(decimal_text(loaded["priceMemory"]), "0.0577")
        self.assertEqual(decimal_text(loaded["priceSteps"]), "0.0000721")
        self.assertEqual(len(loaded["sha256"]), 64)


if __name__ == "__main__":
    unittest.main()
