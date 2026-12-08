# PROVENANCE (Wave 3a, open-world re-expression; mechanically checked):
#   unit: CU-106-opshin-example-micropayments
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/micropayments.py
#   fetched blob sha: 6129882ec5e15810ca2c10dfd35ac1d93610aa5f (origin: github; bytes fetched at the pinned commit)
#   source sha256: 907fc4eaa2c6dddf2410822436b8d069106fa9253521dd06b191fe59a39983e3 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# micropayments.py; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: micropayments.py:14-21 KIND PaymentChannel(balance_alice, pubkeyhash_alice, balance_bob, pubkeyhash_bob, nonce) (CONSTR_ID 0 arity 5)
#   redeemer: micropayments.py:49-65 KIND ChannelAction = Micropayments(payments: List[Micropayment]) (CONSTR_ID 0 arity 1) | TearDown (CONSTR_ID 1 arity 0)
# WIRE-DATUM: Constr(tags=0;arity=5)|none @ micropayments.py:14-21
# WIRE-REDEEMER: Constr(tags=0;arity=1)|Constr(tags=1;arity=0) @ micropayments.py:49-65
#   row 1: micropayments.py:14-21
#   row 2: micropayments.py:87-90
#   row 3: micropayments.py:87-90
#   row 4: micropayments.py:101-103
#   row 5: micropayments.py:104-106
#   row 6: micropayments.py:101-106
#   row 7: micropayments.py:94-98
#   row 8: micropayments.py:104-106
#   row 9: micropayments.py:49-65
#   row 10: micropayments.py:130-137
#   row 11: micropayments.py:114-139
#   row 12: micropayments.py:115-117
#   row 13: micropayments.py:115-117
#   row 14: micropayments.py:118-120
#   row 15: micropayments.py:118-120
#   row 16: micropayments.py:123-127
#   row 17: micropayments.py:125
#   row 18: micropayments.py:167-173
#   row 19: micropayments.py:159-161
#   row 20: micropayments.py:153-157
#   row 21: micropayments.py:155
#   row 22: micropayments.py:149-151
#   row 23: micropayments.py:149-151
#   row 24: micropayments.py:167-173
#   row 25: micropayments.py:114-173
#   row 26: micropayments.py:125
#   row 27: micropayments.py:128-129
#   row 28: micropayments.py:153-157
#   row 29: micropayments.py:153-157
#   row 30: micropayments.py:73
#   row 31: micropayments.py:96
#   row 32: micropayments.py:96
#   row 33: micropayments.py:125
#   row 34: micropayments.py:125
#   row 35: micropayments.py:130-135
#   row 36: micropayments.py:153-157
#   row 37: micropayments.py:153-157
#!/usr/bin/env python3
"""Battery CU-106 micropayments (Wave 3d-2 open-world re-expression).

Oracle: pinned original micropayments.py @ 870817746f, validator(context)
(:68-176): spending only (:73), the channel datum of the own spent UTxO
(:74-76), redeemer Micropayments(payments) or TearDown (:49-65). TearDown
(:85-106): either party signs and each party's outputs sum to at least
their datum balance. Micropayments (:108-173): payments fold in order,
each with nonce > the running nonce, a positive amount and an ed25519
signature over str(amount) + str(nonce) by the paying party's datum key
(the datum field `pubkeyhash_*` is passed to verify_ed25519_signature as
the verification key, :123-135), then the first output at the own address
must keep every locked token (:153-157) and carry an inline datum equal to
the folded state (:158-173).

Fixtures: Micropayments rows use real Ed25519 keys (raw 32-byte public
keys stored in the datum fields, as the source uses them) with signatures
made by the `cryptography` library; TearDown rows use 28-byte key hashes.
The verdict of a signature row is the verdict of the signature itself.
The artifact states the whole Micropayments fold: nonce and amount gates,
the Ed25519 check over the decimal text (rendered branch-free to 40 digits
plus a sign), the balance fold, the first output at the own address keeping
every locked (policy, token) quantity, and inline datum equality. An amount
or nonce of 41 or more digits rejects (stated bound, not row-tested).
Disclosed rows: none.
"""
import json
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
from cryptography.hazmat.primitives.asymmetric.ed25519 import Ed25519PrivateKey
from cryptography.hazmat.primitives import serialization
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-106-opshin-example-micropayments"
TAG = "cu106"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

SCRIPT = bytes.fromhex("60" * 28)
TXID = bytes.fromhex("60" * 32)
STRANGER = bytes.fromhex("99" * 28)
TOKEN_POLICY = bytes.fromhex("77" * 28)
MINTING = C.minting_script_info(SCRIPT)


