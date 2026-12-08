# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-211-pebble-linear-vesting
#   original: HarmonicLabs/pebble @ 9f1ee2edb7d8a9e12093146bf0757118ac957ae1 : examples/linear-vesting/src/index.pebble
#   fetched blob sha: 9cf4c3670a4a445aee8d3d1eb65fbf02bd8cc27c (origin: github; bytes fetched at the pinned commit)
#   source sha256: 8e1eee768bf3e6b310112175d29cb132aa22ec96dd376c0d776d40593e5cabf5 (== SOURCE.md / .abas header)
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: index.pebble:34-39 KIND Constr 0 [beneficiary: PubKeyHash, start: Int, end: Int, total: Int, claimed: Int] (state Vesting)
#   redeemer: index.pebble:42-103 KIND spend claim(amount: int) = Constr 0 [amount] (the only endpoint)
# WIRE-DATUM: Constr(tags=0;arity=5)|Constr(tags=0;arity=1)|int|none @ index.pebble:34-39
# WIRE-REDEEMER: Constr(tags=0|1;arity=0|1)|int @ index.pebble:42
#   row 1: index.pebble:45-61
#   row 2: index.pebble:61
#   row 3: index.pebble:61
#   row 4: index.pebble:57-58
#   row 5: index.pebble:57-58
#   row 6: index.pebble:57-58
#   row 7: index.pebble:56-57
#   row 8: index.pebble:56-57
#   row 9: index.pebble:52
#   row 10: index.pebble:52
#   row 11: index.pebble:52
#   row 12: index.pebble:52-57
#   row 13: index.pebble:45
#   row 14: index.pebble:45
#   row 15: index.pebble:45
#   row 16: index.pebble:46
#   row 17: index.pebble:46
#   row 18: index.pebble:61
#   row 19: index.pebble:61
#   row 20: index.pebble:59
#   row 21: index.pebble:59-61
#   row 22: index.pebble:61
#   row 23: index.pebble:81-98
#   row 24: index.pebble:82
#   row 25: index.pebble:83
#   row 26: index.pebble:83
#   row 27: index.pebble:98
#   row 28: index.pebble:98
#   row 29: index.pebble:94
#   row 30: index.pebble:95
#   row 31: index.pebble:96
#   row 32: index.pebble:97
#   row 33: index.pebble:85
#   row 34: index.pebble:85
#   row 35: index.pebble:101
#   row 36: index.pebble:101
#   row 37: index.pebble:82
#   row 38: index.pebble:101
#   row 39: index.pebble:82
#   row 40: index.pebble:73
#   row 41: index.pebble:68-73
#   row 42: index.pebble:73
#   row 43: index.pebble:73
#   row 44: index.pebble:42
#   row 45: index.pebble:42
#   row 46: index.pebble:42
#   row 47: index.pebble:34-39
#   row 48: index.pebble:34-39
#   row 49: index.pebble:43
#   row 50: index.pebble:32-104
#!/usr/bin/env python3
"""Battery CU-211 Pebble linear vesting (Wave 3d-3 open-world re-expression).

Oracle: pinned examples/linear-vesting/src/index.pebble @ 9f1ee2ed. The
datum is the state Vesting = Constr 0 [beneficiary, start, end, total,
claimed] (index.pebble:34-39) and the single endpoint claim(amount) is
the redeemer Constr 0 [amount] (index.pebble:42). claim
(index.pebble:42-103): the beneficiary signs (:45), amount > 0 (:46),
the validity interval has a Finite lower bound read raw (:52); vested(t)
is 0 up to start, total from end on, and total * elapsed / duration with
truncating integer division between (:55-59); amount <= vested - claimed
(:61); the spent input is found by the spent out-ref (:64), exactly one
input carries its payment credential (:72-73); when remaining = locked
lovelace - amount is positive (:75,81), exactly one output carries the
whole own address (:82,101) with >= remaining lovelace (:83) and an
inline datum with the schedule unchanged and claimed + amount (:85-98),
else nothing further is required.

The artifact (open-world AdaBasic SPENDING validator) decodes the datum
and the redeemer as typed Constr records, reads the raw lower bound,
finds the own input by out-ref, counts script inputs by the own script
hash and the continuation by whole-address Data equality.

Dual-verdict rows: each row carries the ORIGINAL's verdict (one
index.pebble cite per row) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.
Off-battery (never labelled with an unverified verdict): trailing extra
datum or redeemer fields, a negative total (floor versus truncating
division), a spend whose own input is absent from the input list.
"""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-211-pebble-linear-vesting"
TAG = "cu211"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
TXID = bytes([0x71]) * 32
TX2 = bytes([0x72]) * 32
SCRIPT = bytes([0x5C]) * 28
OTHER_SCRIPT = bytes([0x5D]) * 28
BEN = bytes([0xB1]) * 28
OTHER = bytes([0xB2]) * 28
STAKE = bytes([0x55]) * 28
START, END, TOTAL = 1000, 5000, 4_000_000


