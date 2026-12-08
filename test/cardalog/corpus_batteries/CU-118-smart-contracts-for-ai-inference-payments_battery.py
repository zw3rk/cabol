# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-118-smart-contracts-for-ai-inference-payments):
#   unit: CU-118-smart-contracts-for-ai-inference-payments
#   original: unboundedmarket/Smart-Contracts-for-AI @ 85fd9d2bf2632e517fcfc701291a37e3a7c84bf0 : onchain/contract.py
#   fetched blob sha: 4f9b77aea9e09d2dfcf7b9a5b9fbac7105ad82f1 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b11f066ab10c8bf878d0d15db6726811d8a637b9a96a117386cdcf41b42e2017 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none parameterised (datum-borne config; schema rides the
# sibling subscription_datum_v1 module).
# SOURCE COPY: repo artifact (w3a open-world port: strict-cast datum and
# redeemer; UpdateSubscription, UnlockPayment and PauseResumeSubscription
# legs exact).
# WIRE SHAPE (verified row-by-row against the fetched original contract.py,
# with FinitePOSIXTime(t) = Constr 1 [I t] confirmed against the pinned
# opshin 0.27.2 prelude: FinitePOSIXTime CONSTR_ID = 1 over int-like
# POSIXTime; FinitePOSIXTime(1000).to_cbor_hex() = d87a9f1903e8ff):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Subscription(owner, model, payDate, interval, amount, token, paused, lastStart) (contract.py:50-60)
#   redeemer: Unlock 0 [I,I] / UpdateSubscription 1 [] / PauseResume 2 [bool] (contract.py:62-64,178-179)
#   update (:68-73): owner signs
#   unlock (:75-116): model signs, funds/datum gates; pause (:118-146): model signs + datum transition; resume (:148-172): model signs + extended date
# WIRE-DATUM: Constr(tags=0;arity=8) @ contract.py:50-60 | Constr(tags=9;arity=0) @ contract.py:58-60
#   (nested FinitePOSIXTime(t) = Constr(tags=1;arity=1) per the opshin prelude: CONSTR_ID = 1 over
#   int-like POSIXTime; confirmed against pinned opshin 0.27.2: FinitePOSIXTime(1000).to_cbor_hex() = d87a9f1903e8ff)
#   (row 8 negative control: malformed datum tag 9: both REJECT)
# WIRE-REDEEMER: Constr(tags=0..3;arity=0..2) @ contract.py:62-64 @ contract.py:178-179
#   (row 6 negative control: bad redeemer tag 3: both REJECT)
#   row 1: contract.py:68-73 (update-owner-signs: both ACCEPT)
#   row 2: contract.py:71 (update-owner-absent: both REJECT)
#   row 3: contract.py:71 (update-nobody-signs: both REJECT)
#   row 4: contract.py:75-116 (unlock-honest: both ACCEPT)
#   row 12: contract.py:82-85 (unlock, model does not sign: both REJECT)
#   row 13: contract.py:88 (unlock, paused datum: both REJECT)
#   row 14: contract.py:90-92 (unlock, validity before paydate: both REJECT)
#   row 15: contract.py:99-100 (unlock, output keeps only 400 of 1000-500: both REJECT)
#   row 16: contract.py:78-79 (unlock, input index out of range: both REJECT)
#   row 5: contract.py:118-146 (pause-honest: both ACCEPT)
#   row 17: contract.py:148-172 (resume-honest: both ACCEPT)
#   row 18: contract.py:133-135 (pause, already paused: both REJECT)
#   row 19: contract.py:147-149 (resume, not paused: both REJECT)
#   row 20: contract.py:122 (pause, owner signs instead of model: both REJECT)
#   row 21: contract.py:173-175 (pause, funds drained: both REJECT)
#   row 22: contract.py:169-170 (pause, output datum paydate wrong: both REJECT)
#   row 23: contract.py:131 (pause, infinite validity lower has no .time: both REJECT)
#   row 24: contract.py:62-64 (pause, non-bool payload: both REJECT)
#   row 6: contract.py:178-179 (bad tag3: both REJECT)
#   row 7: contract.py:66 (minting purpose: both REJECT)
#   row 8: contract.py:58-60 (malformed datum tag9: both REJECT)
#   row 9: contract.py:21-28 (update with a payload field: both REJECT)
#   row 10: contract.py:71 (update, owner and model both sign: both ACCEPT)
#   row 11: contract.py:45 (update, owner field an integer: both REJECT)
#   row 25: contract.py:50-60 (bare-int paydate is not FinitePOSIXTime: both REJECT)
#   row 26: contract.py:50-60 (tag-0 paydate is not FinitePOSIXTime: both REJECT)
"""Battery CU-118-smart-contracts-for-ai-inference-payments (FAITHFUL: Update/Unlock/Pause/Resume exact).

Oracle: pinned original contract.py @ 85fd9d2b. The artifact is an open-world
Prolog port: strict-cast SubscriptionDatum (tag, arity, key hashes, integer
fields, token pair, paused flag, FinitePOSIXTime fields as Constr 1 [I])
and PaymentRedeemer; UpdateSubscription is exact (the owner signs,
contract.py:68-73); UnlockPayment is exact (model signs, not paused, matured
date, indexed token floor); PauseResumeSubscription is exact (model signs,
singled input/output at positions 0, finite validity lower as current time,
funds preserved, full output-datum field equality against the expected pause
or resume datum).
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-118-smart-contracts-for-ai-inference-payments"
TAG = "cu118"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "contract.py"

OWNER = "61" * 28
MODEL = "62" * 28
POL = "63" * 28
PAYDATE = 1000
TOKEN = "Constr 0 [B #%s, B #abcd]" % POL
NOTPAUSED = "Constr 0 []"
PAUSED = "Constr 1 []"


def FIN(t):
    return "Constr 1 [I %d]" % t


DAT = "Constr 0 [B #%s, B #%s, %s, I 100, I 500, %s, %s, %s]" % (OWNER, MODEL, FIN(PAYDATE), TOKEN, NOTPAUSED, FIN(0))
DAT_BADOWNER = "Constr 0 [I 7, B #%s, %s, I 100, I 500, %s, %s, %s]" % (MODEL, FIN(PAYDATE), TOKEN, NOTPAUSED, FIN(0))
DAT_BAREDATE = "Constr 0 [B #%s, B #%s, I %d, I 100, I 500, %s, %s, %s]" % (OWNER, MODEL, PAYDATE, TOKEN, NOTPAUSED, FIN(0))
DAT_TAG0DATE = "Constr 0 [B #%s, B #%s, Constr 0 [I %d], I 100, I 500, %s, %s, %s]" % (OWNER, MODEL, PAYDATE, TOKEN, NOTPAUSED, FIN(0))
DAT_PAUSED = "Constr 0 [B #%s, B #%s, %s, I 100, I 500, %s, %s, %s]" % (OWNER, MODEL, FIN(PAYDATE), TOKEN, PAUSED, FIN(0))
DAT_PAUSED_STARTED = "Constr 0 [B #%s, B #%s, %s, I 100, I 500, %s, %s, %s]" % (OWNER, MODEL, FIN(PAYDATE), TOKEN, PAUSED, FIN(500))
UPDATE = "Constr 1 []"
UNLOCK = "Constr 0 [I 0, I 0]"
UNLOCK_BADIDX = "Constr 0 [I 5, I 0]"
PAUSE = "Constr 2 [Constr 1 []]"
RESUME = "Constr 2 [Constr 0 []]"
PAUSE_BADPAYLOAD = "Constr 2 [I 0]"
UNLOCK_DRAIN = txout(SH, 5_000_000, {(POL, "abcd"): 400}, script=True)
SPENT = txin(OWN, 0, txout(SH, 5_000_000, {(POL, "abcd"): 1000}, script=True))
UNLOCK_OUT = txout(SH, 5_000_000, {(POL, "abcd"): 900}, script=True)

NOW = 2000


def INLINE(d):
    return "Constr 2 [%s]" % d


def DAT_PAUSED_AT(t):
    return "Constr 0 [B #%s, B #%s, %s, I 100, I 500, %s, %s, %s]" % (OWNER, MODEL, FIN(PAYDATE), TOKEN, PAUSED, FIN(t))


DAT_RESUMED = "Constr 0 [B #%s, B #%s, %s, I 100, I 500, %s, %s, %s]" % (OWNER, MODEL, FIN(2500), TOKEN, NOTPAUSED, FIN(0))
PAUSE_OUT = txout(SH, 5_000_000, {(POL, "abcd"): 1000}, script=True, datum=INLINE(DAT_PAUSED_AT(NOW)))
RESUME_OUT = txout(SH, 5_000_000, {(POL, "abcd"): 1000}, script=True, datum=INLINE(DAT_RESUMED))
PAUSE_DRAIN = txout(SH, 5_000_000, {(POL, "abcd"): 400}, script=True, datum=INLINE(DAT_PAUSED_AT(NOW)))
PAUSE_WRONGDAT = txout(SH, 5_000_000, {(POL, "abcd"): 1000}, script=True,
                       datum=INLINE("Constr 0 [B #%s, B #%s, %s, I 100, I 500, %s, %s, %s]" % (OWNER, MODEL, FIN(999), TOKEN, PAUSED, FIN(NOW))))


def purpose(datum=DAT):
    return spend(OWN, 0, datum)


def c(red, sigs, validity=None, outputs=None, inputs=None, datum=DAT, purp=None):
    return (ctxv(inputs=inputs or [SPENT], outputs=outputs or [txout(BEN, 4_000_000)],
                 sigs=sigs, redeemer=red, validity=validity or ALWAYS,
                 purpose=purp or purpose(datum)), datum, red)


rows = [
  ("update-owner-signs", "Accept", "Accept", c(UPDATE, (OWNER,)), ORIG + ":68-73"),
  ("update-owner-absent", "Reject", "Reject", c(UPDATE, (MODEL,)), ORIG + ":71"),
  ("update-nobody-signs", "Reject", "Reject", c(UPDATE, ()), ORIG + ":71"),
  ("unlock-honest", "Accept", "Accept", c(UNLOCK, (MODEL,), validity=rngv(fin(PAYDATE + 1), True), outputs=[UNLOCK_OUT]), ORIG + ":75-116"),
  ("pause-honest", "Accept", "Accept", c(PAUSE, (MODEL,), validity=rngv(fin(NOW), True), outputs=[PAUSE_OUT]), ORIG + ":118-146"),
  ("bad-redeemer-tag3", "Reject", "Reject", c("Constr 3 []", (OWNER, MODEL)), ORIG + ":178-179"),
  ("minting-purpose", "Reject", "Reject", c(UPDATE, (OWNER,), purp="Constr 0 [B #%s]" % ("cc" * 28)), ORIG + ":66"),
  ("malformed-datum-tag9", "Reject", "Reject", c(UPDATE, (OWNER,), datum="Constr 9 []", purp=spend(OWN, 0, "Constr 9 []")), ORIG + ":58-60"),
  ("update-redeemer-with-payload", "Reject", "Reject", c("Constr 1 [I 0]", (OWNER,)), ORIG + ":21-28"),
  ("update-owner-and-model-sign", "Accept", "Accept", c(UPDATE, (OWNER, MODEL)), ORIG + ":71"),
  ("update-owner-field-integer", "Reject", "Reject", c(UPDATE, (OWNER,), datum=DAT_BADOWNER), ORIG + ":45"),
  ("unlock-model-nosig", "Reject", "Reject", c(UNLOCK, (), validity=rngv(fin(PAYDATE + 1), True), outputs=[UNLOCK_OUT]), ORIG + ":82-85"),
  ("unlock-paused", "Reject", "Reject", c(UNLOCK, (MODEL,), validity=rngv(fin(PAYDATE + 1), True), outputs=[UNLOCK_OUT], datum=DAT_PAUSED), ORIG + ":88"),
  ("unlock-early", "Reject", "Reject", c(UNLOCK, (MODEL,), validity=rngv(fin(500), True), outputs=[UNLOCK_OUT]), ORIG + ":90-92"),
  ("unlock-overdrain", "Reject", "Reject", c(UNLOCK, (MODEL,), validity=rngv(fin(PAYDATE + 1), True), outputs=[UNLOCK_DRAIN]), ORIG + ":99-100"),
  ("unlock-bad-input-index", "Reject", "Reject", c(UNLOCK_BADIDX, (MODEL,), validity=rngv(fin(PAYDATE + 1), True), outputs=[UNLOCK_OUT]), ORIG + ":78-79"),
  ("resume-honest", "Accept", "Accept", c(RESUME, (MODEL,), validity=rngv(fin(NOW), True), outputs=[RESUME_OUT], datum=DAT_PAUSED_STARTED), ORIG + ":148-172"),
  ("pause-already-paused", "Reject", "Reject", c(PAUSE, (MODEL,), validity=rngv(fin(NOW), True), outputs=[PAUSE_OUT], datum=DAT_PAUSED), ORIG + ":133-135"),
  ("resume-not-paused", "Reject", "Reject", c(RESUME, (MODEL,), validity=rngv(fin(NOW), True), outputs=[RESUME_OUT]), ORIG + ":147-149"),
  ("pause-wrong-signer", "Reject", "Reject", c(PAUSE, (OWNER,), validity=rngv(fin(NOW), True), outputs=[PAUSE_OUT]), ORIG + ":122"),
  ("pause-funds-drained", "Reject", "Reject", c(PAUSE, (MODEL,), validity=rngv(fin(NOW), True), outputs=[PAUSE_DRAIN]), ORIG + ":173-175"),
  ("pause-wrong-datum", "Reject", "Reject", c(PAUSE, (MODEL,), validity=rngv(fin(NOW), True), outputs=[PAUSE_WRONGDAT]), ORIG + ":169-170"),
  ("pause-infinite-lower", "Reject", "Reject", c(PAUSE, (MODEL,), outputs=[PAUSE_OUT]), ORIG + ":131 infinite lower has no .time"),
  ("pause-bad-payload", "Reject", "Reject", c(PAUSE_BADPAYLOAD, (MODEL,), validity=rngv(fin(NOW), True), outputs=[PAUSE_OUT]), ORIG + ":62-64 non-bool payload"),
  ("bare-int-paydate", "Reject", "Reject", c(UPDATE, (OWNER,), datum=DAT_BAREDATE, purp=spend(OWN, 0, DAT_BAREDATE)), ORIG + ":50-60 bare I is not FinitePOSIXTime"),
  ("tag0-paydate", "Reject", "Reject", c(UPDATE, (OWNER,), datum=DAT_TAG0DATE, purp=spend(OWN, 0, DAT_TAG0DATE)), ORIG + ":50-60 tag-0 is not FinitePOSIXTime"),
]

if __name__ == "__main__":
    br = [(n, "accept" if o == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
