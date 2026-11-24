# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-127-muesliswap-order-book-contracts
#   original: MuesliSwapTeam/muesliswap-cardano-contracts @ bdd5b2f344697b3d866d12918e1a03c9009bc3e9 : order-validator/src/Cardano/MuesliSwapOrderValidator/OrderValidator.hs
#   fetched blob sha: 65167e2bc03af6337d05ff6e61fd7840b9fc7441 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 96677cc0436775a2b0c4e9091c75955033b3739784316b6d075daa1e5fc68748 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# OrderValidator.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: OrderValidator.hs:72-74 KIND OrderDatum Constr 0 [odOrder :: Order] wrapping Order Constr 0 [oCreator, oBuyCurrency, oBuyToken, oBuyAmount] (:48-54, unstableMakeIsData)
#   (battery DAT is the flattened 4-field artifact shape; .abas:74-81 shape-only disclosure)
#   redeemer: OrderValidator.hs:67-67 KIND data OrderAction = CancelOrder Constr 0 | FullMatch Constr 1 (declaration order, unstableMakeIsData)
#   row 1: OrderValidator.hs:87-88
#   row 2: OrderValidator.hs:87-88
#   row 3: OrderValidator.hs:148-149
#   row 4: OrderValidator.hs:148-149
#   row 5: OrderValidator.hs:72-74
#   row 6: OrderValidator.hs:67
#   row 7: OrderValidator.hs:89-91
#   row 8: OrderValidator.hs:89-91
#!/usr/bin/env python3
"""Value battery CU-127 muesliswap order-book (adabasic). Oracle: pinned
OrderValidator.hs (bdd5b2f): CancelOrder owes checkSig=txSignedBy creator :148-149
(expressible); FullMatch owes output/input/value/count legs :108-156 (inexpressible,
header + LIMITATIONS). Cancel rows verified vs source; FullMatch rows disclosed."""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
R = "/Users/angerman/Projects/zw3rk/cabol/.controller/l99-adabasic/r24/b07"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29/CU-127-muesliswap-order-book-contracts/CU-127-muesliswap-order-book-contracts.abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-127-muesliswap-order-book-contracts")
os.makedirs(ART, exist_ok=True)
def run(uplc, data):
    p = subprocess.run([PLUC, "--timeout", "25", uplc, "--arg", C.render_arg(data)],
                       capture_output=True, text=True, timeout=90)
    blob = p.stdout + p.stderr
    if p.returncode == 0 and "(con unit ())" in p.stdout: return "accept"
    if p.returncode != 0 and ("error" in blob.lower() or "fail" in blob.lower()): return "reject"
    return "UNKNOWN:" + blob[:160].replace("\n", " ")
arts = {}
for lvl, flag in (("dflt", []), ("o1", ["-O", "1"])):
    out = os.path.join(R, "CU-127.%s.uplc" % lvl)
    if os.path.exists(out): os.remove(out)
    p = subprocess.run([EXE, "compile"] + flag + [SRC, "-o", out], capture_output=True, text=True, timeout=300, cwd=W)
    arts[lvl] = out if os.path.exists(out) else None
    print("compile %s rc=%d %s" % (lvl, p.returncode, (p.stderr.strip().splitlines() or [""])[:1]), flush=True)
TXID = bytes.fromhex("aa" * 32)
ALICE = bytes([7]) * 28
BOB = bytes([9]) * 28
def info(signers, lo):
    return C.tx_info(inputs=[C.tx_in(TXID, 0, ALICE, 5_000_000)],
                     signatories=list(signers), validity=C.interval_half_open(lo, lo + 1_000_000))
def sctx(signers, lo, redeemer, datum, purpose=None):
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info(signers, lo), redeemer, si)
D = lambda tag, fields: C.Constr(tag, fields)
DAT = D(0, (C.b(ALICE), C.b(b"ADA"), C.b(b"TKN"), C.i(100)))
CANCEL, FULL, BAD = D(0, ()), D(1, ()), D(5, ())
cases = [
    ("cancel creator-signed (source ACCEPT)", sctx([ALICE], 0, CANCEL, DAT), "accept"),
    ("cancel creator+bystander-signed (source ACCEPT)", sctx([ALICE, BOB], 0, CANCEL, DAT), "accept"),
    ("cancel non-creator-signed (source REJECT)", sctx([BOB], 0, CANCEL, DAT), "reject"),
    ("cancel unsigned (source REJECT)", sctx([], 0, CANCEL, DAT), "reject"),
    ("cancel missing datum (source REJECT)", sctx([ALICE], 0, CANCEL, None), "reject"),
    ("bad redeemer tag (source REJECT)", sctx([ALICE], 0, BAD, DAT), "reject"),
    ("fullmatch creator-signed wellformed (source ACCEPT)", sctx([ALICE], 0, FULL, DAT), "disclosed"),
    ("fullmatch bystander-signed (source ACCEPT-shape)", sctx([BOB], 0, FULL, DAT), "disclosed"),
]
fails = 0
agree = True
for name, data, src in cases:
    got = {lvl: (run(arts[lvl], data) if arts[lvl] else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
    split = "" if got["dflt"] == got["o1"] else "  <-- DFLT/O1 SPLIT"
    if got["dflt"] != got["o1"]: agree = False
    ok = "" if (got["dflt"] == src or src == "disclosed") else "  <-- MISMATCH vs source"
    if ok: fails += 1
    print("cu127\t%s\tsource=%s\tdflt=%s\to1=%s%s%s" % (name, src, got["dflt"], got["o1"], split, ok), flush=True)
print("MISMATCHES:", fails)
print("BATTERY-RESULT: CU-127-muesliswap-order-book-contracts %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if fails == 0 and agree else "FAIL", len(cases), fails, agree))
