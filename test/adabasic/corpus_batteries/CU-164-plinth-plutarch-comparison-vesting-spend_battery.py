# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-164-plinth-plutarch-comparison-vesting-spend
#   original: seungheonoh/plinth-plutarch-comparison @ e21532661107f5d4feb380f9b1dcdf3ddb3b023f : src/Vesting/Contracts/Vesting.hs
#   fetched blob sha: 9deadefccac70c49a6a52f7b79003bb2cf21302f (origin: github; bytes fetched at the pinned commit)
#   source sha256: ed3a77b01cdc1d070c19835a06b3c4b2c4b024f0f4e36b9048bc0a524df038f5 (== SOURCE.md / .abas header)
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Vesting.hs:171-188 KIND PVestingDatum {beneficiary, startTimestamp, duration, amount} = Constr 0 [bytes28, int, int, int] (DeriveAsDataStruct; the type lives in the sibling module Types/VestingState.hs of the same repo and commit)
#   redeemer: Vesting.hs:209-210 KIND PRelease declaredAmountData = Constr 0 [int]
# WIRE-DATUM: Constr(tags=0;arity=4)|int|none @ Vesting.hs:171-188
# WIRE-REDEEMER: Constr(tags=0;arity=1)|int @ Vesting.hs:209-210
#   row 1: Vesting.hs:197-247
#   row 2: Vesting.hs:198-199
#   row 3: Vesting.hs:115-121
#   row 4: Vesting.hs:241-242
#   row 5: Vesting.hs:241-242
#   row 6: Vesting.hs:243-246
#   row 7: Vesting.hs:243-246
#   row 8: Vesting.hs:212
#   row 9: Vesting.hs:236
#   row 10: Vesting.hs:131-137
#   row 11: Vesting.hs:131-137
#   row 12: Vesting.hs:229-231
#   row 13: Vesting.hs:229-231
#   row 14: Vesting.hs:229-231
#   row 15: Vesting.hs:108
#   row 16: Vesting.hs:108
#   row 17: Vesting.hs:108
#   row 18: Vesting.hs:224-226
#   row 19: Vesting.hs:147-148
#   row 20: Vesting.hs:150-152
#   row 21: Vesting.hs:127-128
#   row 22: Vesting.hs:129
#   row 23: Vesting.hs:129
#   row 24: Vesting.hs:213-220
#   row 25: Vesting.hs:224-226
#   row 26: Vesting.hs:152
#   row 27: Vesting.hs:152
#   row 28: Vesting.hs:152
#   row 29: Vesting.hs:152
#   row 30: Vesting.hs:152
#   row 31: Vesting.hs:76
#   row 32: Vesting.hs:85-99
#   row 33: Vesting.hs:85-99
#   row 34: Vesting.hs:46-50
#   row 35: Vesting.hs:36-44
#   row 36: Vesting.hs:250
#   row 37: Vesting.hs:171-188
#   row 38: Vesting.hs:209-210
#   row 39: Vesting.hs:251
#!/usr/bin/env python3
"""Value battery CU-164 Plutarch vesting spend (Vesting.hs) (adabasic).

Oracle: pinned src/Vesting/Contracts/Vesting.hs @ e2153266. The spend leg
(:159-251) accepts iff the beneficiary signs (:198-199), declaredAmount ==
plinearVesting(start, duration, amount, t) - released (:143-153,211-220;
t = raw finite lower bound or 0; pdiv floors), the beneficiary's net
lovelace is exact (:221-222,243-246) and either the whole holding is
released or exactly one continuation output at the full spent address
carries an equal inline datum (:223-238). Verdicts are derived from the
source text at the cited lines.

Dual-verdict rows: each row carries the ORIGINAL's verdict (Vesting.hs, one
cite per row) and the ARTIFACT's documented verdict; the harness asserts
the artifact behaves as documented at default and -O1. Every row agrees (no
disclosed difference).

NOT BATTERY-WITNESSED (not claimed): a datum or redeemer with trailing
fields or another constructor tag (the artifact decodes exact Constr 0
records; the source reads fields positionally through unsafe coercion);
the VestingDatum type lives outside the pinned bytes (Types/VestingState.hs
of the same repo and commit).
"""
import os, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-164-plinth-plutarch-comparison-vesting-spend"
TAG = "cu164"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

BEN = bytes.fromhex("11" * 28)
OTHER = bytes.fromhex("12" * 28)
STAKE = bytes.fromhex("44" * 28)
SCRIPT_H = bytes.fromhex("33" * 28)
OTHER_SCRIPT = bytes.fromhex("34" * 28)
TXID = bytes.fromhex("ab" * 32)
BEN_TX = bytes.fromhex("cd" * 32)
START, DURATION, TOTAL = 1000, 1000, 10_000_000
FEE = 200_000
BEN_IN_ADA = 3_000_000


