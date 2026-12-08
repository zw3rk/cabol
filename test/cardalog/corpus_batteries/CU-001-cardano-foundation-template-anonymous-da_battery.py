# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-001-cardano-foundation-template-anonymous-da
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : anonymous-data/onchain/aiken/validators/anonymous-data.ak
#   fetched blob sha: d1eeb83398c6327f2880228ddeebf0fa4b265791 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 289036d397f7d63a1898cab86bc39e2599b4067f8f6b612f482ae1bd664acd09 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none. The id rides the mint redeemer and the own policy rides
# the minting purpose subject; no sidecar.
# WIRE SHAPE (verified row-by-row against the fetched original anonymous-data.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   mint(id: ByteArray, policy_id: PolicyId, tx: Transaction) @ anonymous-data.ak:17-37
#   spend(_datum_opt, nonce: ByteArray, oref: OutputReference, tx: Transaction) @ anonymous-data.ak:43-60
#   redeemer: id ByteArray (mint) @ anonymous-data.ak:17; (nonce, oref) pair Constr 0 [bytes, Constr 0 [bytes, int]] (spend) @ anonymous-data.ak:44-45
#   datum: none on minting; ignored on spending @ anonymous-data.ak:44
#   validator core: token_minted(mint, policy_id, id, 1) @ anonymous-data.ak:20 and
#   data_stored (find output with quantity 1 + InlineDatum) @ anonymous-data.ak:22-35;
#   reveal: single non-ADA token (value_tokens) @ anonymous-data.ak:53 and
#   blake2b_256(concat(pkh, nonce)) == id over extra_signatories @ anonymous-data.ak:56-59
# WIRE-DATUM: Constr(tags=1;arity=0) @ anonymous-data.ak:17-37
# WIRE-REDEEMER: bytes | Constr(tags=0;arity=2) @ anonymous-data.ak:17
#   row 1: anonymous-data.ak:17-37 (mint (P,ID)x1, output carries it with inline datum: both ACCEPT)
#   row 2: anonymous-data.ak:17-37 (mint (P,ID)x1 plus foreign-policy token: both ACCEPT; per-policy census)
#   row 3: anonymous-data.ak:20 (mint (P,ID)x2: both REJECT)
#   row 4: anonymous-data.ak:20 (mint (P,WRONG)x1: both REJECT)
#   row 5: anonymous-data.ak:20 (empty mint: both REJECT)
#   row 6: anonymous-data.ak:22-35 (output without inline datum: both REJECT)
#   row 7: anonymous-data.ak:22-35 (output without the token: both REJECT)
#   row 8: anonymous-data.ak:17 (redeemer id differs from minted id: both REJECT)
#   row 9: anonymous-data.ak:51-59 (honest reveal, signer reconstructs id: both ACCEPT)
#   row 10: anonymous-data.ak:56-59 (reveal, no matching signer: both REJECT)
#   row 11: anonymous-data.ak:53 (reveal, input with two non-ADA tokens: both REJECT)
#!/usr/bin/env python3
"""Battery CU-001-cardano-foundation-template-anonymous-da (FAITHFUL: commit and reveal exact).

Oracle: pinned anonymous-data.ak @ cbc86fc5d5. Commit (mint) accepts iff
the mint carries exactly one own-policy entry (policy, id) at quantity 1
(:20) and some output carries quantity 1 of it with an inline datum
(:22-35). Reveal (spend) accepts iff the redeemer-named spent input's
value holds exactly one non-ADA token at quantity 1 (:50-53) and some
extra signatory satisfies blake2b_256(pkh ++ nonce) == id (:56-59); the
redeemer oref pins the spent input (find_input, :50), one non-ADA policy
and one token are selected by map_entry folds with global count guards,
and the signatory check is an existential tx_signer goal (list.any).
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import hashlib
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-001-cardano-foundation-template-anonymous-da"
TAG = "cu001"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

P = bytes.fromhex("cd" * 28)
Q = bytes.fromhex("0f" * 28)
NONCE = b"nonce-001"
PKH = bytes.fromhex("ab" * 28)
ID = hashlib.blake2b(PKH + NONCE, digest_size=32).digest()
WRONG = bytes.fromhex("ee" * 32)
TXID = bytes.fromhex("aa" * 32)
BEN = bytes.fromhex("52" * 28)
DH = bytes.fromhex("99" * 32)


def asset_value(extra=()):
    pairs = ((C.b(b""), C.Map(((C.b(b""), C.i(9000000)),))),) + extra
    return C.Map(pairs)


def out_assets(pkh, assets, datum=None):
    d = C.Constr(2, (datum,)) if datum is not None else C.Constr(0, ())
    return C.Constr(C.TX_OUT_TAG, (C.ledger_address(pkh), assets, d, C.nothing()))


def mint_ctx(mint, outputs, redeemer, signers=()):
    info = C.tx_info(outputs=list(outputs), mint=mint, signatories=list(signers))
    return C.script_context(info, redeemer, C.minting_script_info(P))


def spend_ctx(inputs, signers, redeemer):
    info = C.tx_info(inputs=list(inputs), signatories=list(signers))
    return C.script_context(info, redeemer, C.spending_script_info(TXID, 0, None))


MINT_ID = C.mint_value(P, ID, 1)
OUT_OK = out_assets(BEN, asset_value((((C.b(P), C.Map(((C.b(ID), C.i(1)),)))),)), C.b(b"payload"))
OUT_NODATUM = out_assets(BEN, asset_value((((C.b(P), C.Map(((C.b(ID), C.i(1)),)))),)))
OUT_NOTOKEN = out_assets(BEN, asset_value(()), C.b(b"payload"))
IN_TOKEN = C.Constr(0, (C.tx_out_ref(TXID, 0), C.Constr(C.TX_OUT_TAG, (C.ledger_address(BEN), asset_value((((C.b(Q), C.Map(((C.b(ID), C.i(1)),)))),)), C.Constr(0, ()), C.nothing()))))
IN_TWO = C.Constr(0, (C.tx_out_ref(TXID, 0), C.Constr(C.TX_OUT_TAG, (C.ledger_address(BEN), asset_value((((C.b(Q), C.Map(((C.b(ID), C.i(1)),)))), ((C.b(Q), C.Map(((C.b(WRONG), C.i(1)),)))))), C.Constr(0, ()), C.nothing()))))
RED_SPEND = C.Constr(0, (C.b(NONCE), C.tx_out_ref(TXID, 0)))

cases = [
    ("mint (P,ID)x1, output carries it with inline datum (source ACCEPT)", mint_ctx(MINT_ID, [OUT_OK], C.b(ID)), C.nothing(), C.b(ID), "accept", "accept"),  # anonymous-data.ak:17-37
    ("mint (P,ID)x1 plus foreign-policy token (source ACCEPT)", mint_ctx(C.Map(((C.b(P), C.Map(((C.b(ID), C.i(1)),))), ((C.b(Q), C.Map(((C.b(WRONG), C.i(2)),)))),)), [OUT_OK], C.b(ID)), C.nothing(), C.b(ID), "accept", "accept"),  # anonymous-data.ak:17-37
    ("mint (P,ID)x2 (source REJECT)", mint_ctx(C.mint_value(P, ID, 2), [OUT_OK], C.b(ID)), C.nothing(), C.b(ID), "reject", "reject"),  # anonymous-data.ak:20
    ("mint (P,WRONG)x1 (source REJECT)", mint_ctx(C.mint_value(P, WRONG, 1), [OUT_OK], C.b(ID)), C.nothing(), C.b(ID), "reject", "reject"),  # anonymous-data.ak:20
    ("empty mint (source REJECT)", mint_ctx(C.Map(()), [OUT_OK], C.b(ID)), C.nothing(), C.b(ID), "reject", "reject"),  # anonymous-data.ak:20
    ("output without inline datum (source REJECT)", mint_ctx(MINT_ID, [OUT_NODATUM], C.b(ID)), C.nothing(), C.b(ID), "reject", "reject"),  # anonymous-data.ak:22-35
    ("output without the token (source REJECT)", mint_ctx(MINT_ID, [OUT_NOTOKEN], C.b(ID)), C.nothing(), C.b(ID), "reject", "reject"),  # anonymous-data.ak:22-35
    ("redeemer id differs from minted id (source REJECT)", mint_ctx(MINT_ID, [OUT_OK], C.b(WRONG)), C.nothing(), C.b(WRONG), "reject", "reject"),  # anonymous-data.ak:17
    ("honest reveal, signer reconstructs id (source ACCEPT)", spend_ctx([IN_TOKEN], [PKH], RED_SPEND), C.nothing(), RED_SPEND, "accept", "accept"),  # anonymous-data.ak:51-59
    ("reveal, no matching signer (source REJECT)", spend_ctx([IN_TOKEN], [BEN], RED_SPEND), C.nothing(), RED_SPEND, "reject", "reject"),  # anonymous-data.ak:56-59
    ("reveal, input with two non-ADA tokens (source REJECT)", spend_ctx([IN_TWO], [PKH], RED_SPEND), C.nothing(), RED_SPEND, "reject", "reject"),  # anonymous-data.ak:53
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
