#!/usr/bin/env python3
"""Replay unscored validation probes on the exact scripts in the Wave 4e tables."""
import argparse
import json
from dataclasses import replace
from pathlib import Path

import run_bench as bench
import vectors as v


def vesting():
    base = v.vesting_vectors()[0].ctx
    ctx, redeemer, info = base.fields
    ref, maybe = info.fields
    datum, = maybe.fields

    def with_datum(d):
        wrapped = replace(maybe, fields=(d,))
        return replace(base, fields=(ctx, redeemer, replace(info, fields=(ref, wrapped))))

    return {
        "valid": base,
        "context tag": replace(base, tag=1),
        "context arity": replace(base, fields=base.fields + (v.I(1),)),
        "datum tag": with_datum(replace(datum, tag=1)),
        "datum arity": with_datum(replace(datum, fields=datum.fields + (v.I(0),))),
    }


def escrow():
    base = v.escrow_vectors()[0].ctx
    tx, redeemer, info = base.fields
    outputs = tx.fields[2]
    out, = outputs.items
    addr, value, datum, script = out.fields
    ada, = value.pairs

    def extra(pair):
        new_out = replace(out, fields=(addr, v.Map((ada, pair)), datum, script))
        new_outputs = replace(outputs, items=(new_out,))
        new_tx = replace(tx, fields=(*tx.fields[:2], new_outputs, *tx.fields[3:]))
        return replace(base, fields=(new_tx, redeemer, info))

    zero = (v.B(v.POLICY), v.Map(((v.B(v.TOKEN), v.I(0)),)))
    return {"valid": base, "duplicate ADA": extra(ada), "zero quantity": extra(zero)}


def minting():
    """Exercise the inner and outer walks separately, with the own policy first."""
    base = v.minting_vectors()[0].ctx
    tx, redeemer, info = base.fields
    cases = {}
    for policies, tokens in ((1, 20), (20, 1)):
        foreign = [(bytes([87 + i]) * 28, bytes([j + 1]), j + 1)
                   for i in range(policies) for j in range(tokens)]
        for qty in (1, 2):
            mint = v.mint_value((v.POLICY, v.MINT_TOKEN, qty), *foreign)
            new_tx = replace(tx, fields=(*tx.fields[:4], mint, *tx.fields[5:]))
            label = f"{policies}x{tokens} foreign, own quantity {qty}"
            cases[label] = (replace(base, fields=(new_tx, redeemer, info)), qty == 1)
    return cases


def probes(lang):
    # The two references have distinct observed behavior outside the ABI.
    for task, cases in (("vesting", vesting()), ("escrow", escrow())):
        permissive = lang == "moist" or (lang == "pebble" and task == "vesting")
        yield task, {k: (ctx, k == "valid" or permissive) for k, ctx in cases.items()}
    yield "minting", minting()


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    for option in ("o1", "o3", "pebble", "moist"):
        parser.add_argument("--" + option, type=Path, required=True, help="UPLC directory")
    args = parser.parse_args()
    env = bench.env_info("pluc")
    if not env["pluc_pinned_store"] or not env["pluc_exists"]:
        raise SystemExit("Expected the pinned pluc")
    family = ("cabol", "pascard", "adabasic", "cardalog", "karda")
    runs = (("after-o1", args.o1, family), ("after-o3", args.o3, family),
            ("external", args.pebble, ("pebble",)), ("external", args.moist, ("moist",)))
    for run, directory, langs in runs:
        results = bench.HERE / "results" / "wave4e" / (run + ".json")
        data = json.loads(results.read_text())
        if data["env"]["pluc_sha256"] != env["pluc_sha256"]:
            raise SystemExit(f"{run} evaluator hash mismatch")
        for lang in langs:
            for task, cases in probes(lang):
                name = task if lang == "moist" else f"{lang}-{task}"
                path = directory / (name + ".uplc")
                cell, = (c for c in data["cells"] if (c["lang"], c["workload"]) == (lang, task))
                if bench.ev.sha256_file(path) != cell["uplc_sha256"]:
                    raise SystemExit(f"{path} script hash mismatch")
                for label, (ctx, accepts) in cases.items():
                    expected = "accept" if accepts else "reject"
                    result = bench.ev.evaluate_arg(
                        path, v.C.render_arg(ctx), pluc=env["pluc_path"], timeout=30)
                    if result["verdict"] != expected:
                        raise SystemExit(f"{path} {label} expected {expected}, got {result}")
                    if task == "minting" and accepts:
                        print(f"{run} {lang} {label} CPU={result['cpu']} memory={result['memory']}")
                print(f"{run} {lang} {task} passed {len(cases)} checks")


if __name__ == "__main__":
    main()
