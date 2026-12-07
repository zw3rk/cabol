# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-047-jpg-store-contracts-v3
#   original: jpg-store/contracts-v3 @ de7365cb3f06421002cb692b1f86631c9e6c1a9e : validators/ask.ak
#   fetched blob sha: b50aa863a85ed0d5e42d03f11d625672b24dba54 (origin: github; bytes fetched at the pinned commit)
#   source sha256: e92f64c7ba6c062dde0a1bb54f01dfb3b23a766179e9ee5170f503c0155b1bc3 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no parameters; owner rides the spent datum).
# SOURCE COPY: v0.2.0 open-world artifact (`:- data ask_datum/2` with the payouts list as an
# opaque `data` position and the owner as `bytes`; strict decode_data casts of datum and
# redeemer; WithdrawOrUpdate exact, Buy has no clause and always rejects).
# WIRE SHAPE (verified row-by-row against the fetched original ask.ak + lib/jpg/types.ak, same commit):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Datum{payouts: List<Payout>, owner: VerificationKeyHash} (ask.ak:13-20, single-constructor record -> Constr 0; Payout{address, amount_lovelace} per lib/jpg/types.ak:10-13)
#   redeemer: Redeemer = Buy{payout_outputs_offset: Int} = Constr 0 [int] | WithdrawOrUpdate = Constr 1 [] (ask.ak:24-30)
#   validator core: Buy -> payout/output/fee verification (ask.ak:42-89); WithdrawOrUpdate -> owner signs (ask.ak:90-93)
# WIRE-DATUM: Constr(tags=0;arity=2) (Datum) @ ask.ak:13-20 | Constr:5:1 (row 3 non-Datum datum) @ ask.ak:35
# WIRE-REDEEMER: Constr(tags=0;arity=1) | Constr(tags=1;arity=0) @ ask.ak:24-30
#   row 1: ask.ak:90-93 (WithdrawOrUpdate, owner signs: both ACCEPT)
#   row 2: ask.ak:90-93 (WithdrawOrUpdate, stranger signs: both REJECT)
#   row 3: ask.ak:35 (WithdrawOrUpdate, non-Datum datum: source decode REJECTS; artifact REJECTS)
#   row 4: ask.ak:71-78 (Buy, authorizer signs but no payout outputs: destructure fails: both REJECT; fully-funded Buy acceptance needs blake2b/serialise datum tags: disclosed in docstring)
#   row 5: ask.ak:42-89 (Buy, no outputs at all: both REJECT)
#   row 6: ask.ak:43 (minting purpose, expect Spend fails: both REJECT)
#   row 7: ask.ak:59-66 (Buy, a marketplace authorizer signed, one payout output with the correct datum tag: source ACCEPT, artifact REJECT, disclosed Buy under-accept)
#   row 8: ask.ak:45-50 (Buy, authorizer signed, payout output with a wrong datum tag: both REJECT)
#!/usr/bin/env python3
"""Battery CU-047-jpg-store-contracts-v3 (PARTIAL: Buy leg not expressed, fail-closed, row 7).

Oracle: pinned original validators/ask.ak @ de7365c (fetched e92f64c7...
bytes). WithdrawOrUpdate accepts iff the owner signed (ask.ak:90-93). Buy
verifies each payout against outputs carrying the blake2b datum tag plus
the marketplace fee (ask.ak:42-89). The open-world artifact expresses
WithdrawOrUpdate exactly and gives Buy no clause: payouts is a List<Payout>
datum field (no list field type, no list traversal), the payout offset walk,
blake2b/serialise_data tag and the 50/49/50 fee have no live counterpart, so
every Buy rejects (fail-closed).

Rows 1-6 and 8 match. Row 7 is the DISCLOSED Buy under-accept: a marketplace
authorizer (constants.ak:17-22) signed, the single payout output pays the datum
payout address 1 ADA with inline datum blake2b_256(serialise_data(out_ref)) per
ask.ak:45-50 (CBOR d8799fd8799f5820<txid>ff00ff, the source's aiken/transaction
OutputReference with the TransactionId wrapper), so the discount branch
(ask.ak:59-66, check_payouts utils.ak:198-218) accepts; the artifact has no Buy
clause and rejects (fail-closed). The payouts field is typed `data`, so a datum
whose payouts position is not a list of Payout is not rejected by the artifact
on the owner leg; the battery does not probe whether Aiken's cast of the whole
Datum rejects such a datum, so that difference is not row-tested.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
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
PAYOUT_ADDR = bytes.fromhex("1c" * 28)
AUTHORIZER = bytes.fromhex("1d" * 28)
TXID = bytes.fromhex("aa" * 32)


def payout_datum(owner=OWNER):
    payout = C.Constr(0, (C.ledger_address(PAYOUT_ADDR), C.i(1_000_000)))
    return C.Constr(0, (C.List((payout,)), C.b(owner)))


BUY0 = C.Constr(0, (C.i(0),))
WOU = C.Constr(1, ())
DAT = payout_datum()
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers, redeemer, datum_obj=DAT, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, OWNER, 5_000_000)],
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum_obj)
    return C.script_context(info, redeemer, si)


REAL_AUTH = bytes.fromhex("15df89fe62968415bac4de9d8576da39c34db4717f46332572aca3eb")


def datum_tag(txid, ix):
    """blake2b_256(serialise_data(out_ref)) of the source's OutputReference."""
    cbor = (bytes.fromhex("d8799fd8799f5820") + txid + bytes.fromhex("ff")
            + bytes([ix]) + bytes.fromhex("ff"))
    return hashlib.blake2b(cbor, digest_size=32).digest()


def buy_ctx(tag):
    out = C.Constr(0, (C.ledger_address(PAYOUT_ADDR), C.ada_value(1_000_000),
                       C.Constr(2, (C.b(tag),)), C.nothing()))
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, OWNER, 5_000_000)],
                     outputs=[out], signatories=[REAL_AUTH])
    return C.script_context(info, BUY0, C.spending_script_info(TXID, 0, DAT))


cases = [
    ("withdraw-or-update owner signs (source ACCEPT)", ctx([OWNER], WOU), DAT, WOU, "accept", "accept"),  # ask.ak:90-93
    ("withdraw-or-update stranger (source REJECT)", ctx([STRANGER], WOU), DAT, WOU, "reject", "reject"),  # ask.ak:90-93
    ("withdraw-or-update bad datum (source REJECT)", ctx([OWNER], WOU, datum_obj=C.Constr(5, (C.i(1),))), C.Constr(5, (C.i(1),)), WOU, "reject", "reject"),  # ask.ak:35
    ("buy authorizer no outputs (source REJECT)", ctx([AUTHORIZER], BUY0), DAT, BUY0, "reject", "reject"),  # ask.ak:71-78
    ("buy no outputs (source REJECT)", ctx([], BUY0), DAT, BUY0, "reject", "reject"),  # ask.ak:42-89
    ("minting purpose (source REJECT)", ctx([OWNER], WOU, purpose=MINT), DAT, WOU, "reject", "reject"),  # ask.ak:43
    ("buy authorizer signs, correct payout and datum tag (source ACCEPT; disclosed Buy under-accept)", buy_ctx(datum_tag(TXID, 0)), DAT, BUY0, "accept", "reject"),  # ask.ak:59-66
    ("buy authorizer signs, wrong datum tag (source REJECT)", buy_ctx(bytes(32)), DAT, BUY0, "reject", "reject"),  # ask.ak:45-50
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
