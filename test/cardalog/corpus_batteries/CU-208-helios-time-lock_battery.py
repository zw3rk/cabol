# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-208-helios-time-lock):
#   unit: CU-208-helios-time-lock
#   original: wowica/helios-time-lock @ 877a24b54b6dc087bcc8487e592090e59d8f8973 : validator.hl
#   fetched blob sha: 02b978b5840713748225e9b2e7d5442a4a2b9636 (origin: github)
#   source sha256: 6c60442980c5836c11c6a4befaa95ea3d910bed908099e2b7f28beaf51c9b893
#     (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none parameterised. TIME_LOCK/OWNER/BENEFICIARY consts are
# deployment template placeholders substituted off-chain (validator.js);
# the schedule rides on the spent datum. State schema comes from the
# sibling time_lock_datum_v1 datum module.
# SOURCE COPY: repo artifact (r31: sibling installed, E3102 retired; the
# pre-existing two-clause unit plus a -inf-lower owner clause matching the
# bound head). is_after is strict on the effective lower bound (Helios
# 0.10.6 lowering, header); the owner leg LockUntil >= From is its exact
# complement on finite bounds, and the lower_is_neginf clause renders the
# NegInf -> false arm.
# WIRE SHAPE (verified row-by-row against the fetched original validator.hl):
# ENCODER (original type definitions fixing tag/arity/field order): Datum{lockUntil, owner, beneficiary} (validator.hl:3-7); main(datum, ctx) (validator.hl:18-29)
#   datum: Datum { lockUntil: Time, owner: PubKeyHash,
#     beneficiary: PubKeyHash }, Constr 0
#   redeemer: none (main takes datum and ctx only)
#   after the lock (is_after true): beneficiary signs (:22-24)
#   otherwise: owner signs (:25-27)
#   is_after is strict on the effective lower bound: closed L -> L > lock;
#   open L -> L+1 > lock; so a straddling range takes the owner leg
# WIRE-DATUM: Constr(tags=0;arity=3) @ validator.hl:3-7 | none @ validator.hl:3-7
#   (row 7 negative control: absent datum, owner signs: both REJECT)
# WIRE-REDEEMER: none @ validator.hl:18 | Constr(tags=0;arity=0) @ validator.hl:18
#   (rows feed Constr 0: the redeemer is ignored by main(datum, ctx))
#   row 1: validator.hl:25-27 (owner, range ends at lock-1: both ACCEPT)
#   row 2: validator.hl:25-27 (owner, closed upper = lock: both ACCEPT)
#   row 3: validator.hl:22-24 (owner, range starts at lock+1: both REJECT)
#   row 4: validator.hl:22-24 (beneficiary, lower = lock+1: both ACCEPT)
#   row 5: validator.hl:22-24 (beneficiary, closed lower = lock, strict: both REJECT)
#   row 6: validator.hl:22-28 (stranger after lock: both REJECT)
#   row 7: validator.hl:3-7 (datum absent, Datum typed param: both REJECT)
#   row 8: validator.hl:25-27 (owner, straddling range, else-branch: both ACCEPT)
#   row 9: validator.hl:25-27 (owner, +inf upper below lock, else-branch: both ACCEPT)
#   row 10: validator.hl:1 (minting purpose, spending-only: both REJECT)
"""Battery CU-208-helios-time-lock (FAITHFUL: all 10 rows match).

Oracle: pinned original validator.hl @ 877a24b5 (29 lines, read directly).
The pre-existing two-clause unit needed only the sibling to compile.
10 rows, dflt/-O1 agree.
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-208-helios-time-lock"
TAG = "cu208"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "validator.hl"

SCRIPT = "ee" * 28
OWNR = "01" * 28
BENF = "02" * 28
STR = "99" * 28
L = 1000000


def d(lock=L, o=OWNR, b=BENF):
    return "Constr 0 [I %d, B #%s, B #%s]" % (lock, o, b)


def c(sigs, r=None, datum=None, purpose=None):
    dd = datum if datum is not None else d()
    ins = [txin(OWN, 0, txout(SCRIPT, 5000000, script=True, datum="Constr 2 [%s]" % dd))]
    return (ctx(ins, [txout(BENF, 4000000)], sigs=sigs, redeemer="Constr 0 []", range_=r,
                purpose=purpose or spend(datum=dd)),
            dd, "Constr 0 []")


def c_absent():
    """Row 7 fed tuple at module scope (absent datum: Nothing purpose).

    Built here -- not in __main__ -- so the importable module rows equal
    the reported rows the live checker re-evaluates.
    """
    return (ctx([txin(OWN, 0, txout(SCRIPT, 5000000, script=True, datum="Constr 0 []"))],
                [txout(BENF, 4000000)], sigs=[OWNR], redeemer="Constr 0 []",
                range_=rng(None, ub(L - 1)), purpose=spend(datum=None)),
            None, "Constr 0 []")


rows = [
  ("owner signs, range ends at lock-1", "Accept", "Accept", c([OWNR], rng(None, ub(L - 1))), ORIG + ":25-27 owner leg"),
  ("owner signs, closed upper = lock", "Accept", "Accept", c([OWNR], rng(lb(L - 100), ub(L))), ORIG + ":25-27"),
  ("owner signs, range starts at lock+1 [after lock]", "Reject", "Reject", c([OWNR], rng(lb(L + 1))), ORIG + ":22-24 beneficiary only"),
  ("beneficiary signs, lower = lock+1", "Accept", "Accept", c([BENF], rng(lb(L + 1))), ORIG + ":22-24"),
  ("beneficiary signs, closed lower = lock", "Reject", "Reject", c([BENF], rng(lb(L))), ORIG + ":is_after strict"),
  ("stranger signs after lock", "Reject", "Reject", c([STR], rng(lb(L + 5))), ORIG + ":22-28"),
  ("datum absent, owner signs", "Reject", "Reject", c_absent(), ORIG + ":Datum typed param"),
  ("owner signs, straddling range", "Accept", "Accept", c([OWNR], rng(lb(L - 5), ub(L + 5))), ORIG + ":25-27 else-branch"),
  ("owner signs, +inf upper, lower below lock", "Accept", "Accept", c([OWNR], rng(lb(L - 5))), ORIG + ":25-27 else-branch"),
  ("minting purpose, beneficiary signs", "Reject", "Reject", c([BENF], rng(lb(L + 1)), purpose="Constr 0 [B #%s]" % SCRIPT), ORIG + ":1 spending"),
]

if __name__ == "__main__":
    br = [(n, "accept" if o == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
