# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-047-jpg-store-contracts-v3
#   original: jpg-store/contracts-v3 @ de7365cb3f06421002cb692b1f86631c9e6c1a9e : validators/ask.ak
#   fetched blob sha: b50aa863a85ed0d5e42d03f11d625672b24dba54 (origin: github; bytes fetched at the pinned commit)
#   source sha256: e92f64c7ba6c062dde0a1bb54f01dfb3b23a766179e9ee5170f503c0155b1bc3 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no parameters; owner rides the spent datum).
# SOURCE COPY: batch copy rewrite-CU-047-jpg-store-contracts-v3/CU-047-....clog
# (byte-identical to the repo artifact) plus authored ask_datum_v1.clog
# carrying ask_datum/2 (list(datum), payment_key_hash) per the source Datum
# (ask.ak:13-20: payouts first, owner second). The repo copy refuses compile
# (CLOG-E3102: schema module not a resolvable product); the batch copy
# compiles default and -O1. No policy line altered.
# WIRE SHAPE (verified row-by-row against the fetched original ask.ak + lib/jpg/types.ak, same commit):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Datum{payouts: List<Payout>, owner: VerificationKeyHash} (ask.ak:13-20, single-constructor record -> Constr 0; Payout{address, amount_lovelace} per lib/jpg/types.ak:10-13)
#   redeemer: Redeemer = Buy{payout_outputs_offset: Int} = Constr 0 [int] | WithdrawOrUpdate = Constr 1 [] (ask.ak:24-30)
#   validator core: Buy -> payout/output/fee verification (ask.ak:42-89); WithdrawOrUpdate -> owner signs (ask.ak:90-93)
# WIRE-DATUM: Constr(tags=0;arity=2) @ ask.ak:13-20
# WIRE-REDEEMER: Constr(tags=0;arity=1) | Constr(tags=1;arity=0) @ ask.ak:24-30
#   row 1: ask.ak:90-93 (WithdrawOrUpdate, owner signs: both ACCEPT)
#   row 2: ask.ak:90-93 (WithdrawOrUpdate, stranger signs: both REJECT)
#   row 3: ask.ak:35 (WithdrawOrUpdate, non-Datum datum: source decode REJECTS; artifact REJECTS)
#   row 4: ask.ak:71-78 (Buy, authorizer signs but no payout outputs: destructure fails: both REJECT; fully-funded Buy acceptance needs blake2b/serialise datum tags: disclosed in docstring)
#   row 5: ask.ak:42-89 (Buy, no outputs at all: both REJECT)
#   row 6: ask.ak:43 (minting purpose, expect Spend fails: both REJECT)
#!/usr/bin/env python3
"""Battery CU-047-jpg-store-contracts-v3 (PARTIAL).

Oracle: pinned original validators/ask.ak @ de7365c (fetched e92f64c7...
bytes). WithdrawOrUpdate accepts iff the owner signed (ask.ak:90-93). Buy
verifies each payout against outputs carrying the blake2b datum tag plus
the marketplace fee (ask.ak:42-89); the artifact keeps the Buy tag fact
with no clause (fail-closed).

All rows match. The Buy acceptance gap (source-accepting fully-funded
payout contexts the artifact rejects) is documented, not row-proven: the
datum-tag check needs blake2b_256(serialise_data(out_ref)) with no harness
oracle for Aiken's exact bytes.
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
UNIT = "CU-047-jpg-store-contracts-v3"
TAG = "cu047"
BATCH = "/Users/angerman/Projects/zw3rk/cabol/.controller/l94-count/r29/batches/7/rewrite-" + UNIT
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


cases = [
    ("withdraw-or-update owner signs (source ACCEPT)", ctx([OWNER], WOU), DAT, WOU, "accept", "accept"),  # ask.ak:90-93
    ("withdraw-or-update stranger (source REJECT)", ctx([STRANGER], WOU), DAT, WOU, "reject", "reject"),  # ask.ak:90-93
    ("withdraw-or-update bad datum (source REJECT)", ctx([OWNER], WOU, datum_obj=C.Constr(5, (C.i(1),))), C.Constr(5, (C.i(1),)), WOU, "reject", "reject"),  # ask.ak:35
    ("buy authorizer no outputs (source REJECT)", ctx([AUTHORIZER], BUY0), DAT, BUY0, "reject", "reject"),  # ask.ak:71-78
    ("buy no outputs (source REJECT)", ctx([], BUY0), DAT, BUY0, "reject", "reject"),  # ask.ak:42-89
    ("minting purpose (source REJECT)", ctx([OWNER], WOU, purpose=MINT), DAT, WOU, "reject", "reject"),  # ask.ak:43
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
