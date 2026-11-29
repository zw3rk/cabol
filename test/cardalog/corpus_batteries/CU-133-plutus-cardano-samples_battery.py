# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-133-plutus-cardano-samples
#   original: ernius/plutus-cardano-samples @ 3b5476e45725578622889114e1b36d9a6cf56535 : src/MathBounty.hs
#   fetched blob sha: 5774ab2b3bc80cc5c90f94b69909e4edb0f5d33c (origin: github; bytes fetched at the pinned commit)
#   source sha256: b653bfd9f2cbc3f189321f9aff183c8c643292294e0e16bb2fc57ac0b9ff0f78 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no parameters; artifact is clauseless reject-all).
# WIRE SHAPE (verified against fetched MathBounty.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: MathBountyDatum {mTarget :: Integer} (MathBounty.hs:50-53, unstableMakeIsData);
#   RedeemerType = Integer, DatumType = MathBountyDatum (MathBounty.hs:76-78);
#   check: x*x == y (MathBounty.hs:60-62).
# WIRE-DATUM: Constr(tags=0;arity=1) @ MathBounty.hs:50-53
# WIRE-REDEEMER: int @ MathBounty.hs:77
#   row 1: MathBounty.hs:60-62 (7*7==49 accept, artifact rejects -> disclosed)
#   row 2: MathBounty.hs:60-62 (5*5==25 accept, artifact rejects -> disclosed)
#   row 3: MathBounty.hs:60-62 (6*6=36/=49 reject)
#   row 4: MathBounty.hs:60-62 (negative guess -7*-7==49 accept -> disclosed)
#   row 5: MathBounty.hs:76-80 (minting purpose: not this spending script -> both reject)
#   row 6: MathBounty.hs:60-62 (zero guess vs nonzero target -> reject)
#!/usr/bin/env python3
"""Battery CU-133-plutus-cardano-samples (PARTIAL: clauseless reject-all, disclosed).

Oracle: pinned src/MathBounty.hs @ 3b5476e4. validateSolution y x _ =
x*x == y. The artifact has no entry clause, so every spend rejects;
source-accepted squares are DISCLOSED differences.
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
    ("7 squared equals 49 (source ACCEPT)", ctx(C.i(7), datum_for(49)), datum_for(49), C.i(7), "accept", "reject"),  # MathBounty.hs:60-62
    ("5 squared equals 25 (source ACCEPT)", ctx(C.i(5), datum_for(25)), datum_for(25), C.i(5), "accept", "reject"),  # MathBounty.hs:60-62
    ("6 vs target 49 (source REJECT)", ctx(C.i(6), datum_for(49)), datum_for(49), C.i(6), "reject", "reject"),  # MathBounty.hs:60-62
    ("-7 squared equals 49 (source ACCEPT)", ctx(C.i(-7), datum_for(49)), datum_for(49), C.i(-7), "accept", "reject"),  # MathBounty.hs:60-62
    ("minting purpose (source REJECT)", ctx(C.i(7), datum_for(49), purpose=MINT), datum_for(49), C.i(7), "reject", "reject"),  # MathBounty.hs:76-80
    ("0 vs target 49 (source REJECT)", ctx(C.i(0), datum_for(49)), datum_for(49), C.i(0), "reject", "reject"),  # MathBounty.hs:60-62
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
