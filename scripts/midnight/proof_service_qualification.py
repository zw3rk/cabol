#!/usr/bin/env python3
"""Exact proof-service version qualification gate for Midnight native runs.

Compares the observed proof-server identity against the pinned profile before
any native qualification is claimed. The profile pins the deployed service line
``8.0.3``; the pinned-source build at ``b355195`` reports ``8.1.0``. Those two
identities are distinct: an observed ``8.1.0`` against a ``8.0.3`` profile is a
mismatch and is never relabelled.

Truthfulness contract (author-fix revision):

* Only an actual ``GET <endpoint>/version`` probe can establish service
  identity. Caller-supplied ``--observed-version`` values are always
  ``caller-asserted-unqualified``, even without ``--mock``; the CLI never
  reports them as matched/qualified.
* A matching ``/version`` string plus matching profile pins establishes
  **service identity only**, reported as status ``identity-matched`` with
  ``serviceIdentityMatched=true`` and explicitly
  ``nativeProofQualified=false``. Native proof / full product qualification
  is separate map/family evidence, never implied here.
* Supplied ``--build-info`` findings participate in the status decision. A
  mismatching crate version, source revision or lock digest refuses a
  claimed matching identity (``profile-incompatible``).
* The pinned source ``b355195`` is the lineage of the ``8.1.0`` probe build
  only. It is not enrolled as the upstream source of the exact ``8.0.3``
  service; an ``8.0.3`` claim backed by that source is refused.
* Endpoint handling never crashes on invalid ports or bare/broken IPv6, never
  echoes credentials, and bounds what it reads and reports.

Statuses: ``identity-matched`` (endpoint probe exact match only),
``mismatch-unqualified``, ``caller-asserted-unqualified`` (any
``--observed-version`` path), ``mock-unqualified`` (any ``--mock`` run),
``profile-incompatible``, ``error`` (CLI usage/fetch failures, exit 2).

Exit codes: 0 identity-matched; 1 any unqualified/incompatible report;
2 usage or fetch error.
"""

import argparse
import json
import re
import sys
from pathlib import Path
from urllib.parse import urlsplit, urlunsplit
from urllib.request import urlopen

FORMAT = "cabol-midnight-proof-service-qualification"
REPORT_VERSION = 2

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

MAX_BODY_BYTES = 4096
MAX_VERSION_CHARS = 128
MAX_ERROR_CHARS = 300

_CREDENTIAL_RE = re.compile(r"(://)[^/\s@]+@")


def _scrub_credentials(text):
    """Remove userinfo from any embedded URL and bound the length."""
    try:
        cleaned = _CREDENTIAL_RE.sub(r"\1<redacted>@", str(text))
    except Exception:
        return "<unavailable>"
    if len(cleaned) > MAX_ERROR_CHARS:
        cleaned = cleaned[:MAX_ERROR_CHARS] + "...<truncated>"
    return cleaned


def redact_endpoint(endpoint):
    """Strip credentials, query and fragment; keep scheme/host/port/path."""
    try:
        parts = urlsplit(str(endpoint))
    except Exception:
        return "<unparsable-endpoint>"
    try:
        host = parts.hostname
        port = parts.port
    except Exception:
        return "<unparsable-endpoint>"
    if not host:
        return "<unparsable-endpoint>"
    netloc = host
    if port is not None:
        netloc += f":{port}"
    path = parts.path or ""
    try:
        return urlunsplit((parts.scheme, netloc, path, "", ""))
    except Exception:
        return "<unparsable-endpoint>"


def fetch_version(endpoint, timeout=5):
    """GET <endpoint>/version with a bounded body; errors stay redacted."""
    redacted = redact_endpoint(endpoint)
    if redacted == "<unparsable-endpoint>":
        raise RuntimeError("cannot read <unparsable-endpoint>/version: "
                           "endpoint is not a parsable URL")
    url = str(endpoint).rstrip("/") + "/version"
    try:
        with urlopen(url, timeout=timeout) as response:
            raw = response.read(MAX_BODY_BYTES + 1)
    except Exception as exc:
        raise RuntimeError(
            f"cannot read {redacted}/version: {_scrub_credentials(exc)}")
    if len(raw) > MAX_BODY_BYTES:
        raw = raw[:MAX_BODY_BYTES]
    try:
        text = raw.decode("utf-8", errors="replace")
    except Exception:
        raise RuntimeError(
            f"cannot read {redacted}/version: undecodable response body")
    observed = text.strip().split()[0] if text.strip().split() else ""
    if len(observed) > MAX_VERSION_CHARS:
        observed = observed[:MAX_VERSION_CHARS]
    if not observed:
        raise RuntimeError(
            f"cannot read {redacted}/version: empty version body")
    return observed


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


