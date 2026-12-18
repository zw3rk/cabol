#!/usr/bin/env python3
"""Verify Blaster safety-invariant falsification fixtures end to end.

For each fixture this script:
  1. compiles the CABOL contract with the local `cabol.exe`,
  2. builds the Lean 4 safety module and checks `#print axioms
     safety_falsified` (only propext/Classical.choice/Quot.sound),
  3. extracts the exact Plutus Data CBOR hex of the Lean
     counterexample `exampleCtx` (`ctxCborHex`: the fast CBOR encoder
     over `IsData.toData`, standard encoding with empty bytestring
     `0x40` as in Haskell `serialiseData`) and cross-checks it
     byte-for-byte against an independent Python encoder
     implementing the same CIP-42 Data CBOR rules,
  4. replays the compiled UPLC on that exact context with the real
     Haskell/C `pluc` evaluator (verdict `accept`, records CPU/mem),
  5. replays it with `cabol.exe eval` (Eval_reference),
  6. writes a structured receipt JSON.

Usage:
  python3 scripts/verify_blaster_safety.py --subset ctf|bank|all|<id>
  python3 scripts/verify_blaster_safety.py --summary

Lane H2 (Bank fixtures) drops additional entries into FIXTURES with
group="bank"; subsets filter by group without touching this logic.
"""
import argparse
import hashlib
import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SAFETY = ROOT / "test" / "blaster_safety"
ARTIFACTS = SAFETY / "artifacts"
RECEIPTS = SAFETY / "receipts"
CONTRACTS = ROOT / "test" / "contracts"
CABOL = ROOT / "_build" / "default" / "src" / "cabol.exe"
# Axiom policy: the safety theorems are proved by kernel reduction
# (`decide +kernel` over the fast CEK), so only the three standard
# axioms are allowed -- no blasterProven, no Lean.ofReduceBool.
ALLOWED_AXIOMS = {"propext", "Classical.choice", "Quot.sound"}

FIXTURES = [
    {"id": "ctf-01-sell-nft", "group": "ctf",
     "cabol": "ctf_01_sell_nft_shared_payment_defect.cabol",
     "leanModule": "CabolBlasterSafety.Ctf.Ctf01SellNft",
     "safetyInvariant": "Every accepted sale transaction pays the seller a distinct output for this UTxO (no shared-payment double satisfaction)."},
    {"id": "ctf-02-vesting", "group": "ctf",
     "cabol": "ctf_02_vesting_defect.cabol",
     "leanModule": "CabolBlasterSafety.Ctf.Ctf02Vesting",
     "safetyInvariant": "Every accepted unlock transaction has validRange.start >= lockTime (funds cannot be unlocked early)."},
    {"id": "ctf-03-multisig-treasury", "group": "ctf",
     "cabol": "ctf_03_multisig_treasury_forged_multisig_defect.cabol",
     "leanModule": "CabolBlasterSafety.Ctf.Ctf03MultisigTreasury",
     "safetyInvariant": "Every accepted treasury spend is authorized by the genuine multisig threshold (no forged multisig)."},
    {"id": "ctf-04-tipjar", "group": "ctf",
     "cabol": "ctf_04_tipjar_unbounded_message_defect.cabol",
     "leanModule": "CabolBlasterSafety.Ctf.Ctf04Tipjar",
     "safetyInvariant": "Every accepted tipjar update keeps the message bounded (no unbounded message defect)."},
    {"id": "ctf-05-purchase-offer", "group": "ctf",
     "cabol": "ctf_05_purchase_offer_shared_sale_defect.cabol",
     "leanModule": "CabolBlasterSafety.Ctf.Ctf05PurchaseOffer",
     "safetyInvariant": "Every accepted purchase-offer fill pays the buyer distinctly for each filled offer (no shared-sale double satisfaction)."},
    {"id": "ctf-06-tipjar-v2", "group": "ctf",
     "cabol": "ctf_06_tipjar_v2_token_bloat_defect.cabol",
     "leanModule": "CabolBlasterSafety.Ctf.Ctf06TipjarV2",
     "safetyInvariant": "Every accepted tipjar-v2 update preserves value cleanliness without arbitrary native token bloat."},
    {"id": "ctf-07-multisig-treasury-v2", "group": "ctf",
     "cabol": "ctf_07_multisig_treasury_v2_token_escape_defect.cabol",
     "leanModule": "CabolBlasterSafety.Ctf.Ctf07MultisigTreasuryV2",
     "safetyInvariant": "Every accepted treasury-v2 spend preserves all treasury native tokens without token escape."},
    {"id": "ctf-08-lending", "group": "ctf",
     "cabol": "ctf_08_lending_missing_borrower_payment_defect.cabol",
     "leanModule": "CabolBlasterSafety.Ctf.Ctf08Lending",
     "safetyInvariant": "Every accepted lending transaction pays the borrower as required (no missing borrower payment)."},
    {"id": "ctf-09-multisig-treasury-v3", "group": "ctf",
     "cabol": "ctf_09_multisig_treasury_v3_double_satisfaction_defect.cabol",
     "leanModule": "CabolBlasterSafety.Ctf.Ctf09MultisigTreasuryV3",
     "safetyInvariant": "Every accepted treasury-v3 mint/spend prevents double satisfaction across requests."},
    {"id": "ctf-10-king-of-cardano", "group": "ctf",
     "cabol": "ctf_10_king_of_cardano_extra_continuation_defect.cabol",
     "leanModule": "CabolBlasterSafety.Ctf.Ctf10KingOfCardano",
     "safetyInvariant": "Every accepted dethrone transaction produces at most one valid king continuation output (no extra continuation output)."},
]
# Lane H2 appends Bank fixtures here with "group": "bank".


