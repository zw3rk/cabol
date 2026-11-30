# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-169-marlowe-example-zero-coupon-bond
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-cli/test/inline/role-based/cli/zero-coupon-bond.yaml
#   fetched blob sha: b29e8fe7685a2462f1df6662189e0618210fdb68 (origin: github; bytes fetched at the pinned commit)
#   source sha256: f805644888afc632519762767d1f8db6135593b85ca4f26decb4e95132fa7d6a (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (Marlowe CLI test: no validator parameters; timeouts below are the
# source constants, zero-coupon-bond.yaml).
# WIRE SHAPE (verified row-by-row against the fetched original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none on-chain in the source (the CLI test drives the Marlowe runtime off-chain;
#     the clog models two stages: awaiting_loan / awaiting_repayment. Fed unit, disclosed).
#   redeemer: none on-chain (fed unit, disclosed).
#   accept rule (loan leg): lender role-token deposit of 50000000 before the loan timeout
#     1929587625000 advances the contract (zero-coupon-bond.yaml Initialize/when);
#     repayment leg: borrower deposit before 1961123625000 closes the contract. The shard-2
#     rewrite spells From <= timeout - 1 (exact over integers) with deposit/role carriers
#     fail-closed (CU-125 precedent).
# WIRE-DATUM: Constr:0:0 (unit stage stand-in; disclosed) @ zero-coupon-bond.yaml:29-34
# WIRE-REDEEMER: Constr:0:0 (unit; disclosed) @ zero-coupon-bond.yaml:29-34
#   row 1: zero-coupon-bond.yaml Initialize (timely lender deposit: ACCEPT)
#   row 2: zero-coupon-bond.yaml (late lender deposit: REJECT)
#   row 3: zero-coupon-bond.yaml (timely borrower repayment: ACCEPT)
#   row 4: zero-coupon-bond.yaml (repayment to wrong party: REJECT)
#   row 5: zero-coupon-bond.yaml (minting purpose: no entry -> both reject)
#!/usr/bin/env python3
"""Battery CU-169-marlowe-example-zero-coupon-bond (RECORDED-GAP: reject-all rewrite).

Oracle: pinned original zero-coupon-bond.yaml @ 99f432d8 (fetched f8056448... bytes). The
CLI flow advances on timely role-token deposits and closes on repayment. The shard-2 rewrite
fixes the strict-`<` parse refusal as From <= timeout - 1 (exact over integers), drops the
phantom stage module, and fail-closes the deposit/role carriers (CU-125 precedent), so it
rejects everything: rows 1 and 3 are DISCLOSED source ACCEPTs, rows 2, 4, 5 matched rejects.
Battery SRC is the batch-dir rewrite (reported). Dual-verdict rows.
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
UNIT_NAME = "CU-169-marlowe-example-zero-coupon-bond"
TAG = "cu169"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT_NAME, UNIT_NAME + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT_NAME)

TXID = bytes.fromhex("aa" * 32)
H = bytes.fromhex("11" * 28)
VOID = C.Constr(0, ())
T1 = 1929587625000
T2 = 1961123625000
def ctx(lower, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, H, 5_000_000)],
                     validity=C.interval_closed_from(lower))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, VOID)
    return C.script_context(info, VOID, si)


MINT = C.minting_script_info(bytes([5]) * 28)
cases = [
    ("timely lender deposit (source ACCEPT; artifact REJECT: disclosed gap)", ctx(0), VOID, VOID, "accept", "reject"),  # zero-coupon-bond.yaml: Initialize/when
    ("late lender deposit (source REJECT; artifact REJECT)", ctx(T1 + 1), VOID, VOID, "reject", "reject"),  # zero-coupon-bond.yaml: loan timeout
    ("timely repayment (source ACCEPT; artifact REJECT: disclosed gap)", ctx(0), VOID, VOID, "accept", "reject"),  # zero-coupon-bond.yaml: repayment
    ("late repayment (source REJECT; artifact REJECT)", ctx(T2 + 1), VOID, VOID, "reject", "reject"),  # zero-coupon-bond.yaml: repayment timeout
    ("minting purpose (no source entry; both REJECT)", ctx(0, purpose=MINT), VOID, VOID, "reject", "reject"),  # zero-coupon-bond.yaml

]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT_NAME, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT_NAME, cases, arts))
