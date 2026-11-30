# PROVENANCE (lane 99 r33, mechanically checked):
#   unit: CU-136-plutus-apps-use-case-crowdfunding
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Crowdfunding.hs
#   fetched blob sha: 645299e42c01d239d8fb8b4e4039056d78117576 (origin: github; == ledger original.blob_sha)
#   source sha256: 1854906d9c1e4fcf56db7381d0f03e6b7eadde998ee3e9dfe475d525092f2e45 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the source semantics
# Crowdfunding.hs:83-93,99,124-132,136-137,146-160,162-175; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: Crowdfunding.hs:137-137 KIND DatumType PaymentPubKeyHash (bare bytes contributor key, not a Constr)
#   redeemer: Crowdfunding.hs:99-99 KIND CampaignAction Collect Constr 0 unit | Refund Constr 1 unit (declaration order)
# WIRE-DATUM: bytes|none @ Crowdfunding.hs:137
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0) @ Crowdfunding.hs:99
#   row 1: Crowdfunding.hs:154-160
#   row 2: Crowdfunding.hs:154-160
#   row 3: Crowdfunding.hs:124-127
#   row 4: Crowdfunding.hs:124-127
#   row 5: Crowdfunding.hs:124-127
#   row 6: Crowdfunding.hs:124-127
#   row 7: Crowdfunding.hs:124-127
#   row 8: Crowdfunding.hs:124-127
#   row 9: Crowdfunding.hs:124-127
#   row 10: Crowdfunding.hs:124-127
#   row 11: Crowdfunding.hs:160
#   row 12: Crowdfunding.hs:162-175
#   row 13: Crowdfunding.hs:162-175
#   row 14: Crowdfunding.hs:99-99
#   row 15: Crowdfunding.hs:137-137
#   row 16: Crowdfunding.hs:146-152
#   row 17: Crowdfunding.hs:130-132
#   row 18: Crowdfunding.hs:130-132
#   row 19: Crowdfunding.hs:152
#!/usr/bin/env python3
"""Battery CU-136 crowdfunding Collect leg (r33 B3 CONST-Collect rewrite, ADDENDUM 16).

Oracle: Crowdfunding.hs @ dbafa0ff mkValidator (:162-175) over campaign
(:83-93) applied into the script address (:163-169). validCollection
(:154-160) accepts iff owner-signed (:160) with the validity range
inside the half-open window [campaignDeadline, campaignCollectionDeadline)
(:124-127,158). validRefund (:146-152) accepts iff contributor-signed
(:152) with the range inside Interval.from collectionDeadline
(:130-132,150); the contributor key lives only in the bare-bytes datum.

The artifact renders the Collect leg of the applied instance: CONST
Owner/Deadline/CollectionDeadline with signer + window fences; every
Refund redeemer rejects (the bare-bytes datum has no checked lowering,
so the contributor key is unreadable: stricter, disclosed). The file
reads no datum field (the datum-blindness row is a decided allowance).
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
O = bytes([0xC3]) * 28
X = bytes([0xCE]) * 28
D = C.b(O)
R_COLLECT = C.Constr(0, ())
R_REFUND = C.Constr(1, ())
R_OTHER = C.Constr(2, ())
DL = 1_700_000_000_000
CD = 1_700_086_400_000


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


def ctx(signers, datum, redeemer, validity, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, O, 5_000_000)],
                     signatories=list(signers), validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("Collect owner in-window", ctx([O], D, R_COLLECT, ival(DL + 100, True, CD - 100, True)), D, R_COLLECT, "accept", "accept"),  # Crowdfunding.hs:154-160,124-127
    ("Collect owner lower==deadline", ctx([O], D, R_COLLECT, ival(DL, True, CD - 1, True)), D, R_COLLECT, "accept", "accept"),  # Crowdfunding.hs:154-160,124-127
    ("Collect owner upper==collectionDeadline", ctx([O], D, R_COLLECT, ival(DL + 100, True, CD, True)), D, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:124-127 half-open top
    ("Collect owner lower==deadline-1", ctx([O], D, R_COLLECT, ival(DL - 1, True, CD - 100, True)), D, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:124-127
    ("Collect owner open lower==deadline", ctx([O], D, R_COLLECT, ival(DL, False, CD - 100, True)), D, R_COLLECT, "accept", "accept"),  # Crowdfunding.hs:124-127 closed<=open
    ("Collect owner open lower==deadline-1", ctx([O], D, R_COLLECT, ival(DL - 1, False, CD - 100, True)), D, R_COLLECT, "reject", "accept"),  # Crowdfunding.hs:124-127 LD-A3 t+1 corner (disclosed)
    ("Collect owner open upper==collectionDeadline", ctx([O], D, R_COLLECT, ival(DL + 100, True, CD, False)), D, R_COLLECT, "accept", "accept"),  # Crowdfunding.hs:124-127 norm CD-1
    ("Collect owner open upper==collectionDeadline+1", ctx([O], D, R_COLLECT, ival(DL + 100, True, CD + 1, False)), D, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:124-127
    ("Collect owner NegInf lower", ctx([O], D, R_COLLECT, ival_lo_inf(CD - 100, True)), D, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:124-127,158 containment fails
    ("Collect owner PosInf upper", ctx([O], D, R_COLLECT, ival_hi_inf(DL + 100, True)), D, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:124-127,158 containment fails
    ("Collect non-owner in-window", ctx([X], D, R_COLLECT, ival(DL + 100, True, CD - 100, True)), D, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:160 owner signature
    ("Collect owner minting purpose", ctx([O], D, R_COLLECT, ival(DL + 100, True, CD - 100, True), purpose=MINT), D, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:162-175 spending only
    ("Collect owner rewarding purpose", ctx([O], D, R_COLLECT, ival(DL + 100, True, CD - 100, True), purpose=C.rewarding_script_info()), D, R_COLLECT, "reject", "reject"),  # Crowdfunding.hs:162-175 spending only
    ("Collect redeemer tag-2", ctx([O], D, R_OTHER, ival(DL + 100, True, CD - 100, True)), D, R_OTHER, "reject", "reject"),  # Crowdfunding.hs:99,171-173 strict dispatch
    ("Collect owner datum-less", ctx([O], None, R_COLLECT, ival(DL + 100, True, CD - 100, True)), None, R_COLLECT, "reject", "accept"),  # Crowdfunding.hs:137,162-175 datum-blindness (disclosed)
    ("Refund contributor post-deadline", ctx([O], D, R_REFUND, ival(CD + 100, True, CD + 200, True)), D, R_REFUND, "accept", "reject"),  # Crowdfunding.hs:146-152 valid Refund (disclosed stricter)
    ("Refund contributor open lower==collectionDeadline", ctx([O], D, R_REFUND, ival(CD, False, CD + 200, True)), D, R_REFUND, "accept", "reject"),  # Crowdfunding.hs:130-132 (disclosed stricter)
    ("Refund contributor pre-deadline", ctx([O], D, R_REFUND, ival(DL + 100, True, CD - 100, True)), D, R_REFUND, "reject", "reject"),  # Crowdfunding.hs:130-132 range outside from
    ("Refund non-contributor post-deadline", ctx([X], D, R_REFUND, ival(CD + 100, True, CD + 200, True)), D, R_REFUND, "reject", "reject"),  # Crowdfunding.hs:152 contributor signature
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))