"""Check Make's gate selection and literal argument transport; no product calls."""
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import unittest


ROOT = Path(__file__).resolve().parents[3]


class MakeTargets(unittest.TestCase):
    def setUp(self):
        self.temporary = tempfile.TemporaryDirectory(prefix="cabol make gates ")
        self.root = Path(self.temporary.name)
        self.capture = self.root / "argv.json"
        self.marker = self.root / "must-not-exist"
        self.make = shutil.which("make")
        self.assertIsNotNone(self.make)
        tools = self.root / "tools"
        tools.mkdir()
        fake = tools / "python3"
        fake.write_text("#!" + sys.executable + "\nimport json,os,sys\n"
                        "with open(os.environ['CAPTURE'],'x') as f: json.dump(sys.argv[1:],f)\n")
        fake.chmod(0o700)
        timer = tools / "timeout"
        timer.write_text('#!/bin/sh\nshift 2\nexec "$@"\n')
        timer.chmod(0o700)
        self.env = {"PATH": str(tools) + ":/usr/bin:/bin", "CAPTURE": str(self.capture)}

    def tearDown(self):
        self.temporary.cleanup()

    def invoke(self, target, variables):
        # Dollars have Make's documented escaping. The recipe must then pass
        # literal values through shell variables without evaluating their text.
        arguments = [key + "=" + str(value).replace("$", "$$") for key, value in variables.items()]
        return subprocess.run([self.make, "--no-print-directory", target, *arguments],
                              cwd=ROOT, env=self.env, capture_output=True, text=True, timeout=20)

    def test_gate_flags_networks_and_literal_paths(self):
        literal = self.root / ("profile $(touch " + str(self.marker) + ") `touch " + str(self.marker) + "`")
        values = {"MIDNIGHT_ACCEPTANCE_PROFILE": literal,
                  "MIDNIGHT_ACCEPTANCE_STATE_DIR": self.root / "state with spaces",
                  "MIDNIGHT_ACCEPTANCE_OUTPUT": self.root / "evidence.json",
                  "MIDNIGHT_ACCEPTANCE_PUBLIC_TOOL_CACHE": self.root / "public cache",
                  "MIDNIGHT_ACCEPTANCE_OFFLINE_EVIDENCE": self.root / "offline.json",
                  "MIDNIGHT_ACCEPTANCE_REPLAY_EVIDENCE": self.root / "replay.json",
                  "MIDNIGHT_ACCEPTANCE_DEVNET_EVIDENCE": self.root / "devnet.json"}
        for mode, network, count in [("replay", "devnet", 1), ("devnet", "devnet", 2), ("preprod", "preprod", 3)]:
            with self.subTest(mode=mode):
                self.capture.unlink(missing_ok=True)
                result = self.invoke("test-midnight-product-" + mode, values)
                self.assertEqual(result.returncode, 0, result.stderr)
                args = json.loads(self.capture.read_text())
                self.assertEqual(args[args.index("--mode") + 1], mode)
                self.assertEqual(args[args.index("--network") + 1], network)
                self.assertEqual(args[args.index("--profile") + 1], str(literal))
                self.assertEqual(args.count("--prerequisite"), count)
                self.assertEqual("--live" in args, mode != "replay")
                self.assertEqual(args[args.index("--public-tool-cache") + 1], str(values["MIDNIGHT_ACCEPTANCE_PUBLIC_TOOL_CACHE"]))
                self.assertFalse(self.marker.exists(), "Make evaluated a path as shell code")

    def test_missing_configuration_stops_before_driver(self):
        result = self.invoke("test-midnight-product-replay", {})
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Set MIDNIGHT_ACCEPTANCE_PROFILE", result.stderr)
        self.assertFalse(self.capture.exists())

    def test_sdk_gate_uses_literal_paths_and_explicit_deadline(self):
        literal = self.root / ("runtime $(touch " + str(self.marker) + ") `touch " + str(self.marker) + "`")
        values = {"MIDNIGHT_RUNTIME_OUTPUT": literal,
                  "MIDNIGHT_ACCEPTANCE_INSTALLED_CLI": self.root / "installed cli",
                  "MIDNIGHT_ACCEPTANCE_STATE_DIR": self.root / "private state",
                  "MIDNIGHT_ACCEPTANCE_OFFLINE_EVIDENCE": self.root / "offline evidence.json",
                  "MIDNIGHT_TEST_TIMEOUT_SECONDS": 17}
        result = self.invoke("test-midnight-product-sdk", values)
        self.assertEqual(result.returncode, 0, result.stderr)
        args = json.loads(self.capture.read_text())
        self.assertEqual(args[0], "scripts/test/midnight_product_sdk.py")
        for flag, key in [("--runtime-output", "MIDNIGHT_RUNTIME_OUTPUT"),
                          ("--installed-cli", "MIDNIGHT_ACCEPTANCE_INSTALLED_CLI"),
                          ("--state-dir", "MIDNIGHT_ACCEPTANCE_STATE_DIR"),
                          ("--offline-evidence", "MIDNIGHT_ACCEPTANCE_OFFLINE_EVIDENCE"),
                          ("--timeout", "MIDNIGHT_TEST_TIMEOUT_SECONDS")]:
            self.assertEqual(args[args.index(flag) + 1], str(values[key]))
        self.assertFalse(self.marker.exists(), "Make evaluated a SDK path as shell code")

    def test_sdk_missing_configuration_stops_before_helper(self):
        result = self.invoke("test-midnight-product-sdk", {})
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Set MIDNIGHT_ACCEPTANCE_STATE_DIR", result.stderr)
        self.assertFalse(self.capture.exists())

    def test_node_unit_gate_provides_installed_sdk_without_ambient_secrets(self):
        runtime = self.root / "runtime with spaces"
        node = runtime / "share/cabol/midnight/node"
        node.parent.mkdir(parents=True)
        node.write_text("#!" + sys.executable + "\nimport json,os,sys\n"
                        "record={'argv':sys.argv[1:]}\n"
                        "record.update({k:os.environ.get(k) for k in "
                        "['CABOL_MIDNIGHT_SDK_ROOT','CABOL_TEST_SDK_ROOT',"
                        "'CABOL_TEST_LOCK_MODULE','SYNTHETIC_SECRET_TOKEN']})\n"
                        "with open(" + repr(str(self.capture)) + ",'x') as f: json.dump(record,f)\n")
        node.chmod(0o700)
        self.env['SYNTHETIC_SECRET_TOKEN'] = 'fixture only'
        result = self.invoke('test-midnight-product-node', {'MIDNIGHT_RUNTIME_OUTPUT': runtime})
        self.assertEqual(result.returncode, 0, result.stderr)
        row = json.loads(self.capture.read_text())
        sdk = str(node.parent.resolve())
        self.assertEqual(row['CABOL_MIDNIGHT_SDK_ROOT'], sdk)
        self.assertEqual(row['CABOL_TEST_SDK_ROOT'], sdk + '/node_modules')
        self.assertEqual(row['CABOL_TEST_LOCK_MODULE'], sdk + '/node_modules/fs-ext/fs-ext.js')
        self.assertIsNone(row['SYNTHETIC_SECRET_TOKEN'])
        self.assertIn('test/midnight_product/contract-ops/package-boundary.test.mjs', row['argv'])

    def test_compatibility_is_serial_and_preserves_only_public_tool_environment(self):
        code = ("#!" + sys.executable + "\nimport json,os,sys\n"
                "record={'argv':sys.argv[1:],'name':os.path.basename(sys.argv[0])}\n"
                "record.update({k:os.environ.get(k) for k in "
                "['OCAMLPATH','CAML_LD_LIBRARY_PATH','OUNIT_RUNNER','SYNTHETIC_SECRET_TOKEN']})\n"
                "with open(" + repr(str(self.capture)) + ",'a') as f: f.write(json.dumps(record)+'\\n')\n")
        for name in ["dune", "python3"]:
            tool = self.root / "tools" / name
            tool.write_text(code)
            tool.chmod(0o700)
        self.env.update({"OCAMLPATH": "public fixture compiler path",
                         "CAML_LD_LIBRARY_PATH": "public fixture loader path",
                         "SYNTHETIC_SECRET_TOKEN": "fixture only"})
        result = self.invoke("test-midnight-product-compatibility", {})
        self.assertEqual(result.returncode, 0, result.stderr)
        rows = [json.loads(line) for line in self.capture.read_text().splitlines()]
        self.assertEqual([row["name"] for row in rows], ["dune", "python3", "dune"])
        self.assertTrue(all(row["SYNTHETIC_SECRET_TOKEN"] is None for row in rows))
        self.assertEqual(rows[1]["argv"], ["scripts/test/midnight_product_compatibility.py", "--timeout", "900"])
        for row in [rows[0], rows[2]]:
            self.assertIn("-j1", row["argv"])
            self.assertEqual(row["OCAMLPATH"], self.env["OCAMLPATH"])
            self.assertEqual(row["CAML_LD_LIBRARY_PATH"], self.env["CAML_LD_LIBRARY_PATH"])
            self.assertEqual(row["OUNIT_RUNNER"], "sequential")
        self.assertEqual(rows[2]["argv"], ["runtest", "-j1", "--force", "test/integration", "test/lsp"])


if __name__ == "__main__":
    unittest.main()