def pk(h):
    return C.Constr(0, (C.b(h),))


def sc(h):
    return C.Constr(1, (C.b(h),))


def addr(cred, stake=False):
    stk = (C.just(C.Constr(0, (pk(STAKE),))) if stake else C.nothing())
    return C.Constr(0, (cred, stk))


def txout(a, lovelace, datum=None):
    return C.Constr(0, (a, C.ada_value(lovelace),
                        C.Constr(0, ()) if datum is None else datum,
                        C.nothing()))


def inline(d):
    return C.Constr(2, (d,))


def vest(claimed=0, total=TOTAL, start=START, end=END, ben=BEN):
    return C.Constr(0, (C.b(ben), C.i(start), C.i(end), C.i(total), C.i(claimed)))


def red(amount):
    return C.Constr(0, (C.i(amount),))


def own_in(lovelace=TOTAL, d=None, stake=False, txid=TXID):
    return C.Constr(0, (C.tx_out_ref(txid, 0),
                        txout(addr(sc(SCRIPT), stake), lovelace,
                              inline(vest() if d is None else d))))


def cont(lovelace, claimed, stake=False, total=TOTAL, start=START, end=END,
         ben=BEN, datum="inline"):
    if datum == "inline":
        dat = inline(vest(claimed, total, start, end, ben))
    elif datum == "hash":
        dat = C.Constr(1, (C.b(bytes([0xAB]) * 32),))
    else:
        dat = C.Constr(0, ())
    return txout(addr(sc(SCRIPT), stake), lovelace, dat)


def wallet(lovelace=1_000_000, who=BEN):
    return txout(addr(pk(who)), lovelace)


def validity(lower, closed=True):
    if lower is None:
        lo = C.bound(C.Constr(0, ()), True)
    elif lower == "pos":
        lo = C.bound(C.pos_inf(), True)
    else:
        lo = C.bound(C.finite(lower), closed)
    return C.Constr(0, (lo, C.bound(C.pos_inf(), True)))


def ctx(red_, dat, outputs, lower=3000, signers=(BEN,), inputs=None,
        closed=True, purpose=None):
    ins = [own_in()] if inputs is None else inputs
    info = C.tx_info(inputs=ins, outputs=list(outputs),
                     signatories=list(signers),
                     validity=validity(lower, closed))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, dat)
    return C.script_context(info, red_, si)


