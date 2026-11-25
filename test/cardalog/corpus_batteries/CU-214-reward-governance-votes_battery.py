# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-214-reward-governance-votes
#   original: HarmonicLabs/reward-gov-votes @ 84b7c677d4c7e31f06b0f7010519b2c656addcb2 : src/index.pebble
#   fetched blob sha: fda6b6d25039215c99233965c84b114d817baea2 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 6871382ba2efe679869e2f8d2c6036ecc1de502770898acf896ce45c3daa4a00 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane 94 r29 ADDENDUM 16 rewrite, disclosed): the source
# validator is parameterised over govActionId: TxOutRef, expiry: int,
# ownerPkh: PubKeyHash (index.pebble:4-6, applied per declaration order).
# The battery instantiates the deployed application pinned by the repo's
# own drivers: GOV_ACTION_ID = b11527fb...:6656 idx 0, EXPIRATION_POSIX =
# 1777507200000, OWNER_PKH = 7f0e0f6f...41de (src/offchain/constants.ts via
# the .clog header:30-37). expiry/1 and owner_pkh/1 are clauseless
# deployment relations bound from this sidecar (SUB-PARAM-1; integer and
# key values are deployment configuration, never source literals);
# govActionId has no cardalog call site (its only consumer is the gapped
# votes lookup) so no relation is invented for it (CU-213 posture).
# (CU-214-reward-governance-votes.params.json, sha256 bound by the checker).
# WIRE SHAPE (verified row-by-row against the fetched original index.pebble):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: the spend datum is the purpose's optionalDatum Option(Voter):
#   Some{ value: expectedVoter as Voter } (index.pebble:11; pebble pin
#   preludeTypesSrc.ts:100-104,127-131). Voter is the three-alternative
#   sum Committee/DRep/StakePool (preludeTypesSrc.ts:85-93); the repo's
#   own driver locks Voter.DRep{ credential: paymentCredHash }
#   (src/offchain/emulated/rewardVote.ts: userVoter DRepKeyHash).
#   redeemer: Constr 0 [] = rewardVote, Constr 1 [] = recoverExpired
#   (rewardVote.ts / recoverExpired.ts drivers; DataConstr(0/1,[])).
# WIRE-DATUM: just(Constr(1,(bytes28))) i.e. Some(DRep{credential}) @ index.pebble:11
# WIRE-REDEEMER: Constr 0 [] | Constr 1 [] @ rewardVote.ts / recoverExpired.ts
#   row 1: index.pebble:14-15 (datum-named voter voted on govActionId: source ACCEPT)
#   row 2: index.pebble:14-15 (no votes entry: source REJECT "missing vote"; artifact ACCEPT: disclosed)
#   row 3: index.pebble:11 (absent datum: source REJECT Some-destructure; artifact REJECT just-head)
#   row 4: index.pebble:21-23 (finite closed lower expiry+1, one output to owner: source ACCEPT)
#   row 5: index.pebble:21 (lower == expiry: source REJECT strict >; artifact REJECT)
#   row 6: index.pebble:22 (two outputs: source REJECT length; artifact REJECT count-cap)
#   row 7: index.pebble:23 (one output not to owner: source REJECT; artifact REJECT)
#   row 8: index.pebble:21 (open lower at exactly expiry: source REJECT raw; artifact ACCEPT t+1: disclosed)
#   row 9: index.pebble:21 (non-finite lower: source REJECT .finite(); artifact REJECT no-sentinel)
#   row 10: header purpose table (minting purpose: not this spending script; both REJECT)
#!/usr/bin/env python3
"""Battery CU-214-reward-governance-votes (PARTIAL: votes-evidence gap disclosed).

Oracle: pinned src/index.pebble @ 84b7c677 (fetched 6871382b... bytes).
rewardVote (Constr 0, index.pebble:8-16) pays whoever submits a tx in which
the datum-named voter voted on the deployed govActionId (tx.votes lookup,
lines 14-15); no signature is required. recoverExpired (Constr 1, lines
18-24) requires a finite validity lower bound strictly greater than expiry
(line 21), exactly one output (line 22) paying ownerPkh (line 23).

The artifact renders the recover leg exactly (expiry/owner_pkh from the
deployment sidecar) and the reward leg as the expressible subset (tag +
present datum); the votes-present check (lines 14-15) is a recorded gap
(no locked-surface relation reads tx.votes: probe-cap-tx-votes, E3008),
so rows where the vote is missing are DISCLOSED (orig=reject/art=accept).
Rows 1 and 4 are honored original-shaped accepts.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
import os as _os
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-214-reward-governance-votes"
TAG = "cu214"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
BATCH = "/Users/angerman/Projects/zw3rk/cabol/.controller/l94-count/r29/batches/5"
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", "CU-214-reward-governance-votes.params.json")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

EXPIRY = 1777507200000
OWNER = bytes.fromhex("7f0e0f6fb80bbfada6e78876ebdf151b87d93630fd844cebd4e641de")
GOV_TX = bytes.fromhex("b11527fbcdc9d41e8f497de64a029a18673a5eefc413718459046f0b7a1a6656")
TXID = bytes.fromhex("aa" * 32)
REWARD = C.Constr(0, ())
RECOVER = C.Constr(1, ())
VOTER = C.Constr(1, (C.b(OWNER),))  # DRep{credential} (rewardVote.ts DRepKeyHash)


def votes_with_entry():
    gov_action = C.tx_out_ref(GOV_TX, 0)
    return C.Map(((VOTER, C.Map((((gov_action, C.Constr(0, ()))),))),))


def ctx_reward(votes, datum_present=True):
    info = C.tx_info(signatories=[], tx_id=TXID, votes=votes,
                     validity=C.interval_closed_from(0))
    si = C.spending_script_info(TXID, 0, VOTER if datum_present else None)
    return C.script_context(info, REWARD, si)


def ctx_recover(lower=None, validity=None, outputs=(), datum_none=True):
    info = C.tx_info(signatories=[], tx_id=TXID,
                     validity=validity if validity is not None
                     else C.interval_closed_from(lower),
                     outputs=outputs)
    si = C.spending_script_info(TXID, 0, None if datum_none else VOTER)
    return C.script_context(info, RECOVER, si)


MINT = C.minting_script_info(bytes([5]) * 28)
ONE_OWNER_OUT = (C.tx_out(OWNER, 5_000_000),)

cases = [
    ("rewardVote vote present (source ACCEPT)", ctx_reward(votes_with_entry()), VOTER, REWARD, "accept", "accept"),  # index.pebble:14-15
    ("rewardVote vote missing (source REJECT; artifact ACCEPT: disclosed)", ctx_reward(C.empty_map()), VOTER, REWARD, "reject", "accept"),  # index.pebble:14-15
    ("rewardVote absent datum (both REJECT)", ctx_reward(votes_with_entry(), datum_present=False), None, REWARD, "reject", "reject"),  # index.pebble:11
    ("recoverExpired exact (source ACCEPT)", ctx_recover(lower=EXPIRY + 1, outputs=ONE_OWNER_OUT), None, RECOVER, "accept", "accept"),  # index.pebble:21-23
    ("recoverExpired lower == expiry (both REJECT)", ctx_recover(lower=EXPIRY, outputs=ONE_OWNER_OUT), None, RECOVER, "reject", "reject"),  # index.pebble:21
    ("recoverExpired two outputs (both REJECT)", ctx_recover(lower=EXPIRY + 1, outputs=ONE_OWNER_OUT + ONE_OWNER_OUT), None, RECOVER, "reject", "reject"),  # index.pebble:22
    ("recoverExpired output not to owner (both REJECT)", ctx_recover(lower=EXPIRY + 1, outputs=(C.tx_out(bytes([9]) * 28, 5_000_000),)), None, RECOVER, "reject", "reject"),  # index.pebble:23
    ("recoverExpired open lower at expiry (source REJECT; artifact ACCEPT: disclosed)", ctx_recover(validity=C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(EXPIRY), False), C.bound(C.pos_inf(), False))), outputs=ONE_OWNER_OUT), None, RECOVER, "reject", "accept"),  # index.pebble:21
    ("recoverExpired non-finite lower (both REJECT)", ctx_recover(validity=C.Constr(C.INTERVAL_TAG, (C.bound(C.pos_inf(), True), C.bound(C.pos_inf(), True))), outputs=ONE_OWNER_OUT), None, RECOVER, "reject", "reject"),  # index.pebble:21
    ("minting purpose (both REJECT)", C.script_context(C.tx_info(tx_id=TXID), REWARD, MINT), VOTER, REWARD, "reject", "reject"),  # header purpose table
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
