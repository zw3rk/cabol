# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-233-julc-java-examples
#   original: bloxbean/julc @ 4401b1a81e67e9e01e6f32c3a3fd5d08802d7db6 : julc-playground/src/main/resources/examples/VestingValidator.java
#   fetched blob sha: 15016ca7ec3a7db95c94478e01a8609336004860 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 8e95f696d3ac5b7d76862c42ce1304b2931c9577be7f578a4cebf6dfb3f74fb5 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# VestingValidator.java; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: VestingValidator.java:5-5 KIND record VestingDatum(beneficiary, deadline) (PlutusData fields)
#   redeemer: VestingValidator.java:12-12 KIND PlutusData (opaque; validate takes a PlutusData redeemer and ignores it)
# WIRE-DATUM: Constr(tags=0|1;arity=2|3)|none @ VestingValidator.java:5
# WIRE-REDEEMER: Constr(tags=0|3;arity=0) @ VestingValidator.java:12
#   row 1: VestingValidator.java:13-15
#   row 2: VestingValidator.java:12
#   row 3: VestingValidator.java:15
#   row 4: VestingValidator.java:15
#   row 5: VestingValidator.java:15
#   row 6: VestingValidator.java:5
#   row 7: VestingValidator.java:5
#   row 8: VestingValidator.java:15
#   row 9: VestingValidator.java:15
#   row 10: VestingValidator.java:14-15
#   row 11: VestingValidator.java:5
#   row 12: VestingValidator.java:5
#   row 13: VestingValidator.java:5
#   row 14: VestingValidator.java:13
#   row 15: VestingValidator.java:13
#   row 16: VestingValidator.java:13
#   row 17: VestingValidator.java:13
#   row 18: VestingValidator.java:14-15
#   row 19: VestingValidator.java:14-15
#   row 20: VestingValidator.java:5
#   row 21: VestingValidator.java:14-15
#   row 22: VestingValidator.java:14-15
#   row 23: VestingValidator.java:5
#!/usr/bin/env python3
"""Battery CU-233-julc-java-examples (vesting beneficiary-sig check), open-world AdaBasic.

Oracle: pinned original VestingValidator.java @ 4401b1a8 (fetched 540
bytes): validate accepts iff the datum's beneficiary key is among the
transaction signatories (:13-15); the redeemer and the datum's deadline
are never read (:5,12). The artifact reads Beneficiary as a ByteString
of any width and leaves Deadline as Data, so every row keeps the
original's verdict. Dual-verdict rows (lane 99 r30 B6): (name, data,
datum, redeemer, orig, art)."""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-233-julc-java-examples"
TAG = "cu233"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-233-julc-java-examples")

TXID = bytes.fromhex("aa" * 32)
BEN = bytes([7]) * 28
OTHER = bytes([9]) * 28
K3 = bytes([3]) * 28
W32 = bytes([7]) * 32
W27 = bytes([5]) * 27
MINT = C.minting_script_info(bytes([5]) * 28)
CERT = C.certifying_script_info()
PROP = C.proposing_script_info()
DAT = C.Constr(0, (C.b(BEN), C.i(1000)))
U = C.Constr(0, ())
R3 = C.Constr(3, ())
NEGINF = C.Constr(0, (C.bound(C.Constr(0, ()), True), C.bound(C.pos_inf(), True)))

def ctx(signers=(BEN,), lo=500, purpose=None):
    return ctxd(DAT, U, signers, lo, purpose, None, ())

def ctxd(dat, red=U, signers=(BEN,), lo=500, purpose=None, validity=None, outputs=()):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, BEN, 5000000)],
                     outputs=list(outputs),
                     signatories=list(signers),
                     validity=validity if validity is not None else C.interval_half_open(lo, lo + 1000000))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, dat)
    return C.script_context(info, red, si)

