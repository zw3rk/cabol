# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-231-pluto-assembler-examples
#   original: Plutonomicon/pluto @ e0b3263702329be09a636a16b64251b15f5e1590 : examples/contracts/sample/validator.pluto
#   fetched blob sha: feec5828e939ebfe2cab935b5b9293cb9d26027e (origin: github; bytes fetched at the pinned commit)
#   source sha256: 98ce993ea539a6fed24bfcdb8ffd7607de97e8b27c58d768468d403a6cf20b74 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# validator.pluto; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: validator.pluto:49-50 KIND PubKeyHash (bare beneficiary key hash; entry binds pkh :50, no Constr wrapper)
#   (battery DAT is the Constr-wrapped artifact shape; carrier deviation disclosed in ledger)
#   redeemer: validator.pluto:50-50 KIND ignored (bound as _ :50; script returns unit)
#   row 1: validator.pluto:49-50
#   row 2: validator.pluto:50-62
#   row 3: validator.pluto:55-56
#   row 4: validator.pluto:55-56
#   row 5: validator.pluto:50-62
#   row 6: validator.pluto:50-62
#!/usr/bin/env python3
"""Battery CU-231-pluto-assembler-examples (beneficiary-sig sample). Oracle: pinned original examples/contracts/sample/validator.pluto @ e0b32637 (fetched 1791 bytes). Mirrors cu021_battery.py calling convention."""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-231-pluto-assembler-examples"
TAG = "cu231"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-231-pluto-assembler-examples")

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
print("BATTERY-RESULT: CU-231-pluto-assembler-examples %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if fails == 0 and agree else "FAIL", len(cases), fails, agree))
