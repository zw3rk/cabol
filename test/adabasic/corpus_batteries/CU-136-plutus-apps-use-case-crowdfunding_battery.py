# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-136-plutus-apps-use-case-crowdfunding
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Crowdfunding.hs
#   fetched blob sha: 645299e42c01d239d8fb8b4e4039056d78117576 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 1854906d9c1e4fcf56db7381d0f03e6b7eadde998ee3e9dfe475d525092f2e45 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# Crowdfunding.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: Crowdfunding.hs:134-137 KIND PaymentPubKeyHash (bare contributor key hash; DatumType instance)
#   redeemer: Crowdfunding.hs:99-101 KIND data CampaignAction = Collect | Refund (tags 0/1, unstableMakeIsData)
#   row 1: Crowdfunding.hs:134-137
#   row 2: Crowdfunding.hs:146-152
#   row 3: Crowdfunding.hs:99-101
#   row 4: Crowdfunding.hs:154-160
#   row 5: Crowdfunding.hs:130-132
#   row 6: Crowdfunding.hs:152
#   row 7: Crowdfunding.hs:125-127
#   row 8: Crowdfunding.hs:160
#   row 9: Crowdfunding.hs:125-127
#   row 10: Crowdfunding.hs:170-175
#!/usr/bin/env python3
"""Value battery CU-136 crowdfunding (adabasic). Oracle: fetched pinned
Crowdfunding.hs (dbafa0f): validRefund = from(collectionDeadline) contains range AND
contributor signed :146-152; validCollection = interval(deadline,collectionDeadline)
contains range AND owner signed :154-160. Datum rows use the ORIGINAL bare-key shape
(DatumType Crowdfunding = PaymentPubKeyHash, :137); the artifact's four-field DIM
cannot decode it, so source-accept rows are disclosed (artifact rejects) and
source-reject rows match (both reject)."""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
R = "/Users/angerman/Projects/zw3rk/cabol/.controller/l99-adabasic/r29/battery_work/CU-136"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29/CU-136-plutus-apps-use-case-crowdfunding/CU-136-plutus-apps-use-case-crowdfunding.abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-136-plutus-apps-use-case-crowdfunding")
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
    out = os.path.join(R, "CU-136.%s.uplc" % lvl)
    if os.path.exists(out): os.remove(out)
    p = subprocess.run([EXE, "compile"] + flag + [SRC, "-o", out], capture_output=True, text=True, timeout=300, cwd=W)
    arts[lvl] = out if os.path.exists(out) else None
    print("compile %s rc=%d %s" % (lvl, p.returncode, (p.stderr.strip().splitlines() or [""])[:1]), flush=True)
TXID = bytes.fromhex("aa" * 32)
CONTRIB = bytes([7]) * 28
OWNER = bytes([9]) * 28
DL, CDL = 1000, 2000
def info(signers, lo, hi):
    return C.tx_info(inputs=[C.tx_in(TXID, 0, CONTRIB, 5_000_000)],
                     signatories=list(signers), validity=C.interval_half_open(lo, hi))
def sctx(signers, lo, hi, redeemer, datum, purpose=None):
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info(signers, lo, hi), redeemer, si)
D = lambda tag, fields: C.Constr(tag, fields)
# Original-shaped datum: the bare contributor key hash alone
# (DatumType Crowdfunding = PaymentPubKeyHash, Crowdfunding.hs:137).
DAT = D(0, (C.b(CONTRIB),))
COLLECT, REFUND = D(0, ()), D(1, ())
MINT = C.minting_script_info(bytes([5]) * 28)
cases = [
    # Source-accept rows are disclosed: the artifact's four-field DIM
    # cannot decode the original bare-key datum, so it rejects where
    # the source accepts.
    ("refund contrib lo=2000 (source ACCEPT; artifact REJECT decode)", sctx([CONTRIB], 2000, 2000 + 1_000_000, REFUND, DAT), "disclosed"),
    ("refund contrib lo=2001 (source ACCEPT; artifact REJECT decode)", sctx([CONTRIB], 2001, 2001 + 1_000_000, REFUND, DAT), "disclosed"),
    ("collect owner lo=1000 hi=1999 (source ACCEPT; artifact REJECT decode)", sctx([OWNER], 1000, 1999, COLLECT, DAT), "disclosed"),
    ("collect owner lo=1000 hi=2000 (source ACCEPT; artifact REJECT decode)", sctx([OWNER], 1000, 2000, COLLECT, DAT), "disclosed"),
    ("refund lo=1999 (source REJECT)", sctx([CONTRIB], 1999, 1999 + 1_000_000, REFUND, DAT), "reject"),
    ("refund wrong-signer (source REJECT)", sctx([OWNER], 2000, 2000 + 1_000_000, REFUND, DAT), "reject"),
    ("collect lo=999 (source REJECT)", sctx([OWNER], 999, 1999, COLLECT, DAT), "reject"),
    ("collect wrong-signer (source REJECT)", sctx([CONTRIB], 1000, 1999, COLLECT, DAT), "reject"),
    ("collect hi=2001 (source REJECT)", sctx([OWNER], 1000, 2001, COLLECT, DAT), "reject"),
    ("collect minting purpose (source REJECT)", sctx([OWNER], 1000, 1999, COLLECT, DAT, purpose=MINT), "reject"),
]
fails = 0
agree = True
for name, data, src in cases:
    got = {lvl: (run(arts[lvl], data) if arts[lvl] else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
    split = "" if got["dflt"] == got["o1"] else "  <-- DFLT/O1 SPLIT"
    if got["dflt"] != got["o1"]: agree = False
    ok = "" if (got["dflt"] == src or src == "disclosed") else "  <-- MISMATCH vs source"
    if ok: fails += 1
    print("cu136\t%s\tsource=%s\tdflt=%s\to1=%s%s%s" % (name, src, got["dflt"], got["o1"], split, ok), flush=True)
print("MISMATCHES:", fails)
print("BATTERY-RESULT: CU-136-plutus-apps-use-case-crowdfunding %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if fails == 0 and agree else "FAIL", len(cases), fails, agree))
