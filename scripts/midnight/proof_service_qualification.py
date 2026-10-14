#!/usr/bin/env python3
"""Exact proof-service version qualification gate for Midnight native runs.

Compares the observed proof-server identity against the pinned profile before
any native qualification is claimed. The profile pins the deployed service line
``8.0.3``; the pinned-source build at ``b355195`` reports ``8.1.0``. Those two
identities are distinct: an observed ``8.1.0`` against a ``8.0.3`` profile is a
mismatch and is never relabelled as qualified.

Statuses: ``qualified`` (exact match only), ``mismatch-unqualified``,
``mock-unqualified`` (any ``--mock`` run), ``profile-incompatible``, ``error``.
Mock runs are marked and never qualify. Real-service results are separate.

Exit codes: 0 qualified; 1 mismatch/mock/incompatible (report still written);
2 usage or fetch error.
"""

import argparse
import json
import sys
from pathlib import Path
from urllib.parse import urlsplit, urlunsplit
from urllib.request import urlopen

FORMAT = "cabol-midnight-proof-service-qualification"
REPORT_VERSION = 1

PROFILE_PROOF_SERVER = "8.0.3"
KNOWN_SOURCE_BUILT_VERSION = "8.1.0"
EXPECTED_IMAGE = "midnightntwrk/proof-server:8.0.3"
SOURCE_REVISION = "b3551952593f44e82308ca4802bfb849453ea199"
CARGO_LOCK_SHA256 = (
    "c24063a5f8409c80a679ceeb330c38bfe19692098589f5510ca35c836aca240a"
)
SUPPORTED_RUNTIME = {
    "nodeMajor": 24,
    "compactRuntime": "0.16.0",
    "compactJs": "2.5.0",
    "midnightJs": "4.0.4",
    "walletFacade": "3.0.0",
    "proofServer": PROFILE_PROOF_SERVER,
}
SUPPORTED_ZKIR_VERSION = "2.1.0"
SUPPORTED_SERIALIZER = {"kind": "cabol-ocaml", "format": "ir-source-v2",
                        "major": 2, "minor": 0}


def redact_endpoint(endpoint):
    """Strip credentials, query and fragment; keep only scheme/host/port/path."""
    try:
        parts = urlsplit(endpoint)
    except ValueError:
        return "<unparsable-endpoint>"
    netloc = parts.hostname or ""
    if parts.port:
        netloc += f":{parts.port}"
    if not netloc:
        return "<unparsable-endpoint>"
    return urlunsplit((parts.scheme, netloc, parts.path or "", "", ""))


def fetch_version(endpoint, timeout=5):
    url = endpoint.rstrip("/") + "/version"
    try:
        with urlopen(url, timeout=timeout) as response:
            return response.read().decode().strip()
    except Exception as exc:
        raise RuntimeError(f"cannot read {redact_endpoint(endpoint)}/version: {exc}")


def check_profile(profile):
    """Return (findings, profile_pins). Never touches credentials/wallet paths."""
    findings = []

    def record(name, expected, observed):
        findings.append({"check": name, "expected": expected,
                         "observed": observed, "ok": observed == expected})

    if not isinstance(profile, dict):
        return findings, {}
    # Accept both the bare profile object and the protocol wrapper that nests
    # it under "profile" (e.g. protocol-v1.json).
    container = profile
    if "runtime" not in container and isinstance(container.get("profile"), dict):
        container = container["profile"]
    runtime = container.get("runtime", {})
    if not isinstance(runtime, dict):
        return findings, {}
    for key, expected in SUPPORTED_RUNTIME.items():
        record(f"profile.runtime.{key}", expected, runtime.get(key))
    zkir = container.get("zkir", {})
    if isinstance(zkir, dict):
        record("profile.zkir.version", SUPPORTED_ZKIR_VERSION, zkir.get("version"))
    serializer = container.get("serializer", {})
    if isinstance(serializer, dict):
        for key, expected in SUPPORTED_SERIALIZER.items():
            record(f"profile.serializer.{key}", expected, serializer.get(key))
    pins = {"proofServer": runtime.get("proofServer"),
            "zkir": zkir.get("version") if isinstance(zkir, dict) else None,
            "serializer": {k: serializer.get(k) for k in SUPPORTED_SERIALIZER}
            if isinstance(serializer, dict) else {}}
    return findings, pins


def unwrap_profile(profile):
    if isinstance(profile, dict) and "runtime" not in profile \
            and isinstance(profile.get("profile"), dict):
        return profile["profile"]
    return profile


