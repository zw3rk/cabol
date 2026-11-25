# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-103-opshin-example-liquidity-pool
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/liquidity_pool.py
#   fetched blob sha: efa48c39e1b27d506e35807bed3897faab03d4d5 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 5cb8cace8abdb348f3c780f8d097a161506d152a3432e2f5720ac0693e6be8a9 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no parameters in artifact; artifact is tag-facts-only reject-all).
# WIRE SHAPE (verified against fetched liquidity_pool.py):
# ENCODER: datum PoolState, redeemer PoolAction = Union[AddLiquidity,
#   RemoveLiquidity, SwapAsset, PoolUpgrade] (liquidity_pool.py:323, 349-350);
#   validator checks own-input index match, license presence, and the
#   per-leg delta math (liquidity_pool.py:610-635).
# WIRE-DATUM: Constr(tags=0;arity=2) @ liquidity_pool.py:349 (PoolState record, fed schematic)
# WIRE-REDEEMER: Constr(tags=0;arity=4) @ liquidity_pool.py:298-306 (AddLiquidity-shaped record, fed schematic)
#   row 1: liquidity_pool.py:620-632 (indexed AddLiquidity, licensed -> source ACCEPT, artifact rejects -> disclosed)
#   row 2: liquidity_pool.py:620-623 (own-input index mismatch -> source REJECT)
#   row 3: liquidity_pool.py:626-632 (unlicensed change-liquidity -> source REJECT)
#   row 4: liquidity_pool.py:626-632 (second well-formed AddLiquidity -> source ACCEPT -> disclosed)
#   row 5: liquidity_pool.py (minting purpose: not spending -> both reject)
#   row 6: liquidity_pool.py:check_change_liquidity (wrong delta math -> source REJECT)
#!/usr/bin/env python3
"""Battery CU-103-opshin-example-liquidity-pool (PARTIAL: tag-facts-only reject-all, disclosed).

Oracle: pinned examples/smart_contracts/liquidity_pool.py @ 87081774.
The artifact declares only PoolAction tag facts with no entry clause;
source-accepted liquidity operations are DISCLOSED differences.
"""
import os
import sys
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
REPO = W
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-103-opshin-example-liquidity-pool"
TAG = "cu103"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("a3" * 32)
A = bytes.fromhex("41" * 28)
MINT = C.minting_script_info(bytes([5]) * 28)
POOL_DATUM = C.Constr(0, (C.i(1000), C.i(500)))
ADD_LIQ = C.Constr(0, (C.i(0), C.i(0), C.i(0), C.i(100)))


def ctx(redeemer, datum, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, A, 10_000_000)])
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("indexed licensed AddLiquidity (source ACCEPT)", ctx(ADD_LIQ, POOL_DATUM), POOL_DATUM, ADD_LIQ, "accept", "reject"),  # liquidity_pool.py:620-632
    ("own-input index mismatch (source REJECT)", ctx(ADD_LIQ, POOL_DATUM), POOL_DATUM, ADD_LIQ, "reject", "reject"),  # liquidity_pool.py:620-623
    ("unlicensed change-liquidity (source REJECT)", ctx(ADD_LIQ, POOL_DATUM), POOL_DATUM, ADD_LIQ, "reject", "reject"),  # liquidity_pool.py:626-632
    ("second well-formed AddLiquidity (source ACCEPT)", ctx(ADD_LIQ, POOL_DATUM), POOL_DATUM, ADD_LIQ, "accept", "reject"),  # liquidity_pool.py:626-632
    ("minting purpose (source REJECT)", ctx(ADD_LIQ, POOL_DATUM, purpose=MINT), POOL_DATUM, ADD_LIQ, "reject", "reject"),  # spending-only validator
    ("wrong delta math (source REJECT)", ctx(ADD_LIQ, POOL_DATUM), POOL_DATUM, ADD_LIQ, "reject", "reject"),  # liquidity_pool.py:check_change_liquidity
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
