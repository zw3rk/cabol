# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-164-plinth-plutarch-comparison-vesting-spend):
#   unit: CU-164-plinth-plutarch-comparison-vesting-spend
#   original: seungheonoh/plinth-plutarch-comparison @ e21532661107f5d4feb380f9b1dcdf3ddb3b023f : src/Vesting/Contracts/Vesting.hs
#   fetched blob sha: 9deadefccac70c49a6a52f7b79003bb2cf21302f (origin: github; bytes fetched at the pinned commit)
#   source sha256: ed3a77b01cdc1d070c19835a06b3c4b2c4b024f0f4e36b9048bc0a524df038f5 (== SOURCE.md cardalog pin and fetch manifest row)
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: own-input lookup with
# own_out_ref/3 + tx_input/3, sum_all lovelace folds over inputs and outputs,
# flooring `div` schedule, raw lower bound via tx_validity/2, continuing-output
# census with inline-datum equality).
# WIRE SHAPE (verified row-by-row against the fetched original Vesting.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: PVestingDatum {beneficiary, startTimestamp, duration, amount} = Constr 0 [bytes28, int, int, int] (Vesting.hs:171-188)
#   redeemer: PRelease declaredAmountData = Constr 0 [int] (Vesting.hs:209-210)
# WIRE-DATUM: Constr(tags=0;arity=4) @ Vesting.hs:171-188 | none @ Vesting.hs:250
# WIRE-REDEEMER: Constr(tags=0;arity=1) @ Vesting.hs:209-210 | int @ Vesting.hs:175-177
#   row 1: Vesting.hs:197-247 (mid-schedule release of 5 ada with a matching continuation: both ACCEPT)
#   row 2: Vesting.hs:198-199 (a non-beneficiary signs: both REJECT)
#   row 3: Vesting.hs:241-242 (declared amount one over the schedule: both REJECT)
#   row 4: Vesting.hs:243-246 (beneficiary output one lovelace short: both REJECT)
#   row 5: Vesting.hs:243-246 (beneficiary output one lovelace over: both REJECT)
#   row 6: Vesting.hs:212,243-246 (the fee differs from the one the outputs assume: both REJECT)
#   row 7: Vesting.hs:236 (continuation datum changed: both REJECT)
#   row 8: Vesting.hs:131-137 (continuation carries a datum hash: both REJECT)
#   row 9: Vesting.hs:229-231 (no continuation output on a partial release: both REJECT)
#   row 10: Vesting.hs:229-231 (two continuation outputs: both REJECT)
#   row 11: Vesting.hs:229-231 (two byte-identical continuation outputs are two outputs: both REJECT)
#   row 12: Vesting.hs:108,229-231 (continuation at another script address: both REJECT)
#   row 13: Vesting.hs:224-226,150-151 (after start + duration the whole holding is released, no continuation: both ACCEPT)
#   row 14: Vesting.hs:147-148 (before start nothing vests; a zero release with continuation: both ACCEPT)
#   row 15: Vesting.hs:150-152 (at exactly start + duration the division yields the full amount: both ACCEPT)
#   row 16: Vesting.hs:127-128 (an open lower bound reads its raw value: both ACCEPT)
#   row 17: Vesting.hs:129 (a -inf lower bound reads 0, before start: both ACCEPT)
#   row 18: Vesting.hs:129 (a +inf lower bound reads 0, before start: both ACCEPT)
#   row 19: Vesting.hs:213-220 (second release: 2.5 ada already released, 2.5 ada more: both ACCEPT)
#   row 20: Vesting.hs:224-226,241-242 (declaring the whole holding off schedule: both REJECT)
#   row 21: Vesting.hs:152 (flooring division of 10000001 * 500 / 1000: declared 5000000: both ACCEPT)
#   row 22: Vesting.hs:152 (flooring division: declared 5000001 is one over: both REJECT)
#   row 23: Vesting.hs:152 (negative amount floors toward minus infinity, not toward zero: both ACCEPT)
#   row 24: Vesting.hs:152 (negative amount: truncating division would give one more: both REJECT)
#   row 25: Vesting.hs:152 (zero duration at the start instant divides by zero: both REJECT)
#   row 26: Vesting.hs:76,243-246 (beneficiary outputs at a staking address and split over two outputs sum: both ACCEPT)
#   row 27: Vesting.hs:36-44 (the spent reference names no input: both REJECT)
#   row 28: Vesting.hs:250 (the spending datum is absent: both REJECT)
#   row 29: Vesting.hs:175-177 (the redeemer is not a Release: both REJECT)
#   row 30: Vesting.hs:251 (a minting purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-164 Plutarch vesting spend (FAITHFUL: schedule and accounting exact).

