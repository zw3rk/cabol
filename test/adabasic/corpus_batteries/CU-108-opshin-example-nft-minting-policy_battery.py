# PROVENANCE (lane 99 r33, mechanically checked):
#   unit: CU-108-opshin-example-nft-minting-policy
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/nft_minting_policy.py
#   fetched blob sha: 7d7821e77c4d9f1ac6cff456ffe2a877f3e62ef7 (origin: github; == ledger original.blob_sha)
#   source sha256: 32b859801c412cd70a4e19650948181233c24be78e51f0e025c3f61383f2e7a3 (== SOURCE.md / .abas header)
# WIRE SHAPE (verified row-by-row against nft_minting_policy.py; one cite per battery row):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (minting policy, no datum; nft_minting_policy.py:9-30)
#   redeemer: nft_minting_policy.py:15-17 KIND TxOutRef = Constr 0 [txid, idx] (initial_spend)
# WIRE-DATUM: none @ nft_minting_policy.py:9-30
# WIRE-REDEEMER: Constr(tags=0|1;arity=2) @ nft_minting_policy.py:17
#   row 1: nft_minting_policy.py:17-30
#   row 2: nft_minting_policy.py:7
#   row 3: nft_minting_policy.py:18-19
#   row 4: nft_minting_policy.py:23
#   row 5: nft_minting_policy.py:18-19
#   row 6: nft_minting_policy.py:18-19
#   row 7: nft_minting_policy.py:24-26
#   row 8: nft_minting_policy.py:28-30
#   row 9: nft_minting_policy.py:6
#   row 10: nft_minting_policy.py:7
#   row 11: nft_minting_policy.py:17
#   row 12: nft_minting_policy.py:15
#!/usr/bin/env python3
"""Battery CU-108 NFT minting policy (Wave 3d-2 open-world re-expression, FAITHFUL).

Oracle: pinned examples/smart_contracts/nft_minting_policy.py @ 87081774.
derive_nft_name (nft_minting_policy.py:5-7) asserts idx < 256 and returns
txid ++ bytes([idx]); the validator (:9-30) takes the own symbol from the
Minting purpose (:12-13, other purposes fail), reads the redeemer as the
initial-spend TxOutRef (:17), and demands exactly one minted name under
the own symbol (:18-19) at quantity one (:23) under the derived name
(:24-26), with the redeemer out-ref spent (:28-30, any()).

The artifact (open-world AdaBasic MINTING validator) derives the name as
R.Id & CONS_BYTE(R.Idx, ByteString("")) under REQUIRE 0 <= Idx < 256,
counts the single own-policy pair, and scans the inputs for the redeemer
out-ref. The policy has no script parameters.

Dual-verdict rows (lane 99 r30 rule G): each row carries the ORIGINAL's
verdict and the ARTIFACT's documented verdict; the harness asserts the
artifact behaves as documented at default and -O1.
"""
import os, subprocess, sys
import os as _os
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib as B
EXE = os.path.join(W, "_build/install/default/bin/adabasic")
UNIT = "CU-108-opshin-example-nft-minting-policy"
TAG = "cu108"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".abas")
ART = os.path.join(REPO, "_build", "adabasic-corpus", UNIT)
os.makedirs(ART, exist_ok=True)
TXID = bytes.fromhex("cc" * 32)
TXID_B = bytes.fromhex("dd" * 32)
POL = bytes([0x05]) * 28
FOREIGN = bytes([0x06]) * 28
OTHER = b"other"
MINT_SI = C.minting_script_info(POL)


def ref(txid, idx):
    return C.Constr(0, (C.b(txid), C.i(idx)))


def derived(txid, idx):
    return txid + bytes([idx])


def mctx(mint, inputs, redeemer, purpose=None):
    info = C.tx_info(inputs=list(inputs), mint=mint)
    si = purpose if purpose is not None else MINT_SI
    return C.script_context(info, redeemer, si)


