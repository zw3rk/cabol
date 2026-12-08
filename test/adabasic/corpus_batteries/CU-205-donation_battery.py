# PROVENANCE (Wave 3d-3 open-world re-expression, mechanically checked):
#   unit: CU-205-donation
#   original: lley154/helios-examples @ 186166e1a8dff66b1ddc6a064bc28f322e57150d : donation/contracts/donation.hl
#   fetched blob sha: 375c8c7c66af8ae42b90afce87ea2311cd559445 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 51c0f129b3ac85cd089201c9c1cdf9fc4120fe890f0cdddb0be6dae92b4f5f0c (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# donation.hl; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: donation.hl:3-7 KIND struct Datum {orderAmount: Int, orderId: ByteArray, adaUsdPrce: ByteArray} as a bare 3-item Data list (Helios struct ABI, not a Constr)
#   redeemer: donation.hl:9-12 KIND enum Redeemer Spend = Constr 0 | Refund = Constr 1 (Helios enum ABI)
# WIRE-DATUM: list|none @ donation.hl:3-7
# WIRE-REDEEMER: Constr(tags=0|1;arity=0)|int @ donation.hl:9-12
#   row 1: donation.hl:55-65
#   row 2: donation.hl:40-57
#   row 3: donation.hl:42-46
#   row 4: donation.hl:40-46
#   row 5: donation.hl:40-46
#   row 6: donation.hl:40
#   row 7: donation.hl:60-61
#   row 8: donation.hl:60-65
#   row 9: donation.hl:63
#   row 10: donation.hl:60-61
#   row 11: donation.hl:64
#   row 12: donation.hl:65
#   row 13: donation.hl:5-6
#   row 14: donation.hl:63
#   row 15: donation.hl:63
#   row 16: donation.hl:64
#   row 17: donation.hl:64
#   row 18: donation.hl:65
#   row 19: donation.hl:65
#   row 20: donation.hl:64
#   row 21: donation.hl:65
#   row 22: donation.hl:60
#   row 23: donation.hl:61
#   row 24: donation.hl:64-65
#   row 25: donation.hl:64
#   row 26: donation.hl:65
#   row 27: donation.hl:60
#   row 28: donation.hl:61
#   row 29: donation.hl:42-46
#   row 30: donation.hl:42-46
#   row 31: donation.hl:56-57
#   row 32: donation.hl:4
#   row 33: donation.hl:55
#   row 34: donation.hl:68-73
#   row 35: donation.hl:69
#   row 36: donation.hl:68-73
#   row 37: donation.hl:68-73
#   row 38: donation.hl:70
#   row 39: donation.hl:73
#   row 40: donation.hl:72
#   row 41: donation.hl:72
#   row 42: donation.hl:72
#   row 43: donation.hl:73
#   row 44: donation.hl:73
#   row 45: donation.hl:73
#   row 46: donation.hl:70
#   row 47: donation.hl:70
#   row 48: donation.hl:73
#   row 49: donation.hl:70
#   row 50: donation.hl:70
#   row 51: donation.hl:68
#   row 52: donation.hl:9-12
#   row 53: donation.hl:49
#   row 54: donation.hl:1
#!/usr/bin/env python3
"""Battery CU-205 donation (Wave 3d-3 open-world re-expression).

Oracle: pinned donation/contracts/donation.hl @ 186166e1. The datum is
the Helios struct Datum as a bare 3-item Data list [orderAmount,
orderId, adaUsdPrce] (donation.hl:3-7) of which only the head orderAmount
is read (donation.hl:55, :68); the redeemer is Spend = Constr 0 | Refund
= Constr 1 (donation.hl:9-12). Spend (donation.hl:54-66): donationAmt =
max(minAda, orderAmt * 10 / 100) (donation.hl:39-47), merchantAmt =
orderAmt - donationAmt; the admin key signs (DN1) and the HEAD output
sent to the merchant key equals Value::lovelace(merchantAmt) (DN2) and
the HEAD output sent to the donor key equals Value::lovelace(donationAmt)
(DN3). Refund (donation.hl:67-74): the admin key signs (DN4) and the HEAD
output sent to the refund key equals Value::lovelace(orderAmt) (DN5).
outputs_sent_to(key) filters on the pubkey payment credential only (a
staking part is ignored, a script credential with the same hash is not
sent to the key), keeps the output order, and head of the empty list
fails. Value == is quantity-wise: any extra token or a lovelace amount
off by one fails.

The artifact (open-world AdaBasic SPENDING validator) reads the list
datum head through UN_LIST_DATA / UN_I_DATA, dispatches on the redeemer
CHOICE, and scans the outputs for the first one paying the key.

Dual-verdict rows: each row carries the ORIGINAL's verdict (one
donation.hl cite per row) and the ARTIFACT's documented verdict; the
harness asserts the artifact behaves as documented at default and -O1.
Off-battery (never labelled with an unverified verdict): a redeemer
constructor tag outside {0, 1} (the Helios exhaustive switch has no
else arm; the artifact rejects).
"""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-205-donation"
TAG = "cu205"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
TXID = bytes.fromhex("cc" * 32)
MERCH = bytes.fromhex("3d62bfdff66855d150b6cf97e4509ef78f5ea6245f642adf7629338c")
DONOR = bytes.fromhex("b2b0a5ceaf7bc9a56fe619819b8891e6bafeff5c2cb275e333f97a9f")
REFUND = bytes.fromhex("a0aab2573c3bf101740f6e860e35cb92eea0dd30e8117b30771029a9")
ADMIN = bytes.fromhex("b9abcf6867519e28042048aa11207214a52e6d5d3288b752d1c27682")
OTHER = bytes([0x77]) * 28
STAKE = bytes([0x55]) * 28
SPEND = C.Constr(0, ())
REFUND_R = C.Constr(1, ())
MIN_ADA = 1_000_000


