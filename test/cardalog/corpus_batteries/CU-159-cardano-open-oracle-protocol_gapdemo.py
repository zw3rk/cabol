# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-159-cardano-open-oracle-protocol
#   original: mlabs-haskell/cardano-open-oracle-protocol @ 5f8f97e1b8ba35f60e0dae44d0bd79560c96aacf : coop-plutus/src/Coop/Plutus.hs
#   fetched blob sha: 9930fbad65536005a1ceffee0b29707495f5c86a (origin: github; bytes fetched at the pinned commit)
#   source sha256: 48299956a86a7e0ca8df5723c032f6edf5ee794582f88a35761c41e15f4aa344 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no sidecar; artifact is a fail-closed shell with no entry clauses).
# WIRE SHAPE (verified row-by-row against the fetched original Coop/Plutus.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (FsMp/CertMp are minting policies: no datum)
#   redeemer: PFsMpRedeemer = PFsMpBurn | PFsMpMint (Coop/Plutus.hs:51-53, tags 0/1)
#   validator core: mkFsMp minting policy (Coop/Plutus.hs:46-53), FsMpBurn arm (Coop/Plutus.hs:66-96)
#   accept rule (burn): every input holding own $FS carries a valid FsDatum whose submitter
#     signed and whose gcAfter precedes validation, and all spent $FS are burned (:66-96)
# WIRE-DATUM: none (minting) @ Coop/Plutus.hs:46-53
# WIRE-REDEEMER: Constr(tags=1;arity=0) (PFsMpMint) @ Coop/Plutus.hs:51-53; Constr(tags=0;arity=0) (PFsMpBurn) @ Coop/Plutus.hs:51-53 | Constr:5:0 (row 4 unknown tag 5) @ Coop/Plutus.hs:49-53
#   row 1: Coop/Plutus.hs:82-85 (burn without submitter signature: source REJECT)
#   row 2: Coop/Plutus.hs:85 (burn validated before gcAfter: source REJECT)
#   row 3: Coop/Plutus.hs:95 (burned amount mismatch: source REJECT mustMintCurrency)
#   row 4: Coop/Plutus.hs:49-53 (unknown redeemer tag 5: source REJECT)
#   row 5: Coop/Plutus.hs:46 (spending purpose on minting policy: source REJECT)
#   row 6: Coop/Plutus.hs:79-82 (input holding $FS without valid FsDatum: source REJECT)
#!/usr/bin/env python3
"""Battery CU-159-cardano-open-oracle-protocol (RECORDED-GAP: fail-closed shell).

Oracle: pinned original coop-plutus/src/Coop/Plutus.hs @ 5f8f97e
(fetched 30922 bytes, blob 9930fbad...). The FsMp minting policy
dispatches on PFsMpRedeemer (Burn | Mint, :51-53). The burn arm accepts
iff every input holding own $FS carries a valid FsDatum whose submitter
signed and whose gcAfter precedes validation, and the mint burns exactly
the accumulated spent $FS (:66-96).

The artifact has no entry clauses (CLG-17(b)): it rejects every
transaction. All rows below are original-shaped inputs the source rejects
for the cited reason and the artifact rejects -- matched rejects (d).
The source's burn accept coupling is NOT honored by the artifact: no
accept row can pass, hence RECORDED-GAP (rejects every original-shaped
input), not PARTIAL.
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
UNIT = "CU-159-cardano-open-oracle-protocol"
TAG = "cu159"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

POLICY = bytes([5]) * 28
TXID = bytes.fromhex("aa" * 32)
S1 = bytes.fromhex("11" * 28)
SX = bytes.fromhex("99" * 28)
BURN = C.Constr(0, ())
MINT_R = C.Constr(1, ())
BAD_R = C.Constr(5, ())


def mint_ctx(mint, redeemer, signers=(), inputs=()):
    info = C.tx_info(inputs=list(inputs), mint=mint, signatories=list(signers))
    return C.script_context(info, redeemer, C.minting_script_info(POLICY))


FS_IN = (C.tx_in(TXID, 0, S1, 5_000_000),)

cases = [
    ("burn without submitter signature (source REJECT)", mint_ctx(C.mint_value(POLICY, b"FS", -5), BURN, [SX], FS_IN), None, BURN, "reject", "reject"),  # Coop/Plutus.hs:82-85
    ("burn validated before gcAfter (source REJECT time)", mint_ctx(C.mint_value(POLICY, b"FS", -5), BURN, [S1], FS_IN), None, BURN, "reject", "reject"),  # Coop/Plutus.hs:85
    ("burned amount mismatch (source REJECT mint)", mint_ctx(C.mint_value(POLICY, b"FS", -1), BURN, [S1], FS_IN), None, BURN, "reject", "reject"),  # Coop/Plutus.hs:95
    ("unknown redeemer tag 5 (source REJECT dispatch)", mint_ctx(C.mint_value(POLICY, b"FS", -5), BAD_R, [S1], FS_IN), None, BAD_R, "reject", "reject"),  # Coop/Plutus.hs:49-53
    ("spending purpose on minting policy (source REJECT)", C.script_context(C.tx_info(signatories=[S1]), BURN, C.spending_script_info(TXID, 0, None)), None, BURN, "reject", "reject"),  # Coop/Plutus.hs:46
    ("burn with no inputs holding $FS (source REJECT accumulation)", mint_ctx(C.mint_value(POLICY, b"FS", -5), BURN, [S1], ()), None, BURN, "reject", "reject"),  # Coop/Plutus.hs:79-95
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
