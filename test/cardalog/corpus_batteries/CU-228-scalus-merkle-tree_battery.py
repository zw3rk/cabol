# PROVENANCE (lane 94 r31, mechanically checked against the sha-verified
# orig-cache ground truth r29 sha-verified orig-cache entry CU-228-scalus-merkle-tree):
#   unit: CU-228-scalus-merkle-tree
#   original: scalus3/scalus @ ea3f939bdc3beb9e7390b4609c46420d3a53c8e6 : scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/tree/MerkleTree.scala
#   fetched blob sha: 60b7e8989da5e3c9bd24fcf0fdd57293ab04b411 (origin: github)
#   source sha256: 8c0f9b16895eb9b3cd560f6c09c1ab70470337cb3a4908df93a854a9244edbf5
#     (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (library: no validator, no parameters).
# SOURCE COPY: repo artifact (v0.2.0 open-world dialect): a spending HARNESS over the
# library function verifyMembership(root, element, proof) (MerkleTree.scala:30-36):
# datum = root bytes, redeemer = Constr 0 [element, proof]; the walk of merkleUp
# (:42-55) is unrolled to 16 levels with a branch-free parent preimage, blake2b_256
# via the blake2b_256 builtin, the proof-length gate by byte_length and mod 33.
# WIRE SHAPE (verified row-by-row against the fetched original MerkleTree.scala):
# ENCODER (original type definitions fixing tag/arity/field order): verifyMembership parameters (MerkleTree.scala:30)
#   datum/redeemer: not applicable to the source (a library with no validator entry);
#   the harness feeds root as the bare-bytes datum and (element, proof) as
#   Constr 0 [B element, B proof], the function's three ByteString arguments.
#   Every verdict is verifyMembership returning Unit versus failing a require (:33, :35).
# WIRE-DATUM: bytes @ MerkleTree.scala:30 | none @ MerkleTree.scala:30
# WIRE-REDEEMER: Constr(tags=0;arity=2) @ MerkleTree.scala:30
#   (row 24 feeds an absent datum; the minting-purpose and absent-datum rows are harness controls)
#   row 1: MerkleTree.scala:30-36,48-55 (depth-3 proof, directions 0/1/0: both ACCEPT)
#   row 2: MerkleTree.scala:31,34-35,48 (depth-0 empty proof, root = blake2b(element): both ACCEPT)
#   row 3: MerkleTree.scala:52-53 (depth-1 sibling on the right (direction 0): both ACCEPT)
#   row 4: MerkleTree.scala:52,54 (depth-1 sibling on the left (direction 1): both ACCEPT)
#   row 5: MerkleTree.scala:53-54 (direction byte 7 counts as the left case: both ACCEPT)
#   row 6: MerkleTree.scala:52-54 (direction 1 proof against the direction-0 root: both REJECT)
#   row 7: MerkleTree.scala:35 (wrong root (one bit flipped): both REJECT)
#   row 8: MerkleTree.scala:31,35 (wrong element: both REJECT)
#   row 9: MerkleTree.scala:51,55 (tampered sibling byte: both REJECT)
#   row 10: MerkleTree.scala:50,52-54 (first direction byte flipped 0 to 1: both REJECT)
#   row 11: MerkleTree.scala:32-33 (proof length 32 (not a multiple of 33): both REJECT)
#   row 12: MerkleTree.scala:32-33 (proof length 34: both REJECT)
#   row 13: MerkleTree.scala:32-33 (proof length 1: both REJECT)
#   row 14: MerkleTree.scala:34-35,55 (proof with one extra valid-looking level: both REJECT)
#   row 15: MerkleTree.scala:34-35 (proof missing its last level: both REJECT)
#   row 16: MerkleTree.scala:34,42-55 (depth-16 proof (the former unroll bound): both ACCEPT)
#   row 17: MerkleTree.scala:35 (depth-16 proof, wrong root: both REJECT)
#   row 18: MerkleTree.scala:34,42-55 (depth-17 proof, formerly beyond the unrolled bound: both ACCEPT)
#   row 19: MerkleTree.scala:35 (depth-17 proof, wrong root: both REJECT)
#   row 20: MerkleTree.scala:31 (empty element: both ACCEPT)
#   row 21: MerkleTree.scala:31 (512-byte element, depth 4: both ACCEPT)
#   row 22: MerkleTree.scala:35 (root of 31 bytes never equals the hash: both REJECT)
#   row 23: MerkleTree.scala:30 (minting purpose (harness spends only): both REJECT)
#   row 24: MerkleTree.scala:30 (absent datum (harness needs the root): both REJECT)
#   row 25: MerkleTree.scala:34,42-55 (depth-100 proof, mixed directions: both ACCEPT)
#   row 26: MerkleTree.scala:34,42-55 (depth-496 proof, the deepest a 16,384-byte transaction can carry: both ACCEPT)
#   row 27: MerkleTree.scala:35 (depth-496 proof, wrong root: both REJECT)
"""Battery CU-228-scalus-merkle-tree (FAITHFUL; accumulating bounded fold).

Oracle: pinned original MerkleTree.scala @ ea3f939b, verifyMembership(root,
element, proof) (:30-36) with merkleUp (:42-55). The source is a library, so the
artifact is a spending harness: datum = root bytes, redeemer = Constr 0
[element, proof]; the harness verdict is "verifyMembership returns Unit". Every
verdict is computed from the source rules with hashlib.blake2b(digest_size=32).
The artifact walks the proof with foldl_between/5 (one EForRange, static cap
4096 levels), so deep proofs (17, 100, 496 levels) agree with the source.
"""
import hashlib
import os
import sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from _shell_ctx import *
import battery_lib_cardalog as B
W = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-228-scalus-merkle-tree"
TAG = "cu228"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "MerkleTree.scala"


