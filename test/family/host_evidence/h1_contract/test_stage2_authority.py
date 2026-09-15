"""Stage 2 authority controls are independent of any candidate."""
import json
from pathlib import Path
import tempfile
import unittest

from stage2_authority import load_source_authority, PIN
from source_oracle import ROOT, HERE


class SourceAuthorityControls(unittest.TestCase):
    def test_exact_sources_imports_and_compiler_are_authenticated(self):
        authority = load_source_authority(ROOT, PIN, HERE / "stage2_authority.json")
        self.assertEqual(authority.commit, PIN)
        self.assertEqual({item.name for item in authority.imports}, {"Stdlib", "Map", "Set", "String", "Int", "Effect", "List"})
        self.assertTrue(authority.unchanged())

    def test_forged_commit_blob_or_import_digest_is_refused(self):
        original = json.loads((HERE / "stage2_authority.json").read_bytes())
        with tempfile.TemporaryDirectory() as temporary:
            path = Path(temporary) / "authority.json"
            for component in ("commit", "blob", "import"):
                value = json.loads(json.dumps(original))
                if component == "commit": value["pin"]["commit"] = "0" * 40
                elif component == "blob": value["sources"]["scope"]["git_oid"] = "0" * 40
                else: value["imports"]["Stdlib"]["cmi"]["sha256"] = "0" * 64
                path.write_text(json.dumps(value))
                with self.subTest(component=component), self.assertRaisesRegex(ValueError, "AUTHORITY_"):
                    load_source_authority(ROOT, PIN, path)

    def test_every_support_interface_and_source_pin_is_authenticated(self):
        original = json.loads((HERE / "stage2_authority.json").read_bytes())
        with tempfile.TemporaryDirectory() as temporary:
            path = Path(temporary) / "authority.json"
            for name in original["support_units"]:
                for kind in ("mli", "cmi"):
                    value = json.loads(json.dumps(original))
                    value["support_units"][name][kind]["sha256"] = "0" * 64
                    path.write_text(json.dumps(value))
                    with self.subTest(unit=name, kind=kind), self.assertRaisesRegex(ValueError, "^AUTHORITY_INSTALLED_INPUT$"):
                        load_source_authority(ROOT, PIN, path)


if __name__ == "__main__":
    unittest.main()
