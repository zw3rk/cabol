# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-023-cardano-foundation-template-lottery-aike):
#   unit: CU-023-cardano-foundation-template-lottery-aike
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : lottery/onchain/aiken/validators/lottery.ak
#   fetched blob sha: 4d5e08f480d8a2e3da86a3766db4b368578aed45 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 06d9d366c89441dde18dd5e5773b904853b7d339bb3b25d1a9dbb62b8454720a (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: the source validator is parameterised over policy_id and _game_index (lottery.ak:42).
# `:- param(policy_id, policy_id)` and `:- param(game_index, integer)` are bound from the sidecar
# (CU-023-cardano-foundation-template-lottery-aike.params.json, sha256 bound by the checker):
# POL and game index 7 (SUB-PARAM-1; deployment configuration, never source literals).
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: own-input datum via own_out_ref/3,
# whole-address continuation count, tx_mint burn census, constant-step int.from_utf8).
# WIRE SHAPE (verified row-by-row against the fetched original
# lottery.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: lottery.ak:18-32 KIND LotteryDatum { player1, player2, commit1, commit2, n1, n2: ByteArray, end_reveal, delta: Int } (Constr 0 arity 8)
#   redeemer: lottery.ak:34-40 KIND data LotteryRedeemer = Reveal1 { n1: ByteArray } | Reveal2 { n2: ByteArray } | Timeout1 | Timeout2 | Settle (tags 0..4)
# WIRE-DATUM: Constr(tags=0;arity=8)|Constr(tags=0;arity=7)|int|none @ lottery.ak:18-32
# WIRE-REDEEMER: Constr(tags=0;arity=1)|Constr(tags=1;arity=1)|Constr(tags=2;arity=0)|Constr(tags=3;arity=0)|Constr(tags=4;arity=0) @ lottery.ak:34-40 | Constr:0:2 (reveal1 extra field) @ lottery.ak:35 | Constr:2:1 (timeout1 payload field) @ lottery.ak:37 | Constr:5:0 (no such arm) @ lottery.ak:34-40
#   row 1: lottery.ak:81-84
#   row 2: lottery.ak:52-53
#   row 3: lottery.ak:44
#   row 4: lottery.ak:44
#   row 5: lottery.ak:82
#   row 6: lottery.ak:82
#   row 7: lottery.ak:82
#   row 8: lottery.ak:82-83
#   row 9: lottery.ak:82
#   row 10: lottery.ak:82
#   row 11: lottery.ak:84
#   row 12: lottery.ak:71-76
#   row 13: lottery.ak:74
#   row 14: lottery.ak:74
#   row 15: lottery.ak:52-53
#   row 16: lottery.ak:52-53
#   row 17: lottery.ak:54
#   row 18: lottery.ak:54
#   row 19: lottery.ak:18-32
#   row 20: lottery.ak:18-32
#   row 21: lottery.ak:35
#   row 22: lottery.ak:35
#   row 23: lottery.ak:89-92
#   row 24: lottery.ak:90
#   row 25: lottery.ak:90
#   row 26: lottery.ak:90
#   row 27: lottery.ak:90-91
#   row 28: lottery.ak:90
#   row 29: lottery.ak:92
#   row 30: lottery.ak:96-105
#   row 31: lottery.ak:97
#   row 32: lottery.ak:97
#   row 33: lottery.ak:97
#   row 34: lottery.ak:97
#   row 35: lottery.ak:98-99
#   row 36: lottery.ak:97
#   row 37: lottery.ak:100
#   row 38: lottery.ak:100-105
#   row 39: lottery.ak:100-105
#   row 40: lottery.ak:100-105
#   row 41: lottery.ak:103
#   row 42: lottery.ak:101
#   row 43: lottery.ak:37
#   row 44: lottery.ak:110-119
#   row 45: lottery.ak:111
#   row 46: lottery.ak:111
#   row 47: lottery.ak:112-113
#   row 48: lottery.ak:111
#   row 49: lottery.ak:111
#   row 50: lottery.ak:113
#   row 51: lottery.ak:114-119
#   row 52: lottery.ak:130-142
#   row 53: lottery.ak:137
#   row 54: lottery.ak:137
#   row 55: lottery.ak:130-135
#   row 56: lottery.ak:137
#   row 57: lottery.ak:127-135
#   row 58: lottery.ak:127
#   row 59: lottery.ak:127
#   row 60: lottery.ak:125-128
#   row 61: lottery.ak:125-128
#   row 62: lottery.ak:137
#   row 63: lottery.ak:137-142
#   row 64: lottery.ak:127-135
#   row 65: lottery.ak:127-135
#   row 66: lottery.ak:127
#   row 67: lottery.ak:34-40
#   row 68: lottery.ak:147-149
#   row 69: lottery.ak:147-149
#   row 70: lottery.ak:147-149
#!/usr/bin/env python3
"""Battery CU-023 lottery-aiken (FAITHFUL: reveal, timeout and settle legs exact).

Oracle: pinned original lottery.ak @ cbc86fc5: validator
lottery(policy_id, _game_index) (:42) applied per instance; the spend
handler ignores its script-info datum (:44 _datum_opt) and reads the
state from its OWN INPUT: inputs_with_policy(inputs, policy_id) |>
find_input(oref) must find it, its datum must be InlineDatum and decode
as LotteryDatum (:52-65). script_utxo_consumed = no output at the own
input's full address (:71-76). Redeemer arms :81-143; no other handler
(else(_) fail, :147-149), so non-spending purposes fail.

Helper semantics pinned (vodka 0.1.23, sources not vendored in the
corpus): valid_after is the strict lower-bound fence used by the CU-021
oracle rows (an inclusive lower bound must exceed the deadline, an
exclusive lower bound may equal it); only_minted_token(mint, policy,
name, q) is read as "the whole mint is that single entry". No row
probes extra mint entries or other-token policy presence.

Instance: policy_id = POL, game_index = 7 (the --params sidecar).
Dual-verdict rows carry the ORIGINAL's verdict and the artifact's
documented verdict; int.from_utf8 is spelled in constant builtin steps
over the whole byte string, so numerals of any length agree.
"""
import hashlib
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
UNIT = "CU-023-cardano-foundation-template-lottery-aike"
TAG = "cu023"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(REPO, "_build", "cardalog-corpus", UNIT)

