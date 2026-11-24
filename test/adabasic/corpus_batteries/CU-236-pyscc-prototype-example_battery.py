# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-236-pyscc-prototype-example
#   original: OpShin/pyscc @ 252a1e091b03785ac0d8240fabcdf6bee8020246 : examples/real_sc.py
#   fetched blob sha: d6b0c8ef10154931797cc946ec63916ddd0f2b4b (origin: github; bytes fetched at the pinned commit)
#   source sha256: 117a7bbd711281bd8c3213a8b54e832fa832dd1d76ebd08597d2f4716bd686b2 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# real_sc.py; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: real_sc.py:4-6 KIND class CancelDatum CONSTR_ID 0 [pubkeyhash: bytes]
#   redeemer: real_sc.py:9-10 KIND class CancelRedeemer CONSTR_ID 0 (nullary)
#   row 1: real_sc.py:4-6
#   row 2: real_sc.py:9-10
#   row 3: real_sc.py:13-14
#   row 4: real_sc.py:13-14
#   row 5: real_sc.py:13-14
#   row 6: real_sc.py:13-14
#!/usr/bin/env python3
"""Battery CU-236-pyscc-prototype-example (cancel pubkeyhash check). Oracle: pinned original examples/real_sc.py @ 252a1e09 (fetched 323 bytes). Mirrors cu021_battery.py calling convention."""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-236-pyscc-prototype-example"
TAG = "cu236"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-236-pyscc-prototype-example")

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
DAT = C.Constr(0, (C.b(BEN),))
U = C.Constr(0, ())

def ctx(signers=(BEN,), lo=500, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, BEN, 5000000)],
                     signatories=list(signers),
                     validity=C.interval_half_open(lo, lo + 1000000))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, DAT)
    return C.script_context(info, U, si)

cases = [
    ("key-signed (source ACCEPT)", ctx(), "accept"),
    ("key-signed later validity (source ACCEPT)", ctx(lo=1500), "accept"),
    ("wrong-signer (source REJECT)", ctx(signers=(OTHER,)), "reject"),
    ("no signers (source REJECT)", ctx(signers=()), "reject"),
    ("wrong-signer minting-purpose (source REJECT)", ctx(signers=(OTHER,), purpose=MINT), "reject"),
    ("key-signed minting-purpose (purpose boundary disclosed in header)", ctx(purpose=MINT), "disclosed"),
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
print("BATTERY-RESULT: CU-236-pyscc-prototype-example %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if fails == 0 and agree else "FAIL", len(cases), fails, agree))
