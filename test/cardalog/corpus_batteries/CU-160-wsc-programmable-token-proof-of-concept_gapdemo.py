# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-160-wsc-programmable-token-proof-of-concept
#   original: input-output-hk/wsc-poc @ 2e815a1c034b33d7e06123fe2422e004d395fd28 : src/programmable-tokens-onchain/lib/SmartTokens/Contracts/ProgrammableLogicBase.hs
#   fetched blob sha: 9d3c252181cded7bf2eb869308a8bd0e958aa285 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 99b225e33aeed730dca64c8eb50c632dd50ba2704fda36bca0d720e08b79f51e (== SOURCE.md cardalog pin and fetch manifest row)
# WIRE SHAPE (verified row-by-row against the fetched original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: unconstrained by the rendered base spend (the mini-ledger UTxO datum is not
#     read; fed unit, disclosed)
#   redeemer: BaseSpendRedeemer SpendViaGlobal = Constr 0 [index] | SpendViaSeize =
#     Constr 1 [index] (frozen indexed order, ProgrammableLogicBase.hs:791)
#   base-spend accept rule: the withdrawal entry at the redeemer-witnessed index carries the
#     claimed global or seize stake credential (ProgrammableLogicBase.hs:818-821).
# WIRE-DATUM: Constr:0:0 (unit; base spend reads no datum, disclosed) @ ProgrammableLogicBase.hs:793-794
# WIRE-REDEEMER: Constr:0:1 (SpendViaGlobal) | Constr:1:1 (SpendViaSeize) @ ProgrammableLogicBase.hs:786-792 | Constr:5:1 (row 4 unknown tag) @ ProgrammableLogicBase.hs:791
#   row 1: ProgrammableLogicBase.hs:818-821 (global credential delegation: ACCEPT)
#   row 2: ProgrammableLogicBase.hs:818-821 (seize credential delegation: ACCEPT)
#   row 3: ProgrammableLogicBase.hs:818-821 (unclaimed credential: REJECT)
#   row 4: ProgrammableLogicBase.hs:791 (unknown redeemer tag: REJECT)
#   row 5: ProgrammableLogicBase.hs:1374 (rewarding purpose: not the base spend -> REJECT)
#!/usr/bin/env python3
"""Battery CU-160-wsc-programmable-token-proof-of-concept (RECORDED-GAP: reject-all).

Oracle: pinned original ProgrammableLogicBase.hs @ 2e815a1c (fetched 99b2252e... bytes,
106636 bytes). The base spend accepts exactly when the withdrawal entry at the
redeemer-witnessed index carries the claimed global/seize credential (:818-821). The
redeemer payload positional indexing, the TxInfo withdrawals field, and the per-input/output
pairing walks have no spelling (variable-position rewarding heads compile but cannot reach
the state-carried credentials), so the artifact (CLG-17 rung b) rejects everything: rows 1-2
are DISCLOSED source ACCEPTs, rows 3-5 matched rejects. Dual-verdict rows.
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
UNIT_NAME = "CU-160-wsc-programmable-token-proof-of-concept"
TAG = "cu160"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT_NAME, UNIT_NAME + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT_NAME)

TXID = bytes.fromhex("aa" * 32)
H = bytes.fromhex("11" * 28)
VOID = C.Constr(0, ())
def ctx(redeemer, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, H, 5_000_000)], signatories=[H])
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, VOID)
    return C.script_context(info, redeemer, si)


REWARD = C.rewarding_script_info(H)
cases = [
    ("global delegation (source ACCEPT; artifact REJECT: disclosed gap)", ctx(C.Constr(0, (C.i(2),))), VOID, C.Constr(0, (C.i(2),)), "accept", "reject"),  # ProgrammableLogicBase.hs:818-821
    ("seize delegation (source ACCEPT; artifact REJECT: disclosed gap)", ctx(C.Constr(1, (C.i(5),))), VOID, C.Constr(1, (C.i(5),)), "accept", "reject"),  # ProgrammableLogicBase.hs:818-821
    ("unclaimed credential (source REJECT; artifact REJECT)", ctx(C.Constr(0, (C.i(99),))), VOID, C.Constr(0, (C.i(99),)), "reject", "reject"),  # ProgrammableLogicBase.hs:818-821
    ("unknown redeemer tag (source REJECT; artifact REJECT)", ctx(C.Constr(5, (C.i(0),))), VOID, C.Constr(5, (C.i(0),)), "reject", "reject"),  # ProgrammableLogicBase.hs:791
    ("rewarding purpose (source REJECT not-base-spend; artifact REJECT)", ctx(C.Constr(0, (C.i(2),)), purpose=REWARD), VOID, C.Constr(0, (C.i(2),)), "reject", "reject"),  # ProgrammableLogicBase.hs:1374

]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT_NAME, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT_NAME, cases, arts))
