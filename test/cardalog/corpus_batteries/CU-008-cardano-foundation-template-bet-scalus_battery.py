# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-008-cardano-foundation-template-bet-scalus):
#   unit: CU-008-cardano-foundation-template-bet-scalus
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : bet/fullstack/scalus/BettingValidator.scala
#   fetched blob sha: e232030ace987bb120fd88348528ecd0044d5f5f (origin: github; bytes fetched at the pinned commit)
#   source sha256: 1f4d9ab4aeea1f81ed396387c3e5d4b33804d01bbe1bfa01df6b5228c50a7322 (== SOURCE.md cardalog pin and fetch manifest row)
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3).
# WIRE SHAPE (verified row-by-row against the fetched original
# BettingValidator.scala; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: BettingValidator.scala:30-36 KIND Config { player1: PubKeyHash, player2: PubKeyHash, oracle: PubKeyHash, expiration: PosixTime } (Constr tag 0 arity 4)
#   redeemer: BettingValidator.scala:40-56 KIND enum Action = Join | AnnounceWinner(winner: PubKeyHash, payoutOutputIdx: BigInt) | Timeout (tags 0/1/2)
# WIRE-DATUM: Constr(tags=0;arity=4)|int|none @ BettingValidator.scala:30-36
# WIRE-REDEEMER: Constr(tags=0;arity=0)|Constr(tags=1;arity=2)|Constr(tags=2;arity=0)|Constr(tags=3;arity=0)|int @ BettingValidator.scala:40-56
#   row 1: BettingValidator.scala:92-158
#   row 2: BettingValidator.scala:123-126
#   row 3: BettingValidator.scala:72
#   row 4: BettingValidator.scala:72
#   row 5: BettingValidator.scala:97-108
#   row 6: BettingValidator.scala:155-158
#   row 7: BettingValidator.scala:127-130
#   row 8: BettingValidator.scala:155-158
#   row 9: BettingValidator.scala:155-158
#   row 10: BettingValidator.scala:109-112
#   row 11: BettingValidator.scala:113-116
#   row 12: BettingValidator.scala:118-121
#   row 13: BettingValidator.scala:123-126
#   row 14: BettingValidator.scala:127-130
#   row 15: BettingValidator.scala:131-134
#   row 16: BettingValidator.scala:135-138
#   row 17: BettingValidator.scala:139-142
#   row 18: BettingValidator.scala:143-146
#   row 19: BettingValidator.scala:147-150
#   row 20: BettingValidator.scala:147-150
#   row 21: BettingValidator.scala:151-154
#   row 22: BettingValidator.scala:100-108
#   row 23: BettingValidator.scala:100-108
#   row 24: BettingValidator.scala:100-104
#   row 25: BettingValidator.scala:100-104
#   row 26: BettingValidator.scala:30-36
#   row 27: BettingValidator.scala:89
#   row 28: BettingValidator.scala:89
#   row 29: BettingValidator.scala:82-89
#   row 30: BettingValidator.scala:88
#   row 31: BettingValidator.scala:78
#   row 32: BettingValidator.scala:160-199
#   row 33: BettingValidator.scala:166
#   row 34: BettingValidator.scala:181-184
#   row 35: BettingValidator.scala:167
#   row 36: BettingValidator.scala:72
#   row 37: BettingValidator.scala:189-192
#   row 38: BettingValidator.scala:189-192
#   row 39: BettingValidator.scala:189-192
#   row 40: BettingValidator.scala:176-179
#   row 41: BettingValidator.scala:166
#   row 42: BettingValidator.scala:162-165
#   row 43: BettingValidator.scala:168-171
#   row 44: BettingValidator.scala:172-175
#   row 45: BettingValidator.scala:176-179
#   row 46: BettingValidator.scala:176-179
#   row 47: BettingValidator.scala:181-184
#   row 48: BettingValidator.scala:185-188
#   row 49: BettingValidator.scala:194-199
#   row 50: BettingValidator.scala:194-199
#   row 51: BettingValidator.scala:194-199
#   row 52: BettingValidator.scala:195
#   row 53: BettingValidator.scala:195
#   row 54: BettingValidator.scala:244-248
#   row 55: BettingValidator.scala:201-231
#   row 56: BettingValidator.scala:232-242
#   row 57: BettingValidator.scala:251-255
#   row 58: BettingValidator.scala:234
#   row 59: BettingValidator.scala:72
#   row 60: BettingValidator.scala:239-242
#   row 61: BettingValidator.scala:203-206
#   row 62: BettingValidator.scala:208-211
#   row 63: BettingValidator.scala:215-218
#   row 64: BettingValidator.scala:220-225
#   row 65: BettingValidator.scala:228-231
#   row 66: BettingValidator.scala:253
#   row 67: BettingValidator.scala:253
#   row 68: BettingValidator.scala:235-238
#   row 69: BettingValidator.scala:239-242
#   row 70: BettingValidator.scala:40-56
#   row 71: BettingValidator.scala:91
#   row 72: BettingValidator.scala:279-304
#   row 73: BettingValidator.scala:272-278
#   row 74: BettingValidator.scala:280
#   row 75: BettingValidator.scala:290-293
#   row 76: BettingValidator.scala:294-297
#   row 77: BettingValidator.scala:298-301
#   row 78: BettingValidator.scala:302-305
#   row 79: BettingValidator.scala:287
#   row 80: BettingValidator.scala:287-289
#   row 81: BettingValidator.scala:287-289
#   row 82: BettingValidator.scala:65
#   row 83: BettingValidator.scala:65
#   row 84: BettingValidator.scala:65
#!/usr/bin/env python3
"""Battery CU-008 bet-scalus (open-world CardaLog artifact, FAITHFUL).

Oracle: pinned original BettingValidator.scala @ cbc86fc5. The source
validator has a spend handler (:71-242: Join, AnnounceWinner, Timeout)
and a mint handler (:261-305). The bet state is read from the SPENT
INPUT's inline datum (:77-89); the ScriptInfo datum parameter is
unused (:72), so datum-less and any-shape ScriptInfo datums keep the
verdict. The handlers the source leaves to the Scalus Validator base
(rewarding, certifying, voting, proposing) are rejected there.

The CardaLog artifact has one minting clause and one spending clause
(BettingValidator.scala:261-305: exactly one token type under the own
policy, burn -1 accepted, mint +1 with a valid initial config): every
row matches (orig == art). Every spend row, the non-spending purpose
rows and the malformed-input rows keep the source's verdict.

Dual-verdict rows: each row carries the ORIGINAL's verdict (derived
from reading BettingValidator.scala, cite per row) and the ARTIFACT's
documented verdict; the harness asserts the artifact behaves as
documented at default and -O1 through the pinned pluc. Boundary rows
use closed finite validity bounds so isEntirelyBefore/isEntirelyAfter
are the plain raw comparisons (:155-158, :189-192, :203-206).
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
UNIT = "CU-008-cardano-foundation-template-bet-scalus"
TAG = "cu008"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(REPO, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
SH = bytes([5]) * 28           # the bet script hash == its bet-token policy
FAKE = bytes([6]) * 28
P1 = bytes([1]) * 28
P2 = bytes([2]) * 28
ORA = bytes([3]) * 28
P4 = bytes([4]) * 28
EXP = 1753939940
TN = b"bet-token-1"
TN2 = b"bet-token-2"

# ---- ledger shapes --------------------------------------------------
NOTHING = C.Constr(1, ())
def stake_of(stake):
    return NOTHING if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
def key_addr(k, stake=None): return C.Constr(0, (C.Constr(0, (C.b(k),)), stake_of(stake)))
def script_addr(h, stake=None): return C.Constr(0, (C.Constr(1, (C.b(h),)), stake_of(stake)))
def value(lov, toks=((SH, TN, 1),)):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lov)),)))]
    for pol in dict.fromkeys(p for p, _, _ in toks):
        pairs.append((C.b(pol), C.Map(tuple((C.b(n), C.i(q)) for p, n, q in toks if p == pol))))
    return C.Map(tuple(pairs))
NO_DATUM = C.Constr(0, ())
def hash_datum(h=b"h" * 32): return C.Constr(1, (C.b(h),))
def inline(d): return C.Constr(2, (d,))
def out(addr, val, datum=NO_DATUM): return C.Constr(0, (addr, val, datum, NOTHING))
def txin(o, idx=0, txid=TXID): return C.Constr(0, (C.tx_out_ref(txid, idx), o))
def cfg(p1=P1, p2=b"", ora=ORA, exp=EXP): return C.Constr(0, (C.b(p1), C.b(p2), C.b(ora), C.i(exp)))
def iv(lo, lo_closed, hi, hi_closed):
    return C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(lo), lo_closed), C.bound(C.finite(hi), hi_closed)))
def mintv(*ents):
    return C.Map(tuple((C.b(p), C.Map(((C.b(n), C.i(q)),))) for p, n, q in ents))

JOIN = C.Constr(0, ())
def ANN(w, idx): return C.Constr(1, (C.b(w), C.i(idx)))
TIMEOUT = C.Constr(2, ())
MINT = C.minting_script_info(SH)
D_OPEN = cfg()
D_FULL = cfg(p2=P2)
EARLY = C.interval_half_open(1753162820, 1753163120)
LATE = C.interval_half_open(EXP + 100, EXP + 400)
def SPENT(lov=4_000_000, datum=D_OPEN, addr=None, val=None, idx=0):
    return txin(out(script_addr(SH) if addr is None else addr, value(lov) if val is None else val, inline(datum)), idx=idx)

def ctx(inputs, outputs, signers, validity, redeemer, datum, mint=None, purpose=None):
    info = C.tx_info(inputs=list(inputs), outputs=list(outputs), signatories=list(signers), validity=validity,
                     mint=mint, tx_id=bytes([9]) * 32)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)

def join_ctx(new, lov=8_000_000, signers=(P2,), validity=EARLY, inputs=None, outs=None, out_addr=None, out_val=None, out_datum=None, redeemer=JOIN, ds=D_OPEN):
    o = out(script_addr(SH) if out_addr is None else out_addr, value(lov) if out_val is None else out_val, inline(new) if out_datum is None else out_datum)
    return ctx([SPENT()] if inputs is None else inputs, [o] if outs is None else outs, signers, validity, redeemer, ds)

BURN = mintv((SH, TN, -1))
def ann_ctx(w=P2, idx=0, outs=None, signers=(ORA,), validity=LATE, mint=BURN, inputs=None, datum=D_FULL, ds=D_FULL, lov=4_000_000):
    pay = out(key_addr(w), value(lov, ()))
    return ctx([SPENT(datum=datum)] if inputs is None else inputs, [pay] if outs is None else outs, signers, validity, ANN(w, idx), ds, mint=mint)

def to_ctx(pot=4_000_000, datum=D_OPEN, outs=None, signers=(P1,), validity=LATE, mint=BURN, inputs=None, ds=None):
    return ctx([SPENT(lov=pot, datum=datum)] if inputs is None else inputs, [] if outs is None else outs, signers, validity, TIMEOUT, datum if ds is None else ds, mint=mint)

def mint_ctx(d, signers=(P1,), validity=EARLY, qty=1, outs=None):
    o = out(script_addr(SH), value(3_000_000), inline(d))
    return ctx([], [o] if outs is None else outs, signers, validity, JOIN, None, mint=mintv((SH, TN, qty)), purpose=MINT)

N_JOIN = cfg(p2=P2)
cases = [
    ("join: doubled pot, token kept, P2 signs, before expiry", join_ctx(N_JOIN), D_OPEN, JOIN, "accept", "accept"),  # BettingValidator.scala:92-158 Join
    ("join: spent address has a stake credential, output keeps it", join_ctx(N_JOIN, inputs=[SPENT(addr=script_addr(SH, stake=P4))], out_addr=script_addr(SH, stake=P4)), D_OPEN, JOIN, "accept", "accept"),  # BettingValidator.scala:123-126 full address equality
    ("join: datum-less spend (ScriptInfo datum unused)", join_ctx(N_JOIN, ds=None), None, JOIN, "accept", "accept"),  # BettingValidator.scala:72 datum parameter unused
    ("join: ScriptInfo datum is an integer", join_ctx(N_JOIN, ds=C.i(7)), C.i(7), JOIN, "accept", "accept"),  # BettingValidator.scala:72 datum parameter unused
    ("join: extra change output elsewhere", join_ctx(N_JOIN, outs=[out(script_addr(SH), value(8_000_000), inline(N_JOIN)), out(key_addr(P2), value(2_000_000, ()))]), D_OPEN, JOIN, "accept", "accept"),  # BettingValidator.scala:97-108 only own script outputs count
    ("join: closed upper bound EXP-1", join_ctx(N_JOIN, validity=iv(1753162820, True, EXP - 1, True)), D_OPEN, JOIN, "accept", "accept"),  # BettingValidator.scala:155-158 isEntirelyBefore
    ("join: signers [P4,P2]", join_ctx(N_JOIN, signers=(P4, P2)), D_OPEN, JOIN, "accept", "accept"),  # BettingValidator.scala:127-130 isSignedBy list membership
    ("join: closed upper bound EXP", join_ctx(N_JOIN, validity=iv(1753162820, True, EXP, True)), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:155-158 isEntirelyBefore is strict
    ("join: upper bound +inf", join_ctx(N_JOIN, validity=C.interval_closed_from(1753162820)), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:155-158 infinite upper
    ("join: opponent already present", join_ctx(N_JOIN, inputs=[SPENT(datum=D_FULL)]), D_FULL, JOIN, "reject", "reject"),  # BettingValidator.scala:109-112 player2 must be empty
    ("join: spent value has no bet token", join_ctx(N_JOIN, inputs=[SPENT(val=value(4_000_000, ()))]), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:113-116 input holds the bet token
    ("join: continuing output lost the bet token", join_ctx(N_JOIN, out_val=value(8_000_000, ())), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:118-121 output holds the bet token
    ("join: continuing output moved to another stake credential", join_ctx(N_JOIN, out_addr=script_addr(SH, stake=P4)), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:123-126 full address equality
    ("join: joiner did not sign", join_ctx(N_JOIN, signers=(P4,)), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:127-130 isSignedBy(joiningPlayer)
    ("join: oracle changed in the new config", join_ctx(cfg(p2=P2, ora=P4)), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:131-134 oracle unchanged
    ("join: player1 changed in the new config", join_ctx(cfg(p1=P4, p2=P2)), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:135-138 player1 unchanged
    ("join: joiner is player1", join_ctx(cfg(p2=P1), signers=(P1,)), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:139-142 joiner != player1
    ("join: joiner is the oracle", join_ctx(cfg(p2=ORA), signers=(ORA,)), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:143-146 joiner != oracle
    ("join: pot not doubled (7 ADA out)", join_ctx(N_JOIN, lov=7_000_000), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:147-150 exact double
    ("join: pot more than doubled (9 ADA out)", join_ctx(N_JOIN, lov=9_000_000), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:147-150 exact double
    ("join: expiration changed in the new config", join_ctx(cfg(p2=P2, exp=EXP + 10)), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:151-154 expiration unchanged
    ("join: no continuing script output", join_ctx(N_JOIN, outs=[out(key_addr(P2), value(8_000_000))]), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:100-108 single continuing output
    ("join: two continuing script outputs", join_ctx(N_JOIN, outs=[out(script_addr(SH), value(8_000_000), inline(N_JOIN)), out(script_addr(SH), value(1_000_000), inline(N_JOIN))]), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:100-108 single continuing output
    ("join: continuing output has no datum", join_ctx(N_JOIN, out_datum=NO_DATUM), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:100-104 OutputDatum(newDatum)
    ("join: continuing output carries a datum hash", join_ctx(N_JOIN, out_datum=hash_datum()), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:100-104 OutputDatum(newDatum)
    ("join: continuing config has 3 fields", join_ctx(None, out_datum=inline(C.Constr(0, (C.b(P1), C.b(P2), C.b(ORA))))), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:30-36 newDatum.to[Config]
    ("join: spent output has no inline datum", join_ctx(N_JOIN, inputs=[txin(out(script_addr(SH), value(4_000_000), NO_DATUM))]), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:89 Initial bet datum must be inline
    ("join: spent output carries a datum hash", join_ctx(N_JOIN, inputs=[txin(out(script_addr(SH), value(4_000_000), hash_datum()))]), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:89 Initial bet datum must be inline
    ("join: spent output at a key address", join_ctx(N_JOIN, inputs=[txin(out(key_addr(P4), value(4_000_000), inline(D_OPEN)))]), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:82-89 script credential required
    ("join: spent inline datum has 3 fields", join_ctx(N_JOIN, inputs=[SPENT(datum=C.Constr(0, (C.b(P1), C.b(b""), C.b(ORA))))]), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:88 currentDatum.to[Config]
    ("join: spent ref absent from the inputs", join_ctx(N_JOIN, inputs=[SPENT(idx=1)]), D_OPEN, JOIN, "reject", "reject"),  # BettingValidator.scala:78 findOwnInputOrFail
    ("announce: winner P2, payout at output 0, token burned", ann_ctx(), D_FULL, ANN(P2, 0), "accept", "accept"),  # BettingValidator.scala:160-199 AnnounceWinner
    ("announce: winner P1, payout at output 1", ann_ctx(w=P1, idx=1, outs=[out(key_addr(P4), value(1_000_000, ())), out(key_addr(P1), value(4_000_000, ()))]), D_FULL, ANN(P1, 1), "accept", "accept"),  # BettingValidator.scala:166 outputs.at(payoutOutputIdx)
    ("announce: payout above the pot", ann_ctx(lov=9_000_000), D_FULL, ANN(P2, 0), "accept", "accept"),  # BettingValidator.scala:181-184 payout >= bet amount
    ("announce: payout output carries an inline datum", ann_ctx(outs=[out(key_addr(P2), value(4_000_000, ()), inline(C.i(1)))]), D_FULL, ANN(P2, 0), "accept", "accept"),  # BettingValidator.scala:167 payout datum is not inspected
    ("announce: datum-less spend (ScriptInfo datum unused)", ann_ctx(ds=None), None, ANN(P2, 0), "accept", "accept"),  # BettingValidator.scala:72 datum parameter unused
    ("announce: lower bound closed at EXP+1", ann_ctx(validity=iv(EXP + 1, True, EXP + 500, True)), D_FULL, ANN(P2, 0), "accept", "accept"),  # BettingValidator.scala:189-192 isEntirelyAfter
    ("announce: lower bound closed at EXP", ann_ctx(validity=iv(EXP, True, EXP + 500, True)), D_FULL, ANN(P2, 0), "reject", "reject"),  # BettingValidator.scala:189-192 isEntirelyAfter is strict
    ("announce: lower bound -inf", ann_ctx(validity=C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), True), C.bound(C.finite(EXP + 500), True)))), D_FULL, ANN(P2, 0), "reject", "reject"),  # BettingValidator.scala:189-192 infinite lower
    ("announce: index points at another output", ann_ctx(idx=1, outs=[out(key_addr(P2), value(4_000_000, ())), out(key_addr(P4), value(4_000_000, ()))]), D_FULL, ANN(P2, 1), "reject", "reject"),  # BettingValidator.scala:176-179 payout goes to the winner
    ("announce: index out of range", ann_ctx(idx=5), D_FULL, ANN(P2, 5), "reject", "reject"),  # BettingValidator.scala:166 outputs.at fails
    ("announce: negative index", ann_ctx(idx=-1), D_FULL, ANN(P2, -1), "reject", "reject"),  # BettingValidator.scala:162-165 index must be non-negative
    ("announce: winner is neither player", ann_ctx(w=P4), D_FULL, ANN(P4, 0), "reject", "reject"),  # BettingValidator.scala:168-171 winner is a player
    ("announce: unjoined bet, winner P1", ann_ctx(w=P1, datum=D_OPEN, ds=D_OPEN), D_OPEN, ANN(P1, 0), "reject", "reject"),  # BettingValidator.scala:172-175 player2 is set
    ("announce: payout address has a stake credential", ann_ctx(outs=[out(key_addr(P2, stake=P4), value(4_000_000, ()))]), D_FULL, ANN(P2, 0), "reject", "reject"),  # BettingValidator.scala:176-179 Address.fromPubKeyHash has no stake
    ("announce: payout to a script address", ann_ctx(outs=[out(script_addr(P2), value(4_000_000, ()))]), D_FULL, ANN(P2, 0), "reject", "reject"),  # BettingValidator.scala:176-179 payout to the winner key
    ("announce: payout below the pot", ann_ctx(lov=3_000_000), D_FULL, ANN(P2, 0), "reject", "reject"),  # BettingValidator.scala:181-184 payout >= bet amount
    ("announce: oracle did not sign", ann_ctx(signers=(P2,)), D_FULL, ANN(P2, 0), "reject", "reject"),  # BettingValidator.scala:185-188 isSignedBy(oracle)
    ("announce: bet token not burned (empty mint)", ann_ctx(mint=C.empty_map()), D_FULL, ANN(P2, 0), "reject", "reject"),  # BettingValidator.scala:194-199 quantity == -1
    ("announce: bet token minted +1", ann_ctx(mint=mintv((SH, TN, 1))), D_FULL, ANN(P2, 0), "reject", "reject"),  # BettingValidator.scala:194-199 quantity == -1
    ("announce: bet token burned -2", ann_ctx(mint=mintv((SH, TN, -2))), D_FULL, ANN(P2, 0), "reject", "reject"),  # BettingValidator.scala:194-199 quantity == -1
    ("announce: another token name burned", ann_ctx(mint=mintv((SH, TN2, -1))), D_FULL, ANN(P2, 0), "reject", "reject"),  # BettingValidator.scala:195 quantityOf(scriptHash, betTokenName)
    ("announce: foreign policy burned", ann_ctx(mint=mintv((FAKE, TN, -1))), D_FULL, ANN(P2, 0), "reject", "reject"),  # BettingValidator.scala:195 quantityOf(scriptHash, ...)
    ("announce: spent value holds two bet tokens", ann_ctx(inputs=[SPENT(datum=D_FULL, val=value(4_000_000, ((SH, TN, 1), (SH, TN2, 1))))]), D_FULL, ANN(P2, 0), "reject", "reject"),  # BettingValidator.scala:244-248 exactly one bet token
    ("timeout: no opponent, P1 reclaims the pot and burns", to_ctx(outs=[out(key_addr(P1), value(4_000_000, ()))]), D_OPEN, TIMEOUT, "accept", "accept"),  # BettingValidator.scala:201-231 Timeout without opponent
    ("timeout: both joined, each refunded half, P2 signs", to_ctx(pot=8_000_000, datum=D_FULL, signers=(P2,), outs=[out(key_addr(P1), value(4_000_000, ())), out(key_addr(P2), value(4_000_000, ()))]), D_FULL, TIMEOUT, "accept", "accept"),  # BettingValidator.scala:232-242 half each
    ("timeout: refund to P1 split over two outputs", to_ctx(outs=[out(key_addr(P1), value(1_000_000, ())), out(key_addr(P1), value(3_500_000, ()))]), D_OPEN, TIMEOUT, "accept", "accept"),  # BettingValidator.scala:251-255 totalPaidTo sums outputs
    ("timeout: odd pot, refunds exactly floor(pot/2)", to_ctx(pot=7_000_001, datum=D_FULL, outs=[out(key_addr(P1), value(3_500_000, ())), out(key_addr(P2), value(3_500_000, ()))]), D_FULL, TIMEOUT, "accept", "accept"),  # BettingValidator.scala:234 stake = lovelace / 2
    ("timeout: datum-less spend (ScriptInfo datum unused)", ctx([SPENT()], [out(key_addr(P1), value(4_000_000, ()))], (P1,), LATE, TIMEOUT, None, mint=BURN), None, TIMEOUT, "accept", "accept"),  # BettingValidator.scala:72 datum parameter unused
    ("timeout: odd pot, P2 refund one lovelace short", to_ctx(pot=7_000_001, datum=D_FULL, outs=[out(key_addr(P1), value(3_500_000, ())), out(key_addr(P2), value(3_499_999, ()))]), D_FULL, TIMEOUT, "reject", "reject"),  # BettingValidator.scala:239-242 player2 refund >= stake
    ("timeout: lower bound closed at EXP", to_ctx(validity=iv(EXP, True, EXP + 500, True), outs=[out(key_addr(P1), value(4_000_000, ()))]), D_OPEN, TIMEOUT, "reject", "reject"),  # BettingValidator.scala:203-206 isEntirelyAfter is strict
    ("timeout: signed by the oracle only", to_ctx(signers=(ORA,), outs=[out(key_addr(P1), value(4_000_000, ()))]), D_OPEN, TIMEOUT, "reject", "reject"),  # BettingValidator.scala:208-211 a player must sign
    ("timeout: second bet input at the same credential", to_ctx(inputs=[SPENT(), txin(out(script_addr(SH, stake=P4), value(4_000_000), inline(D_OPEN)), idx=1)], outs=[out(key_addr(P1), value(4_000_000, ()))]), D_OPEN, TIMEOUT, "reject", "reject"),  # BettingValidator.scala:215-218 exactly one bet input
    ("timeout: bet token not burned", to_ctx(mint=C.empty_map(), outs=[out(key_addr(P1), value(4_000_000, ()))]), D_OPEN, TIMEOUT, "reject", "reject"),  # BettingValidator.scala:220-225 burn on timeout
    ("timeout: no opponent, refund below the pot", to_ctx(outs=[out(key_addr(P1), value(3_000_000, ()))]), D_OPEN, TIMEOUT, "reject", "reject"),  # BettingValidator.scala:228-231 player1 refunded the full bet
    ("timeout: no opponent, refund to the wrong key", to_ctx(outs=[out(key_addr(P4), value(4_000_000, ()))]), D_OPEN, TIMEOUT, "reject", "reject"),  # BettingValidator.scala:253 payment by key address
    ("timeout: refund address has a stake credential", to_ctx(outs=[out(key_addr(P1, stake=P4), value(4_000_000, ()))]), D_OPEN, TIMEOUT, "reject", "reject"),  # BettingValidator.scala:253 exact address
    ("timeout: both joined, P1 refund missing", to_ctx(pot=8_000_000, datum=D_FULL, outs=[out(key_addr(P2), value(4_000_000, ()))]), D_FULL, TIMEOUT, "reject", "reject"),  # BettingValidator.scala:235-238 player1 refunded half
    ("timeout: both joined, P2 refund missing", to_ctx(pot=8_000_000, datum=D_FULL, outs=[out(key_addr(P1), value(4_000_000, ()))]), D_FULL, TIMEOUT, "reject", "reject"),  # BettingValidator.scala:239-242 player2 refunded half
    ("redeemer Constr 3 []", join_ctx(N_JOIN, redeemer=C.Constr(3, ())), D_OPEN, C.Constr(3, ()), "reject", "reject"),  # BettingValidator.scala:40-56 no such Action constructor
    ("redeemer integer", join_ctx(N_JOIN, redeemer=C.i(0)), D_OPEN, C.i(0), "reject", "reject"),  # BettingValidator.scala:91 redeemer.to[Action]
    ("create (mint): +1 token, valid config", mint_ctx(D_OPEN), None, JOIN, "accept", "accept"),  # BettingValidator.scala:279-304 CREATE mint arm accepts
    ("create (mint): burn of the bet token", mint_ctx(D_OPEN, qty=-1), None, JOIN, "accept", "accept"),  # BettingValidator.scala:272-278 a burn is allowed
    ("create (mint): quantity 2", mint_ctx(D_OPEN, qty=2), None, JOIN, "reject", "reject"),  # BettingValidator.scala:280 exactly one token
    ("create (mint): player1 did not sign", mint_ctx(D_OPEN, signers=(P4,)), None, JOIN, "reject", "reject"),  # BettingValidator.scala:290-293 player1 signs
    ("create (mint): opponent already set", mint_ctx(D_FULL), None, JOIN, "reject", "reject"),  # BettingValidator.scala:294-297 player2 empty
    ("create (mint): oracle == player1", mint_ctx(cfg(ora=P1)), None, JOIN, "reject", "reject"),  # BettingValidator.scala:298-301 oracle != player1
    ("create (mint): upper bound after expiry", mint_ctx(D_OPEN, validity=iv(1753162820, True, EXP, True)), None, JOIN, "reject", "reject"),  # BettingValidator.scala:302-305 isEntirelyBefore(expiration)
    ("create (mint): two script outputs", mint_ctx(D_OPEN, outs=[out(script_addr(SH), value(3_000_000), inline(D_OPEN)), out(script_addr(SH), value(1_000_000), inline(D_OPEN))]), None, JOIN, "reject", "reject"),  # BettingValidator.scala:287 exactly one script output
    ("create (mint): script output without inline datum", mint_ctx(D_OPEN, outs=[out(script_addr(SH), value(3_000_000), NO_DATUM)]), None, JOIN, "reject", "reject"),  # BettingValidator.scala:287-289 InlineDatum expected
    ("create (mint): script output datum is not a Config", mint_ctx(D_OPEN, outs=[out(script_addr(SH), value(3_000_000), inline(C.Constr(0, (C.b(P1), C.b(P4), C.b(ORA)))))]), None, JOIN, "reject", "reject"),  # BettingValidator.scala:287-289 strict Config decode
    ("rewarding purpose", ctx([SPENT()], [], [P2], EARLY, JOIN, None, purpose=C.rewarding_script_info()), None, JOIN, "reject", "reject"),  # BettingValidator.scala:65 only spend and mint are overridden
    ("certifying purpose", ctx([SPENT()], [], [P2], EARLY, JOIN, None, purpose=C.certifying_script_info()), None, JOIN, "reject", "reject"),  # BettingValidator.scala:65 only spend and mint are overridden
    ("proposing purpose", ctx([SPENT()], [], [P2], EARLY, JOIN, None, purpose=C.proposing_script_info()), None, JOIN, "reject", "reject"),  # BettingValidator.scala:65 only spend and mint are overridden
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
