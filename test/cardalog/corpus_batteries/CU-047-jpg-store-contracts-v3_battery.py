# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-047-jpg-store-contracts-v3
#   original: jpg-store/contracts-v3 @ de7365cb3f06421002cb692b1f86631c9e6c1a9e : validators/ask.ak
#   fetched blob sha: b50aa863a85ed0d5e42d03f11d625672b24dba54 (origin: github; bytes fetched at the pinned commit)
#   source sha256: e92f64c7ba6c062dde0a1bb54f01dfb3b23a766179e9ee5170f503c0155b1bc3 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no parameters; owner and payouts ride the spent datum).
# SOURCE COPY: v0.2.0 open-world artifact (`:- data` Datum with list(payout) and the full Address;
# both legs: WithdrawOrUpdate owner signature, Buy payout walk from the redeemer offset,
# blake2b_256(serialise_data(out_ref)) datum tag, authorizer discount, marketplace fee).
# WIRE SHAPE (verified row-by-row against the fetched original ask.ak + lib/jpg/types.ak
# + lib/jpg/utils.ak + lib/jpg/constants.ak, same commit):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Datum{payouts: List<Payout>, owner: VerificationKeyHash} (ask.ak:13-20, single-constructor record -> Constr 0; Payout{address, amount_lovelace} per lib/jpg/types.ak)
#   redeemer: Redeemer = Buy{payout_outputs_offset: Int} = Constr 0 [int] | WithdrawOrUpdate = Constr 1 [] (ask.ak:24-30)
#   validator core: Buy -> tag, payouts, fee/discount (ask.ak:42-86); WithdrawOrUpdate -> owner signs (ask.ak:91-93)
# WIRE-DATUM: Constr(tags=0;arity=2) (Datum) @ ask.ak:13-20 | Constr:5:1 (row 3 non-Datum datum) @ ask.ak:35
# WIRE-REDEEMER: Constr(tags=0;arity=1) | Constr(tags=1;arity=0) | Constr:2:0 (row 6 unknown redeemer constructor) @ ask.ak:35
#   row 1: ask.ak:91-93 (WithdrawOrUpdate, owner signs: both ACCEPT)
#   row 2: ask.ak:91-93 (WithdrawOrUpdate, stranger signs: both REJECT)
#   row 3: ask.ak:35 (WithdrawOrUpdate, non-Datum datum: source decode REJECTS; artifact REJECTS)
#   row 4: ask.ak:43 (minting purpose, expect Spend fails: both REJECT)
#   row 5: ask.ak:41 (Buy redeemer, minting purpose: both REJECT)
#   row 6: ask.ak:35 (redeemer constructor outside Buy / WithdrawOrUpdate: source cast REJECTS; artifact REJECTS)
#   row 7: ask.ak:59-66 (discount, two payouts: first output carries the tag, second NoDatum: both ACCEPT)
#   row 8: ask.ak:59-66 (discount, the second authorizer signs: both ACCEPT)
#   row 9: ask.ak:55 (discount, offset 1 skips one unrelated output: both ACCEPT)
#   row 10: ask.ak:55 (discount, offset 10 skips ten outputs: both ACCEPT)
#   row 11: ask.ak:55 (discount, offset 13 = one block of ten plus three: both ACCEPT)
#   row 12: ask.ak:55 (discount, trailing outputs after the payouts: both ACCEPT)
#   row 13: ask.ak:66 (discount, payout output holds more ADA than the payout: both ACCEPT)
#   row 14: ask.ak:66 (discount, payout output one lovelace short: both REJECT)
#   row 15: ask.ak:66 (discount, first output at the wrong address: both REJECT)
#   row 16: ask.ak:66 (discount, second output at the wrong address: both REJECT)
#   row 17: ask.ak:46-50 (discount, first output has no datum, the tag is missing: both REJECT)
#   row 18: ask.ak:46-50 (discount, first output holds a wrong tag: both REJECT)
#   row 19: ask.ak:46-50 (discount, tag as a datum hash instead of an inline datum: both REJECT)
#   row 20: ask.ak:66 (discount, second output also carries the tag, not NoDatum: both REJECT)
#   row 21: ask.ak:55 (discount, payouts sit at offset 0 but the redeemer says 1: both REJECT)
#   row 22: ask.ak:55 (discount, offset past the end of the outputs: both REJECT)
#   row 23: ask.ak:55 (discount, negative offset: both REJECT)
#   row 24: ask.ak:66 (discount, payout output holds a second asset: both REJECT)
#   row 25: ask.ak:66 (discount, payout amount 0: both REJECT)
#   row 26: ask.ak:66 (discount, empty payouts: both REJECT)
#   row 27: ask.ak:66 (discount, payouts but no outputs: both REJECT)
#   row 28: ask.ak:66 (discount, two payouts to one address need two outputs; one output only: both REJECT)
#   row 29: ask.ak:66 (discount, two identical payouts met by two identical outputs: both ACCEPT)
#   row 30: ask.ak:66 (discount, payout address with a script credential and a stake reference: both ACCEPT)
#   row 31: ask.ak:46-50 (discount, spent output index 7 changes the tag: both ACCEPT)
#   row 32: ask.ak:46-50 (discount, tag computed for index 0 but the spent index is 7: both REJECT)
#   row 33: ask.ak:59-66 (discount, two inputs, the script input is the second: both ACCEPT)
#   row 34: ask.ak:67-85 (fee, marketplace output holds exactly the fee: both ACCEPT)
#   row 35: ask.ak:76-84 (fee, marketplace output one lovelace under the fee: both REJECT)
#   row 36: ask.ak:76 (fee, sum 100 floors to a fee of 2: both ACCEPT)
#   row 37: ask.ak:76 (fee, sum 100 and a marketplace output of 1: both REJECT)
#   row 38: ask.ak:80-84 (fee, marketplace output without the tag: both REJECT)
#   row 39: ask.ak:80-84 (fee, marketplace output at another address: both REJECT)
#   row 40: ask.ak:80-84 (fee, marketplace address without the inline stake script credential: both REJECT)
#   row 41: ask.ak:72 (fee, payout output carries the tag instead of NoDatum: both REJECT)
#   row 42: ask.ak:72 (fee, payout output one lovelace short: both REJECT)
#   row 43: ask.ak:70 (fee, only the marketplace output, no payout output: both REJECT)
#   row 44: ask.ak:70-76 (fee, offset 2 skips two unrelated outputs: both ACCEPT)
#   row 45: ask.ak:80-84 (fee, marketplace output holds a second asset: both REJECT)
#   row 46: ask.ak:72-76 (fee, two payouts: the fee is on the sum: both ACCEPT)
#   row 47: ask.ak:72-76 (fee, two payouts and a fee below the sum rate: both REJECT)
#   row 48: ask.ak:70 (fee, marketplace output does not lead the payout outputs: both REJECT)
#!/usr/bin/env python3
"""Battery CU-047-jpg-store-contracts-v3 (both legs).

Oracle: pinned original validators/ask.ak @ de7365c (fetched e92f64c7...
bytes) with lib/jpg/utils.ak check_payouts / find_payout_outputs /
check_marketplace_payout and lib/jpg/constants.ak at the same commit.
WithdrawOrUpdate accepts iff the owner signed (ask.ak:91-93). Buy drops
`offset` outputs, then needs the i-th payout met by the i-th remaining
output (address equal, one ADA entry, quantity >= amount > 0), with the
tag datum blake2b_256(serialise_data(out_ref)) (ask.ak:46-50; the source
OutputReference keeps the TransactionId wrapper, CBOR
d8799fd8799f5820<txid>ff<ix>ff) inline on the first payout output and
NoDatum elsewhere, when a marketplace authorizer signed (ask.ak:59-66);
without one the first payout output is the marketplace output (hardcoded
script address with inline stake script credential, tag datum, ADA
quantity >= payouts_sum*50/49/50) and the payouts walk the following
outputs with NoDatum (ask.ak:70-84).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import hashlib
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-047-jpg-store-contracts-v3"
TAG = "cu047"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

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


def row(name, outputs, redeemer, orig, cite, datum=P2, signers=(AUTH1,), **kw):
    c = ctx(outputs, redeemer, datum=datum, signers=signers, **kw)
    return (name + " (source %s)" % orig.upper(), c, datum, redeemer, orig, orig)  # cite: see header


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

cases = [
    ("withdraw-or-update owner signs", ctx([], WOU, signers=[OWNER]), P2, WOU, "accept", "accept"),  # ask.ak:91-93
    ("withdraw-or-update stranger signs", ctx([], WOU, signers=[STRANGER]), P2, WOU, "reject", "reject"),  # ask.ak:91-93
    ("withdraw-or-update non-Datum datum", ctx([], WOU, datum=C.Constr(5, (C.i(1),)), signers=[OWNER]), C.Constr(5, (C.i(1),)), WOU, "reject", "reject"),  # ask.ak:35
    ("withdraw-or-update minting purpose", ctx([], WOU, signers=[OWNER], purpose=MINT), P2, WOU, "reject", "reject"),  # ask.ak:43
    ("buy minting purpose", ctx(good_discount(), BUY0, purpose=MINT), P2, BUY0, "reject", "reject"),  # ask.ak:41
    ("redeemer constructor 2", ctx([], C.Constr(2, ()), signers=[OWNER]), P2, C.Constr(2, ()), "reject", "reject"),  # ask.ak:35
    ("discount two payouts tag first NoDatum second", ctx(good_discount(), BUY0), P2, BUY0, "accept", "accept"),  # ask.ak:59-66
    ("discount second authorizer", ctx(good_discount(), BUY0, signers=[AUTH2]), P2, BUY0, "accept", "accept"),  # ask.ak:59-66
    ("discount offset 1", ctx([FILLER] + good_discount(), BUY(1)), P2, BUY(1), "accept", "accept"),  # ask.ak:55
    ("discount offset 10", ctx([FILLER] * 10 + good_discount(), BUY(10)), P2, BUY(10), "accept", "accept"),  # ask.ak:55
    ("discount offset 13", ctx([FILLER] * 13 + good_discount(), BUY(13)), P2, BUY(13), "accept", "accept"),  # ask.ak:55
    ("discount trailing outputs", ctx(good_discount() + [FILLER, FILLER], BUY0), P2, BUY0, "accept", "accept"),  # ask.ak:55
    ("discount overpayment", ctx([out(key_addr(ADDR_A), 2_500_000, TAGD), out(key_addr(ADDR_B), 3_000_001)], BUY0), P2, BUY0, "accept", "accept"),  # ask.ak:66
    ("discount first payout one lovelace short", ctx([out(key_addr(ADDR_A), 1_999_999, TAGD), out(key_addr(ADDR_B), 3_000_000)], BUY0), P2, BUY0, "reject", "reject"),  # ask.ak:66
    ("discount first output wrong address", ctx([out(key_addr(STRANGER), 2_000_000, TAGD), out(key_addr(ADDR_B), 3_000_000)], BUY0), P2, BUY0, "reject", "reject"),  # ask.ak:66
    ("discount second output wrong address", ctx([out(key_addr(ADDR_A), 2_000_000, TAGD), out(key_addr(STRANGER), 3_000_000)], BUY0), P2, BUY0, "reject", "reject"),  # ask.ak:66
    ("discount tag missing", ctx(good_discount(NO_DATUM), BUY0), P2, BUY0, "reject", "reject"),  # ask.ak:46-50
    ("discount wrong tag", ctx(good_discount(inline(datum_tag(TXID, 1))), BUY0), P2, BUY0, "reject", "reject"),  # ask.ak:46-50
    ("discount tag as datum hash", ctx(good_discount(hashed(datum_tag(TXID, 0))), BUY0), P2, BUY0, "reject", "reject"),  # ask.ak:46-50
    ("discount second output carries the tag", ctx([out(key_addr(ADDR_A), 2_000_000, TAGD), out(key_addr(ADDR_B), 3_000_000, TAGD)], BUY0), P2, BUY0, "reject", "reject"),  # ask.ak:66
    ("discount offset says 1 but payouts at 0", ctx(good_discount() + [FILLER], BUY(1)), P2, BUY(1), "reject", "reject"),  # ask.ak:55
    ("discount offset past the end", ctx(good_discount(), BUY(5)), P2, BUY(5), "reject", "reject"),  # ask.ak:55
    ("discount negative offset", ctx(good_discount(), BUY(-1)), P2, BUY(-1), "reject", "reject"),  # ask.ak:55
    ("discount payout output holds a second asset", ctx([out(key_addr(ADDR_A), 2_000_000, TAGD, extra=[(bytes([9]) * 28, b"T", 1)]), out(key_addr(ADDR_B), 3_000_000)], BUY0), P2, BUY0, "reject", "reject"),  # ask.ak:66
    ("discount payout amount 0", ctx([out(key_addr(ADDR_A), 0, TAGD)], BUY0, datum=datum_of(payout(key_addr(ADDR_A), 0))), datum_of(payout(key_addr(ADDR_A), 0)), BUY0, "reject", "reject"),  # ask.ak:66
    ("discount empty payouts", ctx([out(key_addr(ADDR_A), 2_000_000, TAGD)], BUY0, datum=datum_of()), datum_of(), BUY0, "reject", "reject"),  # ask.ak:66
    ("discount payouts but no outputs", ctx([], BUY0), P2, BUY0, "reject", "reject"),  # ask.ak:66
    ("discount two payouts one output", ctx([out(key_addr(ADDR_A), 4_000_000, TAGD)], BUY0, datum=datum_of(payout(key_addr(ADDR_A), 2_000_000), payout(key_addr(ADDR_A), 2_000_000))), datum_of(payout(key_addr(ADDR_A), 2_000_000), payout(key_addr(ADDR_A), 2_000_000)), BUY0, "reject", "reject"),  # ask.ak:66
    ("discount identical payouts identical outputs", ctx([out(key_addr(ADDR_A), 2_000_000, TAGD), out(key_addr(ADDR_A), 2_000_000)], BUY0, datum=datum_of(payout(key_addr(ADDR_A), 2_000_000), payout(key_addr(ADDR_A), 2_000_000))), datum_of(payout(key_addr(ADDR_A), 2_000_000), payout(key_addr(ADDR_A), 2_000_000)), BUY0, "accept", "accept"),  # ask.ak:66
    ("discount script payee with stake reference", ctx([out(SCRIPT_PAYEE, 2_000_000, TAGD)], BUY0, datum=datum_of(payout(SCRIPT_PAYEE, 2_000_000))), datum_of(payout(SCRIPT_PAYEE, 2_000_000)), BUY0, "accept", "accept"),  # ask.ak:66
    ("discount spent index 7 tag", ctx([out(key_addr(ADDR_A), 2_000_000, inline(datum_tag(TXID, 7)))], BUY0, datum=P1, ix=7), P1, BUY0, "accept", "accept"),  # ask.ak:46-50
    ("discount index 7 with the index 0 tag", ctx([out(key_addr(ADDR_A), 2_000_000, TAGD)], BUY0, datum=P1, ix=7), P1, BUY0, "reject", "reject"),  # ask.ak:46-50
    ("discount two inputs", ctx(good_discount(), BUY0, extra_inputs=[OTHER_IN]), P2, BUY0, "accept", "accept"),  # ask.ak:59-66
    ("fee exact", ctx(fee_outs(49_000_000, 1_000_000), BUY0, datum=PF, signers=[]), PF, BUY0, "accept", "accept"),  # ask.ak:76-84
    ("fee one lovelace short", ctx(fee_outs(49_000_000, 999_999), BUY0, datum=PF, signers=[]), PF, BUY0, "reject", "reject"),  # ask.ak:76-84
    ("fee floors sum 100 to 2", ctx(fee_outs(100, 2), BUY0, datum=PS, signers=[]), PS, BUY0, "accept", "accept"),  # ask.ak:76
    ("fee sum 100 with 1", ctx(fee_outs(100, 1), BUY0, datum=PS, signers=[]), PS, BUY0, "reject", "reject"),  # ask.ak:76
    ("fee marketplace output no tag", ctx(fee_outs(49_000_000, 1_000_000, market_datum=NO_DATUM), BUY0, datum=PF, signers=[]), PF, BUY0, "reject", "reject"),  # ask.ak:80-84
    ("fee marketplace output wrong address", ctx(fee_outs(49_000_000, 1_000_000, market=key_addr(STRANGER)), BUY0, datum=PF, signers=[]), PF, BUY0, "reject", "reject"),  # ask.ak:80-84
    ("fee marketplace address without stake", ctx(fee_outs(49_000_000, 1_000_000, market=MARKET_NO_STAKE), BUY0, datum=PF, signers=[]), PF, BUY0, "reject", "reject"),  # ask.ak:80-84
    ("fee payout output carries the tag", ctx(fee_outs(49_000_000, 1_000_000, rest_datum=TAGD), BUY0, datum=PF, signers=[]), PF, BUY0, "reject", "reject"),  # ask.ak:72
    ("fee payout one lovelace short", ctx(fee_outs(48_999_999, 1_000_000), BUY0, datum=PF, signers=[]), PF, BUY0, "reject", "reject"),  # ask.ak:72
    ("fee only the marketplace output", ctx([out(MARKET_ADDR, 1_000_000, TAGD)], BUY0, datum=PF, signers=[]), PF, BUY0, "reject", "reject"),  # ask.ak:70
    ("fee offset 2", ctx([FILLER, FILLER] + fee_outs(49_000_000, 1_000_000), BUY(2), datum=PF, signers=[]), PF, BUY(2), "accept", "accept"),  # ask.ak:70-76
    ("fee marketplace output second asset", ctx([out(MARKET_ADDR, 1_000_000, TAGD, extra=[(bytes([9]) * 28, b"T", 1)]), out(key_addr(ADDR_A), 49_000_000)], BUY0, datum=PF, signers=[]), PF, BUY0, "reject", "reject"),  # ask.ak:80-84
    ("fee two payouts on the sum", ctx([out(MARKET_ADDR, 1_000_000, TAGD), out(key_addr(ADDR_A), 20_000_000), out(key_addr(ADDR_B), 29_000_000)], BUY0, datum=PFF, signers=[]), PFF, BUY0, "accept", "accept"),  # ask.ak:72-76
    ("fee two payouts fee below rate", ctx([out(MARKET_ADDR, 999_999, TAGD), out(key_addr(ADDR_A), 20_000_000), out(key_addr(ADDR_B), 29_000_000)], BUY0, datum=PFF, signers=[]), PFF, BUY0, "reject", "reject"),  # ask.ak:72-76
    ("fee marketplace output not leading", ctx([out(key_addr(ADDR_A), 49_000_000), out(MARKET_ADDR, 1_000_000, TAGD)], BUY0, datum=PF, signers=[]), PF, BUY0, "reject", "reject"),  # ask.ak:70
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
