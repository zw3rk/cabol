# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-010-cardano-foundation-template-constant-pro
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : constant-product-amm/fullstack/scalus/AmmValidator.scala
#   fetched blob sha: 93b22f48bcba20f9636cbe3a1e5e8ccb5a4199ea (origin: github; bytes fetched at the pinned commit)
#   source sha256: 9ba46ada5205af7ad6c2ccbd32b5e6974009a2b45ffce174514113d099b7320d (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: AmmParams (token pair t0/t1, fee 997/1000; AmmValidator.scala:14-20)
# are `:- param` deployment values bound from the sidecar
# CU-010-cardano-foundation-template-constant-pro.params.json (SUB-PARAM-1):
# t0 = (a0*28, "TKN0"), t1 = (a1*28, "TKN1"), feeNumerator 997, feeDenominator 1000.
# SOURCE COPY: v0.2.0 open-world artifact (w3a/w3d): spend leg over user data types,
# own input by out-ref, unique continuing pool output, datum transition per action
# (empty-pool deposit verified by the floor-square-root relation), reserve binding.
# WIRE SHAPE (verified row-by-row against the fetched original AmmValidator.scala):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: case class AmmDatum(r0, r1, lpSupply) = Constr 0 [int, int, int] (AmmValidator.scala:22-27)
#   redeemer: enum AmmRedeemer: Deposit(x0, x1) = Constr 0 [int, int]; Redeem(lp) = Constr 1 [int];
#     Swap(t0In: Boolean, amountIn, minAmountOut) = Constr 2 [bool, int, int] (AmmValidator.scala:36-39)
#   accept rules: Deposit (handleDeposit :126-152), Redeem (:154-176), Swap (:178-208),
#     unique continuing pool output with inline datum (:57-63, :51-54), reserves bound (:116-123)
# WIRE-DATUM: Constr(tags=0;arity=2..3) | none @ AmmValidator.scala:22-27
# WIRE-REDEEMER: Constr(tags=0..3;arity=1..3) @ AmmValidator.scala:36-39
#   row 1: AmmValidator.scala:126-152 (valid funded Deposit: both ACCEPT)
#   row 2: AmmValidator.scala:138 (ratio mismatch: both REJECT)
#   row 3: AmmValidator.scala:151 (deposit output datum mismatch: both REJECT)
#   row 4: AmmValidator.scala:133 (zero amount: both REJECT)
#   row 5: AmmValidator.scala:144 (zero LP minted: both REJECT)
#   row 6: AmmValidator.scala:154-176 (valid Redeem: both ACCEPT)
#   row 7: AmmValidator.scala:165 (redeem above supply: both REJECT)
#   row 8: AmmValidator.scala:164 (redeem zero: both REJECT)
#   row 9: AmmValidator.scala:175 (redeem datum mismatch: both REJECT)
#   row 10: AmmValidator.scala:178-208 (valid Swap token0 in: both ACCEPT)
#   row 11: AmmValidator.scala:203 (slippage exceeded: both REJECT)
#   row 12: AmmValidator.scala:199-201 (valid Swap token1 in: both ACCEPT)
#   row 13: AmmValidator.scala:191 (zero amountIn: both REJECT)
#   row 14: AmmValidator.scala:204 (invariant violated: both REJECT)
#   row 15: AmmValidator.scala:116-119 (token0 reserve not held: both REJECT)
#   row 16: AmmValidator.scala:120-123 (token1 reserve not held: both REJECT)
#   row 17: AmmValidator.scala:62 (two identical pool outputs: both REJECT)
#   row 18: AmmValidator.scala:61 (no pool output: both REJECT)
#   row 19: AmmValidator.scala:53-54 (pool output without inline datum: both REJECT)
#   row 20: AmmValidator.scala:100 (no datum: both REJECT)
#   row 21: AmmValidator.scala:95 (redeemer tag 3: both REJECT)
#   row 22: AmmValidator.scala:58 (continuation at same hash with a stake credential: both REJECT)
#   row 23: AmmValidator.scala:136 (initial deposit into an empty pool, sqrt(100*100) = 100: both ACCEPT)
#   row 24: AmmValidator.scala:58 (pool address carries a stake credential, same on input and output: both ACCEPT)
#   row 25: AmmValidator.scala:66-86 (LP minting endpoint, delta matches: both ACCEPT)
#   row 26: AmmValidator.scala:85 (LP minting endpoint, delta mismatch: both REJECT)
#   row 27: AmmValidator.scala:94 (datum of wrong arity: both REJECT)
#   row 28: AmmValidator.scala:136 (empty pool, x0*x1 = 6, floor sqrt 2 minted: both ACCEPT)
#   row 29: AmmValidator.scala:136 (empty pool, x0*x1 = 6, claimed 3 (rounded up): both REJECT)
#   row 30: AmmValidator.scala:136 (empty pool, x0*x1 = 6, claimed 1: both REJECT)
#   row 31: AmmValidator.scala:136 (empty pool, x0*x1 = 36 perfect square, 6 minted: both ACCEPT)
#   row 32: AmmValidator.scala:136 (empty pool, x0*x1 = 36, claimed 7: both REJECT)
#   row 33: AmmValidator.scala:136 (empty pool, x0*x1 = 36, claimed 5: both REJECT)
#   row 34: AmmValidator.scala:136 (empty pool, large product, exact floor sqrt: both ACCEPT)
#   row 35: AmmValidator.scala:136 (empty pool, large product, floor sqrt plus one: both REJECT)
#   row 36: AmmValidator.scala:133 (empty pool, zero x0: both REJECT)
#   row 37: AmmValidator.scala:135-136 (lpSupply 0 with nonzero reserves still takes the sqrt branch: both ACCEPT)
#   row 38: AmmValidator.scala:88-89 (a second pool input at the same script does not block the own input: both ACCEPT)
#   row 39: AmmValidator.scala:138-144 (funded branch with negative reserves and supply, exact division: both ACCEPT)
"""Battery CU-010-cardano-foundation-template-constant-pro (FAITHFUL).

Oracle: pinned constant-product-amm AmmValidator.scala @ cbc86fc5. The spend
leg (87-124) is expressed as an open-world Prolog program: the spent input
found by the purpose out-ref (ownInput :88-89, own_out_ref + tx_input), the
unique continuing pool output at the spent input's whole address with inline
AmmDatum (findPoolOutput :57-63, :51-54; the stake part is compared, not
reconstructed), the datum transition for Deposit / Redeem / Swap (126-208),
and the reserve binding to the continuing output's real token quantities
(116-123). The empty-pool deposit mints Math.sqrt(x0*x1) (:136, Scalus
Babylonian floor square root); the artifact checks the datum's claimed
lpSupply' against L*L =< x0*x1 < (L+1)*(L+1). The LP minting endpoint
(mint, :66-86) is the module's second entry clause (multi-purpose EDispatch
over minting_script(Policy)): the pool input is the first input at the
policy credential, the continuation is unique at its whole address, and the
summed minted quantity equals the lpSupply delta (:83-85).
Oracle derivation: every row verdict is derived by hand from the cited source
lines (arithmetic done with Scalus truncating BigInt division and the floor
integer square root of Math.scala sqrt); the fee is 997/1000 from the
sidecar. 39 rows, dflt/-O1 agree.
"""
import math
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-010-cardano-foundation-template-constant-pro"
TAG = "cu010"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", UNIT + ".params.json")

