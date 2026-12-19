#!/usr/bin/env python3
"""Losslessly export the existing language-neutral v3-bench Data vectors.

No expected verdict or context is reconstructed here. Dune regenerates the
fixture from the current vectors.py and its shared ledger encoding dependency.
"""
import importlib.util
import json
from pathlib import Path
import sys

sys.dont_write_bytecode = True
path = Path(sys.argv[1]).resolve()
spec = importlib.util.spec_from_file_location("cardaql_shootout_vectors", path)
vectors = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = vectors
spec.loader.exec_module(vectors)
C = vectors.C


def data(value):
    if isinstance(value, C.Constr):
        return {"constr": value.tag, "fields": [data(x) for x in value.fields]}
    if isinstance(value, C.Integer):
        return {"int": str(value.value)}
    if isinstance(value, C.Bytes):
        return {"bytes": value.value.hex()}
    if isinstance(value, C.List):
        return {"list": [data(x) for x in value.items]}
    if isinstance(value, C.Map):
        return {"map": [[data(k), data(v)] for k, v in value.pairs]}
    raise TypeError(type(value))


print(json.dumps({name: [{"name": v.name, "accept": v.accept, "context": data(v.ctx)}
                        for v in make_vectors()]
                  for name, make_vectors in vectors.WORKLOADS.items()}))
