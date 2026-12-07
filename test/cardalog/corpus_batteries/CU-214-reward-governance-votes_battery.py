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
# the pinned repo). `:- param(expiry, integer)` and `:- param(owner_pkh, pkh)`
# are bound from this sidecar in declaration order (SUB-PARAM-1; integer and
# key values are deployment configuration, never source literals);
# govActionId has no cardalog call site (its only consumer is the
# inexpressible votes lookup) so no parameter is declared for it.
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
# WIRE-DATUM: Constr(tags=1;arity=1) | none @ index.pebble:11
# WIRE-REDEEMER: Constr(tags=0;arity=0) | Constr(tags=1;arity=0) | Constr(tags=2;arity=0) @ index.pebble:8-24
#   (tag 2 is fed by the no-3rd-endpoint row; the original rejects it)
#   row 1: index.pebble:8-15 (datum-named voter voted on govActionId: source ACCEPT; disclosed under-accept, leg dropped)
#   row 2: index.pebble:14 (no votes entry: source REJECT; artifact REJECT, leg dropped)
#   row 3: index.pebble:14 (vote on other action: source REJECT; artifact REJECT, leg dropped)
#   row 4: index.pebble:14 (other voter voted: source REJECT; artifact REJECT, leg dropped)
#   row 5: index.pebble:11 (absent datum: source REJECT Some-destructure; artifact REJECT)
#   row 6: index.pebble:18-23 (finite closed lower expiry+1, one owner output: source ACCEPT; artifact REJECT: disclosed fail-closed one-tick under-accept)
#   row 7: index.pebble:21 (lower == expiry: source REJECT strict >; artifact REJECT)
#   row 8: index.pebble:21 (open lower at expiry: source REJECT raw; artifact REJECT: effective lower bound L+1 equals closed expiry+1, which the artifact rejects)
#   row 9: index.pebble:21 (non-finite lower: source REJECT .finite(); artifact REJECT)
#   row 10: index.pebble:22 (two outputs: source REJECT length; artifact REJECT two counts)
#   row 11: index.pebble:22 (owner + other pubkey output: source REJECT; artifact REJECT)
#   row 12: index.pebble:22 (owner + script output: source REJECT; artifact REJECT r31 two counts)
#   row 13: index.pebble:22-23 (script + owner output: source REJECT; artifact REJECT r31 two counts)
#   row 14: index.pebble:23 (one output not to owner: source REJECT; artifact REJECT)
#   row 15: index.pebble:22 (zero outputs: source REJECT; artifact REJECT)
#   row 16: index.pebble:19 (absent datum: source ACCEPT datum unread; artifact ACCEPT)
#   row 17: index.pebble:22-23 (owner ada+token output: source ACCEPT; artifact ACCEPT)
#   row 18: index.pebble (redeemer Constr 2: source REJECT no 3rd endpoint; artifact REJECT)
#   row 19: index.pebble:21-23 (finite closed lower expiry+2, one owner output: source ACCEPT; artifact ACCEPT)
#   row 20: index.pebble:21-23 (open lower expiry+1 i.e. raw expiry+1 > expiry, one owner output: source ACCEPT; artifact ACCEPT)
#   row 2: index.pebble:14-15 (no votes entry: source REJECT "missing vote"; artifact REJECT)
#   row 3: index.pebble:11 (absent datum: source REJECT Some-destructure; artifact REJECT just-head)
#   row 4: index.pebble:21-23 (finite closed lower expiry+1, one output to owner: source ACCEPT)
#   row 5: index.pebble:21 (lower == expiry: source REJECT strict >; artifact REJECT)
#   row 6: index.pebble:22 (two outputs: source REJECT length; artifact REJECT count-cap)
#   row 7: index.pebble:23 (one output not to owner: source REJECT; artifact REJECT)
#   row 8: index.pebble:21 (open lower at exactly expiry: source REJECT raw; artifact REJECT)
#   row 9: index.pebble:21 (non-finite lower: source REJECT .finite(); artifact REJECT no-sentinel)
#   row 10: header purpose table (minting purpose: not this spending script; both REJECT)
#!/usr/bin/env python3
"""Battery CU-214-reward-governance-votes (PARTIAL: votes leg not expressed, recover exact from expiry+2).

Oracle: pinned src/index.pebble @ 84b7c677 (fetched 6871382b... bytes).
rewardVote (Constr 0, index.pebble:8-16) pays whoever submits a tx in which
the datum-named voter voted on the deployed govActionId (tx.votes lookup,
lines 14-15); no signature is required. recoverExpired (Constr 1, lines
18-24) requires a finite validity lower bound strictly greater than expiry
(line 21), exactly one output (line 22) paying ownerPkh (line 23).

The artifact renders the recover leg with expiry/owner_pkh from the
deployment sidecar: validity_starts_after(Tx, Expiry), exactly one output
(count_all over tx_output/3), whose payment credential (key or script) is the
owner. It has no clause for the reward leg (the votes-present check, lines
14-15, is inexpressible: the live vocabulary has no tx votes relation): tag 0
has no clause, so row 1 (source ACCEPT) is a disclosed under-accept (fail-closed)
and rows 2-5 (source REJECT) reject on both sides.
Row 6 (closed lower bound exactly expiry+1) is a disclosed fail-closed
under-accept: the source compares the raw lower bound (line 21, isInclusive
ignored) while the validity fences compare the effective bound (open L maps to
L+1), so closed expiry+1 and open expiry are indistinguishable. To never accept
the open-at-expiry case the source rejects (row 8), the artifact requires an
effective lower bound >= expiry+2 and so also rejects closed expiry+1. Rows 19
and 20 honor the accept path at expiry+2 (closed) and open expiry+1.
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


VKEY = bytes.fromhex("44" * 28)
OTHER = bytes.fromhex("55" * 28)
VOTER2 = C.Constr(1, (C.b(OTHER),))
GA = C.tx_out_ref(GOV_TX, 0)
GA2 = C.tx_out_ref(GOV_TX, 1)


def votes(entries):
    return C.Map(tuple((v, C.Map((((g, C.Constr(0, ())),)))) for v, g in entries))


def script_out(lovelace):
    addr = C.Constr(0, (C.Constr(1, (C.b(bytes.fromhex("aa" * 28)),)),
                        C.nothing()))
    return C.Constr(0, (addr, C.ada_value(lovelace), C.Constr(0, ()),
                        C.nothing()))


def closed_from(lo=None, lo_closed=True, hi=None, hi_closed=True):
    lo_e = C.Constr(0, ()) if lo is None else C.finite(lo)
    hi_e = C.Constr(2, ()) if hi is None else C.finite(hi)
    return C.Constr(C.INTERVAL_TAG, (C.bound(lo_e, lo_closed), C.bound(hi_e, hi_closed)))


E1 = closed_from(EXPIRY + 1, True)
LATE = closed_from(EXPIRY + 2, True)


def ctx(red, validity=None, outputs=None, vts=None, datum=VOTER):
    outs = (C.tx_out(OWNER, 9_000_000),) if outputs is None else outputs
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, OWNER, 10_000_000)],
                     outputs=outs,
                     validity=closed_from() if validity is None else validity,
                     votes=C.Map(()) if vts is None else vts)
    si = C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, red, si)


def ada_token_out():
    return (C.Constr(0, (C.Constr(0, (C.Constr(0, (C.b(OWNER),)), C.nothing())),
                      C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(2_000_000)),))),
                             (C.b(bytes.fromhex("cc" * 28)),
                              C.Map(((C.b(bytes.fromhex("abcd")), C.i(7)),))))),
                      C.Constr(0, ()), C.nothing())),)


cases = [
    ("reward voter voted on govAction (source ACCEPT; disclosed votes under-accept)", ctx(REWARD, vts=votes([(VOTER, GA)])), VOTER, REWARD, "accept", "reject"),  # index.pebble:8-15
    ("reward no votes (source REJECT; leg dropped)", ctx(REWARD), VOTER, REWARD, "reject", "reject"),  # index.pebble:14
    ("reward voter voted on other action (source REJECT; leg dropped)", ctx(REWARD, vts=votes([(VOTER, GA2)])), VOTER, REWARD, "reject", "reject"),  # index.pebble:14
    ("reward other voter voted (source REJECT; leg dropped)", ctx(REWARD, vts=votes([(VOTER2, GA)])), VOTER, REWARD, "reject", "reject"),  # index.pebble:14
    ("reward absent datum (source REJECT Some destructure)", ctx(REWARD, vts=votes([(VOTER, GA)]), datum=None), None, REWARD, "reject", "reject"),  # index.pebble:11
    ("recover closed lower exp+1 one owner output (source ACCEPT; artifact REJECT: disclosed fail-closed one-tick under-accept)", ctx(RECOVER, validity=E1), VOTER, RECOVER, "accept", "reject"),  # index.pebble:18-23
    ("recover closed lower exp (source REJECT)", ctx(RECOVER, validity=closed_from(EXPIRY, True)), VOTER, RECOVER, "reject", "reject"),  # index.pebble:21
    ("recover open lower exp (source REJECT raw boundary; artifact REJECT)", ctx(RECOVER, validity=closed_from(EXPIRY, False)), VOTER, RECOVER, "reject", "reject"),  # index.pebble:21
    ("recover -inf lower (source REJECT finite())", ctx(RECOVER, validity=closed_from()), VOTER, RECOVER, "reject", "reject"),  # index.pebble:21
    ("recover two identical owner outputs (source REJECT len==1)", ctx(RECOVER, validity=LATE, outputs=(C.tx_out(OWNER, 9_000_000), C.tx_out(OWNER, 9_000_000))), VOTER, RECOVER, "reject", "reject"),  # index.pebble:22
    ("recover owner + other pubkey output (source REJECT)", ctx(RECOVER, validity=LATE, outputs=(C.tx_out(OWNER, 9_000_000), C.tx_out(bytes.fromhex("bb" * 28), 2_000_000))), VOTER, RECOVER, "reject", "reject"),  # index.pebble:22
    ("recover owner output + SCRIPT output (source REJECT; r30 E7)", ctx(RECOVER, validity=LATE, outputs=(C.tx_out(OWNER, 9_000_000), script_out(2_000_000))), VOTER, RECOVER, "reject", "reject"),  # index.pebble:22
    ("recover SCRIPT output + owner output (source REJECT; r30 E8)", ctx(RECOVER, validity=LATE, outputs=(script_out(2_000_000), C.tx_out(OWNER, 9_000_000))), VOTER, RECOVER, "reject", "reject"),  # index.pebble:22-23
    ("recover one output to non-owner (source REJECT)", ctx(RECOVER, validity=LATE, outputs=(C.tx_out(bytes.fromhex("bb" * 28), 9_000_000),)), VOTER, RECOVER, "reject", "reject"),  # index.pebble:23
    ("recover zero outputs (source REJECT)", ctx(RECOVER, validity=LATE, outputs=()), VOTER, RECOVER, "reject", "reject"),  # index.pebble:22
    ("recover absent datum one owner output (source ACCEPT datum unread)", ctx(RECOVER, validity=LATE, datum=None), None, RECOVER, "accept", "accept"),  # index.pebble:19
    ("recover owner ada+token output (source ACCEPT)", ctx(RECOVER, validity=LATE, outputs=ada_token_out()), VOTER, RECOVER, "accept", "accept"),  # index.pebble:22-23
    ("redeemer Constr 2 [] (source REJECT no 3rd endpoint)", ctx(C.Constr(2, ()), validity=LATE), VOTER, C.Constr(2, ()), "reject", "reject"),  # index.pebble: no 3rd endpoint
    ("recover closed lower exp+2 one owner output (source ACCEPT)", ctx(RECOVER, validity=LATE), VOTER, RECOVER, "accept", "accept"),  # index.pebble:21-23
    ("recover open lower exp+1 one owner output (source ACCEPT raw exp+1 > exp)", ctx(RECOVER, validity=closed_from(EXPIRY + 1, False)), VOTER, RECOVER, "accept", "accept"),  # index.pebble:21-23
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
