#!/usr/bin/env python3
"""Audit pretty Source Map v3 candidates before accepting new goldens.

The candidate map may change generated coordinates and delta ordering. It must
not change any other JSON field, segment count, original source/name
provenance, or the pretty UPLC bytes. Candidate generated coordinates must be
monotone on each line and lie within the exact emitted document.
"""

from __future__ import annotations

import argparse
from collections import Counter, defaultdict
import json
from pathlib import Path
import tempfile
from typing import Any, Iterable, Optional, Tuple


BASE64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
BASE64_INDEX = {character: index for index, character in enumerate(BASE64)}


class AuditError(ValueError):
    pass


# These two fixtures were generated from preprocessed line numbers.  Their
# accepted candidates must move every old provenance tuple to the exact
# physical source site.  All other fixtures retain provenance byte-for-byte.
PROVENANCE_REPAIRS: dict[
    str, dict[tuple[str, int, int], tuple[str, int, int]]
] = {
    "test_copy_suppressing": {
        (
            "test/golden/sourcemaps/test_copy_suppressing/"
            "test_copy_suppressing.cabol",
            19,
            10,
        ): (
            "test/golden/sourcemaps/test_copy_suppressing/"
            "test_copy_suppressing.cabol",
            18,
            10,
        ),  # SCRIPT-INFO, before COPY inserted three lines
        (
            "test/golden/sourcemaps/test_copy_suppressing/"
            "test_copy_suppressing.cabol",
            25,
            7,
        ): (
            "test/golden/sourcemaps/test_copy_suppressing/"
            "test_copy_suppressing.cabol",
            24,
            7,
        ),  # MAIN-LOGIC, after SUPPRESS removed two lines
    },
    "test_replace_directive": {
        (
            "test/golden/sourcemaps/test_replace_directive/"
            "test_replace_directive.cabol",
            24,
            10,
        ): (
            "test/golden/sourcemaps/test_replace_directive/"
            "test_replace_directive.cabol",
            27,
            10,
        ),  # SCRIPT-INFO, after removed REPLACE directives
        (
            "test/golden/sourcemaps/test_replace_directive/"
            "test_replace_directive.cabol",
            29,
            7,
        ): (
            "test/golden/sourcemaps/test_replace_directive/"
            "test_replace_directive.cabol",
            32,
            7,
        ),  # MAIN-LOGIC
        (
            "test/golden/sourcemaps/test_replace_directive/"
            "test_replace_directive.cabol",
            31,
            11,
        ): (
            "test/golden/sourcemaps/test_replace_directive/"
            "test_replace_directive.cabol",
            34,
            11,
        ),  # MOVE / WS-TEST-VALUE use site
    },
}


