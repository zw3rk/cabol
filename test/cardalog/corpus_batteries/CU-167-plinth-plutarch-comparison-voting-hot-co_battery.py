# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-167-plinth-plutarch-comparison-voting-hot-co):
#   unit: CU-167-plinth-plutarch-comparison-voting-hot-co
#   original: seungheonoh/plinth-plutarch-comparison @ e21532661107f5d4feb380f9b1dcdf3ddb3b023f : src/Voting/Contracts/Voting.hs
#   fetched blob sha: 0a6545162ea8d66ef17e8c33e24ddfd6295b8130 (origin: github; bytes fetched at the pinned commit)
#   source sha256: ad18f0890d540b76e53aeb514800df944311fcb6ce2ed285b092fdf170e6d0ed (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (Wave 3d-3 sweep): the source validator is parameterised over
# csData/tnData (Voting.hs:89-90). `:- param(cs, bytes)` and `:- param(tn, bytes)`
# are bound from this sidecar in declaration order (SUB-PARAM-1; deployment
# configuration); the battery instantiates CS = aa*28, TN = HotCredential.
# (CU-167-plinth-plutarch-comparison-voting-hot-co.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: out_value_data + map_lookup fold).
# WIRE SHAPE (verified row-by-row against the fetched original Voting.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (a voting validator has no datum; Voting.hs:89-95)
#   redeemer: ignored Data (never read; Voting.hs:89-95)
# WIRE-DATUM: none @ Voting.hs:89-95
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ Voting.hs:89-95
#   row 1: Voting.hs:58-74 (NFT in a single pubkey input: both ACCEPT)
#   row 2: Voting.hs:58-74 (NFT in a script input: both ACCEPT)
#   row 3: Voting.hs:64-74 (NFT among several inputs, last: both ACCEPT)
#   row 4: Voting.hs:34-56 (NFT alongside other tokens of the policy and other policies: both ACCEPT)
#   row 5: Voting.hs:64-74 (another input holds quantity two, a later one holds one: both ACCEPT)
#   row 6: Voting.hs:52 (quantity two only: both REJECT)
#   row 7: Voting.hs:52 (quantity zero entry: both REJECT)
#   row 8: Voting.hs:39 (wrong currency symbol: both REJECT)
#   row 9: Voting.hs:51 (wrong token name: both REJECT)
#   row 10: Voting.hs:43 (ADA-only input: both REJECT)
#   row 11: Voting.hs:73 (no inputs: both REJECT)
#   row 12: Voting.hs:82 (NFT only in a reference input: both REJECT)
#   row 13: Voting.hs:82 (NFT only in an output: both REJECT)
#   row 14: Voting.hs:93 (DRep voter authorised (voter unread): both ACCEPT)
#   row 15: Voting.hs:93 (stake pool voter authorised (voter unread): both ACCEPT)
#   row 16: Voting.hs:95 (spending purpose: both REJECT)
#   row 17: Voting.hs:95 (minting purpose: both REJECT)
#   row 18: Voting.hs:95 (rewarding purpose: both REJECT)
#   row 19: Voting.hs:95 (certifying purpose: both REJECT)
#   row 20: Voting.hs:95 (proposing purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-167 hot committee credential voting validator (FAITHFUL).

Oracle: pinned Voting.hs @ e215326611. The vote is authorised iff some
transaction input holds exactly one (cs, tn) asset; Voting purpose only.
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
UNIT = "CU-167-plinth-plutarch-comparison-voting-hot-co"
TAG = "cu167"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

CS = bytes.fromhex("aa" * 28)
OTHER_CS = bytes.fromhex("bb" * 28)
TN = b"HotCredential"
TXID = bytes.fromhex("cd" * 32)
RED = C.Constr(0, ())


def value(lovelace, assets=()):
    inner = {}
    for pol, tok, qty in assets:
        inner.setdefault(pol, []).append((tok, qty))
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in inner.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def txout(assets=(), script=False):
    addr = (C.Constr(0, (C.Constr(1, (C.b(bytes(28)),)), C.nothing())) if script
            else C.ledger_address(bytes(28)))
    return C.Constr(0, (addr, value(2_000_000, assets), C.Constr(0, ()), C.nothing()))


def txin(idx, assets=(), script=False):
    return C.Constr(0, (C.tx_out_ref(TXID, idx), txout(assets, script)))


def ctx(inputs, refs=(), outputs=(), info=None):
    ti = C.tx_info(inputs=list(inputs), reference_inputs=list(refs), outputs=list(outputs), tx_id=TXID)
    return (C.script_context(ti, RED, info or C.voting_script_info()), None, RED)


NFT = [(CS, TN, 1)]
ADA = txin(5)


def row(name, triple, verdict):
    data, datum, redeemer = triple
    return (name, data, datum, redeemer, verdict, verdict)


cases = [
    row("NFT in a single pubkey input", ctx([txin(0, NFT)]), "accept"),  # Voting.hs:58-74
    row("NFT in a script input", ctx([txin(0, NFT, script=True)]), "accept"),  # Voting.hs:58-74
    row("NFT among several inputs, last", ctx([ADA, txin(6), txin(0, NFT)]), "accept"),  # Voting.hs:64-74
    row("NFT alongside other tokens of the policy and other policies", ctx([txin(0, [(OTHER_CS, TN, 1), (CS, b'first', 3), (CS, TN, 1), (CS, b'last', 9)])]), "accept"),  # Voting.hs:34-56
    row("another input holds quantity two, a later one holds one", ctx([txin(0, [(CS, TN, 2)]), txin(1, NFT)]), "accept"),  # Voting.hs:64-74
    row("quantity two only", ctx([txin(0, [(CS, TN, 2)])]), "reject"),  # Voting.hs:52
    row("quantity zero entry", ctx([txin(0, [(CS, TN, 0)])]), "reject"),  # Voting.hs:52
    row("wrong currency symbol", ctx([txin(0, [(OTHER_CS, TN, 1)])]), "reject"),  # Voting.hs:39
    row("wrong token name", ctx([txin(0, [(CS, b'WrongName', 1)])]), "reject"),  # Voting.hs:51
    row("ADA-only input", ctx([ADA]), "reject"),  # Voting.hs:43
    row("no inputs", ctx([]), "reject"),  # Voting.hs:73
    row("NFT only in a reference input", ctx([ADA], refs=[txin(0, NFT)]), "reject"),  # Voting.hs:82
    row("NFT only in an output", ctx([ADA], outputs=[txout(NFT)]), "reject"),  # Voting.hs:82
    row("DRep voter authorised (voter unread)", ctx([txin(0, NFT)], info=C.Constr(4, (C.Constr(1, (C.pubkey_credential(bytes(28)),)),))), "accept"),  # Voting.hs:93
    row("stake pool voter authorised (voter unread)", ctx([txin(0, NFT)], info=C.Constr(4, (C.Constr(2, (C.b(bytes(28)),)),))), "accept"),  # Voting.hs:93
    row("spending purpose", ctx([txin(0, NFT)], info=C.spending_script_info(TXID, 0, None)), "reject"),  # Voting.hs:95
    row("minting purpose", ctx([txin(0, NFT)], info=C.minting_script_info(CS)), "reject"),  # Voting.hs:95
    row("rewarding purpose", ctx([txin(0, NFT)], info=C.rewarding_script_info()), "reject"),  # Voting.hs:95
    row("certifying purpose", ctx([txin(0, NFT)], info=C.certifying_script_info()), "reject"),  # Voting.hs:95
    row("proposing purpose", ctx([txin(0, NFT)], info=C.proposing_script_info()), "reject"),  # Voting.hs:95
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
