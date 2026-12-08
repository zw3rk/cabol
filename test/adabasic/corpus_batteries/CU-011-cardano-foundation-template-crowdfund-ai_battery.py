# PROVENANCE (Wave 3a open-world re-expression, mechanically checked):
#   unit: CU-011-cardano-foundation-template-crowdfund-ai
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : crowdfund/onchain/aiken/validators/crowdfund.ak
#   fetched blob sha: e2e8577a7ad95113d481ecdbe973bf56cc627802 (origin: github; == ledger original.blob_sha)
#   source sha256: a2a83372428f20a4858d15f14b4ce10720770f3a9cfc73fa086e18528b7e2d31 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# crowdfund.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: crowdfund.ak:23-25 KIND CrowdfundDatum { wallets: Pairs<VerificationKeyHash, Int> } (Constr 0 arity 1)
#   redeemer: crowdfund.ak:17-21 KIND data Action = DONATE | WITHDRAW | RECLAIM (tags 0/1/2)
# WIRE-DATUM: Constr(tags=0;arity=1)|Constr(tags=0;arity=0)|int|none @ crowdfund.ak:23-25
# WIRE-REDEEMER: Constr(tags=0;arity=0)|Constr(tags=1;arity=0)|Constr(tags=1;arity=1)|Constr(tags=2;arity=0)|Constr(tags=3;arity=0) @ crowdfund.ak:17-21
#   row 1: crowdfund.ak:46-50
#   row 2: crowdfund.ak:48
#   row 3: crowdfund.ak:47
#   row 4: crowdfund.ak:49
#   row 5: crowdfund.ak:48
#   row 6: crowdfund.ak:47
#   row 7: crowdfund.ak:47
#   row 8: crowdfund.ak:47
#   row 9: crowdfund.ak:49
#   row 10: crowdfund.ak:49
#   row 11: crowdfund.ak:62-68
#   row 12: crowdfund.ak:56-60
#   row 13: crowdfund.ak:67
#   row 14: crowdfund.ak:67
#   row 15: crowdfund.ak:66
#   row 16: crowdfund.ak:66
#   row 17: crowdfund.ak:72-92
#   row 18: crowdfund.ak:42
#   row 19: crowdfund.ak:80-92
#   row 20: crowdfund.ak:80-88
#   row 21: crowdfund.ak:89
#   row 22: crowdfund.ak:91
#   row 23: crowdfund.ak:90
#   row 24: crowdfund.ak:73-75
#   row 25: crowdfund.ak:73-74
#   row 26: crowdfund.ak:77
#   row 27: crowdfund.ak:76
#   row 28: crowdfund.ak:76
#   row 29: crowdfund.ak:100-116
#   row 30: crowdfund.ak:96-99
#   row 31: crowdfund.ak:111-113
#   row 32: crowdfund.ak:111-113
#   row 33: crowdfund.ak:114
#   row 34: crowdfund.ak:114
#   row 35: crowdfund.ak:101-103
#   row 36: crowdfund.ak:105
#   row 37: crowdfund.ak:104
#   row 38: crowdfund.ak:101-102
#   row 39: crowdfund.ak:121
#   row 40: crowdfund.ak:121
#   row 41: crowdfund.ak:121
#   row 42: crowdfund.ak:32
#   row 43: crowdfund.ak:119-121
#   row 44: crowdfund.ak:66
#   row 45: crowdfund.ak:48
#   row 46: crowdfund.ak:23-25
#   row 47: crowdfund.ak:17-21
#   row 48: crowdfund.ak:23-25
#   row 49: crowdfund.ak:23-25
#   row 50: crowdfund.ak:17-21
#   row 51: crowdfund.ak:17-21
#   row 52: crowdfund.ak:125-127
#   row 53: crowdfund.ak:125-127
#   row 54: crowdfund.ak:125-127
#!/usr/bin/env python3
"""Battery CU-011 crowdfund-aiken (Wave 3a open-world re-expression).

Oracle: pinned original crowdfund.ak @ cbc86fc5: validator
crowdfund(beneficiary, goal, deadline) (:27-31) applied per instance;
spend(datum_opt: Option<CrowdfundDatum>, redeemer: Action, utxo, self)
(:32-37). `None` datum accepts (:121); `Some(datum)` finds the own input
(:42) and dispatches WITHDRAW (:46-50), RECLAIM (:53-95), DONATE
(:100-116). No handler besides spend (else(_) fail, :125-127). The
RECLAIM partial branch decodes the continuing inline datum as
Some(CrowdfundDatum{..}) (:77, an Option-wrapped record) while DONATE
decodes it as a bare CrowdfundDatum (:105): the rows below feed both
shapes to both arms.

Helper semantics pinned: valid_after is the strict lower-bound fence of
the CU-021 oracle rows (vodka 0.1.23, sources not vendored);
get_output_by_address (utils.ak, not part of the fetched bytes) is read
as "the first output at the full address"; every row has at most one
output at the script address, and wallet maps hold distinct keys, so
dict.from_pairs duplicate handling is not probed.

Datum-less spends (:119-121): `None -> True` accepts unconditionally. A
datum-less UTxO, or an OutputDatumHash the transaction does not supply
in its witness datums, has ScriptInfo datum None (rows 39-41, 43); a
supplied hash datum is read exactly like an inline one (rows 42, 44-46).
The redeemer is decoded before the datum match, so an unknown Action
rejects even a datum-less spend (row 47, crowdfund.ak:17-21).

Instance: beneficiary = BEN, goal = GOAL, deadline = T (the --params
sidecar, generated here at runtime).
"""
import json as _json
import os
import os as _os
import sys
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-011-cardano-foundation-template-crowdfund-ai"
TAG = "cu011"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

