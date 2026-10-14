#!/usr/bin/env python3
"""Focused offline controls for the map-family C1 qualification driver.

Source-only: stdlib only, no tools, no build, no proof server, no network.
Run:  python3 test/midnight_family/map_driver/test_map_driver.py

Covers: pinned C1 capability exactness, cases-mapping validation (including
renamed entries, distinct absent keys, full-Uint64 values), clean-env
discipline, local-endpoint gating, static guards (no hardcoded fixture names,
no audit-bundle comparison or enrollment, no manufactured CABOL AST or
Midnight_ir strings, private-dir/file hygiene markers present), and an
end-to-end --validate-only pass through the real driver entry point.
"""
from __future__ import annotations

import importlib.util
import json
import os
import subprocess
import sys
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
DRIVER = ROOT / "scripts/test/midnight_map_family_native.py"
RUNTIME = ROOT / "scripts/test/midnight_map_family_runtime.mjs"

FAILURES: list[str] = []


def check(name: str, condition: bool, detail: str = "") -> None:
    status = "PASS" if condition else "FAIL"
    print(f"{status} {name}" + (f" -- {detail}" if detail and not condition else ""), flush=True)
    if not condition:
        FAILURES.append(name)


def load_driver():
    spec = importlib.util.spec_from_file_location("midnight_map_family_native", DRIVER)
    module = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(module)
    return module


def sample_cases() -> dict:
    primary = "000102030405060708090a0b0c0d0e0f101112131415161718191a1b1c1d1e1f"
    absent = "1f1e1d1c1b1a191817161514131211100f0e0d0c0b0a09080706050403020100"
    maxkey = "ff" * 32
    return {
        "format": "cabol-midnight-map-family-cases",
        "version": 1,
        "languages": [
            {"frontend": "cabol", "source": "test/golden/midnight/map_read_js/map_read_js.cabol",
             "cli": "_build/default/src/cabol.exe",
             "mapping": {"cell": "BALANCES",
                         "entries": {"insert": "INSERT-AND-READ", "read": "READ-BALANCE"},
                         "keys": {"primary": primary, "absent": absent, "max64": maxkey},
                         "values": {"readback": "171205", "max": "18446744073709551615"},
                         "includeMax64": True}},
            # Renamed entry contract: arbitrary names must validate identically.
            {"frontend": "adabasic", "source": "test/midnight_family/fixtures/map_balances.abas",
             "cli": "_build/default/src/adabasic/adabasic_main.exe",
             "mapping": {"cell": "LedgerBalances",
                         "entries": {"insert": "StoreAndFetch", "read": "FetchBalance"},
                         "keys": {"primary": primary, "absent": absent},
                         "values": {"readback": "171205"},
                         "includeMax64": False}},
        ],
    }


def write_cases(document: dict) -> Path:
    handle = tempfile.NamedTemporaryFile(prefix="map-family-cases-", suffix=".json",
                                         delete=False)
    try:
        handle.write((json.dumps(document) + "\n").encode())
        handle.flush()
    finally:
        handle.close()
    return Path(handle.name)


def mutate(document: dict, path: list, value) -> dict:
    import copy
    clone = copy.deepcopy(document)
    node = clone
    for key in path[:-1]:
        node = node[key]
    node[path[-1]] = value
    return clone


