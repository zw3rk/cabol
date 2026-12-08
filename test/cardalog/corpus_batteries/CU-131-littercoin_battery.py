# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-131-littercoin):
#   unit: CU-131-littercoin
#   original: lley154/littercoin @ 1e5a9a71d27d493292766601f76a2118124a4fac : src/lcValidator.hl
#   fetched blob sha: a1a2f61b3866b17dd679db94dedd43630ef0cca3 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 85592aafe041018bd6dda5e75898a57fec6118672a883a528623df8ffbd5ab80 (== SOURCE.md cardalog pin and fetch manifest row)
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: own_script_hash/3 +
# count_all over script-locked outputs, out_value_data/map_entry exact Value
# equality, tx_mint_data exact mint equality, positional first/second merchant
# outputs, bare-list datum).
# WIRE SHAPE (verified row-by-row against the fetched original lcValidator.hl):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: struct Datum { adaAmount: Int, lcAmount: Int } = List [int, int]
#     (lcValidator.hl:3-5; Helios 0.12.x multi-field struct encoding -
#     lley154/littercoin pins @hyperionbt/helios 0.12.12)
#   redeemer: enum Redeemer AddAda = Constr 0 [] | Mint = Constr 1 []
#     | Burn { pkhBA, tnBA } = Constr 2 [bytes, bytes] (lcValidator.hl:12-19)
# WIRE-DATUM: list:2 @ lcValidator.hl:3-5 | none @ lcValidator.hl:57
# WIRE-REDEEMER: Constr(tags=0..2;arity=0..2) @ lcValidator.hl:12-19
#   row 1: lcValidator.hl:65-88 (AddAda: delta 3 ada, 3 rewards minted, custody holds: both ACCEPT)
#   row 2: lcValidator.hl:80 (AddAda delta one lovelace below minAda: both REJECT)
#   row 3: lcValidator.hl:80 (AddAda delta exactly minAda mints 2 rewards: both ACCEPT)
#   row 4: lcValidator.hl:72,81 (AddAda delta 2.5 ada truncates to 2 rewards: both ACCEPT)
#   row 5: lcValidator.hl:81 (AddAda rewards minted one short: both REJECT)
#   row 6: lcValidator.hl:81 (AddAda nothing minted: both REJECT)
#   row 7: lcValidator.hl:81 (AddAda extra foreign token minted beside the rewards: both REJECT)
#   row 8: lcValidator.hl:79 (AddAda locked value lacks the thread token: both REJECT)
#   row 9: lcValidator.hl:79 (AddAda locked lovelace differs from the datum: both REJECT)
#   row 10: lcValidator.hl:79 (AddAda locked value carries an extra token: both REJECT)
#   row 11: lcValidator.hl:66,85-86 (AddAda no output locked by the validator: both REJECT)
#   row 12: lcValidator.hl:66 (AddAda two outputs locked by the validator: both REJECT)
#   row 13: lcValidator.hl:83 (AddAda continuation carries a datum hash, not inline: both REJECT)
#   row 14: lcValidator.hl:89-116 (Mint: 3 littercoin minted, owner signs: both ACCEPT)
#   row 15: lcValidator.hl:105 (Mint with a changed ada amount: both REJECT)
#   row 16: lcValidator.hl:107 (Mint quantity differs from the datum delta: both REJECT)
#   row 17: lcValidator.hl:108 (Mint without the owner signature: both REJECT)
#   row 18: lcValidator.hl:109 (Mint zero littercoin: both REJECT)
#   row 19: lcValidator.hl:109 (Mint delta equal to the ada amount, strict upper bound: both REJECT)
#   row 20: lcValidator.hl:109 (Mint delta one below the ada amount: both ACCEPT)
#   row 21: lcValidator.hl:117-160 (Burn: 2 littercoin burned, withdraw 4 ada, merchant paid: both ACCEPT)
#   row 22: lcValidator.hl:126,146 (Burn withdraw below minAda: both REJECT)
#   row 23: lcValidator.hl:147 (Burn datum ada decrease differs from the withdrawal: both REJECT)
#   row 24: lcValidator.hl:148 (Burn burns one littercoin too few: both REJECT)
#   row 25: lcValidator.hl:148 (Burn mints positive littercoin: both REJECT)
#   row 26: lcValidator.hl:149 (Burn only one output to the merchant: both REJECT)
#   row 27: lcValidator.hl:150 (Burn first merchant output lacks the merchant token: both REJECT)
#   row 28: lcValidator.hl:150-151 (Burn merchant outputs in swapped order: both REJECT)
#   row 29: lcValidator.hl:150 (Burn first merchant output one lovelace over minAda: both REJECT)
#   row 30: lcValidator.hl:151 (Burn second merchant output differs from the withdrawal: both REJECT)
#   row 31: lcValidator.hl:129-130,149-151 (Burn merchant outputs interleaved with other outputs: both ACCEPT)
#   row 32: lcValidator.hl:149 (Burn a third merchant output is allowed: both ACCEPT)
#   row 33: lcValidator.hl:153 (Burn without the owner signature: both REJECT)
#   row 34: lcValidator.hl:152 (Burn locked lovelace differs from the datum: both REJECT)
#   row 35: lcValidator.hl:129-130 (Burn outputs go to another key than the redeemer names: both REJECT)
#   row 36: lcValidator.hl:7-9,126 (Burn with lcAmount 0 divides by zero: both REJECT)
#   row 37: lcValidator.hl:57 (absent spending datum: both REJECT)
#   row 38: lcValidator.hl:1 (minting purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-131 littercoin (FAITHFUL: AddAda, Mint and Burn legs exact).

