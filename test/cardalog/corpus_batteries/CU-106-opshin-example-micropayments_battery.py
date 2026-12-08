# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-106-opshin-example-micropayments
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/micropayments.py
#   fetched blob sha: 6129882ec5e15810ca2c10dfd35ac1d93610aa5f (origin: github; bytes fetched at the pinned commit)
#   source sha256: 907fc4eaa2c6dddf2410822436b8d069106fa9253521dd06b191fe59a39983e3 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no parameters; parties ride the spent datum).
# SOURCE COPY: repo artifact (v0.2.0 open-world: both legs over user `:- data` types
# payment_channel/5, payment and channel_action; TearDown sums every output, Micropayments
# folds the payment list: nonces, ed25519 over str(amount)+str(nonce), balances, continuation).
# WIRE SHAPE (verified row-by-row against the fetched original micropayments.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: PaymentChannel(balance_alice, pubkeyhash_alice, balance_bob, pubkeyhash_bob, nonce) (micropayments.py:14-21, CONSTR_ID 0)
#   redeemer: ChannelAction = Micropayments{payments} = Constr 0 [list] (micropayments.py:50-53) | TearDown = Constr 1 [] (micropayments.py:58-61)
#   validator core: TearDown -> either party signs AND each party's outputs cover its datum balance (micropayments.py:85-107); Micropayments -> per-payment fold with nonce/signature/balance checks (micropayments.py:110-173)
# WIRE-DATUM: Constr(tags=0;arity=5) @ micropayments.py:14-21
# WIRE-REDEEMER: Constr(tags=0;arity=1) | Constr(tags=1;arity=0) @ micropayments.py:50-61
#   row 1: micropayments.py:85-107 (TearDown, alice signs, floors met: both ACCEPT)
#   row 2: micropayments.py:85-107 (TearDown, bob signs, floors met: both ACCEPT)
#   row 3: micropayments.py:87-90 (TearDown, nobody signs: both REJECT)
#   row 4: micropayments.py:91-106 (TearDown, floors missing: both REJECT)
#   row 5: micropayments.py:114-139 (Micropayments, 28-byte key hash used as verification key: ed25519 verification fails: both REJECT)
#   row 6: micropayments.py:73 (non-spending purpose: both REJECT)
#   row 7: micropayments.py:94-100 (TearDown, alice paid by two outputs summing to the balance: both ACCEPT)
#   row 8: micropayments.py:101-103 (TearDown, alice short by one lovelace: both REJECT)
#   row 9: micropayments.py:104-106 (TearDown, bob short by one lovelace: both REJECT)
#   row 10: micropayments.py:97-100 (TearDown, shared key hash, balance_bob 0: all pay-outs credit alice: both ACCEPT)
#   row 11: micropayments.py:97-106 (TearDown, shared key hash, balance_bob positive: both REJECT)
#   row 12: micropayments.py:96-98 (TearDown, alice paid at a script credential carrying her hash: both ACCEPT)
#   row 13: micropayments.py:114-173 (Micropayments, one valid alice payment: both ACCEPT)
#   row 14: micropayments.py:114-173 (Micropayments, one valid bob payment: both ACCEPT)
#   row 15: micropayments.py:114-173 (Micropayments, valid alice then bob batch: both ACCEPT)
#   row 16: micropayments.py:110-173 (Micropayments, empty batch, datum unchanged: both ACCEPT)
#   row 17: micropayments.py:122-127 (Micropayments, alice payment signed with bob's key: both REJECT)
#   row 18: micropayments.py:123-127 (Micropayments, signature over another nonce: both REJECT)
#   row 19: micropayments.py:115-117 (Micropayments, nonce equals the datum nonce: both REJECT)
#   row 20: micropayments.py:115-117 (Micropayments, nonce below the datum nonce: both REJECT)
#   row 21: micropayments.py:115-117 (Micropayments, second nonce equals the first: both REJECT)
#   row 22: micropayments.py:118-120 (Micropayments, amount zero: both REJECT)
#   row 23: micropayments.py:118-120 (Micropayments, negative amount: both REJECT)
#   row 24: micropayments.py:166-173 (Micropayments, continuation balances not updated: both REJECT)
#   row 25: micropayments.py:166-173 (Micropayments, continuation nonce not updated: both REJECT)
#   row 26: micropayments.py:158-161 (Micropayments, continuation without inline datum: both REJECT)
#   row 27: micropayments.py:153-157 (Micropayments, continuation value below the spent value: both REJECT)
#   row 28: micropayments.py:153-157 (Micropayments, continuation holds extra tokens: both ACCEPT)
#   row 29: micropayments.py:153-157 (Micropayments, spent token missing from the continuation: both REJECT)
#   row 30: micropayments.py:149-151 (Micropayments, first output at the own address is stale, a second is correct: both REJECT)
#   row 31: micropayments.py:149-151 (Micropayments, first output at the own address is correct, a second is junk: both ACCEPT)
#   row 32: micropayments.py:149-151 (Micropayments, no output at the own address: both REJECT)
#   row 33: micropayments.py:122-129 (Micropayments, valid batch then a bad signature: both REJECT)
#   row 34: micropayments.py:71 (Micropayments, a payment list element of an unknown constructor: check_integrity fails: both REJECT)
#   row 35: micropayments.py:115-129 (Micropayments, decimal rendering: amount 10, nonce 100, amount 1000000, nonce 12345: both ACCEPT)
#   row 36: micropayments.py:115-129 (Micropayments, datum nonce -1 and payment nonce 0 (str '0'): both ACCEPT)
#   row 37: micropayments.py:115-129 (Micropayments, amount 10**20-1 (twenty digits): both ACCEPT)
#   row 38: micropayments.py:115-129 (Micropayments, amount 10**20, twenty-one digits: both ACCEPT)
#   row 39: micropayments.py:115-129 (Micropayments, negative nonce -3 over datum nonce -5, signed over '100-3': both ACCEPT)
#   row 40: micropayments.py:115-129 (Micropayments, amount 10**39, forty digits: both ACCEPT)
#   row 41: micropayments.py:115-129 (Micropayments, negative 30-digit nonce: both ACCEPT)
#!/usr/bin/env python3
"""Battery CU-106-opshin-example-micropayments (FAITHFUL; decimal rendering to 40 digits).

Oracle: pinned original examples/smart_contracts/micropayments.py @ 8708177
(fetched 907fc4ea... bytes). TearDown accepts iff either party signed and the
lovelace paid by all outputs to each party's credential hash covers its datum
balance, an output at alice's hash counting for alice only (:85-107).
Micropayments (:108-173): the payment list is folded (nonce above the
previous one, positive amount, ed25519 by the paying party over
str(amount)+str(nonce), balances), the continuation is the FIRST output at the
spent input's address, no token of the spent input decreases, and its inline
datum equals the updated PaymentChannel. Valid signatures come from pynacl.
The artifact renders both legs; the decimal rendering of amount and nonce
(dec_signed/2) covers any sign and magnitude below 10^40 (rows 38-41 pin
10**20, a negative nonce, a 39-digit amount and a negative 30-digit nonce).
Beyond 10^40 the artifact rejects where the unbounded source integer would
verify; that fail-closed bound is outside the battery and disclosed in the
ledger note. Rows 38 and 39 were the Wave 3d-2 disclosed rows.
41 rows, dflt/-O1 agree. Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
import nacl.signing
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-106-opshin-example-micropayments"
TAG = "cu106"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

ALICE = bytes.fromhex("2a" * 28)
BOB = bytes.fromhex("2b" * 28)
TXID = bytes.fromhex("aa" * 32)
BAL_A = 3_000_000
BAL_B = 2_000_000
NONCE = 7
SK_A = nacl.signing.SigningKey(bytes.fromhex("a1" * 32))
SK_B = nacl.signing.SigningKey(bytes.fromhex("b2" * 32))
VK_A = bytes(SK_A.verify_key)
VK_B = bytes(SK_B.verify_key)
SCRIPT_H = bytes.fromhex("5c" * 28)
OWN_ADDR = C.Constr(0, (C.Constr(1, (C.b(SCRIPT_H),)), C.nothing()))
TOKEN = (bytes.fromhex("77" * 28), b"TOK", 5)


def channel(bal_a=BAL_A, a=ALICE, bal_b=BAL_B, b=BOB, nonce=NONCE):
    return C.Constr(0, (C.i(bal_a), C.b(a), C.i(bal_b), C.b(b), C.i(nonce)))


TEARDOWN = C.Constr(1, ())
MICRO = C.Constr(0, (C.List((C.Constr(0, (C.i(100), C.i(NONCE + 1), C.b(b"s"))),)),))
DAT = channel()
MINT = C.minting_script_info(bytes([5]) * 28)


def inline_input(pkh, datum_obj):
    addr = C.ledger_address(pkh)
    out = C.Constr(0, (addr, C.ada_value(BAL_A + BAL_B), C.Constr(2, (datum_obj,)), C.nothing()))
    return C.Constr(0, (C.tx_out_ref(TXID, 0), out))


def ctx(signers, inputs, outputs, redeemer, datum_obj=DAT, purpose=None):
    info = C.tx_info(inputs=inputs, outputs=outputs,
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum_obj)
    return C.script_context(info, redeemer, si)


FULL_INPUTS = [inline_input(ALICE, DAT)]
FULL_OUTPUTS = [C.tx_out(ALICE, BAL_A), C.tx_out(BOB, BAL_B)]
SCRIPT_PAYEE = C.Constr(0, (C.Constr(0, (C.Constr(1, (C.b(ALICE),)), C.nothing())),
                            C.ada_value(BAL_A), C.Constr(0, ()), C.nothing()))


# ---- Micropayments fixtures -------------------------------------------------
CH = channel(a=VK_A, b=VK_B)
TOTAL = BAL_A + BAL_B


def value(lovelace, extra=None):
    entries = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    if extra:
        entries.append((C.b(extra[0]), C.Map(((C.b(extra[1]), C.i(extra[2])),))))
    return C.Map(tuple(entries))


def own_in(datum, extra=None):
    out = C.Constr(0, (OWN_ADDR, value(TOTAL, extra), C.Constr(2, (datum,)), C.nothing()))
    return C.Constr(0, (C.tx_out_ref(TXID, 0), out))


def cont(datum, lovelace=TOTAL, extra=None, inline=True):
    d = C.Constr(2, (datum,)) if inline else C.Constr(0, ())
    return C.Constr(0, (OWN_ADDR, value(lovelace, extra), d, C.nothing()))


def sig(sk, amount, nonce, msg=None):
    m = msg if msg is not None else (str(amount) + str(nonce)).encode()
    return sk.sign(m).signature


def pay_a(amount, nonce, sk=SK_A, msg=None):
    return C.Constr(0, (C.i(amount), C.i(nonce), C.b(sig(sk, amount, nonce, msg))))


def pay_b(amount, nonce, sk=SK_B, msg=None):
    return C.Constr(1, (C.i(amount), C.i(nonce), C.b(sig(sk, amount, nonce, msg))))


def micro(*payments):
    return C.Constr(0, (C.List(tuple(payments)),))


def state(da=0, db=0, nonce=NONCE, base=CH):
    f = base.fields
    return channel(f[0].value + da, f[1].value, f[2].value + db, f[3].value, nonce)


def mrow(name, redeemer, outputs, orig, art=None, datum=CH, extra=None):
    c = ctx([], [own_in(datum, extra)], outputs, redeemer, datum_obj=datum)
    return (name, c, datum, redeemer, orig, art or orig)


A100 = state(-100, 100, 8)
GOOD = lambda r, d: mrow


def good_cont(d, **kw):
    return [cont(d, **kw)]


cases = [
    ("teardown alice floors met (source ACCEPT)", ctx([ALICE], FULL_INPUTS, FULL_OUTPUTS, TEARDOWN), DAT, TEARDOWN, "accept", "accept"),  # micropayments.py:85-107
    ("teardown bob floors met (source ACCEPT)", ctx([BOB], FULL_INPUTS, FULL_OUTPUTS, TEARDOWN), DAT, TEARDOWN, "accept", "accept"),  # micropayments.py:85-107
    ("teardown nobody signs (source REJECT)", ctx([], FULL_INPUTS, FULL_OUTPUTS, TEARDOWN), DAT, TEARDOWN, "reject", "reject"),  # micropayments.py:87-90
    ("teardown floors missing (source REJECT)", ctx([ALICE], FULL_INPUTS, [], TEARDOWN), DAT, TEARDOWN, "reject", "reject"),  # micropayments.py:91-106
    ("micropayments with a 28-byte key hash as verification key (source REJECT)", ctx([ALICE], FULL_INPUTS, FULL_OUTPUTS, MICRO), DAT, MICRO, "reject", "reject"),  # micropayments.py:114-139
    ("non-spending purpose (source REJECT)", ctx([ALICE], FULL_INPUTS, FULL_OUTPUTS, TEARDOWN, purpose=MINT), DAT, TEARDOWN, "reject", "reject"),  # micropayments.py:73
    ("teardown alice paid by two outputs summing to balance (source ACCEPT)", ctx([ALICE], FULL_INPUTS, [C.tx_out(ALICE, BAL_A - 1_000_000), C.tx_out(ALICE, 1_000_000), C.tx_out(BOB, BAL_B)], TEARDOWN), DAT, TEARDOWN, "accept", "accept"),  # micropayments.py:94-100
    ("teardown alice short by one lovelace (source REJECT)", ctx([ALICE], FULL_INPUTS, [C.tx_out(ALICE, BAL_A - 1), C.tx_out(BOB, BAL_B)], TEARDOWN), DAT, TEARDOWN, "reject", "reject"),  # micropayments.py:101-103
    ("teardown bob short by one lovelace (source REJECT)", ctx([ALICE], FULL_INPUTS, [C.tx_out(ALICE, BAL_A), C.tx_out(BOB, BAL_B - 1)], TEARDOWN), DAT, TEARDOWN, "reject", "reject"),  # micropayments.py:104-106
    ("shared key hash, balance_bob 0 (source ACCEPT)", ctx([ALICE], [inline_input(ALICE, channel(b=ALICE, bal_b=0))], [C.tx_out(ALICE, BAL_A)], TEARDOWN, datum_obj=channel(b=ALICE, bal_b=0)), channel(b=ALICE, bal_b=0), TEARDOWN, "accept", "accept"),  # micropayments.py:97-100
    ("shared key hash, balance_bob positive (source REJECT)", ctx([ALICE], [inline_input(ALICE, channel(b=ALICE))], [C.tx_out(ALICE, BAL_A + BAL_B)], TEARDOWN, datum_obj=channel(b=ALICE)), channel(b=ALICE), TEARDOWN, "reject", "reject"),  # micropayments.py:97-106
    ("teardown alice paid at a script credential carrying her hash (source ACCEPT)", ctx([ALICE], FULL_INPUTS, [SCRIPT_PAYEE, C.tx_out(BOB, BAL_B)], TEARDOWN), DAT, TEARDOWN, "accept", "accept"),  # micropayments.py:96-98
    mrow("one valid alice payment", micro(pay_a(100, 8)), good_cont(A100), "accept"),  # micropayments.py:114-173
    mrow("one valid bob payment", micro(pay_b(50, 8)), good_cont(state(50, -50, 8)), "accept"),  # micropayments.py:114-173
    mrow("valid alice then bob batch", micro(pay_a(100, 8), pay_b(30, 9)), good_cont(state(-70, 70, 9)), "accept"),  # micropayments.py:114-173
    mrow("empty batch datum unchanged", micro(), good_cont(CH), "accept"),  # micropayments.py:110-173
    mrow("alice payment signed with bob's key", micro(pay_a(100, 8, sk=SK_B)), good_cont(A100), "reject"),  # micropayments.py:122-127
    mrow("signature over another nonce", micro(pay_a(100, 8, msg=b"1007")), good_cont(A100), "reject"),  # micropayments.py:123-127
    mrow("nonce equals datum nonce", micro(pay_a(100, 7)), good_cont(state(-100, 100, 7)), "reject"),  # micropayments.py:115-117
    mrow("nonce below datum nonce", micro(pay_a(100, 6)), good_cont(state(-100, 100, 6)), "reject"),  # micropayments.py:115-117
    mrow("second nonce equals the first", micro(pay_a(100, 8), pay_b(30, 8)), good_cont(state(-70, 70, 8)), "reject"),  # micropayments.py:115-117
    mrow("amount zero", micro(pay_a(0, 8)), good_cont(state(0, 0, 8)), "reject"),  # micropayments.py:118-120
    mrow("negative amount", micro(pay_a(-5, 8)), good_cont(state(5, -5, 8)), "reject"),  # micropayments.py:118-120
    mrow("continuation balances not updated", micro(pay_a(100, 8)), good_cont(state(0, 0, 8)), "reject"),  # micropayments.py:166-173
    mrow("continuation nonce not updated", micro(pay_a(100, 8)), good_cont(state(-100, 100, 7)), "reject"),  # micropayments.py:166-173
    mrow("continuation without inline datum", micro(pay_a(100, 8)), [cont(A100, inline=False)], "reject"),  # micropayments.py:158-161
    mrow("continuation value below the spent value", micro(pay_a(100, 8)), good_cont(A100, lovelace=TOTAL - 1), "reject"),  # micropayments.py:153-157
    mrow("continuation holds extra tokens", micro(pay_a(100, 8)), good_cont(A100, extra=TOKEN), "accept"),  # micropayments.py:153-157
    mrow("spent token missing from the continuation", micro(pay_a(100, 8)), good_cont(A100), "reject", extra=TOKEN),  # micropayments.py:153-157
    mrow("first own-address output stale, second correct", micro(pay_a(100, 8)), [cont(CH), cont(A100)], "reject"),  # micropayments.py:149-151
    mrow("first own-address output correct, second junk", micro(pay_a(100, 8)), [cont(A100), cont(CH)], "accept"),  # micropayments.py:149-151
    mrow("no output at the own address", micro(pay_a(100, 8)), [], "reject"),  # micropayments.py:149-151
    mrow("valid payment then a bad signature", micro(pay_a(100, 8), pay_a(10, 9, sk=SK_B)), good_cont(state(-110, 110, 9)), "reject"),  # micropayments.py:122-129
    mrow("payment of an unknown constructor", C.Constr(0, (C.List((C.Constr(2, (C.i(1), C.i(2), C.b(b"x"))),)),)), good_cont(A100), "reject"),  # micropayments.py:71
    mrow("decimal rendering across digit counts", micro(pay_a(10, 100), pay_b(1000000, 12345)), good_cont(state(-10 + 1000000, 10 - 1000000, 12345)), "accept"),  # micropayments.py:115-129
    mrow("datum nonce -1 payment nonce 0", micro(pay_a(100, 0)), good_cont(state(-100, 100, 0, base=channel(a=VK_A, b=VK_B, nonce=-1))), "accept", datum=channel(a=VK_A, b=VK_B, nonce=-1)),  # micropayments.py:115-129
    mrow("amount 10**20-1", micro(pay_a(10**20 - 1, 8)), good_cont(state(-(10**20 - 1), 10**20 - 1, 8)), "accept"),  # micropayments.py:115-129
    mrow("amount 10**20", micro(pay_a(10**20, 8)), good_cont(state(-(10**20), 10**20, 8)), "accept"),  # micropayments.py:115-129
    mrow("negative nonce -3 over datum nonce -5", micro(pay_a(100, -3)), good_cont(state(-100, 100, -3, base=channel(a=VK_A, b=VK_B, nonce=-5))), "accept", datum=channel(a=VK_A, b=VK_B, nonce=-5)),  # micropayments.py:115-129
    mrow("amount 10**39 (forty digits)", micro(pay_a(10**39, 8)), good_cont(state(-(10**39), 10**39, 8)), "accept"),  # micropayments.py:115-129
    mrow("negative 30-digit nonce", micro(pay_a(100, -(10**29))), good_cont(state(-100, 100, -(10**29), base=channel(a=VK_A, b=VK_B, nonce=-(10**30)))), "accept", datum=channel(a=VK_A, b=VK_B, nonce=-(10**30))),  # micropayments.py:115-129
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