def main() -> int:
    driver = load_driver()
    runtime_source = RUNTIME.read_text()
    driver_source = DRIVER.read_text()

    # Pinned C1 capability is exactly the enrolled subset.
    check("capability-id", driver.CAPABILITY["id"] == "c1-map-bytes32-uint64-v1")
    check("capability-shape", driver.CAPABILITY == {
        "id": "c1-map-bytes32-uint64-v1", "cell": 0, "keyWidth": 32, "valueWidth": 8,
        "circuits": [
            {"compactName": "insert_and_read", "queryShape": "insert-present-read"},
            {"compactName": "read_balance", "queryShape": "present-read"},
        ]})
    check("readback-value", driver.READBACK_VALUE == "171205")
    check("max-uint64", driver.MAX_UINT64_VALUE == "18446744073709551615")
    check("overflow-uint64", int(driver.OVERFLOW_UINT64_VALUE) == 2**64)
    check("narrow-key", len(bytes.fromhex(driver.NARROW_KEY_HEX)) != 32)

    # Valid mapping (including renamed entries) loads and normalizes.
    cases_path = write_cases(sample_cases())
    try:
        rows = driver.load_cases(cases_path)
    finally:
        cases_path.unlink()
    check("cases-count", len(rows) == 2)
    check("cases-rename", rows[1]["mapping"]["entries"] == {"insert": "StoreAndFetch", "read": "FetchBalance"})
    check("cases-cell", rows[1]["mapping"]["cell"] == "LedgerBalances")
    check("cases-lower", rows[0]["mapping"]["keys"]["primary"] == rows[0]["mapping"]["keys"]["primary"].lower())
    check("cases-max64-flag", rows[0]["mapping"]["includeMax64"] is True
          and rows[1]["mapping"]["includeMax64"] is False
          and rows[1]["mapping"]["keys"].get("max64") is None)

    # Invalid mappings refuse with DriverError.
    base = sample_cases()
    bad_documents = [
        mutate(base, ["format"], "wrong-format"),
        mutate(base, ["version"], 2),
        mutate(base, ["languages"], []),
    ]
    langs = mutate(base, ["languages"], base["languages"] + [base["languages"][0]])
    bad_documents.append(langs)
    bad_documents.append(mutate(base, ["languages"], [{**base["languages"][0],
        "mapping": {**base["languages"][0]["mapping"], "cell": ""}}]))
    bad_documents.append(mutate(base, ["languages"], [{**base["languages"][0],
        "mapping": {**base["languages"][0]["mapping"],
                    "keys": {"primary": base["languages"][0]["mapping"]["keys"]["primary"],
                             "absent": base["languages"][0]["mapping"]["keys"]["primary"]}}}]))
    bad_documents.append(mutate(base, ["languages"], [{**base["languages"][0],
        "mapping": {**base["languages"][0]["mapping"],
                    "keys": {"primary": "00",
                             "absent": base["languages"][0]["mapping"]["keys"]["absent"]}}}]))
    bad_documents.append(mutate(base, ["languages"], [{**base["languages"][0],
        "mapping": {**base["languages"][0]["mapping"],
                    "values": {"readback": "171206"}}}]))
    bad_documents.append(mutate(base, ["languages"], [{**base["languages"][0],
        "mapping": {**base["languages"][0]["mapping"], "includeMax64": "yes"}}]))
    no_max = mutate(base, ["languages"], [{**base["languages"][0],
        "mapping": {k: v for k, v in base["languages"][0]["mapping"].items()}}])
    del no_max["languages"][0]["mapping"]["keys"]
    no_max["languages"][0]["mapping"]["keys"] = {
        "primary": base["languages"][0]["mapping"]["keys"]["primary"],
        "absent": base["languages"][0]["mapping"]["keys"]["absent"]}
    bad_documents.append(no_max)
    for index, document in enumerate(bad_documents):
        path = write_cases(document)
        try:
            try:
                driver.load_cases(path)
                refused = False
            except driver.DriverError:
                refused = True
        finally:
            path.unlink()
        check(f"cases-refusal-{index}", refused)

    # Helpers refuse bad field shapes directly.
    for bad in ("zz", "00", "00" * 33, 171205, None):
        try:
            driver.parse_hex32(bad, "probe")
            check(f"hex32-refusal-{bad}", False)
        except driver.DriverError:
            check(f"hex32-refusal-{bad}", True)
    for bad in ("18446744073709551616", "-1", "1.5", "", 171205, None):
        try:
            driver.parse_uint64(bad, "probe")
            check(f"uint64-refusal-{bad}", False)
        except driver.DriverError:
            check(f"uint64-refusal-{bad}", True)
    check("uint64-full-range", driver.parse_uint64("18446744073709551615", "probe") == 2**64 - 1)
    check("uint64-public-range-note", driver.parse_uint64("171205", "probe") == 171205)

    # Clean env scrubs secret-bearing state and pins exactly the map opt-in.
    os.environ["CABOL_MIDNIGHT_MAP_READS"] = "0"
    os.environ["CABOL_PRIVACY_AUTHOR_SECRET_HEX"] = "00" * 32
    env = driver.clean_env()
    del os.environ["CABOL_MIDNIGHT_MAP_READS"]
    del os.environ["CABOL_PRIVACY_AUTHOR_SECRET_HEX"]
    check("clean-env-opt-in", env.get("CABOL_MIDNIGHT_MAP_READS") == "1")
    check("clean-env-scrub", all(not key.startswith(("CABOL_MIDNIGHT_", "CABOL_PRIVACY_"))
                                 or key == "CABOL_MIDNIGHT_MAP_READS" for key in env))

    # Proof-server endpoints must be local.
    check("endpoint-local", driver.check_local_endpoint(
        {"endpoints": {"proofServer": "http://localhost:8080"}}) == "http://localhost:8080")
    for bad_endpoint in ("https://proof.example.com", "http://192.168.1.10:8080",
                         "/unix/socket", None, ""):
        try:
            driver.check_local_endpoint({"endpoints": {"proofServer": bad_endpoint}})
            check(f"endpoint-refusal-{bad_endpoint}", False)
        except driver.DriverError:
            check(f"endpoint-refusal-{bad_endpoint}", True)

    # Static guards: no hardcoded fixture names in the new qualification code.
    for token in ("map_read_js", "boolean_transition", "privacy_bulletin_board",
                  "MAP-READ-JS", "ACCOUNT-KEY"):
        check(f"driver-no-fixture-{token}", token not in driver_source)
        check(f"runtime-no-fixture-{token}", token not in runtime_source)
    check("runtime-no-hardcoded-key", "00010203" not in runtime_source)
    # No audit-bundle comparison or registry enrollment by design.
    check("driver-no-audit-root", "--audit-root" not in driver_source)
    check("driver-no-audit-manifest", "audit_manifest" not in driver_source
          and "audit-manifest" not in driver_source)
    check("runtime-no-audit", "audit" not in runtime_source)
    # No manufactured CABOL AST or Midnight_ir expression strings.
    check("driver-no-cabol-ast", "Midnight_ir" not in driver_source and "Cabol_common" not in driver_source)
    check("runtime-no-cabol-ast", "Midnight_ir" not in runtime_source and "Cabol_common" not in runtime_source)
    # No minted secrets or witness capture in this lane.
    check("driver-no-minted-secrets", "token_bytes" not in driver_source
          and "AUTHOR_SECRET_HEX" not in driver_source)
    # Private-dir/file and process-group hygiene markers are present.
    for token in ("0o700", "0o600", "O_EXCL", ".git", "start_new_session", "killpg",
                  "local-compatibility-probe", "profileVersionQualified"):
        check(f"driver-hygiene-{token}", token in driver_source)
    for token in ("0o700", "0o600", "'wx'", "chainSubmitted", "strict-local-sdk-ledger-state"):
        check(f"runtime-hygiene-{token}", token in runtime_source)
    # Preparation-only refusal classifier and input controls are present.
    for token in ("mapAbsencePreparationContext", "MIDNIGHT-PRODUCT-REJECT",
                  "MIDNIGHT-PRODUCT-INPUT", "stateUnchanged", "absentRefusalEmpty",
                  "absentRefusalNonempty", "narrowKey", "overflowValue", "171205"):
        check(f"runtime-control-{token}", token in runtime_source)
    # Driver asserts the full control matrix on the SDK response.
    for token in ("absentRefusalEmpty", "absentRefusalNonempty", "inputRefusals",
                  "publicReadbackEntries", "localLedgerVerified", "proofCount",
                  "crossSourceDigestEquality"):
        check(f"driver-matrix-{token}", token in driver_source)

    # End-to-end --validate-only through the real driver entry point.
    scrubbed = {key: value for key, value in os.environ.items()
                if not (key.startswith("CABOL_MIDNIGHT_") or key.startswith("CABOL_PRIVACY_"))}
    good_path = write_cases(sample_cases())
    try:
        completed = subprocess.run([sys.executable, str(DRIVER), "--cases", str(good_path),
                                    "--validate-only"],
                                   cwd=ROOT, env=scrubbed, capture_output=True, text=True, timeout=60)
    finally:
        good_path.unlink()
    check("validate-only-exit", completed.returncode == 0, completed.stderr[-500:])
    try:
        summary = json.loads(completed.stdout)
        check("validate-only-format", summary.get("format") == "cabol-midnight-map-family-cases-validation"
              and summary.get("capability") == "c1-map-bytes32-uint64-v1"
              and len(summary.get("languages", [])) == 2)
    except (UnicodeDecodeError, json.JSONDecodeError):
        check("validate-only-format", False, completed.stdout[-500:])
    bad_path = write_cases(mutate(base, ["version"], 2))
    try:
        refused = subprocess.run([sys.executable, str(DRIVER), "--cases", str(bad_path),
                                  "--validate-only"],
                                 cwd=ROOT, env=scrubbed, capture_output=True, text=True, timeout=60)
    finally:
        bad_path.unlink()
    check("validate-only-refusal", refused.returncode == 1)

    print(f"{len(FAILURES)} failure(s)", flush=True)
    return 1 if FAILURES else 0


if __name__ == "__main__":
    raise SystemExit(main())
