# PROVENANCE (Wave 3d-3, open-world re-expression; mechanically checked):
#   unit: CU-107-opshin-example-nft-marketplace-validator
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/nft_marketplace_validator.py
#   fetched blob sha: 20ad556aa5b41c89f180b66e146ab5d039cc67b6 (origin: github; bytes fetched at the pinned commit)
#   source sha256: fe7c23baefdea5f90a5f935f8f0c64d47d0ede1591c01f334d353fbab30d31e4 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# nft_marketplace_validator.py; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (NftMarketplaceDatum = Tuple[Value, Address, PubKeyHash] at nft_marketplace_validator.py:11 is an OpShin Tuple, a bare Plutus list [price, address, cancel_key], not a Constr; unpacked by position at nft_marketplace_validator.py:39)
#   redeemer: nft_marketplace_validator.py:7-9 KIND data Integer: Buy = 0, Cancel = 1 (no constructor tag)
# WIRE-DATUM: list|Constr(tags=0;arity=3)|none @ nft_marketplace_validator.py:11
# WIRE-REDEEMER: int|bytes|Constr(tags=0;arity=0) @ nft_marketplace_validator.py:7-9
#   row 1: nft_marketplace_validator.py:41-42
#   row 2: nft_marketplace_validator.py:19-25
#   row 3: nft_marketplace_validator.py:19-26
#   row 4: nft_marketplace_validator.py:22-26
#   row 5: nft_marketplace_validator.py:20-26
#   row 6: nft_marketplace_validator.py:20
#   row 7: nft_marketplace_validator.py:20
#   row 8: nft_marketplace_validator.py:20
#   row 9: nft_marketplace_validator.py:41-42
#   row 10: nft_marketplace_validator.py:41-42
#   row 11: nft_marketplace_validator.py:19
#   row 12: nft_marketplace_validator.py:20
#   row 13: nft_marketplace_validator.py:20
#   row 14: nft_marketplace_validator.py:20
#   row 15: nft_marketplace_validator.py:20
#   row 16: nft_marketplace_validator.py:20
#   row 17: nft_marketplace_validator.py:20
#   row 18: nft_marketplace_validator.py:20
#   row 19: nft_marketplace_validator.py:22
#   row 20: nft_marketplace_validator.py:22
#   row 21: nft_marketplace_validator.py:22-24
#   row 22: nft_marketplace_validator.py:22-24
#   row 23: nft_marketplace_validator.py:22-24
#   row 24: nft_marketplace_validator.py:19-26
#   row 25: nft_marketplace_validator.py:41-42
#   row 26: nft_marketplace_validator.py:43-45
#   row 27: nft_marketplace_validator.py:44
#   row 28: nft_marketplace_validator.py:43-45
#   row 29: nft_marketplace_validator.py:43-45
#   row 30: nft_marketplace_validator.py:44-45
#   row 31: nft_marketplace_validator.py:44-45
#   row 32: nft_marketplace_validator.py:44-45
#   row 33: nft_marketplace_validator.py:32-35
#   row 34: nft_marketplace_validator.py:7-9
#   row 35: nft_marketplace_validator.py:46-47
#   row 36: nft_marketplace_validator.py:38
#   row 37: nft_marketplace_validator.py:38
#   row 38: nft_marketplace_validator.py:39
#   row 39: nft_marketplace_validator.py:11
#   row 40: nft_marketplace_validator.py:37
#!/usr/bin/env python3
"""Value battery CU-107 OpShin NFT marketplace validator (adabasic).

Oracle: pinned original OpShin/opshin @ 87081774
(examples/smart_contracts/nft_marketplace_validator.py, sha256 match per
SOURCE.md); verdicts hand-derived from the source lines cited on each row.
Wire shapes: datum NftMarketplaceDatum = Tuple[Value, Address, PubKeyHash]
(:11) is a bare Plutus list [price Value, vendor Address, cancel_key bytes]
unpacked by position (:39); redeemer a data Integer Buy = 0 | Cancel = 1
(:7-9,38). Buy (:41-42, has_valid_payment :14-26): some output with the
whole datum Address, a Value data-equal to the price (equals_data) and an
inline datum data-equal to the spent TxOutRef. Cancel (:43-45): the cancel
key signs. Other purpose (:32-35) and other redeemer (:46-47) reject.
Dual-verdict rows: (name, ctx, datum, redeemer, orig, art).
"""
import os
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
import sys
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-107-opshin-example-nft-marketplace-validator"
TAG = "cu107"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

