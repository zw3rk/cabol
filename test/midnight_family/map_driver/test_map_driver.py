#!/usr/bin/env python3
"""Focused offline controls for the map-family C1 qualification driver.

Source-only: stdlib only, no tools, no build, no proof server, no network.
Run:  python3 test/midnight_family/map_driver/test_map_driver.py

Covers real driver functions and process controls only (no static source
text-match guards): capability-header exactness with actual per-bundle
circuit rows, cases-mapping validation (renamed entries, distinct absent
keys, full-Uint64 values), manifest-header validation, loader-derived
runtime-report validation (renamed source pins, changed-query-shape
refusal), proof-service validator identity (endpoint-probe 8.0.3 matched,
8.1.0 mismatch, caller-asserted never qualified), clean-env discipline,
local-endpoint gating, invoked-tool identity (fresh SHA pins, tamper and
rebuild discrimination, symlink underlying path, Nix-store flag),
production runtime-root identity (resolved root path, Nix-store flag, flat
production *.mjs module digests with tamper/missing discrimination; the
harness script hash never stands in for production modules),
terminate_group leader-exits/grandchild-ignores-TERM regression plus the
run_command timeout lifecycle, and --validate-only through the real driver
entry.
"""
from __future__ import annotations

import hashlib
import importlib.util
import json
import os
import signal
import subprocess
import sys
import tempfile
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
DRIVER = ROOT / "scripts/test/midnight_map_family_native.py"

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


def sample_mapping() -> dict:
    return sample_cases()["languages"][1]["mapping"]


def renamed_derived() -> dict:
    # Loader-produced capability with renamed actual compacts (never the
    # fixed audit names): shapes are what matter.
    return {
        "id": "c1-map-bytes32-uint64-v1", "cell": 0, "keyWidth": 32, "valueWidth": 8,
        "circuits": [
            {"compactName": "abas_store_9f", "queryShape": "insert-present-read"},
            {"compactName": "abas_fetch_41", "queryShape": "present-read"},
        ],
    }


