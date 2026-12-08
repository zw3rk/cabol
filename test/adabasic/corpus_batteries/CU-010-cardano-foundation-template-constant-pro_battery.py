# PROVENANCE (Wave 3a, open-world re-expression; mechanically checked):
#   unit: CU-010-cardano-foundation-template-constant-pro
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : constant-product-amm/fullstack/scalus/AmmValidator.scala
#   fetched blob sha: 93b22f48bcba20f9636cbe3a1e5e8ccb5a4199ea (origin: github; bytes fetched at the pinned commit)
#   source sha256: 9ba46ada5205af7ad6c2ccbd32b5e6974009a2b45ffce174514113d099b7320d (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# AmmValidator.scala; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: AmmValidator.scala:22-27 KIND case class AmmDatum(r0, r1, lpSupply) (Constr 0 arity 3)
#   redeemer: AmmValidator.scala:36-39 KIND enum AmmRedeemer = Deposit(x0, x1) (Constr 0 arity 2) | Redeem(lp) (Constr 1 arity 1) | Swap(t0In, amountIn, minAmountOut) (Constr 2 arity 3)
# WIRE-DATUM: Constr(tags=0;arity=3)|none @ AmmValidator.scala:22-27
# WIRE-REDEEMER: Constr(tags=0;arity=0|2)|Constr(tags=1;arity=1)|Constr(tags=2;arity=3) @ AmmValidator.scala:36-39
#   row 1: AmmValidator.scala:22-27
#   row 2: AmmValidator.scala:138
#   row 3: AmmValidator.scala:133
#   row 4: AmmValidator.scala:146-151
#   row 5: AmmValidator.scala:136
#   row 6: AmmValidator.scala:136
#   row 7: AmmValidator.scala:136
#   row 8: AmmValidator.scala:136
#   row 9: AmmValidator.scala:36-39
#   row 10: AmmValidator.scala:165
#   row 11: AmmValidator.scala:164
#   row 12: AmmValidator.scala:170-175
#   row 13: AmmValidator.scala:178-208
#   row 14: AmmValidator.scala:199-201
#   row 15: AmmValidator.scala:203
#   row 16: AmmValidator.scala:203
#   row 17: AmmValidator.scala:206-207
#   row 18: AmmValidator.scala:191
#   row 19: AmmValidator.scala:116-119
#   row 20: AmmValidator.scala:120-123
#   row 21: AmmValidator.scala:62
#   row 22: AmmValidator.scala:61
#   row 23: AmmValidator.scala:54
#   row 24: AmmValidator.scala:100
#   row 25: AmmValidator.scala:66-86
#   row 26: AmmValidator.scala:85
#   row 27: AmmValidator.scala:74-76
#   row 28: AmmValidator.scala:78
#   row 29: AmmValidator.scala:60-63
#   row 30: AmmValidator.scala:81-84
#!/usr/bin/env python3
"""Battery CU-010 constant-product AMM (Wave 3c-2 open-world re-expression, FAITHFUL).

Oracle: pinned original AmmValidator.scala @ cbc86fc5, a
DataParameterizedValidator with an LP mint leg (:66-86) and a spend leg
(:87-124). Instance: AmmParams t0 = (0xa1*28, "tok0"), t1 = (0xb2*28,
"tok1"), fee 997/1000, delivered as the six typed PARAMETERs of the
artifact through the --params sidecar generated here at runtime. The
spend leg reads the script-info datum (:100), requires exactly one
continuing pool output at the own address with an inline AmmDatum
(:57-63, :101-102), applies the leg's arithmetic (:126-208) and binds the
datum reserves to the output's token quantities (:116-123). Expected
datums below are computed with the original's integer formulas
(floor division on non-negative operands, Math.sqrt as the floor square
root, :136-141, :167-168, :197-201).

The minting-purpose rows run the same contexts through the LP mint leg
(:66-86) hosted as a CASE MINTING arm: the pool input is located by its
script credential, both pool datums are read, and the LP delta must
equal the amount minted under the pool policy. Every mint row matches
(orig == art). The first-deposit LP amount `Math.sqrt` is taken as the
floor square root.
"""
import json
import math
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-010-cardano-foundation-template-constant-pro"
TAG = "cu010"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

POOL = bytes.fromhex("10" * 28)
PA = bytes.fromhex("a1" * 28)
PB = bytes.fromhex("b2" * 28)
NA = b"tok0"
NB = b"tok1"
FEE_N, FEE_D = 997, 1000
TXID = bytes.fromhex("10" * 32)

