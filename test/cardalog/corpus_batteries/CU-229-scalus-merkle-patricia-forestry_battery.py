# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-229-scalus-merkle-patricia-forestry
#   original: scalus3/scalus @ ea3f939bdc3beb9e7390b4609c46420d3a53c8e6 : scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/trie/MerklePatriciaForestry.scala
#   fetched blob sha: 4b920efcb3bfb598ea375a07de9fa28ff2ee8769 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 56150c73c41559139a5bb5964eba21969666cd225861e1cd9702859ac15bebb3 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (library: no validator, no parameters).
# WIRE SHAPE (verified row-by-row against the fetched original MerklePatriciaForestry.scala):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum/redeemer: not applicable -- the source defines no validator entry point.
#   The on-chain surface is the proof-step vocabulary: ProofStep enum with
#   Branch(skip, neighbors) / Fork(skip, neighbor) / Leaf(skip, key, value)
#   (MerklePatriciaForestry.scala:29-33) and Neighbor(nibble, prefix, root) (:23-27),
#   checked off-chain by verifyMembership (:52-55) / verifyNonMembership (:57-62).
#   The battery feeds proof-shaped redeemers against spending contexts; the source
#   has no acceptance relation (a library), so every orig verdict is REJECT.
#   validator core: none (library disposition, CU-084/CU-086 precedent)
# WIRE-DATUM: none @ MerklePatriciaForestry.scala:13-62
# WIRE-REDEEMER: Constr(tags=0;arity=3) | int @ MerklePatriciaForestry.scala:29-62
#   row 1: MerklePatriciaForestry.scala:52-55 (Leaf proof shape over spending: no entry accepts)
#   row 2: MerklePatriciaForestry.scala:57-62 (Branch proof shape over spending: no entry accepts)
#   row 3: MerklePatriciaForestry.scala:52-62 (minting purpose: no entry accepts)
#!/usr/bin/env python3
"""Battery CU-229-scalus-merkle-patricia-forestry (PARTIAL, vacuous: library).

Oracle: pinned original MerklePatriciaForestry.scala @ ea3f939. The source is a
cryptographic trie library (MerklePatriciaForestry(root) at :13, proof steps at
:29-33, verification helpers at :52-62); it defines no validator entry point,
so no on-chain context is accepted by the original -- every orig verdict is
REJECT. The artifact is the bare export with no clauses (reject-all): it
rejects every row in agreement with the source. No honored original-shaped
accept exists by source semantics (a library accepts nothing on-chain), so the
class is PARTIAL rather than FAITHFUL. No rewrite is needed (already compiles).
Dual-verdict rows (lane 99 r30 B6): (name, data, datum, redeemer, orig, art).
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
UNIT = "CU-229-scalus-merkle-patricia-forestry"
TAG = "cu229"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)

TXID = bytes.fromhex("aa" * 32)
S1 = bytes.fromhex("11" * 28)
LEAF = C.Constr(0, (C.i(0), C.b(b"k"), C.b(b"v")))
BRANCH = C.Constr(0, (C.i(1), C.b(b"n" * 32), C.b(b"v")))


def spend_ctx(redeemer):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, S1, 5_000_000)], signatories=[S1])
    return C.script_context(info, redeemer, C.spending_script_info(TXID, 0, None))


cases = [
    ("Leaf proof shape over spending (no entry: source REJECT; artifact REJECT)",
     spend_ctx(LEAF), None, LEAF, "reject", "reject"),  # MerklePatriciaForestry.scala:52-55
    ("Branch proof shape over spending (no entry: source REJECT; artifact REJECT)",
     spend_ctx(BRANCH), None, BRANCH, "reject", "reject"),  # MerklePatriciaForestry.scala:57-62
    ("minting purpose (no entry: source REJECT; artifact REJECT)",
     C.script_context(C.tx_info(), C.i(0), C.minting_script_info(bytes([5]) * 28)),
     None, C.i(0), "reject", "reject"),  # MerklePatriciaForestry.scala:52-62
]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
