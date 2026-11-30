# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-234-hebi-example-contracts):
#   unit: CU-234-hebi-example-contracts
#   original: OpShin/hebi @ c598196f2d20b5a053d1a0dedd7e551d74299cac : examples/smart_contracts/marketplace.py
#   fetched blob sha: b79de4ddf0a1498191be009d483f330aea659e23 (origin: github)
#   source sha256: ebaae625d64a05462eab193a6cfc6c2dac5156aa6e67779dc6625b4c300b4ebe
#     (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none parameterised. State schema comes from the sibling
# listing_datum_v1 datum module (stdlib).
# SOURCE COPY: repo artifact (r31: whole-address vendor payment in two
# clauses + own-credential single-UTxO count; owner-signed unlist).
# WIRE SHAPE (verified row-by-row against the fetched original marketplace.py):
# ENCODER (original type definitions fixing tag/arity/field order): Listing(price, vendor, owner) (marketplace.py:4-12); Buy/Unlist tags (marketplace.py:14-26); validator (marketplace.py:55-69)
#   datum: Listing (price int, vendor Address, owner PubKeyHash), Constr 0
#   redeemer: Buy = Constr 0 / Unlist = Constr 1 (payload-free tags)
#   buy: some single output carries >= price lovelace to the WHOLE vendor
#     address (check_paid :29-36); exactly one input at the own address
#     (check_single_utxo_spent :39-48, applied :61)
#   unlist: datum.owner in signatories (:51-52, applied :64-65)
#   other purpose / other redeemer: assert False (:66-69)
#   disclosed approximation (r35): the whole buy leg is dropped
#     fail-closed (neither the payment-key nor the script-hash read
#     fences the staking credential, review-r34 Z1), so honest buys
#     (rows 1, 15, 17) reject here while the source accepts
#   open question: M3 feeds vendor = I 0 on the unlist path (which reads
#     only datum.owner); both sides accept under the lazy-decode reading.
#     The strict-decode alternative (hebi dataclass decode rejects a
#     non-Address vendor eagerly) is UNVERIFIED - hebi is not executable
#     here and no local copy exists; recorded, not resolved.
# WIRE-DATUM: Constr(tags=0;arity=3) @ marketplace.py:55 | none @ marketplace.py:55 | int @ marketplace.py:63
#   (row 7 negative control: absent datum; row 8 negative control: int datum I 5: both REJECT)
# WIRE-REDEEMER: Constr(tags=0..1;arity=0) @ marketplace.py:14-26 | Constr(tags=2;arity=0) @ marketplace.py:66-67
#   (row 12 negative control: redeemer tag 2: both REJECT)
#   row 1: marketplace.py:29-36,55-63 (buy, pubkey vendor paid = price: source ACCEPT; artifact REJECT: disclosed under-accept, buy leg dropped r35)
#   row 2: marketplace.py:33 (buy, vendor paid price-1: both REJECT)
#   row 3: marketplace.py:31-36 (buy, nothing paid to vendor: both REJECT)
#   row 4: marketplace.py:39-48,61 (buy, two own-script inputs: both REJECT)
#   row 5: marketplace.py:33 (buy, vendor key w/ foreign staking: both REJECT after r34 pubkey-leg drop)
#   row 6: marketplace.py:31-35 (buy, price split over two outputs: both REJECT)
#   row 7: marketplace.py:55 (buy, absent datum: both REJECT)
#   row 8: marketplace.py:63 (buy, datum I 5, non-Constr: both REJECT)
#   row 9: marketplace.py:51-52,64-65 (unlist, owner signs: both ACCEPT)
#   row 10: marketplace.py:52 (unlist, stranger signs: both REJECT)
#   row 11: marketplace.py:39-48,61 (unlist, two own-script inputs: both REJECT)
#   row 12: marketplace.py:66-67 (redeemer Constr 2: both REJECT)
#   row 13: marketplace.py:68-69 (minting purpose: both REJECT)
#   row 14: marketplace.py:65 (unlist, vendor I 0, owner-only read: both ACCEPT under lazy decode, UNVERIFIED strict alternative)
#   row 15: marketplace.py:33 (buy, script vendor paid whole address: source ACCEPT; artifact REJECT: disclosed under-accept, buy leg dropped r35)
#   row 16: marketplace.py:29-36 (buy Z1, datum vendor script addr+stake, paid to script hash w/o stake: source REJECT whole-address ==; artifact REJECT leg dropped r35)
#   row 17: marketplace.py:29-36 (buy Z2, datum vendor script addr+stake, paid to same whole address: source ACCEPT; artifact REJECT: disclosed under-accept, buy leg dropped r35)
#   row 18: marketplace.py:31-35 (buy Z3, price split over two script outputs: source REJECT any single output; artifact REJECT)
"""Battery CU-234-hebi-example-contracts (PARTIAL: 15/18 match, Rows 1, 15 and 17 disclosed under-accepts).

Oracle: pinned original marketplace.py @ c598196f (reviewer 15-row table,
review-r30 q3/B/cu234/probe.log: rewrite closes 5 of 6 over-accepts).
Lane 94 r35 drops the whole buy leg fail-closed (neither the payment-key
nor the script-hash read fences the staking credential, review-r34 Z1):
B1, B9 and Z2 are disclosed under-accepts and B5, Z1 and Z3 reject
exactly as the source. 18 rows, dflt/-O1 agree, zero over-accepts.
"""
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-234-hebi-example-contracts"
TAG = "cu234"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "marketplace.py"

