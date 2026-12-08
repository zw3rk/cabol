# PROVENANCE (lane 99 r33, mechanically checked):
#   unit: CU-133-plutus-cardano-samples
#   original: ernius/plutus-cardano-samples @ 3b5476e45725578622889114e1b36d9a6cf56535 : src/MathBounty.hs
#   fetched blob sha: 5774ab2b3bc80cc5c90f94b69909e4edb0f5d33c (origin: github; == ledger original.blob_sha)
#   source sha256: b653bfd9f2cbc3f189321f9aff183c8c643292294e0e16bb2fc57ac0b9ff0f78 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the source semantics
# MathBounty.hs; one cite per battery row):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: MathBounty.hs:49-54 KIND MathBountyDatum {mTarget :: Integer} (Constr tag 0 arity 1; unstableMakeIsData)
#   redeemer: MathBounty.hs:76-77 KIND bare Integer (RedeemerType MathBounty Integer; no record type declared)
# WIRE-DATUM: Constr(tags=0;arity=1)|Constr(tags=0;arity=2)|Constr(tags=1;arity=1)|none @ MathBounty.hs:49-54
# WIRE-REDEEMER: int|Constr(tags=0;arity=0) @ MathBounty.hs:76-77
#   row 1: MathBounty.hs:60-62
#   row 2: MathBounty.hs:60-62
#   row 3: MathBounty.hs:60-62
#   row 4: MathBounty.hs:60-62
#   row 5: MathBounty.hs:76-80
#   row 6: MathBounty.hs:60-62
#   row 7: MathBounty.hs:60-62
#   row 8: MathBounty.hs:49-54
#   row 9: MathBounty.hs:76-77
#   row 10: MathBounty.hs:49-54
#!/usr/bin/env python3
"""Battery CU-133 math bounty (Wave 3d-2 open-world re-expression, FAITHFUL).

Oracle: pinned src/MathBounty.hs @ 3b5476e4. validateSolution
(MathBountyDatum y) x ctx = x*x == y (MathBounty.hs:60-62): the spend is
admitted iff the square of the proposed solution equals the target. The
datum is the one-field record Constr 0 [target] (MathBounty.hs:49-54,
unstableMakeIsData) and the redeemer is a bare Integer
(MathBounty.hs:76-77). The deadline conjunct is commented out in the
source (:63-68) and is dead text. The artifact (open-world AdaBasic)
strict-casts the datum to `TYPE MathBountyDatum CONSTR 0` with one
Integer field and the redeemer to Integer, then requires X * X = Target.

Dual-verdict rows (lane 99 r30 rule G): each row carries the ORIGINAL's
verdict and the ARTIFACT's documented verdict; the harness asserts the
artifact behaves as documented at default and -O1.
"""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-133-plutus-cardano-samples"
TAG = "cu133"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
TXID = bytes.fromhex("cc" * 32)
MINT = C.minting_script_info(bytes([5]) * 28)


def datum_for(y):
    return C.Constr(0, (C.i(y),))


def ctx(redeemer, datum, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, bytes.fromhex("11" * 28), 5_000_000)])
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("7 squared equals 49", ctx(C.i(7), datum_for(49)), datum_for(49), C.i(7), "accept", "accept"),  # MathBounty.hs:60-62 x*x == y admits
    ("5 squared equals 25", ctx(C.i(5), datum_for(25)), datum_for(25), C.i(5), "accept", "accept"),  # MathBounty.hs:60-62 x*x == y admits
    ("6 vs target 49", ctx(C.i(6), datum_for(49)), datum_for(49), C.i(6), "reject", "reject"),  # MathBounty.hs:60-62 36 /= 49 rejects
    ("-7 squared equals 49", ctx(C.i(-7), datum_for(49)), datum_for(49), C.i(-7), "accept", "accept"),  # MathBounty.hs:60-62 negative guess squares too
    ("minting purpose", ctx(C.i(7), datum_for(49), purpose=MINT), datum_for(49), C.i(7), "reject", "reject"),  # MathBounty.hs:76-80 spending validator only
    ("0 vs target 49", ctx(C.i(0), datum_for(49)), datum_for(49), C.i(0), "reject", "reject"),  # MathBounty.hs:60-62 0 /= 49 rejects
    ("0 squared equals 0", ctx(C.i(0), datum_for(0)), datum_for(0), C.i(0), "accept", "accept"),  # MathBounty.hs:60-62 0 == 0 admits
    ("datum arity 2", ctx(C.i(7), C.Constr(0, (C.i(49), C.i(0)))), C.Constr(0, (C.i(49), C.i(0))), C.i(7), "reject", "reject"),  # MathBounty.hs:49-54 exact one-field record rejects the extra field
    ("redeemer not an integer", ctx(C.Constr(0, ()), datum_for(49)), datum_for(49), C.Constr(0, ()), "reject", "reject"),  # MathBounty.hs:76-77 bare Integer redeemer rejects a Constr
    ("datum tag 1", ctx(C.i(7), C.Constr(1, (C.i(49),))), C.Constr(1, (C.i(49),)), C.i(7), "reject", "reject"),  # MathBounty.hs:49-54 tag 0 record rejects tag 1
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
