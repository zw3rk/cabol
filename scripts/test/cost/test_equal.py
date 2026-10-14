"""equal mode: named cases of one matrix share verdicts and rejection kinds."""

from __future__ import annotations

import contextlib
import io
import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from cost.guard import MUTATION_GENERATOR, main


SOURCE = "a" * 64
OTHER_SOURCE = "c" * 64
CONTEXT = "b" * 64


def document(*cases: dict) -> dict:
    return {"cases": list(cases), "pluc_version": "test", "parameters_sha256": "abc"}


def case(case_id: str, rows: list[dict], **overrides: object) -> dict:
    body = {
        "case_id": case_id,
        "status": "measured",
        "source_sha256": SOURCE,
        "pluc_version": "test",
        "parameters_sha256": "abc",
        "mutation_depth": 8,
        "mutation_generator": MUTATION_GENERATOR,
        "rows": rows,
        "compiler_sha256": "d" * 64,
        "uplc_sha256": "e" * 64,
    }
    body.update(overrides)
    return body


def row(name: str, verdict: str, kind: str | None = None) -> dict:
    return {
        "name": name,
        "verdict": verdict,
        "reject_kind": kind,
        "context_sha256": CONTEXT,
    }


class EqualTest(unittest.TestCase):
    def _run(self, path: Path, args: list[str]) -> tuple[int, str, str]:
        stdout = io.StringIO()
        stderr = io.StringIO()
        with contextlib.redirect_stdout(stdout), contextlib.redirect_stderr(stderr):
            code = main(["equal", str(path), *args])
        return code, stdout.getvalue(), stderr.getvalue()

    def test_equal_cases_pass(self) -> None:
        rows = [
            row("accept.vesting_claim", "accept"),
            row("reject.vesting_early", "reject", "check"),
        ]
        # Different sources are the point of this mode. compare refuses them.
        doc = document(
            case("locked-fc01-pascard", rows),
            case("locked-fc01-cabol", list(reversed(rows)), source_sha256=OTHER_SOURCE),
            case("locked-fc01-karda", rows, source_sha256="f" * 64, pluc_version="other"),
        )
        with tempfile.TemporaryDirectory() as raw:
            path = Path(raw) / "matrix.json"
            path.write_text(json.dumps(doc), encoding="utf-8")
            code, out, err = self._run(
                path,
                [
                    "--case",
                    "locked-fc01-cabol",
                    "--case",
                    "locked-fc01-pascard",
                    "--case",
                    "locked-fc01-karda",
                    "--reference",
                    "locked-fc01-pascard",
                ],
            )
            self.assertEqual(err, "")
            self.assertEqual(code, 0)
            self.assertEqual(
                out,
                "\n".join(
                    [
                        "locked-fc01-cabol: 0 differing rows",
                        "locked-fc01-karda: 0 differing rows",
                        "all equal to locked-fc01-pascard",
                    ]
                )
                + "\n",
            )
            code, out, err = self._run(
                path,
                ["--case", "locked-fc01-pascard", "--case", "locked-fc01-cabol"],
            )
        self.assertEqual(code, 0)
        self.assertIn("all equal to locked-fc01-pascard", out)
        self.assertEqual(err, "")

    def test_verdict_difference_exits_1_and_names_the_row(self) -> None:
        doc = document(
            case("ref", [row("mutate.vesting_claim.root.0.7", "accept")]),
            case("other", [row("mutate.vesting_claim.root.0.7", "reject", "check")]),
        )
        with tempfile.TemporaryDirectory() as raw:
            path = Path(raw) / "matrix.json"
            path.write_text(json.dumps(doc), encoding="utf-8")
            code, out, err = self._run(
                path,
                ["--case", "ref", "--case", "other", "--reference", "ref"],
            )
        self.assertEqual(code, 1)
        self.assertEqual(err, "")
        self.assertIn("mutate.vesting_claim.root.0.7", out)
        self.assertIn("accept/None -> reject/check", out)
        self.assertNotIn("all equal", out)

    def test_kind_difference_exits_1_and_names_the_row(self) -> None:
        doc = document(
            case("ref", [row("malformed.redeemer_list", "reject", "check")]),
            case("other", [row("malformed.redeemer_list", "reject", "evaluator")]),
        )
        with tempfile.TemporaryDirectory() as raw:
            path = Path(raw) / "matrix.json"
            path.write_text(json.dumps(doc), encoding="utf-8")
            code, out, err = self._run(
                path,
                ["--case", "ref", "--case", "other"],
            )
        self.assertEqual(code, 1)
        self.assertEqual(err, "")
        self.assertIn(
            "other malformed.redeemer_list reject/check -> reject/evaluator",
            out,
        )
        self.assertNotIn("all equal", out)

    def test_row_sets_exit_2_and_name_the_rows(self) -> None:
        # The shared row agrees. Equality must not be reported from the overlap.
        doc = document(
            case(
                "ref",
                [row("shared", "accept"), row("only-ref", "reject", "check")],
            ),
            case(
                "other",
                [row("shared", "accept"), row("only-other", "reject", "evaluator")],
            ),
        )
        with tempfile.TemporaryDirectory() as raw:
            path = Path(raw) / "matrix.json"
            path.write_text(json.dumps(doc), encoding="utf-8")
            code, out, err = self._run(
                path,
                ["--case", "ref", "--case", "other", "--reference", "ref"],
            )
        self.assertEqual(code, 2)
        self.assertEqual(out, "")
        self.assertIn("only in ref: only-ref", err)
        self.assertIn("only in other: only-other", err)
        self.assertNotIn("all equal", err)
        self.assertNotIn("differing", err)

    def test_missing_case_exits_2(self) -> None:
        doc = document(case("ref", [row("a", "accept")]))
        with tempfile.TemporaryDirectory() as raw:
            path = Path(raw) / "matrix.json"
            path.write_text(json.dumps(doc), encoding="utf-8")
            code, out, err = self._run(
                path,
                ["--case", "ref", "--case", "locked-fc01-missing"],
            )
        self.assertEqual(code, 2)
        self.assertEqual(out, "")
        self.assertIn("missing case locked-fc01-missing", err)

    def test_failed_case_exits_2(self) -> None:
        failed = {
            "case_id": "locked-fc01-cabol",
            "status": "error",
            "error": "compile",
            "diagnostic": "compiler exploded",
            "rows": [],
        }
        doc = document(case("ref", [row("a", "accept")]), failed)
        with tempfile.TemporaryDirectory() as raw:
            path = Path(raw) / "matrix.json"
            path.write_text(json.dumps(doc), encoding="utf-8")
            code, out, err = self._run(
                path,
                ["--case", "ref", "--case", "locked-fc01-cabol", "--reference", "ref"],
            )
        self.assertEqual(code, 2)
        self.assertEqual(out, "")
        self.assertIn("experiment failure in locked-fc01-cabol", err)
        self.assertIn("compiler exploded", err)

    def test_single_case_exits_2(self) -> None:
        doc = document(case("only", [row("a", "accept")]))
        with tempfile.TemporaryDirectory() as raw:
            path = Path(raw) / "matrix.json"
            path.write_text(json.dumps(doc), encoding="utf-8")
            code, out, err = self._run(path, ["--case", "only"])
        self.assertEqual(code, 2)
        self.assertEqual(out, "")
        self.assertIn("fewer than two cases", err)

    def test_output_order_is_deterministic(self) -> None:
        ref_rows = [
            row("z", "reject", "evaluator"),
            row("a", "accept"),
            row("m", "reject", "check"),
        ]
        beta_rows = [
            row("m", "reject", "evaluator"),
            row("z", "accept"),
            row("a", "reject", "check"),
        ]
        alpha_rows = [
            row("z", "reject", "evaluator"),
            row("m", "accept"),
            row("a", "accept"),
        ]
        expected = (
            "\n".join(
                [
                    "beta: 3 differing rows",
                    "beta a accept/None -> reject/check",
                    "beta m reject/check -> reject/evaluator",
                    "beta z reject/evaluator -> accept/None",
                    "alpha: 1 differing row",
                    "alpha m reject/check -> accept/None",
                    "2 cases differ from ref",
                ]
            )
            + "\n"
        )
        forward = document(
            case("ref", ref_rows),
            case("beta", beta_rows),
            case("alpha", alpha_rows),
        )
        reversed_rows = document(
            case("alpha", list(reversed(alpha_rows))),
            case("ref", list(reversed(ref_rows))),
            case("beta", list(reversed(beta_rows))),
        )
        args = [
            "--case",
            "ref",
            "--case",
            "beta",
            "--case",
            "alpha",
            "--reference",
            "ref",
        ]
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            first = root / "forward.json"
            second = root / "reversed.json"
            first.write_text(json.dumps(forward), encoding="utf-8")
            second.write_text(json.dumps(reversed_rows), encoding="utf-8")
            code_a, out_a, err_a = self._run(first, args)
            code_b, out_b, err_b = self._run(second, args)
        self.assertEqual(err_a, "")
        self.assertEqual(err_b, "")
        self.assertEqual(code_a, 1)
        self.assertEqual(code_b, 1)
        self.assertEqual(out_a, expected)
        self.assertEqual(out_b, expected)

    def test_json_content(self) -> None:
        doc = document(
            case(
                "ref",
                [row("kind.row", "reject", "check"), row("verdict.row", "accept")],
            ),
            case(
                "same",
                [row("verdict.row", "accept"), row("kind.row", "reject", "check")],
                source_sha256=OTHER_SOURCE,
            ),
            case(
                "differ",
                [row("kind.row", "reject", "evaluator"), row("verdict.row", "reject", "check")],
            ),
        )
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            path = root / "matrix.json"
            out = root / "diff.json"
            path.write_text(json.dumps(doc), encoding="utf-8")
            code, text, err = self._run(
                path,
                [
                    "--case",
                    "differ",
                    "--case",
                    "ref",
                    "--case",
                    "same",
                    "--reference",
                    "ref",
                    "--json",
                    str(out),
                ],
            )
            payload = json.loads(out.read_text(encoding="utf-8"))
        self.assertEqual(code, 1)
        self.assertEqual(err, "")
        self.assertEqual(payload["cases"], ["differ", "ref", "same"])
        self.assertEqual(payload["reference"], "ref")
        self.assertEqual(
            [item["case"] for item in payload["results"]],
            ["differ", "same"],
        )
        differ, same = payload["results"]
        self.assertEqual(same["count"], 0)
        self.assertEqual(same["rows"], [])
        self.assertEqual(differ["count"], 2)
        self.assertEqual(
            differ["rows"],
            [
                {
                    "name": "kind.row",
                    "reference_reject_kind": "check",
                    "reference_verdict": "reject",
                    "reject_kind": "evaluator",
                    "verdict": "reject",
                },
                {
                    "name": "verdict.row",
                    "reference_reject_kind": None,
                    "reference_verdict": "accept",
                    "reject_kind": "check",
                    "verdict": "reject",
                },
            ],
        )
        self.assertIn("differ kind.row reject/check -> reject/evaluator", text)
        self.assertIn("same: 0 differing rows", text)


if __name__ == "__main__":
    unittest.main()
