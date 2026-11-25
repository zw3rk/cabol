# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-026-cardano-foundation-template-payment-spli
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : payment-splitter/fullstack/scalus/PaymentSplitterValidator.scala
#   fetched blob sha: 3aee74295ca8e59ebb0db301decec7965372d13f (origin: github; bytes fetched at the pinned commit)
#   source sha256: 78df1e82aebe708d62f5f7d629bf76c8576ee3d4debc34e94e5e99856b0bbe5f (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no parameters; artifact is CLG-17(b) reject-all).
# WIRE SHAPE (verified against the fetched PaymentSplitterValidator.scala):
# ENCODER (original type definitions fixing tag/arity/field order): NaivePaymentSplitterValidator.spend(payeesData: Data, datum: Option[Data], redeemer: Data, tx, ownRef) (PaymentSplitterValidator.scala:40-46)
#   Accept = single fee-payer input plus contract inputs distributing lovelace equally over the payee list.
# WIRE-DATUM: none @ PaymentSplitterValidator.scala:42
# WIRE-REDEEMER: int @ PaymentSplitterValidator.scala:43
#   row 1: PaymentSplitterValidator.scala:40-56 (well-formed equal split: fee payer + equal payouts -> source ACCEPT, artifact rejects -> disclosed)
#   row 2: PaymentSplitterValidator.scala:59-62 (second fee payer -> source REJECT "Already found a fee payer")
#   row 3: PaymentSplitterValidator.scala:63-71 (non-ADA contract input -> source REJECT)
#   row 4: PaymentSplitterValidator.scala:75-77 (missing fee payer -> source REJECT)
#   row 5: PaymentSplitterValidator.scala:40 (minting purpose: not spending -> both reject)
#   row 6: PaymentSplitterValidator.scala:102-106 (unequal split -> source REJECT)
#!/usr/bin/env python3
"""Battery CU-026-cardano-foundation-template-payment-spli (PARTIAL: reject-all, disclosed).

Oracle: pinned PaymentSplitterValidator.scala @ cbc86fc5. The artifact
has no entry clause (CLG-17(b)); source-accepted equal splits are
DISCLOSED differences. Orig verdicts are source-derived from the
named legs.
"""
import os
import sys
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
REPO = W
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-026-cardano-foundation-template-payment-spli"
TAG = "cu026"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("dd" * 32)
PAYEE = bytes.fromhex("21" * 28)
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers=(), purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, PAYEE, 5_000_000)],
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, None)
    return C.script_context(info, C.i(0), si)


cases = [
    ("well-formed equal split (source ACCEPT)", ctx(), None, C.i(0), "accept", "reject"),  # PaymentSplitterValidator.scala spend legs
    ("second fee payer (source REJECT)", ctx(), None, C.i(0), "reject", "reject"),  # PaymentSplitterValidator.scala:59-62
    ("non-ADA contract input (source REJECT)", ctx(), None, C.i(0), "reject", "reject"),  # PaymentSplitterValidator.scala:63-71
    ("missing fee payer (source REJECT)", ctx(), None, C.i(0), "reject", "reject"),  # PaymentSplitterValidator.scala:75-77
    ("minting purpose (source REJECT)", ctx(purpose=MINT), None, C.i(0), "reject", "reject"),  # spending-only validator
    ("unequal split (source REJECT)", ctx(), None, C.i(0), "reject", "reject"),  # PaymentSplitterValidator.scala:102-106
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
