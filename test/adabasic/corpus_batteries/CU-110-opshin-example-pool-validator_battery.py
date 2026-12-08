# PROVENANCE (Wave 3d-3, open-world re-expression; mechanically checked):
#   unit: CU-110-opshin-example-pool-validator
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/pool_validator.py
#   fetched blob sha: 356ca98b1f4995a9779964f18fc0d85e1e3d3fef (origin: github; bytes fetched at the pinned commit)
#   source sha256: 8fa5826aaffb55c75c89bab3c638e48bc0a1c06047630914099054bfe62241c7 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# pool_validator.py; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the datum Tuple[AssetClass, AssetClass, AssetClass, PolicyId, int, int] at pool_validator.py:68-71 is an OpShin Tuple, a bare Plutus list, not a Constr; its AssetClass items are Constr 0 [symbol, name] per pool_validator.py:6-10)
#   redeemer: pool_validator.py:13-15 KIND data Integer: Swap = 0, Deposit = 1, Withdraw = 2 (no constructor tag)
# WIRE-DATUM: list|none @ pool_validator.py:68-71
# WIRE-REDEEMER: int|Constr(tags=0;arity=0) @ pool_validator.py:13-15
#   row 1: pool_validator.py:119-128
#   row 2: pool_validator.py:39-48
#   row 3: pool_validator.py:39-48
#   row 4: pool_validator.py:39-48
#   row 5: pool_validator.py:79-80
#   row 6: pool_validator.py:51-56
#   row 7: pool_validator.py:68-70
#   row 8: pool_validator.py:46-48
#   row 9: pool_validator.py:46-48
#   row 10: pool_validator.py:121
#   row 11: pool_validator.py:120
#   row 12: pool_validator.py:105
#   row 13: pool_validator.py:46-48
#   row 14: pool_validator.py:46-48
#   row 15: pool_validator.py:107-112
#   row 16: pool_validator.py:110-112
#   row 17: pool_validator.py:108-112
#   row 18: pool_validator.py:110-112
#   row 19: pool_validator.py:108
#   row 20: pool_validator.py:109
#   row 21: pool_validator.py:109
#   row 22: pool_validator.py:74
#   row 23: pool_validator.py:74
#   row 24: pool_validator.py:113-118
#   row 25: pool_validator.py:116-118
#   row 26: pool_validator.py:116-118
#   row 27: pool_validator.py:116-118
#   row 28: pool_validator.py:115
#   row 29: pool_validator.py:115
#   row 30: pool_validator.py:114
#   row 31: pool_validator.py:51-56
#   row 32: pool_validator.py:51-56
#   row 33: pool_validator.py:18-19
#   row 34: pool_validator.py:18-19
#   row 35: pool_validator.py:51-56
#   row 36: pool_validator.py:53-54
#   row 37: pool_validator.py:53-54
#   row 38: pool_validator.py:82-88
#   row 39: pool_validator.py:82-88
#   row 40: pool_validator.py:99-100
#   row 41: pool_validator.py:101
#   row 42: pool_validator.py:102
#   row 43: pool_validator.py:103
#   row 44: pool_validator.py:104
#   row 45: pool_validator.py:98
#   row 46: pool_validator.py:76
#   row 47: pool_validator.py:80
#   row 48: pool_validator.py:98
#   row 49: pool_validator.py:63
#   row 50: pool_validator.py:68-70
#   row 51: pool_validator.py:68-70
#   row 52: pool_validator.py:13-15
#   row 53: pool_validator.py:129-130
#   row 54: pool_validator.py:67
#   row 55: pool_validator.py:62-65
#!/usr/bin/env python3
"""Value battery CU-110 OpShin pool validator (adabasic).

Oracle: pinned original OpShin/opshin @ 87081774
(examples/smart_contracts/pool_validator.py, sha256 match per SOURCE.md);
verdicts hand-derived from the source lines cited on each row.
Wire shapes: datum Tuple[AssetClass, AssetClass, AssetClass, PolicyId, int,
int] (:68-71) is the bare list [token_a, token_b, pool_nft, lp_token,
minted_lp, swap_fee] with AssetClass = Constr 0 [symbol, name] (:6-10),
resolved from the own INPUT (inline, or by hash); redeemer a data Integer
Swap 0 | Deposit 1 | Withdraw 2 (:13-15). Dual-verdict rows:
(name, ctx, datum, redeemer, orig, art).
"""
import os
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
import sys
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-110-opshin-example-pool-validator"
TAG = "cu110"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

