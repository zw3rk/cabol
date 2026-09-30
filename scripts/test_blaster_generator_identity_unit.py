#!/usr/bin/env python3
"""Unit tests for scripts/test_blaster_generator_identity.py.

Hermetic by design: no cabol binary, no Lake, no nix, no real corpus
generation. All coverage runs on synthetic project trees.
"""

from __future__ import annotations

import importlib.util
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

SCRIPT = Path(__file__).resolve().parent / "test_blaster_generator_identity.py"


def load_identity_module():
    spec = importlib.util.spec_from_file_location(
        "test_blaster_generator_identity_under_test", str(SCRIPT)
    )
    assert spec is not None and spec.loader is not None
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


MOD = load_identity_module()

FILES_BASE = {
    "README.md": b"# generated project\n",
    "lakefile.lean": b"lean_lib CabolBlaster\n",
    "lean-toolchain": b"leanprover/lean4:4.21.0\n",
    "CabolBlaster.lean": b"import CabolBlaster.Theorems\n",
    "CabolBlaster/Theorems.lean": b"theorem demo : True := trivial\n",
}


def write_tree(root: Path, files: dict[str, bytes], order=None) -> None:
    """Materialize a synthetic tree; `order` fixes the file-creation order."""
    for rel in (list(files) if order is None else order):
        target = root / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_bytes(files[rel])


def run_cli(*cli_args: str) -> subprocess.CompletedProcess:
    return subprocess.run(
        [sys.executable, str(SCRIPT), *cli_args],
        text=True,
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
    )


def build_diff_trees(temp: Path) -> tuple[Path, Path]:
    """Two synthetic trees with two added, one removed, one changed file."""
    files_a = dict(FILES_BASE)
    files_a["CabolBlaster/Theorems.lean"] = (
        b"theorem demo : True := trivial\ntheorem old : True := trivial\n"
    )
    files_a["Removed/Obsolete.lean"] = b"-- removed in b\n"
    files_b = dict(FILES_BASE)
    files_b["CabolBlaster/Theorems.lean"] = (
        b"theorem demo : True := trivial\ntheorem new : True := trivial\n"
    )
    files_b["Extra/Later.lean"] = b"-- added in b\n"
    files_b["aaa-added.txt"] = b"added too\n"
    tree_a = temp / "tree-a"
    tree_b = temp / "tree-b"
    write_tree(tree_a, files_a)
    write_tree(tree_b, files_b)
    return tree_a, tree_b


class TreeDigestTests(unittest.TestCase):
    def test_same_content_same_digest_across_roots(self):
        # The digest must not depend on where the tree sits or what the root
        # directory is called (label stability).
        with tempfile.TemporaryDirectory() as temp_a, tempfile.TemporaryDirectory() as temp_b:
            root_a = Path(temp_a) / "project"
            root_b = Path(temp_b) / "totally-different-label"
            write_tree(root_a, FILES_BASE)
            write_tree(root_b, FILES_BASE)
            self.assertEqual(MOD.tree_sha256(root_a), MOD.tree_sha256(root_b))

    def test_path_sorting_makes_insertion_order_irrelevant(self):
        with tempfile.TemporaryDirectory() as temp_a, tempfile.TemporaryDirectory() as temp_b:
            root_a = Path(temp_a) / "tree"
            root_b = Path(temp_b) / "tree"
            write_tree(root_a, FILES_BASE)
            write_tree(root_b, FILES_BASE, order=sorted(FILES_BASE, reverse=True))
            self.assertEqual(MOD.tree_sha256(root_a), MOD.tree_sha256(root_b))

    def test_relative_paths_are_bound_into_the_digest(self):
        # Same multiset of contents under different file names must differ:
        # the digest covers the relative path of every file.
        swapped = dict(FILES_BASE)
        swapped["lakefile.lean"] = FILES_BASE["lean-toolchain"]
        swapped["lean-toolchain"] = FILES_BASE["lakefile.lean"]
        with tempfile.TemporaryDirectory() as temp_a, tempfile.TemporaryDirectory() as temp_b:
            root_a = Path(temp_a) / "tree"
            root_b = Path(temp_b) / "tree"
            write_tree(root_a, FILES_BASE)
            write_tree(root_b, swapped)
            self.assertNotEqual(MOD.tree_sha256(root_a), MOD.tree_sha256(root_b))

    def test_empty_tree_fails(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp) / "empty"
            root.mkdir()
            with self.assertRaises(SystemExit):
                MOD.tree_sha256(root)

    def test_symlink_fails(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp) / "tree"
            write_tree(root, FILES_BASE)
            (root / "link").symlink_to(root / "README.md")
            with self.assertRaises(SystemExit):
                MOD.tree_sha256(root)


