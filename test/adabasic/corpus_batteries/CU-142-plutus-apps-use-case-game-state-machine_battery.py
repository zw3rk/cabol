# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-142-plutus-apps-use-case-game-state-machine
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/GameStateMachine.hs
#   fetched blob sha: 6590a871a0d97f5c0b635e89cc8d5c238a006e93 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 379c88ce361535611754df4b6a45b824497a7956f9dd7b369a417cc1decfa12a (== SOURCE.md / .abas header)
# LIBRARY: the state-machine framework (plutus-contract StateMachine/OnChain.hs:107-141, fetched at the same
# pinned commit) and Ledger.Tx.Constraints.OnChain.V2 / TxConstraints / MonetaryPolicies (outside the cached
# snapshot) are read as their documented meaning: the family oracle assumption of CU-146/CU-147.
# DEPLOYMENT: the forwarding minting policy (GameStateMachine.hs:240-241) is parameterised by the validator
# hash; PARAMETER ValidatorHash is bound through the --params sidecar to 5c*28, the script hash the spent
# inputs carry. GameParam (:72-77) only parameterises the script address (:189-190) and is not read.
# WIRE SHAPE (verified row-by-row against the fetched original GameStateMachine.hs; one cite per row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: GameStateMachine.hs:156-165 KIND GameState = Initialised Constr 0 [mph, tn, hash] | Locked Constr 1 [mph, tn, hash] | Finished Constr 2 []
#   redeemer: GameStateMachine.hs:180-184 KIND GameInput = MintToken Constr 0 [] | Guess Constr 1 [address, clear, next hash, taken value]
# WIRE-DATUM: Constr(tags=0|1;arity=3)|Constr(tags=2;arity=0)|Constr(tags=3;arity=0)|int|none @ GameStateMachine.hs:156-165
# WIRE-REDEEMER: Constr(tags=0;arity=0)|Constr(tags=1;arity=4)|Constr(tags=2;arity=0)|int @ GameStateMachine.hs:180-184
#   row 1: GameStateMachine.hs:198-205
#   row 2: GameStateMachine.hs:199
#   row 3: GameStateMachine.hs:199
#   row 4: GameStateMachine.hs:199
#   row 5: GameStateMachine.hs:199
#   row 6: GameStateMachine.hs:199
#   row 7: GameStateMachine.hs:198-205
#   row 8: GameStateMachine.hs:198-205
#   row 9: GameStateMachine.hs:202
#   row 10: GameStateMachine.hs:202
#   row 11: GameStateMachine.hs:198-205
#   row 12: GameStateMachine.hs:198-205
#   row 13: GameStateMachine.hs:198-205
#   row 14: GameStateMachine.hs:198-205
#   row 15: GameStateMachine.hs:198-205
#   row 16: GameStateMachine.hs:198-205
#   row 17: GameStateMachine.hs:198-205
#   row 18: GameStateMachine.hs:198-205
#   row 19: GameStateMachine.hs:198-205
#   row 20: GameStateMachine.hs:219
#   row 21: GameStateMachine.hs:219
#   row 22: GameStateMachine.hs:219
#   row 23: GameStateMachine.hs:206-218
#   row 24: GameStateMachine.hs:207
#   row 25: GameStateMachine.hs:208
#   row 26: GameStateMachine.hs:208
#   row 27: GameStateMachine.hs:206-218
#   row 28: GameStateMachine.hs:206-218
#   row 29: GameStateMachine.hs:206-218
#   row 30: GameStateMachine.hs:206-218
#   row 31: GameStateMachine.hs:208
#   row 32: GameStateMachine.hs:206-218
#   row 33: GameStateMachine.hs:206-218
#   row 34: GameStateMachine.hs:216
#   row 35: GameStateMachine.hs:216
#   row 36: GameStateMachine.hs:216
#   row 37: GameStateMachine.hs:216
#   row 38: GameStateMachine.hs:206-218
#   row 39: GameStateMachine.hs:210
#   row 40: GameStateMachine.hs:216-217
#   row 41: GameStateMachine.hs:213-214
#   row 42: GameStateMachine.hs:206-218
#   row 43: GameStateMachine.hs:208
#   row 44: GameStateMachine.hs:206-218
#   row 45: GameStateMachine.hs:206-218
#   row 46: GameStateMachine.hs:206-218
#   row 47: GameStateMachine.hs:210
#   row 48: GameStateMachine.hs:206-218
#   row 49: GameStateMachine.hs:206-218
#   row 50: GameStateMachine.hs:210-217
#   row 51: GameStateMachine.hs:210
#   row 52: GameStateMachine.hs:206-218
#   row 53: GameStateMachine.hs:209
#   row 54: GameStateMachine.hs:209
#   row 55: GameStateMachine.hs:206-218
#   row 56: GameStateMachine.hs:219
#   row 57: GameStateMachine.hs:177
#   row 58: GameStateMachine.hs:177
#   row 59: GameStateMachine.hs:180-184
#   row 60: GameStateMachine.hs:180-184
#   row 61: GameStateMachine.hs:183
#   row 62: GameStateMachine.hs:156-165
#   row 63: GameStateMachine.hs:156-165
#   row 64: GameStateMachine.hs:233-238
#   row 65: GameStateMachine.hs:240-241
#   row 66: GameStateMachine.hs:240-241
#   row 67: GameStateMachine.hs:240-241
#!/usr/bin/env python3
"""Battery CU-142 plutus-apps guessing game state machine (Wave 3d-3 open-world re-expression).

Oracle: pinned GameStateMachine.hs @ dbafa0f, read through the state-machine
framework's mkValidator (OnChain.hs:107-141) and the constraint checker
(Ledger.Tx.Constraints.OnChain.V2 checkTxConstraint / checkOwnOutputConstraint,
TxConstraints.hs mustMintCurrency*: `if a == 0 then mempty`), plutus-apps
library files at the same pinned commit (family oracle assumption of
CU-146/CU-147).

Rows 1-22 are the (Initialised, MintToken) arm (:198-205): the mint count,
the two halves of the framework's re-lock (value covered at the spent
address, Locked datum inline on some output) and the absent transitions
(:219). Rows 23-58 are the (Locked, Guess) arm (:206-218): the sha2_256
guess (:176-177), the token payment to the recipient (:208), the Finished
versus Locked split on the Ada of oldValue - taken (:213-215), and the
zero-mint constraint that is `mempty` (:209). Rows 59-64 are decode
strictness; rows 65-67 are the forwarding minting policy (:240-241).
Disclosed differences: none (0 rows).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import hashlib
import json as _json
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-142-plutus-apps-use-case-game-state-machine"
TAG = "cu142"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

TXID = bytes.fromhex("ef" * 32)
SH = bytes.fromhex("5c" * 28)
OTHER_SH = bytes.fromhex("6d" * 28)
MPH = bytes.fromhex("77" * 28)
OTHER_POL = bytes.fromhex("dd" * 28)
TN = b"guess"
SECRET = b"swordfish"
H1 = hashlib.sha256(SECRET).digest()
NEXT_SECRET = b"second word"
H2 = hashlib.sha256(NEXT_SECRET).digest()
H3 = hashlib.sha256(b"third word").digest()
RECIP_PKH = bytes.fromhex("99" * 28)
OTHER_PKH = bytes.fromhex("55" * 28)
STAKE = bytes.fromhex("44" * 28)

SCRIPT_ADDR = C.Constr(0, (C.Constr(1, (C.b(SH),)), C.nothing()))
OTHER_SCRIPT_ADDR = C.Constr(0, (C.Constr(1, (C.b(OTHER_SH),)), C.nothing()))
RECIP = C.ledger_address(RECIP_PKH)
RECIP_STAKED = C.Constr(0, (C.pubkey_credential(RECIP_PKH),
                            C.just(C.Constr(0, (C.pubkey_credential(STAKE),)))))
OTHER = C.ledger_address(OTHER_PKH)

MINT_TOKEN = C.Constr(0, ())
FINISHED = C.Constr(2, ())
TOKEN = [(MPH, TN, 1)]


def initialised(h=H1, mph=MPH, tn=TN):
    return C.Constr(0, (C.b(mph), C.b(tn), C.b(h)))


def locked(h=H1, mph=MPH, tn=TN):
    return C.Constr(1, (C.b(mph), C.b(tn), C.b(h)))


def guess(addr=RECIP, clear=SECRET, nxt=H2, taken=None):
    return C.Constr(1, (addr, C.b(clear), C.b(nxt), taken if taken is not None else value(0, omit_ada=True)))


def value(lovelace, assets=(), omit_ada=False):
    inner = {}
    for pol, tok, qty in assets:
        inner.setdefault(pol, []).append((tok, qty))
    pairs = [] if omit_ada else [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, toks in inner.items():
        pairs.append((C.b(pol), C.Map(tuple((C.b(t), C.i(q)) for t, q in toks))))
    return C.Map(tuple(pairs))


def taken(lovelace=None, assets=()):
    return value(lovelace or 0, assets, omit_ada=lovelace is None)


def txout(addr, val, datum=None):
    d = C.Constr(0, ()) if datum is None else C.Constr(2, (datum,))
    return C.Constr(0, (addr, val, d, C.nothing()))


def mint_of(*entries):
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in toks)))
                       for p, toks in entries))


MINT_ONE = mint_of((MPH, [(TN, 1)]))


def ctx(state, redeemer, outputs=(), mint=None, spent=None, more_inputs=(), own_first=True,
        info=None, datum_present=True):
    spent = spent if spent is not None else value(2_000_000)
    own = C.Constr(0, (C.tx_out_ref(TXID, 0), txout(SCRIPT_ADDR, spent, state)))
    inputs = [own, *more_inputs] if own_first else [*more_inputs, own]
    ti = C.tx_info(inputs=inputs, outputs=list(outputs), mint=mint, tx_id=TXID)
    si = info or C.spending_script_info(TXID, 0, state if datum_present else None)
    return C.script_context(ti, redeemer, si)


def cont(val, datum, addr=SCRIPT_ADDR):
    return txout(addr, val, datum)


def token_out(addr=RECIP, qty=1, lovelace=1_500_000):
    return txout(addr, value(lovelace, [(MPH, TN, qty)]))


def v10(extra=()):
    return value(10_000_000, list(extra))


cases = [
    ("mint-token: mint 1, Locked re-locked with the same value", ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked())], MINT_ONE), initialised(), MINT_TOKEN, "accept", "accept"),  # GameStateMachine.hs:198-205
    ("mint-token: nothing minted", ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked())]), initialised(), MINT_TOKEN, "reject", "reject"),  # GameStateMachine.hs:199
    ("mint-token: two units minted", ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked())], mint_of((MPH, [(TN, 2)]))), initialised(), MINT_TOKEN, "reject", "reject"),  # GameStateMachine.hs:199
    ("mint-token: burn instead of mint", ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked())], mint_of((MPH, [(TN, -1)]))), initialised(), MINT_TOKEN, "reject", "reject"),  # GameStateMachine.hs:199
    ("mint-token: another token name minted", ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked())], mint_of((MPH, [(b"other", 1)]))), initialised(), MINT_TOKEN, "reject", "reject"),  # GameStateMachine.hs:199
    ("mint-token: the name minted under another policy", ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked())], mint_of((OTHER_POL, [(TN, 1)]))), initialised(), MINT_TOKEN, "reject", "reject"),  # GameStateMachine.hs:199
    ("mint-token: re-locked lovelace short", ctx(initialised(), MINT_TOKEN, [cont(value(1_999_999), locked())], MINT_ONE), initialised(), MINT_TOKEN, "reject", "reject"),  # GameStateMachine.hs:198-205 OnChain.hs:132-139 value half
    ("mint-token: continuation datum still Initialised", ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), initialised())], MINT_ONE), initialised(), MINT_TOKEN, "reject", "reject"),  # GameStateMachine.hs:198-205 OnChain.hs:132-139 datum half
    ("mint-token: continuation Locked with another hash", ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked(H3))], MINT_ONE), initialised(), MINT_TOKEN, "reject", "reject"),  # GameStateMachine.hs:202
    ("mint-token: continuation Locked with another token name", ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked(tn=b"x"))], MINT_ONE), initialised(), MINT_TOKEN, "reject", "reject"),  # GameStateMachine.hs:202
    ("mint-token: no continuation datum", ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), None)], MINT_ONE), initialised(), MINT_TOKEN, "reject", "reject"),  # GameStateMachine.hs:198-205 OnChain.hs:132-139 datum half
    ("mint-token: surplus value re-locked", ctx(initialised(), MINT_TOKEN, [cont(value(3_000_000), locked())], MINT_ONE), initialised(), MINT_TOKEN, "accept", "accept"),  # GameStateMachine.hs:198-205 OnChain.hs:132-139 leq
    ("mint-token: value split over two outputs at the address, datum on the first", ctx(initialised(), MINT_TOKEN, [cont(value(1_000_000), locked()), cont(value(1_000_000), None)], MINT_ONE), initialised(), MINT_TOKEN, "accept", "accept"),  # GameStateMachine.hs:198-205 OnChain.hs:132-139 sum
    ("mint-token: value at another address", ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked(), OTHER_SCRIPT_ADDR)], MINT_ONE), initialised(), MINT_TOKEN, "reject", "reject"),  # GameStateMachine.hs:198-205 OnChain.hs:132-139 address
    ("mint-token: datum half on a separate output, value on the script output", ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), None), txout(OTHER, value(1_000_000), locked())], MINT_ONE), initialised(), MINT_TOKEN, "accept", "accept"),  # GameStateMachine.hs:198-205 OnChain.hs:132-139 anywhere
    ("mint-token: an earlier output with an unrelated inline datum is skipped", ctx(initialised(), MINT_TOKEN, [txout(OTHER, value(1_000_000), C.i(7)), cont(value(2_000_000), locked())], MINT_ONE), initialised(), MINT_TOKEN, "accept", "accept"),  # GameStateMachine.hs:198-205 OnChain.hs:132-139 any
    ("mint-token: spent extra asset dropped", ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked())], MINT_ONE, spent=value(2_000_000, [(OTHER_POL, b"x", 3)])), initialised(), MINT_TOKEN, "reject", "reject"),  # GameStateMachine.hs:198-205 OnChain.hs:132-139 value half
    ("mint-token: spent extra asset carried over", ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000, [(OTHER_POL, b"x", 3)]), locked())], MINT_ONE, spent=value(2_000_000, [(OTHER_POL, b"x", 3)])), initialised(), MINT_TOKEN, "accept", "accept"),  # GameStateMachine.hs:198-205 OnChain.hs:132-139
    ("mint-token: sibling input at the script, own input second", ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked())], MINT_ONE, more_inputs=[C.Constr(0, (C.tx_out_ref(bytes.fromhex("ab" * 32), 1), txout(SCRIPT_ADDR, value(5_000_000), initialised(H3))))], own_first=False), initialised(), MINT_TOKEN, "accept", "accept"),  # GameStateMachine.hs:198-205 OnChain.hs:112
    ("mint-token from a Locked state", ctx(locked(), MINT_TOKEN, [cont(value(2_000_000), locked())], MINT_ONE), locked(), MINT_TOKEN, "reject", "reject"),  # GameStateMachine.hs:219
    ("mint-token from a Finished state", ctx(FINISHED, MINT_TOKEN, [cont(value(2_000_000), locked())], MINT_ONE), FINISHED, MINT_TOKEN, "reject", "reject"),  # GameStateMachine.hs:219
    ("guess from an Initialised state", ctx(initialised(), guess(taken=taken(1_000_000)), [cont(value(1_000_000), locked(H2)), token_out()]), initialised(), guess(taken=taken(1_000_000)), "reject", "reject"),  # GameStateMachine.hs:219
    ("guess: right word, take 3M, 7M re-locked under the next hash, token paid", ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10()), locked(), guess(taken=taken(3_000_000)), "accept", "accept"),  # GameStateMachine.hs:206-218
    ("guess: wrong word", ctx(locked(), guess(clear=b"wrong", taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10()), locked(), guess(clear=b"wrong", taken=taken(3_000_000)), "reject", "reject"),  # GameStateMachine.hs:207
    ("guess: token not paid to anyone", ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2))], spent=v10()), locked(), guess(taken=taken(3_000_000)), "reject", "reject"),  # GameStateMachine.hs:208
    ("guess: token paid to another address", ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out(OTHER)], spent=v10()), locked(), guess(taken=taken(3_000_000)), "reject", "reject"),  # GameStateMachine.hs:208
    ("guess: token paid to the recipient but with another staking part", ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out(RECIP_STAKED)], spent=v10()), locked(), guess(taken=taken(3_000_000)), "reject", "reject"),  # GameStateMachine.hs:206-218 V2/Contexts.hs:39-42 outputsAt
    ("guess: recipient with a staking part is paid at that address", ctx(locked(), guess(addr=RECIP_STAKED, taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out(RECIP_STAKED)], spent=v10()), locked(), guess(addr=RECIP_STAKED, taken=taken(3_000_000)), "accept", "accept"),  # GameStateMachine.hs:206-218 V2/Contexts.hs:39-42 outputsAt
    ("guess: token paid in two units", ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out(qty=2)], spent=v10()), locked(), guess(taken=taken(3_000_000)), "accept", "accept"),  # GameStateMachine.hs:206-218 V2.hs MustPayToAddress leq
    ("guess: token units split over two recipient outputs", ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out(qty=1), txout(RECIP, value(1_000_000, [(MPH, TN, 1)]))], spent=v10()), locked(), guess(taken=taken(3_000_000)), "accept", "accept"),  # GameStateMachine.hs:206-218 V2.hs MustPayToAddress leq
    ("guess: token of another name paid", ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), txout(RECIP, value(1_500_000, [(MPH, b"x", 1)]))], spent=v10()), locked(), guess(taken=taken(3_000_000)), "reject", "reject"),  # GameStateMachine.hs:208
    ("guess: re-locked lovelace short", ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(6_999_999), locked(H2)), token_out()], spent=v10()), locked(), guess(taken=taken(3_000_000)), "reject", "reject"),  # GameStateMachine.hs:206-218 OnChain.hs:132-139 value half
    ("guess: surplus re-locked", ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(8_000_000), locked(H2)), token_out()], spent=v10()), locked(), guess(taken=taken(3_000_000)), "accept", "accept"),  # GameStateMachine.hs:206-218 OnChain.hs:132-139 leq
    ("guess: continuation carries the old hash instead of the next", ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H1)), token_out()], spent=v10()), locked(), guess(taken=taken(3_000_000)), "reject", "reject"),  # GameStateMachine.hs:216
    ("guess: continuation carries a third hash", ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H3)), token_out()], spent=v10()), locked(), guess(taken=taken(3_000_000)), "reject", "reject"),  # GameStateMachine.hs:216
    ("guess: continuation datum Initialised", ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), initialised(H2)), token_out()], spent=v10()), locked(), guess(taken=taken(3_000_000)), "reject", "reject"),  # GameStateMachine.hs:216
    ("guess: continuation Locked under another token name", ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2, tn=b"x")), token_out()], spent=v10()), locked(), guess(taken=taken(3_000_000)), "reject", "reject"),  # GameStateMachine.hs:216
    ("guess: no continuation", ctx(locked(), guess(taken=taken(3_000_000)), [token_out()], spent=v10()), locked(), guess(taken=taken(3_000_000)), "reject", "reject"),  # GameStateMachine.hs:206-218 OnChain.hs:132-139
    ("guess: take nothing, everything re-locked", ctx(locked(), guess(), [cont(v10(), locked(H2)), token_out()], spent=v10()), locked(), guess(), "accept", "accept"),  # GameStateMachine.hs:210
    ("guess: take 9M, 1M re-locked", ctx(locked(), guess(taken=taken(9_000_000)), [cont(value(1_000_000), locked(H2)), token_out()], spent=v10()), locked(), guess(taken=taken(9_000_000)), "accept", "accept"),  # GameStateMachine.hs:216-217
    ("guess: take everything, Finished, no continuation", ctx(locked(), guess(taken=taken(10_000_000)), [token_out()], spent=v10()), locked(), guess(taken=taken(10_000_000)), "accept", "accept"),  # GameStateMachine.hs:213-214
    ("guess: take everything, Finished, a stray output with a Locked datum", ctx(locked(), guess(taken=taken(10_000_000)), [token_out(), cont(value(1_000_000), locked(H2))], spent=v10()), locked(), guess(taken=taken(10_000_000)), "accept", "accept"),  # GameStateMachine.hs:206-218 OnChain.hs:122-125 final needs no continuation
    ("guess: take everything, token not paid", ctx(locked(), guess(taken=taken(10_000_000)), [], spent=v10()), locked(), guess(taken=taken(10_000_000)), "reject", "reject"),  # GameStateMachine.hs:208
    ("guess: take all Ada but an asset remains in the machine", ctx(locked(), guess(taken=taken(10_000_000)), [token_out()], spent=v10([(OTHER_POL, b"x", 3)])), locked(), guess(taken=taken(10_000_000)), "reject", "reject"),  # GameStateMachine.hs:206-218 OnChain.hs:123 S3 isZero
    ("guess: take all Ada and the asset, Finished", ctx(locked(), guess(taken=taken(10_000_000, [(OTHER_POL, b"x", 3)])), [token_out()], spent=v10([(OTHER_POL, b"x", 3)])), locked(), guess(taken=taken(10_000_000, [(OTHER_POL, b"x", 3)])), "accept", "accept"),  # GameStateMachine.hs:206-218 OnChain.hs:123 S3 isZero
    ("guess: take all Ada and part of the asset", ctx(locked(), guess(taken=taken(10_000_000, [(OTHER_POL, b"x", 2)])), [token_out()], spent=v10([(OTHER_POL, b"x", 3)])), locked(), guess(taken=taken(10_000_000, [(OTHER_POL, b"x", 2)])), "reject", "reject"),  # GameStateMachine.hs:206-218 OnChain.hs:123 S3 isZero
    ("guess: take the asset only, Ada stays, Locked, continuation without the asset", ctx(locked(), guess(taken=taken(None, [(OTHER_POL, b"x", 3)])), [cont(v10(), locked(H2)), token_out()], spent=v10([(OTHER_POL, b"x", 3)])), locked(), guess(taken=taken(None, [(OTHER_POL, b"x", 3)])), "accept", "accept"),  # GameStateMachine.hs:210
    ("guess: take part of the asset, continuation lacks the remainder", ctx(locked(), guess(taken=taken(None, [(OTHER_POL, b"x", 2)])), [cont(v10(), locked(H2)), token_out()], spent=v10([(OTHER_POL, b"x", 3)])), locked(), guess(taken=taken(None, [(OTHER_POL, b"x", 2)])), "reject", "reject"),  # GameStateMachine.hs:206-218 OnChain.hs:132-139 value half
    ("guess: take part of the asset, continuation holds the remainder", ctx(locked(), guess(taken=taken(None, [(OTHER_POL, b"x", 2)])), [cont(v10([(OTHER_POL, b"x", 1)]), locked(H2)), token_out()], spent=v10([(OTHER_POL, b"x", 3)])), locked(), guess(taken=taken(None, [(OTHER_POL, b"x", 2)])), "accept", "accept"),  # GameStateMachine.hs:206-218 OnChain.hs:132-139 value half
    ("guess: taken exceeds the spent Ada, negative remainder stays Locked", ctx(locked(), guess(taken=taken(12_000_000)), [cont(value(1_000_000), locked(H2)), token_out()], spent=v10()), locked(), guess(taken=taken(12_000_000)), "accept", "accept"),  # GameStateMachine.hs:210-217 (-2M is nonzero, leq holds)
    ("guess: taken names an asset the machine does not hold", ctx(locked(), guess(taken=taken(3_000_000, [(OTHER_POL, b"x", -2)])), [cont(value(7_000_000, [(OTHER_POL, b"x", 2)]), locked(H2)), token_out()], spent=v10()), locked(), guess(taken=taken(3_000_000, [(OTHER_POL, b"x", -2)])), "accept", "accept"),  # GameStateMachine.hs:210 (new value gains x:2, covered)
    ("guess: negative taken asset, remainder not re-locked", ctx(locked(), guess(taken=taken(3_000_000, [(OTHER_POL, b"x", -2)])), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10()), locked(), guess(taken=taken(3_000_000, [(OTHER_POL, b"x", -2)])), "reject", "reject"),  # GameStateMachine.hs:206-218 OnChain.hs:132-139 value half
    ("guess: the guess token minted in the same transaction", ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out()], MINT_ONE, spent=v10()), locked(), guess(taken=taken(3_000_000)), "accept", "accept"),  # GameStateMachine.hs:209 mustMintCurrency 0 is mempty
    ("guess: another token minted in the same transaction", ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out()], mint_of((OTHER_POL, [(b"y", 5)])), spent=v10()), locked(), guess(taken=taken(3_000_000)), "accept", "accept"),  # GameStateMachine.hs:209 no mint constraint
    ("guess: sibling input at the script first, own input second", ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10(), more_inputs=[C.Constr(0, (C.tx_out_ref(bytes.fromhex("ab" * 32), 1), txout(SCRIPT_ADDR, value(40_000_000), locked(H3))))], own_first=False), locked(), guess(taken=taken(3_000_000)), "accept", "accept"),  # GameStateMachine.hs:206-218 OnChain.hs:112
    ("guess from a Finished state", ctx(FINISHED, guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10()), FINISHED, guess(taken=taken(3_000_000)), "reject", "reject"),  # GameStateMachine.hs:219
    ("guess: empty word with its hash stored", ctx(locked(hashlib.sha256(b"").digest()), guess(clear=b"", taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10()), locked(hashlib.sha256(b"").digest()), guess(clear=b"", taken=taken(3_000_000)), "accept", "accept"),  # GameStateMachine.hs:177
    ("guess: the hash itself offered as the word", ctx(locked(), guess(clear=H1, taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10()), locked(), guess(clear=H1, taken=taken(3_000_000)), "reject", "reject"),  # GameStateMachine.hs:177
    ("redeemer constructor tag 2", ctx(locked(), C.Constr(2, ()), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10()), locked(), C.Constr(2, ()), "reject", "reject"),  # GameStateMachine.hs:180-184
    ("integer redeemer", ctx(locked(), C.i(1), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10()), locked(), C.i(1), "reject", "reject"),  # GameStateMachine.hs:180-184
    ("guess redeemer with a non-map taken value", ctx(locked(), C.Constr(1, (RECIP, C.b(SECRET), C.b(H2), C.i(3))), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10()), locked(), C.Constr(1, (RECIP, C.b(SECRET), C.b(H2), C.i(3))), "reject", "reject"),  # GameStateMachine.hs:183
    ("integer datum", ctx(C.i(0), MINT_TOKEN, [cont(value(2_000_000), locked())], MINT_ONE), C.i(0), MINT_TOKEN, "reject", "reject"),  # GameStateMachine.hs:156-165
    ("datum constructor tag 3", ctx(C.Constr(3, ()), MINT_TOKEN, [cont(value(2_000_000), locked())], MINT_ONE), C.Constr(3, ()), MINT_TOKEN, "reject", "reject"),  # GameStateMachine.hs:156-165
    ("absent datum", ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked())], MINT_ONE, datum_present=False), initialised(), MINT_TOKEN, "reject", "reject"),  # GameStateMachine.hs:233-238
    ("forwarding policy: an input sits at the validator", ctx(initialised(), MINT_TOKEN, [], MINT_ONE, info=C.minting_script_info(MPH)), initialised(), MINT_TOKEN, "accept", "accept"),  # GameStateMachine.hs:240-241 Typed/Scripts/MonetaryPolicies.hs forwardToValidator (via :240-241)
    ("forwarding policy: no input at the validator", C.script_context(C.tx_info(inputs=[C.Constr(0, (C.tx_out_ref(TXID, 0), txout(OTHER_SCRIPT_ADDR, value(2_000_000))))], mint=MINT_ONE, tx_id=TXID), MINT_TOKEN, C.minting_script_info(MPH)), None, MINT_TOKEN, "reject", "reject"),  # GameStateMachine.hs:240-241 Typed/Scripts/MonetaryPolicies.hs forwardToValidator (via :240-241)
    ("forwarding policy: only a key input", C.script_context(C.tx_info(inputs=[C.tx_in(TXID, 0, OTHER_PKH, 5_000_000)], mint=MINT_ONE, tx_id=TXID), MINT_TOKEN, C.minting_script_info(MPH)), None, MINT_TOKEN, "reject", "reject"),  # GameStateMachine.hs:240-241 Typed/Scripts/MonetaryPolicies.hs forwardToValidator (via :240-241)
]

os.makedirs(ART, exist_ok=True)
_sidecar = os.path.join(ART, "cu142.params.json")
with open(_sidecar, "w") as _f:
    _json.dump({"ValidatorHash": SH.hex()}, _f)

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