Oracle: pinned src/Vesting/Contracts/Vesting.hs @ e2153266. The beneficiary
signs; declaredAmount == plinearVesting(...) - released; the beneficiary's
net lovelace is declaredAmount - fee; and a partial release keeps exactly
one continuation output with an equal datum (Vesting.hs:197-247).
Verdicts are derived from the source text at the cited lines.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-164-plinth-plutarch-comparison-vesting-spend"
TAG = "cu164"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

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


def script_addr(h=SCRIPT_H):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


def key_addr(pkh, stake=None):
    st = C.nothing() if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
    return C.Constr(0, (C.Constr(0, (C.b(pkh),)), st))


def vdatum(ben=BEN, start=START, dur=DURATION, total=TOTAL):
    return C.Constr(0, (C.b(ben), C.i(start), C.i(dur), C.i(total)))


def release(n):
    return C.Constr(0, (C.i(n),))


def out(addr, ada, dat=None):
    return C.Constr(0, (addr, C.ada_value(ada),
                        C.Constr(0, ()) if dat is None else dat, C.nothing()))


def inline(d):
    return C.Constr(2, (d,))


def interval(lower_ext, closed=True):
    return C.Constr(0, (C.bound(lower_ext, closed), C.bound(C.pos_inf(), True)))


def ctx(datum, declared, outputs, lower=None, contract=TOTAL, signers=(BEN,), fee=FEE,
        ref_idx=0, ben_in=BEN_IN_ADA, red=None):
    own_in = C.Constr(0, (C.tx_out_ref(TXID, 0), out(script_addr(), contract, inline(datum))))
    ben_input = C.Constr(0, (C.tx_out_ref(BEN_TX, 0), out(key_addr(BEN), ben_in)))
    info = C.tx_info(inputs=[own_in, ben_input], outputs=list(outputs), fee=fee,
                     signatories=list(signers), tx_id=bytes.fromhex("77" * 32),
                     validity=interval(C.finite(1500)) if lower is None else lower)
    si = C.spending_script_info(TXID, ref_idx, datum)
    return C.script_context(info, release(declared) if red is None else red, si)


D = vdatum()


def good_outs(declared=5_000_000, cont_ada=5_000_000, cont_datum=None, ben_out=None, fee=FEE,
              cont_addr=None):
    bo = declared + BEN_IN_ADA - fee if ben_out is None else ben_out
    return [out(key_addr(BEN), bo),
            out(script_addr() if cont_addr is None else cont_addr, cont_ada,
                inline(D if cont_datum is None else cont_datum))]


cases = []
def add(name, c, datum, red, verdict):
    cases.append((name, c, datum, red, verdict, verdict))

