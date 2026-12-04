# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-012-cardano-foundation-template-crowdfund-sc
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : crowdfund/fullstack/scalus/Crowdfunding.scala
#   fetched blob sha: fc10d5efcd2b12a6c75a6f51a2a3883a7a1e6782 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b5e1b0d12b8be1038a7445414cdc3c1a94ae5418383b46651c89c9d18d5155b1 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no parameters; recipient/deadlines ride the spent datum).
# SOURCE COPY: repo artifact (r32: Withdraw leg dropped, CU-214 posture;
# all spending legs fail closed) plus authored crowdfunding_datum_v1.clog carrying
# CampaignDatum (Crowdfunding.scala:33-41, Constr 0 in field order). Compiles
# default and -O1. No policy line was altered.
# WIRE SHAPE (verified row-by-row against the fetched original Crowdfunding.scala):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: CampaignDatum(totalSum, goal, recipient, deadline, withdrawn, donationPolicyId) (Crowdfunding.scala:33-40, Scalus case class -> Constr 0)
#   redeemer: Action: Create(goal, recipient, deadline) = Constr 0 (Crowdfunding.scala:78); Donate(amount, cIn, cOut, dOut) = Constr 1 (:85-93); Withdraw(cIn, cOut, rOut, dIdxs) = Constr 2 (:107-112); Reclaim(cIn, cOut, dIdxs, rIdxs) = Constr 3 (:124-131)
#   validator core: Withdraw branch (Crowdfunding.scala:294-316): window after deadline, goal reached, recipient signs, plus campaign-NFT/input/output/burn checks
# WIRE-DATUM: Constr(tags=0;arity=6) @ Crowdfunding.scala:33-40
# WIRE-REDEEMER: Constr(tags=2;arity=4) (Donate) @ Crowdfunding.scala:85-93 | Constr(tags=1;arity=4) (Withdraw) @ Crowdfunding.scala:107-112 | Constr:3:4 (row 6 Reclaim) @ Crowdfunding.scala:124-131 | Constr:0:3 (rows 7-8 Create) @ Crowdfunding.scala:363-364
#   row 1: Crowdfunding.scala:294-316 (Withdraw, garbage indices: leg dropped -> both REJECT)
#   row 9: Crowdfunding.scala:294-316,434-505 (honest Withdraw, source ACCEPTS; leg dropped -> disclosed under-accept)
#   row 2: Crowdfunding.scala:294-316 (Withdraw, stranger signs: both REJECT)
#   row 3: Crowdfunding.scala:294-316 (Withdraw, sum below goal: both REJECT)
#   row 4: Crowdfunding.scala:294-316 (Withdraw, window starts at deadline: strict family both REJECT)
#   row 5: Crowdfunding.scala:317-322 (Donate leg fail-closed: degenerate context both REJECT; source-accepting Donate needs donation outputs: disclosed in docstring)
#   row 6: Crowdfunding.scala:356-361 (Reclaim leg fail-closed: degenerate context both REJECT; disclosed in docstring)
#   row 7: Crowdfunding.scala:363-364 (Create fails on spending purpose: both REJECT)
#   row 8: Crowdfunding.scala:674-684 (minting Create: no minting_script clause: both REJECT on spending-shaped mint attempt)
#!/usr/bin/env python3
"""Battery CU-012-cardano-foundation-template-crowdfund-sc (RECORDED-GAP
REJECT-ALL gapdemo: Withdraw leg dropped r32, all legs fail-closed;
entry predicate has no clause, every row rejects).

Oracle: pinned original crowdfund/fullstack/scalus/Crowdfunding.scala @ cbc86fc5
(fetched b5e1b0d1... bytes). The Withdraw leg (Crowdfunding.scala:294-316)
demands the window after the deadline, the goal reached, the recipient's
signature, AND campaign-NFT/input/output/burn checks no locked-surface
relation can spell (no input/output/value/mint or redeemer-payload
relations); the r31 expressible subset accepted garbage-index spends the
source rejects, so the leg is dropped (CU-214 posture): no clause selects
any tag. Donate (:317-322) and Reclaim (:356-361) keep tag facts with no
clause (fail-closed); Create fails on the spending purpose (:363-364);
minting legs have no clause (minting_script uncovered).

Row 9 is the DISCLOSED under-accept: an honest Withdraw the source accepts
is rejected here (leg dropped). Rows 1-8 match (both reject). Rows 5-6
show both-reject on degenerate Donate/Reclaim contexts; full
source-accepting Donate/Reclaim contexts (donation outputs, NFT custody)
are beyond certain construction and are covered by prose, not rows.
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
UNIT = "CU-012-cardano-foundation-template-crowdfund-sc"
TAG = "cu012"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

RECIPIENT = bytes.fromhex("31" * 28)
STRANGER = bytes.fromhex("44" * 28)
POLICY = bytes.fromhex("55" * 28)
TXID = bytes.fromhex("aa" * 32)


def datum(total, goal, recipient, deadline, withdrawn=0, policy=POLICY):
    return C.Constr(0, (C.i(total), C.i(goal), C.b(recipient), C.i(deadline), C.i(withdrawn), C.b(policy)))


def withdraw_redeemer():
    return C.Constr(2, (C.i(999), C.i(999), C.i(999), C.List((C.i(999),))))


def honest_withdraw_redeemer():
    return C.Constr(2, (C.i(0), C.i(1), C.i(2), C.List((C.i(0), C.i(1)))))


def donate_redeemer():
    return C.Constr(1, (C.i(10), C.i(0), C.i(1), C.i(2)))


def reclaim_redeemer():
    return C.Constr(3, (C.i(0), C.i(1), C.List(()), C.List(())))


def create_redeemer():
    return C.Constr(0, (C.i(1000), C.b(RECIPIENT), C.i(1000)))


DAT = datum(2000, 1000, RECIPIENT, 1000)
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers, validity, redeemer, datum_obj=DAT, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, RECIPIENT, 5_000_000)],
                     signatories=list(signers),
                     validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum_obj)
    return C.script_context(info, redeemer, si)


WIN_OK = C.interval_half_open(1001, 2000)
WIN_EARLY = C.interval_half_open(500, 2000)

cases = [
    ("withdraw garbage indices (source REJECT index lookups; leg dropped: both REJECT)", ctx([RECIPIENT], WIN_OK, withdraw_redeemer()), DAT, withdraw_redeemer(), "reject", "reject"),  # Crowdfunding.scala:294-316
    ("withdraw stranger signs (source REJECT)", ctx([STRANGER], WIN_OK, withdraw_redeemer()), DAT, withdraw_redeemer(), "reject", "reject"),  # Crowdfunding.scala:294-316
    ("withdraw sum below goal (source REJECT)", ctx([RECIPIENT], WIN_OK, withdraw_redeemer(), datum(total=500, goal=1000, recipient=RECIPIENT, deadline=1000)), datum(500, 1000, RECIPIENT, 1000), withdraw_redeemer(), "reject", "reject"),  # Crowdfunding.scala:294-316
    ("withdraw window at deadline (source REJECT strict)", ctx([RECIPIENT], C.interval_half_open(1000, 2000), withdraw_redeemer()), DAT, withdraw_redeemer(), "reject", "reject"),  # Crowdfunding.scala:294-316
    ("donate degenerate (source REJECT entitlement; artifact REJECT)", ctx([RECIPIENT], WIN_OK, donate_redeemer()), DAT, donate_redeemer(), "reject", "reject"),  # Crowdfunding.scala:317-322
    ("reclaim degenerate (source REJECT entitlement; artifact REJECT)", ctx([RECIPIENT], C.interval_half_open(2001, 3000), reclaim_redeemer()), DAT, reclaim_redeemer(), "reject", "reject"),  # Crowdfunding.scala:356-361
    ("create on spending (source REJECT :363-364)", ctx([RECIPIENT], WIN_OK, create_redeemer()), DAT, create_redeemer(), "reject", "reject"),  # Crowdfunding.scala:363-364
    ("minting purpose create (source REJECT empty mint; artifact REJECT)", ctx([RECIPIENT], WIN_OK, create_redeemer(), purpose=MINT), DAT, create_redeemer(), "reject", "reject"),  # Crowdfunding.scala:674-684
    ("honest withdraw (source ACCEPT; leg dropped r32: disclosed under-accept)", ctx([RECIPIENT], WIN_OK, honest_withdraw_redeemer()), DAT, honest_withdraw_redeemer(), "accept", "reject"),  # Crowdfunding.scala:294-316,434-505
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