VEND, OWNR, SX = "66" * 28, "77" * 28, "99" * 28
PRICE = 20000000
VADDR = addr(VEND)
DAT = "Constr 0 [I %d, %s, B #%s]" % (PRICE, VADDR, OWNR)
OWNIN = txin(OWN, 0, txout(SH, 5000000, {(CS, TN): 1}, script=True, datum="Constr 2 [%s]" % DAT))
SIBIN = txin(OTHER, 4, txout(SH, 5000000, script=True, datum="Constr 2 [%s]" % DAT))
FEEIN = txin(OTHER, 1, txout(BEN, 50000000))
BUY, UNL = "Constr 0 []", "Constr 1 []"


def staked_out(h, amt):
    return "Constr 0 [Constr 0 [Constr 0 [B #%s], Constr 0 [Constr 0 [Constr 0 [B #%s]]]], %s, Constr 0 [], Constr 1 []]" % (
        h, "ab" * 28, value({("", ""): amt}))


STK = "ab" * 28


def saddr_staked(h):
    return "Constr 0 [Constr 1 [B #%s], Constr 0 [Constr 0 [Constr 0 [B #%s]]]]" % (h, STK)


def saddr_plain(h):
    return "Constr 0 [Constr 1 [B #%s], Constr 1 []]" % h


def out_at(a, amt):
    return "Constr 0 [%s, %s, Constr 0 [], Constr 1 []]" % (a, value({("", ""): amt}))


DAT_S = "Constr 0 [I %d, %s, B #%s]" % (PRICE, saddr_staked(VEND), OWNR)


def c(red, outputs=None, inputs=None, sigs=(), datum=DAT, purpose=None):
    return (ctxv(inputs=inputs or [OWNIN, FEEIN], outputs=outputs if outputs is not None else [txout(VEND, PRICE)],
                 sigs=sigs, redeemer=red, purpose=purpose or spend(OWN, 0, datum)),
            datum, red)