def run(cmd, cwd=None, timeout=600):
    proc = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True,
                          timeout=timeout)
    return proc.returncode, proc.stdout + proc.stderr


def sha256_file(path: Path) -> str:
    return hashlib.sha256(path.read_bytes()).hexdigest()



def apply_vendor_patches(vendor: Path):
    """Apply the product Blaster fast-path patches to a fresh vendor copy.

    Mirrors scripts/run_blaster_manifest.sh in a local workspace:
    pv11 patches + specialized prep-CEK patch (via patch -p1), the
    legacy DataList/PairDataList prep profile, and the runner's
    python-heredoc fast-path patches (extracted function block).
    Idempotent: skips work already present.
    """
    prep = vendor / "PlutusCore" / "PlutusCore" / "UPLC" / "PreProcess.lean"
    if prep.is_file() and "cabolPrepCheckpointChunk" in prep.read_text():
        return
    print("[vendor] applying Blaster fast-path patches", flush=True)
    def patch_tree(pkg_dir: Path, patch_name: str):
        patch = ROOT / "scripts" / patch_name
        # already applied?
        rc, _ = run(["patch", "-p1", "--dry-run", "-R"], cwd=pkg_dir, timeout=60)             if False else (1, "")
        # use --forward --batch so re-runs are harmless
        rc, out = run(["patch", "-p1", "--forward", "--batch", "-i", str(patch)],
                      cwd=pkg_dir, timeout=300)
        return rc, out
    rc, out = patch_tree(vendor / "PlutusCore", "blaster_pv11.patch")
    if rc != 0 and "previously applied" not in out and "FAILED" in out:
        raise RuntimeError(f"pv11 patch failed:\n{out[-2000:]}")
    rc, out = patch_tree(vendor / "PlutusCore", "blaster_prep_cek.patch")
    if "FAILED" in out:
        raise RuntimeError(f"prep-cek patch failed:\n{out[-2000:]}")
    rc, out = patch_tree(vendor / "CardanoLedgerApi", "blaster_txout_pv11.patch")
    if "FAILED" in out:
        raise RuntimeError(f"txout pv11 patch failed:\n{out[-2000:]}")
    rc, out = run([sys.executable, str(ROOT / "scripts" /
                   "apply_blaster_prep_cek_legacy_profile.py"), "full", str(prep)],
                  cwd=ROOT, timeout=300)
    if rc != 0:
        raise RuntimeError(f"legacy prep profile failed:\n{out[-2000:]}")
    # Fast-path python patches: extract the patch_* function block from
    # run_blaster_manifest.sh and run the non-prep-cek subset.
    packages = SAFETY / ".lake" / "packages"
    packages.mkdir(parents=True, exist_ok=True)
    for name in ("Blaster", "PlutusCore", "CardanoLedgerApi"):
        link = packages / name
        if link.is_symlink() or link.exists():
            if link.is_symlink():
                link.unlink()
            else:
                shutil.rmtree(link)
        link.symlink_to(vendor / name)
    src = (ROOT / "scripts" / "run_blaster_manifest.sh").read_text().splitlines(keepends=True)
    starts = [i for i, l in enumerate(src) if l.startswith("patch_pv11() {")]
    ends = [i for i, l in enumerate(src) if l.startswith("patch_optimizer_trace() {")]
    block = "".join(src[starts[0]:ends[0]])
    helpers = "".join(src[124:131])  # truthy()
    script = ("\n".join([
        "#!/usr/bin/env bash", "set -uo pipefail",
        "RED='\\033[0;31m'; YELLOW='\\033[1;33m'; NC='\\033[0m'",
        f"REPO_ROOT={str(ROOT)!r}",
        f"SCRIPT_DIR={str(ROOT / 'scripts')!r}",
        "PYTHON3=python3", "dry_run=0", helpers, block,
        'WS="$1"',
        'patch_cardano_structural_mappers "$WS" || exit 1',
        'patch_optimize_product "$WS" || exit 1',
        'patch_residual_bridges "$WS" || exit 1',
        'patch_match_fastpath "$WS" || exit 1',
        'patch_proof_fastpath "$WS" || exit 1',
        'patch_smt_compat "$WS" || exit 1',
        "echo VENDOR-PATCHED-OK",
    ]))
    tmp = SAFETY / ".apply_patches.sh"
    tmp.write_text(script)
    try:
        rc, out = run(["bash", str(tmp), str(SAFETY)], cwd=ROOT, timeout=900)
    finally:
        tmp.unlink(missing_ok=True)
    if rc != 0 or "VENDOR-PATCHED-OK" not in out:
        raise RuntimeError(f"vendor fast-path patches failed:\n{out[-3000:]}")


