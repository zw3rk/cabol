# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-139-plutus-apps-use-case-simple-escrow):
#   unit: CU-139-plutus-apps-use-case-simple-escrow
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/SimpleEscrow.hs
#   fetched blob sha: 02c22d4f0cf667220842010938b5fa2d29277bf1 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 04399cfeb4f7be6fec3c07ea847261e06601520c09c0b2680e9584102cc0b756 (== SOURCE.md cardalog pin and fetch manifest row)
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: raw tx_validity decode, sum_all payee payments over tx_output/3).
# WIRE SHAPE (verified row-by-row against the fetched original SimpleEscrow.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: EscrowParams{payee, paying, expecting, deadline} = Constr 0 [bytes, Value, Value, int] (SimpleEscrow.hs:48-58, :184)
#   redeemer: Action = Redeem Constr 0 [] | Refund Constr 1 [] (SimpleEscrow.hs:67-68, :186)
#   (a three-field and a malformed-Value datum, an absent datum, a tag-2 and an
#   integer redeemer ride the negative rows)
# WIRE-DATUM: Constr(tags=0;arity=4) | none @ SimpleEscrow.hs:48-58 | Constr:0:3 (row 31 malformed datum with three fields) @ SimpleEscrow.hs:48-58
# WIRE-REDEEMER: Constr(tags=0..2;arity=0) | int @ SimpleEscrow.hs:67-68
#   row 1: SimpleEscrow.hs:114,116 (redeem: payee paid exactly, range ends before the deadline: both ACCEPT)
#   row 2: SimpleEscrow.hs:116 (redeem: payee overpaid: both ACCEPT)
#   row 3: SimpleEscrow.hs:116 (redeem: multi-asset expecting covered: both ACCEPT)
#   row 4: SimpleEscrow.hs:116 (redeem: expected value summed over two outputs: both ACCEPT)
#   row 5: SimpleEscrow.hs:116 (redeem: payee output carries a staking credential: both ACCEPT)
#   row 6: SimpleEscrow.hs:116 (redeem: empty expecting value, nothing paid: both ACCEPT)
#   row 7: SimpleEscrow.hs:112-118 (redeem: no signature is required: both ACCEPT)
#   row 8: SimpleEscrow.hs:114 (redeem: upper bound closed one before the deadline: both ACCEPT)
#   row 9: SimpleEscrow.hs:114 (redeem: upper bound open at the deadline: both ACCEPT)
#   row 10: SimpleEscrow.hs:114 (redeem: upper bound closed at the deadline (lapsed): both REJECT)
#   row 11: SimpleEscrow.hs:114 (redeem: upper bound open one past the deadline (lapsed): both REJECT)
#   row 12: SimpleEscrow.hs:114 (redeem: unbounded upper end (lapsed): both REJECT)
#   row 13: SimpleEscrow.hs:116 (redeem: payee underpaid by one: both REJECT)
#   row 14: SimpleEscrow.hs:116 (redeem: expected token missing: both REJECT)
#   row 15: SimpleEscrow.hs:116 (redeem: expected token short: both REJECT)
#   row 16: SimpleEscrow.hs:116 (redeem: another key is paid: both REJECT)
#   row 17: SimpleEscrow.hs:116 (redeem: payee hash paid at a script credential: both REJECT)
#   row 18: SimpleEscrow.hs:116 (redeem: no outputs: both REJECT)
#   row 19: SimpleEscrow.hs:121,123 (refund: payee signs, range starts at the deadline: both ACCEPT)
#   row 20: SimpleEscrow.hs:121,123 (refund: payee among several signers, range well after: both ACCEPT)
#   row 21: SimpleEscrow.hs:123 (refund: open lower bound at the deadline: both ACCEPT)
#   row 22: SimpleEscrow.hs:123 (refund: range starts one before the deadline: both REJECT)
#   row 23: SimpleEscrow.hs:123 (refund: open lower bound one before the deadline: both REJECT)
#   row 24: SimpleEscrow.hs:123 (refund: unbounded lower end: both REJECT)
#   row 25: SimpleEscrow.hs:121 (refund: wrong signer: both REJECT)
#   row 26: SimpleEscrow.hs:121 (refund: unsigned: both REJECT)
#   row 27: SimpleEscrow.hs:67-68 (unknown redeemer constructor: both REJECT)
#   row 28: SimpleEscrow.hs:67-68 (integer redeemer: both REJECT)
#   row 29: SimpleEscrow.hs:96,106 (absent datum: both REJECT)
#   row 30: SimpleEscrow.hs:48-58,106 (datum with a malformed paying field: both REJECT)
#   row 31: SimpleEscrow.hs:48-58,106 (datum with three fields: both REJECT)
#   row 32: SimpleEscrow.hs:94-106 (minting purpose twin: both REJECT)
#!/usr/bin/env python3
"""Battery CU-139 SimpleEscrow (FAITHFUL).

Oracle: pinned SimpleEscrow.hs @ dbafa0ffdc. Redeem pays the payee the
expecting Value (summed over outputs) before the deadline; Refund needs
the payee signature and a range starting at or after the deadline.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-139-plutus-apps-use-case-simple-escrow"
TAG = "cu139"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

PAYEE = bytes.fromhex("aa" * 28)
OTHER = bytes.fromhex("bb" * 28)
TXID = bytes.fromhex("ef" * 32)
POL = bytes.fromhex("77" * 28)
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


def datum(payee=PAYEE, paying=None, expecting=None, deadline=DEADLINE):
    return C.Constr(0, (C.b(payee), value(5_000_000) if paying is None else paying,
                        value(3_000_000) if expecting is None else expecting, C.i(deadline)))


def interval(lo, hi):
    """lo/hi: ('neg',), ('fin', t, closed) or ('pos',)."""
    def b(x):
        if x[0] == "neg":
            return C.bound(NEG_INF, True)
        if x[0] == "pos":
            return C.bound(C.pos_inf(), True)
        return C.bound(C.finite(x[1]), x[2])
    return C.Constr(0, (b(lo), b(hi)))


def pay_out(pkh, lovelace, assets=(), script=False, stake=None):
    cred = C.Constr(1, (C.b(pkh),)) if script else C.pubkey_credential(pkh)
    addr = C.Constr(0, (cred, C.nothing() if stake is None else C.just(C.Constr(0, (C.pubkey_credential(stake),)))))
    return C.Constr(0, (addr, value(lovelace, assets), C.Constr(0, ()), C.nothing()))


def ctx(redeemer=REDEEM, dat=None, validity=None, outputs=(), signers=(), info=None, use_datum=True):
    d = datum() if dat is None else dat
    own = C.Constr(0, (C.tx_out_ref(TXID, 0), C.Constr(0, (SCRIPT_ADDR, value(5_000_000), C.Constr(0, ()), C.nothing()))))
    ti = C.tx_info(inputs=[own], outputs=list(outputs), signatories=list(signers),
                   validity=validity, tx_id=TXID)
    si = info or C.spending_script_info(TXID, 0, d if use_datum else None)
    return (C.script_context(ti, redeemer, si), d if use_datum else None, redeemer)


EARLY = interval(("fin", 100, True), ("fin", 900, True))
PAID = [pay_out(PAYEE, 3_000_000)]


def row(name, triple, verdict):
    data, datum, redeemer = triple
    return (name, data, datum, redeemer, verdict, verdict)


cases = [
    row("redeem: payee paid exactly, range ends before the deadline", ctx(validity=EARLY, outputs=PAID), "accept"),  # SimpleEscrow.hs:114,116
    row("redeem: payee overpaid", ctx(validity=EARLY, outputs=[pay_out(PAYEE, 9_000_000)]), "accept"),  # SimpleEscrow.hs:116
    row("redeem: multi-asset expecting covered", ctx(dat=datum(expecting=value(2_000_000, [(POL, b'tok', 4)])), validity=EARLY, outputs=[pay_out(PAYEE, 2_500_000, [(POL, b'tok', 5)])]), "accept"),  # SimpleEscrow.hs:116
    row("redeem: expected value summed over two outputs", ctx(validity=EARLY, outputs=[pay_out(PAYEE, 1_000_000), pay_out(OTHER, 7_000_000), pay_out(PAYEE, 2_000_000)]), "accept"),  # SimpleEscrow.hs:116
    row("redeem: payee output carries a staking credential", ctx(validity=EARLY, outputs=[pay_out(PAYEE, 3_000_000, stake=OTHER)]), "accept"),  # SimpleEscrow.hs:116
    row("redeem: empty expecting value, nothing paid", ctx(dat=datum(expecting=C.Map(())), validity=EARLY, outputs=[]), "accept"),  # SimpleEscrow.hs:116
    row("redeem: no signature is required", ctx(validity=EARLY, outputs=PAID, signers=[]), "accept"),  # SimpleEscrow.hs:112-118
    row("redeem: upper bound closed one before the deadline", ctx(validity=interval(('fin', 0, True), ('fin', DEADLINE - 1, True)), outputs=PAID), "accept"),  # SimpleEscrow.hs:114
    row("redeem: upper bound open at the deadline", ctx(validity=interval(('fin', 0, True), ('fin', DEADLINE, False)), outputs=PAID), "accept"),  # SimpleEscrow.hs:114
    row("redeem: upper bound closed at the deadline (lapsed)", ctx(validity=interval(('fin', 0, True), ('fin', DEADLINE, True)), outputs=PAID), "reject"),  # SimpleEscrow.hs:114
    row("redeem: upper bound open one past the deadline (lapsed)", ctx(validity=interval(('fin', 0, True), ('fin', DEADLINE + 1, False)), outputs=PAID), "reject"),  # SimpleEscrow.hs:114
    row("redeem: unbounded upper end (lapsed)", ctx(validity=interval(('fin', 0, True), ('pos',)), outputs=PAID), "reject"),  # SimpleEscrow.hs:114
    row("redeem: payee underpaid by one", ctx(validity=EARLY, outputs=[pay_out(PAYEE, 2_999_999)]), "reject"),  # SimpleEscrow.hs:116
    row("redeem: expected token missing", ctx(dat=datum(expecting=value(2_000_000, [(POL, b'tok', 4)])), validity=EARLY, outputs=[pay_out(PAYEE, 5_000_000)]), "reject"),  # SimpleEscrow.hs:116
    row("redeem: expected token short", ctx(dat=datum(expecting=value(2_000_000, [(POL, b'tok', 4)])), validity=EARLY, outputs=[pay_out(PAYEE, 5_000_000, [(POL, b'tok', 3)])]), "reject"),  # SimpleEscrow.hs:116
    row("redeem: another key is paid", ctx(validity=EARLY, outputs=[pay_out(OTHER, 9_000_000)]), "reject"),  # SimpleEscrow.hs:116
    row("redeem: payee hash paid at a script credential", ctx(validity=EARLY, outputs=[pay_out(PAYEE, 9_000_000, script=True)]), "reject"),  # SimpleEscrow.hs:116
    row("redeem: no outputs", ctx(validity=EARLY, outputs=[]), "reject"),  # SimpleEscrow.hs:116
    row("refund: payee signs, range starts at the deadline", ctx(REFUND, validity=interval(('fin', DEADLINE, True), ('pos',)), signers=[PAYEE]), "accept"),  # SimpleEscrow.hs:121,123
    row("refund: payee among several signers, range well after", ctx(REFUND, validity=interval(('fin', DEADLINE + 50, True), ('pos',)), signers=[OTHER, PAYEE]), "accept"),  # SimpleEscrow.hs:121,123
    row("refund: open lower bound at the deadline", ctx(REFUND, validity=interval(('fin', DEADLINE, False), ('pos',)), signers=[PAYEE]), "accept"),  # SimpleEscrow.hs:123
    row("refund: range starts one before the deadline", ctx(REFUND, validity=interval(('fin', DEADLINE - 1, True), ('pos',)), signers=[PAYEE]), "reject"),  # SimpleEscrow.hs:123
    row("refund: open lower bound one before the deadline", ctx(REFUND, validity=interval(('fin', DEADLINE - 1, False), ('pos',)), signers=[PAYEE]), "reject"),  # SimpleEscrow.hs:123
    row("refund: unbounded lower end", ctx(REFUND, validity=interval(('neg',), ('pos',)), signers=[PAYEE]), "reject"),  # SimpleEscrow.hs:123
    row("refund: wrong signer", ctx(REFUND, validity=interval(('fin', DEADLINE, True), ('pos',)), signers=[OTHER]), "reject"),  # SimpleEscrow.hs:121
    row("refund: unsigned", ctx(REFUND, validity=interval(('fin', DEADLINE, True), ('pos',)), signers=[]), "reject"),  # SimpleEscrow.hs:121
    row("unknown redeemer constructor", ctx(C.Constr(2, ()), validity=EARLY, outputs=PAID, signers=[PAYEE]), "reject"),  # SimpleEscrow.hs:67-68
    row("integer redeemer", ctx(C.i(0), validity=EARLY, outputs=PAID), "reject"),  # SimpleEscrow.hs:67-68
    row("absent datum", ctx(validity=EARLY, outputs=PAID, use_datum=False), "reject"),  # SimpleEscrow.hs:96,106
    row("datum with a malformed paying field", ctx(dat=C.Constr(0, (C.b(PAYEE), C.i(7), value(3_000_000), C.i(DEADLINE))), validity=EARLY, outputs=PAID), "reject"),  # SimpleEscrow.hs:48-58,106
    row("datum with three fields", ctx(dat=C.Constr(0, (C.b(PAYEE), value(5_000_000), value(3_000_000))), validity=EARLY, outputs=PAID), "reject"),  # SimpleEscrow.hs:48-58,106
    row("minting purpose twin", ctx(validity=EARLY, outputs=PAID, info=C.minting_script_info(POL)), "reject"),  # SimpleEscrow.hs:94-106
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
