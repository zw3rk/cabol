"""equal mode: named cases of one matrix share verdicts and rejection kinds."""

from __future__ import annotations

import contextlib
import io
import json
import os
import shlex
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from cost.guard import MUTATION_GENERATOR, compare_matrices, main

REPO = Path(__file__).resolve().parents[3]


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

    def _assert_input_error(self, doc: dict, expected_err: str) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            path = root / "matrix.json"
            json_out = root / "diff.json"
            path.write_text(json.dumps(doc), encoding="utf-8")
            code, out, err = self._run(
                path,
                ["--case", "ref", "--case", "other", "--reference", "ref", "--json", str(json_out)],
            )
            self.assertFalse(json_out.exists())
        self.assertEqual(code, 2)
        self.assertNotIn(code, (0, 1))
        self.assertEqual(out, "")
        self.assertEqual(err, expected_err)
        self.assertNotIn("all equal", err)
        self.assertNotIn("differing", err)
        self.assertNotIn("Traceback", err)

    def test_matching_invalid_cells_exit_2(self) -> None:
        # The same invalid cell on both sides must not be reported as equality.
        missing = {"name": "x", "verdict": "reject", "context_sha256": CONTEXT}
        samples = {
            "missing": (missing, "invalid rejection kind None"),
            "null": (row("x", "reject", None), "invalid rejection kind None"),
            "unknown": (row("x", "reject", "timeout"), "invalid rejection kind timeout"),
            "empty": (row("x", "reject", ""), "invalid rejection kind "),
            "boolean": (row("x", "reject", True), "invalid rejection kind True"),
            "object": (row("x", "reject", {"kind": "check"}), "invalid rejection kind {'kind': 'check'}"),
            "list": (row("x", "reject", ["check"]), "invalid rejection kind ['check']"),
            "accept-kind": (row("x", "accept", "check"), "accept carries a rejection kind"),
            "accept-bool": (row("x", "accept", True), "accept carries a rejection kind"),
        }
        for label, (bad, phrase) in samples.items():
            with self.subTest(label=label):
                other = dict(bad)
                doc = document(case("ref", [bad]), case("other", [other]))
                expected = (
                    f"equal: ref x {phrase}\n"
                    f"equal: other x {phrase}\n"
                )
                self._assert_input_error(doc, expected)

    def test_invalid_cell_on_the_other_case_exits_2(self) -> None:
        doc = document(
            case("ref", [row("x", "reject", "check")]),
            case("other", [row("x", "reject", None)]),
        )
        self._assert_input_error(doc, "equal: other x invalid rejection kind None\n")

    def test_invalid_cell_on_the_reference_exits_2(self) -> None:
        doc = document(
            case("ref", [row("x", "accept", "check")]),
            case("other", [row("x", "accept")]),
        )
        self._assert_input_error(doc, "equal: ref x accept carries a rejection kind\n")

    def test_invalid_cell_is_reported_before_a_real_difference(self) -> None:
        doc = document(
            case("ref", [row("ok", "accept"), row("bad", "reject", None)]),
            case("other", [row("ok", "reject", "check"), row("bad", "reject", None)]),
        )
        self._assert_input_error(
            doc,
            "equal: ref bad invalid rejection kind None\n"
            "equal: other bad invalid rejection kind None\n",
        )

    def test_unselected_invalid_cell_is_ignored(self) -> None:
        bad = {"name": "x", "verdict": "reject", "context_sha256": CONTEXT}
        doc = document(
            case("ref", [row("y", "accept")]),
            case("other", [row("y", "accept")], source_sha256=OTHER_SOURCE),
            case("ignored", [bad]),
        )
        with tempfile.TemporaryDirectory() as raw:
            path = Path(raw) / "matrix.json"
            path.write_text(json.dumps(doc), encoding="utf-8")
            code, out, err = self._run(path, ["--case", "ref", "--case", "other"])
        self.assertEqual(code, 0)
        self.assertEqual(err, "")
        self.assertIn("all equal to ref", out)

    def test_accept_without_a_kind_field_is_equal(self) -> None:
        # An absent kind and a null kind are both legal on accept.
        # evaluator and non_unit stay legal rejection kinds.
        bare = {"name": "x", "verdict": "accept", "context_sha256": CONTEXT}
        doc = document(
            case("ref", [bare, row("n", "reject", "non_unit"), row("e", "reject", "evaluator")]),
            case(
                "other",
                [row("e", "reject", "evaluator"), dict(bare), row("n", "reject", "non_unit")],
                source_sha256=OTHER_SOURCE,
            ),
            case("third", [row("x", "accept"), row("n", "reject", "non_unit"), row("e", "reject", "evaluator")]),
        )
        with tempfile.TemporaryDirectory() as raw:
            path = Path(raw) / "matrix.json"
            path.write_text(json.dumps(doc), encoding="utf-8")
            code, out, err = self._run(
                path,
                ["--case", "other", "--case", "ref", "--case", "third", "--reference", "ref"],
            )
        self.assertEqual(code, 0)
        self.assertEqual(err, "")
        self.assertIn("all equal to ref", out)

    def test_compare_refuses_the_same_invalid_cell(self) -> None:
        missing = {"name": "x", "verdict": "reject", "context_sha256": CONTEXT}
        with self.assertRaises(SystemExit) as caught:
            compare_matrices(document(case("ref", [missing])), document(case("ref", [dict(missing)])))
        self.assertIn("baseline: ref x invalid rejection kind None", str(caught.exception))
        carried = row("x", "accept", "check")
        with self.assertRaises(SystemExit) as caught:
            compare_matrices(
                document(case("ref", [carried])),
                document(case("ref", [dict(carried)])),
            )
        self.assertIn("baseline: ref x accept carries a rejection kind", str(caught.exception))

    def test_invalid_utf8_exits_2_with_one_diagnostic_line(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            path = Path(raw) / "matrix.json"
            path.write_bytes(b"\xff")
            code, out, err = self._run(path, ["--case", "ref", "--case", "other"])
        self.assertEqual(code, 2)
        self.assertEqual(out, "")
        self.assertEqual(err.count("\n"), 1)
        self.assertNotIn("Traceback", err)
        self.assertIn(f"equal: cannot read {path}:", err)
        self.assertIn("0xff", err)

    def test_read_and_decode_errors_exit_2_with_one_diagnostic_line(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            directory = root / "as-directory"
            directory.mkdir()
            missing = root / "absent.json"
            not_json = root / "notes.json"
            not_json.write_bytes(b"this is not json\n")
            for path, needle in (
                (directory, "directory"),
                (missing, "No such file or directory"),
                (not_json, "Expecting value"),
            ):
                with self.subTest(path=path.name):
                    code, out, err = self._run(path, ["--case", "ref", "--case", "other"])
                    self.assertEqual(code, 2)
                    self.assertEqual(out, "")
                    self.assertEqual(err.count("\n"), 1)
                    self.assertNotIn("Traceback", err)
                    self.assertIn(f"equal: cannot read {path}:", err)
                    self.assertIn(needle, err)


def _fixture_matrix_recipe() -> str:
    lines = (REPO / "Makefile").read_text(encoding="utf-8").splitlines()
    start = next(
        index for index, line in enumerate(lines) if line.startswith("test-cost-fixture-matrix:")
    )
    body = []
    for line in lines[start + 1 :]:
        if not line.startswith("\t"):
            break
        body.append(line[1:])
    return "\n".join(body)


def _make_test_recipe(text: str) -> list[str]:
    """The recipe lines of the aggregate `test:` target, tabs kept."""
    lines = text.splitlines()
    start = next(index for index, line in enumerate(lines) if line.startswith("test:"))
    body = []
    for line in lines[start + 1 :]:
        if not line.startswith("\t"):
            break
        body.append(line)
    return body


class FixtureMatrixTargetTest(unittest.TestCase):
    def test_recipe_removes_the_work_directory_and_keeps_the_status(self) -> None:
        recipe = _fixture_matrix_recipe()
        text = (REPO / "Makefile").read_text(encoding="utf-8")
        self.assertIn(
            "test-cost-fixture-matrix: ## Check that the five locked vesting fixtures have one "
            "verdict matrix (reference PasCard)",
            text,
        )
        # Since strictness round 2 landed, `make test` runs the target once.
        invocation = "\t@$(MAKE) --no-print-directory test-cost-fixture-matrix"
        self.assertIn(invocation, _make_test_recipe(text))
        for line in text.splitlines():
            if "test-cost-fixture-matrix" not in line:
                continue
            self.assertTrue(
                line.startswith(".PHONY:")
                or line.startswith("test-cost-fixture-matrix:")
                or line == invocation
                or line.lstrip().startswith("#"),
                line,
            )
        self.assertIn("mktemp -d", recipe)
        self.assertIn(
            "trap 'status=$$?; rm -rf \"$$work\"; exit $$status' EXIT",
            recipe,
        )
        self.assertIn("--bindir _build/install/default/bin", recipe)
        self.assertNotIn("--pluc", recipe)
        self.assertIn("--reference locked-fc01-pascard", recipe)
        self.assertIn("locked-fc01-cardalog && \\", recipe)
        self.assertLess(recipe.index("guard.py matrix"), recipe.index("guard.py equal"))
        for case_id in (
            "locked-fc01-cabol",
            "locked-fc01-pascard",
            "locked-fc01-adabasic",
            "locked-fc01-karda",
            "locked-fc01-cardalog",
        ):
            self.assertEqual(recipe.count("--case " + case_id), 2)
        # Make expands $$ before the shell runs. Exercise that shell text.
        shell = recipe.replace("$$", "$")
        head, separator, _tail = shell.partition("python3 ")
        self.assertEqual(separator, "python3 ")
        self.assertIn("&&", head)
        for matrix_status, equal_status, expected in ((0, 0, 0), (3, 0, 3), (0, 1, 1)):
            with self.subTest(matrix=matrix_status, equal=equal_status):
                executable = shlex.quote(sys.executable)
                commands = (
                    f"{executable} -c 'import sys; sys.exit({matrix_status})' && "
                    f"{executable} -c 'import sys; sys.exit({equal_status})'"
                )
                with tempfile.TemporaryDirectory() as raw:
                    marker = Path(raw) / "work-path"
                    script = head + f'echo "$work" > "{marker}" && ' + commands + "\n"
                    env = os.environ.copy()
                    env["TMPDIR"] = raw
                    completed = subprocess.run(
                        ["/bin/sh", "-c", script],
                        cwd=REPO,
                        env=env,
                        capture_output=True,
                        text=True,
                        check=False,
                    )
                    self.assertEqual(completed.returncode, expected, completed.stderr)
                    self.assertTrue(marker.is_file(), completed.stderr)
                    work = Path(marker.read_text(encoding="utf-8").strip())
                    self.assertTrue(str(work).startswith(raw))
                    self.assertFalse(work.exists())
                    self.assertEqual(
                        [path for path in Path(raw).iterdir() if path.is_dir()],
                        [],
                    )
        printed = subprocess.run(
            [
                "make",
                "-n",
                "--no-print-directory",
                "-C",
                str(REPO),
                "test-cost-fixture-matrix",
            ],
            capture_output=True,
            text=True,
            check=False,
        )
        self.assertEqual(printed.returncode, 0, printed.stderr)
        self.assertIn("trap 'status=$?; rm -rf \"$work\"; exit $status' EXIT", printed.stdout)
        self.assertNotIn("$$", printed.stdout)
        self.assertIn("guard.py matrix", printed.stdout)
        self.assertIn("guard.py equal", printed.stdout)
        self.assertIn("&&", printed.stdout)


if __name__ == "__main__":
    unittest.main()
