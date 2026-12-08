# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-227-scalus-starter-hello-cardano):
#   unit: CU-227-scalus-starter-hello-cardano
#   original: scalus3/scalus-starter @ 8b2a87ea971a12155c55b54ef99d6a785b64e420 : src/main/scala/starter/MintingPolicy.scala
#   fetched blob sha: 98121e9eda07160f4f89f0386b573c76e0343376 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 73e74ca142ef43855c3b5b342fc723ca6e2566d925686f99bad6fb9b3c64c80a (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (Wave 3d-3 sweep): the source validator is a DataParameterizedValidator
# over MintingConfig(adminPubKeyHash, tokenName) (MintingPolicy.scala:24-28,120).
# `:- param(config, data)` is bound from this sidecar (SUB-PARAM-1): admin aa*28,
# tokenName HelloCardano.
# (CU-227-scalus-starter-hello-cardano.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: data param, tx_mint_data singleton, raw tx_validity decode).
# WIRE SHAPE (verified row-by-row against the fetched original MintingPolicy.scala):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (a minting policy has no datum; MintingPolicy.scala:114-122)
#   redeemer: unused Data (MintingPolicy.scala:116)
# WIRE-DATUM: none @ MintingPolicy.scala:114-122
# WIRE-REDEEMER: Constr(tags=0;arity=0) | int @ MintingPolicy.scala:116
#   row 1: MintingPolicy.scala:86-92,97 (mint one token well before the deadline: both ACCEPT)
#   row 2: MintingPolicy.scala:90 (mint several tokens before the deadline: both ACCEPT)
#   row 3: MintingPolicy.scala:91-92 (mint with closed upper bound exactly at the deadline: both ACCEPT)
#   row 4: MintingPolicy.scala:92 (mint with open upper bound exactly at the deadline: both ACCEPT)
#   row 5: MintingPolicy.scala:92 (mint with upper bound one past the deadline: both REJECT)
#   row 6: MintingPolicy.scala:91 (mint with unbounded upper end: both REJECT)
#   row 7: MintingPolicy.scala:91 (mint with an infinitely early upper end: both REJECT)
#   row 8: MintingPolicy.scala:90 (burn after the deadline: both ACCEPT)
#   row 9: MintingPolicy.scala:90 (burn with unbounded upper end: both ACCEPT)
#   row 10: MintingPolicy.scala:90 (zero-quantity entry after the deadline: both ACCEPT)
#   row 11: MintingPolicy.scala:87 (mint of the wrong token name: both REJECT)
#   row 12: MintingPolicy.scala:87 (burn of the wrong token name: both REJECT)
#   row 13: MintingPolicy.scala:85-94 (two token names under the own policy: both REJECT)
#   row 14: MintingPolicy.scala:85-94 (mint and burn of the same name in two entries: both REJECT)
#   row 15: MintingPolicy.scala:81,93-94 (no entry under the own policy: both REJECT)
#   row 16: MintingPolicy.scala:81,93-94 (empty mint: both REJECT)
#   row 17: MintingPolicy.scala:93-94 (empty token map under the own policy: both REJECT)
#   row 18: MintingPolicy.scala:81 (foreign policy entry beside the valid own one: both ACCEPT)
#   row 19: MintingPolicy.scala:97 (unsigned mint: both REJECT)
#   row 20: MintingPolicy.scala:97 (unsigned burn: both REJECT)
#   row 21: MintingPolicy.scala:97 (another key signs: both REJECT)
#   row 22: MintingPolicy.scala:97 (admin among several signers: both ACCEPT)
#   row 23: MintingPolicy.scala:116 (integer redeemer is ignored: both ACCEPT)
#   row 24: MintingPolicy.scala:42,114 (spending purpose: both REJECT)
#   row 25: MintingPolicy.scala:42,114 (rewarding purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-227 Scalus starter minting policy (FAITHFUL).

Oracle: pinned MintingPolicy.scala @ 8b2a87ea97. Exactly one configured token
name under the own policy; minting needs a finite upper bound <= 2030-01-01;
the admin signs.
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
UNIT = "CU-227-scalus-starter-hello-cardano"
TAG = "cu227"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

ADMIN = bytes.fromhex("aa" * 28)
OTHER = bytes.fromhex("bb" * 28)
OWN = bytes.fromhex("11" * 28)
FOREIGN = bytes.fromhex("22" * 28)
NAME = b"HelloCardano"
TXID = bytes.fromhex("ef" * 32)
DEADLINE = 1893456000000
RED = C.Constr(0, ())
NEG_INF = C.Constr(0, ())


def mint_of(*entries):
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks)))
                       for p, toks in entries))


