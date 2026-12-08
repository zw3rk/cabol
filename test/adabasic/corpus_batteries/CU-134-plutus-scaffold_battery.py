# PROVENANCE (lane 99 r33, mechanically checked):
#   unit: CU-134-plutus-scaffold
#   original: mlabs-haskell/the-plutus-scaffold @ 26ff37dca7a529f3370b7a109f6bde8975d2ee7e : onchain/src/Plutarch/ExampleContracts.hs
#   fetched blob sha: f07d488f81ba1b4c04407a310eaa06efc16446e2 (origin: github; == ledger original.blob_sha)
#   source sha256: 82215416c4005e45f6628d0c6c32338e1b1c53814da48be428bd052a8892ae9b (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the source legs nftMp
# ExampleContracts.hs:20-32; one cite per battery row):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the minting policy reads no datum; nftMp binds no datum, ExampleContracts.hs:21)
#   redeemer: none (nftMp binds the redeemer to _ and never reads it, ExampleContracts.hs:21; any shape is admitted on both sides)
# WIRE-DATUM: none @ ExampleContracts.hs:21
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ ExampleContracts.hs:21
#   row 1: ExampleContracts.hs:27-31
#   row 2: ExampleContracts.hs:27-31
#   row 3: ExampleContracts.hs:27-29
#   row 4: ExampleContracts.hs:27-29
#   row 5: ExampleContracts.hs:30-31
#   row 6: ExampleContracts.hs:30-31
#   row 7: ExampleContracts.hs:30-31
#   row 8: ExampleContracts.hs:30-31
#   row 9: ExampleContracts.hs:30-31
#   row 10: ExampleContracts.hs:24
#!/usr/bin/env python3
"""Battery CU-134 scaffold nftMp (Wave 3d-2 open-world re-expression, FAITHFUL).

Oracle: pinned onchain/src/Plutarch/ExampleContracts.hs @ 26ff37dc.
nftMp _ ref tn _ ctx' (ExampleContracts.hs:20-22): the minting policy
succeeds iff the anchor out-ref is consumed (pguardC "UTxO not consumed"
over pany of txInfo.inputs, :27-29) and exactly one token of name tn is
minted under the own symbol (pguardC "Wrong NFT mint amount", pvalueOf
mint ownSym tn == 1, :30-31). Any non-minting purpose fails the PMinting
pmatch (:24). The redeemer is bound to _ and never read.

The artifact (open-world AdaBasic MINTING validator) states the anchor as
typed PARAMETERs AnchorTxId/AnchorIdx and the token name as PARAMETER Tok
from the --params sidecar (SUB-PARAM-1); the own policy is Ctx.Subject.
The redeemer is not read, so every fed redeemer shape is admitted on both
sides; the fed shape Constr 0 [] stands in for the ignored argument.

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
UNIT = "CU-134-plutus-scaffold"
TAG = "cu134"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
ANCHOR_TXID = bytes.fromhex("aa" * 32)
OTHER_TXID = bytes.fromhex("bb" * 32)
POL = bytes([0x05]) * 28
FOREIGN = bytes([0x06]) * 28
TOK = b"NFT1"
OTHER_TOK = b"OTHER"
WALLET = bytes.fromhex("11" * 28)
MINT_SI = C.minting_script_info(POL)
R0 = C.Constr(0, ())


def mint_of(policy, token, qty):
    return C.mint_value(policy, token, qty)


def ctx(inputs, mint, redeemer=R0, purpose=None):
    info = C.tx_info(inputs=list(inputs), mint=mint)
    si = purpose if purpose is not None else MINT_SI
    return C.script_context(info, redeemer, si)


_sidecar = os.path.join(ART, "cu134.params.json")
with open(_sidecar, "w") as _f:
    _json.dump({"AnchorTxId": ANCHOR_TXID.hex(), "AnchorIdx": 0,
                "Tok": TOK.hex()}, _f)

GOOD_MINT = mint_of(POL, TOK, 1)
cases = [
    ("acc-anchor-spent", ctx([C.tx_in(ANCHOR_TXID, 0, WALLET, 5_000_000)], GOOD_MINT), None, R0, "accept", "accept"),  # ExampleContracts.hs:27-31 anchor consumed and one token minted
    ("acc-anchor-extra-input", ctx([C.tx_in(ANCHOR_TXID, 0, WALLET, 5_000_000), C.tx_in(OTHER_TXID, 3, WALLET, 1_000_000)], GOOD_MINT), None, R0, "accept", "accept"),  # ExampleContracts.hs:27-29 pany needs only one anchor hit
    ("rej-anchor-unspent", ctx([C.tx_in(OTHER_TXID, 0, WALLET, 5_000_000)], GOOD_MINT), None, R0, "reject", "reject"),  # ExampleContracts.hs:27-29 no input carries the anchor out-ref
    ("rej-wrong-ref-index", ctx([C.tx_in(ANCHOR_TXID, 1, WALLET, 5_000_000)], GOOD_MINT), None, R0, "reject", "reject"),  # ExampleContracts.hs:27-29 same txid at index 1 is a different out-ref
    ("rej-wrong-quantity-two", ctx([C.tx_in(ANCHOR_TXID, 0, WALLET, 5_000_000)], mint_of(POL, TOK, 2)), None, R0, "reject", "reject"),  # ExampleContracts.hs:30-31 pvalueOf is 2, not 1
    ("rej-empty-mint", ctx([C.tx_in(ANCHOR_TXID, 0, WALLET, 5_000_000)], C.empty_map()), None, R0, "reject", "reject"),  # ExampleContracts.hs:30-31 empty mint reads 0, not 1
    ("rej-wrong-token", ctx([C.tx_in(ANCHOR_TXID, 0, WALLET, 5_000_000)], mint_of(POL, OTHER_TOK, 1)), None, R0, "reject", "reject"),  # ExampleContracts.hs:30-31 pvalueOf for tn is 0
    ("rej-foreign-policy", ctx([C.tx_in(ANCHOR_TXID, 0, WALLET, 5_000_000)], mint_of(FOREIGN, TOK, 1)), None, R0, "reject", "reject"),  # ExampleContracts.hs:30-31 pvalueOf under ownSym is 0
    ("rej-burn-negative", ctx([C.tx_in(ANCHOR_TXID, 0, WALLET, 5_000_000)], mint_of(POL, TOK, -1)), None, R0, "reject", "reject"),  # ExampleContracts.hs:30-31 -1 is not == 1
    ("rej-spending-purpose", ctx([C.tx_in(ANCHOR_TXID, 0, WALLET, 5_000_000)], GOOD_MINT, purpose=C.spending_script_info(ANCHOR_TXID, 0, None)), None, R0, "reject", "reject"),  # ExampleContracts.hs:24 PMinting pmatch rejects spending
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
