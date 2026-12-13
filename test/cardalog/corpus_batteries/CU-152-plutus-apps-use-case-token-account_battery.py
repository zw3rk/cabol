# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-152-plutus-apps-use-case-token-account):
#   unit: CU-152-plutus-apps-use-case-token-account
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/TokenAccount.hs
#   fetched blob sha: d4e4fcca2d0a100591d29337be1cf3cc4d1f3768 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 36e2fd34bfd34a5a481e10390d750b3222e8ea0f14634069a85e76b47dc222c2 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (Wave 3d-3 sweep): the source validator is parameterised over the
# Account asset class (TokenAccount.hs:69,128). `:- param(account_cs, bytes)` and
# `:- param(account_tn, bytes)` are bound from this sidecar in declaration order
# (SUB-PARAM-1); the battery instantiates CS = 77*28, TN = account.
# (CU-152-plutus-apps-use-case-token-account.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: tx_input/3 + out_asset/4).
# WIRE SHAPE (verified row-by-row against the fetched original TokenAccount.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: DatumType TokenAccount = () = Constr 0 [] (TokenAccount.hs:77-78)
#   redeemer: RedeemerType TokenAccount = () = Constr 0 [] (TokenAccount.hs:77-78)
# WIRE-DATUM: Constr(tags=0;arity=0) @ TokenAccount.hs:77-78 | int (row 12 malformed datum) @ TokenAccount.hs:77-78 | Constr:0:1 (row 13 malformed datum with a field) @ TokenAccount.hs:77-78 | none (row 14 absent datum) @ TokenAccount.hs:77-78
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ TokenAccount.hs:77-78 | int (row 15 malformed redeemer) @ TokenAccount.hs:77-78 | Constr:0:1 (row 16 malformed redeemer with a field) @ TokenAccount.hs:77-78
#   row 1: TokenAccount.hs:125,129 (token in the own input: both ACCEPT)
#   row 2: TokenAccount.hs:129 (token in a second wallet input: both ACCEPT)
#   row 3: TokenAccount.hs:129 (token quantity three: both ACCEPT)
#   row 4: TokenAccount.hs:129 (token split over two inputs: both ACCEPT)
#   row 5: TokenAccount.hs:129 (token beside other assets: both ACCEPT)
#   row 6: TokenAccount.hs:129 (no token anywhere: both REJECT)
#   row 7: TokenAccount.hs:125,129 (wrong token name: both REJECT)
#   row 8: TokenAccount.hs:125,129 (wrong currency symbol: both REJECT)
#   row 9: TokenAccount.hs:129 (token only minted: both REJECT)
#   row 10: TokenAccount.hs:129 (token only in a reference input: both REJECT)
#   row 11: TokenAccount.hs:129 (token only in an output: both REJECT)
#   row 12: TokenAccount.hs:77-78 (integer datum: both REJECT)
#   row 13: TokenAccount.hs:77-78 (datum with a field: both REJECT)
#   row 14: TokenAccount.hs:77-78 (absent datum: both REJECT)
#   row 15: TokenAccount.hs:77-78 (integer redeemer: both REJECT)
#   row 16: TokenAccount.hs:77-78 (redeemer with a field: both REJECT)
#   row 17: TokenAccount.hs:131-136 (minting purpose twin: both REJECT)
#   row 18: TokenAccount.hs:131-136 (rewarding purpose twin: both REJECT)
#!/usr/bin/env python3
"""Battery CU-152 TokenAccount (FAITHFUL).

Oracle: pinned TokenAccount.hs @ dbafa0ffdc. validate: valueSpent geq the
account token (>= 1 over the spent inputs); () datum and redeemer.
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
UNIT = "CU-152-plutus-apps-use-case-token-account"
TAG = "cu152"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

CS = bytes.fromhex("77" * 28)
OTHER_CS = bytes.fromhex("88" * 28)
TN = b"account"
TXID = bytes.fromhex("cd" * 32)
UNITV = C.Constr(0, ())


def value(lovelace, assets=()):
    # Canonical TxOut value encoding: sorted keys, no zero quantities,
    # no empty policy maps. Ada is the (b"", b"") entry.
    inner = {}
    if lovelace:
        inner[b""] = [(b"", lovelace)]
    for pol, tok, qty in assets:
        if qty:
            inner.setdefault(pol, []).append((tok, qty))
    return C.Map(tuple(
        (C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in sorted(inner[pol]))))
        for pol in sorted(inner)))


def txout(assets=(), script=False):
    addr = (C.Constr(0, (C.Constr(1, (C.b(bytes(28)),)), C.nothing())) if script
            else C.ledger_address(bytes(28)))
    return C.Constr(0, (addr, value(2_000_000, assets), C.Constr(0, ()), C.nothing()))


def txin(idx, assets=(), script=False):
    return C.Constr(0, (C.tx_out_ref(TXID, idx), txout(assets, script)))


def ctx(inputs, refs=(), outputs=(), mint=None, datum=UNITV, redeemer=UNITV, info=None):
    ti = C.tx_info(inputs=list(inputs), reference_inputs=list(refs), outputs=list(outputs),
                   mint=mint, tx_id=TXID)
    si = info or C.spending_script_info(TXID, 0, datum)
    return (C.script_context(ti, redeemer, si), datum, redeemer)


TOK = [(CS, TN, 1)]
OWN = txin(0, [], script=True)


def row(name, triple, verdict):
    data, datum, redeemer = triple
    return (name, data, datum, redeemer, verdict, verdict)


cases = [
    row("token in the own input", ctx([txin(0, TOK, script=True)]), "accept"),  # TokenAccount.hs:125,129
    row("token in a second wallet input", ctx([OWN, txin(1, TOK)]), "accept"),  # TokenAccount.hs:129
    row("token quantity three", ctx([txin(0, [(CS, TN, 3)], script=True)]), "accept"),  # TokenAccount.hs:129
    row("token split over two inputs", ctx([txin(0, TOK, script=True), txin(1, TOK)]), "accept"),  # TokenAccount.hs:129
    row("token beside other assets", ctx([txin(0, [(OTHER_CS, b'x', 5), (CS, b'other', 2), (CS, TN, 1)], script=True)]), "accept"),  # TokenAccount.hs:129
    row("no token anywhere", ctx([OWN, txin(1)]), "reject"),  # TokenAccount.hs:129
    row("wrong token name", ctx([txin(0, [(CS, b'accounT', 1)], script=True)]), "reject"),  # TokenAccount.hs:125,129
    row("wrong currency symbol", ctx([txin(0, [(OTHER_CS, TN, 1)], script=True)]), "reject"),  # TokenAccount.hs:125,129
    row("token only minted", ctx([OWN], mint=C.Map(((C.b(CS), C.Map(((C.b(TN), C.i(1)),))),))), "reject"),  # TokenAccount.hs:129
    row("token only in a reference input", ctx([OWN], refs=[txin(7, TOK)]), "reject"),  # TokenAccount.hs:129
    row("token only in an output", ctx([OWN], outputs=[txout(TOK)]), "reject"),  # TokenAccount.hs:129
    row("integer datum", ctx([txin(0, TOK, script=True)], datum=C.i(0)), "reject"),  # TokenAccount.hs:77-78
    row("datum with a field", ctx([txin(0, TOK, script=True)], datum=C.Constr(0, (C.i(1),))), "reject"),  # TokenAccount.hs:77-78
    row("absent datum", ctx([txin(0, TOK, script=True)], datum=None), "reject"),  # TokenAccount.hs:77-78
    row("integer redeemer", ctx([txin(0, TOK, script=True)], redeemer=C.i(0)), "reject"),  # TokenAccount.hs:77-78
    row("redeemer with a field", ctx([txin(0, TOK, script=True)], redeemer=C.Constr(0, (C.i(1),))), "reject"),  # TokenAccount.hs:77-78
    row("minting purpose twin", ctx([txin(0, TOK, script=True)], info=C.minting_script_info(CS)), "reject"),  # TokenAccount.hs:131-136
    row("rewarding purpose twin", ctx([txin(0, TOK, script=True)], info=C.rewarding_script_info()), "reject"),  # TokenAccount.hs:131-136
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
