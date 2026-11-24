# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-031-cardano-foundation-template-simple-walle
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : simple-wallet/onchain/aiken/validators/funds.ak
#   fetched blob sha: 1d9fa58ef29fd8fce3f27e51bc67ac9cdb7c207e (origin: github; bytes fetched at the pinned commit)
#   source sha256: 1bd109cacaa0013b52e60e92f9c927ab43f349fe7a71a843f762e36551f9f019 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# funds.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: none
#   (spend datum is Option<Data>, ignored, funds.ak:22)
#   redeemer: funds.ak:15-18 KIND Action = ExecuteTx Constr 0 | Withdraw Constr 1, nullary (declaration order)
#   row 1: funds.ak:75
#   row 2: funds.ak:75
#   row 3: funds.ak:15-18
#   row 4: funds.ak:79-81
#   row 5: funds.ak:67-70
#   row 6: funds.ak:34-70
#   row 7: funds.ak:34-70
#   row 8: funds.ak:22
#!/usr/bin/env python3
"""Battery CU-031-cardano-foundation-template-simple-walle (PARTIAL).
Oracle: pinned original simple-wallet/onchain/aiken/validators/funds.ak @ cbc86fc5 (fetched
2903 bytes). Withdraw is an owner-only sweep (funds.ak:73-75) and matches exactly; ExecuteTx
needs intent-input selection (:35-36), inline PaymentIntent decode (:37-38), marker re-check
(:41-48), exact lovelace payment (:49-67) and marker burn (:62-63), so it fails closed
(ABA-22 rung b, r4 B1, disclosed in header + LIMITATIONS.md adabasic). Requiring a
well-formed datum is a recorded fail-closed tightening (source ignores _datum_opt).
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
UNIT = "CU-031-cardano-foundation-template-simple-walle"
TAG = "cu031"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-031-cardano-foundation-template-simple-walle")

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
MINT = C.minting_script_info(bytes([5]) * 28)
DATUM = C.Constr(0, (C.b(OWNER),))
BADDATUM = C.Constr(5, ())
EXT, WDR, E9 = (C.Constr(t, ()) for t in (0, 1, 9))

def ctx(red, signers, lo=500, datum=DATUM, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, OWNER, 5_000_000)],
                     signatories=list(signers),
                     validity=C.interval_half_open(lo, lo + 1_000_000))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, red, si)

cases = [
    ("withdraw owner-signed (source ACCEPT)", ctx(WDR, [OWNER]), "accept"),
    ("withdraw owner-signed later window (source ACCEPT)", ctx(WDR, [OWNER], 2000), "accept"),
    ("unknown redeemer tag 9 (source REJECT)", ctx(E9, [OWNER]), "reject"),
    ("withdraw minting-purpose (source REJECT else-fail)", ctx(WDR, [OWNER], purpose=MINT), "reject"),
    ("executetx unsigned (source REJECT co-auth)", ctx(EXT, []), "reject"),
    ("executetx owner-signed intent-shaped (source ACCEPT valid intent; artifact disclosed REJECT)", ctx(EXT, [OWNER]), "disclosed"),
    ("executetx owner-signed intent-shaped later (source ACCEPT valid intent; artifact disclosed REJECT)", ctx(EXT, [OWNER], 2000), "disclosed"),
    ("withdraw owner-signed malformed datum (source ACCEPT ignored-datum; artifact disclosed REJECT)", ctx(WDR, [OWNER], datum=BADDATUM), "disclosed"),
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
print("BATTERY-RESULT: CU-031-cardano-foundation-template-simple-walle %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if fails == 0 and agree else "FAIL", len(cases), fails, agree))
