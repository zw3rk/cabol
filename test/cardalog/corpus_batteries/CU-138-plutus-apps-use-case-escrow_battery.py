# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-138-plutus-apps-use-case-escrow):
#   unit: CU-138-plutus-apps-use-case-escrow
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Escrow.hs
#   fetched blob sha: 4fb5310800492e438d86eae35cfb9622a975498e (origin: github; bytes fetched at the pinned commit)
#   source sha256: 90e4568558ca3669da822dabb467b2da2a15c4d6881485a87e231025282ff371 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (Wave 3d-3 sweep): the source validator is parameterised over
# EscrowParams (Escrow.hs:143-151, mkTypedValidatorParam :219). Two `:- param`
# values are bound from the sidecar (SUB-PARAM-1, CU-138-plutus-apps-use-case-escrow.params.json):
# escrow_deadline = 1000 and escrow_targets = [PaymentPubKeyTarget a1*28 2 ADA,
# PaymentPubKeyTarget b2*28 (1 ADA + 5 tok), ScriptTarget c3*28 d4*32 4 ADA]
# (Constr 0 [pkh, Value] | Constr 1 [validatorHash, datumHash, Value], :126-129).
# One deployment backs every row; an empty target list is not exercised.
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: raw tx_validity decode, sum_all payee payments over tx_output/3, list_elem target fold).
# WIRE SHAPE (verified row-by-row against the fetched original Escrow.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: DatumType Escrow = PaymentPubKeyHash, a bare bytestring (Escrow.hs:175-182)
#   redeemer: Action = Redeem Constr 0 [] | Refund Constr 1 [] (Escrow.hs:175-182)
#   (an integer and a one-field Constr datum, an absent datum, a tag-2 and an
#   integer redeemer ride the negative rows)
# WIRE-DATUM: bytes @ Escrow.hs:175-182 | none @ Escrow.hs:175-182 | int (row 39) @ Escrow.hs:175-182 | Constr:0:1 (row 40) @ Escrow.hs:175-182
# WIRE-REDEEMER: Constr(tags=0..2;arity=0) @ Escrow.hs:175-182 | int (row 38) @ Escrow.hs:175-182
#   row 1: Escrow.hs:211-212 (redeem: every target met, range ends before the deadline: both ACCEPT)
#   row 2: Escrow.hs:198,203 (redeem: every target overpaid: both ACCEPT)
#   row 3: Escrow.hs:198 (redeem: key target paid over two outputs: both ACCEPT)
#   row 4: Escrow.hs:198 (redeem: key target output carries a staking credential: both ACCEPT)
#   row 5: Escrow.hs:210-212 (redeem: no signature is required: both ACCEPT)
#   row 6: Escrow.hs:180,210-212 (redeem: the contributor datum is any bytestring: both ACCEPT)
#   row 7: Escrow.hs:211 (redeem: upper bound closed one before the deadline: both ACCEPT)
#   row 8: Escrow.hs:211 (redeem: upper bound open at the deadline: both ACCEPT)
#   row 9: Escrow.hs:211 (redeem: upper bound NegInf: both ACCEPT)
#   row 10: Escrow.hs:204 (redeem: further outputs to other addresses: both ACCEPT)
#   row 11: Escrow.hs:211 (redeem: upper bound closed at the deadline (lapsed): both REJECT)
#   row 12: Escrow.hs:211 (redeem: upper bound open one past the deadline (lapsed): both REJECT)
#   row 13: Escrow.hs:211 (redeem: unbounded upper end (lapsed): both REJECT)
#   row 14: Escrow.hs:198 (redeem: first key target underpaid by one: both REJECT)
#   row 15: Escrow.hs:198 (redeem: second key target token short: both REJECT)
#   row 16: Escrow.hs:198 (redeem: second key target token missing: both REJECT)
#   row 17: Escrow.hs:198 (redeem: first key target paid at a script credential: both REJECT)
#   row 18: Escrow.hs:198 (redeem: first key target paid to another key: both REJECT)
#   row 19: Escrow.hs:198 (redeem: first key target unpaid, no payments to it: both REJECT)
#   row 20: Escrow.hs:204 (redeem: two outputs at the target script: both REJECT)
#   row 21: Escrow.hs:204 (redeem: no output at the target script: both REJECT)
#   row 22: Escrow.hs:204 (redeem: only a foreign script output: both REJECT)
#   row 23: Escrow.hs:202 (redeem: target script output carries an inline datum: both REJECT)
#   row 24: Escrow.hs:202 (redeem: target script output carries no datum: both REJECT)
#   row 25: Escrow.hs:202 (redeem: target script output carries another datum hash: both REJECT)
#   row 26: Escrow.hs:203 (redeem: target script output value short by one: both REJECT)
#   row 27: Escrow.hs:204 (redeem: no outputs at all: both REJECT)
#   row 28: Escrow.hs:214-215 (refund: contributor signs, range starts at the deadline: both ACCEPT)
#   row 29: Escrow.hs:214 (refund: open lower bound at the deadline: both ACCEPT)
#   row 30: Escrow.hs:214-215 (refund: contributor among several signers, range well after: both ACCEPT)
#   row 31: Escrow.hs:213-215 (refund: no target is paid: both ACCEPT)
#   row 32: Escrow.hs:214 (refund: lower bound PosInf: both ACCEPT)
#   row 33: Escrow.hs:214 (refund: range starts one before the deadline: both REJECT)
#   row 34: Escrow.hs:214 (refund: open lower bound one before the deadline: both REJECT)
#   row 35: Escrow.hs:214 (refund: unbounded lower end: both REJECT)
#   row 36: Escrow.hs:215 (refund: wrong signer: both REJECT)
#   row 37: Escrow.hs:175-182 (unknown redeemer constructor: both REJECT)
#   row 38: Escrow.hs:175-182 (integer redeemer: both REJECT)
#   row 39: Escrow.hs:180,222 (integer datum under refund: both REJECT)
#   row 40: Escrow.hs:180,222 (one-field Constr datum under refund: both REJECT)
#   row 41: Escrow.hs:180,222 (absent datum, redeem: both REJECT)
#   row 42: Escrow.hs:215 (refund: unsigned: both REJECT)
#   row 43: Escrow.hs:217-222 (minting purpose twin: both REJECT)
#   row 44: Escrow.hs:180,222 (integer datum under redeem, all targets met: both REJECT)
#!/usr/bin/env python3
"""Battery CU-138 Escrow (FAITHFUL).

Oracle: pinned Escrow.hs @ dbafa0ffdc. Redeem needs the range to end before the
deadline and every escrow target met (key targets: summed valuePaidTo geq;
script targets: exactly one output at the script with the target datum hash
and enough value). Refund needs the range to start at or after the deadline
and the datum's contributor to sign. Datum and redeemer decode strictly.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-138-plutus-apps-use-case-escrow"
TAG = "cu138"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
SIDECAR = os.path.join(HERE, UNIT + ".params.json")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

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
NEG_INF = C.Constr(0, ())
SCRIPT_ADDR = C.Constr(0, (C.Constr(1, (C.b(bytes.fromhex("33" * 28)),)), C.nothing()))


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
            return C.bound(NEG_INF, True)
        if x[0] == "pos":
            return C.bound(C.pos_inf(), True)
        return C.bound(C.finite(x[1]), x[2])
    return C.Constr(0, (b(lo), b(hi)))


NO_DATUM = C.Constr(0, ())


def hash_datum(h):
    return C.Constr(1, (C.b(h),))


def inline_datum(d):
    return C.Constr(2, (d,))


def pay_out(pkh, lovelace, assets=(), script=False, stake=None, datum=NO_DATUM):
    cred = C.Constr(1, (C.b(pkh),)) if script else C.pubkey_credential(pkh)
    addr = C.Constr(0, (cred, C.nothing() if stake is None else C.just(C.Constr(0, (C.pubkey_credential(stake),)))))
    return C.Constr(0, (addr, value(lovelace, assets), datum, C.nothing()))


def ctx(redeemer=REDEEM, dat=None, validity=None, outputs=(), signers=(), info=None, use_datum=True):
    d = C.b(CONTRIB) if dat is None else dat
    own = C.Constr(0, (C.tx_out_ref(TXID, 0), C.Constr(0, (SCRIPT_ADDR, value(5_000_000), C.Constr(0, ()), C.nothing()))))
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
    row("redeem: every target met, range ends before the deadline", ctx(validity=EARLY, outputs=GOOD), "accept"),  # Escrow.hs:211-212
    row("redeem: every target overpaid", ctx(validity=EARLY, outputs=[A(9_000_000), Bk(7_000_000, 9), S(8_000_000)]), "accept"),  # Escrow.hs:198,203
    row("redeem: key target paid over two outputs", ctx(validity=EARLY, outputs=[A(1_000_000), Bk(), A(1_000_000), S()]), "accept"),  # Escrow.hs:198
    row("redeem: key target output carries a staking credential", ctx(validity=EARLY, outputs=[A(stake=OTHER), Bk(), S()]), "accept"),  # Escrow.hs:198
    row("redeem: no signature is required", ctx(validity=EARLY, outputs=GOOD, signers=[]), "accept"),  # Escrow.hs:210-212
    row("redeem: the contributor datum is any bytestring", ctx(dat=C.b(b"\x01\x02\x03"), validity=EARLY, outputs=GOOD), "accept"),  # Escrow.hs:180,210-212
    row("redeem: upper bound closed one before the deadline", ctx(validity=interval(("fin", 0, True), ("fin", DEADLINE - 1, True)), outputs=GOOD), "accept"),  # Escrow.hs:211
    row("redeem: upper bound open at the deadline", ctx(validity=interval(("fin", 0, True), ("fin", DEADLINE, False)), outputs=GOOD), "accept"),  # Escrow.hs:211
    row("redeem: upper bound NegInf", ctx(validity=interval(("neg",), ("neg",)), outputs=GOOD), "accept"),  # Escrow.hs:211
    row("redeem: further outputs to other addresses", ctx(validity=EARLY, outputs=GOOD + [pay_out(OTHER, 1_000_000), pay_out(FOREIGN, 2_000_000, script=True)]), "accept"),  # Escrow.hs:204
    row("redeem: upper bound closed at the deadline (lapsed)", ctx(validity=interval(("fin", 0, True), ("fin", DEADLINE, True)), outputs=GOOD), "reject"),  # Escrow.hs:211
    row("redeem: upper bound open one past the deadline (lapsed)", ctx(validity=interval(("fin", 0, True), ("fin", DEADLINE + 1, False)), outputs=GOOD), "reject"),  # Escrow.hs:211
    row("redeem: unbounded upper end (lapsed)", ctx(validity=interval(("fin", 0, True), ("pos",)), outputs=GOOD), "reject"),  # Escrow.hs:211
    row("redeem: first key target underpaid by one", ctx(validity=EARLY, outputs=[A(1_999_999), Bk(), S()]), "reject"),  # Escrow.hs:198
    row("redeem: second key target token short", ctx(validity=EARLY, outputs=[A(), Bk(tokq=4), S()]), "reject"),  # Escrow.hs:198
    row("redeem: second key target token missing", ctx(validity=EARLY, outputs=[A(), Bk(tokq=None), S()]), "reject"),  # Escrow.hs:198
    row("redeem: first key target paid at a script credential", ctx(validity=EARLY, outputs=[A(script=True), Bk(), S()]), "reject"),  # Escrow.hs:198
    row("redeem: first key target paid to another key", ctx(validity=EARLY, outputs=[pay_out(OTHER, 2_000_000), Bk(), S()]), "reject"),  # Escrow.hs:198
    row("redeem: first key target unpaid, no payments to it", ctx(validity=EARLY, outputs=[Bk(), S()]), "reject"),  # Escrow.hs:198
    row("redeem: two outputs at the target script", ctx(validity=EARLY, outputs=[A(), Bk(), S(), S()]), "reject"),  # Escrow.hs:204
    row("redeem: no output at the target script", ctx(validity=EARLY, outputs=[A(), Bk()]), "reject"),  # Escrow.hs:204
    row("redeem: only a foreign script output", ctx(validity=EARLY, outputs=[A(), Bk(), S(who=FOREIGN)]), "reject"),  # Escrow.hs:204
    row("redeem: target script output carries an inline datum", ctx(validity=EARLY, outputs=[A(), Bk(), S(datum=inline_datum(C.b(DH)))]), "reject"),  # Escrow.hs:202
    row("redeem: target script output carries no datum", ctx(validity=EARLY, outputs=[A(), Bk(), S(datum=NO_DATUM)]), "reject"),  # Escrow.hs:202
    row("redeem: target script output carries another datum hash", ctx(validity=EARLY, outputs=[A(), Bk(), S(datum=hash_datum(DH2))]), "reject"),  # Escrow.hs:202
    row("redeem: target script output value short by one", ctx(validity=EARLY, outputs=[A(), Bk(), S(3_999_999)]), "reject"),  # Escrow.hs:203
    row("redeem: no outputs at all", ctx(validity=EARLY, outputs=[]), "reject"),  # Escrow.hs:204
    row("refund: contributor signs, range starts at the deadline", ctx(REFUND, validity=LATE, signers=[CONTRIB]), "accept"),  # Escrow.hs:214-215
    row("refund: open lower bound at the deadline", ctx(REFUND, validity=interval(("fin", DEADLINE, False), ("pos",)), signers=[CONTRIB]), "accept"),  # Escrow.hs:214
    row("refund: contributor among several signers, range well after", ctx(REFUND, validity=interval(("fin", DEADLINE + 50, True), ("pos",)), signers=[OTHER, CONTRIB]), "accept"),  # Escrow.hs:214-215
    row("refund: no target is paid", ctx(REFUND, validity=LATE, signers=[CONTRIB], outputs=[]), "accept"),  # Escrow.hs:213-215
    row("refund: lower bound PosInf", ctx(REFUND, validity=interval(("pos",), ("pos",)), signers=[CONTRIB]), "accept"),  # Escrow.hs:214
    row("refund: range starts one before the deadline", ctx(REFUND, validity=interval(("fin", DEADLINE - 1, True), ("pos",)), signers=[CONTRIB]), "reject"),  # Escrow.hs:214
    row("refund: open lower bound one before the deadline", ctx(REFUND, validity=interval(("fin", DEADLINE - 1, False), ("pos",)), signers=[CONTRIB]), "reject"),  # Escrow.hs:214
    row("refund: unbounded lower end", ctx(REFUND, validity=interval(("neg",), ("pos",)), signers=[CONTRIB]), "reject"),  # Escrow.hs:214
    row("refund: wrong signer", ctx(REFUND, validity=LATE, signers=[OTHER]), "reject"),  # Escrow.hs:215
    row("unknown redeemer constructor", ctx(C.Constr(2, ()), validity=EARLY, outputs=GOOD, signers=[CONTRIB]), "reject"),  # Escrow.hs:175-182
    row("integer redeemer", ctx(C.i(0), validity=EARLY, outputs=GOOD), "reject"),  # Escrow.hs:175-182
    row("integer datum under refund", ctx(REFUND, dat=C.i(7), validity=LATE, signers=[CONTRIB]), "reject"),  # Escrow.hs:180,222
    row("one-field Constr datum under refund", ctx(REFUND, dat=C.Constr(0, (C.b(CONTRIB),)), validity=LATE, signers=[CONTRIB]), "reject"),  # Escrow.hs:180,222
    row("absent datum, redeem", ctx(validity=EARLY, outputs=GOOD, use_datum=False), "reject"),  # Escrow.hs:180,222
    row("refund: unsigned", ctx(REFUND, validity=LATE, signers=[]), "reject"),  # Escrow.hs:215
    row("minting purpose twin", ctx(validity=EARLY, outputs=GOOD, info=C.minting_script_info(POL)), "reject"),  # Escrow.hs:217-222
    row("integer datum under redeem, all targets met", ctx(dat=C.i(7), validity=EARLY, outputs=GOOD), "reject"),  # Escrow.hs:180,222
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