Oracle: pinned src/lcValidator.hl @ 1e5a9a71. Every leg needs exactly one
output locked by the validator whose inline datum decodes; custody
(value locked == thread token + outDat.adaAmount lovelace), mint equality
and the leg arithmetic follow lines 65-160. Verdicts are derived from the
source text at the cited lines.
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
UNIT = "CU-131-littercoin"
TAG = "cu131"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TT_MPH = bytes.fromhex("7cde2c528ab729454520b42c6116f67e312f15c004452cca40a493fd")
TT_NAME = b"Thread Token Littercoin"
LC_MPH = bytes.fromhex("1a1df02adf31cb98acbc7183429948be151715dcd853f529c6035d04")
LC_NAME = b"Littercoin"
REWARDS_MPH = bytes.fromhex("8c74386d45ae55d78f2494e2496af7dac397d65850da6206a547be33")
REWARDS_NAME = b"Donation Rewards Littercoin"
MERCH_MPH = bytes.fromhex("10009086d699dfdd386ab1ddbfb6d6492228e039172f78af780f4686")
OWNER = bytes.fromhex("b9abcf6867519e28042048aa11207214a52e6d5d3288b752d1c27682")
MERCHANT = bytes.fromhex("77" * 28)
OTHER_KEY = bytes.fromhex("78" * 28)
VHASH = bytes.fromhex("55" * 28)
OTHER_SCRIPT = bytes.fromhex("56" * 28)
MERCH_TOKEN = b"merchant-1"
TXID = bytes.fromhex("ab" * 32)
ONE_ADA = 1_000_000
MIN_ADA = 2_000_000


def script_addr(h=VHASH):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


def key_addr(pkh):
    return C.Constr(0, (C.Constr(0, (C.b(pkh),)), C.nothing()))


def value(assets):
    by = {}
    for pol, tok, qty in assets:
        by.setdefault(pol, []).append((tok, qty))
    return C.Map(tuple((C.b(p), C.Map(tuple((C.b(t), C.i(q)) for t, q in ts)))
                       for p, ts in by.items()))


def inline(d):
    return C.Constr(2, (d,))


def datum(ada, lc):
    return C.List((C.i(ada), C.i(lc)))


def txout(addr, assets, dat=None):
    return C.Constr(0, (addr, value(assets),
                        C.Constr(0, ()) if dat is None else dat, C.nothing()))


def locked(ada, dat, extra=(), tt=True):
    assets = [(b"", b"", ada)]
    if tt:
        assets.append((TT_MPH, TT_NAME, 1))
    return txout(script_addr(), assets + list(extra), dat)


def mint(*entries):
    return value(list(entries)) if entries else C.Map(())


