# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-047-jpg-store-contracts-v3
#   original: jpg-store/contracts-v3 @ de7365cb3f06421002cb692b1f86631c9e6c1a9e : validators/ask.ak
#   fetched blob sha: b50aa863a85ed0d5e42d03f11d625672b24dba54 (origin: github; bytes fetched at the pinned commit)
#   source sha256: e92f64c7ba6c062dde0a1bb54f01dfb3b23a766179e9ee5170f503c0155b1bc3 (== SOURCE.md / .abas header)
# WIRE SHAPE (original-encoder shape; one cite per battery row, file order;
# verified row-by-row against ask.ak + lib/jpg/{types,utils,constants}.ak at the same commit):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: ask.ak:13-20 KIND Constr 0 [list(Payout{address, amount_lovelace} = Constr 0 [Address, Int]), owner]
#   redeemer: ask.ak:24-30 KIND Buy{payout_outputs_offset} = Constr 0 [Int] | WithdrawOrUpdate = Constr 1 []
# WIRE-DATUM: Constr(tags=0|5;arity=1|2)|none @ ask.ak:13-20
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0|1) @ ask.ak:24-30
#   row 1: ask.ak:91-93
#   row 2: ask.ak:91-93
#   row 3: ask.ak:13-20
#   row 4: ask.ak:35
#   row 5: ask.ak:43
#   row 6: ask.ak:24-30
#   row 7: ask.ak:59-66
#   row 8: ask.ak:59-61
#   row 9: ask.ak:55
#   row 10: ask.ak:55
#   row 11: ask.ak:55
#   row 12: ask.ak:55
#   row 13: ask.ak:66
#   row 14: ask.ak:66
#   row 15: ask.ak:66
#   row 16: ask.ak:66
#   row 17: ask.ak:46-50
#   row 18: ask.ak:46-50
#   row 19: ask.ak:46-50
#   row 20: ask.ak:66
#   row 21: ask.ak:55
#   row 22: ask.ak:55
#   row 23: ask.ak:55
#   row 24: ask.ak:66
#   row 25: ask.ak:66
#   row 26: ask.ak:66
#   row 27: ask.ak:66
#   row 28: ask.ak:66
#   row 29: ask.ak:66
#   row 30: ask.ak:66
#   row 31: ask.ak:46-50
#   row 32: ask.ak:46-50
#   row 33: ask.ak:43
#   row 34: ask.ak:76-84
#   row 35: ask.ak:76-84
#   row 36: ask.ak:76
#   row 37: ask.ak:76
#   row 38: ask.ak:80-84
#   row 39: ask.ak:80-84
#   row 40: ask.ak:80-84
#   row 41: ask.ak:72
#   row 42: ask.ak:72
#   row 43: ask.ak:70-72
#   row 44: ask.ak:55-70
#   row 45: ask.ak:80-84
#   row 46: ask.ak:72-76
#   row 47: ask.ak:72-76
#   row 48: ask.ak:70
#!/usr/bin/env python3
"""Value battery CU-047 JPG Store contracts-v3 ask validator (adabasic).

Oracle: pinned original validators/ask.ak @ de7365cb (e92f64c7... bytes) with
lib/jpg/utils.ak check_payouts / find_payout_outputs / check_marketplace_payout
and lib/jpg/constants.ak at the same commit. WithdrawOrUpdate accepts iff the
datum owner signed (ask.ak:91-93). Buy (ask.ak:42-85) needs the spent
OutputReference as the source sees it, the CBOR
d8799fd8799f5820<txid>ff<ix>ff, hashed by blake2b_256 into the datum tag
(ask.ak:46-50); the payout outputs start after Offset outputs (utils.ak:62-83);
when one of the two authorizers signed (ask.ak:59-66) the i-th payout is met by
the i-th payout output (address equal, exactly one ADA entry, quantity >= amount
> 0), the first holding the tag as an inline datum and the others NoDatum
(utils.ak:237-300); without an authorizer the first payout output is the
marketplace output (hardcoded script address with an inline stake script
credential, tag datum, one ADA entry >= payouts_sum*50/49/50) and the payouts
walk the following outputs with NoDatum (ask.ak:70-84).

The redeemer and datum casts of the validator arguments reject a wrong
constructor tag or arity (the Aiken validator wrapper expects the declared
types); rows that feed such data are labelled with that reading.

Dual-verdict rows: (name, data, datum, redeemer, orig, art); the harness
asserts the artifact behaves as documented at default and -O1.
denominators count honored rows only: acc=16/16 rej=32/32 disclosed=0 rows=48.
"""
import hashlib
import os, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-047-jpg-store-contracts-v3"
TAG = "cu047"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