def sample_sdk_report(mapping: dict) -> dict:
    derived = renamed_derived()
    return {
        "format": "cabol-midnight-map-family-runtime", "version": 1,
        "packageDigest": "ab" * 32,
        "derivedCapability": derived,
        "selectedEntries": {
            "cell": {"sourceName": mapping["cell"], "compactName": "cell_compact_7"},
            "insert": {"sourceName": mapping["entries"]["insert"],
                       "compactName": "abas_store_9f",
                       "queryShape": "insert-present-read"},
            "read": {"sourceName": mapping["entries"]["read"],
                     "compactName": "abas_fetch_41",
                     "queryShape": "present-read"},
        },
        "acceptedCalls": [mapping["entries"]["insert"], mapping["entries"]["read"]],
        "acceptedCircuits": [
            {"sourceName": mapping["entries"]["insert"], "compactName": "abas_store_9f",
             "queryShape": "insert-present-read"},
            {"sourceName": mapping["entries"]["read"], "compactName": "abas_fetch_41",
             "queryShape": "present-read"},
        ],
        "proofCount": 2, "localLedgerVerified": True, "emptyStateRead": True,
        "absentRefusalEmpty": {"refused": True, "stateUnchanged": True},
        "absentRefusalNonempty": {"refused": True, "stateUnchanged": True},
        "inputRefusals": {"narrowKey": True, "overflowValue": True},
        "publicReadback": True,
        "publicReadbackEntries": {mapping["keys"]["primary"]: "171205"},
        "readbackProvenance": "strict-local-sdk-ledger-state",
        "chainSubmitted": False,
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

    # Capability header is exact; circuits are actual per-bundle rows.
    check("capability-header-id", driver.CAPABILITY_ID == "c1-map-bytes32-uint64-v1")
    check("capability-header-shape", driver.CAPABILITY_HEADER == {
        "id": "c1-map-bytes32-uint64-v1", "cell": 0, "keyWidth": 32, "valueWidth": 8,
        "requiredQueryShapes": {"insert": "insert-present-read", "read": "present-read"}})
    check("capability-no-fixed-names", not hasattr(driver, "CAPABILITY"))
    check("readback-value", driver.READBACK_VALUE == "171205")
    check("max-uint64", driver.MAX_UINT64_VALUE == "18446744073709551615")
    check("overflow-uint64", int(driver.OVERFLOW_UINT64_VALUE) == 2**64)
    check("narrow-key", len(bytes.fromhex(driver.NARROW_KEY_HEX)) != 32)

    # Manifest header validation accepts renamed actual circuits.
    try:
        rows = driver.check_manifest_capability_header(renamed_derived())
        check("manifest-renamed-ok", [r["compactName"] for r in rows]
              == ["abas_store_9f", "abas_fetch_41"])
    except driver.DriverError:
        check("manifest-renamed-ok", False)
    check("shape-lookup-insert",
          driver.shape_of(renamed_derived()["circuits"], "abas_store_9f") == "insert-present-read")
    check("shape-lookup-read",
          driver.shape_of(renamed_derived()["circuits"], "abas_fetch_41") == "present-read")
    check("shape-lookup-missing",
          driver.shape_of(renamed_derived()["circuits"], "no_such_circuit") is None)
    bad_caps = [
        {**renamed_derived(), "id": "other-id"},
        {**renamed_derived(), "cell": 1},
        {**renamed_derived(), "keyWidth": 16},
        {**renamed_derived(), "valueWidth": 4},
        {**renamed_derived(), "circuits": []},
        {**renamed_derived(), "circuits": [
            {"compactName": "x", "queryShape": "bulk-mixed"}]},
        {**renamed_derived(), "circuits": [
            {"compactName": "", "queryShape": "present-read"}]},
        {**renamed_derived(), "circuits": [
            {"compactName": "dup", "queryShape": "present-read"},
            {"compactName": "dup", "queryShape": "present-read"}]},
        "not-an-object",
    ]
    for index, bad in enumerate(bad_caps):
        try:
            driver.check_manifest_capability_header(bad)
            check(f"manifest-refusal-{index}", False)
        except driver.DriverError:
            check(f"manifest-refusal-{index}", True)

    # Loader-derived runtime report: renamed pins pass; swapped shapes refuse.
    mapping = sample_mapping()
    good_sdk = sample_sdk_report(mapping)
    try:
        pins = driver.validate_runtime_report(good_sdk, mapping, package_digest="ab" * 32)
        check("runtime-renamed-ok",
              pins["selectedEntries"]["insert"]["sourceName"] == "StoreAndFetch"
              and pins["derivedCapability"]["id"] == "c1-map-bytes32-uint64-v1")
    except driver.DriverError:
        check("runtime-renamed-ok", False)
    import copy as _copy
    swapped = _copy.deepcopy(good_sdk)
    swapped["selectedEntries"]["insert"]["queryShape"] = "present-read"
    swapped["selectedEntries"]["read"]["queryShape"] = "insert-present-read"
    try:
        driver.validate_runtime_report(swapped, mapping, package_digest="ab" * 32)
        check("runtime-swapped-shape-refused", False)
    except driver.DriverError:
        check("runtime-swapped-shape-refused", True)
    wrong_name = _copy.deepcopy(good_sdk)
    wrong_name["selectedEntries"]["read"]["sourceName"] = "OtherName"
    try:
        driver.validate_runtime_report(wrong_name, mapping, package_digest="ab" * 32)
        check("runtime-wrong-name-refused", False)
    except driver.DriverError:
        check("runtime-wrong-name-refused", True)
    wrong_order = _copy.deepcopy(good_sdk)
    wrong_order["acceptedCalls"] = [mapping["entries"]["read"], mapping["entries"]["insert"]]
    try:
        driver.validate_runtime_report(wrong_order, mapping, package_digest="ab" * 32)
        check("runtime-wrong-order-refused", False)
    except driver.DriverError:
        check("runtime-wrong-order-refused", True)
    chained = _copy.deepcopy(good_sdk)
    chained["chainSubmitted"] = True
    try:
        driver.validate_runtime_report(chained, mapping, package_digest="ab" * 32)
        check("runtime-chain-refused", False)
    except driver.DriverError:
        check("runtime-chain-refused", True)
    bad_digest = _copy.deepcopy(good_sdk)
    try:
        driver.validate_runtime_report(bad_digest, mapping, package_digest="00" * 32)
        check("runtime-digest-refused", False)
    except driver.DriverError:
        check("runtime-digest-refused", True)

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

    # Proof-service validator via the existing API: endpoint-probe 8.0.3
    # matches, 8.1.0 probe mismatches, caller-asserted never qualifies.
    validator = driver.load_proof_service_validator()
    full_profile = {"runtime": dict(validator.SUPPORTED_RUNTIME),
                    "zkir": {"version": "2.1.0"},
                    "serializer": dict(validator.SUPPORTED_SERIALIZER)}
    probe_match = validator.qualify("8.0.3", full_profile, observed_provenance="endpoint-probe")
    check("service-exact-match", probe_match["status"] == "identity-matched"
          and probe_match["serviceIdentityMatched"] is True
          and probe_match["nativeProofQualified"] is False)
    probe_mismatch = validator.qualify("8.1.0", full_profile, observed_provenance="endpoint-probe")
    check("service-81-mismatch", probe_mismatch["status"] == "mismatch-unqualified"
          and probe_mismatch["serviceIdentityMatched"] is False
          and probe_mismatch["nativeProofQualified"] is False)
    caller = validator.qualify("8.0.3", full_profile, observed_provenance="caller-asserted")
    check("service-caller-never-matched", caller["status"] == "caller-asserted-unqualified"
          and caller["serviceIdentityMatched"] is False)
    bad_profile = {"runtime": {**validator.SUPPORTED_RUNTIME, "proofServer": "8.1.0"}}
    bad_pins = validator.qualify("8.1.0", bad_profile, observed_provenance="endpoint-probe")
    check("service-pins-mandatory", bad_pins["status"] == "profile-incompatible"
          and bad_pins["serviceIdentityMatched"] is False)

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

    # Invoked-tool identity: digest pinned fresh per call, symlink target
    # recorded, Nix-store flag honest, missing refused. A Git HEAD cannot
    # identify a stale CLI; these pins do.
    with tempfile.TemporaryDirectory(prefix="map-family-tool-") as raw_tmp:
        tool = Path(raw_tmp) / "fake-cli"
        tool.write_bytes(b"#!/bin/sh\necho v1\n")
        first = driver.executable_identity(tool, label="probe CLI")
        check("tool-identity-sha",
              first["sha256"] == hashlib.sha256(b"#!/bin/sh\necho v1\n").hexdigest())
        check("tool-identity-spelling",
              first["invoked"] == str(tool) and first["realpath"] == str(tool.resolve()))
        check("tool-identity-nix-false", first["nixStoreImmutable"] is False)
        again = driver.executable_identity(tool, label="probe CLI")
        check("tool-identity-stable", again == first)
        tool.write_bytes(b"#!/bin/sh\necho v2-tampered\n")
        second = driver.executable_identity(tool, label="probe CLI")
        check("tool-identity-tamper-discriminates", second["sha256"] != first["sha256"])
        link = Path(raw_tmp) / "link-cli"
        link.symlink_to(tool)
        linked = driver.executable_identity(link, label="probe CLI")
        check("tool-identity-link-target",
              linked["realpath"] == str(tool.resolve())
              and linked["sha256"] == second["sha256"]
              and linked["invoked"] == str(link))
        try:
            driver.executable_identity(Path(raw_tmp) / "missing-cli", label="probe CLI")
            check("tool-identity-missing-refused", False)
        except driver.DriverError:
            check("tool-identity-missing-refused", True)
    check("tool-identity-nix-true",
          driver.is_nix_store_path(Path("/nix/store/abc123def-foo-1.0/bin/tool")) is True)
    check("tool-identity-nix-relative-false",
          driver.is_nix_store_path(Path("_build/default/src/cabol.exe")) is False)

    # Production runtime-root identity: resolved root path plus flat
    # production *.mjs module digests. A temp runtime with the required
    # harness-imported modules inventories exactly; tampering one module
    # changes only its pin; a root missing a required module refuses; the
    # harness script hash never equals production identity.
    with tempfile.TemporaryDirectory(prefix="map-family-runtime-") as raw_runtime:
        runtime_root = Path(raw_runtime)
        contents = {
            "loader.mjs": b"export const load = 1;\n",
            "config.mjs": b"export const config = 2;\n",
            "call.mjs": b"export const call = 3;\n",
            "witnesses.mjs": b"export const wit = 4;\n",
            "wallet.mjs": b"export const wallet = 5;\n",
            "read.mjs": b"export const read = 6;\n",
            "prove.mjs": b"export const prove = 7;\n",
            "map-capability.mjs": b"export const cap = 8;\n",
        }
        for name, data in contents.items():
            (runtime_root / name).write_bytes(data)
        (runtime_root / "notes.txt").write_text("not a module\n")
        (runtime_root / "nested").mkdir()
        (runtime_root / "nested" / "extra.mjs").write_bytes(b"ignored\n")
        identity = driver.runtime_root_identity(runtime_root)
        check("runtime-root-path",
              identity["runtimeRoot"] == str(runtime_root.resolve()))
        check("runtime-root-nix-false", identity["nixStoreImmutable"] is False)
        check("runtime-root-count", identity["moduleCount"] == len(contents)
              and set(identity["modules"]) == set(contents))
        check("runtime-root-digests",
              all(identity["modules"][name] == hashlib.sha256(data).hexdigest()
                  for name, data in contents.items()))
        check("runtime-root-ignores-nonflat",
              "notes.txt" not in identity["modules"]
              and "extra.mjs" not in identity["modules"])
        (runtime_root / "read.mjs").write_bytes(b"export const read = 666;\n")
        tampered = driver.runtime_root_identity(runtime_root)
        check("runtime-root-tamper-discriminates",
              tampered["modules"]["read.mjs"] != identity["modules"]["read.mjs"]
              and all(tampered["modules"][name] == identity["modules"][name]
                      for name in contents if name != "read.mjs"))
        (runtime_root / "prove.mjs").unlink()
        try:
            driver.runtime_root_identity(runtime_root)
            check("runtime-root-missing-refused", False)
        except driver.DriverError:
            check("runtime-root-missing-refused", True)
        try:
            driver.runtime_root_identity(runtime_root / "no-such-root")
            check("runtime-root-absent-refused", False)
        except driver.DriverError:
            check("runtime-root-absent-refused", True)
    check("runtime-root-nix-discriminator",
          driver.is_nix_store_path(Path(
              "/nix/store/7qpicky4q5zw3a2zy1wpv08jxgrzky1k-cabol-midnight-runtime-1.0.0"
              "/share/cabol/midnight")) is True)
    check("runtime-root-requires-harness-imports",
          set(driver.REQUIRED_RUNTIME_MODULES)
          >= {"loader.mjs", "config.mjs", "call.mjs", "witnesses.mjs",
              "wallet.mjs", "read.mjs", "prove.mjs"})
    # The harness script hash never stands in for production runtime
    # identity: a real temp inventory carries no harness field, and the
    # harness basename is not a production module.
    with tempfile.TemporaryDirectory(prefix="map-family-runtime-harness-") as raw_second:
        second_root = Path(raw_second)
        for name in driver.REQUIRED_RUNTIME_MODULES:
            (second_root / name).write_bytes(f"// {name}\n".encode())
        second_identity = driver.runtime_root_identity(second_root)
        check("runtime-root-not-harness",
              "runtimeScriptSha256" not in second_identity
              and driver.RUNTIME_SCRIPT.name not in second_identity["modules"]
              and second_identity["modules"]["loader.mjs"] != driver.sha256(driver.RUNTIME_SCRIPT))

    # terminate_group regression: the leader exits on TERM while an owned
    # grandchild ignores TERM (SIG_IGN survives its exec of sleep). A bare
    # communicate return would leak the group; the driver must KILL it.
    leader = subprocess.Popen(
        ["sh", "-c", "sh -c 'trap \"\" TERM; exec sleep 120' & wait"],
        stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
        start_new_session=True)
    try:
        driver.terminate_group(leader, grace=2)
        check("terminate-group-leader-reaped", leader.returncode is not None)
        check("terminate-group-no-survivors", not driver.group_alive(leader.pid))
    finally:
        if driver.group_alive(leader.pid):
            try:
                os.killpg(leader.pid, signal.SIGKILL)
            except ProcessLookupError:
                pass
        try:
            leader.communicate(timeout=5)
        except subprocess.TimeoutExpired:
            pass
        check("terminate-group-cleanup", not driver.group_alive(leader.pid))

    # run_command timeout lifecycle through the real entry: a cooperative
    # lineage (default TERM disposition throughout) exceeds its deadline;
    # the driver reports the timeout without leaking raw output, stays
    # bounded, and leaves the owned group dead. The TERM-ignoring lineage
    # above already proves the KILL path; this proves the timeout path.
    with tempfile.TemporaryDirectory(prefix="map-family-timeout-") as raw_private:
        private = Path(raw_private)
        pid_file = private / "grandchild.pid"
        started = time.monotonic()
        try:
            driver.run_command(
                "probe-timeout",
                ["sh", "-c",
                 f"sleep 30 & echo $! > {pid_file}; wait"],
                cwd=ROOT, env={"PATH": os.environ.get("PATH", "/bin:/usr/bin")},
                timeout=2, private_dir=private)
            check("run-command-timeout-refused", False)
        except driver.DriverError as error:
            check("run-command-timeout-refused", "exceeded its 2s deadline" in str(error))
            check("run-command-timeout-no-raw-leak",
                  "sleep" not in str(error) and "$!" not in str(error))
        elapsed = time.monotonic() - started
        check("run-command-timeout-bounded", elapsed < 30)
        try:
            grandchild = int(pid_file.read_text().strip())
        except (OSError, ValueError):
            grandchild = -1
        if grandchild <= 0:
            check("run-command-timeout-group-dead", False)
        else:
            survived = True
            reap_deadline = time.monotonic() + 5.0
            while survived and time.monotonic() < reap_deadline:
                try:
                    os.kill(grandchild, 0)
                except ProcessLookupError:
                    survived = False
                except PermissionError:
                    pass
                if survived:
                    time.sleep(0.05)
            check("run-command-timeout-group-dead", not survived)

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
              and summary.get("capabilityHeader", {}).get("id") == "c1-map-bytes32-uint64-v1"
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