def ensure_vendor():
    vendor = SAFETY / "vendor"
    if (vendor / "PlutusCore").is_dir():
        apply_vendor_patches(vendor)
        return
    src = None
    deps = None
    import os
    if os.environ.get("BLASTER_NIX_DEPS"):
        deps = Path(os.environ["BLASTER_NIX_DEPS"]) / "vendor"
        if deps.is_dir():
            src = deps
    if src is None:
        cache = Path.home() / ".cache" / "cabol-blaster"
        candidates = sorted(cache.glob("ws-*/vendor"),
                            key=lambda p: p.stat().st_mtime, reverse=True)
        for cand in candidates:
            if (cand / "PlutusCore" / ".lake").is_dir():
                src = cand
                break
    if src is None:
        rc, out = run(["nix", "build", ".#blaster-lean-deps", "--no-link",
                       "--print-out-paths"], cwd=ROOT, timeout=1800)
        if rc != 0:
            raise RuntimeError(f"nix build .#blaster-lean-deps failed:\n{out[-3000:]}")
        src = Path(out.strip().splitlines()[-1]) / "vendor"
    print(f"[vendor] copying {src} -> {vendor}", flush=True)
    if vendor.exists():
        shutil.rmtree(vendor)
    shutil.copytree(src, vendor)
    os.chmod(vendor, 0o755)
    for p in sorted(vendor.rglob("*"), reverse=True):
        try:
            p.chmod(0o755 if p.is_dir() else 0o644)
        except OSError:
            pass
    apply_vendor_patches(vendor)


