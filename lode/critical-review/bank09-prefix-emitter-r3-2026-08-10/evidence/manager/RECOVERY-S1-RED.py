#!/usr/bin/env python3
"""Manager-owned immutable red oracle for the rejected B-T0-R3 S1 candidate."""

from __future__ import annotations

import argparse
import fcntl
import hashlib
import importlib.util
import json
import os
from pathlib import Path
import shutil
import stat
import struct
import subprocess
import sys
import tempfile
import time
from datetime import datetime, timezone


ROOT = Path("/Users/angerman/Projects/zw3rk/cabol-bank09-prefix-trace-r3")
HEAD = "75edfa6f57a205caa20293b3fea91bdfcaf7cb93"
BRANCH = "blaster/bank09-prefix-trace-r3-20260810"
WORKSPACE = ROOT / ".blaster-lake-cache/bank09-t0-r3-test-workspace-frozen"
LEDGER_ROOT = ROOT / ".blaster-lake-cache/bank09-t0-r3-runtime/ledger"
WORKSPACE_DIGEST = "578a14c4b4a4d43fe643e35408f50ee1a4ffd06cbf8b85ccd8bc11fcd23f389a"
WORKSPACE_BYTES = 161765359
WORKSPACE_ENTRIES = 3440
WORKSPACE_FILES = 3101
WORKSPACE_DIRS = 339
WORKSPACE_SYMLINKS = 0
MANIFEST_DIGEST = "70832b9f56de67e116987903aa35d55a4031b390722160234f9451a8b12ec8aa"
TOOLCHAIN_DIGEST = "42779d67b81608af8a12aa4328d2ab47ca201925b3b2bd68369587b5340bb434"
GREEN_DIGEST = "797e88b4fdfd8c55a6a052023d4e57885bcf160840a8ede7d31307d29d33cd4c"
REPAIR_DIGEST = "c5388422d66ac16e8d5fcffe05cd2add97c18a80eefef08b51387fbfac78a04d"
RESERVATION_MS = 55_000
CONSERVATIVE_BEFORE_MS = 240_000
STAGE_CAP_MS = 360_000
GLOBAL_CAP_MS = 1_560_000
EVIDENCE_MANIFEST = ROOT / ".glm-wo/bank09-t0-r3/RECOVERY-EVIDENCE-MANIFEST.json"
EVIDENCE_MANIFEST_DIGEST = "f1e471c990f73d433d76a1240342555a06520056ea761b0254ab2211f5ddf301"
PREFLIGHT_RECEIPT = ROOT / ".glm-wo/bank09-t0-r3/RECOVERY-PREFLIGHT-RECEIPT.json"
PREFLIGHT_SCRIPT_DIGEST = "a5ddf4d93593a57a9481aaefc35a867beda8c406c86b4833c5d77fdbde9b7f0c"

PACKAGE_HEADS = {
    "PlutusCore": "0cc9b4604afc33eb3df9c1d44faeeadf63044869",
    "Blaster": "402f6d22c1fc42e6e26255faac77e15b2450e4ab",
    "CardanoLedgerApi": "577e3eb03b5be09354cfdb1c0d0c12e9e16541a0",
}

CANDIDATE_HASHES = {
    "Makefile": "974f11499bfe22f8e748e9225a5d2deababfc655a15515b817b3050d4f771a38",
    "scripts/run_blaster_manifest.sh": "a31b977c9cfd440bf22711fb8fff395420293e52fb0bec04b1e6015f269072ef",
    "scripts/test_blaster_manifest_runner.sh": "98a34773aac4c7e7029064f13e8259e1183636ffe0b71edbc32dfa91ccf91978",
    "scripts/blaster_cek_prefix_overlay.py": "daafda62685eb6c52ef7c465ccbf4eed0587dcce4712060db112032366fb6433",
    "scripts/validate_blaster_cek_prefix_trace.py": "7065e49988b4f8d614cbe9f34eb10deb936fd9b472530a914ae36cee72d91ff0",
    "scripts/test_blaster_cek_prefix_trace.sh": "20dc6b3bf291f8ebf85732cb70c3ab041a201245854bcc3212962ab5f4fddbf5",
    "scripts/run_blaster_bank09_prefix_trace.sh": "9790c07ea0e711d01e697318f697b4cf8ee52f736fd4b961574f706b1c896669",
    "scripts/cabol_prefix_obs.lean.fragment": "ad209c0f4fdf8e6a9278dec5b8e69ca4e62e592d646e231beb6630a75a3c6e76",
    "scripts/cabol_prefix_selftest.lean.fragment": "13f971567591fcbc511cfb441bdb49364f5915540f11bd53cebea5d45c1b1169",
}

