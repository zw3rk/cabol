#!/usr/bin/env python3
"""Pin every byte emitted for the 24-case Blaster corpus."""

from __future__ import annotations

import argparse
import concurrent.futures
import difflib
import hashlib
import os
import re
import shutil
import struct
import subprocess
import sys
import tempfile
from pathlib import Path


ROOT = Path(__file__).resolve().parent.parent
MAPPINGS = ROOT / "scripts" / "cardano_ctf_mappings.sh"
EXPECTED = ROOT / "test" / "blaster_generator_identity.sha256"
MAPPING_RE = re.compile(
    r"^((?:bank|ctf)-[a-z0-9-]+)\|[^|]+\|([a-z0-9_]+\.cabol)$"
)
DOMAIN = b"cabol.blaster-generator-tree/v1\0"


def fail(message: str) -> "None":
    raise SystemExit(f"FAIL: {message}")


def mappings() -> list[tuple[str, str]]:
    rows = []
    for line in MAPPINGS.read_text(encoding="utf-8").splitlines():
        match = MAPPING_RE.fullmatch(line)
        if match:
            rows.append((match.group(1), match.group(2)))
    if len(rows) != 24:
        fail(f"expected 24 Blaster mappings, got {len(rows)}")
    labels = [label for label, _ in rows]
    if len(set(labels)) != len(labels):
        fail("duplicate Blaster mapping label")
    return rows


def cabol_executable() -> Path:
    override = os.environ.get("CABOL")
    candidates = (
        [Path(override)]
        if override
        else [
            ROOT / "_build" / "default" / "src" / "cabol.exe",
            ROOT / "_build" / "install" / "default" / "bin" / "cabol",
        ]
    )
    for candidate in candidates:
        if candidate.is_file() and os.access(candidate, os.X_OK):
            return candidate.resolve()
    fail("cabol executable not found; run 'dune build src/cabol.exe'")


def add_part(digest: "hashlib._Hash", value: bytes) -> None:
    digest.update(struct.pack(">Q", len(value)))
    digest.update(value)


def tree_files(root: Path) -> list[Path]:
    """Sorted regular files under root; symlinks and non-regular entries fail."""
    paths = sorted(root.rglob("*"), key=lambda path: path.relative_to(root).as_posix())
    files = []
    for path in paths:
        if path.is_symlink():
            fail(f"generated tree contains a symlink: {path}")
        if path.is_dir():
            continue
        if not path.is_file():
            fail(f"generated tree contains a non-regular entry: {path}")
        files.append(path)
    return files


def tree_sha256(root: Path) -> str:
    digest = hashlib.sha256(DOMAIN)
    files = tree_files(root)
    if not files:
        fail(f"generated tree is empty: {root}")
    for path in files:
        relative = path.relative_to(root).as_posix().encode("utf-8")
        content = path.read_bytes()
        add_part(digest, relative)
        add_part(digest, content)
    return digest.hexdigest()


def retain_tree(project: Path, keep_root: Path, label: str) -> Path:
    """Retention mode: move a generated tree to keep_root/<label>/."""
    destination = keep_root / label
    if destination.exists() or destination.is_symlink():
        fail(f"keep destination already exists: {destination}")
    keep_root.mkdir(parents=True, exist_ok=True)
    shutil.move(str(project), str(destination))
    return destination


def generate(
    cabol: Path, row: tuple[str, str], keep_root: "Path | None" = None
) -> tuple[str, str]:
    label, filename = row
    source = Path("test") / "contracts" / filename
    if not (ROOT / source).is_file():
        fail(f"missing Blaster corpus source: {source}")
    with tempfile.TemporaryDirectory(prefix=f"cabol-blaster-{label}-") as temp:
        temporary = Path(temp)
        project = temporary / "project"
        uplc = temporary / f"{Path(filename).stem}.uplc"
        result = subprocess.run(
            [
                str(cabol),
                "compile",
                "-O",
                "3",
                str(source),
                "-o",
                str(uplc),
                "--blaster",
                str(project),
            ],
            cwd=ROOT,
            text=True,
            stdout=subprocess.PIPE,
            stderr=subprocess.PIPE,
        )
        if result.returncode != 0:
            detail = (result.stdout + result.stderr).strip()
            fail(f"{label} generation failed with exit {result.returncode}: {detail}")
        digest = tree_sha256(project)
        if keep_root is not None:
            retain_tree(project, keep_root, label)
        return label, digest


def expected_digests() -> dict[str, str]:
    if not EXPECTED.is_file():
        fail(f"missing expected digest file: {EXPECTED.relative_to(ROOT)}")
    expected = {}
    for number, line in enumerate(EXPECTED.read_text(encoding="ascii").splitlines(), 1):
        if not line or line.startswith("#"):
            continue
        parts = line.split()
        if len(parts) != 2 or not re.fullmatch(r"[0-9a-f]{64}", parts[0]):
            fail(f"invalid expected digest line {number}")
        digest, label = parts
        if label in expected:
            fail(f"duplicate expected digest label: {label}")
        expected[label] = digest
    return expected


