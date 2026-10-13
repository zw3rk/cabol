"""Compare mode catches a planted flip in each direction."""

from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from cost.guard import compare_matrices, main


def document(case_id: str, rows: list[dict]) -> dict:
    return {
        "cases": [{"case_id": case_id, "rows": rows}],
        "pluc_version": "test",
        "parameters_sha256": "abc",
    }


def row(name: str, verdict: str, kind: str | None = None) -> dict:
    return {"name": name, "verdict": verdict, "reject_kind": kind}


class CompareTest(unittest.TestCase):
    def test_identical_matrices_pass(self) -> None:
        rows = [
            row("accept.vesting_claim", "accept"),
            row("reject.vesting_early", "reject", "check"),
        ]
        flips = compare_matrices(document("a", rows), document("a", rows))
        self.assertEqual(flips, [])

    def test_accept_to_reject_is_a_flip(self) -> None:
        before = document("a", [row("purpose.spending", "accept")])
        after = document("a", [row("purpose.spending", "reject", "check")])
        flips = compare_matrices(before, after)
        self.assertEqual(len(flips), 1)
        self.assertEqual(flips[0]["baseline"], "accept")
        self.assertEqual(flips[0]["changed"], "reject")

    def test_reject_to_accept_is_a_flip(self) -> None:
        before = document("a", [row("malformed.datum_extra_field", "reject", "check")])
        after = document("a", [row("malformed.datum_extra_field", "accept")])
        flips = compare_matrices(before, after)
        self.assertEqual(flips[0]["baseline"], "reject")
        self.assertEqual(flips[0]["changed"], "accept")

    def test_reject_kind_change_fails_the_gate(self) -> None:
        before = document("a", [row("x", "reject", "check")])
        after = document("a", [row("x", "reject", "evaluator")])
        flips = compare_matrices(before, after)
        self.assertEqual(len(flips), 1)
        self.assertEqual(flips[0]["change"], "reject_kind")
        self.assertEqual(flips[0]["baseline"], "reject")
        self.assertEqual(flips[0]["changed"], "reject")
        self.assertEqual(flips[0]["baseline_reject_kind"], "check")
        self.assertEqual(flips[0]["changed_reject_kind"], "evaluator")

    def test_cli_exit_codes(self) -> None:
        same = document("a", [row("x", "accept")])
        flipped = document("a", [row("x", "reject", "evaluator")])
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            baseline = root / "base.json"
            changed = root / "changed.json"
            baseline.write_text(json.dumps(same), encoding="utf-8")
            changed.write_text(json.dumps(same), encoding="utf-8")
            self.assertEqual(main(["compare", str(baseline), str(changed)]), 0)
            changed.write_text(json.dumps(flipped), encoding="utf-8")
            out = root / "flips.json"
            self.assertEqual(
                main(["compare", str(baseline), str(changed), "--out", str(out)]),
                1,
            )
            flips = json.loads(out.read_text(encoding="utf-8"))
            self.assertEqual(flips[0]["name"], "x")


if __name__ == "__main__":
    unittest.main()