def script_addr(h=SCRIPT_H, stake=None):
    st = C.nothing() if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
    return C.Constr(0, (C.Constr(1, (C.b(h),)), st))


def key_addr(pkh, stake=None):
    st = C.nothing() if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
    return C.Constr(0, (C.Constr(0, (C.b(pkh),)), st))


def vdatum(ben=BEN, start=START, dur=DURATION, total=TOTAL):
    """PVestingDatum = Constr 0 [beneficiary, startTimestamp, duration, amount]."""
    return C.Constr(0, (C.b(ben), C.i(start), C.i(dur), C.i(total)))


def release(n):
    """PRelease = Constr 0 [declaredAmount]."""
    return C.Constr(0, (C.i(n),))


def out(addr, ada, dat=None):
    return C.Constr(0, (addr, C.ada_value(ada),
                        C.Constr(0, ()) if dat is None else dat, C.nothing()))


def inline(d):
    return C.Constr(2, (d,))


def interval(lower_ext, closed=True):
    return C.Constr(0, (C.bound(lower_ext, closed), C.bound(C.pos_inf(), True)))


def ctx(datum, declared, outputs, lower=None, contract=TOTAL, signers=(BEN,), fee=FEE,
        ref_idx=0, ben_ins=(BEN_IN_ADA,), red=None, own_addr=None):
    own_in = C.Constr(0, (C.tx_out_ref(TXID, 0),
                          out(script_addr() if own_addr is None else own_addr,
                              contract, inline(datum))))
    ben_inputs = [C.Constr(0, (C.tx_out_ref(BEN_TX, k), out(key_addr(BEN), a)))
                  for k, a in enumerate(ben_ins)]
    info = C.tx_info(inputs=[own_in] + ben_inputs, outputs=list(outputs), fee=fee,
                     signatories=list(signers), tx_id=bytes.fromhex("77" * 32),
                     validity=interval(C.finite(1500)) if lower is None else lower)
    si = C.spending_script_info(TXID, ref_idx, datum)
    return C.script_context(info, release(declared) if red is None else red, si)


D = vdatum()
GOOD_CONT = out(script_addr(), 5_000_000, inline(D))


def good_outs(declared=5_000_000, cont_ada=5_000_000, cont_datum=None, ben_out=None, fee=FEE,
              cont_addr=None):
    bo = declared + BEN_IN_ADA - fee if ben_out is None else ben_out
    return [out(key_addr(BEN), bo),
            out(script_addr() if cont_addr is None else cont_addr, cont_ada,
                inline(D if cont_datum is None else cont_datum))]


FIN = lambda t: interval(C.finite(t))
D_ODD = vdatum(total=10_000_001)
D_NEG = vdatum(total=-7)
D_ZERO = vdatum(dur=0)
D_STK = D
STK_ADDR = script_addr(stake=STAKE)


def odd_outs(declared):
    return [out(key_addr(BEN), declared + BEN_IN_ADA - FEE),
            out(script_addr(), 10_000_001 - declared, inline(D_ODD))]


def neg_outs(declared):
    return [out(key_addr(BEN), declared + BEN_IN_ADA - FEE),
            out(script_addr(), 2_000_000, inline(D_NEG))]


ABSENT_INFO = C.tx_info(
    inputs=[C.Constr(0, (C.tx_out_ref(TXID, 0), out(script_addr(), TOTAL, inline(D))))],
    outputs=good_outs(), fee=FEE, signatories=[BEN], tx_id=bytes.fromhex("77" * 32),
    validity=interval(C.finite(1500)))
MINT_CTX = C.script_context(C.tx_info(tx_id=bytes.fromhex("77" * 32)), release(5_000_000),
                            C.minting_script_info(SCRIPT_H))

