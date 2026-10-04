"""Public-only mocks for the isolated OCaml driver; never invoke Dune or Nix."""
import json
import os
from pathlib import Path
import shutil
import signal
import subprocess
import sys
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[3]
WRAPPER = ROOT / "scripts/test/midnight_ocaml_env.sh"
ROLE = "NIX_CC_WRAPPER_TARGET_HOST_arm64_apple_darwin"
PUBLIC = ["PATH", "OCAMLPATH", "CAML_LD_LIBRARY_PATH", "OUNIT_RUNNER",
          "NIX_LDFLAGS", "NIX_CFLAGS_COMPILE"]
EXCLUDED = ["SYNTHETIC_SECRET_TOKEN", "NIX_SECRET_TOKEN", "NIX_DEBUG",
            "NIX_CC_WRAPPER_FLAGS_SET", "NIX_CC_WRAPPER_FLAGS_SET_arm64_apple_darwin",
            "BASH_ENV", "ENV", "HOME", "PYTHONPATH", "MAKEFLAGS"]


class OcamlEnvironment(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory(prefix="cabol public ocaml ")
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.marker = self.root / "must-not-exist"
        self.capture = self.root / "capture.jsonl"
        self.tools = self.root / "tools"
        self.tools.mkdir()
        self.env = {"PATH": str(self.tools) + ":/usr/bin:/bin",
                    "OCAMLPATH": "public compiler path",
                    "CAML_LD_LIBRARY_PATH": "public loader path",
                    "NIX_LDFLAGS": "-L/public/lib -lev",
                    "NIX_CFLAGS_COMPILE": "-I/public/include", ROLE: "1"}

    def run_wrapper(self, *args, additions=None):
        return subprocess.run(["/bin/bash", "-p", str(WRAPPER), *args],
                              env=self.env | (additions or {}), capture_output=True,
                              text=True, timeout=10)

    def inspect_environment(self, additions=None, names=()):
        keys = PUBLIC + EXCLUDED + [ROLE] + list(names)
        code = "import json,os; print(json.dumps({k:os.environ.get(k) for k in " + repr(keys) + "}))"
        result = self.run_wrapper(sys.executable, "-B", "-c", code, additions=additions)
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(result.stderr, "")
        return json.loads(result.stdout)

    def test_preserves_public_flags_and_host_role(self):
        row = self.inspect_environment()
        for key in PUBLIC[:3] + PUBLIC[4:] + [ROLE]:
            self.assertEqual(row[key], self.env[key])
        self.assertEqual(row["OUNIT_RUNNER"], "sequential")

    def test_forces_sequential_runner(self):
        self.assertEqual(self.inspect_environment({"OUNIT_RUNNER": "processes"})["OUNIT_RUNNER"],
                         "sequential")

    def test_accepts_multiple_portable_role_platforms(self):
        roles = {"NIX_CC_WRAPPER_TARGET_BUILD_x86_64_unknown_linux_gnu": "1",
                 "NIX_CC_WRAPPER_TARGET_TARGET_aarch64_linux_musl": "1",
                 "NIX_CC_WRAPPER_TARGET_HOST_x86_64_w64_mingw32": "1"}
        row = self.inspect_environment(roles, roles)
        for key in roles:
            self.assertEqual(row[key], "1")

    def test_missing_or_invalid_role_values_are_excluded(self):
        del self.env[ROLE]
        self.assertIsNone(self.inspect_environment()[ROLE])
        for value in ["", "0", "true", "01", "1 ", "1\n"]:
            with self.subTest(value=value):
                self.assertIsNone(self.inspect_environment({ROLE: value})[ROLE])

    def test_invalid_role_names_are_excluded(self):
        names = ["NIX_CC_WRAPPER_TARGET_OTHER_arm64_apple_darwin",
                 "NIX_CC_WRAPPER_TARGET_HOST_", "NIX_CC_WRAPPER_TARGET_HOST_arm64",
                 "NIX_CC_WRAPPER_TARGET_HOST__apple_darwin",
                 "NIX_CC_WRAPPER_TARGET_HOST_arm64__darwin",
                 "NIX_CC_WRAPPER_TARGET_HOST_arm64_apple_darwin_",
                 "NIX_CC_WRAPPER_TARGET_HOST_arm64-apple-darwin"]
        row = self.inspect_environment(dict.fromkeys(names, "1"), names)
        for key in names:
            self.assertIsNone(row[key], key)

    def test_unrelated_and_wrapper_control_values_are_excluded(self):
        row = self.inspect_environment(dict.fromkeys(EXCLUDED, "synthetic fixture only"))
        for key in EXCLUDED:
            self.assertIsNone(row[key], key)

    def test_flags_paths_and_argv_are_literal(self):
        literal = " spaces 'quotes' \"double\" $HOME $(touch '" + str(self.marker) + "') `touch '" + str(self.marker) + "'`\nsecond line"
        values = dict.fromkeys(PUBLIC[1:3] + PUBLIC[4:], literal)
        row = self.inspect_environment(values)
        for key in values:
            self.assertEqual(row[key], literal)
        result = self.run_wrapper(sys.executable, "-B", "-c",
                                  "import json,sys; print(json.dumps(sys.argv[1:]))", "", literal, "--flag")
        self.assertEqual(result.returncode, 0, result.stderr)
        self.assertEqual(json.loads(result.stdout), ["", literal, "--flag"])
        self.assertFalse(self.marker.exists())

    def test_exec_preserves_pid_and_nonzero_exit(self):
        code = "import os,sys; print(os.getpid(),flush=True); sys.exit(23)"
        with subprocess.Popen(["/bin/bash", "-p", str(WRAPPER), sys.executable, "-B", "-c", code],
                              env=self.env, stdout=subprocess.PIPE, stderr=subprocess.PIPE, text=True) as proc:
            stdout, stderr = proc.communicate(timeout=10)
            self.assertEqual(proc.returncode, 23, stderr)
            self.assertEqual(int(stdout.strip()), proc.pid)

    def test_exec_preserves_signal_status(self):
        result = self.run_wrapper(sys.executable, "-B", "-c",
                                  "import os,signal; os.kill(os.getpid(),signal.SIGTERM)")
        self.assertEqual(result.returncode, -signal.SIGTERM)

    def test_missing_command_fails_closed(self):
        result = self.run_wrapper()
        self.assertEqual(result.returncode, 64)
        self.assertIn("usage:", result.stderr)
        self.assertEqual(result.stdout, "")

    def install_mock(self, name, exit_code=0):
        keys = PUBLIC + EXCLUDED + [ROLE]
        code = ("#!" + sys.executable + "\nimport json,os,sys\n"
                "row={'name':os.path.basename(sys.argv[0]),'argv':sys.argv[1:]}\n"
                "row['environment']={k:os.environ.get(k) for k in " + repr(keys) + "}\n"
                "with open(" + repr(str(self.capture)) + ",'a') as f: f.write(json.dumps(row)+'\\n')\n")
        if name == "timeout":
            code += "os.execvp(sys.argv[3],sys.argv[3:])\n"
        else:
            code += "sys.exit(" + str(exit_code) + ")\n"
        path = self.tools / name
        path.write_text(code)
        path.chmod(0o700)

    def run_make(self, target):
        make = shutil.which("make")
        self.assertIsNotNone(make)
        return subprocess.run([make, "--no-print-directory", target,
                               "MIDNIGHT_TEST_TIMEOUT_SECONDS=17", "MIDNIGHT_BUILD_TIMEOUT_SECONDS=31",
                               "MIDNIGHT_COMPATIBILITY_TIMEOUT_SECONDS=29"],
                              cwd=ROOT, env=self.env, capture_output=True, text=True, timeout=15)

    def make_rows(self):
        return [json.loads(line) for line in self.capture.read_text().splitlines()]

    def test_make_dune_recipes_preserve_order_bounds_flags_and_disable_startup_hooks(self):
        for name in ["timeout", "dune", "python3"]:
            self.install_mock(name)
        startup = self.root / "startup.sh"
        startup.write_text("touch '" + str(self.marker) + "'\n")
        self.env.update(dict.fromkeys(EXCLUDED, "synthetic fixture only"))
        self.env.update({"BASH_ENV": str(startup), "ENV": str(startup)})
        literal = " 'quoted' \"double\" $HOME $(touch '" + str(self.marker) + "') `touch '" + str(self.marker) + "'`"
        self.env["NIX_LDFLAGS"] += literal
        self.env["NIX_CFLAGS_COMPILE"] += literal
        # MAKEFLAGS and HOME are not needed by Make; the wrapper still excludes them.
        self.env.pop("MAKEFLAGS")
        expected = {
            "test-midnight-product-ocaml": [
                ("dune", ["build", "-j1", "src/cabol.exe"], "--kill-after=10s", "17"),
                ("dune", ["runtest", "-j1", "test/midnight_product/cli", "test/midnight_product/abi",
                          "test/midnight_product/toolchain", "test/midnight_product/lifecycle"], "--kill-after=10s", "17"),
                ("python3", ["scripts/test/midnight_product_cli.py", "_build/default/src/cabol.exe",
                             "examples/midnight/privacy_bulletin_board.cabol",
                             "test/midnight_product/fixtures/protocol-v1.json"], "--kill-after=10s", "17")],
            "test-midnight-product-compatibility": [
                ("dune", ["build", "-j1", "test/test_midnight.exe"], "--kill-after=30s", "31"),
                ("python3", ["scripts/test/midnight_product_compatibility.py", "--timeout", "29"], "--kill-after=10s", "29"),
                ("dune", ["runtest", "-j1", "--force", "test/integration", "test/lsp"], "--kill-after=30s", "29")]
        }
        for target, commands in expected.items():
            with self.subTest(target=target):
                self.capture.unlink(missing_ok=True)
                result = self.run_make(target)
                self.assertEqual(result.returncode, 0, result.stderr)
                rows = self.make_rows()
                self.assertEqual(len(rows), 6)
                for (name, argv, grace, bound), timer, command in zip(commands, rows[::2], rows[1::2]):
                    self.assertEqual((timer['name'], timer['argv']), ("timeout", [grace, bound, name, *argv]))
                    self.assertEqual((command['name'], command['argv']), (name, argv))
                    for row in [timer, command]:
                        for key in EXCLUDED:
                            self.assertIsNone(row['environment'][key], key)
                        if name == "dune":
                            for key in PUBLIC[:3] + PUBLIC[4:] + [ROLE]:
                                self.assertEqual(row['environment'][key], self.env[key])
                            self.assertEqual(row['environment']['OUNIT_RUNNER'], "sequential")
                        else:
                            for key in PUBLIC[1:] + [ROLE]:
                                self.assertIsNone(row['environment'][key], key)
                self.assertFalse(self.marker.exists())

    def test_make_stops_after_failed_dune(self):
        self.install_mock("timeout")
        self.install_mock("dune", exit_code=23)
        self.install_mock("python3")
        for target in ["test-midnight-product-ocaml", "test-midnight-product-compatibility"]:
            with self.subTest(target=target):
                self.capture.unlink(missing_ok=True)
                self.assertNotEqual(self.run_make(target).returncode, 0)
                self.assertEqual([row['name'] for row in self.make_rows()], ["timeout", "dune"])

    def test_pure_target_is_bounded_and_wired_into_serial_unit_driver(self):
        self.install_mock("timeout")
        self.install_mock("python3")
        result = self.run_make("test-midnight-product-ocaml-environment")
        self.assertEqual(result.returncode, 0, result.stderr)
        rows = self.make_rows()
        argv = ["-B", "-m", "unittest", "discover", "-s", "test/midnight_product/toolchain",
                "-p", "test_ocaml_environment.py"]
        self.assertEqual(rows[0]['argv'], ["--kill-after=10s", "60", "python3", *argv])
        self.assertEqual(rows[1]['argv'], argv)
        makefile = (ROOT / "Makefile").read_text()
        unit = makefile.split("test-midnight-product-unit: ##", 1)[1].split("\n\n", 1)[0]
        self.assertLess(unit.index("test-midnight-product-ocaml-environment"),
                        unit.index("test-midnight-product-ocaml\n"))
        self.assertIn(".PHONY: test-midnight-product-ocaml-environment", makefile)


if __name__ == "__main__":
    unittest.main()
