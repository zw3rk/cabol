# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-152-plutus-apps-use-case-token-account
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/TokenAccount.hs
#   fetched blob sha: d4e4fcca2d0a100591d29337be1cf3cc4d1f3768 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 36e2fd34bfd34a5a481e10390d750b3222e8ea0f14634069a85e76b47dc222c2 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane 94 r29 ADDENDUM 16, disclosed): the source validator is
# parameterised over Account (TokenAccount.hs:69, 128-133). The battery
# instantiates the ADA asset class (currency = lovelace symbol + empty name,
# qty 1), so accountToken = 1 lovelace and valueSpent >= 1 lovelace accepts.
# WIRE SHAPE (verified row-by-row against fetched TokenAccount.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: DatumType TokenAccount = (), redeemer: RedeemerType TokenAccount = ()
#   (TokenAccount.hs:76-78); check: valueSpent >= accountToken (TokenAccount.hs:128).
#   row 4 feeds bytes (non-unit datum, source wrap rejects).
# WIRE-DATUM: Constr(tags=0;arity=0) | bytes @ TokenAccount.hs:76-78
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ TokenAccount.hs:76
#   row 1: TokenAccount.hs:128 (5M lovelace spent >= 1: source ACCEPT; artifact REJECT: disclosed)
#   row 2: TokenAccount.hs:128 (1 lovelace spent >= 1: source ACCEPT; artifact REJECT: disclosed)
#   row 3: TokenAccount.hs:128 (0 lovelace spent: both REJECT)
#   row 4: TokenAccount.hs:76-78 (non-unit datum: both REJECT)
#   row 5: TokenAccount.hs:128 (extra signers do not matter: source ACCEPT; artifact REJECT: disclosed)
#   row 6: TokenAccount.hs:131-133 (minting purpose: not this spending script -> both REJECT)
#!/usr/bin/env python3
"""Battery CU-152-plutus-apps-use-case-token-account (RECORDED GAP, REJECT-ALL).

Oracle: pinned plutus-use-cases/src/Plutus/Contracts/TokenAccount.hs
@ dbafa0ff. validate account _ _ ptx with accountToken = 1 ADA under the
deployed ADA instance.

The repo artifact is whole-policy reject-all (CLG-17 rung b): every
context rejects. The one source condition (valueSpent >= accountToken,
TokenAccount.hs:128) has no faithful surface relation — no input-value
relation exists on this surface, and tx_input_value_at_script counts
script inputs, not the spent value, so it is NOT substituted. Rows 1, 2
and 5 (honest token-carrying spends the source accepts) are DISCLOSED
under-accepts; rows 3, 4 and 6 match (both reject).
Dual-verdict rows: (name, data, datum, redeemer, orig, art).
"""
import os
import sys
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
REPO = W
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-152-plutus-apps-use-case-token-account"
TAG = "cu152"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("d2" * 32)
A = bytes.fromhex("51" * 28)
UNIT_DATA = C.Constr(0, ())
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(signers=(), lovelace=5_000_000, datum=UNIT_DATA, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, A, lovelace)],
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, UNIT_DATA, si)


cases = [
    ("5M lovelace spent (source ACCEPT; artifact REJECT: disclosed)", ctx(), UNIT_DATA, UNIT_DATA, "accept", "reject"),  # TokenAccount.hs:128
    ("1 lovelace spent (source ACCEPT; artifact REJECT: disclosed)", ctx(lovelace=1), UNIT_DATA, UNIT_DATA, "accept", "reject"),  # TokenAccount.hs:128
    ("0 lovelace spent (both REJECT)", ctx(lovelace=0), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # TokenAccount.hs:128
    ("non-unit datum (both REJECT)", ctx(datum=C.b(b"x" * 28)), C.b(b"x" * 28), UNIT_DATA, "reject", "reject"),  # TokenAccount.hs:76-78
    ("extra signers ignored (source ACCEPT; artifact REJECT: disclosed)", ctx(signers=[A]), UNIT_DATA, UNIT_DATA, "accept", "reject"),  # TokenAccount.hs:128
    ("minting purpose (both REJECT)", ctx(purpose=MINT), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # TokenAccount.hs:131-133
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
