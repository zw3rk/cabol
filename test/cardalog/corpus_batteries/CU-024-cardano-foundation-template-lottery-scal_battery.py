# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-024-cardano-foundation-template-lottery-scal):
#   unit: CU-024-cardano-foundation-template-lottery-scal
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : lottery/fullstack/scalus/LotteryValidator.scala
#   fetched blob sha: cc4eb4a5d4fa0f1c3a82760e8b4dec37b9fbd6b2 (origin: github)
#   source sha256: 11e898905bd2c7233ab4eba78c5475d69934950e0c0edaa575ed8d4201771bd3
#     (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none parameterised (spend signature carries only datum,
# redeemer, tx info and own reference, LotteryValidator.scala:70-75).
# State schema comes from the sibling cu024_lottery_state_v1 datum module.
# SOURCE COPY: repo artifact (r31: PlayerOneRevealed + Timeout leg exact;
# every other leg fail-closed).
# WIRE SHAPE (verified row-by-row against the fetched original LotteryValidator.scala):
# ENCODER (original type definitions fixing tag/arity/field order): State(playerOneSecret, playerTwoSecret, revealDeadline, lotteryState) (LotteryValidator.scala:15-26,80); redeemer tags 0-3 (LotteryValidator.scala:29-33); Timeout leg (LotteryValidator.scala:221-237)
#   datum: State(playerOneSecret, playerTwoSecret, revealDeadline,
#     lotteryState), required via datum.getOrFail (:80); LotteryState =
#     Empty 0 / PlayerOneRevealed(length, pkh) 1 / PlayerTwoRevealed 2
#   redeemer: RevealPlayerOne 0 / RevealPlayerTwo 1 / Lose 2 / Timeout 3
#   Timeout (:221-237): sha2_256(preimage) == playerOneSecret (:223-225),
#     tx.validRange.isEntirelyAfter(revealDeadline) (:227-230),
#     paysAtLeast(tx, playerOnePkh, pot) with pot = own input lovelace
#     (:234-237; anti-theft pin, :231-233)
#   disclosed gaps: Empty + RevealPlayerOne continuation leg (:84-128)
#     and PlayerOneRevealed + Lose leg (:203-219) have no clause
#     (fail-closed under-accepts, rows 1 and 3)
# WIRE-DATUM: Constr(tags=0;arity=4) @ LotteryValidator.scala:84-128 | none @ LotteryValidator.scala:80
#   (State(playerOneSecret, playerTwoSecret, revealDeadline, lotteryState):
#   Constr tag 0 arity 4; lotteryState nests Constr tags 0..2, arities 0..1
#   (Empty 0 / PlayerOneRevealed 1 / PlayerTwoRevealed 2); row 8 feeds an
#   absent datum, which getOrFail rejects)
# WIRE-REDEEMER: Constr(tags=0..3;arity=0..2) @ LotteryValidator.scala:29-33
#   row 1: LotteryValidator.scala:84-128 (Empty + RevealPlayerOne honest: disclosed fail-closed)
#   row 2: LotteryValidator.scala:221-237 (Timeout(pre1), pot to P1: both ACCEPT)
#   row 3: LotteryValidator.scala:203-219 (Lose leg: disclosed fail-closed)
#   row 4: LotteryValidator.scala:88-89 (wrong preimage: both REJECT)
#   row 5: LotteryValidator.scala:227-230 (Timeout before deadline: both REJECT)
#   row 6: LotteryValidator.scala:234-237 (Timeout pays stranger: both REJECT)
#   row 7: LotteryValidator.scala:174-175 (Empty + Lose: both REJECT)
#   row 8: LotteryValidator.scala:80 (datum absent, getOrFail: both REJECT)
#   row 9: LotteryValidator.scala:234-237 (Timeout pot-1, paysAtLeast: both REJECT)
#   row 10: LotteryValidator.scala:227-230 (Timeout lower = deadline closed, strict: both REJECT)
#   row 11: LotteryValidator.scala:227-230 (Timeout lower = deadline+1: both ACCEPT)
#   row 12: LotteryValidator.scala:223-225 (Timeout wrong preimage: both REJECT)
"""Battery CU-024-cardano-foundation-template-lottery-scal (PARTIAL:
Timeout leg 10/12 match; Reveal/Lose legs disclosed fail-closed).

Oracle: pinned original LotteryValidator.scala @ cbc86fc5 (reviewer 12-row
table, review-r30 q3/C/p024t.py: mismatches only rows 1 and 3).
12 rows, dflt/-O1 agree.
"""
import os
import sys
import hashlib
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-024-cardano-foundation-template-lottery-scal"
TAG = "cu024"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "LotteryValidator.scala"

