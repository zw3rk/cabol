# PROVENANCE (Wave 3c-3, open-world re-expression; mechanically checked):
#   unit: CU-154-plutus-apps-use-case-vesting
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Vesting.hs
#   fetched blob sha: 80c47c6fa214bd44af86dfaa5923acb013d78725 (origin: github; bytes fetched at the pinned commit)
#   source sha256: fd3fe01e7125ee757dbf1cf48f8fe6d029a5f88d731ca13015b3f152f7709577 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# Vesting.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Vesting.hs:77-81 KIND unit datum () (Constr tag 0 arity 0)
#   redeemer: Vesting.hs:77-81 KIND unit redeemer () (Constr tag 0 arity 0)
# WIRE-DATUM: Constr(tags=0|1;arity=0|1)|int @ Vesting.hs:77-81
# WIRE-REDEEMER: Constr(tags=0|1;arity=0|1)|int @ Vesting.hs:77-81
#   row 1: Vesting.hs:109-116,136-140
#   row 2: Vesting.hs:145
#   row 3: Vesting.hs:110-116
#   row 4: Vesting.hs:110-116,126-128
#   row 5: Vesting.hs:110-116
#   row 6: Vesting.hs:140
#   row 7: Vesting.hs:136-140
#   row 8: Vesting.hs:134
#   row 9: Vesting.hs:140
#   row 10: Vesting.hs:134
#   row 11: Vesting.hs:110-116
#   row 12: Vesting.hs:134-140
#   row 13: Vesting.hs:140
#   row 14: Vesting.hs:140
#   row 15: Vesting.hs:140
#   row 16: Vesting.hs:126-128,140
#   row 17: Vesting.hs:126-128,140
#   row 18: Vesting.hs:110-116
#   row 19: Vesting.hs:110-116
#   row 20: Vesting.hs:110-116
#   row 21: Vesting.hs:136-140
#   row 22: Vesting.hs:145
#   row 23: Vesting.hs:145
#   row 24: Vesting.hs:145
#   row 25: Vesting.hs:134
#   row 26: Vesting.hs:134
#   row 27: Vesting.hs:134
#   row 28: Vesting.hs:77-81
#   row 29: Vesting.hs:77-81
#   row 30: Vesting.hs:77-81
#   row 31: Vesting.hs:77-81
#   row 32: Vesting.hs:77-81
#   row 33: Vesting.hs:77-81
#   row 34: Vesting.hs:110-116
#   row 35: Vesting.hs:110-116
#   row 36: Vesting.hs:110-116,126-128
#   row 37: Vesting.hs:110-116,126-128
#!/usr/bin/env python3
"""Battery CU-154 plutus-apps Vesting (Wave 3d-2: OPEN unit decoders + raw validity bounds).

Oracle: pinned original Vesting.hs @ dbafa0ff, validate (Vesting.hs:130-146):
validate VestingParams{t1, t2, owner} () () ctx =
  valueLockedBy txInfo (ownHash ctx) `geq` (remainingFrom t1 range + remainingFrom t2 range)
  && txSignedBy txInfo owner.
remainingFrom t = amount - availableFrom t (Vesting.hs:126-128); availableFrom
releases the whole tranche exactly when Interval.from date contains the
validity range, i.e. when the range has a finite lower bound at or after the
tranche date (Vesting.hs:110-116). valueLockedBy sums the value of every
output at the own script credential (Vesting.hs:134); Value.geq compares every
asset (Vesting.hs:140). Datum and redeemer are () (Vesting.hs:77-81) and the
instance is the script parameter VestingParams (Vesting.hs:84-97, :152-154).
The original is a Plutus V2 script run on V3 contexts: the verdicts are a
source-derived oracle (the original was not executed on this wire); only the
V2/V3-shared reads (outputs, validity range, signatories, own input) are used.

Instance (the --params sidecar, generated here at runtime): owner = K_OWN,
tranche 1 = date 1000, 100_000_000 lovelace + 5 units of CUR/TOK; tranche 2 =
date 2000, 100_000_000 lovelace + 7 units of CUR/TOK. The artifact carries the
tranche Values as lovelace plus one native asset class (disclosed narrowing:
the source Value is an arbitrary multi-asset map).

Wave 3d-2: the unit datum/redeemer () is declared OPEN (the plutus-tx ()
decoder checks the constructor index only, so Constr 0 with a field is
accepted by both), and the tranche release test reads the RAW validity bound
(Ctx.RawValidity: finite t releases iff t >= date, whatever the closure flag),
as Interval.contains compares raw lower bounds. No disclosed rows remain. The
tranche Values are carried as lovelace plus one native asset class (a stated
instance narrowing of the source's arbitrary multi-asset Value).

NOT FED: datum-less spends and non-spending purposes (not ledger-reachable for
the V2 spending validator, whose script input carries its datum); a datum or
redeemer of zero fields with a constructor tag other than 0 or 1.
"""
import json
import os
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
import sys
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-154-plutus-apps-use-case-vesting"
TAG = "cu154"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

