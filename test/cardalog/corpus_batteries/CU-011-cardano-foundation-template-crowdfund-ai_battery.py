# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-011-cardano-foundation-template-crowdfund-ai):
#   unit: CU-011-cardano-foundation-template-crowdfund-ai
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : crowdfund/onchain/aiken/validators/crowdfund.ak
#   fetched blob sha: e2e8577a7ad95113d481ecdbe973bf56cc627802 (origin: github; bytes fetched at the pinned commit)
#   source sha256: a2a83372428f20a4858d15f14b4ce10720770f3a9cfc73fa086e18528b7e2d31 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: the source validator is parameterised over beneficiary:
# VerificationKeyHash, goal: Int, deadline: Int (crowdfund.ak:27-31). The
# battery instantiates beneficiary = BEN, goal = GOAL, deadline = T.
# `:- param(beneficiary, pkh)`, `:- param(goal, integer)` and
# `:- param(deadline, integer)` are bound from the sidecar in declaration
# order (SUB-PARAM-1; deployment configuration, never source literals).
# (CU-011-cardano-foundation-template-crowdfund-ai.params.json, sha256 bound by the checker).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: strict decode_data casts,
# own_out_ref/3 + tx_input/3 own-input binding, the spent TxOut destructured for
# its OutputDatum constructor, map_entry folds over the wallets).
# WIRE SHAPE (verified row-by-row against the fetched original crowdfund.ak;
# one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: crowdfund.ak:23-25 CrowdfundDatum { wallets: Pairs<VerificationKeyHash, Int> } (Constr 0 arity 1)
#   redeemer: crowdfund.ak:17-21 Action = DONATE | WITHDRAW | RECLAIM (tags 0/1/2)
# WIRE-DATUM: Constr(tags=0;arity=1)|Constr(tags=0;arity=0)|int|none @ crowdfund.ak:23-25
# WIRE-REDEEMER: Constr(tags=0..3;arity=0) @ crowdfund.ak:17-21
#   row 1: crowdfund.ak:46-50 (withdraw lovelace = goal beneficiary signs: both ACCEPT)
#   row 2: crowdfund.ak:48 (withdraw lovelace above goal: both ACCEPT)
#   row 3: crowdfund.ak:49 (withdraw signers [D1,BEN] empty wallets: both ACCEPT)
#   row 4: crowdfund.ak:48 (withdraw lovelace below goal: both REJECT)
#   row 5: crowdfund.ak:47 (withdraw lower bound = deadline: both REJECT)
#   row 6: crowdfund.ak:47 (withdraw lower bound before deadline: both REJECT)
#   row 7: crowdfund.ak:47 (withdraw lower bound NegInf: both REJECT)
#   row 8: crowdfund.ak:49 (withdraw donor signs: both REJECT)
#   row 9: crowdfund.ak:49 (withdraw unsigned: both REJECT)
#   row 10: crowdfund.ak:62-68 (reclaim all stake D1 signs after deadline: both ACCEPT)
#   row 11: crowdfund.ak:56-60 (reclaim both donors drain: both ACCEPT)
#   row 12: crowdfund.ak:67 (reclaim drain lovelace = goal: both ACCEPT)
#   row 13: crowdfund.ak:67 (reclaim drain above goal: both REJECT)
#   row 14: crowdfund.ak:66 (reclaim drain lower bound = deadline: both REJECT)
#   row 15: crowdfund.ak:66 (reclaim drain lower bound NegInf: both REJECT)
#   row 16: crowdfund.ak:72-92 (reclaim partial D1 leaves D2: both ACCEPT)
#   row 17: crowdfund.ak:42 (reclaim partial with other wallet input first: both ACCEPT)
#   row 18: crowdfund.ak:80-92 (reclaim partial signer not in wallets: both ACCEPT)
#   row 19: crowdfund.ak:80-88 (reclaim partial D1 stays in ledger: both REJECT)
#   row 20: crowdfund.ak:89 (reclaim partial continuing lovelace too low: both REJECT)
#   row 21: crowdfund.ak:91 (reclaim partial at goal: both REJECT)
#   row 22: crowdfund.ak:90 (reclaim partial lower bound = deadline: both REJECT)
#   row 23: crowdfund.ak:73-75 (reclaim partial no continuing output: both REJECT)
#   row 24: crowdfund.ak:73-74 (reclaim partial output at another script: both REJECT)
#   row 25: crowdfund.ak:77 (reclaim partial continuing datum bare record: both REJECT)
#   row 26: crowdfund.ak:76 (reclaim partial continuing datum hash: both REJECT)
#   row 27: crowdfund.ak:76 (reclaim partial continuing no datum: both REJECT)
#   row 28: crowdfund.ak:100-116 (donate pot grows ledger matches: both ACCEPT)
#   row 29: crowdfund.ak:100-116 (donate after the deadline: both ACCEPT)
#   row 30: crowdfund.ak:111-113 (donate pot unchanged: both REJECT)
#   row 31: crowdfund.ak:111-113 (donate pot shrinks: both REJECT)
#   row 32: crowdfund.ak:114 (donate ledger sum below pot: both REJECT)
#   row 33: crowdfund.ak:114 (donate ledger sum above pot: both REJECT)
#   row 34: crowdfund.ak:101-103 (donate no continuing output: both REJECT)
#   row 35: crowdfund.ak:105 (donate continuing datum Option-wrapped: both REJECT)
#   row 36: crowdfund.ak:104 (donate continuing datum hash: both REJECT)
#   row 37: crowdfund.ak:101-102 (donate output at another script: both REJECT)
#   row 38: crowdfund.ak:119-121 (datum-less DONATE: both ACCEPT)
#   row 39: crowdfund.ak:119-121 (datum-less WITHDRAW unsigned: both ACCEPT)
#   row 40: crowdfund.ak:119-121 (datum-less RECLAIM unsigned: both ACCEPT)
#   row 41: crowdfund.ak:23-25 (withdraw datum integer: both REJECT)
#   row 42: crowdfund.ak:23-25 (withdraw datum without wallets field: both REJECT)
#   row 43: crowdfund.ak:17-21 (redeemer Constr 3: both REJECT)
#   row 44: crowdfund.ak:125-127 (withdraw minting purpose: both REJECT)
#   row 45: crowdfund.ak:125-127 (withdraw rewarding purpose: both REJECT)
#   row 46: crowdfund.ak:125-127 (withdraw certifying purpose: both REJECT)
#   row 47: crowdfund.ak:46-50 (withdraw own datum carried by hash: both ACCEPT)
#   row 48: crowdfund.ak:48 (withdraw own datum carried by hash, goal missed: both REJECT)
#   row 49: crowdfund.ak:56-60 (reclaim drain duplicated signatory counts once: both ACCEPT)
#   row 50: crowdfund.ak:67 (reclaim drain lovelace one above goal: both REJECT)
#   row 51: crowdfund.ak:89 (reclaim partial continuing lovelace one short: both REJECT)
#   row 52: crowdfund.ak:91 (reclaim partial pot one below goal: both ACCEPT)
#   row 53: crowdfund.ak:73-74 (reclaim partial with an extra output elsewhere: both ACCEPT)
#   row 54: crowdfund.ak:111-114 (donate pot grows by one lovelace: both ACCEPT)
#   row 55: crowdfund.ak:101-103 (donate extra output elsewhere: both ACCEPT)
#   row 56: crowdfund.ak:23-25 (withdraw datum with an integer wallet key: both REJECT)
#   row 57: crowdfund.ak:77 (reclaim partial continuing wallets with a non-integer value: both REJECT)
#   row 58: crowdfund.ak:104 (donate continuing datum without inline form: both REJECT)
#!/usr/bin/env python3
"""Battery CU-011 crowdfund-aiken, CardaLog open-world re-expression.

Oracle: pinned original crowdfund.ak @ cbc86fc5: validator
crowdfund(beneficiary, goal, deadline) (:27-31) applied per instance;
spend(datum_opt: Option<CrowdfundDatum>, redeemer: Action, utxo, self)
(:32-37). `None` datum accepts (:121); `Some(datum)` finds the own input
(:42) and dispatches WITHDRAW (:46-50), RECLAIM (:53-95), DONATE
(:100-116). No handler besides spend (else(_) fail, :125-127). The
RECLAIM partial branch decodes the continuing inline datum as
Some(CrowdfundDatum{..}) (:77, an Option-wrapped record) while DONATE
decodes it as a bare CrowdfundDatum (:105): the rows below feed both
shapes to both arms. Each row's `orig` verdict is derived from the cited
source lines.

Helper semantics pinned (cocktail vodka and the repo-local utils.ak are not
in the fetched bytes): valid_after is the strict lower-bound fence of the
CU-021/CU-041 oracle rows; get_output_by_address (utils.ak) is read as "the
first output at the full address", and no row has two outputs at the script
address; dict.from_pairs duplicate keys are not probed by any row.

Datum-less spends (None -> True, :121) are rows whose own UTxO carries no
datum, with a ledger-consistent empty ScriptInfo datum.
"""
import os
import os as _os
import sys
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-011-cardano-foundation-template-crowdfund-ai"
TAG = "cu011"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

