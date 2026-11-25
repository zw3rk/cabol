# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-033-cardano-foundation-template-storage-aike
#   original: cardano-foundation/cardano-templates @ cbc86fc5d5a25daece94666a9e6f1c48368c1c72 : storage/onchain/aiken/validators/storage.ak
#   fetched blob sha: d095ad6e9c738ec54d85b5211eabff743eba76b8 (origin: github; bytes fetched at the pinned commit)
#   source sha256: b48a15ade7616ae25db08147c2a1c034854dd65fff4a15fc2638587ac501b4f3 (== SOURCE.md cardalog pin and fetch manifest row)
#   artifact: batches/3/rewrite-CU-033-cardano-foundation-template-storage-aike.clog (batch rewrite:
#   drops the unresolvable storage_datum_v1 import, CLOG-E3102; no code term references it)
# DEPLOYMENT: none.
# WIRE SHAPE (verified row-by-row against the fetched original storage.ak):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: RegistryDatum{snapshot_id, snapshot_type, commitment_hash, published_at}
#   = Constr 0 [bytes, int-tag, bytes, int] (sibling lib/storage/types.ak:21-26, cited
#   facts-only per artifact header; the source spend arm discards it, storage.ak:11-12)
#   redeemer: the source spend handler takes no redeemer branch (hard fail, :11-12)
#   validator core: spend always fails ('Storage UTxOs are immutable', :12);
#   non-spending purposes fail (:15-17)
# WIRE-DATUM: Constr(tags=0;arity=4) @ lib/storage/types.ak:21-26
# WIRE-REDEEMER: int @ storage.ak:11-12
#   row 1: storage.ak:11-12 (spending with registry datum: source REJECT)
#   row 2: storage.ak:11-12 (spending datum-less: source REJECT)
#   row 3: storage.ak:15-17 (minting purpose: source REJECT)
#!/usr/bin/env python3
"""Battery CU-033-cardano-foundation-template-storage-aike (PARTIAL, vacuous match).

Oracle: pinned original storage/onchain/aiken/validators/storage.ak @ cbc86fc.
The spend arm is a hard fail (:11-12) and every non-spending purpose fails
(:15-17): the source accepts nothing on any purpose. The batch rewrite drops
only the unresolvable datum import (zero entry clauses, LD-D1 no-solution
rejects): it rejects every row in exact agreement with the source. Net
acceptance is identical -- neither weaker nor stronger. No honored
original-shaped accept exists by source semantics, so the class is PARTIAL
rather than FAITHFUL. No rewrite is needed beyond the import drop (already
compiles). Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer,
orig, art).
"""
import os
import sys
import os as _os
REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
W = REPO
sys.path.insert(0, os.path.join(W, "scripts/cost"))
import contexts as C
import battery_lib_cardalog as B
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-033-cardano-foundation-template-storage-aike"
TAG = "cu033"
BATCH = "/Users/angerman/Projects/zw3rk/cabol/.controller/l94-count/r29/batches/3"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
S1 = bytes.fromhex("11" * 28)
DATUM = C.Constr(0, (C.b(b"snap-id-000000000000000000001"),
                     C.i(0), C.b(b"commit-00000000000000000000002"), C.i(1700000000000)))


def spend_ctx(datum):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, S1, 5_000_000)], signatories=[S1])
    return C.script_context(info, C.i(0), C.spending_script_info(TXID, 0, datum))


cases = [
    ("spending with registry datum (source REJECT; artifact REJECT)",
     spend_ctx(DATUM), DATUM, C.i(0), "reject", "reject"),  # storage.ak:11-12
    ("spending datum-less (source REJECT; artifact REJECT)",
     spend_ctx(None), None, C.i(0), "reject", "reject"),  # storage.ak:11-12
    ("minting purpose (source REJECT; artifact REJECT)",
     C.script_context(C.tx_info(), C.i(0), C.minting_script_info(bytes([5]) * 28)),
     None, C.i(0), "reject", "reject"),  # storage.ak:15-17
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