H = bytes.fromhex("dd" * 28)
OTHER_H = bytes.fromhex("de" * 28)
P0 = bytes.fromhex("a0" * 28)
P1 = bytes.fromhex("a1" * 28)
T0 = b"TKN0"
T1 = b"TKN1"
LP = b"LP"
STAKE = bytes.fromhex("5a" * 28)
TXID = bytes.fromhex("aa" * 32)
NOBODY = C.Constr(0, ())          # NoOutputDatum
NOTHING = C.Constr(1, ())


def amm_datum(r0, r1, lp):
    return C.Constr(0, (C.i(r0), C.i(r1), C.i(lp)))


def deposit(x0, x1):
    return C.Constr(0, (C.i(x0), C.i(x1)))


def redeem(lp):
    return C.Constr(1, (C.i(lp),))


def swap(t0_in, amount_in, min_out):
    return C.Constr(2, (C.boolean(t0_in), C.i(amount_in), C.i(min_out)))


def value(t0=0, t1=0, lovelace=3_000_000):
    by_cs = {}
    if t0:
        by_cs[P0] = ((T0, t0),)
    if t1:
        by_cs[P1] = ((T1, t1),)
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for cs in sorted(by_cs):
        pairs.append((C.b(cs), C.Map(tuple((C.b(tn), C.i(q)) for tn, q in by_cs[cs]))))
    return C.Map(tuple(pairs))