def h(b):
    return hashlib.blake2b(b, digest_size=32).digest()


def sib(i):
    return h(b"sibling-%d" % i)


def walk(element, steps):
    """root and proof bytes of the source's merkleUp over (direction, sibling) steps."""
    cur = h(element)
    proof = b""
    for d, s in steps:
        proof += bytes([d]) + s
        cur = h(cur + s) if d == 0 else h(s + cur)
    return cur, proof


def hx(b):
    return b.hex()


def c(root, element, proof, purpose="spend", datum="auto"):
    if datum == "auto":
        datum = "B #%s" % hx(root)
    red = "Constr 0 [B #%s, B #%s]" % (hx(element), hx(proof))
    pur = spend(OWN, 0, datum) if purpose == "spend" else purpose
    return (ctxv(redeemer=red, purpose=pur), datum, red)


def steps(n, dirs=None):
    dirs = dirs or [(i % 2) for i in range(n)]
    return [(dirs[i], sib(i)) for i in range(n)]


E1 = b"element-one"
rows = []


def row(name, orig, art, fed, cite):
    rows.append((name, orig, art, fed, ORIG + ":" + cite))


r3, p3 = walk(E1, steps(3, [0, 1, 0]))
row("depth-3 proof, directions 0/1/0", "Accept", "Accept", c(r3, E1, p3), "30-36,48-55")
r0, p0 = walk(E1, [])
row("depth-0 empty proof, root = blake2b(element)", "Accept", "Accept", c(r0, E1, p0), "31,34-35,48")
r1a, p1a = walk(E1, steps(1, [0]))
row("depth-1 sibling on the right (direction 0)", "Accept", "Accept", c(r1a, E1, p1a), "52-53")
r1b, p1b = walk(E1, steps(1, [1]))
row("depth-1 sibling on the left (direction 1)", "Accept", "Accept", c(r1b, E1, p1b), "52,54")
r7, p7 = walk(E1, steps(1, [7]))
row("direction byte 7 counts as the left case", "Accept", "Accept", c(r7, E1, p7), "53-54")
row("direction 1 proof against the direction-0 root", "Reject", "Reject", c(r1a, E1, p1b), "52-54")
row("wrong root (one bit flipped)", "Reject", "Reject", c(bytes([r3[0] ^ 1]) + r3[1:], E1, p3), "35")
row("wrong element", "Reject", "Reject", c(r3, b"element-two", p3), "31,35")
tam = bytearray(p3); tam[10] ^= 1
row("tampered sibling byte", "Reject", "Reject", c(r3, E1, bytes(tam)), "51,55")
flip = bytearray(p3); flip[0] ^= 1
row("first direction byte flipped 0 to 1", "Reject", "Reject", c(r3, E1, bytes(flip)), "50,52-54")
row("proof length 32 (not a multiple of 33)", "Reject", "Reject", c(r3, E1, p3[:32]), "32-33")
row("proof length 34", "Reject", "Reject", c(r3, E1, p3 + b"\x00"), "32-33")
row("proof length 1", "Reject", "Reject", c(r3, E1, b"\x00"), "32-33")
row("proof with one extra valid-looking level", "Reject", "Reject", c(r3, E1, p3 + b"\x00" + sib(9)), "34-35,55")
row("proof missing its last level", "Reject", "Reject", c(r3, E1, p3[:66]), "34-35")
r16, p16 = walk(E1, steps(16))
row("depth-16 proof (the former unroll bound)", "Accept", "Accept", c(r16, E1, p16), "34,42-55")
row("depth-16 proof, wrong root", "Reject", "Reject", c(r0, E1, p16), "35")
r17, p17 = walk(E1, steps(17))
row("depth-17 proof, formerly beyond the unrolled bound", "Accept", "Accept", c(r17, E1, p17), "34,42-55")
row("depth-17 proof, wrong root", "Reject", "Reject", c(r0, E1, p17), "35")
re_, pe = walk(b"", steps(2))
row("empty element", "Accept", "Accept", c(re_, b"", pe), "31")
big = bytes(range(256)) * 2
rb, pb = walk(big, steps(4, [1, 1, 0, 0]))
row("512-byte element, depth 4", "Accept", "Accept", c(rb, big, pb), "31")
row("root of 31 bytes never equals the hash", "Reject", "Reject", c(r3[:31], E1, p3), "35")
row("minting purpose (harness spends only)", "Reject", "Reject",
    c(r3, E1, p3, purpose="Constr 0 [B #%s]" % CS), "30")
row("absent datum (harness needs the root)", "Reject", "Reject", c(r3, E1, p3, datum=None), "30")

r100, p100 = walk(E1, steps(100, [(i * 7 + 3) % 5 % 2 for i in range(100)]))
row("depth-100 proof, mixed directions", "Accept", "Accept", c(r100, E1, p100), "34,42-55")
r496, p496 = walk(E1, steps(496, [(i * 5 + 1) % 3 % 2 for i in range(496)]))
row("depth-496 proof, the deepest a 16,384-byte transaction can carry", "Accept", "Accept", c(r496, E1, p496), "34,42-55")
row("depth-496 proof, wrong root", "Reject", "Reject", c(r0, E1, p496), "35")

if __name__ == "__main__":
    br = [(n, "accept" if o == "Accept" else "reject", "accept" if a == "Accept" else "reject", fed, cmt)
          for (n, o, a, fed, cmt) in rows]
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(run_rows(TAG, UNIT, br, arts))