def keypair(seed_byte):
    sk = Ed25519PrivateKey.from_private_bytes(bytes([seed_byte]) * 32)
    vk = sk.public_key().public_bytes(serialization.Encoding.Raw, serialization.PublicFormat.Raw)
    return sk, vk


SK_A, VK_A = keypair(1)
SK_B, VK_B = keypair(2)
PKH_A = bytes.fromhex("a1" * 28)
PKH_B = bytes.fromhex("b2" * 28)


def addr():
    return C.Constr(0, (C.Constr(1, (C.b(SCRIPT),)), C.nothing()))


def value(lovelace, token_qty=0):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    if token_qty:
        pairs.append((C.b(TOKEN_POLICY), C.Map(((C.b(b"tok"), C.i(token_qty)),))))
    return C.Map(tuple(pairs))


def chan(ba, ka, bb, kb, nonce):
    return C.Constr(0, (C.i(ba), C.b(ka), C.i(bb), C.b(kb), C.i(nonce)))


def out(dat, lovelace=1500, token_qty=0, kind="inline", address=None):
    if dat is None:
        od = C.Constr(0, ())
    elif kind == "hash":
        od = C.Constr(1, (C.b(bytes(32)),))
    else:
        od = C.Constr(2, (dat,))
    return C.Constr(0, (address if address is not None else addr(), value(lovelace, token_qty), od, C.nothing()))


def sctx(redeemer, dat, outputs, signers=(), purpose=None, own_token=0):
    own = C.Constr(0, (C.tx_out_ref(TXID, 0), out(dat, 1500, own_token)))
    info = C.tx_info(inputs=[own], outputs=list(outputs), signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, dat)
    return C.script_context(info, redeemer, si)


def sign(sk, amount, nonce):
    return sk.sign((str(amount) + str(nonce)).encode())


def pay_a(amount, nonce, sk=SK_A, signed_amount=None):
    return C.Constr(0, (C.i(amount), C.i(nonce), C.b(sign(sk, signed_amount if signed_amount is not None else amount, nonce))))


def pay_b(amount, nonce, sk=SK_B):
    return C.Constr(1, (C.i(amount), C.i(nonce), C.b(sign(sk, amount, nonce))))


def micro(*payments):
    return C.Constr(0, (C.List(tuple(payments)),))


TEAR = C.Constr(1, ())
# Teardown fixtures: 28-byte key hashes in the datum.
T_D = chan(600, PKH_A, 400, PKH_B, 3)
PAYS = lambda a, b: [C.tx_out(PKH_A, a), C.tx_out(PKH_B, b)]
# Micropayment fixtures: raw Ed25519 verification keys in the datum.
M_D = chan(1000, VK_A, 500, VK_B, 5)
NEXT = lambda ba, bb, n, **kw: out(chan(ba, VK_A, bb, VK_B, n), **kw)

