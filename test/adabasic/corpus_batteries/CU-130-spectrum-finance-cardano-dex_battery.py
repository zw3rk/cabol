# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-130-spectrum-finance-cardano-dex
#   original: spectrum-finance/cardano-dex-contracts @ c25c8ab7daf52871d29efd00d3dac236cc9d6a36 : cardano-dex-contracts-onchain/ErgoDex/PContracts/PPool.hs
#   fetched blob sha: e1aa7f50b9d544acec58b613e1d9dff04423d860 (origin: github; bytes fetched at the pinned commit)
#   source sha256: d938ba79bff5c4fde578b48f73fbaf72f66757b85ead18d7ff69064b28a63391 (== SOURCE.md / .abas header)
# DEPLOYMENT: none. PoolConfig is the spending DATUM: wrapValidator (PValidators.hs:28-36) applies
# poolValidatorT to the datum, the redeemer and the context, so the config arrives as the datum
# argument, not as a deployment parameter. The constants maxLqCap (Contracts/Pool.hs:68),
# burnLqInitial (Contracts/Pool.hs:72), feeDen (PApi.hs:42) and the stake-change token name 746e
# (PConstants.hs:33) are read from the same pinned commit; PExtra/API.hs and PExtra/List.hs
# (assetClassValueOf, pValueLength, pelemAt) are the library definitions of the helpers PPool.hs calls.
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: PPool.hs:34-48 KIND PoolConfig = Constr 0 [poolNft, poolX, poolY, poolLq: AssetClass = Constr 0 [B currencySymbol, B tokenName]; feeNum: I; stakeAdminPolicy: List [B]; lqBound: I]
#   redeemer: PPool.hs:91-100 KIND PoolRedeemer = Constr 0 [action: I (Deposit 0, Redeem 1, Swap 2, Destroy 3, any other integer ChangeStakingPool, PPool.hs:60-89), selfIx: I]
# WIRE-DATUM: Constr(tags=0;arity=7)|bytes|none @ PPool.hs:34-48
# WIRE-REDEEMER: Constr(tags=0;arity=2)|int @ PPool.hs:91-100
#   row 1: PPool.hs:276-279
#   row 2: PPool.hs:278
#   row 3: PPool.hs:278
#   row 4: PPool.hs:276-279
#   row 5: PPool.hs:278
#   row 6: PPool.hs:278
#   row 7: PPool.hs:278
#   row 8: PPool.hs:278
#   row 9: PPool.hs:278
#   row 10: PPool.hs:278
#   row 11: PPool.hs:278
#   row 12: PPool.hs:252-256
#   row 13: PPool.hs:252-256
#   row 14: PPool.hs:258-261
#   row 15: PPool.hs:258-261
#   row 16: PPool.hs:246
#   row 17: PPool.hs:238-239
#   row 18: PPool.hs:238-239
#   row 19: PPool.hs:238-239
#   row 20: PPool.hs:165-175
#   row 21: PPool.hs:173
#   row 22: PPool.hs:170-173
#   row 23: PPool.hs:170-173
#   row 24: PPool.hs:165-175
#   row 25: PPool.hs:235-246
#   row 26: PPool.hs:141-162
#   row 27: PPool.hs:153
#   row 28: PPool.hs:269-272
#   row 29: PPool.hs:272
#   row 30: PPool.hs:273
#   row 31: PPool.hs:273
#   row 32: PPool.hs:271-273
#   row 33: PPool.hs:273
#   row 34: PPool.hs:273
#   row 35: PPool.hs:272
#   row 36: PPool.hs:274
#   row 37: PPool.hs:274
#   row 38: PPool.hs:247
#   row 39: PPool.hs:247
#   row 40: PPool.hs:252-256
#   row 41: PPool.hs:258-261
#   row 42: PPool.hs:246
#   row 43: PPool.hs:267-272
#   row 44: PPool.hs:272
#   row 45: PPool.hs:278
#   row 46: PPool.hs:274
#   row 47: PPool.hs:238-239
#   row 48: PPool.hs:215
#   row 49: PPool.hs:215
#   row 50: PPool.hs:215
#   row 51: PPool.hs:155-156
#   row 52: PPool.hs:215
#   row 53: PPool.hs:215
#   row 54: PPool.hs:213-215
#   row 55: PPool.hs:215
#   row 56: PPool.hs:215
#   row 57: PPool.hs:177-184
#   row 58: PPool.hs:184
#   row 59: PPool.hs:184
#   row 60: PPool.hs:183
#   row 61: PPool.hs:182
#   row 62: PPool.hs:182
#   row 63: PPool.hs:87
#   row 64: PPool.hs:87
#   row 65: PPool.hs:184
#   row 66: PPool.hs:275
#   row 67: PPool.hs:275
#   row 68: PPool.hs:275
#   row 69: PPool.hs:275
#   row 70: PPool.hs:184
#   row 71: PPool.hs:165-175
#   row 72: PPool.hs:238-239
#   row 73: PPool.hs:238-239
#   row 74: PPool.hs:198-207
#   row 75: PPool.hs:205-207
#   row 76: PPool.hs:198
#   row 77: PPool.hs:198
#   row 78: PPool.hs:198-207
#   row 79: PPool.hs:205-207
#   row 80: PPool.hs:203-207
#   row 81: PPool.hs:205-207
#   row 82: PPool.hs:205-207
#   row 83: PPool.hs:201
#   row 84: PPool.hs:62-66
#   row 85: PPool.hs:91-100
#   row 86: PPool.hs:34-48
#   row 87: PPool.hs:146-148
#!/usr/bin/env python3
"""Battery CU-130 Spectrum Finance pool validator (AdaBasic).

Oracle: pinned original PPool.hs @ c25c8ab7, poolValidatorT (:186-281), a
Plutarch Plutus V2 script, applied to the spending datum PoolConfig (:34-48),
the redeemer PoolRedeemer {action, selfIx} (:91-100) and the context
(PValidators.hs:28-36). Every row verdict was derived by hand from the cited
source lines (a source-derived oracle: the original script was not executed
on this wire) and fed as a V3-shaped context; the fields poolValidatorT reads
(inputs 0, outputs 2, mint 4, the Spending out-ref) keep their positions.
Dual-verdict rows: original and artifact coincide on every row.
denominators count honored rows only: acc=35/35 rej=52/52 disclosed=0 rows=87.

Rows NOT fed (the pinned file fixes no verdict, or the artifact is stricter /
laxer in an unreached corner): a redeemer or config with another constructor
tag or extra fields (the source reads fields by position; the artifact checks
the constructor tag 0 and tolerates trailing fields); a malformed lqBound,
feeNum or stake admin field in an arm that does not decode it (lqBound and
feeNum are read only in Swap here, the source may force them earlier);
a minting-policy-style absent ScriptInfo datum. pelemAt (:198) is the
PExtra/Plutarch library definition, not part of the pinned file; the
out-of-range and negative selfIx rows assume it traps on a list end as
head/tail of an empty list does.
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
UNIT = "CU-130-spectrum-finance-cardano-dex"
TAG = "cu130"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

M = 0x7FFFFFFFFFFFFFFF                    # maxLqCap (Contracts/Pool.hs:68)
ADA = (b"", b"")
NFT = (bytes.fromhex("a1" * 28), bytes.fromhex("4e4654"))
YT = (bytes.fromhex("b2" * 28), bytes.fromhex("5959"))
LQT = (bytes.fromhex("c3" * 28), bytes.fromhex("4c51"))
XT = (bytes.fromhex("d4" * 28), bytes.fromhex("5858"))      # a non-ADA poolX in the token-X rows
ADM0, ADM1 = bytes.fromhex("e5" * 28), bytes.fromhex("e6" * 28)
TN = bytes.fromhex("746e")                # poolStakeChangeMintTokenName (PConstants.hs:33)
SH = bytes.fromhex("aa" * 28)
SH2 = bytes.fromhex("ab" * 28)
ST = bytes.fromhex("11" * 28)
POOL_TX = bytes.fromhex("11" * 32)
W_TX = bytes.fromhex("22" * 32)
W_KEY = bytes.fromhex("bb" * 28)
RX0, RY0, LQ0 = 10_000_000, 5000, 1_000_000
BOUND = 1_000_000
FEE = 997
EXTRA1 = (bytes.fromhex("f1" * 28), b"\x01")
EXTRA2 = (bytes.fromhex("f2" * 28), b"\x02")


def ac(t):
    return C.Constr(0, (C.b(t[0]), C.b(t[1])))


def conf(x=ADA, fee=FEE, admins=(ADM0, ADM1), bound=BOUND, bound_raw=None):
    return C.Constr(0, (ac(NFT), ac(x), ac(YT), ac(LQT), C.i(fee),
                        C.List(tuple(C.b(a) for a in admins)),
                        bound_raw if bound_raw is not None else C.i(bound)))


CONF = conf()


def value(d):
    """Canonical Value from {(policy, token): quantity}: ADA first, then ascending."""
    by = {}
    for (pol, tn), q in d.items():
        by.setdefault(pol, []).append((tn, q))
    return C.Map(tuple((C.b(pol), C.Map(tuple((C.b(tn), C.i(q)) for tn, q in sorted(by[pol]))))
                       for pol in sorted(by)))


def addr(h=SH, stake=None):
    st = C.Constr(1, ()) if stake is None else C.Constr(0, (C.Constr(0, (C.Constr(0, (C.b(stake),)),)),))
    return C.Constr(0, (C.Constr(1, (C.b(h),)), st))


def key_addr(h=W_KEY):
    return C.Constr(0, (C.Constr(0, (C.b(h),)), C.Constr(1, ())))


INLINE_D = C.Constr(0, (C.i(1),))


def inl(d=INLINE_D):
    return C.Constr(2, (d,))


NODATUM = C.Constr(0, ())
HASHDATUM = C.Constr(1, (C.b(bytes.fromhex("dd" * 32)),))


def pool_val(rx=RX0, ry=RY0, lq=LQ0, nft=1, x=ADA, extra=None):
    d = {}
    if x == ADA:
        d[ADA] = rx
    else:
        d[ADA] = 2_000_000
        d[x] = rx
    d[YT] = ry
    if nft:
        d[NFT] = nft
    d[LQT] = M - lq
    d.update(extra or {})
    return d


def out(val, a=None, datum=None):
    return C.Constr(0, (a or addr(), value(val), datum or inl(), C.nothing()))


def red(action, selfix=0):
    return C.Constr(0, (C.i(action), C.i(selfix)))


def txin(txid, idx, o):
    return C.Constr(0, (C.tx_out_ref(txid, idx), o))


WALLET_IN = txin(W_TX, 0, out({ADA: 20_000_000}, a=key_addr(), datum=NODATUM))
CHANGE = out({ADA: 3_000_000}, a=key_addr(), datum=NODATUM)


def pool_in(val=None, a=None, datum=None, idx=0):
    return txin(POOL_TX, idx, out(val or pool_val(), a, datum))


def mint_map(mint):
    by = {}
    for (pol, tn), q in (mint or {}).items():
        by.setdefault(pol, []).append((tn, q))
    return C.Map(tuple((C.b(pol), C.Map(tuple((C.b(tn), C.i(q)) for tn, q in sorted(by[pol]))))
                       for pol in sorted(by)))


def tx(action=2, selfix=0, inputs=None, outputs=None, datum=CONF, redeemer=None, purpose=None, mint=None):
    """One fed row spec: the transaction, the spending datum and the redeemer."""
    return {"inputs": inputs if inputs is not None else [pool_in()],
            "outputs": outputs if outputs is not None else [out(pool_val()), CHANGE],
            "mint": mint, "datum": datum, "purpose": purpose,
            "red": redeemer if redeemer is not None else red(action, selfix)}


def CTX(s):
    info = C.tx_info(inputs=s["inputs"], outputs=s["outputs"], mint=mint_map(s["mint"]),
                     tx_id=bytes.fromhex("77" * 32))
    si = s["purpose"] if s["purpose"] is not None else C.spending_script_info(POOL_TX, 0, s["datum"])
    return C.script_context(info, s["red"], si)


def DAT(s):
    return None if (s["purpose"] is not None and s["purpose"].tag != 1) else s["datum"]


def RED(s):
    return s["red"]


# ---- scenario builders (reserve deltas over the default pool) ----
def moved(dx=0, dy=0, dlq=0, oa=None, od=None):
    """Pool successor output after reserves move by (dx, dy, dlq); oa/od override its address/datum."""
    return out(pool_val(RX0 + dx, RY0 + dy, LQ0 + dlq), a=oa, datum=od)


def mv(action, dx=0, dy=0, dlq=0, oa=None, od=None):
    return tx(action, outputs=[moved(dx, dy, dlq, oa, od), CHANGE])


DEP, RDM, SWP, DES, CHG = 0, 1, 2, 3, 4
PROP = dict(dx=1_000_000, dy=500, dlq=100_000)   # exactly proportional deposit
SWAP_IN_X = dict(dx=100_000, dy=-49)             # X in, Y out
SWAP_IN_Y = dict(dx=-19_900, dy=10)              # Y in, X out
MINT_OK = {(ADM0, TN): 1}
DESTROY_OUT = [CHANGE]
STAKED = dict(oa=addr(SH, ST))
TWO_IN = [WALLET_IN, pool_in(idx=0)]

cases = [
    ("deposit: exactly proportional (dx 1M, dy 500, dlq 100000)", CTX(s := mv(DEP, **PROP)), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:276-279 both proportionality bounds hold with equality
    ("deposit: one LQ token too many (dlq 100001)", CTX(s := mv(DEP, dx=1_000_000, dy=500, dlq=100_001)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:278 dlq * rx0 exceeds dx * lq0
    ("deposit: no LQ minted (dlq 0, a donation)", CTX(s := mv(DEP, dx=1_000_000, dy=500)), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:278 dlq = 0 satisfies both bounds
    ("redeem redeemer on the proportional deposit state", CTX(s := mv(RDM, **PROP)), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:276-279 Redeem takes the same arm as Deposit
    ("redeem: exactly proportional (dx -1M, dy -500, dlq -100000)", CTX(s := mv(RDM, dx=-1_000_000, dy=-500, dlq=-100_000)), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:278 both bounds hold with equality
    ("redeem: burns one LQ token too few (dlq -99999)", CTX(s := mv(RDM, dx=-1_000_000, dy=-500, dlq=-99_999)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:278 dlq * rx0 exceeds dx * lq0
    ("redeem: burns one LQ token more than needed (dlq -100001)", CTX(s := mv(RDM, dx=-1_000_000, dy=-500, dlq=-100_001)), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:278 a larger burn only loosens the bounds
    ("deposit: dy above proportion is fine (dy 1000)", CTX(s := mv(DEP, dx=1_000_000, dy=1000, dlq=100_000)), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:278 the Y bound is an inequality
    ("deposit: Y leg short (dy 400)", CTX(s := mv(DEP, dx=1_000_000, dy=400, dlq=100_000)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:278 dlq * ry0 exceeds dy * lq0
    ("deposit: X leg short (dx 999999)", CTX(s := mv(DEP, dx=999_999, dy=500, dlq=100_000)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:278 dlq * rx0 exceeds dx * lq0
    ("deposit: negative dx with LQ minted", CTX(s := mv(DEP, dx=-1, dy=500, dlq=100_000)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:278 dlq * rx0 exceeds a negative dx * lq0
    ("deposit: successor adds a token (value length differs)", CTX(s := tx(DEP, outputs=[out({**pool_val(RX0 + 1_000_000, RY0 + 500, LQ0 + 100_000), EXTRA1: 1}), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:252-256 noMoreTokens compares the value lengths
    ("deposit: both sides carry one extra token, different ones (same length)", CTX(s := tx(DEP, inputs=[pool_in(pool_val(extra={EXTRA1: 1}))], outputs=[out({**pool_val(RX0 + 1_000_000, RY0 + 500, LQ0 + 100_000), EXTRA2: 1}), CHANGE])), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:252-256 only the entry counts are compared
    ("deposit: successor at another script address", CTX(s := mv(DEP, oa=addr(SH2), **PROP)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:258-261 scriptPreserved compares the whole address
    ("deposit: successor with a staking part added", CTX(s := mv(DEP, oa=addr(SH, ST), **PROP)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:258-261 the staking credential must be preserved
    ("deposit: successor datum differs", CTX(s := mv(DEP, od=inl(C.Constr(0, (C.i(2),))), **PROP)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:246 confPreserved compares the inline datums
    ("deposit: successor datum is a hash, not inline", CTX(s := mv(DEP, od=HASHDATUM, **PROP)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:238-239 the successor datum must match POutputDatum
    ("deposit: spent output datum is a hash, not inline", CTX(s := tx(DEP, inputs=[pool_in(datum=HASHDATUM)], outputs=[moved(**PROP), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:238-239 the spent output datum must match POutputDatum
    ("deposit: spent output has no datum", CTX(s := tx(DEP, inputs=[pool_in(datum=NODATUM)], outputs=[moved(**PROP), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:238-239 NoOutputDatum fails the POutputDatum match
    ("deposit: no output holds the pool NFT", CTX(s := tx(DEP, outputs=[out(pool_val(RX0 + 1_000_000, RY0 + 500, LQ0 + 100_000, nft=0)), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:165-175 findPoolOutput traps without an NFT output
    ("deposit: the only NFT output holds 2 NFTs (not exactly 1)", CTX(s := tx(DEP, outputs=[out(pool_val(RX0 + 1_000_000, RY0 + 500, LQ0 + 100_000, nft=2)), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:173 amt #== 1 fails for two NFTs
    ("deposit: first NFT output holds 2, the second holds 1 and is valid", CTX(s := tx(DEP, outputs=[out(pool_val(nft=2)), moved(**PROP), CHANGE])), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:170-173 the scan skips an output whose NFT quantity is not 1
    ("deposit: first exactly-1 NFT output is the unchanged pool, the second is valid", CTX(s := tx(DEP, outputs=[out(pool_val(nft=1, lq=LQ0 + 100_001)), moved(**PROP), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:170-173 the FIRST exactly-1 NFT output is the successor and fails the LQ bound
    ("deposit: successor listed after unrelated outputs", CTX(s := tx(DEP, outputs=[CHANGE, out({ADA: 1_000_000}, a=key_addr(), datum=NODATUM), moved(**PROP)])), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:165-175 findPoolOutput scans the whole output list
    ("deposit: spending datum differs from the spent output's inline datum, successor inline equals the latter", CTX(s := tx(DEP, inputs=[pool_in(datum=inl(C.Constr(0, (C.i(7),))))], outputs=[moved(od=inl(C.Constr(0, (C.i(7),))), **PROP), CHANGE])), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:235-246 confPreserved compares the two outputs' inline datums, not the spending datum
    ("deposit: token-X pool (poolX not ADA), proportional", CTX(s := tx(DEP, datum=conf(x=XT), inputs=[pool_in(pool_val(x=XT))], outputs=[out(pool_val(RX0 + 1_000_000, RY0 + 500, LQ0 + 100_000, x=XT)), CHANGE])), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:141-162 readPoolState reads poolX by asset class
    ("deposit: token-X pool, X leg short (dx 999999)", CTX(s := tx(DEP, datum=conf(x=XT), inputs=[pool_in(pool_val(x=XT))], outputs=[out(pool_val(RX0 + 999_999, RY0 + 500, LQ0 + 100_000, x=XT)), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:153,278 the X reserve is the token quantity and the X bound fails
    ("swap X in: dx 100000, dy -49", CTX(s := mv(SWP, **SWAP_IN_X)), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:269-272 the fee-adjusted constant-product bound holds
    ("swap X in: dy -50 exceeds the fee-adjusted bound", CTX(s := mv(SWP, dx=100_000, dy=-50)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:272 -dy * (rx0 * feeDen + dxf) exceeds ry0 * dxf
    ("swap Y in: dx -19900, dy 10", CTX(s := mv(SWP, **SWAP_IN_Y)), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:273 the second branch bound holds
    ("swap Y in: dx -19901 exceeds the bound", CTX(s := mv(SWP, dx=-19_901, dy=10)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:273 -dx * (ry0 * feeDen + dyf) exceeds rx0 * dyf
    ("swap: dx 0, dy 0 takes the second branch and passes", CTX(s := mv(SWP)), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:271-273 zero < dx fails so the second branch reads 0 <= 0
    ("swap: dx 0, dy +5 passes the second branch", CTX(s := mv(SWP, dy=5)), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:273 0 <= rx0 * dyf
    ("swap: dx 0, dy -1 fails the second branch", CTX(s := mv(SWP, dy=-1)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:273 0 <= rx0 * dyf fails for a negative dy
    ("swap: both reserves grow (dx 100000, dy 10)", CTX(s := mv(SWP, dx=100_000, dy=10)), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:272 -dy * (...) is negative
    ("swap: LQ changes by +1", CTX(s := mv(SWP, dlq=1, **SWAP_IN_X)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:274 dlq #== 0 fails
    ("swap: LQ changes by -1", CTX(s := mv(SWP, dlq=-1, **SWAP_IN_X)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:274 dlq #== 0 fails
    ("swap: lqBound above 2 * reservesX (20000001)", CTX(s := tx(SWP, datum=conf(bound=20_000_001), outputs=[moved(**SWAP_IN_X), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:247 swapAllowed lqBound #<= rx0 * 2 fails
    ("swap: lqBound exactly 2 * reservesX (20000000)", CTX(s := tx(SWP, datum=conf(bound=20_000_000), outputs=[moved(**SWAP_IN_X), CHANGE])), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:247 the bound is inclusive
    ("swap: successor adds a token", CTX(s := tx(SWP, outputs=[out({**pool_val(RX0 + 100_000, RY0 - 49), EXTRA1: 1}), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:252-256 noMoreTokens fails
    ("swap: successor at another script address", CTX(s := mv(SWP, oa=addr(SH2), **SWAP_IN_X)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:258-261 scriptPreserved fails
    ("swap: successor datum differs", CTX(s := mv(SWP, od=inl(C.Constr(0, (C.i(2),))), **SWAP_IN_X)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:246 confPreserved fails
    ("swap: feeNum 0, dx 100000, dy 0", CTX(s := tx(SWP, datum=conf(fee=0), outputs=[moved(dx=100_000), CHANGE])), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:267-272 with feeNum 0 both sides are 0
    ("swap: feeNum 0, dx 100000, dy -1", CTX(s := tx(SWP, datum=conf(fee=0), outputs=[moved(dx=100_000, dy=-1), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:272 -dy * (rx0 * feeDen) exceeds 0
    ("swap state under the Redeem redeemer (Y leg negative)", CTX(s := mv(RDM, **SWAP_IN_X)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:278 dlq * ry0 exceeds a negative dy * lq0
    ("deposit state (LQ minted) under the Swap redeemer", CTX(s := mv(SWP, **PROP)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:274 dlq #== 0 fails
    ("swap: successor has no inline datum", CTX(s := mv(SWP, od=HASHDATUM, **SWAP_IN_X)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:238-239 the successor datum must match POutputDatum
    ("destroy: circulating LQ exactly 1000", CTX(s := tx(DES, inputs=[pool_in(pool_val(lq=1000))], outputs=DESTROY_OUT)), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:215 lq0 #<= burnLqInitial
    ("destroy: circulating LQ 1001", CTX(s := tx(DES, inputs=[pool_in(pool_val(lq=1001))], outputs=DESTROY_OUT)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:215 lq0 exceeds burnLqInitial
    ("destroy: circulating LQ 0", CTX(s := tx(DES, inputs=[pool_in(pool_val(lq=0))], outputs=DESTROY_OUT)), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:215 lq0 = 0 <= 1000
    ("destroy: pool holds more LQ than maxLqCap (liquidity -5)", CTX(s := tx(DES, inputs=[pool_in(pool_val(lq=-5))], outputs=DESTROY_OUT)), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:155-156,215 liquidity = maxLqCap - negLq = -5 <= 1000
    ("destroy: default pool (LQ 1000000)", CTX(s := tx(DES, outputs=DESTROY_OUT)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:215 lq0 = 1000000 exceeds burnLqInitial
    ("destroy: a successor with other reserves is ignored", CTX(s := tx(DES, inputs=[pool_in(pool_val(lq=1000))], outputs=[moved(dx=-5, dy=7), CHANGE])), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:215 Destroy reads no successor
    ("destroy: spent output without a datum", CTX(s := tx(DES, inputs=[pool_in(pool_val(lq=1000), datum=NODATUM)], outputs=DESTROY_OUT)), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:213-215 Destroy never reads the datum
    ("destroy: lqBound is bytes, never read", CTX(s := tx(DES, datum=conf(bound_raw=C.b(b'\xaa')), inputs=[pool_in(pool_val(lq=1000))], outputs=DESTROY_OUT)), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:215,241 lqBound is only read outside Destroy
    ("destroy: stake admin list empty, never read", CTX(s := tx(DES, datum=conf(admins=()), inputs=[pool_in(pool_val(lq=1000))], outputs=DESTROY_OUT)), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:215,180 stakeAdminPolicy is only read for ChangeStakingPool
    ("stake change: head admin mints 1 of 'tn'", CTX(s := tx(CHG, mint=MINT_OK, outputs=[moved(), CHANGE])), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:177-184,275 the head admin policy mints one stake-change token
    ("stake change: mint quantity 2", CTX(s := tx(CHG, mint={(ADM0, TN): 2}, outputs=[moved(), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:184 assetClassValueOf mint == 1 fails
    ("stake change: nothing minted", CTX(s := tx(CHG, outputs=[moved(), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:184 quantity 0 is not 1
    ("stake change: wrong token name", CTX(s := tx(CHG, mint={(ADM0, bytes.fromhex('746d')): 1}, outputs=[moved(), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:183 the minted asset class uses the 746e token name
    ("stake change: only the second admin policy mints", CTX(s := tx(CHG, mint={(ADM1, TN): 1}, outputs=[moved(), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:182 only phead of the admin list counts
    ("stake change: stake admin list empty", CTX(s := tx(CHG, datum=conf(admins=()), mint=MINT_OK, outputs=[moved(), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:182 phead of an empty list traps
    ("stake change: action 5 reads as ChangeStakingPool", CTX(s := tx(5, mint=MINT_OK, outputs=[moved(), CHANGE])), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:87,275 every other integer is ChangeStakingPool
    ("stake change: action -1 reads as ChangeStakingPool", CTX(s := tx(-1, mint=MINT_OK, outputs=[moved(), CHANGE])), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:87,275 a negative integer is ChangeStakingPool
    ("stake change: action 5 without the mint", CTX(s := tx(5, outputs=[moved(), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:184 the stake admin mint is required
    ("stake change: successor at a new staking address", CTX(s := tx(CHG, mint=MINT_OK, outputs=[moved(**STAKED), CHANGE])), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:275 the arm compares nothing about the successor
    ("stake change: successor datum differs", CTX(s := tx(CHG, mint=MINT_OK, outputs=[moved(od=inl(C.Constr(0, (C.i(2),)))), CHANGE])), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:275 the arm compares nothing about the successor
    ("stake change: successor reserves drained", CTX(s := tx(CHG, mint=MINT_OK, outputs=[moved(dx=-9_000_000, dy=-4000, dlq=77), CHANGE])), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:275 no reserve condition
    ("stake change: successor adds a token", CTX(s := tx(CHG, mint=MINT_OK, outputs=[out({**pool_val(), EXTRA1: 1}), CHANGE])), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:275 no token-count condition
    ("stake change: admin mint among other minted assets", CTX(s := tx(CHG, mint={(ADM0, TN): 1, (bytes.fromhex('f9' * 28), b'\x01'): 4}, outputs=[moved(), CHANGE])), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:184 assetClassValueOf reads only the (policy, name) pair
    ("stake change: no output holds the pool NFT", CTX(s := tx(CHG, mint=MINT_OK, outputs=[out(pool_val(nft=0)), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:165-175,221 findPoolOutput runs before the action dispatch
    ("stake change: successor datum is a hash", CTX(s := tx(CHG, mint=MINT_OK, outputs=[moved(od=HASHDATUM), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:238-239 the datum matches run before the action dispatch
    ("stake change: spent output datum is a hash", CTX(s := tx(CHG, mint=MINT_OK, inputs=[pool_in(datum=HASHDATUM)], outputs=[moved(), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:238-239 the datum matches run before the action dispatch
    ("identity: spent pool input at index 1, selfIx 1", CTX(s := tx(DEP, selfix=1, inputs=TWO_IN, outputs=[moved(**PROP), CHANGE])), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:198-207 selfIn is inputs[selfIx] and its out-ref is the purpose's
    ("identity: selfIx 0 points at the wallet input", CTX(s := tx(DEP, selfix=0, inputs=TWO_IN, outputs=[moved(**PROP), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:205-207 selfIdentity compares the out-refs
    ("identity: selfIx past the end of the inputs", CTX(s := tx(DEP, selfix=2, inputs=TWO_IN, outputs=[moved(**PROP), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:198 pelemAt traps past the list end
    ("identity: selfIx negative", CTX(s := tx(DEP, selfix=-1, inputs=TWO_IN, outputs=[moved(**PROP), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:198 pelemAt never reaches a negative index
    ("identity: two identical pool inputs, selfIx names the spent one", CTX(s := tx(DEP, selfix=1, inputs=[txin(bytes.fromhex('33' * 32), 0, out(pool_val())), pool_in(idx=0)], outputs=[moved(**PROP), CHANGE])), DAT(s), RED(s), "accept", "accept"),  # PPool.hs:198-207 the out-ref match picks the spent copy
    ("identity: two identical pool inputs, selfIx names the other one", CTX(s := tx(DEP, selfix=0, inputs=[txin(bytes.fromhex('33' * 32), 0, out(pool_val())), pool_in(idx=0)], outputs=[moved(**PROP), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:205-207 the other copy has another out-ref
    ("identity: purpose names an output reference absent from the inputs", CTX(s := tx(DEP, purpose=C.spending_script_info(bytes.fromhex('44' * 32), 0, CONF), outputs=[moved(**PROP), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:203-207 no input matches the purpose out-ref
    ("identity: purpose names the right transaction, wrong index", CTX(s := tx(DEP, purpose=C.spending_script_info(POOL_TX, 1, CONF), outputs=[moved(**PROP), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:205-207 the out-ref index differs
    ("identity: destroy with the wrong selfIx", CTX(s := tx(DES, selfix=0, inputs=[WALLET_IN, pool_in(pool_val(lq=1000), idx=0)], outputs=DESTROY_OUT)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:205-207,213 selfIdentity is conjoined before Destroy
    ("purpose: minting script, otherwise valid deposit", CTX(s := tx(DEP, purpose=C.minting_script_info(LQT[0]), outputs=[moved(**PROP), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:201 PSpending is the only accepted purpose
    ("redeemer: action is bytes", CTX(s := tx(DEP, redeemer=C.Constr(0, (C.b(b'\x00'), C.i(0))), outputs=[moved(**PROP), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:62-66 the action decodes with pasInt
    ("redeemer: bare integer", CTX(s := tx(DEP, redeemer=C.i(0), outputs=[moved(**PROP), CHANGE])), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:91-100,188-191 the redeemer is not a PDataRecord
    ("datum: bytes instead of the pool config (destroy)", CTX(s := tx(DES, datum=C.b(b'\x00'), inputs=[pool_in(pool_val(lq=1000))], outputs=DESTROY_OUT)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:34-48,144-148 readPoolState reads the config fields of a PoolConfig record
    ("datum: poolY asset class is an integer (destroy)", CTX(s := tx(DES, datum=C.Constr(0, (ac(NFT), ac(ADA), C.i(3), ac(LQT), C.i(997), C.List(()), C.i(1))), inputs=[pool_in(pool_val(lq=1000))], outputs=DESTROY_OUT)), DAT(s), RED(s), "reject", "reject"),  # PPool.hs:146-148 poolY must decode as an asset class
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
