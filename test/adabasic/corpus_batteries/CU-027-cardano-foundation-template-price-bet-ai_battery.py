# PROVENANCE (Wave 3a, open-world re-expression; mechanically checked):
#   unit: CU-027-cardano-foundation-template-price-bet-ai
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : pricebet/onchain/aiken/validators/bet.ak
#   fetched blob sha: bffb8523287ec1fa17ec305aa52d244b9b0cbff0 (origin: github; bytes fetched at the pinned commit)
#   source sha256: f51c8a737f5e40306fe3b62cdc975c00e95420431f88cb56ba0726c66731e9f3 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# bet.ak; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: unknown (PriceBetDatum is imported from lib/price_bet.ak, outside the fetched bet.ak bytes, at the same pinned commit: price_bet.ak:19-26 Constr 0 with owner, player Option, oracle_vkh, target_rate, deadline, bet_amount)
#   redeemer: unknown (PriceBetRedeemer is imported from lib/price_bet.ak, outside the fetched bet.ak bytes, at the same pinned commit: price_bet.ak:28-32 Join Constr 0, Win Constr 1, Timeout Constr 2)
# WIRE-DATUM: Constr(tags=0;arity=6)|none @ bet.ak:15
# WIRE-REDEEMER: Constr(tags=0|1|2|3;arity=0)|int @ bet.ak:16
#   row 1: bet.ak:16
#   row 2: bet.ak:16
#   row 3: bet.ak:16
#   row 4: bet.ak:16
#   row 5: bet.ak:16
#   row 6: bet.ak:16
#   row 7: bet.ak:16
#   row 8: bet.ak:16
#   row 9: bet.ak:16
#   row 10: bet.ak:16
#   row 11: bet.ak:16
#   row 12: bet.ak:16
#   row 13: bet.ak:16
#   row 14: bet.ak:16
#   row 15: bet.ak:16
#   row 16: bet.ak:16
#   row 17: bet.ak:16
#   row 18: bet.ak:16
#   row 19: bet.ak:16
#   row 20: bet.ak:16
#   row 21: bet.ak:16
#   row 22: bet.ak:16
#   row 23: bet.ak:16
#   row 24: bet.ak:16
#   row 25: bet.ak:16
#   row 26: bet.ak:16
#   row 27: bet.ak:16
#   row 28: bet.ak:16
#   row 29: bet.ak:16
#   row 30: bet.ak:16
#   row 31: bet.ak:16
#   row 32: bet.ak:16
#   row 33: bet.ak:16
#   row 34: bet.ak:16
#   row 35: bet.ak:16
#   row 36: bet.ak:16
#   row 37: bet.ak:16
#   row 38: bet.ak:16
#   row 39: bet.ak:16
#   row 40: bet.ak:16
#   row 41: bet.ak:16
#   row 42: bet.ak:16
#   row 43: bet.ak:16
#   row 44: bet.ak:16
#   row 45: bet.ak:16
#   row 46: bet.ak:16
#   row 47: bet.ak:16
#   row 48: bet.ak:16
#   row 49: bet.ak:16
#   row 50: bet.ak:16
#   row 51: bet.ak:16
#   row 52: bet.ak:16
#   row 53: bet.ak:16
#   row 54: bet.ak:16
#   row 55: bet.ak:16
#   row 56: bet.ak:16
#   row 57: bet.ak:16
#   row 58: bet.ak:16
#   row 59: bet.ak:16
#   row 60: bet.ak:16
#   row 61: bet.ak:16
#   row 62: bet.ak:16
#   row 63: bet.ak:16
#   row 64: bet.ak:16
#   row 65: bet.ak:16
#   row 66: bet.ak:15
#   row 67: bet.ak:16
#   row 68: bet.ak:16
#   row 69: bet.ak:8-9
#   row 70: bet.ak:8-9
#!/usr/bin/env python3
"""Battery CU-027 price-bet spending (Wave 3a open-world re-expression, PARTIAL).

Oracle: pinned original bet.ak @ cbc86fc5: validator bet.spend rejects a
missing datum (bet.ak:15) and calls validate_bet (bet.ak:16), which
lives in lib/price_bet.ak and reads lib/oracle_datum.ak, both fetched
from the same pinned commit (sha256 price_bet.ak de5f7bd6613226e5561b6072e27e5c42b13d1b774b7546953e5c2a01c581053c,
oracle_datum.ak read at the same commit; aiken-lang/stdlib v3.1.0).
validate_bet dispatches on the PriceBetRedeemer Join | Win | Timeout
(price_bet.ak:28-32, :49): Join (:53-84) needs an unjoined datum, one
output at the spent address with an updated inline PriceBetDatum signed
by the new player, at least twice the bet amount and an upper bound by
the deadline; Win (:91-138) needs the player's signature, an inline
OracleDatum on the first reference input at the datum's oracle script
credential with price (key 0) >= target and expiry (key 2) >= the upper
bound, a payout to the player's key address of at least the pot and an
upper bound by the deadline; Timeout (:143-165) needs a lower bound past
the deadline, the owner's signature and a payout of at least the pot to
the owner's key address. No else handler: other purposes fail.

The price_bet.ak comparisons use the RAW bound (tx_upper <= limit,
tx_lower > deadline). The artifact reads the effective bounds
(VALIDITY_ENDS_BEFORE, VALIDITY_STARTS_AFTER): equal for the ledger's
open upper and closed lower bounds, one tick apart for a closed upper
or an open lower bound. Those corners are the disclosed rows below.
"""
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-027-cardano-foundation-template-price-bet-ai"
TAG = "cu027"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