def ctx(in_datum, outputs, minted=None, signers=(), redeemer=None, own_ada=2_000_000):
    own_in = C.Constr(0, (C.tx_out_ref(TXID, 0),
                          txout(script_addr(), [(b"", b"", own_ada), (TT_MPH, TT_NAME, 1)],
                                inline(in_datum) if in_datum is not None else None)))
    info = C.tx_info(inputs=[own_in], outputs=list(outputs),
                     mint=C.Map(()) if minted is None else minted,
                     signatories=list(signers), tx_id=bytes.fromhex("77" * 32))
    return C.script_context(info, redeemer, C.spending_script_info(TXID, 0, in_datum))


ADD = C.Constr(0, ())
MINT = C.Constr(1, ())


def burn(pkh=MERCHANT, tn=MERCH_TOKEN):
    return C.Constr(2, (C.b(pkh), C.b(tn)))


def add_ctx(out_ada=5_000_000, minted=None, **kw):
    d_in = datum(2_000_000, 2)
    d_out = datum(out_ada, 2)
    return ctx(d_in, kw.pop("outputs", [locked(out_ada, inline(d_out))]), minted, redeemer=ADD, **kw), d_in


def mint_ctx(out_ada=2_000_000, out_lc=5, minted=None, signers=(OWNER,), outputs=None):
    d_in = datum(2_000_000, 2)
    d_out = datum(out_ada, out_lc)
    outs = [locked(out_ada, inline(d_out))] if outputs is None else outputs
    return ctx(d_in, outs, minted, signers, MINT), d_in


MERCH_FIRST = txout(key_addr(MERCHANT), [(b"", b"", 2_000_000), (MERCH_MPH, MERCH_TOKEN, 1)])
MERCH_SECOND = txout(key_addr(MERCHANT), [(b"", b"", 4_000_000)])
BURN_MINT = mint((LC_MPH, LC_NAME, -2))


def burn_ctx(in_ada=10_000_000, in_lc=5, out_ada=6_000_000, out_lc=3, minted=BURN_MINT,
             merch=(MERCH_FIRST, MERCH_SECOND), signers=(OWNER,), locked_ada=None,
             red=None, extra_outputs=()):
    d_in = datum(in_ada, in_lc)
    d_out = datum(out_ada, out_lc)
    la = out_ada if locked_ada is None else locked_ada
    outs = [locked(la, inline(d_out))] + list(merch) + list(extra_outputs)
    return ctx(d_in, outs, minted, signers, burn() if red is None else red), d_in


REW = lambda k: mint((REWARDS_MPH, REWARDS_NAME, k))
LCM = lambda k: mint((LC_MPH, LC_NAME, k))

cases = []
def add(name, built, verdict):
    c, d = built
    cases.append((name, c, d, c.fields[1], verdict, verdict))

