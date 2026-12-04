from __future__ import annotations

import importlib.util
from pathlib import Path
import unittest


SCRIPT = Path(__file__).with_name("check_locked_surface_write_acl.py")
SPEC = importlib.util.spec_from_file_location("check_locked_surface_write_acl", SCRIPT)
if SPEC is None or SPEC.loader is None:
    raise RuntimeError(f"cannot load {SCRIPT}")
acl = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(acl)


class LockedSurfaceWriteAclTest(unittest.TestCase):
    def test_rejects_path_owned_by_two_writers(self) -> None:
        document = {
            "writers": {
                "controller": {"first_package_paths": ["test/family/a.ml"]},
                "cabol": {"first_package_paths": ["test/family/a.ml"]},
            }
        }
        self.assertEqual(
            acl.audit_document(document),
            ["test/family/a.ml: owned by controller and cabol"],
        )

    def test_accepts_distinct_paths(self) -> None:
        document = {
            "writers": {
                "controller": {"first_package_paths": ["src/kernel/a.ml"]},
                "cabol": {"first_package_paths": ["src/parser/a.ml"]},
            }
        }
        self.assertEqual(acl.audit_document(document), [])

    def test_portable_audit_does_not_require_campaign_worktrees(self) -> None:
        writers = {
            writer: {
                "branch": f"campaign/{writer}",
                "worktree": f"/absent/on/another/host/{writer}",
                "first_package_paths": [],
                "new_paths": [],
            }
            for writer in acl.EXPECTED_WRITERS
        }
        document = {"writers": writers}
        self.assertEqual(acl.audit_repository(Path.cwd(), document), [])
        self.assertTrue(
            any(
                "worktree does not exist" in error
                for error in acl.audit_repository(
                    Path.cwd(), document, check_worktrees=True
                )
            )
        )


if __name__ == "__main__":
    unittest.main()