VENDOR = bytes.fromhex("3a" * 28)
OTHER_VENDOR = bytes.fromhex("3d" * 28)
CANCEL = bytes.fromhex("3b" * 28)
STRANGER = bytes.fromhex("3c" * 28)
SH = bytes.fromhex("dd" * 28)
STAKE = bytes.fromhex("ab" * 28)
POLICY = bytes.fromhex("77" * 28)
TXID = bytes.fromhex("aa" * 32)
TXID2 = bytes.fromhex("bb" * 32)
PRICE = 2_000_000


def value(lovelace, tokens=()):
    pairs = [(C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),)))]
    if tokens:
        pairs.append((C.b(POLICY), C.Map(tuple((C.b(n), C.i(q)) for n, q in tokens))))
    return C.Map(tuple(pairs))


def script_addr(h=SH, stake=None):
    st = C.nothing() if stake is None else C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
    return C.Constr(0, (C.Constr(1, (C.b(h),)), st))


def key_addr_staked(pkh, stake):
    return C.Constr(0, (C.pubkey_credential(pkh),
                        C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))))


def datum_of(price, addr, key=CANCEL):
    return C.List((price, addr, C.b(key)))


OWN = C.tx_out_ref(TXID, 0)
INLINE = C.Constr(2, (OWN,))
NO_DATUM = C.Constr(0, ())
PRICE_V = value(PRICE)
VADDR = C.ledger_address(VENDOR)
DAT = datum_of(PRICE_V, VADDR)


def out(addr, val, datum_field=INLINE):
    return C.Constr(0, (addr, val, datum_field, C.nothing()))


def pay(val=PRICE_V, addr=VADDR, datum_field=INLINE):
    return out(addr, val, datum_field)


def ctx(outputs, redeemer, signers=(), datum_obj=DAT, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, VENDOR, 3_000_000)],
                     outputs=list(outputs), signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum_obj)
    return C.script_context(info, redeemer, si)


BUY = C.i(0)
CANCEL_R = C.i(1)
MINT = C.minting_script_info(bytes([5]) * 28)
ELSEWHERE = C.Constr(2, (C.tx_out_ref(TXID, 1),))
ELSE_TX = C.Constr(2, (C.tx_out_ref(TXID2, 0),))
NOT_REF = C.Constr(2, (C.i(7),))
HASHED = C.Constr(1, (C.b(bytes.fromhex("ee" * 32)),))

