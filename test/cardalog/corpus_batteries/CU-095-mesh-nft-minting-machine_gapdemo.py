# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-095-mesh-nft-minting-machine
#   original: MeshJS/mesh @ bb18f6138413b74a575ab71928e32afc2dd334dc : packages/mesh-contract/src/plutus-nft/aiken-workspace/validators/plutus_nft.ak
#   fetched blob sha: 3db5250e6d74b1b4a65c62abc37f30d594b62799 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b77aab8e9233eba372a68d4e5d3a9d5624d69fb4429e20b433d9751dbbdf2021 (== SOURCE.md cardalog pin and fetch manifest row)
# WIRE SHAPE (verified row-by-row against the fetched original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (minting policy: no datum slot; the policy reads a foreign input output
#     datum, plutus_nft.ak:24)
#   redeemer: MintPolarity RMint = Constr 0 [] | RBurn = Constr 1 [] (plutus_nft.ak:13-16,
#     declaration order)
#   RMint accept rule: exactly one oracle-policy input (:23) with inline datum (:24)
#     decoding to OracleDatum, asset name = collection ++ " (" ++ dec(count) ++ ")"
#     (:26-30), mint exactly that single token at quantity 1 (:31)
#   RBurn accept rule: every asset quantity under the policy negative
#     (check_policy_only_burn; plutus_nft.ak:34, success_burn tests).
# WIRE-DATUM: none (minting: no datum slot) @ plutus_nft.ak:19
# WIRE-REDEEMER: Constr:0:0 (RMint) | Constr:1:0 (RBurn) @ plutus_nft.ak:13-15
#   row 1: plutus_nft.ak:21-32 (exact one-token RMint: ACCEPT)
#   row 2: plutus_nft.ak:23 (RMint with no oracle input: REJECT)
#   row 3: plutus_nft.ak:34 (policy-scoped pure RBurn: ACCEPT)
#   row 4: plutus_nft.ak:34 (RBurn with a positive mint: REJECT)
#   row 5: plutus_nft.ak:38-40 (spending purpose: else fail -> REJECT)
#!/usr/bin/env python3
"""Battery CU-095-mesh-nft-minting-machine (RECORDED-GAP: reject-all artifact).

Oracle: pinned original plutus_nft.ak @ bb18f613 (fetched b77aab8e... bytes). The minting
policy mints exactly one oracle-authenticated token per RMint (:21-32) and burns policy-wide
per RBurn (:34); any other purpose fails (:38-40). minting_script entry heads compile on this
surface (verified this lane), but the single-oracle-input scan with foreign inline-datum decode,
the collection-name concatenation (no byte-concat on the surface), and the whole-mint-field
exactness have no spelling, so the artifact (CLG-17 rung b) rejects everything: rows 1 and 3
are DISCLOSED source ACCEPTs, rows 2, 4, 5 matched rejects. Dual-verdict rows.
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
UNIT_NAME = "CU-095-mesh-nft-minting-machine"
TAG = "cu095"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT_NAME, UNIT_NAME + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT_NAME)

POL = bytes([9]) * 28
TXID = bytes.fromhex("aa" * 32)
H = bytes.fromhex("11" * 28)
RMINT = C.Constr(0, ())
RBURN = C.Constr(1, ())
NAME = b"C (1)"
def ctx(redeemer, mint=None, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, H, 5_000_000)], mint=mint)
    si = purpose if purpose is not None else C.minting_script_info(POL)
    return C.script_context(info, redeemer, si)


SPEND = C.spending_script_info(TXID, 0, None)
cases = [
    ("exact one-token mint (source ACCEPT; artifact REJECT: disclosed gap)", ctx(RMINT, mint=C.mint_value(POL, NAME, 1)), None, RMINT, "accept", "reject"),  # plutus_nft.ak:21-32
    ("mint with empty mint field (source REJECT; artifact REJECT)", ctx(RMINT), None, RMINT, "reject", "reject"),  # plutus_nft.ak:23-31
    ("policy-scoped pure burn (source ACCEPT; artifact REJECT: disclosed gap)", ctx(RBURN, mint=C.mint_value(POL, NAME, -1)), None, RBURN, "accept", "reject"),  # plutus_nft.ak:34
    ("burn with positive mint (source REJECT; artifact REJECT)", ctx(RBURN, mint=C.mint_value(POL, NAME, 2)), None, RBURN, "reject", "reject"),  # plutus_nft.ak:34
    ("spending purpose (source REJECT else-fail; artifact REJECT)", ctx(RMINT, mint=C.mint_value(POL, NAME, 1), purpose=SPEND), None, RMINT, "reject", "reject"),  # plutus_nft.ak:38-40

]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT_NAME, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT_NAME, cases, arts))
