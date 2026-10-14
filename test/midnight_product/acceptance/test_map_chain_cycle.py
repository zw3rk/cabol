"""Focused parser/ledger/result checks for the live map-cycle driver."""
import importlib.util
import json
import os
from pathlib import Path
import signal
import sys
import subprocess
import tempfile
import time
import unittest
from unittest.mock import patch

SCRIPT = Path(__file__).resolve().parents[3] / "scripts/test/midnight_map_chain_cycle.py"
SPEC = importlib.util.spec_from_file_location("midnight_map_chain_cycle", SCRIPT)
DRIVER = importlib.util.module_from_spec(SPEC)
SPEC.loader.exec_module(DRIVER)


class MapCycleDriverTests(unittest.TestCase):
    def setUp(self):
        self.address = "a" * 64
        self.package = "b" * 64
        self.key = "01" * 32
        self.value = {"kind": "map", "entries": []}

    def read_result(self, entries=None):
        return {"networkId": "devnet", "contractAddress": self.address,
                "packageDigest": self.package,
                "ledger": [{"sourceName": "BALANCES", "compactName": "balances",
                            "value": {"kind": "map", "entries": entries or []}}]}

    def test_source_check_command_uses_shared_flags_once(self):
        base = ["--profile", "/tmp/profile.json", "--network", "devnet",
                "--state-dir", "/tmp/state", "--timeout", "600", "--json"]
        argv = DRIVER.source_check_args(Path("/nix/store/cabol/bin/cabol"),
                                        Path("/tmp/map.cabol"), base)
        self.assertEqual(argv, ["/nix/store/cabol/bin/cabol", "check", "/tmp/map.cabol", *base])
        for flag in ("--profile", "--network", "--state-dir", "--timeout", "--json"):
            with self.subTest(flag=flag):
                self.assertEqual(argv.count(flag), 1)

    def test_map_readback_requires_exact_identity_and_sorted_real_rows(self):
        result = self.read_result([
            {"key": {"kind": "bytes", "hex": "00" * 32},
             "value": {"kind": "uint", "decimal": "171205"}},
            {"key": {"kind": "bytes", "hex": "ff" * 32},
             "value": {"kind": "uint", "decimal": "18446744073709551615"}},
        ])
        expected = [{"key": "00" * 32, "value": "171205"},
                    {"key": "ff" * 32, "value": "18446744073709551615"}]
        self.assertEqual(DRIVER.read_ledger(result, network="devnet", address=self.address,
                         package_digest=self.package, cell_name="BALANCES"), expected)
        for change in (
            {"networkId": "preprod"},
            {"packageDigest": "c" * 64},
            {"ledger": [{"sourceName": "OTHER", "value": self.value}]},
        ):
            with self.subTest(change=change):
                bad = dict(result, **change)
                with self.assertRaises(DRIVER.DriverError):
                    DRIVER.read_ledger(bad, network="devnet", address=self.address,
                                       package_digest=self.package, cell_name="BALANCES")
        reversed_rows = self.read_result(list(reversed(result["ledger"][0]["value"]["entries"])))
        with self.assertRaisesRegex(DRIVER.DriverError, "sorted"):
            DRIVER.read_ledger(reversed_rows, network="devnet", address=self.address,
                               package_digest=self.package, cell_name="BALANCES")

    def test_transaction_must_be_reconciled_and_confirmed(self):
        receipt = {"status": "success", "txId": "c" * 64, "txHash": "d" * 64,
                   "blockHash": "e" * 64, "blockHeight": 42}
        result = {"phase": "reconciled", "status": "success", "exitCode": 0,
                  "operationId": "11111111-1111-4111-8111-111111111111",
                  "contractAddress": self.address, "txId": receipt["txId"], "receipt": receipt}
        evidence = DRIVER.confirmed(result, network="devnet", address=self.address)
        self.assertEqual(evidence["blockHeight"], 42)
        with self.assertRaisesRegex(DRIVER.DriverError, "confirmed"):
            DRIVER.confirmed(dict(result, phase="pending"), network="devnet")

    def test_cli_result_parser_does_not_expose_stderr(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            cli = root / "fake-installed-result"
            cli.write_text("#!/bin/sh\nprintf '%s\\n' 'PRIVATE-STDERR-SENTINEL' >&2\nprintf '%s\\n' '{\"networkId\":\"devnet\",\"ok\":true}'\n")
            cli.chmod(0o700)
            result, code = DRIVER.run_cli("fixture", [str(cli)], env={"PATH": "/usr/bin:/bin"},
                                          cwd=root, deadline=time.monotonic() + 5)
            self.assertEqual(code, 0)
            self.assertEqual(result, {"networkId": "devnet", "ok": True})
            self.assertNotIn("PRIVATE-STDERR-SENTINEL", json.dumps(result))

    def test_only_true_reject_exit_is_a_contract_absence(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            cli = root / "rejecting-cli"
            cli.write_text("#!/bin/sh\nprintf '%s\\n' '{\"format\":\"cabol-midnight-product-result\",\"version\":1,\"ok\":false,\"error\":{\"code\":\"MIDNIGHT-PRODUCT-REJECT\",\"message\":\"redacted\",\"exitCode\":5}}'\nexit 5\n")
            cli.chmod(0o700)
            result, code = DRIVER.run_cli("absent", [str(cli)], env={"PATH": "/usr/bin:/bin"},
                                          cwd=root, deadline=time.monotonic() + 5, expected=5)
            self.assertEqual((result, code), ({"errorCode": "MIDNIGHT-PRODUCT-REJECT", "exitCode": 5}, 5))
            with self.assertRaises(DRIVER.DriverError):
                try:
                    DRIVER.run_cli("input-error", [str(cli)], env={"PATH": "/usr/bin:/bin"},
                                   cwd=root, deadline=time.monotonic() + 5, expected=2)
                except DRIVER.DriverError as error:
                    self.assertEqual(error.classification, "REJECT")
                    raise

    def test_deadline_stops_owned_process_group(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            child = root / "slow-cli"
            child.write_text("#!/usr/bin/env python3\nimport time\ntime.sleep(20)\n")
            child.chmod(0o700)
            started = time.monotonic()
            with self.assertRaisesRegex(DRIVER.DriverError, "deadline"):
                DRIVER.run_cli("slow", [str(child)], env={"PATH": "/usr/bin:/bin"},
                               cwd=root, deadline=time.monotonic() + 5, timeout=1)
            self.assertLess(time.monotonic() - started, 5)

    def test_group_cleanup_kills_term_ignoring_child_after_leader_exits(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            ready = root / "child-ready"
            leader = root / "leader.py"
            leader.write_text(
                "import os, subprocess, sys, time\n"
                f"ready = {str(ready)!r}\n"
                "child_code = \"import signal, time; signal.signal(signal.SIGTERM, signal.SIG_IGN); open(\" + repr(ready) + \",'w').close(); time.sleep(30)\"\n"
                "child = subprocess.Popen([sys.executable, '-c', child_code], "
                "stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)\n"
                "deadline = time.monotonic() + 3\n"
                "while not os.path.exists(ready) and time.monotonic() < deadline: time.sleep(.01)\n"
                "print(child.pid, flush=True)\n"
            )
            process = subprocess.Popen([sys.executable, str(leader)], stdout=subprocess.PIPE,
                                       stderr=subprocess.PIPE, start_new_session=True)
            try:
                stdout, _ = process.communicate(timeout=5)
                child_pid = int(stdout.decode().strip())
                self.assertIsNotNone(process.poll(), "leader should exit before group cleanup")
                self.assertTrue(DRIVER.stop_group(process, grace=0.05))
                deadline = time.monotonic() + 2
                while time.monotonic() < deadline:
                    status = subprocess.run(["ps", "-o", "stat=", "-p", str(child_pid)],
                                            capture_output=True, text=True, check=False).stdout.strip()
                    if not status or status.startswith("Z"):
                        break
                    time.sleep(0.02)
                self.assertTrue(not status or status.startswith("Z"),
                                "TERM-ignoring descendant must be dead after group cleanup")
            finally:
                try:
                    os.killpg(process.pid, signal.SIGKILL)
                except (ProcessLookupError, PermissionError):
                    pass

    def test_width_and_uint64_input_validation(self):
        self.assertEqual(DRIVER.parse_key(self.key, "key"), self.key)
        self.assertEqual(DRIVER.parse_uint64("18446744073709551615"), "18446744073709551615")
        for value in ("18446744073709551616", "-1", "01"):
            with self.subTest(value=value), self.assertRaises(DRIVER.DriverError):
                DRIVER.parse_uint64(value)
        with self.assertRaises(DRIVER.DriverError):
            DRIVER.parse_key("00", "key")

    def test_bundle_mapping_uses_arbitrary_abi_source_names(self):
        with tempfile.TemporaryDirectory() as tmp:
            bundle = Path(tmp) / "compiled bundle"
            bundle.mkdir()
            manifest = {"mapCapability": {
                "id": DRIVER.CAPABILITY["id"], "cell": 0, "keyWidth": 32, "valueWidth": 8,
                "circuits": [{"compactName": "store_value", "queryShape": "insert-present-read"},
                             {"compactName": "lookup_value", "queryShape": "present-read"}],
            }}
            manifest_path = bundle / "manifest.json"
            manifest_path.write_text(json.dumps(manifest))
            abi = {"format": "cabol-midnight-abi", "version": 1,
                "target": "MIDNIGHT-ZKIR-V1", "abiVersion": "cabol-midnight-abi-v1",
                "abiSchemaVersion": 3, "declarationAbi": {"version": 3,
                "abiVersion": "cabol-midnight-abi-v1",
                "storage": [{"sourceName": "CASHBOOK", "compactName": "cashbook", "storage": "ledger",
                              "compactType": "Map<Bytes<32>, Uint<64>>", "boundaryKind": "map",
                              "fieldPayloadRequired": False,
                              "mapOf": {"key_type": "BYTESTRING", "value_type": "INTEGER"},
                              "mapBoundary": {
                                  "key": {"mapType": "BYTESTRING", "compactType": "Bytes<32>",
                                          "exactByteLength": 32, "boundaryKind": "bytes",
                                          "byteLengthPolicy": "exact", "fieldPayloadRequired": False},
                                  "value": {"mapType": "INTEGER", "compactType": "Uint<64>",
                                            "boundaryKind": "uint", "minimumInteger": 0,
                                            "fieldPayloadRequired": False},
                              }}],
                "entries": [{"sourceName": "PUT-BALANCE", "compactName": "store_value"},
                            {"sourceName": "GET-BALANCE", "compactName": "lookup_value"}],
            }}
            (bundle / "contract.midnight-abi.json").write_text(json.dumps(abi))
            args = type("Args", (), {"bundle": bundle, "cli": Path("/nix/store/fake/bin/cabol"),
                                      "private_path": Path(tmp), "cell": "CASHBOOK",
                                      "insert_entry": "PUT-BALANCE", "read_entry": "GET-BALANCE"})()
            package = {"format": "cabol-bundle-check", "artifactReady": True,
                       "deploymentReady": True, "proofVerified": "not-requested",
                       "packageDigest": DRIVER.sha256(manifest_path)}
            with patch.object(DRIVER, "run_cli", return_value=(package, 0)):
                _, _, selected = DRIVER.validate_bundle(args, {}, time.monotonic() + 5)
            self.assertEqual(selected["cell"]["sourceName"], "CASHBOOK")
            self.assertEqual(selected["insert"]["sourceName"], "PUT-BALANCE")
            self.assertEqual(selected["read"]["sourceName"], "GET-BALANCE")

            bad = json.loads((bundle / "contract.midnight-abi.json").read_text())
            bad["declarationAbi"]["storage"][0]["mapBoundary"]["value"]["compactType"] = "Uint<32>"
            (bundle / "contract.midnight-abi.json").write_text(json.dumps(bad))
            with patch.object(DRIVER, "run_cli", return_value=(package, 0)):
                with self.assertRaisesRegex(DRIVER.DriverError, "c1-map"):
                    DRIVER.validate_bundle(args, {}, time.monotonic() + 5)

    def test_authentic_generated_abi_schema_and_map_widths(self):
        fixture = (Path(__file__).resolve().parents[3] /
                   "test/golden/midnight/map_insert_abi/contract.midnight-abi.json.golden")
        abi = json.loads(fixture.read_text())
        declaration = DRIVER.declaration_abi(abi)
        maps = [row for row in declaration["storage"] if row.get("boundaryKind") == "map"]
        self.assertEqual(len(maps), 1)
        self.assertTrue(DRIVER.is_c1_map_row(maps[0]))

        for mutate in (
            lambda row: row["mapBoundary"]["value"].__setitem__("compactType", "Uint<32>"),
            lambda row: row["mapBoundary"]["key"].__setitem__("exactByteLength", 31),
        ):
            bad = json.loads(json.dumps(abi))
            bad_row = next(row for row in bad["declarationAbi"]["storage"]
                           if row.get("boundaryKind") == "map")
            mutate(bad_row)
            self.assertFalse(DRIVER.is_c1_map_row(bad_row))

        for field, wrong in (("abiSchemaVersion", 2), ("abiVersion", "unknown")):
            bad = dict(abi, **{field: wrong})
            with self.subTest(field=field), self.assertRaisesRegex(DRIVER.DriverError, "bundle-abi-invalid"):
                DRIVER.declaration_abi(bad)
        for field, wrong in (("version", 2), ("abiVersion", "unknown")):
            bad = json.loads(json.dumps(abi))
            bad["declarationAbi"][field] = wrong
            with self.subTest(declaration_field=field), self.assertRaisesRegex(
                    DRIVER.DriverError, "bundle-abi-invalid"):
                DRIVER.declaration_abi(bad)


if __name__ == "__main__":
    unittest.main()