BEN = bytes([0xBB]) * 28
D1 = bytes([0xD1]) * 28
D2 = bytes([0xD2]) * 28
D3 = bytes([0xD3]) * 28
SH = bytes([0x55]) * 28
OTHER_SH = bytes([0x56]) * 28
GOAL = 10_000_000
T = 1700000000000
TXID = bytes.fromhex("aa" * 32)

os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu011.params.json")
with open(_sidecar, "w") as _f:
    _json.dump({"Beneficiary": BEN.hex(), "Goal": GOAL, "Deadline": T}, _f)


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


HASH_D = bytes([0xCC]) * 32


def ctx(red, signers, d, lovelace, outs=(), lo=5, validity=None, purpose=None,
        si=0, pre=(), ohash=False, supplied=True):
    """Spend of the own crowdfund UTxO (TXID#0) holding `lovelace`, datum `d`.

    ohash: the own UTxO carries OutputDatumHash(HASH_D); `supplied` puts `d`
    in the transaction's witness datums (ScriptInfo datum Some d) or leaves
    the map empty (ScriptInfo datum None)."""
    if ohash:
        od = C.Constr(1, (C.b(HASH_D),))
        dm = C.Map(((C.b(HASH_D), d),)) if supplied else None
        if not supplied:
            si = None
    else:
        od = inline(d) if d is not None else NODATUM
        dm = None
    own = C.Constr(0, (C.tx_out_ref(TXID, 0), txout(addr(), lovelace, od)))
    info = C.tx_info(inputs=list(pre) + [own], outputs=list(outs),
                     signatories=list(signers),
                     validity=validity if validity is not None else IV(lo),
                     datums=dm)
    sd = d if si == 0 else si
    sp = purpose if purpose is not None else C.spending_script_info(TXID, 0, sd)
    return C.script_context(info, red, sp)


def cont(lovelace, datum, sh=SH, form="inline"):
    dd = inline(datum) if form == "inline" else (hashed() if form == "hash" else NODATUM)
    return txout(addr(sh), lovelace, dd)


