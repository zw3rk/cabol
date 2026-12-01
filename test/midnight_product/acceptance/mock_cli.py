"""Subprocess fixture only. No SDK, keygen, wallet, proof or network access."""
import hashlib
import json
import os
from pathlib import Path
import sys
import time
import uuid
import subprocess
import signal

args = sys.argv[1:]
fault_path = Path(sys.argv[0]).parent / "fault"
fault = fault_path.read_text() if fault_path.exists() else ""
assert "CABOL_MIDNIGHT_RUNTIME_RUNNER" not in os.environ
assert "NODE_OPTIONS" not in os.environ
assert not any((p / ".git").exists() for p in (Path.cwd(), *Path.cwd().parents))
if fault in ("hang", "orphan"):
    child = subprocess.Popen([sys.executable, "-c", "import time; time.sleep(30)"],
                             start_new_session=fault == "hang")
    (Path.cwd() / "owned-child-pid").write_text(str(child.pid))
    if fault == "hang":
        def cleanup(_signum, _frame):
            os.killpg(child.pid, signal.SIGKILL)
            child.wait(timeout=2)
            (Path.cwd() / "separate-session-cleaned").write_text("yes")
            sys.exit(143)
        signal.signal(signal.SIGTERM, cleanup)
    print("Operation: 11111111-1111-4111-8111-111111111111", file=sys.stderr, flush=True)
    time.sleep(20)
if fault == "duplicate-json":
    print('{"sourceChecked":true,"sourceChecked":false}')
    sys.exit(0)
if fault == "noisy":
    print("private-needle password token witness https://example/?token=private-needle", file=sys.stderr)
def option(name):
    return args[args.index(name) + 1] if name in args else None
def emit(value, code=0):
    print(json.dumps(value))
    sys.exit(code)
def reject(code):
    if fault == "negative-success":
        emit({})
    emit({"format": "cabol-midnight-product-result", "version": 1, "ok": False,
          "error": {"exitCode": code, "code": "MIDNIGHT-PRODUCT-REJECT", "message": "private-needle"}}, code)
profile = json.loads(Path(option("--profile")).read_text())
network = profile["networkId"]
state = Path(option("--state-dir"))
def package(bundle):
    return hashlib.sha256((bundle / "manifest.json").read_bytes()).hexdigest()
def check(bundle):
    return {"format": "cabol-bundle-check", "version": 1, "packageDigest": package(bundle),
            "artifactReady": True, "deploymentReady": True, "proofVerified": "not-requested", "chainOutcome": "not-requested"}
if args[0] == "compile":
    bundle = Path(option("-o"))
    if "invalid-rebuild" in args[1]:
        if fault == "failed-rebuild-mutates":
            (bundle / "contract/index.js").write_text("// tamper")
        reject(2)
    (bundle / "contract").mkdir(parents=True, exist_ok=True)
    public_profile = {key: profile[key] for key in ("networkId", "runtime", "serializer", "zkir")}
    public_profile["serializer"].setdefault("revision", "b3551952593f44e82308ca4802bfb849453ea199")
    (bundle / "manifest.json").write_text(json.dumps({"family": "board" if "privacy_bulletin" in args[1] else "scalar",
        "sourceDigestSha256": hashlib.sha256(Path(args[1]).read_bytes()).hexdigest(), "profile": public_profile,
        "compiler": {"name": "CABOL", "version": "cabol-0.1.0"},
        "executor": {"name": "test-executor", "version": "1", "digestSha256": "e" * 64}}))
    (bundle / "contract/index.js").write_text("// generated mock")
    emit(check(bundle))
if args[0] == "check":
    path = Path(args[1])
    if path.is_file():
        emit({"format": "cabol-source-check", "version": 1, "sourceChecked": True, "artifactReady": False, "proofVerified": "not-requested"})
    if "tamper" in (path / "contract/index.js").read_text():
        reject(3)
    if "--prove" in args:
        if "empty-scenarios" in option("--prove"):
            reject(2)
        if "vacant-clear-scenarios" in option("--prove"):
            scenario = json.loads(Path(option("--prove")).read_text())
            assert scenario["scenarios"][0]["privateState"].get("secretKey", {}).get("kind") == "bytes"
            assert scenario["scenarios"][0]["calls"] == [{"entrypoint": "CLEAR-MESSAGE", "arguments": []}]
            reject(5)
        family = json.loads((path / "manifest.json").read_text())["family"]
        if family == "scalar":
            assert "relocated" in path.name
        if fault == "proof-mutates":
            (path / "contract/index.js").write_text("// tamper")
        emit({"format": "cabol-midnight-proof-attestation", "version": 1,
              "proofVerified": fault != "bad-proof", "packageDigest": package(path), "networkId": network,
              "evidenceRef": str(uuid.uuid4()), "scenarioCount": 1, "proofCount": 2,
              "circuits": ["post_message", "clear_message"] if family == "board" else ["set_counter"]})
    emit(check(path))
