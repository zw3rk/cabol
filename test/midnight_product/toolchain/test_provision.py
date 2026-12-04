"""Check argv-only provisioning and fail-closed command handling without Nix."""
import os
from pathlib import Path
import subprocess
import tempfile
import unittest

SCRIPT = Path(__file__).resolve().parents[3] / "scripts/midnight/provision-tools.sh"


class ProvisionTests(unittest.TestCase):
    def test_literal_path_and_bounded_nix_arguments(self):
        with tempfile.TemporaryDirectory(prefix="midnight tools ; ") as temp:
            root = Path(temp)
            fake_nix = root / "nix"
            argv_file = root / "argv"
            fake_nix.write_text(
                '#!/bin/sh\nprintf "%s\\n" "$@" > "$CABOL_TEST_ARGV"\n'
                'printf "/nix/store/test-midnight-tools\\n"\n'
            )
            fake_nix.chmod(0o700)
            env = dict(os.environ, PATH=f"{root}:{os.environ['PATH']}",
                       CABOL_TEST_ARGV=str(argv_file))
            flake = str(root / "flake $(literal); with spaces")
            result = subprocess.run([str(SCRIPT), flake], env=env,
                                    capture_output=True, text=True, timeout=10)
            self.assertEqual(result.returncode, 0, result.stderr)
            self.assertEqual(result.stdout, "/nix/store/test-midnight-tools\n")
            self.assertEqual(argv_file.read_text().splitlines(), [
                "build", flake + "#midnight-tools", "--no-link",
                "--print-out-paths", "--max-jobs", "1", "--timeout", "600",
            ])
            fake_nix.write_text('#!/bin/sh\nexit 17\n')
            result = subprocess.run([str(SCRIPT), flake], env=env,
                                    capture_output=True, text=True, timeout=10)
            self.assertEqual(result.returncode, 17)
            self.assertEqual(result.stdout, "")

    def test_unexpected_arguments(self):
        result = subprocess.run([str(SCRIPT), "a", "b"], capture_output=True,
                                text=True, timeout=10)
        self.assertEqual(result.returncode, 2)
        self.assertEqual(result.stdout, "")


if __name__ == "__main__":
    unittest.main()