D0 = vest()
R1 = red(1_000_000)
OK_OUT = [cont(3_000_000, 1_000_000), wallet()]
cases = [
    ("acc-claim-partial-continuation", ctx(R1, D0, OK_OUT), D0, R1, "accept", "accept"),  # index.pebble:45-61,81-98 beneficiary signs, amount 1000000 > 0, raw lower 3000 gives vested 4000000*2000/4000 = 2000000 >= amount + claimed 0, one own input, remaining 3000000 so one output at the own address pays >= remaining with claimed advanced
    ("acc-claim-exactly-vested", ctx(red(2_000_000), D0, [cont(2_000_000, 2_000_000), wallet(2_000_000)]), D0, red(2_000_000), "accept", "accept"),  # index.pebble:61 amount 2000000 equals vested - claimed, continuation remaining 2000000 with claimed 2000000
    ("rej-claim-one-over-vested", ctx(red(2_000_001), D0, [cont(1_999_999, 2_000_001), wallet(2_000_001)]), D0, red(2_000_001), "reject", "reject"),  # index.pebble:61 amount 2000001 > vested 2000000 - claimed 0
    ("acc-claim-after-end-full-consume", ctx(red(4_000_000), D0, [wallet(4_000_000)], lower=5000), D0, red(4_000_000), "accept", "accept"),  # index.pebble:57-58,81 raw lower 5000 >= end so vested = total 4000000, amount 4000000 = locked, remaining 0 so no continuation is required
    ("acc-claim-after-end-partial", ctx(red(1_500_000), D0, [cont(2_500_000, 1_500_000), wallet(1_500_000)], lower=6000), D0, red(1_500_000), "accept", "accept"),  # index.pebble:57-58,81-98 raw lower 6000 > end: vested = total, amount 1500000, remaining 2500000 continued with claimed 1500000
    ("rej-claim-after-end-over-total", ctx(red(4_000_001), D0, [wallet(4_000_001)], lower=6000), D0, red(4_000_001), "reject", "reject"),  # index.pebble:57-58,61 vested = total 4000000, amount 4000001 > vested
    ("rej-claim-at-start", ctx(red(1), D0, [cont(3_999_999, 1), wallet(1)], lower=1000), D0, red(1), "reject", "reject"),  # index.pebble:56-57,61 raw lower 1000 = start: elapsed 0 so vested 0, amount 1 > 0 - 0
    ("rej-claim-before-start", ctx(red(1), D0, [cont(3_999_999, 1), wallet(1)], lower=500), D0, red(1), "reject", "reject"),  # index.pebble:56-57,61 raw lower 500 < start: elapsed negative so vested 0, amount > 0
    ("rej-claim-unbounded-lower", ctx(R1, D0, OK_OUT, lower=None), D0, R1, "reject", "reject"),  # index.pebble:52 a -inf lower bound fails the Finite destructure
    ("rej-claim-posinf-lower", ctx(R1, D0, OK_OUT, lower="pos"), D0, R1, "reject", "reject"),  # index.pebble:52 a +inf lower bound fails the Finite destructure
    ("acc-claim-open-lower-bound", ctx(R1, D0, OK_OUT, closed=False), D0, R1, "accept", "accept"),  # index.pebble:52 the RAW Finite lower value 3000 is read, closure not consulted
    ("rej-claim-open-lower-at-start", ctx(red(1), D0, [cont(3_999_999, 1), wallet(1)], lower=1000, closed=False), D0, red(1), "reject", "reject"),  # index.pebble:52-57 raw lower 1000 (open) = start: elapsed 0, vested 0, the raw point is read, not point+1
    ("rej-claim-unsigned", ctx(R1, D0, OK_OUT, signers=()), D0, R1, "reject", "reject"),  # index.pebble:45 requiredSigners lacks the beneficiary
    ("rej-claim-wrong-signer", ctx(R1, D0, OK_OUT, signers=(OTHER,)), D0, R1, "reject", "reject"),  # index.pebble:45 a signature by a key other than the beneficiary
    ("acc-claim-beneficiary-among-signers", ctx(R1, D0, OK_OUT, signers=(OTHER, BEN)), D0, R1, "accept", "accept"),  # index.pebble:45 includes is membership
    ("rej-claim-zero-amount", ctx(red(0), D0, [cont(4_000_000, 0)]), D0, red(0), "reject", "reject"),  # index.pebble:46 assert amount > 0 fails for amount 0
    ("rej-claim-negative-amount", ctx(red(-5), D0, [cont(4_000_005, -5)]), D0, red(-5), "reject", "reject"),  # index.pebble:46 assert amount > 0 fails for amount -5
    ("acc-claim-with-claimed-carry", ctx(R1, vest(1_000_000), [cont(3_000_000, 2_000_000), wallet()]), vest(1_000_000), R1, "accept", "accept"),  # index.pebble:61,98 claimed 1000000 already taken: amount 1000000 <= vested 2000000 - 1000000, continuation claimed 1000000+1000000
    ("rej-claim-exceeds-after-claimed", ctx(red(600_000), vest(1_500_000), [cont(3_400_000, 2_100_000), wallet(600_000)]), vest(1_500_000), red(600_000), "reject", "reject"),  # index.pebble:61 claimed 1500000: amount 600000 > vested 2000000 - 1500000 = 500000
    ("acc-claim-truncated-vested-boundary", ctx(red(2_001_000), vest(0, total=4_000_001), [cont(2_000_001, 2_001_000, total=4_000_001), wallet(2_001_000)], lower=3001, inputs=[own_in(4_000_001, vest(0, total=4_000_001))]), vest(0, total=4_000_001), red(2_001_000), "accept", "accept"),  # index.pebble:59,61 total 4000001, raw lower 3001: vested = 4000001*2001/4000 truncates to 2001000, amount 2001000 is allowed
    ("rej-claim-one-above-truncated-vested", ctx(red(2_001_001), vest(0, total=4_000_001), [cont(2_000_000, 2_001_001, total=4_000_001), wallet(2_001_001)], lower=3001, inputs=[own_in(4_000_001, vest(0, total=4_000_001))]), vest(0, total=4_000_001), red(2_001_001), "reject", "reject"),  # index.pebble:59-61 total 4000001, raw lower 3001: vested truncates to 2001000, amount 2001001 > vested
    ("acc-claim-amount-exceeds-locked-no-continuation", ctx(red(5_000_000), vest(0, total=6_000_000), [wallet(4_000_000)], lower=6000), vest(0, total=6_000_000), red(5_000_000), "accept", "accept"),  # index.pebble:61,75,81 datum total 6000000, raw lower 6000: vested = total, amount 5000000 <= 6000000 although the own input locks only 4000000: remaining is negative so no continuation is required
    ("acc-claim-leaves-one-lovelace", ctx(red(3_999_999), D0, [cont(1, 3_999_999), wallet(3_999_999)], lower=6000), D0, red(3_999_999), "accept", "accept"),  # index.pebble:81-98 amount 3999999 after end, remaining 1 > 0: the continuation must hold >= 1 lovelace with claimed 3999999
    ("rej-continuation-missing", ctx(R1, D0, [wallet()]), D0, R1, "reject", "reject"),  # index.pebble:82 remaining 3000000 > 0 but no output at the own address: the Some destructure fails
    ("rej-continuation-underfunded", ctx(R1, D0, [cont(2_999_999, 1_000_000), wallet()]), D0, R1, "reject", "reject"),  # index.pebble:83 continuation holds 2999999 < remaining 3000000
    ("acc-continuation-overfunded", ctx(R1, D0, [cont(3_000_001, 1_000_000), wallet()]), D0, R1, "accept", "accept"),  # index.pebble:83 continuation holds 3000001 >= remaining
    ("rej-continuation-claimed-not-advanced", ctx(R1, D0, [cont(3_000_000, 0), wallet()]), D0, R1, "reject", "reject"),  # index.pebble:98 continuation claimed stays 0, source needs claimed + amount = 1000000
    ("rej-continuation-claimed-overadvanced", ctx(R1, D0, [cont(3_000_000, 1_000_001), wallet()]), D0, R1, "reject", "reject"),  # index.pebble:98 continuation claimed 1000001 != 0 + 1000000
    ("rej-continuation-beneficiary-changed", ctx(R1, D0, [cont(3_000_000, 1_000_000, ben=OTHER), wallet()]), D0, R1, "reject", "reject"),  # index.pebble:94 continuation beneficiary differs
    ("rej-continuation-start-changed", ctx(R1, D0, [cont(3_000_000, 1_000_000, start=999), wallet()]), D0, R1, "reject", "reject"),  # index.pebble:95 continuation start differs
    ("rej-continuation-end-changed", ctx(R1, D0, [cont(3_000_000, 1_000_000, end=5001), wallet()]), D0, R1, "reject", "reject"),  # index.pebble:96 continuation end differs
    ("rej-continuation-total-changed", ctx(R1, D0, [cont(3_000_000, 1_000_000, total=4_000_001), wallet()]), D0, R1, "reject", "reject"),  # index.pebble:97 continuation total differs
    ("rej-continuation-no-datum", ctx(R1, D0, [cont(3_000_000, 1_000_000, datum="none"), wallet()]), D0, R1, "reject", "reject"),  # index.pebble:85 the continuation output has no datum: the InlineDatum destructure fails
    ("rej-continuation-datum-hash", ctx(R1, D0, [cont(3_000_000, 1_000_000, datum="hash"), wallet()]), D0, R1, "reject", "reject"),  # index.pebble:85 a datum hash is not an InlineDatum
    ("rej-continuation-two-own-outputs", ctx(R1, D0, [cont(3_000_000, 1_000_000), cont(3_000_000, 1_000_000), wallet()]), D0, R1, "reject", "reject"),  # index.pebble:101 two outputs at the own address: the filter length is 2
    ("rej-continuation-second-own-output-without-datum", ctx(R1, D0, [cont(3_000_000, 1_000_000), cont(2_000_000, 0, datum="none"), wallet()]), D0, R1, "reject", "reject"),  # index.pebble:101 the first own-address output is well formed but a second own-address output exists: length 2
    ("rej-continuation-other-stake-part", ctx(R1, D0, [cont(3_000_000, 1_000_000, stake=True), wallet()]), D0, R1, "reject", "reject"),  # index.pebble:82 o.address == ownAddr compares the WHOLE address: an output with the same payment credential but a stake part is not the own address
    ("acc-continuation-with-other-address-output", ctx(R1, D0, [cont(3_000_000, 1_000_000), wallet(), txout(addr(sc(OTHER_SCRIPT)), 5_000_000)]), D0, R1, "accept", "accept"),  # index.pebble:101 one own-address continuation plus unrelated outputs at other addresses: the filter length is 1
    ("acc-continuation-after-other-stake-output", ctx(R1, D0, [cont(5, 0, stake=True, datum="none"), cont(3_000_000, 1_000_000), wallet()]), D0, R1, "accept", "accept"),  # index.pebble:82,101 an earlier output at the same payment credential but another stake part is not the own address, the exact own-address continuation is the only match
    ("rej-second-input-same-credential", ctx(R1, D0, OK_OUT, inputs=[own_in(), own_in(1_000_000, txid=TX2)]), D0, R1, "reject", "reject"),  # index.pebble:73 a second input at the same payment credential: the filter length is 2
    ("rej-second-input-same-credential-other-stake", ctx(R1, D0, OK_OUT, inputs=[own_in(), own_in(1_000_000, stake=True, txid=TX2)]), D0, R1, "reject", "reject"),  # index.pebble:68-73 a second input with the same payment credential but another stake part counts: comparison is by PAYMENT credential
    ("acc-second-input-wallet", ctx(R1, D0, OK_OUT, inputs=[own_in(), C.Constr(0, (C.tx_out_ref(TX2, 0), wallet(2_000_000, OTHER)))]), D0, R1, "accept", "accept"),  # index.pebble:73 a plain wallet input is another credential: the filter length is 1
    ("acc-second-input-other-script", ctx(R1, D0, OK_OUT, inputs=[own_in(), C.Constr(0, (C.tx_out_ref(TX2, 0), txout(addr(sc(OTHER_SCRIPT)), 2_000_000)))]), D0, R1, "accept", "accept"),  # index.pebble:73 an input at another script credential does not count
    ("rej-redeemer-endpoint-1", ctx(C.Constr(1, (C.i(1_000_000),)), D0, OK_OUT), D0, C.Constr(1, (C.i(1_000_000),)), "reject", "reject"),  # index.pebble:42 the state has one endpoint, claim = Constr 0, Constr 1 names no endpoint
    ("rej-redeemer-bare-integer", ctx(C.i(1_000_000), D0, OK_OUT), D0, C.i(1_000_000), "reject", "reject"),  # index.pebble:42 a bare integer redeemer matches no endpoint
    ("rej-redeemer-amount-missing", ctx(C.Constr(0, ()), D0, OK_OUT), D0, C.Constr(0, ()), "reject", "reject"),  # index.pebble:42 claim(amount) carries one integer field, Constr 0 [] has no amount
    ("rej-datum-integer", ctx(R1, C.i(7), OK_OUT), C.i(7), R1, "reject", "reject"),  # index.pebble:34-39 the state is Constr 0 with five fields, an integer is not a Vesting
    ("rej-datum-short-state", ctx(R1, C.Constr(0, (C.i(1),)), OK_OUT), C.Constr(0, (C.i(1),)), R1, "reject", "reject"),  # index.pebble:34-39 a state with one field is not a Vesting
    ("rej-no-datum", ctx(R1, None, OK_OUT), None, R1, "reject", "reject"),  # index.pebble:43 a spend without a datum has no state to destructure
    ("rej-mint-purpose-twin", ctx(R1, D0, OK_OUT, purpose=C.minting_script_info(bytes([5]) * 28)), D0, R1, "reject", "reject"),  # index.pebble:32-104 the contract defines spend endpoints only, a minting purpose has none
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