OWNER = bytes([0x0a]) * 28
PLAYER = bytes([0x0b]) * 28
OTHER = bytes([0x99]) * 28
SCRIPT = bytes([0x27]) * 28
ORACLE = bytes([0x28]) * 28
OTHER_ORACLE = bytes([0x29]) * 28
TXID = bytes.fromhex("27" * 32)
OTXID = bytes.fromhex("28" * 32)
XTXID = bytes.fromhex("29" * 32)
TARGET = 100
DEADLINE = 10_000
BET = 5_000_000
POT = 10_000_000
EXPIRY = 8_000
UPPER = 8_000
LOWER = 1_000


def script_address(h=SCRIPT, stake=None):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing() if stake is None else C.just(stake)))


def key_address(h, stake=None):
    return C.Constr(0, (C.Constr(0, (C.b(h),)), C.nothing() if stake is None else C.just(stake)))


STAKE = C.Constr(0, (C.Constr(0, (C.b(bytes([0x77]) * 28),)),))


def lov(n):
    return C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(n)),))),))


NO_DATUM = C.Constr(0, ())


def inline(d):
    return C.Constr(2, (d,))


def out(address, val, datum=NO_DATUM):
    return C.Constr(0, (address, val, datum, C.nothing()))


def tx_in(tx_id, index, o):
    return C.Constr(0, (C.tx_out_ref(tx_id, index), o))


def opt(x):
    return C.Constr(1, ()) if x is None else C.Constr(0, (C.b(x),))


def pbd(owner=OWNER, player=None, oracle=ORACLE, target=TARGET, deadline=DEADLINE, bet=BET):
    """PriceBetDatum { owner, player: Option, oracle_vkh, target_rate, deadline, bet_amount }."""
    return C.Constr(0, (C.b(owner), opt(player), C.b(oracle), C.i(target), C.i(deadline), C.i(bet)))


def oracle_datum(price=120, expiry=EXPIRY, with_price=True, with_expiry=True, kind=2):
    pairs = []
    if with_price:
        pairs.append((C.i(0), C.i(price)))
    pairs.append((C.i(1), C.i(5_000)))
    if with_expiry:
        pairs.append((C.i(2), C.i(expiry)))
    if kind == 2:
        return C.Constr(0, (C.Constr(2, (C.Map(tuple(pairs)),)),))
    return C.Constr(0, (C.Constr(kind, ()),))


