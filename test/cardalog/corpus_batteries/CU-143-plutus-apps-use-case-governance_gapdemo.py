# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-143-plutus-apps-use-case-governance
#   original: IntersectMBO/plutus-apps @ dbafa0ffdc1babcf8e9143ca5a7adde78d021a9a : plutus-use-cases/src/Plutus/Contracts/Governance.hs
#   fetched blob sha: 31cb6f3dbbf7ba653132691c8d5331fdf85af4af (origin: github; bytes fetched at the pinned commit)
#   source sha256: 82638baf1c9ee8df732e1194984577bb4091e48b8b0d57117c169caf53c5626b (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: params baseTokenName/initialHolders/requiredVolumes are
# consumed only inside gapped guards; no datum relocation, no deployment
# relations, no literals fabricated (CLG-19.3). Battery SRC = batch copy
# (rewrite-CU-143-...clog, reported): fail-closed port, 8 loud-empty
# carriers (datum nesting, votes map, continuation writes gapped).
# WIRE SHAPE (verified row-by-row against the fetched original Governance.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: GovState{law, mph, voting} = Constr 0 [bytes, bytes, Maybe] (Governance.hs GovState decl)
#   redeemer: GovInput = MintTokens [TokenName] | ProposeChange Address Proposal | AddVote Address TokenName Bool
#     | FinishVoting | Check = Constr 0..4 (Governance.hs GovInput decl, declaration order)
#   accept rules: MintTokens (mustMintValue + distributions), ProposeChange (ownership + voting opened),
#     AddVote (vote paid + window + record), FinishVoting (aye threshold + law update) (Governance.hs)
# WIRE-DATUM: Constr 0 [bytes, bytes, Maybe] @ Governance.hs GovState
# WIRE-REDEEMER: Constr 0..4 @ Governance.hs GovInput
#   row 1: Governance.hs MintTokens (fresh mint + distributions: source ACCEPT; artifact REJECT: disclosed)
#   row 2: Governance.hs ProposeChange (ownership + opened: source ACCEPT; artifact REJECT: disclosed)
#   row 3: Governance.hs AddVote (closed vote: both REJECT)
#   row 4: Governance.hs FinishVoting (no quorum: both REJECT)
#   row 5: MonetaryPolicies.hs:41-46 (minting half forwards; entry never runs it: both REJECT)
#!/usr/bin/env python3
"""Battery CU-143-plutus-apps-use-case-governance (RECORDED GAP).

Oracle: pinned plutus-use-cases/src/Plutus/Contracts/Governance.hs @
dbafa0ff (fetched 82638baf... bytes). Four spending transitions over the
GovState machine (MintTokens, ProposeChange, AddVote, FinishVoting) plus a
forwarding minting half over the same validator (recorded
MonetaryPolicies.hs:41-46).

The batch rewrite is a fail-closed port (datum record nesting, votes-map
enumeration, continuation writes and identity params have no locked
spelling: probe-cap-datum-map, probe-cap-tx-votes). Source-accept rows
DISCLOSED.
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
UNIT = "CU-143-plutus-apps-use-case-governance"
TAG = "cu143"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

LAW = C.b(b"law-1")
MPH = C.b(bytes.fromhex("22" * 28))
TXID = bytes.fromhex("aa" * 32)
DATUM_OPEN = C.Constr(0, (LAW, MPH, C.nothing()))
MINT_TOKENS = C.Constr(0, (C.List((C.b(b"vtok"),)),))
PROPOSE = C.Constr(1, (C.Constr(0, ()), C.Constr(0, (C.b(b"law-2"), C.b(b"tn"), C.i(9999)))))
ADDVOTE = C.Constr(2, (C.Constr(0, ()), C.b(b"tn"), C.boolean(True)))
FINISH = C.Constr(3, ())


def ctx(datum=DATUM_OPEN, redeemer=MINT_TOKENS, purpose=None):
    info = C.tx_info(tx_id=TXID)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("MintTokens fresh distributions (source ACCEPT; artifact REJECT: disclosed)", ctx(), DATUM_OPEN, MINT_TOKENS, "accept", "reject"),  # Governance.hs MintTokens
    ("ProposeChange ownership opened (source ACCEPT; artifact REJECT: disclosed)", ctx(redeemer=PROPOSE), DATUM_OPEN, PROPOSE, "accept", "reject"),  # Governance.hs ProposeChange
    ("AddVote closed vote (both REJECT)", ctx(redeemer=ADDVOTE), DATUM_OPEN, ADDVOTE, "reject", "reject"),  # Governance.hs AddVote
    ("FinishVoting no quorum (both REJECT)", ctx(redeemer=FINISH), DATUM_OPEN, FINISH, "reject", "reject"),  # Governance.hs FinishVoting
    ("minting half forwarding (both REJECT)", ctx(purpose=MINT), DATUM_OPEN, MINT_TOKENS, "reject", "reject"),  # MonetaryPolicies.hs:41-46
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
