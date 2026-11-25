# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-137-plutus-apps-use-case-currency
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Currency.hs
#   fetched blob sha: ae909b0d70599994b98d80930695499a381e43af (origin: github; bytes fetched at the pinned commit)
#   source sha256: 8583f2176221615bb54b33b6a437fd87150385b6fa8d0db8da41c893e11c3d28 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: curRefTransactionOutput (TxId, Integer) and curAmounts are
# compile-time-applied policy parameters (PlutusTx.liftCode, Currency.hs:109-113);
# the artifact declares no params and no sidecar exists; the battery fixes one
# honest deployment (ref = (TXID, 0), amounts = {tok: 5} / {tok: 5, tok2: 3}).
# Battery SRC = repo.
# WIRE SHAPE (verified row-by-row against the fetched original Currency.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (a minting policy receives no spent datum; checkPolicy takes () and ctx, Currency.hs:86-87)
#   redeemer: () ignored (checkPolicy second argument _, Currency.hs:86-87); unit fed
#   purpose: Minting(own_symbol); ownSymbol = V2.ownCurrencySymbol ctx (Currency.hs:90)
#   accept rule: minted == currencyValue ownSymbol c (C0, Currency.hs:92-99) AND spendsOutput txinfo refHash refIdx (C1, Currency.hs:101-105)
# WIRE-DATUM: none @ Currency.hs:86-87
# WIRE-REDEEMER: unit (redeemer () ignored) @ Currency.hs:86-87
#   row 1: Currency.hs:86-107 (exact single-name mint with designated output spent: source ACCEPTS, artifact REJECTS: the recorded gap)
#   row 2: Currency.hs:73-77 (exact two-name mint with designated output spent: source ACCEPTS, artifact REJECTS: the recorded gap)
#   row 3: Currency.hs:97-99 (wrong minted amount, C0 fails: both REJECT)
#   row 4: Currency.hs:103-105 (designated output not spent, C1 fails: both REJECT)
#   row 5: Currency.hs:109-113 (spending purpose, not the minting policy: both REJECT)
#!/usr/bin/env python3
"""Battery CU-137-plutus-apps-use-case-currency (RECORDED GAP).

Oracle: pinned original plutus-use-cases/src/Plutus/Contracts/Currency.hs
@ dbafa0ff (fetched 8583f217... bytes, blob ae909b0d...). The one-shot
currency minting policy (curPolicy, Currency.hs:109-113) accepts iff the
minted value equals the parameter fold at the own symbol (C0,
Currency.hs:92-99) AND the pending transaction spends the designated
output (C1, Currency.hs:103-105); the redeemer () is ignored (:87).

The repo artifact is whole-policy reject-all (CLG-17 rung (b), same rule
as CU-064): export_validator declared, no clause. Rows 1-2 are the
source's accept shapes (exact single-name and two-name forges with the
designated output spent): the source accepts and the artifact rejects --
the recorded gap. Rows 3-5 are matched rejects (d).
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
UNIT = "CU-137-plutus-apps-use-case-currency"
TAG = "cu137"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
OWN = bytes.fromhex("11" * 28)
UNIT_DATA = C.Constr(0, ())


def mint_ctx(mint, inputs=(), purpose=None):
    info = C.tx_info(tx_id=TXID, mint=mint, inputs=list(inputs))
    si = purpose if purpose is not None else C.minting_script_info(OWN)
    return C.script_context(info, UNIT_DATA, si)


ONE = C.mint_value(OWN, b"tok", 5)
TWO = C.Map(((C.b(OWN), C.Map(((C.b(b"tok"), C.i(5)), (C.b(b"tok2"), C.i(3))))),))
WRONG = C.mint_value(OWN, b"tok", 6)
SPENT = (C.tx_in(TXID, 0, bytes.fromhex("cc" * 28), 2_000_000),)
OTHER_IN = (C.tx_in(bytes.fromhex("bb" * 32), 0, bytes.fromhex("cc" * 28), 2_000_000),)
SPEND_SI = C.spending_script_info(TXID, 0, None)

cases = [
    ("exact single-name mint with designated output spent (source ACCEPT; artifact REJECT: the recorded gap)", mint_ctx(ONE, SPENT), None, UNIT_DATA, "accept", "reject"),  # Currency.hs:86-107
    ("exact two-name mint with designated output spent (source ACCEPT; artifact REJECT: the recorded gap)", mint_ctx(TWO, SPENT), None, UNIT_DATA, "accept", "reject"),  # Currency.hs:73-77
    ("wrong minted amount (source REJECT; artifact REJECT)", mint_ctx(WRONG, SPENT), None, UNIT_DATA, "reject", "reject"),  # Currency.hs:97-99
    ("designated output not spent (source REJECT; artifact REJECT)", mint_ctx(ONE, OTHER_IN), None, UNIT_DATA, "reject", "reject"),  # Currency.hs:103-105
    ("spending purpose (source REJECT; artifact REJECT)", C.script_context(C.tx_info(tx_id=TXID), UNIT_DATA, SPEND_SI), None, UNIT_DATA, "reject", "reject"),  # Currency.hs:109-113
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