def load_strict_json(path: Path) -> dict[str, Any]:
    def reject_duplicates(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
        result: dict[str, Any] = {}
        for key, value in pairs:
            if key in result:
                raise AuditError(f"{path}: duplicate JSON key {key!r}")
            result[key] = value
        return result

    try:
        value = json.loads(path.read_text(), object_pairs_hook=reject_duplicates)
    except (OSError, UnicodeError, json.JSONDecodeError) as error:
        raise AuditError(f"{path}: invalid JSON: {error}") from error
    if not isinstance(value, dict):
        raise AuditError(f"{path}: top-level JSON value must be an object")
    return value


def decode_vlq(segment: str) -> list[int]:
    values: list[int] = []
    value = 0
    shift = 0
    for character in segment:
        try:
            digit = BASE64_INDEX[character]
        except KeyError as error:
            raise AuditError(f"invalid base64-VLQ character {character!r}") from error
        value |= (digit & 31) << shift
        if digit & 32:
            shift += 5
        else:
            magnitude = value >> 1
            values.append(-magnitude if value & 1 else magnitude)
            value = 0
            shift = 0
    if shift:
        raise AuditError("unterminated base64-VLQ value")
    return values


Segment = Tuple[
    int,
    int,
    Optional[str],
    Optional[int],
    Optional[int],
    Optional[str],
]


def decode_mappings(document: dict[str, Any]) -> list[Segment]:
    try:
        mappings = document["mappings"]
        sources = document["sources"]
        names = document["names"]
    except KeyError as error:
        raise AuditError(f"missing Source Map v3 field {error.args[0]!r}") from error
    if not isinstance(mappings, str) or not isinstance(sources, list) or not isinstance(names, list):
        raise AuditError("mappings must be a string; sources and names must be arrays")

    decoded: list[Segment] = []
    source_index = original_line = original_column = name_index = 0
    for generated_line, encoded_line in enumerate(mappings.split(";")):
        generated_column = 0
        encoded_segments = encoded_line.split(",") if encoded_line else []
        for encoded_segment in encoded_segments:
            values = decode_vlq(encoded_segment)
            if len(values) not in (1, 4, 5):
                raise AuditError(
                    f"generated line {generated_line}: segment has {len(values)} fields"
                )
            generated_column += values[0]
            if len(values) == 1:
                decoded.append(
                    (generated_line, generated_column, None, None, None, None)
                )
                continue

            source_index += values[1]
            original_line += values[2]
            original_column += values[3]
            if not 0 <= source_index < len(sources):
                raise AuditError(f"source index {source_index} is out of range")
            name: str | None = None
            if len(values) == 5:
                name_index += values[4]
                if not 0 <= name_index < len(names):
                    raise AuditError(f"name index {name_index} is out of range")
                name = names[name_index]
            decoded.append(
                (
                    generated_line,
                    generated_column,
                    sources[source_index],
                    original_line,
                    original_column,
                    name,
                )
            )
    return decoded


def provenance(segments: Iterable[Segment]) -> Counter[tuple[Any, ...]]:
    return Counter(segment[2:] for segment in segments)


def expected_provenance(
    fixture: str, golden_segments: Iterable[Segment]
) -> Counter[tuple[Any, ...]]:
    repairs = PROVENANCE_REPAIRS.get(fixture, {})
    expected: Counter[tuple[Any, ...]] = Counter()
    for _, _, source, line, column, name in golden_segments:
        if source is not None and line is not None and column is not None:
            source, line, column = repairs.get(
                (source, line, column), (source, line, column)
            )
        expected[(source, line, column, name)] += 1
    return expected


def validate_provenance(
    path: Path,
    fixture: str,
    candidate_segments: Iterable[Segment],
    golden_segments: Iterable[Segment],
) -> None:
    actual = provenance(candidate_segments)
    expected = expected_provenance(fixture, golden_segments)
    if actual != expected:
        missing = expected - actual
        unexpected = actual - expected
        raise AuditError(
            f"{path}: original source/name provenance differs from the exact "
            f"physical-source repair (missing={sum(missing.values())}, "
            f"unexpected={sum(unexpected.values())})"
        )


def validate_original_positions(path: Path, segments: Iterable[Segment]) -> None:
    source_lines: dict[str, list[bytes]] = {}
    for _, _, source, line, column, _ in segments:
        if source is None:
            continue
        if line is None or column is None:
            raise AuditError(f"{path}: sourced segment has missing origin coordinates")
        if source not in source_lines:
            source_path = Path(source)
            if not source_path.is_file():
                raise AuditError(f"{path}: mapped source does not exist: {source}")
            source_lines[source] = source_path.read_bytes().split(b"\n")
        lines = source_lines[source]
        if not 0 <= line < len(lines):
            raise AuditError(f"{path}: original line {line} is outside {source}")
        if not 0 <= column < len(lines[line]):
            raise AuditError(
                f"{path}: original {line}:{column} is outside {source} line length "
                f"{len(lines[line])}"
            )
        source_byte = lines[line][column]
        if source_byte in b" \t\r\f\v":
            raise AuditError(
                f"{path}: original {line}:{column} points to whitespace in {source}"
            )
        if source_byte & 0xC0 == 0x80:
            raise AuditError(
                f"{path}: original {line}:{column} points inside a UTF-8 code point "
                f"in {source}"
            )


def validate_generated_positions(path: Path, segments: list[Segment], text: bytes) -> int:
    line_bytes = text.split(b"\n")
    columns_by_line: dict[int, list[int]] = defaultdict(list)
    for generated_line, generated_column, *_ in segments:
        if generated_line >= len(line_bytes):
            raise AuditError(
                f"{path}: generated line {generated_line} is absent from emitted UPLC"
            )
        if generated_column < 0 or generated_column > len(line_bytes[generated_line]):
            raise AuditError(
                f"{path}: generated {generated_line}:{generated_column} is outside "
                f"line length {len(line_bytes[generated_line])}"
            )
        columns_by_line[generated_line].append(generated_column)
    for generated_line, columns in columns_by_line.items():
        if columns != sorted(columns):
            raise AuditError(
                f"{path}: generated columns on line {generated_line} are not monotone"
            )
    # DEF-G-11: every out-of-order column list raises above, so there is no
    # count left to report; the old `return sum(...)` was always 0 and the
    # caller discards the value.
    return 0


def compare_candidate(candidate_map: Path) -> tuple[int, int]:
    golden_map = Path(f"{candidate_map}.golden")
    candidate_uplc = Path(str(candidate_map)[: -len(".map")])
    golden_uplc = Path(f"{candidate_uplc}.golden")
    for required in (golden_map, candidate_uplc, golden_uplc):
        if not required.is_file():
            raise AuditError(f"{candidate_map}: missing required peer {required}")

    candidate = load_strict_json(candidate_map)
    golden = load_strict_json(golden_map)
    changed_fields = sorted(
        key
        for key in candidate.keys() | golden.keys()
        if candidate.get(key) != golden.get(key)
    )
    if changed_fields != ["mappings"]:
        raise AuditError(
            f"{candidate_map}: expected only mappings to change; got {changed_fields}"
        )

    emitted = candidate_uplc.read_bytes()
    expected_emitted = golden_uplc.read_bytes()
    if emitted != expected_emitted:
        raise AuditError(f"{candidate_uplc}: pretty UPLC differs from immutable golden")

    candidate_segments = decode_mappings(candidate)
    golden_segments = decode_mappings(golden)
    if len(candidate_segments) != len(golden_segments):
        raise AuditError(
            f"{candidate_map}: segment count changed from {len(golden_segments)} "
            f"to {len(candidate_segments)}"
        )
    validate_provenance(
        candidate_map, candidate_map.parent.name, candidate_segments, golden_segments
    )
    validate_original_positions(candidate_map, candidate_segments)

    validate_generated_positions(candidate_map, candidate_segments, emitted)
    old_columns: dict[int, list[int]] = defaultdict(list)
    for generated_line, generated_column, *_ in golden_segments:
        old_columns[generated_line].append(generated_column)
    old_nonmonotone = sum(
        columns != sorted(columns) for columns in old_columns.values()
    )
    return len(candidate_segments), old_nonmonotone


def audit(root: Path, require_changes: bool) -> tuple[int, int, int]:
    candidates = []
    for candidate in sorted(root.rglob("*.pretty.uplc.map")):
        golden = Path(f"{candidate}.golden")
        if golden.is_file() and candidate.read_bytes() != golden.read_bytes():
            candidates.append(candidate)
    if require_changes and not candidates:
        raise AuditError(f"{root}: no changed pretty source-map candidates found")

    segment_count = 0
    old_nonmonotone = 0
    for candidate in candidates:
        segments, nonmonotone = compare_candidate(candidate)
        segment_count += segments
        old_nonmonotone += nonmonotone
    return len(candidates), segment_count, old_nonmonotone


def encode_vlq(value: int) -> str:
    encoded = ((-value) << 1 | 1) if value < 0 else value << 1
    result = []
    while True:
        digit = encoded & 31
        encoded >>= 5
        if encoded:
            digit |= 32
        result.append(BASE64[digit])
        if not encoded:
            return "".join(result)


def encode_test_segments(segments: list[tuple[int, int, int, int, int]]) -> str:
    previous_source = previous_line = previous_column = previous_name = 0
    lines: list[list[str]] = [[]]
    previous_generated = 0
    current_line = 0
    for generated_line, generated_column, original_line, original_column, name in segments:
        while current_line < generated_line:
            lines.append([])
            current_line += 1
            previous_generated = 0
        values = [
            generated_column - previous_generated,
            -previous_source,
            original_line - previous_line,
            original_column - previous_column,
            name - previous_name,
        ]
        lines[-1].append("".join(encode_vlq(value) for value in values))
        previous_generated = generated_column
        previous_source = 0
        previous_line = original_line
        previous_column = original_column
        previous_name = name
    return ";".join(",".join(line) for line in lines)


def self_test() -> None:
    with tempfile.TemporaryDirectory(prefix="cabol-map-audit-") as directory:
        root = Path(directory)
        fixture = root / "tiny"
        fixture.mkdir()
        candidate_map = fixture / "tiny.pretty.uplc.map"
        candidate_uplc = fixture / "tiny.pretty.uplc"
        candidate_uplc.write_bytes(b"abc\n")
        Path(f"{candidate_uplc}.golden").write_bytes(b"abc\n")
        source = fixture / "tiny.cabol"
        source.write_text(" ab\n  cd\n")
        base = {
            "version": 3,
            "file": "tiny.pretty.uplc",
            "sourceRoot": "",
            "sources": [str(source)],
            "names": ["x"],
        }
        golden = dict(base)
        golden["mappings"] = encode_test_segments([(0, 3, 1, 2, 0), (0, 0, 0, 1, 0)])
        candidate = dict(base)
        candidate["mappings"] = encode_test_segments([(0, 0, 0, 1, 0), (0, 3, 1, 2, 0)])
        Path(f"{candidate_map}.golden").write_text(json.dumps(golden))
        candidate_map.write_text(json.dumps(candidate))
        assert audit(root, True) == (1, 2, 1)

        bad = dict(candidate)
        bad["file"] = "other.uplc"
        candidate_map.write_text(json.dumps(bad))
        try:
            audit(root, True)
        except AuditError as error:
            assert "only mappings" in str(error)
        else:
            raise AssertionError("non-mappings field mutant passed")

        bad = dict(candidate)
        bad["mappings"] = encode_test_segments([(0, 0, 2, 1, 0), (0, 3, 1, 2, 0)])
        candidate_map.write_text(json.dumps(bad))
        try:
            audit(root, True)
        except AuditError as error:
            assert "provenance" in str(error)
        else:
            raise AssertionError("provenance mutant passed")

        bad = dict(candidate)
        bad["mappings"] = encode_test_segments([(0, 2, 1, 2, 0), (0, 0, 0, 1, 0)])
        candidate_map.write_text(json.dumps(bad))
        try:
            audit(root, True)
        except AuditError as error:
            assert "monotone" in str(error)
        else:
            raise AssertionError("non-monotone candidate passed")

        main_source = (
            "test/golden/sourcemaps/test_copy_suppressing/"
            "test_copy_suppressing.cabol"
        )
        golden_segments = [(0, 0, main_source, 19, 10, "x")]
        repaired_segments = [(0, 0, main_source, 18, 10, "x")]
        validate_provenance(
            candidate_map, "test_copy_suppressing", repaired_segments, golden_segments
        )
        for label, mutant in (
            ("missing origin", [(0, 0, None, None, None, None)]),
            ("wrong source", [(0, 0, "copybook.cpy", 18, 10, "x")]),
            ("shifted coordinate", [(0, 0, main_source, 18, 11, "x")]),
        ):
            try:
                validate_provenance(
                    candidate_map, "test_copy_suppressing", mutant, golden_segments
                )
            except AuditError:
                pass
            else:
                raise AssertionError(f"{label} provenance mutant passed")

        # A repair is source-qualified.  A copybook can have the same line and
        # byte column as the main file without inheriting the main-file move.
        copy_source = "copybooks/colliding_site.cpy"
        collision_golden = [
            (0, 0, main_source, 19, 10, "main"),
            (0, 1, copy_source, 19, 10, "copy"),
        ]
        collision_repaired = [
            (0, 0, main_source, 18, 10, "main"),
            (0, 1, copy_source, 19, 10, "copy"),
        ]
        validate_provenance(
            candidate_map,
            "test_copy_suppressing",
            collision_repaired,
            collision_golden,
        )
        collision_mutant = [
            (0, 0, main_source, 18, 10, "main"),
            (0, 1, copy_source, 18, 10, "copy"),
        ]
        try:
            validate_provenance(
                candidate_map,
                "test_copy_suppressing",
                collision_mutant,
                collision_golden,
            )
        except AuditError:
            pass
        else:
            raise AssertionError("source-collision repair mutant passed")

        # Source Map v3 columns are byte offsets.  The ASCII x starts at byte
        # column two even though it is the second Unicode code point.
        utf8_source = fixture / "utf8.cabol"
        utf8_source.write_bytes("\u00e9x\n".encode("utf-8"))
        validate_original_positions(
            candidate_map,
            [(0, 0, str(utf8_source), 0, 2, "utf8-byte-column")],
        )
        try:
            validate_original_positions(
                candidate_map,
                [(0, 0, str(utf8_source), 0, 1, "utf8-shifted-column")],
            )
        except AuditError as error:
            assert "inside a UTF-8 code point" in str(error)
        else:
            raise AssertionError("UTF-8 continuation-byte column mutant passed")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--root", type=Path, default=Path("test/golden/sourcemaps")
    )
    parser.add_argument("--require-changes", action="store_true")
    parser.add_argument("--self-test", action="store_true")
    args = parser.parse_args()
    try:
        if args.self_test:
            self_test()
            print("self-test: PASS")
        files, segments, old_nonmonotone = audit(args.root, args.require_changes)
    except (AuditError, OSError) as error:
        print(f"source-map candidate audit: FAIL: {error}")
        return 1
    print(
        "source-map candidate audit: PASS: "
        f"files={files} segments={segments} "
        f"old_nonmonotone_lines={old_nonmonotone}"
    )
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
