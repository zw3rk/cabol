# PROVENANCE (lane 99 r28; Wave 3a open-world re-expression, mechanically checked):
#   unit: CU-117-vesting-permissioned-oracle
#   original: cardano-apexpool/opshin-smart-contract-examples @ 686fa1a8fa2bb895400044f5a03e1df07d7022ce : vesting_oracle_fee/vesting/contract.py
#   fetched blob sha: 386cd36a6db08f05fc2b7c74449360e288ce90c5 (origin: github; == ledger original.blob_sha)
#   source sha256: d9c5f49170301048149b3e7cae3645645bec76dbc1b0b84f91cd22bf476b6f61 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# contract.py; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: contract.py:5-22 KIND Constr 0 [source: PubKeyHash, beneficiary: PubKeyHash, fee_address: bytes, fee: int, deadline: POSIXTime, limit: int]
#   redeemer: contract.py:39-48 KIND Constr 0 ClaimRedeemer / Constr 1 RefundRedeemer (CONSTR_ID)
# WIRE-DATUM: Constr(tags=0|1;arity=6|7)|none @ contract.py:5-22
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0)|Constr(tags=0|1;arity=1)|int @ contract.py:39-48
#   row 1: contract.py:92-93
#   row 2: contract.py:93
#   row 3: contract.py:92-93
#   row 4: contract.py:92-93
#   row 5: contract.py:92-93
#   row 6: contract.py:93
#   row 7: contract.py:93
#   row 8: contract.py:93
#   row 9: contract.py:61-91
#   row 10: contract.py:61-91
#   row 11: contract.py:83-90
#   row 12: contract.py:72-76
#   row 13: contract.py:73
#   row 14: contract.py:73-76
#   row 15: contract.py:89
#   row 16: contract.py:64-66
#   row 17: contract.py:64-66
#   row 18: contract.py:89
#   row 19: contract.py:85
#   row 20: contract.py:87
#   row 21: contract.py:87
#   row 22: contract.py:91
#   row 23: contract.py:89
#   row 24: contract.py:83-90
#   row 25: contract.py:78
#   row 26: contract.py:75-76
#   row 27: contract.py:77
#   row 28: contract.py:77
#   row 29: contract.py:73
#   row 30: contract.py:61-63
#   row 31: contract.py:61-63
#   row 32: contract.py:64-66
#   row 33: contract.py:64-66
#   row 34: contract.py:94-95
#   row 35: contract.py:56
#   row 36: contract.py:51-55
#   row 37: contract.py:51-55
#   row 38: contract.py:52,92-93
#   row 39: contract.py:21,93
#   row 40: contract.py:5-22
#   row 41: contract.py:5-22
#   row 42: contract.py:45-48
#   row 43: contract.py:39-42
#   row 44: contract.py:5-22,61-91
#!/usr/bin/env python3
"""Battery CU-117 vesting with a permissioned oracle and a claim fee (OpShin contract.py), open-world AdaBasic.

Oracle: pinned vesting_oracle_fee/vesting/contract.py @ 686fa1a8.
Claim (:56-91) needs the beneficiary among the signatories (:61-63),
contains(make_from(deadline), valid_range) (:64-66), an output whose
payment-credential hash equals fee_address with a lovelace amount of at
least fee (:70-78), and a reference input without a reference script
whose inline datum carries info > limit (:82-91). Refund (:92-93) needs
the source among the signatories. Any other redeemer or purpose fails
(:94-95).

Dual-verdict rows (lane 99 r30 rule G): each row carries the ORIGINAL's
verdict and the ARTIFACT's documented verdict; the harness asserts the
artifact behaves as documented at default and -O1.
44 rows: 20 accept/accept, 24 reject/reject, 0 disclosed. The source reads the
datum fields by position (no tag or arity check) and the redeemer by its
constructor tag only, and so does the artifact (Wave 3d-3: raw redeemer tag,
positional datum retag into the OPEN VestingParams).
"""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-117-vesting-permissioned-oracle"
TAG = "cu117"
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")

TXID = bytes.fromhex("aa" * 32)
SRCKEY = b"s" * 28
BEN = b"b" * 28
FEEK = b"f" * 28
OTHER = b"x" * 28
KX = b"e" * 28
DL = 1000
FEE_AMT = 5
LIMIT = 42
def datum(src=SRCKEY, ben=BEN, fee_addr=FEEK, fee=FEE_AMT, dl=DL, limit=LIMIT, tag=0, extra=()):
    return C.Constr(tag, (C.b(src), C.b(ben), C.b(fee_addr), C.i(fee), C.i(dl), C.i(limit)) + tuple(extra))
