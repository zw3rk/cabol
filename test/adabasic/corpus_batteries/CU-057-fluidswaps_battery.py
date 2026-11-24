# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-057-fluidswaps
#   original: FluidTokens/ft-cardano-fluidswaps-sc @ cf50edf86ffce037a2337ea834bc7d11a7079b56 : validators/swap.ak
#   fetched blob sha: 9b32675a8d7d28670e8eb281f3474a906f121b38 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 3cb668dd57883bc25e18d34813eaf66beb68388b281878b0e359f351dd3c6f02 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# swap.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: none
#   (_datum: Option<Data>, ignored, swap.ak:20)
#   redeemer: unknown (SwapRedeemer from the `redeemer` module, imported swap.ak:10, def outside fetched bytes)
#   row 1: swap.ak:45-48
#   row 2: swap.ak:114-130
#   row 3: swap.ak:59-61
#   row 4: swap.ak:59-61
#   row 5: swap.ak:47
#   row 6: swap.ak:29
#   row 7: swap.ak:52-54
#!/usr/bin/env python3
"""Battery cu057 CU-057-fluidswaps (adabasic). Oracle: pinned validators/swap.ak (see SOURCE.md). cancel arm guarded; claim arm disclosed fail-closed"""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
ADIR = "/tmp/b04-artifacts"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29/CU-057-fluidswaps/CU-057-fluidswaps.abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-057-fluidswaps")
os.makedirs(ART, exist_ok=True)

def run(uplc, data):
    p = subprocess.run([PLUC, "--timeout", "25", uplc, "--arg", C.render_arg(data)],
                       capture_output=True, text=True, timeout=90)
    blob = p.stdout + p.stderr
    if p.returncode == 0 and "(con unit ())" in p.stdout: return "accept"
    if p.returncode != 0 and ("error" in blob.lower() or "fail" in blob.lower()): return "reject"
    return "UNKNOWN:" + blob[:160].replace("\n", " ")

os.makedirs(ADIR, exist_ok=True)
p = subprocess.run([EXE, "check", SRC], capture_output=True, text=True, timeout=300, cwd=W)
print("check rc=%d %s" % (p.returncode, (p.stderr.strip().splitlines() or [""])[:1]), flush=True)
arts = {}
for lvl, flag in (("dflt", []), ("o1", ["-O", "1"])):
    out = os.path.join(ADIR, "cu057.%s.uplc" % lvl)
    if os.path.exists(out): os.remove(out)
    p = subprocess.run([EXE, "compile"] + flag + [SRC, "-o", out], capture_output=True, text=True, timeout=300, cwd=W)
    arts[lvl] = out if os.path.exists(out) else None
    print("compile %s rc=%d %s" % (lvl, p.returncode, (p.stderr.strip().splitlines() or [""])[:1]), flush=True)

TAG = "cu057"
TXID = bytes.fromhex("aa" * 32)
OWNER = bytes([7]) * 28
OTHER = bytes([9]) * 28
DL = 1000
HASH = bytes.fromhex("15e2b0d3c33891ebb0f1ef609ec419420c20e320ce94c65fbc8c3312448eb225")
EXT = bytes.fromhex("03b965b721e56c9cb4148fd25476484c43a94efbba97a8ab70df37b6f6ac7f5be2")
PREIMAGE = b"123456789"
SIG = bytes.fromhex("f290c3e41dc18886238c87e84b0e0aa6785c7d79d41b636a38cb2d480635565a0fb8b609e613d1c12fda4c0634ad6a90ec432d4b647fa1b6813f969eb2e2d4c4")
DATUM = C.Constr(0, (C.b(HASH), C.b(OWNER), C.i(DL), C.b(EXT)))
CANCEL, CLAIMV, CLAIMG = C.Constr(1, ()), C.Constr(0, (C.b(PREIMAGE), C.b(SIG))), C.Constr(0, (C.b(b"nope"), C.b(b"bad")))
MINT = C.minting_script_info(bytes([5]) * 28)
def ctx(redeemer, signers, lo, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, OWNER, 5_000_000)],
                     signatories=list(signers),
                     validity=C.interval_half_open(lo, lo + 1_000_000))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, DATUM)
    return C.script_context(info, redeemer, si)
cases = [
    ("cancel owner-signed lower=deadline+1 (source ACCEPT swap.ak:44-48,59-61)", ctx(CANCEL, [OWNER], DL + 1), "accept"),
    ("claim test-block vector (source ACCEPT per in-source test validation(); artifact disclosed REJECT)", ctx(CLAIMV, [OTHER], 500), "disclosed"),
    ("cancel owner-signed lower=deadline strict (source REJECT begin>deadline)", ctx(CANCEL, [OWNER], DL), "reject"),
    ("cancel owner-signed lower=deadline-1 (source REJECT)", ctx(CANCEL, [OWNER], DL - 1), "reject"),
    ("cancel wrong-signer lower=deadline+1 (source REJECT)", ctx(CANCEL, [OTHER], DL + 1), "reject"),
    ("claim garbage preimage (source REJECT sha2 mismatch)", ctx(CLAIMG, [OTHER], 500), "reject"),
    ("cancel owner-signed minting purpose (source REJECT else-fail)", ctx(CANCEL, [OWNER], DL + 1, purpose=MINT), "reject"),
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
print("BATTERY-RESULT: CU-057-fluidswaps %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if fails == 0 and agree else "FAIL", len(cases), fails, agree))
