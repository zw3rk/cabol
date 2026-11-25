# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-234-hebi-example-contracts
#   original: OpShin/hebi @ c598196f2d20b5a053d1a0dedd7e551d74299cac : examples/smart_contracts/marketplace.py
#   fetched blob sha: b79de4ddf0a1498191be009d483f330aea659e23 (origin: github; bytes fetched at the pinned commit)
#   source sha256: ebaae625d64a05462eab193a6cfc6c2dac5156aa6e67779dc6625b4c300b4ebe (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no parameters; vendor/owner ride the spent datum).
# SOURCE COPY: batch copy rewrite-CU-234-hebi-example-contracts/CU-234-....clog
# (byte-identical to the repo artifact) plus authored listing_datum_v1.clog
# carrying listing_datum/3 (integer, address, payment_key_hash) per Listing
# (marketplace.py:4-11, no CONSTR_ID -> Constr 0, field order). The repo copy
# refuses compile (CLOG-E3102); the batch copy compiles default and -O1.
# No policy line altered.
# WIRE SHAPE (verified row-by-row against the fetched original marketplace.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Listing(price, vendor: Address, owner) (marketplace.py:4-11, Constr 0)
#   redeemer: ListingAction = Buy = Constr 0 [] (marketplace.py:15-17) | Unlist = Constr 1 [] (:20-23)
#   validator core (marketplace.py:51-65): single-contract-UTxO precondition (:39-48, :53) + Buy -> vendor paid >= price (:29-36, :57) | Unlist -> owner signs (:49-50, :59)
# WIRE-DATUM: Constr(tags=0;arity=3) @ marketplace.py:4-11
# WIRE-REDEEMER: Constr(tags=0;arity=0) | Constr(tags=1;arity=0) @ marketplace.py:15-23
#   row 1: marketplace.py:53-57 (Buy, single contract UTxO, vendor paid: both ACCEPT)
#   row 2: marketplace.py:53-57 (Buy, vendor underpaid: source REJECTS, artifact ACCEPTS: disclosed)
#   row 3: marketplace.py:53,60-65 (Buy, two contract UTxOs: source REJECTS single-UTxO, artifact ACCEPTS: disclosed)
#   row 4: marketplace.py:59 (Unlist, owner signs, single UTxO: both ACCEPT)
#   row 5: marketplace.py:59 (Unlist, stranger signs: both REJECT)
#   row 6: marketplace.py:60-65 (Unlist, two contract UTxOs: source REJECTS, artifact ACCEPTS: disclosed)
#   row 7: marketplace.py:66-68 (wrong purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-234-hebi-example-contracts (PARTIAL).

Oracle: pinned original examples/smart_contracts/marketplace.py @ c598196
(fetched ebaae625... bytes). Buy accepts iff exactly one contract UTxO is
spent and some vendor-addressed output carries >= price lovelace (:53-57);
Unlist accepts iff exactly one contract UTxO is spent and the owner signed
(:53, :59). The artifact drops the payment check and the single-UTxO
precondition on both legs.

Rows 1 and 4 are honored accepts. Rows 2, 3, 6 are DISCLOSED accept-more
rows (dropped payment / dropped single-UTxO). Row 5 and 7 match.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-234-hebi-example-contracts"
TAG = "cu234"
BATCH = "/Users/angerman/Projects/zw3rk/cabol/.controller/l94-count/r29/batches/7/rewrite-" + UNIT
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

VENDOR = bytes.fromhex("3a" * 28)
OWNER = bytes.fromhex("3b" * 28)
STRANGER = bytes.fromhex("3c" * 28)
TXID = bytes.fromhex("aa" * 32)
TXID2 = bytes.fromhex("bb" * 32)
PRICE = 5_000_000


def listing(price=PRICE, vendor=VENDOR, owner=OWNER):
    return C.Constr(0, (C.i(price), C.ledger_address(vendor), C.b(owner)))


BUY = C.Constr(0, ())
UNLIST = C.Constr(1, ())
DAT = listing()
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers, inputs, outputs, redeemer, datum_obj=DAT, purpose=None):
    info = C.tx_info(inputs=inputs, outputs=outputs,
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum_obj)
    return C.script_context(info, redeemer, si)


ONE_IN = [C.tx_in(TXID, 0, VENDOR, 6_000_000)]
TWO_IN = [C.tx_in(TXID, 0, VENDOR, 6_000_000), C.tx_in(TXID2, 1, VENDOR, 6_000_000)]
PAID = [C.tx_out(VENDOR, PRICE)]
SHORT = [C.tx_out(VENDOR, PRICE - 1_000_000)]

cases = [
    ("buy single utxo vendor paid (source ACCEPT)", ctx([], ONE_IN, PAID, BUY), DAT, BUY, "accept", "accept"),  # marketplace.py:53-57
    ("buy vendor underpaid (source REJECT; artifact ACCEPTS: disclosed)", ctx([], ONE_IN, SHORT, BUY), DAT, BUY, "reject", "accept"),  # marketplace.py:29-36
    ("buy two contract utxos (source REJECT; artifact ACCEPTS: disclosed)", ctx([], TWO_IN, PAID, BUY), DAT, BUY, "reject", "accept"),  # marketplace.py:39-48
    ("unlist owner single utxo (source ACCEPT)", ctx([OWNER], ONE_IN, [], UNLIST), DAT, UNLIST, "accept", "accept"),  # marketplace.py:53-59
    ("unlist stranger (source REJECT)", ctx([STRANGER], ONE_IN, [], UNLIST), DAT, UNLIST, "reject", "reject"),  # marketplace.py:49-50
    ("unlist two contract utxos (source REJECT; artifact ACCEPTS: disclosed)", ctx([OWNER], TWO_IN, [], UNLIST), DAT, UNLIST, "reject", "accept"),  # marketplace.py:39-48
    ("wrong purpose (source REJECT)", ctx([OWNER], ONE_IN, PAID, BUY, purpose=MINT), DAT, BUY, "reject", "reject"),  # marketplace.py:66-68
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
