# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-064-cardano-ambassador-tool-validators
#   original: cardano-foundation/cardano-ambassador-tool @ 77297436704b93ba53887a0284203a4b264e64ad : on-chain/validators/proposal/spend.ak
#   fetched blob sha: 4d1b30df511d642e45e1f13f0b5d6b6aedad7df8 (origin: github; bytes fetched at the pinned commit)
#   source sha256: ca4d7a99de8b90c9f65f2acf550d6bf9f976210bfa80086cf91dc54ef1d22668 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none carried (oracle_nft: PolicyId, spend.ak:7, is
# deployment-time configuration with no locked construct; recorded, not
# relocated; no sidecar, no constant fabricated).
# WIRE SHAPE (verified row-by-row against the fetched original spend.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Option<ProposalDatum> bound unused @ spend.ak:9 (None = no datum;
#   Some carries ProposalDatum, lib/types.ak:102-107, off-surface);
#   redeemer: _ ignored @ spend.ak:10 (unit);
#   validator core: spend handler @ spend.ak:8-13 needs oracle-NFT
#   reference-input lookup @ spend.ak:16-18 AND own-input resolution @
#   spend.ak:19 AND proposal-token identification @ spend.ak:21-22 AND the
#   single-token -1 burn @ spend.ak:23; else arm fails every other purpose
#   @ spend.ak:26-28
# WIRE-DATUM: none @ spend.ak:9
# WIRE-REDEEMER: unit @ spend.ak:10
#   row 1: spend.ak:16-18 (no reference inputs: oracle lookup fails -> REJECT)
#   row 2: spend.ak:16-18 (reference input carries no inline datum: oracle lookup fails -> REJECT)
#   row 3: spend.ak:26-28 (minting purpose hits the else arm: source REJECT @"fail")
#   row 4: spend.ak:16-18 (empty inputs: oracle lookup fails first; find_input @ spend.ak:19 would also fail -> REJECT)
#   row 5: spend.ak:16-18 (non-burn mint: oracle lookup fails first; burn gate @ spend.ak:23 would also fail -> REJECT)
#!/usr/bin/env python3
"""Gap-demonstration battery CU-064-cardano-ambassador-tool-validators (RECORDED GAP).

Oracle: pinned original on-chain/validators/proposal/spend.ak @ 77297436
(fetched ca4d7a99... bytes, blob 4d1b30df...). The proposal spend handler
(spend.ak:8-13) spends a proposal UTxO only when the transaction's
reference inputs carry the oracle-NFT token with an inline OracleDatum
(:16-18), the spent out-ref resolves (:19), the own input carries a token
under the datum's proposal_token policy (:21-22), and the mint field is
solely that token at -1 (:23); every other purpose fails (:26-28).

The artifact has no entry clauses (CLG-17(b)): it rejects every
transaction. All rows below are original-shaped inputs the source rejects
for the cited reason and the artifact rejects -- matched rejects (d).
The fully-coupled source accept (oracle ref-input + resolvable own input
+ proposal-token value + single-token -1 burn) is NOT honored by the
artifact: the reference-input oracle lookup has no locked-surface
relation (CAP-REFINPUTS), so no accept row can pass, hence RECORDED-GAP.
Dual-verdict rows (name, data, datum, redeemer, orig, art).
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
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-064-cardano-ambassador-tool-validators"
TAG = "cu064"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
S1 = bytes.fromhex("11" * 28)
POLICY = bytes.fromhex("9b" * 28)
UNIT_REDEEMER = C.Constr(0, ())
MINT = C.minting_script_info(POLICY)


def spend(inputs, reference_inputs, mint, purpose=None):
    info = C.tx_info(inputs=list(inputs),
                     reference_inputs=list(reference_inputs),
                     mint=mint)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, None)
    return C.script_context(info, UNIT_REDEEMER, si)


FULL_INPUTS = [C.tx_in(TXID, 0, S1, 5_000_000)]
DATUMLESS_REF = [C.tx_in(TXID, 1, S1, 1_000_000)]

cases = [
    ("no reference inputs, oracle lookup fails (source REJECT; artifact REJECT)", spend(FULL_INPUTS, [], C.empty_map()), None, UNIT_REDEEMER, "reject", "reject"),  # spend.ak:16-18
    ("datum-less reference input, oracle lookup fails (source REJECT; artifact REJECT)", spend(FULL_INPUTS, DATUMLESS_REF, C.empty_map()), None, UNIT_REDEEMER, "reject", "reject"),  # spend.ak:16-18
    ("minting purpose hits else arm (source REJECT; artifact REJECT)", spend(FULL_INPUTS, [], C.empty_map(), purpose=MINT), None, UNIT_REDEEMER, "reject", "reject"),  # spend.ak:26-28
    ("empty inputs, oracle lookup fails first (source REJECT; artifact REJECT)", spend([], [], C.empty_map()), None, UNIT_REDEEMER, "reject", "reject"),  # spend.ak:16-18
    ("non-burn mint, oracle lookup fails first (source REJECT; artifact REJECT)", spend(FULL_INPUTS, [], C.mint_value(POLICY, b"t", 5)), None, UNIT_REDEEMER, "reject", "reject"),  # spend.ak:16-18
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
