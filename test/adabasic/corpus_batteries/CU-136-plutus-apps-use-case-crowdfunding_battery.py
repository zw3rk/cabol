# PROVENANCE (Wave 3a open-world re-expression, mechanically checked):
#   unit: CU-136-plutus-apps-use-case-crowdfunding
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Crowdfunding.hs
#   fetched blob sha: 645299e42c01d239d8fb8b4e4039056d78117576 (origin: github; == ledger original.blob_sha)
#   source sha256: 1854906d9c1e4fcf56db7381d0f03e6b7eadde998ee3e9dfe475d525092f2e45 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the source semantics
# Crowdfunding.hs:83-93,99,124-132,136-137,146-175; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: Crowdfunding.hs:137-137 KIND DatumType PaymentPubKeyHash (bare bytes contributor key, not a Constr)
#   redeemer: Crowdfunding.hs:99-99 KIND CampaignAction Collect Constr 0 unit | Refund Constr 1 unit (declaration order)
# WIRE-DATUM: bytes|Constr(tags=0;arity=0)|none @ Crowdfunding.hs:137
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0)|Constr(tags=0|1|2;arity=1) @ Crowdfunding.hs:99
#   row 1: Crowdfunding.hs:154-160
#   row 2: Crowdfunding.hs:124-127
#   row 3: Crowdfunding.hs:124-127
#   row 4: Crowdfunding.hs:124-127
#   row 5: Crowdfunding.hs:124-127
#   row 6: Crowdfunding.hs:124-127
#   row 7: Crowdfunding.hs:124-127
#   row 8: Crowdfunding.hs:124-127
#   row 9: Crowdfunding.hs:124-127
#   row 10: Crowdfunding.hs:124-127
#   row 11: Crowdfunding.hs:160
#   row 12: Crowdfunding.hs:160
#   row 13: Crowdfunding.hs:160
#   row 14: Crowdfunding.hs:162-175
#   row 15: Crowdfunding.hs:162-175
#   row 16: Crowdfunding.hs:99
#   row 17: Crowdfunding.hs:101
#   row 18: Crowdfunding.hs:137
#   row 19: Crowdfunding.hs:137
#   row 20: Crowdfunding.hs:137
#   row 21: Crowdfunding.hs:146-152
#   row 22: Crowdfunding.hs:130-132
#   row 23: Crowdfunding.hs:130-132
#   row 24: Crowdfunding.hs:130-132
#   row 25: Crowdfunding.hs:130-132
#   row 26: Crowdfunding.hs:130-132
#   row 27: Crowdfunding.hs:130-132
#   row 28: Crowdfunding.hs:130-132
#   row 29: Crowdfunding.hs:152
#   row 30: Crowdfunding.hs:152
#   row 31: Crowdfunding.hs:152
#   row 32: Crowdfunding.hs:137
#   row 33: Crowdfunding.hs:137
#   row 34: Crowdfunding.hs:137
#   row 35: Crowdfunding.hs:162-175
#   row 36: Crowdfunding.hs:124-127
#   row 37: Crowdfunding.hs:124-127
#   row 38: Crowdfunding.hs:124-127
#   row 39: Crowdfunding.hs:101
#   row 40: Crowdfunding.hs:99,101
#!/usr/bin/env python3
"""Battery CU-136 crowdfunding (Wave 3a open-world re-expression).

Oracle: Crowdfunding.hs @ dbafa0ff mkValidator (:170-175) over the
campaign (:83-93) applied into the script (:163-169). validCollection
(:154-160) accepts iff owner-signed (:160) with the validity range inside
the half-open window [campaignDeadline, campaignCollectionDeadline)
(:124-127,158). validRefund (:146-152) accepts iff the contributor named
by the bare-bytes datum signed (:152) and the range lies inside
Interval.from collectionDeadline (:130-132,150). The datum
(PaymentPubKeyHash, a newtype over bytes, :137) and the redeemer
(unstableMakeIsData ''CampaignAction, :101) decode index-only / as bytes.

The artifact (open-world AdaBasic) applies the campaign through the
--params sidecar generated here (Owner, Deadline, CollectionDeadline) and
reads the datum as a ByteString and the redeemer by its constructor tag
(UN_CONSTR_TAG of the raw Data, as the TH decode tests the index only,
:101). Window containment is Interval.contains on the RAW validity range
(Ctx.RawValidity): the lower bound's value must reach the window start
(any closure) and the upper bound must be below the open top, or equal to
it and open. 40 rows: 15 accept/accept, 25 reject/reject, 0 disclosed
(the arity-1 Collect/Refund redeemers Constr 0 [B] / Constr 1 [B] accept as
in the source).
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
UNIT = "CU-136-plutus-apps-use-case-crowdfunding"
TAG = "cu136"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
TXID = bytes.fromhex("cc" * 32)
O = bytes([0xC3]) * 28      # campaignOwner
P = bytes([0xD4]) * 28      # a contributor (the datum)
X = bytes([0xCE]) * 28      # unrelated key
DL = 1_700_000_000_000
CD = 1_700_086_400_000
import json as _json
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu136.params.json")
with open(_sidecar, "w") as _f:
    _json.dump({"Owner": O.hex(), "Deadline": DL, "CollectionDeadline": CD}, _f)
D = C.b(P)
D_SHORT = C.b(bytes([0xAB]) * 5)
D_CONSTR = C.Constr(0, ())
R_COLLECT = C.Constr(0, ())
R_REFUND = C.Constr(1, ())
R_OTHER = C.Constr(2, ())
R_COLLECT_X = C.Constr(0, (C.b(bytes([1])),))
R_REFUND_X = C.Constr(1, (C.b(bytes([1])),))
R_OTHER_X = C.Constr(2, (C.b(bytes([1])),))


def ival(lo, lo_closed, hi, hi_closed):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), lo_closed),
                                    C.bound(C.finite(hi), hi_closed)))


def ival_lo_inf(hi, hi_closed):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), False),
                                    C.bound(C.finite(hi), hi_closed)))


def ival_hi_inf(lo, lo_closed):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), lo_closed),
                                    C.bound(C.pos_inf(), True)))


MINT = C.minting_script_info(bytes([5]) * 28)
IN = ival(DL + 100, True, CD - 100, True)        # inside the collection window
POST = ival(CD + 100, True, CD + 200, True)      # after the collection deadline


def ctx(signers, datum, redeemer, validity, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, O, 5_000_000)],
                     signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("Collect owner in-window", ctx([O], D, R_COLLECT, IN), D, R_COLLECT, "accept", "accept"),  # Crowdfunding.hs:154-160,124-127 owner-signed inside the window
    ("Collect owner lower==deadline", ctx([O], D, R_COLLECT, ival(DL, True, CD - 1, True)), D, R_COLLECT, "accept", "accept"),  # Crowdfunding.hs:124-127 window includes its lower end
    ("Collect owner upper==collectionDeadline", ctx([O], D, R_COLLECT, ival(DL + 100, True, CD, True)), D, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:124-127 half-open top
    ("Collect owner lower==deadline-1", ctx([O], D, R_COLLECT, ival(DL - 1, True, CD - 100, True)), D, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:124-127 before the window
    ("Collect owner open lower==deadline", ctx([O], D, R_COLLECT, ival(DL, False, CD - 100, True)), D, R_COLLECT, "accept", "accept"),  # Crowdfunding.hs:124-127 closed bound at the deadline contains the open one
    ("ledger-unreachable open lower bound (LD-A3): Collect owner open lower==deadline-1", ctx([O], D, R_COLLECT, ival(DL - 1, False, CD - 100, True)), D, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:124-127 raw lower bound D-1 is below the window start; the artifact compares the raw bound
    ("Collect owner open upper==collectionDeadline", ctx([O], D, R_COLLECT, ival(DL + 100, True, CD, False)), D, R_COLLECT, "accept", "accept"),  # Crowdfunding.hs:124-127 open upper reads as CD-1
    ("Collect owner open upper==collectionDeadline+1", ctx([O], D, R_COLLECT, ival(DL + 100, True, CD + 1, False)), D, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:124-127 reaches the collection deadline
    ("Collect owner NegInf lower", ctx([O], D, R_COLLECT, ival_lo_inf(CD - 100, True)), D, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:124-127,158 containment fails
    ("Collect owner PosInf upper", ctx([O], D, R_COLLECT, ival_hi_inf(DL + 100, True)), D, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:124-127,158 containment fails
    ("Collect non-owner in-window", ctx([X], D, R_COLLECT, IN), D, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:160 owner signature
    ("Collect by contributor only in-window", ctx([P], D, R_COLLECT, IN), D, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:160 the contributor is not the owner
    ("Collect owner and others sign", ctx([X, P, O], D, R_COLLECT, IN), D, R_COLLECT, "accept", "accept"),  # Crowdfunding.hs:160 txSignedBy is list membership
    ("Collect owner minting purpose", ctx([O], D, R_COLLECT, IN, purpose=MINT), D, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:162-175 spending only
    ("Collect owner rewarding purpose", ctx([O], D, R_COLLECT, IN, purpose=C.rewarding_script_info()), D, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:162-175 spending only
    ("Collect redeemer tag-2", ctx([O], D, R_OTHER, IN), D, R_OTHER, "reject", "reject"),  # Crowdfunding.hs:99,171-175 no third action
    ("Collect redeemer Constr 0 [B]", ctx([O], D, R_COLLECT_X, IN), D, R_COLLECT_X, "accept", "accept"),  # Crowdfunding.hs:101 index-only nullary decode reads Constr 0 [B] as Collect; artifact dispatches on the raw tag
    ("Collect owner datum-less", ctx([O], None, R_COLLECT, IN), None, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:137 typed validator decodes the datum
    ("Collect owner datum=Constr 0", ctx([O], D_CONSTR, R_COLLECT, IN), D_CONSTR, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:137 bare-bytes datum: a Constr fails the decode
    ("Collect owner datum=5 bytes", ctx([O], D_SHORT, R_COLLECT, IN), D_SHORT, R_COLLECT, "accept", "accept"),  # Crowdfunding.hs:137 PubKeyHash decode is any bytestring
    ("Refund contributor post-deadline", ctx([P], D, R_REFUND, POST), D, R_REFUND, "accept", "accept"),  # Crowdfunding.hs:146-152 valid Refund
    ("Refund contributor lower==collectionDeadline", ctx([P], D, R_REFUND, ival(CD, True, CD + 200, True)), D, R_REFUND, "accept", "accept"),  # Crowdfunding.hs:130-132 from collectionDeadline includes CD
    ("Refund contributor open lower==collectionDeadline", ctx([P], D, R_REFUND, ival(CD, False, CD + 200, True)), D, R_REFUND, "accept", "accept"),  # Crowdfunding.hs:130-132 closed bound at CD contains the open one
    ("ledger-unreachable open lower bound (LD-A3): Refund contributor open lower==collectionDeadline-1", ctx([P], D, R_REFUND, ival(CD - 1, False, CD + 200, True)), D, R_REFUND, "reject", "reject"),  # Crowdfunding.hs:130-132 raw lower bound CD-1 is below the refund start; the artifact compares the raw bound
    ("Refund contributor lower==collectionDeadline-1", ctx([P], D, R_REFUND, ival(CD - 1, True, CD + 200, True)), D, R_REFUND, "reject", "reject"),  # Crowdfunding.hs:130-132 starts before the collection deadline
    ("Refund contributor PosInf upper", ctx([P], D, R_REFUND, ival_hi_inf(CD + 100, True)), D, R_REFUND, "accept", "accept"),  # Crowdfunding.hs:130-132 from is unbounded above
    ("Refund contributor NegInf lower", ctx([P], D, R_REFUND, ival_lo_inf(CD + 200, True)), D, R_REFUND, "reject", "reject"),  # Crowdfunding.hs:130-132 containment fails below
    ("Refund contributor pre-deadline", ctx([P], D, R_REFUND, IN), D, R_REFUND, "reject", "reject"),  # Crowdfunding.hs:130-132 range outside from
    ("Refund owner signs but not contributor", ctx([O], D, R_REFUND, POST), D, R_REFUND, "reject", "reject"),  # Crowdfunding.hs:152 contributor signature
    ("Refund non-contributor post-deadline", ctx([X], D, R_REFUND, POST), D, R_REFUND, "reject", "reject"),  # Crowdfunding.hs:152 contributor signature
    ("Refund unsigned post-deadline", ctx([], D, R_REFUND, POST), D, R_REFUND, "reject", "reject"),  # Crowdfunding.hs:152 contributor signature
    ("Refund contributor datum=5 bytes", ctx([bytes([0xAB]) * 5], D_SHORT, R_REFUND, POST), D_SHORT, R_REFUND, "accept", "accept"),  # Crowdfunding.hs:137,152 the datum bytes name the signer, any length
    ("Refund contributor datum=Constr 0", ctx([P], D_CONSTR, R_REFUND, POST), D_CONSTR, R_REFUND, "reject", "reject"),  # Crowdfunding.hs:137 bare-bytes datum: a Constr fails the decode
    ("Refund contributor datum-less", ctx([P], None, R_REFUND, POST), None, R_REFUND, "reject", "reject"),  # Crowdfunding.hs:137 typed validator decodes the datum
    ("Refund contributor certifying purpose", ctx([P], D, R_REFUND, POST, purpose=C.certifying_script_info()), D, R_REFUND, "reject", "reject"),  # Crowdfunding.hs:162-175 spending only
    ("Collect owner closed upper==collectionDeadline-1", ctx([O], D, R_COLLECT, ival(DL + 100, True, CD - 1, True)), D, R_COLLECT, "accept", "accept"),  # Crowdfunding.hs:124-127 a closed upper bound below the open top is inside the window
    ("Collect owner open lower==deadline+1 open upper==collectionDeadline", ctx([O], D, R_COLLECT, ival(DL + 1, False, CD, False)), D, R_COLLECT, "accept", "accept"),  # Crowdfunding.hs:124-127 raw bounds at or inside both ends
    ("Refund contributor open lower==collectionDeadline-1 closed upper", ctx([P], D, R_REFUND, ival(CD - 1, False, CD + 1, True)), D, R_REFUND, "reject", "reject"),  # Crowdfunding.hs:130-132 raw lower bound CD-1 is before the refund start whatever its closure
    ("Refund contributor redeemer Constr 1 [B]", ctx([P], D, R_REFUND_X, POST), D, R_REFUND_X, "accept", "accept"),  # Crowdfunding.hs:101 index-only nullary decode reads Constr 1 [B] as Refund
    ("Refund contributor redeemer Constr 2 [B]", ctx([P], D, R_OTHER_X, POST), D, R_OTHER_X, "reject", "reject"),  # Crowdfunding.hs:99,101 no third action whatever its fields
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
