# PROVENANCE (lane 94 r34, mechanically checked):
#   unit: CU-105-opshin-example-marketplace
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/marketplace.py
#   fetched blob sha: 184e69106fb5003debd62c897340353caf7ef864 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 3ee2cbec0196bd39d613381d05b49507fcbfb67558a77b1867b7a38d9d197952 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no validator parameters; price/vendor/owner ride the spent datum).
# SOURCE COPY: repo artifact (r34: whole-address vendor payment in two
# clauses + own-credential single-UTxO count, the CU-234 lead idiom;
# owner-signed unlist). Datum module listing_datum_v1 resolves from the
# embedded library (sibling <datum>_v1 convention).
# WIRE SHAPE (verified row-by-row against the fetched original marketplace.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Listing(price: int, vendor: Address, owner: PubKeyHash) = Constr 0 [price, vendor, owner] @ marketplace.py:6-14
#   redeemer: ListingAction = Buy = Constr 0 [] @ marketplace.py:17-20 | Unlist = Constr 1 [] @ marketplace.py:23-26
#   validator core (marketplace.py:56-75): Spending purpose @ marketplace.py:64,
#     single-contract-UTxO precondition @ marketplace.py:41-47, applied @ marketplace.py:68;
#     Buy -> vendor paid >= price @ marketplace.py:32-38, applied @ marketplace.py:70-71;
#     Unlist -> owner signs @ marketplace.py:50-53, applied @ marketplace.py:72-73;
#     else "Wrong redeemer" @ marketplace.py:74-75
#   r34: the pubkey-vendor clause is dropped (payment-key-only reads
#     cannot fence the staking part, the CU-234 B5 class). Row 1 is a
#     disclosed under-accept; row 9 now rejects exactly as the source.
# WIRE-DATUM: Constr(tags=0;arity=3) @ marketplace.py:6-14
# WIRE-REDEEMER: Constr(tags=0;arity=0) | Constr(tags=1;arity=0) | Constr:2:0 (row 8 wrong redeemer tag) @ marketplace.py:74-75
#   row 1: marketplace.py:32-38, marketplace.py:68-71 (Buy, single contract UTxO, pubkey vendor paid: source ACCEPT; artifact REJECT: disclosed under-accept, buy leg dropped r35)
#   row 2: marketplace.py:32-38, marketplace.py:70-71 (Buy, vendor underpaid: both REJECT)
#   row 3: marketplace.py:41-47, marketplace.py:68-71 (Buy, two contract UTxOs: both REJECT)
#   row 4: marketplace.py:50-53, marketplace.py:72-73 (Unlist, owner signs, single UTxO: both ACCEPT)
#   row 5: marketplace.py:50-53, marketplace.py:72-73 (Unlist, stranger signs: both REJECT)
#   row 6: marketplace.py:41-47, marketplace.py:68-73 (Unlist, owner signs, two contract UTxOs: both REJECT)
#   row 7: marketplace.py:56-64 (minting purpose, not Spending: both REJECT)
#   row 8: marketplace.py:74-75 (wrong redeemer tag: both REJECT)
#   row 9: marketplace.py:32-38 (Buy, paid to vendor key with other staking cred: both REJECT after r34 pubkey-leg drop)
#   row 10: marketplace.py:32-38 (Buy Z1, datum vendor script addr+stake, paid to script hash w/o stake: both REJECT whole address ==)
#   row 11: marketplace.py:32-38 (Buy Z2, datum vendor script addr+stake, paid to same whole address: source ACCEPT; artifact REJECT disclosed under-accept, buy leg dropped r35)
#   row 12: marketplace.py:32-38 (Buy Z3, price split over two script outputs: both REJECT any single output)
#!/usr/bin/env python3
"""Battery CU-105-opshin-example-marketplace (PARTIAL: 10/12 match, rows 1 and 11 disclosed under-accepts).

Oracle: pinned original examples/smart_contracts/marketplace.py @ 87081774
(fetched 3ee2cbec... bytes, blob 184e6910...). Buy accepts iff exactly one
contract UTxO is spent (marketplace.py:41-47, applied :68) and some single
vendor-addressed output carries >= price lovelace (check_paid :32-38, applied
:70-71); Unlist accepts iff exactly one contract UTxO is spent and the owner
signed (check_owner_signed :50-53, applied :72-73). The r35 artifact drops
the whole Buy leg fail-closed (neither the payment-key nor the script-hash
read fences the staking credential), so rows 2, 3, 6, 9, 10 and 12 reject
exactly as the source. Honest buys are disclosed under-accepts: row 1
(pubkey-vendor) and row 11 (script-vendor whole address). Row 4 is the
honored accept. Dual-verdict rows (name, data, datum, redeemer, orig, art).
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
SH = bytes.fromhex("dd" * 28)
STAKE = bytes.fromhex("ab" * 28)
TXID = bytes.fromhex("aa" * 32)
TXID2 = bytes.fromhex("bb" * 32)
PRICE = 5_000_000


def listing(price=PRICE, vendor=VENDOR, owner=OWNER):
    return C.Constr(0, (C.i(price), C.ledger_address(vendor), C.b(owner)))


def script_address(h=SH):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


def script_tx_out(lovelace, h=SH):
    return C.Constr(0, (script_address(h), C.ada_value(lovelace), C.Constr(0, ()), C.nothing()))


def script_tx_in(tx_id, index, lovelace, h=SH):
    return C.Constr(0, (C.tx_out_ref(tx_id, index), script_tx_out(lovelace, h)))


def staked_tx_out(pkh, stake_pkh, lovelace):
    addr = C.Constr(0, (C.pubkey_credential(pkh),
                        C.just(C.Constr(0, (C.pubkey_credential(stake_pkh),)))))
    return C.Constr(0, (addr, C.ada_value(lovelace), C.Constr(0, ()), C.nothing()))


VSH = bytes.fromhex("3e" * 28)


def script_staked_address(h, stake):
    st = C.just(C.Constr(0, (C.pubkey_credential(stake),)))
    return C.Constr(0, (C.Constr(1, (C.b(h),)), st))


def script_out_at(addr, lovelace):
    return C.Constr(0, (addr, C.ada_value(lovelace), C.Constr(0, ()),
                        C.nothing()))


def staked_listing(price, script_h, stake, owner):
    return C.Constr(0, (C.i(price), script_staked_address(script_h, stake),
                        C.b(owner)))


BUY = C.Constr(0, ())
UNLIST = C.Constr(1, ())
WRONG = C.Constr(2, ())
DAT = listing()
D_STK = staked_listing(PRICE, VSH, STAKE, OWNER)
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers, inputs, outputs, redeemer, datum_obj=DAT, purpose=None):
    info = C.tx_info(inputs=inputs, outputs=outputs,
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum_obj)
    return C.script_context(info, redeemer, si)


ONE_IN = [script_tx_in(TXID, 0, 6_000_000)]
TWO_IN = [script_tx_in(TXID, 0, 6_000_000), script_tx_in(TXID2, 1, 6_000_000)]
PAID = [C.tx_out(VENDOR, PRICE)]
SHORT = [C.tx_out(VENDOR, PRICE - 1_000_000)]
STAKED_PAID = [staked_tx_out(VENDOR, STAKE, PRICE)]

cases = [
    ("buy single utxo pubkey vendor paid (source ACCEPT; artifact REJECT: disclosed under-accept, leg dropped r35)", ctx([], ONE_IN, PAID, BUY), DAT, BUY, "accept", "reject"),  # marketplace.py:32-38, marketplace.py:68-71
    ("buy vendor underpaid (source REJECT; artifact REJECT)", ctx([], ONE_IN, SHORT, BUY), DAT, BUY, "reject", "reject"),  # marketplace.py:32-38, marketplace.py:70-71
    ("buy two contract utxos (source REJECT; artifact REJECT)", ctx([], TWO_IN, PAID, BUY), DAT, BUY, "reject", "reject"),  # marketplace.py:41-47, marketplace.py:68-71
    ("unlist owner single utxo (source ACCEPT; artifact ACCEPT)", ctx([OWNER], ONE_IN, [], UNLIST), DAT, UNLIST, "accept", "accept"),  # marketplace.py:50-53, marketplace.py:72-73
    ("unlist stranger (source REJECT; artifact REJECT)", ctx([STRANGER], ONE_IN, [], UNLIST), DAT, UNLIST, "reject", "reject"),  # marketplace.py:50-53, marketplace.py:72-73
    ("unlist two contract utxos (source REJECT; artifact REJECT)", ctx([OWNER], TWO_IN, [], UNLIST), DAT, UNLIST, "reject", "reject"),  # marketplace.py:41-47, marketplace.py:68-73
    ("minting purpose (source REJECT; artifact REJECT)", ctx([OWNER], ONE_IN, PAID, BUY, purpose=MINT), DAT, BUY, "reject", "reject"),  # marketplace.py:56-64
    ("wrong redeemer tag (source REJECT; artifact REJECT)", ctx([OWNER], ONE_IN, [], WRONG), DAT, WRONG, "reject", "reject"),  # marketplace.py:74-75
    ("buy paid to vendor key with other staking cred (source REJECT; artifact REJECT: leg dropped r34)", ctx([], ONE_IN, STAKED_PAID, BUY), DAT, BUY, "reject", "reject"),  # marketplace.py:32-38 whole address ==
    ("buy Z1 datum vendor script addr+stake, paid to script hash w/o stake (source REJECT; artifact REJECT)", ctx([], ONE_IN, [script_out_at(script_address(VSH), PRICE)], BUY, datum_obj=D_STK), D_STK, BUY, "reject", "reject"),  # marketplace.py:32-38
    ("buy Z2 datum vendor script addr+stake, paid to same whole address (source ACCEPT; artifact REJECT disclosed under-accept)", ctx([], ONE_IN, [script_out_at(script_staked_address(VSH, STAKE), PRICE)], BUY, datum_obj=D_STK), D_STK, BUY, "accept", "reject"),  # marketplace.py:32-38
    ("buy Z3 price split over two script outputs (source REJECT; artifact REJECT)", ctx([], ONE_IN, [script_out_at(script_address(VSH), PRICE // 2), script_out_at(script_address(VSH), PRICE // 2)], BUY), DAT, BUY, "reject", "reject"),  # marketplace.py:32-38
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