def datum(order=10_000_000):
    return C.List((C.i(order), C.b(b"order-1"), C.b(b"usd:0.45")))


def don(order):
    return max(MIN_ADA, order * 10 // 100)


def out(pkh, lovelace, token=False, stake=False, script=False):
    cred = C.Constr(1, (C.b(pkh),)) if script else C.pubkey_credential(pkh)
    stk = (C.just(C.Constr(0, (C.pubkey_credential(STAKE),)))
           if stake else C.nothing())
    value = C.ada_value(lovelace)
    if token:
        value = C.Map(value.pairs + ((C.b(bytes([9]) * 28),
                                      C.Map(((C.b(b"T"), C.i(1)),))),))
    return C.Constr(0, (C.Constr(0, (cred, stk)), value,
                        C.Constr(0, ()), C.nothing()))


def split(order):
    d = don(order)
    return [out(MERCH, order - d), out(DONOR, d)]


def ctx(redeemer, dat, outputs, signers=(ADMIN,), purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, OTHER, 5_000_000)],
                     outputs=list(outputs), signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, dat)
    return C.script_context(info, redeemer, si)


O = 10_000_000
D = datum()
MS, DS = split(O)
cases = [
    ("acc-spend-10-ada-order", ctx(SPEND, D, split(O)), D, SPEND, "accept", "accept"),  # donation.hl:55-65 order 10000000: donation 1000000, merchant 9000000, both heads exact, admin signed
    ("acc-spend-50-ada-order", ctx(SPEND, datum(50_000_000), split(50_000_000)), datum(50_000_000), SPEND, "accept", "accept"),  # donation.hl:40-57 order 50000000: donation 5000000, merchant 45000000
    ("acc-spend-small-order-min-donation", ctx(SPEND, datum(5_000_000), split(5_000_000)), datum(5_000_000), SPEND, "accept", "accept"),  # donation.hl:42-46 order 5000000: 10% = 500000 < minAda so donation 1000000, merchant 4000000
    ("acc-spend-order-just-below-min", ctx(SPEND, datum(9_999_999), split(9_999_999)), datum(9_999_999), SPEND, "accept", "accept"),  # donation.hl:40-46 order 9999999: 10% = 999999 (integer division) < minAda so donation 1000000, merchant 8999999
    ("acc-spend-order-just-above-min", ctx(SPEND, datum(10_000_010), split(10_000_010)), datum(10_000_010), SPEND, "accept", "accept"),  # donation.hl:40-46 order 10000010: 10% = 1000001 >= minAda so donation 1000001, merchant 9000009
    ("acc-spend-order-rounds-down", ctx(SPEND, datum(12_345_678), split(12_345_678)), datum(12_345_678), SPEND, "accept", "accept"),  # donation.hl:40 order 12345678: 10% = 1234567 by integer division, merchant 11111111
    ("acc-spend-output-order-swapped", ctx(SPEND, D, [DS, MS]), D, SPEND, "accept", "accept"),  # donation.hl:60-61 outputs_sent_to filters by key, not by output position
    ("acc-spend-extra-change-output", ctx(SPEND, D, [MS, DS, out(OTHER, 3_000_000)]), D, SPEND, "accept", "accept"),  # donation.hl:60-65 other outputs are not inspected
    ("acc-spend-extra-signers", ctx(SPEND, D, [MS, DS], signers=(OTHER, ADMIN, MERCH)), D, SPEND, "accept", "accept"),  # donation.hl:63 is_signed_by asks only for the admin key among the signatories
    ("acc-spend-staking-parts-ignored", ctx(SPEND, D, [out(MERCH, 9_000_000, stake=True), out(DONOR, 1_000_000, stake=True)]), D, SPEND, "accept", "accept"),  # donation.hl:60-61 outputs_sent_to tests the pubkey credential only
    ("acc-spend-second-merchant-output-ignored", ctx(SPEND, D, [MS, DS, out(MERCH, 777)]), D, SPEND, "accept", "accept"),  # donation.hl:64 only the HEAD merchant output is compared
    ("acc-spend-second-donor-output-ignored", ctx(SPEND, D, [MS, DS, out(DONOR, 777, token=True)]), D, SPEND, "accept", "accept"),  # donation.hl:65 only the HEAD donor output is compared
    ("acc-spend-datum-unread-fields", ctx(SPEND, C.List((C.i(O), C.i(5), C.Map(()))), [MS, DS]), C.List((C.i(O), C.i(5), C.Map(()))), SPEND, "accept", "accept"),  # donation.hl:5-6,55 orderId and adaUsdPrce are never read, only orderAmount
    ("rej-spend-no-admin-signature", ctx(SPEND, D, [MS, DS], signers=()), D, SPEND, "reject", "reject"),  # donation.hl:63 DN1 is_signed_by(adminPkh) fails with no signatories
    ("rej-spend-merchant-signs-not-admin", ctx(SPEND, D, [MS, DS], signers=(MERCH,)), D, SPEND, "reject", "reject"),  # donation.hl:63 DN1 requires the admin key
    ("rej-spend-merchant-short-by-one", ctx(SPEND, D, [out(MERCH, 8_999_999), DS]), D, SPEND, "reject", "reject"),  # donation.hl:64 DN2 head value 8999999 != 9000000
    ("rej-spend-merchant-over-by-one", ctx(SPEND, D, [out(MERCH, 9_000_001), DS]), D, SPEND, "reject", "reject"),  # donation.hl:64 DN2 Value == is exact, 9000001 != 9000000
    ("rej-spend-donor-short-by-one", ctx(SPEND, D, [MS, out(DONOR, 999_999)]), D, SPEND, "reject", "reject"),  # donation.hl:65 DN3 head value 999999 != 1000000
    ("rej-spend-donor-over-by-one", ctx(SPEND, D, [MS, out(DONOR, 1_000_001)]), D, SPEND, "reject", "reject"),  # donation.hl:65 DN3 Value == is exact, 1000001 != 1000000
    ("rej-spend-merchant-output-carries-token", ctx(SPEND, D, [out(MERCH, 9_000_000, token=True), DS]), D, SPEND, "reject", "reject"),  # donation.hl:64 DN2 equality with Value::lovelace fails when the output also holds a token
    ("rej-spend-donor-output-carries-token", ctx(SPEND, D, [MS, out(DONOR, 1_000_000, token=True)]), D, SPEND, "reject", "reject"),  # donation.hl:65 DN3 equality with Value::lovelace fails with an extra token
    ("rej-spend-no-merchant-output", ctx(SPEND, D, [DS]), D, SPEND, "reject", "reject"),  # donation.hl:60,64 head of the empty merchant list fails
    ("rej-spend-no-donor-output", ctx(SPEND, D, [MS]), D, SPEND, "reject", "reject"),  # donation.hl:61,65 head of the empty donor list fails
    ("rej-spend-no-outputs", ctx(SPEND, D, []), D, SPEND, "reject", "reject"),  # donation.hl:64-65 both heads are missing
    ("rej-spend-merchant-head-wrong-second-right", ctx(SPEND, D, [out(MERCH, 8_999_999), MS, DS]), D, SPEND, "reject", "reject"),  # donation.hl:64 head is the FIRST merchant output, a correct later one does not help
    ("rej-spend-donor-head-wrong-second-right", ctx(SPEND, D, [MS, out(DONOR, 1_000_001), DS]), D, SPEND, "reject", "reject"),  # donation.hl:65 head is the FIRST donor output
    ("rej-spend-merchant-hash-at-script-credential", ctx(SPEND, D, [out(MERCH, 9_000_000, script=True), DS]), D, SPEND, "reject", "reject"),  # donation.hl:60 an output at a SCRIPT credential with the merchant hash is not sent to the pubkey
    ("rej-spend-donor-hash-at-script-credential", ctx(SPEND, D, [MS, out(DONOR, 1_000_000, script=True)]), D, SPEND, "reject", "reject"),  # donation.hl:61 an output at a SCRIPT credential with the donor hash is not sent to the pubkey
    ("rej-spend-minimum-donation-not-applied", ctx(SPEND, datum(5_000_000), [out(MERCH, 4_500_000), out(DONOR, 500_000)]), datum(5_000_000), SPEND, "reject", "reject"),  # donation.hl:42-46,65 order 5000000 needs donation 1000000 (minAda floor), the raw 10% = 500000 is wrong for DN3
    ("rej-spend-order-below-min-donation-merchant-negative", ctx(SPEND, datum(500_000), [out(MERCH, 500_000), out(DONOR, 1_000_000)]), datum(500_000), SPEND, "reject", "reject"),  # donation.hl:42-46,57,64 order 500000: donation 1000000 > order, merchant -500000; no output equals a negative lovelace value
    ("rej-spend-merchant-gets-donation-split-inverted", ctx(SPEND, D, [out(MERCH, 1_000_000), out(DONOR, 9_000_000)]), D, SPEND, "reject", "reject"),  # donation.hl:56-57,64-65 the 90/10 split swapped
    ("rej-spend-datum-amount-not-integer", ctx(SPEND, C.List((C.b(b"ten"), C.b(b"order-1"), C.b(b"usd"))), [MS, DS]), C.List((C.b(b"ten"), C.b(b"order-1"), C.b(b"usd"))), SPEND, "reject", "reject"),  # donation.hl:4,55 orderAmount is read as an Int
    ("rej-spend-datum-empty-list", ctx(SPEND, C.List(()), [MS, DS]), C.List(()), SPEND, "reject", "reject"),  # donation.hl:55 orderAmount is the head of the datum list and the list is empty
    ("acc-refund-honest", ctx(REFUND_R, D, [out(REFUND, O)]), D, REFUND_R, "accept", "accept"),  # donation.hl:68-73 admin signed and the refund key's head output holds exactly lovelace(orderAmount)
    ("acc-refund-other-amount", ctx(REFUND_R, datum(3_000_000), [out(REFUND, 3_000_000)]), datum(3_000_000), REFUND_R, "accept", "accept"),  # donation.hl:69,73 refund of a 3 ada order
    ("acc-refund-extra-outputs", ctx(REFUND_R, D, [out(OTHER, 1), out(REFUND, O), MS, DS]), D, REFUND_R, "accept", "accept"),  # donation.hl:68-73 other outputs are not inspected
    ("acc-refund-no-merchant-or-donor", ctx(REFUND_R, D, [out(REFUND, O)]), D, REFUND_R, "accept", "accept"),  # donation.hl:68-73 Refund never touches the merchant or donor outputs
    ("acc-refund-staking-part-ignored", ctx(REFUND_R, D, [out(REFUND, O, stake=True)]), D, REFUND_R, "accept", "accept"),  # donation.hl:70 outputs_sent_to ignores the staking part
    ("acc-refund-second-refund-output-ignored", ctx(REFUND_R, D, [out(REFUND, O), out(REFUND, 5, token=True)]), D, REFUND_R, "accept", "accept"),  # donation.hl:73 only the HEAD refund output is compared
    ("acc-refund-extra-signers", ctx(REFUND_R, D, [out(REFUND, O)], signers=(MERCH, ADMIN)), D, REFUND_R, "accept", "accept"),  # donation.hl:72 is_signed_by asks only for the admin key
    ("rej-refund-no-admin-signature", ctx(REFUND_R, D, [out(REFUND, O)], signers=()), D, REFUND_R, "reject", "reject"),  # donation.hl:72 DN4 is_signed_by(adminPkh) fails
    ("rej-refund-refund-key-signs-not-admin", ctx(REFUND_R, D, [out(REFUND, O)], signers=(REFUND,)), D, REFUND_R, "reject", "reject"),  # donation.hl:72 DN4 requires the admin key
    ("rej-refund-short-by-one", ctx(REFUND_R, D, [out(REFUND, O - 1)]), D, REFUND_R, "reject", "reject"),  # donation.hl:73 DN5 9999999 != 10000000
    ("rej-refund-over-by-one", ctx(REFUND_R, D, [out(REFUND, O + 1)]), D, REFUND_R, "reject", "reject"),  # donation.hl:73 DN5 Value == is exact, 10000001 != 10000000
    ("rej-refund-output-carries-token", ctx(REFUND_R, D, [out(REFUND, O, token=True)]), D, REFUND_R, "reject", "reject"),  # donation.hl:73 DN5 equality with Value::lovelace fails with an extra token
    ("rej-refund-no-refund-output", ctx(REFUND_R, D, [out(OTHER, O)]), D, REFUND_R, "reject", "reject"),  # donation.hl:70,73 head of the empty refund list fails
    ("rej-refund-no-outputs", ctx(REFUND_R, D, []), D, REFUND_R, "reject", "reject"),  # donation.hl:70,73 head of the empty refund list fails
    ("rej-refund-head-wrong-second-right", ctx(REFUND_R, D, [out(REFUND, O - 1), out(REFUND, O)]), D, REFUND_R, "reject", "reject"),  # donation.hl:73 head is the FIRST refund output
    ("rej-refund-hash-at-script-credential", ctx(REFUND_R, D, [out(REFUND, O, script=True)]), D, REFUND_R, "reject", "reject"),  # donation.hl:70 a script credential with the refund hash is not sent to the pubkey
    ("rej-refund-pays-merchant-instead", ctx(REFUND_R, D, [out(MERCH, O)]), D, REFUND_R, "reject", "reject"),  # donation.hl:70,73 the full order paid to the merchant satisfies neither DN5 nor sent_to(refundPkh)
    ("rej-refund-datum-amount-not-integer", ctx(REFUND_R, C.List((C.b(b"ten"),)), [out(REFUND, O)]), C.List((C.b(b"ten"),)), REFUND_R, "reject", "reject"),  # donation.hl:68 orderAmount is read as an Int
    ("rej-redeemer-integer", ctx(C.i(0), D, [MS, DS]), D, C.i(0), "reject", "reject"),  # donation.hl:9-12 a non-constr redeemer cannot be switched on
    ("rej-no-datum", ctx(SPEND, None, [MS, DS]), None, SPEND, "reject", "reject"),  # donation.hl:49 a spend without a datum leaves no datum argument
    ("rej-minting-purpose", ctx(SPEND, D, [MS, DS], purpose=C.minting_script_info(bytes([5]) * 28)), D, SPEND, "reject", "reject"),  # donation.hl:1 spending validator only
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
