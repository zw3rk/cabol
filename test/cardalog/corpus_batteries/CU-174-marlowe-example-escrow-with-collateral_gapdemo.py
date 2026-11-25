# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-174-marlowe-example-escrow-with-collateral
#   original: marlowe-lang/marlowe-cardano @ 99f432d8ef9dbd1b52b7fa089254de15913b490f : marlowe-cli/test/inline/role-based/cli/escrow-with-collateral.yaml
#   fetched blob sha: 2eb84d75f2ecb70940555ae05915d37e69b0b070 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 4d704e58647e96ab1e0b69cc321d65aedc48df2c75fd29149f4c707809c809fe (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no validator params; the pinned file is an off-chain
# CLI test script, not a parameterised validator). Battery SRC = batch copy
# (rewrite-CU-174-...clog, reported): locked-surface port with real fences
# + stage tags and loud-empty custody carriers.
# WIRE SHAPE (constructed against the fetched original + the unit's flat stage alphabet):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Marlowe contract-continuation state; the unit renders the five timeout-continuation
#     stages as nullary constructors in first-appearance order: awaiting_seller_collateral = Constr 0,
#     awaiting_buyer_collateral = Constr 1, awaiting_purchase = Constr 2, awaiting_resolution = Constr 3,
#     dispute_window = Constr 4 (disclosed ordering; stages are nullary so the tag is the whole shape)
#   redeemer: unit flat input alphabet in source-appearance order: seller-collateral = Constr 0,
#     buyer-collateral = Constr 1, purchase = Constr 2, everything-alright = Constr 3,
#     report-problem = Constr 4, seller-confirm = Constr 5, dispute = Constr 6 (unit header record)
#   accept rule: Marlowe Semantics (deposit/choice inputs before the When timeouts,
#     role-authorized, with custody conserved; Close refunds after timeout) applied to the
#     escrow-with-collateral contract in the yaml (:40+ Initialize source)
# WIRE-DATUM: Constr 0..4 [] (nullary stage) @ escrow-with-collateral.yaml:34-39
# WIRE-REDEEMER: Constr 0..6 [] @ escrow-with-collateral.yaml:34-39
#   row 1: yaml Initialize stage-1 (seller 10M deposit before 1929587625000: source ACCEPT; artifact REJECT: disclosed)
#   row 2: yaml stage-2 (buyer 10M deposit before 1961123625000: source ACCEPT; artifact REJECT: disclosed)
#   row 3: yaml stage-1 (seller deposit after its timeout: both REJECT)
#   row 4: yaml stage-4 (everything-alright close before 2024195625000: source ACCEPT; artifact REJECT: disclosed)
#   row 5: yaml (minting purpose: not a Marlowe spend; both REJECT)
#!/usr/bin/env python3
"""Battery CU-174-marlowe-example-escrow-with-collateral (RECORDED GAP).

Oracle: pinned escrow-with-collateral.yaml @ 99f432d8 (fetched
4d704e58... bytes), an off-chain Marlowe CLI test script: buyer/seller
wallets, role tokens, and a 5-stage escrow-with-collateral contract
(10M/10M collateral, 50M price, 10M mediator pays) with per-stage timeouts
1929587625000/1961123625000/1992659625000/2024195625000/2055731625000.
There is no on-chain validator in the pinned file; verdicts are the
Marlowe Semantics of the Initialize contract (stipulated per stage, cited
to the yaml source lines).

The batch rewrite ports the repo .clog to the locked surface (strict-<
flipped, datum stages as constr tags, 13 loud-empty custody carriers).
Source-accept rows DISCLOSED.
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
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
UNIT = "CU-174-marlowe-example-escrow-with-collateral"
TAG = "cu174"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)


def stage(i):
    return C.Constr(i, ())


def ctx(lower, datum_i, redeemer_i, purpose=None):
    info = C.tx_info(tx_id=TXID, validity=C.interval_closed_from(lower))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, stage(datum_i))
    return C.script_context(info, stage(redeemer_i), si)


MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("seller collateral deposit in time (source ACCEPT; artifact REJECT: disclosed)", ctx(1929587624000, 0, 0), stage(0), stage(0), "accept", "reject"),  # yaml Initialize stage-1
    ("buyer collateral deposit in time (source ACCEPT; artifact REJECT: disclosed)", ctx(1961123624000, 1, 1), stage(1), stage(1), "accept", "reject"),  # yaml stage-2
    ("seller deposit after its timeout (both REJECT)", ctx(1929587626000, 0, 0), stage(0), stage(0), "reject", "reject"),  # yaml When timeout
    ("everything-alright close in time (source ACCEPT; artifact REJECT: disclosed)", ctx(2024195624000, 3, 3), stage(3), stage(3), "accept", "reject"),  # yaml stage-4
    ("minting purpose (both REJECT)", ctx(1929587624000, 0, 0, purpose=MINT), stage(0), stage(0), "reject", "reject"),  # yaml: no mint validator
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
