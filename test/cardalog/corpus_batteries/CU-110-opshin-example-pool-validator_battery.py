# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-110-opshin-example-pool-validator):
#   unit: CU-110-opshin-example-pool-validator
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/pool_validator.py
#   fetched blob sha: 356ca98b1f4995a9779964f18fc0d85e1e3d3fef (origin: github; bytes fetched at the pinned commit)
#   source sha256: 8fa5826aaffb55c75c89bab3c638e48bc0a1c06047630914099054bfe62241c7 (== SOURCE.md cardalog pin and fetch manifest row)
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: bare-list datum via
# un_list_data/list_elem, strict value[policy][name] reads via map_lookup/3,
# first-output scan with zero-count of earlier non-matching outputs, integer
# redeemer, arithmetic invariants).
# WIRE SHAPE (verified row-by-row against the fetched original pool_validator.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Tuple[AssetClass, AssetClass, AssetClass, PolicyId, int, int] (pool_validator.py:68-71) = a bare Data list of six
#     (opshin Tuple annotation = ListData), AssetClass = Constr 0 [symbol bytes, name bytes] (pool_validator.py:6-10)
#   redeemer: int, Swap = 0, DepositLiquidity = 1, WithdrawLiquidity = 2 (pool_validator.py:13-15)
# WIRE-DATUM: list:6 @ pool_validator.py:68-71 | none @ pool_validator.py:68-70
# WIRE-REDEEMER: int @ pool_validator.py:13-15 | Constr:0:0 (row 14 non-integer redeemer) @ pool_validator.py:67
#   row 1: pool_validator.py:119-128 (swap: pays A, takes B, product preserved: both ACCEPT)
#   row 2: pool_validator.py:39-48 (swap at the exact fee-adjusted boundary: both ACCEPT)
#   row 3: pool_validator.py:39-48 (swap one unit of B beyond the boundary: both REJECT)
#   row 4: pool_validator.py:119-128 (swap with the other sign case, A leaves and B enters: both ACCEPT)
#   row 5: pool_validator.py:121 (swap that also mints lp tokens: both REJECT)
#   row 6: pool_validator.py:120 (swap that changes minted_lp_tokens in the datum: both REJECT)
#   row 7: pool_validator.py:107-112 (deposit: lp minted, datum and invariant fit: both ACCEPT)
#   row 8: pool_validator.py:110-112 (deposit: out_minted^2 above out_a * out_b: both REJECT)
#   row 9: pool_validator.py:112 (deposit at out_minted^2 == out_a * out_b: both ACCEPT)
#   row 10: pool_validator.py:109 (deposit that mints no lp tokens: both REJECT)
#   row 11: pool_validator.py:113-118 (withdraw: lp burned, invariant fits: both ACCEPT)
#   row 12: pool_validator.py:115 (withdraw that mints lp tokens: both REJECT)
#   row 13: pool_validator.py:114 (withdraw whose datum minted_lp is wrong: both REJECT)
#   row 14: pool_validator.py:67 (redeemer is not an integer: both REJECT)
#   row 15: pool_validator.py:129-130 (redeemer 3: both REJECT)
#   row 16: pool_validator.py:101 (token_a changed in the output datum: both REJECT)
#   row 17: pool_validator.py:105 (swap_fee changed in the output datum: both REJECT)
#   row 18: pool_validator.py:104 (lp_token changed in the output datum: both REJECT)
#   row 19: pool_validator.py:82-88 (own output has no inline datum: both REJECT)
#   row 20: pool_validator.py:99-100 (own output carries a reference script: both REJECT)
#   row 21: pool_validator.py:98 (own input holds two pool NFTs: both REJECT)
#   row 22: pool_validator.py:52-54 (an earlier output holds the pool NFT with quantity 2 and is skipped: both ACCEPT)
#   row 23: pool_validator.py:52-54,19 (an earlier user output lacks the pool NFT policy, the strict subscript raises: both REJECT)
#   row 24: pool_validator.py:52-54 (the pool output comes first, a user output follows: both ACCEPT)
#   row 25: pool_validator.py:55 (no output holds the pool NFT: both REJECT)
#   row 26: pool_validator.py:52-54 (two outputs hold one pool NFT, the first is used: both ACCEPT)
#   row 27: pool_validator.py:76-77,19 (own input lacks token_b: both REJECT)
#   row 28: pool_validator.py:79-80,19 (own output lacks token_b: both REJECT)
#   row 29: pool_validator.py:62-65 (minting purpose: both REJECT)
#   row 30: pool_validator.py:68-70 (no datum on the spent input: both REJECT)
#!/usr/bin/env python3
"""Battery CU-110 OpShin pool validator (FAITHFUL).

Oracle: pinned examples/smart_contracts/pool_validator.py @ 87081774. The
datum is the opshin Tuple list [token_a, token_b, pool_nft, lp_token,
minted_lp, swap_fee]; the own output is the first output with exactly one
pool NFT (strict subscripts); Swap/Deposit/Withdraw as in the source.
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
UNIT = "CU-110-opshin-example-pool-validator"
TAG = "cu110"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OWN_TX = bytes.fromhex("aa" * 32)
OTHER_TX = bytes.fromhex("ab" * 32)
TXID = bytes.fromhex("bb" * 32)
SH = bytes.fromhex("33" * 28)
USER = bytes.fromhex("55" * 28)
B_POL = bytes.fromhex("66" * 28)
B_NAME = b"TOKB"
NFT_POL = bytes.fromhex("77" * 28)
NFT_NAME = b"pool"
LP_POL = bytes.fromhex("88" * 28)
LP_POL2 = bytes.fromhex("89" * 28)
FEE = 3
SCRIPT_ADDR = C.Constr(0, (C.Constr(1, (C.b(SH),)), C.nothing()))
USER_ADDR = C.ledger_address(USER)


def ac(sym, name):
    return C.Constr(0, (C.b(sym), C.b(name)))


TOKEN_A = ac(b"", b"")
TOKEN_B = ac(B_POL, B_NAME)
POOL_NFT = ac(NFT_POL, NFT_NAME)


def datum(minted=100, fee=FEE, token_a=TOKEN_A, lp=LP_POL):
    # opshin Tuple[...] on the wire: a bare Data list of six.
    return C.List((token_a, TOKEN_B, POOL_NFT, C.b(lp), C.i(minted), C.i(fee)))


def value(a, b, nft=1, with_b=True, extra=()):
    entries = [(C.b(b""), C.Map(((C.b(b""), C.i(a)),)))]
    if with_b:
        entries.append((C.b(B_POL), C.Map(((C.b(B_NAME), C.i(b)),))))
    if nft is not None:
        entries.append((C.b(NFT_POL), C.Map(((C.b(NFT_NAME), C.i(nft)),))))
    entries.extend(extra)
    return C.Map(tuple(entries))


def inline(d):
    return C.Constr(2, (d,))


def txout(addr, val, dat=None, refscript=None):
    return C.Constr(0, (addr, val, C.Constr(0, ()) if dat is None else inline(dat),
                        C.nothing() if refscript is None else C.just(C.b(refscript))))


def txin(tx, idx, out):
    return C.Constr(0, (C.tx_out_ref(tx, idx), out))


IN_A = IN_B = 1_000_000
D0 = datum()
OWN_IN = txin(OWN_TX, 0, txout(SCRIPT_ADDR, value(IN_A, IN_B), D0))


def pool_out(a, b, dat=None, **kw):
    return txout(SCRIPT_ADDR, value(a, b, **kw), D0 if dat is None else dat)


def mint(q, pol=LP_POL, name=NFT_NAME):
    return C.Map(()) if q == 0 else C.Map(((C.b(pol), C.Map(((C.b(name), C.i(q)),))),))


def ctx(inputs, outputs, red, dat, minted=None, info=None):
    tx = C.tx_info(inputs=list(inputs), outputs=list(outputs),
                   mint=C.Map(()) if minted is None else minted, tx_id=TXID)
    si = C.spending_script_info(OWN_TX, 0, dat) if info is None else info
    return C.script_context(tx, red, si)


def row(name, outputs, n, dat, orig, minted=None, inputs=None, red=None, info=None):
    r = C.i(n) if red is None else red
    ins = [OWN_IN] if inputs is None else inputs
    return (name, ctx(ins, outputs, r, dat, minted, info), dat, r, orig, orig)


SWAP, DEP, WDR = 0, 1, 2
cases = [
    row("swap product preserved", [pool_out(1_010_000, 990_200, datum())], SWAP, D0, "accept"),
    row("swap exact boundary", [pool_out(1_010_000, 990_129)], SWAP, D0, "accept"),
    row("swap beyond boundary", [pool_out(1_010_000, 990_128)], SWAP, D0, "reject"),
    row("swap other sign case", [pool_out(990_000, 1_010_132)], SWAP, D0, "accept"),
    row("swap that mints lp", [pool_out(1_010_000, 990_200)], SWAP, D0, "reject", minted=mint(5)),
    row("swap changing minted_lp in datum", [pool_out(1_010_000, 990_200, datum(minted=101))], SWAP, D0, "reject"),
    row("deposit", [pool_out(1_100_000, 1_100_000, datum(minted=150))], DEP, D0, "accept", minted=mint(50)),
    row("deposit invariant violated", [pool_out(100, 100, datum(minted=150))], DEP, D0, "reject", minted=mint(50)),
    row("deposit at invariant equality", [pool_out(1_000, 1_000, datum(minted=1000))], DEP, datum(minted=950), "accept", minted=mint(50), inputs=[txin(OWN_TX, 0, txout(SCRIPT_ADDR, value(IN_A, IN_B), datum(minted=950)))]),
    row("deposit minting nothing", [pool_out(1_100_000, 1_100_000, datum(minted=100))], DEP, D0, "reject"),
    row("withdraw", [pool_out(900_000, 900_000, datum(minted=70))], WDR, D0, "accept", minted=mint(-30)),
    row("withdraw minting lp", [pool_out(900_000, 900_000, datum(minted=130))], WDR, D0, "reject", minted=mint(30)),
    row("withdraw wrong datum minted", [pool_out(900_000, 900_000, datum(minted=71))], WDR, D0, "reject", minted=mint(-30)),
    row("redeemer not an integer", [pool_out(1_010_000, 990_200)], SWAP, D0, "reject", red=C.Constr(0, ())),
    row("redeemer 3", [pool_out(1_010_000, 990_200)], 3, D0, "reject"),
    row("token_a changed in out datum", [pool_out(1_010_000, 990_200, datum(token_a=ac(b"x", b"y")))], SWAP, D0, "reject"),
    row("swap_fee changed in out datum", [pool_out(1_010_000, 990_200, datum(fee=2))], SWAP, D0, "reject"),
    row("lp_token changed in out datum", [pool_out(1_010_000, 990_200, datum(lp=LP_POL2))], SWAP, D0, "reject"),
    row("own output without inline datum", [txout(SCRIPT_ADDR, value(1_010_000, 990_200))], SWAP, D0, "reject"),
    row("own output with reference script", [txout(SCRIPT_ADDR, value(1_010_000, 990_200), D0, refscript=bytes.fromhex("99" * 28))], SWAP, D0, "reject"),
    row("own input with two pool NFTs", [pool_out(1_010_000, 990_200)], SWAP, D0, "reject", inputs=[txin(OWN_TX, 0, txout(SCRIPT_ADDR, value(IN_A, IN_B, nft=2), D0))]),
    row("earlier output holds the NFT twice and is skipped", [txout(USER_ADDR, value(2_000_000, 0, nft=2)), pool_out(1_010_000, 990_200)], SWAP, D0, "accept"),
    row("earlier user output lacks the NFT policy", [txout(USER_ADDR, C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(2_000_000)),))),))), pool_out(1_010_000, 990_200)], SWAP, D0, "reject"),
    row("pool output first then user output", [pool_out(1_010_000, 990_200), txout(USER_ADDR, C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(2_000_000)),))),)))], SWAP, D0, "accept"),
    row("no output holds the NFT", [txout(SCRIPT_ADDR, value(1_010_000, 990_200, nft=None), D0)], SWAP, D0, "reject"),
    row("two outputs hold one NFT, the first is used", [pool_out(1_010_000, 990_200), pool_out(5, 5)], SWAP, D0, "accept"),
    row("own input lacks token_b", [pool_out(1_010_000, 990_200)], SWAP, D0, "reject", inputs=[txin(OWN_TX, 0, txout(SCRIPT_ADDR, value(IN_A, IN_B, with_b=False), D0))]),
    row("own output lacks token_b", [pool_out(1_010_000, 990_200, with_b=False)], SWAP, D0, "reject"),
    row("minting purpose", [pool_out(1_010_000, 990_200)], SWAP, D0, "reject", info=C.minting_script_info(SH)),
    row("spent input without datum", [pool_out(1_010_000, 990_200)], SWAP, None, "reject"),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
