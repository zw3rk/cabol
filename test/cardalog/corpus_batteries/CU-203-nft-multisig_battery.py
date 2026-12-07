# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-203-nft-multisig
#   original: lley154/helios-examples @ 186166e1a8dff66b1ddc6a064bc28f322e57150d : nft-multisig/pages/index.tsx
#   fetched blob sha: 90eed1fea7870580d6e6ab0d4913fbd383e4b6ca (origin: github; bytes fetched at the pinned commit)
#   source sha256: a5df812adb7a5086fe9777734d4981347000471eb12e04b869d6f52a16945758 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane 94 r29 ADDENDUM 16, disclosed): the Helios minting script
# closes over runtime buyer/seller/admin key hashes (index.tsx:168-176). The
# artifact keeps admin as the source constant (pkh('b9abcf68...7682'), :144)
# and binds buyer/seller/token name/own outref via :- param + the sidecar
# (buyer=0x11*28, seller=0x22*28, name b"nft1", txid e3*32 index 0).
# SOURCE COPY: repo artifact (v0.2.0 open-world dialect): minting head;
# count_all(tx_mint) == 1 plus that entry being (own policy, name, 1); own
# outref spent via count_all over tx_input/4; three tx_signed_by goals.
# WIRE SHAPE (verified against fetched index.tsx):
# ENCODER (original type definitions fixing tag/arity/field order):
#   minting script `func main(ctx)` takes no datum (index.tsx:179-196); mint redeemer
#   is new ConstrData(0, []) (index.tsx:212); checks: minted == 1 of
#   (mph,name) NFT1 (index.tsx:188), own outputId spent NFT2 (index.tsx:189-191),
#   buyer/seller/admin signatures NFT3-5 (index.tsx:192-194).
# WIRE-DATUM: none @ index.tsx:179-196
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ index.tsx:212
#   row 1: index.tsx:188-194 (3 signatures + 1 NFT minted + own input spent -> source ACCEPT)
#   row 2: index.tsx:192-194 (only buyer+seller sign -> source REJECT)
#   row 3: index.tsx:188 (2 NFTs minted -> source REJECT NFT1, artifact REJECTs mint census)
#   row 4: index.tsx:179 (spending purpose: not this minting script -> source REJECT, artifact REJECTs minting head)
#   row 5: index.tsx:188 (nothing minted -> source REJECT NFT1, artifact REJECTs exact-one mint)
#   row 6: index.tsx:189-191 (3 signatures but foreign input only -> source REJECT NFT2, artifact REJECTs authority leg)
#   row 7: index.tsx:181-188 (3 signatures, minted token has a different name -> source REJECT NFT1)
#   row 8: index.tsx:188 (3 signatures, extra foreign mint entry -> source REJECT NFT1, whole-Value ==)
#   row 9: index.tsx:189-191 (3 signatures, authority txid with wrong output index -> source REJECT NFT2)
#   row 10: index.tsx:194 (buyer+seller+a stranger instead of admin -> source REJECT NFT5)
#!/usr/bin/env python3
"""Battery CU-203-nft-multisig (FAITHFUL; value/input/purpose/signatures pinned).

Oracle: pinned nft-multisig/pages/index.tsx @ 186166e1. The artifact
requires the minting purpose with exactly one (own policy, deployed name)
token (NFT1), the own outref spent (NFT2), and buyer+seller+admin signatures
(NFT3-5); the redeemer is ignored exactly as the source ignores it.
"""
import os
import sys
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
REPO = W
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-203-nft-multisig"
TAG = "cu203"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", "CU-203-nft-multisig.params.json")

BUYER = bytes.fromhex("11" * 28)
SELLER = bytes.fromhex("22" * 28)
ADMIN = bytes.fromhex("b9abcf6867519e28042048aa11207214a52e6d5d3288b752d1c27682")
POLICY = bytes([5]) * 28
TXID = bytes.fromhex("e3" * 32)
REDEEMER = C.Constr(0, ())


def ctx(signers, mint, purpose=None, inputs=None):
    ins = inputs if inputs is not None else [C.tx_in(TXID, 0, BUYER, 5_000_000)]
    info = C.tx_info(inputs=ins, signatories=list(signers), mint=mint)
    si = purpose if purpose is not None else C.minting_script_info(POLICY)
    return C.script_context(info, REDEEMER, si)


ONE = C.mint_value(POLICY, b"nft1", 1)
TWO = C.mint_value(POLICY, b"nft1", 2)
NOTHING_MINT = C.empty_map()
SPENDPUR = C.spending_script_info(TXID, 0, None)
ALL3 = [BUYER, SELLER, ADMIN]

OTHER_NAME = C.mint_value(POLICY, b"nft2", 1)
FOREIGN = C.Map(ONE.pairs + C.mint_value(bytes([6]) * 28, b"nft1", 1).pairs)
STRANGER = bytes.fromhex("33" * 28)

cases = [
    ("3 signatures 1 NFT own input (source ACCEPT)", ctx(ALL3, ONE), None, REDEEMER, "accept", "accept"),  # index.tsx:188-194
    ("buyer+seller only (source REJECT)", ctx([BUYER, SELLER], ONE), None, REDEEMER, "reject", "reject"),  # index.tsx:192-194
    ("3 signatures 2 NFTs (source REJECT NFT1)", ctx(ALL3, TWO), None, REDEEMER, "reject", "reject"),  # index.tsx:188
    ("spending purpose 3 signatures (source REJECT)", ctx(ALL3, ONE, purpose=SPENDPUR), None, REDEEMER, "reject", "reject"),  # index.tsx:179
    ("3 signatures nothing minted (source REJECT NFT1)", ctx(ALL3, NOTHING_MINT), None, REDEEMER, "reject", "reject"),  # index.tsx:188
    ("3 signatures foreign input (source REJECT NFT2)", ctx(ALL3, ONE, inputs=[C.tx_in(bytes.fromhex("ff" * 32), 9, BUYER, 5_000_000)]), None, REDEEMER, "reject", "reject"),  # index.tsx:189-191
    ("3 signatures other token name (source REJECT NFT1)", ctx(ALL3, OTHER_NAME), None, REDEEMER, "reject", "reject"),  # index.tsx:181-188
    ("3 signatures extra foreign mint entry (source REJECT NFT1)", ctx(ALL3, FOREIGN), None, REDEEMER, "reject", "reject"),  # index.tsx:188
    ("3 signatures own txid wrong output index (source REJECT NFT2)", ctx(ALL3, ONE, inputs=[C.tx_in(TXID, 1, BUYER, 5_000_000)]), None, REDEEMER, "reject", "reject"),  # index.tsx:189-191
    ("buyer+seller+stranger, no admin (source REJECT NFT5)", ctx([BUYER, SELLER, STRANGER], ONE), None, REDEEMER, "reject", "reject"),  # index.tsx:194
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
