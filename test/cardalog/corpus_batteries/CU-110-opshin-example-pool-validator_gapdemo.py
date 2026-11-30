# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-110-opshin-example-pool-validator
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/pool_validator.py
#   fetched blob sha: 356ca98b1f4995a9779964f18fc0d85e1e3d3fef (origin: github; bytes fetched at the pinned commit)
#   source sha256: 8fa5826aaffb55c75c89bab3c638e48bc0a1c06047630914099054bfe62241c7 (== SOURCE.md cardalog pin and fetch manifest row)
# WIRE SHAPE (verified row-by-row against the fetched original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: 6-tuple (token_a, token_b, pool_nft, lp_token, minted_lp_tokens, swap_fee)
#     (pool_validator.py:68-71); each AssetClass = Constr 0 [PolicyId, TokenName] (:6-10)
#   redeemer: plain integer DexRedeemerSwap = 0, DexRedeemerDepositLiquidity = 1,
#     DexRedeemerWithdrawLiquidity = 2 (pool_validator.py:13-15, read at :67)
#   accept rules: Swap: continuity + new_minted_lp == 0 + check_swap fee inequality
#     (:120-121, :39-48); Deposit: accumulator continuity + new_minted_lp > 0 + k bound
#     (:108-112); Withdraw: continuity + new_minted_lp < 0 + k bound (:113-118).
# WIRE-DATUM: Constr:0:6 (pool 6-tuple) @ pool_validator.py:68-71
# WIRE-REDEEMER: int (0/1/2) @ pool_validator.py:13-15
#   row 1: pool_validator.py:120-121 (fee-checked swap: ACCEPT)
#   row 2: pool_validator.py:108-112 (LP deposit: ACCEPT)
#   row 3: pool_validator.py:113-118 (LP withdrawal: ACCEPT)
#   row 4: pool_validator.py:129-130 (unknown redeemer 7: REJECT)
#   row 5: pool_validator.py:59-65 (minting purpose: REJECT)
#!/usr/bin/env python3
"""Battery CU-110-opshin-example-pool-validator (RECORDED-GAP: reject-all artifact).

Oracle: pinned original examples/smart_contracts/pool_validator.py @ 87081774 (fetched
8fa5826a... bytes). The spending validator accepts fee-checked swaps, LP deposits, and LP
withdrawals (:107-130). Output/value/datum reads exist on this surface now, but the
plain-integer redeemer dispatch (no integer redeemer accessor), the mint-triple binding under
computed token names, and the CPMM/fee multiplication (no int_mul) have no spelling, so the
artifact (CLG-17 rung b) rejects everything: rows 1-3 are DISCLOSED source ACCEPTs, rows 4-5
matched rejects. Dual-verdict rows.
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
UNIT_NAME = "CU-110-opshin-example-pool-validator"
TAG = "cu110"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT_NAME, UNIT_NAME + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT_NAME)

PA = bytes([10]) * 28
PB = bytes([11]) * 28
PN = bytes([12]) * 28
PL = bytes([13]) * 28
TXID = bytes.fromhex("aa" * 32)
H = bytes.fromhex("11" * 28)
def AC(sym, name):
    return C.Constr(0, (C.b(sym), C.b(name)))
DAT = C.Constr(0, (AC(PA, b"A"), AC(PB, b"B"), AC(PN, b"NFT"), C.b(PL), C.i(100), C.i(30)))
def ctx(redeemer, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, H, 5_000_000)])
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, DAT)
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([5]) * 28)
cases = [
    ("fee-checked swap (source ACCEPT; artifact REJECT: disclosed gap)", ctx(C.i(0)), DAT, C.i(0), "accept", "reject"),  # pool_validator.py:120-121
    ("LP deposit (source ACCEPT; artifact REJECT: disclosed gap)", ctx(C.i(1)), DAT, C.i(1), "accept", "reject"),  # pool_validator.py:108-112
    ("LP withdrawal (source ACCEPT; artifact REJECT: disclosed gap)", ctx(C.i(2)), DAT, C.i(2), "accept", "reject"),  # pool_validator.py:113-118
    ("unknown redeemer 7 (source REJECT; artifact REJECT)", ctx(C.i(7)), DAT, C.i(7), "reject", "reject"),  # pool_validator.py:129-130
    ("minting purpose (source REJECT; artifact REJECT)", ctx(C.i(0), purpose=MINT), DAT, C.i(0), "reject", "reject"),  # pool_validator.py:59-65

]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT_NAME, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT_NAME, cases, arts))