class KeepModeTests(unittest.TestCase):
    def test_retain_tree_moves_tree_and_survives_source_deletion(self):
        with tempfile.TemporaryDirectory() as keep_temp:
            keep_root = Path(keep_temp)
            with tempfile.TemporaryDirectory() as gen_temp:
                project = Path(gen_temp) / "project"
                write_tree(project, FILES_BASE)
                digest_before = MOD.tree_sha256(project)
                destination = MOD.retain_tree(project, keep_root, "bank-01")
            # The generation tempdir (and the original tree) is now deleted;
            # the retained copy must survive it byte-for-byte.
            self.assertFalse(project.exists())
            self.assertTrue(destination.is_dir())
            self.assertEqual(destination, keep_root / "bank-01")
            self.assertEqual(MOD.tree_sha256(destination), digest_before)

    def test_retain_tree_refuses_existing_destination(self):
        with tempfile.TemporaryDirectory() as temp:
            keep_root = Path(temp) / "keep"
            project = Path(temp) / "project"
            write_tree(project, FILES_BASE)
            first = MOD.retain_tree(project, keep_root, "bank-01")
            digest_first = MOD.tree_sha256(first)
            with self.assertRaises(SystemExit):
                MOD.retain_tree(project, keep_root, "bank-01")
            self.assertEqual(MOD.tree_sha256(first), digest_first)


