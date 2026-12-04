# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-108-opshin-example-nft-minting-policy
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/nft_minting_policy.py
#   fetched blob sha: 7d7821e77c4d9f1ac6cff456ffe2a877f3e62ef7 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 32b859801c412cd70a4e19650948181233c24be78e51f0e025c3f61383f2e7a3 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no sidecar; artifact is a fail-closed shell with no entry clauses).
# WIRE SHAPE (verified row-by-row against the fetched original nft_minting_policy.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (minting ScriptInfo carries no datum)
#   redeemer: TxOutRef initial_spend (nft_minting_policy.py:14); TxOutRef = Constr 0 [txid bytes, idx int]
#   validator core: minting policy; own symbol from Minting purpose (nft_minting_policy.py:11-14)
#   accept rule: exactly one minted name, amount 1, name == ref.id ++ [ref.idx],
#     and the ref is spent (:16-30); non-minting purpose fails (:11-14)
# WIRE-DATUM: none (minting) @ nft_minting_policy.py:11-14
# WIRE-REDEEMER: Constr(tags=0;arity=2) (TxOutRef) @ nft_minting_policy.py:14
#   row 1: nft_minting_policy.py:16-19 (two minted names: source REJECT, artifact disclosed-accept-shape REJECT)
#   row 2: nft_minting_policy.py:22-24 (wrong amount 2: source REJECT)
#   row 3: nft_minting_policy.py:24-27 (name mismatch: source REJECT)
#   row 4: nft_minting_policy.py:28-30 (ref not spent: source REJECT)
#   row 5: nft_minting_policy.py:11-14 (spending purpose: source REJECT invalid purpose)
#   row 6: nft_minting_policy.py:16-19 (empty mint map: source REJECT)
#   row 7: nft_minting_policy.py:16-30 (single correct-name mint of 1 with ref spent: source ACCEPTS, artifact REJECTS: the recorded gap)
#!/usr/bin/env python3
"""Battery CU-108-opshin-example-nft-minting-policy (RECORDED-GAP: fail-closed shell).

Oracle: pinned original examples/smart_contracts/nft_minting_policy.py
@ 8708177 (fetched 964 bytes, blob 7d7821e7...). The minting policy takes
the initial-spend TxOutRef as redeemer, derives the NFT name as
ref.id ++ [ref.idx] (:7-9), and accepts iff exactly one name is minted
with amount 1 under the derived name and the ref is spent (:16-30); any
non-minting purpose fails (:11-14).

The artifact has no entry clauses (CLG-17(b)): it rejects every
transaction. Row 7 is the source's accept shape (single correct-name mint
of 1 with the ref spent, :16-30): the source accepts it and the artifact
rejects it -- the recorded gap (rejects every original-shaped input),
not PARTIAL. Rows 1-6 are matched rejects (d).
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
UNIT = "CU-108-opshin-example-nft-minting-policy"
TAG = "cu108"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

POLICY = bytes([5]) * 28
TXID = bytes.fromhex("aa" * 32)
REF = C.Constr(0, (C.b(TXID), C.i(0)))
GOOD_NAME = TXID + bytes([0])
MINT1 = C.mint_value(POLICY, GOOD_NAME, 1)


def mint_ctx(mint, redeemer=REF, inputs=(), purpose=None):
    info = C.tx_info(inputs=list(inputs), mint=mint)
    si = purpose if purpose is not None else C.minting_script_info(POLICY)
    return C.script_context(info, redeemer, si)


SPENT = (C.tx_in(TXID, 0, bytes.fromhex("11" * 28), 5_000_000),)
OTHER_IN = (C.tx_in(bytes.fromhex("bb" * 32), 0, bytes.fromhex("11" * 28), 5_000_000),)
MINT2NAMES = C.Map(((C.b(POLICY), C.Map(((C.b(GOOD_NAME), C.i(1)), (C.b(b"other"), C.i(1))))),))
MINT2 = C.mint_value(POLICY, GOOD_NAME, 2)
MINTWRONG = C.mint_value(POLICY, b"wrong-name", 1)

cases = [
    ("two minted names (source REJECT)", mint_ctx(MINT2NAMES, inputs=SPENT), None, REF, "reject", "reject"),  # nft_minting_policy.py:16-19
    ("wrong amount 2 (source REJECT)", mint_ctx(MINT2, inputs=SPENT), None, REF, "reject", "reject"),  # nft_minting_policy.py:22-24
    ("name mismatch (source REJECT)", mint_ctx(MINTWRONG, inputs=SPENT), None, REF, "reject", "reject"),  # nft_minting_policy.py:24-27
    ("ref not spent (source REJECT)", mint_ctx(MINT1, inputs=OTHER_IN), None, REF, "reject", "reject"),  # nft_minting_policy.py:28-30
    ("spending purpose (source REJECT invalid purpose)", mint_ctx(MINT1, inputs=SPENT, purpose=C.spending_script_info(TXID, 0, None)), None, REF, "reject", "reject"),  # nft_minting_policy.py:11-14
    ("empty mint (source REJECT)", mint_ctx(C.empty_map(), inputs=SPENT), None, REF, "reject", "reject"),  # nft_minting_policy.py:16-19
    ("single correct-name mint of 1 with ref spent (source ACCEPT; artifact REJECT: the recorded gap)", mint_ctx(MINT1, inputs=SPENT), None, REF, "accept", "reject"),  # nft_minting_policy.py:16-30
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