def script_addr(h=H, stake=False):
    st = (C.Constr(0, (C.Constr(0, (C.Constr(0, (C.b(STAKE),)),)),)) if stake else NOTHING)
    return C.Constr(0, (C.Constr(1, (C.b(h),)), st))


def txout(addr, val, datum=None):
    od = NOBODY if datum is None else C.Constr(2, (datum,))
    return C.Constr(0, (addr, val, od, NOTHING))


def txin(index, out):
    return C.Constr(0, (C.tx_out_ref(TXID, index), out))


def spend_ctx(datum, redeemer, outputs, stake=False, mint=None, purpose=None):
    own = txin(0, txout(script_addr(stake=stake), value(1000, 2000), datum))
    info = C.tx_info(inputs=[own], outputs=list(outputs), tx_id=TXID,
                     mint=mint if mint is not None else C.empty_map())
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


POOL = amm_datum(1000, 2000, 100)


def pool_out(new_datum, t0, t1, stake=False, inline=True):
    return txout(script_addr(stake=stake), value(t0, t1), new_datum if inline else None)


def case(name, out_datum, t0, t1, redeemer, orig, art, cite, datum=POOL, outs=None,
         stake=False, ctxdatum=None):
    outputs = outs if outs is not None else [pool_out(out_datum, t0, t1, stake)]
    data = spend_ctx(datum, redeemer, outputs, stake=stake)
    return (name, data, datum, redeemer, orig, art, cite)


MINT = C.minting_script_info(H)
mint_ctx_ok = C.script_context(
    C.tx_info(inputs=[txin(0, txout(script_addr(), value(1000, 2000), POOL))],
              outputs=[pool_out(amm_datum(1100, 2200, 110), 1100, 2200)],
              mint=C.mint_value(H, LP, 10), tx_id=TXID),
    deposit(100, 200), MINT)
mint_ctx_bad = C.script_context(
    C.tx_info(inputs=[txin(0, txout(script_addr(), value(1000, 2000), POOL))],
              outputs=[pool_out(amm_datum(1100, 2200, 110), 1100, 2200)],
              mint=C.mint_value(H, LP, 9), tx_id=TXID),
    deposit(100, 200), MINT)
no_datum_ctx = C.script_context(
    C.tx_info(inputs=[txin(0, txout(script_addr(), value(1000, 2000), POOL))],
              outputs=[pool_out(amm_datum(1100, 2200, 110), 1100, 2200)], tx_id=TXID),
    deposit(100, 200), C.spending_script_info(TXID, 0, None))