def qualify(observed, profile, build_info=None, mock=False):
    findings, pins = check_profile(profile)
    profile_ok = bool(findings) and all(f["ok"] for f in findings)
    container = unwrap_profile(profile) if isinstance(profile, dict) else {}
    profile_pin = (container.get("runtime", {}) or {}).get("proofServer")
    notes = []
    if profile_pin != PROFILE_PROOF_SERVER:
        notes.append(f"profile pins proofServer {profile_pin!r}, "
                     f"not the supported {PROFILE_PROOF_SERVER!r}")
    if observed == KNOWN_SOURCE_BUILT_VERSION and profile_pin == PROFILE_PROOF_SERVER:
        notes.append("observed 8.1.0 is the pinned-source build "
                     "(b355195 Cargo 8.1.0); it is a compatibility probe, "
                     "not qualification of the 8.0.3 service line")
    if build_info is not None:
        cargo_version = build_info.get("cargoPackageVersion")
        source_rev = build_info.get("sourceRevision")
        lock = build_info.get("cargoLockSha256")
        findings.append({"check": "build-info.sourceRevision",
                         "expected": SOURCE_REVISION, "observed": source_rev,
                         "ok": source_rev == SOURCE_REVISION})
        findings.append({"check": "build-info.cargoLockSha256",
                         "expected": CARGO_LOCK_SHA256, "observed": lock,
                         "ok": lock == CARGO_LOCK_SHA256})
        if cargo_version != observed:
            notes.append(f"build-info reports cargo {cargo_version!r} "
                         f"but service observed {observed!r}")
        if cargo_version == KNOWN_SOURCE_BUILT_VERSION \
                and profile_pin == PROFILE_PROOF_SERVER:
            notes.append("build-info 8.1.0 confirms a source-built probe binary; "
                         "exact 8.0.3 service still requires "
                         f"{EXPECTED_IMAGE}")
    service_match = observed == profile_pin
    if not service_match:
        notes.append(f"observed service {observed!r} does not equal "
                     f"profile pin {profile_pin!r}")
    if mock:
        status = "mock-unqualified"
    elif not profile_ok:
        status = "profile-incompatible"
    elif service_match and observed == PROFILE_PROOF_SERVER:
        status = "qualified"
    else:
        status = "mismatch-unqualified"
    report = {"format": FORMAT, "version": REPORT_VERSION, "mock": bool(mock),
              "status": status, "qualified": status == "qualified",
              "expectedImage": EXPECTED_IMAGE,
              "profilePin": profile_pin, "observedVersion": observed,
              "profilePins": pins, "checks": findings, "notes": notes}
    return report


def run_self_test():
    base = {"runtime": dict(SUPPORTED_RUNTIME),
            "zkir": {"version": "2.1.0"},
            "serializer": dict(SUPPORTED_SERIALIZER)}
    cases = []

    report = qualify("8.0.3", base)
    cases.append(("exact-8.0.3-qualifies",
                  report["status"] == "qualified" and report["qualified"]))

    report = qualify("8.1.0", base)
    cases.append(("8.1.0-vs-8.0.3-is-mismatch",
                  report["status"] == "mismatch-unqualified"
                  and not report["qualified"]
                  and report["observedVersion"] == "8.1.0"
                  and report["profilePin"] == "8.0.3"))

    report = qualify("8.0.3", base, mock=True)
    cases.append(("mock-never-qualifies",
                  report["status"] == "mock-unqualified"
                  and report["mock"] and not report["qualified"]))

    wrong = {"runtime": dict(SUPPORTED_RUNTIME, proofServer="9.9.9"),
             "zkir": {"version": "2.1.0"},
             "serializer": dict(SUPPORTED_SERIALIZER)}
    report = qualify("9.9.9", wrong)
    cases.append(("wrong-profile-pin-is-incompatible",
                  report["status"] == "profile-incompatible"
                  and not report["qualified"]))

    build = {"cargoPackageVersion": "8.1.0", "sourceRevision": SOURCE_REVISION,
             "cargoLockSha256": CARGO_LOCK_SHA256}
    report = qualify("8.1.0", base, build_info=build)
    cases.append(("source-built-8.1.0-build-info-stays-mismatch",
                  report["status"] == "mismatch-unqualified"
                  and any("compatibility probe" in n for n in report["notes"])))

    report = qualify("8.0.3", {"profile": base})
    cases.append(("protocol-wrapper-profile-qualifies",
                  report["status"] == "qualified" and report["qualified"]))

    failed = [name for name, ok in cases if not ok]
    for name, ok in cases:
        print(f"{'PASS' if ok else 'FAIL'} {name}", flush=True)
    if failed:
        print(f"self-test: {len(failed)} failing: {', '.join(failed)}",
              file=sys.stderr)
        return 1
    print("self-test: 6/6 passed (all mock/offline; no service contacted)",
          flush=True)
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--profile", type=Path)
    parser.add_argument("--observed-version")
    parser.add_argument("--endpoint")
    parser.add_argument("--build-info", type=Path, default=None)
    parser.add_argument("--mock", action="store_true",
                        help="mark this run as mock; it can never qualify")
    parser.add_argument("--report", type=Path, default=None)
    parser.add_argument("--self-test", action="store_true")
    options = parser.parse_args(argv)

    if options.self_test:
        return run_self_test()
    if options.profile is None:
        parser.error("--profile is required (or use --self-test)")
    if (options.observed_version is None) == (options.endpoint is None):
        parser.error("give exactly one of --observed-version or --endpoint")
    try:
        profile = json.loads(options.profile.read_text())
    except Exception as exc:
        print(f"error: cannot read profile: {exc}", file=sys.stderr)
        return 2
    if options.endpoint is not None:
        try:
            observed = fetch_version(options.endpoint)
        except RuntimeError as exc:
            print(f"error: {exc}", file=sys.stderr)
            return 2
        endpoint_record = redact_endpoint(options.endpoint)
    else:
        observed = options.observed_version.strip()
        endpoint_record = None
    build_info = None
    if options.build_info is not None:
        try:
            build_info = json.loads(options.build_info.read_text())
        except Exception as exc:
            print(f"error: cannot read build-info: {exc}", file=sys.stderr)
            return 2
    report = qualify(observed, profile, build_info=build_info,
                     mock=options.mock)
    report["profilePath"] = str(options.profile)
    if endpoint_record is not None:
        report["endpoint"] = endpoint_record
    if options.build_info is not None:
        report["buildInfoPath"] = str(options.build_info)
    text = json.dumps(report, indent=2, sort_keys=True) + "\n"
    if options.report is not None:
        options.report.parent.mkdir(parents=True, exist_ok=True)
        options.report.write_text(text)
    else:
        sys.stdout.write(text)
    print(f"proof-service-qualification: {report['status']} "
          f"(observed={observed!r} profile={report['profilePin']!r} "
          f"mock={report['mock']})", file=sys.stderr)
    return 0 if report["status"] == "qualified" else 1


if __name__ == "__main__":
    sys.exit(main())
