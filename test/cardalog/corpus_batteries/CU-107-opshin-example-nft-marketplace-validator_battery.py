# PROVENANCE (lane 94 r29, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-107-opshin-example-nft-marketplace-validator):
#   unit: CU-107-opshin-example-nft-marketplace-validator
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/nft_marketplace_validator.py
#   fetched blob sha: 20ad556aa5b41c89f180b66e146ab5d039cc67b6 (origin: github; bytes fetched at the pinned commit)
#   source sha256: fe7c23baefdea5f90a5f935f8f0c64d47d0ede1591c01f334d353fbab30d31e4 (== SOURCE.md cardalog pin and fetch manifest row)
# SOURCE COPY: v0.2.0 open-world artifact (Wave 3d-3: list datum via
# un_list_data/list_elem, raw TxOut fields via un_constr_fields, own_out_ref/3,
# existential tx_output/3 payment search).
# WIRE SHAPE (verified row-by-row against the fetched original nft_marketplace_validator.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: NftMarketplaceDatum = Tuple[Value, Address, PubKeyHash] (nft_marketplace_validator.py:11); an opshin Tuple
#     annotation is a bare Data list [Value map, Address, bytes] (RawTupleType, ListData), not a Constr
#   redeemer: NftMarketplaceRedeemer = int, Buy = 0, Cancel = 1 (nft_marketplace_validator.py:7-9): bare integer Data
# WIRE-DATUM: list:3 @ nft_marketplace_validator.py:11 | none @ nft_marketplace_validator.py:37 | Constr:0:3 (row 24 constr-shaped datum) @ nft_marketplace_validator.py:11
# WIRE-REDEEMER: int @ nft_marketplace_validator.py:7-9 | Constr:0:0 (row 21 non-integer redeemer) @ nft_marketplace_validator.py:38
#   row 1: nft_marketplace_validator.py:14-26,41-42 (Buy: exact price to the datum address with the own out-ref as inline datum: both ACCEPT)
#   row 2: nft_marketplace_validator.py:19-25 (Buy: a valid paying output behind unrelated outputs, extra inputs: both ACCEPT)
#   row 3: nft_marketplace_validator.py:19-25 (Buy: two identical paying outputs, no deduplication: both ACCEPT)
#   row 4: nft_marketplace_validator.py:20 (Buy: overpayment, whole Value not equal: both REJECT)
#   row 5: nft_marketplace_validator.py:20 (Buy: price plus an extra native token: both REJECT)
#   row 6: nft_marketplace_validator.py:20 (Buy: payment to another address: both REJECT)
#   row 7: nft_marketplace_validator.py:20 (Buy: same payment credential but a staking part, whole Address differs: both REJECT)
#   row 8: nft_marketplace_validator.py:22 (Buy: datum hash instead of inline datum: both REJECT)
#   row 9: nft_marketplace_validator.py:22 (Buy: no datum on the paying output: both REJECT)
#   row 10: nft_marketplace_validator.py:22-24 (Buy: inline datum is another output index of the same tx: both REJECT)
#   row 11: nft_marketplace_validator.py:22-24 (Buy: inline datum is the out-ref of another transaction: both REJECT)
#   row 12: nft_marketplace_validator.py:19-26 (Buy: no outputs at all: both REJECT)
#   row 13: nft_marketplace_validator.py:11,20 (Buy: native-token price paid exactly: both ACCEPT)
#   row 14: nft_marketplace_validator.py:20 (Buy: native-token price, lovelace only paid: both REJECT)
#   row 15: nft_marketplace_validator.py:43-45 (Cancel: cancel key signed: both ACCEPT)
#   row 16: nft_marketplace_validator.py:44-45 (Cancel: another key signed: both REJECT)
#   row 17: nft_marketplace_validator.py:44-45 (Cancel: no signatories: both REJECT)
#   row 18: nft_marketplace_validator.py:44 (Cancel: cancel key among several signers: both ACCEPT)
#   row 19: nft_marketplace_validator.py:41-42 (Buy: cancel key signed but no payment, a signature does not buy: both REJECT)
#   row 20: nft_marketplace_validator.py:43-45 (Cancel: paying output present, nobody signed: both REJECT)
#   row 21: nft_marketplace_validator.py:38 (non-integer redeemer: both REJECT)
#   row 22: nft_marketplace_validator.py:46-47 (redeemer 2, cancel key signed: both REJECT)
#   row 23: nft_marketplace_validator.py:37 (no datum on the spent input: both REJECT)
#   row 24: nft_marketplace_validator.py:11,39 (constr-shaped datum instead of the tuple list: both REJECT)
#   row 25: nft_marketplace_validator.py:39 (datum list too short for the three-way unpack: both REJECT)
#   row 26: nft_marketplace_validator.py:32-35 (minting purpose: both REJECT)
#   row 27: nft_marketplace_validator.py:32-35 (rewarding purpose: both REJECT)
#!/usr/bin/env python3
"""Battery CU-107 OpShin NFT marketplace validator (FAITHFUL).

Oracle: pinned examples/smart_contracts/nft_marketplace_validator.py
@ 87081774. Buy requires one output to the datum Address holding exactly
the datum price Value with an inline datum equal to the spent TxOutRef;
Cancel requires the cancel key signature; the datum is the opshin Tuple
list [Value, Address, PubKeyHash]; any other redeemer rejects.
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
UNIT = "CU-107-opshin-example-nft-marketplace-validator"
TAG = "cu107"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

OWN_TX = bytes.fromhex("aa" * 32)
OTHER_TX = bytes.fromhex("ab" * 32)
TXID = bytes.fromhex("bb" * 32)
SELLER = bytes.fromhex("55" * 28)
OTHER = bytes.fromhex("66" * 28)
CANCEL = bytes.fromhex("cc" * 28)
STRANGER = bytes.fromhex("dd" * 28)
SCRIPT_H = bytes.fromhex("33" * 28)
NFT_POLICY = bytes.fromhex("77" * 28)
NFT_NAME = b"nft-1"
OWN_REF = C.tx_out_ref(OWN_TX, 0)

SELLER_ADDR = C.ledger_address(SELLER)
# Same payment credential, but with a staking credential: a different whole Address.
SELLER_ADDR_STAKED = C.Constr(0, (C.pubkey_credential(SELLER), C.just(C.Constr(0, (C.Constr(0, (C.pubkey_credential(OTHER),)),)))))
SCRIPT_ADDR = C.Constr(0, (C.Constr(1, (C.b(SCRIPT_H),)), C.nothing()))

PRICE = C.ada_value(5_000_000)
PRICE_EXTRA = C.Map(((C.b(b""), C.Map(((C.b(b""), C.i(5_000_000)),))),
                     (C.b(NFT_POLICY), C.Map(((C.b(NFT_NAME), C.i(1)),)))))
PRICE_NFT = PRICE_EXTRA


def datum(price=PRICE, addr=SELLER_ADDR, cancel=CANCEL):
    # opshin Tuple[Value, Address, PubKeyHash] on the wire: a bare Data list.
    return C.List((price, addr, C.b(cancel)))


def redeemer(n):
    return C.i(n)


def txout(addr, value, dat=None):
    return C.Constr(0, (addr, value, C.Constr(0, ()) if dat is None else dat, C.nothing()))


def inline(d):
    return C.Constr(2, (d,))


def dhash(h):
    return C.Constr(1, (C.b(h),))


def txin(tx, idx, out):
    return C.Constr(0, (C.tx_out_ref(tx, idx), out))


def pay(value=PRICE, addr=SELLER_ADDR, dat=None):
    return txout(addr, value, inline(OWN_REF) if dat is None else dat)


OWN_IN = txin(OWN_TX, 0, txout(SCRIPT_ADDR, C.ada_value(2_000_000), inline(datum())))
FILLER_OUT = txout(C.ledger_address(OTHER), C.ada_value(1_000_000))
FILLER_IN = txin(OTHER_TX, 3, txout(C.ledger_address(OTHER), C.ada_value(9_000_000)))


def ctx(outputs, red, dat, signers=(), inputs=None, info=None):
    ins = [OWN_IN] if inputs is None else inputs
    tx = C.tx_info(inputs=ins, outputs=list(outputs), signatories=list(signers), tx_id=TXID)
    si = C.spending_script_info(OWN_TX, 0, dat) if info is None else info
    return C.script_context(tx, red, si)


def row(name, outputs, n, dat, orig, art=None, signers=(), inputs=None, red=None, info=None):
    r = redeemer(n) if red is None else red
    return (name, ctx(outputs, r, dat, signers, inputs, info), dat, r, orig, orig if art is None else art)


D = datum()
cases = [
    row("buy exact payment with own out-ref inline datum", [pay()], 0, D, "accept"),
    row("buy valid output behind unrelated outputs and extra input", [FILLER_OUT, pay(), FILLER_OUT], 0, D, "accept", inputs=[OWN_IN, FILLER_IN]),
    row("buy two identical paying outputs", [pay(), pay()], 0, D, "accept"),
    row("buy overpayment", [pay(value=C.ada_value(6_000_000))], 0, D, "reject"),
    row("buy price plus extra native token", [pay(value=PRICE_EXTRA)], 0, D, "reject"),
    row("buy payment to another address", [pay(addr=C.ledger_address(OTHER))], 0, D, "reject"),
    row("buy same credential with staking part", [pay(addr=SELLER_ADDR_STAKED)], 0, D, "reject"),
    row("buy datum hash instead of inline datum", [pay(dat=dhash(bytes.fromhex("12" * 32)))], 0, D, "reject"),
    row("buy no datum on paying output", [pay(dat=C.Constr(0, ()))], 0, D, "reject"),
    row("buy inline datum is another out-ref index", [pay(dat=inline(C.tx_out_ref(OWN_TX, 1)))], 0, D, "reject"),
    row("buy inline datum is out-ref of another tx", [pay(dat=inline(C.tx_out_ref(OTHER_TX, 0)))], 0, D, "reject"),
    row("buy no outputs", [], 0, D, "reject"),
    row("buy native-token price paid exactly", [pay(value=PRICE_NFT)], 0, datum(price=PRICE_NFT), "accept"),
    row("buy native-token price lovelace only", [pay(value=PRICE)], 0, datum(price=PRICE_NFT), "reject"),
    row("cancel cancel key signed", [], 1, D, "accept", signers=[CANCEL]),
    row("cancel another key signed", [], 1, D, "reject", signers=[STRANGER]),
    row("cancel no signatories", [], 1, D, "reject"),
    row("cancel key among several signers", [], 1, D, "accept", signers=[STRANGER, CANCEL]),
    row("buy cancel key signed without payment", [], 0, D, "reject", signers=[CANCEL]),
    row("cancel with paying output but nobody signed", [pay()], 1, D, "reject"),
    row("redeemer is not an integer", [pay()], 0, D, "reject", signers=[CANCEL], red=C.Constr(0, ())),
    row("redeemer 2 with cancel key signed", [pay()], 2, D, "reject", signers=[CANCEL]),
    row("spent input without datum", [pay()], 0, None, "reject", signers=[CANCEL]),
    row("constr-shaped datum", [pay()], 0, C.Constr(0, (PRICE, SELLER_ADDR, C.b(CANCEL))), "reject", signers=[CANCEL]),
    row("datum list too short", [pay()], 1, C.List((PRICE, SELLER_ADDR)), "reject", signers=[CANCEL]),
    row("minting purpose", [pay()], 0, D, "reject", signers=[CANCEL], info=C.minting_script_info(SCRIPT_H)),
    row("rewarding purpose", [pay()], 0, D, "reject", signers=[CANCEL], info=C.rewarding_script_info()),
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
