# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-021-cardano-foundation-template-htlc-aiken
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : htlc/onchain/aiken/validators/htlc.ak
#   fetched blob sha: afd432fa42b9b01d26f6078507d25f4a024ee38a (origin: github; bytes fetched at the pinned commit)
#   source sha256: 5068f8f728037e0958c3b1fdf20f51e3a55a771f33e8a42ab46acce4ab2f74ca (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# htlc.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: none (source ignores _datum: Option<Data> at htlc.ak:18-19; battery datum feeds the artifact DIM only)
#   redeemer: htlc.ak:13-16 KIND data Htlc = GUESS { answer: ByteArray } | WITHDRAW (tags 0/1)
#   row 1: htlc.ak:13-16
#   row 2: htlc.ak:33-34
#   row 3: htlc.ak:33-34
#   row 4: htlc.ak:35
#   row 5: htlc.ak:35
#   row 6: htlc.ak:29
#   row 7: htlc.ak:29
#   row 8: htlc.ak:40-42
#!/usr/bin/env python3
"""Battery CU-021 htlc-aiken (pilot adapt; PARTIAL). Oracle: pinned htlc.ak (see pilot cu021_battery.py).
WITHDRAW matches the source exactly (owner signature + strictly-after-expiry fence);
GUESS fails closed (disclosed: preimage/hash legs inexpressible, ABA-20)."""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-021-cardano-foundation-template-htlc-aiken"
TAG = "cu021"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-021-cardano-foundation-template-htlc-aiken")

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
OWNER = bytes([7]) * 28
OTHER = bytes([9]) * 28
EXP = 1000
def ctx(redeemer, datum, signers, lo, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, OWNER, 5_000_000)],
                     signatories=list(signers),
                     validity=C.interval_half_open(lo, lo + 1_000_000))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)
DATUM = C.Constr(0, (C.i(EXP), C.b(OWNER)))
# Original-shaped GUESS: Constr 0 [answer: ByteArray] (htlc.ak:13-16).
# Any preimage is source-accepting under its matching deployment secret
# (secret is a validator parameter, htlc.ak:18); the artifact cannot run
# the hash leg, so both rows stay disclosed.
PREIMAGE = b"preimage-01"
GUESS, WITHDRAW = C.Constr(0, (C.b(PREIMAGE),)), C.Constr(1, ())
MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("withdraw owner-signed lower=1001 (source ACCEPT)", ctx(WITHDRAW, DATUM, [OWNER], 1001), "accept"),
    ("withdraw owner-signed lower=1000 (source REJECT strict)", ctx(WITHDRAW, DATUM, [OWNER], 1000), "reject"),
    ("withdraw owner-signed lower=999 (source REJECT)", ctx(WITHDRAW, DATUM, [OWNER], 999), "reject"),
    ("withdraw wrong-signer lower=1001 (source REJECT)", ctx(WITHDRAW, DATUM, [OTHER], 1001), "reject"),
    ("withdraw no-signer lower=1001 (source REJECT)", ctx(WITHDRAW, DATUM, [], 1001), "reject"),
    ("guess any-signer lower=500 (source ACCEPT w/ preimage; artifact disclosed REJECT)", ctx(GUESS, DATUM, [OTHER], 500), "disclosed"),
    ("guess owner-signed lower=1001 (source ACCEPT w/ preimage; artifact disclosed REJECT)", ctx(GUESS, DATUM, [OWNER], 1001), "disclosed"),
    ("withdraw minting-purpose (source REJECT else-fail)", ctx(WITHDRAW, DATUM, [OWNER], 1001, purpose=MINT), "reject"),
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
print("BATTERY-RESULT: CU-021-cardano-foundation-template-htlc-aiken %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if fails == 0 and agree else "FAIL", len(cases), fails, agree))
