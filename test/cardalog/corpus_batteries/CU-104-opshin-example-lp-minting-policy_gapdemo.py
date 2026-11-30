# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-104-opshin-example-lp-minting-policy
#   original: OpShin/opshin @ 870817746fecf13ac7d0bdea99ff3f35702c38ae : examples/smart_contracts/lp_minting_policy.py
#   fetched blob sha: 7dd2b790fea3f36b439083aa04f6c66f4cddbd76 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 5747b066be8cfa3b2fa7a42c8ec689a7da60a3130edfa48bf79c2d68559d972d (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: pool_nft_cs: PolicyId is deployment-applied but feeds only
# the gapped value checks; barred from every carrier (identity), so no
# sidecar exists and none is fabricated (CLG-19.3). Battery SRC = repo.
# WIRE SHAPE (verified row-by-row against the fetched original lp_minting_policy.py):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (a minting policy receives no spent datum; no datum class declared)
#   redeemer: none declared (opshin 2-arg minting shape = applied parameter + context; unit fed, disclosed)
#   purpose: Minting(own_symbol); anything else asserts False (lp_minting_policy.py:24-27)
#   accept rule: every minted name under own_symbol is backed by a pool-NFT input (lp_minting_policy.py:29-31)
# WIRE-DATUM: none @ lp_minting_policy.py:20
# WIRE-REDEEMER: unit (no redeemer declared; opshin 2-arg shape) @ lp_minting_policy.py:20-21
#   row 1: lp_minting_policy.py:29-31 (NFT-backed single-token mint: source ACCEPT; artifact REJECT: disclosed)
#   row 2: lp_minting_policy.py:29-31 (two backed names incl. vacuous shape: source ACCEPT; artifact REJECT: disclosed)
#   row 3: lp_minting_policy.py:11-17,31 (mint without pool-NFT input: both REJECT)
#   row 4: lp_minting_policy.py:24-27 (spending purpose: source asserts False; artifact REJECT)
#   row 5: lp_minting_policy.py:29-31 (vacuous empty mint: source ACCEPT; artifact REJECT: disclosed)
#!/usr/bin/env python3
"""Battery CU-104-opshin-example-lp-minting-policy (RECORDED GAP).

Oracle: pinned examples/smart_contracts/lp_minting_policy.py @ 87081774
(fetched 5747b066... bytes). The minting policy (Minting purpose only)
accepts iff every token name minted under its own symbol is backed by a
pool-NFT input carrying pool_nft_cs/pool_nft_tn
(lp_minting_policy.py:5-17,29-31).

The repo artifact is whole-policy reject-all. Pilot "missing" claims
re-verified: the minting_script head EXISTS now, and input/mint
enumeration exist (input_resolved, mint_currency_lookup), but the leg
still needs the pool_nft_cs identity to key the NFT check (barred from
every carrier: FAM-2/CLG-19.3) and universal quantification over minted
names (forall/2 excluded, CLG-15) -- so no honest leg can be added (any
minting shell without the NFT key fails open on unbacked LP mints).
Source-accept rows DISCLOSED.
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
UNIT = "CU-104-opshin-example-lp-minting-policy"
TAG = "cu104"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
OWN = bytes.fromhex("11" * 28)
UNIT_DATA = C.Constr(0, ())


def mint_ctx(mint, inputs=(), purpose=None):
    info = C.tx_info(tx_id=TXID, mint=mint, inputs=list(inputs))
    si = purpose if purpose is not None else C.minting_script_info(OWN)
    return C.script_context(info, UNIT_DATA, si)


ONE = C.mint_value(OWN, b"lp1", 1)
TWO = C.Map(((C.b(OWN), C.Map(((C.b(b"lp1"), C.i(1)), (C.b(b"lp2"), C.i(1))))),))
NFT_IN = C.tx_in(bytes.fromhex("bb" * 32), 0, bytes.fromhex("cc" * 28), 2_000_000)
SPEND_SI = C.spending_script_info(TXID, 0, None)

cases = [
    ("NFT-backed single-token mint (source ACCEPT; artifact REJECT: disclosed)", mint_ctx(ONE, (NFT_IN,)), None, UNIT_DATA, "accept", "reject"),  # lp_minting_policy.py:29-31
    ("two backed names (source ACCEPT; artifact REJECT: disclosed)", mint_ctx(TWO, (NFT_IN,)), None, UNIT_DATA, "accept", "reject"),  # lp_minting_policy.py:30-31
    ("mint without pool-NFT input (both REJECT)", mint_ctx(ONE, ()), None, UNIT_DATA, "reject", "reject"),  # lp_minting_policy.py:11-17,31
    ("spending purpose (source REJECT assert; artifact REJECT)", C.script_context(C.tx_info(tx_id=TXID), UNIT_DATA, SPEND_SI), None, UNIT_DATA, "reject", "reject"),  # lp_minting_policy.py:24-27
    ("vacuous empty mint (source ACCEPT; artifact REJECT: disclosed)", mint_ctx(C.empty_map(), (NFT_IN,)), None, UNIT_DATA, "accept", "reject"),  # lp_minting_policy.py:29-31
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
