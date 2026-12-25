#!/usr/bin/env python3
"""R2 sourcemap-viz pins: generated-column reset at every new line
(including after empty lines), negative source-column deltas on the
same source line (column-only resets), and unmapped segments."""

import importlib.util
import unittest
from pathlib import Path

_here = Path(__file__).resolve().parent
_spec = importlib.util.spec_from_file_location(
    "visualize_sourcemap", _here / "visualize_sourcemap.py"
)
viz = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(viz)


def encode_vlq_value(v: int) -> str:
    chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
    shifted = (abs(v) << 1) | (1 if v < 0 else 0)
    out = []
    while True:
        digit = shifted & 31
        shifted >>= 5
        if shifted:
            out.append(chars[digit | 32])
        else:
            out.append(chars[digit])
            break
    return "".join(out)


def seg(*values: int) -> str:
    return "".join(encode_vlq_value(v) for v in values)


class TestDecodeSegments(unittest.TestCase):
    def test_generated_column_resets_each_line(self):
        # Line0: col0 src(0,0,0); col5 src(0,0,5). Line1 (after an
        # empty line2): delta col counts from 0 again, source line +1.
        mappings = ";".join([
            ",".join([seg(0, 0, 0, 0), seg(5, 0, 0, 5)]),
            "",
            seg(2, 0, 1, -5),  # gen col 2 (reset), src line +1, col -5
        ])
        segs = viz.decode_segments(mappings)
        self.assertEqual(segs[0], (0, 0, 0, 0, 0, None))
        self.assertEqual(segs[1], (0, 5, 0, 0, 5, None))
        # Column-only reset on same source line: 5 -> 0 via delta -5.
        self.assertEqual(segs[2], (2, 2, 0, 1, 0, None))

    def test_unmapped_segment_has_no_source(self):
        mappings = ",".join([seg(0, 0, 0, 0), seg(3)])
        segs = viz.decode_segments(mappings)
        self.assertEqual(segs[1], (0, 3, None, None, None, None))

    def test_name_index_relative(self):
        mappings = seg(0, 0, 0, 0, 1)
        segs = viz.decode_segments(mappings)
        self.assertEqual(segs[0][5], 1)


if __name__ == "__main__":
    unittest.main()