# --- Independent Python Plutus-Data CBOR encoder (mirrors
# PlutusCore.Cbor.encodeData in the pinned PlutusCoreBlaster) ---

def cbor_head(major: int, n: int) -> bytes:
    mt = major << 5
    if n < 24:
        return bytes([mt | n])
    if n < 256:
        return bytes([mt | 24, n])
    if n < 65536:
        return bytes([mt | 25]) + n.to_bytes(2, "big")
    if n < 4294967296:
        return bytes([mt | 26]) + n.to_bytes(4, "big")
    return bytes([mt | 27]) + n.to_bytes(8, "big")


def encode_bytes(b: bytes) -> bytes:
    chunks = [b[i:i + 64] for i in range(0, len(b), 64)] if b else []
    if not chunks:
        # Empty bytestring encodes as the single CBOR byte 0x40
        # (Haskell serialiseData, probed on pluc).  Returning b""
        # here would mirror the vendor Lean encoder's dropped-byte
        # quirk and make the encoding ambiguous/unparseable.
        return b"\x40"
    if len(chunks) == 1:
        return cbor_head(2, len(chunks[0])) + chunks[0]
    return b"\x5f" + b"".join(cbor_head(2, len(c)) + c for c in chunks) + b"\xff"


def itos(n: int) -> bytes:
    if n == 0:
        return b""
    out = b""
    while n:
        out = bytes([n % 256]) + out
        n //= 256
    return out


def encode_int(n: int) -> bytes:
    u64 = 18446744073709551615
    if 0 <= n <= u64:
        return cbor_head(0, n)
    if n >= u64 + 1:
        return cbor_head(6, 2) + encode_bytes(itos(n))
    if -u64 - 1 <= n <= -1:
        return cbor_head(1, -n - 1)
    return cbor_head(6, 3) + encode_bytes(itos(-n - 1))


def encode_ctag(i: int) -> bytes:
    if 0 <= i <= 6:
        return cbor_head(6, 121 + i)
    if 7 <= i <= 127:
        return cbor_head(6, 1280 + (i - 7))
    return cbor_head(6, 102) + cbor_head(4, 2) + encode_int(i)


def data_to_cbor(d) -> bytes:
    kind = d[0]
    if kind == "Constr":
        return (encode_ctag(d[1]) + b"\x9f" +
                b"".join(data_to_cbor(f) for f in d[2]) + b"\xff")
    if kind == "Map":
        return (cbor_head(5, len(d[1])) +
                b"".join(data_to_cbor(k) + data_to_cbor(v) for k, v in d[1]))
    if kind == "List":
        return b"\x9f" + b"".join(data_to_cbor(x) for x in d[1]) + b"\xff"
    if kind == "I":
        return encode_int(d[1])
    if kind == "B":
        return encode_bytes(d[1])
    raise ValueError(kind)