def inp(txid, idx):
    return C.tx_in(txid, idx, bytes.fromhex("11" * 28), 5_000_000)


def two_name_mint():
    inner_pairs = ((C.b(derived(TXID, 3)), C.i(1)), (C.b(OTHER), C.i(1)))
    return C.Map((((C.b(POL), C.Map(inner_pairs))),))


cases = [
    ("acc-mint-idx-three-spent", mctx(C.mint_value(POL, derived(TXID, 3), 1), [inp(TXID, 3)], ref(TXID, 3)), None, ref(TXID, 3), "accept", "accept"),  # nft_minting_policy.py:17-30 derived name minted once, ref spent
    ("acc-mint-idx-zero-spent", mctx(C.mint_value(POL, derived(TXID_B, 0), 1), [inp(TXID_B, 0), inp(TXID, 9)], ref(TXID_B, 0)), None, ref(TXID_B, 0), "accept", "accept"),  # nft_minting_policy.py:7 idx 0 edge; extra input fine
    ("rej-mint-two-names", mctx(two_name_mint(), [inp(TXID, 3)], ref(TXID, 3)), None, ref(TXID, 3), "reject", "reject"),  # nft_minting_policy.py:19 len(items) == 2 fails
    ("rej-mint-wrong-amount", mctx(C.mint_value(POL, derived(TXID, 3), 2), [inp(TXID, 3)], ref(TXID, 3)), None, ref(TXID, 3), "reject", "reject"),  # nft_minting_policy.py:23 amount == 1 fails
    ("rej-mint-empty", mctx(C.empty_map(), [inp(TXID, 3)], ref(TXID, 3)), None, ref(TXID, 3), "reject", "reject"),  # nft_minting_policy.py:18-19 len(items) == 0 fails
    ("rej-mint-other-policy", mctx(C.mint_value(FOREIGN, derived(TXID, 3), 1), [inp(TXID, 3)], ref(TXID, 3)), None, ref(TXID, 3), "reject", "reject"),  # nft_minting_policy.py:18-19 mint[own] empty
    ("rej-mint-wrong-name", mctx(C.mint_value(POL, OTHER, 1), [inp(TXID, 3)], ref(TXID, 3)), None, ref(TXID, 3), "reject", "reject"),  # nft_minting_policy.py:24-26 derivation equality fails
    ("rej-mint-unspent-ref", mctx(C.mint_value(POL, derived(TXID, 3), 1), [inp(TXID, 9)], ref(TXID, 3)), None, ref(TXID, 3), "reject", "reject"),  # nft_minting_policy.py:28-30 ref not among the inputs
    ("rej-mint-idx-too-large", mctx(C.mint_value(POL, TXID + bytes([3]), 1), [inp(TXID, 256)], ref(TXID, 256)), None, ref(TXID, 256), "reject", "reject"),  # nft_minting_policy.py:6 assert idx < 256 fails
    ("rej-mint-negative-idx", mctx(C.mint_value(POL, b"neg", 1), [inp(TXID, 0)], ref(TXID, -1)), None, ref(TXID, -1), "reject", "reject"),  # nft_minting_policy.py:7 bytes([negative]) fails
    ("rej-redeemer-tag-one", mctx(C.mint_value(POL, derived(TXID, 3), 1), [inp(TXID, 3)], C.Constr(1, (C.b(TXID), C.i(3)))), None, C.Constr(1, (C.b(TXID), C.i(3))), "reject", "reject"),  # nft_minting_policy.py:17 typed TxOutRef decode rejects tag 1
    ("rej-spending-purpose", mctx(C.mint_value(POL, derived(TXID, 3), 1), [inp(TXID, 3)], ref(TXID, 3), purpose=C.spending_script_info(TXID, 0, None)), None, ref(TXID, 3), "reject", "reject"),  # nft_minting_policy.py:15 assert False
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts, prefix=None))
