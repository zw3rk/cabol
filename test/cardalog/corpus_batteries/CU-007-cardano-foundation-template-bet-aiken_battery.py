# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-007-cardano-foundation-template-bet-aiken):
#   unit: CU-007-cardano-foundation-template-bet-aiken
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : bet/onchain/aiken/validators/bet.ak
#   fetched blob sha: a2dbba4433bf84b7525823ddd56c3420b6c6b646 (origin: github; bytes fetched at the pinned commit)
#   source sha256: fd1bacc7435ee5063eb8ab3930349ce2d4b9d85093561c0bea8261754da24998 (== SOURCE.md cardalog pin and fetch manifest row)
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3).
# WIRE SHAPE (verified row-by-row against the fetched original
# bet.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: bet.ak:20-27 KIND BetDatum { player1: ByteArray, player2: ByteArray, oracle: ByteArray, expiration: Int } (Constr tag 0 arity 4)
#   redeemer: bet.ak:29-32 KIND data Action = JOIN | ANNOUNCE_WINNER { winner: ByteArray } (tags 0/1)
# WIRE-DATUM: Constr(tags=0;arity=4)|int|none @ bet.ak:20-27
# WIRE-REDEEMER: Constr(tags=0;arity=0)|Constr(tags=1;arity=0|1)|Constr(tags=2;arity=0)|int @ bet.ak:29-32
#   row 1: bet.ak:79-118
#   row 2: bet.ak:88-95
#   row 3: bet.ak:108
#   row 4: bet.ak:117
#   row 5: bet.ak:82-86
#   row 6: bet.ak:117
#   row 7: bet.ak:117
#   row 8: bet.ak:106
#   row 9: bet.ak:82-86
#   row 10: bet.ak:82-86
#   row 11: bet.ak:82-86
#   row 12: bet.ak:88-95
#   row 13: bet.ak:94
#   row 14: bet.ak:94
#   row 15: bet.ak:108
#   row 16: bet.ak:108
#   row 17: bet.ak:109
#   row 18: bet.ak:110
#   row 19: bet.ak:112
#   row 20: bet.ak:113
#   row 21: bet.ak:115
#   row 22: bet.ak:115
#   row 23: bet.ak:116
#   row 24: bet.ak:101
#   row 25: bet.ak:101
#   row 26: bet.ak:20-27
#   row 27: bet.ak:20-27
#   row 28: bet.ak:72
#   row 29: bet.ak:125-143
#   row 30: bet.ak:133-134
#   row 31: bet.ak:130-143
#   row 32: bet.ak:140
#   row 33: bet.ak:143
#   row 34: bet.ak:143
#   row 35: bet.ak:143
#   row 36: bet.ak:140
#   row 37: bet.ak:133-136
#   row 38: bet.ak:137
#   row 39: bet.ak:138
#   row 40: bet.ak:138
#   row 41: bet.ak:139
#   row 42: bet.ak:139
#   row 43: bet.ak:139
#   row 44: bet.ak:130
#   row 45: bet.ak:130-131
#   row 46: bet.ak:126
#   row 47: bet.ak:72
#   row 48: bet.ak:29-32
#   row 49: bet.ak:75
#   row 50: bet.ak:125
#   row 51: bet.ak:38-60
#   row 52: bet.ak:55
#   row 53: bet.ak:55
#   row 54: bet.ak:56
#   row 55: bet.ak:58
#   row 56: bet.ak:59
#   row 57: bet.ak:47
#   row 58: bet.ak:51
#   row 59: bet.ak:52
#   row 60: bet.ak:149-151
#   row 61: bet.ak:149-151
#   row 62: bet.ak:149-151
#!/usr/bin/env python3
"""Battery CU-007 bet-aiken (open-world CardaLog artifact, FAITHFUL).

Oracle: pinned original bet.ak @ cbc86fc5. The source validator has a
mint handler (CREATE, :38-61), a spend handler (JOIN :79-119,
ANNOUNCE_WINNER :125-145) and else(_) fail (:149-151). The CardaLog
artifact has one minting clause and one spending clause: every row matches
(orig == art). Every spend row, every non-spending purpose row and the
malformed-input rows keep the source's verdict.

Dual-verdict rows: each row carries the ORIGINAL's verdict (derived
from reading bet.ak, cite per row) and the ARTIFACT's documented
verdict; the harness asserts the artifact behaves as documented at
default and -O1 through the pinned pluc. Contexts follow the ledger
shape: Address, Value (Map of Maps), OutputDatum (NoOutputDatum
Constr 0, OutputDatumHash Constr 1, inline Constr 2) and TxInInfo.
Validity bounds on boundary rows are closed finite bounds so the
vodka valid_before/valid_after verdict is the plain raw comparison
(upper < expiration, lower > expiration; bet.ak:59 and :143).
"""
import os, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-007-cardano-foundation-template-bet-aiken"
TAG = "cu007"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(REPO, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
POL = bytes([5]) * 28          # the bet script hash == its bet-token policy
FAKE = bytes([6]) * 28         # an impostor policy
P1 = bytes([1]) * 28
P2 = bytes([2]) * 28
ORA = bytes([3]) * 28
P4 = bytes([4]) * 28
EXP = 1753939940
TOK = b"lucky_number_slevin"

# ---- ledger shapes --------------------------------------------------
NOTHING = C.Constr(1, ())
def key_addr(k, stake=None):
    return C.Constr(0, (C.Constr(0, (C.b(k),)), NOTHING if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))))