def parse_cbor(buf: bytes, pos: int):
    """Decode one CBOR item into a Python Plutus Data tree."""
    b0 = buf[pos]
    pos += 1
    major, info = b0 >> 5, b0 & 31
    if info < 24:
        val = info
    elif info == 24:
        val = buf[pos]; pos += 1
    elif info == 25:
        val = int.from_bytes(buf[pos:pos + 2], "big"); pos += 2
    elif info == 26:
        val = int.from_bytes(buf[pos:pos + 4], "big"); pos += 4
    elif info == 27:
        val = int.from_bytes(buf[pos:pos + 8], "big"); pos += 8
    elif info == 31:
        val = None  # indefinite
    else:
        raise ValueError(f"reserved additional info {info}")
    if major == 0:
        return ("I", val), pos
    if major == 1:
        return ("I", -1 - val), pos
    if major == 2:
        if val is None:
            out = b""
            while buf[pos] != 0xFF:
                chunk, pos = parse_cbor(buf, pos)
                out += chunk[1]
            return ("B", out), pos + 1
        return ("B", buf[pos:pos + val]), pos + val
    if major == 4:
        items = []
        if val is None:
            while buf[pos] != 0xFF:
                item, pos = parse_cbor(buf, pos)
                items.append(item)
            pos += 1
        else:
            for _ in range(val):
                item, pos = parse_cbor(buf, pos)
                items.append(item)
        return ("List", items), pos
    if major == 5:
        pairs = []
        if val is None:
            while buf[pos] != 0xFF:
                k, pos = parse_cbor(buf, pos)
                v, pos = parse_cbor(buf, pos)
                pairs.append((k, v))
            pos += 1
        else:
            for _ in range(val):
                k, pos = parse_cbor(buf, pos)
                v, pos = parse_cbor(buf, pos)
                pairs.append((k, v))
        return ("Map", pairs), pos
    if major == 6:
        if val == 2:
            bs, pos = parse_cbor(buf, pos)
            return ("I", int.from_bytes(bs[1], "big") if bs[1] else 0), pos
        if val == 3:
            bs, pos = parse_cbor(buf, pos)
            return ("I", -1 - (int.from_bytes(bs[1], "big") if bs[1] else 0)), pos
        if 121 <= val <= 127:
            tag = val - 121
        elif 1280 <= val <= 1400:
            tag = val - 1280 + 7
        elif val == 102:
            # sequence-wrapped explicit tag: [tag, int] as CBOR seq head 4/2 then int
            # Our encoder emits head(4,2) then encode_int(tag); parse_cbor on the
            # following bytes yields ("List-like") -- handled specially below.
            raise ValueError("explicit constr tag form unsupported in fixtures")
        else:
            raise ValueError(f"unexpected CBOR tag {val}")
        lst, pos = parse_cbor(buf, pos)
        assert lst[0] == "List"
        return ("Constr", tag, lst[1]), pos
    raise ValueError(f"unsupported major {major}")


def data_to_pluc_text(d) -> str:
    kind = d[0]
    if kind == "Constr":
        return f"Constr {d[1]} [" + ", ".join(data_to_pluc_text(f) for f in d[2]) + "]"
    if kind == "Map":
        inner = ", ".join(f"({data_to_pluc_text(k)}, {data_to_pluc_text(v)})"
                          for k, v in d[1])
        return f"Map [{inner}]"
    if kind == "List":
        return "List [" + ", ".join(data_to_pluc_text(x) for x in d[1]) + "]"
    if kind == "I":
        return f"I {d[1]}"
    if kind == "B":
        return "B #" + (d[1].hex() if d[1] else "")
    raise ValueError(kind)


def compile_contract(fixture) -> Path:
    ARTIFACTS.mkdir(parents=True, exist_ok=True)
    cabol_path = CONTRACTS / fixture["cabol"]
    uplc_path = ARTIFACTS / (cabol_path.stem + ".uplc")
    rc, out = run([str(CABOL), "compile", str(cabol_path), "-o", str(uplc_path)],
                  cwd=ROOT, timeout=300)
    if rc != 0 or not uplc_path.is_file():
        raise RuntimeError(f"cabol compile failed for {fixture['id']}:\n{out[-3000:]}")
    return uplc_path


def lean_source_check(fixture):
    mod_path = SAFETY / (fixture["leanModule"].replace(".", "/") + ".lean")
    text = mod_path.read_text()
    for bad in ("sorry", "native_decide", "Lean.ofReduceBool"):
        if bad in text:
            raise AssertionError(f"{fixture['id']}: forbidden token {bad!r} in {mod_path}")


def lake_build(fixture) -> str:
    # Touch the module so Lake re-elaborates it and the
    # `#print axioms safety_falsified` info line is captured.
    mod_path = SAFETY / (fixture["leanModule"].replace(".", "/") + ".lean")
    mod_path.touch()
    rc, out = run([str(ROOT / "scripts" / "run_lake_timeout.sh"), "1200", "--",
                   "lake", "build", fixture["leanModule"]],
                  cwd=SAFETY, timeout=1300)
    if rc != 0:
        raise RuntimeError(f"lake build failed for {fixture['id']}:\n{out[-4000:]}")
    return out


