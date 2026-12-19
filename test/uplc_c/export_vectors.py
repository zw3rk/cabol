"""Export the existing shootout wire vectors without copying their definitions."""
from __future__ import annotations
import importlib.util
import json
from pathlib import Path
import sys

path = Path(sys.argv[1]).resolve()
spec = importlib.util.spec_from_file_location("uplc_shootout_vectors", path)
module = importlib.util.module_from_spec(spec)
sys.modules[spec.name] = module
spec.loader.exec_module(module)
C = module.C

def data(value):
    if isinstance(value, C.Constr):
        return ["constr", str(value.tag), [data(x) for x in value.fields]]
    if isinstance(value, C.Integer):
        return ["int", str(value.value)]
    if isinstance(value, C.Bytes):
        return ["bytes", value.value.hex()]
    if isinstance(value, C.List):
        return ["list", [data(x) for x in value.items]]
    if isinstance(value, C.Map):
        return ["map", [[data(k), data(v)] for k, v in value.pairs]]
    raise TypeError(type(value))

workloads = {
    name: [{"name": v.name, "accept": v.accept, "context": data(v.ctx)} for v in build()]
    for name, build in module.WORKLOADS.items()
}
assert {name: len(rows) for name, rows in workloads.items()} == {
    "auction": 30, "vesting": 9, "escrow": 13, "minting": 10,
}
purposes = {name: data(C.purpose_context(name, redeemer=C.i(7))) for name in C.PURPOSES}
Path(sys.argv[2]).write_text(json.dumps({"workloads": workloads, "purposes": purposes}))
