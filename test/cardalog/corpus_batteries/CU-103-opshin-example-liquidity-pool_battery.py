# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-103-opshin-example-liquidity-pool):
#   unit: CU-103-opshin-example-liquidity-pool
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/liquidity_pool.py
#   fetched blob sha: efa48c39e1b27d506e35807bed3897faab03d4d5 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 5cb8cace8abdb348f3c780f8d097a161506d152a3432e2f5720ac0693e6be8a9 (== SOURCE.md cardalog pin and fetch manifest row)
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3f re-expression).
# WIRE SHAPE (verified row-by-row against the fetched original liquidity_pool.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum PoolState = Constr 0 [ImmutablePoolParams, UpgradeablePoolParams, int, spent_for] @ liquidity_pool.py:181-187
#   redeemer PoolAction = SwapAsset Constr 1 [int, int, int, Token, int] @ liquidity_pool.py:287-294 | AddLiquidity Constr 2 [int, int, int, int] @ liquidity_pool.py:297-303 | RemoveLiquidity Constr 3 [int, int, int, int] @ liquidity_pool.py:306-312 | PoolUpgrade Constr 4 [int, int, int] @ liquidity_pool.py:315-321
# WIRE-DATUM: Constr(tags=0;arity=4) @ liquidity_pool.py:181-187 | Constr:0:3 (row 36 too few fields) @ liquidity_pool.py:181-187 | Constr:1:4 (row 37 wrong tag) @ liquidity_pool.py:181-187 | none (rows 21-23) @ liquidity_pool.py:181-187
# WIRE-REDEEMER: Constr(tags=1..4;arity=3..5) @ liquidity_pool.py:287-321 | Constr:5:4 (row 25 unknown constructor) @ liquidity_pool.py:315-321 | Constr:9:0 (row 24 unknown constructor) @ liquidity_pool.py:287-294 | int (row 106 bare integer) @ liquidity_pool.py:287-294
#   row 1: liquidity_pool.py:348-437 (acc-add-liquidity-honest: both ACCEPT)
#   row 2: liquidity_pool.py:348-437 (acc-add-liquidity-surplus-output-value: both ACCEPT)
#   row 3: liquidity_pool.py:348-437 (acc-add-liquidity-output-keeps-foreign-token: both ACCEPT)
#   row 4: liquidity_pool.py:348-437 (acc-remove-liquidity-honest: both ACCEPT)
#   row 5: liquidity_pool.py:440-524 (acc-swap-a-for-b-honest: both ACCEPT)
#   row 6: liquidity_pool.py:440-524 (acc-swap-b-for-a-honest: both ACCEPT)
#   row 7: liquidity_pool.py:440-524 (acc-swap-token-neither-a-nor-b-takes-else-branch: both ACCEPT)
#   row 8: liquidity_pool.py:440-524 (acc-swap-unrelated-mint-allowed: both ACCEPT)
#   row 9: liquidity_pool.py:440-524 (acc-swap-surplus-output-value: both ACCEPT)
#   row 10: liquidity_pool.py:440-524 (acc-swap-fee-zero-denominator-one: both ACCEPT)
#   row 11: liquidity_pool.py:440-524 (acc-swap-negative-indices-wrap: both ACCEPT)
#   row 12: liquidity_pool.py:333-345 (acc-license-upper-bound-open-at-expiry: both ACCEPT)
#   row 13: liquidity_pool.py:333-345 (acc-license-uses-first-token-under-policy: both ACCEPT)
#   row 14: liquidity_pool.py:333-345 (acc-license-name-prefix-ignored: both ACCEPT)
#   row 15: liquidity_pool.py:333-345 (acc-license-validity-end-below-expiry: both ACCEPT)
#   row 16: liquidity_pool.py:527-595 (acc-upgrade-honest: both ACCEPT)
#   row 17: liquidity_pool.py:527-595 (acc-upgrade-without-license-input: both ACCEPT)
#   row 18: liquidity_pool.py:527-595 (acc-upgrade-ignores-expired-license-and-tally-index: both ACCEPT)
#   row 19: liquidity_pool.py:527-595 (acc-upgrade-surplus-output-value: both ACCEPT)
#   row 20: liquidity_pool.py:604-625 (acc-datum-resolved-from-datum-hash: both ACCEPT)
#   row 21: liquidity_pool.py:604-607 (rej-minting-purpose: both REJECT)
#   row 22: liquidity_pool.py:604-607 (rej-rewarding-purpose: both REJECT)
#   row 23: liquidity_pool.py:619-625 (rej-spent-output-has-no-datum: both REJECT)
#   row 24: liquidity_pool.py:287-323 (rej-redeemer-unknown-constructor: both REJECT)
#   row 25: liquidity_pool.py:287-323 (rej-redeemer-constructor-five: both REJECT)
#   row 26: liquidity_pool.py:287-323 (rej-redeemer-add-missing-field: both REJECT)
#   row 27: liquidity_pool.py:287-323 (rej-redeemer-add-extra-field: both REJECT)
#   row 28: liquidity_pool.py:287-323 (rej-redeemer-swap-token-not-constr: both REJECT)
#   row 29: liquidity_pool.py:610-625 (rej-pool-input-index-points-at-license-input: both REJECT)
#   row 30: liquidity_pool.py:610-625 (rej-pool-input-index-out-of-range: both REJECT)
#   row 31: liquidity_pool.py:610-625 (rej-pool-input-index-too-negative: both REJECT)
#   row 32: liquidity_pool.py:610-625 (rej-pool-output-index-out-of-range: both REJECT)
#   row 33: liquidity_pool.py:610-625 (rej-pool-output-index-points-at-other-output: both REJECT)
#   row 34: liquidity_pool.py:181-187 (rej-datum-spent-for-malformed: both REJECT)
#   row 35: liquidity_pool.py:181-187 (rej-datum-fee-wrong-constructor: both REJECT)
#   row 36: liquidity_pool.py:181-187 (rej-datum-too-few-fields: both REJECT)
#   row 37: liquidity_pool.py:181-187 (rej-datum-wrong-constructor-tag: both REJECT)
#   row 38: liquidity_pool.py:333-345 (rej-license-expired-upper-above-expiry: both REJECT)
#   row 39: liquidity_pool.py:333-345 (rej-license-upper-closed-at-expiry: both REJECT)
#   row 40: liquidity_pool.py:333-345 (rej-license-unbounded-validity: both REJECT)
#   row 41: liquidity_pool.py:333-345 (rej-license-first-token-expired: both REJECT)
#   row 42: liquidity_pool.py:333-345 (rej-license-policy-absent-from-input: both REJECT)
#   row 43: liquidity_pool.py:333-345 (rej-license-index-out-of-range: both REJECT)
#   row 44: liquidity_pool.py:333-345 (rej-swap-license-expired: both REJECT)
#   row 45: liquidity_pool.py:333-345 (rej-remove-license-expired: both REJECT)
#   row 46: liquidity_pool.py:348-437 (rej-add-deposit-zero: both REJECT)
#   row 47: liquidity_pool.py:348-437 (rej-add-deposit-negative: both REJECT)
#   row 48: liquidity_pool.py:348-437 (rej-add-counter-deposit-b-short-by-one: both REJECT)
#   row 49: liquidity_pool.py:348-437 (rej-add-deposit-a-short: both REJECT)
#   row 50: liquidity_pool.py:348-437 (rej-add-output-drops-nft: both REJECT)
#   row 51: liquidity_pool.py:348-437 (rej-add-output-lovelace-drops: both REJECT)
#   row 52: liquidity_pool.py:348-437 (rej-add-minted-lp-one-short: both REJECT)
#   row 53: liquidity_pool.py:348-437 (rej-add-minted-lp-one-over: both REJECT)
#   row 54: liquidity_pool.py:348-437 (rej-add-no-mint: both REJECT)
#   row 55: liquidity_pool.py:348-437 (rej-add-other-token-under-lp-policy: both REJECT)
#   row 56: liquidity_pool.py:348-437 (rej-add-mint-under-other-policy-only: both REJECT)
#   row 57: liquidity_pool.py:348-437 (rej-add-address-changed: both REJECT)
#   row 58: liquidity_pool.py:348-437 (rej-add-datum-glt-not-updated: both REJECT)
#   row 59: liquidity_pool.py:348-437 (rej-add-datum-spent-for-nothing: both REJECT)
#   row 60: liquidity_pool.py:348-437 (rej-add-datum-spent-for-other-ref: both REJECT)
#   row 61: liquidity_pool.py:348-437 (rej-add-datum-im-params-changed: both REJECT)
#   row 62: liquidity_pool.py:348-437 (rej-add-datum-up-params-changed: both REJECT)
#   row 63: liquidity_pool.py:348-437 (rej-add-output-datum-hash: both REJECT)
#   row 64: liquidity_pool.py:348-437 (rej-add-output-no-datum: both REJECT)
#   row 65: liquidity_pool.py:348-437 (rej-add-pool-token-a-empty: both REJECT)
#   row 66: liquidity_pool.py:348-437 (rej-remove-burn-zero: both REJECT)
#   row 67: liquidity_pool.py:348-437 (rej-remove-burn-positive: both REJECT)
#   row 68: liquidity_pool.py:348-437 (rej-remove-payout-a-too-high: both REJECT)
#   row 69: liquidity_pool.py:348-437 (rej-remove-payout-b-too-high: both REJECT)
#   row 70: liquidity_pool.py:348-437 (rej-remove-burn-mint-mismatch: both REJECT)
#   row 71: liquidity_pool.py:348-437 (rej-remove-datum-glt-not-updated: both REJECT)
#   row 72: liquidity_pool.py:348-437 (rej-remove-no-supply: both REJECT)
#   row 73: liquidity_pool.py:440-524 (rej-swap-amount-zero: both REJECT)
#   row 74: liquidity_pool.py:440-524 (rej-swap-amount-negative: both REJECT)
#   row 75: liquidity_pool.py:440-524 (rej-swap-fee-short-by-one: both REJECT)
#   row 76: liquidity_pool.py:440-524 (rej-swap-payout-too-high-by-one: both REJECT)
#   row 77: liquidity_pool.py:440-524 (rej-swap-b-for-a-payout-too-high: both REJECT)
#   row 78: liquidity_pool.py:440-524 (rej-swap-lp-token-minted: both REJECT)
#   row 79: liquidity_pool.py:440-524 (rej-swap-lp-token-burnt: both REJECT)
#   row 80: liquidity_pool.py:440-524 (rej-swap-datum-glt-changed: both REJECT)
#   row 81: liquidity_pool.py:440-524 (rej-swap-datum-spent-for-unset: both REJECT)
#   row 82: liquidity_pool.py:440-524 (rej-swap-address-changed: both REJECT)
#   row 83: liquidity_pool.py:440-524 (rej-swap-output-drops-lovelace: both REJECT)
#   row 84: liquidity_pool.py:440-524 (rej-swap-fee-denominator-zero: both REJECT)
#   row 85: liquidity_pool.py:527-595 (rej-upgrade-lp-token-minted: both REJECT)
#   row 86: liquidity_pool.py:527-595 (rej-upgrade-value-decreases: both REJECT)
#   row 87: liquidity_pool.py:527-595 (rej-upgrade-last-applied-not-bumped: both REJECT)
#   row 88: liquidity_pool.py:527-595 (rej-upgrade-last-applied-bumped-twice: both REJECT)
#   row 89: liquidity_pool.py:527-595 (rej-upgrade-address-changed: both REJECT)
#   row 90: liquidity_pool.py:527-595 (rej-upgrade-datum-glt-changed: both REJECT)
#   row 91: liquidity_pool.py:527-595 (rej-upgrade-fee-changed-in-datum: both REJECT)
#   row 92: liquidity_pool.py:527-595 (rej-upgrade-spent-for-unset: both REJECT)
#   row 93: liquidity_pool.py:527-595 (rej-upgrade-pool-input-index-wrong: both REJECT)
#   row 94: liquidity_pool.py:181-187 (rej-datum-last-applied-not-int: both REJECT)
#   row 95: liquidity_pool.py:181-187 (rej-datum-fee-numerator-bytes: both REJECT)
#   row 96: liquidity_pool.py:181-187 (rej-datum-token-name-integer: both REJECT)
#   row 97: liquidity_pool.py:181-187 (rej-datum-auth-nft-wrong-constructor: both REJECT)
#   row 98: liquidity_pool.py:181-187 (rej-datum-license-policy-integer: both REJECT)
#   row 99: liquidity_pool.py:181-187 (rej-datum-glt-bytes: both REJECT)
#   row 100: liquidity_pool.py:181-187 (rej-datum-spent-for-index-bytes: both REJECT)
#   row 101: liquidity_pool.py:181-187 (rej-datum-nothing-with-field: both REJECT)
#   row 102: liquidity_pool.py:287-323 (rej-redeemer-swap-token-malformed-fields: both REJECT)
#   row 103: liquidity_pool.py:287-323 (rej-redeemer-upgrade-tally-not-int: both REJECT)
#   row 104: liquidity_pool.py:287-323 (rej-redeemer-upgrade-extra-field: both REJECT)
#   row 105: liquidity_pool.py:287-323 (rej-redeemer-swap-amount-bytes: both REJECT)
#   row 106: liquidity_pool.py:287-323 (rej-redeemer-bare-integer: both REJECT)
#!/usr/bin/env python3
"""Battery CU-103-opshin-example-liquidity-pool.

Oracle: pinned examples/smart_contracts/liquidity_pool.py @ 87081774
(validator :604-643; check_change_liquidity :348-437; check_swap
:440-524; check_upgrade :527-595; license :326-345). Base pool: token_a
1000 / token_b 4000 in the pool input, glt 10000, fee Fraction(1, 100).
Every reject row mutates one leg of an honest accept scenario.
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
UNIT = "CU-103-opshin-example-liquidity-pool"
TAG = "cu103"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

PA = bytes.fromhex("a1" * 28); PB = bytes.fromhex("b2" * 28)
PN = bytes.fromhex("c3" * 28); PL = bytes.fromhex("d4" * 28)
LC = bytes.fromhex("e5" * 28); AU = bytes.fromhex("f6" * 28)
PZ = bytes.fromhex("97" * 28)
TA = (PA, b"tokenA"); TB = (PB, b"tokenB"); NFT = (PN, b"poolnft")
LP = (PL, b"LP"); AUT = (AU, b"auth")
S1 = bytes.fromhex("11" * 28); S2 = bytes.fromhex("22" * 28)
OWN_TX = bytes.fromhex("35" * 32); LIC_TX = bytes.fromhex("36" * 32)
OTHER_TX = bytes.fromhex("37" * 32)
EXP = 1_700_000_000_000
DATHASH = bytes([0x77]) * 32


def licname(expiry=EXP, prefix=b"LICENSE-PREFIX!!"):
    return prefix + expiry.to_bytes(16, "big")


def V(lov, toks=()):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lov)),)))]
    by = {}
    for p, n, q in toks:
        by.setdefault(p, []).append((n, q))
    for p in sorted(by):
        pairs.append((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in sorted(by[p])))))
    return C.Map(tuple(pairs))


def tok(t):
    p, n = t
    return C.Constr(0, (C.b(p), C.b(n)))


IM = C.Constr(0, (tok(TA), tok(TB), tok(NFT), tok(LP)))
NIL = C.Constr(6, ())
NODATUM = C.Constr(0, ())


def up(fee=(1, 100), auth=None, lic=None, last=7):
    return C.Constr(0, (C.Constr(1, (C.i(fee[0]), C.i(fee[1]))),
                        tok(AUT) if auth is None else auth,
                        C.b(LC) if lic is None else lic,
                        C.i(last) if isinstance(last, int) else last))


def prev(tx=OWN_TX, idx=0):
    return C.Constr(0, (C.b(tx), C.i(idx) if isinstance(idx, int) else idx))


def pstate(glt=10000, sf=None, im=None, up_=None):
    return C.Constr(0, (IM if im is None else im,
                        up() if up_ is None else up_,
                        C.i(glt) if isinstance(glt, int) else glt,
                        NIL if sf is None else sf))


DATUM = pstate()
UP = up()


def pk_addr(h):
    return C.Constr(0, (C.Constr(0, (C.b(h),)), C.nothing()))


POOL_ADDR = pk_addr(S1)


def inline(d):
    return C.Constr(2, (d,))


def hashed():
    return C.Constr(1, (C.b(DATHASH),))


def txout(addr, val, dfield):
    return C.Constr(0, (addr, val, dfield, C.nothing()))


def tin(tx, idx, out):
    return C.Constr(0, (C.tx_out_ref(tx, idx), out))


IN_VAL = V(5_000_000, (TA + (1000,), TB + (4000,), NFT + (1,)))
LIC_VAL = V(2_000_000, ((LC, licname(), 1),))


def own_in(val=None, dfield=None, datum=None):
    d = DATUM if datum is None else datum
    return tin(OWN_TX, 0, txout(POOL_ADDR, IN_VAL if val is None else val,
                                 inline(d) if dfield is None else dfield))


def lic_in(val=None):
    return tin(LIC_TX, 0, txout(pk_addr(S2), LIC_VAL if val is None else val, NODATUM))


def pool_out(val, glt=10000, sf="prev", up_=None, im=None, addr=None, dfield=None):
    if dfield is not None:
        df = dfield
    else:
        df = inline(pstate(glt, prev() if sf == "prev" else sf,
                           im, UP if up_ is None else up_))
    return txout(POOL_ADDR if addr is None else addr, val, df)


def rng(lo=None, lo_closed=True, hi=None, hi_closed=True):
    lo_e = C.Constr(0, ()) if lo is None else C.finite(lo)
    hi_e = C.Constr(2, ()) if hi is None else C.finite(hi)
    return C.Constr(0, (C.bound(lo_e, lo_closed), C.bound(hi_e, hi_closed)))


def mint_map(entries):
    by = {}
    for p, n, q in entries:
        by.setdefault(p, []).append((n, q))
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(n), C.i(q)) for n, q in by[p]))) for p in by))


def ctx(red, inputs, outputs, mint=None, validity=None, datum=None, purpose=None, datums=None):
    info = C.tx_info(inputs=inputs, outputs=outputs, mint=mint,
                     validity=rng(1000, True, 1_600_000_000_000, True) if validity is None else validity,
                     datums=datums)
    dt = DATUM if datum is None else datum
    if purpose is not None and datum is None:
        dt = None
    si = purpose if purpose is not None else C.spending_script_info(OWN_TX, 0, dt)
    return C.script_context(info, red, si), dt, red


def I(x):
    return C.i(x) if isinstance(x, int) else x


def r_add(lic=1, pin=0, pout=0, dep=100):
    return C.Constr(2, (I(lic), I(pin), I(pout), I(dep)))


def r_rem(lic=1, pin=0, pout=0, burn=-1000):
    return C.Constr(3, (I(lic), I(pin), I(pout), I(burn)))


def r_swap(lic=1, pin=0, pout=0, token=None, amt=100):
    return C.Constr(1, (I(lic), I(pin), I(pout), tok(TA) if token is None else token, I(amt)))


def r_upg(pin=0, pout=0, tally=0):
    return C.Constr(4, (I(pin), I(pout), I(tally)))


ADD_VAL = V(5_000_000, (TA + (1100,), TB + (4401,), NFT + (1,)))
REM_VAL = V(5_000_000, (TA + (900,), TB + (3600,), NFT + (1,)))
SWAPA_VAL = V(5_000_000, (TA + (1101,), TB + (3637,), NFT + (1,)))
SWAPB_VAL = V(5_000_000, (TA + (976,), TB + (4101,), NFT + (1,)))
LP1000 = mint_map([(PL, b"LP", 1000)])


def add_scn(out_val=None, out=None, mint="LP1000", red=None, inputs=None, validity=None,
            datum=None, purpose=None, datums=None):
    return ctx(r_add() if red is None else red,
               [own_in(), lic_in()] if inputs is None else inputs,
               [pool_out(ADD_VAL, 11000)] if out is None else out,
               LP1000 if mint == "LP1000" else mint,
               validity, datum, purpose, datums)


def rem_scn(out=None, mint=None, red=None, inputs=None, validity=None, datum=None):
    return ctx(r_rem() if red is None else red,
               [own_in(), lic_in()] if inputs is None else inputs,
               [pool_out(REM_VAL, 9000)] if out is None else out,
               mint_map([(PL, b"LP", -1000)]) if mint is None else mint,
               validity, datum)


def swap_scn(val=SWAPA_VAL, red=None, mint=None, out=None, inputs=None, validity=None, datum=None):
    return ctx(r_swap() if red is None else red,
               [own_in(), lic_in()] if inputs is None else inputs,
               [pool_out(val)] if out is None else out,
               mint, validity, datum)


def upg_scn(out=None, mint=None, red=None, inputs=None, datum=None):
    return ctx(r_upg() if red is None else red,
               [own_in()] if inputs is None else inputs,
               [pool_out(IN_VAL, 10000, up_=up(last=8))] if out is None else out,
               mint, None, datum)


rows = []


def R(name, triple, verdict):
    data, dt, rd = triple
    rows.append((name, data, dt, rd, verdict, verdict))


EXP_NAME = licname(1_500_000_000_000)  # expiry below the default validity upper bound
N = "acc-add-liquidity-honest"; Vv = "accept"
R(N, add_scn(), Vv)
N = "acc-add-liquidity-surplus-output-value"; Vv = "accept"
R(N, add_scn(out=[pool_out(V(5_000_000, (TA + (1200,), TB + (4500,), NFT + (1,))), 11000)]), Vv)
N = "acc-add-liquidity-output-keeps-foreign-token"; Vv = "accept"
R(N, add_scn(out=[pool_out(V(5_000_000, (TA + (1100,), TB + (4401,), NFT + (1,), (PZ, b'zz', 7))), 11000)]), Vv)
N = "acc-remove-liquidity-honest"; Vv = "accept"
R(N, rem_scn(), Vv)
N = "acc-swap-a-for-b-honest"; Vv = "accept"
R(N, swap_scn(), Vv)
N = "acc-swap-b-for-a-honest"; Vv = "accept"
R(N, swap_scn(SWAPB_VAL, r_swap(token=tok(TB))), Vv)
N = "acc-swap-token-neither-a-nor-b-takes-else-branch"; Vv = "accept"
R(N, swap_scn(SWAPB_VAL, r_swap(token=tok((PZ, b'zzz')))), Vv)
N = "acc-swap-unrelated-mint-allowed"; Vv = "accept"
R(N, swap_scn(mint=mint_map([(PZ, b'zz', 5)])), Vv)
N = "acc-swap-surplus-output-value"; Vv = "accept"
R(N, swap_scn(V(5_000_000, (TA + (1200,), TB + (3637,), NFT + (1,)))), Vv)
N = "acc-swap-fee-zero-denominator-one"; Vv = "accept"
R(N, ctx(r_swap(), [own_in(datum=pstate(up_=up(fee=(0, 1)))), lic_in()], [pool_out(V(5_000_000, (TA + (1100,), TB + (3637,), NFT + (1,))), up_=up(fee=(0, 1)))], None, None, pstate(up_=up(fee=(0, 1)))), Vv)
N = "acc-swap-negative-indices-wrap"; Vv = "accept"
R(N, swap_scn(red=r_swap(lic=-1, pin=-2, pout=-1)), Vv)
N = "acc-license-upper-bound-open-at-expiry"; Vv = "accept"
R(N, add_scn(validity=rng(1000, True, EXP, False)), Vv)
N = "acc-license-uses-first-token-under-policy"; Vv = "accept"
R(N, add_scn(inputs=[own_in(), lic_in(V(2_000_000, ((LC, licname(prefix=b"A" * 16), 2), (LC, licname(1_500_000_000_000, b"B" * 16), 1))))]), Vv)
N = "acc-license-name-prefix-ignored"; Vv = "accept"
R(N, add_scn(inputs=[own_in(), lic_in(V(2_000_000, ((LC, licname(prefix=b'XXXXXXXXXXXXXXXX'), 1),)))]), Vv)
N = "acc-license-validity-end-below-expiry"; Vv = "accept"
R(N, add_scn(validity=rng(1000, True, EXP - 1, True)), Vv)
N = "acc-upgrade-honest"; Vv = "accept"
R(N, upg_scn(), Vv)
N = "acc-upgrade-without-license-input"; Vv = "accept"
R(N, upg_scn(), Vv)
N = "acc-upgrade-ignores-expired-license-and-tally-index"; Vv = "accept"
R(N, upg_scn(inputs=[own_in(), lic_in(V(2_000_000, ((LC, EXP_NAME, 1),)))], red=r_upg(tally=99)), Vv)
N = "acc-upgrade-surplus-output-value"; Vv = "accept"
R(N, upg_scn(out=[pool_out(V(5_000_000, (TA + (1001,), TB + (4000,), NFT + (1,))), 10000, up_=up(last=8))]), Vv)
N = "acc-datum-resolved-from-datum-hash"; Vv = "accept"
R(N, add_scn(inputs=[own_in(dfield=hashed()), lic_in()], datums=C.Map(((C.b(DATHASH), DATUM),))), Vv)
N = "rej-minting-purpose"; Vv = "reject"
R(N, add_scn(purpose=C.minting_script_info(PL)), Vv)
N = "rej-rewarding-purpose"; Vv = "reject"
R(N, add_scn(purpose=C.rewarding_script_info()), Vv)
N = "rej-spent-output-has-no-datum"; Vv = "reject"
R(N, ctx(r_add(), [own_in(dfield=NODATUM), lic_in()], [pool_out(ADD_VAL, 11000)], LP1000, None, None, C.spending_script_info(OWN_TX, 0, None)), Vv)
N = "rej-redeemer-unknown-constructor"; Vv = "reject"
R(N, add_scn(red=C.Constr(9, ())), Vv)
N = "rej-redeemer-constructor-five"; Vv = "reject"
R(N, add_scn(red=C.Constr(5, (I(1), I(0), I(0), I(100)))), Vv)
N = "rej-redeemer-add-missing-field"; Vv = "reject"
R(N, add_scn(red=C.Constr(2, (I(1), I(0), I(0)))), Vv)
N = "rej-redeemer-add-extra-field"; Vv = "reject"
R(N, add_scn(red=C.Constr(2, (I(1), I(0), I(0), I(100), I(5)))), Vv)
N = "rej-redeemer-swap-token-not-constr"; Vv = "reject"
R(N, swap_scn(red=C.Constr(1, (I(1), I(0), I(0), I(7), I(100)))), Vv)
N = "rej-pool-input-index-points-at-license-input"; Vv = "reject"
R(N, add_scn(red=r_add(pin=1)), Vv)
N = "rej-pool-input-index-out-of-range"; Vv = "reject"
R(N, add_scn(red=r_add(pin=5)), Vv)
N = "rej-pool-input-index-too-negative"; Vv = "reject"
R(N, add_scn(red=r_add(pin=-3)), Vv)
N = "rej-pool-output-index-out-of-range"; Vv = "reject"
R(N, add_scn(red=r_add(pout=5)), Vv)
N = "rej-pool-output-index-points-at-other-output"; Vv = "reject"
R(N, add_scn(out=[txout(pk_addr(S2), V(1_000_000), NODATUM), pool_out(ADD_VAL, 11000)]), Vv)
N = "rej-datum-spent-for-malformed"; Vv = "reject"
R(N, add_scn(datum=pstate(sf=C.Constr(3, ()))), Vv)
N = "rej-datum-fee-wrong-constructor"; Vv = "reject"
R(N, add_scn(datum=pstate(up_=C.Constr(0, (C.Constr(0, (I(1), I(100))), tok(AUT), C.b(LC), I(7))))), Vv)
N = "rej-datum-too-few-fields"; Vv = "reject"
R(N, add_scn(datum=C.Constr(0, (IM, UP, I(10000)))), Vv)
N = "rej-datum-wrong-constructor-tag"; Vv = "reject"
R(N, add_scn(datum=C.Constr(1, (IM, UP, I(10000), NIL))), Vv)
N = "rej-license-expired-upper-above-expiry"; Vv = "reject"
R(N, add_scn(validity=rng(1000, True, EXP + 1, True)), Vv)
N = "rej-license-upper-closed-at-expiry"; Vv = "reject"
R(N, add_scn(validity=rng(1000, True, EXP, True)), Vv)
N = "rej-license-unbounded-validity"; Vv = "reject"
R(N, add_scn(validity=rng(1000, True, None, True)), Vv)
N = "rej-license-first-token-expired"; Vv = "reject"
R(N, add_scn(inputs=[own_in(), lic_in(V(2_000_000, ((LC, licname(1_500_000_000_000, b"A" * 16), 1), (LC, licname(prefix=b"B" * 16), 1))))]), Vv)
N = "rej-license-policy-absent-from-input"; Vv = "reject"
R(N, add_scn(inputs=[own_in(), lic_in(V(2_000_000, ((PZ, b'x', 1),)))]), Vv)
N = "rej-license-index-out-of-range"; Vv = "reject"
R(N, add_scn(red=r_add(lic=9)), Vv)
N = "rej-swap-license-expired"; Vv = "reject"
R(N, swap_scn(inputs=[own_in(), lic_in(V(2_000_000, ((LC, EXP_NAME, 1),)))]), Vv)
N = "rej-remove-license-expired"; Vv = "reject"
R(N, rem_scn(inputs=[own_in(), lic_in(V(2_000_000, ((LC, EXP_NAME, 1),)))]), Vv)
N = "rej-add-deposit-zero"; Vv = "reject"
R(N, add_scn(red=r_add(dep=0)), Vv)
N = "rej-add-deposit-negative"; Vv = "reject"
R(N, add_scn(red=r_add(dep=-5)), Vv)
N = "rej-add-counter-deposit-b-short-by-one"; Vv = "reject"
R(N, add_scn(out=[pool_out(V(5_000_000, (TA + (1100,), TB + (4400,), NFT + (1,))), 11000)]), Vv)
N = "rej-add-deposit-a-short"; Vv = "reject"
R(N, add_scn(out=[pool_out(V(5_000_000, (TA + (1099,), TB + (4401,), NFT + (1,))), 11000)]), Vv)
N = "rej-add-output-drops-nft"; Vv = "reject"
R(N, add_scn(out=[pool_out(V(5_000_000, (TA + (1100,), TB + (4401,))), 11000)]), Vv)
N = "rej-add-output-lovelace-drops"; Vv = "reject"
R(N, add_scn(out=[pool_out(V(4_999_999, (TA + (1100,), TB + (4401,), NFT + (1,))), 11000)]), Vv)
N = "rej-add-minted-lp-one-short"; Vv = "reject"
R(N, add_scn(mint=mint_map([(PL, b'LP', 999)])), Vv)
N = "rej-add-minted-lp-one-over"; Vv = "reject"
R(N, add_scn(mint=mint_map([(PL, b'LP', 1001)])), Vv)
N = "rej-add-no-mint"; Vv = "reject"
R(N, add_scn(mint=None), Vv)
N = "rej-add-other-token-under-lp-policy"; Vv = "reject"
R(N, add_scn(mint=mint_map([(PL, b'LP', 1000), (PL, b'other', 1)])), Vv)
N = "rej-add-mint-under-other-policy-only"; Vv = "reject"
R(N, add_scn(mint=mint_map([(PZ, b'LP', 1000)])), Vv)
N = "rej-add-address-changed"; Vv = "reject"
R(N, add_scn(out=[pool_out(ADD_VAL, 11000, addr=pk_addr(S2))]), Vv)
N = "rej-add-datum-glt-not-updated"; Vv = "reject"
R(N, add_scn(out=[pool_out(ADD_VAL, 10000)]), Vv)
N = "rej-add-datum-spent-for-nothing"; Vv = "reject"
R(N, add_scn(out=[pool_out(ADD_VAL, 11000, sf=NIL)]), Vv)
N = "rej-add-datum-spent-for-other-ref"; Vv = "reject"
R(N, add_scn(out=[pool_out(ADD_VAL, 11000, sf=prev(OTHER_TX, 0))]), Vv)
N = "rej-add-datum-im-params-changed"; Vv = "reject"
R(N, add_scn(out=[pool_out(ADD_VAL, 11000, im=C.Constr(0, (tok(TA), tok((PB, b'changed')), tok(NFT), tok(LP))))]), Vv)
N = "rej-add-datum-up-params-changed"; Vv = "reject"
R(N, add_scn(out=[pool_out(ADD_VAL, 11000, up_=up(fee=(1, 50)))]), Vv)
N = "rej-add-output-datum-hash"; Vv = "reject"
R(N, add_scn(out=[pool_out(ADD_VAL, 11000, dfield=hashed())]), Vv)
N = "rej-add-output-no-datum"; Vv = "reject"
R(N, add_scn(out=[pool_out(ADD_VAL, 11000, dfield=NODATUM)]), Vv)
N = "rej-add-pool-token-a-empty"; Vv = "reject"
R(N, add_scn(inputs=[own_in(V(5_000_000, (TB + (4000,), NFT + (1,)))), lic_in()]), Vv)
N = "rej-remove-burn-zero"; Vv = "reject"
R(N, rem_scn(red=r_rem(burn=0)), Vv)
N = "rej-remove-burn-positive"; Vv = "reject"
R(N, rem_scn(red=r_rem(burn=100)), Vv)
N = "rej-remove-payout-a-too-high"; Vv = "reject"
R(N, rem_scn(out=[pool_out(V(5_000_000, (TA + (899,), TB + (3600,), NFT + (1,))), 9000)]), Vv)
N = "rej-remove-payout-b-too-high"; Vv = "reject"
R(N, rem_scn(out=[pool_out(V(5_000_000, (TA + (900,), TB + (3599,), NFT + (1,))), 9000)]), Vv)
N = "rej-remove-burn-mint-mismatch"; Vv = "reject"
R(N, rem_scn(mint=mint_map([(PL, b'LP', -999)])), Vv)
N = "rej-remove-datum-glt-not-updated"; Vv = "reject"
R(N, rem_scn(out=[pool_out(REM_VAL, 10000)]), Vv)
N = "rej-remove-no-supply"; Vv = "reject"
R(N, ctx(r_rem(), [own_in(datum=pstate(0)), lic_in()], [pool_out(REM_VAL, -1000)], mint_map([(PL, b'LP', -1000)]), None, pstate(0)), Vv)
N = "rej-swap-amount-zero"; Vv = "reject"
R(N, swap_scn(red=r_swap(amt=0)), Vv)
N = "rej-swap-amount-negative"; Vv = "reject"
R(N, swap_scn(red=r_swap(amt=-3)), Vv)
N = "rej-swap-fee-short-by-one"; Vv = "reject"
R(N, swap_scn(V(5_000_000, (TA + (1100,), TB + (3637,), NFT + (1,)))), Vv)
N = "rej-swap-payout-too-high-by-one"; Vv = "reject"
R(N, swap_scn(V(5_000_000, (TA + (1101,), TB + (3636,), NFT + (1,)))), Vv)
N = "rej-swap-b-for-a-payout-too-high"; Vv = "reject"
R(N, swap_scn(V(5_000_000, (TA + (975,), TB + (4101,), NFT + (1,))), r_swap(token=tok(TB))), Vv)
N = "rej-swap-lp-token-minted"; Vv = "reject"
R(N, swap_scn(mint=mint_map([(PL, b'LP', 1)])), Vv)
N = "rej-swap-lp-token-burnt"; Vv = "reject"
R(N, swap_scn(mint=mint_map([(PL, b'LP', -1)])), Vv)
N = "rej-swap-datum-glt-changed"; Vv = "reject"
R(N, swap_scn(out=[pool_out(SWAPA_VAL, 10001)]), Vv)
N = "rej-swap-datum-spent-for-unset"; Vv = "reject"
R(N, swap_scn(out=[pool_out(SWAPA_VAL, 10000, sf=NIL)]), Vv)
N = "rej-swap-address-changed"; Vv = "reject"
R(N, swap_scn(out=[pool_out(SWAPA_VAL, 10000, addr=pk_addr(S2))]), Vv)
N = "rej-swap-output-drops-lovelace"; Vv = "reject"
R(N, swap_scn(V(4_999_999, (TA + (1101,), TB + (3637,), NFT + (1,)))), Vv)
N = "rej-swap-fee-denominator-zero"; Vv = "reject"
R(N, ctx(r_swap(), [own_in(datum=pstate(up_=up(fee=(1, 0)))), lic_in()], [pool_out(SWAPA_VAL)], None, None, pstate(up_=up(fee=(1, 0)))), Vv)
N = "rej-upgrade-lp-token-minted"; Vv = "reject"
R(N, upg_scn(mint=mint_map([(PL, b'LP', 5)])), Vv)
N = "rej-upgrade-value-decreases"; Vv = "reject"
R(N, upg_scn(out=[pool_out(V(5_000_000, (TA + (999,), TB + (4000,), NFT + (1,))), 10000, up_=up(last=8))]), Vv)
N = "rej-upgrade-last-applied-not-bumped"; Vv = "reject"
R(N, upg_scn(out=[pool_out(IN_VAL, 10000, up_=up(last=7))]), Vv)
N = "rej-upgrade-last-applied-bumped-twice"; Vv = "reject"
R(N, upg_scn(out=[pool_out(IN_VAL, 10000, up_=up(last=9))]), Vv)
N = "rej-upgrade-address-changed"; Vv = "reject"
R(N, upg_scn(out=[pool_out(IN_VAL, 10000, up_=up(last=8), addr=pk_addr(S2))]), Vv)
N = "rej-upgrade-datum-glt-changed"; Vv = "reject"
R(N, upg_scn(out=[pool_out(IN_VAL, 10001, up_=up(last=8))]), Vv)
N = "rej-upgrade-fee-changed-in-datum"; Vv = "reject"
R(N, upg_scn(out=[pool_out(IN_VAL, 10000, up_=up(fee=(1, 50), last=8))]), Vv)
N = "rej-upgrade-spent-for-unset"; Vv = "reject"
R(N, upg_scn(out=[pool_out(IN_VAL, 10000, sf=NIL, up_=up(last=8))]), Vv)
N = "rej-upgrade-pool-input-index-wrong"; Vv = "reject"
R(N, upg_scn(red=r_upg(pin=1)), Vv)
N = "rej-datum-last-applied-not-int"; Vv = "reject"
R(N, add_scn(datum=pstate(up_=up(last=C.b(b'x')))), Vv)
N = "rej-datum-fee-numerator-bytes"; Vv = "reject"
R(N, add_scn(datum=pstate(up_=C.Constr(0, (C.Constr(1, (C.b(b'x'), I(100))), tok(AUT), C.b(LC), I(7))))), Vv)
N = "rej-datum-token-name-integer"; Vv = "reject"
R(N, add_scn(datum=pstate(im=C.Constr(0, (C.Constr(0, (C.b(PA), I(5))), tok(TB), tok(NFT), tok(LP))))), Vv)
N = "rej-datum-auth-nft-wrong-constructor"; Vv = "reject"
R(N, add_scn(datum=pstate(up_=up(auth=I(5)))), Vv)
N = "rej-datum-license-policy-integer"; Vv = "reject"
R(N, add_scn(datum=pstate(up_=up(lic=I(3)))), Vv)
N = "rej-datum-glt-bytes"; Vv = "reject"
R(N, add_scn(datum=pstate(glt=C.b(b'x'))), Vv)
N = "rej-datum-spent-for-index-bytes"; Vv = "reject"
R(N, add_scn(datum=pstate(sf=prev(OWN_TX, C.b(b'x')))), Vv)
N = "rej-datum-nothing-with-field"; Vv = "reject"
R(N, add_scn(datum=pstate(sf=C.Constr(6, (I(1),)))), Vv)
N = "rej-redeemer-swap-token-malformed-fields"; Vv = "reject"
R(N, swap_scn(red=C.Constr(1, (I(1), I(0), I(0), C.Constr(0, (C.b(PA),)), I(100)))), Vv)
N = "rej-redeemer-upgrade-tally-not-int"; Vv = "reject"
R(N, upg_scn(red=C.Constr(4, (I(0), I(0), C.b(b'x')))), Vv)
N = "rej-redeemer-upgrade-extra-field"; Vv = "reject"
R(N, upg_scn(red=C.Constr(4, (I(0), I(0), I(0), I(1)))), Vv)
N = "rej-redeemer-swap-amount-bytes"; Vv = "reject"
R(N, swap_scn(red=C.Constr(1, (I(1), I(0), I(0), tok(TA), C.b(b'x')))), Vv)
N = "rej-redeemer-bare-integer"; Vv = "reject"
R(N, add_scn(red=C.i(3)), Vv)

cases = [(n, d, dt, rd, o, a) for (n, d, dt, rd, o, a) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