K_OWN = bytes.fromhex("a1" * 28)
K_OTHER = bytes.fromhex("b2" * 28)
CUR = bytes.fromhex("77" * 28)
TOK = b"vest"
OTHER_CUR = bytes.fromhex("66" * 28)
SCRIPT = bytes.fromhex("5c" * 28)
OTHER_SCRIPT = bytes.fromhex("5d" * 28)
TXID = bytes.fromhex("54" * 32)
OTHER_TXID = bytes.fromhex("55" * 32)
T1, T2 = 1000, 2000
ADA1 = ADA2 = 100_000_000
Q1, Q2 = 5, 7
TOTAL_ADA, TOTAL_Q = ADA1 + ADA2, Q1 + Q2

os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu154.params.json")
with open(_sidecar, "w") as _f:
    json.dump({"Owner": K_OWN.hex(), "T1Date": T1, "T1Ada": ADA1,
               "T2Date": T2, "T2Ada": ADA2, "Cur": CUR.hex(),
               "Tok": TOK.hex(), "T1Qty": Q1, "T2Qty": Q2}, _f)

U = C.Constr(0, ())
D0 = U


def value(lovelace, qty=0, other=0):
    """Value Map: lovelace first, then (policy, name, qty) entries sorted by policy."""
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    assets = []
    if other:
        assets.append((OTHER_CUR, b"zzz", other))
    if qty:
        assets.append((CUR, TOK, qty))
    for pol, name, q in sorted(assets):
        pairs.append((C.b(pol), C.Map(((C.b(name), C.i(q)),))))
    return C.Map(tuple(pairs))


def addr(cred_script, h, staked=False):
    cred = C.Constr(1, (C.b(h),)) if cred_script else C.Constr(0, (C.b(h),))
    stake = (C.just(C.Constr(0, (C.Constr(0, (C.b(bytes([0x11]) * 28),)),)))
             if staked else C.nothing())
    return C.Constr(0, (cred, stake))


def txout(a, val):
    return C.Constr(0, (a, val, C.Constr(0, ()), C.nothing()))


def txin(txid, idx, a, val):
    return C.Constr(0, (C.tx_out_ref(txid, idx), txout(a, val)))


OWN = txin(TXID, 0, addr(True, SCRIPT), value(TOTAL_ADA, TOTAL_Q))


def lock(ada, qty=0, **kw):
    """An output that re-locks value at the vesting script credential."""
    return txout(addr(True, SCRIPT, kw.get("staked", False)), value(ada, qty, kw.get("other", 0)))


def iv(lo, lo_closed=True, hi=None, hi_closed=False):
    hi = lo + 1_000_000 if hi is None else hi
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), lo_closed), C.bound(C.finite(hi), hi_closed)))


NEG = C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), True), C.bound(C.finite(1_000_000), False)))
FULL = C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(T2), True), C.bound(C.pos_inf(), True)))


def sctx(validity, outputs=(), signers=(K_OWN,), redeemer=U, dat=D0, inputs=None, refs=()):
    info = C.tx_info(inputs=list(inputs) if inputs is not None else [OWN],
                     reference_inputs=list(refs), outputs=list(outputs),
                     signatories=list(signers), validity=validity, tx_id=OTHER_TXID)
    return C.script_context(info, redeemer, C.spending_script_info(TXID, 0, dat))


FULL_LOCK = [lock(TOTAL_ADA, TOTAL_Q)]