def interval(hi):
    lo = C.bound(C.finite(0), True)
    if hi[0] == "pos":
        return C.Constr(0, (lo, C.bound(C.pos_inf(), True)))
    if hi[0] == "neg":
        return C.Constr(0, (lo, C.bound(NEG_INF, True)))
    return C.Constr(0, (lo, C.bound(C.finite(hi[1]), hi[2])))


def fin(t, closed=True):
    return ("fin", t, closed)


def ctx(mint, hi=fin(1_000), signers=(ADMIN,), redeemer=RED, info=None):
    ti = C.tx_info(mint=mint, signatories=list(signers), validity=interval(hi), tx_id=TXID)
    return (C.script_context(ti, redeemer, info or C.minting_script_info(OWN)), None, redeemer)


ONE = mint_of((OWN, [(NAME, 1)]))
BURN = mint_of((OWN, [(NAME, -1)]))


def row(name, triple, verdict):
    data, datum, redeemer = triple
    return (name, data, datum, redeemer, verdict, verdict)


cases = [
    row("mint one token well before the deadline", ctx(ONE), "accept"),  # MintingPolicy.scala:86-92,97
    row("mint several tokens before the deadline", ctx(mint_of((OWN, [(NAME, 5)]))), "accept"),  # MintingPolicy.scala:90
    row("mint with closed upper bound exactly at the deadline", ctx(ONE, hi=fin(DEADLINE, True)), "accept"),  # MintingPolicy.scala:91-92
    row("mint with open upper bound exactly at the deadline", ctx(ONE, hi=fin(DEADLINE, False)), "accept"),  # MintingPolicy.scala:92
    row("mint with upper bound one past the deadline", ctx(ONE, hi=fin(DEADLINE + 1, True)), "reject"),  # MintingPolicy.scala:92
    row("mint with unbounded upper end", ctx(ONE, hi=('pos',)), "reject"),  # MintingPolicy.scala:91
    row("mint with an infinitely early upper end", ctx(ONE, hi=('neg',)), "reject"),  # MintingPolicy.scala:91
    row("burn after the deadline", ctx(BURN, hi=fin(DEADLINE + 1000)), "accept"),  # MintingPolicy.scala:90
    row("burn with unbounded upper end", ctx(BURN, hi=('pos',)), "accept"),  # MintingPolicy.scala:90
    row("zero-quantity entry after the deadline", ctx(mint_of((OWN, [(NAME, 0)])), hi=fin(DEADLINE + 1000)), "accept"),  # MintingPolicy.scala:90
    row("mint of the wrong token name", ctx(mint_of((OWN, [(b'Other', 1)]))), "reject"),  # MintingPolicy.scala:87
    row("burn of the wrong token name", ctx(mint_of((OWN, [(b'Other', -1)]))), "reject"),  # MintingPolicy.scala:87
    row("two token names under the own policy", ctx(mint_of((OWN, [(NAME, 1), (b'Other', 1)]))), "reject"),  # MintingPolicy.scala:85-94
    row("mint and burn of the same name in two entries", ctx(mint_of((OWN, [(NAME, 1), (NAME, -1)]))), "reject"),  # MintingPolicy.scala:85-94
    row("no entry under the own policy", ctx(mint_of((FOREIGN, [(NAME, 1)]))), "reject"),  # MintingPolicy.scala:81,93-94
    row("empty mint", ctx(C.Map(())), "reject"),  # MintingPolicy.scala:81,93-94
    row("empty token map under the own policy", ctx(mint_of((OWN, []))), "reject"),  # MintingPolicy.scala:93-94
    row("foreign policy entry beside the valid own one", ctx(mint_of((FOREIGN, [(b'x', 3)]), (OWN, [(NAME, 1)]))), "accept"),  # MintingPolicy.scala:81
    row("unsigned mint", ctx(ONE, signers=[]), "reject"),  # MintingPolicy.scala:97
    row("unsigned burn", ctx(BURN, signers=[]), "reject"),  # MintingPolicy.scala:97
    row("another key signs", ctx(ONE, signers=[OTHER]), "reject"),  # MintingPolicy.scala:97
    row("admin among several signers", ctx(ONE, signers=[OTHER, ADMIN]), "accept"),  # MintingPolicy.scala:97
    row("integer redeemer is ignored", ctx(ONE, redeemer=C.i(42)), "accept"),  # MintingPolicy.scala:116
    row("spending purpose", ctx(ONE, info=C.spending_script_info(TXID, 0, None)), "reject"),  # MintingPolicy.scala:42,114
    row("rewarding purpose", ctx(ONE, info=C.rewarding_script_info()), "reject"),  # MintingPolicy.scala:42,114
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
