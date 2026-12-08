# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-154-plutus-apps-use-case-vesting):
#   unit: CU-154-plutus-apps-use-case-vesting
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Vesting.hs
#   fetched blob sha: 80c47c6fa214bd44af86dfaa5923acb013d78725 (origin: github; bytes fetched at the pinned commit)
#   source sha256: fd3fe01e7125ee757dbf1cf48f8fe6d029a5f88d731ca13015b3f152f7709577 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (Wave 3d-3 sweep): the source validator is parameterised over
# VestingParams (Vesting.hs:93-97, mkTypedValidatorParam :153). `:- param(vesting, data)`
# is bound from this sidecar (SUB-PARAM-1): tranche one (date 1000, 3000000
# lovelace + 10 tok), tranche two (date 2000, 5000000 lovelace), owner aa*28.
# (CU-154-plutus-apps-use-case-vesting.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: data param, raw tx_validity decode, sum_all lock sums).
# WIRE SHAPE (verified row-by-row against the fetched original Vesting.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: DatumType Vesting = () = Constr 0 [] (Vesting.hs:80-81)
#   redeemer: RedeemerType Vesting = () = Constr 0 [] (Vesting.hs:80-81)
# WIRE-DATUM: Constr(tags=0;arity=0) @ Vesting.hs:80-81 | int (row 27 malformed datum) @ Vesting.hs:80-81 | Constr:0:1 (row 29 malformed datum with a field) @ Vesting.hs:80-81
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ Vesting.hs:80-81 | int (row 28 malformed redeemer) @ Vesting.hs:80-81
#   row 1: Vesting.hs:134-145 (before both tranches, everything stays locked: both ACCEPT)
#   row 2: Vesting.hs:140 (before both tranches, more than everything locked: both ACCEPT)
#   row 3: Vesting.hs:110-116 (between the tranches, tranche two stays locked: both ACCEPT)
#   row 4: Vesting.hs:110-116 (after both tranches, nothing must stay locked: both ACCEPT)
#   row 5: Vesting.hs:116 (lower bound closed at tranche one date: both ACCEPT)
#   row 6: Vesting.hs:116 (lower bound open one past tranche one date: both ACCEPT)
#   row 7: Vesting.hs:116 (lower bound open at tranche one date, full amount locked: both ACCEPT)
#   row 8: Vesting.hs:116 (lower bound open at tranche one date, tranche one released: both REJECT)
#   row 9: Vesting.hs:116 (lower bound one before tranche one date: both REJECT)
#   row 10: Vesting.hs:116 (lower bound closed at tranche two date: both ACCEPT)
#   row 11: Vesting.hs:116 (lower bound open at tranche two date, tranche two still locked: both REJECT)
#   row 12: Vesting.hs:116 (unbounded lower end releases nothing: both REJECT)
#   row 13: Vesting.hs:116 (unbounded lower end with everything locked: both ACCEPT)
#   row 14: Vesting.hs:116 (range starting at infinity releases everything: both ACCEPT)
#   row 15: Vesting.hs:116 (finite upper bound does not matter: both ACCEPT)
#   row 16: Vesting.hs:140 (locked amount short by one lovelace: both REJECT)
#   row 17: Vesting.hs:140 (locked token short by one: both REJECT)
#   row 18: Vesting.hs:140 (locked token missing: both REJECT)
#   row 19: Vesting.hs:140 (tranche two short after tranche one released: both REJECT)
#   row 20: Vesting.hs:134,140 (locked amount split over two own outputs: both ACCEPT)
#   row 21: Vesting.hs:134 (own output carries a staking credential: both ACCEPT)
#   row 22: Vesting.hs:134 (funds locked at another script: both REJECT)
#   row 23: Vesting.hs:134 (funds sent to a key address: both REJECT)
#   row 24: Vesting.hs:145 (owner does not sign: both REJECT)
#   row 25: Vesting.hs:145 (another key signs: both REJECT)
#   row 26: Vesting.hs:145 (owner among several signers: both ACCEPT)
#   row 27: Vesting.hs:80-81,157 (integer datum: both REJECT)
#   row 28: Vesting.hs:80-81,157 (integer redeemer: both REJECT)
#   row 29: Vesting.hs:80-81,157 (datum with a field: both REJECT)
#   row 30: Vesting.hs:152-157 (minting purpose twin: both REJECT)
#!/usr/bin/env python3
"""Battery CU-154 Vesting (FAITHFUL).

Oracle: pinned Vesting.hs @ dbafa0ffdc. valueLockedBy the own script hash must
cover the not-yet-released tranche amounts and the owner must sign.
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
UNIT = "CU-154-plutus-apps-use-case-vesting"
TAG = "cu154"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

OWNER = bytes.fromhex("aa" * 28)
OTHER = bytes.fromhex("bb" * 28)
POL = bytes.fromhex("77" * 28)
SCRIPT_H = bytes.fromhex("33" * 28)
OTHER_H = bytes.fromhex("44" * 28)
TXID = bytes.fromhex("ef" * 32)
D1, D2 = 1000, 2000
UNITV = C.Constr(0, ())
NEG_INF = C.Constr(0, ())


def value(lovelace, assets=()):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    inner = {}
    for pol, tok, qty in assets:
        inner.setdefault(pol, []).append((tok, qty))
    for pol, toks in inner.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def interval(lo, hi=("pos",)):
    def b(x):
        if x[0] == "neg":
            return C.bound(NEG_INF, True)
        if x[0] == "pos":
            return C.bound(C.pos_inf(), True)
        return C.bound(C.finite(x[1]), x[2])
    return C.Constr(0, (b(lo), b(hi)))


def lock(lovelace, assets=(), h=SCRIPT_H, script=True, stake=None):
    cred = C.Constr(1, (C.b(h),)) if script else C.pubkey_credential(h)
    st = C.nothing() if stake is None else C.just(C.Constr(0, (C.pubkey_credential(stake),)))
    return C.Constr(0, (C.Constr(0, (cred, st)), value(lovelace, assets), C.Constr(0, ()), C.nothing()))


FULL = [(POL, b"tok", 10)]


def ctx(lo, outputs, signers=(OWNER,), datum=UNITV, redeemer=UNITV, hi=("pos",), info=None):
    own = C.Constr(0, (C.tx_out_ref(TXID, 0), lock(8_000_000, FULL)))
    ti = C.tx_info(inputs=[own], outputs=list(outputs), signatories=list(signers),
                   validity=interval(lo, hi), tx_id=TXID)
    si = info or C.spending_script_info(TXID, 0, datum)
    return (C.script_context(ti, redeemer, si), datum, redeemer)


def fin(t, closed=True):
    return ("fin", t, closed)


def row(name, triple, verdict):
    data, datum, redeemer = triple
    return (name, data, datum, redeemer, verdict, verdict)


cases = [
    row("before both tranches, everything stays locked", ctx(fin(500), [lock(8_000_000, FULL)]), "accept"),  # Vesting.hs:134-145
    row("before both tranches, more than everything locked", ctx(fin(500), [lock(9_000_000, [(POL, b'tok', 12)])]), "accept"),  # Vesting.hs:140
    row("between the tranches, tranche two stays locked", ctx(fin(1500), [lock(5_000_000)]), "accept"),  # Vesting.hs:110-116
    row("after both tranches, nothing must stay locked", ctx(fin(2500), []), "accept"),  # Vesting.hs:110-116
    row("lower bound closed at tranche one date", ctx(fin(1000), [lock(5_000_000)]), "accept"),  # Vesting.hs:116
    row("lower bound open one past tranche one date", ctx(fin(1001, False), [lock(5_000_000)]), "accept"),  # Vesting.hs:116
    row("lower bound open at tranche one date, full amount locked", ctx(fin(1000, False), [lock(8_000_000, FULL)]), "accept"),  # Vesting.hs:116
    row("lower bound open at tranche one date, tranche one released", ctx(fin(1000, False), [lock(5_000_000)]), "reject"),  # Vesting.hs:116
    row("lower bound one before tranche one date", ctx(fin(999), [lock(5_000_000)]), "reject"),  # Vesting.hs:116
    row("lower bound closed at tranche two date", ctx(fin(2000), []), "accept"),  # Vesting.hs:116
    row("lower bound open at tranche two date, tranche two still locked", ctx(fin(2000, False), []), "reject"),  # Vesting.hs:116
    row("unbounded lower end releases nothing", ctx(('neg',), [lock(5_000_000)]), "reject"),  # Vesting.hs:116
    row("unbounded lower end with everything locked", ctx(('neg',), [lock(8_000_000, FULL)]), "accept"),  # Vesting.hs:116
    row("range starting at infinity releases everything", ctx(('pos',), []), "accept"),  # Vesting.hs:116
    row("finite upper bound does not matter", ctx(fin(1500), [lock(5_000_000)], hi=fin(1800, False)), "accept"),  # Vesting.hs:116
    row("locked amount short by one lovelace", ctx(fin(500), [lock(7_999_999, FULL)]), "reject"),  # Vesting.hs:140
    row("locked token short by one", ctx(fin(500), [lock(8_000_000, [(POL, b'tok', 9)])]), "reject"),  # Vesting.hs:140
    row("locked token missing", ctx(fin(500), [lock(8_000_000)]), "reject"),  # Vesting.hs:140
    row("tranche two short after tranche one released", ctx(fin(1500), [lock(4_999_999)]), "reject"),  # Vesting.hs:140
    row("locked amount split over two own outputs", ctx(fin(500), [lock(3_000_000, FULL), lock(5_000_000)]), "accept"),  # Vesting.hs:134,140
    row("own output carries a staking credential", ctx(fin(500), [lock(8_000_000, FULL, stake=OTHER)]), "accept"),  # Vesting.hs:134
    row("funds locked at another script", ctx(fin(500), [lock(8_000_000, FULL, h=OTHER_H)]), "reject"),  # Vesting.hs:134
    row("funds sent to a key address", ctx(fin(500), [lock(8_000_000, FULL, h=SCRIPT_H, script=False)]), "reject"),  # Vesting.hs:134
    row("owner does not sign", ctx(fin(2500), [], signers=[]), "reject"),  # Vesting.hs:145
    row("another key signs", ctx(fin(2500), [], signers=[OTHER]), "reject"),  # Vesting.hs:145
    row("owner among several signers", ctx(fin(2500), [], signers=[OTHER, OWNER]), "accept"),  # Vesting.hs:145
    row("integer datum", ctx(fin(2500), [], datum=C.i(0)), "reject"),  # Vesting.hs:80-81,157
    row("integer redeemer", ctx(fin(2500), [], redeemer=C.i(0)), "reject"),  # Vesting.hs:80-81,157
    row("datum with a field", ctx(fin(2500), [], datum=C.Constr(0, (C.i(1),))), "reject"),  # Vesting.hs:80-81,157
    row("minting purpose twin", ctx(fin(2500), [], info=C.minting_script_info(POL)), "reject"),  # Vesting.hs:152-157
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
