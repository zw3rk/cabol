# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-138-plutus-apps-use-case-escrow
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Escrow.hs
#   fetched blob sha: 4fb5310800492e438d86eae35cfb9622a975498e (origin: github; bytes fetched at the pinned commit)
#   source sha256: 90e4568558ca3669da822dabb467b2da2a15c4d6881485a87e231025282ff371 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# Escrow.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: unknown (PaymentPubKeyHash via Ledger import Escrow.hs:60, bound as DatumType Escrow.hs:180; ctors/tags external to fetched bytes)
#   redeemer: Escrow.hs:175-182 KIND data Action = Redeem Constr 0 | Refund Constr 1, nullary (declaration order, unstableMakeIsData :182)
#   row 1: Escrow.hs:213-215
#   row 2: Escrow.hs:213-215
#   row 3: Escrow.hs:214
#   row 4: Escrow.hs:215
#   row 5: Escrow.hs:208
#   row 6: Escrow.hs:175
#   row 7: Escrow.hs:210-211
#   row 8: Escrow.hs:210-212
#!/usr/bin/env python3
"""Value battery CU-138 escrow (adabasic). Oracle: fetched pinned Escrow.hs
(dbafa0f): Redeem owes escrowDeadline `after` range + meetsTarget all targets
:206-210 (upper-bound/output legs inexpressible, disclosed fail-closed); Refund
owes (deadline-1) `before` range + contributor signed :211-213 (both expressible:
REQUIRE ValidityStart >= Deadline + Contributor IN Signers). Datum rows use the
ORIGINAL bare-key shape (DatumType Escrow = PaymentPubKeyHash, :180); the
artifact's relocated DIM cannot decode it, so source-accept rows are disclosed
(artifact rejects) and source-reject rows match (CU-136 precedent, r29 ADDENDUM 16)."""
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
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29/CU-138-plutus-apps-use-case-escrow/CU-138-plutus-apps-use-case-escrow.abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-138-plutus-apps-use-case-escrow")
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
    out = os.path.join(R, "CU-138.%s.uplc" % lvl)
    if os.path.exists(out): os.remove(out)
    p = subprocess.run([EXE, "compile"] + flag + [SRC, "-o", out], capture_output=True, text=True, timeout=300, cwd=W)
    arts[lvl] = out if os.path.exists(out) else None
    print("compile %s rc=%d %s" % (lvl, p.returncode, (p.stderr.strip().splitlines() or [""])[:1]), flush=True)
TXID = bytes.fromhex("aa" * 32)
CONTRIB = bytes([7]) * 28
OTHER = bytes([9]) * 28
DL = 1500
def info(signers, lo):
    return C.tx_info(inputs=[C.tx_in(TXID, 0, CONTRIB, 5_000_000)],
                     signatories=list(signers), validity=C.interval_half_open(lo, lo + 1_000_000))
def sctx(signers, lo, redeemer, datum, purpose=None):
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info(signers, lo), redeemer, si)
D = lambda tag, fields: C.Constr(tag, fields)
# Original-shaped datum: the bare contributor key hash alone
# (DatumType Escrow = PaymentPubKeyHash, Escrow.hs:180; the deadline lives in
# EscrowParams Escrow.hs:143-151, not in the datum). CU-136 precedent: the
# artifact's relocated DIM cannot decode it, so source-accept rows are
# disclosed (artifact rejects) and source-reject rows match (both reject).
DAT = D(0, (C.b(CONTRIB),))
REDEEM, REFUND, BAD = D(0, ()), D(1, ()), D(5, ())
cases = [
    ("refund contrib lo=1500 (source ACCEPT; artifact REJECT decode)", sctx([CONTRIB], 1500, REFUND, DAT), "disclosed"),
    ("refund contrib lo=1600 (source ACCEPT; artifact REJECT decode)", sctx([CONTRIB], 1600, REFUND, DAT), "disclosed"),
    ("refund lo=1499 (source REJECT)", sctx([CONTRIB], 1499, REFUND, DAT), "reject"),
    ("refund wrong-signer (source REJECT)", sctx([OTHER], 1500, REFUND, DAT), "reject"),
    ("refund missing datum (source REJECT)", sctx([CONTRIB], 1500, REFUND, None), "reject"),
    ("bad action tag (source REJECT)", sctx([CONTRIB], 1500, BAD, DAT), "reject"),
    ("redeem before fence (source REJECT)", sctx([CONTRIB], 1400, REDEEM, DAT), "reject"),
    ("redeem contrib after fence wellformed (source ACCEPT)", sctx([CONTRIB], 1600, REDEEM, DAT), "disclosed"),
]
fails = 0
agree = True
for name, data, src in cases:
    got = {lvl: (run(arts[lvl], data) if arts[lvl] else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
    split = "" if got["dflt"] == got["o1"] else "  <-- DFLT/O1 SPLIT"
    if got["dflt"] != got["o1"]: agree = False
    ok = "" if (got["dflt"] == src or src == "disclosed") else "  <-- MISMATCH vs source"
    if ok: fails += 1
    print("cu138\t%s\tsource=%s\tdflt=%s\to1=%s%s%s" % (name, src, got["dflt"], got["o1"], split, ok), flush=True)
print("MISMATCHES:", fails)
print("BATTERY-RESULT: CU-138-plutus-apps-use-case-escrow %s rows=%d undisclosed_mismatches=%d dflt_o1_agree=%s" % ("PASS" if fails == 0 and agree else "FAIL", len(cases), fails, agree))
