# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-016-cardano-foundation-template-editable-nft
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : editable-nft/fullstack/scalus/EditableNftValidator.scala
#   fetched blob sha: 1bc02c7cd3b543ff68eda24bd6d461d41f57a1fc (origin: github; bytes fetched at the pinned commit)
#   source sha256: bb77f80678c69696152647b37d65a4412ee9271687587dc2b8759150346b2e59 (== SOURCE.md cardalog pin and fetch manifest row)
# WIRE SHAPE (verified row-by-row against the fetched original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: ReferenceNftDatum { tokenId: ByteString, data: ByteString, isSealed: Boolean }
#     = Constr 0 [bytes, bytes, bool] (EditableNftValidator.scala:13-18)
#   redeemer: SpendRedeemer Spend(userNftInputIndex, refNftOutputIndex) = Constr 0 [int,int]
#     | Burn(userNftInputIndex) = Constr 1 [int] (EditableNftValidator.scala:34-36)
#   spend accept rule: owner holds the user NFT; sealed datums immutable, unsealed edits keep
#     tokenId and (until sealed) allow data change; continuation output carries the ref NFT
#   burn accept rule: both token names minted at quantity -1.
# WIRE-DATUM: Constr:0:3 (tokenId, data, isSealed) @ EditableNftValidator.scala:13-18
# WIRE-REDEEMER: Constr:0:2 (Spend) | Constr:1:1 (Burn) @ EditableNftValidator.scala:34-36 | Constr:9:0 (row 4 unknown tag) @ EditableNftValidator.scala:34-36
#   row 1: EditableNftValidator.scala (unsealed owner edit: ACCEPT)
#   row 2: EditableNftValidator.scala (sealed data change: REJECT)
#   row 3: EditableNftValidator.scala:162-170 (owner burn: ACCEPT)
#   row 4: EditableNftValidator.scala (unknown redeemer tag: REJECT)
#   row 5: EditableNftValidator.scala:58-112 (minting purpose: REJECT)
#!/usr/bin/env python3
"""Battery CU-016-cardano-foundation-template-editable-nft (RECORDED-GAP: reject-all).

Oracle: pinned original EditableNftValidator.scala @ cbc86fc5 (fetched bb77f806... bytes).
The spend validator accepts owner-authorized edits (immutable once sealed) and owner burns.
The token-name concatenation, value checks, and continuation legs have no locked spelling, so
the shard-2 rewrite (phantom reference_nft_datum_v1 import dropped; tag facts kept, no entry
clauses) rejects everything: rows 1 and 3 are DISCLOSED source ACCEPTs, rows 2, 4, 5 matched
rejects. Battery SRC is the batch-dir rewrite (reported). Dual-verdict rows.
"""
import os
import os as _os
import sys
W = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT_NAME = "CU-016-cardano-foundation-template-editable-nft"
TAG = "cu016"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT_NAME, UNIT_NAME + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT_NAME)

TXID = bytes.fromhex("aa" * 32)
H = bytes.fromhex("11" * 28)
TID = bytes([1]) * 32
def DAT(sealed=True):
    return C.Constr(0, (C.b(TID), C.b(b"data"), C.Constr(1 if sealed else 0, ())))
SPEND = C.Constr(0, (C.i(0), C.i(1)))
BURN = C.Constr(1, (C.i(0),))
def ctx(datum, redeemer, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, H, 5_000_000)], signatories=[H])
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([5]) * 28)
cases = [
    ("unsealed owner edit (source ACCEPT; artifact REJECT: disclosed gap)", ctx(DAT(False), SPEND), DAT(False), SPEND, "accept", "reject"),  # EditableNftValidator.scala: spend leg
    ("sealed data change (source REJECT; artifact REJECT)", ctx(DAT(True), SPEND), DAT(True), SPEND, "reject", "reject"),  # EditableNftValidator.scala: seal policy
    ("owner burn (source ACCEPT; artifact REJECT: disclosed gap)", ctx(DAT(True), BURN), DAT(True), BURN, "accept", "reject"),  # EditableNftValidator.scala:162-170
    ("unknown redeemer tag (source REJECT; artifact REJECT)", ctx(DAT(False), C.Constr(9, ())), DAT(False), C.Constr(9, ()), "reject", "reject"),  # EditableNftValidator.scala: SpendRedeemer
    ("minting purpose (source REJECT; artifact REJECT)", ctx(DAT(False), SPEND, purpose=MINT), DAT(False), SPEND, "reject", "reject"),  # EditableNftValidator.scala:58-112

]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT_NAME, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT_NAME, cases, arts))
