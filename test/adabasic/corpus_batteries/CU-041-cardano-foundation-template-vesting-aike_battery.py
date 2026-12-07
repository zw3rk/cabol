# PROVENANCE (lane 99 r34, mechanically checked):
#   unit: CU-041-cardano-foundation-template-vesting-aike
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : vesting/onchain/aiken/validators/vesting.ak
#   fetched blob sha: d2c8e30a07e5b288b14c44e246505eddba8154f9 (origin: github; == ledger original.blob_sha)
#   source sha256: 88fa5bb100db93cd65369d6fdea6f0a23d524871b644e9e5da72dfe1b3a554ef (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# vesting.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: vesting.ak:14-19 KIND VestingDatum { lock_until: Int, owner: ByteArray, beneficiary: ByteArray } (Constr tag 0 arity 3)
#   redeemer: vesting.ak:26-26 KIND Data (ignored)
# WIRE-DATUM: Constr(tags=0|1;arity=2|3|4)|int|none @ vesting.ak:14-19
# WIRE-REDEEMER: Constr(tags=0|1;arity=0)|int|bytes @ vesting.ak:26-26
#   row 1: vesting.ak:32-33
#   row 2: vesting.ak:32-33
#   row 3: vesting.ak:32-33
#   row 4: vesting.ak:32-33
#   row 5: vesting.ak:32-33
#   row 6: vesting.ak:32-33
#   row 7: vesting.ak:25-25
#   row 8: vesting.ak:25-25
#   row 9: vesting.ak:35-36
#   row 10: vesting.ak:35-36
#   row 11: vesting.ak:35-36
#   row 12: vesting.ak:35-36
#   row 13: vesting.ak:35-36
#   row 14: vesting.ak:35-36
#   row 15: vesting.ak:35-36
#   row 16: vesting.ak:35-36
#   row 17: vesting.ak:32-35
#   row 18: vesting.ak:32-35
#   row 19: vesting.ak:41-43
#   row 20: vesting.ak:41-43
#   row 21: vesting.ak:41-43
#   row 22: vesting.ak:41-43
#   row 23: vesting.ak:29-29
#   row 24: vesting.ak:29-29
#   row 25: vesting.ak:29-29
#   row 26: vesting.ak:29-29
#   row 27: vesting.ak:29-29
#   row 28: vesting.ak:29-29
#   row 29: vesting.ak:32-35
#   row 30: vesting.ak:32-35
#   row 31: vesting.ak:32-35
#   row 32: vesting.ak:32-33
#   row 33: vesting.ak:35-36
#   row 34: vesting.ak:35-36
#   row 35: vesting.ak:35-36
#   row 36: vesting.ak:32-35
#   row 37: vesting.ak:32-33
#   row 38: vesting.ak:35-36
#   row 39: vesting.ak:35-36
#   row 40: vesting.ak:35-36
#   row 41: vesting.ak:35-36
#   row 42: vesting.ak:35-36
#   row 43: vesting.ak:25-26
#   row 44: vesting.ak:25-26
#   row 45: vesting.ak:18
#!/usr/bin/env python3
"""Battery CU-041 vesting (FAITHFUL; Wave 3a open-world re-expression).

Oracle: vesting.ak @ cbc86fc spend (:22-40): the validator takes no
parameter; expect Some(datum) (:29); accept iff the datum's owner
signed OR (the datum's beneficiary signed AND valid_after (range,
datum lock_until)); the redeemer is ignored (:25). valid_after is
strict on the closed-normalised lower bound (ValidityStart > lock_until).

The artifact is open-world Structured BASIC: it decodes the spent-output
datum as TYPE VestingDatum CONSTR 0 (lock_until, owner, beneficiary:
the source's wire shape field for field; owner and beneficiary are
ByteString like the source's ByteArray, so any key width is accepted) and
spells the OR as IF/ELSE. A missing or malformed datum rejects, matching
the source's expect Some / datum cast. Other-owner, other-beneficiary and
other-deadline schedules at the same parameterless address read their
own datum, as the source does (vesting.ak:8-11).
"""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as BLIB
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-041-cardano-foundation-template-vesting-aike"
TAG = "cu041"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
TXID = bytes.fromhex("dd" * 32)
O = bytes([0x0A]) * 28
BEN = bytes([0x0B]) * 28
X = bytes([0x0E]) * 28
Y = bytes([0x0F]) * 28
LOCK = 1_672_843_961_000
D = C.Constr(0, (C.i(LOCK), C.b(O), C.b(BEN)))
R = C.Constr(0, ())
R1 = C.Constr(1, ())
MINT = C.minting_script_info(bytes([5]) * 28)