add("AddAda delta 3 ada", add_ctx(5_000_000, REW(3)), "accept")  # :65-88
add("AddAda delta below minAda", add_ctx(3_999_999, REW(1)), "reject")  # :80
add("AddAda delta exactly minAda", add_ctx(4_000_000, REW(2)), "accept")  # :80
add("AddAda delta 2.5 ada truncates", add_ctx(4_500_000, REW(2)), "accept")  # :72,81
add("AddAda rewards one short", add_ctx(5_000_000, REW(2)), "reject")  # :81
add("AddAda nothing minted", add_ctx(5_000_000, None), "reject")  # :81
add("AddAda extra foreign mint", add_ctx(5_000_000, mint((REWARDS_MPH, REWARDS_NAME, 3), (LC_MPH, LC_NAME, 1))), "reject")  # :81
add("AddAda locked value lacks thread token", add_ctx(5_000_000, REW(3), outputs=[locked(5_000_000, inline(datum(5_000_000, 2)), tt=False)]), "reject")  # :79
add("AddAda locked lovelace differs", add_ctx(5_000_000, REW(3), outputs=[locked(5_000_001, inline(datum(5_000_000, 2)))]), "reject")  # :79
add("AddAda locked value extra token", add_ctx(5_000_000, REW(3), outputs=[locked(5_000_000, inline(datum(5_000_000, 2)), extra=[(LC_MPH, LC_NAME, 1)])]), "reject")  # :79
add("AddAda no locked output", add_ctx(5_000_000, REW(3), outputs=[txout(key_addr(OWNER), [(b"", b"", 5_000_000)])]), "reject")  # :66,85-86
add("AddAda two locked outputs", add_ctx(5_000_000, REW(3), outputs=[locked(5_000_000, inline(datum(5_000_000, 2))), locked(5_000_000, inline(datum(5_000_000, 2)))]), "reject")  # :66
add("AddAda datum hash continuation", add_ctx(5_000_000, REW(3), outputs=[locked(5_000_000, C.Constr(1, (C.b(bytes(32)),)))]), "reject")  # :83
add("Mint 3 littercoin", mint_ctx(2_000_000, 5, LCM(3)), "accept")  # :89-116
add("Mint changed ada", mint_ctx(3_000_000, 5, LCM(3)), "reject")  # :105
add("Mint quantity differs from delta", mint_ctx(2_000_000, 5, LCM(2)), "reject")  # :107
add("Mint without owner", mint_ctx(2_000_000, 5, LCM(3), signers=(MERCHANT,)), "reject")  # :108
add("Mint zero littercoin", mint_ctx(2_000_000, 2, None), "reject")  # :109
add("Mint delta equals ada", mint_ctx(2_000_000, 2_000_002, LCM(2_000_000)), "reject")  # :109
add("Mint delta one below ada", mint_ctx(2_000_000, 2_000_001, LCM(1_999_999)), "accept")  # :109
add("Burn 2 littercoin", burn_ctx(), "accept")  # :117-160
add("Burn withdraw below minAda", burn_ctx(10_000_000, 10, 9_000_000, 9, mint((LC_MPH, LC_NAME, -1)), (MERCH_FIRST, txout(key_addr(MERCHANT), [(b"", b"", 1_000_000)]))), "reject")  # :126,146
add("Burn ada decrease differs", burn_ctx(out_ada=6_000_001, locked_ada=6_000_001), "reject")  # :147
add("Burn one littercoin too few", burn_ctx(minted=mint((LC_MPH, LC_NAME, -1))), "reject")  # :148
add("Burn positive mint", burn_ctx(minted=LCM(2)), "reject")  # :148
add("Burn single merchant output", burn_ctx(merch=(MERCH_FIRST,)), "reject")  # :149
add("Burn first merchant output lacks token", burn_ctx(merch=(txout(key_addr(MERCHANT), [(b"", b"", 2_000_000)]), MERCH_SECOND)), "reject")  # :150
add("Burn merchant outputs swapped", burn_ctx(merch=(MERCH_SECOND, MERCH_FIRST)), "reject")  # :150-151
add("Burn first merchant output over minAda", burn_ctx(merch=(txout(key_addr(MERCHANT), [(b"", b"", 2_000_001), (MERCH_MPH, MERCH_TOKEN, 1)]), MERCH_SECOND)), "reject")  # :150
add("Burn second merchant output differs", burn_ctx(merch=(MERCH_FIRST, txout(key_addr(MERCHANT), [(b"", b"", 4_000_001)]))), "reject")  # :151
add("Burn merchant outputs interleaved", burn_ctx(merch=(txout(key_addr(OWNER), [(b"", b"", 3_000_000)]), MERCH_FIRST, txout(key_addr(OTHER_KEY), [(b"", b"", 4_000_000)]), MERCH_SECOND)), "accept")  # :129-130,149-151
add("Burn third merchant output", burn_ctx(extra_outputs=(txout(key_addr(MERCHANT), [(b"", b"", 1_500_000)]),)), "accept")  # :149
add("Burn without owner", burn_ctx(signers=(MERCHANT,)), "reject")  # :153
add("Burn locked lovelace differs", burn_ctx(locked_ada=6_000_001), "reject")  # :152
add("Burn outputs to another key", burn_ctx(red=burn(OTHER_KEY)), "reject")  # :129-130
add("Burn lcAmount zero divides by zero", burn_ctx(in_lc=0, out_lc=-2), "reject")  # :7-9,126
cases.append(("absent spending datum", ctx(None, [locked(5_000_000, inline(datum(5_000_000, 2)))], REW(3), redeemer=ADD), None, ADD, "reject", "reject"))  # :57
cases.append(("minting purpose", C.script_context(C.tx_info(outputs=[locked(5_000_000, inline(datum(5_000_000, 2)))], mint=REW(3), tx_id=bytes.fromhex("77" * 32)), ADD, C.minting_script_info(VHASH)), None, ADD, "reject", "reject"))  # :1

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