add("mid-schedule release", ctx(D, 5_000_000, good_outs()), D, release(5_000_000), "accept")  # :197-247
add("non-beneficiary signs", ctx(D, 5_000_000, good_outs(), signers=(OTHER,)), D, release(5_000_000), "reject")  # :198-199
add("declared one over", ctx(D, 5_000_001, good_outs(5_000_001)), D, release(5_000_001), "reject")  # :241-242
add("beneficiary output short", ctx(D, 5_000_000, good_outs(ben_out=7_799_999)), D, release(5_000_000), "reject")  # :243-246
add("beneficiary output over", ctx(D, 5_000_000, good_outs(ben_out=7_800_001)), D, release(5_000_000), "reject")  # :243-246
add("fee differs", ctx(D, 5_000_000, good_outs(), fee=300_000), D, release(5_000_000), "reject")  # :212,243-246
add("continuation datum changed", ctx(D, 5_000_000, good_outs(cont_datum=vdatum(total=TOTAL + 1))), D, release(5_000_000), "reject")  # :236
add("continuation datum hash", ctx(D, 5_000_000, [good_outs()[0], out(script_addr(), 5_000_000, C.Constr(1, (C.b(bytes(32)),)))]), D, release(5_000_000), "reject")  # :131-137
add("no continuation", ctx(D, 5_000_000, [good_outs()[0]]), D, release(5_000_000), "reject")  # :229-231
add("two continuations", ctx(D, 5_000_000, good_outs() + [good_outs()[1]]), D, release(5_000_000), "reject")  # :229-231
add("two identical continuations", ctx(D, 5_000_000, good_outs(cont_ada=2_500_000) + [good_outs(cont_ada=2_500_000)[1]]), D, release(5_000_000), "reject")  # :229-231
add("continuation at another script", ctx(D, 5_000_000, good_outs(cont_addr=script_addr(OTHER_SCRIPT))), D, release(5_000_000), "reject")  # :108,229-231
add("full release after the schedule", ctx(D, TOTAL, [out(key_addr(BEN), TOTAL + BEN_IN_ADA - FEE)], lower=interval(C.finite(2500))), D, release(TOTAL), "accept")  # :224-226,150-151
add("before start nothing vests", ctx(D, 0, good_outs(0, TOTAL), lower=interval(C.finite(500))), D, release(0), "accept")  # :147-148
add("at start plus duration", ctx(D, TOTAL, [out(key_addr(BEN), TOTAL + BEN_IN_ADA - FEE)], lower=interval(C.finite(2000))), D, release(TOTAL), "accept")  # :150-152
add("open lower bound reads raw value", ctx(D, 5_000_000, good_outs(), lower=interval(C.finite(1500), closed=False)), D, release(5_000_000), "accept")  # :127-128
add("-inf lower bound reads zero", ctx(D, 0, good_outs(0, TOTAL), lower=interval(C.Constr(0, ()))), D, release(0), "accept")  # :129
add("+inf lower bound reads zero", ctx(D, 0, good_outs(0, TOTAL), lower=interval(C.pos_inf())), D, release(0), "accept")  # :129
add("second release", ctx(D, 2_500_000, good_outs(2_500_000, 2_500_000), lower=interval(C.finite(1750)), contract=5_000_000), D, release(2_500_000), "accept")  # :213-220
add("whole holding off schedule", ctx(D, TOTAL, [out(key_addr(BEN), TOTAL + BEN_IN_ADA - FEE)]), D, release(TOTAL), "reject")  # :224-226,241-242
D_ODD = vdatum(total=10_000_001)
def odd_outs(declared):
    return [out(key_addr(BEN), declared + BEN_IN_ADA - FEE), out(script_addr(), 10_000_001 - declared, inline(D_ODD))]
add("flooring division", ctx(D_ODD, 5_000_000, odd_outs(5_000_000), contract=10_000_001), D_ODD, release(5_000_000), "accept")  # :152
add("flooring division one over", ctx(D_ODD, 5_000_001, odd_outs(5_000_001), contract=10_000_001), D_ODD, release(5_000_001), "reject")  # :152
D_NEG = vdatum(total=-7)
def neg_outs(declared):
    return [out(key_addr(BEN), declared + BEN_IN_ADA - FEE), out(script_addr(), 2_000_000, inline(D_NEG))]
add("negative amount floors down", ctx(D_NEG, 2_000_003, neg_outs(2_000_003), contract=2_000_000), D_NEG, release(2_000_003), "accept")  # :152
add("negative amount truncating would differ", ctx(D_NEG, 2_000_004, neg_outs(2_000_004), contract=2_000_000), D_NEG, release(2_000_004), "reject")  # :152
D_ZERO = vdatum(dur=0)
add("zero duration at start", ctx(D_ZERO, 0, [out(key_addr(BEN), BEN_IN_ADA - FEE), out(script_addr(), TOTAL, inline(D_ZERO))], lower=interval(C.finite(1000))), D_ZERO, release(0), "reject")  # :152
add("beneficiary staking address, split outputs", ctx(D, 5_000_000, [out(key_addr(BEN, STAKE), 4_000_000), out(key_addr(BEN), 3_800_000), good_outs()[1]]), D, release(5_000_000), "accept")  # :76,243-246
add("spent reference names no input", ctx(D, 5_000_000, good_outs(), ref_idx=9), D, release(5_000_000), "reject")  # :36-44
absent_info = C.tx_info(inputs=[C.Constr(0, (C.tx_out_ref(TXID, 0), out(script_addr(), TOTAL, inline(D))))], outputs=good_outs(), fee=FEE, signatories=[BEN], tx_id=bytes.fromhex("77" * 32), validity=interval(C.finite(1500)))
cases.append(("absent datum", C.script_context(absent_info, release(5_000_000), C.spending_script_info(TXID, 0, None)), None, release(5_000_000), "reject", "reject"))  # :250
add("redeemer is not a Release", ctx(D, 5_000_000, good_outs(), red=C.i(5_000_000)), D, C.i(5_000_000), "reject")  # :175-177
cases.append(("minting purpose", C.script_context(C.tx_info(tx_id=bytes.fromhex("77" * 32)), release(5_000_000), C.minting_script_info(SCRIPT_H)), None, release(5_000_000), "reject", "reject"))  # :251

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