BEN = bytes([0xBB]) * 28
D1 = bytes([0xD1]) * 28
D2 = bytes([0xD2]) * 28
D3 = bytes([0xD3]) * 28
SH = bytes([0x55]) * 28
OTHER_SH = bytes([0x56]) * 28
GOAL = 10_000_000
T = 1700000000000
TXID = bytes.fromhex("aa" * 32)


def addr(sh=SH):
    return C.Constr(0, (C.Constr(1, (C.b(sh),)), C.nothing()))


def txout(a, lovelace, datum):
    return C.Constr(0, (a, C.ada_value(lovelace), datum, C.nothing()))


NODATUM = C.Constr(0, ())
def inline(d):
    return C.Constr(2, (d,))
def hashed():
    return C.Constr(1, (C.b(bytes([9]) * 32),))


def wallets(*pairs):
    return C.Constr(0, (C.Map(tuple((C.b(k), C.i(v)) for k, v in pairs)),))


def some(d):
    return C.Constr(0, (d,))


# Datums: per-donor ledgers.
W2 = wallets((D1, 4_000_000), (D2, 6_000_000))      # sum 10M
W2S = wallets((D1, 4_000_000), (D2, 5_000_000))     # sum 9M
W1 = wallets((D1, 4_000_000))
W2_ONLY = wallets((D2, 5_000_000))
W_OVER = wallets((D1, 12_000_000))
W_GOAL = wallets((D1, 10_000_000))
W0 = wallets()
D_INT = C.i(5)
D_EMPTY = C.Constr(0, ())