DAT = datum()
DAT_TAG1 = datum(tag=1)
DAT_7 = datum(extra=(C.i(0),))
DAT_FEE32 = datum(fee_addr=b"\x22" * 32)
DAT_DLBYTES = C.Constr(0, (C.b(SRCKEY), C.b(BEN), C.b(FEEK), C.i(FEE_AMT), C.b(b"later"), C.i(LIMIT)))
CLAIM, REFUND, ELSE = C.Constr(0, ()), C.Constr(1, ()), C.Constr(2, ())
REFUND_EXTRA = C.Constr(1, (C.i(0),))
CLAIM_EXTRA = C.Constr(0, (C.i(0),))
REDEEM_I1 = C.i(1)
MINT = C.minting_script_info(bytes([5]) * 28)
REWARD = C.rewarding_script_info()

def ctx(red, signers, lo, dat=DAT, purpose=None):
    info = C.tx_info(inputs=[], validity=C.interval_closed_from(lo), signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, dat)
    return C.script_context(info, red, si)

# Claim-capable contexts: fee outputs + oracle reference inputs.
def addr_key(pkh):
    return C.Constr(0, (C.Constr(0, (C.b(pkh),)), C.nothing()))
def addr_script(h):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))
def txout(addr, lovelace, datum=None, refscript=None):
    od = C.Constr(0, ()) if datum is None else C.Constr(2, (datum,))
    return C.Constr(0, (addr, C.ada_value(lovelace), od,
                        C.nothing() if refscript is None else refscript))
def txin_ref(datum_obj, refscript=None, od=None):
    return C.Constr(0, (C.tx_out_ref(bytes.fromhex("0f" * 32), 0),
                        txout(addr_key(KX), 2000000, datum_obj,
                              refscript if refscript is not None else C.nothing())
                        if od is None else
                        C.Constr(0, (addr_key(KX), C.ada_value(2000000), od,
                                    C.nothing()))))
PUBLISH = lambda info: C.Constr(0, (C.b(KX), C.i(DL), C.i(info)))
def fee_out(amount=FEE_AMT):
    return txout(addr_key(FEEK), amount)
def ctx_claim(red, signers, lo, dat=DAT, outs=None, refs=None, validity=None):
    info = C.tx_info(inputs=[],
                     reference_inputs=[txin_ref(PUBLISH(LIMIT + 1))] if refs is None else refs,
                     outputs=[fee_out(), txout(addr_key(BEN), 3000000)] if outs is None else outs,
                     validity=C.interval_closed_from(lo) if validity is None else validity,
                     signatories=list(signers))
    si = C.spending_script_info(TXID, 0, dat)
    return C.script_context(info, red, si)

NEG_INF = C.Constr(0, ())
def validity(lo_ext, lo_closed, hi_ext=None, hi_closed=True):
    return C.Constr(0, (C.bound(lo_ext, lo_closed),
                        C.bound(C.pos_inf() if hi_ext is None else hi_ext, hi_closed)))

