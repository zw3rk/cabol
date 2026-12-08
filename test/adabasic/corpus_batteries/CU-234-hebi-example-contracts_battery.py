# PROVENANCE (lane 99 r33, mechanically checked):
#   unit: CU-234-hebi-example-contracts
#   original: OpShin/hebi @ c598196f2d20b5a053d1a0dedd7e551d74299cac : examples/smart_contracts/marketplace.py
#   fetched blob sha: b79de4ddf0a1498191be009d483f330aea659e23 (origin: github; == ledger original.blob_sha)
#   source sha256: ebaae625d64a05462eab193a6cfc6c2dac5156aa6e67779dc6625b4c300b4ebe (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against marketplace.py; one cite per battery row):
# ENCODER (original type definitions fixing tag/arity/field order; lane 99 r29 ADDENDUM 16):
#   datum: marketplace.py:4-11 KIND Listing = Constr 0 [price, vendor, owner]
#   redeemer: marketplace.py:14-26 KIND ListingAction = Buy Constr 0 | Unlist Constr 1
# WIRE-DATUM: Constr(tags=0|1;arity=2|3|4)|int|none @ marketplace.py:4-11
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0)|Constr(tags=0|1;arity=1)|int @ marketplace.py:14-26
#   row 1: marketplace.py:29-36
#   row 2: marketplace.py:29-36
#   row 3: marketplace.py:39-48
#   row 4: marketplace.py:29-36
#   row 5: marketplace.py:29-36
#   row 6: marketplace.py:59-60
#   row 7: marketplace.py:29-36
#   row 8: marketplace.py:29-36
#   row 9: marketplace.py:29-36
#   row 10: marketplace.py:29-36
#   row 11: marketplace.py:51-52
#   row 12: marketplace.py:51-52
#   row 13: marketplace.py:51-52
#   row 14: marketplace.py:39-48
#   row 15: marketplace.py:59-60
#   row 16: marketplace.py:55-61
#   row 17: marketplace.py:14-26
#   row 18: marketplace.py:14-26
#   row 19: marketplace.py:4-11
#   row 20: marketplace.py:14-26,62-63
#   row 21: marketplace.py:4-11,62-63
#   row 22: marketplace.py:4-11,65
#   row 23: marketplace.py:4-11,65
#   row 24: marketplace.py:14-26,62-67
#   row 25: marketplace.py:4-11
#   row 26: marketplace.py:4-11
#!/usr/bin/env python3
"""Value battery CU-105 OpShin marketplace (opshin marketplace.py) (adabasic).

Oracle: pinned original OpShin/hebi @ c598196f
(examples/smart_contracts/marketplace.py, sha256 match per SOURCE.md).
Wire shapes: Listing = Constr 0 [price: Int, vendor: Address, owner: PubKeyHash]
(marketplace.py:4-11); Address = Constr 0 [Credential, Option<StakeCredential>];
ListingAction = Buy Constr 0 | Unlist Constr 1 (marketplace.py:14-26).
Stated: the spending-purpose gate (marketplace.py:56-58,68-69),
check_single_utxo_spent over the own input's address (marketplace.py:39-47,61),
check_paid (marketplace.py:29-37,62-63) and check_owner_signed
(marketplace.py:51-52,64-65). No validity-interval policy in the source.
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
UNIT = "CU-234-hebi-example-contracts"
TAG = "cu234"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)

VENDOR = bytes.fromhex("3a" * 28)
OWNER = bytes.fromhex("3b" * 28)
STRANGER = bytes.fromhex("3c" * 28)
SH = bytes.fromhex("dd" * 28)
STAKE = bytes.fromhex("ab" * 28)
VSH = bytes.fromhex("3e" * 28)
TXID = bytes.fromhex("aa" * 32)
TXID2 = bytes.fromhex("bb" * 32)
PRICE = 5_000_000


def listing(price=PRICE, vendor=None, owner=OWNER):
    return C.Constr(0, (C.i(price),
                        vendor if vendor is not None else C.ledger_address(VENDOR),
                        C.b(owner)))


def script_address(h=SH):
    return C.Constr(0, (C.Constr(1, (C.b(h),)), C.nothing()))


def script_out(lovelace, h=SH):
    return C.Constr(0, (script_address(h), C.ada_value(lovelace),
                        C.Constr(0, ()), C.nothing()))


def script_in(tx_id, index, lovelace, h=SH):
    return C.Constr(0, (C.tx_out_ref(tx_id, index), script_out(lovelace, h)))


def script_staked_address(h, stake):
    st = C.just(C.Constr(0, (C.Constr(0, (C.b(stake),)),)))
    return C.Constr(0, (C.Constr(1, (C.b(h),)), st))


def out_at(addr, lovelace):
    return C.Constr(0, (addr, C.ada_value(lovelace), C.Constr(0, ()),
                        C.nothing()))


BUY = C.Constr(0, ())
UNLIST = C.Constr(1, ())
WRONG = C.Constr(2, ())
DAT = listing()
D_STK = C.Constr(0, (C.i(PRICE), script_staked_address(VSH, STAKE), C.b(OWNER)))
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers, inputs, outputs, redeemer, datum_obj=DAT, purpose=None):
    info = C.tx_info(inputs=inputs, outputs=outputs,
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum_obj)
    return C.script_context(info, redeemer, si)


ONE_IN = [script_in(TXID, 0, 6_000_000)]
TWO_IN = [script_in(TXID, 0, 6_000_000), script_in(TXID2, 1, 6_000_000)]
PAID = [C.tx_out(VENDOR, PRICE)]
SHORT = [C.tx_out(VENDOR, PRICE - 1_000_000)]

cases = [
    ("buy single utxo pubkey vendor paid", ctx([], ONE_IN, PAID, BUY), DAT, BUY, "accept", "accept"),  # marketplace.py:29-36,62-63
    ("buy vendor underpaid", ctx([], ONE_IN, SHORT, BUY), DAT, BUY, "reject", "reject"),  # marketplace.py:29-36,63
    ("buy two contract utxos", ctx([], TWO_IN, PAID, BUY), DAT, BUY, "reject", "reject"),  # marketplace.py:39-48,62-63
    ("buy paid to the wrong address", ctx([], ONE_IN, [C.tx_out(STRANGER, PRICE)], BUY), DAT, BUY, "reject", "reject"),  # marketplace.py:29-36 whole address differs
    ("buy no outputs", ctx([], ONE_IN, [], BUY), DAT, BUY, "reject", "reject"),  # marketplace.py:29-36 any() over no outputs
    ("buy own input missing", ctx([], [script_in(TXID2, 1, 6_000_000)], PAID, BUY), DAT, BUY, "reject", "reject"),  # marketplace.py:59-60 resolve fails; count is 0
    ("buy vendor with stake part paid to bare key", ctx([], ONE_IN, PAID, BUY, datum_obj=D_STK), D_STK, BUY, "reject", "reject"),  # marketplace.py:29-36 whole address differs
    ("buy script vendor with stake paid whole", ctx([], ONE_IN, [out_at(script_staked_address(VSH, STAKE), PRICE)], BUY, datum_obj=D_STK), D_STK, BUY, "accept", "accept"),  # marketplace.py:29-36 whole address matches
    ("buy script vendor paid without stake", ctx([], ONE_IN, [out_at(script_address(VSH), PRICE)], BUY, datum_obj=D_STK), D_STK, BUY, "reject", "reject"),  # marketplace.py:29-36 stake part differs
    ("buy price split over two outputs", ctx([], ONE_IN, [out_at(C.ledger_address(VENDOR), PRICE // 2), out_at(C.ledger_address(VENDOR), PRICE // 2)], BUY), DAT, BUY, "reject", "reject"),  # marketplace.py:29-36 per-output scan
    ("unlist owner single utxo", ctx([OWNER], ONE_IN, [], UNLIST), DAT, UNLIST, "accept", "accept"),  # marketplace.py:51-52,64-65
    ("unlist stranger", ctx([STRANGER], ONE_IN, [], UNLIST), DAT, UNLIST, "reject", "reject"),  # marketplace.py:51-52,64-65
    ("unlist nobody signs", ctx([], ONE_IN, [], UNLIST), DAT, UNLIST, "reject", "reject"),  # marketplace.py:51-52 owner absent
    ("unlist two contract utxos", ctx([OWNER], TWO_IN, [], UNLIST), DAT, UNLIST, "reject", "reject"),  # marketplace.py:39-48,62-65
    ("unlist own input missing", ctx([OWNER], [script_in(TXID2, 1, 6_000_000)], [], UNLIST), DAT, UNLIST, "reject", "reject"),  # marketplace.py:59-60 resolve fails; count is 0
    ("minting purpose", ctx([OWNER], ONE_IN, PAID, BUY, purpose=MINT), DAT, BUY, "reject", "reject"),  # marketplace.py:55-61 spend only
    ("wrong redeemer tag", ctx([OWNER], ONE_IN, [], WRONG), DAT, WRONG, "reject", "reject"),  # marketplace.py:14-26,66-67 ListingAction has no such arm; the else branch asserts
    ("redeemer with fields", ctx([OWNER], ONE_IN, [], C.Constr(1, (C.i(0),))), DAT, C.Constr(1, (C.i(0),)), "accept", "accept"),  # marketplace.py:14-26,62-65 hebi has no check_integrity (pinned tree grep): isinstance reads the constructor id only, so Unlist with a trailing field takes the Unlist branch and the owner signed; the artifact dispatches on UN_CONSTR_TAG and accepts
    ("datum wrong tag", ctx([OWNER], ONE_IN, [], UNLIST, datum_obj=C.Constr(1, DAT.fields)), C.Constr(1, DAT.fields), UNLIST, "accept", "accept"),  # marketplace.py:4-11,55 hebi reads Listing fields positionally with no tag check (no check_integrity in the pinned tree), so a tag-1 datum with the same fields is read as a Listing and the owner signed; the artifact re-tags the datum to Constr 0 and accepts
    ("buy redeemer with fields", ctx([], ONE_IN, PAID, C.Constr(0, (C.i(0),))), DAT, C.Constr(0, (C.i(0),)), "accept", "accept"),  # marketplace.py:14-26,62-63 isinstance reads the constructor id only: Buy with a trailing field still takes the Buy branch and the vendor was paid
    ("buy tag-1 datum vendor paid", ctx([], ONE_IN, PAID, BUY, datum_obj=C.Constr(1, DAT.fields)), C.Constr(1, DAT.fields), BUY, "accept", "accept"),  # marketplace.py:4-11,62-63 positional datum read, no tag check
    ("datum with a trailing field", ctx([OWNER], ONE_IN, [], UNLIST, datum_obj=C.Constr(0, DAT.fields + (C.i(0),))), C.Constr(0, DAT.fields + (C.i(0),)), UNLIST, "accept", "accept"),  # marketplace.py:4-11,65 positional field read ignores trailing fields
    ("datum missing the owner field", ctx([OWNER], ONE_IN, [], UNLIST, datum_obj=C.Constr(0, DAT.fields[:2])), C.Constr(0, DAT.fields[:2]), UNLIST, "reject", "reject"),  # marketplace.py:4-11,65 datum.owner is field 2: the positional read of a 2-field datum fails
    ("integer redeemer", ctx([OWNER], ONE_IN, [], C.i(1)), DAT, C.i(1), "reject", "reject"),  # marketplace.py:14-26,62-67 an integer is neither Buy nor Unlist
    ("integer datum", ctx([OWNER], ONE_IN, [], UNLIST, datum_obj=C.i(3)), C.i(3), UNLIST, "reject", "reject"),  # marketplace.py:4-11,65 the positional field read of an integer datum fails
    ("no datum", ctx([OWNER], ONE_IN, [], UNLIST, datum_obj=None), None, UNLIST, "reject", "reject"),  # marketplace.py:4-11,55 the datum argument is required
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
