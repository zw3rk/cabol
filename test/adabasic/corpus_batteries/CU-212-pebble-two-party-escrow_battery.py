# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-212-pebble-two-party-escrow
#   original: HarmonicLabs/pebble @ 9f1ee2edb7d8a9e12093146bf0757118ac957ae1 : examples/two-party-escrow/src/index.pebble
#   fetched blob sha: 00b80153a11b517f35549c78f89f3bbf409e65e6 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 01a193dfab103dc5a3f11e7a5e1a56fcd000136a0abc71ddb83ec99fada99dff (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# index.pebble; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: index.pebble:37-39 KIND state Escrow { deadline: int } (POSIX milliseconds)
#   (battery datum carries relocated buyer/seller/price; .abas:75-78 trust-model disclosure)
#   redeemer: index.pebble:41-95 KIND spend endpoints accept/refund/settle/recover (endpoint selection arms; state carries the deadline)
#   row 1: index.pebble:37-39
#   row 2: index.pebble:85-89
#   row 3: index.pebble:80-81
#   row 4: index.pebble:76
#   row 5: index.pebble:85-89
#   row 6: index.pebble:41
#   row 7: index.pebble:73-74
#!/usr/bin/env python3
"""Battery CU-212-pebble-two-party-escrow (pebble two-party escrow). Oracle: pinned original examples/two-party-escrow/src/index.pebble @ 9f1ee2ed (fetched 4359 bytes). Mirrors cu021_battery.py calling convention."""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-212-pebble-two-party-escrow"
TAG = "cu212"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-212-pebble-two-party-escrow")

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
BUYER = bytes([7]) * 28
SELLER = bytes([8]) * 28
MINT = C.minting_script_info(bytes([5]) * 28)
DL = 1000
E = C.Constr(0, (C.i(DL), C.b(BUYER), C.b(SELLER), C.i(5000000)))
AT, RF, ST = C.Constr(0, ()), C.Constr(1, ()), C.Constr(2, ())

def ctx(red, datum, signers, lo, upper=None, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, SELLER, 5000000)],
                     signatories=list(signers),
                     validity=C.interval_half_open(lo, lo + 1000000 if upper is None else upper))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, red, si)

cases = [
    ("refund buyer-signed lower=1001 (source ACCEPT)", ctx(RF, E, [BUYER], 1001), "accept"),
    ("settle both-signed lower=500 (source ACCEPT)", ctx(ST, E, [BUYER, SELLER], 500), "accept"),
    ("refund buyer-signed lower=1000 boundary (source REJECT strict >)", ctx(RF, E, [BUYER], 1000), "reject"),
    ("refund seller-only lower=1001 (source REJECT)", ctx(RF, E, [SELLER], 1001), "reject"),
    ("settle buyer-only lower=500 (source REJECT)", ctx(ST, E, [BUYER], 500), "reject"),
    ("accept seller-signed upper=1000 synth-ctx lacks payment/tag legs (source REJECT)", ctx(AT, E, [SELLER], 100, upper=1000), "reject"),
    ("refund buyer-signed lower=1001 minting-purpose (source REJECT)", ctx(RF, E, [BUYER], 1001, purpose=MINT), "reject"),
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
print("BATTERY-RESULT: CU-212-pebble-two-party-escrow %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if fails == 0 and agree else "FAIL", len(cases), fails, agree))