IV = lambda lo: C.interval_half_open(lo, lo + 1_000_000)
OPEN_LO = lambda t: C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(t), False), C.bound(C.finite(t + 1000000), False)))
NEGINF = C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), True), C.bound(C.finite(T + 1000000), False)))

DONATE = C.Constr(0, ())
WITHDRAW = C.Constr(1, ())
RECLAIM = C.Constr(2, ())
R3 = C.Constr(3, ())
WITHDRAW_F = C.Constr(1, (C.i(0),))
MINT_PURPOSE = C.minting_script_info(bytes([5]) * 28)

WALLET_IN = C.tx_in(bytes.fromhex("bb" * 32), 1, D3, 5_000_000)


def ctx(red, signers, d, lovelace, outs=(), lo=5, validity=None, purpose=None,
        si=0, pre=()):
    """Spend of the own crowdfund UTxO (TXID#0) holding `lovelace`, datum `d`."""
    own = C.Constr(0, (C.tx_out_ref(TXID, 0), txout(addr(), lovelace, inline(d) if d is not None else NODATUM)))
    info = C.tx_info(inputs=list(pre) + [own], outputs=list(outs),
                     signatories=list(signers),
                     validity=validity if validity is not None else IV(lo))
    sd = d if si == 0 else si
    sp = purpose if purpose is not None else C.spending_script_info(TXID, 0, sd)
    return C.script_context(info, red, sp)


DATUM_HASH = bytes([0x77]) * 32


