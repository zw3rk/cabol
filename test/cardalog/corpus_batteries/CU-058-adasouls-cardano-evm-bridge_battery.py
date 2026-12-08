# PROVENANCE (w3c-cardalog corpus sweep, Wave 3c-3):
#   unit: CU-058-adasouls-cardano-evm-bridge
#   original: AdaSouls/cardano-evm-bridge @ ade81ee7a9215f7aa09b32a56c8e934ff16eed98 : validators/bridge.ak
#   fetched blob sha: 6678106b5f64949662673fc13d14bffd79d92d73 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 866dd6153829c1b608ca96b30268579107555d754fcca2f6563b2362fdea0d80 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no validator parameters; the owner rides the spent datum).
# SOURCE COPY: repo artifact (open-world re-expression: strict BridgeDatum
# and SpendRedeemer casts; redeemer provided_owner_hash == datum owner;
# owner among the extra signatories).
# WIRE SHAPE (verified row-by-row against the fetched original bridge.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Option<BridgeDatum>; expect Some(BridgeDatum { owner }) = Constr 0 [owner] @ bridge.ak:13
#   redeemer: SpendRedeemer { provided_owner_hash } = Constr 0 [provided_owner_hash] @ bridge.ak:14
#   validator core (bridge.ak:7-21): provided_owner_hash == owner && must_be_signed_by(owner) @ bridge.ak:17-20;
#     must_be_signed_by = list.has(extra_signatories, vk) @ bridge.ak:28-30;
#     else(_) -> fail @ bridge.ak:23-25
#   The record bodies are imported from bridge/types (bridge.ak:3) and are
#     not part of the pinned file; the destructuring patterns (:13-14) name
#     each field, one each, so the single-field Constr 0 shape is fixed.
# WIRE-DATUM: Constr(tags=0;arity=1) @ bridge.ak:13 | none @ bridge.ak:13
# WIRE-REDEEMER: Constr(tags=0;arity=1) @ bridge.ak:14
#   row 1: bridge.ak:13-20 (owner signs, redeemer restates owner: both ACCEPT)
#   row 2: bridge.ak:17,20 (stranger signs, redeemer restates owner: both REJECT)
#   row 3: bridge.ak:17,20 (no signatories: both REJECT)
#   row 4: bridge.ak:20 (owner signs, redeemer carries another hash: both REJECT)
#   row 5: bridge.ak:20 (stranger signs and is restated in the redeemer, datum owner unsigned: both REJECT)
#   row 6: bridge.ak:13 (datum absent: both REJECT)
#   row 7: bridge.ak:23-25 (minting purpose: both REJECT)
#   row 8: bridge.ak:23-25 (rewarding purpose: both REJECT)
#   row 9: bridge.ak:17,28-30 (owner among several signatories, redeemer restates owner: both ACCEPT)
#!/usr/bin/env python3
"""Battery CU-058-adasouls-cardano-evm-bridge (FAITHFUL expected).

Oracle: pinned original validators/bridge.ak @ ade81ee7 (blob 6678106b...).
The spend handler (:7-21) accepts iff the datum is Some(BridgeDatum{owner})
(:13), the redeemer's provided_owner_hash equals owner, and owner is among
extra_signatories (:17, :20, :28-30). Every other purpose fails (:23-25).
Dual-verdict rows (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-058-adasouls-cardano-evm-bridge"
TAG = "cu058"
SRC = os.path.join(REPO, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(REPO, "_build", "cardalog-corpus", UNIT)

OWNER = bytes.fromhex("58" * 28)
OTHER = bytes.fromhex("59" * 28)
STRANGER = bytes.fromhex("5a" * 28)
TXID = bytes.fromhex("aa" * 32)

DAT = C.Constr(0, (C.b(OWNER),))
RED_OWN = C.Constr(0, (C.b(OWNER),))
RED_OTHER = C.Constr(0, (C.b(OTHER),))
RED_STR = C.Constr(0, (C.b(STRANGER),))
MINT = C.minting_script_info(bytes([5]) * 28)
REWARD = C.rewarding_script_info()


def ctx(signers, redeemer, datum=DAT, purpose=None):
    info = C.tx_info(signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, redeemer, si)


cases = [
    ("owner signs, redeemer restates owner (source ACCEPT; artifact ACCEPT)", ctx([OWNER], RED_OWN), DAT, RED_OWN, "accept", "accept"),  # bridge.ak:13-20
    ("stranger signs, redeemer restates owner (source REJECT; artifact REJECT)", ctx([STRANGER], RED_OWN), DAT, RED_OWN, "reject", "reject"),  # bridge.ak:17,20
    ("no signatories (source REJECT; artifact REJECT)", ctx([], RED_OWN), DAT, RED_OWN, "reject", "reject"),  # bridge.ak:17,20
    ("owner signs, redeemer carries other hash (source REJECT; artifact REJECT)", ctx([OWNER], RED_OTHER), DAT, RED_OTHER, "reject", "reject"),  # bridge.ak:20
    ("stranger signs and is restated, owner unsigned (source REJECT; artifact REJECT)", ctx([STRANGER], RED_STR), DAT, RED_STR, "reject", "reject"),  # bridge.ak:20
    ("datum absent (source REJECT; artifact REJECT)", ctx([OWNER], RED_OWN, datum=None), None, RED_OWN, "reject", "reject"),  # bridge.ak:13
    ("minting purpose (source REJECT; artifact REJECT)", ctx([OWNER], RED_OWN, purpose=MINT), DAT, RED_OWN, "reject", "reject"),  # bridge.ak:23-25
    ("rewarding purpose (source REJECT; artifact REJECT)", ctx([OWNER], RED_OWN, purpose=REWARD), DAT, RED_OWN, "reject", "reject"),  # bridge.ak:23-25
    ("owner among several signatories (source ACCEPT; artifact ACCEPT)", ctx([STRANGER, OWNER, OTHER], RED_OWN), DAT, RED_OWN, "accept", "accept"),  # bridge.ak:17,28-30
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
