# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-167-plinth-plutarch-comparison-voting-hot-co
#   original: seungheonoh/plinth-plutarch-comparison @ e21532661107f5d4feb380f9b1dcdf3ddb3b023f : src/Voting/Contracts/Voting.hs
#   fetched blob sha: 0a6545162ea8d66ef17e8c33e24ddfd6295b8130 (origin: github; bytes fetched at the pinned commit)
#   source sha256: ad18f0890d540b76e53aeb514800df944311fcb6ce2ed285b092fdf170e6d0ed (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no sidecar; artifact is a fail-closed shell with no entry clauses).
# WIRE SHAPE (verified row-by-row against the fetched original Voting.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: PData passthrough (mkVotingValidator takes csData, tnData as Data, Voting.hs:89-90); unit-shaped rows
#   redeemer: PData passthrough (same); unit-shaped rows
#   validator core: mkVotingValidator (Voting.hs:89-92): every input must... panyInputHasNFT (Voting.hs:83)
#   accept rule: at least one input carries (cs, tn) with quantity 1 (Voting.hs:27-57,83)
# WIRE-DATUM: Constr(tags=0;arity=0) (unit) @ Voting.hs:89-90
# WIRE-REDEEMER: Constr(tags=0;arity=0) (unit) @ Voting.hs:89-90
#   row 1: Voting.hs:83 (no input carries the NFT: source REJECT)
#   row 2: Voting.hs:27-57 (input carries (cs,tn) with quantity 2: source REJECT, artifact REJECT disclosed-shape)
#   row 3: Voting.hs:27-57 (input carries wrong token name: source REJECT)
#   row 4: Voting.hs:89-92 (minting purpose: source REJECT, no minting entry)
#   row 5: Voting.hs:83 (empty inputs: source REJECT)
#   row 6: Voting.hs:89-92 (rewarding purpose: source REJECT, no withdrawal entry)
#!/usr/bin/env python3
"""Battery CU-167-plinth-plutarch-comparison-voting-hot-co (RECORDED-GAP: fail-closed shell).

Oracle: pinned original src/Voting/Contracts/Voting.hs @ e215326
(fetched 3643 bytes, blob 0a654516...). The voting spend validator takes
the NFT policy id and token name as Data parameters and accepts iff some
input carries (cs, tn) with quantity exactly 1 (pvalueHasNFT over inputs,
Voting.hs:27-57, applied at :83).

The artifact has no entry clauses (CLG-17(b)): it rejects every
transaction. Rows 1-3,5 are original-shaped spending inputs the source
rejects for the cited reason (matched rejects, d). The source's accept
shape (an input carrying exactly 1 of the NFT) is NOT honored by the
artifact -- row 2 feeds the near-accept shape with quantity 2 (source
REJECT, disclosed as un-honored family): no accept row can pass, hence
RECORDED-GAP (rejects every original-shaped input), not PARTIAL.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-167-plinth-plutarch-comparison-voting-hot-co"
TAG = "cu167"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

CS = bytes([7]) * 28
TN = b"VOTE"
TXID = bytes.fromhex("aa" * 32)
S1 = bytes.fromhex("11" * 28)
U = C.Constr(0, ())


def ada_in():
    return C.tx_in(TXID, 0, S1, 5_000_000)


def nft_in(qty, name=TN):
    ref = C.tx_out_ref(TXID, 0)
    addr = C.ledger_address(S1)
    lovelace = C.Map([(C.b(b""), C.i(5_000_000))])
    ada_entry = (C.b(b""), lovelace)
    nft_entry = (C.b(CS), C.Map([(C.b(name), C.i(qty))]))
    val = C.Map([ada_entry, nft_entry])
    out = C.Constr(0, (addr, val, C.Constr(1, ()), C.nothing()))
    return C.Constr(0, (ref, out))


def spend(inputs):
    info = C.tx_info(inputs=list(inputs), signatories=[S1])
    return C.script_context(info, U, C.spending_script_info(TXID, 0, U))


MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("no input carries the NFT (source REJECT)", spend((ada_in(),)), U, U, "reject", "reject"),  # Voting.hs:83
    ("NFT present with quantity 2 (source REJECT exact-1)", spend((nft_in(2),)), U, U, "reject", "reject"),  # Voting.hs:27-57
    ("wrong token name (source REJECT)", spend((nft_in(1, b"OTHER"),)), U, U, "reject", "reject"),  # Voting.hs:27-57
    ("minting purpose (source REJECT no entry)", C.script_context(C.tx_info(signatories=[S1]), U, MINT), U, U, "reject", "reject"),  # Voting.hs:89-92
    ("empty inputs (source REJECT)", spend(()), U, U, "reject", "reject"),  # Voting.hs:83
    ("rewarding purpose (source REJECT no entry)", C.script_context(C.tx_info(signatories=[S1]), U, C.rewarding_script_info()), U, U, "reject", "reject"),  # Voting.hs:89-92
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
