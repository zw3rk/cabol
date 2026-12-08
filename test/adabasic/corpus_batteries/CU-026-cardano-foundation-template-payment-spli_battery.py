# PROVENANCE (Wave 3a, mechanically checked):
#   unit: CU-026-cardano-foundation-template-payment-spli
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : payment-splitter/fullstack/scalus/PaymentSplitterValidator.scala
#   fetched blob sha: 3aee74295ca8e59ebb0db301decec7965372d13f (origin: github; bytes fetched at the pinned commit)
#   source sha256: 78df1e82aebe708d62f5f7d629bf76c8576ee3d4debc34e94e5e99856b0bbe5f (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# PaymentSplitterValidator.scala; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: none (source takes datum: Option[Data] and never reads it, PaymentSplitterValidator.scala:41)
#   redeemer: none (source takes redeemer: Data and never reads it, PaymentSplitterValidator.scala:42)
# WIRE-DATUM: Constr(tags=0;arity=1)|int|none @ PaymentSplitterValidator.scala:41
# WIRE-REDEEMER: Constr(tags=0;arity=0|1)|int|map @ PaymentSplitterValidator.scala:42
#   row 1: PaymentSplitterValidator.scala:110-119
#   row 2: PaymentSplitterValidator.scala:116-118
#   row 3: PaymentSplitterValidator.scala:99-100
#   row 4: PaymentSplitterValidator.scala:113-115
#   row 5: PaymentSplitterValidator.scala:88-91
#   row 6: PaymentSplitterValidator.scala:63-71
#   row 7: PaymentSplitterValidator.scala:56
#   row 8: PaymentSplitterValidator.scala:84
#   row 9: PaymentSplitterValidator.scala:94-107
#   row 10: PaymentSplitterValidator.scala:41
#   row 11: PaymentSplitterValidator.scala:42
#   row 12: PaymentSplitterValidator.scala:42
#   row 13: PaymentSplitterValidator.scala:105
#   row 14: PaymentSplitterValidator.scala:117
#   row 15: PaymentSplitterValidator.scala:116-119
#   row 16: PaymentSplitterValidator.scala:117
#   row 17: PaymentSplitterValidator.scala:61-62
#   row 18: PaymentSplitterValidator.scala:75-77
#   row 19: PaymentSplitterValidator.scala:67-70
#   row 20: PaymentSplitterValidator.scala:72
#   row 21: PaymentSplitterValidator.scala:72
#   row 22: PaymentSplitterValidator.scala:87
#   row 23: PaymentSplitterValidator.scala:98
#   row 24: PaymentSplitterValidator.scala:109
#   row 25: PaymentSplitterValidator.scala:109
#   row 26: PaymentSplitterValidator.scala:51-52
#   row 27: PaymentSplitterValidator.scala:39-45
#   row 28: PaymentSplitterValidator.scala:39-45
#   row 29: PaymentSplitterValidator.scala:39-45
#   row 30: PaymentSplitterValidator.scala:39-45
#   row 31: PaymentSplitterValidator.scala:39-45
#   row 32: PaymentSplitterValidator.scala:67-70
#   row 33: PaymentSplitterValidator.scala:67-70
#!/usr/bin/env python3
"""Battery CU-026 payment-splitter (Scalus, naive variant), FAITHFUL (Wave 3d-3 open-world re-expression).

Oracle: pinned original PaymentSplitterValidator.scala @ cbc86fc5:
NaivePaymentSplitterValidator.spend (:39-45) with the payee list as the
Data parameter (:47-49) applied per instance; the datum Option[Data] and
the redeemer Data are never read. spend finds the own input (:51-52),
folds tx.inputs into exactly one payee-funded input plus ADA-only
contract inputs and rejects anything else (:56-77), folds tx.outputs
into per-payee lovelace sums rejecting script and non-payee outputs
(:79-92), requires every payee paid and every non-funding payee to
receive one identical split (:94-109), and bounds the rounding
remainder in [0, payee count) (:110-127). The Validator base class
rejects every purpose spend does not override.

Dual-verdict rows: each row carries the ORIGINAL's verdict (derived by
hand from the cited source lines) and the ARTIFACT's documented verdict;
the harness asserts the artifact behaves as documented at default and
-O1. The artifact is open-world Structured BASIC: the payee list is the
PARAMETER Payees (concatenated 28-byte key hashes, applied from the
--params sidecar generated here). The instance has three payees.
"""
import os, sys, json as _json
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-026-cardano-foundation-template-payment-spli"
TAG = "cu026"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