class BaselineVerifyTests(unittest.TestCase):
    def test_verify_baseline_trees_match_mismatch_missing(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            write_tree(root / "bank-01", FILES_BASE)
            write_tree(root / "ctf-01", FILES_BASE)
            expected = {
                "bank-01": MOD.tree_sha256(root / "bank-01"),
                "ctf-01": MOD.tree_sha256(root / "ctf-01"),
            }
            results = MOD.verify_baseline_trees(root, expected)
            self.assertEqual(
                [(label, status) for label, status, _ in results],
                [("bank-01", "match"), ("ctf-01", "match")],
            )

            # Negative: a tampered tree is flagged, the intact one is not.
            tampered = root / "ctf-01" / "README.md"
            tampered.write_bytes(tampered.read_bytes() + b"tampered\n")
            statuses = {
                label: status
                for label, status, _ in MOD.verify_baseline_trees(root, expected)
            }
            self.assertEqual(statuses["bank-01"], "match")
            self.assertEqual(statuses["ctf-01"], "mismatch")

            # A missing tree is its own failure status.
            shutil.rmtree(root / "bank-01")
            statuses = {
                label: status
                for label, status, _ in MOD.verify_baseline_trees(root, expected)
            }
            self.assertEqual(statuses["bank-01"], "missing")
            self.assertEqual(statuses["ctf-01"], "mismatch")

    def test_verify_baseline_trees_reports_unreadable_tree_as_mismatch(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            (root / "bank-01").mkdir()  # empty tree: tree_sha256 refuses it
            results = MOD.verify_baseline_trees(root, {"bank-01": "0" * 64})
            self.assertEqual(len(results), 1)
            self.assertEqual(results[0][0], "bank-01")
            self.assertEqual(results[0][1], "mismatch")

    def test_report_baseline_results_exit_codes(self):
        self.assertEqual(MOD.report_baseline_results([("a", "match", "match")]), 0)
        self.assertEqual(
            MOD.report_baseline_results(
                [("a", "match", "match"), ("b", "mismatch", "expected x, got y")]
            ),
            1,
        )
        self.assertEqual(MOD.report_baseline_results([("b", "missing", "gone")]), 1)

    def test_baseline_instructions_mention_revision_and_root(self):
        text = "\n".join(MOD.baseline_instructions("deadbeef", Path("/tmp/trees")))
        self.assertIn("BASELINE RECONSTRUCTION INSTRUCTIONS", text)
        self.assertIn("deadbeef", text)
        self.assertIn("/tmp/trees", text)
        # The script must never claim to run git itself.
        self.assertIn("never runs git", text)


class DiffModeTests(unittest.TestCase):
    def test_tree_diff_names_added_removed_changed_and_is_deterministic(self):
        with tempfile.TemporaryDirectory() as temp:
            tree_a, tree_b = build_diff_trees(Path(temp))
            report_one, identical_one = MOD.tree_diff(tree_a, tree_b)
            report_two, identical_two = MOD.tree_diff(tree_a, tree_b)
            self.assertFalse(identical_one)
            self.assertFalse(identical_two)
            self.assertEqual(report_one, report_two)
            self.assertIn(f"tree_a: {tree_a}", report_one)
            self.assertIn(f"tree_b: {tree_b}", report_one)
            self.assertIn("added: 2", report_one)
            self.assertIn("removed: 1", report_one)
            self.assertIn("changed: 1", report_one)
            # summary lists are path-sorted: Extra < aaa-added (uppercase first)
            self.assertLess(
                report_one.index("  Extra/Later.lean"),
                report_one.index("  aaa-added.txt"),
            )
            self.assertLess(
                report_one.index("added files:"),
                report_one.index("removed files:"),
            )
            self.assertLess(
                report_one.index("removed files:"),
                report_one.index("changed files:"),
            )
            # the unified section is path-sorted across all three kinds
            unified_at = report_one.index("## unified diffs (path-sorted)")
            self.assertLess(
                report_one.index("=== CabolBlaster/Theorems.lean", unified_at),
                report_one.index("=== Extra/Later.lean", unified_at),
            )
            self.assertLess(
                report_one.index("=== Extra/Later.lean", unified_at),
                report_one.index("=== Removed/Obsolete.lean", unified_at),
            )
            # unified headers carry the two tree roots
            self.assertIn(
                f"--- {tree_a / 'CabolBlaster' / 'Theorems.lean'}", report_one
            )
            self.assertIn(
                f"+++ {tree_b / 'CabolBlaster' / 'Theorems.lean'}", report_one
            )
            self.assertIn("--- /dev/null", report_one)
            self.assertIn("+++ /dev/null", report_one)

    def test_tree_diff_identical_trees(self):
        with tempfile.TemporaryDirectory() as temp:
            temp = Path(temp)
            tree_a = temp / "a"
            tree_b = temp / "b"
            write_tree(tree_a, FILES_BASE)
            write_tree(tree_b, FILES_BASE)
            report, identical = MOD.tree_diff(tree_a, tree_b)
            self.assertTrue(identical)
            self.assertIn("added: 0", report)
            self.assertIn("removed: 0", report)
            self.assertIn("changed: 0", report)
            self.assertIn("(trees are identical)", report)


class CliTests(unittest.TestCase):
    def test_cli_baseline_requires_baseline_out(self):
        result = run_cli("--baseline-reconstruct", "abc123")
        self.assertEqual(result.returncode, 2)
        self.assertIn("--baseline-out", result.stderr)

    def test_cli_diff_requires_out(self):
        with tempfile.TemporaryDirectory() as temp:
            tree = Path(temp) / "tree"
            write_tree(tree, FILES_BASE)
            result = run_cli("--diff", str(tree), str(tree))
            self.assertEqual(result.returncode, 2)
            self.assertIn("--out", result.stderr)

    def test_cli_keep_conflicts_with_diff(self):
        with tempfile.TemporaryDirectory() as temp:
            temp = Path(temp)
            tree = temp / "tree"
            write_tree(tree, FILES_BASE)
            result = run_cli(
                "--diff", str(tree), str(tree), "--out", str(temp / "r.txt"),
                "--keep", str(temp / "keep"),
            )
            self.assertEqual(result.returncode, 2)
            self.assertIn("not valid with", result.stderr)

    def test_cli_baseline_negative_and_prints_instructions(self):
        # The synthetic tree cannot match the committed expected digest, so
        # verification must fail non-zero; instructions must still print.
        with tempfile.TemporaryDirectory() as temp:
            trees_root = Path(temp) / "trees"
            write_tree(trees_root / "bank-01", FILES_BASE)
            result = run_cli(
                "--baseline-reconstruct", "fac90154b", "--baseline-out", str(trees_root)
            )
            self.assertEqual(result.returncode, 1)
            self.assertIn("BASELINE RECONSTRUCTION INSTRUCTIONS", result.stdout)
            self.assertIn("fac90154b", result.stdout)
            self.assertIn("FAIL: bank-01", result.stderr)

    def test_cli_diff_writes_deterministic_report_naming_changes(self):
        with tempfile.TemporaryDirectory() as temp:
            temp = Path(temp)
            tree_a, tree_b = build_diff_trees(temp)
            report_one = temp / "reports" / "one.txt"
            result_one = run_cli(
                "--diff", str(tree_a), str(tree_b), "--out", str(report_one)
            )
            self.assertEqual(result_one.returncode, 1)
            report_two = temp / "two.txt"
            result_two = run_cli(
                "--diff", str(tree_a), str(tree_b), "--out", str(report_two)
            )
            self.assertEqual(result_two.returncode, 1)
            self.assertEqual(report_one.read_bytes(), report_two.read_bytes())
            report = report_one.read_text(encoding="utf-8")
            self.assertIn(f"tree_a: {tree_a}", report)
            self.assertIn(f"tree_b: {tree_b}", report)
            self.assertIn("added: 2", report)
            self.assertIn("removed: 1", report)
            self.assertIn("changed: 1", report)

    def test_cli_diff_identical_trees_exits_zero(self):
        with tempfile.TemporaryDirectory() as temp:
            temp = Path(temp)
            tree_a = temp / "a"
            tree_b = temp / "b"
            write_tree(tree_a, FILES_BASE)
            write_tree(tree_b, FILES_BASE)
            report = temp / "r.txt"
            result = run_cli("--diff", str(tree_a), str(tree_b), "--out", str(report))
            self.assertEqual(result.returncode, 0)
            text = report.read_text(encoding="utf-8")
            self.assertIn("added: 0", text)
            self.assertIn("removed: 0", text)
            self.assertIn("changed: 0", text)
            self.assertIn("(trees are identical)", text)


if __name__ == "__main__":
    unittest.main()
