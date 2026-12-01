#!/usr/bin/env python3
"""Offline semantic controls for the native composition qualification driver."""
from __future__ import annotations

import copy
import importlib.util
import json
import os
from pathlib import Path
import subprocess
import sys
import tempfile

ROOT = Path(__file__).resolve().parents[3]
DRIVER = ROOT / "scripts/test/midnight_composition_native.py"
CASES = Path(__file__).with_name("map_accounting_cases_v1.json")


def load_driver():
    spec = importlib.util.spec_from_file_location("midnight_composition_native", DRIVER)
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    return module


def report_for(driver, case):
    mapping = case["mapping"]
    circuits = [{"compactName": f"actual_{role}_circuit", "queryShape": shape}
                for role, shape in driver.QUERY_SHAPES.items()]
    selected = {role: {"sourceName": mapping["entries"][role],
                       "compactName": f"actual_{role}_circuit",
                       "queryShape": driver.QUERY_SHAPES[role]}
                for role in driver.QUERY_SHAPES}
    names = mapping["entries"]
    return {"format": "cabol-midnight-composition-runtime", "version": 1,
            "packageDigest": "ab" * 32,
            "derivedCapability": {**driver.CAPABILITY_HEADER, "circuits": circuits},
            "selectedEntries": selected,
            "acceptedCalls": [names[key] for key in (
                "initialize", "credit", "debit", "read",
                "initialize", "credit", "debit", "debit",
                "initialize", "credit", "debit", "credit")],
            "proofCount": 13, "acceptedProofCount": 12,
            "localLedgerVerified": True, "chainSubmitted": False,
            "strictNativeProofVerification": True,
            "nativeContractProofVerification": {"backend": "official-native-ledger-8.0.3",
                                                "verifiedTransactions": 13,
                                                "swappedAmountProofRejected": True},
            "refusals": {"absentReadBeforeSeed": True, "absentCreditBeforeSeed": True,
                         "absentDebitBeforeSeed": True, "absentReadAfterSeed": True,
                         "absentCreditAfterSeed": True, "absentDebitAfterSeed": True,
                         "absentCreditZeroBeforeSeed": True, "absentDebitZeroBeforeSeed": True,
                         "absentCreditZeroAfterSeed": True, "absentDebitZeroAfterSeed": True,
                         "underflowZeroMinusOne": True, "overflowMaximumPlusOne": True,
                         "allRejectedBeforeProof": True, "allStateUnchanged": True},
            "readbackEntries": {mapping["keys"]["primary"]: "171207",
                                mapping["keys"]["zero"]: "0",
                                mapping["keys"]["maximum"]: str(driver.MAX_UINT64)},
            "publicReadbackProvenance": "strict-local-sdk-ledger-state",
            "adversarialControls": {"staleStateTransactionApplyRejected": True,
                                     "crossAmountProofRejected": True,
                                     "absentKeyReadRejected": True,
                                     "alternateAmountResult": "171213",
                                     "alternateAmountProofStrictlyVerified": True,
                                     "fullWidthZeroPlusMaximum": True,
                                     "fullWidthMaximumMinusMaximum": True,
                                     "fullWidthMaximumPlusZero": True,
                                     "fullWidthZeroMinusZero": True}}