cases = [
    # (name, data, datum, redeemer, orig, art, cite)
    case("Deposit 100/200 into 1000/2000/100 (valid)", amm_datum(1100, 2200, 110), 1100, 2200,
         deposit(100, 200), "accept", "accept", "AmmValidator.scala:126-152"),
    case("Deposit ratio mismatch 100/201", amm_datum(1100, 2201, 110), 1100, 2201,
         deposit(100, 201), "reject", "reject", "AmmValidator.scala:138"),
    case("Deposit output datum lpSupply 111 instead of 110", amm_datum(1100, 2200, 111), 1100, 2200,
         deposit(100, 200), "reject", "reject", "AmmValidator.scala:151"),
    case("Deposit zero amounts", amm_datum(1000, 2000, 100), 1000, 2000,
         deposit(0, 0), "reject", "reject", "AmmValidator.scala:133"),
    case("Deposit mints zero LP (1/2)", amm_datum(1001, 2002, 100), 1001, 2002,
         deposit(1, 2), "reject", "reject", "AmmValidator.scala:144"),
    case("Redeem 10 LP (valid)", amm_datum(900, 1800, 90), 900, 1800,
         redeem(10), "accept", "accept", "AmmValidator.scala:154-176"),
    case("Redeem 101 LP exceeds supply", amm_datum(0, 0, 0), 0, 0,
         redeem(101), "reject", "reject", "AmmValidator.scala:165"),
    case("Redeem 0 LP", amm_datum(1000, 2000, 100), 1000, 2000,
         redeem(0), "reject", "reject", "AmmValidator.scala:164"),
    case("Redeem 10 LP, output datum wrong", amm_datum(900, 1800, 91), 900, 1800,
         redeem(10), "reject", "reject", "AmmValidator.scala:175"),
    case("Swap token0 in 100, min 1 (valid, out 181)", amm_datum(1100, 1819, 100), 1100, 1819,
         swap(True, 100, 1), "accept", "accept", "AmmValidator.scala:178-208"),
    case("Swap token0 in 100, min 1000 (slippage)", amm_datum(1100, 1819, 100), 1100, 1819,
         swap(True, 100, 1000), "reject", "reject", "AmmValidator.scala:203"),
    case("Swap token1 in 100, min 40 (valid, out 47)", amm_datum(953, 2100, 100), 953, 2100,
         swap(False, 100, 40), "accept", "accept", "AmmValidator.scala:199-201"),
    case("Swap amountIn 0", amm_datum(1000, 2000, 100), 1000, 2000,
         swap(True, 0, 0), "reject", "reject", "AmmValidator.scala:191"),
    case("Swap token0 in 100, datum claims out 182 (invariant)", amm_datum(1100, 1818, 100), 1100, 1818,
         swap(True, 100, 1), "reject", "reject", "AmmValidator.scala:204"),
    case("Redeem valid datum, output holds only 899 token0", amm_datum(900, 1800, 90), 899, 1800,
         redeem(10), "reject", "reject", "AmmValidator.scala:116-119"),
    case("Redeem valid datum, output holds only 1799 token1", amm_datum(900, 1800, 90), 900, 1799,
         redeem(10), "reject", "reject", "AmmValidator.scala:120-123"),
    case("Redeem 10 LP, two byte-identical pool outputs", None, 0, 0, redeem(10),
         "reject", "reject", "AmmValidator.scala:62",
         outs=[pool_out(amm_datum(900, 1800, 90), 900, 1800),
               pool_out(amm_datum(900, 1800, 90), 900, 1800)]),
    case("Redeem 10 LP, no pool output at all", None, 0, 0, redeem(10),
         "reject", "reject", "AmmValidator.scala:61",
         outs=[txout(script_addr(OTHER_H), value(900, 1800), amm_datum(900, 1800, 90))]),
    case("Redeem 10 LP, pool output without inline datum", None, 900, 1800, redeem(10),
         "reject", "reject", "AmmValidator.scala:53-54",
         outs=[pool_out(None, 900, 1800, inline=False)]),
    ("no spent datum (Nothing)", no_datum_ctx, None, deposit(100, 200),
     "reject", "reject", "AmmValidator.scala:100"),
    case("redeemer tag 3", amm_datum(1100, 2200, 110), 1100, 2200,
         C.Constr(3, (C.i(1),)), "reject", "reject", "AmmValidator.scala:95"),
    case("Redeem 10 LP, continuation at same hash with a stake credential (input stake-less)",
         None, 900, 1800, redeem(10), "reject", "reject", "AmmValidator.scala:58",
         outs=[pool_out(amm_datum(900, 1800, 90), 900, 1800, stake=True)]),
    case("initial Deposit 100/100 into empty pool (sqrt 100)", amm_datum(100, 100, 100), 100, 100,
         deposit(100, 100), "accept", "accept", "AmmValidator.scala:136",
         datum=amm_datum(0, 0, 0)),
    case("Redeem 10 LP, pool address with stake credential on input and output",
         amm_datum(900, 1800, 90), 900, 1800, redeem(10), "accept", "accept",
         "AmmValidator.scala:58", stake=True),
    ("LP minting endpoint, minted +10 = lpSupply' - lpSupply (110-100)", mint_ctx_ok, POOL, deposit(100, 200),
     "accept", "accept", "AmmValidator.scala:66-86"),
    ("LP minting endpoint, minted +9 vs delta 10", mint_ctx_bad, POOL, deposit(100, 200),
     "reject", "reject", "AmmValidator.scala:85"),
    case("datum of wrong arity Constr 0 [int, int]", amm_datum(1100, 2200, 110), 1100, 2200,
         deposit(100, 200), "reject", "reject", "AmmValidator.scala:94",
         datum=C.Constr(0, (C.i(1000), C.i(2000)))),
]