# Instance under test: three payees (the source's payeesData list, :47).
A = bytes([0xa1]) * 28
Bk = bytes([0xb2]) * 28
Ck = bytes([0xc3]) * 28
EXT = bytes([0xee]) * 28
SCR = bytes([0x5c]) * 28
OTHER = bytes([0x7d]) * 28
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu026.params.json")
with open(_sidecar, "w") as _f:
    _json.dump({"Payees": [h.hex() for h in (A, Bk, Ck)]}, _f)

TXID = bytes.fromhex("dd" * 32)
INID = bytes.fromhex("ab" * 32)

def key_addr(h):
    return C.ledger_address(h)

def script_addr(h):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))

def value_of(v):
    return v if hasattr(v, "pairs") else C.ada_value(v)

def txout(addr, v):
    return C.Constr(0, (addr, value_of(v), C.Constr(0, ()), C.nothing()))

def txin(idx, addr, v):
    return C.Constr(0, (C.tx_out_ref(INID, idx), txout(addr, v)))

def multi(lovelace, policy, token, qty):
    return C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),))),
                  (C.b(policy), C.Map(((C.b(token), C.i(qty)),)))))

def ctx(ins, outs, datum, redeemer, own=1, purpose=None, refs=()):
    info = C.tx_info(inputs=[txin(n, a, v) for n, (a, v) in enumerate(ins)],
                     reference_inputs=[txin(50 + n, a, v) for n, (a, v) in enumerate(refs)],
                     outputs=[txout(a, v) for a, v in outs], fee=200000,
                     signatories=[A])
    si = purpose if purpose is not None else C.spending_script_info(INID, own, datum)
    return C.script_context(info, redeemer, si)

K = key_addr
S = script_addr(SCR)
MINT = C.minting_script_info(bytes([5]) * 28)
R0 = C.Constr(0, ())
R1 = C.Constr(0, (C.b(b"go"),))
RI = C.i(0)
RM = C.Map(())
D7 = C.i(7)
DC = C.Constr(0, (C.b(A),))

# Base transaction: A funds (10M), the contract UTxO holds 30M, B and C
# receive 10M each, A receives its 10M share plus 9.8M change.
INS = [(K(A), 10000000), (S, 30000000)]
OUTS = [(K(A), 9800000), (K(A), 10000000), (K(Bk), 10000000), (K(Ck), 10000000)]

