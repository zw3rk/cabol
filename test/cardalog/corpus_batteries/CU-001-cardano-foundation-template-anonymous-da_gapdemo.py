# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-001-cardano-foundation-template-anonymous-da
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : anonymous-data/onchain/aiken/validators/anonymous-data.ak
#   fetched blob sha: d1eeb83398c6327f2880228ddeebf0fa4b265791 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 289036d397f7d63a1898cab86bc39e2599b4067f8f6b612f482ae1bd664acd09 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none carried (policy_id is the validator's own policy id, the
# standard mint argument, not a parameter; no key constants are stated, and
# the template carries no deployment-applied validator parameters).
# WIRE SHAPE (verified row-by-row against the fetched original anonymous-data.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   spend(_datum_opt: Option<Data>, nonce: ByteArray, oref: OutputReference,
#   tx: Transaction) (anonymous-data.ak:43-48); datum is opaque and ignored
#   (anonymous-data.ak:44); the commitment id is recovered from the own-input
#   value, not the redeemer (anonymous-data.ak:51-54); acceptance needs some
#   extra signatory with blake2b_256(concat(pkh, nonce)) == committed_id
#   (anonymous-data.ak:56-59); every other purpose fails (anonymous-data.ak:62-64)
# WIRE-DATUM: none @ anonymous-data.ak:44
# WIRE-REDEEMER: bytes @ anonymous-data.ak:45
#   row 1: anonymous-data.ak:53-54 (ADA-only own input: both REJECT after r34 demote)
#   row 2: anonymous-data.ak:51 (oref matches no input: both REJECT after r34 demote)
#   row 3: anonymous-data.ak:56-59 (no signer reconstructs the blake2b preimage: both REJECT after r34 demote)
#   row 4: anonymous-data.ak:56-59 (no signatories at all: both REJECT)
#   row 5: anonymous-data.ak:62-64 (non-spending purpose: both REJECT)
#!/usr/bin/env python3
"""Gap-demonstration battery CU-001-cardano-foundation-template-anonymous-da (RECORDED GAP).

Oracle: pinned original anonymous-data/onchain/aiken/validators/anonymous-data.ak
@ cbc86fc5 (fetched 289036d3... bytes, blob d1eeb833...). The spend (reveal)
branch (anonymous-data.ak:43-60) recovers the committed id from the asset
name of the only non-ADA token in the spent UTxO (anonymous-data.ak:51-54)
and accepts iff SOME extra signatory pkh satisfies
blake2b_256(concat(pkh, nonce)) == committed_id (anonymous-data.ak:56-59).
The artifact keeps only the expressible conjunct (some extra signatory
exists) and drops the blake2b preimage leg plus the own-input value legs.
Lane 94 r34 DEMOTE to REJECT-ALL (CLG-17(b) fail-closed): the signer-only
subset accepted spends the source rejects on the own-input and nonce
couplings, and neither coupling has a locked spelling (no blake2b/hash
relation, no tx-input/value relations), so the entry predicate has no
clause and every row rejects. Rows 1-5 are matched rejects; zero
over-accepts. Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
"""
import os
import sys
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
sys.path.insert(0, os.path.join(REPO, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(REPO, "_build/install/default/bin/cardalog")
UNIT = "CU-001-cardano-foundation-template-anonymous-da"
TAG = "cu001"
SRC = os.path.join(REPO, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(REPO, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
H = bytes([7]) * 28
SIGNER = bytes([9]) * 28
NONCE = b"nonce-001"
OTHER_NONCE = b"nonce-002"
POLICY = bytes([1]) * 28
MINTING = C.minting_script_info(POLICY)


def ctx(nonce, signers, txid=TXID, index=0, datum=None, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(txid, index, H, 5_000_000)],
                     signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(txid, index, datum)
    return C.script_context(info, C.b(nonce), si)


cases = [
    ("signer present, ADA-only own input (source REJECT; artifact REJECT)", ctx(NONCE, [SIGNER]), None, C.b(NONCE), "reject", "reject"),  # anonymous-data.ak:53-54
    ("signer present, oref matches no input (source REJECT; artifact REJECT)", C.script_context(C.tx_info(inputs=[C.tx_in(TXID, 0, H, 5_000_000)], signatories=[SIGNER]), C.b(NONCE), C.spending_script_info(TXID, 7, None)), None, C.b(NONCE), "reject", "reject"),  # anonymous-data.ak:51
    ("signer present, wrong nonce preimage (source REJECT; artifact REJECT)", ctx(OTHER_NONCE, [SIGNER]), None, C.b(OTHER_NONCE), "reject", "reject"),  # anonymous-data.ak:56-59
    ("no signatories (source REJECT; artifact REJECT)", ctx(NONCE, []), None, C.b(NONCE), "reject", "reject"),  # anonymous-data.ak:56-59
    ("minting purpose (source REJECT; artifact REJECT)", ctx(NONCE, [SIGNER], purpose=MINTING), None, C.b(NONCE), "reject", "reject"),  # anonymous-data.ak:62-64
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, REPO)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