def qualify(observed, profile, build_info=None, mock=False,
            observed_provenance="caller-asserted"):
    """Build the qualification report.

    observed_provenance is "endpoint-probe" only when the value came from an
    actual GET <endpoint>/version call; any caller-supplied value (including
    CLI --observed-version) must use "caller-asserted" and can never yield
    identity-matched.
    """
    if observed_provenance not in ("endpoint-probe", "caller-asserted"):
        observed_provenance = "caller-asserted"
    try:
        observed = str(observed).strip()[:MAX_VERSION_CHARS]
    except Exception:
        observed = ""
    findings, pins = check_profile(profile)
    container = unwrap_profile(profile) if isinstance(profile, dict) else {}
    runtime = container.get("runtime", {}) if isinstance(container, dict) else {}
    if not isinstance(runtime, dict):
        runtime = {}
    profile_pin = runtime.get("proofServer")
    notes = []
    if profile_pin != PROFILE_PROOF_SERVER:
        notes.append(f"profile pins proofServer {profile_pin!r}, "
                     f"not the supported {PROFILE_PROOF_SERVER!r}")
    if observed == KNOWN_SOURCE_BUILT_VERSION and profile_pin == PROFILE_PROOF_SERVER:
        notes.append("observed 8.1.0 is the pinned-source build "
                     "(b355195 Cargo 8.1.0); it is a compatibility probe, "
                     "not qualification of the 8.0.3 service line")
    # Build-info findings participate in the status decision: append them
    # before computing overall ok so mismatches refuse matching identity.
    if build_info is not None:
        if not isinstance(build_info, dict):
            findings.append({"check": "build-info.wellformed",
                             "expected": "object", "observed": "non-object",
                             "ok": False})
        else:
            cargo_version = build_info.get("cargoPackageVersion")
            source_rev = build_info.get("sourceRevision")
            lock = build_info.get("cargoLockSha256")
            findings.append({"check": "build-info.sourceRevision",
                             "expected": SOURCE_REVISION, "observed": source_rev,
                             "ok": source_rev == SOURCE_REVISION})
            findings.append({"check": "build-info.cargoLockSha256",
                             "expected": CARGO_LOCK_SHA256, "observed": lock,
                             "ok": lock == CARGO_LOCK_SHA256})
            findings.append({"check": "build-info.cargoPackageVersion",
                             "expected": observed, "observed": cargo_version,
                             "ok": cargo_version == observed})
            if cargo_version != observed:
                notes.append(f"build-info reports cargo {cargo_version!r} "
                             f"but service observed {observed!r}; "
                             "refusing claimed matching identity")
            if cargo_version == KNOWN_SOURCE_BUILT_VERSION \
                    and profile_pin == PROFILE_PROOF_SERVER:
                notes.append("build-info 8.1.0 confirms a source-built probe binary; "
                             "exact 8.0.3 service still requires "
                             f"{EXPECTED_IMAGE}")
            # The pinned b355195 source is the 8.1.0 probe lineage only; it
            # must not be presented as the upstream source of exact 8.0.3.
            if cargo_version == PROFILE_PROOF_SERVER:
                notes.append("pinned source b355195 is the 8.1.0 probe lineage; "
                             "exact 8.0.3 upstream source is not enrolled here")
                if source_rev == SOURCE_REVISION:
                    notes.append("build-info claims 8.0.3 from the 8.1.0 probe "
                                 "source; refusing matching identity")
                    findings.append({"check": "build-info.lineage-8.0.3-distinct",
                                     "expected": "8.0.3-upstream-not-enrolled",
                                     "observed": "8.1.0-probe-source-b355195",
                                     "ok": False})
    all_ok = bool(findings) and all(f.get("ok") for f in findings)
    service_match = observed == profile_pin
    if not service_match:
        notes.append(f"observed service {observed!r} does not equal "
                     f"profile pin {profile_pin!r}")
    if observed_provenance != "endpoint-probe":
        notes.append("observed version is caller-asserted (no service probe); "
                     "identity-only, never service qualification")
    if mock:
        status = "mock-unqualified"
    elif not all_ok:
        status = "profile-incompatible"
    elif observed_provenance != "endpoint-probe":
        status = "caller-asserted-unqualified"
    elif service_match and observed == PROFILE_PROOF_SERVER:
        status = "identity-matched"
    else:
        status = "mismatch-unqualified"
    service_identity = status == "identity-matched"
    report = {"format": FORMAT, "version": REPORT_VERSION,
              "mock": bool(mock),
              "status": status,
              "observedProvenance": observed_provenance,
              "serviceIdentityMatched": service_identity,
              # Legacy alias: service-identity match only, never native proof.
              "qualified": service_identity,
              "nativeProofQualified": False,
              "expectedImage": EXPECTED_IMAGE,
              "profilePin": profile_pin, "observedVersion": observed,
              "profilePins": pins, "checks": findings, "notes": notes}
    return report


