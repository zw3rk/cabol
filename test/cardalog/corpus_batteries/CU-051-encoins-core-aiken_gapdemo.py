# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-051-encoins-core-aiken
#   original: encryptedcoins/encoins-core-aiken @ 76f05275cf4bf9aae78916ce74a4f9826acabe0a : validators/encoins.ak
#   fetched blob sha: 505556774d150b4ef9f25af43f3caab99654a744 (origin: github; bytes fetched at the pinned commit)
#   source sha256: a342c040c6fe86a55ee0c8a48325233e420eb8a2bff7e4908868b88ac12e7feb (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (EncoinsPolicyParams are the outer minting validator params, not the
# ledger gate; this battery targets the ledgerValidatorCheck spending gate, encoins.ak).
# WIRE SHAPE (verified row-by-row against the fetched original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Void = Constr 0 [] (ledgerValidatorCheck _datum, encoins.ak)
#   redeemer: Void = Constr 0 [] (ledgerValidatorCheck _redeemer, encoins.ak)
#   accept rule: the tx redeemers map has key Mint(encoinsSymb.policyId)
#     (has_key(rdmrs, purp), encoins.ak: ledgerValidatorCheck).
# WIRE-DATUM: Constr:0:0 (Void) @ encoins.ak:174 | bytes (row 4 non-unit datum) @ encoins.ak:174
# WIRE-REDEEMER: Constr:0:0 (Void) @ encoins.ak:175
#   row 1: encoins.ak ledgerValidatorCheck (Mint(policyId) key present: ACCEPT)
#   row 2: encoins.ak ledgerValidatorCheck (redeemers map empty: REJECT)
#   row 3: encoins.ak ledgerValidatorCheck (only foreign Mint key: REJECT)
#   row 4: encoins.ak ledgerValidatorCheck (non-unit datum: decode fails -> REJECT)
#!/usr/bin/env python3
"""Battery CU-051-encoins-core-aiken (RECORDED-GAP: reject-all rewrite).

Oracle: pinned original validators/encoins.ak @ 76f07525 (fetched a342c040... bytes).
The ledger gate accepts iff the transaction redeemers map carries Mint(policyId). The tx-level
redeemers map has no locked-surface relation (CLG-15), so the shard-2 rewrite fail-closes the
sole helper (CU-125 precedent) and rejects everything: row 1 is a DISCLOSED source ACCEPT,
rows 2-4 matched rejects. Battery SRC is the batch-dir rewrite (reported). Dual-verdict rows.
"""
import os
import os as _os
import sys
W = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT_NAME = "CU-051-encoins-core-aiken"
TAG = "cu051"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT_NAME, UNIT_NAME + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT_NAME)

P = bytes([3]) * 28
TXID = bytes.fromhex("aa" * 32)
H = bytes.fromhex("11" * 28)
VOID = C.Constr(0, ())
MINTKEY = C.Constr(0, (C.b(P),))
OTHERKEY = C.Constr(0, (C.b(bytes([4]) * 28),))
def rmap(*keys):
    return C.Map(pairs=tuple((k, VOID) for k in keys))
def ctx(redeemers=None, datum=VOID):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, H, 5_000_000)], redeemers=redeemers)
    return C.script_context(info, VOID, C.spending_script_info(TXID, 0, datum))
cases = [
    ("Mint(policyId) key present (source ACCEPT; artifact REJECT: disclosed gap)", ctx(redeemers=rmap(MINTKEY)), VOID, VOID, "accept", "reject"),  # encoins.ak: ledgerValidatorCheck has_key
    ("redeemers map empty (source REJECT; artifact REJECT)", ctx(redeemers=C.Map(pairs=())), VOID, VOID, "reject", "reject"),  # encoins.ak: ledgerValidatorCheck has_key
    ("foreign Mint key only (source REJECT; artifact REJECT)", ctx(redeemers=rmap(OTHERKEY)), VOID, VOID, "reject", "reject"),  # encoins.ak: ledgerValidatorCheck has_key
    ("non-unit datum (source REJECT decode; artifact REJECT)", ctx(datum=C.b(b"x" * 28)), C.b(b"x" * 28), VOID, "reject", "reject"),  # encoins.ak: _datum Void

]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT_NAME, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT_NAME, cases, arts))