def baseline_instructions(revision: str, trees_root: Path) -> list:
    """Printed-only orchestration for baseline reconstruction (no git runs)."""
    return [
        "BASELINE RECONSTRUCTION INSTRUCTIONS",
        f"revision: {revision}",
        f"trees root: {trees_root}",
        "This script never runs git; the controller owns checkout/worktree steps.",
        "1. Create an isolated checkout of this repository at the revision above",
        "   (for example: git worktree add <dir> <revision>) outside this script.",
        "2. In that checkout, build the generator: dune build src/cabol.exe.",
        "3. From that checkout, retain every generated project tree:",
        f"     python3 scripts/test_blaster_generator_identity.py --keep {trees_root}",
        f"   each generated project lands at {trees_root}/<label>.",
        "4. Re-run this command; it verifies every <label> tree against the",
        "   committed expected hashes in test/blaster_generator_identity.sha256",
        "   and exits non-zero on any mismatch.",
    ]


def verify_baseline_trees(trees_root: Path, expected: dict) -> list:
    """Per-label (label, status, detail) verification of provided trees."""
    results = []
    for label in sorted(expected):
        tree = trees_root / label
        if not tree.is_dir():
            results.append((label, "missing", f"missing tree: {tree}"))
            continue
        try:
            actual = tree_sha256(tree)
        except SystemExit as error:
            results.append((label, "mismatch", str(error)))
            continue
        if actual == expected[label]:
            results.append((label, "match", "match"))
        else:
            results.append(
                (label, "mismatch", f"expected {expected[label]}, got {actual}")
            )
    return results


def report_baseline_results(results: list) -> int:
    failures = 0
    for label, status, detail in results:
        if status == "match":
            print(f"OK: {label}: match")
        else:
            print(f"FAIL: {label}: {status}: {detail}", file=sys.stderr)
            failures += 1
    if failures:
        print(
            f"FAIL: baseline reconstruction: {failures}/{len(results)} label(s) failed",
            file=sys.stderr,
        )
        return 1
    print(
        f"OK: {len(results)}/{len(results)} reconstructed baseline trees match "
        "the committed expected hashes"
    )
    return 0


def run_baseline_mode(revision: str, trees_root: Path) -> int:
    for line in baseline_instructions(revision, trees_root):
        print(line)
    return report_baseline_results(verify_baseline_trees(trees_root, expected_digests()))


def _read_text_lines(path: Path) -> list:
    """Decode tolerantly and keep line endings so output stays deterministic."""
    return path.read_bytes().decode("utf-8", errors="surrogateescape").splitlines(
        keepends=True
    )


def tree_diff(tree_a: Path, tree_b: Path) -> tuple:
    """Deterministic file-level diff report of two trees; returns (report, identical)."""
    files_a = {path.relative_to(tree_a).as_posix(): path for path in tree_files(tree_a)}
    files_b = {path.relative_to(tree_b).as_posix(): path for path in tree_files(tree_b)}
    added = sorted(set(files_b) - set(files_a))
    removed = sorted(set(files_a) - set(files_b))
    changed = sorted(
        rel
        for rel in set(files_a) & set(files_b)
        if files_a[rel].read_bytes() != files_b[rel].read_bytes()
    )
    identical = not (added or removed or changed)
    lines = [
        "# blaster generated-tree diff",
        f"tree_a: {tree_a}",
        f"tree_b: {tree_b}",
        "",
        "## summary",
        f"added: {len(added)}",
        f"removed: {len(removed)}",
        f"changed: {len(changed)}",
    ]
    for name, entries in (("added", added), ("removed", removed), ("changed", changed)):
        lines.append(f"{name} files:")
        if entries:
            lines.extend(f"  {rel}" for rel in entries)
        else:
            lines.append("  (none)")
    lines.append("")
    lines.append("## unified diffs (path-sorted)")
    if identical:
        lines.append("(trees are identical)")
    changed_set = set(changed)
    for rel in sorted(set(files_a) | set(files_b)):
        in_a = rel in files_a
        in_b = rel in files_b
        if in_a and in_b and rel not in changed_set:
            continue
        lines.append(f"=== {rel}")
        chunk = "".join(
            difflib.unified_diff(
                _read_text_lines(files_a[rel]) if in_a else [],
                _read_text_lines(files_b[rel]) if in_b else [],
                fromfile=str(tree_a / rel) if in_a else "/dev/null",
                tofile=str(tree_b / rel) if in_b else "/dev/null",
            )
        )
        if chunk and not chunk.endswith("\n"):
            chunk += "\n"
        lines.append(chunk.rstrip("\n"))
    return "\n".join(lines) + "\n", identical


