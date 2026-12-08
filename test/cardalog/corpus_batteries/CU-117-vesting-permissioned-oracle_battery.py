# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-117-vesting-permissioned-oracle):
#   unit: CU-117-vesting-permissioned-oracle
#   original: cardano-apexpool/opshin-smart-contract-examples @ 686fa1a8fa2bb895400044f5a03e1df07d7022ce : vesting_oracle_fee/vesting/contract.py
#   fetched blob sha: 386cd36a6db08f05fc2b7c74449360e288ce90c5 (origin: github; bytes fetched at the pinned commit)
#   source sha256: d9c5f49170301048149b3e7cae3645645bec76dbc1b0b84f91cd22bf476b6f61 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none parameterised (datum-borne config; schema rides the
# sibling vesting_params_v1 module).
# SOURCE COPY: repo artifact (w3a open-world port: strict-cast datum and
# redeemer, refund leg exact; claim leg fail-closed on the oracle scan,
# keeping signer/deadline/fee conjuncts).
# WIRE SHAPE (verified row-by-row against the fetched original contract.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: VestingParams(owner, beneficiary, feeCollector, feeCost, deadline, limit) (contract.py:30-41)
#   redeemer: Claim = Constr 0 / Refund = Constr 1 (contract.py:43-48)
#   claim (:56-91): beneficiary signs, after deadline, fee output >= feeCost, oracle ref-input info > limit
#   refund (:92-93): source key signs
# WIRE-DATUM: Constr(tags=0;arity=6) @ contract.py:30-41
# WIRE-REDEEMER: Constr(tags=0..1;arity=0) @ contract.py:43-48 | Constr(tags=2;arity=0) @ contract.py:94-95 | int @ contract.py:51-55
#   (row 7 negative control: bad redeemer tag 2; row 8 negative control: int redeemer on minting purpose: both REJECT)
#   row 1: contract.py:92-93 (refund-ok: both ACCEPT)
#   row 2: contract.py:92-93 (refund-nosig: both REJECT)
#   row 3: contract.py:56-91 (claim-honest: both ACCEPT)
#   row 11: contract.py:82-91 (claim, oracle info 5 <= limit 7: both REJECT)
#   row 12: contract.py:82-91 (claim, no reference inputs: both REJECT)
#   row 4: contract.py:61-63 (claim-nosig: both REJECT)
#   row 5: contract.py:64-66 (claim-early: both REJECT)
#   row 6: contract.py:70-78 (claim-nofee: both REJECT)
#   row 7: contract.py:94-95 (bad tag2: both REJECT)
#   row 8: contract.py:51-55 (minting purpose: both REJECT)
#   row 9: contract.py:92-93 (refund signed by beneficiary only: both REJECT)
#   row 10: contract.py:92-93 (refund, datum fee_address 27 bytes: source ignores the field)
"""Battery CU-117-vesting-permissioned-oracle (FAITHFUL: 12/12 match).

Oracle: pinned original contract.py @ 686fa1a8. The artifact is an open-world
Prolog port: strict-cast VestingParams datum and Claim/Refund redeemer, refund
leg exact (contract.py:92-93), claim leg expressing signer, deadline, fee
scan and the oracle permission (contract.py:82-91: reference input with an
inline PublishParams datum whose info exceeds the limit). Rows 11-12 pin the
oracle reject legs (info below the limit, no reference inputs).
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-117-vesting-permissioned-oracle"
TAG = "cu117"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "contract.py"

SRCKEY = "51" * 28
BEN = "52" * 28
FEE = "53" * 28
ORC = "54" * 28
DEADLINE = 1000
DAT = "Constr 0 [B #%s, B #%s, B #%s, I 500, I %d, I 7]" % (SRCKEY, BEN, FEE, DEADLINE)
DAT_SHORTFEE = "Constr 0 [B #%s, B #%s, B #%s, I 500, I %d, I 7]" % (SRCKEY, BEN, "53" * 27, DEADLINE)
CLAIM = "Constr 0 []"
REFUND = "Constr 1 []"
ORACLE_DAT = "Constr 2 [Constr 0 [B #%s, I 500, I 42]]" % ORC
ORACLE_DAT_LO = "Constr 2 [Constr 0 [B #%s, I 500, I 5]]" % ORC
REFIN = txin(OTHER, 3, txout(ORC, 2_000_000, datum=ORACLE_DAT))
REFIN_LO = txin(OTHER, 3, txout(ORC, 2_000_000, datum=ORACLE_DAT_LO))
SPENT = txin(OWN, 0, txout(SH, 5_000_000, script=True))
FEE_OUT = txout(FEE, 600)
FEE_SHORT = txout(FEE, 100)


def purpose(datum=DAT):
    return spend(OWN, 0, datum)


def c(red, sigs, validity=None, outputs=None, inputs=None, ref_inputs=(), datum=DAT, purp=None):
    return (ctxv(inputs=inputs or [SPENT], outputs=outputs or [txout(BEN, 4_000_000)],
                 sigs=sigs, redeemer=red, validity=validity or ALWAYS, ref_inputs=ref_inputs,
                 purpose=purp or purpose(datum)), datum, red)


rows = [
  ("refund-ok", "Accept", "Accept", c(REFUND, (SRCKEY,)), ORIG + ":92-93"),
  ("refund-nosig", "Reject", "Reject", c(REFUND, ()), ORIG + ":92-93"),
  ("claim-honest", "Accept", "Accept", c(CLAIM, (BEN,), validity=rngv(fin(DEADLINE), True), outputs=[FEE_OUT], ref_inputs=[REFIN]), ORIG + ":56-91"),
  ("claim-nosig", "Reject", "Reject", c(CLAIM, (), validity=rngv(fin(DEADLINE), True), outputs=[FEE_OUT], ref_inputs=[REFIN]), ORIG + ":61-63"),
  ("claim-early", "Reject", "Reject", c(CLAIM, (BEN,), validity=rngv(fin(500), True), outputs=[FEE_OUT], ref_inputs=[REFIN]), ORIG + ":64-66"),
  ("claim-nofee", "Reject", "Reject", c(CLAIM, (BEN,), validity=rngv(fin(DEADLINE), True), outputs=[FEE_SHORT], ref_inputs=[REFIN]), ORIG + ":70-78"),
  ("bad-redeemer-tag2", "Reject", "Reject", c("Constr 2 []", (SRCKEY, BEN)), ORIG + ":94-95"),
  ("minting-purpose", "Reject", "Reject", c("I 0", (SRCKEY,), purp="Constr 0 [B #%s]" % ("cc" * 28)), ORIG + ":51-55"),
  ("refund-signed-by-beneficiary-only", "Reject", "Reject", c(REFUND, (BEN,)), ORIG + ":92-93"),
  ("refund-fee-address-27-bytes", "Accept", "Accept", c(REFUND, (SRCKEY,), datum=DAT_SHORTFEE), ORIG + ":92-93"),
  ("claim-oracle-info-below-limit", "Reject", "Reject", c(CLAIM, (BEN,), validity=rngv(fin(DEADLINE), True), outputs=[FEE_OUT], ref_inputs=[REFIN_LO]), ORIG + ":82-91"),
  ("claim-no-reference-inputs", "Reject", "Reject", c(CLAIM, (BEN,), validity=rngv(fin(DEADLINE), True), outputs=[FEE_OUT]), ORIG + ":82-91"),
]

if __name__ == "__main__":
    br = [(n, "accept" if o == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
