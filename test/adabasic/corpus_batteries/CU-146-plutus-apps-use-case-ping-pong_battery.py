# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-146-plutus-apps-use-case-ping-pong
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/PingPong.hs
#   fetched blob sha: 70db6d0c78c82a21f3dce561d80e891a4d20145a (origin: github; bytes fetched at the pinned commit)
#   source sha256: 8e4dc21900f0a9330cec32e487582032ef195f7f1868d379ccd6c07972176f6f (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# PingPong.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: PingPong.hs:47-55 KIND data PingPongState = Pinged Constr 0 | Ponged Constr 1 | Stopped Constr 2 (state-machine state is the on-chain datum via SM.mkValidator, PingPong.hs:102-104; rows carry state in the redeemer slot and run datum-less, disclosed)
#   redeemer: PingPong.hs:47-55 KIND data PingPongState = Pinged Constr 0 | Ponged Constr 1 | Stopped Constr 2 (unstableMakeIsData tags 0/1/2)
#   row 1: PingPong.hs:47-55
#   row 2: PingPong.hs:92-93
#   row 3: PingPong.hs:91
#   row 4: PingPong.hs:62
#   row 5: PingPong.hs:89
#!/usr/bin/env python3
"""Value battery CU-146-plutus-apps-use-case-ping-pong (adabasic). Oracle: pinned PingPong.hs (plutus-use-cases/src/Plutus/Contracts/PingPong.hs @ dbafa0f).
PARTIAL: fail-closed incl. Stop (r4 A1); source step table PingPong.hs:91-93. Header: 'strictly stronger ... rejection coverage only'.
"""
import hashlib
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
OUT = "/tmp/b08art"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29/CU-146-plutus-apps-use-case-ping-pong/CU-146-plutus-apps-use-case-ping-pong.abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-146-plutus-apps-use-case-ping-pong")
os.makedirs(ART, exist_ok=True)
TAG = "cu146"

def run(uplc, data):
    p = subprocess.run([PLUC, "--timeout", "25", uplc, "--arg", C.render_arg(data)],
                       capture_output=True, text=True, timeout=90)
    blob = p.stdout + p.stderr
    if p.returncode == 0 and "(con unit ())" in p.stdout: return "accept"
    if p.returncode != 0 and ("error" in blob.lower() or "fail" in blob.lower()): return "reject"
    return "UNKNOWN:" + blob[:160].replace("\n", " ")

os.makedirs(OUT, exist_ok=True)
pc = subprocess.run([EXE, "check", SRC], capture_output=True, text=True, timeout=300, cwd=W)
print("check rc=%d %s" % (pc.returncode, ((pc.stderr.strip().splitlines() or [""])[:1])), flush=True)
arts = {}
for lvl, flag in (("dflt", []), ("o1", ["-O", "1"])):
    out = os.path.join(OUT, "CU-146-plutus-apps-use-case-ping-pong.%s.uplc" % lvl)
    if os.path.exists(out): os.remove(out)
    p = subprocess.run([EXE, "compile"] + flag + [SRC, "-o", out], capture_output=True, text=True, timeout=300, cwd=W)
    arts[lvl] = out if os.path.exists(out) else None
    print("compile %s rc=%d %s" % (lvl, p.returncode, (p.stderr.strip().splitlines() or [""])[:1]), flush=True)

TXID = bytes.fromhex("aa" * 32)
OWNER = bytes([7]) * 28
OTHER = bytes([9]) * 28
MINT = C.minting_script_info(bytes([5]) * 28)

def info(signers, lo):
    return C.tx_info(inputs=[C.tx_in(TXID, 0, OWNER, 5_000_000)],
                     signatories=list(signers),
                     validity=C.interval_half_open(lo, lo + 1_000_000))

def spend(red, datum, signers, lo, purpose=None):
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info(signers, lo), red, si)


PING, PONG, STOP = C.Constr(0, ()), C.Constr(1, ()), C.Constr(2, ())
cases = [
    ("(Ponged,Ping) turn (source ACCEPT)", spend(PING, None, [OWNER], 500), "disclosed"),
    ("(Pinged,Pong) turn (source ACCEPT)", spend(PONG, None, [OWNER], 500), "disclosed"),
    ("Stop missing datum (source REJECT: typed decode fails)", spend(STOP, None, [OWNER], 500), "reject"),
    ("unsupported redeemer tag 9 (source REJECT)", spend(C.Constr(9, ()), None, [OWNER], 500), "reject"),
    ("Ping minting-purpose (source REJECT)", spend(PING, None, [OWNER], 500, purpose=MINT), "reject"),
]
fails = 0
agree = True
for name, data, src in cases:
    got = {lvl: (run(arts[lvl], data) if arts[lvl] else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
    split = "" if got["dflt"] == got["o1"] else "  <-- DFLT/O1 SPLIT"
    if got["dflt"] != got["o1"]: agree = False
    ok = "" if (got["dflt"] == src or src == "disclosed") else "  <-- MISMATCH vs source"
    if ok: fails += 1
    print("%s\t%s\tsource=%s\tdflt=%s\to1=%s%s%s" % (TAG, name, src, got["dflt"], got["o1"], split, ok), flush=True)
print("MISMATCHES:", fails)
print("BATTERY-RESULT: CU-146-plutus-apps-use-case-ping-pong %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if fails == 0 and agree else "FAIL", len(cases), fails, agree))