cases = [
    # --- WITHDRAW (crowdfund.ak:46-50) --------------------------------
    ("withdraw lovelace = goal beneficiary signs", ctx(WITHDRAW, [BEN], W2, GOAL, lo=T + 1), W2, WITHDRAW, "accept", "accept"),  # crowdfund.ak:46-50 WITHDRAW happy path
    ("withdraw lovelace above goal", ctx(WITHDRAW, [BEN], W2, GOAL + 5_000_000, lo=T + 1), W2, WITHDRAW, "accept", "accept"),  # crowdfund.ak:48 >= goal
    ("withdraw open lower bound at deadline", ctx(WITHDRAW, [BEN], W2, GOAL, validity=OPEN_LO(T)), W2, WITHDRAW, "accept", "accept"),  # crowdfund.ak:47 vodka valid_after exclusive bound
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
    ("donate after the deadline", ctx(DONATE, [D3], W2, 5_000_000, [cont(10_000_000, W2)], lo=T + 1), W2, DONATE, "accept", "accept"),  # crowdfund.ak:96-99 no deadline check
    ("donate pot unchanged", ctx(DONATE, [], W2, 10_000_000, [cont(10_000_000, W2)]), W2, DONATE, "reject", "reject"),  # crowdfund.ak:111-113 pot must grow
    ("donate pot shrinks", ctx(DONATE, [], W2, 11_000_000, [cont(10_000_000, W2)]), W2, DONATE, "reject", "reject"),  # crowdfund.ak:111-113 pot must grow
    ("donate ledger sum below pot", ctx(DONATE, [], W2, 5_000_000, [cont(11_000_000, W2)]), W2, DONATE, "reject", "reject"),  # crowdfund.ak:114 donated_amount == output lovelace
    ("donate ledger sum above pot", ctx(DONATE, [], W2, 5_000_000, [cont(9_000_000, W2)]), W2, DONATE, "reject", "reject"),  # crowdfund.ak:114 donated_amount == output lovelace
    ("donate no continuing output", ctx(DONATE, [], W2, 5_000_000, []), W2, DONATE, "reject", "reject"),  # crowdfund.ak:101-103 expect Some(script_output)
    ("donate continuing datum Option-wrapped", ctx(DONATE, [], W2, 5_000_000, [cont(10_000_000, some(W2))]), W2, DONATE, "reject", "reject"),  # crowdfund.ak:105 expect CrowdfundDatum bare record
    ("donate continuing datum hash", ctx(DONATE, [], W2, 5_000_000, [cont(10_000_000, None, form="hash")]), W2, DONATE, "reject", "reject"),  # crowdfund.ak:104 expect InlineDatum
    ("donate output at another script", ctx(DONATE, [], W2, 5_000_000, [cont(10_000_000, W2, sh=OTHER_SH)]), W2, DONATE, "reject", "reject"),  # crowdfund.ak:101-102 address match
    # --- datum-less spends (crowdfund.ak:119-121) ---------------------
    ("datum-less DONATE", ctx(DONATE, [], None, 5_000_000, [], si=None), None, DONATE, "accept", "accept"),  # crowdfund.ak:121 None -> True
    ("datum-less WITHDRAW unsigned", ctx(WITHDRAW, [], None, 1, [], si=None), None, WITHDRAW, "accept", "accept"),  # crowdfund.ak:121 None -> True
    ("datum-less RECLAIM unsigned", ctx(RECLAIM, [], None, 1, [], si=None), None, RECLAIM, "accept", "accept"),  # crowdfund.ak:121 None -> True
    # --- datum-hash UTxOs and the redeemer-first decode ---------------
    ("hash datum supplied reclaim drain", ctx(RECLAIM, [D1], W2, 4_000_000, lo=T + 1, ohash=True), W2, RECLAIM, "accept", "accept"),  # crowdfund.ak:32 supplied hash datum read as Some(datum)
    ("hash datum unsupplied withdraw unsigned", ctx(WITHDRAW, [], W2, 1, lo=T + 1, ohash=True, supplied=False), W2, WITHDRAW, "accept", "accept"),  # crowdfund.ak:121 unsupplied hash -> None -> True
    ("hash datum supplied reclaim drain early", ctx(RECLAIM, [D1], W2, 4_000_000, lo=T, ohash=True), W2, RECLAIM, "reject", "reject"),  # crowdfund.ak:66 valid_after strict, datum read
    ("hash datum supplied withdraw below goal", ctx(WITHDRAW, [BEN], W2, GOAL - 1, lo=T + 1, ohash=True), W2, WITHDRAW, "reject", "reject"),  # crowdfund.ak:48 >= goal, datum read
    ("hash datum supplied malformed integer", ctx(WITHDRAW, [BEN], D_INT, GOAL, lo=T + 1, ohash=True), D_INT, WITHDRAW, "reject", "reject"),  # crowdfund.ak:23-25 expect CrowdfundDatum on the supplied datum
    ("datum-less redeemer Constr 3", ctx(R3, [], None, 1, [], si=None), None, R3, "reject", "reject"),  # crowdfund.ak:17-21 Action decoded before the datum match
    # --- malformed inputs / purposes ----------------------------------
    ("withdraw datum integer", ctx(WITHDRAW, [BEN], D_INT, GOAL, lo=T + 1), D_INT, WITHDRAW, "reject", "reject"),  # crowdfund.ak:23-25 expect CrowdfundDatum
    ("withdraw datum without wallets field", ctx(WITHDRAW, [BEN], D_EMPTY, GOAL, lo=T + 1), D_EMPTY, WITHDRAW, "reject", "reject"),  # crowdfund.ak:23-25 wallets field required
    ("redeemer Constr 3", ctx(R3, [BEN], W2, GOAL, lo=T + 1), W2, R3, "reject", "reject"),  # crowdfund.ak:17-21 no such action
    ("withdraw redeemer with a field", ctx(WITHDRAW_F, [BEN], W2, GOAL, lo=T + 1), W2, WITHDRAW_F, "reject", "reject"),  # crowdfund.ak:17-21 strict nullary decode
    ("withdraw minting purpose", ctx(WITHDRAW, [BEN], W2, GOAL, lo=T + 1, purpose=MINT_PURPOSE), W2, WITHDRAW, "reject", "reject"),  # crowdfund.ak:125-127 else(_) fail
    ("withdraw rewarding purpose", ctx(WITHDRAW, [BEN], W2, GOAL, lo=T + 1, purpose=C.rewarding_script_info()), W2, WITHDRAW, "reject", "reject"),  # crowdfund.ak:125-127 else(_) fail
    ("withdraw certifying purpose", ctx(WITHDRAW, [BEN], W2, GOAL, lo=T + 1, purpose=C.certifying_script_info()), W2, WITHDRAW, "reject", "reject"),  # crowdfund.ak:125-127 else(_) fail
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
