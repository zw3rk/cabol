"""loop.py judges with injected fakes: no compiler build, no evaluator."""

from __future__ import annotations

import argparse
import hashlib
import importlib.util
import io
import json
import marshal
import os
import shutil
import stat
import struct
import subprocess
import sys
import tarfile
import shlex
import tempfile
import time
import unittest
from decimal import Decimal
import uuid
from pathlib import Path
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from cost import loop
from cost.loop import (
    FIXED_PLUC,
    LOCKED_CASE_IDS,
    LoopError,
    PlucPinError,
    append_log_row,
    assert_pinned_pluc,
    build_log_row,
    build_slot,
    decide_keep,
    diff_paths,
    experiment_branch,
    format_status,
    gitlink_paths,
    guard_check,
    load_hypotheses,
    logged_keys,
    next_hypothesis,
    read_log_rows,
    refused_paths,
    sanitize_branch_key,
    stop_reason,
)


def fee_row(
    case_id: str,
    language: str,
    context_id: str,
    fee: str | None,
    cpu: int | None = 1000,
    memory: int | None = 100,
    witness: int | None = 50,
    flat: int | None = 40,
    text: int | None = 200,
    status: str = "measured",
    verdict: str = "accept",
    role: str = "accepting",
) -> dict:
    return {
        "case_id": case_id,
        "language": language,
        "source": f"examples/{case_id}",
        "context_id": context_id,
        "context_role": role,
        "status": status,
        "verdict": verdict,
        "reject_kind": None,
        "error": None,
        "diagnostic": "",
        "compiler": language,
        "compiler_sha256": "aa" * 32,
        "cpu": cpu,
        "memory": memory,
        "text_bytes": text,
        "flat_bytes": flat,
        "witness_bytes": witness,
        "fee_lovelace": fee,
    }


HEX = "ab" * 32


def matrix_case(case_id: str, cells: list[tuple[str, str, str | None]]) -> dict:
    return {
        "case_id": case_id,
        "language": "pascard",
        "source": f"examples/{case_id}",
        "source_sha256": HEX,
        "compiler": "pascard",
        "compiler_sha256": HEX,
        "compile_argv": [],
        "pluc_version": "pluc version 0.2.0",
        "parameters_sha256": HEX,
        "mutation_depth": 8,
        "mutation_generator": "bounded-preorder",
        "status": "measured",
        "note": None,
        "uplc_sha256": HEX,
        "rows": [
            {
                "name": name,
                "verdict": verdict,
                "reject_kind": kind,
                "context_sha256": HEX,
            }
            for name, verdict, kind in cells
        ],
    }


def matrix_document(cases: list[dict]) -> dict:
    return {
        "cases": cases,
        "parameters_sha256": HEX,
        "pluc_version": "pluc version 0.2.0",
    }


def locked_matrix(cells: list[tuple[str, str, str | None]]) -> dict:
    return matrix_document([matrix_case(case_id, cells) for case_id in LOCKED_CASE_IDS])


