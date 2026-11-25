# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-136-plutus-apps-use-case-crowdfunding
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Crowdfunding.hs
#   fetched blob sha: 645299e42c01d239d8fb8b4e4039056d78117576 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 1854906d9c1e4fcf56db7381d0f03e6b7eadde998ee3e9dfe475d525092f2e45 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (disclosed): the source validator is parameterised over Campaign{deadline,
# collectionDeadline, owner} (Crowdfunding.hs:83-93, applied into the script hash).
# The battery instantiates deadline 1000 / collectionDeadline 2000
# (rewrite-CU-136/campaign.params.json sidecar, CBOR integers) and the LD-D4
# placeholder owner pkh('000...0') (CU-029 precedent; key hashes stay out of
# source AND sidecars per SUB-PARAM-1). The count logic is uniform over deployments.
# SOURCE COPY: batch copy rewrite-CU-136-plutus-apps-use-case-crowdfunding/CU-136-....clog
# (repo artifact with three r29 changes: owner clauseless->placeholder fact via
# CU-029 LD-D4 convention; collection_window_upper_honoured/2 carrier replaced by
# tx_validity_end/2 + To <= CollectionDeadline; sidecar deadlines bound via
# :- param) plus authored campaign_contributor_datum_v1.clog carrying
# campaign_contributor_datum/1 (payment_key_hash) per DatumType
# PaymentPubKeyHash (Crowdfunding.hs:137). The repo copy refuses check
# (CLOG-E3013); the batch copy checks and compiles default and -O1.
# WIRE SHAPE (verified row-by-row against the fetched original Crowdfunding.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: PaymentPubKeyHash newtype (Crowdfunding.hs:137, single key -> Constr 0 [pkh])
#   redeemer: CampaignAction = Collect = Constr 0 [] | Refund = Constr 1 [] (Crowdfunding.hs:101-103)
#   validator core: Refund -> range within [collectionDeadline, +inf) AND contributor signs (:146-152); Collect -> range within [deadline, collectionDeadline] AND owner signs (:154-160)
# WIRE-DATUM: Constr(tags=0;arity=1) @ Crowdfunding.hs:137
# WIRE-REDEEMER: Constr(tags=0;arity=0) | Constr(tags=1;arity=0) @ Crowdfunding.hs:101-103
#   row 1: Crowdfunding.hs:146-152 (Refund, contributor signs, From=2000: both ACCEPT)
#   row 2: Crowdfunding.hs:146-152 (Refund, stranger signs: both REJECT)
#   row 3: Crowdfunding.hs:121-122 (Refund, From=1999 below collection window: both REJECT)
#   row 4: Crowdfunding.hs:154-160 (Collect, owner signs, window [1000,2000]: both ACCEPT)
#   row 5: Crowdfunding.hs:154-160 (Collect, stranger signs: both REJECT)
#   row 6: Crowdfunding.hs:121-122 (Collect, window starts 999 below deadline: both REJECT)
#   row 7: Crowdfunding.hs:124-127 (Collect, window ends 2001 past collection: both REJECT)
#   row 8: Crowdfunding.hs:139-143 (spending-parameterised validator, minting purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-136-plutus-apps-use-case-crowdfunding (FAITHFUL on the deployed instance).

Oracle: pinned original plutus-use-cases/src/Plutus/Contracts/Crowdfunding.hs
@ dbafa0f (fetched 1854906d... bytes). Refund accepts iff the validity range
lies in refundRange [collectionDeadline, +inf) and the datum contributor
signed (:146-152); Collect accepts iff the range lies in collectionRange
[deadline, collectionDeadline] and the campaign owner signed (:154-160).

The r29 rewrite closes the pilot's recorded upper-containment gap with the
now-locked tx_validity_end/2 (To <= CollectionDeadline) and binds both
deadlines from the deployment sidecar. Every row matches the original
exactly on original-shaped data; no disclosed rows.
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
BATCH = "/Users/angerman/Projects/zw3rk/cabol/.controller/l94-count/r29/batches/7/rewrite-" + UNIT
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


def ctx(signers, validity, redeemer, contributor, purpose=None):
    datum = C.Constr(0, (C.b(contributor),))
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, contributor, 5_000_000)],
                     signatories=list(signers),
                     validity=validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("refund contributor from collection (source ACCEPT)", ctx([C1], closed(2000, 3000), REFUND, C1), C.Constr(0, (C.b(C1),)), REFUND, "accept", "accept"),  # Crowdfunding.hs:146-152
    ("refund stranger (source REJECT)", ctx([STRANGER], closed(2000, 3000), REFUND, C1), C.Constr(0, (C.b(C1),)), REFUND, "reject", "reject"),  # Crowdfunding.hs:146-152
    ("refund window starts early (source REJECT)", ctx([C1], closed(1999, 3000), REFUND, C1), C.Constr(0, (C.b(C1),)), REFUND, "reject", "reject"),  # Crowdfunding.hs:121-122
    ("collect owner in window (source ACCEPT)", ctx([OWNER], closed(1000, 2000), COLLECT, C1), C.Constr(0, (C.b(C1),)), COLLECT, "accept", "accept"),  # Crowdfunding.hs:154-160
    ("collect stranger (source REJECT)", ctx([STRANGER], closed(1000, 2000), COLLECT, C1), C.Constr(0, (C.b(C1),)), COLLECT, "reject", "reject"),  # Crowdfunding.hs:154-160
    ("collect window starts early (source REJECT)", ctx([OWNER], closed(999, 2000), COLLECT, C1), C.Constr(0, (C.b(C1),)), COLLECT, "reject", "reject"),  # Crowdfunding.hs:121-122
    ("collect window ends late (source REJECT)", ctx([OWNER], closed(1000, 2001), COLLECT, C1), C.Constr(0, (C.b(C1),)), COLLECT, "reject", "reject"),  # Crowdfunding.hs:124-127
    ("minting purpose (source REJECT)", ctx([OWNER], closed(1000, 2000), COLLECT, C1, purpose=MINT), C.Constr(0, (C.b(C1),)), COLLECT, "reject", "reject"),  # Crowdfunding.hs:139-143
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