def confirmed(address):
    counter = state / "receipt-count"
    count = int(counter.read_text()) + 1 if counter.exists() else 1
    counter.write_text(str(count))
    receipt = {"status": "success", "txId": format(count, "064x"), "txHash": format(count + 100, "064x"),
               "blockHash": "c" * 64, "blockHeight": count}
    if fault == "missing-block":
        receipt.pop("blockHeight")
    operation_id = str(uuid.uuid4())
    print("Operation: " + operation_id, file=sys.stderr, flush=True)
    result = {"phase": "pending" if fault == "pending" else "reconciled", "status": "success", "exitCode": 0,
              "operationId": operation_id, "contractAddress": address, "txId": receipt["txId"], "receipt": receipt}
    (state / (operation_id + ".operation")).write_text(json.dumps(result))
    if "--json" not in args:
        if fault in ("pending", "bare-failure"):
            sys.exit(7 if fault == "pending" else 6)
        print("3" * 64 if fault == "bare-wrong-address" else address)
        sys.exit(0)
    emit(result)
if args[0] == "deploy":
    bundle = Path(args[1])
    family = json.loads((bundle / "manifest.json").read_text())["family"]
    assert ("--json" not in args) == (family == "board")
    if family == "scalar":
        assert "relocated" in bundle.name
    address = ("1" if family == "board" else "2") * 64
    (state / (address + ".mock")).write_text(json.dumps({"family": family, "packageDigest": package(bundle), "value": "0"}))
    confirmed(address)
if args[0] == "transaction":
    assert profile["endpoints"]["proofServer"] == "http://127.0.0.1:1"
    assert not Path(profile["wallet"]["seedFile"]).exists()
    assert not Path(profile["wallet"]["passwordFile"]).exists()
    assert not Path(option("--witness-config")).exists()
    result = json.loads((state / (args[1] + ".operation")).read_text())
    if fault == "resume-mutates" and args[2] == "resume":
        result["receipt"]["blockHeight"] += 1
    emit(result)
if args[0] == "contract":
    address = args[1]
    saved = state / (address + ".mock")
    data = json.loads(saved.read_text())
    result = {"networkId": network, "contractAddress": address, "packageDigest": data["packageDigest"]}
    if "--read" in args or "--describe" in args:
        assert profile["endpoints"]["proofServer"] == "http://127.0.0.1:1"
        assert not Path(profile["wallet"]["seedFile"]).exists()
        assert not Path(profile["wallet"]["passwordFile"]).exists()
        assert not Path(option("--witness-config")).exists()
    if "--describe" in args:
        emit(result)
    if "--read" in args:
        if fault == "wrong-keys":
            reject(3)
        value = "99" if fault == "wrong-ledger" else data["value"]
        if data["family"] == "board":
            values = {"board_status": {"kind": "uint", "decimal": value},
                      "current_message": {"kind": "bytes", "hex": b"HELLO FROM CABOL".hex().ljust(128, "0") if value == "1" else "00" * 64},
                      "author_public_key": {"kind": "bytes", "hex": ("11" if value == "1" else "00") * 32}}
        else:
            values = {"counter": {"kind": "uint", "decimal": value}}
        result["ledger"] = [{"compactName": name, "value": value} for name, value in values.items()]
        emit(result)
    entry = args[2]
    if entry == "POST-MESSAGE":
        if data["value"] == "1":
            reject(5)
        assert args[3] == "hex:" + b"HELLO FROM CABOL".hex().ljust(128, "0")
        data["value"] = "1"
    elif entry == "CLEAR-MESSAGE":
        if data["value"] == "0" or "wrong-witness" in option("--witness-config"):
            reject(5)
        data["value"] = "0"
    elif entry == "SET-COUNTER":
        if int(args[3]) > 2**64 - 1:
            reject(2)
        data["value"] = args[3]
    else:
        reject(2)
    saved.write_text(json.dumps(data))
    confirmed(address)
raise RuntimeError("Unexpected mock command")