OWNER = bytes.fromhex("1a" * 28)
STRANGER = bytes.fromhex("1b" * 28)
ADDR_A = bytes.fromhex("1c" * 28)
ADDR_B = bytes.fromhex("1d" * 28)
AUTH1 = bytes.fromhex("15df89fe62968415bac4de9d8576da39c34db4717f46332572aca3eb")
AUTH2 = bytes.fromhex("53391ebae9fa352a1108e2769df9baf0d3efcab0f49404bd6ac56bd4")
MARKET_SH = bytes.fromhex("84cc25ea4c29951d40b443b95bbc5676bc425470f96376d1984af9ab")
MARKET_STAKE_SH = bytes.fromhex("2c967f4bd28944b06462e13c5e3f5d5fa6e03f8567569438cd833e6d")
TXID = bytes.fromhex("aa" * 32)

BUY = lambda off: C.Constr(0, (C.i(off),))
WOU = C.Constr(1, ())
NO_DATUM = C.Constr(0, ())


def key_addr(pkh):
    return C.Constr(0, (C.Constr(0, (C.b(pkh),)), C.nothing()))


def script_addr_staked(sh, stake_sh):
    stake = C.just(C.Constr(0, (C.Constr(1, (C.b(stake_sh),)),)))
    return C.Constr(0, (C.Constr(1, (C.b(sh),)), stake))


MARKET_ADDR = script_addr_staked(MARKET_SH, MARKET_STAKE_SH)
MARKET_NO_STAKE = C.Constr(0, (C.Constr(1, (C.b(MARKET_SH),)), C.nothing()))
SCRIPT_PAYEE = script_addr_staked(bytes.fromhex("2e" * 28), bytes.fromhex("2f" * 28))


def datum_tag(txid, ix):
    """blake2b_256(serialise_data(out_ref)) of the source's OutputReference."""
    cbor = (bytes.fromhex("d8799fd8799f5820") + txid + bytes.fromhex("ff")
            + bytes([ix]) + bytes.fromhex("ff"))
    return hashlib.blake2b(cbor, digest_size=32).digest()


def value(lovelace, extra=()):
    entries = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    for pol, tok, q in extra:
        entries.append((C.b(pol), C.Map(((C.b(tok), C.i(q)),))))
    return C.Map(tuple(entries))


def out(addr, lovelace, datum=NO_DATUM, extra=()):
    return C.Constr(0, (addr, value(lovelace, extra), datum, C.nothing()))


def inline(tag):
    return C.Constr(2, (C.b(tag),))


def hashed(tag):
    return C.Constr(1, (C.b(tag),))


def payout(addr, amount):
    return C.Constr(0, (addr, C.i(amount)))


def datum_of(*payouts):
    return C.Constr(0, (C.List(tuple(payouts)), C.b(OWNER)))


FILLER = out(key_addr(STRANGER), 1_000_000)
TAGD = inline(datum_tag(TXID, 0))
P2 = datum_of(payout(key_addr(ADDR_A), 2_000_000), payout(key_addr(ADDR_B), 3_000_000))
P1 = datum_of(payout(key_addr(ADDR_A), 2_000_000))


def ctx(outputs, redeemer, datum=P2, signers=(AUTH1,), ix=0, purpose=None, extra_inputs=()):
    inputs = list(extra_inputs) + [C.tx_in(TXID, ix, OWNER, 5_000_000)]
    info = C.tx_info(inputs=inputs, outputs=list(outputs), signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, ix, datum)
    return C.script_context(info, redeemer, si)


def good_discount(first=TAGD):
    return [out(key_addr(ADDR_A), 2_000_000, first), out(key_addr(ADDR_B), 3_000_000)]


def fee_outs(sum_payouts, fee, market=MARKET_ADDR, market_datum=TAGD, rest_datum=NO_DATUM):
    # one payout of sum_payouts to ADDR_A behind the marketplace output
    return [out(market, fee, market_datum), out(key_addr(ADDR_A), sum_payouts, rest_datum)]


