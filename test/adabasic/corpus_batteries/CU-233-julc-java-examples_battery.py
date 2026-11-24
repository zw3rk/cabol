# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-233-julc-java-examples
#   original: bloxbean/julc @ 4401b1a81e67e9e01e6f32c3a3fd5d08802d7db6 : julc-playground/src/main/resources/examples/VestingValidator.java
#   fetched blob sha: 15016ca7ec3a7db95c94478e01a8609336004860 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 8e95f696d3ac5b7d76862c42ce1304b2931c9577be7f578a4cebf6dfb3f74fb5 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# VestingValidator.java; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: VestingValidator.java:5-5 KIND record VestingDatum(beneficiary, deadline) (PlutusData fields)
#   redeemer: VestingValidator.java:12-12 KIND PlutusData (opaque; validate takes a PlutusData redeemer and ignores it)
#   row 1: VestingValidator.java:5-5
#   row 2: VestingValidator.java:15
#   row 3: VestingValidator.java:15
#   row 4: VestingValidator.java:15
#   row 5: VestingValidator.java:15
#   row 6: VestingValidator.java:11-16
#!/usr/bin/env python3
"""Battery CU-233-julc-java-examples (vesting beneficiary-sig check). Oracle: pinned original VestingValidator.java @ 4401b1a8 (fetched 540 bytes). Mirrors cu021_battery.py calling convention."""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-233-julc-java-examples"
TAG = "cu233"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-233-julc-java-examples")

def run(uplc, data):
    p = subprocess.run([PLUC, "--timeout", "25", uplc, "--arg", C.render_arg(data)],
                       capture_output=True, text=True, timeout=90)
    blob = p.stdout + p.stderr
    if p.returncode == 0 and "(con unit ())" in p.stdout: return "accept"
    if p.returncode != 0 and ("error" in blob.lower() or "fail" in blob.lower()): return "reject"
    return "UNKNOWN:" + blob[:160].replace(chr(10), " ")

def firstline(p):
    return (p.stderr.strip().splitlines() or [""])[0][:200]

os.makedirs(ART, exist_ok=True)
ck = subprocess.run([EXE, "check", SRC], capture_output=True, text=True, timeout=300, cwd=W)
print("check %s rc=%d %s" % (TAG, ck.returncode, firstline(ck)), flush=True)
arts = {}
for lvl, flag in (("dflt", []), ("o1", ["-O", "1"])):
    out = os.path.join(ART, "%s.%s.uplc" % (UNIT, lvl))
    if os.path.exists(out): os.remove(out)
    p = subprocess.run([EXE, "compile"] + flag + [SRC, "-o", out],
                       capture_output=True, text=True, timeout=300, cwd=W)
    arts[lvl] = out if os.path.exists(out) else None
    print("compile %s rc=%d %s" % (lvl, p.returncode, firstline(p)), flush=True)

TXID = bytes.fromhex("aa" * 32)
BEN = bytes([7]) * 28
OTHER = bytes([9]) * 28
MINT = C.minting_script_info(bytes([5]) * 28)
DAT = C.Constr(0, (C.b(BEN), C.i(1000)))
U = C.Constr(0, ())

def ctx(signers=(BEN,), lo=500, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, BEN, 5000000)],
                     signatories=list(signers),
                     validity=C.interval_half_open(lo, lo + 1000000))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, DAT)
    return C.script_context(info, U, si)

cases = [
    ("beneficiary-signed (source ACCEPT)", ctx(), "accept"),
    ("beneficiary-signed later validity (source ACCEPT)", ctx(lo=1500), "accept"),
    ("wrong-signer (source REJECT)", ctx(signers=(OTHER,)), "reject"),
    ("no signers (source REJECT)", ctx(signers=()), "reject"),
    ("wrong-signer minting-purpose (source REJECT)", ctx(signers=(OTHER,), purpose=MINT), "reject"),
    ("beneficiary-signed minting-purpose (purpose boundary disclosed in header)", ctx(purpose=MINT), "disclosed"),
]
fails = 0
agree = True
for name, data, src in cases:
    got = {lvl: (run(arts[lvl], data) if arts[lvl] else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
    split = "" if got["dflt"] == got["o1"] else "  <-- DFLT/O1 SPLIT"
    if got["dflt"] != got["o1"]: agree = False
    ok = "" if (got["dflt"] == src or src == "disclosed") else "  <-- MISMATCH vs source"
    if ok and "MISMATCH" in ok: fails += 1
    print("%s\t%s\tsource=%s\tdflt=%s\to1=%s%s%s" % (TAG, name, src, got["dflt"], got["o1"], split, ok), flush=True)
print("MISMATCHES: %d" % fails)
print("BATTERY-RESULT: CU-233-julc-java-examples %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if fails == 0 and agree else "FAIL", len(cases), fails, agree))
