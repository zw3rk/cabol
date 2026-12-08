# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-214-reward-governance-votes
#   original: HarmonicLabs/reward-gov-votes @ 84b7c677d4c7e31f06b0f7010519b2c656addcb2 : src/index.pebble
#   fetched blob sha: fda6b6d25039215c99233965c84b114d817baea2 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 6871382ba2efe679869e2f8d2c6036ecc1de502770898acf896ce45c3daa4a00 (== SOURCE.md / .abas header)
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: index.pebble:11-11 KIND Constr 0 [credential] | Constr 1 [credential] | Constr 2 [pubkey hash] (ledger Voter: CommitteeVoter, DRepVoter, StakePoolVoter)
#   redeemer: index.pebble:8-24 KIND spend endpoints rewardVote = Constr 0 [] | recoverExpired = Constr 1 []
# WIRE-DATUM: Constr(tags=0|1|2;arity=1)|int|none @ index.pebble:11
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0) @ index.pebble:8-24
#   row 1: index.pebble:11-14
#   row 2: index.pebble:14
#   row 3: index.pebble:14
#   row 4: index.pebble:11-14
#   row 5: index.pebble:11-14
#   row 6: index.pebble:11-14
#   row 7: index.pebble:14
#   row 8: index.pebble:14
#   row 9: index.pebble:14
#   row 10: index.pebble:14
#   row 11: index.pebble:14
#   row 12: index.pebble:14
#   row 13: index.pebble:14
#   row 14: index.pebble:14
#   row 15: index.pebble:14
#   row 16: index.pebble:14
#   row 17: index.pebble:11
#   row 18: index.pebble:11
#   row 19: index.pebble:8-24
#   row 20: index.pebble:21-23
#   row 21: index.pebble:18-24
#   row 22: index.pebble:18-24
#   row 23: index.pebble:21
#   row 24: index.pebble:21
#   row 25: index.pebble:23
#   row 26: index.pebble:23
#   row 27: index.pebble:21
#   row 28: index.pebble:21
#   row 29: index.pebble:21
#   row 30: index.pebble:21
#   row 31: index.pebble:21
#   row 32: index.pebble:22
#   row 33: index.pebble:22
#   row 34: index.pebble:22
#   row 35: index.pebble:23
#   row 36: index.pebble:21
#   row 37: index.pebble:8-24
#   row 38: index.pebble:8-24
#   row 39: index.pebble:11-14
#   row 40: index.pebble:11
#   row 41: index.pebble:18-24
#!/usr/bin/env python3
"""Value battery CU-214 reward governance votes (pebble index.pebble) (adabasic).

Oracle: pinned original index.pebble @ 84b7c677. Parameters govActionId,
expiry and ownerPkh are script constants (:4-6). Two spend endpoints,
dispatched by redeemer constructor index in declaration order: rewardVote
= Constr 0 [] (:8-16), recoverExpired = Constr 1 [] (:18-24). rewardVote
destructures the script-info datum as `Some` voter (:11), looks the voter
up in tx.votes (Voter -> Map GovernanceActionId Vote) and then looks
govActionId up in that inner map (:14); `assert` on the resulting Optional
is read as vote PRESENCE (the vote value is never examined; this is the
only reading under which the "missing vote" message is the failure).
recoverExpired reads no datum and no signature: the raw finite lower bound
of the validity interval must be strictly after expiry (:21), there must
be exactly one output (:22) and its payment credential hash must equal
ownerPkh (:23).

Instance: govActionId = (TxId 0xaa*32, index 2), expiry = 1000, ownerPkh =
K_OWN. The deployment values travel in the --params sidecar (generated here
at runtime; the governance action id is two parameters, tx id and index,
because a record cannot be a deployment parameter).

Dual-verdict rows: each row carries the ORIGINAL's verdict (index.pebble
body, one cite per row) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.
Wave 3d-3: the datum is read from the spent output (the own input; inline,
or resolved by its hash through the witness-set map), not as Ctx.Datum,
so recoverExpired runs on a datum-less spend exactly as the source does
(it never reads the datum) while rewardVote still needs a present datum
(`Some`, :11). Every row therefore carries the datum on its own input as
well as in the ScriptInfo (the ledger guarantees both agree). Nothing is
disclosed: every row agrees.

DROPS (never labelled with an unverified original verdict): a rewardVote or
recoverExpired redeemer with extra fields (pebble's nullary-endpoint decode
of extra fields is not fixed by the pinned source); a malformed Voter datum
whose constructor tag or arity is outside the ledger Voter (pebble's
`as Voter` cast on Data is not fixed by the pinned source; the wire rows
use ledger-valid voters and an integer datum); a script-credential output
whose hash equals ownerPkh (the pinned source does not fix `.hash()` on a
script credential).
"""
import json as _json
import os, struct, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-214-reward-governance-votes"
TAG = "cu214"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

