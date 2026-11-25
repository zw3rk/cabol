# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-085-merkleized-validator
#   original: Anastasia-Labs/aiken-design-patterns @ dab059406035ed30a9464211822b1e5520d21cfc : lib/aiken-design-patterns/merkelized-validator.ak
#   fetched blob sha: d6c7fc1048b26c45d1e01faa3c3c8804990f2efd (origin: github; bytes fetched at the pinned commit)
#   source sha256: 249ba161d14bf0645c5589e0b206d45331c5198868b78c05d1946d0c23d3b2e4 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none carried (every source parameter - staking_validator,
# function_input, the input/output coercers, redeemer_index and the
# function/validation callbacks, merkelized-validator.ak:91-99 - feeds only
# gapped checks, so none relocates to a datum and no constant is fabricated).
# WIRE SHAPE (verified row-by-row against the fetched original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   ValidationRedeemer { input_arg } = Constr 0 [input_arg] @ merkelized-validator.ak:45-47
#   ComputationRedeemer { input_arg, result } = Constr 0 [input_arg, result] @ merkelized-validator.ak:37-40
#   the delegating gates need the paired Withdraw entry: delegated_compute @
#   merkelized-validator.ak:53-77 wants a ComputationRedeemer payload, and
#   delegated_validation @ merkelized-validator.ak:81-99 wants a
#   ValidationRedeemer payload whose input_arg equals the caller input.
# WIRE-DATUM: Constr(tags=0;arity=1) | Constr(tags=0;arity=2) @ merkelized-validator.ak:37-47
# WIRE-REDEEMER: Constr(tags=0;arity=1) | Constr(tags=0;arity=2) @ merkelized-validator.ak:37-47
#   row 1: merkelized-validator.ak:81-92 (paired Withdraw entry absent: expect fails -> REJECT)
#   row 2: merkelized-validator.ak:49-52 (redeemers map holds a Mint purpose only: no Withdraw entry -> REJECT)
#   row 3: merkelized-validator.ak:61-73 (paired ComputationRedeemer entry absent: expect fails -> REJECT)
#   row 4: merkelized-validator.ak:104-111 (minting purpose reaches neither the delegating gate nor a withdrawal wrapper: REJECT)
#   row 5: merkelized-validator.ak:116-121 (certifying purpose reaches neither the delegating gate nor a withdrawal wrapper: REJECT)
#!/usr/bin/env python3
"""Gap-demonstration battery CU-085-merkleized-validator (RECORDED GAP).

Oracle: pinned original lib/aiken-design-patterns/merkelized-validator.ak
@ dab05940 (fetched 249ba161... bytes, blob d6c7fc10...). The pattern is a
library with no acceptance relation of its own: delegated_compute (:53-77)
and delegated_validation (:81-99) each require a Withdraw-purpose redeemer
entry at redeemer_index for the staking validator whose payload input_arg
coerces to the caller input (:73, :98), and the staking-side wrappers
(:104-121) carry the paired checks. The artifact accepts every
spending-purpose context, so rows 1-3 are DISCLOSED widenings (the source
rejects on the absent or mis-purposed paired entry while the artifact
accepts). Rows 4-5 are matched rejects (minting and certifying purposes
reach no endpoint of the pattern). No rewrite with existing locked features
exists: the transaction-redeemers lookup, the Withdraw-purpose equality,
and the higher-order callbacks have no locked-surface spelling. Dual-verdict
rows (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-085-merkleized-validator"
TAG = "cu085"
SRC = os.path.join(REPO, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(REPO, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
H = bytes([7]) * 28
P = bytes([5]) * 28
MINTPURPOSE = C.Constr(0, (C.b(P),))
MINTING = C.minting_script_info(P)
CERTIFYING = C.certifying_script_info()


def V():
    # ValidationRedeemer { input_arg } (merkelized-validator.ak:45-47).
    return C.Constr(0, (C.i(7),))


def W():
    # ComputationRedeemer { input_arg, result } (merkelized-validator.ak:37-40).
    return C.Constr(0, (C.i(7), C.i(15)))


def ctx(datum, redeemer, purpose=None, redeemers=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, H, 5_000_000)], redeemers=redeemers)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("empty tx redeemers, ValidationRedeemer payload (source REJECT; artifact ACCEPT: disclosed)", ctx(V(), V()), V(), V(), "reject", "accept"),  # merkelized-validator.ak:81-92
    ("Mint-purpose redeemer entry only (source REJECT; artifact ACCEPT: disclosed)", ctx(W(), V(), redeemers=C.Map(pairs=((MINTPURPOSE, V()),))), W(), V(), "reject", "accept"),  # merkelized-validator.ak:49-52
    ("empty tx redeemers, ComputationRedeemer payload (source REJECT; artifact ACCEPT: disclosed)", ctx(W(), W()), W(), W(), "reject", "accept"),  # merkelized-validator.ak:61-73
    ("minting purpose (source REJECT; artifact REJECT)", ctx(V(), V(), purpose=MINTING), V(), V(), "reject", "reject"),  # merkelized-validator.ak:104-111
    ("certifying purpose (source REJECT; artifact REJECT)", ctx(V(), V(), purpose=CERTIFYING), V(), V(), "reject", "reject"),  # merkelized-validator.ak:116-121
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