os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu010.params.json")
with open(_sidecar, "w") as _f:
    json.dump({"T0Policy": PA.hex(), "T0Name": NA.hex(), "T1Policy": PB.hex(),
               "T1Name": NB.hex(), "FeeNumerator": FEE_N, "FeeDenominator": FEE_D}, _f)

MINTING = C.minting_script_info(POOL)


def addr():
    return C.Constr(0, (C.Constr(1, (C.b(POOL),)), C.nothing()))


def value(r0, r1, lovelace=3_000_000):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    entries = sorted([(PA, NA, r0), (PB, NB, r1)])
    for pol, name, q in entries:
        pairs.append((C.b(pol), C.Map(((C.b(name), C.i(q)),))))
    return C.Map(tuple(pairs))


def datum(r0, r1, lp):
    return C.Constr(0, (C.i(r0), C.i(r1), C.i(lp)))


def out(dat, r0, r1, kind="inline", address=None):
    if dat is None:
        od = C.Constr(0, ())
    elif kind == "hash":
        od = C.Constr(1, (C.b(bytes(32)),))
    else:
        od = C.Constr(2, (dat,))
    return C.Constr(0, (address if address is not None else addr(), value(r0, r1), od, C.nothing()))


def pool_in(dat, r0, r1):
    return C.Constr(0, (C.tx_out_ref(TXID, 0), out(dat, r0, r1)))


def key_input():
    return C.Constr(0, (C.tx_out_ref(bytes([9]) * 32, 0), C.Constr(0, (
        C.ledger_address(bytes([7]) * 28),
        C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(1_000_000)),))),)),
        C.Constr(0, ()), C.nothing()))))


def mint_entries(pairs):
    return C.Map(((C.b(POOL), C.Map(tuple(pairs))),))


def ctx(redeemer, dat, r0, r1, outputs, purpose=None, mint=None, inputs=None):
    info = C.tx_info(inputs=list(inputs) if inputs is not None else [pool_in(dat, r0, r1)], outputs=list(outputs),
                     mint=mint if mint is not None else C.empty_map())
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, dat)
    return C.script_context(info, redeemer, si)


DEP = lambda x0, x1: C.Constr(0, (C.i(x0), C.i(x1)))
RED = lambda lp: C.Constr(1, (C.i(lp),))
SWAP = lambda z, a, m: C.Constr(2, (C.boolean(z), C.i(a), C.i(m)))
UNIT_R = C.Constr(0, ())

# Reference arithmetic of the original (AmmValidator.scala:136-141, :167-168, :197-201).
R0, R1, LP = 1000, 2000, 1414
D0 = datum(R0, R1, LP)
lp0 = 100 * LP // R0
lp1 = 200 * LP // R1
DEP_LP = min(lp0, lp1)
OUT0 = 141 * R0 // LP
OUT1 = 141 * R1 // LP
DX = 100 * FEE_N
SW_OUT = R1 * DX // (R0 * FEE_D + DX)
SW_OUT_B = R0 * DX // (R1 * FEE_D + DX)
E = datum(0, 0, 0)

