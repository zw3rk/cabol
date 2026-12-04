# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-118-smart-contracts-for-ai-inference-payments):
#   unit: CU-118-smart-contracts-for-ai-inference-payments
#   original: unboundedmarket/Smart-Contracts-for-AI @ 85fd9d2bf2632e517fcfc701291a37e3a7c84bf0 : onchain/contract.py
#   fetched blob sha: 4f9b77aea9e09d2dfcf7b9a5b9fbac7105ad82f1 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b11f066ab10c8bf878d0d15db6726811d8a637b9a96a117386cdcf41b42e2017 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none parameterised (datum-borne config; schema rides the
# sibling subscription_datum_v1 module).
# SOURCE COPY: repo artifact (r31: UpdateSubscription leg exact; Unlock +
# PauseResume legs fail-closed (no clause for tags 0/2)).
# WIRE SHAPE (verified row-by-row against the fetched original contract.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Subscription(owner, model, payDate, interval, amount, token, paused, lastStart) (contract.py:50-60)
#   redeemer: Unlock 0 [I,I] / UpdateSubscription 1 [] / PauseResume 2 [..] (contract.py:62-64,178-179)
#   update (:68-73): owner signs
#   unlock (:75-116): model signs, funds/datum gates; pause (:118-146): model signs
# WIRE-DATUM: Constr(tags=0;arity=8) @ contract.py:50-60 | Constr(tags=9;arity=0) @ contract.py:58-60
#   (row 8 negative control: malformed datum tag 9: both REJECT)
# WIRE-REDEEMER: Constr(tags=0..3;arity=0..2) @ contract.py:62-64 @ contract.py:178-179
#   (row 6 negative control: bad redeemer tag 3: both REJECT)
#   row 1: contract.py:68-73 (update-owner-signs: both ACCEPT)
#   row 2: contract.py:71 (update-owner-absent: both REJECT)
#   row 3: contract.py:71 (update-nobody-signs: both REJECT)
#   row 4: contract.py:75-116 (unlock-honest: disclosed fail-closed, no tag-0 clause)
#   row 5: contract.py:118-146 (pause-honest: disclosed fail-closed, no tag-2 clause)
#   row 6: contract.py:178-179 (bad tag3: both REJECT)
#   row 7: contract.py:66 (minting purpose: both REJECT)
#   row 8: contract.py:58-60 (malformed datum tag9: both REJECT)
"""Battery CU-118-smart-contracts-for-ai-inference-payments (PARTIAL:
Update exact; Unlock/Pause fail-closed).

Oracle: pinned original contract.py @ 85fd9d2b.
8 rows, dflt/-O1 agree.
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
PSTART = "Constr 0 [B #%s, I 0]" % ("00" * 28)
DAT = "Constr 0 [B #%s, B #%s, I %d, I 100, I 500, %s, %s, %s]" % (OWNER, MODEL, PAYDATE, TOKEN, NOTPAUSED, PSTART)
UPDATE = "Constr 1 []"
UNLOCK = "Constr 0 [I 0, I 0]"
PAUSE = "Constr 2 [Constr 1 []]"
SPENT = txin(OWN, 0, txout(SH, 5_000_000, {(POL, "abcd"): 1000}, script=True))
UNLOCK_OUT = txout(SH, 5_000_000, {(POL, "abcd"): 900}, script=True)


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
  ("unlock-honest", "Accept", "Reject", c(UNLOCK, (MODEL,), validity=rngv(fin(PAYDATE + 1), True), outputs=[UNLOCK_OUT]), ORIG + ":75-116 no tag-0 clause"),
  ("pause-honest", "Accept", "Reject", c(PAUSE, (MODEL,), outputs=[UNLOCK_OUT]), ORIG + ":118-146 no tag-2 clause"),
  ("bad-redeemer-tag3", "Reject", "Reject", c("Constr 3 []", (OWNER, MODEL)), ORIG + ":178-179"),
  ("minting-purpose", "Reject", "Reject", c(UPDATE, (OWNER,), purp="Constr 0 [B #%s]" % ("cc" * 28)), ORIG + ":66"),
  ("malformed-datum-tag9", "Reject", "Reject", c(UPDATE, (OWNER,), datum="Constr 9 []", purp=spend(OWN, 0, "Constr 9 []")), ORIG + ":58-60"),
]

if __name__ == "__main__":
    br = [(n, "accept" if o == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
