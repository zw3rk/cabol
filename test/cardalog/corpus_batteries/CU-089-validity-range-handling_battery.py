# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-089-validity-range-handling
#   original: Anastasia-Labs/aiken-design-patterns @ dab059406035ed30a9464211822b1e5520d21cfc : lib/aiken-design-patterns/validity-range-normalization.ak
#   fetched blob sha: 74c1314ae8e440327be81a68a5c51a025dda5ba7 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 6d8e3379285513c8d4458ea43538ecbe2d316755b70fcb9ae084bc56ca2cc5a9 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no parameters; library module, no validator params).
# WIRE SHAPE (verified row-by-row against the fetched original validity-range-normalization.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (source is a pure library module, no validator/datum; validity-range-normalization.ak:27-28)
#   redeemer: none (same; the function takes only a ValidityRange)
#   core: normalize_time_range(validity_range) (validity-range-normalization.ak:27-28)
#   classes: ClosedRange{lower,upper} / FromNegInf{upper} / ToPosInf{lower} / Always / InvalidRange (:16-22)
# WIRE-DATUM: none @ validity-range-normalization.ak:27-28 (no datum slot in a library call)
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ validity-range-normalization.ak:27-28 (no redeemer; unit fed)
#   row 1: validity-range-normalization.ak:43-57 (finite closed [100,200] -> ClosedRange; probe accepts)
#   row 2: validity-range-normalization.ak:62-68 (finite open lower (100,200] -> resolve_lower +1; probe accepts)
#   row 3: validity-range-normalization.ak:42-43 (NegativeInfinity lower -> FromNegInf; probe FAILS -> disclosed)
#   row 4: validity-range-normalization.ak:47-54 (inclusive [t,t] normalizes to InvalidRange; probe passes -> disclosed)
#   row 5: validity-range-normalization.ak:56-57 (finite lower, +inf upper -> ToPosInf; probe accepts)
#   row 6: validity-range-normalization.ak:41 (unbounded both ends -> Always; probe FAILS -> disclosed)
#!/usr/bin/env python3
"""Battery CU-089-validity-range-handling (PARTIAL: probe-only fragment).

Oracle: pinned original lib/aiken-design-patterns/validity-range-normalization.ak
@ dab0594 (fetched 6d8e3379... bytes). The source is a TOTAL pure library
function `normalize_time_range` (:27-28), aborting for no input; the
artifact renders only its accept/reject-grade fragment: the finite-lower
probe tx_validity_start/2 (resolve_lower :62-68). Upper-bound, integer
successor, and classification legs are recorded gaps (LIMITATIONS.md).

Rows 1-2 and 5 match a hypothetical InvalidRange-rejecting consumer
exactly. Rows 3-4 and 6 are DISCLOSED deviations: raw ranges the source
classifies acceptably but the probe rejects (row 3: -inf lower, :42-43;
row 6: Always, :41), and a raw range the source deems InvalidRange but
the probe accepts (row 4: inclusive [t,t], :47-54).
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-089-validity-range-handling"
TAG = "cu089"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
UNIT_DATA = C.Constr(0, ())


def neg_inf_bound(closed=True):
    return C.Constr(0, (C.Constr(0, ()), C.boolean(closed)))


def finite_bound(t, closed=True):
    return C.Constr(0, (C.Constr(1, (C.i(t),)), C.boolean(closed)))


def pos_inf_bound(closed=True):
    return C.Constr(0, (C.Constr(2, ()), C.boolean(closed)))


def interval(lo, hi):
    return C.Constr(0, (lo, hi))


def ctx(validity):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, bytes(28), 5_000_000)],
                     validity=validity)
    si = C.spending_script_info(TXID, 0, None)
    return C.script_context(info, UNIT_DATA, si)


cases = [
    ("finite closed [100,200] (source ClosedRange ACCEPT)", ctx(interval(finite_bound(100, True), finite_bound(200, True))), None, UNIT_DATA, "accept", "accept"),  # validity-range-normalization.ak:43-57
    ("finite open lower (100,200] (source ClosedRange ACCEPT)", ctx(interval(finite_bound(100, False), finite_bound(200, True))), None, UNIT_DATA, "accept", "accept"),  # validity-range-normalization.ak:62-68
    ("finite lower +inf upper (source ToPosInf ACCEPT)", ctx(interval(finite_bound(100, True), pos_inf_bound(True))), None, UNIT_DATA, "accept", "accept"),  # validity-range-normalization.ak:56-57
    ("neginf lower (source FromNegInf ACCEPT; probe REJECTS: disclosed)", ctx(interval(neg_inf_bound(True), finite_bound(200, True))), None, UNIT_DATA, "accept", "reject"),  # validity-range-normalization.ak:42-43
    ("inclusive [t,t] (source InvalidRange REJECT; probe ACCEPTS: disclosed)", ctx(interval(finite_bound(100, True), finite_bound(100, True))), None, UNIT_DATA, "reject", "accept"),  # validity-range-normalization.ak:47-54
    ("unbounded (source Always ACCEPT; probe REJECTS: disclosed)", ctx(interval(neg_inf_bound(True), pos_inf_bound(True))), None, UNIT_DATA, "accept", "reject"),  # validity-range-normalization.ak:41
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
