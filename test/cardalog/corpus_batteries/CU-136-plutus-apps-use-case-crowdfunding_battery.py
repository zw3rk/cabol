# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-136-plutus-apps-use-case-crowdfunding
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Crowdfunding.hs
#   fetched blob sha: 645299e42c01d239d8fb8b4e4039056d78117576 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 1854906d9c1e4fcf56db7381d0f03e6b7eadde998ee3e9dfe475d525092f2e45 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (disclosed): the source validator is parameterised over Campaign{deadline,
# collectionDeadline, owner} (Crowdfunding.hs:83-93, applied into the script hash).
# The artifact carries them as `:- param` deployment values bound from the sidecar
# (CU-136-plutus-apps-use-case-crowdfunding.params.json, declaration order
# campaign_deadline 1000, campaign_collection_deadline 2000, campaign_owner 0x00*28).
# The count logic is uniform over deployments.
# SOURCE COPY: repo artifact (w3a open-world port: strict-cast bare-bytes
# datum and CampaignAction redeemer, three `:- param` values, Refund /
# Collect legs as validity_starts_at_or_after / validity_ends_before).
# WIRE SHAPE (verified row-by-row against the fetched original Crowdfunding.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: PaymentPubKeyHash NEWTYPE (Crowdfunding.hs:137) derives ToData/FromData
#     as the BARE contributor byte string (no Constr wrapper; a Constr datum fails decode)
#   redeemer: CampaignAction = Collect = Constr 0 [] | Refund = Constr 1 [] (Crowdfunding.hs:101-103);
#     tag-only dispatch (unstableMakeIsData ignores payload fields)
#   validator core: Refund -> range within [collectionDeadline, +inf) AND contributor signs (:146-152); Collect -> range within [deadline, collectionDeadline) AND owner signs (:154-160)
# WIRE-DATUM: bytes | Constr(tags=0;arity=1) @ Crowdfunding.hs:137
#   (bytes is the original wire shape; the Constr alternative is the rejected
#   non-original shape pinned by the wrapped-datum rows)
# WIRE-REDEEMER: Constr(tags=0;arity=0..2) @ Crowdfunding.hs:101-103 | Constr(tags=1;arity=0..2) @ Crowdfunding.hs:101-103 | Constr(tags=2;arity=0) @ Crowdfunding.hs:101-103
#   (row 15 negative control: tag-2 redeemer: both REJECT; payload-carrying
#   Collect/Refund are fed by rows 16, 20, 21: the derived FromData ignores the
#   argument list of a nullary constructor)
#   row 1: Crowdfunding.hs:146-152 (Refund, contributor signs, From=2000: both ACCEPT)
#   row 2: Crowdfunding.hs:146-152 (Refund, contributor signs, From=2500, no upper bound: both ACCEPT)
#   row 3: Crowdfunding.hs:146-152 (Refund, stranger signs: both REJECT)
#   row 4: Crowdfunding.hs:121-122 (Refund, From=1999 below collection window: both REJECT)
#   row 5: Crowdfunding.hs:154-160 (Collect, owner signs, window [1000,2000): both ACCEPT)
#   row 6: Crowdfunding.hs:154-160 (Collect, owner signs, window [1500,1800): both ACCEPT)
#   row 7: Crowdfunding.hs:154-160 (Collect, stranger signs: both REJECT)
#   row 8: Crowdfunding.hs:121-122 (Collect, window starts 999 below deadline: both REJECT)
#   row 9: Crowdfunding.hs:124-127 (Collect, upper open at 2001 past collection: both REJECT)
#   row 10: Crowdfunding.hs:124-127 (Collect, upper closed at 2000: both REJECT)
#   row 11: Crowdfunding.hs:124-127 (Collect, infinite upper bound: both REJECT)
#   row 12: Crowdfunding.hs:146-152 (Refund in collect window, owner signs: both REJECT)
#   row 13: Crowdfunding.hs:137 (wrapped Constr datum, Refund: original decode fails: both REJECT)
#   row 14: Crowdfunding.hs:137 (wrapped Constr datum, Collect: original decode fails: both REJECT)
#   row 15: Crowdfunding.hs:101-103 (redeemer Constr 2: both REJECT)
#   row 16: Crowdfunding.hs:101-103 (Refund redeemer with payload field: tag dispatch accepts: both ACCEPT)
#   row 17: Crowdfunding.hs:139-143 (spending-parameterised validator, minting purpose: both REJECT)
#   row 18: Crowdfunding.hs:131-132,146-152 (Refund, open lower at collectionDeadline-1: both REJECT)
#   row 19: Crowdfunding.hs:126-127,154-160 (Collect, open lower at deadline-1: both REJECT)
#   row 20: Crowdfunding.hs:101-103,154-160 (Collect redeemer with a payload field, owner in window: both ACCEPT)
#   row 21: Crowdfunding.hs:101-103,146-152 (Refund redeemer with two payload fields, contributor signs: both ACCEPT)
#   row 22: Crowdfunding.hs:101-103,154-160 (Collect redeemer with a payload field, stranger signs: both REJECT)
#!/usr/bin/env python3
"""Battery CU-136-plutus-apps-use-case-crowdfunding (FAITHFUL).

Oracle: pinned original plutus-use-cases/src/Plutus/Contracts/Crowdfunding.hs
@ dbafa0f (fetched 1854906d... bytes). Refund accepts iff the validity range
lies in refundRange [collectionDeadline, +inf) and the datum contributor
signed (:146-152); Collect accepts iff the range lies in collectionRange
[deadline, collectionDeadline) and the campaign owner signed (:154-160).

The artifact compares the raw finite lower bound (tx_validity/2) on both legs
and keeps the half-open upper fence on Collect. Open lower bounds one below
the threshold reject, matching the source.

Row 16 (Refund redeemer carrying a payload field): the source's generated
FromData (unstableMakeIsData; PlutusTx.IsData.TH matches the tag and ignores
the argument list of a nullary constructor) ACCEPTS it; the artifact
dispatches on un_constr_tag/2 alone and accepts it too (rows 20-22).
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
UNIT = "CU-136-plutus-apps-use-case-crowdfunding"
TAG = "cu136"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", "CU-136-plutus-apps-use-case-crowdfunding.params.json")

OWNER = bytes(28)
C1 = bytes.fromhex("61" * 28)
STRANGER = bytes.fromhex("62" * 28)
TXID = bytes.fromhex("aa" * 32)

COLLECT = C.Constr(0, ())
REFUND = C.Constr(1, ())
MINT = C.minting_script_info(bytes([5]) * 28)


def closed(lo, hi):
    return C.Constr(0, (C.Constr(0, (C.Constr(1, (C.i(lo),)), C.boolean(True))),
                        C.Constr(0, (C.Constr(1, (C.i(hi),)), C.boolean(True)))))


def half_open(lo, hi):
    return C.Constr(0, (C.Constr(0, (C.Constr(1, (C.i(lo),)), C.boolean(True))),
                        C.Constr(0, (C.Constr(1, (C.i(hi),)), C.boolean(False)))))


def open_lower(lo, hi=None):
    upper = (C.Constr(0, (C.Constr(2, ()), C.boolean(False))) if hi is None
             else C.Constr(0, (C.Constr(1, (C.i(hi),)), C.boolean(False))))
    return C.Constr(0, (C.Constr(0, (C.Constr(1, (C.i(lo),)), C.boolean(False))), upper))


def inf_hi(lo):
    return C.Constr(0, (C.Constr(0, (C.Constr(1, (C.i(lo),)), C.boolean(True))),
                        C.Constr(0, (C.Constr(2, ()), C.boolean(False)))))


WRAPPED = C.Constr(0, (C.b(bytes.fromhex("61" * 28)),))
REFUND_PAYLOAD = C.Constr(1, (C.i(5),))
REFUND_PAYLOAD2 = C.Constr(1, (C.i(5), C.b(b'xy')))
COLLECT_PAYLOAD = C.Constr(0, (C.i(7),))


def ctx(signers, validity, redeemer, contributor, purpose=None, wrapped=False):
    datum = WRAPPED if wrapped else C.b(contributor)
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, contributor, 5_000_000)],
                     signatories=list(signers),
                     validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("refund contributor from collection (source ACCEPT)", ctx([C1], half_open(2000, 3000), REFUND, C1), C.b(C1), REFUND, "accept", "accept"),  # Crowdfunding.hs:146-152
    ("refund contributor no upper bound (source ACCEPT)", ctx([C1], inf_hi(2500), REFUND, C1), C.b(C1), REFUND, "accept", "accept"),  # Crowdfunding.hs:146-152
    ("refund stranger (source REJECT)", ctx([STRANGER], half_open(2000, 3000), REFUND, C1), C.b(C1), REFUND, "reject", "reject"),  # Crowdfunding.hs:146-152
    ("refund window starts early (source REJECT)", ctx([C1], half_open(1999, 3000), REFUND, C1), C.b(C1), REFUND, "reject", "reject"),  # Crowdfunding.hs:121-122
    ("collect owner in window (source ACCEPT)", ctx([OWNER], half_open(1000, 2000), COLLECT, C1), C.b(C1), COLLECT, "accept", "accept"),  # Crowdfunding.hs:154-160
    ("collect owner tight window (source ACCEPT)", ctx([OWNER], half_open(1500, 1800), COLLECT, C1), C.b(C1), COLLECT, "accept", "accept"),  # Crowdfunding.hs:154-160
    ("collect stranger (source REJECT)", ctx([STRANGER], half_open(1000, 2000), COLLECT, C1), C.b(C1), COLLECT, "reject", "reject"),  # Crowdfunding.hs:154-160
    ("collect window starts early (source REJECT)", ctx([OWNER], half_open(999, 2000), COLLECT, C1), C.b(C1), COLLECT, "reject", "reject"),  # Crowdfunding.hs:121-122
    ("collect upper open past collection (source REJECT)", ctx([OWNER], half_open(1000, 2001), COLLECT, C1), C.b(C1), COLLECT, "reject", "reject"),  # Crowdfunding.hs:124-127
    ("collect upper closed at collection (source REJECT)", ctx([OWNER], closed(1000, 2000), COLLECT, C1), C.b(C1), COLLECT, "reject", "reject"),  # Crowdfunding.hs:124-127
    ("collect infinite upper (source REJECT)", ctx([OWNER], inf_hi(1000), COLLECT, C1), C.b(C1), COLLECT, "reject", "reject"),  # Crowdfunding.hs:124-127
    ("refund in collect window owner signs (source REJECT)", ctx([OWNER], half_open(1000, 2000), REFUND, OWNER), C.b(OWNER), REFUND, "reject", "reject"),  # Crowdfunding.hs:146-152
    ("wrapped datum refund (source decode fails REJECT)", ctx([C1], half_open(2000, 3000), REFUND, C1, wrapped=True), WRAPPED, REFUND, "reject", "reject"),  # Crowdfunding.hs:137
    ("wrapped datum collect (source decode fails REJECT)", ctx([OWNER], half_open(1000, 2000), COLLECT, C1, wrapped=True), WRAPPED, COLLECT, "reject", "reject"),  # Crowdfunding.hs:137
    ("redeemer tag 2 (source REJECT)", ctx([C1], half_open(2000, 3000), C.Constr(2, ()), C1), C.b(C1), C.Constr(2, ()), "reject", "reject"),  # Crowdfunding.hs:101-103
    ("refund redeemer with payload (source tag dispatch ACCEPT)", ctx([C1], half_open(2000, 3000), REFUND_PAYLOAD, C1), C.b(C1), REFUND_PAYLOAD, "accept", "accept"),  # Crowdfunding.hs:101-103
    ("minting purpose (source REJECT)", ctx([OWNER], half_open(1000, 2000), COLLECT, C1, purpose=MINT), C.b(C1), COLLECT, "reject", "reject"),  # Crowdfunding.hs:139-143
    ("refund, open lower at collection deadline-1 (source REJECT)", ctx([C1], open_lower(1999), REFUND, C1), C.b(C1), REFUND, "reject", "reject"),  # Crowdfunding.hs:131-132,146-152
    ("collect, open lower at deadline-1 (source REJECT)", ctx([OWNER], open_lower(999, 2000), COLLECT, C1), C.b(C1), COLLECT, "reject", "reject"),  # Crowdfunding.hs:126-127,154-160
    ("collect redeemer with payload (source tag dispatch ACCEPT)", ctx([OWNER], half_open(1000, 2000), COLLECT_PAYLOAD, C1), C.b(C1), COLLECT_PAYLOAD, "accept", "accept"),  # Crowdfunding.hs:101-103,154-160
    ("refund redeemer with two payload fields (source tag dispatch ACCEPT)", ctx([C1], half_open(2000, 3000), REFUND_PAYLOAD2, C1), C.b(C1), REFUND_PAYLOAD2, "accept", "accept"),  # Crowdfunding.hs:101-103,146-152
    ("collect redeemer with payload, stranger (source REJECT)", ctx([STRANGER], half_open(1000, 2000), COLLECT_PAYLOAD, C1), C.b(C1), COLLECT_PAYLOAD, "reject", "reject"),  # Crowdfunding.hs:101-103,154-160
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
