#!/usr/bin/env python3
"""Pin every byte emitted for the 24-case Blaster corpus."""

from __future__ import annotations

import argparse
import concurrent.futures
import hashlib
import os
import re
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


def tree_sha256(root: Path) -> str:
    digest = hashlib.sha256(DOMAIN)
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
    if not files:
        fail(f"generated tree is empty: {root}")
    for path in files:
        relative = path.relative_to(root).as_posix().encode("utf-8")
        content = path.read_bytes()
        add_part(digest, relative)
        add_part(digest, content)
    return digest.hexdigest()


def generate(cabol: Path, row: tuple[str, str]) -> tuple[str, str]:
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
        return label, tree_sha256(project)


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
    args = parser.parse_args()
    if args.jobs < 1 or args.jobs > 24:
        fail("--jobs must be between 1 and 24")

    rows = mappings()
    cabol = cabol_executable()
    with concurrent.futures.ThreadPoolExecutor(max_workers=args.jobs) as pool:
        generated = dict(pool.map(lambda row: generate(cabol, row), rows))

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