def ref_oracle(od=None, h=ORACLE, tx=OTXID, idx=0, addr=None, datum=None):
    od = oracle_datum() if od is None else od
    a = script_address(h) if addr is None else addr
    d = inline(od) if datum is None else datum
    return tx_in(tx, idx, out(a, lov(2_000_000), d))


def bound(ext, closed):
    return C.bound(ext, closed)


NEG_INF = C.Constr(C.NEG_INF_TAG, ())


def iv(lo=LOWER, hi=UPPER, lo_closed=True, hi_closed=False):
    lo_e = NEG_INF if lo is None else C.finite(lo)
    hi_e = C.pos_inf() if hi is None else C.finite(hi)
    return C.Constr(C.INTERVAL_TAG, (bound(lo_e, lo_closed), bound(hi_e, hi_closed)))


D0 = pbd()
DP = pbd(player=PLAYER)
JOIN = C.Constr(0, ())
WIN = C.Constr(1, ())
TMO = C.Constr(2, ())
OWN_REF = C.tx_out_ref(TXID, 0)


def own_in(datum, pot=POT):
    return tx_in(TXID, 0, out(script_address(), lov(pot), inline(datum)))


PK_IN = tx_in(XTXID, 3, out(key_address(OTHER), lov(3_000_000)))


def ctx(datum, red, signers, outputs, inputs=None, refs=(), validity=None,
        purpose=None, pot=POT):
    ins = [own_in(datum if datum is not None else D0, pot)] if inputs is None else inputs
    info = C.tx_info(inputs=ins, reference_inputs=list(refs), outputs=list(outputs),
                     signatories=list(signers),
                     validity=iv() if validity is None else validity)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, red, si)


def cont(player=PLAYER, lovelace=POT, owner=OWNER, oracle=ORACLE, target=TARGET,
         deadline=DEADLINE, bet=BET, addr=None, datum=None):
    d = inline(pbd(owner, player, oracle, target, deadline, bet)) if datum is None else datum
    return out(script_address() if addr is None else addr, lov(lovelace), d)


def pay(h, lovelace=POT, stake=None):
    return out(key_address(h, stake), lov(lovelace))


ORACLE_OK = ref_oracle()
WIN_OUTS = [pay(PLAYER)]
TMO_IV = iv(DEADLINE + 1, None)
MINT = C.minting_script_info(bytes([6]) * 28)
RED_INT = C.i(1)
RED_BAD = C.Constr(3, ())

