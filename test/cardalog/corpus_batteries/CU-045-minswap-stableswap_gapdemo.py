# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-045-minswap-stableswap
#   original: minswap/minswap-stableswap @ 0f093d57f158572437f7fb02b967672508867a19 : validators/pool_validator.ak
#   fetched blob sha: 02a02f405ed55d30a4c25666eb0f32b79869850d (origin: github; bytes fetched at the pinned commit)
#   source sha256: 3ca2f971829a569cf4a938fb8ea999433083ba910cbfd957d1c1979a127715dc (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: the ten PoolParams anchors are neither relocated nor given a
# deployment relation (CLG-19.3 trust-model decline; CU-043/CU-044 record).
# Battery SRC = batch copy (rewrite-CU-045-...clog, reported): the repo
# artifact refuses compile on the pinned binary (located CLOG-E3102 on the
# unresolvable pool_datum_v1 import); the rewrite drops only that import.
# The repo artifact is byte-frozen history (goal 0.7).
# WIRE SHAPE (verified row-by-row against the fetched originals):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: PoolDatum (pool_validator.ak:21; four fields per unit header:208-209; exact order per types.ak sibling)
#     fed here as Constr 0 [unit, unit, unit, unit] field-count stand-in, fully disclosed below
#   redeemer: pool redeemer variants incl. Apply (pool_validator.ak; types.ak:52-56 input_indexes/license_idx/admin_index/fee_to_index)
#     fed here as Constr 0 [] (Apply) stand-in, disclosed
#   accept rules: license-deadline gate, single-redemption, apply_orders pairwise engine, stableswap math (pool_validator.ak)
# WIRE-DATUM: Constr 0 [4 fields] @ pool_validator.ak:21
#   (stand-in: field VALUES and order per types.ak, sibling cited but not field-verified)
# WIRE-REDEEMER: Constr 0 [] @ pool_validator.ak:29-30 | Constr:1:0 (row 2 non-Apply tag) @ pool_validator.ak:30
#   ((Apply) stand-in)
#   row 1: pool_validator.ak (licensed valid apply: source ACCEPT; artifact REJECT: disclosed; shapes stand-ins, disclosed)
#   row 2: pool_validator.ak:310 (double redemption: both REJECT)
#   row 3: pool_validator.ak:151-165 (expired license: both REJECT)
#   row 4: pool_validator.ak (minting leg lp_minting_policy.ak is out-of-path; minting purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-045-minswap-stableswap (RECORDED GAP).

Oracle: pinned validators/pool_validator.ak @ 0f093d57 (fetched
3ca2f971... bytes). The pool validator gates licensed applies, single
redemptions and the pairwise order engine over stableswap math
(pool_validator.ak).

The repo artifact is whole-policy reject-all (CLG-17 rung b). Pilot
"missing" claims re-verified this lane: mint/output/input/value
relations EXIST now, but the legs still need unbounded recursion (the
apply_orders pairwise engine :454-616, assessed CLG-15 -- no static probe;
a recursive probe risks non-terminating lowering), Newton-Raphson
converging loops (probe-cap-int-mul covers the arithmetic half) and
higher-order list folds (probe-cap-int-mul family) -- no honest
expressible subset (a tag-only shell would accept unlicensed drains).
Datum/redeemer shapes are stand-ins (types.ak field order not
field-verified from the fetched tree): rows 2-4 are shape-independent
both-reject rows; row 1's source-accept is stipulated on a well-formed
instantiation of the declared shapes and DISCLOSED.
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
UNIT = "CU-045-minswap-stableswap"
TAG = "cu045"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
DATUM = C.Constr(0, (C.Constr(0, ()), C.Constr(0, ()), C.Constr(0, ()), C.Constr(0, ())))
APPLY = C.Constr(0, ())
OTHER = C.Constr(1, ())


def ctx(datum=DATUM, redeemer=APPLY, validity=None, purpose=None):
    info = C.tx_info(tx_id=TXID, validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


LATE = C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(0), True), C.bound(C.finite(9999999999999), True)))


MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("licensed valid apply (source ACCEPT; artifact REJECT: disclosed; shapes stand-ins)", ctx(), DATUM, APPLY, "accept", "reject"),  # pool_validator.ak
    ("double redemption (both REJECT)", ctx(redeemer=OTHER), DATUM, OTHER, "reject", "reject"),  # pool_validator.ak:310,412
    ("expired license upper bound (both REJECT)", ctx(validity=LATE), DATUM, APPLY, "reject", "reject"),  # pool_validator.ak:151-165,1163-1167
    ("minting purpose (both REJECT)", ctx(purpose=MINT), DATUM, APPLY, "reject", "reject"),  # pool_validator.ak
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
