# PROVENANCE (Wave 3f open-world re-expression; mechanically checked):
#   unit: CU-160-wsc-programmable-token-proof-of-concept
#   original: input-output-hk/wsc-poc @ 2e815a1c034b33d7e06123fe2422e004d395fd28 : src/programmable-tokens-onchain/lib/SmartTokens/Contracts/ProgrammableLogicBase.hs
#   fetched blob sha: 9d3c252181cded7bf2eb869308a8bd0e958aa285 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 99b225e33aeed730dca64c8eb50c632dd50ba2704fda36bca0d720e08b79f51e (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against the fetched original
# ProgrammableLogicBase.hs; one cite per battery row, file order):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (the base spend validator never reads the datum, ProgrammableLogicBase.hs:793-802)
#   redeemer: ProgrammableLogicBase.hs:786-821 KIND Constr 0 SpendViaGlobal Integer | Constr 1 SpendViaSeize Integer (declared ProgrammableLogicBase.hs:786-791, dispatched ProgrammableLogicBase.hs:811-819)
# WIRE-DATUM: none @ ProgrammableLogicBase.hs:793-802
# WIRE-REDEEMER: Constr(tags=0|1|2;arity=0|1)|int @ ProgrammableLogicBase.hs:786-791
#   row 1: ProgrammableLogicBase.hs:818-821
#   row 2: ProgrammableLogicBase.hs:818-821
#   row 3: ProgrammableLogicBase.hs:818-821
#   row 4: ProgrammableLogicBase.hs:819
#   row 5: ProgrammableLogicBase.hs:818-821
#   row 6: ProgrammableLogicBase.hs:819
#   row 7: ProgrammableLogicBase.hs:811-818
#   row 8: ProgrammableLogicBase.hs:811-819
#   row 9: ProgrammableLogicBase.hs:819
#   row 10: ProgrammableLogicBase.hs:818-821
#   row 11: ProgrammableLogicBase.hs:793-794
#   row 12: ProgrammableLogicBase.hs:793-794
#   row 13: ProgrammableLogicBase.hs:793-794
#!/usr/bin/env python3
"""Battery CU-160 programmable-logic base spend (Wave 3f open-world re-expression, FAITHFUL).

Oracle: pinned original
src/programmable-tokens-onchain/lib/SmartTokens/Contracts/ProgrammableLogicBase.hs
@ 2e815a1c. The base spending validator mkProgrammableLogicBase
(ProgrammableLogicBase.hs:793-821) reads the redeemer tag (SpendViaGlobal
0 / SpendViaSeize 1, ProgrammableLogicBase.hs:786-791, dispatched
ProgrammableLogicBase.hs:811-819) and requires the withdrawal entry at
the witnessed index to carry the claimed arm's credential
(ProgrammableLogicBase.hs:818-821). The global and seize validators
(ProgrammableLogicBase.hs:1283-1446) are not rendered here. Other
purposes never invoke the spend validator.
denominators count honored rows only: acc=3/3 rej=10/10 disclosed=0 rows=13.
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
UNIT = "CU-160-wsc-programmable-token-proof-of-concept"
TAG = "cu160"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)

GLOBAL = bytes([0x61]) * 28
SEIZE = bytes([0x51]) * 28
STRANGER = bytes([0x99]) * 28
TXID = bytes.fromhex("C0" * 32)


def script_cred(h):
    return C.Constr(1, (C.b(h),))


def cbor_cred(h):
    return bytes([0xD8, 0x7A, 0x81, 0x58, 0x1C]) + h


def wdrl(*entries):
    return C.Map(tuple((script_cred(h), C.i(q)) for h, q in entries))


def sctx(wd, redeemer):
    info = C.tx_info(withdrawals=wd)
    return C.script_context(info, redeemer,
                            C.spending_script_info(TXID, 0, None))


GLOBAL0 = C.Constr(0, (C.i(0),))
SEIZE1 = C.Constr(1, (C.i(1),))
GLOBAL1 = C.Constr(0, (C.i(1),))
GLOBAL_NEG = C.Constr(0, (C.i(-1),))
BAD_TAG = C.Constr(2, ())
INT_RDMR = C.i(7)
WDR_G = wdrl((GLOBAL, 0))
WDR_S = wdrl((STRANGER, 0), (SEIZE, 0))
WDR_XG = wdrl((STRANGER, 0), (GLOBAL, 0))
WDR_SOLO_S = wdrl((SEIZE, 0))
WDR_EMPTY = C.empty_map()

cases = [
    ("acc-global-first", sctx(WDR_G, GLOBAL0), None, GLOBAL0, "accept", "accept"),  # ProgrammableLogicBase.hs:818-821 the witnessed entry carries the global credential
    ("acc-seize-second", sctx(WDR_S, SEIZE1), None, SEIZE1, "accept", "accept"),  # ProgrammableLogicBase.hs:818-821 the witnessed entry carries the seize credential
    ("acc-global-second", sctx(WDR_XG, GLOBAL1), None, GLOBAL1, "accept", "accept"),  # ProgrammableLogicBase.hs:818-821 the witness names the second entry
    ("rej-wrong-index", sctx(WDR_G, GLOBAL1), None, GLOBAL1, "reject", "reject"),  # ProgrammableLogicBase.hs:819 the witnessed index holds no entry
    ("rej-wrong-arm", sctx(WDR_SOLO_S, GLOBAL0), None, GLOBAL0, "reject", "reject"),  # ProgrammableLogicBase.hs:818-821 the witnessed credential is the other arm
    ("rej-empty-withdrawals", sctx(WDR_EMPTY, GLOBAL0), None, GLOBAL0, "reject", "reject"),  # ProgrammableLogicBase.hs:819 no withdrawal entry exists
    ("rej-bad-tag", sctx(WDR_G, BAD_TAG), None, BAD_TAG, "reject", "reject"),  # ProgrammableLogicBase.hs:811-818 the redeemer tag is outside 0..1
    ("rej-int-redeemer", sctx(WDR_G, INT_RDMR), None, INT_RDMR, "reject", "reject"),  # ProgrammableLogicBase.hs:811-819 the redeemer is not a constructor
    ("rej-negative-index", sctx(WDR_G, GLOBAL_NEG), None, GLOBAL_NEG, "reject", "reject"),  # ProgrammableLogicBase.hs:819 a negative index witnesses nothing
    ("rej-seize-wrong", sctx(WDR_G, SEIZE1), None, SEIZE1, "reject", "reject"),  # ProgrammableLogicBase.hs:818-821 the witnessed credential is the global arm
    ("rej-minting-purpose", C.script_context(C.tx_info(withdrawals=WDR_G), GLOBAL0, C.minting_script_info(GLOBAL)), None, GLOBAL0, "reject", "reject"),  # ProgrammableLogicBase.hs:793-794 the base validator is a spend validator
    ("rej-rewarding-purpose", C.script_context(C.tx_info(withdrawals=WDR_G), GLOBAL0, C.rewarding_script_info()), None, GLOBAL0, "reject", "reject"),  # ProgrammableLogicBase.hs:793-794 the base validator is a spend validator
    ("rej-certifying-purpose", C.script_context(C.tx_info(withdrawals=WDR_G), GLOBAL0, C.certifying_script_info()), None, GLOBAL0, "reject", "reject"),  # ProgrammableLogicBase.hs:793-794 the base validator is a spend validator
]

if __name__ == "__main__":
    # Script parameters ride in the approved --params JSON sidecar.
    import json as _json
    _sidecar = os.path.join(ART, "cu160.params.json")
    with open(_sidecar, "w") as _f:
        _json.dump({"GlobalCred": cbor_cred(GLOBAL).hex(), "SeizeCred": cbor_cred(SEIZE).hex()}, _f)
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=["--params", _sidecar])
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