def dat(lu, o, be):
    return C.Constr(0, (C.i(lu), C.b(o), C.b(be)))


def ctx(signers, lo, hi=None, datum=D, redeemer=R, purpose=None, validity=None):
    if validity is None:
        validity = C.interval_half_open(lo, hi if hi is not None else lo + 1_000_000)
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, O, 5_000_000)],
                     signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


def open_interval(lo, lo_closed, hi):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), lo_closed),
                                    C.bound(C.finite(hi), False)))


AFTER = LOCK + 1
BEFORE = LOCK - 1_000_000


NEGINF = C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), False),
                                      C.bound(C.finite(AFTER), False)))
NEGINF_POSINF = C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), False),
                                          C.bound(C.pos_inf(), True)))
cases = [
    ("owner after", ctx([O], AFTER), D, R, "accept", "accept"),  # vesting.ak:32-33 clawback unconditional
    ("owner before", ctx([O], BEFORE), D, R, "accept", "accept"),  # vesting.ak:32-33 clawback unconditional
    ("owner at lock", ctx([O], LOCK), D, R, "accept", "accept"),  # vesting.ak:32-33 clawback unconditional
    ("owner NegInf lower", ctx([O], AFTER, validity=NEGINF), D, R, "accept", "accept"),  # vesting.ak:32-33 clawback ignores validity
    ("owner NegInf..PosInf", ctx([O], AFTER, validity=NEGINF_POSINF), D, R, "accept", "accept"),  # vesting.ak:32-33 clawback ignores validity
    ("owner+beneficiary NegInf", ctx([O, BEN], AFTER, validity=NEGINF), D, R, "accept", "accept"),  # vesting.ak:32-33 owner leg
    ("owner after red=int", ctx([O], AFTER, redeemer=C.i(7)), D, C.i(7), "accept", "accept"),  # vesting.ak:25-25 redeemer ignored
    ("owner after red=bytes", ctx([O], AFTER, redeemer=C.b(bytes([1]))), D, C.b(bytes([1])), "accept", "accept"),  # vesting.ak:25-25 redeemer ignored
    ("beneficiary after", ctx([BEN], AFTER), D, R, "accept", "accept"),  # vesting.ak:35-36 valid_after strict >
    ("beneficiary before", ctx([BEN], BEFORE), D, R, "reject", "reject"),  # vesting.ak:35-36 valid_after fails
    ("beneficiary at lock", ctx([BEN], LOCK), D, R, "reject", "reject"),  # vesting.ak:35-36 strict > fails at equality
    ("beneficiary open lo=LU", ctx([BEN], AFTER, validity=open_interval(LOCK, False, LOCK + 1_000_000)), D, R, "accept", "accept"),  # vesting.ak:35-36 vodka valid_after open lower bound b >= t
    ("beneficiary open lo=LU-1", ctx([BEN], AFTER, validity=open_interval(LOCK - 1, False, LOCK + 1_000_000)), D, R, "reject", "reject"),  # vesting.ak:35-36 open lower bound below lock fails
    ("beneficiary NegInf lower", ctx([BEN], AFTER, validity=NEGINF), D, R, "reject", "reject"),  # vesting.ak:35-36 valid_after _ -> False; ValidityStart rejects infinite
    ("beneficiary closed+1 upper PosInf", ctx([BEN], AFTER, validity=C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(LOCK + 1), True), C.bound(C.pos_inf(), True)))), D, R, "accept", "accept"),  # vesting.ak:35-36 closed lower bound above lock
    ("beneficiary closed-5000", ctx([BEN], BEFORE), D, R, "reject", "reject"),  # vesting.ak:35-36 valid_after fails
    ("other after", ctx([X], AFTER), D, R, "reject", "reject"),  # vesting.ak:32-35 no leg
    ("none after", ctx([], AFTER), D, R, "reject", "reject"),  # vesting.ak:32-35 no leg
    ("owner after minting", ctx([O], AFTER, purpose=MINT), D, R, "reject", "reject"),  # vesting.ak:41-43 spend only
    ("owner after rewarding", ctx([O], AFTER, purpose=C.rewarding_script_info()), D, R, "reject", "reject"),  # vesting.ak:41-43 spend only
    ("owner after certifying", ctx([O], AFTER, purpose=C.certifying_script_info()), D, R, "reject", "reject"),  # vesting.ak:41-43 spend only
    ("owner after proposing", ctx([O], AFTER, purpose=C.proposing_script_info()), D, R, "reject", "reject"),  # vesting.ak:41-43 spend only
    ("owner datum-less", ctx([O], AFTER, datum=None), None, R, "reject", "reject"),  # vesting.ak:29-29 expect Some fails; DIM fails
    ("owner datum tag-1", ctx([O], AFTER, datum=C.Constr(1, (C.i(LOCK), C.b(O), C.b(BEN)))), C.Constr(1, (C.i(LOCK), C.b(O), C.b(BEN))), R, "reject", "reject"),  # vesting.ak:29-29 datum cast rejects tag
    ("owner datum arity-2", ctx([O], AFTER, datum=C.Constr(0, (C.i(LOCK), C.b(O)))), C.Constr(0, (C.i(LOCK), C.b(O))), R, "reject", "reject"),  # vesting.ak:29-29 datum cast rejects arity
    ("owner datum extra field", ctx([O], AFTER, datum=C.Constr(0, (C.i(LOCK), C.b(O), C.b(BEN), C.i(1)))), C.Constr(0, (C.i(LOCK), C.b(O), C.b(BEN), C.i(1))), R, "reject", "reject"),  # vesting.ak:29-29 Aiken expect checks arity
    ("owner datum int", ctx([O], AFTER, datum=C.i(7)), C.i(7), R, "reject", "reject"),  # vesting.ak:29-29 datum cast rejects non-Constr
    ("owner datum fields swapped", ctx([O], AFTER, datum=C.Constr(0, (C.b(O), C.i(LOCK), C.b(BEN)))), C.Constr(0, (C.b(O), C.i(LOCK), C.b(BEN))), R, "reject", "reject"),  # vesting.ak:29-29 datum cast rejects field types
    ("other-schedule datum(LU,X,Y) owner signs before", ctx([O], BEFORE, datum=dat(LOCK, X, Y)), dat(LOCK, X, Y), R, "reject", "reject"),  # vesting.ak:32-35 X owns, Y benefits; OW is neither
    ("other-schedule datum(LU,X,Y) owner signs after", ctx([O], AFTER, datum=dat(LOCK, X, Y)), dat(LOCK, X, Y), R, "reject", "reject"),  # vesting.ak:32-35 OW is neither owner nor beneficiary
    ("other-schedule datum(LU,X,Y) beneficiary signs after", ctx([BEN], AFTER, datum=dat(LOCK, X, Y)), dat(LOCK, X, Y), R, "reject", "reject"),  # vesting.ak:32-35 BE is neither owner nor beneficiary
    ("other-schedule datum(LU,X,Y) datum owner signs", ctx([X], BEFORE, datum=dat(LOCK, X, Y)), dat(LOCK, X, Y), R, "accept", "accept"),  # vesting.ak:32-33 key_signed(datum owner X)
    ("other-schedule datum(LU,X,Y) datum beneficiary signs after", ctx([Y], AFTER, datum=dat(LOCK, X, Y)), dat(LOCK, X, Y), R, "accept", "accept"),  # vesting.ak:35-36 key_signed(datum beneficiary Y), lock passed
    ("later-lock datum(LU+1e9) beneficiary signs early", ctx([BEN], AFTER, datum=dat(LOCK + 10**9, O, BEN)), dat(LOCK + 10**9, O, BEN), R, "reject", "reject"),  # vesting.ak:35-36 valid_after(datum lock) fails
    ("earlier-lock datum(LU-1e9) beneficiary signs", ctx([BEN], BEFORE, datum=dat(LOCK - 10**9, O, BEN)), dat(LOCK - 10**9, O, BEN), R, "accept", "accept"),  # vesting.ak:35-36 datum lock long passed
    ("swapped datum(LU,BE,OW) OW signs before", ctx([O], BEFORE, datum=dat(LOCK, BEN, O)), dat(LOCK, BEN, O), R, "reject", "reject"),  # vesting.ak:32-35 owner is BE (unsigned); OW is beneficiary, lock not passed
    ("swapped datum(LU,BE,OW) BE signs before", ctx([BEN], BEFORE, datum=dat(LOCK, BEN, O)), dat(LOCK, BEN, O), R, "accept", "accept"),  # vesting.ak:32-33 key_signed(datum owner BE)
    ("other-beneficiary datum(LU,OW,Y) BE signs after", ctx([BEN], AFTER, datum=dat(LOCK, O, Y)), dat(LOCK, O, Y), R, "reject", "reject"),  # vesting.ak:35-36 datum beneficiary Y unsigned
    ("datum(LU,X,OW) OW signs after lock", ctx([O], AFTER, datum=dat(LOCK, X, O)), dat(LOCK, X, O), R, "accept", "accept"),  # vesting.ak:35-36 datum beneficiary OW signed, lock passed
    ("datum(LU,X,OW) OW signs before lock", ctx([O], BEFORE, datum=dat(LOCK, X, O)), dat(LOCK, X, O), R, "reject", "reject"),  # vesting.ak:35-36 OW is beneficiary, lock not passed
    ("datum(0,X,Y) Y signs closed lo=1", ctx([Y], 1, 10**6, datum=dat(0, X, Y)), dat(0, X, Y), R, "accept", "accept"),  # vesting.ak:35-36 1 > 0 valid_after holds
    ("datum(0,X,Y) Y signs closed lo=0", ctx([Y], 0, 10**6, datum=dat(0, X, Y)), dat(0, X, Y), R, "reject", "reject"),  # vesting.ak:35-36 0 > 0 fails strict >
    ("owner after red=Constr1", ctx([O], AFTER, redeemer=R1), D, R1, "accept", "accept"),  # vesting.ak:25-26 redeemer ignored (nullary tag-1 shape)
    ("beneficiary before red=Constr1", ctx([BEN], BEFORE, redeemer=R1), D, R1, "reject", "reject"),  # vesting.ak:25-26 redeemer ignored; :35-36 valid_after fails
    ("datum owner 27-byte key signs (ByteArray has no width check)", ctx([bytes([0x0C]) * 27], BEFORE, datum=dat(LOCK, bytes([0x0C]) * 27, BEN)), dat(LOCK, bytes([0x0C]) * 27, BEN), R, "accept", "accept"),  # vesting.ak:18 owner: ByteArray
]

if __name__ == "__main__":
    arts = BLIB.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(BLIB.run_cases(TAG, UNIT, cases, arts, prefix=None))
