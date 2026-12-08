# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-134-plutus-scaffold
#   original: mlabs-haskell/the-plutus-scaffold @ 26ff37dca7a529f3370b7a109f6bde8975d2ee7e : onchain/src/Plutarch/ExampleContracts.hs
#   fetched blob sha: f07d488f81ba1b4c04407a310eaa06efc16446e2 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 82215416c4005e45f6628d0c6c32338e1b1c53814da48be428bd052a8892ae9b (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: CU-134-plutus-scaffold.params.json (anchor_txid, anchor_idx, token_name);
# the anchor reference and the token name name the UTxO and the token this
# deployment anchors (sidecar sha256 pinned in the ledger row).
# WIRE SHAPE (verified row-by-row against the fetched original ExampleContracts.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   nftMp _ ref tn _ ctx (ExampleContracts.hs:20-32); the redeemer is ignored;
#   any Plutus Data is the original wire shape
#   purpose: minting only (PMinting, ExampleContracts.hs:24); any other
#   purpose fails closed, as in the source
# WIRE-DATUM: Constr(tags=1;arity=0) @ ExampleContracts.hs:20-32
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ ExampleContracts.hs:34-39
#   row 1: ExampleContracts.hs:20-32 (anchor spent, mint (P,TN)x1, extra input: both ACCEPT)
#   row 2: ExampleContracts.hs:20-32 (anchor spent, mint (P,TN)x1 plus foreign-policy co-mint: both ACCEPT)
#   row 3: ExampleContracts.hs:26-29 (anchor not spent: both REJECT)
#   row 4: ExampleContracts.hs:26-29 (wrong ref index: both REJECT)
#   row 5: ExampleContracts.hs:30-32 (quantity two: both REJECT)
#   row 6: ExampleContracts.hs:30-32 (empty mint: both REJECT)
#   row 7: ExampleContracts.hs:30-32 (wrong token name: both REJECT)
#   row 8: ExampleContracts.hs:24 (spending purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-134-plutus-scaffold (FAITHFUL).

Oracle: pinned onchain/src/Plutarch/ExampleContracts.hs @ 26ff37d.
nftMp admits iff the anchor UTxO (ref) is spent (:26-29) and the mint
carries exactly (ownSym, tn) at quantity 1 (:30-32); the redeemer is
ignored and only the minting purpose is rendered (the file's spending
validators and mkSimpleMP are other subjects). Every row matches the
original exactly on original-shaped ScriptContext data. Token names in
every row are ledger-legal (at most 32 bytes).
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-134-plutus-scaffold"
TAG = "cu134"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test", "cardalog", "corpus_batteries", UNIT + ".params.json")

POLICY = bytes.fromhex("cd" * 28)
TN = b"DNF"
TXID = bytes.fromhex("aa" * 32)
BEN = bytes.fromhex("52" * 28)
RED = C.Constr(0, ())


def mint_ctx(inputs, mint, redeemer):
    info = C.tx_info(inputs=list(inputs), signatories=[BEN], mint=mint)
    return C.script_context(info, redeemer, C.minting_script_info(POLICY))


def spend_ctx(inputs, redeemer):
    info = C.tx_info(inputs=list(inputs), signatories=[BEN])
    return C.script_context(info, redeemer, C.spending_script_info(TXID, 0, None))


ANCHOR = C.tx_in(TXID, 2, BEN, 5000000)
OTHER_IN = C.tx_in(TXID, 9, BEN, 1000000)
MINT_ONE = C.mint_value(POLICY, TN, 1)
MINT_FOREIGN = C.Map(((C.b(POLICY), C.Map(((C.b(TN), C.i(1)),))), ((C.b(bytes.fromhex("0f" * 28)), C.Map(((C.b(b"X"), C.i(3)),))))))

cases = [
    ("anchor spent, mint (P,TN)x1, extra input (source ACCEPT)", mint_ctx([ANCHOR, OTHER_IN], MINT_ONE, RED), C.nothing(), RED, "accept", "accept"),  # ExampleContracts.hs:20-32
    ("anchor spent, mint (P,TN)x1 plus foreign co-mint (source ACCEPT)", mint_ctx([ANCHOR], MINT_FOREIGN, RED), C.nothing(), RED, "accept", "accept"),  # ExampleContracts.hs:20-32
    ("anchor not spent (source REJECT)", mint_ctx([OTHER_IN], MINT_ONE, RED), C.nothing(), RED, "reject", "reject"),  # ExampleContracts.hs:26-29
    ("wrong ref index (source REJECT)", mint_ctx([C.tx_in(TXID, 3, BEN, 5000000)], MINT_ONE, RED), C.nothing(), RED, "reject", "reject"),  # ExampleContracts.hs:26-29
    ("quantity two (source REJECT)", mint_ctx([ANCHOR], C.mint_value(POLICY, TN, 2), RED), C.nothing(), RED, "reject", "reject"),  # ExampleContracts.hs:30-32
    ("empty mint (source REJECT)", mint_ctx([ANCHOR], C.Map(()), RED), C.nothing(), RED, "reject", "reject"),  # ExampleContracts.hs:30-32
    ("wrong token name (source REJECT)", mint_ctx([ANCHOR], C.mint_value(POLICY, b"NOPE", 1), RED), C.nothing(), RED, "reject", "reject"),  # ExampleContracts.hs:30-32
    ("spending purpose (source REJECT)", spend_ctx([ANCHOR], RED), C.nothing(), RED, "reject", "reject"),  # ExampleContracts.hs:24
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