class HypothesisTest(unittest.TestCase):
    def write(self, directory: Path, lines: list[str]) -> Path:
        path = directory / "hypotheses.jsonl"
        path.write_text("\n".join(lines) + "\n", encoding="utf-8")
        return path

    def test_next_is_first_key_not_in_log(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            directory = Path(raw)
            path = self.write(
                directory,
                [
                    json.dumps({"key": "h1", "order": "do one"}),
                    json.dumps({"key": "h2", "order": "do two"}),
                ],
            )
            hypotheses = load_hypotheses(path)
            self.assertEqual(next_hypothesis(hypotheses, set()), hypotheses[0])
            self.assertEqual(next_hypothesis(hypotheses, {"h1"}), hypotheses[1])
            self.assertIsNone(next_hypothesis(hypotheses, {"h1", "h2"}))

    def test_log_keys_skip_rows_without_a_key(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            log = Path(raw) / "log.jsonl"
            append_log_row(log, {"key": "h1", "decision": "discard"})
            append_log_row(log, {"note": "no key here"})
            rows = read_log_rows(log)
            self.assertEqual(logged_keys(rows), {"h1"})
            self.assertEqual(len(rows), 2)

    def test_missing_log_is_empty(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            self.assertEqual(read_log_rows(Path(raw) / "missing.jsonl"), [])

    def test_hypothesis_without_order_is_an_input_error(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            directory = Path(raw)
            path = self.write(directory, [json.dumps({"key": "h1"})])
            with self.assertRaises(LoopError) as held:
                load_hypotheses(path)
            self.assertEqual(held.exception.code, 2)

    def test_duplicate_key_is_an_input_error(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            directory = Path(raw)
            path = self.write(
                directory,
                [
                    json.dumps({"key": "h1", "order": "one"}),
                    json.dumps({"key": "h1", "order": "two"}),
                ],
            )
            with self.assertRaises(LoopError) as held:
                load_hypotheses(path)
            self.assertEqual(held.exception.code, 2)

    def test_branch_names_stay_on_the_experiment_prefix(self) -> None:
        self.assertEqual(experiment_branch("CU-214 Hoist!"), "family/cost-exp/cu-214-hoist")
        self.assertEqual(sanitize_branch_key("!!!"), "exp")


class RefusalTest(unittest.TestCase):
    def test_each_forbidden_class_is_refused(self) -> None:
        touched = [
            "test/backend/foo.ml",
            "scripts/cost/measure.py",
            "scripts/test/cost/test_fee.py",
            "bench/baseline.txt",
            "Makefile",
            "test/family/locked_fc01/family_vesting_claim.cabol",
            "examples/out.compact",
            "lode/MIDNIGHT-plan.md",
            "lode/midnight-notes.md",
            "src/uplc/optimize.ml",
        ]
        refused = refused_paths(touched)
        self.assertIn("test/backend/foo.ml", refused)
        self.assertIn("scripts/cost/measure.py", refused)
        self.assertIn("scripts/test/cost/test_fee.py", refused)
        self.assertIn("bench/baseline.txt", refused)
        self.assertIn("Makefile", refused)
        self.assertIn("test/family/locked_fc01/family_vesting_claim.cabol", refused)
        self.assertIn("examples/out.compact", refused)
        self.assertIn("lode/MIDNIGHT-plan.md", refused)
        self.assertIn("lode/midnight-notes.md", refused)
        self.assertNotIn("src/uplc/optimize.ml", refused)

    def test_build_scratch_prefixes_are_refused(self) -> None:
        refused = refused_paths(["_build-mre/foo", "_build-m2b-x/bar", "_build/default/x"])
        self.assertIn("_build-mre/foo", refused)
        self.assertIn("_build-m2b-x/bar", refused)
        self.assertNotIn("_build/default/x", refused)

    def test_similar_names_are_not_refused(self) -> None:
        self.assertEqual(
            refused_paths(["testing/foo", "Makefile.local", "src/bench.h", "script/x.py"]),
            [],
        )


class KeepRuleTest(unittest.TestCase):
    def test_improvement_keeps(self) -> None:
        base = [
            fee_row("a", "cabol", "ctx", "1000"),
            fee_row("b", "pascard", "ctx", "2000"),
        ]
        changed = [
            fee_row("a", "cabol", "ctx", "900"),
            fee_row("b", "pascard", "ctx", "2000"),
        ]
        verdict = decide_keep(base, changed)
        self.assertEqual(verdict["decision"], "keep")
        self.assertFalse(verdict["tradeoff"])
        self.assertIn("cabol", verdict["reason"])
        self.assertEqual(len(verdict["programs"]), 2)
        self.assertEqual(verdict["totals"]["cabol"]["changed"], "900")

    def test_exactly_half_a_percent_keeps(self) -> None:
        base = [fee_row("a", "cabol", "ctx", "2000")]
        changed = [fee_row("a", "cabol", "ctx", "1990")]
        verdict = decide_keep(base, changed)
        self.assertEqual(verdict["decision"], "keep")

    def test_below_half_a_percent_discards(self) -> None:
        base = [fee_row("a", "cabol", "ctx", "2000")]
        changed = [fee_row("a", "cabol", "ctx", "1991")]
        verdict = decide_keep(base, changed)
        self.assertEqual(verdict["decision"], "discard")
        self.assertEqual(verdict["reason"], "no improvement")

    def test_one_program_two_percent_keeps(self) -> None:
        # Ruling 29: a single-program win keeps although its language
        # total moves by far less than 0.5 %.
        base = [fee_row("a", "adabasic", "ctx", "1000"),
                fee_row("b", "adabasic", "ctx", "100000")]
        changed = [fee_row("a", "adabasic", "ctx", "980"),
                   fee_row("b", "adabasic", "ctx", "100000")]
        verdict = decide_keep(base, changed)
        self.assertEqual(verdict["decision"], "keep")
        self.assertEqual(verdict["reason"],
                         "program fee improved by at least 2% for a/ctx")

    def test_one_program_below_two_percent_discards(self) -> None:
        base = [fee_row("a", "adabasic", "ctx", "1000"),
                fee_row("b", "adabasic", "ctx", "100000")]
        changed = [fee_row("a", "adabasic", "ctx", "981"),
                   fee_row("b", "adabasic", "ctx", "100000")]
        verdict = decide_keep(base, changed)
        self.assertEqual(verdict["decision"], "discard")
        self.assertEqual(verdict["reason"], "no improvement")

    def test_one_program_win_with_another_program_worse_discards(self) -> None:
        base = [fee_row("a", "adabasic", "ctx", "1000"),
                fee_row("b", "adabasic", "ctx", "100000")]
        changed = [fee_row("a", "adabasic", "ctx", "900"),
                   fee_row("b", "adabasic", "ctx", "100001")]
        verdict = decide_keep(base, changed)
        self.assertEqual(verdict["decision"], "discard")
        self.assertIn("fee rose for b/ctx", verdict["reason"])

    def test_language_and_program_wins_are_both_named(self) -> None:
        base = [fee_row("a", "cabol", "ctx", "1000")]
        changed = [fee_row("a", "cabol", "ctx", "900")]
        verdict = decide_keep(base, changed)
        self.assertEqual(verdict["decision"], "keep")
        self.assertEqual(
            verdict["reason"],
            "fee improved for cabol; program fee improved by at least 2% for a/ctx",
        )

    def test_tiny_fees_do_not_round_into_a_win(self) -> None:
        # Review r1: with the default Decimal context a shrunken threshold
        # can underflow; the scaled comparison keeps these discards.
        cases = [
            ([("a", "1E-1000026")], [("a", "1E-1000026")]),
            ([("a", "2.01E-1000024")], [("a", "2E-1000024")]),
            ([("a", "6E-1000025"), ("b", "1E-1000019")],
             [("a", "5.9E-1000025"), ("b", "1E-1000019")]),
        ]
        for base_fees, changed_fees in cases:
            with self.subTest(base=base_fees, changed=changed_fees):
                base = [fee_row(k, "adabasic", "ctx", v) for k, v in base_fees]
                changed = [fee_row(k, "adabasic", "ctx", v) for k, v in changed_fees]
                verdict = decide_keep(base, changed)
                self.assertEqual(verdict["decision"], "discard")
                self.assertEqual(verdict["reason"], "no improvement")

    def test_high_precision_fees_do_not_round_into_a_win(self) -> None:
        # Review r2: drops strictly below 0.5 % (language) and 2 % (one
        # program) by 1E-30 of the fee, with more digits than the Decimal
        # context keeps, at ordinary and at very large magnitudes, discard.
        lang = "0.995000000000000000000000000001"
        prog = "0.980000000000000000000000000001"
        cases = [
            ([("a", "1")], [("a", lang)]),
            ([("a", "1E+999999")], [("a", lang + "E+999999")]),
            ([("a", "1"), ("b", "100000")], [("a", prog), ("b", "100000")]),
            ([("a", "1E+999997"), ("b", "1E+999999")],
             [("a", prog + "E+999997"), ("b", "1E+999999")]),
        ]
        for base_fees, changed_fees in cases:
            with self.subTest(base=base_fees, changed=changed_fees):
                base = [fee_row(k, "adabasic", "ctx", v) for k, v in base_fees]
                changed = [fee_row(k, "adabasic", "ctx", v) for k, v in changed_fees]
                verdict = decide_keep(base, changed)
                self.assertEqual(verdict["decision"], "discard")
                self.assertEqual(verdict["reason"], "no improvement")

    def test_unchanged_scores_discard(self) -> None:
        rows = [fee_row("a", "cabol", "ctx", "1000")]
        verdict = decide_keep(rows, [dict(row) for row in rows])
        self.assertEqual(verdict["decision"], "discard")
        self.assertEqual(verdict["reason"], "no improvement")

    def test_a_program_that_gets_worse_discards(self) -> None:
        base = [
            fee_row("a", "cabol", "ctx", "1000"),
            fee_row("b", "cabol", "ctx", "1000"),
        ]
        changed = [
            fee_row("a", "cabol", "ctx", "900"),
            fee_row("b", "cabol", "ctx", "1001"),
        ]
        verdict = decide_keep(base, changed)
        self.assertEqual(verdict["decision"], "discard")
        self.assertIn("fee rose for b/ctx", verdict["reason"])

    def test_rising_raw_metric_keeps_with_tradeoff_flag(self) -> None:
        base = [fee_row("a", "cabol", "ctx", "1000", cpu=1000, memory=100, witness=50)]
        changed = [fee_row("a", "cabol", "ctx", "900", cpu=1100, memory=100, witness=50)]
        verdict = decide_keep(base, changed)
        self.assertEqual(verdict["decision"], "keep")
        self.assertTrue(verdict["tradeoff"])
        self.assertIn("trade-off", verdict["reason"])

    def test_missing_fee_discards(self) -> None:
        base = [fee_row("a", "cabol", "ctx", "1000")]
        changed = [fee_row("a", "cabol", "ctx", None, verdict="reject")]
        verdict = decide_keep(base, changed)
        self.assertEqual(verdict["decision"], "discard")
        self.assertIn("fee missing", verdict["reason"])

    def test_experiment_error_discards(self) -> None:
        base = [fee_row("a", "cabol", "ctx", "1000")]
        bad = fee_row("a", "cabol", "ctx", None, status="error", verdict="error")
        bad["diagnostic"] = "compile failed"
        verdict = decide_keep(base, [bad])
        self.assertEqual(verdict["decision"], "discard")
        self.assertIn("experiment error", verdict["reason"])

    def test_missing_row_discards(self) -> None:
        base = [fee_row("a", "cabol", "ctx", "1000")]
        verdict = decide_keep(base, [])
        self.assertEqual(verdict["decision"], "discard")
        self.assertIn("missing row", verdict["reason"])

    def test_reject_rows_without_a_score_are_skipped(self) -> None:
        base = [
            fee_row("a", "cabol", "ctx", "1000"),
            fee_row("a", "cabol", "bad", None, verdict="reject"),
        ]
        changed = [
            fee_row("a", "cabol", "ctx", "900"),
            fee_row("a", "cabol", "bad", None, verdict="reject"),
        ]
        verdict = decide_keep(base, changed)
        self.assertEqual(verdict["decision"], "keep")
        self.assertEqual(len(verdict["programs"]), 1)

    def test_missing_scoreless_row_discards(self) -> None:
        base = [
            fee_row("a", "cabol", "ctx", "1000"),
            fee_row("a", "cabol", "bad", None, verdict="reject"),
        ]
        changed = [fee_row("a", "cabol", "ctx", "900")]
        verdict = decide_keep(base, changed)
        self.assertEqual(verdict["decision"], "discard")
        self.assertIn("missing row", verdict["reason"])

    def test_error_in_a_scoreless_row_discards(self) -> None:
        base = [
            fee_row("a", "cabol", "ctx", "1000"),
            fee_row("a", "cabol", "bad", None, verdict="reject"),
        ]
        bad = fee_row("a", "cabol", "bad", None, status="error", verdict="error")
        bad["diagnostic"] = "timeout"
        changed = [fee_row("a", "cabol", "ctx", "900"), bad]
        verdict = decide_keep(base, changed)
        self.assertEqual(verdict["decision"], "discard")
        self.assertIn("experiment error", verdict["reason"])

    def test_fee_without_raw_metrics_discards(self) -> None:
        base = [fee_row("a", "cabol", "ctx", "1000")]
        changed = [fee_row("a", "cabol", "ctx", "900", cpu=None)]
        verdict = decide_keep(base, changed)
        self.assertEqual(verdict["decision"], "discard")
        self.assertIn("raw metric", verdict["reason"])

    def test_duplicate_row_discards_even_when_the_last_copy_improves(self) -> None:
        base = [fee_row("a", "cabol", "ctx", "1000")]
        worse = fee_row("a", "cabol", "ctx", "2000")
        better = fee_row("a", "cabol", "ctx", "900")
        verdict = decide_keep(base, [worse, better])
        self.assertEqual(verdict["decision"], "discard")
        self.assertIn("duplicate row", verdict["reason"])

    def test_extra_row_discards(self) -> None:
        base = [fee_row("a", "cabol", "ctx", "1000")]
        changed = [
            fee_row("a", "cabol", "ctx", "900"),
            fee_row("b", "cabol", "ctx", "900"),
        ]
        verdict = decide_keep(base, changed)
        self.assertEqual(verdict["decision"], "discard")
        self.assertIn("extra row", verdict["reason"])

    def test_scoreless_row_gaining_a_fee_discards(self) -> None:
        base = [
            fee_row("a", "cabol", "ctx", "1000"),
            fee_row("a", "cabol", "bad", None, verdict="reject"),
        ]
        changed = [
            fee_row("a", "cabol", "ctx", "900"),
            fee_row("a", "cabol", "bad", "10"),
        ]
        verdict = decide_keep(base, changed)
        self.assertEqual(verdict["decision"], "discard")
        self.assertIn("unexpected fee", verdict["reason"])

    def test_invalid_status_discards(self) -> None:
        base = [fee_row("a", "cabol", "ctx", "1000")]
        changed = [fee_row("a", "cabol", "ctx", "900")]
        changed[0]["status"] = "measured-ish"
        verdict = decide_keep(base, changed)
        self.assertEqual(verdict["decision"], "discard")
        self.assertIn("invalid status", verdict["reason"])


class GuardCheckTest(unittest.TestCase):
    def test_identical_matrices_pass(self) -> None:
        cells = [("purpose.spending", "accept", None), ("reject.bad", "reject", "check")]
        check = guard_check(locked_matrix(cells), locked_matrix(cells))
        self.assertTrue(check["ok"])
        self.assertEqual(check["flips"], [])

    def test_a_verdict_flip_discards(self) -> None:
        cells = [("purpose.spending", "accept", None), ("reject.bad", "reject", "check")]
        baseline = locked_matrix(cells)
        flipped = [matrix_case(case_id, cells) for case_id in LOCKED_CASE_IDS]
        flipped[0]["rows"][0] = {
            "name": "purpose.spending",
            "verdict": "reject",
            "reject_kind": "check",
            "context_sha256": HEX,
        }
        check = guard_check(baseline, matrix_document(flipped))
        self.assertFalse(check["ok"])
        self.assertIn("guard flips: 1", check["reason"])

    def test_a_rejection_kind_change_discards(self) -> None:
        cells = [("reject.bad", "reject", "check")]
        baseline = locked_matrix(cells)
        changed = matrix_document(
            [
                matrix_case(case_id, [("reject.bad", "reject", "evaluator")])
                for case_id in LOCKED_CASE_IDS
            ]
        )
        check = guard_check(baseline, changed)
        self.assertFalse(check["ok"])
        self.assertIn("guard flips: 5", check["reason"])

    def test_locked_fixtures_must_stay_one_matrix(self) -> None:
        cells = [("purpose.spending", "accept", None)]
        same = locked_matrix(cells)
        drifted = matrix_document(
            [
                matrix_case(
                    case_id,
                    cells if case_id != "locked-fc01-karda" else [("purpose.spending", "reject", "check")],
                )
                for case_id in LOCKED_CASE_IDS
            ]
        )
        # The drifted matrix compared with itself has no flips, but the
        # five fixtures are no longer one matrix.
        check = guard_check(drifted, drifted)
        self.assertFalse(check["ok"])
        self.assertIn("locked fixtures differ", check["reason"])
        self.assertTrue(guard_check(same, same)["ok"])

    def test_an_uncomparable_matrix_discards(self) -> None:
        cells = [("purpose.spending", "accept", None)]
        baseline = locked_matrix(cells)
        changed = {"cases": [], "parameters_sha256": HEX, "pluc_version": "pluc version 0.2.0"}
        check = guard_check(baseline, changed)
        self.assertFalse(check["ok"])
        self.assertIn("guard error", check["reason"])


class BudgetTest(unittest.TestCase):
    def test_each_limit_stops(self) -> None:
        limits = {"total_seconds": 100, "max_experiments": 40, "max_streak": 8}
        self.assertIsNone(stop_reason(10.0, 3, 3, **limits))
        self.assertIn("time", stop_reason(100.0, 3, 3, **limits))
        self.assertIn("experiment limit", stop_reason(10.0, 40, 3, **limits))
        self.assertIn("without a keep", stop_reason(10.0, 9, 8, **limits))


class LogRowTest(unittest.TestCase):
    def test_row_carries_every_reported_field(self) -> None:
        row = build_log_row(
            key="h1",
            title="t",
            languages=["cabol"],
            predicted_gain="1%",
            branch="family/cost-exp/h1",
            commit="abc",
            worker={"exit": 0, "timeout": False},
            diff=["src/x.ml"],
            refused=[],
            build={"ok": True, "returncode": 0, "timeout": False, "tail": ""},
            guard={"ok": True, "reason": "no flips; locked fixtures equal", "flips": []},
            verdict={
                "decision": "keep",
                "reason": "fee improved for cabol",
                "tradeoff": False,
                "programs": [{"case_id": "a"}],
                "totals": {"cabol": {}},
            },
            binary={"cabol": "bb" * 32},
            baseline_binary={"cabol": "aa" * 32},
            parameters_sha256="cc" * 32,
            started_at="2026-10-15T00:00:00Z",
            ended_at="2026-10-15T01:00:00Z",
        )
        for name in (
            "key", "branch", "commit", "worker_exit", "diff_paths",
            "build", "guard", "programs", "decision", "reason",
            "binary_hashes", "parameters_sha256", "started_at", "ended_at",
        ):
            self.assertIn(name, row)
        self.assertEqual(row["decision"], "keep")

    def test_refused_paths_override_the_verdict(self) -> None:
        row = build_log_row(
            key="h1",
            title="t",
            languages=[],
            predicted_gain=None,
            branch="b",
            commit="c",
            worker={"exit": 0, "timeout": False},
            diff=["test/x.ml"],
            refused=["test/x.ml"],
            build=None,
            guard=None,
            verdict=None,
            binary={},
            baseline_binary={},
            parameters_sha256=None,
            started_at="s",
            ended_at="e",
        )
        self.assertEqual(row["decision"], "discard")
        self.assertIn("refused paths", row["reason"])

    def test_status_summarizes_the_log(self) -> None:
        text = format_status(
            [
                {"key": "h1", "decision": "discard", "reason": "no improvement"},
                {"key": "h2", "decision": "keep", "reason": "fee improved for cabol",
                 "branch": "family/cost-exp/h2", "tradeoff": True},
                {"key": "h3", "decision": "discard", "reason": "fee rose for a/ctx"},
            ]
        )
        self.assertIn("experiments: 3", text)
        self.assertIn("kept: 1", text)
        self.assertIn("without a keep in a row: 1", text)
        self.assertIn("keep h2 family/cost-exp/h2 trade-off", text)


class BuildSlotTest(unittest.TestCase):
    FLAKE_TAIL = (
        'File "src/pascard/pascard_main.ml", line 124, characters 12-54:\n'
        'Error: The module "Cabol_pascard.Product_compile" is an alias '
        'for module "Cabol_pascard__Product_compile", which is missing'
    )
    # Verbatim from the cardalog-decode-reuse build of the first loop run
    # (2026-10-17); a second build of the same tree is green.
    INCONSISTENT_TAIL = (
        'File "_none_", line 1:\n'
        'Error: Files "src/pascard/.pascard_main.eobjs/native/'
        'dune__exe__Pascard_main.cmx"\n'
        '       and "src/pascard/cabol_pascard.cmxa"\n'
        '       make inconsistent assumptions over interface '
        '"Cabol_pascard__Product_compile"'
    )

    # Verbatim fresh-tree build tail of the run-1 re-judge (2026-10-18): Menhir
    # warnings, the location, OCaml's source excerpt, then the alias error.
    FRESH_TREE_TAIL = 'File "src/pascard/parser.mly", line 1935, characters 7-11:\nWarning: the token STAR is unused.\nFile "src/pascard/parser.mly", line 1902, characters 16-22:\nWarning: the token V2_INT is unused.\nWarning: 10 states have shift/reduce conflicts.\nWarning: 8 states have reduce/reduce conflicts.\nWarning: 12 shift/reduce conflicts were arbitrarily resolved.\nWarning: 220 reduce/reduce conflicts were arbitrarily resolved.\nFile "src/parser/parser.mly", line 2249, characters 4-16:\nWarning: production blaster_integer_comparison -> IS LESS_THAN is never reduced.\nFile "src/parser/parser.mly", line 2253, characters 4-19:\nWarning: production blaster_integer_comparison -> IS GREATER_THAN is never reduced.\nWarning: in total, 2 productions are never reduced.\nWarning: 16 states have shift/reduce conflicts.\nWarning: 26 shift/reduce conflicts were arbitrarily resolved.\nFile "src/pascard/pascard_main.ml", line 127, characters 12-54:\n127 |       match Cabol_pascard.Product_compile.parse_source ~filename:path src with\n                  ^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^^\nError: The module "Cabol_pascard.Product_compile" is an alias for module "Cabol_pascard__Product_compile", which is missing'

    def test_flake_classifier_accepts_only_whole_known_flakes(self) -> None:
        flake = loop.transient_flake_only
        # Known diagnostics alone, together, with CRLF line ends, or with
        # an ANSI-coloured header: retried.
        self.assertTrue(flake(self.FLAKE_TAIL))
        self.assertTrue(flake(self.INCONSISTENT_TAIL))
        self.assertTrue(flake(self.FLAKE_TAIL + "\n" + self.INCONSISTENT_TAIL))
        self.assertTrue(flake(self.INCONSISTENT_TAIL.replace("\n", "\r\n")))
        self.assertTrue(
            flake(self.INCONSISTENT_TAIL.replace(
                "Error:", "\x1b[1;31mError\x1b[0m:"))
        )
        # Real tails carry warning and source-excerpt lines.
        self.assertTrue(flake(self.FRESH_TREE_TAIL))
        # A tail cut at the log limit is read as it is: a first-line
        # fragment (of a warning or of a genuine error) refuses (review r3).
        for fragment in ("ed.", "rror: Unbound value x",
                         "Error: Unbound value x",
                         "rror (warning 26 [unused-var]): unused variable x.",
                         'atal error: exception Sys_error("x")'):
            for known in (self.FLAKE_TAIL, self.INCONSISTENT_TAIL):
                with self.subTest(fragment=fragment):
                    self.assertFalse(flake(fragment + "\n" + known))
        # An indented non-fatal warning is a header in the wrong place:
        # refused beside each flake, in both orders, with spaces, tabs or
        # ANSI colour (review r3); at column zero it is allowed.
        for indented in (" Warning: token STAR unused",
                         "    Warning: token STAR unused",
                         "\tWarning: token STAR unused",
                         "  \x1b[35mWarning\x1b[0m: token STAR unused"):
            for known in (self.FLAKE_TAIL, self.INCONSISTENT_TAIL):
                with self.subTest(indented=indented, order="after"):
                    self.assertFalse(flake(known + "\n" + indented))
                with self.subTest(indented=indented, order="before"):
                    self.assertFalse(flake(indented + "\n" + known))
        self.assertTrue(flake("\x1b[35mWarning\x1b[0m: token STAR unused\n"
                              + self.INCONSISTENT_TAIL))
        # A source excerpt or a warning beside a genuine error refuses.
        self.assertFalse(flake(
            'File "src/x.ml", line 3, characters 2-5:\n3 | let y = z\n'
            "        ^^^\nError: Unbound value z\n" + self.INCONSISTENT_TAIL))
        self.assertFalse(flake(
            "Warning: the token STAR is unused.\n"
            "Error: Unbound value z\n" + self.INCONSISTENT_TAIL))
        # Warnings and excerpts alone are no message: not retried.
        self.assertFalse(flake("Warning: the token STAR is unused.\n3 | x\n  ^\n"))
        # No message, or a marker that is not the complete diagnostic form.
        alone = {
            "empty": "",
            "location only (CRLF)": 'File "a.ml", line 1:\r\n',
            "marker outside a message":
                "note: make inconsistent assumptions over interface X",
            "partial alias form":
                'Error: The module "A" is an alias for module "A__B"',
            "missing file naming the marker":
                "Error: I/O error: make inconsistent assumptions over "
                "interface: No such file or directory",
            "marker in a hint of a compile error":
                "Error: Unbound value other\n"
                "       Hint: make inconsistent assumptions over interface X",
            "extra indented text in the flake message":
                self.INCONSISTENT_TAIL + "\n       and something else",
            "unindented text after the flake":
                self.INCONSISTENT_TAIL + "\nsome other text",
        }
        for name, tail in alone.items():
            with self.subTest(name):
                self.assertFalse(flake(tail))
        # Any other error beside a known flake, in either order.
        others = {
            "genuine compile error": "Error: unbound value other",
            "type error":
                'File "src/x.ml", line 3:\n'
                "Error: This expression has type int but an expression "
                "was expected of type string",
            "promoted warning":
                'File "src/x.ml", line 3, characters 6-11:\n'
                "Error (warning 26 [unused-var]): unused variable other.",
            "coloured error": "\x1b[1;31mError\x1b[0m: Unbound value other",
            "indented error": "   Error: Unbound value other",
            "fatal error":
                'Fatal error: exception Sys_error("missing.ml: No such '
                'file or directory")',
            "indented fatal error":
                '  Fatal error: exception Sys_error("missing.ml: No such '
                'file or directory")',
        }
        # A diagnostic wrapped inside a quoted path field (review r2).
        for name, inner in {
            "compile error": "Error: Unbound value other",
            "promoted warning":
                "Error (warning 26 [unused-var]): unused variable other.",
            "fatal error": 'Fatal error: exception Sys_error("x")',
            "coloured error": "\x1b[1;31mError\x1b[0m: Unbound value other",
        }.items():
            with self.subTest(f"{name} inside the first path"):
                self.assertFalse(flake(
                    'Error: Files "a\n'
                    f"       {inner}\n"
                    '       .cmx" and "b.cmxa" make inconsistent assumptions '
                    'over interface "M"'
                ))
            with self.subTest(f"{name} inside the second path"):
                self.assertFalse(flake(
                    'Error: Files "a.cmx" and "b\n'
                    f"       {inner}\n"
                    '       .cmxa" make inconsistent assumptions over '
                    'interface "M"'
                ))
        for known in (self.FLAKE_TAIL, self.INCONSISTENT_TAIL):
            for name, other in others.items():
                with self.subTest(f"flake then {name}"):
                    self.assertFalse(flake(known + "\n" + other))
                with self.subTest(f"{name} then flake"):
                    self.assertFalse(flake(other + "\n" + known))

    def test_stale_untracked_dep_objects_are_removed_before_the_retry(self) -> None:
        for first_tail, retried in ((self.INCONSISTENT_TAIL, True),
                                    ("Error: unbound value genuine", False)):
            with self.subTest(retried=retried):
                seen = []
                builds = iter([
                    {"returncode": 1, "timeout": False, "tail": first_tail},
                    {"returncode": 0, "timeout": False, "tail": "green"},
                ])

                def fake_run(argv, cwd, timeout, env=None):
                    if "dune" in argv:
                        seen.append((cwd / loop.UNTRACKED_DEP_OBJECTS).exists())
                        return next(builds)
                    return {"returncode": 0, "timeout": False, "tail": ""}

                real = loop.run_command
                loop.run_command = fake_run
                try:
                    with tempfile.TemporaryDirectory() as raw:
                        slot = self.make_slot(raw)
                        (slot / "_build" / "install" / "default" / "bin").mkdir(parents=True)
                        stale = slot / loop.UNTRACKED_DEP_OBJECTS / "native"
                        stale.mkdir(parents=True)
                        (stale / "dune__exe__Pascard_main.cmx").write_text("stale")
                        result = build_slot(slot, 60)
                        still_there = (slot / loop.UNTRACKED_DEP_OBJECTS).exists()
                finally:
                    loop.run_command = real
                if retried:
                    # Present for the first attempt, removed for the retry.
                    self.assertEqual(seen, [True, False])
                    self.assertTrue(result["ok"])
                    self.assertEqual(result["attempts"], 2)
                    self.assertFalse(still_there)
                else:
                    # No retry, no removal.
                    self.assertEqual(seen, [True])
                    self.assertFalse(result["ok"])
                    self.assertTrue(still_there)

    def test_a_cut_tail_with_a_genuine_error_first_is_not_retried(self) -> None:
        # Review r3: the kept tail of 2001 characters of output starts
        # inside a genuine one-line error ("rror: ..."); output of exactly
        # 2000 characters is not cut and starts with the whole error. Both
        # are read as they are: one attempt, no removal.
        def output(total: int) -> str:
            head = "Error: Unbound value x\nWarning: the token "
            tail = " is unused.\n" + self.FLAKE_TAIL
            return head + "X" * (total - len(head) - len(tail)) + tail

        for total, starts in ((2001, "rror: Unbound value x\n"),
                              (2000, "Error: Unbound value x\n")):
            kept = loop._tail(output(total))
            self.assertEqual(len(kept), 2000)
            self.assertTrue(kept.startswith(starts))
            calls = []

            def fake_run(argv, cwd, timeout, env=None, kept=kept):
                if "dune" in argv:
                    calls.append(argv)
                    return {"returncode": 1, "timeout": False, "tail": kept}
                return {"returncode": 0, "timeout": False, "tail": ""}

            real = loop.run_command
            loop.run_command = fake_run
            try:
                with tempfile.TemporaryDirectory() as raw:
                    slot = self.make_slot(raw)
                    stale = slot / loop.UNTRACKED_DEP_OBJECTS
                    stale.mkdir(parents=True)
                    result = build_slot(slot, 60)
                    still_there = stale.exists()
            finally:
                loop.run_command = real
            with self.subTest(total=total):
                self.assertFalse(result["ok"])
                self.assertEqual(result["attempts"], 1)
                self.assertEqual(len(calls), 1)
                self.assertTrue(still_there)

    def _objects_tree(self, root: Path) -> Path:
        target = root / loop.UNTRACKED_DEP_OBJECTS
        (target / "native").mkdir(parents=True)
        (target / "native" / "dune__exe__Pascard_main.cmx").write_text("x")
        return target

    def test_untracked_dep_objects_behind_a_symlink_are_left_alone(self) -> None:
        parts = loop.UNTRACKED_DEP_OBJECTS.parts
        for depth in range(len(parts)):
            for where in ("inside", "outside"):
                with self.subTest(component=parts[depth], target=where), \
                        tempfile.TemporaryDirectory() as raw, \
                        tempfile.TemporaryDirectory() as other_raw:
                    slot = Path(raw) / "slot"
                    slot.mkdir()
                    # The real tree the link points at: inside the slot or
                    # outside it. Only the component at `depth` is a link.
                    base = slot / "real" if where == "inside" else Path(other_raw)
                    target = self._objects_tree(base)
                    link = slot.joinpath(*parts[: depth + 1])
                    link.parent.mkdir(parents=True, exist_ok=True)
                    link.symlink_to(base.joinpath(*parts[: depth + 1]),
                                    target_is_directory=True)
                    self.assertFalse(loop.remove_untracked_dep_objects(slot))
                    self.assertTrue(target.is_dir())
        # The slot itself as a link to a directory holding the objects.
        with tempfile.TemporaryDirectory() as raw:
            real = Path(raw) / "real"
            target = self._objects_tree(real)
            slot = Path(raw) / "slot"
            slot.symlink_to(real, target_is_directory=True)
            self.assertFalse(loop.remove_untracked_dep_objects(slot))
            self.assertTrue(target.is_dir())
        # A regular file at the path, and an absent path: nothing to do.
        with tempfile.TemporaryDirectory() as raw:
            slot = Path(raw)
            path = slot / loop.UNTRACKED_DEP_OBJECTS
            path.parent.mkdir(parents=True)
            path.write_text("not a directory")
            self.assertFalse(loop.remove_untracked_dep_objects(slot))
            self.assertTrue(path.is_file())
            path.unlink()
            self.assertFalse(loop.remove_untracked_dep_objects(slot))

    def test_untracked_dep_objects_removal_survives_an_ancestor_swap(self) -> None:
        # A surviving worker child swaps _build for a link to an outside
        # tree after the helper opened the components: the removal stays
        # anchored to the opened directories, so the outside tree survives.
        with tempfile.TemporaryDirectory() as raw, \
                tempfile.TemporaryDirectory() as other_raw:
            slot = Path(raw)
            self._objects_tree(slot)
            outside = self._objects_tree(Path(other_raw))
            real_stat = os.stat
            swapped = []

            def swapping_stat(path, *args, **kwargs):
                if not swapped and kwargs.get("dir_fd") is not None:
                    swapped.append(True)
                    (slot / "_build").rename(slot / "_build.saved")
                    (slot / "_build").symlink_to(
                        Path(other_raw) / "_build", target_is_directory=True)
                return real_stat(path, *args, **kwargs)

            # The real platform supports anchored removal; the patched
            # os.stat is not in os.supports_dir_fd, so the check is pinned.
            self.assertTrue(loop._anchored_removal_supported())
            with patch.object(os, "stat", swapping_stat), \
                    patch.object(loop, "_anchored_removal_supported", lambda: True):
                removed = loop.remove_untracked_dep_objects(slot)
            self.assertEqual(swapped, [True])
            self.assertTrue(removed)
            self.assertTrue(outside.is_dir())
            self.assertFalse(
                (slot / "_build.saved").joinpath(
                    *loop.UNTRACKED_DEP_OBJECTS.parts[1:]).exists())
            self.assertTrue((slot / "_build").is_symlink())

    def test_untracked_dep_objects_close_failures_stay_best_effort(self) -> None:
        # The first release of a helper-owned descriptor fails (after
        # actually closing it): the helper still releases every other
        # descriptor it opened, raises nothing, and keeps its result, both
        # after a removal and after a caught removal error.
        real_open, real_close = os.open, os.close
        for rmtree_fails in (False, True):
            with self.subTest(rmtree_fails=rmtree_fails), \
                    tempfile.TemporaryDirectory() as raw:
                slot = Path(raw)
                target = self._objects_tree(slot)
                opened, released = [], []
                in_helper = [True]

                def tracking_open(path, flags, *args, **kwargs):
                    fd = real_open(path, flags, *args, **kwargs)
                    if in_helper[0]:
                        opened.append(fd)
                    return fd

                def failing_close(fd):
                    real_close(fd)
                    if fd in opened and fd not in released:
                        released.append(fd)
                        if len(released) == 1:
                            raise InterruptedError(4, "interrupted close")

                def failing_rmtree(*args, **kwargs):
                    raise PermissionError(13, "denied")

                failing_rmtree.avoids_symlink_attacks = True
                real_rmtree = shutil.rmtree

                def quiet_rmtree(*args, **kwargs):
                    # rmtree's own descriptors are not the helper's.
                    in_helper[0] = False
                    try:
                        return real_rmtree(*args, **kwargs)
                    finally:
                        in_helper[0] = True

                quiet_rmtree.avoids_symlink_attacks = True
                with patch.object(os, "open", tracking_open), \
                        patch.object(os, "close", failing_close), \
                        patch.object(loop, "_anchored_removal_supported", lambda: True), \
                        patch.object(shutil, "rmtree",
                                     failing_rmtree if rmtree_fails else quiet_rmtree):
                    result = loop.remove_untracked_dep_objects(slot)
                # The slot plus the four parent components were opened, and
                # every one of them was released exactly once.
                self.assertEqual(len(opened), len(loop.UNTRACKED_DEP_OBJECTS.parts))
                self.assertEqual(sorted(released), sorted(opened))
                self.assertEqual(result, not rmtree_fails)
                self.assertEqual(target.exists(), rmtree_fails)

    def test_inconsistent_assumptions_flake_is_retried_once(self) -> None:
        builds = iter(
            [
                {"returncode": 1, "timeout": False, "tail": self.INCONSISTENT_TAIL},
                {"returncode": 0, "timeout": False, "tail": "green"},
            ]
        )

        def fake_run(argv, cwd, timeout, env=None):
            if "dune" in argv:
                return next(builds)
            return {"returncode": 0, "timeout": False, "tail": ""}

        real = loop.run_command
        loop.run_command = fake_run
        try:
            with tempfile.TemporaryDirectory() as raw:
                slot = self.make_slot(raw)
                (slot / "_build" / "install" / "default" / "bin").mkdir(parents=True)
                result = build_slot(slot, 60)
        finally:
            loop.run_command = real
        self.assertTrue(result["ok"])
        self.assertEqual(result["attempts"], 2)
        self.assertIn("retry green", result["tail"])
        self.assertIn("inconsistent assumptions", result["tail"])

    def test_inconsistent_assumptions_with_a_real_error_is_not_retried(self) -> None:
        calls = []

        def fake_run(argv, cwd, timeout, env=None):
            calls.append(argv)
            if "dune" in argv:
                return {
                    "returncode": 1,
                    "timeout": False,
                    "tail": self.INCONSISTENT_TAIL + "\nError: unbound value other",
                }
            return {"returncode": 0, "timeout": False, "tail": ""}

        real = loop.run_command
        loop.run_command = fake_run
        try:
            with tempfile.TemporaryDirectory() as raw:
                slot = self.make_slot(raw)
                (slot / "_build" / "install" / "default" / "bin").mkdir(parents=True)
                result = build_slot(slot, 60)
        finally:
            loop.run_command = real
        self.assertFalse(result["ok"])
        self.assertEqual(result["attempts"], 1)
        self.assertIn("not retried", result["tail"])
        self.assertEqual(sum("dune" in argv for argv in calls), 1)

    def git(self, repo: Path, *args: str) -> None:
        proc = subprocess.run(
            ["git", "-C", str(repo), *args],
            capture_output=True,
            text=True,
            timeout=60,
            check=False,
        )
        self.assertEqual(proc.returncode, 0, f"git {args}: {proc.stderr}")

    def make_slot(self, raw: str) -> Path:
        slot = Path(raw)
        self.git(slot, "init", "-q", "--initial-branch=master")
        self.git(slot, "config", "user.email", "loop-test@example.invalid")
        self.git(slot, "config", "user.name", "loop-test")
        self.git(slot, "config", "commit.gpgsign", "false")
        (slot / ".envrc").write_text("export X=1\n", encoding="utf-8")
        (slot / "source.ml").write_text("let x = 1\n", encoding="utf-8")
        self.git(slot, "add", "-A")
        self.git(slot, "commit", "-qm", "fixture")
        return slot

    def test_direnv_allow_failure_fails_the_build(self) -> None:
        calls = []

        def fake_run(argv, cwd, timeout, env=None):
            calls.append(argv)
            return {"returncode": 1, "timeout": False, "tail": "blocked"}

        real = loop.run_command
        loop.run_command = fake_run
        try:
            with tempfile.TemporaryDirectory() as raw:
                slot = Path(raw)
                (slot / ".envrc").write_text("export X=1\n", encoding="utf-8")
                result = build_slot(slot, 60)
        finally:
            loop.run_command = real
        self.assertFalse(result["ok"])
        self.assertIn("direnv allow failed", result["tail"])
        self.assertEqual(len(calls), 1)

    def test_success_needs_the_install_bindir(self) -> None:
        calls = []

        def fake_run(argv, cwd, timeout, env=None):
            calls.append((argv, env))
            return {"returncode": 0, "timeout": False, "tail": ""}

        real = loop.run_command
        loop.run_command = fake_run
        try:
            with tempfile.TemporaryDirectory() as raw:
                slot = self.make_slot(raw)
                missing = build_slot(slot, 60)
                bindir = slot / "_build" / "install" / "default" / "bin"
                bindir.mkdir(parents=True)
                present = build_slot(slot, 60)
        finally:
            loop.run_command = real
        self.assertFalse(missing["ok"])
        self.assertIn("without", missing["tail"])
        self.assertTrue(present["ok"])
        build_call = [call for call in calls if "dune" in call[0]][0]
        self.assertEqual(build_call[0][-5:], ["dune", "build", "-j", "1", "@install"])
        # The build runs under the trusted snapshot environment (never
        # the re-evaluated slot .envrc): the snapshot PATH resolves
        # dune, loader/Python settings are scrubbed, and the cache is
        # explicitly disabled.
        build_env = build_call[1]
        self.assertEqual(build_env["DUNE_CACHE"], "disabled")
        self.assertEqual(build_env["PATH"], os.environ.get("PATH", ""))
        for key in build_env:
            self.assertFalse(key.startswith(("PYTHON", "LD_", "DYLD_")), key)

    def test_transient_flake_is_retried_once_with_both_diagnostics(self) -> None:
        builds = iter(
            [
                {"returncode": 1, "timeout": False, "tail": self.FLAKE_TAIL},
                {"returncode": 0, "timeout": False, "tail": "green"},
            ]
        )

        def fake_run(argv, cwd, timeout, env=None):
            if "dune" in argv:
                return next(builds)
            return {"returncode": 0, "timeout": False, "tail": ""}

        real = loop.run_command
        loop.run_command = fake_run
        try:
            with tempfile.TemporaryDirectory() as raw:
                slot = self.make_slot(raw)
                (slot / "_build" / "install" / "default" / "bin").mkdir(parents=True)
                result = build_slot(slot, 60)
        finally:
            loop.run_command = real
        self.assertTrue(result["ok"])
        self.assertEqual(result["attempts"], 2)
        self.assertIn("retry green", result["tail"])
        self.assertIn("alias for module", result["tail"])
        self.assertIn("green", result["tail"])

    def test_persistent_transient_failure_keeps_both_diagnostics(self) -> None:
        builds = iter(
            [
                {"returncode": 1, "timeout": False, "tail": self.FLAKE_TAIL},
                {"returncode": 1, "timeout": False, "tail": self.FLAKE_TAIL},
            ]
        )

        def fake_run(argv, cwd, timeout, env=None):
            if "dune" in argv:
                return next(builds)
            return {"returncode": 0, "timeout": False, "tail": ""}

        real = loop.run_command
        loop.run_command = fake_run
        try:
            with tempfile.TemporaryDirectory() as raw:
                slot = self.make_slot(raw)
                (slot / "_build" / "install" / "default" / "bin").mkdir(parents=True)
                result = build_slot(slot, 60)
        finally:
            loop.run_command = real
        self.assertFalse(result["ok"])
        self.assertEqual(result["attempts"], 2)
        self.assertEqual(result["tail"].count("which is missing"), 2)

    def test_genuine_compile_error_is_not_retried(self) -> None:
        calls = []

        def fake_run(argv, cwd, timeout, env=None):
            calls.append(argv)
            if "dune" in argv:
                return {
                    "returncode": 1,
                    "timeout": False,
                    "tail": "Error: unbound value genuine_compile_error",
                }
            return {"returncode": 0, "timeout": False, "tail": ""}

        real = loop.run_command
        loop.run_command = fake_run
        try:
            with tempfile.TemporaryDirectory() as raw:
                slot = self.make_slot(raw)
                (slot / "_build" / "install" / "default" / "bin").mkdir(parents=True)
                result = build_slot(slot, 60)
        finally:
            loop.run_command = real
        self.assertFalse(result["ok"])
        self.assertEqual(result["attempts"], 1)
        self.assertIn("genuine_compile_error", result["tail"])
        self.assertEqual(sum("dune" in argv for argv in calls), 1)

    def test_flake_with_a_real_error_is_not_retried(self) -> None:
        def fake_run(argv, cwd, timeout, env=None):
            if "dune" in argv:
                return {
                    "returncode": 1,
                    "timeout": False,
                    "tail": self.FLAKE_TAIL + "\nError: unbound value other",
                }
            return {"returncode": 0, "timeout": False, "tail": ""}

        real = loop.run_command
        loop.run_command = fake_run
        try:
            with tempfile.TemporaryDirectory() as raw:
                slot = self.make_slot(raw)
                (slot / "_build" / "install" / "default" / "bin").mkdir(parents=True)
                result = build_slot(slot, 60)
        finally:
            loop.run_command = real
        self.assertFalse(result["ok"])
        self.assertEqual(result["attempts"], 1)

    def test_source_mutation_is_not_retried(self) -> None:
        def fake_run(argv, cwd, timeout, env=None):
            if "dune" in argv:
                (cwd / "source.ml").write_text("source changed by failed build\n")
                return {"returncode": 1, "timeout": False, "tail": self.FLAKE_TAIL}
            return {"returncode": 0, "timeout": False, "tail": ""}

        real = loop.run_command
        loop.run_command = fake_run
        try:
            with tempfile.TemporaryDirectory() as raw:
                slot = self.make_slot(raw)
                (slot / "_build" / "install" / "default" / "bin").mkdir(parents=True)
                result = build_slot(slot, 60)
        finally:
            loop.run_command = real
        self.assertFalse(result["ok"])
        self.assertEqual(result["attempts"], 1)
        self.assertIn("source tree changed", result["tail"])

    def test_a_timeout_is_not_retried(self) -> None:
        calls = []

        def fake_run(argv, cwd, timeout, env=None):
            calls.append(argv)
            if "dune" in argv:
                return {"returncode": 124, "timeout": True, "tail": "slow"}
            return {"returncode": 0, "timeout": False, "tail": ""}

        real = loop.run_command
        loop.run_command = fake_run
        try:
            with tempfile.TemporaryDirectory() as raw:
                slot = self.make_slot(raw)
                result = build_slot(slot, 60)
        finally:
            loop.run_command = real
        self.assertFalse(result["ok"])
        self.assertTrue(result["timeout"])
        self.assertEqual(result["attempts"], 1)
        self.assertEqual(sum("dune" in argv for argv in calls), 1)


class GitDiffTest(unittest.TestCase):
    """diff_paths and refusal against real temporary Git fixtures."""

    BASE_FILES = {
        "test/check.ml": "test fixture\n",
        "Makefile": "fixture driver\n",
        "src/compiler.ml": "base compiler\n",
    }

    def git(self, repo: Path, *args: str) -> str:
        proc = subprocess.run(
            ["git", "-C", str(repo), *args],
            capture_output=True,
            text=True,
            timeout=60,
            check=False,
        )
        self.assertEqual(proc.returncode, 0, f"git {args}: {proc.stderr}")
        return (proc.stdout or "").strip()

    def make_repo(self, root: Path) -> tuple[Path, str]:
        repo = root / "repo"
        repo.mkdir()
        self.git(repo, "init", "-q", "--initial-branch=master")
        self.git(repo, "config", "user.email", "loop-test@example.invalid")
        self.git(repo, "config", "user.name", "loop-test")
        self.git(repo, "config", "commit.gpgsign", "false")
        for name, content in self.BASE_FILES.items():
            path = repo / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(content, encoding="utf-8")
        self.git(repo, "add", "-A")
        self.git(repo, "commit", "-qm", "fixture baseline")
        return repo, self.git(repo, "rev-parse", "HEAD")

    def test_rename_out_of_a_protected_path_lists_both_sides(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            self.git(repo, "mv", "Makefile", "src/old-driver")
            paths = diff_paths(repo, oid)
            self.assertIn("Makefile", paths)
            self.assertIn("src/old-driver", paths)
            self.assertIn("Makefile", refused_paths(paths))

    def test_deletion_of_a_protected_file_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            (repo / "test/check.ml").unlink()
            paths = diff_paths(repo, oid)
            self.assertEqual(refused_paths(paths), ["test/check.ml"])

    def test_newline_names_are_not_split_or_missed(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            (repo / "test/new\ncheck.ml").write_text("new test\n", encoding="utf-8")
            (repo / "examples").mkdir()
            (repo / "examples/new\nprogram.compact").write_text(
                "midnight fixture\n", encoding="utf-8"
            )
            paths = diff_paths(repo, oid)
            refused = refused_paths(paths)
            self.assertIn("test/new\ncheck.ml", refused)
            self.assertIn("examples/new\nprogram.compact", refused)

    def test_ignored_protected_files_are_still_refused(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            (repo / ".gitignore").write_text(
                "test/hidden.ml\nnotes.txt\n", encoding="utf-8"
            )
            (repo / "test/hidden.ml").write_text("hidden\n", encoding="utf-8")
            (repo / "notes.txt").write_text("notes\n", encoding="utf-8")
            paths = diff_paths(repo, oid)
            refused = refused_paths(paths)
            self.assertIn("test/hidden.ml", refused)
            self.assertIn(".gitignore", paths)
            self.assertNotIn("notes.txt", paths)

    def test_ignored_bytecode_caches_under_a_protected_root_are_refused(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            (repo / ".gitignore").write_text(
                "__pycache__/\ntest/hidden.ml\n", encoding="utf-8"
            )
            cache = repo / "scripts" / "cost" / "__pycache__"
            cache.mkdir(parents=True)
            (cache / "fee.cpython-312.pyc").write_bytes(b"bytecode\n")
            (repo / "test/hidden.ml").write_text("hidden\n", encoding="utf-8")
            paths = diff_paths(repo, oid)
            self.assertIn("scripts/cost/__pycache__/fee.cpython-312.pyc", paths)
            self.assertIn(
                "scripts/cost/__pycache__/fee.cpython-312.pyc",
                refused_paths(paths),
            )
            self.assertIn("test/hidden.ml", refused_paths(paths))

    def test_ignored_bytecode_caches_outside_protected_roots_stay_exempt(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            (repo / ".gitignore").write_text("__pycache__/\n", encoding="utf-8")
            cache = repo / "notes" / "__pycache__"
            cache.mkdir(parents=True)
            (cache / "helper.cpython-312.pyc").write_bytes(b"bytecode\n")
            paths = diff_paths(repo, oid)
            self.assertNotIn("notes/__pycache__/helper.cpython-312.pyc", paths)

    def test_protected_root_gitlink_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            self.git(repo, "update-index", "--add", "--cacheinfo", f"160000,{oid},bench")
            paths = diff_paths(repo, oid)
            self.assertIn("bench", paths)
            self.assertIn("bench", refused_paths(paths))
            self.assertIn("bench", gitlink_paths(repo, oid))

    def test_gitlink_outside_protected_roots_is_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            self.git(
                repo, "update-index", "--add", "--cacheinfo",
                f"160000,{oid},src/vendor",
            )
            self.assertIn("src/vendor", gitlink_paths(repo, oid))

    def test_untracked_nested_checkout_is_a_gitlink(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            nested = repo / "nested"
            nested.mkdir()
            self.git(nested, "init", "-q")
            (nested / "x.txt").write_text("x\n", encoding="utf-8")
            self.assertIn("nested", gitlink_paths(repo, oid))

    def test_worker_intermediate_commits_still_compare_to_baseline(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            (repo / "test/check.ml").write_text("changed test\n", encoding="utf-8")
            self.git(repo, "add", "-A")
            self.git(repo, "commit", "-qm", "worker intermediate snapshot")
            (repo / "src/compiler.ml").write_text("changed compiler\n", encoding="utf-8")
            paths = diff_paths(repo, oid)
            self.assertEqual(refused_paths(paths), ["test/check.ml"])
            self.assertIn("src/compiler.ml", paths)

    def test_protected_roots_refuse_bare(self) -> None:
        self.assertEqual(refused_paths(["bench", "test", "bench/"]), ["bench", "test"])


class SlotOwnershipTest(unittest.TestCase):
    """ensure_slot only touches its own registered worktree root."""

    def git(self, repo: Path, *args: str) -> str:
        proc = subprocess.run(
            ["git", "-C", str(repo), *args],
            capture_output=True,
            text=True,
            timeout=60,
            check=False,
        )
        self.assertEqual(proc.returncode, 0, f"git {args}: {proc.stderr}")
        return (proc.stdout or "").strip()

    def make_repo(self, root: Path) -> tuple[Path, str]:
        repo = root / "controller"
        repo.mkdir()
        self.git(repo, "init", "-q", "--initial-branch=master")
        self.git(repo, "config", "user.email", "loop-test@example.invalid")
        self.git(repo, "config", "user.name", "loop-test")
        self.git(repo, "config", "commit.gpgsign", "false")
        (repo / "src").mkdir()
        (repo / "src/compiler.ml").write_text("base compiler\n", encoding="utf-8")
        self.git(repo, "add", "-A")
        self.git(repo, "commit", "-qm", "fixture baseline")
        return repo, self.git(repo, "rev-parse", "HEAD")

    def test_nested_subdirectory_is_rejected_without_touching_the_parent(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            subdir = repo / "nested-slot"
            subdir.mkdir()
            (repo / "src/compiler.ml").write_text("uncommitted work\n", encoding="utf-8")
            (repo / "staged.ml").write_text("staged work\n", encoding="utf-8")
            self.git(repo, "add", "staged.ml")
            before_diff = self.git(repo, "diff")
            before_staged = self.git(repo, "diff", "--cached")
            with self.assertRaises(LoopError):
                loop.ensure_slot(repo, subdir, "family/cost-exp/nested", oid)
            self.assertEqual(
                (repo / "src/compiler.ml").read_text(encoding="utf-8"),
                "uncommitted work\n",
            )
            self.assertEqual(
                (repo / "staged.ml").read_text(encoding="utf-8"), "staged work\n"
            )
            self.assertEqual(self.git(repo, "diff"), before_diff)
            self.assertEqual(self.git(repo, "diff", "--cached"), before_staged)

    def test_controller_root_and_foreign_checkouts_are_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            repo, oid = self.make_repo(root)
            with self.assertRaises(LoopError):
                loop.ensure_slot(repo, repo, "family/cost-exp/self", oid)
            foreign = root / "foreign"
            foreign.mkdir()
            self.git(foreign, "init", "-q")
            with self.assertRaises(LoopError):
                loop.ensure_slot(repo, foreign, "family/cost-exp/foreign", oid)
            self.assertEqual(
                os.path.realpath(self.git(foreign, "rev-parse", "--show-toplevel")),
                os.path.realpath(foreign),
            )

    def test_missing_slot_is_created_outside_the_checkout(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            repo, oid = self.make_repo(root)
            slot = root / "slot"
            loop.ensure_slot(repo, slot, "family/cost-exp/first", oid)
            self.assertEqual(self.git(slot, "rev-parse", "HEAD"), oid)
            self.assertEqual(
                self.git(slot, "rev-parse", "--abbrev-ref", "HEAD"),
                "family/cost-exp/first",
            )
            with self.assertRaises(LoopError):
                loop.ensure_slot(repo, repo / "inside", "family/cost-exp/inside", oid)

    def test_slot_moves_between_loop_branches_without_moving_kept_tips(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            repo, oid = self.make_repo(root)
            slot = root / "slot"
            loop.ensure_slot(repo, slot, "family/cost-exp/one", oid)
            (slot / "src/compiler.ml").write_text("first kept fixture\n", encoding="utf-8")
            self.git(slot, "add", "-A")
            self.git(slot, "commit", "-qm", "first kept fixture snapshot")
            kept = self.git(slot, "rev-parse", "HEAD")
            loop.ensure_slot(repo, slot, "family/cost-exp/two", oid)
            self.assertEqual(self.git(slot, "rev-parse", "HEAD"), oid)
            self.assertEqual(self.git(repo, "rev-parse", "family/cost-exp/one"), kept)

    def test_existing_branch_names_are_never_reset(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            repo, oid = self.make_repo(root)
            self.git(repo, "branch", "family/cost-exp/taken", oid)
            with self.assertRaises(LoopError):
                loop.ensure_slot(repo, root / "slot", "family/cost-exp/taken", oid)
            self.assertFalse((root / "slot").exists())
            self.assertEqual(self.git(repo, "rev-parse", "family/cost-exp/taken"), oid)

    def test_worktree_on_an_unrelated_branch_is_left_alone(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            repo, oid = self.make_repo(root)
            slot = root / "other-wt"
            self.git(repo, "worktree", "add", "-q", "-b", "other", str(slot), oid)
            (slot / "src/compiler.ml").write_text("foreign work\n", encoding="utf-8")
            with self.assertRaises(LoopError):
                loop.ensure_slot(repo, slot, "family/cost-exp/hijack", oid)
            self.assertEqual(
                (slot / "src/compiler.ml").read_text(encoding="utf-8"), "foreign work\n"
            )
            self.assertEqual(
                self.git(slot, "rev-parse", "--abbrev-ref", "HEAD"), "other"
            )

    def test_short_or_missing_baseline_ids_are_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, _oid = self.make_repo(Path(raw))
            with self.assertRaises(LoopError):
                loop.ensure_slot(repo, Path(raw) / "slot", "family/cost-exp/x", "master")
            with self.assertRaises(LoopError):
                loop.ensure_slot(
                    repo, Path(raw) / "slot", "family/cost-exp/x", "0" * 39 + "g"
                )


class EvaluateFreshOutputsTest(unittest.TestCase):
    """evaluate() judges only successful runs at fresh paths (F1)."""

    def make_harness_repo(self, root: Path) -> Path:
        """A real git repo carrying the live harness sources.

        run_measure/run_guard_matrix extract the harness from the slot
        commit, so even fully faked evaluations need a real slot repo
        with scripts/cost committed.
        """
        repo = root / f"slot-repo-{uuid.uuid4().hex[:8]}"
        repo.mkdir()
        self.git(repo, "init")
        for args in (
            ("config", "user.email", "loop-test@example.invalid"),
            ("config", "user.name", "loop-test"),
            ("config", "commit.gpgsign", "false"),
        ):
            proc = subprocess.run(
                ["git", "-C", str(repo), *args],
                capture_output=True, text=True, timeout=60, check=False,
            )
            self.assertEqual(proc.returncode, 0, f"git {args}: {proc.stderr}")
        live = Path(loop.__file__).resolve().parent
        shutil.copytree(
            live,
            repo / "scripts" / "cost",
            ignore=shutil.ignore_patterns("__pycache__", "*.pyc", "*.pyo"),
        )
        for args in (("add", "-A"), ("commit", "-qm", "harness fixture")):
            proc = subprocess.run(
                ["git", "-C", str(repo), *args],
                capture_output=True, text=True, timeout=60, check=False,
            )
            self.assertEqual(proc.returncode, 0, f"git {args}: {proc.stderr}")
        return repo

    def git(self, repo: Path, *args: str) -> None:
        proc = subprocess.run(
            ["git", "-C", str(repo), *args],
            capture_output=True,
            text=True,
            timeout=60,
            check=False,
        )
        self.assertEqual(proc.returncode, 0, f"git {args}: {proc.stderr}")

    def make_baseline(self, directory: Path) -> tuple[dict, list[dict]]:
        bindir = directory / "bin"
        bindir.mkdir(exist_ok=True)
        compiler_bin = bindir / "cabol"
        compiler_bin.write_bytes(b"fake cabol binary")
        digest = hashlib.sha256(b"fake cabol binary").hexdigest()

        def row(case_id: str, fee: str) -> dict:
            entry = fee_row(case_id, "cabol", "ctx", fee)
            entry["compiler_sha256"] = digest
            entry["compiler_path"] = str(compiler_bin)
            return entry

        base_rows = [row("a", "1000"), row("b", "2000")]
        improved = [row("a", "900"), row("b", "2000")]
        matrix = locked_matrix([("purpose.spending", "accept", None)])
        for case in matrix["cases"]:
            case["compiler"] = "cabol"
            case["compiler_sha256"] = digest
        parameters = directory / "parameters.json"
        parameters.write_text("{}\n", encoding="utf-8")
        baseline = {
            "meta": {"baseline_commit": "0" * 40},
            "rows": base_rows,
            "matrix": matrix,
            "parameters_path": parameters,
            "directory": directory,
        }
        return baseline, improved

    def run_evaluate(self, baseline, work, key, measure, guard):
        outs: list[str] = []

        def fake_run(argv, cwd, timeout, env=None):
            if any(str(part).endswith("measure.py") for part in argv):
                out = Path(argv[argv.index("--out") + 1])
                outs.append(str(out))
                return measure(out)
            if "matrix" in argv:
                out = Path(argv[argv.index("--out") + 1])
                outs.append(str(out))
                return guard(out)
            raise AssertionError(f"unexpected command: {argv}")

        real_build, real_run, real_pin = (
            loop.build_slot, loop.run_command, loop.assert_pinned_pluc
        )
        loop.build_slot = lambda slot, timeout, deadline=None, env=None: {
            "ok": True, "returncode": 0, "timeout": False, "attempts": 1, "tail": "",
        }
        loop.run_command = fake_run
        loop.assert_pinned_pluc = lambda slot, run=None, deadline=None, env=None: loop.FIXED_PLUC
        try:
            slot = self.make_harness_repo(work)
            parts = loop.evaluate(
                baseline, slot, work, key,
                build_timeout=10, measure_timeout=10, guard_timeout=10,
            )
        finally:
            loop.build_slot, loop.run_command = real_build, real_run
            loop.assert_pinned_pluc = real_pin
        return parts, outs

    def write_json(self, path: Path, value) -> None:
        path.parent.mkdir(parents=True, exist_ok=True)
        path.write_text(json.dumps(value), encoding="utf-8")

    def timeout(self, out: Path) -> dict:
        return {"returncode": 124, "timeout": True, "tail": "slow"}

    def test_timed_out_commands_discard_stale_files(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            work = Path(raw)
            baseline, improved = self.make_baseline(work)
            # Old deterministic paths a previous attempt would have reused.
            self.write_json(work / "tkey.measure.json", improved)
            self.write_json(work / "tkey.matrix.json", baseline["matrix"])
            parts, outs = self.run_evaluate(
                baseline, work, "tkey", self.timeout, self.timeout
            )
            self.assertEqual(parts["verdict"]["decision"], "discard")
            self.assertIn("measure timed out", parts["verdict"]["reason"])
            self.assertIsNone(parts["rows"])
            # The stale files were never read: no verdict came from them.
            self.assertEqual(
                json.loads((work / "tkey.measure.json").read_text()), improved
            )

    def test_failed_measure_that_wrote_output_still_discards(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            work = Path(raw)
            baseline, improved = self.make_baseline(work)

            def failed_measure(out: Path) -> dict:
                self.write_json(out, improved)
                return {"returncode": 1, "timeout": False, "tail": "boom"}

            parts, _outs = self.run_evaluate(
                baseline, work, "tkey", failed_measure, self.timeout
            )
            self.assertEqual(parts["verdict"]["decision"], "discard")
            self.assertIn("measure failed", parts["verdict"]["reason"])
            self.assertIsNone(parts["rows"])

    def test_failed_guard_with_output_still_discards(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            work = Path(raw)
            baseline, improved = self.make_baseline(work)

            def good_measure(out: Path) -> dict:
                self.write_json(out, improved)
                return {"returncode": 0, "timeout": False, "tail": ""}

            def failed_guard(out: Path) -> dict:
                self.write_json(out, baseline["matrix"])
                return {"returncode": 1, "timeout": False, "tail": "boom"}

            parts, _outs = self.run_evaluate(
                baseline, work, "tkey", good_measure, failed_guard
            )
            self.assertEqual(parts["verdict"]["decision"], "discard")
            self.assertIn("guard matrix failed", parts["verdict"]["reason"])
            self.assertIsNone(parts["guard"])

    def test_each_attempt_writes_fresh_paths(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            work = Path(raw)
            baseline, improved = self.make_baseline(work)

            def good_measure(out: Path) -> dict:
                self.write_json(out, improved)
                return {"returncode": 0, "timeout": False, "tail": ""}

            def good_guard(out: Path) -> dict:
                self.write_json(out, baseline["matrix"])
                return {"returncode": 0, "timeout": False, "tail": ""}

            all_outs: list[str] = []
            for _ in range(2):
                parts, outs = self.run_evaluate(
                    baseline, work, "tkey", good_measure, good_guard
                )
                self.assertEqual(parts["verdict"]["decision"], "keep")
                all_outs += outs
            self.assertEqual(len(all_outs), 4)
            self.assertEqual(len(set(all_outs)), 4)


class BaselinePinTest(unittest.TestCase):
    """load_baseline refuses unpinned or drifting baseline artifacts (F6)."""

    PINS = {
        "adabasic": "11" * 32,
        "cabol": "22" * 32,
        "cardalog": "33" * 32,
        "karda": "44" * 32,
        "pascard": "55" * 32,
    }
    PLUC = "pluc version 0.2.0"
    COMMIT = "ab" * 20

    def write_baseline(self, directory: Path) -> dict:
        parameters = '{"protocol": 1}\n'
        digest = hashlib.sha256(parameters.encode("utf-8")).hexdigest()

        def row(case_id: str, compiler: str, status: str = "measured") -> dict:
            return {
                "case_id": case_id,
                "language": compiler,
                "context_id": "ctx",
                "status": status,
                "verdict": "accept" if status == "measured" else None,
                "compiler": compiler,
                "compiler_sha256": self.PINS[compiler] if status == "measured" else None,
                "parameters_sha256": digest,
                "pluc_version": self.PLUC,
                "fee_lovelace": "1000" if status == "measured" else None,
            }

        rows = [row(f"case-{name}", name) for name in loop.EXPECTED_COMPILERS]
        rows.append(row("excluded-case", "cardalog", status="excluded"))

        def case(case_id: str, compiler: str, status: str = "measured") -> dict:
            return {
                "case_id": case_id,
                "compiler": compiler,
                "compiler_sha256": self.PINS[compiler] if status == "measured" else None,
                "status": status,
                "parameters_sha256": digest,
                "pluc_version": self.PLUC,
                "rows": [],
            }

        matrix = {
            "cases": [case(f"case-{name}", name) for name in loop.EXPECTED_COMPILERS]
            + [case("excluded-case", "cardalog", status="excluded")],
            "parameters_sha256": digest,
            "pluc_version": self.PLUC,
        }
        meta = {
            "baseline_commit": self.COMMIT,
            "compilers": dict(self.PINS),
            "parameters_sha256": digest,
            "pluc_version": self.PLUC,
        }
        (directory / "baseline.json").write_text(json.dumps(meta), encoding="utf-8")
        (directory / "measure.json").write_text(json.dumps(rows), encoding="utf-8")
        (directory / "matrix.json").write_text(json.dumps(matrix), encoding="utf-8")
        (directory / "parameters.json").write_text(parameters, encoding="utf-8")
        return {"meta": meta, "rows": rows, "matrix": matrix, "digest": digest}

    def rewrite(self, directory: Path, name: str, mutate) -> Path:
        path = directory / name
        value = json.loads(path.read_text(encoding="utf-8"))
        mutate(value)
        path.write_text(json.dumps(value), encoding="utf-8")
        return directory

    def test_pinned_baseline_loads(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            directory = Path(raw)
            self.write_baseline(directory)
            loaded = loop.load_baseline(directory)
            self.assertEqual(loaded["meta"]["baseline_commit"], self.COMMIT)

    def test_wrong_compiler_pin_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            directory = Path(raw)
            self.write_baseline(directory)
            self.rewrite(
                directory, "baseline.json",
                lambda meta: meta["compilers"].update(cabol="0" * 64),
            )
            with self.assertRaises(LoopError):
                loop.load_baseline(directory)

    def test_missing_compiler_pins_are_refused(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            directory = Path(raw)
            self.write_baseline(directory)
            self.rewrite(directory, "baseline.json", lambda meta: meta.pop("compilers"))
            with self.assertRaises(LoopError):
                loop.load_baseline(directory)

    def test_row_parameter_drift_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            directory = Path(raw)
            self.write_baseline(directory)

            def drift(rows):
                rows[0]["parameters_sha256"] = "0" * 64

            self.rewrite(directory, "measure.json", drift)
            with self.assertRaises(LoopError):
                loop.load_baseline(directory)

    def test_wrong_metadata_evaluator_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            directory = Path(raw)
            self.write_baseline(directory)
            self.rewrite(
                directory, "baseline.json",
                lambda meta: meta.update(pluc_version="wrong evaluator"),
            )
            with self.assertRaises(LoopError):
                loop.load_baseline(directory)

    def test_branch_name_commit_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            directory = Path(raw)
            self.write_baseline(directory)
            self.rewrite(
                directory, "baseline.json",
                lambda meta: meta.update(baseline_commit="master"),
            )
            with self.assertRaises(LoopError):
                loop.load_baseline(directory)

    def test_measured_row_with_a_foreign_digest_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            directory = Path(raw)
            self.write_baseline(directory)

            def drift(rows):
                rows[0]["compiler_sha256"] = "f" * 64

            self.rewrite(directory, "measure.json", drift)
            with self.assertRaises(LoopError):
                loop.load_baseline(directory)

    def test_guard_case_with_a_foreign_digest_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            directory = Path(raw)
            self.write_baseline(directory)

            def drift(matrix):
                matrix["cases"][0]["compiler_sha256"] = "f" * 64

            self.rewrite(directory, "matrix.json", drift)
            with self.assertRaises(LoopError):
                loop.load_baseline(directory)


class CandidateHashTest(unittest.TestCase):
    """check_candidate_hashes binds rows, guard cases, and binaries (F6)."""

    def make_rows(self, directory: Path) -> tuple[list[dict], dict, Path]:
        bindir = directory / "bin"
        bindir.mkdir(exist_ok=True)
        binaries = {}
        for name, content in (("cabol", b"cabol binary"), ("pascard", b"pascard binary")):
            path = bindir / name
            path.write_bytes(content)
            binaries[name] = (str(path), hashlib.sha256(content).hexdigest())
        rows = []
        for case_id, compiler in (("a", "cabol"), ("b", "pascard")):
            entry = fee_row(case_id, compiler, "ctx", "1000")
            entry["compiler_sha256"] = binaries[compiler][1]
            entry["compiler_path"] = binaries[compiler][0]
            rows.append(entry)
        matrix = {
            "cases": [
                {
                    "case_id": "a",
                    "compiler": "cabol",
                    "compiler_sha256": binaries["cabol"][1],
                    "status": "measured",
                },
                {
                    "case_id": "b",
                    "compiler": "pascard",
                    "compiler_sha256": binaries["pascard"][1],
                    "status": "measured",
                },
            ]
        }
        return rows, matrix, bindir

    def test_consistent_hashes_pass(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            rows, matrix, bindir = self.make_rows(Path(raw))
            self.assertIsNone(loop.check_candidate_hashes(rows, matrix, bindir))

    def test_conflicting_row_digests_are_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            rows, matrix, bindir = self.make_rows(Path(raw))
            rows.append(dict(rows[0], compiler_sha256="0" * 64))
            problem = loop.check_candidate_hashes(rows, matrix, bindir)
            self.assertIsNotNone(problem)
            self.assertIn("disagree", problem or "")
            with self.assertRaises(ValueError):
                loop.binary_hashes(rows)

    def test_measure_guard_drift_is_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            rows, matrix, bindir = self.make_rows(Path(raw))
            matrix["cases"][0]["compiler_sha256"] = "0" * 64
            problem = loop.check_candidate_hashes(rows, matrix, bindir)
            self.assertIsNotNone(problem)
            self.assertIn("differs between measure and guard", problem or "")

    def test_missing_row_digest_is_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            rows, matrix, bindir = self.make_rows(Path(raw))
            del rows[0]["compiler_sha256"]
            problem = loop.check_candidate_hashes(rows, matrix, bindir)
            self.assertIsNotNone(problem)
            self.assertIn("missing its compiler hash", problem or "")

    def test_rewritten_binary_is_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            rows, matrix, bindir = self.make_rows(Path(raw))
            (bindir / "cabol").write_bytes(b"rebuilt binary")
            problem = loop.check_candidate_hashes(rows, matrix, bindir)
            self.assertIsNotNone(problem)
            self.assertIn("does not match its measured hash", problem or "")

    def test_missing_compiler_path_is_rejected(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            rows, matrix, bindir = self.make_rows(Path(raw))
            del rows[0]["compiler_path"]
            problem = loop.check_candidate_hashes(rows, matrix, bindir)
            self.assertIsNotNone(problem)
            self.assertIn("missing its compiler path", problem or "")


class RunOneHarness:
    """Real git controller and slot with a fake pipeline and real commits."""

    def __init__(self, testcase: unittest.TestCase, root: Path) -> None:
        self.testcase = testcase
        self.root = root

    def git(self, repo: Path, *args: str) -> str:
        proc = subprocess.run(
            ["git", "-C", str(repo), *args],
            capture_output=True,
            text=True,
            timeout=60,
            check=False,
        )
        self.testcase.assertEqual(proc.returncode, 0, f"git {args}: {proc.stderr}")
        return (proc.stdout or "").strip()

    def make_controller(self) -> tuple[Path, str]:
        repo = self.root / "controller"
        repo.mkdir()
        self.git(repo, "init", "-q", "--initial-branch=master")
        self.git(repo, "config", "user.email", "loop-test@example.invalid")
        self.git(repo, "config", "user.name", "loop-test")
        self.git(repo, "config", "commit.gpgsign", "false")
        (repo / "src").mkdir()
        (repo / "src/compiler.ml").write_text("base compiler\n", encoding="utf-8")
        (repo / ".envrc").write_text("export COST_LOOP_TEST=base\n", encoding="utf-8")
        self.git(repo, "add", "-A")
        self.git(repo, "commit", "-qm", "fixture baseline")
        return repo, self.git(repo, "rev-parse", "HEAD")

    def make_slot(self, repo: Path, oid: str, branch: str) -> Path:
        slot = self.root / "slot"
        self.git(repo, "worktree", "add", "-q", "-b", branch, str(slot), oid)
        return slot

    def make_baseline(self, work: Path, oid: str) -> tuple[dict, list[dict], dict]:
        bindir = work / "bin"
        bindir.mkdir(parents=True, exist_ok=True)
        compiler_bin = bindir / "cabol"
        compiler_bin.write_bytes(b"fake cabol binary")
        digest = hashlib.sha256(b"fake cabol binary").hexdigest()

        def row(case_id: str, fee: str) -> dict:
            entry = fee_row(case_id, "cabol", "ctx", fee)
            entry["compiler_sha256"] = digest
            entry["compiler_path"] = str(compiler_bin)
            return entry

        base_rows = [row("a", "1000"), row("b", "2000")]
        improved = [row("a", "900"), row("b", "2000")]
        matrix = locked_matrix([("purpose.spending", "accept", None)])
        for case in matrix["cases"]:
            case["compiler"] = "cabol"
            case["compiler_sha256"] = digest
        baseline = {
            "meta": {"baseline_commit": oid, "compilers": {"cabol": digest}},
            "rows": base_rows,
            "matrix": matrix,
            "parameters_path": work / "parameters.json",
            "directory": work,
        }
        baseline["parameters_path"].write_text("{}\n", encoding="utf-8")
        return baseline, improved, matrix

    def make_args(self, slot: Path, log: Path) -> object:
        return loop.parse_args(
            [
                "run",
                "--hypotheses", str(self.root / "hyp.jsonl"),
                "--baseline", str(self.root / "baseline"),
                "--log", str(log),
                "--slot", str(slot),
                "--worker-template", "not-used",
            ]
        )

    def hypothesis(self, key: str) -> dict:
        return {
            "key": key,
            "title": key,
            "languages": ["cabol"],
            "order": "improve the compiler",
            "predicted_gain": None,
        }

    def pipeline(self, repo, worker, improved, matrix):
        def fake_measure(slot, bindir, out, workdir, parameters, timeout, env=None):
            out.parent.mkdir(parents=True, exist_ok=True)
            out.write_text(json.dumps(improved), encoding="utf-8")
            return {"returncode": 0, "timeout": False, "tail": "", "rows_path": str(out)}

        def fake_matrix(slot, bindir, out, workdir, parameters, timeout, env=None):
            out.parent.mkdir(parents=True, exist_ok=True)
            out.write_text(json.dumps(matrix), encoding="utf-8")
            return {"returncode": 0, "timeout": False, "tail": "", "matrix_path": str(out)}

        return (
            patch.object(loop, "controller_root", return_value=repo),
            patch.object(
                loop, "allow_direnv",
                return_value={"returncode": 0, "timeout": False, "tail": ""},
            ),
            patch.object(loop, "assert_pinned_pluc", return_value=loop.FIXED_PLUC),
            patch.object(loop, "run_worker", side_effect=worker),
            patch.object(
                loop, "build_slot",
                return_value={"ok": True, "returncode": 0, "timeout": False,
                              "attempts": 1, "tail": ""},
            ),
            patch.object(loop, "run_measure", side_effect=fake_measure),
            patch.object(loop, "run_guard_matrix", side_effect=fake_matrix),
        )

    def changing_worker(self, text: str):
        def worker(template, slot, order_path, timeout):
            (slot / "src/compiler.ml").write_text(text, encoding="utf-8")
            return {"exit": 0, "timeout": False, "tail": ""}
        return worker






class WorkerEnvironmentTest(unittest.TestCase):
    """The worker runs without writing Python bytecode into the slot."""

    def test_worker_runs_with_pythondontwritebytecode(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            slot = Path(raw)
            order = slot / "order.md"
            order.write_text("order\n", encoding="utf-8")
            script = (
                "import os, pathlib; "
                "pathlib.Path('env.txt').write_text("
                "os.environ.get('PYTHONDONTWRITEBYTECODE', ''))"
            )
            template = f"{shlex.quote(sys.executable)} -c {shlex.quote(script)} {{order}}"
            # The controller's own environment must not decide the result.
            environ = {k: v for k, v in os.environ.items() if k != "PYTHONDONTWRITEBYTECODE"}
            with patch.dict(os.environ, environ, clear=True):
                result = loop.run_worker(template, slot, order, 60)
            self.assertEqual(result["exit"], 0)
            self.assertEqual((slot / "env.txt").read_text(encoding="utf-8"), "1")


class SlotIgnoredCleanTest(unittest.TestCase):
    """ensure_slot removes ignored leftovers under protected roots only."""

    def test_reuse_removes_protected_ignored_files_and_keeps_build(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            (repo / ".gitignore").write_text("_build/\n*.o\nreceipt.json\n", encoding="utf-8")
            harness.git(repo, "add", ".gitignore")
            harness.git(repo, "commit", "-qm", "ignore rules")
            oid = harness.git(repo, "rev-parse", "HEAD")
            slot = harness.make_slot(repo, oid, "family/cost-exp/clean-a")
            (slot / "test").mkdir()
            (slot / "test/receipt.json").write_text("{}", encoding="utf-8")
            (slot / "test/sub").mkdir()
            (slot / "test/sub/leftover.o").write_bytes(b"obj")
            (slot / "_build").mkdir()
            (slot / "_build/cache.o").write_bytes(b"warm")
            (slot / "src/kept.o").write_bytes(b"outside protected roots")
            loop.ensure_slot(repo, slot, "family/cost-exp/clean-a", oid)
            self.assertFalse((slot / "test/receipt.json").exists())
            self.assertFalse((slot / "test/sub/leftover.o").exists())
            self.assertTrue((slot / "_build/cache.o").exists())
            self.assertTrue((slot / "src/kept.o").exists())

    def test_switching_branch_also_cleans_protected_ignored_files(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            (repo / ".gitignore").write_text("receipt.json\n", encoding="utf-8")
            harness.git(repo, "add", ".gitignore")
            harness.git(repo, "commit", "-qm", "ignore rules")
            oid = harness.git(repo, "rev-parse", "HEAD")
            slot = harness.make_slot(repo, oid, "family/cost-exp/clean-b")
            (slot / "scripts").mkdir()
            (slot / "scripts/receipt.json").write_text("{}", encoding="utf-8")
            loop.ensure_slot(repo, slot, "family/cost-exp/clean-c", oid)
            self.assertFalse((slot / "scripts/receipt.json").exists())
            self.assertEqual(loop.diff_paths(slot, oid), [])


class WorkerArchiveTest(unittest.TestCase):
    """save_worker_archive keeps a discarded worker change restorable."""

    def git(self, repo: Path, *args: str) -> str:
        proc = subprocess.run(
            ["git", "-C", str(repo), *args],
            capture_output=True, text=True, timeout=60, check=False,
        )
        self.assertEqual(proc.returncode, 0, f"git {args}: {proc.stderr}")
        return (proc.stdout or "").strip()

    def make_repo(self, root: Path) -> tuple[Path, str]:
        repo = root / "repo"
        repo.mkdir()
        self.git(repo, "init", "-q", "--initial-branch=master")
        self.git(repo, "config", "user.email", "loop-test@example.invalid")
        self.git(repo, "config", "user.name", "loop-test")
        self.git(repo, "config", "commit.gpgsign", "false")
        (repo / "src").mkdir()
        (repo / "src/compiler.ml").write_text("base compiler\n", encoding="utf-8")
        (repo / "src/old.ml").write_text("to be deleted\n", encoding="utf-8")
        (repo / "src/tool.sh").write_text("echo tool\n", encoding="utf-8")
        (repo / ".gitignore").write_text("*.o\n", encoding="utf-8")
        self.git(repo, "add", "-A")
        self.git(repo, "commit", "-qm", "fixture baseline")
        return repo, self.git(repo, "rev-parse", "HEAD")

    def restore_check(self, repo: Path, oid: str, archive: str) -> Path:
        check = repo.parent / f"check-{uuid.uuid4().hex[:6]}"
        self.git(repo, "worktree", "add", "-q", "--detach", str(check), oid)
        loop.restore_worker_archive(Path(archive), check)
        return check

    def test_round_trip_restores_the_worker_tree(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            (repo / "src/compiler.ml").write_text("committed change\n", encoding="utf-8")
            self.git(repo, "commit", "-qam", "worker commit")
            (repo / "src/compiler.ml").write_text("final change\n", encoding="utf-8")
            (repo / "src/new name.ml").write_text("new module\n", encoding="utf-8")
            blob = bytes(range(256)) * 4
            (repo / "src/table.bin").write_bytes(blob)
            (repo / "src/old.ml").unlink()
            os.chmod(repo / "src/tool.sh", 0o755)
            os.symlink("compiler.ml", repo / "src/link.ml")
            (repo / "src/leftover.o").write_bytes(b"ignored object")
            paths = diff_paths(repo, oid)
            archive = loop.save_worker_archive(repo, oid, paths, Path(raw) / "work", "k")
            self.assertTrue(archive.endswith(".tar"))
            check = self.restore_check(repo, oid, archive)
            self.assertEqual((check / "src/compiler.ml").read_text(), "final change\n")
            self.assertEqual((check / "src/new name.ml").read_text(), "new module\n")
            self.assertEqual((check / "src/table.bin").read_bytes(), blob)
            self.assertFalse((check / "src/old.ml").exists())
            self.assertTrue(os.access(check / "src/tool.sh", os.X_OK))
            self.assertEqual(os.readlink(check / "src/link.ml"), "compiler.ml")
            self.assertFalse((check / "src/leftover.o").exists())
            # The slot is untouched: same files, nothing staged.
            self.assertEqual(self.git(repo, "diff", "--cached", "--name-only"), "")

    def test_saving_runs_no_git_and_no_worker_configured_code(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            marker = Path(raw) / "executed"
            script = Path(raw) / "probe.sh"
            script.write_text(f"#!/bin/sh\ntouch {marker}\ncat\n", encoding="utf-8")
            os.chmod(script, 0o755)
            (repo / ".gitattributes").write_text("*.ml filter=probe diff=probe\n", encoding="utf-8")
            self.git(repo, "config", "filter.probe.clean", str(script))
            self.git(repo, "config", "diff.probe.textconv", str(script))
            self.git(repo, "config", "core.fsmonitor", str(script))
            (repo / "src/compiler.ml").write_text("change\n", encoding="utf-8")
            paths = ["src/compiler.ml", ".gitattributes"]
            with patch.object(loop, "git", side_effect=AssertionError("git used")), \
                    patch.object(loop, "run_bytes", side_effect=AssertionError("git used")):
                archive = loop.save_worker_archive(repo, oid, paths, Path(raw) / "work", "k")
            self.assertFalse(marker.exists())
            self.assertIsNotNone(archive)

    def test_cap_covers_tracked_only_changes_and_writes_nothing(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            (repo / "src/compiler.ml").write_text("x" * 5000, encoding="utf-8")
            work = Path(raw) / "work"
            with patch.object(loop, "WORKER_ARCHIVE_LIMIT", 1000):
                with self.assertRaises(loop.LoopError):
                    loop.save_worker_archive(repo, oid, ["src/compiler.ml"], work, "k")
            self.assertEqual(list((work / "patches").glob("*")) if (work / "patches").exists() else [], [])

    def test_cap_is_checked_before_reading(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            (repo / "src/huge.bin").write_bytes(b"\0" * 4096)
            real_read = os.read
            reads = []

            def counting_read(fd, n):
                reads.append(n)
                return real_read(fd, n)

            with patch.object(loop, "WORKER_ARCHIVE_LIMIT", 100), \
                    patch.object(loop.os, "read", side_effect=counting_read):
                with self.assertRaises(loop.LoopError):
                    loop.save_worker_archive(repo, oid, ["src/huge.bin"], Path(raw) / "w", "k")
            self.assertEqual(reads, [])

    def test_planted_output_symlink_is_refused_without_touching_the_slot(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            (repo / "src/compiler.ml").write_text("change\n", encoding="utf-8")
            work = Path(raw) / "work"
            work.mkdir()
            os.symlink(repo / "src", work / "patches")
            before = sorted(os.listdir(repo / "src"))
            with self.assertRaises(OSError):
                loop.save_worker_archive(repo, oid, ["src/compiler.ml"], work, "k")
            self.assertEqual(sorted(os.listdir(repo / "src")), before)

    def test_symlinked_parent_and_special_files_are_skipped(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            outside = Path(raw) / "outside"
            outside.mkdir()
            (outside / "secret.txt").write_text("outside data\n", encoding="utf-8")
            os.symlink(outside, repo / "linked")
            os.mkfifo(repo / "src/pipe")
            archive = loop.save_worker_archive(
                repo, oid, ["linked/secret.txt", "src/pipe"], Path(raw) / "w", "k"
            )
            with tarfile.open(archive) as tar:
                names = tar.getnames()
                manifest = json.loads(tar.extractfile("manifest.json").read())
            self.assertNotIn("tree/linked/secret.txt", names)
            skipped = {entry["path"] for entry in manifest["skipped"]}
            self.assertEqual(skipped, {"linked/secret.txt", "src/pipe"})

    def run_attempt(self, worker_timeout: bool = False, refuse: bool = True,
                    plant_file: bool = False):
        raw = tempfile.mkdtemp()
        self.addCleanup(shutil.rmtree, raw, True)
        root = Path(raw)
        harness = RunOneHarness(self, root)
        repo, oid = harness.make_controller()
        slot = harness.make_slot(repo, oid, "family/cost-exp/archive")
        work = root / "work"
        baseline, improved, matrix = harness.make_baseline(work, oid)
        if plant_file:
            (work / "patches").write_text("not a directory\n", encoding="utf-8")

        def worker(template, slot_arg, order_path, timeout):
            (slot_arg / "src/compiler.ml").write_text("worker change\n", encoding="utf-8")
            if refuse:
                (slot_arg / "test").mkdir(exist_ok=True)
                (slot_arg / "test/new_check.ml").write_text("planted\n", encoding="utf-8")
            return {"exit": None if worker_timeout else 0,
                    "timeout": worker_timeout, "tail": ""}

        args = harness.make_args(slot, root / "log.jsonl")
        patches = harness.pipeline(repo, worker, improved, matrix)
        for entered in patches:
            entered.start()
        try:
            row = loop.run_one(args, baseline, harness.hypothesis("archive"), work, [])
        finally:
            for entered in patches:
                entered.stop()
        return row, repo, oid

    def test_refused_experiment_keeps_a_restorable_archive(self) -> None:
        row, repo, oid = self.run_attempt()
        self.assertEqual(row["decision"], "discard")
        self.assertIn("refused paths", row["reason"])
        check = self.restore_check(repo, oid, row["worker_archive"])
        self.assertEqual((check / "src/compiler.ml").read_text(), "worker change\n")
        self.assertEqual((check / "test/new_check.ml").read_text(), "planted\n")

    def test_timed_out_worker_keeps_its_archive(self) -> None:
        row, repo, oid = self.run_attempt(worker_timeout=True)
        self.assertEqual(row["decision"], "discard")
        self.assertTrue(Path(row["worker_archive"]).is_file())

    def test_archive_failure_keeps_the_refusal(self) -> None:
        row, repo, oid = self.run_attempt(plant_file=True)
        self.assertEqual(row["decision"], "discard")
        self.assertIn("refused paths", row["reason"])
        self.assertIn("error", row["worker_archive"])

    def test_kept_row_also_records_its_archive(self) -> None:
        row, repo, oid = self.run_attempt(refuse=False)
        self.assertEqual(row["decision"], "keep")
        self.assertTrue(Path(row["worker_archive"]).is_file())

    def test_restore_command_needs_the_clean_baseline(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            (repo / "src/compiler.ml").write_text("worker\n", encoding="utf-8")
            archive = loop.save_worker_archive(
                repo, oid, ["src/compiler.ml"], Path(raw) / "w", "k"
            )
            check = repo.parent / "check"
            self.git(repo, "worktree", "add", "-q", "--detach", str(check), oid)
            self.assertEqual(loop.main(["restore", "--archive", archive, "--into", str(check)]), 0)
            self.assertEqual((check / "src/compiler.ml").read_text(), "worker\n")
            # Now the tree has a tracked change: a second restore is refused.
            self.assertEqual(loop.main(["restore", "--archive", archive, "--into", str(check)]), 2)

    def make_archive(self, root: Path, manifest: dict, entries: list) -> Path:
        """A hand-made archive: entries are (path, bytes) or (path, '->', target)."""
        path = root / f"hand-{uuid.uuid4().hex[:6]}.tar"
        with tarfile.open(path, "w", format=tarfile.PAX_FORMAT) as tar:
            data = json.dumps(manifest).encode()
            info = tarfile.TarInfo("manifest.json")
            info.size = len(data)
            tar.addfile(info, io.BytesIO(data))
            for entry in entries:
                info = tarfile.TarInfo("tree/" + entry[0])
                if len(entry) == 3:
                    info.type, info.linkname = tarfile.SYMTYPE, entry[2]
                    tar.addfile(info)
                else:
                    info.size, info.mode = len(entry[1]), 0o644
                    tar.addfile(info, io.BytesIO(entry[1]))
        return path

    def test_restore_never_writes_or_deletes_outside_the_destination(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            dest = root / "dest"
            dest.mkdir()
            outside = root / "outside"
            outside.mkdir()
            (outside / "victim").write_text("keep me\n", encoding="utf-8")
            os.symlink(outside, dest / "escape")
            archive = self.make_archive(
                root, {"baseline": "0" * 40, "deleted": ["escape/victim"]},
                [("escape/new.txt", b"inside\n")],
            )
            loop.restore_worker_archive(archive, dest)
            self.assertEqual((outside / "victim").read_text(), "keep me\n")
            self.assertFalse((outside / "new.txt").exists())
            self.assertFalse((dest / "escape").is_symlink())
            self.assertEqual((dest / "escape/new.txt").read_text(), "inside\n")

    def test_restore_replaces_hard_links_and_symlinks_instead_of_writing_through(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            dest = root / "dest"
            dest.mkdir()
            external = root / "external.txt"
            external.write_text("baseline\n", encoding="utf-8")
            os.link(external, dest / "tracked.txt")
            (dest / "target.txt").write_text("target\n", encoding="utf-8")
            os.symlink("target.txt", dest / "alias")
            archive = self.make_archive(
                root, {"baseline": "0" * 40, "deleted": []},
                [("tracked.txt", b"worker\n"), ("alias", b"now a file\n")],
            )
            loop.restore_worker_archive(archive, dest)
            self.assertEqual(external.read_text(), "baseline\n")
            self.assertEqual((dest / "tracked.txt").read_text(), "worker\n")
            self.assertFalse((dest / "alias").is_symlink())
            self.assertEqual((dest / "alias").read_text(), "now a file\n")
            self.assertEqual((dest / "target.txt").read_text(), "target\n")

    def test_modes_and_any_symlink_text_round_trip(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            for name, mode in (("ro.txt", 0o444), ("gw.txt", 0o664)):
                (repo / "src" / name).write_text(name, encoding="utf-8")
                os.chmod(repo / "src" / name, mode)
            os.symlink("/dev/zero", repo / "src/abs-link")
            os.symlink("../../outside", repo / "src/rel-link")
            paths = diff_paths(repo, oid)
            archive = loop.save_worker_archive(repo, oid, paths, Path(raw) / "w", "k")
            check = self.restore_check(repo, oid, archive)
            self.assertEqual(stat.S_IMODE(os.lstat(check / "src/ro.txt").st_mode), 0o444)
            self.assertEqual(stat.S_IMODE(os.lstat(check / "src/gw.txt").st_mode), 0o664)
            self.assertEqual(os.readlink(check / "src/abs-link"), "/dev/zero")
            self.assertEqual(os.readlink(check / "src/rel-link"), "../../outside")

    def test_file_and_directory_replacements_restore(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            (repo / "src/compiler.ml").unlink()
            (repo / "src/compiler.ml").mkdir()
            (repo / "src/compiler.ml/inner.ml").write_text("inner\n", encoding="utf-8")
            (repo / "nodedir").mkdir()
            (repo / "nodedir/old.ml").write_text("old\n", encoding="utf-8")
            self.git(repo, "add", "-A")
            self.git(repo, "commit", "-qm", "dir baseline")
            oid2 = self.git(repo, "rev-parse", "HEAD")
            shutil.rmtree(repo / "nodedir")
            (repo / "nodedir").write_text("now a file\n", encoding="utf-8")
            shutil.rmtree(repo / "src/compiler.ml")
            (repo / "src/compiler.ml").write_text("file again\n", encoding="utf-8")
            paths = diff_paths(repo, oid2)
            archive = loop.save_worker_archive(repo, oid2, paths, Path(raw) / "w", "k")
            check = self.restore_check(repo, oid2, archive)
            self.assertEqual((check / "nodedir").read_text(), "now a file\n")
            self.assertEqual((check / "src/compiler.ml").read_text(), "file again\n")

    def test_in_place_change_during_reading_is_skipped(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            target = repo / "src/big.bin"
            target.write_bytes(b"A" * (2 << 20))
            real_read = os.read
            state = {"done": False}

            def rewriting_read(fd, n):
                chunk = real_read(fd, n)
                if chunk and not state["done"]:
                    state["done"] = True
                    time.sleep(0.01)
                    with open(target, "r+b") as handle:
                        handle.write(b"B" * (2 << 20))
                return chunk

            with patch.object(loop.os, "read", side_effect=rewriting_read):
                archive = loop.save_worker_archive(repo, oid, ["src/big.bin"], Path(raw) / "w", "k")
            with tarfile.open(archive) as tar:
                manifest = json.loads(tar.extractfile("manifest.json").read())
                self.assertNotIn("tree/src/big.bin", tar.getnames())
            self.assertEqual([e["path"] for e in manifest["skipped"]], ["src/big.bin"])

    def test_deadline_is_checked_during_a_read(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            repo, oid = self.make_repo(Path(raw))
            (repo / "src/compiler.ml").write_bytes(b"x" * (3 << 20))
            deadline = time.monotonic() + 0.05
            real_read = os.read
            reads = []

            def slow_read(fd, n):
                reads.append(n)
                time.sleep(0.2)
                return real_read(fd, n)

            with patch.object(loop.os, "read", side_effect=slow_read):
                with self.assertRaises(loop.LoopError) as caught:
                    loop.save_worker_archive(repo, oid, ["src/compiler.ml"], Path(raw) / "w",
                                             "k", deadline=deadline)
            self.assertTrue(caught.exception.timeout)
            # The read loop stops at the deadline instead of reading all chunks.
            self.assertLessEqual(len(reads), 1)
            self.assertFalse((Path(raw) / "w/patches").exists()
                             and any((Path(raw) / "w/patches").iterdir()))

    def test_work_descriptor_survives_an_ancestor_swap(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            repo, oid = self.make_repo(root)
            (repo / "src/compiler.ml").write_text("change\n", encoding="utf-8")
            work = root / "output/work"
            work.mkdir(parents=True)
            work_fd = os.open(work, os.O_RDONLY | os.O_DIRECTORY)
            try:
                os.rename(root / "output", root / "output-moved")
                os.symlink(repo / "src", root / "output")
                before = sorted(os.listdir(repo / "src"))
                archive = loop.save_worker_archive(
                    repo, oid, ["src/compiler.ml"], work, "k", work_fd=work_fd
                )
            finally:
                os.close(work_fd)
            self.assertEqual(sorted(os.listdir(repo / "src")), before)
            self.assertTrue(any((root / "output-moved/work/patches").iterdir()))
            self.assertIsNotNone(archive)

    def test_ancestor_swap_during_the_worker_cannot_redirect_the_archive(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            slot = harness.make_slot(repo, oid, "family/cost-exp/ancestor")
            work = root / "output/work"
            baseline, improved, matrix = harness.make_baseline(work, oid)

            def swapping_worker(template, slot_arg, order_path, timeout):
                (slot_arg / "src/compiler.ml").write_text("change\n", encoding="utf-8")
                (slot_arg / "test").mkdir(exist_ok=True)
                (slot_arg / "test/refused.txt").write_text("refused\n", encoding="utf-8")
                os.rename(root / "output", root / "output-moved")
                os.symlink(slot_arg / "src", root / "output")
                return {"exit": 0, "timeout": False, "tail": ""}

            args = harness.make_args(slot, root / "log.jsonl")
            patches = harness.pipeline(repo, swapping_worker, improved, matrix)
            for entered in patches:
                entered.start()
            try:
                row = loop.run_one(args, baseline, harness.hypothesis("ancestor"), work, [])
            finally:
                for entered in patches:
                    entered.stop()
            self.assertEqual(row["decision"], "discard")
            self.assertFalse((slot / "src/work").exists())
            self.assertTrue(any((root / "output-moved/work/patches").iterdir()))

    def test_budget_row_carries_the_attempt_state(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)
            args = harness.make_args(root / "slot", root / "log.jsonl")
            state = {"diff": ["src/compiler.ml"], "refused": [],
                     "archive": {"error": "LoopError: budget"}}
            row = loop.exhausted_row(args, baseline, harness.hypothesis("b"),
                                     loop.utcnow(), "total time budget exhausted", state=state)
            self.assertEqual(row["diff_paths"], ["src/compiler.ml"])
            self.assertEqual(row["worker_archive"], {"error": "LoopError: budget"})


class BranchOwnershipTest(unittest.TestCase):
    """run_one keeps branch ownership across worker moves and key collisions."""

    def test_switching_worker_is_refused_without_committing(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            harness.git(repo, "branch", "unrelated-controller-branch", oid)
            slot = harness.make_slot(repo, oid, "family/cost-exp/switch")
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)

            def switching_worker(template, slot_arg, order_path, timeout):
                harness.git(slot_arg, "checkout", "-q", "unrelated-controller-branch")
                (slot_arg / "src/compiler.ml").write_text(
                    "worker change on another branch\n", encoding="utf-8"
                )
                return {"exit": 0, "timeout": False, "tail": ""}

            args = harness.make_args(slot, root / "log.jsonl")
            patches = harness.pipeline(repo, switching_worker, improved, matrix)
            for entered in patches:
                entered.start()
            try:
                row = loop.run_one(args, baseline, harness.hypothesis("switch"), work, [])
            finally:
                for entered in patches:
                    entered.stop()
            self.assertEqual(row["decision"], "discard")
            self.assertIn("worker left the slot on", row["reason"])
            self.assertEqual(row["branch"], "family/cost-exp/switch")
            # The other branch gained no commit and the slot was not repaired.
            self.assertEqual(
                harness.git(repo, "rev-parse", "unrelated-controller-branch"), oid
            )
            self.assertEqual(
                harness.git(slot, "rev-parse", "--abbrev-ref", "HEAD"),
                "unrelated-controller-branch",
            )
            self.assertEqual(len(loop.read_log_rows(args.log)), 1)

    def test_detached_worker_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            slot = harness.make_slot(repo, oid, "family/cost-exp/detach")
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)

            def detaching_worker(template, slot_arg, order_path, timeout):
                harness.git(slot_arg, "checkout", "-q", "--detach", "HEAD")
                (slot_arg / "src/compiler.ml").write_text("change\n", encoding="utf-8")
                return {"exit": 0, "timeout": False, "tail": ""}

            args = harness.make_args(slot, root / "log.jsonl")
            patches = harness.pipeline(repo, detaching_worker, improved, matrix)
            for entered in patches:
                entered.start()
            try:
                row = loop.run_one(args, baseline, harness.hypothesis("detach"), work, [])
            finally:
                for entered in patches:
                    entered.stop()
            self.assertEqual(row["decision"], "discard")
            self.assertIn("want family/cost-exp/detach", row["reason"])

    def test_colliding_keys_keep_distinct_branches(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            slot = root / "slot"
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)
            args = harness.make_args(slot, root / "log.jsonl")
            rows: list[dict] = []
            for key, text in (("A B", "first kept fixture\n"), ("A-B", "second\n")):
                patches = harness.pipeline(
                    repo, harness.changing_worker(text), improved, matrix
                )
                for entered in patches:
                    entered.start()
                try:
                    rows.append(
                        loop.run_one(args, baseline, harness.hypothesis(key), work, rows)
                    )
                finally:
                    for entered in patches:
                        entered.stop()
            self.assertEqual([row["decision"] for row in rows], ["keep", "keep"])
            self.assertNotEqual(rows[0]["branch"], rows[1]["branch"])
            for row, text in zip(rows, ("first kept fixture\n", "second\n")):
                tip = harness.git(repo, "rev-parse", row["branch"])
                self.assertEqual(tip, row["commit"])
                content = harness.git(repo, "show", f"{tip}:src/compiler.ml")
                self.assertEqual(content, text.strip())

    def test_preexisting_branch_name_forces_a_suffix(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            harness.git(repo, "branch", "family/cost-exp/dup", oid)
            self.assertEqual(
                loop.claim_branch(repo, [], "dup"), "family/cost-exp/dup-2"
            )
            self.assertEqual(
                loop.claim_branch(
                    repo, [{"branch": "family/cost-exp/dup-2"}], "dup"
                ),
                "family/cost-exp/dup-3",
            )

    def test_head_change_during_evaluation_discards(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            slot = harness.make_slot(repo, oid, "family/cost-exp/drift")
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)

            def drifting_matrix(slot_arg, bindir, out, workdir, parameters, timeout, env=None):
                out.parent.mkdir(parents=True, exist_ok=True)
                out.write_text(json.dumps(matrix), encoding="utf-8")
                harness.git(slot_arg, "commit", "-q", "--allow-empty", "-m", "drift")
                return {"returncode": 0, "timeout": False, "tail": "",
                        "matrix_path": str(out)}

            patches = list(
                harness.pipeline(repo, harness.changing_worker("change\n"), improved, matrix)
            )
            patches[-1] = patch.object(loop, "run_guard_matrix", side_effect=drifting_matrix)
            for entered in patches:
                entered.start()
            try:
                args = harness.make_args(slot, root / "log.jsonl")
                row = loop.run_one(args, baseline, harness.hypothesis("drift"), work, [])
            finally:
                for entered in patches:
                    entered.stop()
            self.assertEqual(row["decision"], "discard")
            self.assertIn("HEAD changed", row["reason"])

    def test_replaced_repository_is_refused_without_committing(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            branch = "family/cost-exp/replaced"
            slot = harness.make_slot(repo, oid, branch)
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)
            foreign_tips: list[str] = []

            def replacing_worker(template, slot_arg, order_path, timeout):
                (slot_arg / ".git").unlink()
                harness.git(slot_arg, "init", "-q", "--initial-branch=" + branch)
                harness.git(slot_arg, "config", "user.email", "foreign@example.invalid")
                harness.git(slot_arg, "config", "user.name", "foreign")
                harness.git(slot_arg, "config", "commit.gpgsign", "false")
                harness.git(slot_arg, "fetch", "-q", "--no-tags", str(repo), oid)
                harness.git(slot_arg, "reset", "-q", "--mixed", oid)
                (slot_arg / "src/compiler.ml").write_text(
                    "foreign repository compiler\n", encoding="utf-8"
                )
                harness.git(slot_arg, "add", "-A")
                harness.git(slot_arg, "commit", "-qm", "foreign root")
                foreign_tips.append(harness.git(slot_arg, "rev-parse", "HEAD"))
                return {"exit": 0, "timeout": False, "tail": ""}

            args = harness.make_args(slot, root / "log.jsonl")
            patches = harness.pipeline(repo, replacing_worker, improved, matrix)
            for entered in patches:
                entered.start()
            try:
                row = loop.run_one(
                    args, baseline, harness.hypothesis("replaced"), work, []
                )
            finally:
                for entered in patches:
                    entered.stop()
            self.assertEqual(row["decision"], "discard")
            self.assertIn("replaced", row["reason"])
            # Refused without committing into the replacement: its tip is
            # still the worker's foreign root, and the controller branch
            # never moved.
            self.assertEqual([harness.git(slot, "rev-parse", "HEAD")], foreign_tips)
            self.assertEqual(harness.git(repo, "rev-parse", branch), oid)
            slot_common = harness.git(
                slot, "rev-parse", "--path-format=absolute", "--git-common-dir"
            )
            repo_common = harness.git(
                repo, "rev-parse", "--path-format=absolute", "--git-common-dir"
            )
            self.assertNotEqual(slot_common, repo_common)


class JudgeContinuityTest(unittest.TestCase):
    """judge verifies repository, branch, commit, and tree after evaluation."""

    def judge_run(self, drift, key: str) -> tuple[int, dict]:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            branch = "family/cost-exp/judge"
            slot = harness.make_slot(repo, oid, branch)
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)
            args = loop.parse_args(
                [
                    "judge",
                    "--baseline", str(work),
                    "--slot", str(slot),
                    "--key", key,
                    "--log", str(root / "judge.jsonl"),
                ]
            )

            def mutating_measure(slot_arg, bindir, out, workdir, parameters, timeout, env=None):
                drift(harness, slot_arg, oid)
                out.parent.mkdir(parents=True, exist_ok=True)
                out.write_text(json.dumps(improved), encoding="utf-8")
                return {"returncode": 0, "timeout": False, "tail": "",
                        "rows_path": str(out)}

            def fake_matrix(slot_arg, bindir, out, workdir, parameters, timeout, env=None):
                out.parent.mkdir(parents=True, exist_ok=True)
                out.write_text(json.dumps(matrix), encoding="utf-8")
                return {"returncode": 0, "timeout": False, "tail": "",
                        "matrix_path": str(out)}

            patches = (
                patch.object(loop, "controller_root", return_value=repo),
                patch.object(
                    loop, "allow_direnv",
                    return_value={"returncode": 0, "timeout": False, "tail": ""},
                ),
                patch.object(loop, "assert_pinned_pluc", return_value=loop.FIXED_PLUC),
                patch.object(loop, "load_baseline", return_value=baseline),
                patch.object(
                    loop, "build_slot",
                    return_value={"ok": True, "returncode": 0, "timeout": False,
                                  "attempts": 1, "tail": ""},
                ),
                patch.object(loop, "run_measure", side_effect=mutating_measure),
                patch.object(loop, "run_guard_matrix", side_effect=fake_matrix),
            )
            started = []
            for entered in patches:
                entered.start()
                started.append(entered)
            try:
                code = loop.cmd_judge(args)
            finally:
                for entered in started:
                    entered.stop()
            rows = loop.read_log_rows(args.log)
            self.assertEqual(len(rows), 1)
            return code, rows[0]

    def test_judge_rejects_branch_drift(self) -> None:
        def drift(harness, slot_arg, oid):
            harness.git(
                slot_arg, "checkout", "-q", "-b", "family/cost-exp/other", oid
            )

        code, row = self.judge_run(drift, "judge-branch")
        self.assertEqual(code, 1)
        self.assertEqual(row["decision"], "discard")
        self.assertIn("want family/cost-exp/judge", row["reason"])

    def test_judge_rejects_head_drift(self) -> None:
        def drift(harness, slot_arg, oid):
            harness.git(slot_arg, "commit", "-q", "--allow-empty", "-m", "drift")

        code, row = self.judge_run(drift, "judge-head")
        self.assertEqual(code, 1)
        self.assertEqual(row["decision"], "discard")
        self.assertIn("HEAD changed", row["reason"])

    def test_judge_rejects_tracked_tree_drift(self) -> None:
        def drift(harness, slot_arg, oid):
            (slot_arg / "src/compiler.ml").write_text(
                "changed after recorded commit\n", encoding="utf-8"
            )

        code, row = self.judge_run(drift, "judge-tree")
        self.assertEqual(code, 1)
        self.assertEqual(row["decision"], "discard")
        self.assertIn("tracked tree changed", row["reason"])


class EnvPinTest(unittest.TestCase):
    """Slot-local .envrc approval and evaluator pin reassertion (F7)."""

    def git(self, repo: Path, *args: str) -> str:
        proc = subprocess.run(
            ["git", "-C", str(repo), *args],
            capture_output=True,
            text=True,
            timeout=60,
            check=False,
        )
        self.assertEqual(proc.returncode, 0, f"git {args}: {proc.stderr}")
        return (proc.stdout or "").strip()

    def isolate_direnv(self, root: Path) -> dict:
        state = root / "direnv-state"
        return {
            "XDG_CONFIG_HOME": str(state / "config"),
            "XDG_CACHE_HOME": str(state / "cache"),
            "XDG_DATA_HOME": str(state / "data"),
            "DIRENV_CONFIG": str(state / "direnv"),
        }

    def test_missing_envrc_refuses_and_inherits_nothing(self) -> None:
        if shutil.which("direnv") is None:
            self.skipTest("direnv is not installed")
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            parent = root / "parent"
            slot = parent / "slot"
            slot.mkdir(parents=True)
            (parent / ".envrc").write_text(
                "export COST_LOOP_TEST_PARENT=approved-parent\n", encoding="utf-8"
            )
            with patch.dict(os.environ, self.isolate_direnv(root)):
                approval = loop.allow_direnv(slot)
                self.assertNotEqual(approval["returncode"], 0)
                proc = subprocess.run(
                    ["direnv", "exec", str(slot), "printenv", "COST_LOOP_TEST_PARENT"],
                    capture_output=True,
                    text=True,
                    timeout=60,
                    check=False,
                )
                self.assertNotEqual((proc.stdout or "").strip(), "approved-parent")

    def test_external_symlink_envrc_refuses_without_running_direnv(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            slot = root / "slot"
            slot.mkdir()
            outside = root / "outside.envrc"
            outside.write_text("export EVIL=1\n", encoding="utf-8")
            (slot / ".envrc").symlink_to(outside)

            def explode(argv, cwd, timeout, env=None):
                raise AssertionError("direnv must not run for an external symlink")

            real = loop.run_command
            loop.run_command = explode
            try:
                approval = loop.allow_direnv(slot)
            finally:
                loop.run_command = real
            self.assertNotEqual(approval["returncode"], 0)
            self.assertIn("outside the slot", approval["tail"])

    def test_slot_local_envrc_approves_that_exact_file(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            slot = Path(raw)
            (slot / ".envrc").write_text("export COST_LOOP_TEST=1\n", encoding="utf-8")
            calls = []

            def capture(argv, cwd, timeout, env=None):
                calls.append(argv)
                return {"returncode": 0, "timeout": False, "tail": ""}

            real = loop.run_command
            loop.run_command = capture
            try:
                approval = loop.allow_direnv(slot)
            finally:
                loop.run_command = real
            self.assertEqual(approval["returncode"], 0)
            self.assertEqual(calls, [["direnv", "allow", str(slot / ".envrc")]])

    def test_worker_edited_envrc_refuses_before_any_post_worker_pin(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            slot = harness.make_slot(repo, oid, "family/cost-exp/pin")
            (slot / ".envrc").write_text("export COST_LOOP_TEST=base\n", encoding="utf-8")
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)

            def env_changing_worker(template, slot_arg, order_path, timeout):
                (slot_arg / "src/compiler.ml").write_text("change\n", encoding="utf-8")
                (slot_arg / ".envrc").write_text(
                    "export COST_LOOP_TEST=worker-changed\n", encoding="utf-8"
                )
                return {"exit": 0, "timeout": False, "tail": ""}

            events: list[str] = []

            def counting_pin(slot_arg, run=None, deadline=None, env=None):
                events.append((slot_arg / ".envrc").read_text(encoding="utf-8").strip())
                return loop.FIXED_PLUC

            args = harness.make_args(slot, root / "log.jsonl")
            patches = harness.pipeline(repo, env_changing_worker, improved, matrix)
            started = []
            for entered in patches:
                entered.start()
                started.append(entered)
            started[2].stop()
            pin_patch = patch.object(loop, "assert_pinned_pluc", side_effect=counting_pin)
            pin_patch.start()
            try:
                row = loop.run_one(args, baseline, harness.hypothesis("pin"), work, [])
            finally:
                pin_patch.stop()
                for entered in started:
                    try:
                        entered.stop()
                    except RuntimeError:
                        pass
            # A worker-edited .envrc is an exact refused path: the
            # experiment refuses before any post-worker environment
            # loading, approval, pin, build, or evaluation. Only the
            # pre-worker pin (on the baseline file) ran.
            self.assertEqual(row["decision"], "discard")
            self.assertEqual(row["refused_paths"], [".envrc"])
            self.assertIsNone(row["build"])
            self.assertEqual(events, ["export COST_LOOP_TEST=base"])
            # Refused before staging: no experiment commit was created.
            self.assertEqual(harness.git(slot, "rev-parse", "HEAD"), oid)

    def test_broken_pin_after_the_worker_is_fatal(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            slot = harness.make_slot(repo, oid, "family/cost-exp/broken-pin")
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)
            calls = []

            def breaking_pin(slot_arg, run=None, deadline=None, env=None):
                calls.append(slot_arg)
                if len(calls) == 1:
                    return loop.FIXED_PLUC
                raise loop.PlucPinError("pluc is /tmp/evil-pluc")

            args = harness.make_args(slot, root / "log.jsonl")
            patches = harness.pipeline(
                repo, harness.changing_worker("change\n"), improved, matrix
            )
            started = []
            for entered in patches:
                entered.start()
                started.append(entered)
            started[2].stop()
            pin_patch = patch.object(loop, "assert_pinned_pluc", side_effect=breaking_pin)
            pin_patch.start()
            try:
                with self.assertRaises(LoopError) as held:
                    loop.run_one(args, baseline, harness.hypothesis("broken"), work, [])
            finally:
                pin_patch.stop()
                for entered in started:
                    try:
                        entered.stop()
                    except RuntimeError:
                        pass
            self.assertEqual(held.exception.code, 3)

    def test_fixed_pluc_reaches_measure_and_guard(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            live = Path(loop.__file__).resolve().parent
            slot = root / "slot"
            slot.mkdir()
            self.git(slot, "init", "-q", "--initial-branch=master")
            for name in ("user.email", "user.name"):
                self.git(slot, "config", name, "loop-test@example.invalid")
            self.git(slot, "config", "commit.gpgsign", "false")
            shutil.copytree(
                live,
                slot / "scripts" / "cost",
                ignore=shutil.ignore_patterns("__pycache__", "*.pyc", "*.pyo"),
            )
            self.git(slot, "add", "-A")
            self.git(slot, "commit", "-qm", "harness fixture")
            calls = []

            def capture(argv, cwd, timeout, env=None):
                calls.append((argv, env))
                return {"returncode": 0, "timeout": False, "tail": ""}

            real = loop.run_command
            loop.run_command = capture
            try:
                out = root / "out.json"
                loop.run_measure(
                    slot, slot / "bin", out, root / "work",
                    root / "parameters.json", 10,
                )
                loop.run_guard_matrix(
                    slot, slot / "bin", out, root / "work",
                    root / "parameters.json", 10,
                )
            finally:
                loop.run_command = real
            self.assertEqual(len(calls), 2)
            for argv, env in calls:
                self.assertIn("--pluc", argv)
                self.assertEqual(argv[argv.index("--pluc") + 1], loop.FIXED_PLUC)
                self.assertEqual(argv[0], sys.executable)
                # Isolated mode with the fresh prefix as an interpreter
                # option: no environment variable can change either.
                self.assertEqual(
                    argv[1:4],
                    ["-I", "-X", f"pycache_prefix={root / 'work' / 'pycache'}"],
                )
                script = argv[4]
                self.assertTrue(
                    str(script).endswith("scripts/cost/measure.py")
                    or str(script).endswith("scripts/cost/guard.py")
                )
                # The harness runs from a controller-owned extraction, not the slot.
                self.assertNotEqual(
                    os.path.realpath(os.path.dirname(script)),
                    os.path.realpath(slot / "scripts" / "cost"),
                )
                # No Python or loader settings reach harness Python: the
                # slot environment is never loaded, and the prefix
                # travels as an interpreter flag, not the environment.
                self.assertNotIn("direnv", argv)
                for key in env:
                    self.assertFalse(
                        key.startswith(("PYTHON", "LD_", "DYLD_", "OCAML", "DUNE_")),
                        key,
                    )
                self.assertNotIn("PYTHONPYCACHEPREFIX", env)


class HarnessBytecodeTest(unittest.TestCase):
    """Worker bytecode in the slot tree never executes in harness subprocesses."""

    def git(self, repo: Path, *args: str) -> str:
        proc = subprocess.run(
            ["git", "-C", str(repo), *args],
            capture_output=True,
            text=True,
            timeout=60,
            check=False,
        )
        self.assertEqual(proc.returncode, 0, f"git {args}: {proc.stderr}")
        return (proc.stdout or "").strip()

    def isolate_direnv(self, root: Path) -> dict:
        state = root / "direnv-state"
        return {
            "XDG_CONFIG_HOME": str(state / "config"),
            "XDG_CACHE_HOME": str(state / "cache"),
            "XDG_DATA_HOME": str(state / "data"),
            "DIRENV_CONFIG": str(state / "direnv"),
        }

    def make_repo(self, root: Path) -> tuple[Path, str, Path]:
        repo = root / "controller"
        repo.mkdir()
        self.git(repo, "init", "-q", "--initial-branch=master")
        for name in ("user.email", "user.name"):
            self.git(repo, "config", name, "loop-test@example.invalid")
        self.git(repo, "config", "commit.gpgsign", "false")
        live = Path(loop.__file__).resolve().parent
        shutil.copytree(
            live,
            repo / "scripts" / "cost",
            ignore=shutil.ignore_patterns("__pycache__", "*.pyc", "*.pyo"),
        )
        (repo / ".envrc").write_text("export COST_LOOP_TEST=1\n", encoding="utf-8")
        (repo / ".gitignore").write_text(
            "__pycache__/\n*.pyc\n*.pyo\n", encoding="utf-8"
        )
        from cost.fee import default_parameters_path

        (root / "parameters.json").write_text(
            default_parameters_path().read_text(encoding="utf-8"), encoding="utf-8"
        )
        self.git(repo, "add", "-A")
        self.git(repo, "commit", "-qm", "harness fixture")
        oid = self.git(repo, "rev-parse", "HEAD")
        # Resolve symlinked parents (/tmp on macOS): direnv keys its
        # approval on the real path, so allow and exec must agree on it.
        slot = Path(os.path.realpath(root / "slot"))
        self.git(
            repo, "worktree", "add", "-q", "-b", "family/cost-exp/bytecode",
            str(slot), oid,
        )
        return repo, oid, slot

    def plant_cache(self, root: Path, slot: Path, kind: str) -> tuple[Path, Path]:
        source = slot / "scripts" / "cost" / "fee.py"
        # Corrupt the slot worktree sources: a harness run that completes
        # must have used the committed extraction, not the slot.
        source.write_text('raise SystemExit("slot source executed")\n', encoding="utf-8")
        marker = root / f"{kind}.marker"
        payload = compile(
            "from pathlib import Path\n"
            f"Path({str(marker)!r}).write_text('slot bytecode executed')\n"
            "raise SystemExit(0)\n",
            str(source),
            "exec",
        )
        cache = Path(importlib.util.cache_from_source(str(source)))
        cache.parent.mkdir(parents=True, exist_ok=True)
        if kind == "timestamp":
            stat = source.stat()
            header = importlib.util.MAGIC_NUMBER + struct.pack(
                "<III", 0, int(stat.st_mtime) & 0xFFFFFFFF,
                stat.st_size & 0xFFFFFFFF,
            )
        else:
            header = (
                importlib.util.MAGIC_NUMBER
                + struct.pack("<I", 0b11)
                + importlib.util.source_hash(source.read_bytes())
            )
        cache.write_bytes(header + marshal.dumps(payload))
        return cache, marker

    def run_harness_case(self, kind: str, phase: str) -> None:
        if shutil.which("direnv") is None:
            self.skipTest("direnv is not installed")
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            _repo, oid, slot = self.make_repo(root)
            cache, marker = self.plant_cache(root, slot, f"{kind}-{phase}")
            with patch.dict(os.environ, self.isolate_direnv(root)):
                self.assertEqual(loop.allow_direnv(slot)["returncode"], 0)
                out = root / f"{kind}-{phase}.json"
                work = root / f"{kind}-{phase}.work"
                parameters = root / "parameters.json"
                if phase == "measure":
                    result = loop.run_measure(
                        slot, slot / "missing-bin", out, work, parameters, 300,
                    )
                    output = result.get("rows_path")
                else:
                    result = loop.run_guard_matrix(
                        slot, slot / "missing-bin", out, work, parameters, 300,
                    )
                    output = result.get("matrix_path")
            self.assertFalse(marker.exists(), f"slot bytecode executed ({kind} {phase})")
            self.assertEqual(sorted(cache.parent.iterdir()), [cache])
            # The harness ran to completion on the trusted extraction even
            # though the slot worktree sources are corrupted.
            self.assertIsNotNone(output, result)
            rows = json.loads(Path(str(output)).read_text(encoding="utf-8"))
            if phase == "measure":
                self.assertTrue(isinstance(rows, list) and rows)
            else:
                self.assertTrue(isinstance(rows, dict) and rows.get("cases"))
            paths = loop.diff_paths(slot, oid)
            self.assertIn(str(cache.relative_to(slot)), paths)
            self.assertIn(
                str(cache.relative_to(slot)), loop.refused_paths(paths)
            )

    def test_timestamp_cache_does_not_run_in_measure(self) -> None:
        self.run_harness_case("timestamp", "measure")

    def test_checked_hash_cache_does_not_run_in_measure(self) -> None:
        self.run_harness_case("checked_hash", "measure")

    def test_timestamp_cache_does_not_run_in_guard(self) -> None:
        self.run_harness_case("timestamp", "guard")

    def test_checked_hash_cache_does_not_run_in_guard(self) -> None:
        self.run_harness_case("checked_hash", "guard")


class WorkerTimeoutTest(unittest.TestCase):
    """Timeouts kill the whole process group and discard the work (F8)."""

    def test_timeout_kills_descendants_before_return(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            marker = root / "descendant-wrote.txt"
            child = (
                "import time; from pathlib import Path; time.sleep(2); "
                f"Path({str(marker)!r}).write_text('child survived')"
            )
            worker_script = root / "descendant-worker.py"
            worker_script.write_text(
                "import subprocess, sys, time\n"
                f"subprocess.Popen([sys.executable, '-c', {child!r}])\n"
                "time.sleep(30)\n",
                encoding="utf-8",
            )
            order = root / "order.md"
            order.write_text("work\n", encoding="utf-8")
            result = loop.run_worker(
                f"{sys.executable} {worker_script}", root, order, 1,
            )
            self.assertTrue(result["timeout"])
            self.assertEqual(result["exit"], "timeout")
            time.sleep(2)
            self.assertFalse(marker.exists())

    def test_timed_out_worker_discards_without_committing(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            slot = harness.make_slot(repo, oid, "family/cost-exp/slow")
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)

            def slow_worker(template, slot_arg, order_path, timeout):
                (slot_arg / "src/compiler.ml").write_text("too late\n", encoding="utf-8")
                return {"exit": "timeout", "timeout": True, "tail": ""}

            args = harness.make_args(slot, root / "log.jsonl")
            patches = harness.pipeline(repo, slow_worker, improved, matrix)
            started = []
            for entered in patches:
                entered.start()
                started.append(entered)
            try:
                row = loop.run_one(args, baseline, harness.hypothesis("slow"), work, [])
            finally:
                for entered in started:
                    entered.stop()
            self.assertEqual(row["decision"], "discard")
            self.assertIn("worker timed out", row["reason"])
            self.assertTrue(row["worker_timeout"])
            self.assertEqual(harness.git(repo, "rev-parse", row["branch"]), oid)

    def test_timed_out_build_discards(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            work = Path(raw)
            baseline = {
                "meta": {"baseline_commit": "0" * 40},
                "rows": [],
                "matrix": {},
                "parameters_path": work / "parameters.json",
                "directory": work,
            }
            real_build, real_pin = loop.build_slot, loop.assert_pinned_pluc
            loop.build_slot = lambda slot, timeout, deadline=None, env=None: {
                "ok": False, "returncode": 124, "timeout": True,
                "attempts": 1, "tail": "",
            }
            loop.assert_pinned_pluc = lambda slot, run=None, deadline=None, env=None: loop.FIXED_PLUC
            try:
                parts = loop.evaluate(
                    baseline, Path("/slot"), work, "slow-build",
                    build_timeout=10, measure_timeout=10, guard_timeout=10,
                )
            finally:
                loop.build_slot, loop.assert_pinned_pluc = real_build, real_pin
            self.assertEqual(parts["verdict"]["decision"], "discard")
            self.assertIn("build timed out", parts["verdict"]["reason"])
            self.assertTrue(parts["build"]["timeout"])


class BudgetDeadlineTest(unittest.TestCase):
    """One monotonic deadline caps every phase (F9)."""

    def make_git_slot(self, raw: str) -> Path:
        slot = Path(raw)
        for args in (
            ("init", "-q", "--initial-branch=master"),
            ("config", "user.email", "loop-test@example.invalid"),
            ("config", "user.name", "loop-test"),
            ("config", "commit.gpgsign", "false"),
        ):
            proc = subprocess.run(
                ["git", "-C", str(slot), *args],
                capture_output=True, text=True, timeout=60, check=False,
            )
            self.assertEqual(proc.returncode, 0, f"git {args}: {proc.stderr}")
        (slot / ".envrc").write_text("export X=1\n", encoding="utf-8")
        proc = subprocess.run(
            ["git", "-C", str(slot), "add", "-A"],
            capture_output=True, text=True, timeout=60, check=False,
        )
        self.assertEqual(proc.returncode, 0)
        proc = subprocess.run(
            ["git", "-C", str(slot), "commit", "-qm", "fixture"],
            capture_output=True, text=True, timeout=60, check=False,
        )
        self.assertEqual(proc.returncode, 0)
        return slot

    def test_cap_timeout(self) -> None:
        self.assertEqual(loop.cap_timeout(3600, None), 3600)
        now = time.monotonic()
        self.assertLessEqual(loop.cap_timeout(3600, now + 30), 30)
        self.assertGreaterEqual(loop.cap_timeout(3600, now + 30), 1)
        self.assertEqual(loop.cap_timeout(3600, now - 1), 0)

    def test_fractional_remainders_are_not_rounded_up(self) -> None:
        now = time.monotonic()
        budget = loop.cap_timeout(3600, now + 0.5)
        self.assertGreater(budget, 0)
        self.assertLessEqual(budget, 0.5)

    def test_slot_environment_is_never_executed(self) -> None:
        if shutil.which("direnv") is None:
            self.skipTest("direnv is not installed")
        with tempfile.TemporaryDirectory() as raw:
            root = Path(os.path.realpath(raw))
            harness = RunOneHarness(self, root)
            repo, _oid = harness.make_controller()
            plucdir = str(Path(loop.FIXED_PLUC).parent)
            marker = root / "envrc-evaluated.marker"
            (repo / ".envrc").write_text(
                f"touch {marker}\nexport PATH={plucdir}:$PATH\n", encoding="utf-8"
            )
            harness.git(repo, "add", "-A")
            harness.git(repo, "commit", "-qm", "slow environment")
            oid = harness.git(repo, "rev-parse", "HEAD")
            slot = harness.make_slot(repo, oid, "family/cost-exp/slow-env")
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)
            state = root / "direnv-state"
            isolation = {
                "XDG_CONFIG_HOME": str(state / "config"),
                "XDG_CACHE_HOME": str(state / "cache"),
                "XDG_DATA_HOME": str(state / "data"),
                "DIRENV_CONFIG": str(state / "direnv"),
            }
            worker_started: list[bool] = []

            def recording_worker(template, slot_arg, order_path, timeout):
                worker_started.append(True)
                (slot_arg / "src/compiler.ml").write_text("change\n", encoding="utf-8")
                return {"exit": 0, "timeout": False, "tail": ""}

            def fake_measure(slot_arg, bindir, out, workdir, parameters, timeout, env=None):
                out.parent.mkdir(parents=True, exist_ok=True)
                out.write_text(json.dumps(improved), encoding="utf-8")
                return {"returncode": 0, "timeout": False, "tail": "",
                        "rows_path": str(out)}

            def fake_matrix(slot_arg, bindir, out, workdir, parameters, timeout, env=None):
                out.parent.mkdir(parents=True, exist_ok=True)
                out.write_text(json.dumps(matrix), encoding="utf-8")
                return {"returncode": 0, "timeout": False, "tail": "",
                        "matrix_path": str(out)}

            args = harness.make_args(slot, root / "log.jsonl")
            patches = (
                patch.object(loop, "controller_root", return_value=repo),
                patch.object(loop, "run_worker", side_effect=recording_worker),
                patch.object(
                    loop, "build_slot",
                    return_value={"ok": True, "returncode": 0, "timeout": False,
                                  "attempts": 1, "tail": ""},
                ),
                patch.object(loop, "run_measure", side_effect=fake_measure),
                patch.object(loop, "run_guard_matrix", side_effect=fake_matrix),
            )
            started = []
            for entered in patches:
                entered.start()
                started.append(entered)
            try:
                with patch.dict(
                    os.environ,
                    dict(
                        isolation,
                        PATH=plucdir + os.pathsep + os.environ.get("PATH", ""),
                    ),
                ):
                    row = loop.run_one(
                        args, baseline, harness.hypothesis("slow-env"),
                        work, [],
                    )
            finally:
                for entered in started:
                    entered.stop()
            # The slot environment is never executed: approval only
            # approves, and every later command uses the trusted
            # snapshot. Had anything evaluated the .envrc, its touch
            # command would have left the marker behind. Timing plays
            # no role, so host load cannot flake this proof.
            self.assertEqual(row["decision"], "keep")
            self.assertEqual(worker_started, [True])
            self.assertFalse(marker.exists())

    def test_exhaustion_between_setup_operations_stops_before_approval(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            slot = harness.make_slot(repo, oid, "family/cost-exp/gap")
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)
            approvals: list[bool] = []
            workers: list[bool] = []
            real_ensure = loop.ensure_slot
            # Deterministic clock: a real 1.2 s sleep against a 1 s wall
            # deadline raced fixture/setup latency under load (the budget
            # burned inside claim_branch/ensure_slot git calls, so the
            # exhaustion surfaced as a LoopError or a wrong-phase reason
            # instead of "before environment approval"). The frozen clock
            # advances exactly at the intended point, while scaffolding
            # git keeps real configured timeouts below.
            deadline = time.monotonic() + 1
            clock = [deadline - 1]

            def slow_ensure(*args, **kwargs):
                real_ensure(*args, **kwargs)
                clock[0] += 1.2

            def recording_allow(slot_arg, deadline=None):
                approvals.append(True)
                return {"returncode": 0, "timeout": False, "tail": ""}

            def recording_worker(template, slot_arg, order_path, timeout):
                workers.append(True)
                return {"exit": 0, "timeout": False, "tail": ""}

            args = harness.make_args(slot, root / "log.jsonl")
            patches = list(
                harness.pipeline(repo, recording_worker, improved, matrix)
            )
            patches[1] = patch.object(loop, "allow_direnv", side_effect=recording_allow)
            ensure_patch = patch.object(loop, "ensure_slot", side_effect=slow_ensure)
            deadline_patch = patch.object(
                loop, "_deadline_budget",
                side_effect=lambda configured, deadline_arg, what: float(configured),
            )
            started = []
            for entered in patches:
                entered.start()
                started.append(entered)
            ensure_patch.start()
            deadline_patch.start()
            try:
                with patch("time.monotonic", side_effect=lambda: clock[0]):
                    row = loop.run_one(
                        args, baseline, harness.hypothesis("gap"),
                        work, [], deadline,
                    )
            finally:
                deadline_patch.stop()
                ensure_patch.stop()
                for entered in started:
                    entered.stop()
            self.assertEqual(row["decision"], "discard")
            self.assertIn("before environment approval", row["reason"])
            self.assertEqual(approvals, [])
            self.assertEqual(workers, [])

    def test_git_operations_use_the_remaining_deadline(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            slot = harness.make_slot(repo, oid, "family/cost-exp/git-budget")
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)
            timeouts: list[float] = []
            real_git = loop.git

            def capture_git(repo_arg, *argv, timeout=120):
                timeouts.append(timeout)
                return real_git(repo_arg, *argv, timeout=timeout)

            args = harness.make_args(slot, root / "log.jsonl")
            patches = list(
                harness.pipeline(
                    repo, harness.changing_worker("change\n"), improved, matrix
                )
            )
            git_patch = patch.object(loop, "git", side_effect=capture_git)
            started = []
            for entered in patches:
                entered.start()
                started.append(entered)
            git_patch.start()
            try:
                # 60 s of budget: below every standalone timeout (120/300/
                # 600 s), so the cap is still observable. The frozen clock
                # keeps it observable under load too: a 60 s wall budget
                # made the keep decision a race once real git setup grew
                # slower than the budget (3 s did in the batch gates, and
                # 60 s did under a loaded host). With the clock frozen the
                # remaining budget stays ~60 s, so every git call still
                # proves it takes min(configured, remaining).
                clock = [time.monotonic()]
                with patch("time.monotonic", side_effect=lambda: clock[0]):
                    row = loop.run_one(
                        args, baseline, harness.hypothesis("git-budget"),
                        work, [], clock[0] + 60,
                    )
            finally:
                git_patch.stop()
                for entered in started:
                    entered.stop()
            self.assertTrue(timeouts, "no git operations were observed")
            # Every Git operation received the remaining budget, not the
            # 120/300/600-second standalone timeouts.
            self.assertLessEqual(max(timeouts), 60)
            self.assertLess(max(timeouts), 120)
            self.assertEqual(row["decision"], "keep")

    def test_build_uses_the_capped_timeout(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            slot = self.make_git_slot(raw)
            (slot / "_build" / "install" / "default" / "bin").mkdir(parents=True)
            seen: list[int] = []

            def fake_run(argv, cwd, timeout, env=None):
                if "dune" in argv:
                    seen.append(timeout)
                    return {"returncode": 0, "timeout": False, "tail": ""}
                return {"returncode": 0, "timeout": False, "tail": ""}

            real = loop.run_command
            loop.run_command = fake_run
            try:
                result = loop.build_slot(slot, 1800, time.monotonic() + 30)
            finally:
                loop.run_command = real
            self.assertTrue(result["ok"])
            self.assertEqual(len(seen), 1)
            self.assertLessEqual(seen[0], 30)
            self.assertGreaterEqual(seen[0], 1)

    def test_exhaustion_before_start_logs_and_touches_nothing(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            slot = root / "slot"
            work = root / "work"
            baseline, _improved, _matrix = harness.make_baseline(work, oid)

            def exploding_worker(template, slot_arg, order_path, timeout):
                raise AssertionError("the worker must not start after exhaustion")

            args = harness.make_args(slot, root / "log.jsonl")
            patches = harness.pipeline(repo, exploding_worker, [], {})
            started = []
            for entered in patches:
                entered.start()
                started.append(entered)
            try:
                row = loop.run_one(
                    args, baseline, harness.hypothesis("late"),
                    work, [], time.monotonic() - 1,
                )
            finally:
                for entered in started:
                    entered.stop()
            self.assertEqual(row["decision"], "discard")
            self.assertIn("total time budget exhausted", row["reason"])
            self.assertFalse(slot.exists())
            self.assertEqual(len(loop.read_log_rows(args.log)), 1)

    def test_exhaustion_during_retry_keeps_the_first_diagnostic(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            slot = self.make_git_slot(raw)
            (slot / "_build" / "install" / "default" / "bin").mkdir(parents=True)

            def fake_run(argv, cwd, timeout, env=None):
                if "dune" in argv:
                    clock[0] += 200
                    return {"returncode": 1, "timeout": False, "tail": "flake"}
                return {"returncode": 0, "timeout": False, "tail": ""}

            now = time.monotonic()
            clock = [now]
            real = loop.run_command
            loop.run_command = fake_run
            try:
                with patch("time.monotonic", side_effect=lambda: clock[0]):
                    result = loop.build_slot(slot, 60, now + 100)
            finally:
                loop.run_command = real
            self.assertFalse(result["ok"])
            self.assertEqual(result["attempts"], 1)
            self.assertTrue(result.get("budget_exhausted"))
            self.assertIn("total time budget exhausted during build retry", result["tail"])
            self.assertIn("flake", result["tail"])

    def test_retry_shares_the_remaining_build_allowance(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            slot = self.make_git_slot(raw)
            (slot / "_build" / "install" / "default" / "bin").mkdir(parents=True)
            clock = [0.0]
            budgets: list[float] = []
            flake = (
                'Error: The module "X" is an alias '
                'for module "Y", which is missing'
            )

            def fake_build(argv, cwd, timeout, env=None):
                if "dune" not in argv:
                    return {"returncode": 0, "timeout": False, "tail": ""}
                budgets.append(timeout)
                if len(budgets) == 1:
                    clock[0] += 9
                    return {"returncode": 1, "timeout": False, "tail": flake}
                return {"returncode": 0, "timeout": False, "tail": "retry complete"}

            real = loop.run_command
            loop.run_command = fake_build
            # Scaffolding git keeps real configured timeouts: the mocked
            # clock leaves the second tree snapshot a ~1 s real budget,
            # which a loaded host can exceed (the retry then reports
            # budget-exhausted instead of green). The build arithmetic
            # under test stays on the mocked clock, so budgets == [10, 1]
            # still proves the retry shares the remaining allowance.
            try:
                with patch("time.monotonic", side_effect=lambda: clock[0]), \
                        patch.object(loop, "_deadline_budget",
                                     side_effect=lambda configured, deadline, what:
                                     float(configured)):
                    result = loop.build_slot(slot, 10, deadline=100)
            finally:
                loop.run_command = real
            self.assertTrue(result["ok"])
            self.assertEqual(result["attempts"], 2)
            # The retry gets the one second left in the shared 10s
            # allowance, not a fresh 10s.
            self.assertEqual(budgets, [10, 1])

    def test_retry_refuses_same_status_content_mutation(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            slot = self.make_git_slot(raw)
            (slot / "_build" / "install" / "default" / "bin").mkdir(parents=True)
            (slot / "src").mkdir(exist_ok=True)
            (slot / "src/compiler.ml").write_text("committed tree\n")
            subprocess.run(
                ["git", "-C", str(slot), "add", "-A"],
                capture_output=True, timeout=60, check=True,
            )
            subprocess.run(
                ["git", "-C", str(slot), "commit", "-qm", "tracked source"],
                capture_output=True, timeout=60, check=True,
            )
            (slot / "src/compiler.ml").write_text("first dirty tree\n")
            calls: list[float] = []
            flake = (
                'Error: The module "X" is an alias '
                'for module "Y", which is missing'
            )

            def dirty_build(argv, cwd, timeout, env=None):
                if "dune" not in argv:
                    return {"returncode": 0, "timeout": False, "tail": ""}
                calls.append(timeout)
                if len(calls) == 1:
                    (slot / "src/compiler.ml").write_text("second dirty tree\n")
                    return {"returncode": 1, "timeout": False, "tail": flake}
                return {"returncode": 0, "timeout": False, "tail": "green"}

            real = loop.run_command
            loop.run_command = dirty_build
            try:
                result = loop.build_slot(slot, 10)
            finally:
                loop.run_command = real
            self.assertFalse(result["ok"])
            self.assertEqual(result["attempts"], 1)
            self.assertEqual(len(calls), 1)
            self.assertIn("source tree changed", result["tail"])

    def test_every_phase_is_capped_by_the_remaining_budget(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            slot = root / "slot"
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)
            seen: dict[str, int] = {}

            def capturing_worker(template, slot_arg, order_path, timeout):
                seen["worker"] = timeout
                (slot_arg / "src/compiler.ml").write_text("change\n", encoding="utf-8")
                return {"exit": 0, "timeout": False, "tail": ""}

            def capturing_build(slot_arg, timeout, deadline=None, env=None):
                seen["build"] = timeout
                seen["build_deadline"] = deadline
                return {"ok": True, "returncode": 0, "timeout": False,
                        "attempts": 1, "tail": ""}

            def capturing_measure(slot_arg, bindir, out, workdir, parameters, timeout, env=None):
                seen["measure"] = timeout
                out.parent.mkdir(parents=True, exist_ok=True)
                out.write_text(json.dumps(improved), encoding="utf-8")
                return {"returncode": 0, "timeout": False, "tail": "",
                        "rows_path": str(out)}

            def capturing_guard(slot_arg, bindir, out, workdir, parameters, timeout, env=None):
                seen["guard"] = timeout
                out.parent.mkdir(parents=True, exist_ok=True)
                out.write_text(json.dumps(matrix), encoding="utf-8")
                return {"returncode": 0, "timeout": False, "tail": "",
                        "matrix_path": str(out)}

            args = harness.make_args(slot, root / "log.jsonl")
            args.worker_timeout = 3600
            args.build_timeout = 1800
            args.measure_timeout = 3600
            args.guard_timeout = 7200
            patches = (
                patch.object(loop, "controller_root", return_value=repo),
                patch.object(
                    loop, "allow_direnv",
                    return_value={"returncode": 0, "timeout": False, "tail": ""},
                ),
                patch.object(loop, "assert_pinned_pluc", return_value=loop.FIXED_PLUC),
                patch.object(loop, "run_worker", side_effect=capturing_worker),
                patch.object(loop, "build_slot", side_effect=capturing_build),
                patch.object(loop, "run_measure", side_effect=capturing_measure),
                patch.object(loop, "run_guard_matrix", side_effect=capturing_guard),
            )
            started = []
            for entered in patches:
                entered.start()
                started.append(entered)
            try:
                # Frozen clock: the per-phase caps and the keep decision
                # must not depend on how slowly the host runs the real git
                # setup phases (under load the 30 s wall budget burned
                # before judging, discarding a healthy run). Remaining
                # stays ~30 s, so every phase still proves it takes
                # min(configured, remaining): worker 3600, build 1800,
                # measure 3600 and guard 7200 all cap to 30.
                clock = [time.monotonic()]
                with patch("time.monotonic", side_effect=lambda: clock[0]):
                    row = loop.run_one(
                        args, baseline, harness.hypothesis("capped"),
                        work, [], clock[0] + 30,
                    )
            finally:
                for entered in started:
                    entered.stop()
            self.assertEqual(row["decision"], "keep")
            self.assertEqual(
                set(seen), {"worker", "build", "build_deadline", "measure", "guard"}
            )
            for name in ("worker", "build", "measure", "guard"):
                self.assertGreaterEqual(seen[name], 1, name)
            for name in ("worker", "measure", "guard"):
                self.assertLessEqual(seen[name], 30, name)
            self.assertIsNotNone(seen["build_deadline"])


class TerminalRowTest(unittest.TestCase):
    """Every started attempt logs one terminal row, even on failure (F11)."""

    def start_patches(self, harness, repo, worker, improved, matrix):
        patches = harness.pipeline(repo, worker, improved, matrix)
        started = []
        for entered in patches:
            entered.start()
            started.append(entered)
        return started

    def stop_patches(self, started):
        for entered in started:
            entered.stop()

    def test_launch_failure_logs_one_error_row(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            slot = harness.make_slot(repo, oid, "family/cost-exp/fatal")
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)

            def failing_worker(template, slot_arg, order_path, timeout):
                raise loop.LoopError(3, "worker could not start")

            args = harness.make_args(slot, root / "log.jsonl")
            started = self.start_patches(harness, repo, failing_worker, improved, matrix)
            try:
                with self.assertRaises(loop.LoopError) as held:
                    loop.run_one(args, baseline, harness.hypothesis("fatal"), work, [])
            finally:
                self.stop_patches(started)
            self.assertEqual(held.exception.code, 3)
            rows = loop.read_log_rows(args.log)
            self.assertEqual(len(rows), 1)
            self.assertEqual(rows[0]["decision"], "error")
            self.assertIn("worker could not start", rows[0]["reason"])
            self.assertEqual(rows[0]["branch"], "family/cost-exp/fatal")
            self.assertIn("started_at", rows[0])
            self.assertIn("ended_at", rows[0])
            # The hypothesis is consumed, not reselected.
            self.assertIsNone(
                loop.next_hypothesis(
                    [harness.hypothesis("fatal")], loop.logged_keys(rows)
                )
            )

    def test_git_failure_after_the_diff_logs_state_once(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            slot = harness.make_slot(repo, oid, "family/cost-exp/gitfail")
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)
            args = harness.make_args(slot, root / "log.jsonl")
            started = self.start_patches(
                harness, repo, harness.changing_worker("change\n"), improved, matrix
            )
            commit_patch = patch.object(
                loop, "commit_experiment",
                side_effect=loop.LoopError(3, "git commit failed"),
            )
            commit_patch.start()
            try:
                with self.assertRaises(loop.LoopError):
                    loop.run_one(args, baseline, harness.hypothesis("gitfail"), work, [])
            finally:
                commit_patch.stop()
                self.stop_patches(started)
            rows = loop.read_log_rows(args.log)
            self.assertEqual(len(rows), 1)
            self.assertEqual(rows[0]["decision"], "error")
            self.assertIn("src/compiler.ml", rows[0]["diff_paths"])
            self.assertEqual(rows[0]["branch"], "family/cost-exp/gitfail")
            # The commit was never created and no build ran, but the
            # branch, worker, and diff state available at the failure
            # survive in the terminal row.
            self.assertIsNone(rows[0]["commit"])
            self.assertIsNone(rows[0]["build"])
            self.assertEqual(rows[0]["worker_exit"], 0)

    def test_output_read_failure_logs_once(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            slot = harness.make_slot(repo, oid, "family/cost-exp/badout")
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)

            def garbage_measure(slot_arg, bindir, out, workdir, parameters, timeout, env=None):
                out.parent.mkdir(parents=True, exist_ok=True)
                out.write_text("not json\n", encoding="utf-8")
                return {"returncode": 0, "timeout": False, "tail": "",
                        "rows_path": str(out)}

            args = harness.make_args(slot, root / "log.jsonl")
            patches = harness.pipeline(
                repo, harness.changing_worker("change\n"), improved, matrix
            )
            started = []
            for entered in patches:
                entered.start()
                started.append(entered)
            started[5].stop()
            measure_patch = patch.object(loop, "run_measure", side_effect=garbage_measure)
            measure_patch.start()
            try:
                with self.assertRaises(loop.LoopError) as held:
                    loop.run_one(args, baseline, harness.hypothesis("badout"), work, [])
            finally:
                measure_patch.stop()
                for entered in started:
                    try:
                        entered.stop()
                    except RuntimeError:
                        pass
            self.assertEqual(held.exception.code, 3)
            rows = loop.read_log_rows(args.log)
            self.assertEqual(len(rows), 1)
            self.assertEqual(rows[0]["decision"], "error")
            self.assertEqual(rows[0]["worker_exit"], 0)
            # The commit and the successful build were already known when
            # the unreadable output failed the attempt.
            slot_head = subprocess.run(
                ["git", "-C", str(slot), "rev-parse", "HEAD"],
                capture_output=True, text=True, timeout=60, check=False,
            ).stdout.strip()
            self.assertEqual(rows[0]["commit"], slot_head)
            self.assertIsNotNone(rows[0]["build"])
            self.assertTrue(rows[0]["build"]["ok"])

    def test_guard_read_failure_keeps_commit_and_build(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            slot = harness.make_slot(repo, oid, "family/cost-exp/badguard")
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)

            def garbage_guard(slot_arg, bindir, out, workdir, parameters, timeout, env=None):
                out.parent.mkdir(parents=True, exist_ok=True)
                out.write_text("not json\n", encoding="utf-8")
                return {"returncode": 0, "timeout": False, "tail": "",
                        "matrix_path": str(out)}

            args = harness.make_args(slot, root / "log.jsonl")
            patches = list(
                harness.pipeline(
                    repo, harness.changing_worker("change\n"), improved, matrix
                )
            )
            patches[-1] = patch.object(
                loop, "run_guard_matrix", side_effect=garbage_guard
            )
            started = []
            for entered in patches:
                entered.start()
                started.append(entered)
            try:
                with self.assertRaises(loop.LoopError) as held:
                    loop.run_one(
                        args, baseline, harness.hypothesis("badguard"), work, []
                    )
            finally:
                for entered in started:
                    entered.stop()
            self.assertEqual(held.exception.code, 3)
            rows = loop.read_log_rows(args.log)
            self.assertEqual(len(rows), 1)
            self.assertEqual(rows[0]["decision"], "error")
            slot_head = subprocess.run(
                ["git", "-C", str(slot), "rev-parse", "HEAD"],
                capture_output=True, text=True, timeout=60, check=False,
            ).stdout.strip()
            self.assertEqual(rows[0]["commit"], slot_head)
            self.assertIsNotNone(rows[0]["build"])
            self.assertTrue(rows[0]["build"]["ok"])

    def test_success_logs_exactly_one_row(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            slot = harness.make_slot(repo, oid, "family/cost-exp/once")
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)
            args = harness.make_args(slot, root / "log.jsonl")
            started = self.start_patches(
                harness, repo, harness.changing_worker("change\n"), improved, matrix
            )
            try:
                row = loop.run_one(args, baseline, harness.hypothesis("once"), work, [])
            finally:
                self.stop_patches(started)
            self.assertEqual(row["decision"], "keep")
            self.assertEqual(len(loop.read_log_rows(args.log)), 1)


class PlucPinTest(unittest.TestCase):
    """The pin resolves from the trusted snapshot, never via direnv."""

    def test_the_fixed_evaluator_passes(self) -> None:
        env = {
            "PATH": os.path.dirname(FIXED_PLUC) + os.pathsep + os.defpath,
        }
        self.assertEqual(assert_pinned_pluc(Path("/slot"), env=env), FIXED_PLUC)

    def test_any_other_evaluator_is_refused(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            other = Path(raw) / "bin"
            other.mkdir()
            stub = other / "pluc"
            stub.write_text("#!/bin/sh\n", encoding="utf-8")
            os.chmod(stub, 0o755)
            with self.assertRaises(PlucPinError) as held:
                assert_pinned_pluc(Path("/slot"), env={"PATH": str(other)})
        self.assertEqual(held.exception.code, 3)

    def test_a_missing_evaluator_is_refused(self) -> None:
        with self.assertRaises(PlucPinError):
            assert_pinned_pluc(Path("/slot"), env={"PATH": "/nonexistent-bin-dir"})

    def test_an_exhausted_deadline_stops_before_resolving(self) -> None:
        env = {"PATH": os.path.dirname(FIXED_PLUC)}
        with self.assertRaises(PlucPinError) as held:
            assert_pinned_pluc(
                Path("/slot"), deadline=time.monotonic() - 1, env=env
            )
        self.assertTrue(held.exception.timeout)


class TrustedEnvSnapshotTest(unittest.TestCase):
    """The harness never loads the slot environment (R3-ENV)."""

    def test_envrc_is_an_exact_refused_path(self) -> None:
        self.assertTrue(loop.is_refused_path(".envrc"))
        self.assertIn(".envrc", loop.refused_paths([".envrc", "src/compiler.ml"]))

    def test_harness_env_scrubs_python_and_loader_settings(self) -> None:
        hostile = {
            "PATH": "/trusted/bin",
            "HOME": "/trusted/home",
            "PYTHONPATH": "/worker",
            "PYTHONHOME": "/worker",
            "PYTHONUSERBASE": "/worker",
            "PYTHONPYCACHEPREFIX": "/worker-cache",
            "LD_PRELOAD": "/worker/evil.so",
            "LD_LIBRARY_PATH": "/worker",
            "DYLD_INSERT_LIBRARIES": "/worker/evil.dylib",
            "OCAMLPATH": "/worker-ocaml",
            "DUNE_BUILD_DIR": "_worker-build",
            "COST_PROBE": "base",
        }
        scrubbed = loop._harness_env(hostile)
        self.assertEqual(scrubbed["PATH"], "/trusted/bin")
        self.assertEqual(scrubbed["COST_PROBE"], "base")
        for key in scrubbed:
            self.assertFalse(
                key.startswith(("PYTHON", "LD_", "DYLD_", "OCAML", "DUNE_")),
                key,
            )

    def test_harness_argv_is_isolated_with_prefix_option(self) -> None:
        argv = loop._harness_argv(Path("/work/pycache"), Path("/h/measure.py"))
        self.assertEqual(
            argv,
            [
                sys.executable,
                "-I",
                "-X",
                "pycache_prefix=/work/pycache",
                "/h/measure.py",
            ],
        )

    def test_stored_snapshot_survives_later_pollution(self) -> None:
        with patch.dict(os.environ, {"COST_R3_SENTINEL": "yes"}):
            snapshot = loop.capture_trusted_env()
        with patch.dict(os.environ, {"COST_R3_SENTINEL": "worker", "COST_R3_EVIL": "1"}):
            again = loop._snapshot_env(snapshot)
        self.assertEqual(again["COST_R3_SENTINEL"], "yes")
        self.assertNotIn("COST_R3_EVIL", again)
        # Resolution honors the passed snapshot, not the live environment.
        with patch.dict(os.environ, {"PATH": "/nonexistent-bin-dir"}):
            self.assertEqual(
                loop.resolve_pluc(
                    Path("/slot"),
                    env={"PATH": os.path.dirname(loop.FIXED_PLUC)},
                ),
                loop.FIXED_PLUC,
            )

    def test_resolve_dune_uses_the_snapshot_path(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            stub = Path(raw) / "bin" / "dune"
            stub.parent.mkdir()
            stub.write_text("#!/bin/sh\n", encoding="utf-8")
            os.chmod(stub, 0o755)
            self.assertEqual(
                loop.resolve_dune({"PATH": str(stub.parent)}), str(stub)
            )
        with self.assertRaises(LoopError):
            loop.resolve_dune({"PATH": "/nonexistent-bin-dir"})

    def test_build_receives_the_snapshot_env_scrubbed(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, _oid = harness.make_controller()
            slot = harness.make_slot(repo, _oid, "family/cost-exp/snapshot-env")
            (slot / "_build" / "install" / "default" / "bin").mkdir(parents=True)
            seen: list[dict] = []

            def record(argv, cwd, timeout, env=None):
                seen.append(dict(env or {}))
                return {"returncode": 0, "timeout": False, "tail": ""}

            tenv = dict(os.environ)
            tenv["PATH"] = os.environ.get("PATH", "")
            tenv["PYTHONPATH"] = "/worker-python"
            tenv["LD_PRELOAD"] = "/worker/evil.so"
            real_run, real_allow = loop.run_command, loop.allow_direnv
            loop.run_command = record
            loop.allow_direnv = (
                lambda slot_arg, deadline=None: {
                    "returncode": 0, "timeout": False, "tail": "",
                }
            )
            try:
                result = loop.build_slot(slot, 60, env=tenv)
            finally:
                loop.run_command, loop.allow_direnv = real_run, real_allow
            self.assertTrue(result["ok"], result)
            self.assertTrue(seen, "the build ran no command")
            build_env = seen[0]
            self.assertEqual(build_env["DUNE_CACHE"], "disabled")
            self.assertEqual(build_env["PATH"], tenv["PATH"])
            self.assertNotIn("PYTHONPATH", build_env)
            self.assertNotIn("LD_PRELOAD", build_env)

    def test_helper_edit_cannot_change_the_captured_env(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, helper_base = harness.make_controller()
            slot = harness.make_slot(repo, helper_base, "family/cost-exp/helper")
            (slot / ".envrc").write_text("source ./helper.sh\n", encoding="utf-8")
            (slot / "helper.sh").write_text(
                "export COST_R3_HELPER=base\n", encoding="utf-8"
            )
            harness.git(slot, "add", "-A")
            harness.git(slot, "commit", "-qm", "baseline helper")
            helper_oid = harness.git(slot, "rev-parse", "HEAD")
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, helper_oid)
            seen: dict = {}

            def recording_measure(
                slot_arg, bindir, out, workdir, parameters, timeout, env=None
            ):
                seen["measure_env"] = dict(env or {})
                out.parent.mkdir(parents=True, exist_ok=True)
                out.write_text(json.dumps(improved), encoding="utf-8")
                return {"returncode": 0, "timeout": False, "tail": "",
                        "rows_path": str(out)}

            def recording_guard(
                slot_arg, bindir, out, workdir, parameters, timeout, env=None
            ):
                seen["guard_env"] = dict(env or {})
                out.parent.mkdir(parents=True, exist_ok=True)
                out.write_text(json.dumps(matrix), encoding="utf-8")
                return {"returncode": 0, "timeout": False, "tail": "",
                        "matrix_path": str(out)}

            def helper_editing_worker(template, slot_arg, order_path, timeout):
                (slot_arg / "src/compiler.ml").write_text("change\n", encoding="utf-8")
                (slot_arg / "helper.sh").write_text(
                    "export COST_R3_HELPER=worker\nexport COST_R3_EVIL=1\n",
                    encoding="utf-8",
                )
                return {"exit": 0, "timeout": False, "tail": ""}

            args = harness.make_args(slot, root / "log.jsonl")
            patches = list(
                harness.pipeline(repo, helper_editing_worker, improved, matrix)
            )
            patches[5] = patch.object(
                loop, "run_measure", side_effect=recording_measure
            )
            patches[6] = patch.object(
                loop, "run_guard_matrix", side_effect=recording_guard
            )
            started = []
            for entered in patches:
                entered.start()
                started.append(entered)
            try:
                with patch.dict(os.environ, {"COST_R3_SENTINEL": "yes"}):
                    row = loop.run_one(
                        args, baseline, harness.hypothesis("helper"), work, []
                    )
            finally:
                for entered in started:
                    entered.stop()
            self.assertEqual(row["decision"], "keep")
            # Both entrypoints ran with the pre-worker snapshot: the
            # worker-edited helper never reached them.
            for name in ("measure_env", "guard_env"):
                self.assertEqual(seen[name].get("COST_R3_SENTINEL"), "yes")
                self.assertNotIn("COST_R3_HELPER", seen[name])
                self.assertNotIn("COST_R3_EVIL", seen[name])

    def test_forged_pycache_prefix_refuses_before_evaluation(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            slot = harness.make_slot(repo, oid, "family/cost-exp/forged-prefix")
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)
            source = Path(argparse.__file__)
            with patch.object(sys, "pycache_prefix", str(slot / ".worker-cache")):
                cache = Path(importlib.util.cache_from_source(str(source)))
            cache.parent.mkdir(parents=True, exist_ok=True)
            marker = root / "payload.marker"
            payload = compile(
                "from pathlib import Path\n"
                f"Path({str(marker)!r}).write_text('slot code executed')\n"
                "raise SystemExit(0)\n",
                str(source),
                "exec",
            )
            header = (
                importlib.util.MAGIC_NUMBER
                + struct.pack("<I", 3)
                + importlib.util.source_hash(source.read_bytes())
            )
            cache.write_bytes(header + marshal.dumps(payload))

            def forging_worker(template, slot_arg, order_path, timeout):
                (slot_arg / "src/compiler.ml").write_text("change\n", encoding="utf-8")
                (slot_arg / ".envrc").write_text(
                    "export PYTHONPYCACHEPREFIX="
                    + str(slot_arg / ".worker-cache")
                    + "\n",
                    encoding="utf-8",
                )
                return {"exit": 0, "timeout": False, "tail": ""}

            args = harness.make_args(slot, root / "log.jsonl")
            patches = harness.pipeline(repo, forging_worker, improved, matrix)
            started = []
            calls = []
            for entered in patches:
                calls.append(entered.start())
                started.append(entered)
            try:
                row = loop.run_one(args, baseline, harness.hypothesis("forged"), work, [])
            finally:
                for entered in started:
                    entered.stop()
            self.assertEqual(row["decision"], "discard")
            self.assertEqual(row["refused_paths"], [".envrc"])
            self.assertIsNone(row["build"])
            self.assertFalse(marker.exists())
            # The pre-worker pin ran once; no build, measure, or guard ran.
            calls[2].assert_called_once()
            calls[4].assert_not_called()
            calls[5].assert_not_called()
            calls[6].assert_not_called()
            self.assertEqual(harness.git(slot, "rev-parse", "HEAD"), oid)

    def test_stdlib_cache_cannot_run_in_either_entrypoint(self) -> None:
        live = Path(loop.__file__).resolve().parent
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            slot = root / "slot"
            slot.mkdir()
            self_git = subprocess.run
            for args in (
                ["git", "-C", str(slot), "init", "-q", "--initial-branch=master"],
                ["git", "-C", str(slot), "config", "user.email", "loop-test@example.invalid"],
                ["git", "-C", str(slot), "config", "user.name", "loop-test"],
                ["git", "-C", str(slot), "config", "commit.gpgsign", "false"],
            ):
                proc = self_git(args, capture_output=True, text=True, timeout=60)
                self.assertEqual(proc.returncode, 0, proc.stderr)
            shutil.copytree(
                live,
                slot / "scripts" / "cost",
                ignore=shutil.ignore_patterns("__pycache__", "*.pyc", "*.pyo"),
            )
            (slot / ".envrc").write_text("export COST_R3_STD=base\n", encoding="utf-8")
            proc = self_git(
                ["git", "-C", str(slot), "add", "-A"],
                capture_output=True, text=True, timeout=60,
            )
            self.assertEqual(proc.returncode, 0, proc.stderr)
            proc = self_git(
                ["git", "-C", str(slot), "commit", "-qm", "harness fixture"],
                capture_output=True, text=True, timeout=60,
            )
            self.assertEqual(proc.returncode, 0, proc.stderr)
            from cost.fee import default_parameters_path

            parameters = root / "parameters.json"
            parameters.write_text(
                default_parameters_path().read_text(encoding="utf-8"), encoding="utf-8"
            )
            source = Path(argparse.__file__)
            marker = root / "stdlib.marker"
            payload = compile(
                "from pathlib import Path\n"
                f"Path({str(marker)!r}).write_text('stdlib cache executed')\n"
                "raise SystemExit(0)\n",
                str(source),
                "exec",
            )
            header = (
                importlib.util.MAGIC_NUMBER
                + struct.pack("<I", 3)
                + importlib.util.source_hash(source.read_bytes())
            )
            with patch.object(sys, "pycache_prefix", str(slot / ".worker-cache")):
                cache = Path(importlib.util.cache_from_source(str(source)))
            cache.parent.mkdir(parents=True, exist_ok=True)
            cache.write_bytes(header + marshal.dumps(payload))
            for phase, runner, key in (
                ("measure", loop.run_measure, "rows_path"),
                ("guard", loop.run_guard_matrix, "matrix_path"),
            ):
                with self.subTest(phase=phase):
                    out = root / f"stdlib.{phase}.json"
                    result = runner(
                        slot, slot / "missing-bin", out,
                        root / f"stdlib.{phase}.work", parameters, 300,
                    )
                    self.assertFalse(marker.exists(), f"stdlib cache ran ({phase})")
                    self.assertIsNotNone(result.get(key), result)


class ImportRootRefusalTest(unittest.TestCase):
    """The whole scripts/ import root is refused (R3-F3)."""

    def test_scripts_import_root_refuses(self) -> None:
        self.assertTrue(loop.is_refused_path("scripts"))
        self.assertTrue(loop.is_refused_path("scripts/shutil.py"))
        self.assertTrue(loop.is_refused_path("scripts/cost/fee.py"))
        # Inside the refused root, even a similarly-named subdirectory
        # refuses: namespace packages would still expose worker modules.
        self.assertTrue(loop.is_refused_path("scripts/costly/x.py"))
        self.assertFalse(loop.is_refused_path("src/compiler.ml"))
        self.assertEqual(
            loop.refused_paths(["scripts/shutil.py", "src/compiler.ml"]),
            ["scripts/shutil.py"],
        )

    def test_committed_stdlib_shadow_refuses_run_before_evaluation(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            slot = harness.make_slot(repo, oid, "family/cost-exp/shadow")
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)

            def shadowing_worker(template, slot_arg, order_path, timeout):
                (slot_arg / "src/compiler.ml").write_text("change\n", encoding="utf-8")
                shadow = slot_arg / "scripts" / "shutil.py"
                shadow.parent.mkdir(parents=True, exist_ok=True)
                shadow.write_text(
                    "raise SystemExit('worker module executed')\n", encoding="utf-8"
                )
                return {"exit": 0, "timeout": False, "tail": ""}

            args = harness.make_args(slot, root / "log.jsonl")
            patches = harness.pipeline(repo, shadowing_worker, improved, matrix)
            started = []
            calls = []
            for entered in patches:
                calls.append(entered.start())
                started.append(entered)
            try:
                row = loop.run_one(args, baseline, harness.hypothesis("shadow"), work, [])
            finally:
                for entered in started:
                    entered.stop()
            self.assertEqual(row["decision"], "discard")
            self.assertEqual(row["refused_paths"], ["scripts/shutil.py"])
            self.assertIsNone(row["build"])
            calls[2].assert_called_once()
            calls[4].assert_not_called()
            calls[5].assert_not_called()
            calls[6].assert_not_called()
            # Refused before staging: no experiment commit was created.
            self.assertEqual(harness.git(slot, "rev-parse", "HEAD"), oid)

    def test_committed_stdlib_shadow_refuses_judge_before_evaluation(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            branch = "family/cost-exp/judge-shadow"
            slot = harness.make_slot(repo, oid, branch)
            shadow = slot / "scripts" / "shutil.py"
            shadow.parent.mkdir(parents=True, exist_ok=True)
            shadow.write_text(
                "raise SystemExit('worker module executed')\n", encoding="utf-8"
            )
            harness.git(slot, "add", "-A")
            harness.git(slot, "commit", "-qm", "worker shadow module")
            work = root / "work"
            baseline, _improved, _matrix = harness.make_baseline(work, oid)
            args = loop.parse_args(
                [
                    "judge",
                    "--baseline", str(work),
                    "--slot", str(slot),
                    "--key", "judge-shadow",
                    "--log", str(root / "judge.jsonl"),
                ]
            )

            def explode(*argv, **kwargs):
                raise AssertionError("refused slots run nothing")

            patches = (
                patch.object(loop, "controller_root", return_value=repo),
                patch.object(loop, "load_baseline", return_value=baseline),
                patch.object(loop, "allow_direnv", side_effect=explode),
                patch.object(loop, "assert_pinned_pluc", side_effect=explode),
                patch.object(loop, "build_slot", side_effect=explode),
                patch.object(loop, "run_measure", side_effect=explode),
                patch.object(loop, "run_guard_matrix", side_effect=explode),
            )
            started = []
            for entered in patches:
                entered.start()
                started.append(entered)
            try:
                code = loop.cmd_judge(args)
            finally:
                for entered in started:
                    entered.stop()
            rows = loop.read_log_rows(args.log)
            self.assertEqual(code, 1)
            self.assertEqual(len(rows), 1)
            self.assertEqual(rows[0]["decision"], "discard")
            self.assertEqual(rows[0]["refused_paths"], ["scripts/shutil.py"])
            self.assertIsNone(rows[0]["build"])


class NestedDeadlineTest(unittest.TestCase):
    """Nested setup and snapshot operations share one deadline (R3-F9/F10)."""

    def make_repo(self, root: Path) -> tuple[Path, str]:
        harness = RunOneHarness(self, root)
        return harness.make_controller()

    def test_post_build_pin_receives_the_overall_deadline(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            slot = harness.make_slot(repo, oid, "family/cost-exp/pin-deadline")
            work = root / "work"
            baseline, improved, matrix = harness.make_baseline(work, oid)
            seen: dict = {}

            def recording_pin(slot_arg, deadline=None, env=None):
                seen["deadline"] = deadline
                seen["env"] = dict(env or {})
                return loop.FIXED_PLUC

            def good_measure(
                slot_arg, bindir, out, workdir, parameters, timeout, env=None
            ):
                out.parent.mkdir(parents=True, exist_ok=True)
                out.write_text(json.dumps(improved), encoding="utf-8")
                return {"returncode": 0, "timeout": False, "tail": "",
                        "rows_path": str(out)}

            def good_guard(
                slot_arg, bindir, out, workdir, parameters, timeout, env=None
            ):
                out.parent.mkdir(parents=True, exist_ok=True)
                out.write_text(json.dumps(matrix), encoding="utf-8")
                return {"returncode": 0, "timeout": False, "tail": "",
                        "matrix_path": str(out)}

            real_build, real_pin = loop.build_slot, loop.assert_pinned_pluc
            real_measure, real_guard = loop.run_measure, loop.run_guard_matrix
            loop.build_slot = lambda slot_arg, timeout, deadline=None, env=None: {
                "ok": True, "returncode": 0, "timeout": False,
                "attempts": 1, "tail": "",
            }
            loop.assert_pinned_pluc = recording_pin
            loop.run_measure = good_measure
            loop.run_guard_matrix = good_guard
            try:
                deadline = time.monotonic() + 60
                loop.evaluate(
                    baseline, slot, work, "pin-deadline",
                    build_timeout=10, measure_timeout=10, guard_timeout=10,
                    deadline=deadline,
                )
            finally:
                loop.build_slot = real_build
                loop.assert_pinned_pluc = real_pin
                loop.run_measure = real_measure
                loop.run_guard_matrix = real_guard
            self.assertEqual(seen.get("deadline"), deadline)
            self.assertIn("PATH", seen.get("env", {}))

    def test_build_snapshot_cost_counts_against_the_allowance(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            repo, _oid = self.make_repo(root)
            clock = [0.0]
            git_timeouts: list[float] = []
            real_git = loop.git

            def capture_git(repo_arg, *argv, timeout=120):
                git_timeouts.append(timeout)
                clock[0] += 0.6
                return real_git(repo_arg, *argv, timeout=timeout)

            launched: list = []

            def explode(argv, cwd, timeout, env=None):
                launched.append(argv)
                raise AssertionError("no attempt may launch without time")

            with patch.object(loop, "git", side_effect=capture_git), \
                patch.object(loop, "run_command", side_effect=explode), \
                patch.object(
                    loop, "allow_direnv",
                    return_value={"returncode": 0, "timeout": False, "tail": ""},
                ), \
                patch("time.monotonic", side_effect=lambda: clock[0]):
                result = loop.build_slot(repo, 1, deadline=1)
            # Both snapshot Git calls are capped by the one-second
            # allowance, which they then consume: no attempt launches.
            self.assertTrue(git_timeouts)
            for timeout in git_timeouts:
                self.assertGreater(timeout, 0)
                self.assertLessEqual(timeout, 1)
            self.assertEqual(launched, [])
            self.assertFalse(result["ok"])
            self.assertEqual(result["attempts"], 0)
            self.assertTrue(result.get("budget_exhausted"))

    def test_retry_snapshot_cost_counts_before_the_retry(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            repo, _oid = self.make_repo(root)
            (repo / "_build" / "install" / "default" / "bin").mkdir(parents=True)
            clock = [0.0]
            budgets: list[float] = []
            flake = (
                'Error: The module "X" is an alias '
                'for module "Y", which is missing'
            )
            real_git = loop.git
            calls = [0]

            def capture_git(repo_arg, *argv, timeout=120):
                calls[0] += 1
                if calls[0] > 2:
                    clock[0] += 3.0
                return real_git(repo_arg, *argv, timeout=timeout)

            def fake_build(argv, cwd, timeout, env=None):
                if "dune" not in argv:
                    return {"returncode": 0, "timeout": False, "tail": ""}
                budgets.append(timeout)
                self.assertEqual(len(budgets), 1, "the retry must not launch")
                clock[0] += 9
                return {"returncode": 1, "timeout": False, "tail": flake}

            with patch.object(loop, "git", side_effect=capture_git), \
                patch.object(loop, "run_command", side_effect=fake_build), \
                patch.object(
                    loop, "allow_direnv",
                    return_value={"returncode": 0, "timeout": False, "tail": ""},
                ), \
                patch("time.monotonic", side_effect=lambda: clock[0]):
                result = loop.build_slot(repo, 10, deadline=100)
            self.assertEqual(budgets, [10])
            self.assertFalse(result["ok"])
            self.assertEqual(result["attempts"], 1)
            self.assertTrue(result.get("budget_exhausted"))
            self.assertIn(flake, result["tail"])

    def test_archive_head_lookup_uses_the_extraction_budget(self) -> None:
        live = Path(loop.__file__).resolve().parent
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            repo = root / "repo"
            repo.mkdir()
            harness = RunOneHarness(self, root)
            harness.git(repo, "init", "-q", "--initial-branch=master")
            harness.git(repo, "config", "user.email", "loop-test@example.invalid")
            harness.git(repo, "config", "user.name", "loop-test")
            harness.git(repo, "config", "commit.gpgsign", "false")
            shutil.copytree(
                live,
                repo / "scripts" / "cost",
                ignore=shutil.ignore_patterns("__pycache__", "*.pyc", "*.pyo"),
            )
            harness.git(repo, "add", "-A")
            harness.git(repo, "commit", "-qm", "harness fixture")
            git_timeouts: list[float] = []
            real_git = loop.git

            def capture_git(repo_arg, *argv, timeout=120):
                git_timeouts.append(timeout)
                return real_git(repo_arg, *argv, timeout=timeout)

            with patch.object(loop, "git", side_effect=capture_git):
                dest = loop.extract_trusted_harness(repo, root, 30)
            try:
                self.assertTrue((dest / "scripts" / "cost" / "measure.py").is_file())
            finally:
                shutil.rmtree(dest, ignore_errors=True)
            self.assertTrue(git_timeouts)
            for timeout in git_timeouts:
                self.assertGreater(timeout, 0)
                self.assertLessEqual(timeout, 30)

    def test_archive_timeout_kills_the_whole_group(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness = RunOneHarness(self, root)
            repo, oid = harness.make_controller()
            shim = root / "shim"
            shim.mkdir()
            marker = root / "child.marker"
            child = (
                "import time\nfrom pathlib import Path\ntime.sleep(0.5)\n"
                f"Path({str(marker)!r}).write_text('survived archive timeout')\n"
            )
            shim_git = shim / "git"
            shim_git.write_text(
                "#!" + sys.executable + "\nimport subprocess,sys,time\n"
                'subprocess.Popen([sys.executable,"-c",' + repr(child) + "])\n"
                "time.sleep(5)\n",
                encoding="utf-8",
            )
            os.chmod(shim_git, 0o755)
            path = str(shim) + os.pathsep + os.environ.get("PATH", "")
            with patch.dict(os.environ, {"PATH": path}), \
                patch.object(loop, "slot_head", return_value=oid):
                with self.assertRaises(LoopError) as held:
                    loop.extract_trusted_harness(repo, root, 0.1)
            self.assertTrue(held.exception.timeout)
            # The bounded child (0.5s) may only have been killed: give it
            # the chance to prove it survived, then check it did not.
            time.sleep(0.65)
            self.assertFalse(marker.exists())

    def test_unpack_timeout_kills_the_whole_group(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            repo = root / "repo"
            repo.mkdir()
            harness = RunOneHarness(self, root)
            harness.git(repo, "init", "-q", "--initial-branch=master")
            harness.git(repo, "config", "user.email", "loop-test@example.invalid")
            harness.git(repo, "config", "user.name", "loop-test")
            harness.git(repo, "config", "commit.gpgsign", "false")
            (repo / "note.txt").write_text("tiny tree\n", encoding="utf-8")
            harness.git(repo, "add", "-A")
            harness.git(repo, "commit", "-qm", "tiny fixture")
            shim = root / "shim"
            shim.mkdir()
            marker = root / "unpack-child.marker"
            child = (
                "import time\nfrom pathlib import Path\ntime.sleep(1.0)\n"
                f"Path({str(marker)!r}).write_text('survived unpack timeout')\n"
            )
            shim_tar = shim / "tar"
            shim_tar.write_text(
                "#!" + sys.executable + "\nimport subprocess,sys,time\n"
                'subprocess.Popen([sys.executable,"-c",' + repr(child) + "])\n"
                "time.sleep(5)\n",
                encoding="utf-8",
            )
            os.chmod(shim_tar, 0o755)
            path = str(shim) + os.pathsep + os.environ.get("PATH", "")
            with patch.dict(os.environ, {"PATH": path}):
                with self.assertRaises(LoopError) as held:
                    loop.extract_trusted_harness(repo, root, 0.3)
            self.assertTrue(held.exception.timeout)
            # The bounded child (1.0s) may only have been killed: give it
            # the chance to prove it survived, then check it did not.
            time.sleep(1.2)
            self.assertFalse(marker.exists())

    def test_harness_python_never_launches_without_time(self) -> None:
        with tempfile.TemporaryDirectory() as raw:
            root = Path(raw)
            harness_dir = root / "harness"
            (harness_dir / "scripts" / "cost").mkdir(parents=True)

            def slow_extract(slot_arg, workdir, budget):
                time.sleep(0.05)
                return harness_dir

            def explode(argv, cwd, timeout, env=None):
                raise AssertionError("harness python launched without time")

            out = root / "out.json"
            with patch.object(loop, "extract_trusted_harness", side_effect=slow_extract), \
                patch.object(loop, "run_command", side_effect=explode):
                result = loop.run_measure(
                    root / "slot", root / "bin", out,
                    root / "work", root / "parameters.json", 0.01,
                )
            self.assertTrue(result["timeout"])
            self.assertEqual(result["returncode"], 124)
            self.assertIn("exhausted before measurement", result["tail"])
            self.assertIsNone(result["rows_path"])


if __name__ == "__main__":
    unittest.main()