rows = [
  ("B1 buy: 1 own input, pubkey vendor paid = price (source ACCEPT; artifact REJECT: disclosed under-accept, leg dropped r35)", "Accept", "Reject", c(BUY), ORIG + ":29-36,55-63"),
  ("B2 buy: vendor paid price-1", "Reject", "Reject", c(BUY, outputs=[txout(VEND, PRICE - 1)]), ORIG + ":33"),
  ("B3 buy: nothing paid to vendor", "Reject", "Reject", c(BUY, outputs=[txout(SX, PRICE)]), ORIG + ":31-36"),
  ("B4 buy: two own-script inputs", "Reject", "Reject", c(BUY, inputs=[OWNIN, SIBIN, FEEIN]), ORIG + ":39-48,61"),
  ("B5 buy: paid to vendor key w/ other staking cred (source REJECT; artifact REJECT: leg dropped r35)", "Reject", "Reject", c(BUY, outputs=[staked_out(VEND, PRICE)]), ORIG + ":33 whole address =="),
  ("B6 buy: price split over two vendor outputs", "Reject", "Reject", c(BUY, outputs=[txout(VEND, PRICE // 2), txout(VEND, PRICE // 2)]), ORIG + ":31-35 any single output"),
  ("B7 buy: absent datum", "Reject", "Reject", c(BUY, datum=None), ORIG + ":55 datum: Listing"),
  ("B8 buy: datum I 5", "Reject", "Reject", c(BUY, datum="I 5"), ORIG + ":63 datum.vendor on non-Constr"),
  ("U1 unlist: owner signs, 1 own input", "Accept", "Accept", c(UNL, sigs=[OWNR], outputs=[]), ORIG + ":51-52,64-65"),
  ("U2 unlist: stranger signs", "Reject", "Reject", c(UNL, sigs=[SX]), ORIG + ":52"),
  ("U3 unlist: owner, two own-script inputs", "Reject", "Reject", c(UNL, sigs=[OWNR], inputs=[OWNIN, SIBIN, FEEIN]), ORIG + ":39-48,61"),
  ("M1 redeemer Constr 2 []", "Reject", "Reject", c("Constr 2 []", sigs=[OWNR]), ORIG + ":66-67"),
  ("M2 minting purpose", "Reject", "Reject", c(BUY, sigs=[OWNR], purpose="Constr 0 [B #%s]" % CS), ORIG + ":68-69"),
  ("M3 unlist: vendor field not an Address (I 0) [OPEN]", "Accept", "Accept", c(UNL, sigs=[OWNR], datum="Constr 0 [I %d, I 0, B #%s]" % (PRICE, OWNR)), ORIG + ":65 reads only datum.owner (UNVERIFIED hebi decode)"),
  ("B9 buy: datum vendor is script addr, paid whole script addr (source ACCEPT; artifact REJECT disclosed under-accept)", "Accept", "Reject", c(BUY, outputs=["Constr 0 [%s, %s, Constr 0 [], Constr 1 []]" % (addr(VEND, script=True), value({("", ""): PRICE}))], datum="Constr 0 [I %d, %s, B #%s]" % (PRICE, addr(VEND, script=True), OWNR)), ORIG + ":33 whole address"),
  ("Z1 buy: datum vendor script addr+stake, paid to script hash w/o stake (source REJECT whole-address ==)", "Reject", "Reject", c(BUY, outputs=[out_at(saddr_plain(VEND), PRICE)], datum=DAT_S), ORIG + ":29-36"),
  ("Z2 buy: datum vendor script addr+stake, paid to same whole address (source ACCEPT; artifact REJECT disclosed under-accept)", "Accept", "Reject", c(BUY, outputs=[out_at(saddr_staked(VEND), PRICE)], datum=DAT_S), ORIG + ":29-36"),
  ("Z3 buy: datum vendor script addr (no stake), price split over two script outputs (source REJECT any single output)", "Reject", "Reject", c(BUY, outputs=[out_at(saddr_plain(VEND), PRICE // 2), out_at(saddr_plain(VEND), PRICE // 2)], datum="Constr 0 [I %d, %s, B #%s]" % (PRICE, saddr_plain(VEND), OWNR)), ORIG + ":31-35"),
]

if __name__ == "__main__":
    br = [(n, "accept" if o == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