GOV_TX = bytes.fromhex("aa" * 32)
GOV_IX = 2
EXPIRY = 1000
K_OWN = bytes.fromhex("0b" * 28)
K_OTH = bytes.fromhex("0c" * 28)
K_V1 = bytes.fromhex("11" * 28)
K_V2 = bytes.fromhex("22" * 28)
K_V3 = bytes.fromhex("33" * 28)
# Lane 99 r31 B1: batteries create their own dirs so the reverify gate
# passes on a clean tree.
os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu214.params.json")
with open(_sidecar, "w") as f:
    _json.dump({"GovTxId": GOV_TX.hex(), "GovIndex": GOV_IX,
                "Expiry": EXPIRY, "OwnerPkh": K_OWN.hex()}, f)

TXID = bytes.fromhex("dd" * 32)
GOV = C.tx_out_ref(GOV_TX, GOV_IX)
GOV_OTHER_IX = C.tx_out_ref(GOV_TX, 3)
GOV_OTHER_TX = C.tx_out_ref(bytes.fromhex("ab" * 32), GOV_IX)
YES, NO, ABSTAIN = C.Constr(1, ()), C.Constr(0, ()), C.Constr(2, ())
def key_cred(h): return C.Constr(0, (C.b(h),))
def script_cred(h): return C.Constr(1, (C.b(h),))
COMMITTEE_V1 = C.Constr(0, (key_cred(K_V1),))
DREP_V1 = C.Constr(1, (key_cred(K_V1),))
DREP_V1_SCRIPT = C.Constr(1, (script_cred(K_V1),))
DREP_V2 = C.Constr(1, (key_cred(K_V2),))
POOL_V3 = C.Constr(2, (C.b(K_V3),))
RV, RE, R2 = C.Constr(0, ()), C.Constr(1, ()), C.Constr(2, ())
I7 = C.i(7)
MINT = C.minting_script_info(bytes([5]) * 28)

def votes(*entries):
    return C.Map(tuple((v, C.Map(tuple(acts))) for v, acts in entries))

HASH = bytes([0xEE]) * 32
SCRIPT_ADDR = C.Constr(0, (C.Constr(1, (C.b(bytes([0x5C]) * 28),)), C.nothing()))


def own_input(datum, by_hash):
    """The spent output: carries the datum the ledger hands the script
    (inline, a datum hash, or none)."""
    if datum is None:
        od = C.Constr(0, ())
    elif by_hash:
        od = C.Constr(1, (C.b(HASH),))
    else:
        od = C.Constr(2, (datum,))
    return C.Constr(0, (C.tx_out_ref(TXID, 0),
                        C.Constr(0, (SCRIPT_ADDR, C.ada_value(5_000_000), od, C.nothing()))))


def ctx(redeemer, datum, *, votes_map=None, validity=None, outputs=(), purpose=None,
        by_hash=False, supplied=True):
    """Spending context. The own input carries the datum (inline by
    default; by_hash resolves it through the witness-set map, and
    supplied=False leaves the hash unresolved so the script sees none)."""
    dmap = C.Map(((C.b(HASH), datum),)) if (by_hash and supplied and datum is not None) else None
    si_datum = datum if (not by_hash or supplied) else None
    info = C.tx_info(inputs=[own_input(datum, by_hash)], outputs=list(outputs),
                     votes=votes_map, validity=validity, datums=dmap)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, si_datum)
    return C.script_context(info, redeemer, si)

def iv(lo, lo_closed, hi=None, hi_closed=False):
    upper = C.bound(C.pos_inf(), True) if hi is None else C.bound(C.finite(hi), hi_closed)
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), lo_closed), upper))

def out(addr_key, lovelace=2_000_000, hashed=False):
    od = C.Constr(1, (C.b(bytes([0xEE]) * 32),)) if hashed else C.Constr(0, ())
    return C.Constr(0, (C.ledger_address(addr_key), C.ada_value(lovelace), od, C.nothing()))

V_DREP = votes((DREP_V1, [(GOV, YES)]))
EXPIRED = iv(EXPIRY + 1, True)

