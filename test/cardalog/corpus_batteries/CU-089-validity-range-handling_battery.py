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
# WIRE-DATUM: none @ validity-range-normalization.ak:27-28
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ validity-range-normalization.ak:27-28
#   row 1: validity-range-normalization.ak:43-54 (finite closed [100,200], ClosedRange: both ACCEPT)
#   row 2: validity-range-normalization.ak:62-68 (open lower (100,200], resolve_lower adds 1: ClosedRange: both ACCEPT)
#   row 3: validity-range-normalization.ak:70-76 (open upper [100,200), resolve_upper subtracts 1: ClosedRange: both ACCEPT)
#   row 4: validity-range-normalization.ak:44-54 (both open (100,200), 101 < 199: ClosedRange: both ACCEPT)
#   row 5: validity-range-normalization.ak:47-54 (closed [100,100], lower >= upper: InvalidRange: both REJECT)
#   row 6: validity-range-normalization.ak:47-54 (open lower (100,101], 101 >= 101: InvalidRange: both REJECT)
#   row 7: validity-range-normalization.ak:47-54 (open upper [100,101), 100 >= 100: InvalidRange: both REJECT)
#   row 8: validity-range-normalization.ak:47-54 (closed [100,101], 100 < 101: ClosedRange: both ACCEPT)
#   row 9: validity-range-normalization.ak:47-54 (both open (100,102), 101 >= 101: InvalidRange: both REJECT)
#   row 10: validity-range-normalization.ak:47-54 (both open (100,103), 101 < 102: ClosedRange: both ACCEPT)
#   row 11: validity-range-normalization.ak:47-54 (inverted [200,100], lower > upper: InvalidRange: both REJECT)
#   row 12: validity-range-normalization.ak:43-54 (negative finite [-5,5], ClosedRange over negatives: both ACCEPT)
#   row 13: validity-range-normalization.ak:47-54 (negative closed [-5,-5], InvalidRange over negatives: both REJECT)
#   row 14: validity-range-normalization.ak:55-57 (finite closed lower, +inf upper, ToPosInf: both ACCEPT)
#   row 15: validity-range-normalization.ak:55-57 (finite open lower, +inf open upper, ToPosInf ignores the infinite closure: both ACCEPT)
#   row 16: validity-range-normalization.ak:42-43 (-inf lower, finite upper, FromNegInf: both ACCEPT)
#   row 17: validity-range-normalization.ak:42-43 (-inf open lower, finite open upper, FromNegInf ignores the infinite closure: both ACCEPT)
#   row 18: validity-range-normalization.ak:41 (-inf lower, +inf upper, Always: both ACCEPT)
#   row 19: validity-range-normalization.ak:41 (-inf open lower, +inf open upper, Always ignores closures: both ACCEPT)
#   row 20: validity-range-normalization.ak:58 (+inf lower, finite upper, fallback arm: InvalidRange: both REJECT)
#   row 21: validity-range-normalization.ak:58 (+inf lower, +inf upper, fallback arm: InvalidRange: both REJECT)
#   row 22: validity-range-normalization.ak:58 (finite lower, -inf upper, fallback arm: InvalidRange: both REJECT)
#   row 23: validity-range-normalization.ak:58 (-inf lower, -inf upper, fallback arm: InvalidRange: both REJECT)
#   row 24: validity-range-normalization.ak:58 (+inf lower, -inf upper, fallback arm: InvalidRange: both REJECT)
#!/usr/bin/env python3
"""Battery CU-089-validity-range-handling (FAITHFUL for the consumer rendering).

Oracle: pinned original lib/aiken-design-patterns/validity-range-normalization.ak
@ dab0594 (fetched 6d8e3379... bytes). The source is a TOTAL pure library
function `normalize_time_range` (:27-60) with no validator. The artifact is
the consumer that rejects exactly the InvalidRange class (resolved lower
>= upper after resolve_lower/resolve_upper, :47-54, or a fallback pairing,
:58) and accepts ClosedRange, FromNegInf, ToPosInf and Always. Every row
verdict is derived from the `when` arms (:30-58) and the two resolvers
(:62-76), including the off-by-one boundaries of open bounds.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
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


def neginf(closed=True):
    return C.Constr(0, (C.Constr(0, ()), C.boolean(closed)))


def fin(t, closed=True):
    return C.Constr(0, (C.Constr(1, (C.i(t),)), C.boolean(closed)))


def posinf(closed=True):
    return C.Constr(0, (C.Constr(2, ()), C.boolean(closed)))


def interval(lo, hi):
    return C.Constr(0, (lo, hi))


def ctx(validity):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, bytes(28), 5_000_000)],
                     validity=validity)
    si = C.spending_script_info(TXID, 0, None)
    return C.script_context(info, UNIT_DATA, si)


cases = [
    ("finite closed [100,200] (source ClosedRange)", ctx(interval(fin(100,True), fin(200,True))), None, UNIT_DATA, "accept", "accept"),  # validity-range-normalization.ak:43-54
    ("open lower (100,200] (source resolve_lower adds 1: ClosedRange)", ctx(interval(fin(100,False), fin(200,True))), None, UNIT_DATA, "accept", "accept"),  # validity-range-normalization.ak:62-68
    ("open upper [100,200) (source resolve_upper subtracts 1: ClosedRange)", ctx(interval(fin(100,True), fin(200,False))), None, UNIT_DATA, "accept", "accept"),  # validity-range-normalization.ak:70-76
    ("both open (100,200) (source 101 < 199: ClosedRange)", ctx(interval(fin(100,False), fin(200,False))), None, UNIT_DATA, "accept", "accept"),  # validity-range-normalization.ak:44-54
    ("closed [100,100] (source lower >= upper: InvalidRange)", ctx(interval(fin(100,True), fin(100,True))), None, UNIT_DATA, "reject", "reject"),  # validity-range-normalization.ak:47-54
    ("open lower (100,101] (source 101 >= 101: InvalidRange)", ctx(interval(fin(100,False), fin(101,True))), None, UNIT_DATA, "reject", "reject"),  # validity-range-normalization.ak:47-54
    ("open upper [100,101) (source 100 >= 100: InvalidRange)", ctx(interval(fin(100,True), fin(101,False))), None, UNIT_DATA, "reject", "reject"),  # validity-range-normalization.ak:47-54
    ("closed [100,101] (source 100 < 101: ClosedRange)", ctx(interval(fin(100,True), fin(101,True))), None, UNIT_DATA, "accept", "accept"),  # validity-range-normalization.ak:47-54
    ("both open (100,102) (source 101 >= 101: InvalidRange)", ctx(interval(fin(100,False), fin(102,False))), None, UNIT_DATA, "reject", "reject"),  # validity-range-normalization.ak:47-54
    ("both open (100,103) (source 101 < 102: ClosedRange)", ctx(interval(fin(100,False), fin(103,False))), None, UNIT_DATA, "accept", "accept"),  # validity-range-normalization.ak:47-54
    ("inverted [200,100] (source lower > upper: InvalidRange)", ctx(interval(fin(200,True), fin(100,True))), None, UNIT_DATA, "reject", "reject"),  # validity-range-normalization.ak:47-54
    ("negative finite [-5,5] (source ClosedRange over negatives)", ctx(interval(fin(-5,True), fin(5,True))), None, UNIT_DATA, "accept", "accept"),  # validity-range-normalization.ak:43-54
    ("negative closed [-5,-5] (source InvalidRange over negatives)", ctx(interval(fin(-5,True), fin(-5,True))), None, UNIT_DATA, "reject", "reject"),  # validity-range-normalization.ak:47-54
    ("finite closed lower, +inf upper (source ToPosInf)", ctx(interval(fin(100,True), posinf(True))), None, UNIT_DATA, "accept", "accept"),  # validity-range-normalization.ak:55-57
    ("finite open lower, +inf open upper (source ToPosInf ignores the infinite closure)", ctx(interval(fin(100,False), posinf(False))), None, UNIT_DATA, "accept", "accept"),  # validity-range-normalization.ak:55-57
    ("-inf lower, finite upper (source FromNegInf)", ctx(interval(neginf(True), fin(200,True))), None, UNIT_DATA, "accept", "accept"),  # validity-range-normalization.ak:42-43
    ("-inf open lower, finite open upper (source FromNegInf ignores the infinite closure)", ctx(interval(neginf(False), fin(200,False))), None, UNIT_DATA, "accept", "accept"),  # validity-range-normalization.ak:42-43
    ("-inf lower, +inf upper (source Always)", ctx(interval(neginf(True), posinf(True))), None, UNIT_DATA, "accept", "accept"),  # validity-range-normalization.ak:41
    ("-inf open lower, +inf open upper (source Always ignores closures)", ctx(interval(neginf(False), posinf(False))), None, UNIT_DATA, "accept", "accept"),  # validity-range-normalization.ak:41
    ("+inf lower, finite upper (source fallback arm: InvalidRange)", ctx(interval(posinf(True), fin(200,True))), None, UNIT_DATA, "reject", "reject"),  # validity-range-normalization.ak:58
    ("+inf lower, +inf upper (source fallback arm: InvalidRange)", ctx(interval(posinf(True), posinf(True))), None, UNIT_DATA, "reject", "reject"),  # validity-range-normalization.ak:58
    ("finite lower, -inf upper (source fallback arm: InvalidRange)", ctx(interval(fin(100,True), neginf(True))), None, UNIT_DATA, "reject", "reject"),  # validity-range-normalization.ak:58
    ("-inf lower, -inf upper (source fallback arm: InvalidRange)", ctx(interval(neginf(True), neginf(True))), None, UNIT_DATA, "reject", "reject"),  # validity-range-normalization.ak:58
    ("+inf lower, -inf upper (source fallback arm: InvalidRange)", ctx(interval(posinf(True), neginf(True))), None, UNIT_DATA, "reject", "reject"),  # validity-range-normalization.ak:58
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