cases = [
    ("teardown: alice signs, both paid their balance", sctx(TEAR, T_D, PAYS(600, 400), signers=[PKH_A]), T_D, TEAR, "accept", "accept"),  # micropayments.py:14-21 PaymentChannel decodes, :85-106 teardown holds
    ("teardown: bob signs, both paid", sctx(TEAR, T_D, PAYS(600, 400), signers=[PKH_B]), T_D, TEAR, "accept", "accept"),  # micropayments.py:87-90 either party may sign
    ("teardown: a stranger signs", sctx(TEAR, T_D, PAYS(600, 400), signers=[STRANGER]), T_D, TEAR, "reject", "reject"),  # micropayments.py:87-90 neither party signed
    ("teardown: alice underpaid by one", sctx(TEAR, T_D, PAYS(599, 400), signers=[PKH_A]), T_D, TEAR, "reject", "reject"),  # micropayments.py:101-103 alice must receive her balance
    ("teardown: bob underpaid by one", sctx(TEAR, T_D, PAYS(600, 399), signers=[PKH_A]), T_D, TEAR, "reject", "reject"),  # micropayments.py:104-106 bob must receive his balance
    ("teardown: both overpaid", sctx(TEAR, T_D, PAYS(700, 450), signers=[PKH_A]), T_D, TEAR, "accept", "accept"),  # micropayments.py:101-106 at least the balance
    ("teardown: alice paid in two outputs", sctx(TEAR, T_D, [C.tx_out(PKH_A, 250), C.tx_out(PKH_A, 350), C.tx_out(PKH_B, 400)], signers=[PKH_A]), T_D, TEAR, "accept", "accept"),  # micropayments.py:94-98 amounts accumulate over outputs
    ("teardown: nobody pays bob", sctx(TEAR, T_D, [C.tx_out(PKH_A, 600)], signers=[PKH_A]), T_D, TEAR, "reject", "reject"),  # micropayments.py:104-106 amount_bob = 0
    ("micropayment: one signed alice payment", sctx(micro(pay_a(100, 6)), M_D, [NEXT(900, 600, 6)]), M_D, micro(pay_a(100, 6)), "accept", "accept"),  # micropayments.py:49-65 Micropayments decodes, :114-129 alice pays bob, :167-173 state matches
    ("micropayment: one signed bob payment", sctx(micro(pay_b(50, 6)), M_D, [NEXT(1050, 450, 6)]), M_D, micro(pay_b(50, 6)), "accept", "accept"),  # micropayments.py:130-137 bob pays alice
    ("micropayment: three payments in sequence", sctx(micro(pay_a(100, 6), pay_b(30, 7), pay_a(20, 8)), M_D, [NEXT(910, 590, 8)]), M_D, micro(pay_a(100, 6), pay_b(30, 7), pay_a(20, 8)), "accept", "accept"),  # micropayments.py:114-139 folded in order
    ("micropayment: nonce equal to the datum nonce", sctx(micro(pay_a(100, 5)), M_D, [NEXT(900, 600, 5)]), M_D, micro(pay_a(100, 5)), "reject", "reject"),  # micropayments.py:115-117 replay detected
    ("micropayment: nonce repeated in the sequence", sctx(micro(pay_a(100, 6), pay_b(30, 6)), M_D, [NEXT(930, 570, 6)]), M_D, micro(pay_a(100, 6), pay_b(30, 6)), "reject", "reject"),  # micropayments.py:115-117 nonce must increase
    ("micropayment: amount zero", sctx(micro(pay_a(0, 6)), M_D, [NEXT(1000, 500, 6)]), M_D, micro(pay_a(0, 6)), "reject", "reject"),  # micropayments.py:118-120 amount must be positive
    ("micropayment: negative amount", sctx(micro(pay_a(-5, 6)), M_D, [NEXT(1005, 495, 6)]), M_D, micro(pay_a(-5, 6)), "reject", "reject"),  # micropayments.py:118-120 amount must be positive
    ("micropayment: alice payment signed by bob", sctx(micro(pay_a(100, 6, sk=SK_B)), M_D, [NEXT(900, 600, 6)]), M_D, micro(pay_a(100, 6, sk=SK_B)), "reject", "reject"),  # micropayments.py:123-127 invalid signature of Alice
    ("micropayment: signature over another amount", sctx(micro(pay_a(100, 6, signed_amount=101)), M_D, [NEXT(900, 600, 6)]), M_D, micro(pay_a(100, 6, signed_amount=101)), "reject", "reject"),  # micropayments.py:125 message is str(amount) + str(nonce)
    ("micropayment: wrong balances in the continuation", sctx(micro(pay_a(100, 6)), M_D, [NEXT(901, 600, 6)]), M_D, micro(pay_a(100, 6)), "reject", "reject"),  # micropayments.py:167-173 state must equal the fold
    ("micropayment: continuation datum is a hash", sctx(micro(pay_a(100, 6)), M_D, [NEXT(900, 600, 6, kind="hash")]), M_D, micro(pay_a(100, 6)), "reject", "reject"),  # micropayments.py:159-161 must inline the datum
    ("micropayment: continuation lovelace decreased", sctx(micro(pay_a(100, 6)), M_D, [NEXT(900, 600, 6, lovelace=1499)]), M_D, micro(pay_a(100, 6)), "reject", "reject"),  # micropayments.py:153-157 locked value must not decrease
    ("micropayment: continuation lovelace increased", sctx(micro(pay_a(100, 6)), M_D, [NEXT(900, 600, 6, lovelace=1600)]), M_D, micro(pay_a(100, 6)), "accept", "accept"),  # micropayments.py:155 only a decrease fails
    ("micropayment: no continuation output", sctx(micro(pay_a(100, 6)), M_D, [C.tx_out(STRANGER, 1500)]), M_D, micro(pay_a(100, 6)), "reject", "reject"),  # micropayments.py:149-151 [0] of an empty list
    ("micropayment: first output at the address is wrong", sctx(micro(pay_a(100, 6)), M_D, [NEXT(1000, 500, 5), NEXT(900, 600, 6)]), M_D, micro(pay_a(100, 6)), "reject", "reject"),  # micropayments.py:149-151 the first matching output is used
    ("micropayment: continuation nonce not updated", sctx(micro(pay_a(100, 6)), M_D, [NEXT(900, 600, 5)]), M_D, micro(pay_a(100, 6)), "reject", "reject"),  # micropayments.py:167-173 nonce is the last payment's
    ("micropayment: empty payment list, state unchanged", sctx(micro(), M_D, [NEXT(1000, 500, 5)]), M_D, micro(), "accept", "accept"),  # micropayments.py:114-173 the fold over no payments keeps the state
    ("micropayment: nonce with seven digits", sctx(micro(pay_a(100, 1000000)), M_D, [NEXT(900, 600, 1000000)]), M_D, micro(pay_a(100, 1000000)), "accept", "accept"),  # micropayments.py:125 str(amount) + str(nonce)
    ("micropayment: amount 10^12, balance goes negative", sctx(micro(pay_a(10**12, 6)), M_D, [NEXT(1000 - 10**12, 500 + 10**12, 6)]), M_D, micro(pay_a(10**12, 6)), "accept", "accept"),  # micropayments.py:128-129 no balance floor
    ("micropayment: locked token missing from the continuation", sctx(micro(pay_a(100, 6)), M_D, [NEXT(900, 600, 6)], own_token=5), M_D, micro(pay_a(100, 6)), "reject", "reject"),  # micropayments.py:153-157 cont_tx_out.value[pid][tokenname] fails for a token the continuation lacks; the artifact compares lovelace only
    ("micropayment: locked token kept", sctx(micro(pay_a(100, 6)), M_D, [NEXT(900, 600, 6, token_qty=5)], own_token=5), M_D, micro(pay_a(100, 6)), "accept", "accept"),  # micropayments.py:153-157 token quantity not decreased
    ("minting purpose", sctx(TEAR, None, PAYS(600, 400), signers=[PKH_A], purpose=MINTING), None, TEAR, "reject", "reject"),  # micropayments.py:73 can only spend from the contract
    ("teardown: party paid through a script-credential output with the party's hash", sctx(TEAR, T_D, [out(None, 600, address=C.Constr(0, (C.Constr(1, (C.b(PKH_A),)), C.nothing()))), C.tx_out(PKH_B, 400)], signers=[PKH_A]), T_D, TEAR, "accept", "accept"),  # micropayments.py:96 the credential hash is compared whatever the credential kind
    ("teardown: both parties share one key hash, bob's share paid to it", sctx(TEAR, chan(600, PKH_A, 400, PKH_A, 3), [C.tx_out(PKH_A, 1000)], signers=[PKH_A]), chan(600, PKH_A, 400, PKH_A, 3), TEAR, "reject", "reject"),  # micropayments.py:95-100 if/elif credits every output to alice, bob receives 0
    ("micropayment: negative datum nonce, signed text str(amount)+str(nonce) carries a minus", sctx(micro(pay_a(100, -3)), chan(1000, VK_A, 500, VK_B, -5), [out(chan(900, VK_A, 600, VK_B, -3))]), chan(1000, VK_A, 500, VK_B, -5), micro(pay_a(100, -3)), "accept", "accept"),  # micropayments.py:125 str(-3) is "-3"
    ("micropayment: amount of 31 digits", sctx(micro(pay_a(10**30, 6)), M_D, [NEXT(1000 - 10**30, 500 + 10**30, 6)]), M_D, micro(pay_a(10**30, 6)), "accept", "accept"),  # micropayments.py:125 arbitrary-size str(amount)
    ("micropayment: bob payment signed by alice's key", sctx(micro(pay_b(50, 6, sk=SK_A)), M_D, [NEXT(1050, 450, 6)]), M_D, micro(pay_b(50, 6, sk=SK_A)), "reject", "reject"),  # micropayments.py:130-135 Bob's datum key verifies bob's payment
    ("micropayment: locked token quantity decreased", sctx(micro(pay_a(100, 6)), M_D, [NEXT(900, 600, 6, token_qty=4)], own_token=5), M_D, micro(pay_a(100, 6)), "reject", "reject"),  # micropayments.py:153-157 amount <= cont value fails
    ("micropayment: locked token quantity increased", sctx(micro(pay_a(100, 6)), M_D, [NEXT(900, 600, 6, token_qty=9)], own_token=5), M_D, micro(pay_a(100, 6)), "accept", "accept"),  # micropayments.py:153-157 only a decrease fails
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