MINT = C.minting_script_info(bytes([5]) * 28)
PF = datum_of(payout(key_addr(ADDR_A), 49_000_000))      # fee 1_000_000
PS = datum_of(payout(key_addr(ADDR_A), 100))             # fee 2
PFF = datum_of(payout(key_addr(ADDR_A), 20_000_000), payout(key_addr(ADDR_B), 29_000_000))  # sum 49e6
BUY0 = BUY(0)
OTHER_IN = C.tx_in(bytes.fromhex("bb" * 32), 3, STRANGER, 2_000_000)
BAD = C.Constr(5, (C.i(1),))
R2 = C.Constr(2, ())

cases = [
    ("withdraw-or-update owner signs", ctx([], WOU, signers=[OWNER]), P2, WOU, "accept", "accept"),  # ask.ak:91-93 owner among the signatories
    ("withdraw-or-update stranger signs", ctx([], WOU, signers=[STRANGER]), P2, WOU, "reject", "reject"),  # ask.ak:91-93 owner did not sign
    ("withdraw-or-update non-Datum datum", ctx([], WOU, datum=BAD, signers=[OWNER]), BAD, WOU, "reject", "reject"),  # ask.ak:13-20 the datum argument does not cast to Datum (the validator wrapper, ask.ak:35)
    ("withdraw-or-update minting purpose", ctx([], WOU, signers=[OWNER], purpose=MINT), None, WOU, "reject", "reject"),  # ask.ak:35 spend handler only
    ("buy minting purpose", ctx(good_discount(), BUY0, purpose=MINT), None, BUY0, "reject", "reject"),  # ask.ak:43 expect Spend(out_ref) = purpose fails
    ("redeemer constructor 2", ctx([], R2, signers=[OWNER]), P2, R2, "reject", "reject"),  # ask.ak:24-30 only Buy and WithdrawOrUpdate exist
    ("discount two payouts tag first NoDatum second", ctx(good_discount(), BUY0), P2, BUY0, "accept", "accept"),  # ask.ak:59-66 first payout output holds the tag, the next none
    ("discount second authorizer", ctx(good_discount(), BUY0, signers=[AUTH2]), P2, BUY0, "accept", "accept"),  # ask.ak:59-61 either authorizer enables the discount branch
    ("discount offset 1", ctx([FILLER] + good_discount(), BUY(1)), P2, BUY(1), "accept", "accept"),  # ask.ak:55 offset 1 skips one output
    ("discount offset 10", ctx([FILLER] * 10 + good_discount(), BUY(10)), P2, BUY(10), "accept", "accept"),  # ask.ak:55 offset 10 skips ten outputs
    ("discount offset 13", ctx([FILLER] * 13 + good_discount(), BUY(13)), P2, BUY(13), "accept", "accept"),  # ask.ak:55 offset 13 = one block of ten plus three
    ("discount trailing outputs", ctx(good_discount() + [FILLER, FILLER], BUY0), P2, BUY0, "accept", "accept"),  # ask.ak:55 outputs beyond the payouts are free
    ("discount overpayment", ctx([out(key_addr(ADDR_A), 2_500_000, TAGD), out(key_addr(ADDR_B), 3_000_001)], BUY0), P2, BUY0, "accept", "accept"),  # ask.ak:66 quantity >= amount
    ("discount first payout one lovelace short", ctx([out(key_addr(ADDR_A), 1_999_999, TAGD), out(key_addr(ADDR_B), 3_000_000)], BUY0), P2, BUY0, "reject", "reject"),  # ask.ak:66 quantity below amount
    ("discount first output wrong address", ctx([out(key_addr(STRANGER), 2_000_000, TAGD), out(key_addr(ADDR_B), 3_000_000)], BUY0), P2, BUY0, "reject", "reject"),  # ask.ak:66 payout address mismatch
    ("discount second output wrong address", ctx([out(key_addr(ADDR_A), 2_000_000, TAGD), out(key_addr(STRANGER), 3_000_000)], BUY0), P2, BUY0, "reject", "reject"),  # ask.ak:66 second payout address mismatch
    ("discount tag missing", ctx(good_discount(NO_DATUM), BUY0), P2, BUY0, "reject", "reject"),  # ask.ak:46-50 first output holds no tag
    ("discount wrong tag", ctx(good_discount(inline(datum_tag(TXID, 1))), BUY0), P2, BUY0, "reject", "reject"),  # ask.ak:46-50 tag of another reference
    ("discount tag as datum hash", ctx(good_discount(hashed(datum_tag(TXID, 0))), BUY0), P2, BUY0, "reject", "reject"),  # ask.ak:46-50 InlineDatum is required, not a datum hash
    ("discount second output carries the tag", ctx([out(key_addr(ADDR_A), 2_000_000, TAGD), out(key_addr(ADDR_B), 3_000_000, TAGD)], BUY0), P2, BUY0, "reject", "reject"),  # ask.ak:66 later payout outputs must hold NoDatum
    ("discount offset says 1 but payouts at 0", ctx(good_discount() + [FILLER], BUY(1)), P2, BUY(1), "reject", "reject"),  # ask.ak:55 wrong offset
    ("discount offset past the end", ctx(good_discount(), BUY(5)), P2, BUY(5), "reject", "reject"),  # ask.ak:55 tail_list of an empty list fails
    ("discount negative offset", ctx(good_discount(), BUY(-1)), P2, BUY(-1), "reject", "reject"),  # ask.ak:55 a negative offset never reaches 0
    ("discount payout output holds a second asset", ctx([out(key_addr(ADDR_A), 2_000_000, TAGD, extra=[(bytes([9]) * 28, b"T", 1)]), out(key_addr(ADDR_B), 3_000_000)], BUY0), P2, BUY0, "reject", "reject"),  # ask.ak:66 the value must hold exactly one policy
    ("discount payout amount 0", ctx([out(key_addr(ADDR_A), 0, TAGD)], BUY0, datum=datum_of(payout(key_addr(ADDR_A), 0))), datum_of(payout(key_addr(ADDR_A), 0)), BUY0, "reject", "reject"),  # ask.ak:66 amount_lovelace > 0
    ("discount empty payouts", ctx([out(key_addr(ADDR_A), 2_000_000, TAGD)], BUY0, datum=datum_of()), datum_of(), BUY0, "reject", "reject"),  # ask.ak:66 expect [payout, ..] on an empty list fails
    ("discount payouts but no outputs", ctx([], BUY0), P2, BUY0, "reject", "reject"),  # ask.ak:66 expect [first_output, ..] fails
    ("discount two payouts one output", ctx([out(key_addr(ADDR_A), 4_000_000, TAGD)], BUY0, datum=datum_of(payout(key_addr(ADDR_A), 2_000_000), payout(key_addr(ADDR_A), 2_000_000))), datum_of(payout(key_addr(ADDR_A), 2_000_000), payout(key_addr(ADDR_A), 2_000_000)), BUY0, "reject", "reject"),  # ask.ak:66 every payout needs its own output
    ("discount identical payouts identical outputs", ctx([out(key_addr(ADDR_A), 2_000_000, TAGD), out(key_addr(ADDR_A), 2_000_000)], BUY0, datum=datum_of(payout(key_addr(ADDR_A), 2_000_000), payout(key_addr(ADDR_A), 2_000_000))), datum_of(payout(key_addr(ADDR_A), 2_000_000), payout(key_addr(ADDR_A), 2_000_000)), BUY0, "accept", "accept"),  # ask.ak:66 identical payouts walk identical outputs one by one
    ("discount script payee with stake reference", ctx([out(SCRIPT_PAYEE, 2_000_000, TAGD)], BUY0, datum=datum_of(payout(SCRIPT_PAYEE, 2_000_000))), datum_of(payout(SCRIPT_PAYEE, 2_000_000)), BUY0, "accept", "accept"),  # ask.ak:66 address equality is whole-Address
    ("discount spent index 7 tag", ctx([out(key_addr(ADDR_A), 2_000_000, inline(datum_tag(TXID, 7)))], BUY0, datum=P1, ix=7), P1, BUY0, "accept", "accept"),  # ask.ak:46-50 the tag covers the spent index
    ("discount index 7 with the index 0 tag", ctx([out(key_addr(ADDR_A), 2_000_000, TAGD)], BUY0, datum=P1, ix=7), P1, BUY0, "reject", "reject"),  # ask.ak:46-50 tag of another index
    ("discount two inputs", ctx(good_discount(), BUY0, extra_inputs=[OTHER_IN]), P2, BUY0, "accept", "accept"),  # ask.ak:43 the spent reference comes from the purpose, not input order
    ("fee exact", ctx(fee_outs(49_000_000, 1_000_000), BUY0, datum=PF, signers=[]), PF, BUY0, "accept", "accept"),  # ask.ak:76-84 marketplace output holds exactly the fee
    ("fee one lovelace short", ctx(fee_outs(49_000_000, 999_999), BUY0, datum=PF, signers=[]), PF, BUY0, "reject", "reject"),  # ask.ak:76-84 quantity below the fee
    ("fee floors sum 100 to 2", ctx(fee_outs(100, 2), BUY0, datum=PS, signers=[]), PS, BUY0, "accept", "accept"),  # ask.ak:76 100*50/49/50 = 2 with truncating division
    ("fee sum 100 with 1", ctx(fee_outs(100, 1), BUY0, datum=PS, signers=[]), PS, BUY0, "reject", "reject"),  # ask.ak:76 fee 2 needed, 1 given
    ("fee marketplace output no tag", ctx(fee_outs(49_000_000, 1_000_000, market_datum=NO_DATUM), BUY0, datum=PF, signers=[]), PF, BUY0, "reject", "reject"),  # ask.ak:80-84 datum_check
    ("fee marketplace output wrong address", ctx(fee_outs(49_000_000, 1_000_000, market=key_addr(STRANGER)), BUY0, datum=PF, signers=[]), PF, BUY0, "reject", "reject"),  # ask.ak:80-84 address_check
    ("fee marketplace address without stake", ctx(fee_outs(49_000_000, 1_000_000, market=MARKET_NO_STAKE), BUY0, datum=PF, signers=[]), PF, BUY0, "reject", "reject"),  # ask.ak:80-84 address_check includes the inline stake script credential
    ("fee payout output carries the tag", ctx(fee_outs(49_000_000, 1_000_000, rest_datum=TAGD), BUY0, datum=PF, signers=[]), PF, BUY0, "reject", "reject"),  # ask.ak:72 payout outputs must hold NoDatum
    ("fee payout one lovelace short", ctx(fee_outs(48_999_999, 1_000_000), BUY0, datum=PF, signers=[]), PF, BUY0, "reject", "reject"),  # ask.ak:72 payout quantity below amount
    ("fee only the marketplace output", ctx([out(MARKET_ADDR, 1_000_000, TAGD)], BUY0, datum=PF, signers=[]), PF, BUY0, "reject", "reject"),  # ask.ak:70-72 no payout output follows
    ("fee offset 2", ctx([FILLER, FILLER] + fee_outs(49_000_000, 1_000_000), BUY(2), datum=PF, signers=[]), PF, BUY(2), "accept", "accept"),  # ask.ak:55-70 the marketplace output sits at the offset
    ("fee marketplace output second asset", ctx([out(MARKET_ADDR, 1_000_000, TAGD, extra=[(bytes([9]) * 28, b"T", 1)]), out(key_addr(ADDR_A), 49_000_000)], BUY0, datum=PF, signers=[]), PF, BUY0, "reject", "reject"),  # ask.ak:80-84 the value must hold one ADA entry
    ("fee two payouts on the sum", ctx([out(MARKET_ADDR, 1_000_000, TAGD), out(key_addr(ADDR_A), 20_000_000), out(key_addr(ADDR_B), 29_000_000)], BUY0, datum=PFF, signers=[]), PFF, BUY0, "accept", "accept"),  # ask.ak:72-76 fee on the sum of both payouts
    ("fee two payouts fee below rate", ctx([out(MARKET_ADDR, 999_999, TAGD), out(key_addr(ADDR_A), 20_000_000), out(key_addr(ADDR_B), 29_000_000)], BUY0, datum=PFF, signers=[]), PFF, BUY0, "reject", "reject"),  # ask.ak:72-76 fee below the sum rate
    ("fee marketplace output not leading", ctx([out(key_addr(ADDR_A), 49_000_000), out(MARKET_ADDR, 1_000_000, TAGD)], BUY0, datum=PF, signers=[]), PF, BUY0, "reject", "reject"),  # ask.ak:70 the first payout output is the marketplace output
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