def script_addr(h, stake=None):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), NOTHING if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))))
def value(lov, pol=None, name=TOK, qty=1):
    # Canonical TxOut value encoding: sorted keys, no zero quantities.
    entries = {}
    if lov:
        entries[b""] = [(b"", lov)]
    if pol is not None and qty:
        entries.setdefault(pol, []).append((name, qty))
    return C.Map(tuple(
        (C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in sorted(entries[p]))))
        for p in sorted(entries)))
NO_DATUM = C.Constr(0, ())
def hash_datum(h=b"h" * 32): return C.Constr(1, (C.b(h),))
def inline(d): return C.Constr(2, (d,))
def out(addr, val, datum=NO_DATUM): return C.Constr(0, (addr, val, datum, NOTHING))
def txin(o, idx=0, txid=TXID): return C.Constr(0, (C.tx_out_ref(txid, idx), o))
def bet(p1=P1, p2=b"", ora=ORA, exp=EXP): return C.Constr(0, (C.b(p1), C.b(p2), C.b(ora), C.i(exp)))
def iv(lo, lo_closed, hi, hi_closed):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), lo_closed), C.bound(C.finite(hi), hi_closed)))

JOIN = C.Constr(0, ())
def ANN(w): return C.Constr(1, (C.b(w),))
MINT = C.minting_script_info(POL)
D_OPEN = bet()
D_FULL = bet(p2=P2)
JOIN_RANGE = C.interval_half_open(1753162820, 1753163120)
ANN_RANGE = C.interval_half_open(EXP + 100, EXP + 400)
SPENT = lambda lov=3_000_000, pol=POL, datum=D_OPEN, addr=None: txin(out(script_addr(POL) if addr is None else addr, value(lov, pol), inline(datum)))

def ctx(inputs, outputs, signers, validity, redeemer, datum, purpose=None):
    info = C.tx_info(inputs=list(inputs), outputs=list(outputs), signatories=list(signers), validity=validity, tx_id=bytes([9]) * 32)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)

def join_ctx(new, lov=6_000_000, signers=(P2,), validity=JOIN_RANGE, inputs=None, datum=D_OPEN, redeemer=JOIN, outs=None, out_addr=None, out_datum=None, ds=True):
    o = out(script_addr(POL) if out_addr is None else out_addr, value(lov, POL), inline(new) if out_datum is None else out_datum)
    return ctx([SPENT(datum=datum)] if inputs is None else inputs, [o] if outs is None else outs, signers, validity, redeemer, datum if ds else None)

def ann_ctx(w, outs=None, signers=(ORA,), validity=ANN_RANGE, datum=D_FULL, redeemer=None, inputs=None, ds=True):
    pay = out(key_addr(w), value(6_000_000, POL))
    return ctx([SPENT(6_000_000, datum=datum)] if inputs is None else inputs, [pay] if outs is None else outs, signers, validity, ANN(w) if redeemer is None else redeemer, datum if ds else None)

def mint_ctx(d, signers=(P1,), validity=JOIN_RANGE, outs=None):
    o = out(script_addr(POL), value(3_000_000, POL), inline(d))
    return ctx([], [o] if outs is None else outs, signers, validity, JOIN, None, purpose=MINT)