cases = [
    ("refund source-signed lower=500", ctx(REFUND, [SRCKEY], 500), DAT, REFUND, "accept", "accept"),  # contract.py:92-93 source signs
    ("refund source-signed lower=2000 (anytime)", ctx(REFUND, [SRCKEY], 2000), DAT, REFUND, "accept", "accept"),  # contract.py:93 no time condition
    ("refund source-signed no lower bound", ctx_claim(REFUND, [SRCKEY], DL, validity=validity(NEG_INF, True)), DAT, REFUND, "accept", "accept"),  # contract.py:92-93 validity never read on refund
    ("refund source-signed NegInf lower finite upper", ctx_claim(REFUND, [SRCKEY], DL, validity=validity(NEG_INF, True, C.finite(DL), False)), DAT, REFUND, "accept", "accept"),  # contract.py:92-93
    ("refund source-signed PosInf lower", ctx_claim(REFUND, [SRCKEY], DL, validity=validity(C.pos_inf(), True)), DAT, REFUND, "accept", "accept"),  # contract.py:92-93
    ("refund wrong-signer", ctx(REFUND, [OTHER], 500), DAT, REFUND, "reject", "reject"),  # contract.py:93 source not among signatories
    ("refund no signers", ctx(REFUND, [], 500), DAT, REFUND, "reject", "reject"),  # contract.py:93
    ("refund wrong-signer no lower bound", ctx_claim(REFUND, [OTHER], DL, validity=validity(NEG_INF, True)), DAT, REFUND, "reject", "reject"),  # contract.py:93
    ("claim full fee+oracle ok", ctx_claim(CLAIM, [BEN], DL), DAT, CLAIM, "accept", "accept"),  # contract.py:61-91 every leg holds
    ("claim overpaid fee, oracle 1000, lower=deadline+5000", ctx_claim(CLAIM, [BEN], DL + 5000, outs=[fee_out(FEE_AMT + 1)], refs=[txin_ref(PUBLISH(1000))]), DAT, CLAIM, "accept", "accept"),  # contract.py:61-91
    ("claim oracle 2nd-of-2 reference inputs", ctx_claim(CLAIM, [BEN], DL, refs=[txin_ref(PUBLISH(1)), txin_ref(PUBLISH(LIMIT + 1))]), DAT, CLAIM, "accept", "accept"),  # contract.py:83-90 any reference input may carry the oracle
    ("claim fee output 2nd of 3", ctx_claim(CLAIM, [BEN], DL, outs=[txout(addr_key(BEN), 3000000), fee_out(), txout(addr_key(OTHER), 7)]), DAT, CLAIM, "accept", "accept"),  # contract.py:72-76 scan of every output
    ("claim fee output at a script credential", ctx_claim(CLAIM, [BEN], DL, outs=[txout(addr_script(FEEK), FEE_AMT)]), DAT, CLAIM, "accept", "accept"),  # contract.py:73 credential_hash of any credential kind
    ("claim fee: short output then sufficient output", ctx_claim(CLAIM, [BEN], DL, outs=[fee_out(FEE_AMT - 1), fee_out(FEE_AMT)]), DAT, CLAIM, "accept", "accept"),  # contract.py:73-76 fp set by any matching output
    ("claim oracle datum owner/deadline of other types", ctx_claim(CLAIM, [BEN], DL, refs=[txin_ref(C.Constr(0, (C.i(7), C.b(b"later"), C.i(LIMIT + 1))))]), DAT, CLAIM, "accept", "accept"),  # contract.py:89 only info is read
    ("claim lower=deadline closed", ctx_claim(CLAIM, [BEN], DL), DAT, CLAIM, "accept", "accept"),  # contract.py:64-66 make_from(deadline) is inclusive
    ("claim open lower bound at deadline", ctx_claim(CLAIM, [BEN], DL, validity=C.Constr(0, (C.bound(C.finite(DL), False), C.bound(C.pos_inf(), True)))), DAT, CLAIM, "accept", "accept"),  # contract.py:64-66 a closed bound at the deadline contains an open one
    ("claim oracle info == limit", ctx_claim(CLAIM, [BEN], DL, refs=[txin_ref(PUBLISH(LIMIT))]), DAT, CLAIM, "reject", "reject"),  # contract.py:89 strict >
    ("claim oracle refscript SomeScriptHash", ctx_claim(CLAIM, [BEN], DL, refs=[txin_ref(PUBLISH(LIMIT + 1), refscript=C.just(C.b(bytes.fromhex("5c" * 28))))]), DAT, CLAIM, "reject", "reject"),  # contract.py:85 NoScriptHash only
    ("claim oracle datum-hash-only", ctx_claim(CLAIM, [BEN], DL, refs=[txin_ref(PUBLISH(LIMIT + 1), od=C.Constr(1, (C.b(b"\x11" * 32),)))]), DAT, CLAIM, "reject", "reject"),  # contract.py:87 SomeOutputDatum only
    ("claim oracle no datum", ctx_claim(CLAIM, [BEN], DL, refs=[txin_ref(PUBLISH(LIMIT + 1), od=C.Constr(0, ()))]), DAT, CLAIM, "reject", "reject"),  # contract.py:87
    ("claim no reference inputs", ctx_claim(CLAIM, [BEN], DL, refs=[]), DAT, CLAIM, "reject", "reject"),  # contract.py:91 dc stays False
    ("claim oracle info of bytes type", ctx_claim(CLAIM, [BEN], DL, refs=[txin_ref(C.Constr(0, (C.b(KX), C.i(DL), C.b(b"high"))))]), DAT, CLAIM, "reject", "reject"),  # contract.py:89 unIData fails on bytes
    ("claim oracle bytes info first, valid oracle second", ctx_claim(CLAIM, [BEN], DL, refs=[txin_ref(C.Constr(0, (C.b(KX), C.i(DL), C.b(b"high")))), txin_ref(PUBLISH(LIMIT + 1))]), DAT, CLAIM, "reject", "reject"),  # contract.py:83-90 the first reference input's read fails the script
    ("claim fee short by 1", ctx_claim(CLAIM, [BEN], DL, outs=[fee_out(FEE_AMT - 1)]), DAT, CLAIM, "reject", "reject"),  # contract.py:78 fee too small
    ("claim fee split over two outputs", ctx_claim(CLAIM, [BEN], DL, outs=[fee_out(3), fee_out(3)]), DAT, CLAIM, "reject", "reject"),  # contract.py:75-76 one output must carry the fee
    ("claim no fee-address output", ctx_claim(CLAIM, [BEN], DL, outs=[txout(addr_key(BEN), 9000000)]), DAT, CLAIM, "reject", "reject"),  # contract.py:77 fee address not found
    ("claim no outputs", ctx_claim(CLAIM, [BEN], DL, outs=[]), DAT, CLAIM, "reject", "reject"),  # contract.py:77
    ("claim fee_address 32 bytes", ctx_claim(CLAIM, [BEN], DL, dat=DAT_FEE32), DAT_FEE32, CLAIM, "reject", "reject"),  # contract.py:73 no 28-byte credential hash equals it
    ("claim wrong-signer", ctx_claim(CLAIM, [OTHER], DL), DAT, CLAIM, "reject", "reject"),  # contract.py:61-63 beneficiary missing
    ("claim source-signed only", ctx_claim(CLAIM, [SRCKEY], DL), DAT, CLAIM, "reject", "reject"),  # contract.py:61-63 only the beneficiary claims
    ("claim lower=deadline-1", ctx_claim(CLAIM, [BEN], DL - 1), DAT, CLAIM, "reject", "reject"),  # contract.py:64-66 too early
    ("claim no lower bound", ctx_claim(CLAIM, [BEN], DL, validity=validity(NEG_INF, True)), DAT, CLAIM, "reject", "reject"),  # contract.py:64-66 an unbounded start is not contained in make_from
    ("else-redeemer Constr 2 source-signed", ctx(ELSE, [SRCKEY], 500), DAT, ELSE, "reject", "reject"),  # contract.py:94-95 wrong redeemer
    ("redeemer I 1 source-signed", ctx(REDEEM_I1, [SRCKEY], 500), DAT, REDEEM_I1, "reject", "reject"),  # contract.py:56 isinstance of a non-Constr fails
    ("refund minting purpose", ctx(REFUND, [SRCKEY], 500, purpose=MINT), DAT, REFUND, "reject", "reject"),  # contract.py:51-55 spending validator only
    ("refund rewarding purpose", ctx(REFUND, [SRCKEY], 500, purpose=REWARD), DAT, REFUND, "reject", "reject"),  # contract.py:51-55
    ("refund no-datum source-signed", ctx(REFUND, [SRCKEY], 500, dat=None), None, REFUND, "reject", "reject"),  # contract.py:52,92-93 the datum is required
    ("refund datum with bytes deadline", ctx(REFUND, [SRCKEY], 500, dat=DAT_DLBYTES), DAT_DLBYTES, REFUND, "accept", "accept"),  # contract.py:21,93 deadline unread on refund
    ("refund datum tag 1", ctx(REFUND, [SRCKEY], 500, dat=DAT_TAG1), DAT_TAG1, REFUND, "accept", "accept"),  # contract.py:5-22 attribute access ignores the datum tag (retagged positionally)
    ("refund datum with 7 fields", ctx(REFUND, [SRCKEY], 500, dat=DAT_7), DAT_7, REFUND, "accept", "accept"),  # contract.py:5-22 trailing datum fields ignored; VestingParams is OPEN (Wave 3d-2)
    ("refund redeemer Constr 1 with a field", ctx(REFUND_EXTRA, [SRCKEY], 500), DAT, REFUND_EXTRA, "accept", "accept"),  # contract.py:45-48 isinstance reads (:92) the redeemer tag only
    ("claim redeemer Constr 0 with a field", ctx_claim(CLAIM_EXTRA, [BEN], DL), DAT, CLAIM_EXTRA, "accept", "accept"),  # contract.py:39-42 isinstance reads (:56) the redeemer tag only
    ("claim datum tag 1 full fee+oracle ok", ctx_claim(CLAIM, [BEN], DL, dat=DAT_TAG1), DAT_TAG1, CLAIM, "accept", "accept"),  # contract.py:5-22,61-91 claim reads the datum fields by position, tag unchecked
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