cases = [
    ("fully vested at lo=T2 boundary, owner signs, nothing re-locked", sctx(iv(T2)), D0, U, "accept", "accept"),  # Vesting.hs:109-116,136-140 both tranches released, remainingExpected is zero
    ("fully vested, owner among other signers", sctx(iv(T2 + 5000), signers=(K_OTHER, K_OWN)), D0, U, "accept", "accept"),  # Vesting.hs:145 txSignedBy is membership in the signatories
    ("fully vested with an unbounded upper bound", sctx(FULL), D0, U, "accept", "accept"),  # Vesting.hs:110-116 Interval.from contains a range open above
    ("between dates at lo=T1 boundary, tranche 2 re-locked", sctx(iv(T1), outputs=[lock(ADA2, Q2)]), D0, U, "accept", "accept"),  # Vesting.hs:110-116,126-128 tranche 1 released at its date, tranche 2 stays owed
    ("between dates lo=1999, tranche 2 re-locked", sctx(iv(T2 - 1), outputs=[lock(ADA2, Q2)]), D0, U, "accept", "accept"),  # Vesting.hs:110-116 one before the second date tranche 2 is still owed
    ("between dates with surplus value re-locked", sctx(iv(1500), outputs=[lock(ADA2 + 5, Q2 + 1)]), D0, U, "accept", "accept"),  # Vesting.hs:140 geq holds for more than expected
    ("before both dates, full value re-locked", sctx(iv(500), outputs=FULL_LOCK), D0, U, "accept", "accept"),  # Vesting.hs:136-140 nothing released, the whole total stays locked
    ("before both dates, re-lock split over two script outputs", sctx(iv(500), outputs=[lock(ADA1, Q1), lock(ADA2, Q2)]), D0, U, "accept", "accept"),  # Vesting.hs:134 valueLockedBy sums every script output
    ("before both dates, re-lock carries an extra asset", sctx(iv(500), outputs=[lock(TOTAL_ADA, TOTAL_Q, other=3)]), D0, U, "accept", "accept"),  # Vesting.hs:140 geq ignores assets the expected value lacks
    ("before both dates, re-lock at the script credential with a stake part", sctx(iv(500), outputs=[lock(TOTAL_ADA, TOTAL_Q, staked=True)]), D0, U, "accept", "accept"),  # Vesting.hs:134 valueLockedBy matches the script credential only
    ("unbounded lower bound, full value re-locked", sctx(NEG, outputs=FULL_LOCK), D0, U, "accept", "accept"),  # Vesting.hs:110-116 no finite lower bound releases nothing
    ("before both dates, nothing re-locked (value only in the spent input)", sctx(iv(500)), D0, U, "reject", "reject"),  # Vesting.hs:134-140 only outputs count toward valueLockedBy, the input carries the total
    ("before both dates, one lovelace short", sctx(iv(500), outputs=[lock(TOTAL_ADA - 1, TOTAL_Q)]), D0, U, "reject", "reject"),  # Vesting.hs:140 geq on the lovelace component
    ("before both dates, one native unit short", sctx(iv(500), outputs=[lock(TOTAL_ADA, TOTAL_Q - 1)]), D0, U, "reject", "reject"),  # Vesting.hs:140 geq on the native asset component
    ("before both dates, lovelace re-locked without the native asset", sctx(iv(500), outputs=[lock(TOTAL_ADA, 0)]), D0, U, "reject", "reject"),  # Vesting.hs:140 geq compares every asset
    ("between dates, one lovelace short", sctx(iv(1500), outputs=[lock(ADA2 - 1, Q2)]), D0, U, "reject", "reject"),  # Vesting.hs:126-128,140 tranche 2 amount still owed
    ("between dates, one native unit short", sctx(iv(1500), outputs=[lock(ADA2, Q2 - 1)]), D0, U, "reject", "reject"),  # Vesting.hs:126-128,140 tranche 2 native amount still owed
    ("lo=1999, nothing re-locked", sctx(iv(T2 - 1)), D0, U, "reject", "reject"),  # Vesting.hs:110-116 tranche 2 is released from its date, not before
    ("lo=T1-1, only tranche 2 share re-locked", sctx(iv(T1 - 1), outputs=[lock(ADA2, Q2)]), D0, U, "reject", "reject"),  # Vesting.hs:110-116 tranche 1 is not yet released
    ("unbounded lower bound, nothing re-locked", sctx(NEG), D0, U, "reject", "reject"),  # Vesting.hs:110-116 an unbounded lower bound releases nothing
    ("unbounded lower bound, only tranche 2 share re-locked", sctx(NEG, outputs=[lock(ADA2, Q2)]), D0, U, "reject", "reject"),  # Vesting.hs:136-140 the full total stays owed
    ("fully vested, unsigned", sctx(iv(T2), signers=()), D0, U, "reject", "reject"),  # Vesting.hs:145 owner must sign
    ("fully vested, other party signs", sctx(iv(T2), signers=(K_OTHER,)), D0, U, "reject", "reject"),  # Vesting.hs:145 owner must sign
    ("before both dates, full re-lock but unsigned", sctx(iv(500), outputs=FULL_LOCK, signers=()), D0, U, "reject", "reject"),  # Vesting.hs:145 value leg alone does not suffice
    ("before both dates, full value paid to another script", sctx(iv(500), outputs=[txout(addr(True, OTHER_SCRIPT), value(TOTAL_ADA, TOTAL_Q))]), D0, U, "reject", "reject"),  # Vesting.hs:134 valueLockedBy reads the own script credential only
    ("before both dates, full value paid to the owner key address", sctx(iv(500), outputs=[txout(addr(False, K_OWN), value(TOTAL_ADA, TOTAL_Q))]), D0, U, "reject", "reject"),  # Vesting.hs:134 a key output is not locked by the script
    ("fully vested, own input absent from the transaction", sctx(iv(T2), inputs=[txin(OTHER_TXID, 1, addr(True, OTHER_SCRIPT), value(1))]), D0, U, "reject", "reject"),  # Vesting.hs:134 ownHash fails when the spent input is not found
    ("fully vested, integer datum", sctx(iv(T2), dat=C.i(3)), C.i(3), U, "reject", "reject"),  # Vesting.hs:77-81 the datum is the unit type ()
    ("fully vested, datum Constr 1 with no fields", sctx(iv(T2), dat=C.Constr(1, ())), C.Constr(1, ()), U, "reject", "reject"),  # Vesting.hs:77-81 the unit datum is constructor index 0
    ("fully vested, integer redeemer", sctx(iv(T2), redeemer=C.i(5)), D0, C.i(5), "reject", "reject"),  # Vesting.hs:77-81 the redeemer is the unit type ()
    ("fully vested, redeemer Constr 1 with no fields", sctx(iv(T2), redeemer=C.Constr(1, ())), D0, C.Constr(1, ()), "reject", "reject"),  # Vesting.hs:77-81 the unit redeemer is constructor index 0
    ("fully vested, datum Constr 0 with a field ", sctx(iv(T2), dat=C.Constr(0, (C.i(1),))), C.Constr(0, (C.i(1),)), U, "accept", "accept"),  # Vesting.hs:77-81 family ruling: the plutus-tx () decoder checks the constructor index only; the artifact declares Unit OPEN and ignores the field
    ("fully vested, redeemer Constr 0 with a field ", sctx(iv(T2), redeemer=C.Constr(0, (C.i(1),))), D0, C.Constr(0, (C.i(1),)), "accept", "accept"),  # Vesting.hs:77-81 family ruling: the plutus-tx () decoder checks the constructor index only; the artifact declares Unit OPEN and ignores the field
    ("open lower bound (T2-1,False), nothing re-locked: raw bound is below the second date", sctx(C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(T2 - 1), False), C.bound(C.finite(T2 + 1_000_000), False)))), D0, U, "reject", "reject"),  # Vesting.hs:110-116 raw lower bound T2-1 is before the second date; the artifact compares the raw bound, not t+1
    ("open lower bound (T2,False), nothing re-locked: open bound at the date still releases", sctx(C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(T2), False), C.bound(C.finite(T2 + 1_000_000), False)))), D0, U, "accept", "accept"),  # Vesting.hs:110-116 Interval.from T2 (closed) starts before the open (T2 range, so it contains it
    ("open lower bound (T1,False), only tranche 2 re-locked: open bound at the first date releases tranche 1", sctx(C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(T1), False), C.bound(C.finite(T1 + 1_000), False))), outputs=[lock(ADA2, Q2)]), D0, U, "accept", "accept"),  # Vesting.hs:110-116,126-128 raw lower bound T1 is not before the first date
    ("open lower bound (T1-1,False), only tranche 2 re-locked: tranche 1 still owed", sctx(C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(T1 - 1), False), C.bound(C.finite(T1 + 1_000), False))), outputs=[lock(ADA2, Q2)]), D0, U, "reject", "reject"),  # Vesting.hs:110-116,126-128 raw lower bound T1-1 is before the first date
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
