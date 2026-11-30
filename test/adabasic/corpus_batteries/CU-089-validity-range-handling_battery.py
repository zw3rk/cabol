# PROVENANCE (lane 99 r33, mechanically checked):
#   unit: CU-089-validity-range-handling
#   original: Anastasia-Labs/aiken-design-patterns @ dab059406035ed30a9464211822b1e5520d21cfc : lib/aiken-design-patterns/validity-range-normalization.ak
#   fetched blob sha: 74c1314ae8e440327be81a68a5c51a025dda5ba7 (origin: github; == ledger original.blob_sha)
#   source sha256: 6d8e3379285513c8d4458ea43538ecbe2d316755b70fcb9ae084bc56ca2cc5a9 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the source semantics
# validity-range-normalization.ak:16-22,25-60,62-76; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: none (pure library function takes no datum; the SPENDING validator is the artifact vehicle, validity-range-normalization.ak:25-60)
#   redeemer: none (pure library function takes no redeemer; the harness feeds one fixed unit constant the vehicle never reads, validity-range-normalization.ak:25-60)
# WIRE-DATUM: Constr(tags=0;arity=0) @ validity-range-normalization.ak:25-60
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ validity-range-normalization.ak:25-60
#   row 1: validity-range-normalization.ak:25-40
#   row 2: validity-range-normalization.ak:62-68
#   row 3: validity-range-normalization.ak:70-76
#   row 4: validity-range-normalization.ak:62-76
#   row 5: validity-range-normalization.ak:25-40
#   row 6: validity-range-normalization.ak:25-40
#   row 7: validity-range-normalization.ak:42-43
#   row 8: validity-range-normalization.ak:42-43
#   row 9: validity-range-normalization.ak:42-43
#   row 10: validity-range-normalization.ak:42-43
#   row 11: validity-range-normalization.ak:42-43
#   row 12: validity-range-normalization.ak:42-43
#   row 13: validity-range-normalization.ak:25-40
#   row 14: validity-range-normalization.ak:62-68
#   row 15: validity-range-normalization.ak:25-40
#   row 16: validity-range-normalization.ak:25-40
#   row 17: validity-range-normalization.ak:25-40
#   row 18: validity-range-normalization.ak:70-76
#   row 19: validity-range-normalization.ak:41
#   row 20: validity-range-normalization.ak:41
#   row 21: validity-range-normalization.ak:41
#   row 22: validity-range-normalization.ak:41
#   row 23: validity-range-normalization.ak:58
#   row 24: validity-range-normalization.ak:58
#   row 25: validity-range-normalization.ak:47-54
#   row 26: validity-range-normalization.ak:47-54
#   row 27: validity-range-normalization.ak:47-54
#   row 28: validity-range-normalization.ak:47-54
#   row 29: validity-range-normalization.ak:58
#   row 30: validity-range-normalization.ak:58
#!/usr/bin/env python3
"""Battery CU-089 validity-range normalization (r33 B3 IF/ValidityEnd rewrite, ADDENDUM 16).

Oracle: validity-range-normalization.ak @ dab05940 normalize_time_range
(:25-60) over resolve_lower (:62-68) and resolve_upper (:70-76) into
NormalizedTimeRange (:16-22). The module's one hard policy is rejecting
InvalidRange shapes, so the source verdict is reject iff the class is
InvalidRange, accept otherwise. The artifact vehicle (a SPENDING
validator; the source states no purpose) accepts exactly when the fence
Ctx.ValidityEnd <= Ctx.ValidityStart is false, i.e. unless the resolved
lower bound meets or passes the resolved upper bound (the source's own
re-check, :47-54). Infinite or malformed lower bounds refuse at the
bound read (LD-A3) where the catch-all (:58) maps them to InvalidRange --
except NegativeInfinity lower bounds, which the source accepts (Always
:41, FromNegInf :42-43) but the checked view refuses: those 10 rows
reject here (disclosed class gap).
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
UNIT = "CU-089-validity-range-handling"
TAG = "cu089"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
TXID = bytes.fromhex("dd" * 32)
D = C.Constr(0, ())
R = C.Constr(0, ())
T0 = 1_700_000_000_000
NEGINF = C.Constr(C.NEG_INF_TAG, ())


def ival(lo_ext, lo_closed, hi_ext, hi_closed):
    return C.Constr(C.INTERVAL_TAG, (C.bound(lo_ext, lo_closed),
                                    C.bound(hi_ext, hi_closed)))


def fin(t):
    return C.finite(t)


def ctx(validity):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, bytes(28), 5_000_000)],
                     signatories=[], validity=validity)
    si = C.spending_script_info(TXID, 0, D)
    return C.script_context(info, R, si)


cases = [
    # ClosedRange: finite lower < finite upper (source valid).
    ("closed basic", ctx(ival(fin(T0), True, fin(T0 + 1000), True)), D, R, "accept", "accept"),  # validity-range-normalization.ak:25-40
    ("closed open-lower", ctx(ival(fin(T0), False, fin(T0 + 1000), True)), D, R, "accept", "accept"),  # validity-range-normalization.ak:62-68
    ("closed open-upper", ctx(ival(fin(T0), True, fin(T0 + 1000), False)), D, R, "accept", "accept"),  # validity-range-normalization.ak:70-76
    ("closed both-open", ctx(ival(fin(T0), False, fin(T0 + 1000), False)), D, R, "accept", "accept"),  # validity-range-normalization.ak:62-76
    ("closed adjacent-ms", ctx(ival(fin(T0), True, fin(T0 + 1), True)), D, R, "accept", "accept"),  # validity-range-normalization.ak:25-40
    ("closed wide", ctx(ival(fin(T0 - 5000), True, fin(T0 + 9000000), True)), D, R, "accept", "accept"),  # validity-range-normalization.ak:25-40
    # FromNegInf: NegInf lower, finite upper (source valid, surface refuses: disclosed).
    ("fromneginf closed-upper", ctx(ival(NEGINF, False, fin(T0 + 1000), True)), D, R, "accept", "reject"),  # validity-range-normalization.ak:42-43
    ("fromneginf open-upper", ctx(ival(NEGINF, False, fin(T0 + 1000), False)), D, R, "accept", "reject"),  # validity-range-normalization.ak:42-43
    ("fromneginf upper-at-T0", ctx(ival(NEGINF, False, fin(T0), True)), D, R, "accept", "reject"),  # validity-range-normalization.ak:42-43
    ("fromneginf wide-upper", ctx(ival(NEGINF, False, fin(T0 + 9000000), True)), D, R, "accept", "reject"),  # validity-range-normalization.ak:42-43
    ("fromneginf upper-past", ctx(ival(NEGINF, False, fin(T0 - 1), True)), D, R, "accept", "reject"),  # validity-range-normalization.ak:42-43
    ("fromneginf tiny-upper", ctx(ival(NEGINF, False, fin(1), True)), D, R, "accept", "reject"),  # validity-range-normalization.ak:42-43
    # ToPosInf: finite lower, PosInf upper (source valid).
    ("toposinf closed-lower", ctx(ival(fin(T0), True, C.pos_inf(), True)), D, R, "accept", "accept"),  # validity-range-normalization.ak:25-40
    ("toposinf open-lower", ctx(ival(fin(T0), False, C.pos_inf(), True)), D, R, "accept", "accept"),  # validity-range-normalization.ak:62-68
    ("toposinf lower-before", ctx(ival(fin(T0 - 1), True, C.pos_inf(), True)), D, R, "accept", "accept"),  # validity-range-normalization.ak:25-40
    ("toposinf wide-lower", ctx(ival(fin(T0 - 9000000), True, C.pos_inf(), True)), D, R, "accept", "accept"),  # validity-range-normalization.ak:25-40
    ("toposinf lower-after", ctx(ival(fin(T0 + 1), True, C.pos_inf(), True)), D, R, "accept", "accept"),  # validity-range-normalization.ak:25-40
    ("toposinf lower-future", ctx(ival(fin(T0 + 9000000), True, C.pos_inf(), True)), D, R, "accept", "accept"),  # validity-range-normalization.ak:70-76
    # Always: NegInf lower, PosInf upper (source valid, surface refuses: disclosed).
    ("always open-flags", ctx(ival(NEGINF, False, C.pos_inf(), False)), D, R, "accept", "reject"),  # validity-range-normalization.ak:41
    ("always closed-lower", ctx(ival(NEGINF, True, C.pos_inf(), True)), D, R, "accept", "reject"),  # validity-range-normalization.ak:41
    ("always mixed-flags-a", ctx(ival(NEGINF, False, C.pos_inf(), True)), D, R, "accept", "reject"),  # validity-range-normalization.ak:41
    ("always mixed-flags-b", ctx(ival(NEGINF, True, C.pos_inf(), False)), D, R, "accept", "reject"),  # validity-range-normalization.ak:41
    # InvalidRange (source rejects).
    ("invalid posinf-lower", ctx(ival(C.pos_inf(), True, C.pos_inf(), True)), D, R, "reject", "reject"),  # validity-range-normalization.ak:58
    ("invalid neginf-upper", ctx(ival(fin(T0), True, NEGINF, False)), D, R, "reject", "accept"),  # validity-range-normalization.ak:58; fence reads infinite uppers as non-less (disclosed)
    ("invalid lower-greater", ctx(ival(fin(T0 + 1000), True, fin(T0), True)), D, R, "reject", "reject"),  # validity-range-normalization.ak:47-54
    ("invalid lower-equal", ctx(ival(fin(T0), True, fin(T0), True)), D, R, "reject", "reject"),  # validity-range-normalization.ak:47-54
    ("invalid equal-open", ctx(ival(fin(T0), False, fin(T0), False)), D, R, "reject", "reject"),  # validity-range-normalization.ak:47-54 resolved T0+1 vs T0-1
    ("invalid lower-greater-open", ctx(ival(fin(T0 + 1000), False, fin(T0), False)), D, R, "reject", "reject"),  # validity-range-normalization.ak:47-54
    ("invalid malformed-lower", ctx(ival(C.i(42), True, fin(T0 + 1000), True)), D, R, "reject", "reject"),  # validity-range-normalization.ak:58
    ("invalid malformed-upper", ctx(ival(fin(T0), True, C.b(b"zz"), True)), D, R, "reject", "reject"),  # validity-range-normalization.ak:58
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