cases = [
    ("join: new player signs, pot doubled, datum updated", ctx(D0, JOIN, [PLAYER], [cont()]), D0, JOIN, "accept", "accept"),  # bet.ak:16 price_bet.ak:53-83 all join legs hold
    ("join: pot exactly twice the bet amount", ctx(D0, JOIN, [PLAYER], [cont(lovelace=2 * BET)]), D0, JOIN, "accept", "accept"),  # bet.ak:16 price_bet.ak:76 lovelace >= 2 * bet_amount
    ("join: pot above twice the bet amount, unrelated input and output", ctx(D0, JOIN, [PLAYER, OTHER], [pay(OTHER, 1_000_000), cont(lovelace=POT + 500_000)], inputs=[own_in(D0), PK_IN]), D0, JOIN, "accept", "accept"),  # bet.ak:16 price_bet.ak:59-61 only outputs at the spent address count
    ("join: upper bound exactly the deadline (open)", ctx(D0, JOIN, [PLAYER], [cont()], validity=iv(LOWER, DEADLINE)), D0, JOIN, "accept", "accept"),  # bet.ak:16 price_bet.ak:80 tx_upper <= deadline
    ("join: output at another script address beside the continuing one", ctx(D0, JOIN, [PLAYER], [out(script_address(OTHER_ORACLE), lov(2_000_000)), cont()]), D0, JOIN, "accept", "accept"),  # bet.ak:16 price_bet.ak:60 outputs are filtered by the spent address
    ("join: player does not sign", ctx(D0, JOIN, [OTHER], [cont()]), D0, JOIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:70 joining signer must be the player
    ("join: nobody signs", ctx(D0, JOIN, [], [cont()]), D0, JOIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:70 joining signer must be the player
    ("join: spent datum already has a player", ctx(DP, JOIN, [PLAYER], [cont()]), DP, JOIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:54 expect datum.player == None
    ("join: updated datum has no player", ctx(D0, JOIN, [PLAYER], [cont(player=None)]), D0, JOIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:67 option.is_some(updated.player)
    ("join: owner changed", ctx(D0, JOIN, [PLAYER], [cont(owner=OTHER)]), D0, JOIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:71 owner unchanged
    ("join: oracle changed", ctx(D0, JOIN, [PLAYER], [cont(oracle=OTHER_ORACLE)]), D0, JOIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:72 oracle_vkh unchanged
    ("join: target rate changed", ctx(D0, JOIN, [PLAYER], [cont(target=TARGET - 1)]), D0, JOIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:73 target_rate unchanged
    ("join: deadline changed", ctx(D0, JOIN, [PLAYER], [cont(deadline=DEADLINE + 1)]), D0, JOIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:74 deadline unchanged
    ("join: bet amount changed", ctx(D0, JOIN, [PLAYER], [cont(bet=BET + 1)]), D0, JOIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:75 bet_amount unchanged
    ("join: pot one lovelace below twice the bet amount", ctx(D0, JOIN, [PLAYER], [cont(lovelace=2 * BET - 1)]), D0, JOIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:76 pot must be at least 2 * bet_amount
    ("join: no output at the spent address", ctx(D0, JOIN, [PLAYER], [pay(OWNER, POT)]), D0, JOIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:61 expect [continuing_output]
    ("join: two outputs at the spent address", ctx(D0, JOIN, [PLAYER], [cont(), cont()]), D0, JOIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:61 expect [continuing_output]
    ("join: continuing output carries a staking credential", ctx(D0, JOIN, [PLAYER], [cont(addr=script_address(stake=STAKE))]), D0, JOIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:60 full address equality
    ("join: continuing output without datum", ctx(D0, JOIN, [PLAYER], [cont(datum=NO_DATUM)]), D0, JOIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:63 expect InlineDatum
    ("join: continuing output with a datum hash", ctx(D0, JOIN, [PLAYER], [cont(datum=C.Constr(1, (C.b(bytes(32)),)))]), D0, JOIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:63 expect InlineDatum
    ("join: continuing inline datum is not a PriceBetDatum", ctx(D0, JOIN, [PLAYER], [cont(datum=inline(C.i(5)))]), D0, JOIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:64 expect updated_datum: PriceBetDatum
    ("join: upper bound one past the deadline", ctx(D0, JOIN, [PLAYER], [cont()], validity=iv(LOWER, DEADLINE + 1)), D0, JOIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:80 tx_upper <= deadline
    ("join: unbounded upper bound", ctx(D0, JOIN, [PLAYER], [cont()], validity=iv(LOWER, None)), D0, JOIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:81 non-finite upper bound
    ("join: spent input missing", ctx(D0, JOIN, [PLAYER], [cont()], inputs=[PK_IN]), D0, JOIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:56 expect Some(own_input)
    ("join: closed upper bound exactly the deadline", ctx(D0, JOIN, [PLAYER], [cont()], validity=iv(LOWER, DEADLINE, hi_closed=True)), D0, JOIN, "accept", "reject"),  # bet.ak:16 price_bet.ak:80 raw tx_upper <= deadline; the effective closed bound is not below the deadline
    ("win: player signs, oracle price clears target, fresh, paid, in time", ctx(DP, WIN, [PLAYER], WIN_OUTS, refs=[ORACLE_OK]), DP, WIN, "accept", "accept"),  # bet.ak:16 price_bet.ak:91-137 all win legs hold
    ("win: price exactly the target and a larger payout", ctx(DP, WIN, [PLAYER], [pay(PLAYER, POT + 1)], refs=[ref_oracle(oracle_datum(price=TARGET))]), DP, WIN, "accept", "accept"),  # bet.ak:16 price_bet.ak:130 current_price >= target
    ("win: expiry exactly the upper bound", ctx(DP, WIN, [PLAYER], WIN_OUTS, refs=[ref_oracle(oracle_datum(expiry=UPPER))]), DP, WIN, "accept", "accept"),  # bet.ak:16 price_bet.ak:125 tx_upper <= expiry
    ("win: unrelated reference inputs before the oracle", ctx(DP, WIN, [PLAYER], WIN_OUTS, refs=[tx_in(XTXID, 1, out(key_address(OTHER), lov(1_000_000))), tx_in(XTXID, 2, out(script_address(OTHER_ORACLE), lov(1_000_000), inline(C.i(1)))), ORACLE_OK]), DP, WIN, "accept", "accept"),  # bet.ak:16 price_bet.ak:96-106 list.find by script credential
    ("win: first matching oracle is fresh, second is stale", ctx(DP, WIN, [PLAYER], WIN_OUTS, refs=[ORACLE_OK, ref_oracle(oracle_datum(price=1), idx=1)]), DP, WIN, "accept", "accept"),  # bet.ak:16 price_bet.ak:97 list.find takes the first match
    ("win: first matching oracle is stale, second is fresh", ctx(DP, WIN, [PLAYER], WIN_OUTS, refs=[ref_oracle(oracle_datum(price=1)), ref_oracle(idx=1)]), DP, WIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:97 list.find takes the first match
    ("win: oracle price map carries extra entries", ctx(DP, WIN, [PLAYER], WIN_OUTS, refs=[ref_oracle(C.Constr(0, (C.Constr(2, (C.Map(((C.i(0), C.i(120)), (C.i(1), C.i(7)), (C.i(2), C.i(EXPIRY)), (C.i(9), C.i(9)))),)),)))]), DP, WIN, "accept", "accept"),  # bet.ak:16 oracle_datum.ak:32-41 pairs.get_first by key
    ("win: player does not sign", ctx(DP, WIN, [OTHER], WIN_OUTS, refs=[ORACLE_OK]), DP, WIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:94 player must sign
    ("win: owner signs instead of the player", ctx(DP, WIN, [OWNER], WIN_OUTS, refs=[ORACLE_OK]), DP, WIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:94 player must sign
    ("win: no player in the datum", ctx(D0, WIN, [PLAYER], WIN_OUTS, refs=[ORACLE_OK]), D0, WIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:92 expect Some(player)
    ("win: price one below the target", ctx(DP, WIN, [PLAYER], WIN_OUTS, refs=[ref_oracle(oracle_datum(price=TARGET - 1))]), DP, WIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:130 current_price >= target
    ("win: no reference inputs", ctx(DP, WIN, [PLAYER], WIN_OUTS), DP, WIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:108 expect Some(input)
    ("win: reference input at another script", ctx(DP, WIN, [PLAYER], WIN_OUTS, refs=[ref_oracle(h=OTHER_ORACLE)]), DP, WIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:102 vh == datum.oracle_vkh
    ("win: reference input at a key address", ctx(DP, WIN, [PLAYER], WIN_OUTS, refs=[ref_oracle(addr=key_address(ORACLE))]), DP, WIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:103 non-script credential
    ("win: oracle datum is a hash", ctx(DP, WIN, [PLAYER], WIN_OUTS, refs=[ref_oracle(datum=C.Constr(1, (C.b(bytes(32)),)))]), DP, WIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:109 expect InlineDatum
    ("win: oracle datum is not an OracleDatum", ctx(DP, WIN, [PLAYER], WIN_OUTS, refs=[ref_oracle(datum=inline(C.i(3)))]), DP, WIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:110 expect oracle: OracleDatum
    ("win: oracle price data is the shared variant", ctx(DP, WIN, [PLAYER], WIN_OUTS, refs=[ref_oracle(oracle_datum(kind=0))]), DP, WIN, "reject", "reject"),  # bet.ak:16 oracle_datum.ak:36-37 Invalid PriceData variant
    ("win: oracle price data is the extended variant", ctx(DP, WIN, [PLAYER], WIN_OUTS, refs=[ref_oracle(oracle_datum(kind=1))]), DP, WIN, "reject", "reject"),  # bet.ak:16 oracle_datum.ak:36-37 Invalid PriceData variant
    ("win: price entry missing from the map", ctx(DP, WIN, [PLAYER], WIN_OUTS, refs=[ref_oracle(oracle_datum(with_price=False))]), DP, WIN, "reject", "reject"),  # bet.ak:16 oracle_datum.ak:34-35 Price not found
    ("win: expiry entry missing from the map", ctx(DP, WIN, [PLAYER], WIN_OUTS, refs=[ref_oracle(oracle_datum(with_expiry=False))]), DP, WIN, "reject", "reject"),  # bet.ak:16 oracle_datum.ak:59-61 Expiry not found
    ("win: oracle expires one before the upper bound", ctx(DP, WIN, [PLAYER], WIN_OUTS, refs=[ref_oracle(oracle_datum(expiry=UPPER - 1))]), DP, WIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:125 tx_upper <= expiry
    ("win: no payout output", ctx(DP, WIN, [PLAYER], [pay(OTHER)], refs=[ORACLE_OK]), DP, WIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:119-122 payout_to_player
    ("win: payout one lovelace below the pot", ctx(DP, WIN, [PLAYER], [pay(PLAYER, POT - 1)], refs=[ORACLE_OK]), DP, WIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:121 lovelace >= pot
    ("win: payout address carries a staking credential", ctx(DP, WIN, [PLAYER], [pay(PLAYER, POT, STAKE)], refs=[ORACLE_OK]), DP, WIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:120 out.address == from_verification_key(player)
    ("win: pot split across two player outputs", ctx(DP, WIN, [PLAYER], [pay(PLAYER, POT // 2), pay(PLAYER, POT // 2)], refs=[ORACLE_OK]), DP, WIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:119-122 one output must cover the pot
    ("win: upper bound past the deadline", ctx(DP, WIN, [PLAYER], WIN_OUTS, refs=[ref_oracle(oracle_datum(expiry=20_000))], validity=iv(LOWER, DEADLINE + 1)), DP, WIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:134 tx_upper <= deadline
    ("win: unbounded upper bound", ctx(DP, WIN, [PLAYER], WIN_OUTS, refs=[ORACLE_OK], validity=iv(LOWER, None)), DP, WIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:126 non-finite upper bound
    ("win: spent input missing", ctx(DP, WIN, [PLAYER], WIN_OUTS, inputs=[PK_IN], refs=[ORACLE_OK]), DP, WIN, "reject", "reject"),  # bet.ak:16 price_bet.ak:114 expect Some(own_input)
    ("win: closed upper bound exactly the oracle expiry", ctx(DP, WIN, [PLAYER], WIN_OUTS, refs=[ORACLE_OK], validity=iv(LOWER, UPPER, hi_closed=True)), DP, WIN, "accept", "reject"),  # bet.ak:16 price_bet.ak:125 raw tx_upper <= expiry; the effective closed bound is not below the expiry
    ("timeout: owner signs after the deadline and is paid the pot", ctx(DP, TMO, [OWNER], [pay(OWNER)], validity=TMO_IV), DP, TMO, "accept", "accept"),  # bet.ak:16 price_bet.ak:143-164 all timeout legs hold
    ("timeout: owner paid more than the pot, extra signer", ctx(DP, TMO, [OTHER, OWNER], [pay(OWNER, POT + 5)], validity=TMO_IV), DP, TMO, "accept", "accept"),  # bet.ak:16 price_bet.ak:157 lovelace >= pot
    ("timeout: unjoined bet reclaimed by the owner", ctx(D0, TMO, [OWNER], [pay(OWNER)], validity=TMO_IV), D0, TMO, "accept", "accept"),  # bet.ak:16 price_bet.ak:143-164 timeout ignores the player field
    ("timeout: lower bound exactly the deadline", ctx(DP, TMO, [OWNER], [pay(OWNER)], validity=iv(DEADLINE, None)), DP, TMO, "reject", "reject"),  # bet.ak:16 price_bet.ak:146 tx_lower > deadline
    ("timeout: owner does not sign", ctx(DP, TMO, [PLAYER], [pay(OWNER)], validity=TMO_IV), DP, TMO, "reject", "reject"),  # bet.ak:16 price_bet.ak:150 signed_by_owner
    ("timeout: no payout to the owner", ctx(DP, TMO, [OWNER], [pay(OTHER)], validity=TMO_IV), DP, TMO, "reject", "reject"),  # bet.ak:16 price_bet.ak:155-158 payout_to_owner
    ("timeout: payout one lovelace below the pot", ctx(DP, TMO, [OWNER], [pay(OWNER, POT - 1)], validity=TMO_IV), DP, TMO, "reject", "reject"),  # bet.ak:16 price_bet.ak:157 lovelace >= pot
    ("timeout: payout address carries a staking credential", ctx(DP, TMO, [OWNER], [pay(OWNER, POT, STAKE)], validity=TMO_IV), DP, TMO, "reject", "reject"),  # bet.ak:16 price_bet.ak:156 out.address == from_verification_key(owner)
    ("timeout: unbounded lower bound", ctx(DP, TMO, [OWNER], [pay(OWNER)], validity=iv(None, None)), DP, TMO, "reject", "reject"),  # bet.ak:16 price_bet.ak:147 non-finite lower bound
    ("timeout: spent input missing", ctx(DP, TMO, [OWNER], [pay(OWNER)], inputs=[PK_IN], validity=TMO_IV), DP, TMO, "reject", "reject"),  # bet.ak:16 price_bet.ak:152 expect Some(own_input)
    ("ledger-unreachable open lower bound (LD-A3): timeout: open lower bound exactly the deadline", ctx(DP, TMO, [OWNER], [pay(OWNER)], validity=iv(DEADLINE, None, lo_closed=False)), DP, TMO, "reject", "accept"),  # bet.ak:16 price_bet.ak:146 raw tx_lower > deadline; the effective open bound is one tick later
    ("spent datum missing", ctx(None, JOIN, [PLAYER], [cont()]), None, JOIN, "reject", "reject"),  # bet.ak:15 expect Some(datum)
    ("redeemer is an integer", ctx(D0, RED_INT, [PLAYER], [cont()]), D0, RED_INT, "reject", "reject"),  # bet.ak:16 price_bet.ak:28-32 redeemer cast
    ("redeemer is a fourth constructor", ctx(D0, RED_BAD, [PLAYER], [cont()]), D0, RED_BAD, "reject", "reject"),  # bet.ak:16 price_bet.ak:49 when redeemer is
    ("minting purpose", ctx(D0, JOIN, [PLAYER], [cont()], purpose=MINT), None, JOIN, "reject", "reject"),  # bet.ak:8-9 no handler besides spend
    ("rewarding purpose", ctx(D0, JOIN, [PLAYER], [cont()], purpose=C.rewarding_script_info()), None, JOIN, "reject", "reject"),  # bet.ak:8-9 no handler besides spend
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
