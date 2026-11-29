# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-087-utxo-indexer
#   original: Anastasia-Labs/aiken-design-patterns @ dab059406035ed30a9464211822b1e5520d21cfc : lib/aiken-design-patterns/multi-utxo-indexer.ak
#   fetched blob sha: e3476b9f30b4a964a41a98988bd53109143d22d4 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 1ff97c8c71c4cba2d5c1064d239aca1d473023e7b7846d47082ab5a63c8b7420 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (library module; indices/coercers are caller-supplied,
# no deployment values). Battery SRC = repo.
# WIRE SHAPE (against the fetched original library):
# ENCODER (original type definitions fixing tag/arity/field order): the pinned file is a design-pattern LIBRARY (one_to_one_no_redeemer :18-56,
#   one_to_one_with_redeemer :68-132), not a validator; no on-chain datum/redeemer ABI exists.
#   The artifact shell accepts every well-formed spending-purpose context with any datum.
# WIRE-DATUM: unit | bytes (shell ignores; no source ABI) @ multi-utxo-indexer.ak:18-24
# WIRE-REDEEMER: unit (shell ignores; no source ABI) @ multi-utxo-indexer.ak:18-24
#   row 1: header (spending, unit datum: library decides nothing on-chain, orig=reject; shell ACCEPTS: disclosed weaker)
#   row 2: header (spending, bytes datum: disclosed as row 1)
#   row 3: header (spending, no datum: disclosed as row 1)
#   row 4: header (minting purpose: shell rejects with the purpose head; both REJECT)
#!/usr/bin/env python3
"""Battery CU-087-utxo-indexer (RECORDED GAP: no validator subject).

Oracle: pinned lib/aiken-design-patterns/multi-utxo-indexer.ak @ dab05940
(fetched 1ff97c8c... bytes). The file is a LIBRARY of two index-pairing
helpers (one_to_one_no_redeemer, multi-utxo-indexer.ak:18-56;
one_to_one_with_redeemer, :68-132), not a validator: uninstantiated (no
indices, callbacks or credentials supplied) it decides nothing on-chain,
so every row carries orig=reject as the no-validator baseline
(disclosed in full).

The repo artifact is the accepted one-entry shell (same posture as its
pascard/abas siblings and CU-084/086/089): it accepts every well-formed
spending-purpose context. A bare-accept leg for the helpers' pairing
discipline is unrenderable (positional input/output walks, credential
reads, callbacks: CLG-15), so no rewrite can narrow the shell without
fabricating the caller's parameters.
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
UNIT = "CU-087-utxo-indexer"
TAG = "cu087"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
UNIT_DATA = C.Constr(0, ())


def ctx(datum=UNIT_DATA, purpose=None):
    info = C.tx_info(tx_id=TXID)
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, UNIT_DATA, si)


MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("spending unit datum (library baseline REJECT; shell ACCEPT: disclosed)", ctx(), UNIT_DATA, UNIT_DATA, "reject", "accept"),  # multi-utxo-indexer.ak:7-12
    ("spending bytes datum (disclosed as row 1)", ctx(datum=C.b(b"x" * 28)), C.b(b"x" * 28), UNIT_DATA, "reject", "accept"),  # multi-utxo-indexer.ak:7-12
    ("spending absent datum (disclosed as row 1)", ctx(datum=None), None, UNIT_DATA, "reject", "accept"),  # multi-utxo-indexer.ak:7-12
    ("minting purpose (both REJECT)", ctx(purpose=MINT), UNIT_DATA, UNIT_DATA, "reject", "reject"),  # header: spending shell
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