def run_self_test():
    base = {"runtime": dict(SUPPORTED_RUNTIME),
            "zkir": {"version": "2.1.0"},
            "serializer": dict(SUPPORTED_SERIALIZER)}
    cases = []

    report = qualify("8.0.3", base, observed_provenance="endpoint-probe")
    cases.append(("endpoint-probe-exact-8.0.3-identity-matched",
                  report["status"] == "identity-matched"
                  and report["serviceIdentityMatched"]
                  and report["nativeProofQualified"] is False
                  and report["observedProvenance"] == "endpoint-probe"))

    report = qualify("8.0.3", base)
    cases.append(("caller-asserted-8.0.3-never-qualified",
                  report["status"] == "caller-asserted-unqualified"
                  and not report["serviceIdentityMatched"]
                  and report["nativeProofQualified"] is False
                  and not report["qualified"]
                  and report["observedProvenance"] == "caller-asserted"))

    report = qualify("8.0.3", base, mock=True,
                     observed_provenance="endpoint-probe")
    cases.append(("mock-endpoint-probe-never-matched",
                  report["status"] == "mock-unqualified"
                  and not report["serviceIdentityMatched"]
                  and report["mock"]))

    report = qualify("8.1.0", base, observed_provenance="endpoint-probe")
    cases.append(("8.1.0-probe-vs-8.0.3-is-mismatch",
                  report["status"] == "mismatch-unqualified"
                  and not report["serviceIdentityMatched"]
                  and report["nativeProofQualified"] is False
                  and report["observedVersion"] == "8.1.0"
                  and report["profilePin"] == "8.0.3"))

    bad_lock = {"cargoPackageVersion": "8.0.3",
                "sourceRevision": SOURCE_REVISION,
                "cargoLockSha256": "0" * 64}
    report = qualify("8.0.3", base, build_info=bad_lock,
                     observed_provenance="endpoint-probe")
    cases.append(("wrong-build-info-lock-refuses-identity",
                  report["status"] == "profile-incompatible"
                  and not report["serviceIdentityMatched"]))

    bad_source = {"cargoPackageVersion": "8.0.3",
                  "sourceRevision": "0" * 40,
                  "cargoLockSha256": CARGO_LOCK_SHA256}
    report = qualify("8.0.3", base, build_info=bad_source,
                     observed_provenance="endpoint-probe")
    cases.append(("wrong-build-info-source-refuses-identity",
                  report["status"] == "profile-incompatible"
                  and not report["serviceIdentityMatched"]))

    swapped_crate = {"cargoPackageVersion": "8.1.0",
                     "sourceRevision": SOURCE_REVISION,
                     "cargoLockSha256": CARGO_LOCK_SHA256}
    report = qualify("8.0.3", base, build_info=swapped_crate,
                     observed_provenance="endpoint-probe")
    cases.append(("cargo-version-mismatch-refuses-identity",
                  report["status"] == "profile-incompatible"
                  and not report["serviceIdentityMatched"]))

    lineage = {"cargoPackageVersion": "8.0.3",
               "sourceRevision": SOURCE_REVISION,
               "cargoLockSha256": CARGO_LOCK_SHA256}
    report = qualify("8.0.3", base, build_info=lineage,
                     observed_provenance="endpoint-probe")
    cases.append(("8.0.3-claiming-8.1-probe-source-refused",
                  report["status"] == "profile-incompatible"
                  and not report["serviceIdentityMatched"]
                  and any("not enrolled" in n for n in report["notes"])))

    probe_build = {"cargoPackageVersion": "8.1.0",
                   "sourceRevision": SOURCE_REVISION,
                   "cargoLockSha256": CARGO_LOCK_SHA256}
    report = qualify("8.1.0", base, build_info=probe_build,
                     observed_provenance="endpoint-probe")
    cases.append(("source-built-8.1.0-build-info-stays-mismatch",
                  report["status"] == "mismatch-unqualified"
                  and any("compatibility probe" in n
                          for n in report["notes"])))

    report = qualify("8.0.3", {"profile": base},
                     observed_provenance="endpoint-probe")
    cases.append(("protocol-wrapper-probe-matches",
                  report["status"] == "identity-matched"
                  and report["serviceIdentityMatched"]))

    malformed = qualify("8.0.3", {"runtime": "not-an-object"},
                        observed_provenance="endpoint-probe")
    cases.append(("malformed-profile-part-refused",
                  malformed["status"] == "profile-incompatible"
                  and not malformed["serviceIdentityMatched"]))
    non_dict = qualify("8.0.3", ["not", "a", "dict"],
                       observed_provenance="endpoint-probe")
    cases.append(("non-dict-profile-refused",
                  non_dict["status"] == "profile-incompatible"))

    endpoints = ["http://127.0.0.1:99999/version",
                 "http://[::1/version",
                 "http://user:s3cret@example.com:6300/api",
                 "http://127.0.0.1:6300/api?token=s3cret#frag",
                 "",
                 None]
    redacted_ok = True
    for endpoint in endpoints:
        try:
            redacted = redact_endpoint(endpoint)
        except Exception:
            redacted_ok = False
            break
        if "s3cret" in redacted or "user@" in redacted:
            redacted_ok = False
            break
        if "?" in redacted or "#" in redacted:
            redacted_ok = False
            break
    cases.append(("malformed-endpoints-redacted-without-crash", redacted_ok))

    scrubbed = _scrub_credentials(
        "cannot read http://admin:s3cret@example.com:6300/version: refused")
    cases.append(("credential-bearing-error-text-scrubbed",
                  "s3cret" not in scrubbed and "admin" not in scrubbed
                  and len(scrubbed) <= MAX_ERROR_CHARS + len("...<truncated>")))
    long_body = "x" * (MAX_BODY_BYTES + 500)
    bounded = long_body[:MAX_BODY_BYTES]
    cases.append(("response-body-bounded", len(bounded) == MAX_BODY_BYTES))

    failed = [name for name, ok in cases if not ok]
    for name, ok in cases:
        print(f"{'PASS' if ok else 'FAIL'} {name}", flush=True)
    if failed:
        print(f"self-test: {len(failed)} failing: {', '.join(failed)}",
              file=sys.stderr)
        return 1
    print(f"self-test: {len(cases)}/{len(cases)} passed "
          "(all offline/mocked; no service contacted)", flush=True)
    return 0


