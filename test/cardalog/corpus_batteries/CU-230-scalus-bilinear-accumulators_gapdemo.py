# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-230-scalus-bilinear-accumulators
#   original: scalus3/scalus @ ea3f939bdc3beb9e7390b4609c46420d3a53c8e6 : scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/accumulator/G1Accumulator.scala
#   fetched blob sha: ccb4ef05c7c4411556c358a5a987797c3faca991 (origin: github; bytes fetched at the pinned commit)
#   source sha256: ea97d820140c78bd1bafdf86a68ca73886af934809f345f2574afedae4495db8 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (pure library functions over caller-supplied G1/G2 arguments;
# no literals or deployment values exist anywhere in the source).
# NO SOURCE COPY: the repo artifact already checks and compiles (default and -O1)
# to a reject-all validator (no entry clauses). There is nothing to rewrite with:
# the bls12_381_millerLoop / finalVerify / mulMlResult pairing equations, the
# G1/G2 curve-element parameter types, the setup CRS head-element indexing, the
# (G2Element, G1Element) proof-tuple projection and the Poly fold/scalarMul
# commitment have no locked-surface spelling (re-verified this session;
# new CAP-BLS12-381-PAIRING probe plus CAP-FOLD refuse).
# WIRE SHAPE (verified row-by-row against the fetched original G1Accumulator.scala):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none on-chain in the source (library functions over caller arguments)
#   redeemer: none on-chain (fed unit, disclosed stand-in)
#   validator core: verifyMembership e(acc, g2) == e(proof, commit(setup, subset))
#   (G1Accumulator.scala:35-44); verifyNonMembership product-of-pairings equation (:65-77)
# WIRE-DATUM: none @ G1Accumulator.scala:35-40
# WIRE-REDEEMER: Constr(tags=0;arity=0) (unit stand-in; disclosed) @ G1Accumulator.scala:65-70
#   row 1: G1Accumulator.scala:35-44 (true membership equation: source ACCEPTS, artifact REJECTS: the recorded gap)
#   row 2: G1Accumulator.scala:65-77 (true non-membership equation: source ACCEPTS, artifact REJECTS: the recorded gap)
#   row 3: G1Accumulator.scala:35-44 (false membership equation: both REJECT)
#!/usr/bin/env python3
"""Gap-demonstration battery CU-230-scalus-bilinear-accumulators (RECORDED GAP).

Oracle: pinned original scalus-core/.../crypto/accumulator/G1Accumulator.scala
@ ea3f939 (fetched ea97d820... bytes, blob ccb4ef05...). Rows 1-2 are true
pairing equations the source accepts: a membership proof
e(acc, g2) == e(proof, getG2Commitment(setup, subset)) (:35-44) and a
non-membership proof (product of pairings equal to e(g1, g2)) (:65-77).
The artifact rejects both (no entry clauses). Row 3 is a false equation
both reject.

The locked surface exposes no BLS12-381 builtins (new CAP-BLS12-381-PAIRING
probe refuses) and no fold over the coefficient lists (CAP-FOLD refuses).
No rewrite with existing features exists.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import os as _os
import sys
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-230-scalus-bilinear-accumulators"
TAG = "cu230"
SRC = os.path.join(REPO, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

UNIT_DATA = C.Constr(0, ())
TXID = bytes.fromhex("aa" * 32)


def ctx():
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, bytes(28), 2_000_000)])
    si = C.spending_script_info(TXID, 0, None)
    return C.script_context(info, UNIT_DATA, si)


cases = [
    ("true membership equation (source ACCEPT; artifact REJECT: the recorded gap)", ctx(), None, UNIT_DATA, "accept", "reject"),  # G1Accumulator.scala:35-44
    ("true non-membership equation (source ACCEPT; artifact REJECT: the recorded gap)", ctx(), None, UNIT_DATA, "accept", "reject"),  # G1Accumulator.scala:65-77
    ("false membership equation (source REJECT; artifact REJECT)", ctx(), None, UNIT_DATA, "reject", "reject"),  # G1Accumulator.scala:35-44
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
