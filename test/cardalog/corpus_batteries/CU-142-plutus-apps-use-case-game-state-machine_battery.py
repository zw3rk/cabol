# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-142-plutus-apps-use-case-game-state-machine):
#   unit: CU-142-plutus-apps-use-case-game-state-machine
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/GameStateMachine.hs
#   fetched blob sha: 6590a871a0d97f5c0b635e89cc8d5c238a006e93 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 379c88ce361535611754df4b6a45b824497a7956f9dd7b369a417cc1decfa12a (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (Wave 3d-3 pass 3): the forwarding minting policy (GameStateMachine.hs:240-241) is
# parameterised by the validator hash; `:- param(validator_hash, script_hash)` is bound from this
# sidecar (CU-142-plutus-apps-use-case-game-state-machine.params.json, sha256 bound by the checker)
# to 5c*28, the script hash the spent inputs carry. The validator's GameParam (:72-77) only
# parameterises the script address (:189-190) and is not read.
# SOURCE COPY: v0.2.0 open-world artifact: `:- data` game_state (Initialised 0 / Locked 1 / Finished 2)
# and game_input (MintToken 0 / Guess 1 with address, clear word, next hash, taken Value), strict casts,
# value algebra by map_entry folds, the S5 halves as the CU-146/CU-147 cells read them.
# WIRE SHAPE (verified row-by-row against the fetched original GameStateMachine.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: GameState = Initialised mph tn hash Constr 0 [B,B,B] | Locked mph tn hash Constr 1 [B,B,B] | Finished Constr 2 [] (GameStateMachine.hs:156-165, unstableMakeIsData :268)
#   redeemer: GameInput = MintToken Constr 0 [] | Guess Constr 1 [Address, B clear, B next hash, Value map] (GameStateMachine.hs:180-184, :270)
#   validator core: transition (GameStateMachine.hs:197-219) under the state-machine framework (OnChain.hs:107-141)
# WIRE-DATUM: Constr(tags=0|1;arity=3) | Constr(tags=2;arity=0) @ GameStateMachine.hs:156-165 | Constr(tags=3;arity=0) | int | none @ GameStateMachine.hs:156-165
# WIRE-REDEEMER: Constr(tags=0;arity=0) | Constr(tags=1;arity=4) @ GameStateMachine.hs:180-184 | Constr(tags=2;arity=0) | Constr(tags=1;arity=4) | int @ GameStateMachine.hs:180-184
#   row 1: GameStateMachine.hs:198-205 (mint-token: mint 1, Locked re-locked with the same value: both ACCEPT)
#   row 2: GameStateMachine.hs:199 (mint-token: nothing minted: both REJECT)
#   row 3: GameStateMachine.hs:199 (mint-token: two units minted: both REJECT)
#   row 4: GameStateMachine.hs:199 (mint-token: burn instead of mint: both REJECT)
#   row 5: GameStateMachine.hs:199 (mint-token: another token name minted: both REJECT)
#   row 6: GameStateMachine.hs:199 (mint-token: the name minted under another policy: both REJECT)
#   row 7: GameStateMachine.hs:198-205 (mint-token: re-locked lovelace short; via OnChain.hs:132-139 value half: both REJECT)
#   row 8: GameStateMachine.hs:198-205 (mint-token: continuation datum still Initialised; via OnChain.hs:132-139 datum half: both REJECT)
#   row 9: GameStateMachine.hs:202 (mint-token: continuation Locked with another hash: both REJECT)
#   row 10: GameStateMachine.hs:202 (mint-token: continuation Locked with another token name: both REJECT)
#   row 11: GameStateMachine.hs:198-205 (mint-token: no continuation datum; via OnChain.hs:132-139 datum half: both REJECT)
#   row 12: GameStateMachine.hs:198-205 (mint-token: surplus value re-locked; via OnChain.hs:132-139 leq: both ACCEPT)
#   row 13: GameStateMachine.hs:198-205 (mint-token: value split over two outputs at the address, datum on the first; via OnChain.hs:132-139 sum: both ACCEPT)
#   row 14: GameStateMachine.hs:198-205 (mint-token: value at another address; via OnChain.hs:132-139 address: both REJECT)
#   row 15: GameStateMachine.hs:198-205 (mint-token: datum half on a separate output, value on the script output; via OnChain.hs:132-139 anywhere: both ACCEPT)
#   row 16: GameStateMachine.hs:198-205 (mint-token: an earlier output with an unrelated inline datum is skipped; via OnChain.hs:132-139 any: both ACCEPT)
#   row 17: GameStateMachine.hs:198-205 (mint-token: spent extra asset dropped; via OnChain.hs:132-139 value half: both REJECT)
#   row 18: GameStateMachine.hs:198-205 (mint-token: spent extra asset carried over; via OnChain.hs:132-139: both ACCEPT)
#   row 19: GameStateMachine.hs:198-205 (mint-token: sibling input at the script, own input second; via OnChain.hs:112: both ACCEPT)
#   row 20: GameStateMachine.hs:219 (mint-token from a Locked state: both REJECT)
#   row 21: GameStateMachine.hs:219 (mint-token from a Finished state: both REJECT)
#   row 22: GameStateMachine.hs:219 (guess from an Initialised state: both REJECT)
#   row 23: GameStateMachine.hs:206-218 (guess: right word, take 3M, 7M re-locked under the next hash, token paid: both ACCEPT)
#   row 24: GameStateMachine.hs:207 (guess: wrong word: both REJECT)
#   row 25: GameStateMachine.hs:208 (guess: token not paid to anyone: both REJECT)
#   row 26: GameStateMachine.hs:208 (guess: token paid to another address: both REJECT)
#   row 27: GameStateMachine.hs:206-218 (guess: token paid to the recipient but with another staking part; via V2/Contexts.hs:39-42 outputsAt: both REJECT)
#   row 28: GameStateMachine.hs:206-218 (guess: recipient with a staking part is paid at that address; via V2/Contexts.hs:39-42 outputsAt: both ACCEPT)
#   row 29: GameStateMachine.hs:206-218 (guess: token paid in two units; via V2.hs MustPayToAddress leq: both ACCEPT)
#   row 30: GameStateMachine.hs:206-218 (guess: token units split over two recipient outputs; via V2.hs MustPayToAddress leq: both ACCEPT)
#   row 31: GameStateMachine.hs:208 (guess: token of another name paid: both REJECT)
#   row 32: GameStateMachine.hs:206-218 (guess: re-locked lovelace short; via OnChain.hs:132-139 value half: both REJECT)
#   row 33: GameStateMachine.hs:206-218 (guess: surplus re-locked; via OnChain.hs:132-139 leq: both ACCEPT)
#   row 34: GameStateMachine.hs:216 (guess: continuation carries the old hash instead of the next: both REJECT)
#   row 35: GameStateMachine.hs:216 (guess: continuation carries a third hash: both REJECT)
#   row 36: GameStateMachine.hs:216 (guess: continuation datum Initialised: both REJECT)
#   row 37: GameStateMachine.hs:216 (guess: continuation Locked under another token name: both REJECT)
#   row 38: GameStateMachine.hs:206-218 (guess: no continuation; via OnChain.hs:132-139: both REJECT)
#   row 39: GameStateMachine.hs:210 (guess: take nothing, everything re-locked: both ACCEPT)
#   row 40: GameStateMachine.hs:216-217 (guess: take 9M, 1M re-locked: both ACCEPT)
#   row 41: GameStateMachine.hs:213-214 (guess: take everything, Finished, no continuation: both ACCEPT)
#   row 42: GameStateMachine.hs:206-218 (guess: take everything, Finished, a stray output with a Locked datum; via OnChain.hs:122-125 final needs no continuation: both ACCEPT)
#   row 43: GameStateMachine.hs:208 (guess: take everything, token not paid: both REJECT)
#   row 44: GameStateMachine.hs:206-218 (guess: take all Ada but an asset remains in the machine; via OnChain.hs:123 S3 isZero: both REJECT)
#   row 45: GameStateMachine.hs:206-218 (guess: take all Ada and the asset, Finished; via OnChain.hs:123 S3 isZero: both ACCEPT)
#   row 46: GameStateMachine.hs:206-218 (guess: take all Ada and part of the asset; via OnChain.hs:123 S3 isZero: both REJECT)
#   row 47: GameStateMachine.hs:210 (guess: take the asset only, Ada stays, Locked, continuation without the asset: both ACCEPT)
#   row 48: GameStateMachine.hs:206-218 (guess: take part of the asset, continuation lacks the remainder; via OnChain.hs:132-139 value half: both REJECT)
#   row 49: GameStateMachine.hs:206-218 (guess: take part of the asset, continuation holds the remainder; via OnChain.hs:132-139 value half: both ACCEPT)
#   row 50: GameStateMachine.hs:210-217 (guess: taken exceeds the spent Ada, negative remainder stays Locked; -2M is nonzero, leq holds: both ACCEPT)
#   row 51: GameStateMachine.hs:210 (guess: taken names an asset the machine does not hold; new value gains x:2, covered: both ACCEPT)
#   row 52: GameStateMachine.hs:206-218 (guess: negative taken asset, remainder not re-locked; via OnChain.hs:132-139 value half: both REJECT)
#   row 53: GameStateMachine.hs:209 (guess: the guess token minted in the same transaction; mustMintCurrency 0 is mempty: both ACCEPT)
#   row 54: GameStateMachine.hs:209 (guess: another token minted in the same transaction; no mint constraint: both ACCEPT)
#   row 55: GameStateMachine.hs:206-218 (guess: sibling input at the script first, own input second; via OnChain.hs:112: both ACCEPT)
#   row 56: GameStateMachine.hs:219 (guess from a Finished state: both REJECT)
#   row 57: GameStateMachine.hs:177 (guess: empty word with its hash stored: both ACCEPT)
#   row 58: GameStateMachine.hs:177 (guess: the hash itself offered as the word: both REJECT)
#   row 59: GameStateMachine.hs:180-184 (redeemer constructor tag 2: both REJECT)
#   row 60: GameStateMachine.hs:180-184 (integer redeemer: both REJECT)
#   row 61: GameStateMachine.hs:183 (guess redeemer with a non-map taken value: both REJECT)
#   row 62: GameStateMachine.hs:156-165 (integer datum: both REJECT)
#   row 63: GameStateMachine.hs:156-165 (datum constructor tag 3: both REJECT)
#   row 64: GameStateMachine.hs:233-238 (absent datum: both REJECT)
#   row 65: GameStateMachine.hs:240-241 (forwarding policy: an input sits at the validator; via MonetaryPolicies.hs forwardToValidator: both ACCEPT)
#   row 66: GameStateMachine.hs:240-241 (forwarding policy: no input at the validator; via MonetaryPolicies.hs forwardToValidator: both REJECT)
#   row 67: GameStateMachine.hs:240-241 (forwarding policy: only a key input; via MonetaryPolicies.hs forwardToValidator: both REJECT)
#!/usr/bin/env python3
"""Battery CU-142 plutus-apps guessing game state machine (FAITHFUL).

Oracle: pinned GameStateMachine.hs @ dbafa0f, read through the state-machine
framework's mkValidator (OnChain.hs:107-141) and the constraint checker
(Ledger.Tx.Constraints.OnChain.V2 checkTxConstraint / checkOwnOutputConstraint,
TxConstraints.hs mustMintCurrency*: `if a == 0 then mempty`). Both are
plutus-apps library files at the same pinned commit, not the cited file; that
reading is the family oracle assumption of CU-146/CU-147.

Rows 1-22 are the (Initialised, MintToken) arm (:198-205): the L9 mint
count, the two halves of the S5 re-lock (value covered at the spent address,
Locked datum inline on some output) and the absent transitions (:219).
Rows 23-58 are the (Locked, Guess) arm (:206-218): the sha2_256 guess
(:176-177), the token payment to the recipient (:208), the Finished versus
Locked split on the Ada of oldValue - taken (:213-215) with S3 (whole value
zero) and S5, and the zero-mint constraint that is `mempty` (:209). Rows
65-67 are the forwarding minting policy (:240-241).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import hashlib
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-142-plutus-apps-use-case-game-state-machine"
TAG = "cu142"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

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
    return (C.script_context(ti, redeemer, si), state, redeemer)


def row(name, triple, verdict, art=None):
    data, datum, redeemer = triple
    return (name, data, datum, redeemer, verdict, art or verdict)


def cont(val, datum, addr=SCRIPT_ADDR):
    return txout(addr, val, datum)


def token_out(addr=RECIP, qty=1, lovelace=1_500_000):
    return txout(addr, value(lovelace, [(MPH, TN, qty)]))


def v10(extra=()):
    return value(10_000_000, list(extra))


cases = [
    # ---- (Initialised, MintToken) -> Locked, same value ----
    row("mint-token: mint 1, Locked re-locked with the same value",
        ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked())], MINT_ONE), "accept"),  # GameStateMachine.hs:198-205
    row("mint-token: nothing minted",
        ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked())]), "reject"),  # GameStateMachine.hs:199
    row("mint-token: two units minted",
        ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked())], mint_of((MPH, [(TN, 2)]))), "reject"),  # GameStateMachine.hs:199
    row("mint-token: burn instead of mint",
        ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked())], mint_of((MPH, [(TN, -1)]))), "reject"),  # GameStateMachine.hs:199
    row("mint-token: another token name minted",
        ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked())], mint_of((MPH, [(b"other", 1)]))), "reject"),  # GameStateMachine.hs:199
    row("mint-token: the name minted under another policy",
        ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked())], mint_of((OTHER_POL, [(TN, 1)]))), "reject"),  # GameStateMachine.hs:199
    row("mint-token: re-locked lovelace short",
        ctx(initialised(), MINT_TOKEN, [cont(value(1_999_999), locked())], MINT_ONE), "reject"),  # OnChain.hs:132-139 value half
    row("mint-token: continuation datum still Initialised",
        ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), initialised())], MINT_ONE), "reject"),  # OnChain.hs:132-139 datum half
    row("mint-token: continuation Locked with another hash",
        ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked(H3))], MINT_ONE), "reject"),  # GameStateMachine.hs:202
    row("mint-token: continuation Locked with another token name",
        ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked(tn=b"x"))], MINT_ONE), "reject"),  # GameStateMachine.hs:202
    row("mint-token: no continuation datum",
        ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), None)], MINT_ONE), "reject"),  # OnChain.hs:132-139 datum half
    row("mint-token: surplus value re-locked",
        ctx(initialised(), MINT_TOKEN, [cont(value(3_000_000), locked())], MINT_ONE), "accept"),  # OnChain.hs:132-139 leq
    row("mint-token: value split over two outputs at the address, datum on the first",
        ctx(initialised(), MINT_TOKEN, [cont(value(1_000_000), locked()), cont(value(1_000_000), None)], MINT_ONE), "accept"),  # OnChain.hs:132-139 sum
    row("mint-token: value at another address",
        ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked(), OTHER_SCRIPT_ADDR)], MINT_ONE), "reject"),  # OnChain.hs:132-139 address
    row("mint-token: datum half on a separate output, value on the script output",
        ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), None), txout(OTHER, value(1_000_000), locked())], MINT_ONE), "accept"),  # OnChain.hs:132-139 anywhere
    row("mint-token: an earlier output with an unrelated inline datum is skipped",
        ctx(initialised(), MINT_TOKEN, [txout(OTHER, value(1_000_000), C.i(7)), cont(value(2_000_000), locked())], MINT_ONE), "accept"),  # OnChain.hs:132-139 any
    row("mint-token: spent extra asset dropped",
        ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked())], MINT_ONE, spent=value(2_000_000, [(OTHER_POL, b"x", 3)])), "reject"),  # OnChain.hs:132-139 value half
    row("mint-token: spent extra asset carried over",
        ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000, [(OTHER_POL, b"x", 3)]), locked())], MINT_ONE, spent=value(2_000_000, [(OTHER_POL, b"x", 3)])), "accept"),  # OnChain.hs:132-139
    row("mint-token: sibling input at the script, own input second",
        ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked())], MINT_ONE,
            more_inputs=[C.Constr(0, (C.tx_out_ref(bytes.fromhex("ab" * 32), 1), txout(SCRIPT_ADDR, value(5_000_000), initialised(H3))))], own_first=False), "accept"),  # OnChain.hs:112
    row("mint-token from a Locked state",
        ctx(locked(), MINT_TOKEN, [cont(value(2_000_000), locked())], MINT_ONE), "reject"),  # GameStateMachine.hs:219
    row("mint-token from a Finished state",
        ctx(FINISHED, MINT_TOKEN, [cont(value(2_000_000), locked())], MINT_ONE), "reject"),  # GameStateMachine.hs:219
    row("guess from an Initialised state",
        ctx(initialised(), guess(taken=taken(1_000_000)), [cont(value(1_000_000), locked(H2)), token_out()]), "reject"),  # GameStateMachine.hs:219
    # ---- (Locked, Guess) ----
    row("guess: right word, take 3M, 7M re-locked under the next hash, token paid",
        ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10()), "accept"),  # GameStateMachine.hs:206-218
    row("guess: wrong word",
        ctx(locked(), guess(clear=b"wrong", taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10()), "reject"),  # GameStateMachine.hs:207
    row("guess: token not paid to anyone",
        ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2))], spent=v10()), "reject"),  # GameStateMachine.hs:208
    row("guess: token paid to another address",
        ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out(OTHER)], spent=v10()), "reject"),  # GameStateMachine.hs:208
    row("guess: token paid to the recipient but with another staking part",
        ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out(RECIP_STAKED)], spent=v10()), "reject"),  # V2/Contexts.hs:39-42 outputsAt
    row("guess: recipient with a staking part is paid at that address",
        ctx(locked(), guess(addr=RECIP_STAKED, taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out(RECIP_STAKED)], spent=v10()), "accept"),  # V2/Contexts.hs:39-42 outputsAt
    row("guess: token paid in two units",
        ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out(qty=2)], spent=v10()), "accept"),  # V2.hs MustPayToAddress leq
    row("guess: token units split over two recipient outputs",
        ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out(qty=1), txout(RECIP, value(1_000_000, [(MPH, TN, 1)]))], spent=v10()), "accept"),  # V2.hs MustPayToAddress leq
    row("guess: token of another name paid",
        ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), txout(RECIP, value(1_500_000, [(MPH, b"x", 1)]))], spent=v10()), "reject"),  # GameStateMachine.hs:208
    row("guess: re-locked lovelace short",
        ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(6_999_999), locked(H2)), token_out()], spent=v10()), "reject"),  # OnChain.hs:132-139 value half
    row("guess: surplus re-locked",
        ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(8_000_000), locked(H2)), token_out()], spent=v10()), "accept"),  # OnChain.hs:132-139 leq
    row("guess: continuation carries the old hash instead of the next",
        ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H1)), token_out()], spent=v10()), "reject"),  # GameStateMachine.hs:216
    row("guess: continuation carries a third hash",
        ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H3)), token_out()], spent=v10()), "reject"),  # GameStateMachine.hs:216
    row("guess: continuation datum Initialised",
        ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), initialised(H2)), token_out()], spent=v10()), "reject"),  # GameStateMachine.hs:216
    row("guess: continuation Locked under another token name",
        ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2, tn=b"x")), token_out()], spent=v10()), "reject"),  # GameStateMachine.hs:216
    row("guess: no continuation",
        ctx(locked(), guess(taken=taken(3_000_000)), [token_out()], spent=v10()), "reject"),  # OnChain.hs:132-139
    row("guess: take nothing, everything re-locked",
        ctx(locked(), guess(), [cont(v10(), locked(H2)), token_out()], spent=v10()), "accept"),  # GameStateMachine.hs:210
    row("guess: take 9M, 1M re-locked",
        ctx(locked(), guess(taken=taken(9_000_000)), [cont(value(1_000_000), locked(H2)), token_out()], spent=v10()), "accept"),  # GameStateMachine.hs:216-217
    row("guess: take everything, Finished, no continuation",
        ctx(locked(), guess(taken=taken(10_000_000)), [token_out()], spent=v10()), "accept"),  # GameStateMachine.hs:213-214
    row("guess: take everything, Finished, a stray output with a Locked datum",
        ctx(locked(), guess(taken=taken(10_000_000)), [token_out(), cont(value(1_000_000), locked(H2))], spent=v10()), "accept"),  # OnChain.hs:122-125 final needs no continuation
    row("guess: take everything, token not paid",
        ctx(locked(), guess(taken=taken(10_000_000)), [], spent=v10()), "reject"),  # GameStateMachine.hs:208
    row("guess: take all Ada but an asset remains in the machine",
        ctx(locked(), guess(taken=taken(10_000_000)), [token_out()], spent=v10([(OTHER_POL, b"x", 3)])), "reject"),  # OnChain.hs:123 S3 isZero
    row("guess: take all Ada and the asset, Finished",
        ctx(locked(), guess(taken=taken(10_000_000, [(OTHER_POL, b"x", 3)])), [token_out()], spent=v10([(OTHER_POL, b"x", 3)])), "accept"),  # OnChain.hs:123 S3 isZero
    row("guess: take all Ada and part of the asset",
        ctx(locked(), guess(taken=taken(10_000_000, [(OTHER_POL, b"x", 2)])), [token_out()], spent=v10([(OTHER_POL, b"x", 3)])), "reject"),  # OnChain.hs:123 S3 isZero
    row("guess: take the asset only, Ada stays, Locked, continuation without the asset",
        ctx(locked(), guess(taken=taken(None, [(OTHER_POL, b"x", 3)])), [cont(v10(), locked(H2)), token_out()], spent=v10([(OTHER_POL, b"x", 3)])), "accept"),  # GameStateMachine.hs:210
    row("guess: take part of the asset, continuation lacks the remainder",
        ctx(locked(), guess(taken=taken(None, [(OTHER_POL, b"x", 2)])), [cont(v10(), locked(H2)), token_out()], spent=v10([(OTHER_POL, b"x", 3)])), "reject"),  # OnChain.hs:132-139 value half
    row("guess: take part of the asset, continuation holds the remainder",
        ctx(locked(), guess(taken=taken(None, [(OTHER_POL, b"x", 2)])), [cont(v10([(OTHER_POL, b"x", 1)]), locked(H2)), token_out()], spent=v10([(OTHER_POL, b"x", 3)])), "accept"),  # OnChain.hs:132-139 value half
    row("guess: taken exceeds the spent Ada, negative remainder stays Locked",
        ctx(locked(), guess(taken=taken(12_000_000)), [cont(value(1_000_000), locked(H2)), token_out()], spent=v10()), "accept"),  # GameStateMachine.hs:210-217 (-2M is nonzero, leq holds)
    row("guess: taken names an asset the machine does not hold",
        ctx(locked(), guess(taken=taken(3_000_000, [(OTHER_POL, b"x", -2)])), [cont(value(7_000_000, [(OTHER_POL, b"x", 2)]), locked(H2)), token_out()], spent=v10()), "accept"),  # GameStateMachine.hs:210 (new value gains x:2, covered)
    row("guess: negative taken asset, remainder not re-locked",
        ctx(locked(), guess(taken=taken(3_000_000, [(OTHER_POL, b"x", -2)])), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10()), "reject"),  # OnChain.hs:132-139 value half
    row("guess: the guess token minted in the same transaction",
        ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out()], MINT_ONE, spent=v10()), "accept"),  # GameStateMachine.hs:209 mustMintCurrency 0 is mempty
    row("guess: another token minted in the same transaction",
        ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out()], mint_of((OTHER_POL, [(b"y", 5)])), spent=v10()), "accept"),  # GameStateMachine.hs:209 no mint constraint
    row("guess: sibling input at the script first, own input second",
        ctx(locked(), guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10(),
            more_inputs=[C.Constr(0, (C.tx_out_ref(bytes.fromhex("ab" * 32), 1), txout(SCRIPT_ADDR, value(40_000_000), locked(H3))))], own_first=False), "accept"),  # OnChain.hs:112
    row("guess from a Finished state",
        ctx(FINISHED, guess(taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10()), "reject"),  # GameStateMachine.hs:219
    row("guess: empty word with its hash stored",
        ctx(locked(hashlib.sha256(b"").digest()), guess(clear=b"", taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10()), "accept"),  # GameStateMachine.hs:177
    row("guess: the hash itself offered as the word",
        ctx(locked(), guess(clear=H1, taken=taken(3_000_000)), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10()), "reject"),  # GameStateMachine.hs:177
    # ---- decode strictness and purposes ----
    row("redeemer constructor tag 2",
        ctx(locked(), C.Constr(2, ()), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10()), "reject"),  # GameStateMachine.hs:180-184
    row("integer redeemer",
        ctx(locked(), C.i(1), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10()), "reject"),  # GameStateMachine.hs:180-184
    row("guess redeemer with a non-map taken value",
        ctx(locked(), C.Constr(1, (RECIP, C.b(SECRET), C.b(H2), C.i(3))), [cont(value(7_000_000), locked(H2)), token_out()], spent=v10()), "reject"),  # GameStateMachine.hs:183
    row("integer datum",
        ctx(C.i(0), MINT_TOKEN, [cont(value(2_000_000), locked())], MINT_ONE), "reject"),  # GameStateMachine.hs:156-165
    row("datum constructor tag 3",
        ctx(C.Constr(3, ()), MINT_TOKEN, [cont(value(2_000_000), locked())], MINT_ONE), "reject"),  # GameStateMachine.hs:156-165
    row("absent datum",
        ctx(initialised(), MINT_TOKEN, [cont(value(2_000_000), locked())], MINT_ONE, datum_present=False), "reject"),  # GameStateMachine.hs:233-238
    # ---- forwarding minting policy ----
    row("forwarding policy: an input sits at the validator",
        ctx(initialised(), MINT_TOKEN, [], MINT_ONE, info=C.minting_script_info(MPH)), "accept"),  # Typed/Scripts/MonetaryPolicies.hs forwardToValidator (via :240-241)
    row("forwarding policy: no input at the validator",
        (C.script_context(C.tx_info(inputs=[C.Constr(0, (C.tx_out_ref(TXID, 0), txout(OTHER_SCRIPT_ADDR, value(2_000_000))))],
                                    mint=MINT_ONE, tx_id=TXID), MINT_TOKEN, C.minting_script_info(MPH)), None, MINT_TOKEN), "reject"),  # Typed/Scripts/MonetaryPolicies.hs forwardToValidator (via :240-241)
    row("forwarding policy: only a key input",
        (C.script_context(C.tx_info(inputs=[C.tx_in(TXID, 0, OTHER_PKH, 5_000_000)], mint=MINT_ONE, tx_id=TXID),
                          MINT_TOKEN, C.minting_script_info(MPH)), None, MINT_TOKEN), "reject"),  # Typed/Scripts/MonetaryPolicies.hs forwardToValidator (via :240-241)
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W, extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
