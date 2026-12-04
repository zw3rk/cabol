# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-153-plutus-apps-use-case-uniswap
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Uniswap/OnChain.hs
#   fetched blob sha: 6e11f0848b35a89acfa27d33ba43636738dac356 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 4a4094f84f27b44395e676acb385c078f92c37312d79d3721229e04be26df6b2 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: params us/c/tn have no locked construct; datum relocation
# declined; no deployment relations, no literals fabricated (CLG-19.3).
# Battery SRC = batch copy (rewrite-CU-153-...clog, reported): fail-closed
# port, 6 loud-empty carriers (fee math, sqrt, concat, list algebra gapped).
# WIRE SHAPE (verified row-by-row against the fetched originals):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: UniswapDatum = Factory [LiquidityPool] (tag 0) | Pool LiquidityPool (Amount Liquidity) (tag 1);
#     LiquidityPool = Constr 0 [Coin, Coin]; Coin = AssetClass = Constr 0 [bytes, bytes] (Types.hs:112-141)
#   redeemer: UniswapAction = Create LiquidityPool (0) | Close (1) | Swap (2) | Remove (3) | Add (4) (Types.hs:126-134)
#   accept rules: validateSwap/validateCreate/validateCloseFactory/... (OnChain.hs:45,98,141,176)
# WIRE-DATUM: Constr 0 [list] | Constr 1 [Constr 0 [coin, coin], int] @ Types.hs:136-141
# WIRE-REDEEMER: Constr 0..4 @ Types.hs:126-134
#   row 1: OnChain.hs:98-130 (valid Create: source ACCEPT; artifact REJECT: disclosed)
#   row 2: OnChain.hs:45-84 (valid Swap: source ACCEPT; artifact REJECT: disclosed)
#   row 3: OnChain.hs:141+ (Close non-unity input: both REJECT)
#   row 4: OnChain.hs header (minting half validateLiquidityMinting: both REJECT on spending entry)
#!/usr/bin/env python3
"""Battery CU-153-plutus-apps-use-case-uniswap (RECORDED GAP).

Oracle: pinned Uniswap/OnChain.hs + Types.hs @ dbafa0ff (fetched
4a4094f8... bytes). Create seeds a pool with as-computed liquidity,
Swap checks the fee inequality with pool-state tokens present in
input/output, Close unwraps; the minting half validates liquidity minting
(OnChain.hs:306-318).

The batch rewrite is a fail-closed port (liquidity math needs mul/div and
roots, lp-name derivation needs concat, coin-list algebra is missing:
probe-cap-int-mul, probe-cap-int-sqrt, probe-cap-bytes-concat).
Source-accept rows DISCLOSED.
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
UNIT = "CU-153-plutus-apps-use-case-uniswap"
TAG = "cu153"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)


def coin(cs, tn):
    return C.Constr(0, (C.b(cs), C.b(tn)))


def lp(a, b):
    return C.Constr(0, (coin(*a), coin(*b)))


LP = lp((b"csA", b"tnA"), (b"csB", b"tnB"))
FACTORY = C.Constr(0, (C.List((LP,)),))
POOL = C.Constr(1, (LP, C.i(1000)))
CREATE = C.Constr(0, (LP,))
CLOSE = C.Constr(1, ())
SWAP = C.Constr(2, ())


def ctx(datum=FACTORY, redeemer=CREATE, purpose=None):
    info = C.tx_info(tx_id=TXID)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("valid Create (source ACCEPT; artifact REJECT: disclosed)", ctx(), FACTORY, CREATE, "accept", "reject"),  # OnChain.hs:98-130
    ("valid Swap (source ACCEPT; artifact REJECT: disclosed)", ctx(datum=POOL, redeemer=SWAP), POOL, SWAP, "accept", "reject"),  # OnChain.hs:45-84
    ("Close non-unity input (both REJECT)", ctx(datum=POOL, redeemer=CLOSE), POOL, CLOSE, "reject", "reject"),  # OnChain.hs:141+
    ("minting half on spending entry (both REJECT)", ctx(purpose=MINT), FACTORY, CREATE, "reject", "reject"),  # OnChain.hs:306-318
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
