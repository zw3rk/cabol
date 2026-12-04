# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-164-plinth-plutarch-comparison-vesting-spend
#   original: seungheonoh/plinth-plutarch-comparison @ e21532661107f5d4feb380f9b1dcdf3ddb3b023f : src/Vesting/Contracts/Vesting.hs
#   fetched blob sha: 9deadefccac70c49a6a52f7b79003bb2cf21302f (origin: github; bytes fetched at the pinned commit)
#   source sha256: ed3a77b01cdc1d070c19835a06b3c4b2c4b024f0f4e36b9048bc0a524df038f5 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no validator params). Battery SRC = batch copy
# (rewrite-CU-164-...clog, reported): fail-closed port (datum keys,
# multiply/divide gapped with probes).
# WIRE SHAPE (verified row-by-row against the fetched original Vesting.hs + unit header record):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: four-field VestingDatum (beneficiary PubKeyHash, startTimestamp, duration, amount)
#     = Constr 0 [bytes28, int, int, int] (.clog header:15; Vesting.hs:171-184 datum decode)
#   redeemer: PRelease declaredAmountData = Constr 0 [int] (Vesting.hs:209-210; .clog header:17)
#   accept rule: beneficiary signs && declaredAmount == plinearVesting(start, duration, amount, txEarliestTime)
#     - released && beneAdaOut == declaredAmount + beneAdaIn - fee && contract-output check (Vesting.hs:213-246)
# WIRE-DATUM: Constr 0 [bytes28, int, int, int] @ VestingState.hs:26-31
# WIRE-REDEEMER: Constr 0 [int] @ Vesting.hs:209-210
#   row 1: Vesting.hs:213-246 (mid-schedule release by beneficiary: source ACCEPT; artifact REJECT: disclosed)
#   row 2: Vesting.hs:213-246 (pre-start zero release: source ACCEPT; artifact REJECT: disclosed)
#   row 3: Vesting.hs:213-246 (non-beneficiary signs: both REJECT)
#   row 4: Vesting.hs (minting purpose: not this spending script; both REJECT)
#!/usr/bin/env python3
"""Battery CU-164-plinth-plutarch-comparison-vesting-spend (RECORDED GAP).

Oracle: pinned src/Vesting/Contracts/Vesting.hs @ e2153266 (fetched
ed3a77b0... bytes). A beneficiary release is valid iff the signer is the
beneficiary, the declared amount equals the linear-vesting schedule minus
already-released, the beneficiary outputs cover declared + inputs - fee,
and the contract output continues correctly (Vesting.hs:213-246).

The batch rewrite is a fail-closed port (beneficiary key unreachable from
datum: probe-cap-datum-pkh; schedule math needs mul/div:
probe-cap-int-mul). Source-accept rows DISCLOSED.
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
UNIT = "CU-164-plinth-plutarch-comparison-vesting-spend"
TAG = "cu164"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

BEN = bytes.fromhex("11" * 28)
TXID = bytes.fromhex("aa" * 32)
DATUM = C.Constr(0, (C.b(BEN), C.i(0), C.i(1000), C.i(10000)))
REL5000 = C.Constr(0, (C.i(5000),))
REL0 = C.Constr(0, (C.i(0),))


def ctx(signers, lower, datum=DATUM, redeemer=REL5000, purpose=None):
    info = C.tx_info(signatories=list(signers), tx_id=TXID,
                     validity=C.interval_closed_from(lower))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("mid-schedule beneficiary release (source ACCEPT; artifact REJECT: disclosed)", ctx([BEN], 500), DATUM, REL5000, "accept", "reject"),  # Vesting.hs:213-246
    ("pre-start zero release (source ACCEPT; artifact REJECT: disclosed)", ctx([BEN], 0, redeemer=REL0), DATUM, REL0, "accept", "reject"),  # Vesting.hs:213-246
    ("non-beneficiary signs (both REJECT)", ctx([bytes.fromhex("99" * 28)], 500), DATUM, REL5000, "reject", "reject"),  # Vesting.hs:213-246
    ("minting purpose (both REJECT)", ctx([BEN], 500, purpose=MINT), DATUM, REL5000, "reject", "reject"),  # Vesting.hs
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
