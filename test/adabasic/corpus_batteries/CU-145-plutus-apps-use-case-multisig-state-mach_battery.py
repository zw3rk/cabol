# PROVENANCE (Wave 3f open-world re-expression; mechanically checked):
#   unit: CU-145-plutus-apps-use-case-multisig-state-mach
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/MultiSigStateMachine.hs
#   fetched blob sha: d4a3f1312349e7daa48a1cfc09f9894a993f7d47 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 880bd40f879da21d39881f5ff9152ff61f2f462a7ed75d74673b54a9e6c76b85 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# MultiSigStateMachine.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: MultiSigStateMachine.hs:95-105 KIND MSState Holding Constr 0 [] | CollectingSignatures Constr 1 [Payment, [pkh]] | Finished Constr 2 [] (unstableMakeIsData, :279)
#   redeemer: MultiSigStateMachine.hs:114-128 KIND Input ProposePayment Constr 0 [Payment] | AddSignature Constr 1 [pkh] | Cancel Constr 2 [] | Pay Constr 3 [] (unstableMakeIsData, :282); Payment Constr 0 [Value, Address, POSIXTime] (:71-78, :277)
# WIRE-DATUM: Constr(tags=0|2;arity=0)|Constr(tags=1;arity=2)|none @ MultiSigStateMachine.hs:95-105
# WIRE-REDEEMER: Constr(tags=0|1;arity=1)|Constr(tags=2|3;arity=0) @ MultiSigStateMachine.hs:114-128
#   row 1: MultiSigStateMachine.hs:197-204
#   row 2: MultiSigStateMachine.hs:197-204
#   row 3: MultiSigStateMachine.hs:164-165
#   row 4: MultiSigStateMachine.hs:164-165
#   row 5: MultiSigStateMachine.hs:197-204
#   row 6: MultiSigStateMachine.hs:197-204
#   row 7: MultiSigStateMachine.hs:197-204
#   row 8: MultiSigStateMachine.hs:197-204
#   row 9: MultiSigStateMachine.hs:197-204
#   row 10: MultiSigStateMachine.hs:201
#   row 11: MultiSigStateMachine.hs:205-213
#   row 12: MultiSigStateMachine.hs:210
#   row 13: MultiSigStateMachine.hs:210
#   row 14: MultiSigStateMachine.hs:206
#   row 15: MultiSigStateMachine.hs:206
#   row 16: MultiSigStateMachine.hs:207
#   row 17: MultiSigStateMachine.hs:205-213
#   row 18: MultiSigStateMachine.hs:238
#   row 19: MultiSigStateMachine.hs:214-221
#   row 20: MultiSigStateMachine.hs:215
#   row 21: MultiSigStateMachine.hs:215
#   row 22: MultiSigStateMachine.hs:215
#   row 23: MultiSigStateMachine.hs:214-221
#   row 24: MultiSigStateMachine.hs:238
#   row 25: MultiSigStateMachine.hs:222-237
#   row 26: MultiSigStateMachine.hs:230-237
#   row 27: MultiSigStateMachine.hs:176-179
#   row 28: MultiSigStateMachine.hs:178
#   row 29: MultiSigStateMachine.hs:176-179
#   row 30: MultiSigStateMachine.hs:228
#   row 31: MultiSigStateMachine.hs:228
#   row 32: MultiSigStateMachine.hs:228
#   row 33: MultiSigStateMachine.hs:225-227
#   row 34: MultiSigStateMachine.hs:225-227
#   row 35: MultiSigStateMachine.hs:225-227
#   row 36: MultiSigStateMachine.hs:225-227
#   row 37: MultiSigStateMachine.hs:229-237
#   row 38: MultiSigStateMachine.hs:229-237
#   row 39: MultiSigStateMachine.hs:229-237
#   row 40: MultiSigStateMachine.hs:232-234
#   row 41: MultiSigStateMachine.hs:232-234
#   row 42: MultiSigStateMachine.hs:126-127
#   row 43: MultiSigStateMachine.hs:102-103
#   row 44: MultiSigStateMachine.hs:248-253
#   row 45: MultiSigStateMachine.hs:248-253
#   row 46: MultiSigStateMachine.hs:248-253
#!/usr/bin/env python3
"""Battery CU-145 MultiSig state machine (Wave 3f open-world re-expression, FAITHFUL).

Oracle: pinned original MultiSigStateMachine.hs @ dbafa0ff, whose
mkValidator is the generic SM.mkValidator over `transition`
(MultiSigStateMachine.hs:195-253). The generic validator
(Plutus.Contract.StateMachine.OnChain.mkValidator, same plutus-apps
commit) runs `transition` on the own input's value and datum and then
requires, for a non-final successor state, an own-address payment of at
least the new value plus an output carrying exactly the new state as an
inline datum, and for a final state a zero new value; the transition's
own constraints (mustBeSignedBy, mustValidateInTimeRange,
mustPayToAddress) are checked by checkScriptContext. Interval
containment reads the raw validity range. Deployment (sidecar): the
signatories are a1*28, b2*28, c3*28 and two signatures are required.

denominators count honored rows only: acc=12/12 rej=34/34 disclosed=0 rows=46.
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
UNIT = "CU-145-plutus-apps-use-case-multisig-state-mach"
TAG = "cu145"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

PKA = bytes.fromhex("a1" * 28)
PKB = bytes.fromhex("b2" * 28)
PKC = bytes.fromhex("c3" * 28)
PKD = bytes.fromhex("d4" * 28)
RECIP = bytes.fromhex("e5" * 28)
STAKE = bytes.fromhex("f6" * 28)
SCRIPT = bytes.fromhex("33" * 28)
FOREIGN = bytes.fromhex("44" * 28)
TXID = bytes.fromhex("ef" * 32)
POL = bytes.fromhex("77" * 28)
TOK = b"tok"
DEADLINE = 1000
NUM_REQ = 2
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu145.params.json")
with open(_sidecar, "w") as _f:
    json.dump({"Signatories": [PKA.hex(), PKB.hex(), PKC.hex()],
               "NumReq": NUM_REQ}, _f)

SCRIPT_ADDR = C.Constr(0, (C.Constr(1, (C.b(SCRIPT),)), C.nothing()))
RECIP_ADDR = C.Constr(0, (C.pubkey_credential(RECIP), C.nothing()))
RECIP_STAKED = C.Constr(0, (C.pubkey_credential(RECIP), C.just(
    C.Constr(0, (C.pubkey_credential(STAKE),)))))
NO_DATUM = C.Constr(0, ())
HOLDING = C.Constr(0, ())
FINISHED = C.Constr(2, ())

PROPOSE = 0
ADDSIG = 1
CANCEL = C.Constr(2, ())
PAY = C.Constr(3, ())


def value(lovelace, assets=()):
    inner = {}
    for pol, tok, qty in assets:
        inner.setdefault(pol, []).append((tok, qty))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))] if lovelace is not None else []
    for pol, toks in inner.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def payment(lovelace=4_000_000, assets=(), addr=RECIP_ADDR, deadline=DEADLINE):
    return C.Constr(0, (value(lovelace, assets), addr, C.i(deadline)))


def collecting(pmt, pks=()):
    return C.Constr(1, (pmt, C.List(tuple(C.b(p) for p in pks))))


def propose(pmt):
    return C.Constr(PROPOSE, (pmt,))


def addsig(pk):
    return C.Constr(ADDSIG, (C.b(pk),))


def interval(lo, hi):
    """lo/hi: ('neg',), ('fin', t, closed) or ('pos',)."""
    def b(x):
        if x[0] == "neg":
            return C.bound(C.Constr(C.NEG_INF_TAG, ()), True)
        if x[0] == "pos":
            return C.bound(C.pos_inf(), True)
        return C.bound(C.finite(x[1]), x[2])
    return C.Constr(0, (b(lo), b(hi)))


def inline_datum(d):
    return C.Constr(2, (d,))


def hash_datum(h):
    return C.Constr(1, (C.b(h),))


def out(addr, val, datum=NO_DATUM):
    return C.Constr(0, (addr, val, datum, C.nothing()))


CV = value(10_000_000, [(POL, TOK, 50)])
FREE = interval(("fin", 0, True), ("pos",))


def locked(val=None, datum=HOLDING, addr=SCRIPT_ADDR):
    """The continuing machine output carrying the state datum."""
    return out(addr, CV if val is None else val, inline_datum(datum))


def ctx(state, redeemer, outputs=(), signers=(), validity=FREE, cv=CV, use_datum=True,
        info=None, own_listed=True):
    own = C.Constr(0, (C.tx_out_ref(TXID, 0), out(SCRIPT_ADDR, cv, inline_datum(state))))
    ins = [own] if own_listed else [C.Constr(0, (C.tx_out_ref(TXID, 9), out(SCRIPT_ADDR, cv)))]
    ti = C.tx_info(inputs=ins, outputs=list(outputs), signatories=list(signers),
                   validity=validity, tx_id=TXID)
    si = info or C.spending_script_info(TXID, 0, state if use_datum else None)
    return (C.script_context(ti, redeemer, si), state if use_datum else None, redeemer)


PMT = payment()
PMT_ALL = payment(10_000_000, [(POL, TOK, 50)])
PMT_ADA = payment(10_000_000)
COLL0 = collecting(PMT)
COLL_A = collecting(PMT, [PKA])
COLL_AB = collecting(PMT, [PKA, PKB])
PAY_OK = [out(RECIP_ADDR, value(4_000_000)), locked(value(6_000_000, [(POL, TOK, 50)]))]
BEFORE = interval(("fin", 0, True), ("fin", DEADLINE - 2, True))
AFTER = interval(("fin", DEADLINE, True), ("pos",))

cases = [
    ("propose: amount within the locked value, collecting datum with no signatures", *ctx(HOLDING, propose(PMT), [locked(datum=COLL0)]), "accept", "accept"),  # MultiSigStateMachine.hs:197-204
    ("propose: the state datum rides on a foreign-address output, the value stays at the script", *ctx(HOLDING, propose(PMT), [out(SCRIPT_ADDR, CV), out(RECIP_ADDR, value(1_000_000), inline_datum(COLL0))]), "accept", "accept"),  # MultiSigStateMachine.hs:197-204 the continuing datum is matched over all outputs
    ("propose: amount exceeds the locked lovelace", *ctx(HOLDING, propose(payment(10_000_001)), [locked(datum=collecting(payment(10_000_001)))]), "reject", "reject"),  # MultiSigStateMachine.hs:164-165
    ("propose: amount holds a token the machine does not lock", *ctx(HOLDING, propose(payment(1_000_000, [(POL, b"other", 1)])), [locked(datum=collecting(payment(1_000_000, [(POL, b"other", 1)])))]), "reject", "reject"),  # MultiSigStateMachine.hs:164-165
    ("propose: amount exactly the locked value", *ctx(HOLDING, propose(PMT_ALL), [locked(datum=collecting(PMT_ALL))]), "accept", "accept"),  # MultiSigStateMachine.hs:197-204
    ("propose: no continuing output carries the datum", *ctx(HOLDING, propose(PMT), [out(SCRIPT_ADDR, CV)]), "reject", "reject"),  # MultiSigStateMachine.hs:197-204
    ("propose: continuing datum is a datum hash, not inline", *ctx(HOLDING, propose(PMT), [out(SCRIPT_ADDR, CV, hash_datum(bytes(32)))]), "reject", "reject"),  # MultiSigStateMachine.hs:197-204
    ("propose: continuing datum carries another payment", *ctx(HOLDING, propose(PMT), [locked(datum=collecting(payment(3_000_000)))]), "reject", "reject"),  # MultiSigStateMachine.hs:197-204
    ("propose: continuing value short by one lovelace", *ctx(HOLDING, propose(PMT), [locked(val=value(9_999_999, [(POL, TOK, 50)]), datum=COLL0)]), "reject", "reject"),  # MultiSigStateMachine.hs:197-204
    ("propose: continuing datum already lists a signature", *ctx(HOLDING, propose(PMT), [locked(datum=COLL_A)]), "reject", "reject"),  # MultiSigStateMachine.hs:201
    ("add signature: signatory A signs and is prepended", *ctx(COLL0, addsig(PKA), [locked(datum=COLL_A)], signers=[PKA]), "accept", "accept"),  # MultiSigStateMachine.hs:205-213
    ("add signature: B joins A, the new key goes in front", *ctx(COLL_A, addsig(PKB), [locked(datum=collecting(PMT, [PKB, PKA]))], signers=[PKB]), "accept", "accept"),  # MultiSigStateMachine.hs:210
    ("add signature: new key appended at the back instead of the front", *ctx(COLL_A, addsig(PKB), [locked(datum=COLL_AB)], signers=[PKB]), "reject", "reject"),  # MultiSigStateMachine.hs:210
    ("add signature: key is not a signatory", *ctx(COLL0, addsig(PKD), [locked(datum=collecting(PMT, [PKD]))], signers=[PKD]), "reject", "reject"),  # MultiSigStateMachine.hs:206
    ("add signature: key already collected", *ctx(COLL_A, addsig(PKA), [locked(datum=collecting(PMT, [PKA, PKA]))], signers=[PKA]), "reject", "reject"),  # MultiSigStateMachine.hs:206
    ("add signature: the key does not sign the transaction", *ctx(COLL0, addsig(PKA), [locked(datum=COLL_A)], signers=[PKB]), "reject", "reject"),  # MultiSigStateMachine.hs:207
    ("add signature: no continuing datum", *ctx(COLL0, addsig(PKA), [out(SCRIPT_ADDR, CV)], signers=[PKA]), "reject", "reject"),  # MultiSigStateMachine.hs:205-213
    ("add signature under Holding has no transition", *ctx(HOLDING, addsig(PKA), [locked(datum=COLL_A)], signers=[PKA]), "reject", "reject"),  # MultiSigStateMachine.hs:238
    ("cancel: range starts at the deadline, holding datum restored", *ctx(COLL_AB, CANCEL, [locked()], validity=AFTER), "accept", "accept"),  # MultiSigStateMachine.hs:214-221
    ("cancel: open lower bound at the deadline (the interval's own bound is closed)", *ctx(COLL_AB, CANCEL, [locked()], validity=interval(("fin", DEADLINE, False), ("pos",))), "accept", "accept"),  # MultiSigStateMachine.hs:215
    ("cancel: range starts one before the deadline", *ctx(COLL_AB, CANCEL, [locked()], validity=interval(("fin", DEADLINE - 1, True), ("pos",))), "reject", "reject"),  # MultiSigStateMachine.hs:215
    ("cancel: unbounded lower end", *ctx(COLL_AB, CANCEL, [locked()], validity=interval(("neg",), ("pos",))), "reject", "reject"),  # MultiSigStateMachine.hs:215
    ("cancel: no holding datum is restored", *ctx(COLL_AB, CANCEL, [out(SCRIPT_ADDR, CV)], validity=AFTER), "reject", "reject"),  # MultiSigStateMachine.hs:214-221
    ("cancel under Holding has no transition", *ctx(HOLDING, CANCEL, [locked()], validity=AFTER), "reject", "reject"),  # MultiSigStateMachine.hs:238
    ("pay: two signatures, range ends before the deadline, recipient paid, rest locked", *ctx(COLL_AB, PAY, PAY_OK, validity=BEFORE), "accept", "accept"),  # MultiSigStateMachine.hs:222-237
    ("pay: whole lovelace and token value paid out, machine finishes", *ctx(collecting(PMT_ALL, [PKA, PKB]), PAY, [out(RECIP_ADDR, CV)], validity=BEFORE), "accept", "accept"),  # MultiSigStateMachine.hs:230-237
    ("pay: only one of two required signatures", *ctx(COLL_A, PAY, PAY_OK, validity=BEFORE), "reject", "reject"),  # MultiSigStateMachine.hs:176-179
    ("pay: a collected non-signatory does not count", *ctx(collecting(PMT, [PKA, PKD]), PAY, PAY_OK, validity=BEFORE), "reject", "reject"),  # MultiSigStateMachine.hs:178
    ("pay: three signatures exceed the threshold", *ctx(collecting(PMT, [PKA, PKB, PKC]), PAY, PAY_OK, validity=BEFORE), "accept", "accept"),  # MultiSigStateMachine.hs:176-179
    ("pay: recipient paid one lovelace short", *ctx(COLL_AB, PAY, [out(RECIP_ADDR, value(3_999_999)), locked(value(6_000_000, [(POL, TOK, 50)]))], validity=BEFORE), "reject", "reject"),  # MultiSigStateMachine.hs:228
    ("pay: recipient paid over two outputs", *ctx(COLL_AB, PAY, [out(RECIP_ADDR, value(1_000_000)), out(RECIP_ADDR, value(3_000_000)), locked(value(6_000_000, [(POL, TOK, 50)]))], validity=BEFORE), "accept", "accept"),  # MultiSigStateMachine.hs:228 valuePaidTo sums over the address
    ("pay: recipient output carries another staking part", *ctx(COLL_AB, PAY, [out(RECIP_STAKED, value(4_000_000)), locked(value(6_000_000, [(POL, TOK, 50)]))], validity=BEFORE), "reject", "reject"),  # MultiSigStateMachine.hs:228 addresses compare whole
    ("pay: range upper bound open at deadline - 1", *ctx(COLL_AB, PAY, PAY_OK, validity=interval(("fin", 0, True), ("fin", DEADLINE - 1, False))), "accept", "accept"),  # MultiSigStateMachine.hs:225-227
    ("pay: range upper bound closed at deadline - 1", *ctx(COLL_AB, PAY, PAY_OK, validity=interval(("fin", 0, True), ("fin", DEADLINE - 1, True))), "reject", "reject"),  # MultiSigStateMachine.hs:225-227
    ("pay: range upper bound closed at the deadline", *ctx(COLL_AB, PAY, PAY_OK, validity=interval(("fin", 0, True), ("fin", DEADLINE, True))), "reject", "reject"),  # MultiSigStateMachine.hs:225-227
    ("pay: unbounded upper end", *ctx(COLL_AB, PAY, PAY_OK, validity=FREE), "reject", "reject"),  # MultiSigStateMachine.hs:225-227
    ("pay: remaining value is not locked again", *ctx(COLL_AB, PAY, [out(RECIP_ADDR, value(4_000_000))], validity=BEFORE), "reject", "reject"),  # MultiSigStateMachine.hs:229-237
    ("pay: the locked rest is one lovelace short", *ctx(COLL_AB, PAY, [out(RECIP_ADDR, value(4_000_000)), locked(value(5_999_999, [(POL, TOK, 50)]))], validity=BEFORE), "reject", "reject"),  # MultiSigStateMachine.hs:229-237
    ("pay: the locked rest drops the token", *ctx(COLL_AB, PAY, [out(RECIP_ADDR, value(4_000_000)), locked(value(6_000_000))], validity=BEFORE), "reject", "reject"),  # MultiSigStateMachine.hs:229-237
    ("pay: all lovelace paid out while a token stays locked", *ctx(collecting(PMT_ADA, [PKA, PKB]), PAY, [out(RECIP_ADDR, value(10_000_000))], validity=BEFORE), "reject", "reject"),  # MultiSigStateMachine.hs:232-234 a final state needs a zero value
    ("pay: the locked rest carries the finished datum", *ctx(COLL_AB, PAY, [out(RECIP_ADDR, value(4_000_000)), locked(value(6_000_000, [(POL, TOK, 50)]), datum=FINISHED)], validity=BEFORE), "reject", "reject"),  # MultiSigStateMachine.hs:232-234
    ("pay under Holding has no transition", *ctx(HOLDING, PAY, PAY_OK, validity=BEFORE), "reject", "reject"),  # MultiSigStateMachine.hs:126-127 the Pay input has no Holding arm
    ("finished state has no transition", *ctx(FINISHED, PAY, PAY_OK, validity=BEFORE), "reject", "reject"),  # MultiSigStateMachine.hs:102-103 Finished is the final state
    ("absent datum", *ctx(HOLDING, propose(PMT), [locked(datum=COLL0)], use_datum=False), "reject", "reject"),  # MultiSigStateMachine.hs:248-253
    ("minting purpose twin", *ctx(HOLDING, propose(PMT), [locked(datum=COLL0)], info=C.minting_script_info(POL)), "reject", "reject"),  # MultiSigStateMachine.hs:248-253
    ("own input missing from the inputs", *ctx(HOLDING, propose(PMT), [locked(datum=COLL0)], own_listed=False), "reject", "reject"),  # MultiSigStateMachine.hs:248-253
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