N_JOIN = bet(p2=P2)
cases = [
    ("join: doubled pot, P2 signs, before expiry", join_ctx(N_JOIN), D_OPEN, JOIN, "accept", "accept"),  # bet.ak:79-118 join_the_bet shape
    ("join: extra change output to P2 key address", join_ctx(N_JOIN, outs=[out(script_addr(POL), value(6_000_000, POL), inline(N_JOIN)), out(key_addr(P2), value(2_000_000))]), D_OPEN, JOIN, "accept", "accept"),  # bet.ak:88-95 only script-address outputs counted
    ("join: signers [P4,P2]", join_ctx(N_JOIN, signers=(P4, P2)), D_OPEN, JOIN, "accept", "accept"),  # bet.ak:108 key_signed list membership
    ("join: closed upper bound EXP-1", join_ctx(N_JOIN, validity=iv(1753162820, True, EXP - 1, True)), D_OPEN, JOIN, "accept", "accept"),  # bet.ak:117 valid_before upper < expiration
    ("join: input value holds a second policy as well", join_ctx(N_JOIN, inputs=[txin(out(script_addr(POL), C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(3_000_000)),))), (C.b(POL), C.Map(((C.b(TOK), C.i(1)),))), (C.b(FAKE), C.Map(((C.b(b"x"), C.i(1)),))))), inline(D_OPEN)))]), D_OPEN, JOIN, "accept", "accept"),  # bet.ak:82-86 policies membership
    ("join: closed upper bound EXP", join_ctx(N_JOIN, validity=iv(1753162820, True, EXP, True)), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:117 valid_before is strict
    ("join: upper bound +inf", join_ctx(N_JOIN, validity=C.interval_closed_from(1753162820)), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:117 infinite upper fails valid_before
    ("join: opponent already present", join_ctx(N_JOIN, datum=D_FULL), D_FULL, JOIN, "reject", "reject"),  # bet.ak:106 current player2 must be empty
    ("join: input value has no bet token", join_ctx(N_JOIN, inputs=[txin(out(script_addr(POL), value(3_000_000), inline(D_OPEN)))]), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:82-86 has_bet_token
    ("join: bet token of a foreign policy", join_ctx(N_JOIN, inputs=[txin(out(script_addr(POL), value(3_000_000, FAKE), inline(D_OPEN)))]), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:82-86 policy must equal the owning script
    ("join: spent address has a stake credential", join_ctx(N_JOIN, inputs=[txin(out(script_addr(POL, stake=P4), value(3_000_000, POL), inline(D_OPEN)))], out_addr=script_addr(POL, stake=P4)), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:82-86 from_script(policy) has no stake part
    ("join: continuing output moves to another stake credential", join_ctx(N_JOIN, out_addr=script_addr(POL, stake=P4)), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:88-95 output address must equal the input address
    ("join: two continuing outputs", join_ctx(N_JOIN, outs=[out(script_addr(POL), value(6_000_000, POL), inline(N_JOIN)), out(script_addr(POL), value(1_000_000, POL), inline(N_JOIN))]), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:94 exactly one continuing output
    ("join: no continuing output", join_ctx(N_JOIN, outs=[out(key_addr(P2), value(6_000_000, POL))]), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:94 exactly one continuing output
    ("join: joiner did not sign", join_ctx(N_JOIN, signers=(P4,)), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:108 key_signed(joining_player)
    ("join: no signers", join_ctx(N_JOIN, signers=()), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:108 key_signed(joining_player)
    ("join: oracle changed in the new datum", join_ctx(bet(p2=P2, ora=P4)), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:109 oracle unchanged
    ("join: player1 changed in the new datum", join_ctx(bet(p1=P4, p2=P2)), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:110 player1 unchanged
    ("join: joiner is player1", join_ctx(bet(p2=P1), signers=(P1,)), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:112 joiner != player1
    ("join: joiner is the oracle", join_ctx(bet(p2=ORA), signers=(ORA,)), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:113 joiner != oracle
    ("join: pot not doubled (5 ADA out)", join_ctx(N_JOIN, lov=5_000_000), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:115 exact double
    ("join: pot more than doubled (7 ADA out)", join_ctx(N_JOIN, lov=7_000_000), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:115 exact double, not >=
    ("join: expiration changed in the new datum", join_ctx(bet(p2=P2, exp=EXP + 10)), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:116 expiration unchanged
    ("join: continuing output has no datum", join_ctx(N_JOIN, out_datum=NO_DATUM), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:101 expect InlineDatum
    ("join: continuing output carries a datum hash", join_ctx(N_JOIN, out_datum=hash_datum()), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:101 expect InlineDatum
    ("join: continuing datum has 3 fields", join_ctx(None, out_datum=inline(C.Constr(0, (C.b(P1), C.b(P2), C.b(ORA))))), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:20-27 expect new_datum: BetDatum (4 fields required)
    ("join: spent datum is an integer", join_ctx(N_JOIN, datum=C.i(7)), C.i(7), JOIN, "reject", "reject"),  # bet.ak:20-27 input_datum: Option<BetDatum> decode
    ("join: spent ref absent from the inputs", join_ctx(N_JOIN, inputs=[txin(out(script_addr(POL), value(3_000_000, POL), inline(D_OPEN)), idx=1)]), D_OPEN, JOIN, "reject", "reject"),  # bet.ak:72 expect Some(spent_input)
    ("announce: oracle pays winner P2, after expiry", ann_ctx(P2), D_FULL, ANN(P2), "accept", "accept"),  # bet.ak:125-143 payout_winner shape
    ("announce: winner P1", ann_ctx(P1), D_FULL, ANN(P1), "accept", "accept"),  # bet.ak:133-134 winner == player1
    ("announce: payout smaller than the pot", ann_ctx(P2, outs=[out(key_addr(P2), value(1_000_000))]), D_FULL, ANN(P2), "accept", "accept"),  # bet.ak:130-143 payout value is unchecked
    ("announce: extra signer besides the oracle", ann_ctx(P2, signers=(P4, ORA)), D_FULL, ANN(P2), "accept", "accept"),  # bet.ak:140 key_signed list membership
    ("announce: lower bound closed at EXP+1", ann_ctx(P2, validity=iv(EXP + 1, True, EXP + 500, True)), D_FULL, ANN(P2), "accept", "accept"),  # bet.ak:143 valid_after lower > expiration
    ("announce: lower bound closed at EXP", ann_ctx(P2, validity=iv(EXP, True, EXP + 500, True)), D_FULL, ANN(P2), "reject", "reject"),  # bet.ak:143 valid_after is strict
    ("announce: lower bound -inf", ann_ctx(P2, validity=C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), True), C.bound(C.finite(EXP + 500), True)))), D_FULL, ANN(P2), "reject", "reject"),  # bet.ak:143 infinite lower fails valid_after
    ("announce: oracle did not sign", ann_ctx(P2, signers=(P2,)), D_FULL, ANN(P2), "reject", "reject"),  # bet.ak:140 key_signed(oracle)
    ("announce: winner is neither player", ann_ctx(P4), D_FULL, ANN(P4), "reject", "reject"),  # bet.ak:133-136 winner is a player
    ("announce: unjoined bet, winner P1", ann_ctx(P1, datum=D_OPEN), D_OPEN, ANN(P1), "reject", "reject"),  # bet.ak:137 player2 != ""
    ("announce: payout carries an inline datum", ann_ctx(P2, outs=[out(key_addr(P2), value(6_000_000, POL), inline(C.i(1)))]), D_FULL, ANN(P2), "reject", "reject"),  # bet.ak:138 payout datum == NoDatum
    ("announce: payout carries a datum hash", ann_ctx(P2, outs=[out(key_addr(P2), value(6_000_000, POL), hash_datum())]), D_FULL, ANN(P2), "reject", "reject"),  # bet.ak:138 payout datum == NoDatum
    ("announce: payout to the wrong key", ann_ctx(P2, outs=[out(key_addr(P1), value(6_000_000, POL))]), D_FULL, ANN(P2), "reject", "reject"),  # bet.ak:139 payout address == winner address
    ("announce: payout address has a stake credential", ann_ctx(P2, outs=[out(key_addr(P2, stake=P4), value(6_000_000, POL))]), D_FULL, ANN(P2), "reject", "reject"),  # bet.ak:139 from_verification_key has no stake part
    ("announce: payout to a script address", ann_ctx(P2, outs=[out(script_addr(P2), value(6_000_000, POL))]), D_FULL, ANN(P2), "reject", "reject"),  # bet.ak:139 payout address == winner key address
    ("announce: payout plus change output", ann_ctx(P2, outs=[out(key_addr(P2), value(5_000_000, POL)), out(key_addr(P1), value(1_000_000))]), D_FULL, ANN(P2), "reject", "reject"),  # bet.ak:130 exactly one output
    ("announce: no outputs", ann_ctx(P2, outs=[]), D_FULL, ANN(P2), "reject", "reject"),  # bet.ak:130-131 exactly one output
    ("announce: datum-less spend", ann_ctx(P2, ds=False), None, ANN(P2), "reject", "reject"),  # bet.ak:126 expect Some(current_datum_data)
    ("announce: spent ref absent from the inputs", ann_ctx(P2, inputs=[txin(out(script_addr(POL), value(6_000_000, POL), inline(D_FULL)), idx=1)]), D_FULL, ANN(P2), "reject", "reject"),  # bet.ak:72 expect Some(spent_input)
    ("redeemer Constr 2 []", join_ctx(N_JOIN, redeemer=C.Constr(2, ())), D_OPEN, C.Constr(2, ()), "reject", "reject"),  # bet.ak:29-32 no such Action constructor
    ("redeemer integer", join_ctx(N_JOIN, redeemer=C.i(0)), D_OPEN, C.i(0), "reject", "reject"),  # bet.ak:75 when redeemer is Action
    ("announce redeemer without the winner field", ann_ctx(P2, redeemer=C.Constr(1, ())), D_FULL, C.Constr(1, ()), "reject", "reject"),  # bet.ak:125 ANNOUNCE_WINNER { winner }
    ("create (mint): valid CREATE", mint_ctx(D_OPEN), None, JOIN, "accept", "accept"),  # bet.ak:38-61 CREATE mint arm accepts
    ("create (mint): extra signer and a change output", mint_ctx(bet(), signers=(P4, P1), outs=[out(script_addr(POL), value(3_000_000, POL), inline(bet())), out(key_addr(P1), value(2_000_000))]), None, JOIN, "accept", "accept"),  # bet.ak:55 key_signed(player1); change output ignored
    ("create (mint): player1 did not sign", mint_ctx(D_OPEN, signers=(P4,)), None, JOIN, "reject", "reject"),  # bet.ak:55 key_signed(player1)
    ("create (mint): opponent already set", mint_ctx(D_FULL), None, JOIN, "reject", "reject"),  # bet.ak:56 player2 == ""
    ("create (mint): oracle == player1", mint_ctx(bet(ora=P1)), None, JOIN, "reject", "reject"),  # bet.ak:58 oracle != player1
    ("create (mint): upper bound after expiry", mint_ctx(D_OPEN, validity=iv(1753162820, True, EXP, True)), None, JOIN, "reject", "reject"),  # bet.ak:59 valid_before(expiration)
    ("create (mint): two script outputs", mint_ctx(D_OPEN, outs=[out(script_addr(POL), value(3_000_000, POL), inline(D_OPEN)), out(script_addr(POL), value(1_000_000, POL), inline(D_OPEN))]), None, JOIN, "reject", "reject"),  # bet.ak:47 exactly one script output
    ("create (mint): script output without inline datum", mint_ctx(D_OPEN, outs=[out(script_addr(POL), value(3_000_000, POL), NO_DATUM)]), None, JOIN, "reject", "reject"),  # bet.ak:51 InlineDatum expected
    ("create (mint): script output datum is not a BetDatum", mint_ctx(D_OPEN, outs=[out(script_addr(POL), value(3_000_000, POL), inline(C.Constr(0, (C.b(P1), C.b(P4), C.b(ORA)))))]), None, JOIN, "reject", "reject"),  # bet.ak:52 strict BetDatum decode
    ("rewarding purpose", ctx([SPENT()], [], [P2], JOIN_RANGE, JOIN, None, purpose=C.rewarding_script_info()), None, JOIN, "reject", "reject"),  # bet.ak:149-151 else(_) fail
    ("certifying purpose", ctx([SPENT()], [], [P2], JOIN_RANGE, JOIN, None, purpose=C.certifying_script_info()), None, JOIN, "reject", "reject"),  # bet.ak:149-151 else(_) fail
    ("proposing purpose", ctx([SPENT()], [], [P2], JOIN_RANGE, JOIN, None, purpose=C.proposing_script_info()), None, JOIN, "reject", "reject"),  # bet.ak:149-151 else(_) fail
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