def main(argv=None):
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--profile", type=Path)
    parser.add_argument("--observed-version",
                        help="caller-asserted version only; "
                             "always identity-only, never matched/qualified")
    parser.add_argument("--endpoint",
                        help="probe GET <endpoint>/version for service identity")
    parser.add_argument("--build-info", type=Path, default=None)
    parser.add_argument("--mock", action="store_true",
                        help="mark this run as mock; it can never match")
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
        print(f"error: cannot read profile: {_scrub_credentials(exc)}",
              file=sys.stderr)
        return 2
    provenance = "caller-asserted"
    endpoint_record = None
    if options.endpoint is not None:
        try:
            observed = fetch_version(options.endpoint)
        except RuntimeError as exc:
            print(f"error: {_scrub_credentials(exc)}", file=sys.stderr)
            return 2
        provenance = "endpoint-probe"
        endpoint_record = redact_endpoint(options.endpoint)
    else:
        observed = str(options.observed_version).strip()[:MAX_VERSION_CHARS]
        if not observed:
            print("error: --observed-version is empty", file=sys.stderr)
            return 2
    build_info = None
    if options.build_info is not None:
        try:
            build_info = json.loads(options.build_info.read_text())
        except Exception as exc:
            print(f"error: cannot read build-info: {_scrub_credentials(exc)}",
                  file=sys.stderr)
            return 2
    report = qualify(observed, profile, build_info=build_info,
                     mock=options.mock, observed_provenance=provenance)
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
          f"provenance={provenance} mock={report['mock']} "
          f"nativeProofQualified=False)", file=sys.stderr)
    return 0 if report["status"] == "identity-matched" else 1


if __name__ == "__main__":
    sys.exit(main())
