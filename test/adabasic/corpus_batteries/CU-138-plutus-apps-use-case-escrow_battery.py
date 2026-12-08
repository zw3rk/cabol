# PROVENANCE (Wave 3d open-world re-expression, mechanically checked):
#   unit: CU-138-plutus-apps-use-case-escrow
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Escrow.hs
#   fetched blob sha: 4fb5310800492e438d86eae35cfb9622a975498e (origin: github; bytes fetched at the pinned commit)
#   source sha256: 90e4568558ca3669da822dabb467b2da2a15c4d6881485a87e231025282ff371 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against Escrow.hs; one cite per battery row):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Escrow.hs:175-182 KIND PaymentPubKeyHash bare bytes (DatumType, not a Constr record)
#   redeemer: Escrow.hs:175-182 KIND Action Redeem Constr 0 | Refund Constr 1
# WIRE-DATUM: bytes|none|int|Constr(tags=0;arity=1) @ Escrow.hs:175-182
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0)|int @ Escrow.hs:175-182
#   row 1: Escrow.hs:211-212
#   row 2: Escrow.hs:198
#   row 3: Escrow.hs:198
#   row 4: Escrow.hs:198
#   row 5: Escrow.hs:210-212
#   row 6: Escrow.hs:180
#   row 7: Escrow.hs:211
#   row 8: Escrow.hs:211
#   row 9: Escrow.hs:211
#   row 10: Escrow.hs:204
#   row 11: Escrow.hs:211
#   row 12: Escrow.hs:211
#   row 13: Escrow.hs:211
#   row 14: Escrow.hs:198
#   row 15: Escrow.hs:198
#   row 16: Escrow.hs:198
#   row 17: Escrow.hs:198
#   row 18: Escrow.hs:198
#   row 19: Escrow.hs:198
#   row 20: Escrow.hs:204
#   row 21: Escrow.hs:204
#   row 22: Escrow.hs:204
#   row 23: Escrow.hs:202
#   row 24: Escrow.hs:202
#   row 25: Escrow.hs:202
#   row 26: Escrow.hs:203
#   row 27: Escrow.hs:204
#   row 28: Escrow.hs:214-215
#   row 29: Escrow.hs:214
#   row 30: Escrow.hs:214-215
#   row 31: Escrow.hs:213-215
#   row 32: Escrow.hs:214
#   row 33: Escrow.hs:214
#   row 34: Escrow.hs:214
#   row 35: Escrow.hs:214
#   row 36: Escrow.hs:215
#   row 37: Escrow.hs:175-182
#   row 38: Escrow.hs:175-182
#   row 39: Escrow.hs:180
#   row 40: Escrow.hs:180
#   row 41: Escrow.hs:180
#   row 42: Escrow.hs:215
#   row 43: Escrow.hs:217-222
#   row 44: Escrow.hs:180
#!/usr/bin/env python3
"""Battery CU-138 Escrow (open-world AdaBasic).

Oracle: pinned Escrow.hs @ dbafa0ffdc. Redeem needs the raw upper bound
below the deadline (Interval.after / inclusiveUpperBound) and every escrow
target met (key targets: summed valuePaidTo geq; script targets: exactly
one output at the script with the target datum hash and enough value).
Refund needs the inclusive lower bound strictly after (deadline - 1)
(Interval.before) and the datum's contributor to sign. An open lower bound
one before the deadline therefore passes: the open point reads as the next
tick. Datum and redeemer decode strictly, so a bad datum rejects on Redeem
too. Deployment (sidecar): Deadline = 1000 and three targets
(PaymentPubKeyTarget a1*28 2 ADA, PaymentPubKeyTarget b2*28 1 ADA + 5 tok,
ScriptTarget c3*28 d4*32 4 ADA).

denominators count honored rows only: acc=16/16 rej=28/28 disclosed=0 rows=44.
"""
import json
import os
import sys

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(
    os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B

EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-138-plutus-apps-use-case-escrow"
TAG = "cu138"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

PKA = bytes.fromhex("a1" * 28)
PKB = bytes.fromhex("b2" * 28)
VH = bytes.fromhex("c3" * 28)
DH = bytes.fromhex("d4" * 32)
DH2 = bytes.fromhex("d5" * 32)
OTHER = bytes.fromhex("ee" * 28)
FOREIGN = bytes.fromhex("e1" * 28)
CONTRIB = bytes.fromhex("f5" * 28)
TXID = bytes.fromhex("ef" * 32)
POL = bytes.fromhex("77" * 28)
TOK = b"tok"
DEADLINE = 1000
REDEEM = C.Constr(0, ())
REFUND = C.Constr(1, ())
# Same target list the CardaLog sidecar binds (Constr 0 [pkh, Value] |
# Constr 1 [validatorHash, datumHash, Value]).
# CardaLog sidecar escrow_targets, byte for byte (28-byte c3, 32-byte d4).
TARGETS = (
    "9fd8799f581ca1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a1a140a1401a001e8480ff"
    "d8799f581cb2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2b2a240a1401a000f4240"
    "581c77777777777777777777777777777777777777777777777777777777a143746f6b05ff"
    "d87a9f581cc3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3c3"
    "5820d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4d4"
    "a140a1401a003d0900ffff"
)
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu138.params.json")
with open(_sidecar, "w") as _f:
    json.dump({"Deadline": DEADLINE, "Targets": TARGETS}, _f)

SCRIPT_ADDR = C.Constr(0, (C.Constr(1, (C.b(bytes.fromhex("33" * 28)),)), C.nothing()))
NO_DATUM = C.Constr(0, ())


def value(lovelace, assets=()):
    inner = {}
    for pol, tok, qty in assets:
        inner.setdefault(pol, []).append((tok, qty))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))] if lovelace is not None else []
    for pol, toks in inner.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def interval(lo, hi):
    """lo/hi: ('neg',), ('fin', t, closed) or ('pos',)."""
    def b(x):
        if x[0] == "neg":
            return C.bound(C.Constr(C.NEG_INF_TAG, ()), True)
        if x[0] == "pos":
            return C.bound(C.pos_inf(), True)
        return C.bound(C.finite(x[1]), x[2])
    return C.Constr(0, (b(lo), b(hi)))


