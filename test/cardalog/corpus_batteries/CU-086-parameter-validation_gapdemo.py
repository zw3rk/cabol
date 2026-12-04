# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-086-parameter-validation
#   original: Anastasia-Labs/aiken-design-patterns @ dab059406035ed30a9464211822b1e5520d21cfc : lib/aiken-design-patterns/parameter-validation.ak
#   fetched blob sha: 1c75a0e7d84c8672917ee9cfaa56ee0cbaed195d (origin: github; bytes fetched at the pinned commit)
#   source sha256: 5bfa97d4b9918fdd6a916358121046cd2ee4641ed352265f6eba7e43bf591d2b (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no parameters; artifact is a reject-all spending shell).
# WIRE SHAPE: the source file is a design-pattern LIBRARY (no validator entry
#   point): apply_*/wrapper* families over PlutusData records
#   (parameter-validation.ak:1-33, 38-168, 170-299). The r31 accept-all
#   spending shell is dropped (CLG-17(b)): the clauseless entry rejects
#   every context. Every row is a matched reject (the original defines no
#   accept on any purpose); the artifact matches exactly.
# ENCODER (original type definitions fixing tag/arity/field order): ParameterizedRedeemer<p, redeemer> / ParameterizedRedeemer2<p, q, r> wrapping (p, redeemer) (parameter-validation.ak:170-187); no validator entry, no accept relation (pure bytearray helpers, :42-50)
# WIRE-DATUM: Constr(tags=0;arity=0) (unit) @ parameter-validation.ak:170-187 | Constr:0:2 (row 4 wrapper record) @ parameter-validation.ak:170-299
# WIRE-REDEEMER: Constr(tags=0;arity=0) (unit) @ parameter-validation.ak:170-187 | Constr:0:2 (row 4 wrapper record) @ parameter-validation.ak:170-299
#   row 1: parameter-validation.ak:42-50 (spending, library defines no verdict -> both reject, shell dropped)
#   row 2: parameter-validation.ak:42-50 (spending with signers, no verdict -> both reject)
#   row 3: parameter-validation.ak:42-50 (spending with assets, no verdict -> both reject)
#   row 4: parameter-validation.ak:170-299 (wrapper-style datum + redeemer record, no verdict -> both reject)
#   row 5: spending with no signatories (no verdict -> both reject)
#   row 6: minting purpose (no spending script -> both reject)
#!/usr/bin/env python3
"""Battery CU-086-parameter-validation (RECORDED-GAP REJECT-ALL gapdemo:
reject-all shell over a library; entry predicate has no clause, every
row rejects).

Oracle: pinned parameter-validation.ak @ dab05940. The file defines no
on-chain validator, so the original accepts nothing on any purpose; the
r31 accept-all spending shell is dropped (CLG-17(b)) and the clauseless
entry rejects every context fail-closed. All six rows are matched
rejects; no honored accept exists by source semantics.
"""
import os
import sys
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
REPO = W
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-086-parameter-validation"
TAG = "cu086"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("f1" * 32)
A = bytes.fromhex("21" * 28)
UNIT_DATA = C.Constr(0, ())
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers=(), datum=UNIT_DATA, redeemer=UNIT_DATA, purpose=None, mint=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, A, 5_000_000)],
                     signatories=list(signers), mint=mint)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


WRAPPED_DATUM = C.Constr(0, (C.b(A), C.b(bytes.fromhex("ab" * 28))))
WRAPPED_REDEEMER = C.Constr(0, (C.b(b"param"), C.i(1)))

cases = [
    ("plain spending (source defines no verdict; artifact REJECT, shell dropped)", ctx(), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # parameter-validation.ak:1-33
    ("spending with signer (source defines no verdict; artifact REJECT)", ctx([A]), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # parameter-validation.ak:1-33
    ("spending with assets (source defines no verdict; artifact REJECT)", ctx([A], mint=C.mint_value(bytes([7]) * 28, b"tok", 3)), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # parameter-validation.ak:1-33
    ("wrapper-style datum+redeemer (source defines no verdict; artifact REJECT)", ctx([A], datum=WRAPPED_DATUM, redeemer=WRAPPED_REDEEMER), WRAPPED_DATUM, WRAPPED_REDEEMER, "reject", "reject"),  # parameter-validation.ak:170-299
    ("spending no signatories (source defines no verdict; artifact REJECT)", ctx([]), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # parameter-validation.ak:1-33
    ("minting purpose (both reject)", ctx([A], purpose=MINT), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # no spending script
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
