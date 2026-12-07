# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-133-plutus-cardano-samples
#   original: ernius/plutus-cardano-samples @ 3b5476e45725578622889114e1b36d9a6cf56535 : src/MathBounty.hs
#   fetched blob sha: 5774ab2b3bc80cc5c90f94b69909e4edb0f5d33c (origin: github; bytes fetched at the pinned commit)
#   source sha256: b653bfd9f2cbc3f189321f9aff183c8c643292294e0e16bb2fc57ac0b9ff0f78 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no parameters; the artifact is an open-world Prolog port of x*x == y).
# WIRE SHAPE (verified against fetched MathBounty.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: MathBountyDatum {mTarget :: Integer} (MathBounty.hs:50-53, unstableMakeIsData);
#   RedeemerType = Integer, DatumType = MathBountyDatum (MathBounty.hs:76-78);
#   check: x*x == y (MathBounty.hs:60-62).
# WIRE-DATUM: Constr(tags=0..1;arity=1..2) @ MathBounty.hs:50-53
#   (rows 8 and 10 negative controls: arity 2, tag 1: both REJECT)
# WIRE-REDEEMER: int @ MathBounty.hs:77 | Constr(tags=0;arity=0) @ MathBounty.hs:76
#   (row 9 negative control: Constr redeemer where an Integer is required: REJECT)
#   row 1: MathBounty.hs:60-62 (7*7==49 accept)
#   row 2: MathBounty.hs:60-62 (5*5==25 accept)
#   row 3: MathBounty.hs:60-62 (6*6=36/=49 reject)
#   row 4: MathBounty.hs:60-62 (negative guess -7*-7==49 accept)
#   row 5: MathBounty.hs:76-80 (minting purpose: not this spending script -> both reject)
#   row 6: MathBounty.hs:60-62 (zero guess vs nonzero target -> reject)
#   row 7: MathBounty.hs:60-62 (0*0==0 accept)
#   row 8: MathBounty.hs:49-54 (datum arity 2 -> reject)
#   row 9: MathBounty.hs:76 (redeemer not an integer -> reject)
#   row 10: MathBounty.hs:49-54 (datum tag 1 -> reject)
#!/usr/bin/env python3
"""Battery CU-133-plutus-cardano-samples (FAITHFUL).

Oracle: pinned src/MathBounty.hs @ 3b5476e4. validateSolution y x _ =
x*x == y. The artifact (open-world port) strict-casts the datum to
math_bounty_datum(integer) and the redeemer to an integer and checks
Guess*Guess =:= Target, so every row matches the source.
"""
import os
import sys
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
REPO = W
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-133-plutus-cardano-samples"
TAG = "cu133"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("cc" * 32)
MINT = C.minting_script_info(bytes([5]) * 28)


def datum_for(y):
    return C.Constr(0, (C.i(y),))


def ctx(redeemer, datum, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, bytes.fromhex("11" * 28), 5_000_000)])
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("7 squared equals 49 (source ACCEPT)", ctx(C.i(7), datum_for(49)), datum_for(49), C.i(7), "accept", "accept"),  # MathBounty.hs:60-62
    ("5 squared equals 25 (source ACCEPT)", ctx(C.i(5), datum_for(25)), datum_for(25), C.i(5), "accept", "accept"),  # MathBounty.hs:60-62
    ("6 vs target 49 (source REJECT)", ctx(C.i(6), datum_for(49)), datum_for(49), C.i(6), "reject", "reject"),  # MathBounty.hs:60-62
    ("-7 squared equals 49 (source ACCEPT)", ctx(C.i(-7), datum_for(49)), datum_for(49), C.i(-7), "accept", "accept"),  # MathBounty.hs:60-62
    ("minting purpose (source REJECT)", ctx(C.i(7), datum_for(49), purpose=MINT), datum_for(49), C.i(7), "reject", "reject"),  # MathBounty.hs:76-80
    ("0 vs target 49 (source REJECT)", ctx(C.i(0), datum_for(49)), datum_for(49), C.i(0), "reject", "reject"),  # MathBounty.hs:60-62
    ("0 squared equals 0 (source ACCEPT)", ctx(C.i(0), datum_for(0)), datum_for(0), C.i(0), "accept", "accept"),  # MathBounty.hs:60-62
    ("datum arity 2 (source REJECT)", ctx(C.i(7), C.Constr(0, (C.i(49), C.i(0))), ), C.Constr(0, (C.i(49), C.i(0))), C.i(7), "reject", "reject"),  # MathBounty.hs:49-54
    ("redeemer not an integer (source REJECT)", ctx(C.Constr(0, ()), datum_for(49)), datum_for(49), C.Constr(0, ()), "reject", "reject"),  # MathBounty.hs:76
    ("datum tag 1 (source REJECT)", ctx(C.i(7), C.Constr(1, (C.i(49),))), C.Constr(1, (C.i(49),)), C.i(7), "reject", "reject"),  # MathBounty.hs:49-54
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
