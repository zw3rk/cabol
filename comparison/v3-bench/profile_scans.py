"""Profile ledger scan costs and check malformed entries on a family build."""
import argparse
import json
import time
from dataclasses import replace
from pathlib import Path

from check_wave4e_guards import bench, minting, v


def field(base, index, value):
    tx, redeemer, info = base.fields
    fields = (*tx.fields[:index], value, *tx.fields[index+1:])
    return replace(base, fields=(replace(tx, fields=fields), redeemer, info))


def scenarios(lang):
    base = v.vesting_vectors()[0].ctx
    signers = base.fields[0].fields[8]
    owner, = signers.items
    others = (v.B(v.RANDOM),) * 20
    for name, items, ok in [
        ("one", (owner,), True),
        ("first", (owner, *others), True),
        ("last", (*others, owner), True),
        ("malformed prefix", (v.I(0), owner), lang == "cabol"),
        ("malformed suffix", (owner, v.I(0)), lang == "cabol"),
    ]:
        yield "vesting", name, field(base, 8, replace(signers, items=items)), ok

    base = v.minting_vectors()[0].ctx
    own, = base.fields[0].fields[4].pairs
    yield "minting", "one", base, True
    for name, (ctx, ok, _) in minting().items():
        if ok:
            yield "minting", name.split()[0], ctx, True
            pairs = ctx.fields[0].fields[4].pairs
            yield "minting", "last " + name.split()[0], field(
                base, 4, v.Map((*pairs[1:], pairs[0]))), True
    for name, key in [("wrong kind", v.I(0)), ("short policy", v.B(b"x"))]:
        for populated in [False, True]:
            foreign = key, own[1] if populated else v.Map(())
            yield "minting", name + (" populated" if populated else " empty"), field(
                base, 4, v.Map((own, foreign))), not populated or lang == "cabol"


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("directory", type=Path, help="family UPLC from run_bench.py")
    parser.add_argument("results", type=Path, help="corresponding benchmark JSON")
    args = parser.parse_args()
    data = json.loads(args.results.read_text())
    env = bench.env_info("pluc")
    if not env["pluc_pinned_store"] or env["pluc_sha256"] != data["env"]["pluc_sha256"]:
        raise SystemExit("expected pinned pluc")
    for lang in ("cabol", "pascard", "adabasic", "cardalog", "karda"):
        for task, name, ctx, ok in scenarios(lang):
            path = args.directory / f"{lang}-{task}.uplc"
            cell, = (c for c in data["cells"] if (c["lang"], c["workload"]) == (lang, task))
            if bench.ev.sha256_file(path) != cell["uplc_sha256"]:
                raise SystemExit(f"wrong artifact for {path}")
            start = time.monotonic()
            result = bench.ev.evaluate_arg(
                path, v.C.render_arg(ctx), pluc=env["pluc_path"], timeout=30)
            elapsed = time.monotonic() - start
            if result["verdict"] != ("accept" if ok else "reject"):
                raise SystemExit(f"{lang} {task} {name}: {result}")
            print(lang, task, name, result["verdict"], result["cpu"], result["memory"],
                  f"{elapsed:.3f}s", sep="\t")


if __name__ == "__main__":
    main()