cases = [
    ("deposit 100/200 into a funded pool", ctx(DEP(100, 200), D0, R0, R1, [out(datum(R0 + 100, R1 + 200, LP + DEP_LP), R0 + 100, R1 + 200)]), D0, DEP(100, 200), "accept", "accept"),  # AmmValidator.scala:22-27 AmmDatum decodes, :126-152 deposit checks hold
    ("deposit with a ratio mismatch", ctx(DEP(100, 201), D0, R0, R1, [out(datum(R0 + 100, R1 + 201, LP + DEP_LP), R0 + 100, R1 + 201)]), D0, DEP(100, 201), "reject", "reject"),  # AmmValidator.scala:138 ratio mismatch
    ("deposit with a zero amount", ctx(DEP(0, 200), D0, R0, R1, [out(datum(R0, R1 + 200, LP), R0, R1 + 200)]), D0, DEP(0, 200), "reject", "reject"),  # AmmValidator.scala:133 amounts must be positive
    ("deposit with one LP too many in the datum", ctx(DEP(100, 200), D0, R0, R1, [out(datum(R0 + 100, R1 + 200, LP + DEP_LP + 1), R0 + 100, R1 + 200)]), D0, DEP(100, 200), "reject", "reject"),  # AmmValidator.scala:146-151 output datum mismatch
    ("first deposit into an empty pool, exact root", ctx(DEP(1000, 4000), E, 0, 0, [out(datum(1000, 4000, 2000), 1000, 4000)]), E, DEP(1000, 4000), "accept", "accept"),  # AmmValidator.scala:136 Math.sqrt(x0 * x1) = 2000
    ("first deposit, root floors (3, 5 -> 3)", ctx(DEP(3, 5), E, 0, 0, [out(datum(3, 5, 3), 3, 5)]), E, DEP(3, 5), "accept", "accept"),  # AmmValidator.scala:136 floor square root of 15
    ("first deposit, LP one above the root", ctx(DEP(3, 5), E, 0, 0, [out(datum(3, 5, 4), 3, 5)]), E, DEP(3, 5), "reject", "reject"),  # AmmValidator.scala:136,151 lpSupply must equal sqrt
    ("first deposit, LP one below the root", ctx(DEP(4, 4), E, 0, 0, [out(datum(4, 4, 3), 4, 4)]), E, DEP(4, 4), "reject", "reject"),  # AmmValidator.scala:136,151 lpSupply must equal sqrt
    ("redeem 141 LP", ctx(RED(141), D0, R0, R1, [out(datum(R0 - OUT0, R1 - OUT1, LP - 141), R0 - OUT0, R1 - OUT1)]), D0, RED(141), "accept", "accept"),  # AmmValidator.scala:36-39 Redeem decodes, :154-176 redeem checks hold
    ("redeem more than the supply", ctx(RED(LP + 1), D0, R0, R1, [out(datum(0, 0, 0), 0, 0)]), D0, RED(LP + 1), "reject", "reject"),  # AmmValidator.scala:165 LP exceeds supply
    ("redeem zero LP", ctx(RED(0), D0, R0, R1, [out(D0, R0, R1)]), D0, RED(0), "reject", "reject"),  # AmmValidator.scala:164 LP must be positive
    ("redeem with a wrong output datum", ctx(RED(141), D0, R0, R1, [out(datum(R0 - OUT0, R1 - OUT1 + 1, LP - 141), R0 - OUT0, R1 - OUT1 + 1)]), D0, RED(141), "reject", "reject"),  # AmmValidator.scala:170-175 output datum mismatch
    ("swap token0 in, 100", ctx(SWAP(True, 100, 0), D0, R0, R1, [out(datum(R0 + 100, R1 - SW_OUT, LP), R0 + 100, R1 - SW_OUT)]), D0, SWAP(True, 100, 0), "accept", "accept"),  # AmmValidator.scala:178-208 swap checks hold, :197-198 token0 in
    ("swap token1 in, 100", ctx(SWAP(False, 100, 0), D0, R0, R1, [out(datum(R0 - SW_OUT_B, R1 + 100, LP), R0 - SW_OUT_B, R1 + 100)]), D0, SWAP(False, 100, 0), "accept", "accept"),  # AmmValidator.scala:199-201 token1 in
    ("swap slippage exceeded", ctx(SWAP(True, 100, SW_OUT + 1), D0, R0, R1, [out(datum(R0 + 100, R1 - SW_OUT, LP), R0 + 100, R1 - SW_OUT)]), D0, SWAP(True, 100, SW_OUT + 1), "reject", "reject"),  # AmmValidator.scala:203 slippage exceeded
    ("swap minOut exactly the output", ctx(SWAP(True, 100, SW_OUT), D0, R0, R1, [out(datum(R0 + 100, R1 - SW_OUT, LP), R0 + 100, R1 - SW_OUT)]), D0, SWAP(True, 100, SW_OUT), "accept", "accept"),  # AmmValidator.scala:203 amountOut >= minAmountOut
    ("swap with a wrong output datum", ctx(SWAP(True, 100, 0), D0, R0, R1, [out(datum(R0 + 100, R1 - SW_OUT + 1, LP), R0 + 100, R1 - SW_OUT + 1)]), D0, SWAP(True, 100, 0), "reject", "reject"),  # AmmValidator.scala:206-207 output datum mismatch
    ("swap with amountIn zero", ctx(SWAP(True, 0, 0), D0, R0, R1, [out(D0, R0, R1)]), D0, SWAP(True, 0, 0), "reject", "reject"),  # AmmValidator.scala:191 amountIn must be positive
    ("pool output holds less token0 than the datum", ctx(SWAP(True, 100, 0), D0, R0, R1, [out(datum(R0 + 100, R1 - SW_OUT, LP), R0 + 99, R1 - SW_OUT)]), D0, SWAP(True, 100, 0), "reject", "reject"),  # AmmValidator.scala:116-119 ReserveT0Mismatch
    ("pool output holds less token1 than the datum", ctx(SWAP(True, 100, 0), D0, R0, R1, [out(datum(R0 + 100, R1 - SW_OUT, LP), R0 + 100, R1 - SW_OUT - 1)]), D0, SWAP(True, 100, 0), "reject", "reject"),  # AmmValidator.scala:120-123 ReserveT1Mismatch
    ("two pool outputs", ctx(SWAP(True, 100, 0), D0, R0, R1, [out(datum(R0 + 100, R1 - SW_OUT, LP), R0 + 100, R1 - SW_OUT), out(datum(R0 + 100, R1 - SW_OUT, LP), R0 + 100, R1 - SW_OUT)]), D0, SWAP(True, 100, 0), "reject", "reject"),  # AmmValidator.scala:62 multiple pool outputs found
    ("no pool output", ctx(SWAP(True, 100, 0), D0, R0, R1, [out(datum(R0 + 100, R1 - SW_OUT, LP), R0 + 100, R1 - SW_OUT, address=C.ledger_address(bytes([7]) * 28))]), D0, SWAP(True, 100, 0), "reject", "reject"),  # AmmValidator.scala:61 no pool output found
    ("pool output with a datum hash", ctx(SWAP(True, 100, 0), D0, R0, R1, [out(datum(R0 + 100, R1 - SW_OUT, LP), R0 + 100, R1 - SW_OUT, kind="hash")]), D0, SWAP(True, 100, 0), "reject", "reject"),  # AmmValidator.scala:54 pool output must have inline datum
    ("spend without a datum", ctx(SWAP(True, 100, 0), None, R0, R1, [out(datum(R0 + 100, R1 - SW_OUT, LP), R0 + 100, R1 - SW_OUT)]), None, SWAP(True, 100, 0), "reject", "reject"),  # AmmValidator.scala:100 getOrFail(Pool datum missing)
    ("minting purpose: LP delta matches the datum", ctx(UNIT_R, D0, R0, R1, [out(datum(R0 + 100, R1 + 200, LP + DEP_LP), R0 + 100, R1 + 200)], purpose=MINTING, mint=C.Map(((C.b(POOL), C.Map(((C.b(b"lp"), C.i(DEP_LP)),))),))), None, UNIT_R, "accept", "accept"),  # AmmValidator.scala:66-86 LP delta equals the minted amount
    ("minting purpose: LP delta mismatch", ctx(UNIT_R, D0, R0, R1, [out(datum(R0 + 100, R1 + 200, LP + DEP_LP), R0 + 100, R1 + 200)], purpose=MINTING, mint=C.Map(((C.b(POOL), C.Map(((C.b(b"lp"), C.i(DEP_LP + 1)),))),))), None, UNIT_R, "reject", "reject"),  # AmmValidator.scala:85 LP delta mismatch,
    ("minting purpose: no pool input at the script", ctx(UNIT_R, D0, R0, R1, [out(datum(R0 + 100, R1 + 200, LP + DEP_LP), R0 + 100, R1 + 200)], purpose=MINTING, mint=mint_entries(((C.b(b"lp"), C.i(DEP_LP)),)), inputs=[key_input()]), None, UNIT_R, "reject", "reject"),  # AmmValidator.scala:74-76 no pool input found
    ("minting purpose: pool input without inline datum", ctx(UNIT_R, None, R0, R1, [out(datum(R0 + 100, R1 + 200, LP + DEP_LP), R0 + 100, R1 + 200)], purpose=MINTING, mint=mint_entries(((C.b(b"lp"), C.i(DEP_LP)),))), None, UNIT_R, "reject", "reject"),  # AmmValidator.scala:78 pool datum must be inline
    ("minting purpose: two pool outputs", ctx(UNIT_R, D0, R0, R1, [out(datum(R0 + 100, R1 + 200, LP + DEP_LP), R0 + 100, R1 + 200), out(datum(R0 + 100, R1 + 200, LP + DEP_LP), R0 + 100, R1 + 200)], purpose=MINTING, mint=mint_entries(((C.b(b"lp"), C.i(DEP_LP)),))), None, UNIT_R, "reject", "reject"),  # AmmValidator.scala:60-63 exactly one pool output
    ("minting purpose: two token names summed", ctx(UNIT_R, D0, R0, R1, [out(datum(R0, R1, LP + 8), R0, R1)], purpose=MINTING, mint=mint_entries(((C.b(b"lp"), C.i(5)), (C.b(b"lp2"), C.i(3))))), None, UNIT_R, "accept", "accept"),  # AmmValidator.scala:81-84 actual delta folds all policy tokens
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