def ctx_hash(red, signers, d, lovelace, lo=5, with_witness=True):
    """Spend of the own UTxO whose datum is carried by hash; the datum rides the TxInfo datums map."""
    own = C.Constr(0, (C.tx_out_ref(TXID, 0), txout(addr(), lovelace, C.Constr(1, (C.b(DATUM_HASH),)))))
    datums = C.Map(((C.b(DATUM_HASH), d),)) if with_witness else None
    info = C.tx_info(inputs=[own], outputs=[], signatories=list(signers), validity=IV(lo), datums=datums)
    return C.script_context(info, red, C.spending_script_info(TXID, 0, d))


def cont(lovelace, datum, sh=SH, form="inline"):
    dd = inline(datum) if form == "inline" else (hashed() if form == "hash" else NODATUM)
    return txout(addr(sh), lovelace, dd)


cases = [
    # --- WITHDRAW (crowdfund.ak:46-50) --------------------------------
    ("withdraw lovelace = goal beneficiary signs", ctx(WITHDRAW, [BEN], W2, GOAL, lo=T + 1), W2, WITHDRAW, "accept", "accept"),  # crowdfund.ak:46-50 WITHDRAW happy path
    ("withdraw lovelace above goal", ctx(WITHDRAW, [BEN], W2, GOAL + 5_000_000, lo=T + 1), W2, WITHDRAW, "accept", "accept"),  # crowdfund.ak:48 >= goal
    ("withdraw signers [D1,BEN] empty wallets", ctx(WITHDRAW, [D1, BEN], W0, GOAL, lo=T + 5000), W0, WITHDRAW, "accept", "accept"),  # crowdfund.ak:49 key_signed membership, wallets unread
    ("withdraw lovelace below goal", ctx(WITHDRAW, [BEN], W2, GOAL - 1, lo=T + 1), W2, WITHDRAW, "reject", "reject"),  # crowdfund.ak:48 >= goal fails
    ("withdraw lower bound = deadline", ctx(WITHDRAW, [BEN], W2, GOAL, lo=T), W2, WITHDRAW, "reject", "reject"),  # crowdfund.ak:47 valid_after strict
    ("withdraw lower bound before deadline", ctx(WITHDRAW, [BEN], W2, GOAL, lo=T - 1), W2, WITHDRAW, "reject", "reject"),  # crowdfund.ak:47 valid_after
    ("withdraw lower bound NegInf", ctx(WITHDRAW, [BEN], W2, GOAL, validity=NEGINF), W2, WITHDRAW, "reject", "reject"),  # crowdfund.ak:47 infinite lower bound fails
    ("withdraw donor signs", ctx(WITHDRAW, [D1], W2, GOAL, lo=T + 1), W2, WITHDRAW, "reject", "reject"),  # crowdfund.ak:49 key_signed(beneficiary) fails
    ("withdraw unsigned", ctx(WITHDRAW, [], W2, GOAL, lo=T + 1), W2, WITHDRAW, "reject", "reject"),  # crowdfund.ak:49 key_signed(beneficiary) fails
    # --- RECLAIM, last reclaimers (crowdfund.ak:62-68) ----------------
    ("reclaim all stake D1 signs after deadline", ctx(RECLAIM, [D1], W2, 4_000_000, lo=T + 1), W2, RECLAIM, "accept", "accept"),  # crowdfund.ak:62-68 drain branch
    ("reclaim both donors drain", ctx(RECLAIM, [D1, D2], W2S, 9_000_000, lo=T + 1), W2S, RECLAIM, "accept", "accept"),  # crowdfund.ak:56-60 batch reclaim sums signers
    ("reclaim drain lovelace = goal", ctx(RECLAIM, [D1], W_GOAL, GOAL, lo=T + 1), W_GOAL, RECLAIM, "accept", "accept"),  # crowdfund.ak:67 lovelace_in_script <= goal
    ("reclaim drain above goal", ctx(RECLAIM, [D1], W_OVER, 12_000_000, lo=T + 1), W_OVER, RECLAIM, "reject", "reject"),  # crowdfund.ak:67 <= goal fails
    ("reclaim drain lower bound = deadline", ctx(RECLAIM, [D1], W2, 4_000_000, lo=T), W2, RECLAIM, "reject", "reject"),  # crowdfund.ak:66 valid_after strict
    ("reclaim drain lower bound NegInf", ctx(RECLAIM, [D1], W2, 4_000_000, validity=NEGINF), W2, RECLAIM, "reject", "reject"),  # crowdfund.ak:66 infinite lower bound fails
    # --- RECLAIM, partial (crowdfund.ak:72-92) ------------------------
    ("reclaim partial D1 leaves D2", ctx(RECLAIM, [D1], W2S, 9_000_000, [cont(5_000_000, some(W2_ONLY))], lo=T + 1), W2S, RECLAIM, "accept", "accept"),  # crowdfund.ak:72-92 partial reclaim happy path
    ("reclaim partial with other wallet input first", ctx(RECLAIM, [D1], W2S, 9_000_000, [cont(5_000_000, some(W2_ONLY))], lo=T + 1, pre=[WALLET_IN]), W2S, RECLAIM, "accept", "accept"),  # crowdfund.ak:42 find_input among several inputs
    ("reclaim partial signer not in wallets", ctx(RECLAIM, [D3], W2S, 9_000_000, [cont(9_000_000, some(W2S))], lo=T + 1), W2S, RECLAIM, "accept", "accept"),  # crowdfund.ak:80-92 no signer in the new ledger
    ("reclaim partial D1 stays in ledger", ctx(RECLAIM, [D1], W2S, 9_000_000, [cont(5_000_000, some(W2S))], lo=T + 1), W2S, RECLAIM, "reject", "reject"),  # crowdfund.ak:80-88 donors_removed must be False
    ("reclaim partial continuing lovelace too low", ctx(RECLAIM, [D1], W2S, 9_000_000, [cont(4_000_000, some(W2_ONLY))], lo=T + 1), W2S, RECLAIM, "reject", "reject"),  # crowdfund.ak:89 lovelace_in_script <= out + donated
    ("reclaim partial at goal", ctx(RECLAIM, [D1], W2, GOAL, [cont(6_000_000, some(wallets((D2, 6_000_000))))], lo=T + 1), W2, RECLAIM, "reject", "reject"),  # crowdfund.ak:91 lovelace_in_script < goal strict
    ("reclaim partial lower bound = deadline", ctx(RECLAIM, [D1], W2S, 9_000_000, [cont(5_000_000, some(W2_ONLY))], lo=T), W2S, RECLAIM, "reject", "reject"),  # crowdfund.ak:90 valid_after strict
    ("reclaim partial no continuing output", ctx(RECLAIM, [D1], W2S, 9_000_000, [], lo=T + 1), W2S, RECLAIM, "reject", "reject"),  # crowdfund.ak:73-75 expect Some(script_output)
    ("reclaim partial output at another script", ctx(RECLAIM, [D1], W2S, 9_000_000, [cont(5_000_000, some(W2_ONLY), sh=OTHER_SH)], lo=T + 1), W2S, RECLAIM, "reject", "reject"),  # crowdfund.ak:73-74 address match
    ("reclaim partial continuing datum bare record", ctx(RECLAIM, [D1], W2S, 9_000_000, [cont(5_000_000, W2_ONLY)], lo=T + 1), W2S, RECLAIM, "reject", "reject"),  # crowdfund.ak:77 expect Some(CrowdfundDatum) needs the Option wrapper
    ("reclaim partial continuing datum hash", ctx(RECLAIM, [D1], W2S, 9_000_000, [cont(5_000_000, None, form="hash")], lo=T + 1), W2S, RECLAIM, "reject", "reject"),  # crowdfund.ak:76 expect InlineDatum
    ("reclaim partial continuing no datum", ctx(RECLAIM, [D1], W2S, 9_000_000, [cont(5_000_000, None, form="none")], lo=T + 1), W2S, RECLAIM, "reject", "reject"),  # crowdfund.ak:76 expect InlineDatum
    # --- DONATE (crowdfund.ak:100-116) --------------------------------
    ("donate pot grows ledger matches", ctx(DONATE, [], W2, 5_000_000, [cont(10_000_000, W2)]), W2, DONATE, "accept", "accept"),  # crowdfund.ak:100-116 DONATE happy path
    ("donate after the deadline", ctx(DONATE, [D3], W2, 5_000_000, [cont(10_000_000, W2)], lo=T + 1), W2, DONATE, "accept", "accept"),  # crowdfund.ak:100-116 no deadline check
    ("donate pot unchanged", ctx(DONATE, [], W2, 10_000_000, [cont(10_000_000, W2)]), W2, DONATE, "reject", "reject"),  # crowdfund.ak:111-113 pot must grow
    ("donate pot shrinks", ctx(DONATE, [], W2, 11_000_000, [cont(10_000_000, W2)]), W2, DONATE, "reject", "reject"),  # crowdfund.ak:111-113 pot must grow
    ("donate ledger sum below pot", ctx(DONATE, [], W2, 5_000_000, [cont(11_000_000, W2)]), W2, DONATE, "reject", "reject"),  # crowdfund.ak:114 donated_amount == output lovelace
    ("donate ledger sum above pot", ctx(DONATE, [], W2, 5_000_000, [cont(9_000_000, W2)]), W2, DONATE, "reject", "reject"),  # crowdfund.ak:114 donated_amount == output lovelace
    ("donate no continuing output", ctx(DONATE, [], W2, 5_000_000, []), W2, DONATE, "reject", "reject"),  # crowdfund.ak:101-103 expect Some(script_output)
    ("donate continuing datum Option-wrapped", ctx(DONATE, [], W2, 5_000_000, [cont(10_000_000, some(W2))]), W2, DONATE, "reject", "reject"),  # crowdfund.ak:105 expect CrowdfundDatum bare record
    ("donate continuing datum hash", ctx(DONATE, [], W2, 5_000_000, [cont(10_000_000, None, form="hash")]), W2, DONATE, "reject", "reject"),  # crowdfund.ak:104 expect InlineDatum
    ("donate output at another script", ctx(DONATE, [], W2, 5_000_000, [cont(10_000_000, W2, sh=OTHER_SH)]), W2, DONATE, "reject", "reject"),  # crowdfund.ak:101-102 address match
    # --- datum-less spends (crowdfund.ak:119-121) ---------------------
    ("datum-less DONATE", ctx(DONATE, [], None, 5_000_000, [], si=None), None, DONATE, "accept", "accept"),  # crowdfund.ak:119-121 None -> True
    ("datum-less WITHDRAW unsigned", ctx(WITHDRAW, [], None, 1, [], si=None), None, WITHDRAW, "accept", "accept"),  # crowdfund.ak:119-121 None -> True
    ("datum-less RECLAIM unsigned", ctx(RECLAIM, [], None, 1, [], si=None), None, RECLAIM, "accept", "accept"),  # crowdfund.ak:119-121 None -> True
    # --- malformed inputs / purposes ----------------------------------
    ("withdraw datum integer", ctx(WITHDRAW, [BEN], D_INT, GOAL, lo=T + 1), D_INT, WITHDRAW, "reject", "reject"),  # crowdfund.ak:23-25 expect CrowdfundDatum
    ("withdraw datum without wallets field", ctx(WITHDRAW, [BEN], D_EMPTY, GOAL, lo=T + 1), D_EMPTY, WITHDRAW, "reject", "reject"),  # crowdfund.ak:23-25 wallets field required
    ("redeemer Constr 3", ctx(R3, [BEN], W2, GOAL, lo=T + 1), W2, R3, "reject", "reject"),  # crowdfund.ak:17-21 no such action
    ("withdraw minting purpose", ctx(WITHDRAW, [BEN], W2, GOAL, lo=T + 1, purpose=MINT_PURPOSE), W2, WITHDRAW, "reject", "reject"),  # crowdfund.ak:125-127 else(_) fail
    ("withdraw rewarding purpose", ctx(WITHDRAW, [BEN], W2, GOAL, lo=T + 1, purpose=C.rewarding_script_info()), W2, WITHDRAW, "reject", "reject"),  # crowdfund.ak:125-127 else(_) fail
    ("withdraw certifying purpose", ctx(WITHDRAW, [BEN], W2, GOAL, lo=T + 1, purpose=C.certifying_script_info()), W2, WITHDRAW, "reject", "reject"),  # crowdfund.ak:125-127 else(_) fail

    ("withdraw own datum carried by hash", ctx_hash(WITHDRAW, [BEN], W2, GOAL, lo=T + 1), W2, WITHDRAW, "accept", "accept"),  # crowdfund.ak:46-50 datum_opt is the witness datum
    ("withdraw own datum carried by hash, goal missed", ctx_hash(WITHDRAW, [BEN], W2, GOAL - 1, lo=T + 1), W2, WITHDRAW, "reject", "reject"),  # crowdfund.ak:48 >= goal fails
    ("reclaim drain duplicated signatory counts once", ctx(RECLAIM, [D1, D1], W2, 4_000_000, lo=T + 1), W2, RECLAIM, "accept", "accept"),  # crowdfund.ak:56-60 the filter runs over the wallets
    ("reclaim drain lovelace one above goal", ctx(RECLAIM, [D1], wallets((D1, GOAL + 1)), GOAL + 1, lo=T + 1), wallets((D1, GOAL + 1)), RECLAIM, "reject", "reject"),  # crowdfund.ak:67 <= goal off by one
    ("reclaim partial continuing lovelace one short", ctx(RECLAIM, [D1], W2S, 9_000_000, [cont(4_999_999, some(W2_ONLY))], lo=T + 1), W2S, RECLAIM, "reject", "reject"),  # crowdfund.ak:89 off by one
    ("reclaim partial pot one below goal", ctx(RECLAIM, [D1], wallets((D1, 4_000_000), (D2, GOAL - 4_000_001)), GOAL - 1, [cont(GOAL - 4_000_001, some(wallets((D2, GOAL - 4_000_001))))], lo=T + 1), wallets((D1, 4_000_000), (D2, GOAL - 4_000_001)), RECLAIM, "accept", "accept"),  # crowdfund.ak:91 lovelace_in_script < goal
    ("reclaim partial with an extra output elsewhere", ctx(RECLAIM, [D1], W2S, 9_000_000, [txout(addr(OTHER_SH), 1_000_000, NODATUM), cont(5_000_000, some(W2_ONLY))], lo=T + 1), W2S, RECLAIM, "accept", "accept"),  # crowdfund.ak:73-74 first output at the script address
    ("donate pot grows by one lovelace", ctx(DONATE, [], wallets((D1, 5_000_001)), 5_000_000, [cont(5_000_001, wallets((D1, 5_000_001)))]), wallets((D1, 5_000_001)), DONATE, "accept", "accept"),  # crowdfund.ak:111-114 boundary
    ("donate extra output elsewhere", ctx(DONATE, [], W2, 5_000_000, [txout(addr(OTHER_SH), 1_000_000, NODATUM), cont(10_000_000, W2)]), W2, DONATE, "accept", "accept"),  # crowdfund.ak:101-103 first output at the script address
    ("withdraw datum with an integer wallet key", ctx(WITHDRAW, [BEN], C.Constr(0, (C.Map(((C.i(7), C.i(1)),)),)), GOAL, lo=T + 1), C.Constr(0, (C.Map(((C.i(7), C.i(1)),)),)), WITHDRAW, "reject", "reject"),  # crowdfund.ak:23-25 expect casts every wallet entry
    ("reclaim partial continuing wallets with a non-integer value", ctx(RECLAIM, [D1], W2S, 9_000_000, [cont(5_000_000, some(C.Constr(0, (C.Map(((C.b(D2), C.b(b"x")),)),))))], lo=T + 1), W2S, RECLAIM, "reject", "reject"),  # crowdfund.ak:77 expect Some(CrowdfundDatum) casts every wallet entry
    ("donate continuing datum without inline form", ctx(DONATE, [], W2, 5_000_000, [cont(10_000_000, None, form="none")]), W2, DONATE, "reject", "reject"),  # crowdfund.ak:104 expect InlineDatum
]


if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
