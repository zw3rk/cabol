# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-048-nebula
#   original: spacebudz/nebula @ 4226eae252f35288e2f082ebff72e1573f72f7e1 : contract/src/nebula/validators/nebula.ak
#   fetched blob sha: 31881ce5a2cff4b95cc73ce5016289b4c8a10838 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 090b3485706847ffa842e8031dbda413bc6bfba516cbbeb1fd2f79afd20338ae (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# nebula.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: unknown (TradeDatum defined in nebula/types.ak, imported nebula.ak:3-6, def outside fetched bytes)
#   redeemer: unknown (TradeAction defined in nebula/types.ak, imported nebula.ak:3-6, def outside fetched bytes)
#   row 1: nebula.ak:48-54
#   row 2: nebula.ak:48-54
#   row 3: nebula.ak:53
#   row 4: nebula.ak:21-31
#   row 5: nebula.ak:32-47
#   row 6: nebula.ak:10-14
#   row 7: nebula.ak:22
#!/usr/bin/env python3
"""Value battery CU-048 nebula trade (adabasic). Oracle: pinned
nebula.ak (spacebudz/nebula@4226eae, contract/src/nebula/validators/
nebula.ak) plus lib/nebula/{types,utils,validation}.ak at same commit.
Source policy: Sell needs Bid datum + royalty/protocol/buyer payments
(nebula.ak:21-31); Buy needs Listing datum + royalty/private-listing/
seller payments (nebula.ak:32-47); Cancel needs the datum owner signed
(tx_signed_by_address payment-key arm, nebula.ak:48-54, utils.ak:43-49).
Ada-only contexts cannot satisfy paid_* (no royalty/reference outputs),
so source-accept Sell/Buy vectors are inconstructible (disclosed
fail-closed, header + LIMITATIONS.md adabasic bullets 1-2). Battery
matches the source on Cancel both verdicts, on Sell/Buy rejects, on
purpose, and on datum-shape."""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
U = "CU-048-nebula"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", U, U + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-048-nebula")
os.makedirs(ART, exist_ok=True)
TMP = "/tmp/l99r24b03"
os.makedirs(TMP, exist_ok=True)

def run(uplc, data):
    p = subprocess.run([PLUC, "--timeout", "25", uplc, "--arg", C.render_arg(data)],
                       capture_output=True, text=True, timeout=90)
    blob = p.stdout + p.stderr
    if p.returncode == 0 and "(con unit ())" in p.stdout: return "accept"
    if p.returncode != 0 and ("error" in blob.lower() or "fail" in blob.lower()): return "reject"
    return "UNKNOWN:" + blob[:160].replace("\n", " ")

p = subprocess.run([EXE, "check", SRC], capture_output=True, text=True, timeout=300, cwd=W)
print("check rc=%d %s" % (p.returncode, (p.stderr.strip().splitlines() or [""])[:1]), flush=True)
arts = {}
for lvl, flag in (("dflt", []), ("o1", ["-O", "1"])):
    out = os.path.join(TMP, "cu048.%s.uplc" % lvl)
    if os.path.exists(out): os.remove(out)
    p = subprocess.run([EXE, "compile"] + flag + [SRC, "-o", out], capture_output=True, text=True, timeout=300, cwd=W)
    arts[lvl] = out if os.path.exists(out) else None
    print("compile %s rc=%d %s" % (lvl, p.returncode, (p.stderr.strip().splitlines() or [""])[:1]), flush=True)

TXID = bytes.fromhex("aa" * 32)
OWNER = bytes([7]) * 28
OTHER = bytes([9]) * 28
DATUM = C.Constr(0, (C.b(OWNER),))
BADTAG = C.Constr(1, (C.b(OWNER),))
SELL, BUY, CANCEL = C.Constr(0, ()), C.Constr(1, ()), C.Constr(2, ())
MINT = C.minting_script_info(bytes([5]) * 28)
def ctx(redeemer, datum, signers, purpose=None, txid=TXID):
    info = C.tx_info(inputs=[C.tx_in(txid, 0, OWNER, 5_000_000)], signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(txid, 0, datum)
    return C.script_context(info, redeemer, si)

cases = [
    ("cancel owner-signed (source ACCEPT payment-key arm nebula.ak:48-54)", ctx(CANCEL, DATUM, [OWNER]), "accept"),
    ("cancel owner-signed second ref (source ACCEPT)", ctx(CANCEL, DATUM, [OWNER], txid=bytes.fromhex("bb" * 32)), "accept"),
    ("cancel wrong-signer (source REJECT)", ctx(CANCEL, DATUM, [OTHER]), "reject"),
    ("sell owner-signed no royalty outputs (source REJECT paid_fee)", ctx(SELL, DATUM, [OWNER]), "reject"),
    ("buy owner-signed no seller payment (source REJECT paid_seller)", ctx(BUY, DATUM, [OWNER]), "reject"),
    ("cancel minting purpose (source REJECT)", ctx(CANCEL, DATUM, [OWNER], purpose=MINT), "reject"),
    ("cancel wrong-tag datum (source REJECT decode)", ctx(CANCEL, BADTAG, [OWNER]), "reject"),
]
fails = 0
agree = True
for name, data, src in cases:
    got = {lvl: (run(arts[lvl], data) if arts[lvl] else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
    split = "" if got["dflt"] == got["o1"] else "  <-- DFLT/O1 SPLIT"
    if got["dflt"] != got["o1"]: agree = False
    ok = "" if (got["dflt"] == src or src == "disclosed") else "  <-- MISMATCH vs source"
    if ok: fails += 1
    print("cu048\t%s\tsource=%s\tdflt=%s\to1=%s%s%s" % (name, src, got["dflt"], got["o1"], split, ok), flush=True)
print("MISMATCHES:", fails)
print("BATTERY-RESULT: CU-048-nebula %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if fails == 0 and agree else "FAIL", len(cases), fails, agree))
