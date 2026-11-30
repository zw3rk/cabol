# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-053-cip-113-programmable-tokens-platform
#   original: cardano-foundation/cip113-programmable-tokens-platform @ e63fa0af433ee39b2069521c2dd7579e1c919f89 : src/substandards/freeze-and-seize/validators/blacklist_mint.ak
#   fetched blob sha: 001e468b387860ad7c776ce3b7ab87ccf039d65d (origin: github; bytes fetched at the pinned commit)
#   source sha256: 77bcafff80d2eac221cd3fe97abc7ff568cb340611f48149bb255b7e0c056327 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no parameters in artifact; artifact is tag-facts-only reject-all).
# WIRE SHAPE (verified against fetched blacklist_mint.ak):
# ENCODER (original type definitions fixing tag/arity/field order): validator blacklist_mint(utxo_ref, manager_pkh), mint handler with redeemer BlacklistRedeemer (blacklist_mint.ak:22); `when redeemer is` arms in file order BlacklistInit (:27) / BlacklistInsert{key} (:37) / BlacklistRemove{key} (:90)
#   Constructor tags follow the sibling types.ak declaration order, which is NOT pinned in this row; tags 0/1/2 below are inferred from the arm order and flagged as inferred.
# WIRE-DATUM: none @ blacklist_mint.ak:22
# WIRE-REDEEMER: Constr(tags=0..2;arity=0..1) @ blacklist_mint.ak:26-90
#   row 1: blacklist_mint.ak:27-35 (BlacklistInit arm: utxo spent + origin node -> source ACCEPT, artifact rejects -> disclosed)
#   row 2: blacklist_mint.ak:37-50 (BlacklistInsert arm: manager-signed valid insert -> source ACCEPT -> disclosed)
#   row 3: blacklist_mint.ak:37-50 (BlacklistInsert arm: unsigned insert -> source REJECT)
#   row 4: blacklist_mint.ak:90-100 (BlacklistRemove arm: unsigned remove -> source REJECT)
#   row 5: blacklist_mint.ak:22 (spending purpose, not mint -> both reject)
#   row 6: blacklist_mint.ak BlacklistRemove arm (wrong merge -> source REJECT)
#!/usr/bin/env python3
"""Battery CU-053-cip-113-programmable-tokens-platform (PARTIAL: tag-facts-only reject-all, disclosed).

Oracle: pinned blacklist_mint.ak @ e63fa0af. The artifact declares only
redeemer tag facts with no entry clause, so every mint rejects;
source-accepted Init/Insert flows are DISCLOSED differences.
"""
import os
import sys
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
REPO = W
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-053-cip-113-programmable-tokens-platform"
TAG = "cu053"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

POLICY = bytes([5]) * 28
MGR = bytes.fromhex("31" * 28)
KEY = bytes.fromhex("41" * 28)
TXID = bytes.fromhex("ee" * 32)
MINTPUR = C.minting_script_info(POLICY)
SPENDPUR = C.spending_script_info(TXID, 0, None)


def mint_ctx(signers, redeemer, mint):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, MGR, 5_000_000)],
                     signatories=list(signers), mint=mint)
    return C.script_context(info, redeemer, MINTPUR)


def spend_ctx(signers, redeemer):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, MGR, 5_000_000)],
                     signatories=list(signers))
    return C.script_context(info, redeemer, SPENDPUR)


INIT = C.Constr(0, ())
INSERT = C.Constr(1, (C.b(KEY),))
REMOVE = C.Constr(2, (C.b(KEY),))

cases = [
    ("manager-signed init one-shot (source ACCEPT)", mint_ctx([MGR], INIT, C.mint_value(POLICY, b"node", 1)), None, INIT, "accept", "reject"),  # blacklist_mint.ak BlacklistInit arm
    ("manager-signed valid insert (source ACCEPT)", mint_ctx([MGR], INSERT, C.mint_value(POLICY, KEY, 1)), None, INSERT, "accept", "reject"),  # blacklist_mint.ak BlacklistInsert arm
    ("unsigned insert (source REJECT)", mint_ctx([], INSERT, C.mint_value(POLICY, KEY, 1)), None, INSERT, "reject", "reject"),  # blacklist_mint.ak manager_signed?
    ("unsigned remove (source REJECT)", mint_ctx([], REMOVE, C.mint_value(POLICY, KEY, -1)), None, REMOVE, "reject", "reject"),  # blacklist_mint.ak manager_signed?
    ("spending purpose (source REJECT else)", spend_ctx([MGR], INIT), None, INIT, "reject", "reject"),  # blacklist_mint.ak else(_)
    ("remove with wrong merge (source REJECT)", mint_ctx([MGR], REMOVE, C.mint_value(POLICY, KEY, -1)), None, REMOVE, "reject", "reject"),  # blacklist_mint.ak checks?
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
