"""Focused parser/ledger/result checks for the live map-cycle driver."""
import importlib.util
import json
from pathlib import Path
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
            child.write_text("#!/bin/sh\nsleep 20\nprintf '{}\\n'\n")
            child.chmod(0o700)
            started = time.monotonic()
            with self.assertRaisesRegex(DRIVER.DriverError, "deadline"):
                DRIVER.run_cli("slow", [str(child)], env={"PATH": "/usr/bin:/bin"},
                               cwd=root, deadline=time.monotonic() + 5, timeout=1)
            self.assertLess(time.monotonic() - started, 5)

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
            abi = {"format": "cabol-midnight-abi", "abiSchemaVersion": 3, "declarationAbi": {"version": 3,
                "storage": [{"sourceName": "CASHBOOK", "compactName": "cashbook", "storage": "ledger",
                              "compactType": "Map<Bytes<32>, Uint<64>>"}],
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


if __name__ == "__main__":
    unittest.main()