SCRIPT = "ee" * 28
P1 = "a1" * 28
pre1 = b"alpha-preimage-of-player-one-32by"
pre2 = b"beta-preimage-player-two-33bytes!!"
s1 = hashlib.sha256(pre1).hexdigest()
s2 = hashlib.sha256(pre2).hexdigest()
DL = 1000000
POT = 20000000


def state(ls):
    return "Constr 0 [B #%s, B #%s, I %d, %s]" % (s1, s2, DL, ls)


EMPTY = "Constr 0 []"
P1R = "Constr 1 [I %d, B #%s]" % (len(pre1), P1)


def c(datum_ls, red, outs, sigs=(), r=None, datum_present=True):
    ins = [txin(OWN, 0, txout(SCRIPT, POT, script=True, datum="Constr 2 [%s]" % state(datum_ls)))]
    return (ctx(ins, outs, sigs=sigs, redeemer=red, range_=r,
                purpose=spend(datum=state(datum_ls) if datum_present else None)),
            state(datum_ls) if datum_present else None, red)


cont = [txout(SCRIPT, POT, script=True, datum="Constr 2 [%s]" % state(P1R))]
after = rng(lb(DL + 1000))
before = rng(None, ub(DL - 1000))

rows = [
  ("Empty + RevealPlayerOne honest, continuation, P1 signs", "Accept", "Reject", c(EMPTY, "Constr 0 [B #%s]" % pre1.hex(), cont, [P1]), ORIG + ":84-128"),
  ("P1Revealed + Timeout(pre1) after deadline, pays P1 pot", "Accept", "Accept", c(P1R, "Constr 3 [B #%s]" % pre1.hex(), [txout(P1, POT)], r=after), ORIG + ":221-237"),
  ("P1Revealed + Lose(pre2, 0) output0 to P1 >= pot", "Accept", "Reject", c(P1R, "Constr 2 [B #%s, I 0]" % pre2.hex(), [txout(P1, POT)]), ORIG + ":203-219"),
  ("Empty + RevealPlayerOne wrong preimage", "Reject", "Reject", c(EMPTY, "Constr 0 [B #%s]" % pre2.hex(), cont, [P1]), ORIG + ":88-89"),
  ("P1Revealed + Timeout before deadline", "Reject", "Reject", c(P1R, "Constr 3 [B #%s]" % pre1.hex(), [txout(P1, POT)], r=before), ORIG + ":227-230"),
  ("P1Revealed + Timeout pays stranger", "Reject", "Reject", c(P1R, "Constr 3 [B #%s]" % pre1.hex(), [txout("99" * 28, POT)], r=after), ORIG + ":234-237"),
  ("Empty + Lose", "Reject", "Reject", c(EMPTY, "Constr 2 [B #%s, I 0]" % pre2.hex(), [txout(P1, POT)]), ORIG + ":174-175"),
  ("datum absent", "Reject", "Reject", c(EMPTY, "Constr 0 [B #%s]" % pre1.hex(), cont, [P1], datum_present=False), ORIG + ":80 getOrFail"),
  ("P1Revealed + Timeout, pays P1 pot-1", "Reject", "Reject", c(P1R, "Constr 3 [B #%s]" % pre1.hex(), [txout(P1, POT - 1)], r=after), ORIG + ":234-237 paysAtLeast"),
  ("P1Revealed + Timeout, lower bound = deadline (closed)", "Reject", "Reject", c(P1R, "Constr 3 [B #%s]" % pre1.hex(), [txout(P1, POT)], r=rng(lb(DL))), ORIG + ":isEntirelyAfter strict"),
  ("P1Revealed + Timeout, lower = deadline+1", "Accept", "Accept", c(P1R, "Constr 3 [B #%s]" % pre1.hex(), [txout(P1, POT)], r=rng(lb(DL + 1))), ORIG + ":isEntirelyAfter"),
  ("P1Revealed + Timeout wrong preimage", "Reject", "Reject", c(P1R, "Constr 3 [B #%s]" % pre2.hex(), [txout(P1, POT)], r=after), ORIG + ":223-225"),
]

if __name__ == "__main__":
    br = [(n, "accept" if o == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