def run_diff_mode(tree_a: Path, tree_b: Path, report_path: Path) -> int:
    if not tree_a.is_dir():
        fail(f"--diff tree is not a directory: {tree_a}")
    if not tree_b.is_dir():
        fail(f"--diff tree is not a directory: {tree_b}")
    report, identical = tree_diff(tree_a, tree_b)
    report_path.parent.mkdir(parents=True, exist_ok=True)
    with open(
        str(report_path), "w", encoding="utf-8", errors="surrogateescape", newline=""
    ) as handle:
        handle.write(report)
    if identical:
        print(f"OK: trees are identical: {tree_a} == {tree_b}")
        print(f"report: {report_path}")
        return 0
    print(f"DIFF: trees differ; report: {report_path}")
    return 1


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument(
        "--emit",
        action="store_true",
        help="print current digest rows instead of comparing them",
    )
    parser.add_argument(
        "--jobs",
        type=int,
        default=int(os.environ.get("BLASTER_GENERATOR_JOBS", "4")),
    )
    parser.add_argument(
        "--keep",
        "--retain",
        dest="keep",
        metavar="DIR",
        type=Path,
        default=None,
        help="retain every generated project tree under DIR as <label>/ "
        "instead of deleting it (identity check semantics unchanged)",
    )
    parser.add_argument(
        "--baseline-reconstruct",
        dest="baseline_reconstruct",
        metavar="REV",
        default=None,
        help="print reconstruction instructions for REV, then verify "
        "controller-provided trees under --baseline-out against the committed "
        "expected hashes (this script never runs git)",
    )
    parser.add_argument(
        "--baseline-out",
        dest="baseline_out",
        metavar="DIR",
        type=Path,
        default=None,
        help="root directory holding reconstructed trees as <label>/ for "
        "--baseline-reconstruct",
    )
    parser.add_argument(
        "--diff",
        dest="diff",
        metavar=("TREE_A", "TREE_B"),
        type=Path,
        nargs=2,
        default=None,
        help="write a file-level diff report of two generated project trees "
        "(requires --out; exit 1 when the trees differ)",
    )
    parser.add_argument(
        "--out",
        dest="out",
        metavar="REPORT",
        type=Path,
        default=None,
        help="report path for --diff",
    )
    args = parser.parse_args()
    if args.jobs < 1 or args.jobs > 24:
        fail("--jobs must be between 1 and 24")

    if args.diff is not None:
        if args.baseline_reconstruct is not None:
            parser.error("--diff and --baseline-reconstruct are mutually exclusive")
        if args.out is None:
            parser.error("--diff requires --out REPORT")
        if args.keep is not None:
            parser.error("--keep is not valid with --diff")
        return run_diff_mode(args.diff[0], args.diff[1], args.out)
    if args.baseline_reconstruct is not None:
        if args.out is not None:
            parser.error("--out is only valid with --diff")
        if args.baseline_out is None:
            parser.error("--baseline-reconstruct requires --baseline-out DIR")
        if args.keep is not None:
            parser.error("--keep is not valid with --baseline-reconstruct")
        revision = args.baseline_reconstruct.strip()
        if not revision:
            parser.error("--baseline-reconstruct requires a non-empty revision")
        return run_baseline_mode(revision, args.baseline_out.resolve())
    if args.out is not None:
        parser.error("--out is only valid with --diff")
    if args.baseline_out is not None:
        parser.error("--baseline-out is only valid with --baseline-reconstruct")

    rows = mappings()
    cabol = cabol_executable()
    keep_root = args.keep.resolve() if args.keep is not None else None
    if keep_root is not None and keep_root.exists() and not keep_root.is_dir():
        fail(f"--keep path is not a directory: {keep_root}")
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.jobs) as pool:
        generated = dict(pool.map(lambda row: generate(cabol, row, keep_root), rows))
    if keep_root is not None:
        for label, _ in rows:
            print(f"kept: {label} -> {keep_root / label}")

    if args.emit:
        for label, _ in rows:
            print(f"{generated[label]}  {label}")
        return 0

    expected = expected_digests()
    labels = {label for label, _ in rows}
    if set(expected) != labels:
        missing = sorted(labels - set(expected))
        extra = sorted(set(expected) - labels)
        fail(f"digest label mismatch: missing={missing}, extra={extra}")
    mismatches = [
        (label, expected[label], generated[label])
        for label, _ in rows
        if expected[label] != generated[label]
    ]
    if mismatches:
        for label, wanted, actual in mismatches:
            print(f"FAIL: {label}: expected {wanted}, got {actual}", file=sys.stderr)
        return 1
    print("OK: 24/24 Blaster generator project trees match byte-for-byte")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
