# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-059-charli3-pull-oracle-contracts
#   original: Charli3-Official/charli3-pull-oracle-contracts @ b5e1ecdefc6e3aae324d59898884bcab7d6e0335 : validators/oracle.ak
#   fetched blob sha: 482b509f15b47dbb1931266cd5125ddbacb2d67d (origin: github; bytes fetched at the pinned commit)
#   source sha256: 4fe95cace59ca26e733ada3aa3b5fb5db01efe8c6abb7bef8f6b2425b8985470 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no sidecar; artifact is a fail-closed shell with no entry clauses).
# WIRE SHAPE (verified row-by-row against the fetched original oracle.ak + redeemer.ak/datum.ak sibling cites):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: OracleDatum = AggState | OracleSettings | RewardAccount (datum.ak:55-59, ids 0/1/2)
#   redeemer: OracleRedeemer = OdvAggregate | OdvAggregateMsg | RedeemRewards | ManageSettings | ScaleDown | DismissRewards (redeemer.ak:35-42, ids 0-5)
#   validator core: oracle_manager spend validator (oracle.ak:209-541), else fail @"E2" (oracle.ak:538-540)
# WIRE-DATUM: Constr(tags=1;arity=1) (OracleSettings-shaped) @ datum.ak:55-59 | Constr:0:1 (row 1 AggState datum) @ oracle.ak:399-401 | Constr:5:0 (row 4 malformed datum tag 5) @ oracle.ak:55-59
# WIRE-REDEEMER: Constr(tags=4;arity=0) (ScaleDown); Constr(tags=0;arity=0) (OdvAggregate) @ redeemer.ak:35-42 | Constr:3:1 (row 1) @ oracle.ak:399-401 | Constr:6:0 (row 5 unknown redeemer tag 6) @ oracle.ak:35-42 | Constr:0:1 (row 6) @ oracle.ak:267-268
#   row 1: oracle.ak:399-401 (ManageSettings arm needs OracleSettings datum: AggState datum REJECTS)
#   row 2: oracle.ak:538-540 (minting purpose on spend validator: source REJECT @"E2")
#   row 3: oracle.ak:322-328 (unsigned ScaleDown: node-multisig leg REJECTS)
#   row 4: oracle.ak:55-59 (malformed datum tag 5: decode REJECTS)
#   row 5: oracle.ak:35-42 (unknown redeemer tag 6: dispatch REJECTS)
#   row 6: oracle.ak:267-268 (spending without reference settings datum: settings leg REJECTS)
#!/usr/bin/env python3
"""Battery CU-059-charli3-pull-oracle-contracts (RECORDED-GAP: fail-closed shell).

Oracle: pinned original validators/oracle.ak @ b5e1ecd (fetched 18156
bytes, blob 482b509f...). The oracle_manager spend validator dispatches on
(OracleRedeemer, OracleDatum) pairs (oracle.ak:250-399+): OdvAggregateMsg
needs the aggregation coupling (:251-264), ManageSettings needs the
OracleSettings datum (:399-401), and every arm needs signatures/value
coupling; any other script purpose fails @"E2" (:538-540).

The artifact has no entry clauses (CLG-17(b)): it rejects every
transaction. All rows below are original-shaped inputs the source rejects
for the cited reason and the artifact rejects -- matched rejects (d).
The source's accept arms (e.g. a fully-coupled ScaleDown/OdvAggregate)
are NOT honored by the artifact: no accept row can pass, hence
RECORDED-GAP (rejects every original-shaped input), not PARTIAL.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-059-charli3-pull-oracle-contracts"
TAG = "cu059"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
S1 = bytes.fromhex("11" * 28)
SETTINGS_DATUM = C.Constr(1, (C.i(0),))
AGG_DATUM = C.Constr(0, (C.b(b"x" * 28),))
BAD_DATUM = C.Constr(5, ())
SCALEDOWN = C.Constr(4, ())
ODVAGG = C.Constr(0, (C.i(0),))
BAD_REDEEMER = C.Constr(6, ())
MINT = C.minting_script_info(bytes([5]) * 28)


def spend(datum, redeemer, signers=()):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, S1, 5_000_000)], signatories=list(signers))
    return C.script_context(info, redeemer, C.spending_script_info(TXID, 0, datum))


cases = [
    ("ManageSettings arm with AggState datum (source REJECT)", spend(AGG_DATUM, C.Constr(3, (C.Constr(4, ()),))), AGG_DATUM, C.Constr(3, (C.Constr(4, ()),)), "reject", "reject"),  # oracle.ak:399-401
    ("minting purpose on spend validator (source REJECT E2)", C.script_context(C.tx_info(signatories=[S1]), SCALEDOWN, MINT), SETTINGS_DATUM, SCALEDOWN, "reject", "reject"),  # oracle.ak:538-540
    ("unsigned ScaleDown (source REJECT multisig)", spend(SETTINGS_DATUM, SCALEDOWN), SETTINGS_DATUM, SCALEDOWN, "reject", "reject"),  # oracle.ak:322-328
    ("malformed datum tag 5 (source REJECT decode)", spend(BAD_DATUM, SCALEDOWN), BAD_DATUM, SCALEDOWN, "reject", "reject"),  # datum.ak:55-59
    ("unknown redeemer tag 6 (source REJECT dispatch)", spend(SETTINGS_DATUM, BAD_REDEEMER), SETTINGS_DATUM, BAD_REDEEMER, "reject", "reject"),  # redeemer.ak:35-42
    ("spending without reference settings (source REJECT settings leg)", spend(SETTINGS_DATUM, ODVAGG, [S1]), SETTINGS_DATUM, ODVAGG, "reject", "reject"),  # oracle.ak:267-268
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
