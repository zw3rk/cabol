# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-035-cardano-foundation-template-token-transf
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : token-transfer/onchain/aiken/validators/token-transfer.ak
#   fetched blob sha: 49e21c547ae3dc78023346f00c48d62b0e2f18a3 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b71a7fc67abecf28fdde76e3bb016303797cadb8e51f5cd771a76be5d2683f02 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT (lane 94 r29 ADDENDUM 16, disclosed): the source validator is
# parameterised over (receiver, policy, assetName) (token-transfer.ak:20-25).
# The artifact binds receiver via :- param + the batch sidecar
# (receiver=0xaa*28); the battery's policy is 0x05*28 and name b"tok".
# (policy, assetName) stay source-deployment data, cited per row.
# WIRE SHAPE (verified against fetched token-transfer.ak):
# ENCODER (original type definitions fixing tag/arity/field order): spend(_datum_opt: Option<Data>, _redeemer: Data, utxo, tx) (token-transfer.ak:27-32); datum and redeemer unused.
#   Some branch (asset present): receiver signs + no foreign departures +
#   has_key (token-transfer.ak:40-70); None branch (dust): True (token-transfer.ak:72-75).
# WIRE-DATUM: none @ token-transfer.ak:28
# WIRE-REDEEMER: Constr(tags=0;arity=0) @ token-transfer.ak:29
#   row 1: token-transfer.ak:72-75 (dust, receiver signs -> source ACCEPT; disclosed under-accept, Some-arm dropped r32)
#   row 2: token-transfer.ak:72-75 (dust, stranger signs -> source ACCEPT; disclosed under-accept, no clause r32)
#   row 3: token-transfer.ak:40-70 (asset present, receiver signs, clean outputs -> source ACCEPT; disclosed under-accept, Some-arm dropped r32)
#   row 4: token-transfer.ak:40-70 (asset present, stranger signs -> source REJECT; both reject)
#   row 5: token-transfer.ak:42-62 (asset present, receiver signs, foreign departure -> source REJECT; both reject, leg dropped r32)
#   row 6: token-transfer.ak:77-79 (minting purpose else fail -> both reject)
#!/usr/bin/env python3
"""Battery CU-035-cardano-foundation-template-token-transf (RECORDED-GAP
REJECT-ALL gapdemo: legs dropped fail-closed; entry predicate has no
clause, every row rejects).

Oracle: pinned token-transfer.ak @ cbc86fc5. The r31 receiver-gated
clause is dropped (CU-214 precedent): its anti-batching and target-token
conjuncts are inexpressible (CLG-11/CLG-15) and it accepted a
receiver-signed foreign-departure spend the source rejects. The artifact
rejects every spend; the three source accepts are DISCLOSED
under-accepts and every source reject rejects on both sides.
"""
import os
import sys
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
REPO = W
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-035-cardano-foundation-template-token-transf"
TAG = "cu035"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
SIDECAR = os.path.join(W, "test/cardalog/corpus_batteries", "CU-035-cardano-foundation-template-token-transf.params.json")

RECEIVER = bytes.fromhex("aa" * 28)
STRANGER = bytes.fromhex("99" * 28)
POLICY = bytes([5]) * 28
NAME = b"tok"
TXID = bytes.fromhex("35" * 32)
UNIT_DATA = C.Constr(0, ())
MINT = C.minting_script_info(bytes([6]) * 28)


def tx_in_value(tx_id, index, pkh, value):
    return C.Constr(0, (C.tx_out_ref(tx_id, index),
                        C.Constr(0, (C.ledger_address(pkh), value,
                                     C.Constr(0, ()), C.nothing()))))


def ada_plus(policy, name, qty, lovelace):
    pairs = ((C.b(b""), C.Map(((C.b(b""), C.i(lovelace)),))),
             (C.b(policy), C.Map(((C.b(name), C.i(qty)),))))
    return C.Map(pairs)


def ctx(signers, spent_value, outputs, purpose=None):
    info = C.tx_info(inputs=[tx_in_value(TXID, 0, RECEIVER, spent_value)],
                     outputs=list(outputs), signatories=list(signers))
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, None)
    return C.script_context(info, UNIT_DATA, si)


DUST = C.ada_value(2_000_000)
WITH_ASSET = ada_plus(POLICY, NAME, 1, 2_000_000)
CLEAN_OUT = [C.tx_out(RECEIVER, 2_000_000)]
FOREIGN_OUT = [C.tx_out(STRANGER, 2_000_000),
               C.Constr(0, (C.ledger_address(STRANGER),
                             ada_plus(bytes([9]) * 28, b"evil", 1, 2_000_000),
                             C.Constr(0, ()), C.nothing()))]

cases = [
    ("dust receiver signs (source ACCEPT None branch; disclosed under-accept, Some-arm dropped)", ctx([RECEIVER], DUST, CLEAN_OUT), None, UNIT_DATA, "accept", "reject"),  # token-transfer.ak:72-75
    ("dust stranger signs (source ACCEPT escape hatch; disclosed under-accept, no clause)", ctx([STRANGER], DUST, CLEAN_OUT), None, UNIT_DATA, "accept", "reject"),  # token-transfer.ak:72-75
    ("asset present receiver clean outputs (source ACCEPT; disclosed under-accept, Some-arm dropped)", ctx([RECEIVER], WITH_ASSET, CLEAN_OUT), None, UNIT_DATA, "accept", "reject"),  # token-transfer.ak:40-70
    ("asset present stranger signs (source REJECT)", ctx([STRANGER], WITH_ASSET, CLEAN_OUT), None, UNIT_DATA, "reject", "reject"),  # token-transfer.ak:40-70
    ("asset present foreign departure (source REJECT anti-batch; leg dropped)", ctx([RECEIVER], WITH_ASSET, FOREIGN_OUT), None, UNIT_DATA, "reject", "reject"),  # token-transfer.ak:42-62
    ("minting purpose receiver signs (source REJECT else)", ctx([RECEIVER], WITH_ASSET, CLEAN_OUT, purpose=MINT), None, UNIT_DATA, "reject", "reject"),  # token-transfer.ak:77-79
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W,
                            extra=("--params", SIDECAR))
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
