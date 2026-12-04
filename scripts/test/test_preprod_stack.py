import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "midnight"))
from preprod_stack import GENESIS, StackError, same_block_hash, write_file


class PreprodStateControls(unittest.TestCase):
    def test_real_rpc_and_indexer_hash_formats_match(self):
        self.assertTrue(same_block_hash(GENESIS, GENESIS[2:]))
        self.assertTrue(same_block_hash(GENESIS, GENESIS[2:].upper()))

    def test_missing_malformed_or_different_hashes_never_match(self):
        for left, right in [(None, None), ("", ""), ("aa", "0xaa"),
                            (GENESIS, "0" * 64), (GENESIS, "z" * 64)]:
            with self.subTest(left=left, right=right):
                self.assertFalse(same_block_hash(left, right))

    def test_operator_edits_are_preserved(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "compose.json"
            write_file(path, b"original")
            path.write_bytes(b"operator edit")
            with self.assertRaises(StackError):
                write_file(path, b"replacement")
            self.assertEqual(path.read_bytes(), b"operator edit")

    def test_secret_is_stable_and_symlink_target_is_untouched(self):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory) / "secret"
            write_file(path, b"existing", secret=True)
            write_file(path, b"new", secret=True)
            self.assertEqual(path.read_bytes(), b"existing")
            link = Path(directory) / "link"
            link.symlink_to(path)
            with self.assertRaises(StackError):
                write_file(link, b"replacement", secret=True)
            self.assertEqual(path.read_bytes(), b"existing")


if __name__ == "__main__":
    unittest.main()