cases = [
    ("acc-buy-honest", ctx([pay()], BUY), DAT, BUY, "accept", "accept"),  # nft_marketplace_validator.py:41-42 payment at the datum address, exact price, inline datum is the own out-ref
    ("acc-buy-payment-among-other-outputs", ctx([out(C.ledger_address(STRANGER), value(9_000_000)), pay(), out(C.ledger_address(STRANGER), value(1_000_000), NO_DATUM)], BUY), DAT, BUY, "accept", "accept"),  # nft_marketplace_validator.py:19-25 the scan skips non-matching outputs
    ("acc-buy-first-candidate-lacks-link-second-has", ctx([pay(datum_field=NO_DATUM), pay()], BUY), DAT, BUY, "accept", "accept"),  # nft_marketplace_validator.py:19-26 loop continues after an output without a datum
    ("acc-buy-first-candidate-wrong-link-second-ok", ctx([pay(datum_field=ELSEWHERE), pay()], BUY), DAT, BUY, "accept", "accept"),  # nft_marketplace_validator.py:22-26 loop continues after a wrong link
    ("acc-buy-first-candidate-wrong-value-second-ok", ctx([pay(val=value(PRICE + 1)), pay()], BUY), DAT, BUY, "accept", "accept"),  # nft_marketplace_validator.py:20-26 loop continues after a wrong value
    ("acc-buy-token-price", ctx([pay(val=value(PRICE, [(b"nft", 1)]))], BUY, datum_obj=datum_of(value(PRICE, [(b"nft", 1)]), VADDR)), datum_of(value(PRICE, [(b"nft", 1)]), VADDR), BUY, "accept", "accept"),  # nft_marketplace_validator.py:20 equals_data over a multi-asset price
    ("acc-buy-vendor-with-stake-part", ctx([pay(addr=key_addr_staked(VENDOR, STAKE))], BUY, datum_obj=datum_of(PRICE_V, key_addr_staked(VENDOR, STAKE))), datum_of(PRICE_V, key_addr_staked(VENDOR, STAKE)), BUY, "accept", "accept"),  # nft_marketplace_validator.py:20 whole Address equality including the staking credential
    ("acc-buy-script-vendor", ctx([pay(addr=script_addr())], BUY, datum_obj=datum_of(PRICE_V, script_addr())), datum_of(PRICE_V, script_addr()), BUY, "accept", "accept"),  # nft_marketplace_validator.py:20 a script-credential vendor address matches whole
    ("acc-buy-no-signature-needed", ctx([pay()], BUY, signers=[]), DAT, BUY, "accept", "accept"),  # nft_marketplace_validator.py:41-42 Buy reads no signatory
    ("acc-buy-cancel-key-signs-too", ctx([pay()], BUY, signers=[CANCEL]), DAT, BUY, "accept", "accept"),  # nft_marketplace_validator.py:41-42 a cancel signature does not hurt a Buy
    ("rej-buy-no-outputs", ctx([], BUY), DAT, BUY, "reject", "reject"),  # nft_marketplace_validator.py:19,26 loop over no outputs falls to return False
    ("rej-buy-overpay", ctx([pay(val=value(PRICE + 1))], BUY), DAT, BUY, "reject", "reject"),  # nft_marketplace_validator.py:20 equals_data is exact
    ("rej-buy-underpay", ctx([pay(val=value(PRICE - 1))], BUY), DAT, BUY, "reject", "reject"),  # nft_marketplace_validator.py:20 equals_data is exact
    ("rej-buy-extra-token", ctx([pay(val=value(PRICE, [(b"nft", 1)]))], BUY), DAT, BUY, "reject", "reject"),  # nft_marketplace_validator.py:20 an extra asset breaks data equality
    ("rej-buy-missing-token", ctx([pay()], BUY, datum_obj=datum_of(value(PRICE, [(b"nft", 1)]), VADDR)), datum_of(value(PRICE, [(b"nft", 1)]), VADDR), BUY, "reject", "reject"),  # nft_marketplace_validator.py:20 the price asset is absent from the payment
    ("rej-buy-wrong-vendor-key", ctx([pay(addr=C.ledger_address(OTHER_VENDOR))], BUY), DAT, BUY, "reject", "reject"),  # nft_marketplace_validator.py:20 address differs
    ("rej-buy-vendor-stake-part-differs", ctx([pay(addr=key_addr_staked(VENDOR, STAKE))], BUY), DAT, BUY, "reject", "reject"),  # nft_marketplace_validator.py:20 whole Address: stake part differs
    ("rej-buy-vendor-key-vs-script-same-hash", ctx([pay(addr=script_addr(VENDOR))], BUY), DAT, BUY, "reject", "reject"),  # nft_marketplace_validator.py:20 key vs script credential with the same hash
    ("rej-buy-no-datum-on-payment", ctx([pay(datum_field=NO_DATUM)], BUY), DAT, BUY, "reject", "reject"),  # nft_marketplace_validator.py:22 NoOutputDatum is not SomeOutputDatum
    ("rej-buy-datum-hash-on-payment", ctx([pay(datum_field=HASHED)], BUY), DAT, BUY, "reject", "reject"),  # nft_marketplace_validator.py:22 a datum hash is not an inline datum
    ("rej-buy-datum-other-outref-index", ctx([pay(datum_field=ELSEWHERE)], BUY), DAT, BUY, "reject", "reject"),  # nft_marketplace_validator.py:22-24 inline datum names another index
    ("rej-buy-datum-other-outref-txid", ctx([pay(datum_field=ELSE_TX)], BUY), DAT, BUY, "reject", "reject"),  # nft_marketplace_validator.py:22-24 inline datum names another tx id
    ("rej-buy-datum-not-an-outref", ctx([pay(datum_field=NOT_REF)], BUY), DAT, BUY, "reject", "reject"),  # nft_marketplace_validator.py:22-24 inline datum is not a TxOutRef
    ("rej-buy-price-split-over-two-outputs", ctx([pay(val=value(PRICE // 2)), pay(val=value(PRICE // 2))], BUY), DAT, BUY, "reject", "reject"),  # nft_marketplace_validator.py:19-26 payments are not summed
    ("rej-buy-cancel-key-signs-but-no-payment", ctx([], BUY, signers=[CANCEL]), DAT, BUY, "reject", "reject"),  # nft_marketplace_validator.py:41-42 Buy does not accept on the cancel signature
    ("acc-cancel-signed", ctx([], CANCEL_R, signers=[CANCEL]), DAT, CANCEL_R, "accept", "accept"),  # nft_marketplace_validator.py:43-45 cancel key signs
    ("acc-cancel-among-several-signers", ctx([], CANCEL_R, signers=[STRANGER, CANCEL, VENDOR]), DAT, CANCEL_R, "accept", "accept"),  # nft_marketplace_validator.py:44 membership in the signatories
    ("acc-cancel-needs-no-payment", ctx([out(C.ledger_address(STRANGER), value(1))], CANCEL_R, signers=[CANCEL]), DAT, CANCEL_R, "accept", "accept"),  # nft_marketplace_validator.py:43-45 no payment check on Cancel
    ("acc-cancel-with-payment-too", ctx([pay()], CANCEL_R, signers=[CANCEL]), DAT, CANCEL_R, "accept", "accept"),  # nft_marketplace_validator.py:43-45 payment is irrelevant to Cancel
    ("rej-cancel-unsigned", ctx([pay()], CANCEL_R), DAT, CANCEL_R, "reject", "reject"),  # nft_marketplace_validator.py:44-45 no signer
    ("rej-cancel-vendor-signs-not-cancel-key", ctx([pay()], CANCEL_R, signers=[VENDOR]), DAT, CANCEL_R, "reject", "reject"),  # nft_marketplace_validator.py:44-45 the vendor is not the cancel key
    ("rej-cancel-other-signer", ctx([], CANCEL_R, signers=[STRANGER]), DAT, CANCEL_R, "reject", "reject"),  # nft_marketplace_validator.py:44-45 unrelated signer
    ("rej-minting-purpose", ctx([pay()], BUY, signers=[CANCEL], purpose=MINT), DAT, BUY, "reject", "reject"),  # nft_marketplace_validator.py:32-35 Invalid purpose
    ("rej-redeemer-two", ctx([pay()], C.i(2), signers=[CANCEL]), DAT, C.i(2), "reject", "reject"),  # nft_marketplace_validator.py:7-9 Invalid redeemer outside Buy 0 and Cancel 1
    ("rej-redeemer-negative", ctx([pay()], C.i(-1), signers=[CANCEL]), DAT, C.i(-1), "reject", "reject"),  # nft_marketplace_validator.py:46-47 Invalid redeemer
    ("rej-redeemer-constr-not-int", ctx([pay()], C.Constr(0, ()), signers=[CANCEL]), DAT, C.Constr(0, ()), "reject", "reject"),  # nft_marketplace_validator.py:38 the redeemer is an int; a Constr cannot be read
    ("rej-redeemer-bytes", ctx([pay()], C.b(b"\x00"), signers=[CANCEL]), DAT, C.b(b"\x00"), "reject", "reject"),  # nft_marketplace_validator.py:38 the redeemer is an int; bytes cannot be read
    ("rej-datum-two-items", ctx([pay()], CANCEL_R, signers=[CANCEL], datum_obj=C.List((PRICE_V, VADDR))), C.List((PRICE_V, VADDR)), CANCEL_R, "reject", "reject"),  # nft_marketplace_validator.py:39 unpacking three names from two items
    ("rej-datum-constr-not-list", ctx([pay()], CANCEL_R, signers=[CANCEL], datum_obj=C.Constr(0, (PRICE_V, VADDR, C.b(CANCEL)))), C.Constr(0, (PRICE_V, VADDR, C.b(CANCEL))), CANCEL_R, "reject", "reject"),  # nft_marketplace_validator.py:11 the Tuple datum is a list, not a Constr
    ("rej-no-datum", ctx([pay()], CANCEL_R, signers=[CANCEL], datum_obj=None), None, CANCEL_R, "reject", "reject"),  # nft_marketplace_validator.py:37 own_datum_unsafe on a datum-less spend
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
