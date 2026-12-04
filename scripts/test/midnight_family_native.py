#!/usr/bin/env python3
"""Explicit real-tool/SDK/proof check. Requires a running proof server and profile."""
import argparse
import hashlib
import json
import os
from pathlib import Path
import subprocess
from urllib.request import urlopen

ROOT = Path(__file__).resolve().parents[2]
CASES = [
    ("cabol", "cabol", "STATE IS UNCHANGED"),
    ("adabasic", "abas", "STATE IS UNCHANGED"),
    ("pascard", "pascard", "PasCard requirement failed"),
    ("karda", "karda", "STATE IS UNCHANGED"),
    ("cardalog", "clog", "The finite transition relation has no matching case"),
]


def run(command, timeout=180):
    result = subprocess.run(list(map(str, command)), cwd=ROOT, capture_output=True,
                            text=True, timeout=timeout)
    if result.returncode:
        raise RuntimeError((command, result.returncode, result.stdout, result.stderr))
    return json.loads(result.stdout)


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--profile", type=Path, required=True)
    parser.add_argument("--runtime-root", type=Path, required=True)
    parser.add_argument("--report", type=Path, required=True)
    options = parser.parse_args()
    profile = options.profile.resolve()
    selected = json.loads(profile.read_text())
    endpoint = selected["endpoints"]["proofServer"].rstrip("/")
    observed = urlopen(endpoint + "/version", timeout=5).read().decode().strip()
    directory = ROOT / "build/midnight-family-native"
    directory.mkdir(parents=True, exist_ok=True)
    scenarios = directory / "scenarios.json"
    scenarios.write_text(json.dumps({"format": "cabol-midnight-proof-scenarios", "version": 1,
        "scenarios": [{"privateState": {}, "calls": [
            {"entrypoint": "transition", "arguments": [{"kind": "boolean", "value": value}]}
            for value in (True, False)]}]}) + "\n")
    cabol = ROOT / "_build/default/src/cabol.exe"
    rows = []
    for language, extension, message in CASES:
        source = ROOT / ("test/midnight_product/boolean/boolean_transition.cabol" if language == "cabol"
                        else f"test/midnight_family/fixtures/boolean_transition.{extension}")
        cli = cabol if language == "cabol" else ROOT / f"_build/default/src/{language}/{language}_main.exe"
        bundle = directory / language
        checked = run([cli, "check", source, "--json"])
        compiled = run([cli, "compile", source, "-o", bundle, "--profile", profile, "--timeout", "120", "--json"])
        sdk = run(["node", ROOT / "scripts/test/midnight_boolean_runtime.mjs", bundle,
                   options.runtime_root.resolve(), message], 60)
        proof = run([cabol, "check", bundle, "--prove", scenarios, "--profile", profile, "--timeout", "120", "--json"])
        assert proof["proofVerified"] is True and proof["proofCount"] == 2
        assert proof["packageDigest"] == compiled["packageDigest"]
        abi = json.loads((bundle / "contract.midnight-abi.json").read_text())
        assert abi["frontendProvenance"]["frontend"] == language
        manifest = json.loads((bundle / "manifest.json").read_text())
        digest = hashlib.sha256(source.read_bytes()).hexdigest()
        assert manifest["sourceDigestSha256"] == digest
        rows.append({"frontend": language, "source": str(source.relative_to(ROOT)),
                     "sourceSha256": digest, "sourceCheck": checked, "compile": compiled,
                     "sdk": sdk, "proof": proof})
        print(f"{language}: public compile, SDK cycle, two ledger-verified proofs passed", flush=True)
    report = {"format": "cabol-midnight-boolean-family-validation", "version": 1,
        "candidate": subprocess.check_output(["git", "rev-parse", "HEAD"], cwd=ROOT, text=True).strip(),
        "nativeTool": {"version": "2.1.0", "sourceRevision": manifest["profile"]["serializer"]["revision"],
                       "sha256": manifest["profile"]["zkir"]["sha256"]},
        "proofServer": {"observedVersion": observed, "profileVersion": selected["runtime"]["proofServer"],
                        "qualification": "local-compatibility-probe", "profileVersionQualified": False},
        "sdk": {"compactRuntime": "0.16.0", "ledger": "8.1.2",
                "strictContractAndNativeProofVerification": True,
                "isolatedLedgerBalancingAndSignatures": False},
        "languages": rows, "limits": {"chainSubmission": "not-requested", "mapProductAdmission": "refused",
            "postWriteReadAdmission": "query-order-interleaved", "familyScope": "Boolean public state and unit entries"}}
    options.report.parent.mkdir(parents=True, exist_ok=True)
    options.report.write_text(json.dumps(report, indent=2) + "\n")


if __name__ == "__main__":
    main()
