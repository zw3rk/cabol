# PROVENANCE (Wave 3d-3 pass 3, open-world re-expression; mechanically checked):
#   unit: CU-130-spectrum-finance-cardano-dex
#   original: spectrum-finance/cardano-dex-contracts @ c25c8ab7daf52871d29efd00d3dac236cc9d6a36 : cardano-dex-contracts-onchain/ErgoDex/PContracts/PPool.hs
#   fetched blob sha: e1aa7f50b9d544acec58b613e1d9dff04423d860 (origin: github; bytes fetched at the pinned commit)
#   source sha256: d938ba79bff5c4fde578b48f73fbaf72f66757b85ead18d7ff69064b28a63391 (== SOURCE.md / .clog header)
# DEPLOYMENT: none. PoolConfig is the spending DATUM: wrapValidator
#   (PValidators.hs:24-32) applies poolValidatorT to the datum, the redeemer and the
#   context, so the config arrives as the datum argument, not as a deployment parameter.
# WIRE SHAPE (verified row-by-row against the fetched original PPool.hs;
# one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: PPool.hs:34-48 KIND PoolConfig = Constr 0 [poolNft, poolX, poolY, poolLq: AssetClass = Constr 0 [B currencySymbol, B tokenName]; feeNum: I; stakeAdminPolicy: List [B]; lqBound: I]
#   redeemer: PPool.hs:91-100 KIND PoolRedeemer = Constr 0 [action: I (Deposit 0, Redeem 1, Swap 2, Destroy 3, any other integer ChangeStakingPool, PPool.hs:60-89), selfIx: I]
# WIRE-DATUM: Constr(tags=0;arity=7)|bytes @ PPool.hs:34-48
# WIRE-REDEEMER: Constr(tags=0;arity=2)|int @ PPool.hs:91-100
#   row 1: PPool.hs:276-279 (deposit: exactly proportional (dx 1M, dy 500, dlq 100000): both ACCEPT)
#   row 2: PPool.hs:278 (deposit: one LQ token too many (dlq 100001): both REJECT)
#   row 3: PPool.hs:278 (deposit: no LQ minted (dlq 0, a donation): both ACCEPT)
#   row 4: PPool.hs:276-279 (redeem redeemer on the proportional deposit state: both ACCEPT)
#   row 5: PPool.hs:278 (redeem: exactly proportional (dx -1M, dy -500, dlq -100000): both ACCEPT)
#   row 6: PPool.hs:278 (redeem: burns one LQ token too few (dlq -99999): both REJECT)
#   row 7: PPool.hs:278 (redeem: burns one LQ token more than needed (dlq -100001): both ACCEPT)
#   row 8: PPool.hs:278 (deposit: dy above proportion is fine (dy 1000): both ACCEPT)
#   row 9: PPool.hs:278 (deposit: Y leg short (dy 400): both REJECT)
#   row 10: PPool.hs:278 (deposit: X leg short (dx 999999): both REJECT)
#   row 11: PPool.hs:278 (deposit: negative dx with LQ minted: both REJECT)
#   row 12: PPool.hs:252-256 (deposit: successor adds a token (value length differs): both REJECT)
#   row 13: PPool.hs:252-256 (deposit: both sides carry one extra token, different ones (same length): both ACCEPT)
#   row 14: PPool.hs:258-261 (deposit: successor at another script address: both REJECT)
#   row 15: PPool.hs:258-261 (deposit: successor with a staking part added: both REJECT)
#   row 16: PPool.hs:246 (deposit: successor datum differs: both REJECT)
#   row 17: PPool.hs:238-239 (deposit: successor datum is a hash, not inline: both REJECT)
#   row 18: PPool.hs:238-239 (deposit: spent output datum is a hash, not inline: both REJECT)
#   row 19: PPool.hs:238-239 (deposit: spent output has no datum: both REJECT)
#   row 20: PPool.hs:165-175 (deposit: no output holds the pool NFT: both REJECT)
#   row 21: PPool.hs:173 (deposit: the only NFT output holds 2 NFTs (not exactly 1): both REJECT)
#   row 22: PPool.hs:170-173 (deposit: first NFT output holds 2, the second holds 1 and is valid: both ACCEPT)
#   row 23: PPool.hs:170-173 (deposit: first exactly-1 NFT output is the unchanged pool, the second is valid: both REJECT)
#   row 24: PPool.hs:165-175 (deposit: successor listed after unrelated outputs: both ACCEPT)
#   row 25: PPool.hs:235-246 (deposit: spending datum differs from the spent output's inline datum, successor inline equals the latter: both ACCEPT)
#   row 26: PPool.hs:141-162 (deposit: token-X pool (poolX not ADA), proportional: both ACCEPT)
#   row 27: PPool.hs:153,278 (deposit: token-X pool, X leg short (dx 999999): both REJECT)
#   row 28: PPool.hs:269-272 (swap X in: dx 100000, dy -49: both ACCEPT)
#   row 29: PPool.hs:272 (swap X in: dy -50 exceeds the fee-adjusted bound: both REJECT)
#   row 30: PPool.hs:273 (swap Y in: dx -19900, dy 10: both ACCEPT)
#   row 31: PPool.hs:273 (swap Y in: dx -19901 exceeds the bound: both REJECT)
#   row 32: PPool.hs:271-273 (swap: dx 0, dy 0 takes the second branch and passes: both ACCEPT)
#   row 33: PPool.hs:273 (swap: dx 0, dy +5 passes the second branch: both ACCEPT)
#   row 34: PPool.hs:273 (swap: dx 0, dy -1 fails the second branch: both REJECT)
#   row 35: PPool.hs:272 (swap: both reserves grow (dx 100000, dy 10): both ACCEPT)
#   row 36: PPool.hs:274 (swap: LQ changes by +1: both REJECT)
#   row 37: PPool.hs:274 (swap: LQ changes by -1: both REJECT)
#   row 38: PPool.hs:247 (swap: lqBound above 2 * reservesX (20000001): both REJECT)
#   row 39: PPool.hs:247 (swap: lqBound exactly 2 * reservesX (20000000): both ACCEPT)
#   row 40: PPool.hs:252-256 (swap: successor adds a token: both REJECT)
#   row 41: PPool.hs:258-261 (swap: successor at another script address: both REJECT)
#   row 42: PPool.hs:246 (swap: successor datum differs: both REJECT)
#   row 43: PPool.hs:267-272 (swap: feeNum 0, dx 100000, dy 0: both ACCEPT)
#   row 44: PPool.hs:272 (swap: feeNum 0, dx 100000, dy -1: both REJECT)
#   row 45: PPool.hs:278 (swap state under the Redeem redeemer (Y leg negative): both REJECT)
#   row 46: PPool.hs:274 (deposit state (LQ minted) under the Swap redeemer: both REJECT)
#   row 47: PPool.hs:238-239 (swap: successor has no inline datum: both REJECT)
#   row 48: PPool.hs:215 (destroy: circulating LQ exactly 1000: both ACCEPT)
#   row 49: PPool.hs:215 (destroy: circulating LQ 1001: both REJECT)
#   row 50: PPool.hs:215 (destroy: circulating LQ 0: both ACCEPT)
#   row 51: PPool.hs:155-156,215 (destroy: pool holds more LQ than maxLqCap (liquidity -5): both ACCEPT)
#   row 52: PPool.hs:215 (destroy: default pool (LQ 1000000): both REJECT)
#   row 53: PPool.hs:215 (destroy: a successor with other reserves is ignored: both ACCEPT)
#   row 54: PPool.hs:213-215 (destroy: spent output without a datum: both ACCEPT)
#   row 55: PPool.hs:215,241 (destroy: lqBound is bytes, never read: both ACCEPT)
#   row 56: PPool.hs:215,180 (destroy: stake admin list empty, never read: both ACCEPT)
#   row 57: PPool.hs:177-184,275 (stake change: head admin mints 1 of 'tn': both ACCEPT)
#   row 58: PPool.hs:184 (stake change: mint quantity 2: both REJECT)
#   row 59: PPool.hs:184 (stake change: nothing minted: both REJECT)
#   row 60: PPool.hs:183 (stake change: wrong token name: both REJECT)
#   row 61: PPool.hs:182 (stake change: only the second admin policy mints: both REJECT)
#   row 62: PPool.hs:182 (stake change: stake admin list empty: both REJECT)
#   row 63: PPool.hs:87,275 (stake change: action 5 reads as ChangeStakingPool: both ACCEPT)
#   row 64: PPool.hs:87,275 (stake change: action -1 reads as ChangeStakingPool: both ACCEPT)
#   row 65: PPool.hs:184 (stake change: action 5 without the mint: both REJECT)
#   row 66: PPool.hs:275 (stake change: successor at a new staking address: both ACCEPT)
#   row 67: PPool.hs:275 (stake change: successor datum differs: both ACCEPT)
#   row 68: PPool.hs:275 (stake change: successor reserves drained: both ACCEPT)
#   row 69: PPool.hs:275 (stake change: successor adds a token: both ACCEPT)
#   row 70: PPool.hs:184 (stake change: admin mint among other minted assets: both ACCEPT)
#   row 71: PPool.hs:165-175,221 (stake change: no output holds the pool NFT: both REJECT)
#   row 72: PPool.hs:238-239 (stake change: successor datum is a hash: both REJECT)
#   row 73: PPool.hs:238-239 (stake change: spent output datum is a hash: both REJECT)
#   row 74: PPool.hs:198-207 (identity: spent pool input at index 1, selfIx 1: both ACCEPT)
#   row 75: PPool.hs:205-207 (identity: selfIx 0 points at the wallet input: both REJECT)
#   row 76: PPool.hs:198 (identity: selfIx past the end of the inputs: both REJECT)
#   row 77: PPool.hs:198 (identity: selfIx negative: both REJECT)
#   row 78: PPool.hs:198-207 (identity: two identical pool inputs, selfIx names the spent one: both ACCEPT)
#   row 79: PPool.hs:205-207 (identity: two identical pool inputs, selfIx names the other one: both REJECT)
#   row 80: PPool.hs:203-207 (identity: purpose names an output reference absent from the inputs: both REJECT)
#   row 81: PPool.hs:205-207 (identity: purpose names the right transaction, wrong index: both REJECT)
#   row 82: PPool.hs:205-207,213 (identity: destroy with the wrong selfIx: both REJECT)
#   row 83: PPool.hs:201 (purpose: minting script, otherwise valid deposit: both REJECT)
#   row 84: PPool.hs:62-66 (redeemer: action is bytes: both REJECT)
#   row 85: PPool.hs:188-191 (redeemer: bare integer: both REJECT)
#   row 86: PPool.hs:144-148 (datum: bytes instead of the pool config (destroy): both REJECT)
#   row 87: PPool.hs:146-148 (datum: poolY asset class is an integer (destroy): both REJECT)
#!/usr/bin/env python3
"""Battery CU-130 Spectrum Finance pool validator (FAITHFUL).

Oracle: pinned original PPool.hs @ c25c8ab7, poolValidatorT (:186-282), a
Plutarch Plutus V2 script, applied to the spending datum PoolConfig (:34-48),
the redeemer PoolRedeemer {action, selfIx} (:91-100) and the context
(PValidators.hs:24-35). Every row verdict was derived by hand from the cited
source lines (a source-derived oracle, written before the artifact ran) and
fed as a V3-shaped context: the source script was not executed on this wire.
Dual-verdict rows: original and artifact coincide on every row.

Rows NOT fed (the pinned file fixes no verdict, or the artifact is stricter):
a redeemer or config with another constructor tag or extra fields (the source
reads fields by position); a malformed field of a config arm that the source
reads eagerly (e.g. a byte-string lqBound outside Destroy); absent ScriptInfo
datum. pelemAt (:198) is Plutarch's library definition, not in the pinned
file; the out-of-range and negative selfIx rows assume it traps as list
head/tail of an empty list does.
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import value, txin, ctxv, shape_of, run_rows  # noqa: E402
import battery_lib_cardalog as B  # noqa: E402
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-130-spectrum-finance-cardano-dex"
TAG = "cu130"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "PPool.hs"

M = 0x7fffffffffffffff            # maxLqCap (Contracts/Pool.hs:68)
ADA = ("", "")
NFT = ("a1" * 28, "4e4654")
YT = ("b2" * 28, "5959")
LQT = ("c3" * 28, "4c51")
XT = ("d4" * 28, "5858")          # a non-ADA poolX in the token-X rows
ADM0, ADM1 = "e5" * 28, "e6" * 28
TN = "746e"                        # poolStakeChangeMintTokenName (PConstants.hs:33)
SH = "aa" * 28
SH2 = "ab" * 28
ST = "11" * 28
POOL_TX = "11" * 32
W_TX = "22" * 32
W_KEY = "bb" * 28
RX0, RY0, LQ0 = 10_000_000, 5000, 1_000_000
BOUND = 1_000_000
FEE = 997


def ac(t):
    return "Constr 0 [B #%s, B #%s]" % t


def conf(x=ADA, fee=FEE, admins=(ADM0, ADM1), bound=BOUND, bound_raw=None):
    return "Constr 0 [%s, %s, %s, %s, I %d, List [%s], %s]" % (
        ac(NFT), ac(x), ac(YT), ac(LQT), fee,
        ", ".join("B #%s" % a for a in admins),
        bound_raw if bound_raw is not None else "I %d" % bound)


CONF = conf()


def addr(h=SH, stake=None):
    st = "Constr 1 []" if stake is None else "Constr 0 [Constr 0 [Constr 0 [B #%s]]]" % stake
    return "Constr 0 [Constr 1 [B #%s], %s]" % (h, st)


def key_addr(h=W_KEY):
    return "Constr 0 [Constr 0 [B #%s], Constr 1 []]" % h


INLINE_D = "Constr 0 [I 1]"


def inl(d=INLINE_D):
    return "Constr 2 [%s]" % d


NODATUM = "Constr 0 []"
HASHDATUM = "Constr 1 [B #%s]" % ("dd" * 32)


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
    return "Constr 0 [%s, %s, %s, Constr 1 []]" % (a or addr(), value(val), datum or inl())


def red(action, selfix=0):
    return "Constr 0 [I %d, I %d]" % (action, selfix)


def spend(txid=POOL_TX, idx=0, datum=CONF):
    return "Constr 1 [Constr 0 [B #%s, I %d], Constr 0 [%s]]" % (txid, idx, datum)


WALLET_IN = txin(W_TX, 0, out({ADA: 20_000_000}, a=key_addr(), datum=NODATUM))
CHANGE = out({ADA: 3_000_000}, a=key_addr(), datum=NODATUM)


def pool_in(val=None, a=None, datum=None, idx=0):
    return txin(POOL_TX, idx, out(val or pool_val(), a, datum))


def tx(action=2, selfix=0, inputs=None, outputs=None, datum=CONF, redeemer=None,
       purpose=None, mint=None):
    """One fed context: (context, spending datum, redeemer)."""
    r = redeemer if redeemer is not None else red(action, selfix)
    c = ctxv(inputs=inputs if inputs is not None else [pool_in()],
             outputs=outputs if outputs is not None else [out(pool_val()), CHANGE],
             mint=mint, redeemer=r, purpose=purpose or spend(datum=datum))
    return (c, datum, r)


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

rows = []


def row(name, verdict, fed, cite):
    rows.append((name, verdict, verdict, fed, ORIG + ":" + cite))


# --- Deposit / Redeem (default arm, :276-279) ---
row("deposit: exactly proportional (dx 1M, dy 500, dlq 100000)", "accept", mv(DEP, **PROP), "276-279")
row("deposit: one LQ token too many (dlq 100001)", "reject", mv(DEP, dx=1_000_000, dy=500, dlq=100_001), "278")
row("deposit: no LQ minted (dlq 0, a donation)", "accept", mv(DEP, dx=1_000_000, dy=500), "278")
row("redeem redeemer on the proportional deposit state", "accept", mv(RDM, **PROP), "276-279")
row("redeem: exactly proportional (dx -1M, dy -500, dlq -100000)", "accept", mv(RDM, dx=-1_000_000, dy=-500, dlq=-100_000), "278")
row("redeem: burns one LQ token too few (dlq -99999)", "reject", mv(RDM, dx=-1_000_000, dy=-500, dlq=-99_999), "278")
row("redeem: burns one LQ token more than needed (dlq -100001)", "accept", mv(RDM, dx=-1_000_000, dy=-500, dlq=-100_001), "278")
row("deposit: dy above proportion is fine (dy 1000)", "accept", mv(DEP, dx=1_000_000, dy=1000, dlq=100_000), "278")
row("deposit: Y leg short (dy 400)", "reject", mv(DEP, dx=1_000_000, dy=400, dlq=100_000), "278")
row("deposit: X leg short (dx 999999)", "reject", mv(DEP, dx=999_999, dy=500, dlq=100_000), "278")
row("deposit: negative dx with LQ minted", "reject", mv(DEP, dx=-1, dy=500, dlq=100_000), "278")
row("deposit: successor adds a token (value length differs)", "reject",
    tx(DEP, outputs=[out({**pool_val(RX0 + 1_000_000, RY0 + 500, LQ0 + 100_000), ("f1" * 28, "01"): 1}), CHANGE]), "252-256")
row("deposit: both sides carry one extra token, different ones (same length)", "accept",
    tx(DEP, inputs=[pool_in(pool_val(extra={("f1" * 28, "01"): 1}))],
       outputs=[out({**pool_val(RX0 + 1_000_000, RY0 + 500, LQ0 + 100_000), ("f2" * 28, "02"): 1}), CHANGE]), "252-256")
row("deposit: successor at another script address", "reject", mv(DEP, oa=addr(SH2), **PROP), "258-261")
row("deposit: successor with a staking part added", "reject", mv(DEP, oa=addr(SH, ST), **PROP), "258-261")
row("deposit: successor datum differs", "reject", mv(DEP, od=inl("Constr 0 [I 2]"), **PROP), "246")
row("deposit: successor datum is a hash, not inline", "reject", mv(DEP, od=HASHDATUM, **PROP), "238-239")
row("deposit: spent output datum is a hash, not inline", "reject",
    tx(DEP, inputs=[pool_in(datum=HASHDATUM)], outputs=[moved(**PROP), CHANGE]), "238-239")
row("deposit: spent output has no datum", "reject",
    tx(DEP, inputs=[pool_in(datum=NODATUM)], outputs=[moved(**PROP), CHANGE]), "238-239")
row("deposit: no output holds the pool NFT", "reject",
    tx(DEP, outputs=[out(pool_val(RX0 + 1_000_000, RY0 + 500, LQ0 + 100_000, nft=0)), CHANGE]), "165-175")
row("deposit: the only NFT output holds 2 NFTs (not exactly 1)", "reject",
    tx(DEP, outputs=[out(pool_val(RX0 + 1_000_000, RY0 + 500, LQ0 + 100_000, nft=2)), CHANGE]), "173")
row("deposit: first NFT output holds 2, the second holds 1 and is valid", "accept",
    tx(DEP, outputs=[out(pool_val(nft=2)), moved(**PROP), CHANGE]), "170-173")
row("deposit: first exactly-1 NFT output is the unchanged pool, the second is valid", "reject",
    tx(DEP, outputs=[out(pool_val(nft=1, lq=LQ0 + 100_001)), moved(**PROP), CHANGE]), "170-173")
row("deposit: successor listed after unrelated outputs", "accept",
    tx(DEP, outputs=[CHANGE, out({ADA: 1_000_000}, a=key_addr(), datum=NODATUM), moved(**PROP)]), "165-175")
row("deposit: spending datum differs from the spent output's inline datum, successor inline equals the latter", "accept",
    tx(DEP, inputs=[pool_in(datum=inl("Constr 0 [I 7]"))], outputs=[moved(od=inl("Constr 0 [I 7]"), **PROP), CHANGE]), "235-246")
row("deposit: token-X pool (poolX not ADA), proportional", "accept",
    tx(DEP, datum=conf(x=XT),
       inputs=[pool_in(pool_val(x=XT))],
       outputs=[out(pool_val(RX0 + 1_000_000, RY0 + 500, LQ0 + 100_000, x=XT)), CHANGE]), "141-162")
row("deposit: token-X pool, X leg short (dx 999999)", "reject",
    tx(DEP, datum=conf(x=XT),
       inputs=[pool_in(pool_val(x=XT))],
       outputs=[out(pool_val(RX0 + 999_999, RY0 + 500, LQ0 + 100_000, x=XT)), CHANGE]), "153,278")

# --- Swap (:263-274) ---
row("swap X in: dx 100000, dy -49", "accept", mv(SWP, **SWAP_IN_X), "269-272")
row("swap X in: dy -50 exceeds the fee-adjusted bound", "reject", mv(SWP, dx=100_000, dy=-50), "272")
row("swap Y in: dx -19900, dy 10", "accept", mv(SWP, **SWAP_IN_Y), "273")
row("swap Y in: dx -19901 exceeds the bound", "reject", mv(SWP, dx=-19_901, dy=10), "273")
row("swap: dx 0, dy 0 takes the second branch and passes", "accept", mv(SWP), "271-273")
row("swap: dx 0, dy +5 passes the second branch", "accept", mv(SWP, dy=5), "273")
row("swap: dx 0, dy -1 fails the second branch", "reject", mv(SWP, dy=-1), "273")
row("swap: both reserves grow (dx 100000, dy 10)", "accept", mv(SWP, dx=100_000, dy=10), "272")
row("swap: LQ changes by +1", "reject", mv(SWP, dlq=1, **SWAP_IN_X), "274")
row("swap: LQ changes by -1", "reject", mv(SWP, dlq=-1, **SWAP_IN_X), "274")
row("swap: lqBound above 2 * reservesX (20000001)", "reject", tx(SWP, datum=conf(bound=20_000_001), outputs=[moved(**SWAP_IN_X), CHANGE]), "247")
row("swap: lqBound exactly 2 * reservesX (20000000)", "accept", tx(SWP, datum=conf(bound=20_000_000), outputs=[moved(**SWAP_IN_X), CHANGE]), "247")
row("swap: successor adds a token", "reject", tx(SWP, outputs=[out({**pool_val(RX0 + 100_000, RY0 - 49), ("f1" * 28, "01"): 1}), CHANGE]), "252-256")
row("swap: successor at another script address", "reject", mv(SWP, oa=addr(SH2), **SWAP_IN_X), "258-261")
row("swap: successor datum differs", "reject", mv(SWP, od=inl("Constr 0 [I 2]"), **SWAP_IN_X), "246")
row("swap: feeNum 0, dx 100000, dy 0", "accept", tx(SWP, datum=conf(fee=0), outputs=[moved(dx=100_000), CHANGE]), "267-272")
row("swap: feeNum 0, dx 100000, dy -1", "reject", tx(SWP, datum=conf(fee=0), outputs=[moved(dx=100_000, dy=-1), CHANGE]), "272")
row("swap state under the Redeem redeemer (Y leg negative)", "reject", mv(RDM, **SWAP_IN_X), "278")
row("deposit state (LQ minted) under the Swap redeemer", "reject", mv(SWP, **PROP), "274")
row("swap: successor has no inline datum", "reject", mv(SWP, od=HASHDATUM, **SWAP_IN_X), "238-239")

# --- Destroy (:215) ---
DESTROY_OUT = [CHANGE]
row("destroy: circulating LQ exactly 1000", "accept",
    tx(DES, inputs=[pool_in(pool_val(lq=1000))], outputs=DESTROY_OUT), "215")
row("destroy: circulating LQ 1001", "reject",
    tx(DES, inputs=[pool_in(pool_val(lq=1001))], outputs=DESTROY_OUT), "215")
row("destroy: circulating LQ 0", "accept",
    tx(DES, inputs=[pool_in(pool_val(lq=0))], outputs=DESTROY_OUT), "215")
row("destroy: pool holds more LQ than maxLqCap (liquidity -5)", "accept",
    tx(DES, inputs=[pool_in(pool_val(lq=-5))], outputs=DESTROY_OUT), "155-156,215")
row("destroy: default pool (LQ 1000000)", "reject", tx(DES, outputs=DESTROY_OUT), "215")
row("destroy: a successor with other reserves is ignored", "accept",
    tx(DES, inputs=[pool_in(pool_val(lq=1000))], outputs=[moved(dx=-5, dy=7), CHANGE]), "215")
row("destroy: spent output without a datum", "accept",
    tx(DES, inputs=[pool_in(pool_val(lq=1000), datum=NODATUM)], outputs=DESTROY_OUT), "213-215")
row("destroy: lqBound is bytes, never read", "accept",
    tx(DES, datum=conf(bound_raw="B #aa"), inputs=[pool_in(pool_val(lq=1000))], outputs=DESTROY_OUT), "215,241")
row("destroy: stake admin list empty, never read", "accept",
    tx(DES, datum=conf(admins=()), inputs=[pool_in(pool_val(lq=1000))], outputs=DESTROY_OUT), "215,180")

# --- ChangeStakingPool (:177-184, :275) ---
STAKED = dict(oa=addr(SH, ST))
row("stake change: head admin mints 1 of 'tn'", "accept", tx(CHG, mint=MINT_OK, outputs=[moved(), CHANGE]), "177-184,275")
row("stake change: mint quantity 2", "reject", tx(CHG, mint={(ADM0, TN): 2}, outputs=[moved(), CHANGE]), "184")
row("stake change: nothing minted", "reject", tx(CHG, outputs=[moved(), CHANGE]), "184")
row("stake change: wrong token name", "reject", tx(CHG, mint={(ADM0, "746d"): 1}, outputs=[moved(), CHANGE]), "183")
row("stake change: only the second admin policy mints", "reject", tx(CHG, mint={(ADM1, TN): 1}, outputs=[moved(), CHANGE]), "182")
row("stake change: stake admin list empty", "reject", tx(CHG, datum=conf(admins=()), mint=MINT_OK, outputs=[moved(), CHANGE]), "182")
row("stake change: action 5 reads as ChangeStakingPool", "accept", tx(5, mint=MINT_OK, outputs=[moved(), CHANGE]), "87,275")
row("stake change: action -1 reads as ChangeStakingPool", "accept", tx(-1, mint=MINT_OK, outputs=[moved(), CHANGE]), "87,275")
row("stake change: action 5 without the mint", "reject", tx(5, outputs=[moved(), CHANGE]), "184")
row("stake change: successor at a new staking address", "accept", tx(CHG, mint=MINT_OK, outputs=[moved(**STAKED), CHANGE]), "275")
row("stake change: successor datum differs", "accept", tx(CHG, mint=MINT_OK, outputs=[moved(od=inl("Constr 0 [I 2]")), CHANGE]), "275")
row("stake change: successor reserves drained", "accept", tx(CHG, mint=MINT_OK, outputs=[moved(dx=-9_000_000, dy=-4000, dlq=77), CHANGE]), "275")
row("stake change: successor adds a token", "accept",
    tx(CHG, mint=MINT_OK, outputs=[out({**pool_val(), ("f1" * 28, "01"): 1}), CHANGE]), "275")
row("stake change: admin mint among other minted assets", "accept",
    tx(CHG, mint={(ADM0, TN): 1, ("f9" * 28, "01"): 4}, outputs=[moved(), CHANGE]), "184")
row("stake change: no output holds the pool NFT", "reject",
    tx(CHG, mint=MINT_OK, outputs=[out(pool_val(nft=0)), CHANGE]), "165-175,221")
row("stake change: successor datum is a hash", "reject", tx(CHG, mint=MINT_OK, outputs=[moved(od=HASHDATUM), CHANGE]), "238-239")
row("stake change: spent output datum is a hash", "reject",
    tx(CHG, mint=MINT_OK, inputs=[pool_in(datum=HASHDATUM)], outputs=[moved(), CHANGE]), "238-239")

# --- self identity and purpose (:198-207) ---
TWO_IN = [WALLET_IN, pool_in(idx=0)]
row("identity: spent pool input at index 1, selfIx 1", "accept",
    tx(DEP, selfix=1, inputs=TWO_IN, outputs=[moved(**PROP), CHANGE]), "198-207")
row("identity: selfIx 0 points at the wallet input", "reject",
    tx(DEP, selfix=0, inputs=TWO_IN, outputs=[moved(**PROP), CHANGE]), "205-207")
row("identity: selfIx past the end of the inputs", "reject",
    tx(DEP, selfix=2, inputs=TWO_IN, outputs=[moved(**PROP), CHANGE]), "198")
row("identity: selfIx negative", "reject",
    tx(DEP, selfix=-1, inputs=TWO_IN, outputs=[moved(**PROP), CHANGE]), "198")
row("identity: two identical pool inputs, selfIx names the spent one", "accept",
    tx(DEP, selfix=1, inputs=[txin("33" * 32, 0, out(pool_val())), pool_in(idx=0)],
       outputs=[moved(**PROP), CHANGE]), "198-207")
row("identity: two identical pool inputs, selfIx names the other one", "reject",
    tx(DEP, selfix=0, inputs=[txin("33" * 32, 0, out(pool_val())), pool_in(idx=0)],
       outputs=[moved(**PROP), CHANGE]), "205-207")
row("identity: purpose names an output reference absent from the inputs", "reject",
    tx(DEP, purpose=spend(txid="44" * 32), outputs=[moved(**PROP), CHANGE]), "203-207")
row("identity: purpose names the right transaction, wrong index", "reject",
    tx(DEP, purpose=spend(idx=1), outputs=[moved(**PROP), CHANGE]), "205-207")
row("identity: destroy with the wrong selfIx", "reject",
    tx(DES, selfix=0, inputs=[WALLET_IN, pool_in(pool_val(lq=1000), idx=0)], outputs=DESTROY_OUT), "205-207,213")
row("purpose: minting script, otherwise valid deposit", "reject",
    tx(DEP, purpose="Constr 0 [B #%s]" % ("c3" * 28), outputs=[moved(**PROP), CHANGE]), "201")

# --- redeemer and datum shapes ---
row("redeemer: action is bytes", "reject", tx(DEP, redeemer="Constr 0 [B #00, I 0]", outputs=[moved(**PROP), CHANGE]), "62-66")
row("redeemer: bare integer", "reject", tx(DEP, redeemer="I 0", outputs=[moved(**PROP), CHANGE]), "188-191")
row("datum: bytes instead of the pool config (destroy)", "reject",
    tx(DES, datum="B #00", inputs=[pool_in(pool_val(lq=1000))], outputs=DESTROY_OUT), "144-148")
row("datum: poolY asset class is an integer (destroy)", "reject",
    tx(DES, datum="Constr 0 [%s, %s, I 3, %s, I 997, List [], I 1]" % (ac(NFT), ac(ADA), ac(LQT)),
       inputs=[pool_in(pool_val(lq=1000))], outputs=DESTROY_OUT), "146-148")

if __name__ == "__main__":
    br = [(n, o, a, fed, cm) for (n, o, a, fed, cm) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