def hash_datum(h):
    return C.Constr(1, (C.b(h),))


def inline_datum(d):
    return C.Constr(2, (d,))


def pay_out(pkh, lovelace, assets=(), script=False, stake=None, datum=NO_DATUM):
    cred = C.Constr(1, (C.b(pkh),)) if script else C.pubkey_credential(pkh)
    stake_part = C.nothing() if stake is None else C.just(
        C.Constr(0, (C.pubkey_credential(stake),)))
    addr = C.Constr(0, (cred, stake_part))
    return C.Constr(0, (addr, value(lovelace, assets), datum, C.nothing()))


def ctx(redeemer=REDEEM, dat=None, validity=None, outputs=(), signers=(), info=None, use_datum=True):
    d = C.b(CONTRIB) if dat is None else dat
    own = C.Constr(0, (C.tx_out_ref(TXID, 0), C.Constr(
        0, (SCRIPT_ADDR, value(5_000_000), C.Constr(0, ()), C.nothing()))))
    ti = C.tx_info(inputs=[own], outputs=list(outputs), signatories=list(signers),
                   validity=validity, tx_id=TXID)
    si = info or C.spending_script_info(TXID, 0, d if use_datum else None)
    return (C.script_context(ti, redeemer, si), d if use_datum else None, redeemer)


def A(lovelace=2_000_000, **kw):
    return pay_out(PKA, lovelace, **kw)


def Bk(lovelace=1_000_000, tokq=5, **kw):
    return pay_out(PKB, lovelace, [(POL, TOK, tokq)] if tokq is not None else [], **kw)


def S(lovelace=4_000_000, datum=None, who=VH):
    return pay_out(who, lovelace, script=True, datum=hash_datum(DH) if datum is None else datum)


EARLY = interval(("fin", 100, True), ("fin", 900, True))
GOOD = [A(), Bk(), S()]
LATE = interval(("fin", DEADLINE, True), ("pos",))


def row(name, triple, verdict):
    data, datum, redeemer = triple
    return (name, data, datum, redeemer, verdict, verdict)