BIG0, BIG1 = 123456789, 987654321
BIGL = math.isqrt(BIG0 * BIG1)
EMPTY = amm_datum(0, 0, 0)
NEG = amm_datum(-5, -5, -5)


def empty_dep(name, x0, x1, claimed, orig, cite, datum=EMPTY):
    new = amm_datum(datum.fields[0].value + x0, datum.fields[1].value + x1, claimed)
    return case(name, new, new.fields[0].value, new.fields[1].value, deposit(x0, x1),
                orig, orig, cite, datum=datum)


second_pool_in = txin(5, txout(script_addr(), value(7, 7), amm_datum(7, 7, 7)))


def two_input_ctx():
    own = txin(0, txout(script_addr(), value(1000, 2000), POOL))
    info = C.tx_info(inputs=[second_pool_in, own],
                     outputs=[pool_out(amm_datum(900, 1800, 90), 900, 1800)], tx_id=TXID)
    return C.script_context(info, redeem(10), C.spending_script_info(TXID, 0, POOL))


cases += [
    empty_dep("empty pool 2*3: floor sqrt 2", 2, 3, 2, "accept", "AmmValidator.scala:136"),
    empty_dep("empty pool 2*3: claimed 3 (rounded up)", 2, 3, 3, "reject", "AmmValidator.scala:136"),
    empty_dep("empty pool 2*3: claimed 1", 2, 3, 1, "reject", "AmmValidator.scala:136"),
    empty_dep("empty pool 4*9: exact 6", 4, 9, 6, "accept", "AmmValidator.scala:136"),
    empty_dep("empty pool 4*9: claimed 7", 4, 9, 7, "reject", "AmmValidator.scala:136"),
    empty_dep("empty pool 4*9: claimed 5", 4, 9, 5, "reject", "AmmValidator.scala:136"),
    empty_dep("empty pool large product exact floor sqrt", BIG0, BIG1, BIGL, "accept", "AmmValidator.scala:136"),
    empty_dep("empty pool large product floor sqrt + 1", BIG0, BIG1, BIGL + 1, "reject", "AmmValidator.scala:136"),
    case("empty pool deposit with zero x0", amm_datum(0, 5, 0), 0, 5, deposit(0, 5),
         "reject", "reject", "AmmValidator.scala:133", datum=EMPTY),
    empty_dep("lpSupply 0 with reserves 5/5 deposit 100/100", 100, 100, 100, "accept",
              "AmmValidator.scala:135-136", datum=amm_datum(5, 5, 0)),
    ("second pool input at the same script", two_input_ctx(), POOL, redeem(10),
     "accept", "accept", "AmmValidator.scala:88-89"),
    case("funded branch negative state 10/10 into -5/-5/-5", amm_datum(5, 5, 5), 5, 5,
         deposit(10, 10), "accept", "accept", "AmmValidator.scala:138-144", datum=NEG),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    b = d = disclosed = 0
    fails = 0
    agree = True
    for name, data, datum, redeemer, orig, art, cite in cases:
        ds, rs = B.wire_shape(datum), B.wire_shape(redeemer)
        got = {lvl: (B.run(arts[lvl], data) if arts[lvl]
                     else "NO-ARTIFACT") for lvl in ("dflt", "o1")}
        flag = ""
        if got["dflt"] != got["o1"]:
            agree = False
            flag += " DFLT-O1-SPLIT"
        if got["dflt"] != art or got["o1"] != art:
            fails += 1
            flag += " ART-MISMATCH"
        if orig == "accept" and art == "accept":
            b += 1
        elif orig == "reject" and art == "reject":
            d += 1
        else:
            disclosed += 1
        print("ROW %s\t%s\tdatum=%s redeemer=%s original_verdict=%s "
              "artifact_verdict=%s dflt=%s o1=%s%s"
              % (TAG, name, ds, rs, orig, art, got["dflt"], got["o1"], flag),
              flush=True)
    ok = (fails == 0 and agree)
    total = len(cases)
    print("BATTERY-RESULT: %s %s rows=%d b=%d d=%d disclosed=%d "
          "dflt_o1_agree=%s" % (UNIT, "PASS" if ok else "FAIL",
                                total, b, d, disclosed, agree),
          flush=True)
    raise SystemExit(0 if ok else 1)
