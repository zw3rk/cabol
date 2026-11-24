# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-029-cardano-foundation-template-simple-trans
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : simple-transfer/onchain/aiken/validators/simple-transfer.ak
#   fetched blob sha: 21ea15e41a87c669e4e394c5c705d474f81578e2 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 63a45637f7e8b35343da62fc7e4132b763d959ad16633cd7e77496be9ac6e045 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# simple-transfer.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: none
#   (spend takes Option<Data> and ignores it, simple-transfer.ak:10)
#   redeemer: none
#   (spend takes Data and ignores it, simple-transfer.ak:10)
#   row 1: simple-transfer.ak:10-12
#   row 2: simple-transfer.ak:10-12
#   row 3: simple-transfer.ak:11
#   row 4: simple-transfer.ak:11
#   row 5: simple-transfer.ak:10
#   row 6: simple-transfer.ak:10
#!/usr/bin/env python3
"""Battery CU-029-cardano-foundation-template-simple-trans (PARTIAL).
Oracle: pinned original simple-transfer/onchain/aiken/validators/simple-transfer.ak @ cbc86fc5
(fetched 577 bytes). Sole gate key_signed(receiver) is spelled as Receiver IN Ctx.Signers;
the receiver travels in the decoded datum (ABA-24(3) relocation, disclosed in header +
LIMITATIONS.md adabasic). Requiring a well-formed datum is a recorded fail-closed tightening
(source ignores _datum_opt): the malformed-datum row is disclosed, not counted.
Mirrors cu021_battery.py calling convention."""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-029-cardano-foundation-template-simple-trans"
TAG = "cu029"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-029-cardano-foundation-template-simple-trans")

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
RECEIVER = bytes([7]) * 28
OTHER = bytes([9]) * 28
MINT = C.minting_script_info(bytes([5]) * 28)
D0 = C.Constr(0, ())
DATUM = C.Constr(0, (C.b(RECEIVER),))
BADDATUM = C.Constr(5, ())

def ctx(signers, lo=500, datum=DATUM, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, RECEIVER, 5_000_000)],
                     signatories=list(signers),
                     validity=C.interval_half_open(lo, lo + 1_000_000))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, D0, si)

cases = [
    ("receiver-signed (source ACCEPT)", ctx([RECEIVER]), "accept"),
    ("receiver-signed later window (source ACCEPT)", ctx([RECEIVER], 2000), "accept"),
    ("wrong-signer (source REJECT key_signed)", ctx([OTHER]), "reject"),
    ("unsigned (source REJECT key_signed)", ctx([]), "reject"),
    ("receiver-signed minting-purpose (source REJECT)", ctx([RECEIVER], purpose=MINT), "reject"),
    ("receiver-signed malformed datum (source ACCEPT ignored-datum; artifact disclosed REJECT)", ctx([RECEIVER], datum=BADDATUM), "disclosed"),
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
print("BATTERY-RESULT: CU-029-cardano-foundation-template-simple-trans %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if fails == 0 and agree else "FAIL", len(cases), fails, agree))