cases = [
    ("redeem: every target met, range ends before the deadline", *ctx(validity=EARLY, outputs=GOOD, dat=None), "accept", "accept"),  # Escrow.hs:211-212
    ("redeem: every target overpaid", *ctx(validity=EARLY, outputs=[A(9_000_000), Bk(7_000_000, 9), S(8_000_000)]), "accept", "accept"),  # Escrow.hs:198
    ("redeem: key target paid over two outputs", *ctx(validity=EARLY, outputs=[A(1_000_000), Bk(), A(1_000_000), S()]), "accept", "accept"),  # Escrow.hs:198
    ("redeem: key target output carries a staking credential", *ctx(validity=EARLY, outputs=[A(stake=OTHER), Bk(), S()]), "accept", "accept"),  # Escrow.hs:198
    ("redeem: no signature is required", *ctx(validity=EARLY, outputs=GOOD, signers=[]), "accept", "accept"),  # Escrow.hs:210-212
    ("redeem: the contributor datum is any bytestring", *ctx(dat=C.b(b"\x01\x02\x03"), validity=EARLY, outputs=GOOD), "accept", "accept"),  # Escrow.hs:180
    ("redeem: upper bound closed one before the deadline", *ctx(validity=interval(("fin", 0, True), ("fin", DEADLINE - 1, True)), outputs=GOOD), "accept", "accept"),  # Escrow.hs:211
    ("redeem: upper bound open at the deadline", *ctx(validity=interval(("fin", 0, True), ("fin", DEADLINE, False)), outputs=GOOD), "accept", "accept"),  # Escrow.hs:211
    ("redeem: upper bound NegInf", *ctx(validity=interval(("neg",), ("neg",)), outputs=GOOD), "accept", "accept"),  # Escrow.hs:211
    ("redeem: further outputs to other addresses", *ctx(validity=EARLY, outputs=GOOD + [pay_out(OTHER, 1_000_000), pay_out(FOREIGN, 2_000_000, script=True)]), "accept", "accept"),  # Escrow.hs:204
    ("redeem: upper bound closed at the deadline (lapsed)", *ctx(validity=interval(("fin", 0, True), ("fin", DEADLINE, True)), outputs=GOOD), "reject", "reject"),  # Escrow.hs:211
    ("redeem: upper bound open one past the deadline (lapsed)", *ctx(validity=interval(("fin", 0, True), ("fin", DEADLINE + 1, False)), outputs=GOOD), "reject", "reject"),  # Escrow.hs:211
    ("redeem: unbounded upper end (lapsed)", *ctx(validity=interval(("fin", 0, True), ("pos",)), outputs=GOOD), "reject", "reject"),  # Escrow.hs:211
    ("redeem: first key target underpaid by one", *ctx(validity=EARLY, outputs=[A(1_999_999), Bk(), S()]), "reject", "reject"),  # Escrow.hs:198
    ("redeem: second key target token short", *ctx(validity=EARLY, outputs=[A(), Bk(tokq=4), S()]), "reject", "reject"),  # Escrow.hs:198
    ("redeem: second key target token missing", *ctx(validity=EARLY, outputs=[A(), Bk(tokq=None), S()]), "reject", "reject"),  # Escrow.hs:198
    ("redeem: first key target paid at a script credential", *ctx(validity=EARLY, outputs=[A(script=True), Bk(), S()]), "reject", "reject"),  # Escrow.hs:198
    ("redeem: first key target paid to another key", *ctx(validity=EARLY, outputs=[pay_out(OTHER, 2_000_000), Bk(), S()]), "reject", "reject"),  # Escrow.hs:198
    ("redeem: first key target unpaid, no payments to it", *ctx(validity=EARLY, outputs=[Bk(), S()]), "reject", "reject"),  # Escrow.hs:198
    ("redeem: two outputs at the target script", *ctx(validity=EARLY, outputs=[A(), Bk(), S(), S()]), "reject", "reject"),  # Escrow.hs:204
    ("redeem: no output at the target script", *ctx(validity=EARLY, outputs=[A(), Bk()]), "reject", "reject"),  # Escrow.hs:204
    ("redeem: only a foreign script output", *ctx(validity=EARLY, outputs=[A(), Bk(), S(who=FOREIGN)]), "reject", "reject"),  # Escrow.hs:204
    ("redeem: target script output carries an inline datum", *ctx(validity=EARLY, outputs=[A(), Bk(), S(datum=inline_datum(C.b(DH)))]), "reject", "reject"),  # Escrow.hs:202
    ("redeem: target script output carries no datum", *ctx(validity=EARLY, outputs=[A(), Bk(), S(datum=NO_DATUM)]), "reject", "reject"),  # Escrow.hs:202
    ("redeem: target script output carries another datum hash", *ctx(validity=EARLY, outputs=[A(), Bk(), S(datum=hash_datum(DH2))]), "reject", "reject"),  # Escrow.hs:202
    ("redeem: target script output value short by one", *ctx(validity=EARLY, outputs=[A(), Bk(), S(3_999_999)]), "reject", "reject"),  # Escrow.hs:203
    ("redeem: no outputs at all", *ctx(validity=EARLY, outputs=[], dat=None), "reject", "reject"),  # Escrow.hs:204
    ("refund: contributor signs, range starts at the deadline", *ctx(REFUND, validity=LATE, signers=[CONTRIB]), "accept", "accept"),  # Escrow.hs:214-215
    ("refund: open lower bound at the deadline", *ctx(REFUND, validity=interval(("fin", DEADLINE, False), ("pos",)), signers=[CONTRIB]), "accept", "accept"),  # Escrow.hs:214
    ("refund: contributor among several signers, range well after", *ctx(REFUND, validity=interval(("fin", DEADLINE + 50, True), ("pos",)), signers=[OTHER, CONTRIB]), "accept", "accept"),  # Escrow.hs:214-215
    ("refund: no target is paid", *ctx(REFUND, validity=LATE, signers=[CONTRIB], outputs=[]), "accept", "accept"),  # Escrow.hs:213-215
    ("refund: lower bound PosInf", *ctx(REFUND, validity=interval(("pos",), ("pos",)), signers=[CONTRIB]), "accept", "accept"),  # Escrow.hs:214
    ("refund: range starts one before the deadline", *ctx(REFUND, validity=interval(("fin", DEADLINE - 1, True), ("pos",)), signers=[CONTRIB]), "reject", "reject"),  # Escrow.hs:214
    ("refund: open lower bound one before the deadline", *ctx(REFUND, validity=interval(("fin", DEADLINE - 1, False), ("pos",)), signers=[CONTRIB]), "accept", "accept"),  # Escrow.hs:214 inclusiveLowerBound reads an open point as the next tick
    ("refund: unbounded lower end", *ctx(REFUND, validity=interval(("neg",), ("pos",)), signers=[CONTRIB]), "reject", "reject"),  # Escrow.hs:214
    ("refund: wrong signer", *ctx(REFUND, validity=LATE, signers=[OTHER]), "reject", "reject"),  # Escrow.hs:215
    ("unknown redeemer constructor", *ctx(C.Constr(2, ()), validity=EARLY, outputs=GOOD, signers=[CONTRIB]), "reject", "reject"),  # Escrow.hs:175-182
    ("integer redeemer", *ctx(C.i(0), validity=EARLY, outputs=GOOD), "reject", "reject"),  # Escrow.hs:175-182
    ("integer datum under refund", *ctx(REFUND, dat=C.i(7), validity=LATE, signers=[CONTRIB]), "reject", "reject"),  # Escrow.hs:180
    ("one-field Constr datum under refund", *ctx(REFUND, dat=C.Constr(0, (C.b(CONTRIB),)), validity=LATE, signers=[CONTRIB]), "reject", "reject"),  # Escrow.hs:180
    ("absent datum, redeem", *ctx(validity=EARLY, outputs=GOOD, use_datum=False), "reject", "reject"),  # Escrow.hs:180
    ("refund: unsigned", *ctx(REFUND, validity=LATE, signers=[]), "reject", "reject"),  # Escrow.hs:215
    ("minting purpose twin", *ctx(validity=EARLY, outputs=GOOD, info=C.minting_script_info(POL)), "reject", "reject"),  # Escrow.hs:217-222
    ("integer datum under redeem, all targets met", *ctx(dat=C.i(7), validity=EARLY, outputs=GOOD), "reject", "reject"),  # Escrow.hs:180
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
