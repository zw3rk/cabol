# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-130-spectrum-finance-cardano-dex
#   original: spectrum-finance/cardano-dex-contracts @ c25c8ab7daf52871d29efd00d3dac236cc9d6a36 : cardano-dex-contracts-onchain/ErgoDex/PContracts/PPool.hs
#   fetched blob sha: e1aa7f50b9d544acec58b613e1d9dff04423d860 (origin: github; bytes fetched at the pinned commit)
#   source sha256: d938ba79bff5c4fde578b48f73fbaf72f66757b85ead18d7ff69064b28a63391 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (no sidecar; artifact is a fail-closed shell with no entry clauses).
# WIRE SHAPE (verified row-by-row against the fetched original PPool.hs):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: PoolState record (PPool.hs:106-...): PlutusTypeData Constr 0 record
#   redeemer: PoolRedeemer = Constr 0 [action, selfIx] (PPool.hs:91-105); action dispatch (PPool.hs:85-88)
#   validator core: poolValidatorT (PPool.hs:186-187): self/successor input-output coupling (:222-261)
#   accept rule: successor output preserves datum/address/value coupling per action (:235-261);
#     malformed shapes fail (PlutusTypeData decode)
# WIRE-DATUM: Constr(tags=0;arity=2) (PoolState-shaped) @ PPool.hs:106 | Constr:3:0 (row 3 malformed self datum) @ PPool.hs:235-236
# WIRE-REDEEMER: Constr(tags=0;arity=2) (PoolRedeemer action+selfIx) @ PPool.hs:91-105
#   row 1: PPool.hs:261 (successor address not preserved: source REJECT)
#   row 2: PPool.hs:238-244 (successor datum not inline: source REJECT)
#   row 3: PPool.hs:235-236 (malformed self datum: source REJECT)
#   row 4: PPool.hs:85-88 (unknown action tag 9: source REJECT)
#   row 5: PPool.hs:186-187 (minting purpose on spend validator: source REJECT)
#   row 6: PPool.hs:222-236 (no successor output carrying value: source REJECT)
#!/usr/bin/env python3
"""Battery CU-130-spectrum-finance-cardano-dex (RECORDED-GAP: fail-closed shell).

Oracle: pinned original cardano-dex-contracts-onchain/ErgoDex/PContracts/PPool.hs
@ c25c8ab (fetched 10689 bytes, blob e1aa7f50...). The pool spend
validator takes the PoolState datum and the PoolRedeemer{action, selfIx}
redeemer (PPool.hs:91-106) and accepts iff the successor output preserves
the self/successor datum, address, and value coupling for the action
(PPool.hs:222-261); malformed shapes fail to decode.

The artifact has no entry clauses (CLG-17(b)): it rejects every
transaction. All rows below are original-shaped inputs the source rejects
for the cited reason and the artifact rejects -- matched rejects (d).
The source's accept coupling (a well-formed successor output per action)
is NOT honored by the artifact: no accept row can pass, hence
RECORDED-GAP (rejects every original-shaped input), not PARTIAL.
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
UNIT = "CU-130-spectrum-finance-cardano-dex"
TAG = "cu130"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
S1 = bytes.fromhex("11" * 28)
POOL_DATUM = C.Constr(0, (C.i(100), C.b(S1)))
SWAP_REDEEMER = C.Constr(0, (C.Constr(2, ()), C.i(0)))
BAD_ACTION = C.Constr(0, (C.Constr(9, ()), C.i(0)))
BAD_DATUM = C.Constr(3, ())


def spend(datum, redeemer, outputs=()):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, S1, 5_000_000)],
                     outputs=list(outputs), signatories=[S1])
    return C.script_context(info, redeemer, C.spending_script_info(TXID, 0, datum))


OUT = C.tx_out(S1, 5_000_000)
MINT = C.minting_script_info(bytes([5]) * 28)

cases = [
    ("successor address not preserved (source REJECT)", spend(POOL_DATUM, SWAP_REDEEMER, (OUT,)), POOL_DATUM, SWAP_REDEEMER, "reject", "reject"),  # PPool.hs:261
    ("successor datum not inline (source REJECT)", spend(POOL_DATUM, SWAP_REDEEMER, (OUT,)), POOL_DATUM, SWAP_REDEEMER, "reject", "reject"),  # PPool.hs:238-244
    ("malformed self datum tag (source REJECT decode)", spend(BAD_DATUM, SWAP_REDEEMER), BAD_DATUM, SWAP_REDEEMER, "reject", "reject"),  # PPool.hs:235-236
    ("unknown action tag 9 (source REJECT dispatch)", spend(POOL_DATUM, BAD_ACTION), POOL_DATUM, BAD_ACTION, "reject", "reject"),  # PPool.hs:85-88
    ("minting purpose on spend validator (source REJECT)", C.script_context(C.tx_info(signatories=[S1]), SWAP_REDEEMER, MINT), POOL_DATUM, SWAP_REDEEMER, "reject", "reject"),  # PPool.hs:186-187
    ("no successor output (source REJECT coupling)", spend(POOL_DATUM, SWAP_REDEEMER), POOL_DATUM, SWAP_REDEEMER, "reject", "reject"),  # PPool.hs:222-236
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
