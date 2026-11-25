# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-134-plutus-scaffold
#   original: mlabs-haskell/the-plutus-scaffold @ 26ff37dca7a529f3370b7a109f6bde8975d2ee7e : onchain/src/Plutarch/ExampleContracts.hs
#   fetched blob sha: f07d488f81ba1b4c04407a310eaa06efc16446e2 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 82215416c4005e45f6628d0c6c32338e1b1c53814da48be428bd052a8892ae9b (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: nftMp params (ref, tn) ignored-underscore with no call site;
# no deployment relations, no literals fabricated (CLG-19.3). Battery
# SRC = repo (subject rendered: nftMp minting; alwaysSucceeds/mkSimpleMP/
# mkPasswordValidator disclosed dropped alternatives).
# WIRE SHAPE (verified row-by-row against the fetched original ExampleContracts.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (minting policy; nftMp ignores its datum: ExampleContracts.hs:21-22)
#   redeemer: PMintRedeemer = PMintTokens (Constr 0 []) | PBurnTokens (Constr 1 [])
#     (ExampleContracts.hs:34-39, PlutusTypeData declaration order)
#   accept rules (nftMp, :21-32): some input's outRef == ref param && pvalueOf(mint, ownSym, tn) == 1
# WIRE-DATUM: none @ ExampleContracts.hs:21-22
# WIRE-REDEEMER: Constr 0 [] | Constr 1 [] @ ExampleContracts.hs:34-39
#   row 1: ExampleContracts.hs:21-32 (ref present + qty 1 MintTokens: source ACCEPT; artifact REJECT: disclosed)
#   row 2: ExampleContracts.hs:41-59 (BurnTokens qty -1 with ref: source ACCEPT; artifact REJECT: disclosed)
#   row 3: ExampleContracts.hs:27-29 (ref absent: both REJECT)
#   row 4: ExampleContracts.hs:30-31 (wrong qty: both REJECT)
#   row 5: ExampleContracts.hs:66-85 (password leg is a dropped alternative: both REJECT on nftMp entry)
#!/usr/bin/env python3
"""Battery CU-134-plutus-scaffold (RECORDED GAP).

Oracle: pinned onchain/src/Plutarch/ExampleContracts.hs @ 26ff37dc
(fetched 82215416... bytes), subject nftMp (ExampleContracts.hs:20-32): a
minting policy accepting iff some input's outRef equals the ref parameter
and exactly 1 nft token mints under the own symbol.

The repo artifact is whole-policy reject-all. Pilot claims re-verified:
input reads (input_at_ref, tx_info_inputs) and mint reads (tx_mint,
mint_currency_lookup) EXIST now, but the legs still need the ref/outref
and tn/token-name identities to key those reads (deployment-applied
params barred from every carrier: FAM-2/CLG-19.3/CLG-10) -- so no honest
leg can be added (identity-free shells accept any ref/qty). Source-accept
rows DISCLOSED.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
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
UNIT = "CU-134-plutus-scaffold"
TAG = "cu134"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
OWN = bytes.fromhex("11" * 28)
REF_TX = bytes.fromhex("bb" * 32)
MINT_TOKENS = C.Constr(0, ())
BURN_TOKENS = C.Constr(1, ())


def mint_ctx(mint, inputs=(), redeemer=MINT_TOKENS):
    info = C.tx_info(tx_id=TXID, mint=mint, inputs=list(inputs))
    return C.script_context(info, redeemer, C.minting_script_info(OWN))


REF_IN = C.tx_in(REF_TX, 0, bytes.fromhex("cc" * 28), 2_000_000)
OTHER_IN = C.tx_in(bytes.fromhex("dd" * 32), 0, bytes.fromhex("cc" * 28), 2_000_000)

cases = [
    ("ref present qty 1 MintTokens (source ACCEPT; artifact REJECT: disclosed)", mint_ctx(C.mint_value(OWN, b"nft", 1), (OTHER_IN, REF_IN)), None, MINT_TOKENS, "accept", "reject"),  # ExampleContracts.hs:21-32
    ("ref present qty -1 BurnTokens (source ACCEPT; artifact REJECT: disclosed)", mint_ctx(C.mint_value(OWN, b"nft", -1), (REF_IN,), BURN_TOKENS), None, BURN_TOKENS, "accept", "reject"),  # ExampleContracts.hs:41-59
    ("ref absent (both REJECT)", mint_ctx(C.mint_value(OWN, b"nft", 1), (OTHER_IN,)), None, MINT_TOKENS, "reject", "reject"),  # ExampleContracts.hs:27-29
    ("wrong qty (both REJECT)", mint_ctx(C.mint_value(OWN, b"nft", 2), (REF_IN,)), None, MINT_TOKENS, "reject", "reject"),  # ExampleContracts.hs:30-31
    ("spending purpose on minting entry (both REJECT)", C.script_context(C.tx_info(tx_id=TXID), MINT_TOKENS, C.spending_script_info(TXID, 0, None)), None, MINT_TOKENS, "reject", "reject"),  # ExampleContracts.hs:20-32
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
