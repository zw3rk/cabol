# PROVENANCE (Wave 3f open-world re-expression; mechanically checked):
#   unit: CU-161-plinth-plutarch-comparison-smart-tokens-
#   original: seungheonoh/plinth-plutarch-comparison @ e21532661107f5d4feb380f9b1dcdf3ddb3b023f : src/SmartTokens/Contracts/ProgrammableLogicBase.hs
#   fetched blob sha: 665c64bc1fd76186644520eb8342f9dd94fd0b59 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 3720864b9d9365504baab5e9c40d5dadb6bd7d03df059811a951343f3a91d6a0 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# ProgrammableLogicBase.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the base validator never reads the datum, ProgrammableLogicBase.hs:1037-1038)
#   redeemer: none (the base validator never reads the redeemer, ProgrammableLogicBase.hs:1037-1038)
# WIRE-DATUM: none @ ProgrammableLogicBase.hs:1037-1038
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ ProgrammableLogicBase.hs:1037-1038
#   row 1: ProgrammableLogicBase.hs:1043-1058
#   row 2: ProgrammableLogicBase.hs:1043-1058
#   row 3: ProgrammableLogicBase.hs:1043-1058
#   row 4: ProgrammableLogicBase.hs:1043-1058
#   row 5: ProgrammableLogicBase.hs:1037-1038
#   row 6: ProgrammableLogicBase.hs:1037-1038
#   row 7: ProgrammableLogicBase.hs:1037-1038
#   row 8: ProgrammableLogicBase.hs:1037-1038
#   row 9: ProgrammableLogicBase.hs:1037-1038
#!/usr/bin/env python3
"""Battery CU-161 programmable-logic base stake check (Wave 3f open-world re-expression, FAITHFUL).

Oracle: pinned original
src/SmartTokens/Contracts/ProgrammableLogicBase.hs @ e2153266. The
base rewarding validator mkProgrammableLogicBase
(ProgrammableLogicBase.hs:1037-1058) accepts iff some withdrawal
entry's credential equals the applied stake credential
(ProgrammableLogicBase.hs:1043-1058). The global validator with its
TransferAct and SeizeAct arms (ProgrammableLogicBase.hs:1064-1161) is
not rendered here. Non-rewarding purposes never invoke the stake
validator.
denominators count honored rows only: acc=2/2 rej=7/7 disclosed=0 rows=9.
"""
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-161-plinth-plutarch-comparison-smart-tokens-"
TAG = "cu161"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

STAKE = bytes([0x4B]) * 28
STRANGER = bytes([0x99]) * 28
UNIT_RDMR = C.Constr(0, ())


def script_cred(h):
    return C.Constr(1, (C.b(h),))


def cbor_cred(h):
    return bytes([0xD8, 0x7A, 0x81, 0x58, 0x1C]) + h


def rctx(wd):
    return C.script_context(C.tx_info(withdrawals=wd), UNIT_RDMR,
                            C.rewarding_script_info())


WDR_S = C.Map(((script_cred(STAKE), C.i(0)),))
WDR_XS = C.Map(((script_cred(STRANGER), C.i(0)), (script_cred(STAKE), C.i(0))))
WDR_X = C.Map(((script_cred(STRANGER), C.i(0)),))
WDR_EMPTY = C.empty_map()

cases = [
    ("acc-stake-first", rctx(WDR_S), None, UNIT_RDMR, "accept", "accept"),  # ProgrammableLogicBase.hs:1043-1058 the first withdrawal entry carries the stake credential
    ("acc-stake-second", rctx(WDR_XS), None, UNIT_RDMR, "accept", "accept"),  # ProgrammableLogicBase.hs:1043-1058 a later withdrawal entry carries the stake credential
    ("rej-stranger-only", rctx(WDR_X), None, UNIT_RDMR, "reject", "reject"),  # ProgrammableLogicBase.hs:1043-1058 no withdrawal entry carries the stake credential
    ("rej-empty-withdrawals", rctx(WDR_EMPTY), None, UNIT_RDMR, "reject", "reject"),  # ProgrammableLogicBase.hs:1043-1058 an empty withdrawals map matches nothing
    ("rej-spending-purpose", C.script_context(C.tx_info(withdrawals=WDR_S), UNIT_RDMR, C.spending_script_info(bytes.fromhex("AA" * 32), 0, None)), None, UNIT_RDMR, "reject", "reject"),  # ProgrammableLogicBase.hs:1037-1038 the base validator is a rewarding validator
    ("rej-minting-purpose", C.script_context(C.tx_info(withdrawals=WDR_S), UNIT_RDMR, C.minting_script_info(STAKE)), None, UNIT_RDMR, "reject", "reject"),  # ProgrammableLogicBase.hs:1037-1038 the base validator is a rewarding validator
    ("rej-certifying-purpose", C.script_context(C.tx_info(withdrawals=WDR_S), UNIT_RDMR, C.certifying_script_info()), None, UNIT_RDMR, "reject", "reject"),  # ProgrammableLogicBase.hs:1037-1038 the base validator is a rewarding validator
    ("rej-voting-purpose", C.script_context(C.tx_info(withdrawals=WDR_S), UNIT_RDMR, C.voting_script_info()), None, UNIT_RDMR, "reject", "reject"),  # ProgrammableLogicBase.hs:1037-1038 the base validator is a rewarding validator
    ("rej-proposing-purpose", C.script_context(C.tx_info(withdrawals=WDR_S), UNIT_RDMR, C.proposing_script_info()), None, UNIT_RDMR, "reject", "reject"),  # ProgrammableLogicBase.hs:1037-1038 the base validator is a rewarding validator
]

if __name__ == "__main__":
    # Script parameters ride in the approved --params JSON sidecar.
    import json as _json
    _sidecar = os.path.join(ART, "cu161.params.json")
    with open(_sidecar, "w") as _f:
        _json.dump({"StakeCred": cbor_cred(STAKE).hex()}, _f)
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
