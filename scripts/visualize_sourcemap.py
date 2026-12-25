#!/usr/bin/env python3
"""
Visualize sourcemap mappings to help with manual adjustment.
Usage: python3 visualize_sourcemap.py <sourcemap.json>
"""

import json
import sys
from typing import List, Optional, Tuple

# A decoded segment: (generated_line, generated_column, source_index,
# original_line, original_column, name_index). Source fields are
# None for unmapped (1-field) segments.
Segment = Tuple[int, int, Optional[int], Optional[int], Optional[int], Optional[int]]


def decode_vlq(encoded: str) -> List[int]:
    """Decode a Base64 VLQ encoded string into integers."""
    BASE64_CHARS = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    VLQ_BASE_SHIFT = 5
    VLQ_BASE = 1 << VLQ_BASE_SHIFT
    VLQ_BASE_MASK = VLQ_BASE - 1
    VLQ_CONTINUATION_BIT = VLQ_BASE

    values = []
    i = 0

    while i < len(encoded):
        result = 0
        shift = 0
        continuation = True

        while continuation and i < len(encoded):
            digit = BASE64_CHARS.index(encoded[i])
            i += 1

            continuation = (digit & VLQ_CONTINUATION_BIT) != 0
            digit &= VLQ_BASE_MASK
            result += digit << shift
            shift += VLQ_BASE_SHIFT

        # Convert from VLQ signed format
        if result & 1:
            result = -((result >> 1))
        else:
            result = result >> 1

        values.append(result)

    return values


def parse_mappings(mappings: str) -> List[List[Tuple[int, ...]]]:
    """Parse the mappings string into per-generated-line raw segments."""
    lines = mappings.split(';')
    parsed_lines = []

    for line in lines:
        if not line:
            parsed_lines.append([])
            continue

        segments = line.split(',')
        parsed_segments = []

        for segment in segments:
            if segment:
                values = decode_vlq(segment)
                parsed_segments.append(tuple(values))

        parsed_lines.append(parsed_segments)

    return parsed_lines


def decode_segments(mappings: str) -> List[Segment]:
    """Decode mappings to absolute segments (Source Map v3 rules).

    R2 fix (column-only resets): the generated column resets to 0 at
    *every* new generated line — including after empty lines — while
    source index/line/column and name index stay relative to the
    previous segment across the whole mapping (so a same-line
    backward column jump is a negative source-column delta, preserved
    here). The old loop only reset the generated column when the
    line had segments and printed stale source positions for
    unmapped 1-field segments.
    """
    decoded: List[Segment] = []
    source_idx = 0
    source_line = 0
    source_col = 0
    name_idx = 0
    for gen_line, line_segments in enumerate(parse_mappings(mappings)):
        gen_col = 0  # reset for every generated line, empty or not
        for segment in line_segments:
            if len(segment) not in (1, 4, 5):
                raise ValueError(
                    f"generated line {gen_line}: segment has {len(segment)} fields"
                )
            gen_col += segment[0]
            if len(segment) == 1:
                decoded.append((gen_line, gen_col, None, None, None, None))
                continue
            source_idx += segment[1]
            source_line += segment[2]
            source_col += segment[3]
            seg_name: Optional[int] = None
            if len(segment) == 5:
                name_idx += segment[4]
                seg_name = name_idx
            decoded.append(
                (gen_line, gen_col, source_idx, source_line, source_col, seg_name)
            )
    return decoded


def main():
    if len(sys.argv) != 2:
        print("Usage: python3 visualize_sourcemap.py <sourcemap.json>")
        sys.exit(1)

    with open(sys.argv[1], 'r') as f:
        sourcemap = json.load(f)

    print(f"Sourcemap for: {sourcemap['file']}")
    print(f"Source file: {sourcemap['sources'][0] if sourcemap['sources'] else 'None'}")
    print(f"Names: {', '.join(sourcemap.get('names', []))}")
    print("\nMappings breakdown:")
    print("-" * 80)

    names = sourcemap.get('names', [])
    current_line: Optional[int] = None
    for gen_line, gen_col, _src, src_line, src_col, name_idx in decode_segments(sourcemap['mappings']):
        if gen_line != current_line:
            print(f"\nGenerated line {gen_line + 1}:")
            current_line = gen_line
        if src_line is None:
            print(f"  Col {gen_col}: (unmapped segment)")
        elif name_idx is not None:
            name = names[name_idx] if name_idx < len(names) else '?'
            print(f"  Col {gen_col}: Source L{src_line + 1}:C{src_col + 1} (name: {name})")
        else:
            print(f"  Col {gen_col}: Source L{src_line + 1}:C{src_col + 1}")


if __name__ == "__main__":
    main()
