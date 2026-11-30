# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-052-cip-113-programmable-tokens-core
#   original: cardano-foundation/cip113-programmable-tokens @ 9db7e0629a1509cc9d41d069f0ef0ed251601173 : validators/issuance_mint.ak
#   fetched blob sha: 7d3297e80bc0375355d5dc7a1de0354501316bc2 (origin: github; bytes fetched at the pinned commit)
#   source sha256: eb9a07bafcdcd004fae48f8146981b799c95af083b5f4002606f37c62b0e982b (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none carried (minting_logic_cred, registry_node_cs, own
# policy hash and delegate credentials are deployment-applied validator
# parameters with no locked construct; recorded, not relocated).
# NO SOURCE COPY: the repo artifact already checks and compiles (default and -O1)
# to a reject-all validator (tag facts only, no entry clauses). There is nothing
# to rewrite with: no withdrawals relation, no reference-input relation, no
# output-datum reads and no value-algebra relation are attested on the
# locked surface.
# WIRE SHAPE (verified row-by-row against the fetched original issuance_mint.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: none (minting policy takes no datum; issuance_mint.ak:45-51)
#   redeemer: MintingRegistryProof (types.ak:115-117);
#     OutputIndex{index} = Constr 1 [index] (issuance_mint.ak:88-105);
#     RefInput{index} = Constr 0 [index] (issuance_mint.ak:107-124)
#   validator core: accept iff the withdrawal proof (issuance_mint.ak:45-51,
#   128-135) AND the selected custody mode both hold: OutputIndex needs the
#   registry node as an OUTPUT at index with an inline RegistryNode datum
#   (:88-105, 178-198) then local custody; RefInput needs the node as a
#   REFERENCE input at index (:107-124) then a delegate cover (:343-350) or
#   local custody; local custody no_escape (:157-176); any other purpose
#   fails (:138-140)
# WIRE-DATUM: none @ issuance_mint.ak:45-51
# WIRE-REDEEMER: Constr(tags=0;arity=1) | Constr(tags=1;arity=1) @ types.ak:115-117
#   row 1: issuance_mint.ak:88-105,128-135 (valid OutputIndex custody: source ACCEPTS, artifact REJECTS: the recorded gap)
#   row 2: issuance_mint.ak:107-124,343-350 (valid RefInput custody with delegate cover: source ACCEPTS, artifact REJECTS: the recorded gap)
#   row 3: issuance_mint.ak:45-51 (no withdrawal carries the minting-logic proof: both REJECT)
#   row 4: issuance_mint.ak:138-140 (spending purpose, not minting: both REJECT)
#   row 5: issuance_mint.ak:157-176 (no_escape violation, own_policy leaks: both REJECT)
#!/usr/bin/env python3
"""Gap-demonstration battery CU-052-cip-113-programmable-tokens-core (RECORDED GAP).

Oracle: pinned original validators/issuance_mint.ak @ 9db7e062 (fetched
eb9a07ba... bytes). Rows 1-2 are source-conditional accepts on the exported
issuance minting policy: an OutputIndex custody proof whose withdrawal proof,
registry-node output placement and no_escape containment all hold
(issuance_mint.ak:88-105,128-135), and a RefInput custody proof whose node
reference placement and delegate cover hold (:107-124,343-350). The artifact
rejects both (no entry clauses: tag facts only). Rows 3-5 are matched rejects.

No rewrite with existing features exists (no withdrawals relation, no
reference-input relation, no output-datum reads, no value algebra).
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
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
UNIT = "CU-052-cip-113-programmable-tokens-core"
TAG = "cu052"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
LOGIC = bytes.fromhex("10" * 28)
NODE = bytes.fromhex("0d" * 28)
POLICY = bytes.fromhex("9b" * 28)

OUTPUT_INDEX = C.Constr(1, (C.i(2),))
REF_INPUT = C.Constr(0, (C.i(1),))
MINT = C.minting_script_info(POLICY)


def wdrl(*creds):
    return C.Map(tuple((C.pubkey_credential(c), C.i(0)) for c in creds))


NODE_OUT = C.tx_out(NODE, 2_000_000)
LEAK_OUT = C.tx_out(NODE, 2_000_000)
REFIN = C.tx_in(TXID, 1, NODE, 1_000_000)


def ctx(red, withdrawals, reference_inputs=(), outputs=(NODE_OUT,),
        purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, NODE, 5_000_000)],
                     reference_inputs=list(reference_inputs),
                     outputs=list(outputs),
                     withdrawals=withdrawals,
                     mint=C.mint_value(POLICY, b"own", 1))
    si = purpose if purpose is not None else MINT
    return C.script_context(info, red, si)


SPEND = C.spending_script_info(TXID, 0, None)

cases = [
    ("valid OutputIndex custody (source ACCEPT; artifact REJECT: the recorded gap)", ctx(OUTPUT_INDEX, wdrl(LOGIC)), None, OUTPUT_INDEX, "accept", "reject"),  # issuance_mint.ak:88-105,128-135
    ("valid RefInput custody with delegate cover (source ACCEPT; artifact REJECT: the recorded gap)", ctx(REF_INPUT, wdrl(LOGIC), [REFIN]), None, REF_INPUT, "accept", "reject"),  # issuance_mint.ak:107-124,343-350
    ("no withdrawal proof (source REJECT; artifact REJECT)", ctx(OUTPUT_INDEX, None), None, OUTPUT_INDEX, "reject", "reject"),  # issuance_mint.ak:45-51
    ("spending purpose (source REJECT; artifact REJECT)", ctx(OUTPUT_INDEX, wdrl(LOGIC), purpose=SPEND), None, OUTPUT_INDEX, "reject", "reject"),  # issuance_mint.ak:138-140
    ("no_escape violation (source REJECT; artifact REJECT)", ctx(OUTPUT_INDEX, wdrl(LOGIC), outputs=(LEAK_OUT,)), None, OUTPUT_INDEX, "reject", "reject"),  # issuance_mint.ak:157-176
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
