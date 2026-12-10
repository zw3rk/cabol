#!/usr/bin/env python3
"""Generate the CU-230 battery literals (CABOL corpus, Wave 3f).

Pure-Python py_ecc pairings take minutes, so scripts/cabol_corpus_batteries.py
embeds the vectors this script prints instead of computing them at import.
Run under `nix develop` (py-ecc): `python3 scripts/gen_cabol_cu230_vectors.py`
prints JSON {setup, g1, rows}; expect_original is computed from the source
equations (G1Accumulator.scala 35-45, 65-78) with py_ecc pairings.
"""
import json
import os
import sys

REPO = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
sys.path.insert(0, os.path.join(REPO, "scripts", "cost"))
import contexts as C  # noqa: E402

POLICY_P = b"p" * 28
CAPTURED = []


def spend(datum=None, redeemer=None, **kw):
    return redeemer


def wrong_purpose(*a, **k):
    return None


def row(name, ctx, eo, ec, kind="wire", note=""):
    CAPTURED.append((name, ctx, eo, ec, kind, note))


def _cu230_rows():
    from py_ecc.optimized_bls12_381 import (
        G1 as _G1, G2 as _G2, add as _add, curve_order as _R,
        multiply as _mul, neg as _neg, pairing as _pair)
    from py_ecc.bls.point_compression import (
        compress_G1 as _c1, compress_G2 as _c2)

    def g1b(pt):
        return _c1(pt).to_bytes(48, "big")

    def g2b(pt):
        c = _c2(pt)
        return c[0].to_bytes(48, "big") + c[1].to_bytes(48, "big")

    tau, kk = 5, 7
    setup_pts = [_G2]
    for _ in range(33):
        setup_pts.append(_mul(setup_pts[-1], tau))
    setup = [g2b(q) for q in setup_pts]

    def poly(scalars):
        cs = [1]
        for a in scalars:
            nxt = [0] * (len(cs) + 1)
            for j, c in enumerate(cs):
                nxt[j + 1] += c
                nxt[j] += c * a
            cs = nxt
        return cs

    def commit(scalars):
        acc = None
        for j, c in enumerate(poly(scalars)):
            term = _mul(setup_pts[j], c % _R)
            acc = term if acc is None else _add(acc, term)
        return acc

    def p_tau(scalars):
        out = 1
        for a in scalars:
            out = out * (tau + a) % _R
        return out

    def src_member(acc, scalars, proof):
        # e(acc, g2) == e(proof, commit(setup, subset)) (35-45)
        return _pair(_G2, acc) == _pair(commit(scalars), proof)

    def src_non_member(acc, scalars, s_pt, t_pt):
        # e(acc, S) * e(T, commit(setup, disjoint)) == e(g1, g2) (65-78)
        return (_pair(s_pt, acc) * _pair(commit(scalars), t_pt)
                == _pair(_G2, _G1))

    def redeem(mode, acc, scalars, pa, pb, count=None):
        return C.Constr(0, (
            C.i(mode), C.List(tuple(C.b(x) for x in setup)),
            C.b(g1b(acc)), C.b(g1b(_G1)),
            C.i(len(scalars) if count is None else count),
            C.List(tuple(C.i(x) for x in scalars)),
            C.b(pa), C.b(g1b(pb) if isinstance(pb, tuple) else pb)))

    def verdict(ok):
        return "ACCEPT" if ok else "REJECT"

    def member_row(name, scalars, acc, proof, note, kind="wire",
                   artifact=None, claim=None):
        claim = scalars if claim is None else claim
        want = verdict(src_member(acc, claim, proof))
        ctx = spend(datum=None, redeemer=redeem(
            0, acc, scalars, g1b(proof), b"\x00" * 48))
        return row(name, ctx, want, want if artifact is None else artifact,
                   kind, "G1Accumulator.scala:35-45 " + note)

    def acc_for(scalars):
        return _mul(_G1, p_tau(scalars) * kk % _R)

    proof = _mul(_G1, kk)
    rows = [
        member_row("member-empty-subset", [], proof, proof,
                   "empty subset: commit = setup !! 0, acc == proof holds"),
        member_row("member-one-element", [3], acc_for([3]), proof,
                   "subset [3]: acc = k.(tau+3).g1, proof = k.g1"),
        member_row("member-two-elements", [3, 4], acc_for([3, 4]), proof,
                   "subset [3,4]: degree-2 coefficient fold"),
        member_row("member-wrong-scalar", [4], acc_for([3]), proof,
                   "subset [4] against an accumulator over [3]"),
        member_row("member-tampered-acc", [3], _mul(_G1, 11), proof,
                   "accumulator not bound to the subset"),
        member_row("member-wrong-proof", [3], acc_for([3]),
                   _mul(_G1, kk + 1), "proof does not match the witness"),
    ]
    # Non-membership: S={3}, D={4}: s = -1, t = 1 (Bezout, 47-63).
    acc_s = _mul(_G1, p_tau([3]))
    s_pt, t_pt = _neg(_G2), _G1
    ok = src_non_member(acc_s, [4], s_pt, t_pt)
    rows.append(row(
        "nonmember-disjoint",
        spend(datum=None, redeemer=redeem(1, acc_s, [4], g2b(s_pt), t_pt)),
        verdict(ok), verdict(ok), "wire",
        "G1Accumulator.scala:65-78 disjoint {4} against [3], extended-GCD "
        "pair S = -g2, T = g1"))
    bad = src_non_member(acc_s, [3], s_pt, t_pt)
    rows.append(row(
        "nonmember-overlapping",
        spend(datum=None, redeemer=redeem(1, acc_s, [3], g2b(s_pt), t_pt)),
        verdict(bad), verdict(bad), "wire",
        "G1Accumulator.scala:65-78 the same witness cannot prove a set "
        "that overlaps the accumulator"))
    rows.append(row(
        "mode-unrecognised",
        spend(datum=None, redeemer=redeem(
            2, proof, [], g1b(proof), b"\x00" * 48)),
        "REJECT", "REJECT", "wire",
        "carrier selector outside {0,1}: no export to run"))
    # Capacity bound OCCURS 32: a 32-element subset verifies in the
    # source (list-based) but exceeds the disclosed coefficient table.
    big = list(range(1, 33))
    rows.append(member_row(
        "member-32-elements-over-capacity", big, acc_for(big), proof,
        "32-element subset verifies in the source; the artifact's "
        "OCCURS 32 coefficient table bounds proven sets at 31",
        kind="gap", artifact="REJECT"))
    rows.append(row(
        "minting-purpose",
        wrong_purpose("minting", currency=POLICY_P),
        "REJECT", "REJECT", "purpose",
        "LD-C3: single-purpose spending boundary"))
    return rows



def main():
    _cu230_rows()
    rows = []
    for name, red, eo, ec, kind, note in CAPTURED:
        if red is None:
            continue
        f = red.fields
        rows.append(dict(
            name=name, mode=f[0].value, acc=f[2].value.hex(),
            scalars=[x.value for x in f[5].items], pa=f[6].value.hex(),
            pb=f[7].value.hex(), eo=eo, ec=ec, kind=kind, note=note))
    first = CAPTURED[0][1].fields
    print(json.dumps(dict(
        setup=[x.value.hex() for x in first[1].items],
        g1=first[3].value.hex(), rows=rows)))


if __name__ == "__main__":
    main()