cases = [
    ("base split: A funds, 30M contract, 10M each", ctx(INS, OUTS, None, RI), None, RI, "accept", "accept"),  # PaymentSplitterValidator.scala:110-119 remainder 0
    ("remainder 2 (< 3 payees)", ctx([(K(A), 10000000), (S, 30000002)], OUTS, None, RI), None, RI, "accept", "accept"),  # PaymentSplitterValidator.scala:116-118 remainder below payee count
    ("payer is the last payee C", ctx([(K(Ck), 10000000), (S, 30000001)], [(K(Ck), 10000000), (K(Ck), 9800000), (K(A), 10000000), (K(Bk), 10000000)], None, RI), None, RI, "accept", "accept"),  # PaymentSplitterValidator.scala:99-100 payer is whichever payee funds
    ("payer's own output unconstrained (50M)", ctx(INS, [(K(A), 50000000), (K(Bk), 10000000), (K(Ck), 10000000)], None, RI), None, RI, "accept", "accept"),  # PaymentSplitterValidator.scala:113-115 change excluded
    ("B paid by two outputs 5M+5M", ctx(INS, [(K(A), 9800000), (K(A), 10000000), (K(Bk), 5000000), (K(Bk), 5000000), (K(Ck), 10000000)], None, RI), None, RI, "accept", "accept"),  # PaymentSplitterValidator.scala:88-91 per-payee sums
    ("two contract inputs 15M+15M", ctx([(K(A), 10000000), (S, 15000000), (S, 15000000)], OUTS, None, RI, own=1), None, RI, "accept", "accept"),  # PaymentSplitterValidator.scala:63-71 contract inputs summed
    ("payee reference input ignored", ctx(INS, OUTS, None, RI, refs=[(K(Bk), 5000000)]), None, RI, "accept", "accept"),  # PaymentSplitterValidator.scala:56 only tx.inputs
    ("payee output carries a native token", ctx(INS, [(K(A), 9800000), (K(A), 10000000), (K(Bk), multi(10000000, bytes([9]) * 28, b"tk", 5)), (K(Ck), 10000000)], None, RI), None, RI, "accept", "accept"),  # PaymentSplitterValidator.scala:84 getLovelace only
    ("outputs in order C, B, A", ctx(INS, [(K(Ck), 10000000), (K(Bk), 10000000), (K(A), 10000000), (K(A), 9800000)], None, RI), None, RI, "accept", "accept"),  # PaymentSplitterValidator.scala:94-107 order-insensitive
    ("datum I 7 and redeemer Constr 0 []", ctx(INS, OUTS, D7, R0), D7, R0, "accept", "accept"),  # PaymentSplitterValidator.scala:41 datum never read
    ("datum Constr 0 [B] and redeemer Constr 0 [B]", ctx(INS, OUTS, DC, R1), DC, R1, "accept", "accept"),  # PaymentSplitterValidator.scala:42 redeemer never read
    ("redeemer Map []", ctx(INS, OUTS, None, RM), None, RM, "accept", "accept"),  # PaymentSplitterValidator.scala:42 redeemer never read
    ("unequal split B 10.5M, C 9.5M", ctx(INS, [(K(A), 9800000), (K(A), 10000000), (K(Bk), 10500000), (K(Ck), 9500000)], None, RI), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:105 exact split
    ("remainder 3 (= payee count)", ctx([(K(A), 10000000), (S, 30000003)], OUTS, None, RI), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:117 remainder < nPayed
    ("shares too low: B, C 9.9M", ctx(INS, [(K(A), 9800000), (K(A), 9900000), (K(Bk), 9900000), (K(Ck), 9900000)], None, RI), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:116-119 too low
    ("shares too high: B, C 10.5M", ctx(INS, [(K(A), 9800000), (K(A), 10500000), (K(Bk), 10500000), (K(Ck), 10500000)], None, RI), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:117 remainder negative
    ("second payee input (A and B fund)", ctx([(K(A), 10000000), (K(Bk), 10000000), (S, 30000000)], OUTS, None, RI, own=2), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:61-62 already found a fee payer
    ("no payee input", ctx([(S, 30000000)], [(K(A), 10000000), (K(Bk), 10000000), (K(Ck), 10000000)], None, RI, own=0), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:75-77 fee payer not found
    ("contract input carries a native token", ctx([(K(A), 10000000), (S, multi(30000000, bytes([9]) * 28, b"tk", 1))], OUTS, None, RI), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:67-70 ADA only
    ("input at a foreign script", ctx([(K(A), 10000000), (S, 30000000), (script_addr(OTHER), 1000000)], OUTS, None, RI), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:72 not contract or payer
    ("input from a non-payee key", ctx([(K(A), 10000000), (S, 30000000), (K(EXT), 1000000)], OUTS, None, RI), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:72 not contract or payer
    ("output at the contract script", ctx(INS, OUTS + [(S, 1000000)], None, RI), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:87 output to script
    ("output to a non-payee key", ctx(INS, OUTS + [(K(EXT), 1000000)], None, RI), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:98 output must be to a payee
    ("payee C unpaid", ctx(INS, [(K(A), 9800000), (K(A), 10000000), (K(Bk), 10000000)], None, RI), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:109 not all payees paid
    ("payer A unpaid", ctx(INS, [(K(Bk), 10000000), (K(Ck), 10000000)], None, RI), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:109 not all payees paid
    ("own input missing from the inputs", ctx(INS, OUTS, None, RI, own=7), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:51-52 findOwnInputOrFail
    ("base split under minting purpose", ctx(INS, OUTS, None, RI, purpose=MINT), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:39-45 only spend is overridden
    ("base split under rewarding purpose", ctx(INS, OUTS, None, RI, purpose=C.rewarding_script_info()), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:39-45 only spend is overridden
    ("base split under certifying purpose", ctx(INS, OUTS, None, RI, purpose=C.certifying_script_info()), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:39-45 only spend is overridden
    ("base split under voting purpose", ctx(INS, OUTS, None, RI, purpose=C.voting_script_info()), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:39-45 only spend is overridden
    ("base split under proposing purpose", ctx(INS, OUTS, None, RI, purpose=C.proposing_script_info()), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:39-45 only spend is overridden
    ("contract input carries a zero-quantity token entry", ctx([(K(A), 10000000), (S, multi(30000000, bytes([9]) * 28, b"tk", 0))], OUTS, None, RI), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:67-70 withoutLovelace.isZero is false for a token entry, even at quantity 0
    ("contract input value without an ADA entry", ctx([(K(A), 10000000), (S, C.Map(((C.b(bytes([9]) * 28), C.Map(((C.b(b"tk"), C.i(1)),))),)))], OUTS, None, RI), None, RI, "reject", "reject"),  # PaymentSplitterValidator.scala:67-70 a value holding only a native token is not ADA only
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
