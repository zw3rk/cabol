# PROVENANCE (lane 99 r33, mechanically checked):
#   unit: CU-203-nft-multisig
#   original: lley154/helios-examples @ 186166e1a8dff66b1ddc6a064bc28f322e57150d : nft-multisig/pages/index.tsx
#   fetched blob sha: 90eed1fea7870580d6e6ab0d4913fbd383e4b6ca (origin: github; == ledger original.blob_sha)
#   source sha256: a5df812adb7a5086fe9777734d4981347000471eb12e04b869d6f52a16945758 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the policy in index.tsx:168-196;
# one cite per battery row):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (minting policy, no datum; index.tsx:168-196)
#   redeemer: none (the empty Constr 0 [] built at index.tsx:206-209 is never read by the policy)
# WIRE-DATUM: none @ index.tsx:196
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ index.tsx:206-209
#   row 1: index.tsx:188-194
#   row 2: index.tsx:189-191
#   row 3: index.tsx:188
#   row 4: index.tsx:189-191
#   row 5: index.tsx:192
#   row 6: index.tsx:193
#   row 7: index.tsx:194
#   row 8: index.tsx:181-184
#   row 9: index.tsx:188
#   row 10: index.tsx:188
#   row 11: index.tsx:188
#   row 12: index.tsx:188
#   row 13: index.tsx:177-196
#!/usr/bin/env python3
"""Battery CU-203 nft-multisig (Wave 3d-2 open-world re-expression, FAITHFUL).

Oracle: pinned nft-multisig/pages/index.tsx @ 186166e1. The `minting nft`
policy (:168-196) mints exactly Value(assetclass(own mph, name), 1)
(NFT1, :188: whole-Value equality, so the mint holds exactly that one
entry), some input spends the funding outputId (NFT2, :189-191: `any`,
so extra unrelated inputs are accepted), and the tx is signed by BUYER,
SELLER and ADMIN (NFT3-5, :192-194). The redeemer (empty Constr 0 [],
:206-209) is never read and there is no datum.

The artifact (open-world AdaBasic MINTING validator) counts every mint
entry (whole-value shape: exactly one entry and it is (own policy, name,
1)), scans the inputs for the funding out-ref, and requires all three
signers. Buyer/seller/name/funding-out-ref ride as typed PARAMETERs from
the --params sidecar (SUB-PARAM-1); ADMIN is the source CONST.

Dual-verdict rows (lane 99 r30 rule G): each row carries the ORIGINAL's
verdict and the ARTIFACT's documented verdict; the harness asserts the
artifact behaves as documented at default and -O1.
"""
import json as _json
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-203-nft-multisig"
TAG = "cu203"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
TXID = bytes.fromhex("dd" * 32)
OWN_TXID = bytes.fromhex("aa" * 32)
POL = bytes([0x05]) * 28
FOREIGN = bytes([0x06]) * 28
NAME = b"nft1"
OTHER = b"other"
BUYER = bytes([0x11]) * 28
SELLER = bytes([0x22]) * 28
ADMIN = bytes.fromhex("b9abcf6867519e28042048aa11207214a52e6d5dc288b752d1c27682")
STRANGER = bytes([0x99]) * 28
R0 = C.Constr(0, ())
MINT_SI = C.minting_script_info(POL)


def full_mint():
    return C.mint_value(POL, NAME, 1)


def extra_mint():
    inner_pairs = ((C.b(NAME), C.i(1)), (C.b(OTHER), C.i(1)))
    inner = C.Map(inner_pairs)
    return C.Map(((C.b(POL), inner),))


def mctx(mint, inputs, signers, redeemer=R0):
    info = C.tx_info(inputs=list(inputs), mint=mint,
                     signatories=list(signers))
    return C.script_context(info, redeemer, MINT_SI)


_fund = [C.tx_in(OWN_TXID, 0, BUYER, 5_000_000)]
_other_in = [C.tx_in(TXID, 3, BUYER, 1_000_000)]
_sigs = [BUYER, SELLER, ADMIN]

_sidecar = os.path.join(ART, "cu203.params.json")
with open(_sidecar, "w") as _f:
    _json.dump({"Buyer": BUYER.hex(), "Seller": SELLER.hex(),
                "NftName": NAME.hex(), "OwnTxId": OWN_TXID.hex(),
                "OwnIdx": 0}, _f)

cases = [
    ("mint funded tri-signed", mctx(full_mint(), _fund, _sigs), None, R0, "accept", "accept"),  # index.tsx:188-194 all legs hold
    ("mint extra input accepted", mctx(full_mint(), _fund + _other_in, _sigs), None, R0, "accept", "accept"),  # index.tsx:189-191 any() needs only one funding hit
    ("mint qty two", mctx(C.mint_value(POL, NAME, 2), _fund, _sigs), None, R0, "reject", "reject"),  # index.tsx:188 Value equality fails on qty 2
    ("mint funding unspent", mctx(full_mint(), _other_in, _sigs), None, R0, "reject", "reject"),  # index.tsx:189-191 no input carries the funding out-ref
    ("mint buyer unsigned", mctx(full_mint(), _fund, [SELLER, ADMIN]), None, R0, "reject", "reject"),  # index.tsx:192 BUYER must sign
    ("mint seller unsigned", mctx(full_mint(), _fund, [BUYER, ADMIN]), None, R0, "reject", "reject"),  # index.tsx:193 SELLER must sign
    ("mint admin unsigned", mctx(full_mint(), _fund, [BUYER, SELLER, STRANGER]), None, R0, "reject", "reject"),  # index.tsx:194 ADMIN must sign
    ("mint wrong name", mctx(C.mint_value(POL, OTHER, 1), _fund, _sigs), None, R0, "reject", "reject"),  # index.tsx:181-184 token name must be the form name
    ("mint foreign policy", mctx(C.mint_value(FOREIGN, NAME, 1), _fund, _sigs), None, R0, "reject", "reject"),  # index.tsx:188 assetclass uses the own mph
    ("mint empty", mctx(C.empty_map(), _fund, _sigs), None, R0, "reject", "reject"),  # index.tsx:188 empty mint is not the one token
    ("mint co-minted extra", mctx(extra_mint(), _fund, _sigs), None, R0, "reject", "reject"),  # index.tsx:188 whole-Value equality rejects extras
    ("mint burn", mctx(C.mint_value(POL, NAME, -1), _fund, _sigs), None, R0, "reject", "reject"),  # index.tsx:188 -1 is not the minted one
    ("spending purpose", C.script_context(C.tx_info(inputs=_fund, mint=full_mint(), signatories=_sigs), R0, C.spending_script_info(TXID, 0, None)), None, R0, "reject", "reject"),  # index.tsx:177-196 minting policy only
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