def parse_axioms(build_out: str, fixture) -> list:
    m = re.search(r"'safety_falsified' depends on axioms: \[([^\]]*)\]", build_out)
    if not m:
        raise AssertionError(f"{fixture['id']}: no #print axioms output captured")
    axioms = [a.strip() for a in m.group(1).split(",") if a.strip()]
    bad = set(axioms) - ALLOWED_AXIOMS
    if bad:
        raise AssertionError(f"{fixture['id']}: disallowed axioms {bad} (all: {axioms})")
    return axioms


def ctx_cbor_hex(fixture) -> str:
    probe = SAFETY / "CtxProbe.lean"
    probe.write_text(
        f"import {fixture['leanModule']}\n"
        "open CabolBlasterSafety.Common\n"
        "#eval do IO.println (\"CBORHEX:\" ++ (ctxCborHex exampleCtx).getD \"\")\n")
    try:
        rc, out = run([str(ROOT / "scripts" / "run_lake_timeout.sh"), "300", "--",
                       "lake", "env", "lean", "CtxProbe.lean"],
                      cwd=SAFETY, timeout=400)
    finally:
        probe.unlink(missing_ok=True)
    m = re.search(r"CBORHEX:([0-9a-fA-F]*)", out)
    if rc != 0 or not m or not m.group(1):
        raise RuntimeError(f"ctx CBOR extraction failed for {fixture['id']}:\n{out[-3000:]}")
    return m.group(1).lower()


def run_pluc(uplc_path: Path, data_tree) -> tuple:
    arg = "(con data " + data_to_pluc_text(data_tree) + ")"
    rc, out = run(["pluc", str(uplc_path), "--arg", arg, "--costs-stdout"],
                  cwd=ROOT, timeout=120)
    if rc != 0 or "(con unit ())" not in out:
        raise AssertionError(f"pluc did not accept {uplc_path.name}:\n{out[-2000:]}")
    cpu_m = re.search(r"cpu: (\d+)", out)
    mem_m = re.search(r"mem: (\d+)", out)
    if not cpu_m or not mem_m:
        raise AssertionError(f"pluc costs not found in output:\n{out[-2000:]}")
    return int(cpu_m.group(1)), int(mem_m.group(1))


def run_eval_reference(fixture, uplc_path: Path, hexstr: str) -> str:
    ctx_file = ARTIFACTS / (fixture["id"] + ".ctx.hex")
    ctx_file.write_text(hexstr + "\n")
    rc, out = run([str(CABOL), "eval", str(CONTRACTS / fixture["cabol"]),
                   "--context", f"@{ctx_file}"],
                  cwd=ROOT, timeout=300)
    text = out.lower()
    if rc != 0 or "error" in text or "reject" in text or "fail" in text:
        raise AssertionError(
            f"Eval_reference did not accept {fixture['id']} (rc={rc}):\n{out[-2000:]}")
    if "accept" not in text and "success" not in text and "unit" not in text:
        raise AssertionError(
            f"Eval_reference verdict unclear for {fixture['id']}:\n{out[-2000:]}")
    return "accept"