cases = [
    ("beneficiary-signed (source ACCEPT)", ctx(), DAT, U, "accept", "accept"),  # VestingValidator.java:13-15
    ("multi-signer scan (source ACCEPT)", ctxd(DAT, R3, (OTHER, BEN, K3)), DAT, R3, "accept", "accept"),  # VestingValidator.java:12 redeemer ignored; :15 multi-signer scan
    ("beneficiary-signed lo-before-deadline (source ACCEPT)", ctx(lo=500), DAT, U, "accept", "accept"),  # VestingValidator.java:15
    ("beneficiary-signed lo-after-deadline (source ACCEPT)", ctx(lo=1500), DAT, U, "accept", "accept"),  # VestingValidator.java:15
    ("signed NegInf-lower with outputs (source ACCEPT)", ctxd(DAT, U, (BEN,), 500, None, NEGINF, [C.tx_out(OTHER, 3000000)]), DAT, U, "accept", "accept"),  # VestingValidator.java:15
    ("deadline B'x' (source ACCEPT)", ctxd(C.Constr(0, (C.b(BEN), C.b(b"x")))), C.Constr(0, (C.b(BEN), C.b(b"x"))), U, "accept", "accept"),  # VestingValidator.java:5
    ("deadline Constr 0 [] (source ACCEPT)", ctxd(C.Constr(0, (C.b(BEN), C.Constr(0, ())))), C.Constr(0, (C.b(BEN), C.Constr(0, ()))), U, "accept", "accept"),  # VestingValidator.java:5
    ("wrong-signer (source REJECT)", ctx(signers=(OTHER,)), DAT, U, "reject", "reject"),  # VestingValidator.java:15
    ("no signers (source REJECT)", ctx(signers=()), DAT, U, "reject", "reject"),  # VestingValidator.java:15
    ("beneficiary/signer mismatch (source REJECT)", ctxd(C.Constr(0, (C.b(OTHER), C.i(1000)))), C.Constr(0, (C.b(OTHER), C.i(1000))), U, "reject", "reject"),  # VestingValidator.java:14-15
    ("no datum (source REJECT)", ctxd(None), None, U, "reject", "reject"),  # VestingValidator.java:5
    ("datum 3 fields (source REJECT)", ctxd(C.Constr(0, (C.b(BEN), C.i(1000), C.i(0)))), C.Constr(0, (C.b(BEN), C.i(1000), C.i(0))), U, "reject", "reject"),  # VestingValidator.java:5
    ("datum tag 1 (source REJECT)", ctxd(C.Constr(1, (C.b(BEN), C.i(1000)))), C.Constr(1, (C.b(BEN), C.i(1000))), U, "reject", "reject"),  # VestingValidator.java:5
    ("beneficiary-signed minting-purpose (source REJECT)", ctx(purpose=MINT), DAT, U, "reject", "reject"),  # VestingValidator.java:13
    ("wrong-signer minting-purpose (source REJECT)", ctx(signers=(OTHER,), purpose=MINT), DAT, U, "reject", "reject"),  # VestingValidator.java:13
    ("certifying RegStaking (source REJECT)", ctxd(DAT, U, (BEN,), 500, CERT), DAT, U, "reject", "reject"),  # VestingValidator.java:13
    ("proposing purpose (source REJECT)", ctxd(DAT, U, (BEN,), 500, PROP), DAT, U, "reject", "reject"),  # VestingValidator.java:13
    ("32-byte beneficiary==signer (source ACCEPT)", ctxd(C.Constr(0, (C.b(W32), C.i(1000))), U, (W32,)), C.Constr(0, (C.b(W32), C.i(1000))), U, "accept", "accept"),  # VestingValidator.java:14-15
    ("beneficiary I 5 (source REJECT)", ctxd(C.Constr(0, (C.i(5), C.i(1000)))), C.Constr(0, (C.i(5), C.i(1000))), U, "reject", "reject"),  # VestingValidator.java:14-15
    ("deadline I -1 (source ACCEPT)", ctxd(C.Constr(0, (C.b(BEN), C.i(-1)))), C.Constr(0, (C.b(BEN), C.i(-1))), U, "accept", "accept"),  # VestingValidator.java:5
    ("27-byte beneficiary==signer (source ACCEPT)", ctxd(C.Constr(0, (C.b(W27), C.i(1000))), U, (W27,)), C.Constr(0, (C.b(W27), C.i(1000))), U, "accept", "accept"),  # VestingValidator.java:14-15 raw byte equality at any width
    ("empty beneficiary, other signer (source REJECT)", ctxd(C.Constr(0, (C.b(b""), C.i(1000)))), C.Constr(0, (C.b(b""), C.i(1000))), U, "reject", "reject"),  # VestingValidator.java:14-15 no signatory equals empty bytes
    ("deadline Map [] (source ACCEPT)", ctxd(C.Constr(0, (C.b(BEN), C.Map(())))), C.Constr(0, (C.b(BEN), C.Map(()))), U, "accept", "accept"),  # VestingValidator.java:5 deadline is never read
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