POL_A = bytes.fromhex("a1" * 28)
POL_B = bytes.fromhex("b2" * 28)
POL_N = bytes.fromhex("c3" * 28)
POL_LP = bytes.fromhex("d4" * 28)
POL_X = bytes.fromhex("e5" * 28)
POOL_NAME = b"pool"
SCRIPT = bytes.fromhex("dd" * 28)
TXID = bytes.fromhex("aa" * 32)
TXID2 = bytes.fromhex("bb" * 32)
DHASH = bytes.fromhex("ee" * 32)


def ac(pol, name):
    return C.Constr(0, (C.b(pol), C.b(name)))


TOKEN_A = ac(POL_A, b"A")
TOKEN_B = ac(POL_B, b"B")
POOL_NFT = ac(POL_N, POOL_NAME)


def datum_of(minted=0, fee=3, a=TOKEN_A, b=TOKEN_B, nft=POOL_NFT, lp=POL_LP):
    return C.List((a, b, nft, C.b(lp), C.i(minted), C.i(fee)))


def val(*entries):
    """entries: (policy, name, qty); ada lovelace first; grouped by policy."""
    order, groups = [], {}
    for pol, name, q in entries:
        if pol not in groups:
            groups[pol] = []
            order.append(pol)
        groups[pol].append((C.b(name), C.i(q)))
    return C.Map(tuple((C.b(p), C.Map(tuple(groups[p]))) for p in order))


def pool_val(a, b, nft=1, extra=()):
    return val((b"", b"", 2_000_000), (POL_A, b"A", a), (POL_B, b"B", b),
               (POL_N, POOL_NAME, nft), *extra)


ADDR = C.Constr(0, (C.Constr(1, (C.b(SCRIPT),)), C.nothing()))
NO_SCRIPT = C.nothing()


def inline(d):
    return C.Constr(2, (d,))


def out(value, datum_field, ref_script=NO_SCRIPT):
    return C.Constr(0, (ADDR, value, datum_field, ref_script))


IN_DATUM = datum_of()
OWN = C.tx_out_ref(TXID, 0)


def pool_ctx(redeemer, *, in_val=None, in_datum=IN_DATUM, out_val=None,
             out_datum=None, outs=None, mint=None, datums=None,
             in_field="inline", si_datum="same", purpose=None,
             inputs=None, out_script=NO_SCRIPT):
    in_val = in_val if in_val is not None else pool_val(1000, 1000)
    out_val = out_val if out_val is not None else pool_val(1000, 1000)
    out_datum = out_datum if out_datum is not None else in_datum
    if in_field == "inline":
        in_f = inline(in_datum)
    elif in_field == "hash":
        in_f = C.Constr(1, (C.b(DHASH),))
    else:
        in_f = C.Constr(0, ())
    own_in = C.Constr(0, (OWN, out(in_val, in_f)))
    if outs is None:
        outs = [out(out_val, inline(out_datum), out_script)]
    info = C.tx_info(inputs=inputs if inputs is not None else [own_in],
                     outputs=outs, mint=mint, datums=datums)
    sd = in_datum if si_datum == "same" else si_datum
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, sd)
    return C.script_context(info, redeemer, si)


SWAP, DEPOSIT, WITHDRAW = C.i(0), C.i(1), C.i(2)


def lp_mint(qty, pol=POL_LP, name=POOL_NAME):
    return C.mint_value(pol, name, qty)


MINT = C.minting_script_info(bytes([5]) * 28)
BY_HASH = C.Map(((C.b(DHASH), IN_DATUM),))

