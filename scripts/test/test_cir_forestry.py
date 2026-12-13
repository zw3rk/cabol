#!/usr/bin/env python3
"""Exercise CU-229 at the pinned two-leaf root on both CABOL backends.

The registered battery binds NullHash. The same contract with a nonempty
root must also allow membership, deletion and update with a valid proof.
This separate deployment does not alter the registered battery denominator.
"""

import argparse
import json
import tempfile
from pathlib import Path

import test_cabol_cir_parity as parity

C = parity.C
UNIT = "CU-229-scalus-merkle-patricia-forestry"

# Two-leaf Fork vector from corpus-idiomatic/cardano-2026-08-29/
# r37-batteries/CU-229.json (acc-fork-two-leaf). Bind the root at compile
# time and present only the key, old/new values and proof at runtime.
ROOT = "f0aa40d32abfb5792b299ac34c36a21d9a0e4572ca6605fe4e6c8605fd7cdc76"
PREFIX = bytes.fromhex("000b0c885ebabb6ef1c029ea773ceb08eeea9575ab8c44c2749247b6a4cc92b0ce")
NEIGHBOR = bytes.fromhex("9c0fbedeebaef2ee6eea3c34034fd210c50ab6f77d208ce1c75176e78d603d9f")


def argument(op, *, old=b"value-alpha", key=b"alice-key-001", skip=0, proof=True):
    neighbor = C.Constr(0, (C.i(14), C.b(PREFIX), C.b(NEIGHBOR)))
    step = C.Constr(1, (C.i(skip), neighbor))
    data = C.Constr(0, (C.i(op), C.b(key), C.b(old), C.b(b"replacement"),
                        C.List((step,) if proof else ())))
    return C.render_arg(parity.B.spend(redeemer=data))


def cases():
    # Scalus MerklePatriciaForestry.scala:51-104. Membership, delete
    # and update require the including root. Non-membership and insert
    # require the excluding root, which differs for this present key.
    for op, name in [(1, "membership"), (4, "delete"), (5, "update")]:
        yield name, argument(op), "ACCEPT"
        yield name + "-wrong-value", argument(op, old=b"changed"), "REJECT"
        yield name + "-wrong-key", argument(op, key=b"changed"), "REJECT"
        yield name + "-wrong-skip", argument(op, skip=1), "REJECT"
        yield name + "-no-proof", argument(op, proof=False), "REJECT"
    yield "nonmembership-present", argument(2), "REJECT"
    yield "insert-present", argument(3), "REJECT"


def main():
    ap = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parity.add_legacy_argument(ap)
    args = ap.parse_args()
    legacy = parity.resolve_legacy_cli(args.legacy_cabol)
    cli = parity.resolve_cli()
    pluc = parity.resolve_pluc()
    if not cli or not pluc:
        raise RuntimeError("build src/cabol.exe and provide the pinned pluc")
    gate = parity.Gate()
    vectors = list(cases())
    levels = ["O3", "O1"]
    with tempfile.TemporaryDirectory(prefix="cir-forestry-") as work:
        params = Path(work) / "root.params.json"
        params.write_text(json.dumps({"params": [
            {"name": "FORESTRY-ROOT", "data": "5820" + ROOT}]}))
        parity.compare_program(
            gate, cli, pluc, Path(work), "forestry:two-leaf",
            parity.CORPUS / UNIT / (UNIT + ".cabol"), vectors, levels,
            params, 1500, 120, fallback_is_error=True, max_flat_bytes=16384,
            legacy_cli=legacy)
    print(gate.summary())
    return int(bool(gate.failures) or gate.compared != len(levels) * len(vectors))


if __name__ == "__main__":
    raise SystemExit(main())
