# PROVENANCE (lane 99 r28, mechanically checked):
#   unit: CU-236-pyscc-prototype-example
#   original: OpShin/pyscc @ 252a1e091b03785ac0d8240fabcdf6bee8020246 : examples/real_sc.py
#   fetched blob sha: d6b0c8ef10154931797cc946ec63916ddd0f2b4b (origin: github; bytes fetched at the pinned commit)
#   source sha256: 117a7bbd711281bd8c3213a8b54e832fa832dd1d76ebd08597d2f4716bd686b2 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# real_sc.py; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: real_sc.py:4-6 KIND class CancelDatum CONSTR_ID 0 [pubkeyhash: bytes]
#   redeemer: real_sc.py:9-10 KIND class CancelRedeemer CONSTR_ID 0 (nullary)
# WIRE-DATUM: Constr(tags=0|1;arity=1|2)|bytes|none @ real_sc.py:4-6
# WIRE-REDEEMER: Constr(tags=0|1;arity=0)|int @ real_sc.py:9-10
#   row 1: real_sc.py:14
#   row 2: real_sc.py:14
#   row 3: real_sc.py:14
#   row 4: real_sc.py:13
#   row 5: real_sc.py:9-10
#   row 6: real_sc.py:14
#   row 7: real_sc.py:14
#   row 8: real_sc.py:14
#   row 9: real_sc.py:4-6
#   row 10: real_sc.py:4-6
#   row 11: real_sc.py:14
#   row 12: real_sc.py:13
#   row 13: real_sc.py:13-14
#   row 14: real_sc.py:14
#   row 15: real_sc.py:6,14
#   row 16: real_sc.py:13-14
#!/usr/bin/env python3
"""Battery CU-236-pyscc-prototype-example (cancel pubkeyhash check). Oracle: pinned original examples/real_sc.py @ 252a1e09 (fetched 323 bytes). The pinned pyscc toolchain cannot compile real_sc.py, so no executed-original verdicts exist; every orig label below is source-intent-derived from the annotations at real_sc.py:9-14 (review-r30 oracle marks each intent row "(intent?)").
Wave 3d-2: the artifact is open-world Structured BASIC (TYPE CancelDatum CONSTR 0 OPEN with a ByteString key); Wave 3d-3: the datum is re-tagged to Constr 0 before decoding (UN_CONSTR_FIELDS), so the tag-1 probe matches the source's tag-agnostic positional read as well; nothing is disclosed.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art)."""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-236-pyscc-prototype-example"
TAG = "cu236"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", "CU-236-pyscc-prototype-example")

TXID = bytes.fromhex("aa" * 32)
BEN = bytes([7]) * 28
OTHER = bytes([9]) * 28
K3 = bytes([11]) * 28
W32 = bytes([13]) * 32
MINT = C.minting_script_info(bytes([5]) * 28)
DAT = C.Constr(0, (C.b(BEN),))
U = C.Constr(0, ())
R1 = C.Constr(1, ())
RI0 = C.i(0)

def ctx(signers=(BEN,), lo=500, purpose=None):
    return ctx2(U, DAT, signers, lo, purpose)

def ctx2(red=U, datum=DAT, signers=(BEN,), lo=500, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, BEN, 5000000)],
                     signatories=list(signers),
                     validity=C.interval_half_open(lo, lo + 1000000))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, red, si)

cases = [
    ("key-signed (source ACCEPT)", ctx(), DAT, U, "accept", "accept"),  # real_sc.py:14
    ("key-signed later validity (source ACCEPT)", ctx(lo=1500), DAT, U, "accept", "accept"),  # real_sc.py:14
    ("multi-signer (source ACCEPT)", ctx2(signers=(OTHER, BEN, K3)), DAT, U, "accept", "accept"),  # real_sc.py:14
    ("redeemer int 0 (source ACCEPT annotation only)", ctx2(red=RI0), DAT, RI0, "accept", "accept"),  # real_sc.py:13
    ("redeemer Constr 1 (source ACCEPT intent, no dynamic check)", ctx2(red=R1), DAT, R1, "accept", "accept"),  # real_sc.py:9-10 CancelRedeemer def; :13 (intent, no dynamic check)
    ("wrong-signer (source REJECT)", ctx(signers=(OTHER,)), DAT, U, "reject", "reject"),  # real_sc.py:14
    ("no signers (source REJECT)", ctx(signers=()), DAT, U, "reject", "reject"),  # real_sc.py:14
    ("datum names OTHER signed BEN (source REJECT)", ctx2(datum=C.Constr(0, (C.b(OTHER),))), C.Constr(0, (C.b(OTHER),)), U, "reject", "reject"),  # real_sc.py:14
    ("datum Constr 1 (source-intent ACCEPT)", ctx2(datum=C.Constr(1, (C.b(BEN),))), C.Constr(1, (C.b(BEN),)), U, "accept", "accept"),  # real_sc.py:4-6
    ("datum Constr 0 two-field (source-intent ACCEPT)", ctx2(datum=C.Constr(0, (C.b(BEN), C.i(0)))), C.Constr(0, (C.b(BEN), C.i(0))), U, "accept", "accept"),  # real_sc.py:4-6 positional read admits trailing fields; artifact OPEN tag-shape matches
    ("datum bare bytes (source REJECT)", ctx2(datum=C.b(BEN)), C.b(BEN), U, "reject", "reject"),  # real_sc.py:14
    ("no datum (source REJECT)", C.script_context(C.tx_info(inputs=[C.tx_in(TXID, 0, BEN, 5000000)], signatories=[BEN], validity=C.interval_half_open(500, 1000500)), U, C.spending_script_info(TXID, 0, None)), None, U, "reject", "reject"),  # real_sc.py:13
    ("key-signed minting-purpose (source REJECT)", ctx(signers=(BEN,), purpose=MINT), DAT, U, "reject", "reject"),  # real_sc.py:13-14
    ("datum key 32 bytes signed by the same 32 bytes (source ACCEPT)", ctx2(datum=C.Constr(0, (C.b(W32),)), signers=(W32,)), C.Constr(0, (C.b(W32),)), U, "accept", "accept"),  # real_sc.py:14 raw bytes equality at any width
    ("datum key is an integer (source REJECT)", ctx2(datum=C.Constr(0, (C.i(5),))), C.Constr(0, (C.i(5),)), U, "reject", "reject"),  # real_sc.py:6,14 pubkeyhash read as bytes
    ("key-signed rewarding-purpose (source REJECT)", ctx(signers=(BEN,), purpose=C.rewarding_script_info()), DAT, U, "reject", "reject"),  # real_sc.py:13-14 no datum outside spending
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
