"""The mutation generator is deterministic and visits every field."""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from cost import contexts


class MutationTest(unittest.TestCase):
    def test_order_and_kinds_on_a_small_tree(self) -> None:
        tree = contexts.Constr(0, (contexts.Integer(1), contexts.Bytes(b"\x0f")))
        names = [name for name, _ in contexts.mutate(tree, max_depth=1)]
        self.assertEqual(
            names,
            [
                "root:wrong_kind",
                "root:wrong_tag",
                "root:missing_field",
                "root:extra_field",
                "root.0:wrong_kind",
                "root.0:off_by_one",
                "root.1:wrong_kind",
                "root.1:flipped_byte",
            ],
        )
        by_name = dict(contexts.mutate(tree, max_depth=1))
        self.assertEqual(by_name["root.0:off_by_one"].fields[0].value, 2)
        self.assertEqual(by_name["root.1:flipped_byte"].fields[1].value, bytes([0x0E]))
        self.assertIsInstance(by_name["root:wrong_kind"], contexts.Integer)
        self.assertEqual(by_name["root:wrong_tag"].tag, 1)
        self.assertEqual(len(by_name["root:missing_field"].fields), 1)
        self.assertEqual(len(by_name["root:extra_field"].fields), 3)

    def test_list_and_map_fields(self) -> None:
        tree = contexts.List((contexts.Map(((contexts.Bytes(b"k"), contexts.Integer(2)),)),))
        by_name = dict(contexts.mutate(tree, max_depth=2))
        self.assertIn("root:extra_field", by_name)
        self.assertIn("root[0]:missing_field", by_name)
        self.assertIn("root[0][0].key:flipped_byte", by_name)
        self.assertIn("root[0][0].value:off_by_one", by_name)
        self.assertEqual(by_name["root[0][0].value:off_by_one"].items[0].pairs[0][1].value, 3)

    def test_every_node_within_the_bound_is_mutated(self) -> None:
        tree = contexts.Constr(
            0,
            (
                contexts.Integer(3),
                contexts.Bytes(b"ab"),
                contexts.List((contexts.Integer(1),)),
                contexts.Map(((contexts.Bytes(b"k"), contexts.Integer(2)),)),
                contexts.Constr(1, ()),
            ),
        )
        depth = 2
        mutated = contexts.mutate(tree, max_depth=depth)
        self.assertEqual(mutated, contexts.mutate(tree, max_depth=depth))
        paths = {name.rsplit(":", 1)[0] for name, _ in mutated}
        self.assertEqual(paths, set(contexts.node_paths(tree, max_depth=depth)))
        for path in contexts.node_paths(tree, max_depth=depth):
            self.assertIn(f"{path}:wrong_kind", paths and {name for name, _ in mutated})

    def test_depth_bound_excludes_deeper_nodes(self) -> None:
        tree = contexts.Constr(0, (contexts.Integer(1),))
        names = [name for name, _ in contexts.mutate(tree, max_depth=0)]
        self.assertEqual(
            names,
            ["root:wrong_kind", "root:wrong_tag", "root:missing_field", "root:extra_field"],
        )

    def test_vesting_mutations_are_stable(self) -> None:
        base = contexts.vesting_context()
        first = contexts.mutate(base)
        second = contexts.mutate(base)
        self.assertEqual([name for name, _ in first], [name for name, _ in second])
        self.assertEqual(len(first), len(set(name for name, _ in first)))
        covered = {name.rsplit(":", 1)[0] for name, _ in first}
        self.assertEqual(covered, set(contexts.node_paths(base)))


if __name__ == "__main__":
    unittest.main()
