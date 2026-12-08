# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-205-donation):
#   unit: CU-205-donation
#   original: lley154/helios-examples @ 186166e1a8dff66b1ddc6a064bc28f322e57150d : donation/contracts/donation.hl
#   fetched blob sha: 375c8c7c66af8ae42b90afce87ea2311cd559445 (origin: github)
#   source sha256: 51c0f129b3ac85cd089201c9c1cdf9fc4120fe890f0cdddb0be6dae92b4f5f0c
#     (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none; the merchant, donor, refund and admin pkhs, SPLIT = 90 and
# minAda = 1000000 are the source literals (donation.hl:14-37), spelled in the clauses.
# SOURCE COPY: repo artifact (v0.2.0 open-world dialect): bare-list datum with
# orderAmount read positionally; action enum spend/refund; donation = floor(10%)
# with the minAda floor as two exclusive clauses; first output to a pkh via a
# zero-earlier-count; exact lovelace-only Value equality via out_value_data +
# map_entry folds; admin signature via tx_signed_by.
# WIRE SHAPE (verified row-by-row against the fetched original donation.hl):
# ENCODER (original type definitions fixing tag/arity/field order): struct Datum / enum Redeemer (donation.hl:3-12)
#   datum: struct Datum {orderAmount: Int, orderId: ByteArray, adaUsdPrce: ByteArray}
#     = bare Data list [I amount, B id, B price] (donation.hl:3-7; Helios lowers a multi-field struct to a list)
#   redeemer: enum Redeemer {Spend, Refund} = Constr 0 [] / Constr 1 [] (donation.hl:9-12)
# WIRE-DATUM: list:3 @ donation.hl:3-7 | none @ donation.hl:49 | int @ donation.hl:49
# WIRE-REDEEMER: Constr(tags=0..1;arity=0) @ donation.hl:9-12
#   (row 30 feeds an absent datum, row 31 an int datum)
#   row 1: donation.hl:54-66 (spend, 20 ada order: merchant 18, donor 2, admin signs: ACCEPT)
#   row 2: donation.hl:60-61 (outputs in the other order: ACCEPT)
#   row 3: donation.hl:60-65 (unrelated extra outputs: ACCEPT)
#   row 4: donation.hl:63 (spend, no admin signature: REJECT)
#   row 5: donation.hl:63 (spend, signed by the merchant only: REJECT)
#   row 6: donation.hl:64 (merchant output one lovelace short: REJECT)
#   row 7: donation.hl:64 (merchant output one lovelace over: REJECT)
#   row 8: donation.hl:65 (donor output one lovelace short: REJECT)
#   row 9: donation.hl:65 (donor output one lovelace over: REJECT)
#   row 10: donation.hl:64 (merchant output holds an extra token, Value ==: REJECT)
#   row 11: donation.hl:65 (donor output holds an extra token, Value ==: REJECT)
#   row 12: donation.hl:60,64 (no merchant output, empty head: REJECT)
#   row 13: donation.hl:61,65 (no donor output, empty head: REJECT)
#   row 14: donation.hl:60,64 (the first merchant output is wrong, the second right: REJECT, head)
#   row 15: donation.hl:60,64 (the first merchant output is right, a later one differs: ACCEPT, head)
#   row 16: donation.hl:64-65 (merchant and donor amounts swapped: REJECT)
#   row 17: donation.hl:42-46 (order 10,000,000: donation 1,000,000 not below minAda: ACCEPT)
#   row 18: donation.hl:42-43 (order 9,999,990: raw 999,999 floors up to minAda 1,000,000: ACCEPT)
#   row 19: donation.hl:42-43 (order 9,999,990 paid at the raw 999,999: REJECT)
#   row 20: donation.hl:42-43 (order 5,000,000: donation minAda, merchant 4,000,000: ACCEPT)
#   row 21: donation.hl:40 (order 15,000,005: donation floors to 1,500,000: ACCEPT)
#   row 22: donation.hl:40 (order 15,000,005 paid the rounded-up 1,500,001: REJECT)
#   row 23: donation.hl:67-74 (refund exact orderAmount to the refund key, admin signs: ACCEPT)
#   row 24: donation.hl:72 (refund, no admin signature: REJECT)
#   row 25: donation.hl:73 (refund one lovelace short: REJECT)
#   row 26: donation.hl:73 (refund output holds an extra token: REJECT)
#   row 27: donation.hl:70 (refund paid to the merchant, no refund output: REJECT)
#   row 28: donation.hl:70,73 (first refund output wrong, second right: REJECT, head)
#   row 29: donation.hl:70-73 (refund with unrelated extra outputs: ACCEPT)
#   row 30: donation.hl:49 (spent input without a datum: REJECT)
#   row 31: donation.hl:49,55 (int datum, not the 3-field struct: REJECT)
#   row 32: donation.hl:1,49 (minting purpose: REJECT)
#   row 33: donation.hl:54-66 (spend redeemer fed only the refund output: REJECT)
#   row 34: donation.hl:55 (datum orderAmount field is bytes: REJECT)
"""Battery CU-205-donation (FAITHFUL).

Oracle: pinned original donation.hl @ 186166e1. Spend pays the first output to
the merchant exactly (order - donation) lovelace and the first output to the
donor exactly the donation, where donation = max(floor(order * 10 / 100),
1,000,000); Refund pays the first refund output exactly orderAmount; both need
the admin signature (:49-76). Value == makes the outputs lovelace-only.
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-205-donation"
TAG = "cu205"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "donation.hl"

MERCH = "3d62bfdff66855d150b6cf97e4509ef78f5ea6245f642adf7629338c"
DONOR = "b2b0a5ceaf7bc9a56fe619819b8891e6bafeff5c2cb275e333f97a9f"
REFUND = "a0aab2573c3bf101740f6e860e35cb92eea0dd30e8117b30771029a9"
ADMIN = "b9abcf6867519e28042048aa11207214a52e6d5d3288b752d1c27682"
THIRD = "7e" * 28
SPEND, REF = "Constr 0 []", "Constr 1 []"


def dat(order=20_000_000):
    return "List [I %d, B #6f726465722d31, B #313233]" % order


def o(h, lovelace, extra=None):
    return txout(h, lovelace, extra)


def c(outs, order=20_000_000, red=SPEND, sigs=(ADMIN,), datum="auto", purpose="spend"):
    if datum == "auto":
        datum = dat(order)
    ins = [txin(OWN, 0, txout(SH, order + 2_000_000, script=True, datum="Constr 2 [%s]" % (datum or "Constr 0 []")))]
    pur = spend(OWN, 0, datum) if purpose == "spend" else purpose
    return (ctxv(inputs=ins, outputs=outs, sigs=sigs, purpose=pur, redeemer=red), datum, red)


def split(order):
    raw = order * 10 // 100
    d = max(raw, 1_000_000)
    return order - d, d


def sp(order=20_000_000, **kw):
    m, d = split(order)
    return c([o(MERCH, m), o(DONOR, d)], order=order, **kw)


rows = [
  ("spend 20 ada exact", "Accept", "Accept", sp(), ORIG + ":54-66"),
  ("outputs in the other order", "Accept", "Accept", c([o(DONOR, 2_000_000), o(MERCH, 18_000_000)]), ORIG + ":60-61"),
  ("unrelated extra outputs", "Accept", "Accept", c([o(THIRD, 5_000_000), o(MERCH, 18_000_000), o(DONOR, 2_000_000), o(THIRD, 1)]), ORIG + ":60-65"),
  ("no admin signature", "Reject", "Reject", sp(sigs=()), ORIG + ":63"),
  ("merchant signs only", "Reject", "Reject", sp(sigs=(MERCH,)), ORIG + ":63"),
  ("merchant one lovelace short", "Reject", "Reject", c([o(MERCH, 17_999_999), o(DONOR, 2_000_000)]), ORIG + ":64"),
  ("merchant one lovelace over", "Reject", "Reject", c([o(MERCH, 18_000_001), o(DONOR, 2_000_000)]), ORIG + ":64"),
  ("donor one lovelace short", "Reject", "Reject", c([o(MERCH, 18_000_000), o(DONOR, 1_999_999)]), ORIG + ":65"),
  ("donor one lovelace over", "Reject", "Reject", c([o(MERCH, 18_000_000), o(DONOR, 2_000_001)]), ORIG + ":65"),
  ("merchant output with an extra token", "Reject", "Reject", c([o(MERCH, 18_000_000, {(CS, TN): 1}), o(DONOR, 2_000_000)]), ORIG + ":64"),
  ("donor output with an extra token", "Reject", "Reject", c([o(MERCH, 18_000_000), o(DONOR, 2_000_000, {(CS, TN): 1})]), ORIG + ":65"),
  ("no merchant output", "Reject", "Reject", c([o(DONOR, 2_000_000)]), ORIG + ":60,64"),
  ("no donor output", "Reject", "Reject", c([o(MERCH, 18_000_000)]), ORIG + ":61,65"),
  ("first merchant output wrong, second right", "Reject", "Reject",
   c([o(MERCH, 1_000_000), o(MERCH, 18_000_000), o(DONOR, 2_000_000)]), ORIG + ":60,64"),
  ("first merchant output right, later one differs", "Accept", "Accept",
   c([o(MERCH, 18_000_000), o(MERCH, 1_000_000), o(DONOR, 2_000_000)]), ORIG + ":60,64"),
  ("merchant and donor amounts swapped", "Reject", "Reject", c([o(MERCH, 2_000_000), o(DONOR, 18_000_000)]), ORIG + ":64-65"),
  ("order 10,000,000 (donation exactly minAda)", "Accept", "Accept", sp(10_000_000), ORIG + ":42-46"),
  ("order 9,999,990 floors up to minAda", "Accept", "Accept", sp(9_999_990), ORIG + ":42-43"),
  ("order 9,999,990 paid at the raw 999,999", "Reject", "Reject",
   c([o(MERCH, 8_999_991), o(DONOR, 999_999)], order=9_999_990), ORIG + ":42-43"),
  ("order 5,000,000 (minAda donation)", "Accept", "Accept", sp(5_000_000), ORIG + ":42-43"),
  ("order 15,000,005 floors to 1,500,000", "Accept", "Accept", sp(15_000_005), ORIG + ":40"),
  ("order 15,000,005 paid the rounded-up 1,500,001", "Reject", "Reject",
   c([o(MERCH, 13_500_004), o(DONOR, 1_500_001)], order=15_000_005), ORIG + ":40"),
  ("refund exact orderAmount", "Accept", "Accept", c([o(REFUND, 20_000_000)], red=REF), ORIG + ":67-74"),
  ("refund without admin signature", "Reject", "Reject", c([o(REFUND, 20_000_000)], red=REF, sigs=()), ORIG + ":72"),
  ("refund one lovelace short", "Reject", "Reject", c([o(REFUND, 19_999_999)], red=REF), ORIG + ":73"),
  ("refund output with an extra token", "Reject", "Reject", c([o(REFUND, 20_000_000, {(CS, TN): 1})], red=REF), ORIG + ":73"),
  ("refund paid to the merchant", "Reject", "Reject", c([o(MERCH, 20_000_000)], red=REF), ORIG + ":70"),
  ("first refund output wrong, second right", "Reject", "Reject",
   c([o(REFUND, 5_000_000), o(REFUND, 20_000_000)], red=REF), ORIG + ":70,73"),
  ("refund with unrelated extra outputs", "Accept", "Accept",
   c([o(THIRD, 3_000_000), o(REFUND, 20_000_000), o(MERCH, 7)], red=REF), ORIG + ":70-73"),
  ("spent input without a datum", "Reject", "Reject", c([o(MERCH, 18_000_000), o(DONOR, 2_000_000)], datum=None), ORIG + ":49"),
  ("int datum", "Reject", "Reject", c([o(MERCH, 18_000_000), o(DONOR, 2_000_000)], datum="I 20000000"), ORIG + ":49,55"),
  ("minting purpose", "Reject", "Reject",
   c([o(MERCH, 18_000_000), o(DONOR, 2_000_000)], purpose="Constr 0 [B #%s]" % CS), ORIG + ":1,49"),
  ("spend redeemer, only the refund output", "Reject", "Reject", c([o(REFUND, 20_000_000)]), ORIG + ":54-66"),
  ("datum orderAmount is bytes", "Reject", "Reject",
   c([o(MERCH, 18_000_000), o(DONOR, 2_000_000)], datum="List [B #00, B #6f, B #31]"), ORIG + ":55"),
]

if __name__ == "__main__":
    br = [(n, "accept" if oo == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, oo, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