POL = bytes([0x70]) * 28
OTHER_POL = bytes([0x71]) * 28
TOK = b"LOTTERY_TOKEN"
OTHER_TOK = b"OTHER_TOKEN"
P1 = bytes([0x11]) * 28
P2 = bytes([0x22]) * 28
P3 = bytes([0x33]) * 28
SH = bytes([0x55]) * 28
OTHER_SH = bytes([0x56]) * 28
E = 1700000000000
DELTA = 600000
TXID = bytes.fromhex("aa" * 32)
TXID2 = bytes.fromhex("bb" * 32)

SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", "CU-023-cardano-foundation-template-lottery-aike.params.json")


def h(x):
    return hashlib.blake2b(x, digest_size=32).digest()


def addr(sh=SH, stake=None):
    st = C.nothing() if stake is None else C.just(stake)
    return C.Constr(0, (C.Constr(1, (C.b(sh),)), st))


STAKE = C.Constr(0, (C.Constr(0, (C.b(bytes([0x77]) * 28),)),))


def value(lovelace=2_000_000, pol=POL, tok=TOK, qty=1):
    m = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    if pol is not None:
        m.append((C.b(pol), C.Map(((C.b(tok), C.i(qty)),))))
    return C.Map(tuple(m))


def txout(a, v, datum):
    return C.Constr(0, (a, v, datum, C.nothing()))


NODATUM = C.Constr(0, ())
def inline(d):
    return C.Constr(2, (d,))
def hashed(d):
    return C.Constr(1, (C.b(h(b"datum")),))


