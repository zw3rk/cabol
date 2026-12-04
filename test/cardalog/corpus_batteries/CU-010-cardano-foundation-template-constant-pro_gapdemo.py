# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-010-cardano-foundation-template-constant-pro
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : constant-product-amm/fullstack/scalus/AmmValidator.scala
#   fetched blob sha: 93b22f48bcba20f9636cbe3a1e5e8ccb5a4199ea (origin: github; bytes fetched at the pinned commit)
#   source sha256: 9ba46ada5205af7ad6c2ccbd32b5e6974009a2b45ffce174514113d099b7320d (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (AmmParams are source-level config; the repo artifact is
# reject-all with no call site; nothing instantiated). Battery SRC = repo.
# WIRE SHAPE (verified row-by-row against the fetched original AmmValidator.scala):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: case class AmmDatum(r0: BigInt, r1: BigInt, lpSupply: BigInt) = Constr 0 [int, int, int] (AmmValidator.scala:22-27)
#   redeemer: enum AmmRedeemer: Deposit(x0, x1) = Constr 0 [int, int]; Redeem(lp) = Constr 1 [int];
#     Swap(t0In: Boolean, amountIn, minAmountOut) = Constr 2 [bool, int, int] (AmmValidator.scala:36-39)
#   accept rules: Deposit (handleDeposit :126-152: positive, ratio, min, datum transition, reserves),
#     Redeem (handleRedeem :154-176), Swap (handleSwap :178-208: fee, formula, slippage, invariant)
# WIRE-DATUM: Constr 0 [int, int, int] @ AmmValidator.scala:22-27
# WIRE-REDEEMER: Constr 0 [int, int] | Constr 1 [int] | Constr 2 [bool, int, int] @ AmmValidator.scala:36-39
#   row 1: AmmValidator.scala:126-152 (valid Deposit: source ACCEPT; artifact REJECT: disclosed)
#   row 2: AmmValidator.scala:154-176 (valid Redeem: source ACCEPT; artifact REJECT: disclosed)
#   row 3: AmmValidator.scala:178-208 (valid Swap: source ACCEPT; artifact REJECT: disclosed)
#   row 4: AmmValidator.scala:203-204 (Swap violating slippage: both REJECT)
#   row 5: AmmValidator.scala:66-86 (minting endpoint: not this spending entry; both REJECT)
#!/usr/bin/env python3
"""Battery CU-010-cardano-foundation-template-constant-pro (RECORDED GAP).

Oracle: pinned constant-product-amm AmmValidator.scala @ cbc86fc5 (fetched
9ba46ada... bytes). Deposit/Redeem/Swap spends are validated against
reserve ratios, LP math and the k-invariant (AmmValidator.scala:126-208);
the minting endpoint checks the LP delta (lines 66-86).

The repo artifact is whole-policy reject-all (CLG-17 rung b): every
context rejects. Pilot "missing" claims re-verified this lane: the
minting_script head constructor EXISTS now, but the spending legs still
need value traversal, input/output scans and integer sqrt/division
(probe-cap-int-sqrt; value/input/output relations exist but the
sqrt-guarded initial-mint and ratio legs do not compose without them) --
no honest expressible subset beyond reject-all (a shell would fail open on
pool drainage, AmmValidator.scala:113-115). All source-accept rows
DISCLOSED.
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
UNIT = "CU-010-cardano-foundation-template-constant-pro"
TAG = "cu010"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
DATUM = C.Constr(0, (C.i(100), C.i(100), C.i(10)))
DEPOSIT = C.Constr(0, (C.i(10), C.i(10)))
REDEEM = C.Constr(1, (C.i(5),))
SWAP = C.Constr(2, (C.boolean(True), C.i(10), C.i(9)))


def ctx(datum=DATUM, redeemer=DEPOSIT, purpose=None):
    info = C.tx_info(tx_id=TXID)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("valid Deposit (source ACCEPT; artifact REJECT: disclosed)", ctx(), DATUM, DEPOSIT, "accept", "reject"),  # AmmValidator.scala:126-152
    ("valid Redeem (source ACCEPT; artifact REJECT: disclosed)", ctx(redeemer=REDEEM), DATUM, REDEEM, "accept", "reject"),  # AmmValidator.scala:154-176
    ("valid Swap (source ACCEPT; artifact REJECT: disclosed)", ctx(redeemer=SWAP), DATUM, SWAP, "accept", "reject"),  # AmmValidator.scala:178-208
    ("Swap violating slippage (both REJECT)", ctx(redeemer=C.Constr(2, (C.boolean(True), C.i(10), C.i(1000)))), DATUM, C.Constr(2, (C.boolean(True), C.i(10), C.i(1000))), "reject", "reject"),  # AmmValidator.scala:203-204
    ("minting endpoint (both REJECT)", ctx(purpose=MINT), DATUM, DEPOSIT, "reject", "reject"),  # AmmValidator.scala:66-86
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
