# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-128-muesliswap-pool-contracts
#   original: MuesliSwapTeam/muesliswap-cardano-pool-contracts @ 19f5418d385f698b5caa758b5dc9804d52e89aed : dex/src/MuesliSwapPools/ConstantProductPool/OnChain.hs
#   fetched blob sha: 7e75df13a033fdd57de10e5fadb4e6e9d9f5d83b (origin: github; bytes fetched at the pinned commit)
#   source sha256: 7879dad21ac9261398fd5c932ed511f07db67eb07037310023e5ad1aadcfcbe7 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none carried (PoolParams five deployment symbols have no call site, CLG-19.3).
# NO SOURCE COPY: the repo artifact already checks and compiles (default and
# -O1) to a reject-all validator (no entry clauses; tag-fact ladder only).
# The pilot's value/mint/output-datum gaps are narrowed by the grown surface
# (tx_output_value, tx_input_value, tx_mint, sum_*, tx_output_datum,
# tx_validity_end all attest now - those claims are FALSE as stated), but the
# license-input positional read with byte-decoded deadline (OnChainUtils.hs:79-97),
# the constant-product fee inequality (needs multiplication/division,
# OnChain.hs:207-224), the redeemer-carried batcher identity (:334-336), and
# the whole batch-order fold (:359-376, :393-698) remain inexpressible: no
# positional input indexing, no int mul/div, no recursion. No rewrite with
# existing features can accept an original-shaped swap.
# WIRE SHAPE (verified row-by-row against the fetched original OnChain.hs + Types.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: PoolDatum (ConstantProductPool/Types.hs, single constructor)
#   redeemer: PoolRedeemer = ApplyPool = Constr 0 | DirectSwap = Constr 1 (Types.hs:42-46, declaration order)
#   validator core: pool-NFT/value custody, no-mint, fee inequality, output-datum equality, license deadline, batcher checks, order-engine fold (OnChain.hs:207-224, :229-238, :341-376)
# WIRE-DATUM: Constr(tags=0;arity=4) @ OnChain.hs:42-48
#   (PoolDatum lives in ConstantProductPool Types; the import names its 4 field accessors)
# WIRE-REDEEMER: Constr(tags=0;arity=0) | Constr(tags=1;arity=0) @ Types.hs:42-46
#   row 1: OnChain.hs:229-238 (ApplyPool, empty context: both REJECT; source-accepting swaps need the license read + fee math: disclosed in docstring)
#   row 2: OnChain.hs:334-336 (DirectSwap, no batcher: both REJECT)
#   row 3: OnChain.hs:388 (minting purpose, empty mint: both REJECT)
#!/usr/bin/env python3
"""Gap-demonstration battery CU-128-muesliswap-pool-contracts (RECORDED GAP).

Oracle: pinned original dex/src/MuesliSwapPools/ConstantProductPool/OnChain.hs
@ 19f5418 (fetched 7879dad2... bytes). The artifact has no entry clauses and
rejects every context. Source-accepting swaps need the positional license
read, the mul/div fee inequality, and the batch-order fold - none attested
(CAP-INPUT-INDEX, CAP-INT-MUL, CAP-FOLD probes refuse). No rewrite with
existing features exists.
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import os as _os
import sys
REPO = _os.path.dirname(_os.path.dirname(_os.path.dirname(
    _os.path.dirname(_os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-128-muesliswap-pool-contracts"
TAG = "cu128"
SRC = os.path.join(REPO, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
DAT = C.Constr(0, (C.i(0), C.i(0), C.i(0), C.i(0)))
APPLY = C.Constr(0, ())
DIRECT = C.Constr(1, ())
MINT = C.minting_script_info(bytes([5]) * 28)


def ctx(redeemer, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, bytes(28), 5_000_000)])
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, DAT)
    return C.script_context(info, redeemer, si)


cases = [
    ("apply-pool empty (source REJECT)", ctx(APPLY), DAT, APPLY, "reject", "reject"),  # OnChain.hs:229-238
    ("direct-swap no batcher (source REJECT)", ctx(DIRECT), DAT, DIRECT, "reject", "reject"),  # OnChain.hs:334-336
    ("minting empty mint (source REJECT)", ctx(APPLY, purpose=MINT), DAT, APPLY, "reject", "reject"),  # OnChain.hs:388
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