def lotto(p1=P1, p2=P2, r1=b"7", r2=b"4", n1=b"", n2=b"", end=E, delta=DELTA):
    return C.Constr(0, (C.b(p1), C.b(p2), C.b(h(r1)), C.b(h(r2)),
                        C.b(n1), C.b(n2), C.i(end), C.i(delta)))


ST0 = lotto()                       # nothing revealed
ST1 = lotto(n1=b"7")                # P1 revealed
ST2 = lotto(n1=b"7", n2=b"4")       # sum 11, P1 wins
ST2B = lotto(n1=b"7", n2=b"5")      # sum 12, P2 wins
STNEG = lotto(n1=b"-3", n2=b"4")    # sum 1, P1 wins
STX = lotto(n1=b"x", n2=b"4")
STDOT = lotto(n1=b"1.0", n2=b"4")
STLONG = lotto(n1=b"9" * 39 + b"3", n2=b"4")   # 40-digit numeral, sum odd
STHUGE = lotto(n1=b"9" * 2999 + b"3", n2=b"4")   # 3000-digit numeral, sum odd
STBAD = lotto(n1=b"9" * 20 + b":" + b"9" * 20 + b"3", n2=b"4")   # one byte just above 0x39
ST0E = lotto(r1=b"")                # commit1 = blake2b_256("")
ST1E = lotto(n1=b"7", r2=b"")      # commit2 = blake2b_256("")
M7 = C.Constr(0, tuple(ST0.fields[:7]))
MINT_D = C.i(5)

CONT = txout(addr(), value(), inline(ST1))
CONT_OTHER_SH = txout(addr(OTHER_SH), value(), inline(ST1))
CONT_STAKED = txout(addr(SH, STAKE), value(), inline(ST1))
PAY = lambda k: txout(addr_pkh(k), C.ada_value(2_000_000), NODATUM)


def addr_pkh(k):
    return C.ledger_address(k)


BURN = C.mint_value(POL, TOK, -1)
IV = lambda lo: C.interval_half_open(lo, lo + 1_000_000)
OPEN_LO = lambda t: C.Constr(C.INTERVAL_TAG, (C.bound(C.finite(t), False), C.bound(C.finite(t + 1000000), False)))
NEGINF = C.Constr(C.INTERVAL_TAG, (C.bound(C.Constr(C.NEG_INF_TAG, ()), True), C.bound(C.finite(E + 1000000), False)))

REV1 = C.Constr(0, (C.b(b"7"),))
REV1_8 = C.Constr(0, (C.b(b"8"),))
REV1_E = C.Constr(0, (C.b(b""),))
REV1_I = C.Constr(0, (C.i(7),))
REV1_X = C.Constr(0, (C.b(b"7"), C.i(0)))
REV2 = C.Constr(1, (C.b(b"4"),))
REV2_9 = C.Constr(1, (C.b(b"9"),))
REV2_E = C.Constr(1, (C.b(b""),))
T1 = C.Constr(2, ())
T1_F = C.Constr(2, (C.i(0),))
T2 = C.Constr(3, ())
SETTLE = C.Constr(4, ())
R5 = C.Constr(5, ())
MINT_PURPOSE = C.minting_script_info(bytes([5]) * 28)


def own_in(d, v=None, dat="inline"):
    v = value() if v is None else v
    dd = inline(d) if dat == "inline" else (hashed(d) if dat == "hash" else NODATUM)
    return C.Constr(0, (C.tx_out_ref(TXID, 0), txout(addr(), v, dd)))


WALLET_IN = C.tx_in(TXID2, 1, P3, 5_000_000)


def ctx(red, signers, d, outs=(), mint=None, lo=5, validity=None, purpose=None,
        v=None, dat="inline", si=0, pre=()):
    """Spend of the own lottery UTxO (TXID#0) carrying datum `d`.

    `si` is the script-info datum fed: 0 = same as the input datum, None
    = datum-less spend, or an explicit Data value."""
    info = C.tx_info(inputs=list(pre) + [own_in(d, v, dat)],
                     outputs=list(outs), mint=mint, signatories=list(signers),
                     validity=validity if validity is not None else IV(lo))
    sd = d if si == 0 else si
    sp = purpose if purpose is not None else C.spending_script_info(TXID, 0, sd)
    return C.script_context(info, red, sp)