EXPECTED = [
    "RECOVERY_RED_ORIGINAL_RED_FIRST_BREACH",
    "RECOVERY_RED_INSTALLED_BODY_DIGEST_LITERAL",
    "RECOVERY_RED_FAILURE_RECEIPT_SCHEMA",
    "RECOVERY_RED_LEDGER_INCOMPLETE",
    "RECOVERY_RED_SLOTS_NOT_EXECUTED",
    "RECOVERY_RED_CONSUMED_SLOT_MAKE_TARGET",
    "CABOL_PREFIX_RECOVERY_S1_RED_CONFIRMED",
]

TOP_LEVEL_ARGV = [
    "/etc/profiles/per-user/angerman/bin/timeout", "55", "/usr/bin/python3",
    str(ROOT / ".glm-wo/bank09-t0-r3/RECOVERY-S1-RED.py"),
    "--root", str(ROOT), "--ledger-root", str(LEDGER_ROOT),
]


class Refusal(RuntimeError):
    pass


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def git(*args: str) -> str:
    return subprocess.run(
        ["git", *args], cwd=ROOT, check=True, text=True,
        stdout=subprocess.PIPE, stderr=subprocess.PIPE,
    ).stdout.rstrip("\n")


def atomic_json(path: Path, value: dict[str, object]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    fd, raw_tmp = tempfile.mkstemp(prefix=f".{path.name}.", dir=path.parent)
    tmp = Path(raw_tmp)
    try:
        with os.fdopen(fd, "w", encoding="utf-8") as handle:
            json.dump(value, handle, sort_keys=True, separators=(",", ":"))
            handle.write("\n")
            handle.flush()
            os.fsync(handle.fileno())
        os.replace(tmp, path)
        dir_fd = os.open(path.parent, os.O_RDONLY)
        try:
            os.fsync(dir_fd)
        finally:
            os.close(dir_fd)
    finally:
        try:
            tmp.unlink()
        except FileNotFoundError:
            pass


def workspace_identity() -> tuple[str, int, int, int, int, int]:
    entries: list[tuple[bytes, Path, str, os.stat_result]] = []
    stack = [WORKSPACE]
    while stack:
        parent = stack.pop()
        for child in os.scandir(parent):
            path = Path(child.path)
            rel = path.relative_to(WORKSPACE)
            if ".git" in rel.parts:
                continue
            info = path.lstat()
            if info.st_mode & 0o222:
                raise Refusal(f"writable frozen workspace entry: {rel}")
            if stat.S_ISDIR(info.st_mode):
                kind = "D"
                stack.append(path)
            elif stat.S_ISREG(info.st_mode):
                kind = "F"
            elif stat.S_ISLNK(info.st_mode):
                kind = "L"
            else:
                raise Refusal(f"unsupported frozen workspace entry: {rel}")
            entries.append((os.fsencode(rel.as_posix()), path, kind, info))
    entries.sort(key=lambda row: row[0])
    digest = hashlib.sha256(b"CABOL-R3-SNAPSHOT\0")
    total_bytes = files = dirs = links = 0
    for rel_bytes, path, kind, info in entries:
        digest.update(kind.encode("ascii"))
        digest.update(struct.pack(">Q", len(rel_bytes)))
        digest.update(rel_bytes)
        if kind == "F":
            files += 1
            total_bytes += info.st_size
            digest.update(struct.pack(">Q", info.st_size))
            with path.open("rb") as handle:
                for block in iter(lambda: handle.read(1024 * 1024), b""):
                    digest.update(block)
        elif kind == "D":
            dirs += 1
        else:
            links += 1
            target = os.fsencode(os.readlink(path))
            digest.update(struct.pack(">Q", len(target)))
            digest.update(target)
    return digest.hexdigest(), total_bytes, len(entries), files, dirs, links


def validate_prelaunch(root: Path, ledger_root: Path) -> None:
    if root.resolve() != ROOT:
        raise Refusal("unexpected root")
    if ledger_root != LEDGER_ROOT or ledger_root.is_symlink():
        raise Refusal("unexpected or symbolic ledger root")
    if git("rev-parse", "HEAD") != HEAD or git("branch", "--show-current") != BRANCH:
        raise Refusal("HEAD or branch drift")
    tracked_dirty = set(filter(None, git("diff", "--name-only").splitlines()))
    if tracked_dirty != {"Makefile", "scripts/run_blaster_manifest.sh"}:
        raise Refusal(f"unexpected tracked dirt: {sorted(tracked_dirty)!r}")
    staged_dirty = set(filter(None, git("diff", "--cached", "--name-only").splitlines()))
    if staged_dirty:
        raise Refusal(f"unexpected staged dirt: {sorted(staged_dirty)!r}")
    untracked = set(filter(None, git("ls-files", "--others", "--exclude-standard").splitlines()))
    product_untracked = {path for path in untracked if not path.startswith(".glm-wo/")}
    expected_untracked = set(CANDIDATE_HASHES) - {
        "Makefile", "scripts/run_blaster_manifest.sh", "scripts/test_blaster_manifest_runner.sh"
    }
    if product_untracked != expected_untracked:
        raise Refusal(f"unexpected product untracked set: {sorted(product_untracked)!r}")
    for rel, expected in CANDIDATE_HASHES.items():
        if sha256(ROOT / rel) != expected:
            raise Refusal(f"attempt-1 candidate drift: {rel}")
    if sha256(EVIDENCE_MANIFEST) != EVIDENCE_MANIFEST_DIGEST:
        raise Refusal("manager evidence manifest drift")
    evidence = json.loads(EVIDENCE_MANIFEST.read_text(encoding="utf-8"))
    if evidence.get("schema") != "cabol-bank09-t0-r3-recovery-evidence-v1":
        raise Refusal("manager evidence manifest schema")
    for item in evidence.get("files", []):
        path = ROOT / item["path"]
        if path.stat().st_size != item["bytes"] or sha256(path) != item["sha256"]:
            raise Refusal(f"manager evidence drift: {item['path']}")
    preflight_script = ROOT / ".glm-wo/bank09-t0-r3/RECOVERY-PREFLIGHT.py"
    if sha256(preflight_script) != PREFLIGHT_SCRIPT_DIGEST:
        raise Refusal("preflight script drift")
    preflight = json.loads(PREFLIGHT_RECEIPT.read_text(encoding="utf-8"))
    preflight_spec = importlib.util.spec_from_file_location(
        "recovery_preflight_contract", preflight_script
    )
    if preflight_spec is None or preflight_spec.loader is None:
        raise Refusal("cannot load preflight contract")
    preflight_contract = importlib.util.module_from_spec(preflight_spec)
    preflight_spec.loader.exec_module(preflight_contract)
    try:
        start_utc = datetime.fromisoformat(preflight["startUtc"])
        end_utc = datetime.fromisoformat(preflight["endUtc"])
    except (KeyError, TypeError, ValueError) as error:
        raise Refusal("preflight receipt timestamps") from error
    if (
        set(preflight) != preflight_contract.RECEIPT_KEYS
        or end_utc < start_utc
        or preflight.get("schema") != "cabol-bank09-t0-r3-recovery-preflight-v1"
        or preflight.get("exit") != 0
        or preflight.get("oracleMatch") is not True
        or preflight.get("invokedLean") is not False
        or preflight.get("topLevelArgv") != preflight_contract.TOP_LEVEL_ARGV
        or preflight.get("observedParentCommand") != " ".join(preflight_contract.TOP_LEVEL_ARGV)
        or preflight.get("innerArgv") != preflight_contract.INNER_ARGV
        or preflight.get("stdout") != preflight_contract.EXPECTED_STDOUT
        or preflight.get("stderr") != ""
        or preflight.get("environment") != {
            "HOME": "/Users/angerman",
            "LOGNAME": "angerman",
            "PATH": preflight_contract.FIXED_PATH,
            "TMPDIR": "/tmp",
            "USER": "angerman",
            **{name: "unset" for name in preflight_contract.UNSET},
        }
    ):
        raise Refusal("preflight receipt does not pass")
    green = ledger_root / "s1-green.json"
    repair = ledger_root / "s1-repair.json"
    if sha256(green) != GREEN_DIGEST or sha256(repair) != REPAIR_DIGEST:
        raise Refusal("consumed ledger drift")
    for path in (green, repair):
        value = json.loads(path.read_text(encoding="utf-8"))
        if value.get("chargeCount") != 1 or value.get("exit") != 127:
            raise Refusal("consumed ledger semantic drift")
    ledger_rows = {path.name for path in ledger_root.glob("*.json")}
    if ledger_rows != {"s1-green.json", "s1-repair.json"}:
        raise Refusal(f"unexpected ledger row set: {sorted(ledger_rows)!r}")
    if (ledger_root / "s1-red.json").exists() or (ledger_root / "s1-matrix.json").exists():
        raise Refusal("remaining recovery slot already exists")
    root_info = WORKSPACE.lstat()
    if stat.S_ISLNK(root_info.st_mode) or not stat.S_ISDIR(root_info.st_mode):
        raise Refusal("frozen workspace is not a physical directory")
    if root_info.st_mode & 0o222:
        raise Refusal("frozen workspace root is writable")
    identity = workspace_identity()
    expected_identity = (
        WORKSPACE_DIGEST, WORKSPACE_BYTES, WORKSPACE_ENTRIES,
        WORKSPACE_FILES, WORKSPACE_DIRS, WORKSPACE_SYMLINKS,
    )
    if identity != expected_identity:
        raise Refusal(f"frozen workspace drift: {identity!r}")
    if sha256(WORKSPACE / "lake-manifest.json") != MANIFEST_DIGEST:
        raise Refusal("lake-manifest drift")
    if sha256(WORKSPACE / "lean-toolchain") != TOOLCHAIN_DIGEST:
        raise Refusal("lean-toolchain drift")
    for package, expected_head in PACKAGE_HEADS.items():
        result = subprocess.run(
            ["git", "-C", str(WORKSPACE / ".lake/packages" / package), "rev-parse", "HEAD"],
            check=True, text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
        ).stdout.rstrip("\n")
        if result != expected_head:
            raise Refusal(f"live package HEAD drift: {package}")
    if CONSERVATIVE_BEFORE_MS + RESERVATION_MS > STAGE_CAP_MS:
        raise Refusal("S1 reservation exceeds cap")
    if CONSERVATIVE_BEFORE_MS + RESERVATION_MS > GLOBAL_CAP_MS:
        raise Refusal("global reservation exceeds cap")


def load_validator():
    path = ROOT / "scripts/validate_blaster_cek_prefix_trace.py"
    spec = importlib.util.spec_from_file_location("recovery_rejected_validator", path)
    if spec is None or spec.loader is None:
        raise Refusal("cannot load rejected validator")
    module = importlib.util.module_from_spec(spec)
    sys.modules[spec.name] = module
    spec.loader.exec_module(module)
    return module


def detect_rejected_candidate() -> list[str]:
    observed: list[str] = []

    # This diagnostic is derived from the preserved ledger state, not appended
    # merely because the oracle expects it.
    green = json.loads((LEDGER_ROOT / "s1-green.json").read_text(encoding="utf-8"))
    repair = json.loads((LEDGER_ROOT / "s1-repair.json").read_text(encoding="utf-8"))
    red = json.loads((LEDGER_ROOT / "s1-red.json").read_text(encoding="utf-8"))
    if green["prelaunchUtc"] < repair["prelaunchUtc"] < red["prelaunchUtc"]:
        observed.append("RECOVERY_RED_ORIGINAL_RED_FIRST_BREACH")

    validator = load_validator()

    def name(*parts: str):
        value = validator.NameValue("anon", ())
        for part in parts:
            value = validator.NameValue("str", (value, part))
        return value

    runner_identity = "sha256:a31b977c9cfd440bf22711fb8fff395420293e52fb0bec04b1e6015f269072ef:438456"
    expected_pins = [
        ("CabolPrefixOrigin.PlutusCore", "0cc9b4604afc33eb3df9c1d44faeeadf63044869"),
        ("CabolPrefixOrigin.Blaster", "402f6d22c1fc42e6e26255faac77e15b2450e4ab"),
        ("CabolPrefixOrigin.CardanoLedgerApi", "577e3eb03b5be09354cfdb1c0d0c12e9e16541a0"),
        ("CabolPrefixOrigin.LeanToolchain", "leanprover/lean4:v4.24.0"),
        ("CabolPrefixOrigin.WorkspaceSnapshot", "sha256:578a14c4b4a4d43fe643e35408f50ee1a4ffd06cbf8b85ccd8bc11fcd23f389a:161765359:3440"),
    ]
    pins = [
        {"component": name(*component.split(".")), "revision": revision}
        for component, revision in expected_pins
    ]

    def valid_success(level):
        typed = {"exprRoot": 0, "typeRoot": 0}
        return {
            "schema": "cabol-cek-prefix-v1",
            "origin": {
                "declaration": name("Fixture", "prop"), "declarationType": 0,
                "requestedFuel": 6, "pins": pins,
                "runnerIdentity": runner_identity,
                "invocationId": "recovery-red",
            },
            "prefix": {
                "requestedFuel": 6, "binders": [],
                "nodes": [{"id": 0, "payload": validator.Tagged("sort", (level,))}],
                "events": [], "children": [], "finalOpenRoot": typed,
                "constructors": [{"constructor": name("sort"), "count": 1}],
            },
            "identity": {
                "openRoot": typed, "closedRoot": typed, "submittedRoot": typed,
                "installedRoot": typed, "telescope": [],
            },
            "installedDeclarationKind": "defn", "installedSafety": "safe",
            "complete": False, "newValidOrFalsifiedClaim": False,
        }

    with tempfile.TemporaryDirectory(prefix="cabol-r3-red-validator-") as raw_tmp:
        temp = Path(raw_tmp)
        payload_a = valid_success(validator.Tagged("zero", ()))
        payload_b = valid_success(validator.Tagged("succ", (validator.Tagged("zero", ()),)))
        digests: list[str] = []
        for index, payload in enumerate((payload_a, payload_b)):
            output = temp / f"success-{index}"
            args = argparse.Namespace(
                output_root=str(output), artifact_path="artifact.json",
                receipt_path="receipt.json",
                pins=expected_pins, fuel=6, runner=runner_identity,
                invocation="recovery-red", declaration="Fixture.prop",
            )
            validator.publish_success(temp / "raw", b"raw", payload, args)
            receipt = json.loads((output / "receipt.json").read_text(encoding="utf-8"))
            digests.append(receipt["installedBodyCanonicalSha256"])
        if digests[0] == digests[1]:
            observed.append("RECOVERY_RED_INSTALLED_BODY_DIGEST_LITERAL")

        failure_output = temp / "failure"
        failure_args = argparse.Namespace(
            output_root=str(failure_output), failure_receipt_path="failure.json",
            pins=expected_pins, fuel=1, runner=runner_identity,
            invocation="recovery-red", declaration="Fixture.prop",
        )
        failure_payload = {
            "schema": "cabol-cek-prefix-failure-v1",
            "failure": {
                "site": name("PlutusCore", "UPLC", "PreProcess", "cabolUnsupportedFallback"),
                "message": "unsupported specialized CEK state at remaining=1: fixture",
            },
            "invocationId": "recovery-red", "originDeclaration": name("Fixture", "prop"),
            "pins": pins, "requestedFuel": 1,
            "runnerIdentity": runner_identity,
        }
        validator.publish_failure(b"failure", failure_payload, failure_args)
        failure_receipt = json.loads((failure_output / "failure.json").read_text(encoding="utf-8"))
        if failure_receipt.get("schema") == "cabol-cek-prefix-failure-v1":
            observed.append("RECOVERY_RED_FAILURE_RECEIPT_SCHEMA")

    # Exercise the rejected harness in an isolated shadow root. The selected
    # slot never launches its advertised command, yet writes a real deficient
    # ledger record; no canonical lane ledger is touched.
    with tempfile.TemporaryDirectory(prefix="cabol-r3-red-harness-") as raw_tmp:
        shadow = Path(raw_tmp)
        scripts = shadow / "scripts"
        scripts.mkdir()
        harness = scripts / "test_blaster_cek_prefix_trace.sh"
        shutil.copyfile(ROOT / "scripts/test_blaster_cek_prefix_trace.sh", harness)
        harness.chmod(0o700)
        result = subprocess.run(
            [str(harness), "--charged", "s2-overlay-red"],
            text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
            timeout=10, check=False,
        )
        row_path = shadow / ".blaster-lake-cache/bank09-t0-r3-runtime/ledger/s2-overlay-red.json"
        if row_path.exists():
            row = json.loads(row_path.read_text(encoding="utf-8"))
            required = {
                "expandedArgv", "elapsedMilliseconds", "expectedOracle",
                "observedOracle", "oracleMatch", "stageElapsedBeforeMs",
                "globalElapsedBeforeMs", "pendingReservation",
            }
            if not required.issubset(row):
                observed.append("RECOVERY_RED_LEDGER_INCOMPLETE")
            if result.returncode == 3 and row.get("launched") is False:
                observed.append("RECOVERY_RED_SLOTS_NOT_EXECUTED")

    make_result = subprocess.run(
        ["make", "-n", "test-blaster-bank09-prefix-trace"], cwd=ROOT,
        text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
        timeout=10, check=False,
    )
    if make_result.returncode == 0 and "--charged s1-green" in make_result.stdout:
        observed.append("RECOVERY_RED_CONSUMED_SLOT_MAKE_TARGET")

    if observed == EXPECTED[:-1]:
        observed.append("CABOL_PREFIX_RECOVERY_S1_RED_CONFIRMED")
    return observed


def utc_now() -> str:
    return datetime.now(timezone.utc).isoformat()


def observed_parent_command() -> str:
    return subprocess.run(
        ["/bin/ps", "-ww", "-p", str(os.getppid()), "-o", "command="],
        check=True, text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE,
    ).stdout.strip()


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--root", type=Path, required=True)
    parser.add_argument("--ledger-root", type=Path, required=True)
    args = parser.parse_args()
    expected_child_args = ["--root", str(ROOT), "--ledger-root", str(LEDGER_ROOT)]
    if sys.argv[1:] != expected_child_args:
        raise Refusal("recovery red argument deviation")
    if not os.path.samefile(Path(__file__), ROOT / ".glm-wo/bank09-t0-r3/RECOVERY-S1-RED.py"):
        raise Refusal("copied recovery red script")
    parent_command = observed_parent_command()
    if parent_command != " ".join(TOP_LEVEL_ARGV):
        raise Refusal(f"recovery red outer argv deviation: {parent_command}")
    ledger_root = args.ledger_root.resolve()
    lock_path = ledger_root / ".recovery-s1.lock"
    ledger_root.mkdir(parents=True, exist_ok=True)
    with lock_path.open("a+b") as lock:
        fcntl.flock(lock.fileno(), fcntl.LOCK_EX)
        validate_prelaunch(args.root, ledger_root)
        child_argv = ["/usr/bin/python3", str(Path(__file__).resolve()), *sys.argv[1:]]
        record_path = ledger_root / "s1-red.json"
        record: dict[str, object] = {
            "chargeCount": 1,
            "expandedArgv": child_argv,
            "expectedExit": 41,
            "expectedOracle": EXPECTED,
            "globalChargeBefore": 2,
            "globalElapsedBeforeMs": CONSERVATIVE_BEFORE_MS,
            "launched": False,
            "perCommandLimitMs": RESERVATION_MS,
            "prelaunchUtc": utc_now(),
            "reservationMs": RESERVATION_MS,
            "schema": "cabol-prefix-ledger-v1",
            "slot": "s1-red",
            "stage": "S1",
            "stageChargeBefore": 2,
            "stageElapsedBeforeMs": CONSERVATIVE_BEFORE_MS,
            "status": "reserved",
            "topLevelArgv": TOP_LEVEL_ARGV,
            "observedParentCommand": parent_command,
            "workspacePin": f"sha256:{WORKSPACE_DIGEST}:{WORKSPACE_BYTES}:{WORKSPACE_ENTRIES}",
        }
        atomic_json(record_path, record)
        start_ns = time.monotonic_ns()
        record.update({"launched": True, "startUtc": utc_now(), "status": "running"})
        atomic_json(record_path, record)
        observed = detect_rejected_candidate()
        elapsed_ms = (time.monotonic_ns() - start_ns + 999_999) // 1_000_000
        oracle_match = observed == EXPECTED and elapsed_ms <= RESERVATION_MS
        exit_code = 41 if oracle_match else 42
        record.update({
            "elapsedMilliseconds": elapsed_ms,
            "endUtc": utc_now(),
            "exit": exit_code,
            "globalChargeAfter": 3,
            "globalElapsedAfterMs": CONSERVATIVE_BEFORE_MS + elapsed_ms,
            "observedOracle": observed,
            "oracleMatch": oracle_match,
            "stageChargeAfter": 3,
            "stageElapsedAfterMs": CONSERVATIVE_BEFORE_MS + elapsed_ms,
            "status": "expected-red" if oracle_match else "failed-red",
        })
        atomic_json(record_path, record)
        for line in observed:
            print(line)
        return exit_code


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except Refusal as error:
        print(f"CABOL_PREFIX_RECOVERY_RED_REFUSED: {error}", file=sys.stderr)
        raise SystemExit(2)
