# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-210-helios-escrow):
#   unit: CU-210-helios-escrow
#   original: PiotrNap/escrow-smart-contract @ e037ac7ea8543eae147bdcb7aedf35d3350062a7 : src/Escrow/helios/EscrowContract.hl
#   fetched blob sha: c9fdce19b3c0cc1b0e528d84beae63728e842176 (origin: github)
#   source sha256: 446be0e8d4fe57858d08f580576e81a002746d45efcf5d15aef7c1e54ca01f65
#     (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none; the treasury pkh, beta-tester policy, fee percent and fee
# floor are the source literals (EscrowContract.hl:32-39), spelled in the clauses.
# SOURCE COPY: repo artifact (v0.2.0 open-world dialect): datum read positionally
# via un_constr_fields/list_elem only where the source reads each field; redeemer
# tag dispatched by three exclusive arm clauses; Value >= by nested count_all folds
# over map_entry with a per-asset sum_all over the pkh outputs; selected inputs via a
# list_elem fold over the redeemer's TxOutId list; the service fee as three
# exclusive clauses with an exact treasury lovelace sum and no foreign asset.
# WIRE SHAPE (verified row-by-row against the fetched original EscrowContract.hl):
# ENCODER (original type definitions fixing tag/arity/field order): struct Datum / enum Redeemer (EscrowContract.hl:5-30)
#   datum: struct Datum = Constr 0 [B beneficiary, B benefactor, I releaseDate, I cancelFee,
#     I cancelWindowStart, I cancelWindowEnd, I createdAt, B paymentTokens] (EscrowContract.hl:5-14)
#   redeemer: enum Redeemer = Cancel Constr 0 [B txId, I utxoIdx] | Complete Constr 1 [List of
#     Constr 0 [B txId, I utxoIdx]] | Recycle Constr 2 [] (EscrowContract.hl:16-30)
# WIRE-DATUM: Constr(tags=0;arity=8) @ EscrowContract.hl:5-14 | none @ EscrowContract.hl:67 | int @ EscrowContract.hl:67
# WIRE-REDEEMER: Constr(tags=0..2;arity=0..2) @ EscrowContract.hl:21-30
#   (row 55 feeds an absent datum; row 56 an int datum; row 57 a datum whose benefactor field is an int)
#   row 1: EscrowContract.hl:84-97 (cancel in window, benefactor signs, full refund + 2 ada fee: ACCEPT)
#   row 2: EscrowContract.hl:91 (cancel refund one lovelace short: REJECT)
#   row 3: EscrowContract.hl:91 (cancel refund missing one token: REJECT)
#   row 4: EscrowContract.hl:91 (cancel refund above the Value: ACCEPT)
#   row 5: EscrowContract.hl:91 (cancel refund split over two outputs: ACCEPT)
#   row 6: EscrowContract.hl:93-94 (cancel fee 1,999,999 under the floor: REJECT)
#   row 7: EscrowContract.hl:93-94 (cancel fee exactly the 2 ada floor in two outputs: ACCEPT)
#   row 8: EscrowContract.hl:88,95-96 (cancel with cancelFee 30: pays 3,000,000: ACCEPT)
#   row 9: EscrowContract.hl:88,95-96 (cancel with cancelFee 30: pays 2,999,999: REJECT)
#   row 10: EscrowContract.hl:93-96 (cancel with cancelFee 20 (fee = 2,000,000 exactly): ACCEPT)
#   row 11: EscrowContract.hl:93-94 (cancel, benefactor signs, no fee paid: REJECT)
#   row 12: EscrowContract.hl:98-99 (cancel in window, beneficiary signs, full refund, no fee: ACCEPT)
#   row 13: EscrowContract.hl:99 (cancel in window, beneficiary signs, refund short: REJECT)
#   row 14: EscrowContract.hl:100-101 (cancel in window, neither signs: REJECT)
#   row 15: EscrowContract.hl:100-101 (cancel in window, a stranger signs: REJECT)
#   row 16: EscrowContract.hl:87,93-94 (cancel, both sign, no fee: benefactor branch applies: REJECT)
#   row 17: EscrowContract.hl:87-94 (cancel, both sign, fee paid: ACCEPT)
#   row 18: EscrowContract.hl:84 (cancel at windowEnd - 1: ACCEPT)
#   row 19: EscrowContract.hl:84 (cancel at windowEnd (strict >): REJECT)
#   row 20: EscrowContract.hl:86 (cancel at windowStart (contains inclusive): ACCEPT)
#   row 21: EscrowContract.hl:103-105 (cancel before the window, no signer, full refund: ACCEPT)
#   row 22: EscrowContract.hl:104 (cancel before the window, refund short: REJECT)
#   row 23: EscrowContract.hl:104 (cancel before the window, refund without the token: REJECT)
#   row 24: EscrowContract.hl:79-82 (cancel naming a missing input index: REJECT)
#   row 25: EscrowContract.hl:79-82 (cancel naming a wrong txid: REJECT)
#   row 26: EscrowContract.hl:79-82 (cancel naming a smaller sibling input: ACCEPT)
#   row 27: EscrowContract.hl:108-126 (complete: payout and exact 3 ada service fee: ACCEPT)
#   row 28: EscrowContract.hl:118 (complete without the beneficiary signature: REJECT)
#   row 29: EscrowContract.hl:118 (complete signed by the benefactor only: REJECT)
#   row 30: EscrowContract.hl:120 (complete at the release date (strict >): REJECT)
#   row 31: EscrowContract.hl:120 (complete one after the release date: ACCEPT)
#   row 32: EscrowContract.hl:122 (complete beneficiary short one lovelace: REJECT)
#   row 33: EscrowContract.hl:122 (complete beneficiary without the token: REJECT)
#   row 34: EscrowContract.hl:125 (complete treasury 2,999,999: REJECT)
#   row 35: EscrowContract.hl:125 (complete treasury 3,000,001: REJECT)
#   row 36: EscrowContract.hl:125 (complete without a treasury output: REJECT)
#   row 37: EscrowContract.hl:125 (complete treasury also receives a token: REJECT)
#   row 38: EscrowContract.hl:125 (complete treasury paid over two outputs: ACCEPT)
#   row 39: EscrowContract.hl:41-43,51-53,125 (complete with a beta-tester input: fee 0 and no treasury output: ACCEPT)
#   row 40: EscrowContract.hl:125 (complete with a beta-tester input but the treasury paid 3 ada: REJECT)
#   row 41: EscrowContract.hl:44-48 (complete with a listed payout of 300,000,000: fee 0: ACCEPT)
#   row 42: EscrowContract.hl:44-48,125 (complete with a listed payout of 300,000,000 and 3 ada to the treasury: REJECT)
#   row 43: EscrowContract.hl:44-45 (complete with a listed payout of 299,999,999: fee 3 ada: ACCEPT)
#   row 44: EscrowContract.hl:44-45,125 (complete with a listed payout of 299,999,999 and no treasury output: REJECT)
#   row 45: EscrowContract.hl:108-115 (complete lists two inputs: beneficiary gets both: ACCEPT)
#   row 46: EscrowContract.hl:108-115,122 (complete lists two inputs: beneficiary gets only the first: REJECT)
#   row 47: EscrowContract.hl:108-115 (complete lists the own input twice: counted once: ACCEPT)
#   row 48: EscrowContract.hl:108-115 (complete: an unlisted sibling input is not counted: ACCEPT)
#   row 49: EscrowContract.hl:108-126 (complete listing an id that matches no input (nothing owed): ACCEPT)
#   row 50: EscrowContract.hl:129-131 (recycle after one year by the treasury: ACCEPT)
#   row 51: EscrowContract.hl:131 (recycle exactly one year after createdAt (strict >): REJECT)
#   row 52: EscrowContract.hl:129 (recycle without the treasury signature: REJECT)
#   row 53: EscrowContract.hl:131 (recycle before the year ends: REJECT)
#   row 54: EscrowContract.hl:70,131 (recycle with an open lower bound, closure ignored: ACCEPT)
#   row 55: EscrowContract.hl:67 (spent input without a datum: REJECT)
#   row 56: EscrowContract.hl:67 (int datum: REJECT)
#   row 57: EscrowContract.hl:68 (datum whose benefactor field is an int: REJECT)
#   row 58: EscrowContract.hl:1 (minting purpose: REJECT)
"""Battery CU-210-helios-escrow (FAITHFUL).

Oracle: pinned original EscrowContract.hl @ e037ac7e. Cancel resolves the
redeemer-named input and refunds its whole Value to the benefactor (with the
cancel fee to the beneficiary when the benefactor signs inside the window);
Complete pays the beneficiary the listed inputs' summed Value and the treasury
exactly the service fee; Recycle is the treasury after one year (:67-134).
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-210-helios-escrow"
TAG = "cu210"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "EscrowContract.hl"

BENEFICIARY = "b1" * 28
BENEFACTOR = "b2" * 28
TREASURY = "acae15d3719c18dc69683f3b4ffe7d83df06303a30ea3ebfaca434f5"
BETA = "481146d15d0c9bacc880254f88f944f6a88dba2e917d35fcbf92aa24"
STRANGER = "5a" * 28
REL, WS, WE, CREATED = 5_000, 2_000, 4_000, 1_000
YEAR = 31_536_000_000
LOCK = 10_000_000


def dat(fee=10, benef=BENEFICIARY, benefactor=BENEFACTOR, tokens="B #7b7d", benef_field=None):
    return "Constr 0 [%s, B #%s, I %d, I %d, I %d, I %d, I %d, %s]" % (
        benef_field or "B #%s" % benef, benefactor, REL, fee, WS, WE, CREATED, tokens)


DATUM = dat()
TOK = {(CS, TN): 5}


def own_in(lovelace=LOCK, extra=TOK, d=DATUM):
    return txin(OWN, 0, txout(SH, lovelace, extra, script=True, datum="Constr 2 [%s]" % d))


def o(h, lovelace, extra=None):
    return txout(h, lovelace, extra)


def cancel(txid=OWN, idx=0):
    return "Constr 0 [B #%s, I %d]" % (txid, idx)


def complete(*ids):
    return "Constr 1 [List [%s]]" % ", ".join("Constr 0 [B #%s, I %d]" % i for i in ids)


RECYCLE = "Constr 2 []"
OWNID = (OWN, 0)


def c(outs, red, now, sigs=(), ins=None, d=DATUM, purpose="spend", lower=None, closed=True):
    ins = ins if ins is not None else [own_in(d=d)]
    pur = spend(OWN, 0, d) if purpose == "spend" else ("Constr 1 [Constr 0 [B #%s, I 0], Constr 1 []]" % OWN if purpose == "nodatum" else purpose)
    datum = d if purpose == "spend" else None
    return (ctxv(inputs=ins, outputs=outs, sigs=sigs, purpose=pur, redeemer=red,
                 validity=rngv(lo=lower if lower is not None else fin(now), lo_closed=closed)), datum, red)


FULL = lambda who: o(who, LOCK, TOK)       # the whole escrowed Value
INWIN = 3_000                              # WS <= now < WE
rows = []


def row(name, orig, fed, cite):
    rows.append((name, orig, orig, fed, ORIG + ":" + cite))


# ---- Cancel (:77-106)
row("cancel in window, benefactor signs, full refund + 2 ada fee", "Accept",
    c([FULL(BENEFACTOR), o(BENEFICIARY, 2_000_000)], cancel(), INWIN, (BENEFACTOR,)), "84-97")
row("cancel refund one lovelace short", "Reject",
    c([o(BENEFACTOR, LOCK - 1, TOK), o(BENEFICIARY, 2_000_000)], cancel(), INWIN, (BENEFACTOR,)), "91")
row("cancel refund missing one token", "Reject",
    c([o(BENEFACTOR, LOCK, {(CS, TN): 4}), o(BENEFICIARY, 2_000_000)], cancel(), INWIN, (BENEFACTOR,)), "91")
row("cancel refund above the Value", "Accept",
    c([o(BENEFACTOR, LOCK + 5, {(CS, TN): 6}), o(BENEFICIARY, 2_000_000)], cancel(), INWIN, (BENEFACTOR,)), "91")
row("cancel refund split over two outputs", "Accept",
    c([o(BENEFACTOR, 4_000_000), o(BENEFACTOR, 6_000_000, TOK), o(BENEFICIARY, 2_000_000)], cancel(), INWIN, (BENEFACTOR,)), "91")
row("cancel fee 1,999,999 under the floor", "Reject",
    c([FULL(BENEFACTOR), o(BENEFICIARY, 1_999_999)], cancel(), INWIN, (BENEFACTOR,)), "93-94")
row("cancel fee exactly the 2 ada floor in two outputs", "Accept",
    c([FULL(BENEFACTOR), o(BENEFICIARY, 1_000_000), o(BENEFICIARY, 1_000_000)], cancel(), INWIN, (BENEFACTOR,)), "93-94")
row("cancel with cancelFee 30: pays 3,000,000", "Accept",
    c([FULL(BENEFACTOR), o(BENEFICIARY, 3_000_000)], cancel(), INWIN, (BENEFACTOR,), d=dat(fee=30)), "88,95-96")
row("cancel with cancelFee 30: pays 2,999,999", "Reject",
    c([FULL(BENEFACTOR), o(BENEFICIARY, 2_999_999)], cancel(), INWIN, (BENEFACTOR,), d=dat(fee=30)), "88,95-96")
row("cancel with cancelFee 20 (fee = 2,000,000 exactly)", "Accept",
    c([FULL(BENEFACTOR), o(BENEFICIARY, 2_000_000)], cancel(), INWIN, (BENEFACTOR,), d=dat(fee=20)), "93-96")
row("cancel, benefactor signs, no fee paid", "Reject",
    c([FULL(BENEFACTOR)], cancel(), INWIN, (BENEFACTOR,)), "93-94")
row("cancel in window, beneficiary signs, full refund, no fee", "Accept",
    c([FULL(BENEFACTOR)], cancel(), INWIN, (BENEFICIARY,)), "98-99")
row("cancel in window, beneficiary signs, refund short", "Reject",
    c([o(BENEFACTOR, LOCK - 1, TOK)], cancel(), INWIN, (BENEFICIARY,)), "99")
row("cancel in window, neither signs", "Reject", c([FULL(BENEFACTOR), o(BENEFICIARY, 2_000_000)], cancel(), INWIN, ()), "100-101")
row("cancel in window, a stranger signs", "Reject", c([FULL(BENEFACTOR), o(BENEFICIARY, 2_000_000)], cancel(), INWIN, (STRANGER,)), "100-101")
row("cancel, both sign, no fee: benefactor branch applies", "Reject",
    c([FULL(BENEFACTOR)], cancel(), INWIN, (BENEFACTOR, BENEFICIARY)), "87,93-94")
row("cancel, both sign, fee paid", "Accept",
    c([FULL(BENEFACTOR), o(BENEFICIARY, 2_000_000)], cancel(), INWIN, (BENEFACTOR, BENEFICIARY)), "87-94")
row("cancel at windowEnd - 1", "Accept",
    c([FULL(BENEFACTOR), o(BENEFICIARY, 2_000_000)], cancel(), WE - 1, (BENEFACTOR,)), "84")
row("cancel at windowEnd (strict >)", "Reject",
    c([FULL(BENEFACTOR), o(BENEFICIARY, 2_000_000)], cancel(), WE, (BENEFACTOR,)), "84")
row("cancel at windowStart (contains inclusive)", "Accept",
    c([FULL(BENEFACTOR), o(BENEFICIARY, 2_000_000)], cancel(), WS, (BENEFACTOR,)), "86")
row("cancel before the window, no signer, full refund", "Accept",
    c([FULL(BENEFACTOR)], cancel(), WS - 1, ()), "103-105")
row("cancel before the window, refund short", "Reject",
    c([o(BENEFACTOR, LOCK - 1, TOK)], cancel(), WS - 1, ()), "104")
row("cancel before the window, refund without the token", "Reject",
    c([o(BENEFACTOR, LOCK)], cancel(), WS - 1, ()), "104")
row("cancel naming a missing input index", "Reject",
    c([FULL(BENEFACTOR), o(BENEFICIARY, 2_000_000)], cancel(idx=7), INWIN, (BENEFACTOR,)), "79-82")
row("cancel naming a wrong txid", "Reject",
    c([FULL(BENEFACTOR), o(BENEFICIARY, 2_000_000)], cancel(txid="33" * 32), INWIN, (BENEFACTOR,)), "79-82")
row("cancel naming a smaller sibling input", "Accept",
    c([o(BENEFACTOR, 3_000_000), o(BENEFICIARY, 2_000_000)], cancel("44" * 32, 1), INWIN, (BENEFACTOR,),
      ins=[own_in(), txin("44" * 32, 1, txout(STRANGER, 3_000_000))]), "79-82")
# ---- Complete (:107-127)
SIB = lambda l, extra=None: txin("55" * 32, 2, txout(STRANGER, l, extra))
TRE = lambda l, extra=None: o(TREASURY, l, extra)
row("complete: payout and exact 3 ada service fee", "Accept",
    c([FULL(BENEFICIARY), TRE(3_000_000)], complete(OWNID), 6_000, (BENEFICIARY,)), "108-126")
row("complete without the beneficiary signature", "Reject",
    c([FULL(BENEFICIARY), TRE(3_000_000)], complete(OWNID), 6_000, ()), "118")
row("complete signed by the benefactor only", "Reject",
    c([FULL(BENEFICIARY), TRE(3_000_000)], complete(OWNID), 6_000, (BENEFACTOR,)), "118")
row("complete at the release date (strict >)", "Reject",
    c([FULL(BENEFICIARY), TRE(3_000_000)], complete(OWNID), REL, (BENEFICIARY,)), "120")
row("complete one after the release date", "Accept",
    c([FULL(BENEFICIARY), TRE(3_000_000)], complete(OWNID), REL + 1, (BENEFICIARY,)), "120")
row("complete beneficiary short one lovelace", "Reject",
    c([o(BENEFICIARY, LOCK - 1, TOK), TRE(3_000_000)], complete(OWNID), 6_000, (BENEFICIARY,)), "122")
row("complete beneficiary without the token", "Reject",
    c([o(BENEFICIARY, LOCK), TRE(3_000_000)], complete(OWNID), 6_000, (BENEFICIARY,)), "122")
row("complete treasury 2,999,999", "Reject",
    c([FULL(BENEFICIARY), TRE(2_999_999)], complete(OWNID), 6_000, (BENEFICIARY,)), "125")
row("complete treasury 3,000,001", "Reject",
    c([FULL(BENEFICIARY), TRE(3_000_001)], complete(OWNID), 6_000, (BENEFICIARY,)), "125")
row("complete without a treasury output", "Reject",
    c([FULL(BENEFICIARY)], complete(OWNID), 6_000, (BENEFICIARY,)), "125")
row("complete treasury also receives a token", "Reject",
    c([FULL(BENEFICIARY), TRE(3_000_000, {(CS, TN): 1})], complete(OWNID), 6_000, (BENEFICIARY,)), "125")
row("complete treasury paid over two outputs", "Accept",
    c([FULL(BENEFICIARY), TRE(1_000_000), TRE(2_000_000)], complete(OWNID), 6_000, (BENEFICIARY,)), "125")
row("complete with a beta-tester input: fee 0 and no treasury output", "Accept",
    c([FULL(BENEFICIARY)], complete(OWNID), 6_000, (BENEFICIARY,),
      ins=[own_in(), SIB(2_000_000, {(BETA, "01"): 1})]), "41-43,51-53,125")
row("complete with a beta-tester input but the treasury paid 3 ada", "Reject",
    c([FULL(BENEFICIARY), TRE(3_000_000)], complete(OWNID), 6_000, (BENEFICIARY,),
      ins=[own_in(), SIB(2_000_000, {(BETA, "01"): 1})]), "125")
row("complete with a listed payout of 300,000,000: fee 0", "Accept",
    c([o(BENEFICIARY, 300_000_000, TOK)], complete(OWNID), 6_000, (BENEFICIARY,), ins=[own_in(300_000_000)]), "44-48")
row("complete with a listed payout of 300,000,000 and 3 ada to the treasury", "Reject",
    c([o(BENEFICIARY, 300_000_000, TOK), TRE(3_000_000)], complete(OWNID), 6_000, (BENEFICIARY,), ins=[own_in(300_000_000)]), "44-48,125")
row("complete with a listed payout of 299,999,999: fee 3 ada", "Accept",
    c([o(BENEFICIARY, 299_999_999, TOK), TRE(3_000_000)], complete(OWNID), 6_000, (BENEFICIARY,), ins=[own_in(299_999_999)]), "44-45")
row("complete with a listed payout of 299,999,999 and no treasury output", "Reject",
    c([o(BENEFICIARY, 299_999_999, TOK)], complete(OWNID), 6_000, (BENEFICIARY,), ins=[own_in(299_999_999)]), "44-45,125")
row("complete lists two inputs: beneficiary gets both", "Accept",
    c([o(BENEFICIARY, 15_000_000, TOK), TRE(3_000_000)], complete(OWNID, ("55" * 32, 2)), 6_000, (BENEFICIARY,),
      ins=[own_in(), SIB(5_000_000)]), "108-115")
row("complete lists two inputs: beneficiary gets only the first", "Reject",
    c([o(BENEFICIARY, LOCK, TOK), TRE(3_000_000)], complete(OWNID, ("55" * 32, 2)), 6_000, (BENEFICIARY,),
      ins=[own_in(), SIB(5_000_000)]), "108-115,122")
row("complete lists the own input twice: counted once", "Accept",
    c([FULL(BENEFICIARY), TRE(3_000_000)], complete(OWNID, OWNID), 6_000, (BENEFICIARY,)), "108-115")
row("complete: an unlisted sibling input is not counted", "Accept",
    c([FULL(BENEFICIARY), TRE(3_000_000)], complete(OWNID), 6_000, (BENEFICIARY,), ins=[own_in(), SIB(7_000_000)]), "108-115")
row("complete listing an id that matches no input (nothing owed)", "Accept",
    c([TRE(3_000_000)], complete(("66" * 32, 9)), 6_000, (BENEFICIARY,)), "108-126")
# ---- Recycle (:128-132)
row("recycle after one year by the treasury", "Accept",
    c([o(TREASURY, LOCK)], RECYCLE, CREATED + YEAR + 1, (TREASURY,)), "129-131")
row("recycle exactly one year after createdAt (strict >)", "Reject",
    c([o(TREASURY, LOCK)], RECYCLE, CREATED + YEAR, (TREASURY,)), "131")
row("recycle without the treasury signature", "Reject",
    c([o(TREASURY, LOCK)], RECYCLE, CREATED + YEAR + 1, (BENEFACTOR,)), "129")
row("recycle before the year ends", "Reject",
    c([o(TREASURY, LOCK)], RECYCLE, 6_000, (TREASURY,)), "131")
row("recycle with an open lower bound, closure ignored", "Accept",
    c([o(TREASURY, LOCK)], RECYCLE, CREATED + YEAR + 1, (TREASURY,), closed=False), "70,131")
# ---- shape / purpose
row("spent input without a datum", "Reject", c([FULL(BENEFACTOR)], cancel(), INWIN, (BENEFACTOR,), purpose="nodatum"), "67")
row("int datum", "Reject", c([o(TREASURY, LOCK)], RECYCLE, CREATED + YEAR + 1, (TREASURY,), d="I 5"), "67")
row("datum whose benefactor field is an int", "Reject",
    c([o(TREASURY, LOCK)], RECYCLE, CREATED + YEAR + 1, (TREASURY,), d=dat().replace("B #%s, I %d" % (BENEFACTOR, REL), "I 7, I %d" % REL)), "68")
row("minting purpose", "Reject", c([o(TREASURY, LOCK)], RECYCLE, CREATED + YEAR + 1, (TREASURY,), purpose="Constr 0 [B #%s]" % CS), "1")

if __name__ == "__main__":
    br = [(n, "accept" if oo == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, oo, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
