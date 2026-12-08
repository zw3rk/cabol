# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-235-imperator-proof-of-concept-contracts
#   original: OpShin/imperator @ d9e7464b39f5cd9dec57b680ad29d1f57b31a8c2 : examples/validator/validator.pluto
#   fetched blob sha: 2eabd2520c7840f3add29e6e6ec23ad21386348f (origin: github; bytes fetched at the pinned commit)
#   source sha256: 177b2b48945ea3649f895f96fb1c6e4f3ae7fedb7f9a7d85d2e9715da8787073 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none. No sidecar: every value under test is script-context data.
# WIRE SHAPE (verified row-by-row against the fetched original validator.pluto):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: the first ABI argument pkh, applied with no decoding (validator.pluto:1);
#   any Plutus Data is the original wire shape
#   redeemer: the second ABI argument, ignored (validator.pluto:1); any Plutus Data
#   is the original wire shape
#   purpose: spending only (validator.pluto:1); the compiled entry takes the
#   script-context datum slot and the signatories
# WIRE-DATUM: bytes | Constr(tags=0;arity=0) | Constr(tags=1;arity=0) @ validator.pluto:1
# WIRE-REDEEMER: int | bytes @ validator.pluto:1
#   row 1: validator.pluto:1 (spending, 28-byte datum equal to the only signatory: both ACCEPT)
#   row 2: validator.pluto:1 (spending, datum among several signatories: both ACCEPT)
#   row 3: validator.pluto:1 (spending, short datum with matching short signatory: both ACCEPT; LEDGER-IMPOSSIBLE signatory, data equality not key-hash validation)
#   row 4: validator.pluto:1 (spending, datum equal to no signatory: both REJECT)
#   row 5: validator.pluto:1 (spending, Constr datum: both REJECT)
#   row 6: validator.pluto:1 (spending, datum-less: both REJECT)
#   row 7: validator.pluto:1 (minting with datum and signatory present: both REJECT; spending-only entry)
#   row 8: validator.pluto:1 (spending, empty signatories: both REJECT)
#!/usr/bin/env python3
"""Battery CU-235-imperator-proof-of-concept-contracts (FAITHFUL).

Oracle: pinned examples/validator/validator.pluto @ d9e7464. The compiled
main(pkh, _, ctx) applies the datum slot as pkh with no decoding, counts
transaction signatories data-equal (==d) to it, and admits iff the count
reaches 1 ("beneficiary sig missing" otherwise); the redeemer is ignored
and only the spending entry exists. Every row matches the original exactly
on original-shaped ScriptContext data.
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
UNIT = "CU-235-imperator-proof-of-concept-contracts"
TAG = "cu235"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

BENE = bytes.fromhex("ab" * 28)
STRANGER = bytes.fromhex("11" * 28)
SHORT = bytes.fromhex("776f6f70")
TXID = bytes.fromhex("aa" * 32)


def spend_ctx(signers, datum, redeemer):
    info = C.tx_info(signatories=list(signers))
    return C.script_context(info, redeemer, C.spending_script_info(TXID, 0, datum))


def mint_ctx(signers, datum, redeemer):
    info = C.tx_info(signatories=list(signers))
    return C.script_context(info, redeemer, C.minting_script_info(STRANGER))


cases = [
    ("spending datum equals only signatory (source ACCEPT)", spend_ctx([BENE], C.b(BENE), C.i(0)), C.b(BENE), C.i(0), "accept", "accept"),  # validator.pluto:1
    ("spending datum among signatories (source ACCEPT)", spend_ctx([STRANGER, BENE], C.b(BENE), C.b(b"r")), C.b(BENE), C.b(b"r"), "accept", "accept"),  # validator.pluto:1
    ("spending short datum matching short signatory (source ACCEPT)", spend_ctx([SHORT], C.b(SHORT), C.i(0)), C.b(SHORT), C.i(0), "accept", "accept"),  # validator.pluto:1
    ("spending datum equals no signatory (source REJECT)", spend_ctx([STRANGER], C.b(BENE), C.i(0)), C.b(BENE), C.i(0), "reject", "reject"),  # validator.pluto:1
    ("spending Constr datum (source REJECT)", spend_ctx([BENE], C.Constr(0, ()), C.i(0)), C.Constr(0, ()), C.i(0), "reject", "reject"),  # validator.pluto:1
    ("spending datum-less (source REJECT)", spend_ctx([BENE], None, C.i(0)), C.nothing(), C.i(0), "reject", "reject"),  # validator.pluto:1
    ("minting with datum and signatory (source REJECT)", mint_ctx([BENE], C.b(BENE), C.i(0)), C.b(BENE), C.i(0), "reject", "reject"),  # validator.pluto:1
    ("spending empty signatories (source REJECT)", spend_ctx([], C.b(BENE), C.i(0)), C.b(BENE), C.i(0), "reject", "reject"),  # validator.pluto:1
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