def verify_fixture(fixture) -> dict:
    lean_source_check(fixture)
    cabol_path = CONTRACTS / fixture["cabol"]
    uplc_path = compile_contract(fixture)
    build_out = lake_build(fixture)
    axioms = parse_axioms(build_out, fixture)
    hexstr = ctx_cbor_hex(fixture)
    raw = bytes.fromhex(hexstr)
    tree, pos = parse_cbor(raw, 0)
    if pos != len(raw):
        raise AssertionError(f"{fixture['id']}: trailing CBOR bytes")
    reencoded = data_to_cbor(tree).hex()
    if reencoded != hexstr:
        raise AssertionError(
            f"{fixture['id']}: Lean CBOR hex != Python re-encoding\n"
            f"lean:   {hexstr}\npython: {reencoded}")
    pluc_cpu, pluc_mem = run_pluc(uplc_path, tree)
    eval_verdict = run_eval_reference(fixture, uplc_path, hexstr)
    receipt = {
        "id": fixture["id"],
        "cabol": f"test/contracts/{fixture['cabol']}",
        "cabolHash": sha256_file(cabol_path),
        "uplcHash": sha256_file(uplc_path),
        "safetyInvariant": fixture["safetyInvariant"],
        "leanModule": fixture["leanModule"],
        "leanTheorem": "safety_falsified",
        "axioms": axioms,
        "blasterStatus": "falsified",
        "counterexamplePlutusDataHex": hexstr,
        "plucVerdict": "accept",
        "plucCpu": pluc_cpu,
        "plucMem": pluc_mem,
        "evalReferenceVerdict": eval_verdict,
        "invariantHolds": False,
    }
    RECEIPTS.mkdir(parents=True, exist_ok=True)
    (RECEIPTS / f"{fixture['id']}.json").write_text(
        json.dumps(receipt, indent=2) + "\n")
    print(f"PASS {fixture['id']} plucCpu={pluc_cpu} plucMem={pluc_mem} "
          f"axioms={axioms}", flush=True)
    return receipt


def select(subset: str):
    if subset == "all":
        return list(FIXTURES)
    chosen = [f for f in FIXTURES if f["group"] == subset or f["id"] == subset]
    if not chosen:
        raise SystemExit(f"unknown subset {subset!r}; known ids: "
                         + ", ".join(f["id"] for f in FIXTURES))
    return chosen


def summary() -> int:
    receipts = []
    for path in sorted(RECEIPTS.glob("*.json")):
        receipts.append(json.loads(path.read_text()))
    falsified = [r for r in receipts if r.get("blasterStatus") == "falsified"]
    status = {
        "total": len(receipts),
        "falsified": len(falsified),
        "fixtures": [
            {"id": r["id"], "blasterStatus": r["blasterStatus"],
             "plucCpu": r.get("plucCpu"), "plucMem": r.get("plucMem"),
             "uplcHash": r.get("uplcHash"), "axioms": r.get("axioms")}
            for r in receipts],
    }
    (ROOT / "lode" / "BLASTER_SAFETY_STATUS.json").write_text(
        json.dumps(status, indent=2) + "\n")
    lines = ["# Blaster Safety-Invariant Falsification Status", "",
             f"Falsified: {len(falsified)}/{len(receipts)}", "",
             "| id | status | plucCpu | plucMem | uplcHash |",
             "|---|---|---|---|---|"]
    for r in receipts:
        lines.append(f"| {r['id']} | {r['blasterStatus']} | {r.get('plucCpu')} "
                     f"| {r.get('plucMem')} | `{str(r.get('uplcHash'))[:12]}` |")
    (ROOT / "lode" / "BLASTER_SAFETY_STATUS.md").write_text("\n".join(lines) + "\n")
    print(f"summary: {len(falsified)}/{len(receipts)} falsified")
    return 0


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--subset", default="ctf")
    ap.add_argument("--summary", action="store_true")
    args = ap.parse_args()
    if args.summary:
        return summary()
    if not CABOL.is_file():
        print("cabol.exe missing; build with: dune build -j 1 src/cabol.exe",
              file=sys.stderr)
        return 1
    ensure_vendor()
    fixtures = select(args.subset)
    failures = 0
    for fixture in fixtures:
        try:
            verify_fixture(fixture)
        except Exception as exc:  # noqa: BLE001 - report per fixture
            failures += 1
            print(f"FAIL {fixture['id']}: {exc}", flush=True)
    print(f"{len(fixtures) - failures}/{len(fixtures)} passed")
    return 1 if failures else 0


if __name__ == "__main__":
    sys.exit(main())