def main() -> int:
    driver = load_driver()
    failures = []

    def check(name, condition):
        print(f"{'PASS' if condition else 'FAIL'} {name}", flush=True)
        if not condition:
            failures.append(name)

    case = driver.load_cases(CASES)
    check("mapping-keeps-source-entry-names-data-driven", case["mapping"]["entries"]["initialize"] == "INITIALIZE")
    check("exact-c2-capability-header", driver.CAPABILITY_HEADER == {
        "id": "c2-map-rmw-bytes32-uint64-v1", "cell": 0, "keyWidth": 32, "valueWidth": 8})
    doc = json.loads(CASES.read_text())
    doc["source"] = "some-renamed-file.cabol"
    with tempfile.NamedTemporaryFile("w", suffix=".json") as stream:
        json.dump(doc, stream)
        stream.flush()
        renamed = driver.load_cases(Path(stream.name))
    check("no-filename-recognition", renamed["source"] == "some-renamed-file.cabol")
    with tempfile.TemporaryDirectory(prefix="composition-env-") as tmp:
        private = Path(tmp) / "private"
        private.mkdir(mode=0o700)
        saved = {key: os.environ.get(key) for key in
                 ("BLOCKFROST_API_KEY", "AWS_SECRET_ACCESS_KEY", "HTTPS_PROXY", "CABOL_PRIVACY_SEED",
                  "NODE_OPTIONS")}
        try:
            os.environ["BLOCKFROST_API_KEY"] = "never-copy"
            os.environ["AWS_SECRET_ACCESS_KEY"] = "never-copy"
            os.environ["HTTPS_PROXY"] = "http://proxy.invalid"
            os.environ["CABOL_PRIVACY_SEED"] = "never-copy"
            os.environ["NODE_OPTIONS"] = "--require=/tmp/untrusted.js"
            env = driver.clean_execution_env(driver._infra(), private)
            check("clean-env-removes-provider-secrets-and-proxies",
                  all(key not in env for key in ("BLOCKFROST_API_KEY", "AWS_SECRET_ACCESS_KEY",
                                                  "HTTPS_PROXY", "CABOL_PRIVACY_SEED", "NODE_OPTIONS")))
            check("clean-env-isolates-home-and-enables-only-map-path",
                  env.get("HOME") == str(private) and env.get("CABOL_MIDNIGHT_MAP_READS") == "1")
        finally:
            for key, value in saved.items():
                if value is None:
                    os.environ.pop(key, None)
                else:
                    os.environ[key] = value

    base = report_for(driver, case)
    try:
        driver.validate_runtime_report(base, case["mapping"], "ab" * 32)
        check("complete-sdk-report-accepted", True)
    except driver.DriverError:
        check("complete-sdk-report-accepted", False)
    mutations = []
    row = copy.deepcopy(base)
    row.pop("nativeContractProofVerification")
    mutations.append(("wasm-strictness-alone-cannot-qualify-contract-proofs", row))
    row = copy.deepcopy(base)
    row["nativeContractProofVerification"]["verifiedTransactions"] = 12
    mutations.append(("each-accepted-proof-needs-native-verification", row))
    row = copy.deepcopy(base)
    row["derivedCapability"]["id"] = "c1-map-bytes32-uint64-v1"
    mutations.append(("c1-mislabel-refused", row))
    row = copy.deepcopy(base)
    row["selectedEntries"]["credit"]["queryShape"] = "present-read"
    mutations.append(("wrong-credit-shape-refused", row))
    row = copy.deepcopy(base)
    row["acceptedCalls"][1] = case["mapping"]["entries"]["debit"]
    mutations.append(("wrong-action-order-refused", row))
    row = copy.deepcopy(base)
    row["refusals"]["overflowMaximumPlusOne"] = False
    mutations.append(("overflow-control-required", row))
    row = copy.deepcopy(base)
    row["refusals"]["allStateUnchanged"] = False
    mutations.append(("rejected-actions-must-preserve-state", row))
    row = copy.deepcopy(base)
    row["adversarialControls"]["staleStateTransactionApplyRejected"] = False
    mutations.append(("stale-state-ledger-apply-control-required", row))
    row = copy.deepcopy(base)
    row["adversarialControls"]["crossAmountProofRejected"] = False
    mutations.append(("cross-amount-proof-control-required", row))
    row = copy.deepcopy(base)
    row["adversarialControls"]["alternateAmountProofStrictlyVerified"] = False
    mutations.append(("alternate-amount-prover-control-required", row))
    for control in ("fullWidthZeroPlusMaximum", "fullWidthMaximumMinusMaximum",
                    "fullWidthMaximumPlusZero", "fullWidthZeroMinusZero"):
        row = copy.deepcopy(base)
        row["adversarialControls"][control] = False
        mutations.append((f"{control}-proof-control-required", row))
    row = copy.deepcopy(base)
    row["refusals"]["absentCreditBeforeSeed"] = False
    mutations.append(("absent-credit-must-refuse-before-seed", row))
    row = copy.deepcopy(base)
    row["refusals"]["absentDebitAfterSeed"] = False
    mutations.append(("absent-debit-must-refuse-after-seed", row))
    row = copy.deepcopy(base)
    row["refusals"]["absentCreditZeroAfterSeed"] = False
    mutations.append(("absent-zero-credit-must-refuse", row))
    row = copy.deepcopy(base)
    row["readbackEntries"][case["mapping"]["keys"]["maximum"]] = "0"
    mutations.append(("max-uint64-readback-required", row))
    row = copy.deepcopy(base)
    row["chainSubmitted"] = True
    mutations.append(("chain-submission-refused", row))
    for name, candidate in mutations:
        try:
            driver.validate_runtime_report(candidate, case["mapping"], "ab" * 32)
            check(name, False)
        except driver.DriverError:
            check(name, True)

    result = subprocess.run([sys.executable, str(DRIVER), "--cases", str(CASES), "--validate-only"],
                            cwd=ROOT, check=False, capture_output=True, text=True)
    try:
        summary = json.loads(result.stdout)
    except json.JSONDecodeError:
        summary = {}
    check("validate-only-public-entry", result.returncode == 0
          and summary.get("acceptedProofsRequired") == 12
          and summary.get("totalProofsRequired") == 13
          and summary.get("rejectionsBeforeProof") == 12
          and summary.get("chainSubmitted") is False)
    return 1 if failures else 0


if __name__ == "__main__":
    raise SystemExit(main())
