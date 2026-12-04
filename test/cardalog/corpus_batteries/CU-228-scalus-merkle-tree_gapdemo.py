# PROVENANCE (lane 94 r29, mechanically checked):
#   unit: CU-228-scalus-merkle-tree
#   original: scalus3/scalus @ ea3f939bdc3beb9e7390b4609c46420d3a53c8e6 : scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/tree/MerkleTree.scala
#   fetched blob sha: 60b7e8989da5e3c9bd24fcf0fdd57293ab04b411 (origin: github; bytes fetched at the pinned commit)
#   source sha256: 8c0f9b16895eb9b3cd560f6c09c1ab70470337cb3a4908df93a854a9244edbf5 (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (library function verifyMembership(root, element, proof),
# MerkleTree.scala:31; no deployment parameters; the spending-validator framing is the
# battery harness rendering, disclosed).
# WIRE SHAPE (verified row-by-row against the fetched original):
# ENCODER (original type definitions fixing tag/arity/field order):
#   datum: Constr 0 [root: ByteString(32), element: ByteString, proof: ByteString]
#     (verifyMembership params, MerkleTree.scala:31-33; interleaved proof format
#     direction[1] + sibling[32] per level, MerkleTree.scala:14-16)
#   redeemer: none (library function takes no redeemer; fed unit, disclosed)
#   accept rule: proof length multiple of 33 AND walked root equals the expected root
#     (MerkleTree.scala:34-38).
# WIRE-DATUM: Constr:0:3 (root, element, proof) @ MerkleTree.scala:30
# WIRE-REDEEMER: Constr:0:0 (unit; no source redeemer, disclosed) @ MerkleTree.scala:30
#   row 1: MerkleTree.scala:34-38 (valid depth-1 proof: ACCEPT, oracle computed off-chain)
#   row 2: MerkleTree.scala:35 (tampered element: REJECT)
#   row 3: MerkleTree.scala:35 (malformed proof length: REJECT)
#   row 4: MerkleTree.scala:35 (wrong root: REJECT)
#   row 5: MerkleTree.scala:31 (minting purpose: no source entry -> both reject)
#!/usr/bin/env python3
"""Battery CU-228-scalus-merkle-tree (RECORDED-GAP: reject-all artifact).

Oracle: pinned original MerkleTree.scala @ ea3f939b (fetched 8c0f9b9c... bytes). This unit is
a static-membership library, not a validator; the row-1 ACCEPT oracle is computed off-chain in
this battery with hashlib.blake2b (depth-1 tree: root = blake2b_256(sibling ++ leaf)). The
artifact (CLG-17 rung b) rejects everything: row 1 is a DISCLOSED source ACCEPT, rows 2-5
matched rejects. Dual-verdict rows.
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
UNIT_NAME = "CU-228-scalus-merkle-tree"
TAG = "cu228"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT_NAME, UNIT_NAME + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT_NAME)

import hashlib as _hl
TXID = bytes.fromhex("aa" * 32)
H = bytes.fromhex("11" * 28)
LEAF = b"leaf-element-001"
SIB = bytes([7]) * 32
PROOF = bytes([1]) + SIB
ROOT = _hl.blake2b(SIB + LEAF, digest_size=32).digest()
VOID = C.Constr(0, ())
def DAT(root=ROOT, elem=LEAF, proof=PROOF):
    return C.Constr(0, (C.b(root), C.b(elem), C.b(proof)))
def ctx(datum, purpose=None):
    info = C.tx_info(inputs=[C.tx_in(TXID, 0, H, 5_000_000)])
    si = purpose if purpose is not None else C.spending_script_info(TXID, 0, datum)
    return C.script_context(info, VOID, si)


MINT = C.minting_script_info(bytes([5]) * 28)
cases = [
    ("valid depth-1 proof (source ACCEPT; artifact REJECT: disclosed gap)", ctx(DAT()), DAT(), VOID, "accept", "reject"),  # MerkleTree.scala:34-38
    ("tampered element (source REJECT; artifact REJECT)", ctx(DAT(elem=b"leaf-element-XXX")), DAT(elem=b"leaf-element-XXX"), VOID, "reject", "reject"),  # MerkleTree.scala:35
    ("malformed proof length (source REJECT; artifact REJECT)", ctx(DAT(proof=PROOF + b"zz")), DAT(proof=PROOF + b"zz"), VOID, "reject", "reject"),  # MerkleTree.scala:35
    ("wrong root (source REJECT; artifact REJECT)", ctx(DAT(root=bytes([9]) * 32)), DAT(root=bytes([9]) * 32), VOID, "reject", "reject"),  # MerkleTree.scala:35
    ("minting purpose (no source entry; both REJECT)", ctx(DAT(), purpose=MINT), DAT(), VOID, "reject", "reject"),  # MerkleTree.scala:31

]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT_NAME, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT_NAME, cases, arts))
