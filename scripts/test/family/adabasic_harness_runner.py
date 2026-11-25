#!/usr/bin/env python3
"""Pristine-harness battery runner (lane 99 r33 B2).

A battery must never choose the harness it is verified with: it inserts
the repo's scripts/cost first on sys.path and can monkey-patch anything
it imports. This runner pre-seeds sys.modules from a checker-verified
pristine copy of the pinned harness BEFORE the battery executes, so the
battery's path games and attribute surgery cannot substitute code:

  runner.py <pristine-dir> <battery.py> --run
      Import real pristine battery_lib + contexts into sys.modules,
      then exec the battery (its own main runs the release pipeline).
  runner.py <pristine-dir> <battery.py> --dump <out.json>
      Same pre-seeding, but battery_lib is a RECORDING stub: the
      battery's main runs, compile_levels/run_cases only record their
      arguments, and out.json captures the row inputs the checker
      evaluates independently (name, rendered data/prefix, wire shapes
      computed by pristine code, declared orig/art, compile args).

The checker verifies the pristine copy's bytes against HARNESS_PINS
before spawning either mode.
"""
import importlib.util
import json
import os
import sys


def load_pristine(pristine_dir, name):
    path = os.path.join(pristine_dir, name + ".py")
    spec = importlib.util.spec_from_file_location(
        "pristine_%s" % name, path)
    mod = importlib.util.module_from_spec(spec)
    sys.modules["pristine_%s" % name] = mod
    spec.loader.exec_module(mod)
    return mod


def main(argv):
    pristine_dir, battery_path, mode = argv[0], argv[1], argv[2]
    out_path = argv[3] if len(argv) > 3 else None
    contexts = load_pristine(pristine_dir, "contexts")
    sys.modules["contexts"] = contexts
    recorded = {}

    if mode == "--dump":
        real_lib = load_pristine(pristine_dir, "battery_lib")

        def compile_levels(exe, src, outdir, unit, tag, cwd, extra=()):
            import os as _os
            recorded.setdefault("compiles", []).append({
                "exe": exe, "src": src, "outdir": outdir,
                "unit": unit, "tag": tag, "cwd": cwd,
                "extra": list(extra),
            })
            # Mirror the real harness (makedirs) so batteries that
            # write sidecars into ART work unchanged under the dump.
            _os.makedirs(outdir, exist_ok=True)
            return {}

        def run_cases(tag, unit, cases, arts, prefix=None):
            recorded["run"] = {"tag": tag, "unit": unit,
                               "prefix": prefix}
            rows = []
            for name, data, datum, redeemer, orig, art in cases:
                rows.append({
                    "name": name,
                    "data": contexts.render_arg(data),
                    "prefix": prefix,
                    "orig": orig, "art": art,
                })
            recorded["rows"] = rows
            recorded["raw_shapes"] = [
                {
                    "datum": real_lib.fed_datum_shape(data),
                    "datumobj": real_lib.wire_shape(datum),
                    "redeemer": real_lib.wire_shape(redeemer),
                    "fedredeemer": real_lib.fed_redeemer_shape(data),
                }
                for (name, data, datum, redeemer, orig, art) in cases
            ]
            return 0

        import types

        class _Shim(types.ModuleType):
            def __getattr__(self, name):
                return getattr(real_lib, name)

        stub = _Shim("battery_lib")
        stub.compile_levels = compile_levels
        stub.run_cases = run_cases
        sys.modules["battery_lib"] = stub
    else:
        real_lib = load_pristine(pristine_dir, "battery_lib")
        sys.modules["battery_lib"] = real_lib

    mod_name = "battery_under_check"
    spec = importlib.util.spec_from_file_location(mod_name, battery_path)
    mod = importlib.util.module_from_spec(spec)
    sys.modules[mod_name] = mod
    mod.__dict__["__name__"] = "__main__"
    try:
        with open(battery_path, "rb") as f:
            code = compile(f.read(), battery_path, "exec")
        exec(code, mod.__dict__)
    except SystemExit as e:
        recorded["exit"] = e.code
    if mode == "--dump" and not recorded.get("rows"):
        # The battery never called run_cases (self-printing main);
        # capture the module-level row tuples directly so the
        # checker still evaluates every row itself.
        cases = getattr(mod, "cases", None) or []
        rows, shapes = [], []
        for name, data, datum, redeemer, orig, art in cases:
            rows.append({
                "name": name,
                "data": contexts.render_arg(data),
                "prefix": None,
                "orig": orig, "art": art,
            })
            shapes.append({
                "datum": real_lib.fed_datum_shape(data),
                "datumobj": real_lib.wire_shape(datum),
                "redeemer": real_lib.wire_shape(redeemer),
                "fedredeemer": real_lib.fed_redeemer_shape(data),
            })
        recorded["rows"] = rows
        recorded["raw_shapes"] = shapes
    if mode == "--dump":
        with open(out_path, "w") as f:
            json.dump(recorded, f)
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
