# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-105-opshin-example-marketplace
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/marketplace.py
#   fetched blob sha: 184e69106fb5003debd62c897340353caf7ef864 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 3ee2cbec0196bd39d613381d05b49507fcbfb67558a77b1867b7a38d9d197952 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no validator parameters; price/vendor/owner ride the spent datum).
# NO SOURCE COPY: the tracked repo artifact checks and compiles (default and -O1).
# The stale E3102 datum-product refusal is FALSE at this commit: listing_datum_v1
# resolves and the module compiles to a two-clause validator. The recorded gap is
# ACCEPT-MORE: the artifact drops check_paid (marketplace.py:32-38) and
# check_single_utxo_spent (marketplace.py:41-47) on both legs, so it accepts
# spends the source rejects. No rewrite with existing features exists: output
# enumeration with lovelace lookup and own-address input counting have no
# locked-surface spelling (the tracked .clog header records both as CLG-15).
# WIRE SHAPE (verified row-by-row against the fetched original marketplace.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Listing(price: int, vendor: Address, owner: PubKeyHash) = Constr 0 [price, vendor, owner] @ marketplace.py:6-14
#   redeemer: ListingAction = Buy = Constr 0 [] @ marketplace.py:17-20 | Unlist = Constr 1 [] @ marketplace.py:23-26
#   validator core (marketplace.py:56-75): Spending purpose @ marketplace.py:64,
#     single-contract-UTxO precondition @ marketplace.py:41-47, applied @ marketplace.py:68;
#     Buy -> vendor paid >= price @ marketplace.py:32-38, applied @ marketplace.py:70-71;
#     Unlist -> owner signs @ marketplace.py:50-53, applied @ marketplace.py:72-73;
#     else "Wrong redeemer" @ marketplace.py:74-75
# WIRE-DATUM: Constr(tags=0;arity=3) @ marketplace.py:6-14
# WIRE-REDEEMER: Constr(tags=0;arity=0) | Constr(tags=1;arity=0) | Constr:2:0 (row 8 wrong redeemer tag) @ marketplace.py:74-75
#   row 1: marketplace.py:32-38, marketplace.py:68-71 (Buy, single contract UTxO, vendor paid: both ACCEPT)
#   row 2: marketplace.py:32-38, marketplace.py:70-71 (Buy, vendor underpaid: source REJECTS, artifact ACCEPTS: disclosed)
#   row 3: marketplace.py:41-47, marketplace.py:68-71 (Buy, two contract UTxOs: source REJECTS single-UTxO, artifact ACCEPTS: disclosed)
#   row 4: marketplace.py:50-53, marketplace.py:72-73 (Unlist, owner signs, single UTxO: both ACCEPT)
#   row 5: marketplace.py:50-53, marketplace.py:72-73 (Unlist, stranger signs: both REJECT)
#   row 6: marketplace.py:41-47, marketplace.py:68-73 (Unlist, owner signs, two contract UTxOs: source REJECTS, artifact ACCEPTS: disclosed)
#   row 7: marketplace.py:56-64 (minting purpose, not Spending: both REJECT)
#   row 8: marketplace.py:74-75 (wrong redeemer tag: both REJECT)
#!/usr/bin/env python3
"""Gap-demonstration battery CU-105-opshin-example-marketplace (RECORDED GAP).

Oracle: pinned original examples/smart_contracts/marketplace.py @ 87081774
(fetched 3ee2cbec... bytes, blob 184e6910...). Buy accepts iff exactly one
contract UTxO is spent (marketplace.py:41-47, applied :68) and some
vendor-addressed output carries >= price lovelace (check_paid :32-38, applied
:70-71); Unlist accepts iff exactly one contract UTxO is spent and the owner
signed (check_owner_signed :50-53, applied :72-73). The repo artifact compiles
(default and -O1) to a two-clause validator that drops the payment check and
the single-UTxO precondition on both legs, so rows 2, 3, 6 are DISCLOSED
widenings (the source rejects on the dropped gate while the artifact accepts).
Rows 1 and 4 are honored accepts; rows 5, 7, 8 are matched rejects. No
rewrite with existing locked features exists (no output enumeration with
lovelace lookup, no own-address input counting). Dual-verdict rows (name,
data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-105-opshin-example-marketplace"
TAG = "cu105"
SRC = os.path.join(REPO, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(REPO, "_build", "cardalog-corpus", UNIT)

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
WRONG = C.Constr(2, ())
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
    ("buy single utxo vendor paid (source ACCEPT; artifact ACCEPT)", ctx([], ONE_IN, PAID, BUY), DAT, BUY, "accept", "accept"),  # marketplace.py:32-38, marketplace.py:68-71
    ("buy vendor underpaid (source REJECT; artifact ACCEPT: disclosed)", ctx([], ONE_IN, SHORT, BUY), DAT, BUY, "reject", "accept"),  # marketplace.py:32-38, marketplace.py:70-71
    ("buy two contract utxos (source REJECT; artifact ACCEPT: disclosed)", ctx([], TWO_IN, PAID, BUY), DAT, BUY, "reject", "accept"),  # marketplace.py:41-47, marketplace.py:68-71
    ("unlist owner single utxo (source ACCEPT; artifact ACCEPT)", ctx([OWNER], ONE_IN, [], UNLIST), DAT, UNLIST, "accept", "accept"),  # marketplace.py:50-53, marketplace.py:72-73
    ("unlist stranger (source REJECT; artifact REJECT)", ctx([STRANGER], ONE_IN, [], UNLIST), DAT, UNLIST, "reject", "reject"),  # marketplace.py:50-53, marketplace.py:72-73
    ("unlist two contract utxos (source REJECT; artifact ACCEPT: disclosed)", ctx([OWNER], TWO_IN, [], UNLIST), DAT, UNLIST, "reject", "accept"),  # marketplace.py:41-47, marketplace.py:68-73
    ("minting purpose (source REJECT; artifact REJECT)", ctx([OWNER], ONE_IN, PAID, BUY, purpose=MINT), DAT, BUY, "reject", "reject"),  # marketplace.py:56-64
    ("wrong redeemer tag (source REJECT; artifact REJECT)", ctx([OWNER], ONE_IN, [], WRONG), DAT, WRONG, "reject", "reject"),  # marketplace.py:74-75
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
