# PROVENANCE (Wave 3f open-world re-expression, mechanically checked against the
# sha-verified orig-cache ground truth r29 entry CU-230-scalus-bilinear-accumulators):
#   unit: CU-230-scalus-bilinear-accumulators
#   original: scalus3/scalus @ ea3f939bdc3beb9e7390b4609c46420d3a53c8e6 : scalus-core/shared/src/main/scala/scalus/cardano/onchain/plutus/crypto/accumulator/G1Accumulator.scala
#   fetched blob sha: ccb4ef05c7c4411556c358a5a987797c3faca991 (origin: github)
#   source sha256: ea97d820140c78bd1bafdf86a68ca73886af934809f345f2574afedae4495db8
#     (== SOURCE.md cardalog pin and fetch manifest row)
# DEPLOYMENT: none (library: no validator, no parameters).
# SOURCE COPY: repo artifact (v0.2.0 open-world dialect): a spending HARNESS over the
# two library functions verifyMembership (G1Accumulator.scala:35-45) and
# verifyNonMembership (:65-78); the polynomial commitment is the companion
# Poly.getG2Commitment (Poly.scala:62-71, same pinned commit, fetched read-only for
# the dependency; not part of the pinned file) over getFinalPoly (Poly.scala:26-31).
# The artifact folds the setup with foldl_list/4; coefficients are packed mod-r words (general subset size).
# ORACLE: a reference implementation of the source rules over known discrete logs:
# the test setup is tau^i * G2 for a chosen tau, every point is s * generator, and
# e(a*G1, b*G2) = e(c*G1, d*G2) holds iff a*b = c*d mod r. The scalar oracle was
# cross-checked once against real py-ecc pairings (membership true/false, negative
# element, non-membership true/false: all agreed). Malformed encodings reject in the
# uncompress builtins, as the typed G1Element/G2Element decode does.
# WIRE SHAPE (the library has no entry; the harness is the corpus convention):
# ENCODER (original type definitions fixing tag/arity/field order): verifyMembership parameters (G1Accumulator.scala:35-40); verifyNonMembership parameters (G1Accumulator.scala:65-71)
#   datum: Constr 0 [setup: list of 96-byte G2, g1: 48-byte G1, acc: 48-byte G1]
#   redeemer: Constr 0 [subset: list of integers, proof: 48-byte G1] (verifyMembership)
#             | Constr 1 [subset, proof_g2: 96 bytes, proof_g1: 48 bytes] (verifyNonMembership)
#   Every verdict is the function returning true versus false/throwing.
# WIRE-DATUM: Constr(tags=0;arity=3) @ G1Accumulator.scala:35-40 | none @ G1Accumulator.scala:35-40
# WIRE-REDEEMER: Constr(tags=0;arity=2) @ G1Accumulator.scala:35-40 | Constr(tags=1;arity=3) @ G1Accumulator.scala:65-71
#   (the minting-purpose and absent-datum rows are harness controls; the absent-datum row feeds no datum)
#   row 1: G1Accumulator.scala:35-44 (membership of one element: both ACCEPT)
#   row 2: G1Accumulator.scala:43 (empty subset (commitment is tau^0): proof = acc: both ACCEPT)
#   row 3: G1Accumulator.scala:35-44 (subset of two: both ACCEPT)
#   row 4: G1Accumulator.scala:35-44 (subset of three: both ACCEPT)
#   row 5: G1Accumulator.scala:35-44 (subset of four: both ACCEPT)
#   row 6: G1Accumulator.scala:43 (subset of five: both ACCEPT)
#   row 7: Poly.scala:26-31 (subset order is irrelevant: both ACCEPT)
#   row 8: Poly.scala:26-31 (duplicate elements (x+7)^2: both ACCEPT)
#   row 9: Poly.scala:26-31 (negative element: both ACCEPT)
#   row 10: Poly.scala:67-68 (setup of one element: map2 truncates the commitment: both ACCEPT)
#   row 11: G1Accumulator.scala:41 (empty setup: setup !! 0 throws: both REJECT)
#   row 12: G1Accumulator.scala:35-44 (proof of a different subset: both REJECT)
#   row 13: G1Accumulator.scala:35-44 (subset not in the accumulated set: both REJECT)
#   row 14: G1Accumulator.scala:35-44 (accumulator doubled: both REJECT)
#   row 15: G1Accumulator.scala:35-44 (proof at infinity: both REJECT)
#   row 16: G1Accumulator.scala:35-44 (malformed accumulator (48 zero bytes): both REJECT)
#   row 17: G1Accumulator.scala:35-44 (proof x not on the curve: both REJECT)
#   row 18: G1Accumulator.scala:35-44 (proof one byte short: both REJECT)
#   row 19: G1Accumulator.scala:35-44 (malformed setup element beyond the commitment: both REJECT)
#   row 20: Poly.scala:67-68 (larger setup than needed (power 5 unused): both ACCEPT)
#   row 21: G1Accumulator.scala:73-77 (non-membership, one element: both ACCEPT)
#   row 22: G1Accumulator.scala:74 (non-membership, empty disjoint set: both ACCEPT)
#   row 23: G1Accumulator.scala:73-77 (non-membership, two elements: both ACCEPT)
#   row 24: G1Accumulator.scala:73-77 (non-membership, three elements: both ACCEPT)
#   row 25: G1Accumulator.scala:73-77 (non-membership, four elements: both ACCEPT)
#   row 26: G1Accumulator.scala:74 (non-membership, five elements: both ACCEPT)
#   row 27: G1Accumulator.scala:73-77 (proof built for another disjoint set: both REJECT)
#   row 28: G1Accumulator.scala:73-77 (intersecting set [22]: equation is false: both REJECT)
#   row 29: G1Accumulator.scala:74 (T off by one: both REJECT)
#   row 30: G1Accumulator.scala:73 (S off by one: both REJECT)
#   row 31: G1Accumulator.scala:76-77 (g1 is not the generator: both REJECT)
#   row 32: G1Accumulator.scala:73 (malformed S (96 zero bytes): both REJECT)
#   row 33: G1Accumulator.scala:72 (empty setup: both REJECT)
#   row 34: G1Accumulator.scala:35-40 (membership proof is an integer, not bytes: both REJECT)
#   row 35: G1Accumulator.scala:35 (minting purpose (harness spends only): both REJECT)
#   row 36: G1Accumulator.scala:35 (absent datum (harness needs the setup): both REJECT)
#   row 37: G1Accumulator.scala:35-40 (subset element is not an integer: both REJECT)
#   row 38: G1Accumulator.scala:35-44 (permuted five-element subset: both ACCEPT)
#   row 39: Poly.scala:26-31 (element above the scalar field: both ACCEPT)
#   row 40: G1Accumulator.scala:73-77 (non-membership five elements, wrong proof: both REJECT)
#!/usr/bin/env python3
"""Battery CU-230-scalus-bilinear-accumulators.

Oracle: pinned original G1Accumulator.scala @ ea3f939b (fetched ea97d820...
bytes) with the companion Poly.scala (same commit, fetched read-only: getFinalPoly
:26-31, getG2Commitment :62-71). The source is a library, so the artifact is a
spending harness: datum = Constr 0 [setup, g1, acc], redeemer = Constr 0
[subset, proof] (verifyMembership) or Constr 1 [subset, proof_g2, proof_g1]
(verifyNonMembership); the harness verdict is "the function returns true".

Every verdict is computed by a reference implementation of the source rules
over known discrete logs: the test setup is tau^i * G2 for a chosen tau, every
G1/G2 point is s * generator for a known scalar s, and a BLS pairing equation
e(a*G1, b*G2) = e(c*G1, d*G2) holds iff a*b = c*d (mod r). The scalar
equation is the source's pairing equation, evaluated without the slow pure
Python pairing; a one-off cross-check against real py_ecc pairings agreed
(see the header). Malformed encodings reject in the uncompress
builtins, as the typed G1Element/G2Element decode does. The artifact computes
the product polynomial generally (packed mod-r coefficient words), so every
row's artifact verdict equals the source verdict.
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
from py_ecc.optimized_bls12_381 import G1, G2, multiply, curve_order as R
from py_ecc.bls.point_compression import compress_G1, compress_G2

EXE = os.path.join(W, "_build/install/default/bin/cardalog")
UNIT = "CU-230-scalus-bilinear-accumulators"
TAG = "cu230"
SRC = os.path.join(W, "examples/corpus-idiomatic/cardano-2026-08-29", UNIT, UNIT + ".clog")
ART = os.path.join(W, "_build", "cardalog-corpus", UNIT)
ORIG = "G1Accumulator.scala"
TXID = bytes.fromhex("aa" * 32)

_G1, _G2 = {}, {}


def g1b(s):
    """48-byte compressed G1 point s*G1 (scalar mod r)."""
    s %= R
    if s not in _G1:
        _G1[s] = compress_G1(multiply(G1, s)).to_bytes(48, "big")
    return _G1[s]


def g2b(s):
    """96-byte compressed G2 point s*G2 (scalar mod r)."""
    s %= R
    if s not in _G2:
        z1, z2 = compress_G2(multiply(G2, s))
        _G2[s] = z1.to_bytes(48, "big") + z2.to_bytes(48, "big")
    return _G2[s]


def enc1(x):
    return x if isinstance(x, bytes) else g1b(x)


def enc2(x):
    return x if isinstance(x, bytes) else g2b(x)


TAU = 0x4a7d1c9e3b5f20d86c1e47a93b0f5d28e61c7a4f93d025b8c1e6f47a09d3b25c % R
SETUP = [pow(TAU, i, R) for i in range(6)]  # tau^0 .. tau^5 (G2 scalars)


def prod_poly(elems):
    """P(tau) = prod (tau + a), the accumulator scalar of a set."""
    v = 1
    for a in elems:
        v = v * (TAU + a) % R
    return v


def final_poly(binomials):
    """Poly.getFinalPoly (Poly.scala:26-31): ascending coefficients."""
    acc = [1]
    for term in binomials:
        shifted = [0] + acc
        multiplied = [c * term for c in acc + [0]]
        acc = [a + b for a, b in zip(shifted, multiplied)]
    return acc


def commit(setup, subset):
    """Poly.getG2Commitment scalar (Poly.scala:62-71): map2 truncates."""
    return sum(c * s for c, s in zip(final_poly(subset), setup)) % R


def source_member(setup, acc, subset, proof):
    """verifyMembership (:35-44), as a scalar equation."""
    if not setup:
        return False  # `setup !! 0` throws
    return acc * setup[0] % R == proof * commit(setup, subset) % R


def source_nonmember(setup, g1, acc, disjoint, proof):
    """verifyNonMembership (:65-77): e(acc,S) e(T,commit) == e(g1,g2)."""
    if not setup:
        return False
    s_, t_ = proof
    return (acc * s_ + t_ * commit(setup, disjoint)) % R == g1 * setup[0] % R


def datum_of(setup, g1, acc):
    return C.Constr(0, (C.List(tuple(C.b(enc2(x)) for x in setup)),
                        C.b(enc1(g1)), C.b(enc1(acc))))


def ctx(red, datum, purpose=None, absent=False):
    info = C.tx_info()
    if purpose is not None:
        si = purpose
    else:
        si = C.spending_script_info(TXID, 0, None if absent else datum)
    return C.script_context(info, red, si)


def subset_data(subset):
    return C.List(tuple(C.i(a) for a in subset))


rows = []


def row(name, red, datum, orig, art, cite, purpose=None, absent=False):
    rows.append((name, ctx(red, datum, purpose, absent), None if absent else datum, red, orig,
                 art, cite if ".scala" in cite else ORIG + ":" + cite))


def verdict(ok):
    return "accept" if ok else "reject"


def member(name, subset, proof, acc, setup=None, cite="35-44", g1=1,
           force=None, malformed=False):
    setup = SETUP if setup is None else setup
    red = C.Constr(0, (subset_data(subset), C.b(enc1(proof))))
    datum = datum_of(setup, g1, acc)
    if force is not None:
        orig = force
    else:
        orig = verdict(source_member(setup, acc, subset, proof))
    art = orig
    row(name, red, datum, orig, art, cite)


def nonmember(name, disjoint, s_, t_, acc, setup=None, cite="65-77", g1=1,
              force=None):
    setup = SETUP if setup is None else setup
    red = C.Constr(1, (subset_data(disjoint), C.b(enc2(s_)), C.b(enc1(t_))))
    datum = datum_of(setup, g1, acc)
    if force is not None:
        orig = force
    else:
        orig = verdict(source_nonmember(setup, g1, acc, disjoint, (s_, t_)))
    art = orig
    row(name, red, datum, orig, art, cite)


A = [11, 22, 33, 44, 55]
ACC = prod_poly(A)


def rest(subset, universe=None):
    u = list(A if universe is None else universe)
    for x in subset:
        u.remove(x)
    return u


def bezout(acc, disjoint, t=0x1234567):
    """(S, T) with acc*S + T*P_D = 1 (mod r) for the chosen T."""
    pd = commit(SETUP, disjoint)
    s_ = (1 - t * pd) * pow(acc, -1, R) % R
    return s_, t


# --- verifyMembership ---------------------------------------------------
member("membership of one element", [22], prod_poly(rest([22])), ACC)
member("empty subset (commitment is tau^0): proof = acc", [], ACC, ACC, cite="43")
member("subset of two", [11, 33], prod_poly(rest([11, 33])), ACC)
member("subset of three", [11, 22, 55], prod_poly(rest([11, 22, 55])), ACC)
member("subset of four (the artifact cap)", [11, 22, 33, 44], prod_poly([55]), ACC)
member("subset of five", A, 1, ACC, cite="43")
member("subset order is irrelevant", [33, 11], prod_poly(rest([11, 33])), ACC, cite="Poly.scala:26-31")
member("duplicate elements (x+7)^2", [7, 7], prod_poly([11]), prod_poly([7, 7, 11]), cite="Poly.scala:26-31")
member("negative element", [-5, 7], prod_poly([3]), prod_poly([-5, 7, 3]), cite="Poly.scala:26-31")
member("setup of one element: map2 truncates the commitment", [22], 5, 110,
       setup=[1], cite="Poly.scala:67-68")
member("empty setup: setup !! 0 throws", [22], prod_poly(rest([22])), ACC,
       setup=[], cite="41")
member("proof of a different subset", [22], prod_poly(rest([33])), ACC)
member("subset not in the accumulated set", [99], prod_poly(A), ACC)
member("accumulator doubled", [22], prod_poly(rest([22])), 2 * ACC)
member("proof at infinity", [22], 0, ACC)
member("malformed accumulator (48 zero bytes)", [22], prod_poly(rest([22])),
       bytes(48), force="reject")
member("proof x not on the curve", [22], bytes([0x80]) + bytes(46) + bytes([1]), ACC,
       force="reject")
member("proof one byte short", [22], g1b(prod_poly(rest([22])))[:-1], ACC,
       force="reject")
member("malformed setup element beyond the commitment", [22], prod_poly(rest([22])), ACC,
       setup=SETUP[:5] + [bytes(96)], force="reject", cite="G1Accumulator.scala:35-44")
member("larger setup than needed (power 5 unused)", [22, 33], prod_poly(rest([22, 33])), ACC,
       setup=SETUP, cite="Poly.scala:67-68")

# --- verifyNonMembership ------------------------------------------------
ACC3 = prod_poly([11, 22, 33])
for nm, d, cite in [
    ("one element", [5], "73-77"),
    ("empty disjoint set", [], "74"),
    ("two elements", [5, 6], "73-77"),
    ("three elements", [5, 6, 7], "73-77"),
    ("four elements", [5, 6, 7, 8], "73-77"),
    ("five elements", [5, 6, 7, 8, 9], "74"),
]:
    s_, t_ = bezout(ACC3, d)
    nonmember("non-membership, " + nm, d, s_, t_, ACC3, cite=cite)
s_, t_ = bezout(ACC3, [5])
nonmember("proof built for another disjoint set", [5, 6], s_, t_, ACC3, cite="73-77")
nonmember("intersecting set [22]: equation is false", [22], *bezout(ACC3, [5]), ACC3, cite="73-77")
nonmember("T off by one", [5], s_, t_ + 1, ACC3, cite="74")
nonmember("S off by one", [5], s_ + 1, t_, ACC3, cite="73")
nonmember("g1 is not the generator", [5], s_, t_, ACC3, g1=2, cite="76-77")
nonmember("malformed S (96 zero bytes)", [5], bytes(96), t_, ACC3, force="reject", cite="73")
nonmember("empty setup", [5], s_, t_, ACC3, setup=[], cite="72")

# --- harness controls ---------------------------------------------------
_d = datum_of(SETUP, 1, ACC)
_good = C.Constr(0, (subset_data([22]), C.b(g1b(prod_poly(rest([22]))))))
row("membership proof is an integer, not bytes", C.Constr(0, (subset_data([22]), C.i(5))),
    _d, "reject", "reject", "35-40")
row("minting purpose (harness spends only)", _good, _d, "reject", "reject", "35",
    purpose=C.minting_script_info(bytes.fromhex("14" * 28)))
row("absent datum (harness needs the setup)", _good, _d, "reject", "reject", "35",
    absent=True)
row("subset element is not an integer", C.Constr(0, (C.List((C.b(b"x"),)), C.b(g1b(1)))),
    _d, "reject", "reject", "35-40")

member("permuted five-element subset", list(reversed(A)), 1, ACC)
BIG = 2 ** 300 + 12345
member("element above the scalar field", [BIG, 11], prod_poly([22]), prod_poly([BIG, 11, 22]),
       cite="Poly.scala:26-31")
_s5, _t5 = bezout(ACC3, [5, 6, 7, 8, 9])
nonmember("non-membership five elements wrong proof", [5, 6, 7, 8, 10], _s5, _t5, ACC3)

cases = [(n, d, dat, red, o, a) for (n, d, dat, red, o, a, _c) in rows]

if __name__ == "__main__":
    arts = B.compile_levels(EXE, SRC, ART, UNIT, TAG, W)
    raise SystemExit(B.run_cases(TAG, UNIT, cases, arts))