cases = [
    ("mid-schedule release", ctx(D, 5_000_000, good_outs()), D, release(5_000_000), "accept", "accept"),  # Vesting.hs:197-247 t=1500 vests 5000000, one continuation with an equal datum, beneficiary net exact
    ("non-beneficiary signs", ctx(D, 5_000_000, good_outs(), signers=(OTHER,)), D, release(5_000_000), "reject", "reject"),  # Vesting.hs:198-199 the beneficiary did not sign
    ("no signer at all", ctx(D, 5_000_000, good_outs(), signers=()), D, release(5_000_000), "reject", "reject"),  # Vesting.hs:115-121 pmustBeSignedBy over an empty list is False
    ("declared one over", ctx(D, 5_000_001, good_outs(5_000_001)), D, release(5_000_001), "reject", "reject"),  # Vesting.hs:241-242 declared 5000001 against the schedule's 5000000
    ("declared one under", ctx(D, 4_999_999, good_outs(4_999_999)), D, release(4_999_999), "reject", "reject"),  # Vesting.hs:241-242 declared 4999999 against the schedule's 5000000
    ("beneficiary output short", ctx(D, 5_000_000, good_outs(ben_out=7_799_999)), D, release(5_000_000), "reject", "reject"),  # Vesting.hs:243-246 the beneficiary output is one lovelace short
    ("beneficiary output over", ctx(D, 5_000_000, good_outs(ben_out=7_800_001)), D, release(5_000_000), "reject", "reject"),  # Vesting.hs:243-246 the beneficiary output is one lovelace over
    ("fee differs", ctx(D, 5_000_000, good_outs(), fee=300_000), D, release(5_000_000), "reject", "reject"),  # Vesting.hs:212,243-246 the fee differs from the one the outputs assume
    ("continuation datum changed", ctx(D, 5_000_000, good_outs(cont_datum=vdatum(total=TOTAL + 1))), D, release(5_000_000), "reject", "reject"),  # Vesting.hs:236 the continuation datum is not the spent datum
    ("continuation datum hash", ctx(D, 5_000_000, [good_outs()[0], out(script_addr(), 5_000_000, C.Constr(1, (C.b(bytes(32)),)))]), D, release(5_000_000), "reject", "reject"),  # Vesting.hs:131-137 a datum hash is not an inline datum
    ("continuation without datum", ctx(D, 5_000_000, [good_outs()[0], out(script_addr(), 5_000_000, None)]), D, release(5_000_000), "reject", "reject"),  # Vesting.hs:131-137 a datum-less continuation is not an inline datum
    ("no continuation", ctx(D, 5_000_000, [good_outs()[0]]), D, release(5_000_000), "reject", "reject"),  # Vesting.hs:229-231 a partial release needs exactly one continuation output
    ("two continuations", ctx(D, 5_000_000, good_outs() + [good_outs()[1]]), D, release(5_000_000), "reject", "reject"),  # Vesting.hs:229-231 two continuation outputs
    ("two identical continuations", ctx(D, 5_000_000, good_outs(cont_ada=2_500_000) + [good_outs(cont_ada=2_500_000)[1]]), D, release(5_000_000), "reject", "reject"),  # Vesting.hs:229-231 two byte-identical continuation outputs are two outputs
    ("continuation at another script", ctx(D, 5_000_000, good_outs(cont_addr=script_addr(OTHER_SCRIPT))), D, release(5_000_000), "reject", "reject"),  # Vesting.hs:108,229-231 no output at the spent input's address
    ("continuation keeps the stake part", ctx(D, 5_000_000, good_outs(cont_addr=STK_ADDR), own_addr=STK_ADDR), D, release(5_000_000), "accept", "accept"),  # Vesting.hs:108 the continuation address equals the whole spent address, stake part included
    ("continuation drops the stake part", ctx(D, 5_000_000, good_outs(), own_addr=STK_ADDR), D, release(5_000_000), "reject", "reject"),  # Vesting.hs:108 the whole Address is compared, a missing stake part is another address
    ("full release after the schedule", ctx(D, TOTAL, [out(key_addr(BEN), TOTAL + BEN_IN_ADA - FEE)], lower=FIN(2500)), D, release(TOTAL), "accept", "accept"),  # Vesting.hs:224-226,150-151 after start + duration the whole holding is released, no continuation
    ("before start nothing vests", ctx(D, 0, good_outs(0, TOTAL), lower=FIN(500)), D, release(0), "accept", "accept"),  # Vesting.hs:147-148 before start a zero release keeps the whole holding in the continuation
    ("at start plus duration", ctx(D, TOTAL, [out(key_addr(BEN), TOTAL + BEN_IN_ADA - FEE)], lower=FIN(2000)), D, release(TOTAL), "accept", "accept"),  # Vesting.hs:150-152 at exactly start + duration the division yields the full amount
    ("open lower bound reads raw value", ctx(D, 5_000_000, good_outs(), lower=interval(C.finite(1500), closed=False)), D, release(5_000_000), "accept", "accept"),  # Vesting.hs:127-128 the closure flag is not read, the raw finite value is
    ("negative-infinite lower bound reads zero", ctx(D, 0, good_outs(0, TOTAL), lower=interval(C.Constr(0, ()))), D, release(0), "accept", "accept"),  # Vesting.hs:129 a non-finite lower bound reads 0, before start
    ("positive-infinite lower bound reads zero", ctx(D, 0, good_outs(0, TOTAL), lower=interval(C.pos_inf())), D, release(0), "accept", "accept"),  # Vesting.hs:129 a non-finite lower bound reads 0, before start
    ("second release", ctx(D, 2_500_000, good_outs(2_500_000, 2_500_000), lower=FIN(1750), contract=5_000_000), D, release(2_500_000), "accept", "accept"),  # Vesting.hs:213-220 2500000 more after 5000000 already released at t=1750
    ("whole holding off schedule", ctx(D, TOTAL, [out(key_addr(BEN), TOTAL + BEN_IN_ADA - FEE)]), D, release(TOTAL), "reject", "reject"),  # Vesting.hs:224-226,241-242 declaring the whole holding off schedule
    ("flooring division", ctx(D_ODD, 5_000_000, odd_outs(5_000_000), contract=10_000_001), D_ODD, release(5_000_000), "accept", "accept"),  # Vesting.hs:152 floor(10000001 * 500 / 1000) = 5000000
    ("flooring division one over", ctx(D_ODD, 5_000_001, odd_outs(5_000_001), contract=10_000_001), D_ODD, release(5_000_001), "reject", "reject"),  # Vesting.hs:152 5000001 is one over the floored release
    ("negative amount floors down", ctx(D_NEG, 2_000_003, neg_outs(2_000_003), contract=2_000_000), D_NEG, release(2_000_003), "accept", "accept"),  # Vesting.hs:152 pdiv floors -3.5 to -4, so the release is 2000003
    ("negative amount truncating would differ", ctx(D_NEG, 2_000_004, neg_outs(2_000_004), contract=2_000_000), D_NEG, release(2_000_004), "reject", "reject"),  # Vesting.hs:152 truncation would give -3 and 2000004, which divideInteger does not
    ("zero duration at start", ctx(D_ZERO, 0, [out(key_addr(BEN), BEN_IN_ADA - FEE), out(script_addr(), TOTAL, inline(D_ZERO))], lower=FIN(1000)), D_ZERO, release(0), "reject", "reject"),  # Vesting.hs:152 a zero duration at t = start divides by zero
    ("beneficiary staking address, split outputs", ctx(D, 5_000_000, [out(key_addr(BEN, STAKE), 4_000_000), out(key_addr(BEN), 3_800_000), GOOD_CONT]), D, release(5_000_000), "accept", "accept"),  # Vesting.hs:76,243-246 outputs at the beneficiary key sum, any staking part
    ("two beneficiary inputs", ctx(D, 5_000_000, good_outs(ben_out=5_000_000 + 4_000_000 - FEE), ben_ins=(3_000_000, 1_000_000)), D, release(5_000_000), "accept", "accept"),  # Vesting.hs:85-99 every spent input at the beneficiary key counts
    ("only one beneficiary input counted", ctx(D, 5_000_000, good_outs(ben_out=7_800_000), ben_ins=(3_000_000, 1_000_000)), D, release(5_000_000), "reject", "reject"),  # Vesting.hs:85-99 the second beneficiary input also counts, 7800000 is 1000000 short
    ("beneficiary payment at a script address is not counted", ctx(D, 5_000_000, [out(script_addr(BEN), 7_800_000), GOOD_CONT]), D, release(5_000_000), "reject", "reject"),  # Vesting.hs:46-50 only a PubKeyCredential at the beneficiary hash counts
    ("spent reference names no input", ctx(D, 5_000_000, good_outs(), ref_idx=9), D, release(5_000_000), "reject", "reject"),  # Vesting.hs:36-44 pfindOwnInput errors without the spent output reference
    ("absent datum", C.script_context(ABSENT_INFO, release(5_000_000), C.spending_script_info(TXID, 0, None)), None, release(5_000_000), "reject", "reject"),  # Vesting.hs:250 PDNothing is perror
    ("datum is an integer", ctx(C.i(7), 5_000_000, good_outs()), C.i(7), release(5_000_000), "reject", "reject"),  # Vesting.hs:171-188 the datum is not a VestingDatum
    ("redeemer is not a Release", ctx(D, 5_000_000, good_outs(), red=C.i(5_000_000)), D, C.i(5_000_000), "reject", "reject"),  # Vesting.hs:209-210 the redeemer is not a Release constructor
    ("minting purpose", MINT_CTX, None, release(5_000_000), "reject", "reject"),  # Vesting.hs:251 only the spending script info runs the validator
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