cases = [
    # --- Reveal1 (lottery.ak:81-84) -----------------------------------
    ("reveal1 P1 signs preimage ok continues", ctx(REV1, [P1], ST0, [CONT]), ST0, REV1, "accept", "accept"),  # lottery.ak:81-84 Reveal1 happy path
    ("reveal1 with other wallet input first", ctx(REV1, [P1], ST0, [CONT], pre=[WALLET_IN]), ST0, REV1, "accept", "accept"),  # lottery.ak:52-53 find_input among several inputs
    ("reveal1 script-info datum none (input inline)", ctx(REV1, [P1], ST0, [CONT], si=None), None, REV1, "accept", "accept"),  # lottery.ak:44 script-info datum ignored
    ("reveal1 script-info datum int (input inline)", ctx(REV1, [P1], ST0, [CONT], si=C.i(3)), C.i(3), REV1, "accept", "accept"),  # lottery.ak:44 script-info datum ignored
    ("reveal1 signers [P3,P1]", ctx(REV1, [P3, P1], ST0, [CONT]), ST0, REV1, "accept", "accept"),  # lottery.ak:82 key_signed membership
    ("reveal1 P2 signs", ctx(REV1, [P2], ST0, [CONT]), ST0, REV1, "reject", "reject"),  # lottery.ak:82 key_signed(player1) fails
    ("reveal1 unsigned", ctx(REV1, [], ST0, [CONT]), ST0, REV1, "reject", "reject"),  # lottery.ak:82 key_signed(player1) fails
    ("reveal1 wrong preimage", ctx(REV1_8, [P1], ST0, [CONT]), ST0, REV1_8, "reject", "reject"),  # lottery.ak:82-83 blake2b_256(r1) != commit1
    ("reveal1 already revealed n1", ctx(REV1, [P1], ST1, [CONT]), ST1, REV1, "reject", "reject"),  # lottery.ak:82 n1 == "" fails
    ("reveal1 empty reveal with matching empty commit", ctx(REV1_E, [P1], ST0E, [CONT]), ST0E, REV1_E, "reject", "reject"),  # lottery.ak:82 r1 != "" fails
    ("reveal1 no continuing output", ctx(REV1, [P1], ST0, []), ST0, REV1, "reject", "reject"),  # lottery.ak:84 !script_utxo_consumed fails
    ("reveal1 output only to a wallet", ctx(REV1, [P1], ST0, [PAY(P1)]), ST0, REV1, "reject", "reject"),  # lottery.ak:71-76 no output at own address
    ("reveal1 output at another script", ctx(REV1, [P1], ST0, [CONT_OTHER_SH]), ST0, REV1, "reject", "reject"),  # lottery.ak:74 address equality
    ("reveal1 output at own script with a stake part", ctx(REV1, [P1], ST0, [CONT_STAKED]), ST0, REV1, "reject", "reject"),  # lottery.ak:74 full address equality
    ("reveal1 own input lacks the policy token", ctx(REV1, [P1], ST0, [CONT], v=value(pol=None)), ST0, REV1, "reject", "reject"),  # lottery.ak:52-53 inputs_with_policy
    ("reveal1 own input holds another policy only", ctx(REV1, [P1], ST0, [CONT], v=value(pol=OTHER_POL)), ST0, REV1, "reject", "reject"),  # lottery.ak:52-53 inputs_with_policy
    ("reveal1 own input has a datum hash", ctx(REV1, [P1], ST0, [CONT], dat="hash"), ST0, REV1, "reject", "reject"),  # lottery.ak:54 expect InlineDatum
    ("reveal1 own input has no datum", ctx(REV1, [P1], ST0, [CONT], dat="none", si=None), None, REV1, "reject", "reject"),  # lottery.ak:54 expect InlineDatum
    ("reveal1 input datum 7 fields", ctx(REV1, [P1], M7, [CONT]), M7, REV1, "reject", "reject"),  # lottery.ak:18-32 LotteryDatum arity 8, expect at :56-65
    ("reveal1 input datum integer", ctx(REV1, [P1], MINT_D, [CONT]), MINT_D, REV1, "reject", "reject"),  # lottery.ak:18-32 LotteryDatum arity 8, expect at :56-65
    ("reveal1 payload integer", ctx(REV1_I, [P1], ST0, [CONT]), ST0, REV1_I, "reject", "reject"),  # lottery.ak:35 Reveal1 { n1: ByteArray }
    ("reveal1 payload with extra field", ctx(REV1_X, [P1], ST0, [CONT]), ST0, REV1_X, "reject", "reject"),  # lottery.ak:35 strict arity decode
    # --- Reveal2 (lottery.ak:89-92) -----------------------------------
    ("reveal2 P2 signs after reveal1", ctx(REV2, [P2], ST1, [CONT]), ST1, REV2, "accept", "accept"),  # lottery.ak:89-92 Reveal2 happy path
    ("reveal2 P1 signs", ctx(REV2, [P1], ST1, [CONT]), ST1, REV2, "reject", "reject"),  # lottery.ak:90 key_signed(player2) fails
    ("reveal2 before reveal1", ctx(REV2, [P2], ST0, [CONT]), ST0, REV2, "reject", "reject"),  # lottery.ak:90 n1 != "" fails
    ("reveal2 n2 already set", ctx(REV2, [P2], ST2, [CONT]), ST2, REV2, "reject", "reject"),  # lottery.ak:90 n2 == "" fails
    ("reveal2 wrong preimage", ctx(REV2_9, [P2], ST1, [CONT]), ST1, REV2_9, "reject", "reject"),  # lottery.ak:90-91 blake2b_256(r2) != commit2
    ("reveal2 empty reveal with matching empty commit", ctx(REV2_E, [P2], ST1E, [CONT]), ST1E, REV2_E, "reject", "reject"),  # lottery.ak:90 r2 != "" fails
    ("reveal2 no continuing output", ctx(REV2, [P2], ST1, []), ST1, REV2, "reject", "reject"),  # lottery.ak:92 !script_utxo_consumed fails
    # --- Timeout1 (lottery.ak:96-105) ---------------------------------
    ("timeout1 P2 signs after end_reveal burns", ctx(T1, [P2], ST0, [PAY(P2)], BURN, lo=E + 1), ST0, T1, "accept", "accept"),  # lottery.ak:96-105 Timeout1 happy path
    ("timeout1 open lower bound at end_reveal", ctx(T1, [P2], ST0, [PAY(P2)], BURN, validity=OPEN_LO(E)), ST0, T1, "accept", "accept"),  # lottery.ak:97 vodka valid_after exclusive bound
    ("timeout1 lower bound = end_reveal", ctx(T1, [P2], ST0, [PAY(P2)], BURN, lo=E), ST0, T1, "reject", "reject"),  # lottery.ak:97 valid_after strict
    ("timeout1 lower bound before end_reveal", ctx(T1, [P2], ST0, [PAY(P2)], BURN, lo=E - 1), ST0, T1, "reject", "reject"),  # lottery.ak:97 valid_after
    ("timeout1 lower bound NegInf", ctx(T1, [P2], ST0, [PAY(P2)], BURN, validity=NEGINF), ST0, T1, "reject", "reject"),  # lottery.ak:97 infinite lower bound fails
    ("timeout1 P1 signs", ctx(T1, [P1], ST0, [PAY(P1)], BURN, lo=E + 1), ST0, T1, "reject", "reject"),  # lottery.ak:98-99 key_signed(player2) fails
    ("timeout1 after reveal1", ctx(T1, [P2], ST1, [PAY(P2)], BURN, lo=E + 1), ST1, T1, "reject", "reject"),  # lottery.ak:97 n1 == "" fails
    ("timeout1 continuing output", ctx(T1, [P2], ST0, [CONT], BURN, lo=E + 1), ST0, T1, "reject", "reject"),  # lottery.ak:100 script_utxo_consumed fails
    ("timeout1 no burn", ctx(T1, [P2], ST0, [PAY(P2)], None, lo=E + 1), ST0, T1, "reject", "reject"),  # lottery.ak:100-105 only_minted_token
    ("timeout1 mint +1", ctx(T1, [P2], ST0, [PAY(P2)], C.mint_value(POL, TOK, 1), lo=E + 1), ST0, T1, "reject", "reject"),  # lottery.ak:100-105 quantity -1
    ("timeout1 burn -2", ctx(T1, [P2], ST0, [PAY(P2)], C.mint_value(POL, TOK, -2), lo=E + 1), ST0, T1, "reject", "reject"),  # lottery.ak:100-105 quantity -1
    ("timeout1 burn other token name", ctx(T1, [P2], ST0, [PAY(P2)], C.mint_value(POL, OTHER_TOK, -1), lo=E + 1), ST0, T1, "reject", "reject"),  # lottery.ak:103 LOTTERY_TOKEN
    ("timeout1 burn other policy", ctx(T1, [P2], ST0, [PAY(P2)], C.mint_value(OTHER_POL, TOK, -1), lo=E + 1), ST0, T1, "reject", "reject"),  # lottery.ak:101 policy_id
    ("timeout1 payload field on nullary arm", ctx(T1_F, [P2], ST0, [PAY(P2)], BURN, lo=E + 1), ST0, T1_F, "reject", "reject"),  # lottery.ak:37 strict nullary decode
    # --- Timeout2 (lottery.ak:110-119) --------------------------------
    ("timeout2 P1 signs after end_reveal+delta burns", ctx(T2, [P1], ST1, [PAY(P1)], BURN, lo=E + DELTA + 1), ST1, T2, "accept", "accept"),  # lottery.ak:110-119 Timeout2 happy path
    ("timeout2 lower bound = end_reveal+delta", ctx(T2, [P1], ST1, [PAY(P1)], BURN, lo=E + DELTA), ST1, T2, "reject", "reject"),  # lottery.ak:111 valid_after strict on the sum
    ("timeout2 inside the grace window", ctx(T2, [P1], ST1, [PAY(P1)], BURN, lo=E + 1), ST1, T2, "reject", "reject"),  # lottery.ak:111 end_reveal + delta fence
    ("timeout2 P2 signs", ctx(T2, [P2], ST1, [PAY(P2)], BURN, lo=E + DELTA + 1), ST1, T2, "reject", "reject"),  # lottery.ak:112-113 key_signed(player1) fails
    ("timeout2 nothing revealed", ctx(T2, [P1], ST0, [PAY(P1)], BURN, lo=E + DELTA + 1), ST0, T2, "reject", "reject"),  # lottery.ak:111 n1 != "" fails
    ("timeout2 n2 revealed", ctx(T2, [P1], ST2, [PAY(P1)], BURN, lo=E + DELTA + 1), ST2, T2, "reject", "reject"),  # lottery.ak:111 n2 == "" fails
    ("timeout2 continuing output", ctx(T2, [P1], ST1, [CONT], BURN, lo=E + DELTA + 1), ST1, T2, "reject", "reject"),  # lottery.ak:113 script_utxo_consumed fails
    ("timeout2 no burn", ctx(T2, [P1], ST1, [PAY(P1)], None, lo=E + DELTA + 1), ST1, T2, "reject", "reject"),  # lottery.ak:114-119 only_minted_token
    # --- Settle (lottery.ak:124-143) ----------------------------------
    ("settle P1 wins sum 11 P1 signs", ctx(SETTLE, [P1], ST2, [PAY(P1)], BURN), ST2, SETTLE, "accept", "accept"),  # lottery.ak:130-142 odd sum -> player1
    ("settle P1 wins both sign", ctx(SETTLE, [P2, P1], ST2, [PAY(P1)], BURN), ST2, SETTLE, "accept", "accept"),  # lottery.ak:137 key_signed(winner) membership
    ("settle P1 wins P2 signs", ctx(SETTLE, [P2], ST2, [PAY(P1)], BURN), ST2, SETTLE, "reject", "reject"),  # lottery.ak:137 key_signed(winner) fails
    ("settle P2 wins sum 12 P2 signs", ctx(SETTLE, [P2], ST2B, [PAY(P2)], BURN), ST2B, SETTLE, "accept", "accept"),  # lottery.ak:130-135 even sum -> player2
    ("settle P2 wins P1 signs", ctx(SETTLE, [P1], ST2B, [PAY(P2)], BURN), ST2B, SETTLE, "reject", "reject"),  # lottery.ak:137 key_signed(winner) fails
    ("settle negative numeral -3 + 4 odd P1 signs", ctx(SETTLE, [P1], STNEG, [PAY(P1)], BURN), STNEG, SETTLE, "accept", "accept"),  # lottery.ak:127-135 from_utf8 signed numeral
    ("settle non-numeral n1", ctx(SETTLE, [P1], STX, [PAY(P1)], BURN), STX, SETTLE, "reject", "reject"),  # lottery.ak:127 expect Some fails
    ("settle numeral 1.0", ctx(SETTLE, [P1], STDOT, [PAY(P1)], BURN), STDOT, SETTLE, "reject", "reject"),  # lottery.ak:127 from_utf8 None
    ("settle n2 unrevealed", ctx(SETTLE, [P1], ST1, [PAY(P1)], BURN), ST1, SETTLE, "reject", "reject"),  # lottery.ak:125-128 both revealed
    ("settle nothing revealed", ctx(SETTLE, [P1], ST0, [PAY(P1)], BURN), ST0, SETTLE, "reject", "reject"),  # lottery.ak:125-128 both revealed
    ("settle continuing output", ctx(SETTLE, [P1], ST2, [CONT], BURN), ST2, SETTLE, "reject", "reject"),  # lottery.ak:137 script_utxo_consumed fails
    ("settle no burn", ctx(SETTLE, [P1], ST2, [PAY(P1)], None), ST2, SETTLE, "reject", "reject"),  # lottery.ak:137-142 only_minted_token
    ("settle 40-digit numeral sum odd P1 signs", ctx(SETTLE, [P1], STLONG, [PAY(P1)], BURN), STLONG, SETTLE, "accept", "accept"),  # lottery.ak:127-135 from_utf8 unbounded numeral
    ("settle 3000-digit numeral sum odd P1 signs", ctx(SETTLE, [P1], STHUGE, [PAY(P1)], BURN), STHUGE, SETTLE, "accept", "accept"),  # lottery.ak:127-135 from_utf8 numeral of any length
    ("settle long numeral with one non-digit byte", ctx(SETTLE, [P1], STBAD, [PAY(P1)], BURN), STBAD, SETTLE, "reject", "reject"),  # lottery.ak:127 from_utf8 None on a non-digit byte
    # --- redeemers / purposes (lottery.ak:34-40, 147-149) -------------
    ("redeemer Constr 5", ctx(R5, [P1], ST0, [CONT]), ST0, R5, "reject", "reject"),  # lottery.ak:34-40 no such arm
    ("settle accept shape under minting purpose", ctx(SETTLE, [P1], ST2, [PAY(P1)], BURN, purpose=MINT_PURPOSE), ST2, SETTLE, "reject", "reject"),  # lottery.ak:147-149 else(_) fail
    ("settle accept shape under rewarding purpose", ctx(SETTLE, [P1], ST2, [PAY(P1)], BURN, purpose=C.rewarding_script_info()), ST2, SETTLE, "reject", "reject"),  # lottery.ak:147-149 else(_) fail
    ("settle accept shape under certifying purpose", ctx(SETTLE, [P1], ST2, [PAY(P1)], BURN, purpose=C.certifying_script_info()), ST2, SETTLE, "reject", "reject"),  # lottery.ak:147-149 else(_) fail
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