cases = [
    ("rewardVote DRep key voted yes", ctx(RV, DREP_V1, votes_map=V_DREP), DREP_V1, RV, "accept", "accept"),  # index.pebble:11-14 voter found, action found
    ("rewardVote DRep key voted no (presence only)", ctx(RV, DREP_V1, votes_map=votes((DREP_V1, [(GOV, NO)]))), DREP_V1, RV, "accept", "accept"),  # index.pebble:14 vote value is never examined
    ("rewardVote DRep key abstained (presence only)", ctx(RV, DREP_V1, votes_map=votes((DREP_V1, [(GOV, ABSTAIN)]))), DREP_V1, RV, "accept", "accept"),  # index.pebble:14 vote value is never examined
    ("rewardVote committee voter voted yes", ctx(RV, COMMITTEE_V1, votes_map=votes((COMMITTEE_V1, [(GOV, YES)]))), COMMITTEE_V1, RV, "accept", "accept"),  # index.pebble:11-14 any ledger voter class
    ("rewardVote stake pool voter voted yes", ctx(RV, POOL_V3, votes_map=votes((POOL_V3, [(GOV, YES)]))), POOL_V3, RV, "accept", "accept"),  # index.pebble:11-14 pool voter carries a bare key hash
    ("rewardVote DRep script credential voted yes", ctx(RV, DREP_V1_SCRIPT, votes_map=votes((DREP_V1_SCRIPT, [(GOV, YES)]))), DREP_V1_SCRIPT, RV, "accept", "accept"),  # index.pebble:11-14 script credential voter
    ("rewardVote datum voter second among voters", ctx(RV, DREP_V1, votes_map=votes((DREP_V2, [(GOV, YES)]), (DREP_V1, [(GOV, YES)]))), DREP_V1, RV, "accept", "accept"),  # index.pebble:14 lookup scans the voters
    ("rewardVote govAction second among the voter's actions", ctx(RV, DREP_V1, votes_map=votes((DREP_V1, [(GOV_OTHER_IX, YES), (GOV, NO)]))), DREP_V1, RV, "accept", "accept"),  # index.pebble:14 inner lookup scans the actions
    ("rewardVote no votes at all", ctx(RV, DREP_V1), DREP_V1, RV, "reject", "reject"),  # index.pebble:14 lookup(voter)! on a missing voter
    ("rewardVote voter present, other action index", ctx(RV, DREP_V1, votes_map=votes((DREP_V1, [(GOV_OTHER_IX, YES)]))), DREP_V1, RV, "reject", "reject"),  # index.pebble:14 inner lookup by govActionId misses
    ("rewardVote voter present, other action tx id", ctx(RV, DREP_V1, votes_map=votes((DREP_V1, [(GOV_OTHER_TX, YES)]))), DREP_V1, RV, "reject", "reject"),  # index.pebble:14 inner lookup by govActionId misses
    ("rewardVote voter present with an empty action map", ctx(RV, DREP_V1, votes_map=votes((DREP_V1, []))), DREP_V1, RV, "reject", "reject"),  # index.pebble:14 inner lookup finds nothing
    ("rewardVote only another voter voted", ctx(RV, DREP_V1, votes_map=votes((DREP_V2, [(GOV, YES)]))), DREP_V1, RV, "reject", "reject"),  # index.pebble:14 the datum voter is absent
    ("rewardVote committee vote does not count for the DRep datum", ctx(RV, DREP_V1, votes_map=votes((COMMITTEE_V1, [(GOV, YES)]))), DREP_V1, RV, "reject", "reject"),  # index.pebble:14 voter equality is whole-value: tag 0 vs 1
    ("rewardVote script credential vote does not count for the key datum", ctx(RV, DREP_V1, votes_map=votes((DREP_V1_SCRIPT, [(GOV, YES)]))), DREP_V1, RV, "reject", "reject"),  # index.pebble:14 voter equality is whole-value: key vs script
    ("rewardVote key credential vote does not count for the script datum", ctx(RV, DREP_V1_SCRIPT, votes_map=V_DREP), DREP_V1_SCRIPT, RV, "reject", "reject"),  # index.pebble:14 voter equality is whole-value: script vs key
    ("rewardVote without a datum", ctx(RV, None, votes_map=V_DREP), None, RV, "reject", "reject"),  # index.pebble:11 Some destructure of optionalDatum fails
    ("rewardVote datum is an integer", ctx(RV, I7, votes_map=V_DREP), I7, RV, "reject", "reject"),  # index.pebble:11 the datum does not cast to a Voter
    ("rewardVote minting purpose", ctx(RV, None, votes_map=V_DREP, purpose=MINT), None, RV, "reject", "reject"),  # index.pebble:8-24 spend endpoints only
    ("recoverExpired lower expiry+1 closed, one output to owner", ctx(RE, None, validity=EXPIRED, outputs=[out(K_OWN)]), None, RE, "accept", "accept"),  # index.pebble:21-23 no datum is read
    ("recoverExpired datum-less spend with a Voter datum present", ctx(RE, DREP_V1, validity=EXPIRED, outputs=[out(K_OWN)]), DREP_V1, RE, "accept", "accept"),  # index.pebble:18-24 recoverExpired never reads the datum
    ("recoverExpired datum is an integer", ctx(RE, I7, validity=EXPIRED, outputs=[out(K_OWN)]), I7, RE, "accept", "accept"),  # index.pebble:18-24 the datum is ignored
    ("recoverExpired open lower bound expiry+1", ctx(RE, None, validity=iv(EXPIRY + 1, False), outputs=[out(K_OWN)]), None, RE, "accept", "accept"),  # index.pebble:21 the raw finite value expiry+1 is read; the closure flag is not
    ("recoverExpired much later lower bound, finite upper", ctx(RE, None, validity=iv(EXPIRY + 10**6, True, EXPIRY + 2 * 10**6, False), outputs=[out(K_OWN)]), None, RE, "accept", "accept"),  # index.pebble:21 only the lower bound is read
    ("recoverExpired owner output carries a datum hash", ctx(RE, None, validity=EXPIRED, outputs=[out(K_OWN, hashed=True)]), None, RE, "accept", "accept"),  # index.pebble:23 only the payment credential hash is read
    ("recoverExpired owner output with any value", ctx(RE, None, validity=EXPIRED, outputs=[out(K_OWN, 1)]), None, RE, "accept", "accept"),  # index.pebble:23 no amount is bound
    ("recoverExpired lower bound equals expiry (closed)", ctx(RE, None, validity=iv(EXPIRY, True), outputs=[out(K_OWN)]), None, RE, "reject", "reject"),  # index.pebble:21 strict > expiry
    ("recoverExpired open lower bound at expiry", ctx(RE, None, validity=iv(EXPIRY, False), outputs=[out(K_OWN)]), None, RE, "reject", "reject"),  # index.pebble:21 raw finite value expiry is not > expiry
    ("recoverExpired lower bound below expiry", ctx(RE, None, validity=iv(EXPIRY - 1, True), outputs=[out(K_OWN)]), None, RE, "reject", "reject"),  # index.pebble:21 not expired yet
    ("recoverExpired negative-infinite lower bound", ctx(RE, None, validity=C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), True), C.bound(C.finite(EXPIRY + 5), False))), outputs=[out(K_OWN)]), None, RE, "reject", "reject"),  # index.pebble:21 finite() of a non-finite boundary fails
    ("recoverExpired positive-infinite lower bound", ctx(RE, None, validity=C.Constr(C.INTERVAL_TAG, (C.bound(C.pos_inf(), True), C.bound(C.pos_inf(), True))), outputs=[out(K_OWN)]), None, RE, "reject", "reject"),  # index.pebble:21 finite() of a non-finite boundary fails
    ("recoverExpired two outputs, owner first", ctx(RE, None, validity=EXPIRED, outputs=[out(K_OWN), out(K_OWN)]), None, RE, "reject", "reject"),  # index.pebble:22 exactly one output
    ("recoverExpired owner output plus a change output", ctx(RE, None, validity=EXPIRED, outputs=[out(K_OWN), out(K_OTH)]), None, RE, "reject", "reject"),  # index.pebble:22 exactly one output
    ("recoverExpired no outputs", ctx(RE, None, validity=EXPIRED, outputs=[]), None, RE, "reject", "reject"),  # index.pebble:22 exactly one output
    ("recoverExpired single output to another key", ctx(RE, None, validity=EXPIRED, outputs=[out(K_OTH)]), None, RE, "reject", "reject"),  # index.pebble:23 not the owner
    ("recoverExpired not expired and wrong output", ctx(RE, None, validity=iv(EXPIRY - 1, True), outputs=[out(K_OTH)]), None, RE, "reject", "reject"),  # index.pebble:21 fails first
    ("recoverExpired minting purpose", ctx(RE, None, validity=EXPIRED, outputs=[out(K_OWN)], purpose=MINT), None, RE, "reject", "reject"),  # index.pebble:8-24 spend endpoints only
    ("redeemer Constr 2 (no third endpoint)", ctx(R2, DREP_V1, votes_map=V_DREP, validity=EXPIRED, outputs=[out(K_OWN)]), DREP_V1, R2, "reject", "reject"),  # index.pebble:8-24 two endpoints only
    ("rewardVote datum resolved by hash", ctx(RV, DREP_V1, votes_map=V_DREP, by_hash=True), DREP_V1, RV, "accept", "accept"),  # index.pebble:11-14 a hash-resolved datum is the script-info datum
    ("rewardVote datum hash unsupplied", ctx(RV, DREP_V1, votes_map=V_DREP, by_hash=True, supplied=False), None, RV, "reject", "reject"),  # index.pebble:11 no datum reaches the script: the Some destructure fails
    ("recoverExpired datum hash unsupplied", ctx(RE, DREP_V1, validity=EXPIRED, outputs=[out(K_OWN)], by_hash=True, supplied=False), None, RE, "accept", "accept"),  # index.pebble:18-24 recoverExpired never reads the datum
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
