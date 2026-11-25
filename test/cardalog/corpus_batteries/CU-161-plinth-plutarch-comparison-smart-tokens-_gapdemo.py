# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-161-plinth-plutarch-comparison-smart-tokens-
#   original: seungheonoh/plinth-plutarch-comparison @ e21532661107f5d4feb380f9b1dcdf3ddb3b023f : src/SmartTokens/Contracts/ProgrammableLogicBase.hs
#   fetched blob sha: 665c64bc1fd76186644520eb8342f9dd94fd0b59 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 3720864b9d9365504baab5e9c40d5dadb6bd7d03df059811a951343f3a91d6a0 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (stakeCred / protocolParamsCS / directory-node params are
# deployment-applied validator parameters with no locked construct; recorded,
# not relocated).
# NO SOURCE COPY: the repo artifact already checks and compiles (default and -O1)
# to a reject-all validator (tag facts only, no entry clauses). There is nothing
# to rewrite with: no rewarding purpose head, no withdrawals relation, no
# redeemer-payload decode, no reference-input relation and no asset-level value
# relation are attested on the locked surface.
# WIRE SHAPE (verified row-by-row against the fetched original ProgrammableLogicBase.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (both validators take a deployment parameter plus the context: stakeCred, ProgrammableLogicBase.hs:1037-1038; protocolParamsCS, ProgrammableLogicBase.hs:1064-1065)
#   redeemer: PProgrammableLogicGlobalRedeemer decoded from the context redeemer (ProgrammableLogicBase.hs:1078-1079);
#     PTransferAct transferProofs mintProofs = Constr 0 [proofs, proofs] (ProgrammableLogicBase.hs:1089);
#     PSeizeAct directoryNodeIdx inputIdxs outputsStartIdx lengthInputIdxs = Constr 1 [int, proofs, int, int] (ProgrammableLogicBase.hs:1131-1136)
#   script info: rewarding = ScriptInfo constr index 2 (isRewardingScriptInfo, ProgrammableLogicBase.hs:454-455; applied ProgrammableLogicBase.hs:1125)
#   validator core: TransferAct aggregates the credential value, checks directory proofs, the mint fold, the rewarding purpose and output containment (ProgrammableLogicBase.hs:1089-1129); SeizeAct checks the third-party mini-ledger, issuer invocation, node CS, redeemer count and index length (ProgrammableLogicBase.hs:1131-1161)
# WIRE-DATUM: none @ ProgrammableLogicBase.hs:1037-1038
# WIRE-REDEEMER: Constr(tags=0;arity=2) | Constr(tags=1;arity=4) @ ProgrammableLogicBase.hs:1089-1131
#   row 1: ProgrammableLogicBase.hs:1124-1129 (valid TransferAct: source ACCEPTS, artifact REJECTS: the recorded gap)
#   row 2: ProgrammableLogicBase.hs:1148-1161 (valid SeizeAct: source ACCEPTS, artifact REJECTS: the recorded gap)
#   row 3: ProgrammableLogicBase.hs:454-455 (spending purpose, not rewarding: both REJECT)
#   row 4: ProgrammableLogicBase.hs:1156 (SeizeAct issuer logic script not invoked: both REJECT)
#   row 5: ProgrammableLogicBase.hs:1082-1084 (no reference input carries the protocol params: both REJECT)
#!/usr/bin/env python3
"""Gap-demonstration battery CU-161-plinth-plutarch-comparison-smart-tokens- (RECORDED GAP).

Oracle: pinned original src/SmartTokens/Contracts/ProgrammableLogicBase.hs
@ e215326 (fetched 3720864b... bytes, blob 665c64bc...). Rows 1-2 are
source-conditional accepts on the exported global validator: a TransferAct
rewarding context whose directory proofs, value aggregation, mint fold and
output containment all hold (ProgrammableLogicBase.hs:1124-1129), and a
SeizeAct rewarding context whose mini-ledger, issuer invocation, node CS,
redeemer count and index length all hold (:1148-1161). The artifact rejects
both (no entry clauses: tag facts only). Rows 3-5 are matched rejects.

The fed proof/index lists ride opaque: their exact on-chain encoding is
consumed by legs with no locked spelling (directory-node walk, mint-fold
pairing, value aggregation, reference-input params lookup). No rewrite with
existing features exists (no rewarding head, no withdrawals relation, no
redeemer-payload decode, no reference-input relation).
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-161-plinth-plutarch-comparison-smart-tokens-"
TAG = "cu161"
SRC = os.path.join(REPO, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(REPO, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
CRED = bytes.fromhex("c1" * 28)
ISSUER = bytes.fromhex("1e" * 28)
STAKE = bytes.fromhex("5a" * 28)

TRANSFER = C.Constr(0, (C.List((C.b(b"proof-a"),)), C.List((C.b(b"mint-a"),))))
SEIZE = C.Constr(1, (C.i(2), C.List((C.b(b"ix"),)), C.i(0), C.i(1)))
REFIN = C.tx_in(TXID, 1, CRED, 1_000_000)


def wdrl(*creds):
    return C.Map(tuple((C.pubkey_credential(c), C.i(0)) for c in creds))


def ctx(red, withdrawals, reference_inputs=(), purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, CRED, 5_000_000)],
                     reference_inputs=list(reference_inputs),
                     outputs=[C.tx_out(CRED, 2_000_000)],
                     withdrawals=withdrawals)
    si = purpose if purpose is not None else C.rewarding_script_info(STAKE)
    return C.script_context(info, red, si)


SPEND = C.spending_script_info(TXID, 0, None)

cases = [
    ("valid transfer act (source ACCEPT; artifact REJECT: the recorded gap)", ctx(TRANSFER, wdrl(CRED, ISSUER), [REFIN]), None, TRANSFER, "accept", "reject"),  # ProgrammableLogicBase.hs:1124-1129
    ("valid seize act (source ACCEPT; artifact REJECT: the recorded gap)", ctx(SEIZE, wdrl(CRED, ISSUER), [REFIN]), None, SEIZE, "accept", "reject"),  # ProgrammableLogicBase.hs:1148-1161
    ("spending purpose (source REJECT not-rewarding; artifact REJECT)", ctx(TRANSFER, wdrl(CRED, ISSUER), [REFIN], purpose=SPEND), None, TRANSFER, "reject", "reject"),  # ProgrammableLogicBase.hs:454-455
    ("seize act issuer not invoked (source REJECT; artifact REJECT)", ctx(SEIZE, wdrl(CRED), [REFIN]), None, SEIZE, "reject", "reject"),  # ProgrammableLogicBase.hs:1156
    ("missing protocol-params reference input (source REJECT; artifact REJECT)", ctx(TRANSFER, wdrl(CRED, ISSUER)), None, TRANSFER, "reject", "reject"),  # ProgrammableLogicBase.hs:1082-1084
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