cases = [
    ("acc-swap-honest", pool_ctx(SWAP, out_val=pool_val(1100, 910)), IN_DATUM, SWAP, "accept", "accept"),  # pool_validator.py:119-128 A +100 B 910: 1e12 <= 1099700*910000
    ("acc-swap-b-for-a", pool_ctx(SWAP, out_val=pool_val(910, 1100)), IN_DATUM, SWAP, "accept", "accept"),  # pool_validator.py:39-48 the symmetric direction
    ("acc-swap-no-change", pool_ctx(SWAP), IN_DATUM, SWAP, "accept", "accept"),  # pool_validator.py:39-48 fee terms zero, 1e12 <= 1e12
    ("acc-swap-generous-to-pool", pool_ctx(SWAP, out_val=pool_val(1100, 995)), IN_DATUM, SWAP, "accept", "accept"),  # pool_validator.py:39-48 the pool may take more than needed
    ("acc-swap-with-extra-foreign-asset-on-output", pool_ctx(SWAP, out_val=pool_val(1100, 910, extra=[(POL_X, b"x", 7)])), IN_DATUM, SWAP, "accept", "accept"),  # pool_validator.py:79-80 only token_a and token_b are measured
    ("acc-swap-continuing-output-after-other-nft-outputs", pool_ctx(SWAP, outs=[out(val((POL_N, POOL_NAME, 0)), inline(IN_DATUM)), out(pool_val(1100, 910), inline(IN_DATUM))]), IN_DATUM, SWAP, "accept", "accept"),  # pool_validator.py:51-56 an NFT output with quantity 0 is scanned past
    ("acc-swap-datum-by-hash", pool_ctx(SWAP, out_val=pool_val(1100, 910), in_field="hash", datums=BY_HASH), IN_DATUM, SWAP, "accept", "accept"),  # pool_validator.py:68-70 resolve_datum_unsafe by datum hash
    ("rej-swap-b-too-high", pool_ctx(SWAP, out_val=pool_val(1100, 909)), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:46-48 1099700*909000 < 1e12
    ("rej-swap-pool-drained-one-side", pool_ctx(SWAP, out_val=pool_val(1100, 500)), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:46-48 constant product falls
    ("rej-swap-with-lp-mint", pool_ctx(SWAP, mint=lp_mint(1)), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:121 Swap requires new_minted_lp == 0
    ("rej-swap-minted-lp-datum-changed", pool_ctx(SWAP, out_datum=datum_of(minted=5)), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:120 minted_lp unchanged
    ("rej-swap-fee-datum-changed", pool_ctx(SWAP, out_val=pool_val(1100, 910), out_datum=datum_of(fee=4)), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:105 swap_fee carries over
    ("rej-swap-fee-zero-datum-high-bound", pool_ctx(SWAP, in_datum=datum_of(fee=0), out_val=pool_val(1100, 909)), datum_of(fee=0), SWAP, "reject", "reject"),  # pool_validator.py:46-48 fee 0: 1100000*909000 < 1e12
    ("acc-swap-fee-zero-boundary", pool_ctx(SWAP, in_datum=datum_of(fee=0), out_val=pool_val(1100, 910)), datum_of(fee=0), SWAP, "accept", "accept"),  # pool_validator.py:46-48 fee 0: 1100000*910000 >= 1e12
    ("acc-deposit-honest", pool_ctx(DEPOSIT, out_val=pool_val(1100, 1100), out_datum=datum_of(minted=100), mint=lp_mint(100)), IN_DATUM, DEPOSIT, "accept", "accept"),  # pool_validator.py:107-112 mint 100, 100^2 <= 1100*1100
    ("acc-deposit-exact-bound", pool_ctx(DEPOSIT, out_datum=datum_of(minted=1000), mint=lp_mint(1000)), IN_DATUM, DEPOSIT, "accept", "accept"),  # pool_validator.py:110-112 out_minted^2 == out_a*out_b allowed
    ("acc-deposit-increment", pool_ctx(DEPOSIT, in_datum=datum_of(minted=500), out_val=pool_val(1100, 1100), out_datum=datum_of(minted=550), mint=lp_mint(50)), datum_of(minted=500), DEPOSIT, "accept", "accept"),  # pool_validator.py:108-112 500 + 50 = 550, 550^2 <= 1100^2
    ("rej-deposit-over-minting", pool_ctx(DEPOSIT, out_val=pool_val(1100, 1100), out_datum=datum_of(minted=1101), mint=lp_mint(1101)), IN_DATUM, DEPOSIT, "reject", "reject"),  # pool_validator.py:110-112 1101^2 > 1100*1100
    ("rej-deposit-datum-minted-wrong", pool_ctx(DEPOSIT, out_val=pool_val(1100, 1100), out_datum=datum_of(minted=90), mint=lp_mint(100)), IN_DATUM, DEPOSIT, "reject", "reject"),  # pool_validator.py:108 minted_lp + new == out datum minted
    ("rej-deposit-nothing-minted", pool_ctx(DEPOSIT, out_val=pool_val(1100, 1100)), IN_DATUM, DEPOSIT, "reject", "reject"),  # pool_validator.py:109 new_minted_lp > 0
    ("rej-deposit-negative-mint", pool_ctx(DEPOSIT, in_datum=datum_of(minted=1000), out_datum=datum_of(minted=900), mint=lp_mint(-100)), datum_of(minted=1000), DEPOSIT, "reject", "reject"),  # pool_validator.py:109 a burn is not a Deposit
    ("rej-deposit-mint-under-foreign-policy", pool_ctx(DEPOSIT, out_val=pool_val(1100, 1100), out_datum=datum_of(minted=100), mint=lp_mint(100, pol=POL_X)), IN_DATUM, DEPOSIT, "reject", "reject"),  # pool_validator.py:74 only the lp_token policy counts
    ("rej-deposit-mint-other-name", pool_ctx(DEPOSIT, out_val=pool_val(1100, 1100), out_datum=datum_of(minted=100), mint=lp_mint(100, name=b"other")), IN_DATUM, DEPOSIT, "reject", "reject"),  # pool_validator.py:74 the LP name is the pool NFT name
    ("acc-withdraw-honest", pool_ctx(WITHDRAW, in_datum=datum_of(minted=1000), out_val=pool_val(950, 950), out_datum=datum_of(minted=900), mint=lp_mint(-100)), datum_of(minted=1000), WITHDRAW, "accept", "accept"),  # pool_validator.py:113-118 burn 100, 900^2 <= 950*950
    ("acc-withdraw-exact-bound", pool_ctx(WITHDRAW, in_datum=datum_of(minted=1000), out_val=pool_val(900, 900), out_datum=datum_of(minted=900), mint=lp_mint(-100)), datum_of(minted=1000), WITHDRAW, "accept", "accept"),  # pool_validator.py:116-118 900^2 <= 900*900 allowed
    ("acc-withdraw-one-sided-reserves", pool_ctx(WITHDRAW, in_datum=datum_of(minted=1000), out_val=pool_val(1000, 810), out_datum=datum_of(minted=900), mint=lp_mint(-100)), datum_of(minted=1000), WITHDRAW, "accept", "accept"),  # pool_validator.py:116-118 1000*810 >= 900^2
    ("rej-withdraw-over-withdrawing", pool_ctx(WITHDRAW, in_datum=datum_of(minted=1000), out_val=pool_val(899, 900), out_datum=datum_of(minted=900), mint=lp_mint(-100)), datum_of(minted=1000), WITHDRAW, "reject", "reject"),  # pool_validator.py:116-118 899*900 < 900^2
    ("rej-withdraw-no-burn", pool_ctx(WITHDRAW, in_datum=datum_of(minted=1000), out_datum=datum_of(minted=1000)), datum_of(minted=1000), WITHDRAW, "reject", "reject"),  # pool_validator.py:115 new_minted_lp < 0
    ("rej-withdraw-positive-mint", pool_ctx(WITHDRAW, in_datum=datum_of(minted=1000), out_val=pool_val(1100, 1100), out_datum=datum_of(minted=1100), mint=lp_mint(100)), datum_of(minted=1000), WITHDRAW, "reject", "reject"),  # pool_validator.py:115 minting is not a Withdraw
    ("rej-withdraw-datum-minted-wrong", pool_ctx(WITHDRAW, in_datum=datum_of(minted=1000), out_val=pool_val(950, 950), out_datum=datum_of(minted=950), mint=lp_mint(-100)), datum_of(minted=1000), WITHDRAW, "reject", "reject"),  # pool_validator.py:114 1000 - 100 != 950
    ("rej-no-own-output", pool_ctx(SWAP, outs=[]), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:51-56 find_own_output falls to assert False
    ("rej-own-output-nft-quantity-zero", pool_ctx(SWAP, outs=[out(pool_val(1000, 1000, nft=0), inline(IN_DATUM))]), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:51-56 NFT quantity 0 is not the own output
    ("rej-earlier-output-lacks-nft-policy", pool_ctx(SWAP, outs=[out(val((b"", b"", 5_000_000)), C.Constr(0, ())), out(pool_val(1000, 1000), inline(IN_DATUM))]), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:18-19 value[symbol] KeyError on an earlier output
    ("rej-earlier-output-lacks-nft-name", pool_ctx(SWAP, outs=[out(val((POL_N, b"other", 1)), C.Constr(0, ())), out(pool_val(1000, 1000), inline(IN_DATUM))]), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:18-19 value[symbol][name] KeyError on an earlier output
    ("acc-later-output-without-nft-not-scanned", pool_ctx(SWAP, outs=[out(pool_val(1000, 1000), inline(IN_DATUM)), out(val((b"", b"", 5_000_000)), C.Constr(0, ()))]), IN_DATUM, SWAP, "accept", "accept"),  # pool_validator.py:51-56 outputs after the first match are never scanned
    ("acc-two-nft-outputs-first-is-own", pool_ctx(SWAP, outs=[out(pool_val(1000, 1000), inline(IN_DATUM)), out(pool_val(1000, 1000), C.Constr(0, ()))]), IN_DATUM, SWAP, "accept", "accept"),  # pool_validator.py:53-54 the first NFT output is the own output
    ("rej-two-nft-outputs-first-bad", pool_ctx(SWAP, outs=[out(pool_val(1000, 1000), C.Constr(0, ())), out(pool_val(1000, 1000), inline(IN_DATUM))]), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:53-54,82-88 the first NFT output is own, a good second one does not help
    ("rej-output-no-datum", pool_ctx(SWAP, outs=[out(pool_val(1000, 1000), C.Constr(0, ()))]), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:82-88 own output needs SomeOutputDatum
    ("rej-output-datum-hash", pool_ctx(SWAP, outs=[out(pool_val(1000, 1000), C.Constr(1, (C.b(DHASH),)))]), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:82-88 a datum hash is not SomeOutputDatum
    ("rej-output-reference-script", pool_ctx(SWAP, out_script=C.just(C.b(SCRIPT))), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:99-100 NoScriptHash required
    ("rej-output-datum-token-a-changed", pool_ctx(SWAP, out_datum=datum_of(a=ac(POL_X, b"A"))), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:101 token_a == out_token_a
    ("rej-output-datum-token-b-changed", pool_ctx(SWAP, out_datum=datum_of(b=ac(POL_X, b"B"))), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:102 token_b == out_token_b
    ("rej-output-datum-pool-nft-changed", pool_ctx(SWAP, out_datum=datum_of(nft=ac(POL_N, b"other"))), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:103 pool_nft == out_pool_nft
    ("rej-output-datum-lp-token-changed", pool_ctx(SWAP, out_datum=datum_of(lp=POL_X)), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:104 lp_token == out_lp_token
    ("rej-input-lacks-nft", pool_ctx(SWAP, in_val=val((b"", b"", 2_000_000), (POL_A, b"A", 1000), (POL_B, b"B", 1000), (POL_N, POOL_NAME, 0))), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:98 input NFT quantity must be 1
    ("rej-input-lacks-token-a", pool_ctx(SWAP, in_val=val((b"", b"", 2_000_000), (POL_B, b"B", 1000), (POL_N, POOL_NAME, 1))), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:76 own_input.value[token_a] KeyError
    ("rej-output-lacks-token-b", pool_ctx(SWAP, out_val=val((b"", b"", 2_000_000), (POL_A, b"A", 1000), (POL_N, POOL_NAME, 1))), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:80 own_output.value[token_b] KeyError
    ("rej-input-nft-quantity-two", pool_ctx(SWAP, in_val=pool_val(1000, 1000, nft=2)), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:98 input NFT quantity exactly 1
    ("rej-own-input-missing", pool_ctx(SWAP, inputs=[C.Constr(0, (C.tx_out_ref(TXID2, 3), out(pool_val(1000, 1000), inline(IN_DATUM))))]), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:63 own_spent_utxo finds no input
    ("rej-input-datum-hash-unresolved", pool_ctx(SWAP, in_field="hash"), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:68-70 resolve_datum_unsafe: hash absent from tx.datums
    ("rej-input-no-datum", pool_ctx(SWAP, in_field="none", si_datum=None), None, SWAP, "reject", "reject"),  # pool_validator.py:68-70 resolve_datum_unsafe on a datum-less input
    ("rej-redeemer-three", pool_ctx(C.i(3)), IN_DATUM, C.i(3), "reject", "reject"),  # pool_validator.py:13-15 Invalid redeemer: only Swap 0, Deposit 1, Withdraw 2
    ("rej-redeemer-negative", pool_ctx(C.i(-1)), IN_DATUM, C.i(-1), "reject", "reject"),  # pool_validator.py:129-130 -1 matches no arm
    ("rej-redeemer-constr-not-int", pool_ctx(C.Constr(0, ())), IN_DATUM, C.Constr(0, ()), "reject", "reject"),  # pool_validator.py:67 the redeemer is an int
    ("rej-minting-purpose", pool_ctx(SWAP, purpose=MINT), IN_DATUM, SWAP, "reject", "reject"),  # pool_validator.py:62-65 Invalid purpose
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
