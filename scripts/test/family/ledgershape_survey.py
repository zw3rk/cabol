#!/usr/bin/env python3
"""Ledger-shape conformance survey (lane 61): ScriptInfo payload and spent reference.

For each program (locked fixtures, canonical family ports, the
purpose-specific unused-payload programs in test/family/ledgershape/,
the AdaBasic general-fallback programs, the CardaLog FC06 dispatch, and
the wider/narrower-datum vesting programs), build a ledger-valid
context, then mutate each ScriptInfo payload field (and the spending
TxOutRef's txid/index) to every other Data kind and to wrong Constr
tag/arity, plus the ScriptContext-envelope rows (ctx tag, ctx arity
0/1/2/4, wrong-kind ctx) and TxInfo-envelope rows (15/17/0 fields,
wrong-kind TxInfo) for every route. Evaluate at default and -O1, with
and without --unchecked=ledger-context.

Expected: the valid context accepts; every mutated row rejects unless
ledger-context is off. A mutated row that accepts at default/-O1 with the
class on is a survey hole.

Usage:
  python3 scripts/test/family/ledgershape_survey.py \
    --bindir _build/install/default/bin --work /tmp/ls-work \
    --out /tmp/ls-results.json [--main-bindir T/cost-run/baseline-r17-wt/_build/install/default/bin]
    [--only pascard] [--skip-main]

The only evaluator is the fixed pluc at
/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc.
Small probes need no queue; the full survey runs under T/bin/heavy.sh.
"""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
from dataclasses import dataclass
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[2]))

from cost.contexts import (  # noqa: E402
    Bytes,
    Constr,
    Integer,
    List,
    Map,
    named_context,
    purpose_context,
    render_arg,
)
from cost.evaluate import evaluate_arg  # noqa: E402

PLUC = "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"

PURPOSES = ("spending", "minting", "rewarding", "certifying", "voting", "proposing")

KIND_REPS = {
    "int": Integer(0),
    "bytes": Bytes(b""),
    "list": List(()),
    "map": Map(()),
    "constr": Constr(0, ()),
}


def kind_of(data) -> str:
    if isinstance(data, Integer):
        return "int"
    if isinstance(data, Bytes):
        return "bytes"
    if isinstance(data, List):
        return "list"
    if isinstance(data, Map):
        return "map"
    return "constr"


def wrong_kinds(data):
    own = kind_of(data)
    return [(k, v) for k, v in KIND_REPS.items() if k != own]


def replace(root, path, node):
    """Return root with the child at `path` (tuple of field indices) replaced."""
    if not path:
        return node
    index = path[0]
    if isinstance(root, Constr):
        fields = list(root.fields)
        fields[index] = replace(fields[index], path[1:], node)
        return Constr(root.tag, tuple(fields))
    raise TypeError(f"cannot descend into {type(root).__name__}")


def child(root, path):
    node = root
    for index in path:
        node = node.fields[index]
    return node


@dataclass
class Row:
    name: str
    context: object


def payload_rows(base) -> list[Row]:
    """Focused single-node mutations of the ScriptInfo payload and spent ref.

    ScriptInfo lives at root field 2 of the ScriptContext. Every row
    replaces exactly one node: the ScriptInfo itself, one direct payload
    field, or (for spending) a node of the TxOutRef subtree or the
    datum Maybe/datum. Names are ``payload.<dotted-path>:<mutation>``.
    """
    rows: list[Row] = []
    info_path = (2,)
    info = child(base, info_path)

    def add(name, ctx):
        rows.append(Row(name, ctx))

    for kind, rep in wrong_kinds(info):
        add(f"payload.root.2:wrong_kind_{kind}", replace(base, info_path, rep))
    add("payload.root.2:wrong_tag", replace(base, info_path, Constr(info.tag + 1, info.fields)))
    if info.fields:
        add(
            "payload.root.2:missing_field",
            replace(base, info_path, Constr(info.tag, info.fields[:-1])),
        )
    add(
        "payload.root.2:extra_field",
        replace(base, info_path, Constr(info.tag, info.fields + (Integer(0),))),
    )
    for i, field in enumerate(info.fields):
        fpath = (2, i)
        label = f"root.2.{i}"
        for kind, rep in wrong_kinds(field):
            add(f"payload.{label}:wrong_kind_{kind}", replace(base, fpath, rep))
        if isinstance(field, Constr):
            add(
                f"payload.{label}:wrong_tag",
                replace(base, fpath, Constr(field.tag + 1, field.fields)),
            )
            if field.fields:
                add(
                    f"payload.{label}:missing_field",
                    replace(base, fpath, Constr(field.tag, field.fields[:-1])),
                )
            add(
                f"payload.{label}:extra_field",
                replace(base, fpath, Constr(field.tag, field.fields + (Integer(0),))),
            )
        for sub in range(len(field.fields) if isinstance(field, Constr) else 0):
            spath = (2, i, sub)
            slabel = f"{label}.{sub}"
            subnode = child(base, spath)
            for kind, rep in wrong_kinds(subnode):
                add(f"payload.{slabel}:wrong_kind_{kind}", replace(base, spath, rep))
            if isinstance(subnode, Constr):
                add(
                    f"payload.{slabel}:wrong_tag",
                    replace(base, spath, Constr(subnode.tag + 1, subnode.fields)),
                )
                if subnode.fields:
                    add(
                        f"payload.{slabel}:missing_field",
                        replace(base, spath, Constr(subnode.tag, subnode.fields[:-1])),
                    )
                add(
                    f"payload.{slabel}:extra_field",
                    replace(base, spath, Constr(subnode.tag, subnode.fields + (Integer(0),))),
                )
    for leaf in [(2, 0, 0), (2, 0, 1), (2, 1)]:
        try:
            node = child(base, leaf)
        except (IndexError, AttributeError):
            continue
        label = "root." + ".".join(str(x) for x in leaf)
        for kind, rep in wrong_kinds(node):
            name = f"payload.{label}:wrong_kind_{kind}"
            if not any(r.name == name for r in rows):
                add(name, replace(base, leaf, rep))
    return rows


def envelope_rows(base) -> list[Row]:
    """ScriptContext-envelope and TxInfo-envelope mutations (lane 63r2 N1).

    ``payload_rows`` mutates only root field 2 (the ScriptInfo) and its
    subtree, so it never covers the fused walk's envelope section: the
    context tag/arity and the TxInfo envelope the gate re-homed
    (``purpose_gate.ml`` ctx tag, exact arity, TxInfo legs). Every route
    gets these rows: the context node itself at every wrong Data kind,
    tag 1, arities 0/1/2/4 (both 2-field splits), and the TxInfo node at
    every wrong kind, tag 1, and 15/17/0 fields, plus the ScriptInfo
    envelope (wrong kind/tag/arity, covering B1's si arity 0 row).
    Names match the review r1 adversarial probe so the two instruments
    compare row for row.
    """
    rows: list[Row] = []
    if not isinstance(base, Constr) or len(base.fields) != 3:
        return rows
    info, red, si = base.fields

    def add(name, ctx):
        rows.append(Row(name, ctx))

    def set_field(node, i, sub):
        fields = list(node.fields)
        fields[i] = sub
        return Constr(node.tag, tuple(fields))

    for kind, rep in wrong_kinds(base):
        add(f"ctx:kind_{kind}", rep)
    add("ctx:tag1", Constr(1, base.fields))
    add("ctx:arity0", Constr(0, ()))
    add("ctx:arity1_info", Constr(0, (info,)))
    add("ctx:arity2_info_red", Constr(0, (info, red)))
    add("ctx:arity2_red_si", Constr(0, (red, si)))
    add("ctx:arity4", Constr(0, base.fields + (Integer(0),)))
    for kind, rep in wrong_kinds(info):
        add(f"txinfo:kind_{kind}", set_field(base, 0, rep))
    add("txinfo:tag1", set_field(base, 0, Constr(1, info.fields)))
    add("txinfo:15", set_field(base, 0, Constr(0, info.fields[:-1])))
    add("txinfo:17", set_field(base, 0, Constr(0, info.fields + (Integer(0),))))
    add("txinfo:0", set_field(base, 0, Constr(0, ())))
    # ScriptInfo envelope: the fused walk proves si kind/tag/exact arity
    # before the payload, and the spent-ref prefix unwraps si_fields raw,
    # so si arity 0 faults there (B1's fifth row). Same names as the
    # review r1 adversarial probe.
    for kind, rep in wrong_kinds(si):
        add(f"si:kind_{kind}", set_field(base, 2, rep))
    for tag in range(0, 7):
        if isinstance(si, Constr) and tag != si.tag:
            add(f"si:tag{tag}_same_fields", set_field(base, 2, Constr(tag, si.fields)))
    if isinstance(si, Constr):
        add("si:arity0", set_field(base, 2, Constr(si.tag, ())))
        if si.fields:
            add("si:arity_minus1", set_field(base, 2, Constr(si.tag, si.fields[:-1])))
        add("si:arity_plus1", set_field(base, 2, Constr(si.tag, si.fields + (Integer(0),))))
        add("si:arity_plus1_dup", set_field(base, 2, Constr(si.tag, si.fields + (si.fields[0],))))
    return rows


@dataclass
class Program:
    id: str
    lang: str
    source: str
    base: str  # "purpose:<p>" or "named:<ctx>"


def programs() -> list[Program]:
    progs: list[Program] = []
    ledge = "test/family/ledgershape"
    for purpose in PURPOSES:
        progs.append(Program(f"cabol-unused-{purpose}", "cabol", f"{ledge}/cabol-unused-{purpose}.cabol", f"purpose:{purpose}"))
        progs.append(
            Program(
                f"pascard-unused-{purpose}", "pascard",
                f"{ledge}/pascard-unused-{purpose}.pascard", f"purpose:{purpose}",
            )
        )
        progs.append(
            Program(
                f"adabasic-unused-{purpose}", "adabasic",
                f"{ledge}/adabasic-unused-{purpose}.abas", f"purpose:{purpose}",
            )
        )
        progs.append(
            Program(
                f"karda-unused-{purpose}-always", "karda",
                f"{ledge}/karda-unused-{purpose}-always.karda", f"purpose:{purpose}",
            )
        )
        progs.append(
            Program(
                f"cardalog-unused-{purpose}", "cardalog",
                f"{ledge}/cardalog-unused-{purpose}.clog", f"purpose:{purpose}",
            )
        )
    progs.append(Program("karda-unused-spending", "karda", f"{ledge}/karda-unused-spending.karda", "named:vesting_claim"))
    progs.append(
        Program("karda-unused-spending-fc00", "karda", f"{ledge}/karda-unused-spending-fc00.karda", "purpose:spending")
    )
    progs.append(
        Program("locked-cabol", "cabol", "test/family/locked_fc01/family_vesting_claim.cabol", "named:vesting_claim")
    )
    progs.append(
        Program(
            "locked-pascard", "pascard", "test/family/locked_fc01/family_vesting_claim.pascard", "named:vesting_claim"
        )
    )
    progs.append(
        Program("locked-adabasic", "adabasic", "test/family/locked_fc01/family_vesting_claim.abas", "named:vesting_claim")
    )
    progs.append(
        Program("locked-karda", "karda", "test/family/locked_fc01/family_vesting_claim.karda", "named:vesting_claim")
    )
    progs.append(
        Program("locked-cardalog", "cardalog", "test/family/locked_fc01/family_vesting_claim.clog", "named:vesting_claim")
    )
    progs.append(
        Program(
            "port-pascard-fc01", "pascard", "examples/family/contracts/FC01-vesting/pascard/port.pascard",
            "named:vesting_claim",
        )
    )
    progs.append(
        Program(
            "port-pascard-fc04", "pascard", "examples/family/contracts/FC04-nft-mint-one-shot/pascard/port.pascard",
            "named:mint_one",
        )
    )
    progs.append(
        Program(
            "port-karda-fc01", "karda", "examples/family/contracts/FC01-vesting/karda/port.karda", "named:vesting_claim"
        )
    )
    progs.append(
        Program(
            "port-karda-fc04", "karda", "examples/family/contracts/FC04-nft-mint-one-shot/karda/port.karda",
            "named:mint_one",
        )
    )
    progs.append(
        Program(
            "port-adabasic-fc04", "adabasic", "examples/family/contracts/FC04-nft-mint-one-shot/adabasic/port.abas",
            "named:mint_one",
        )
    )
    progs.append(
        Program(
            "port-cabol-fc04", "cabol", "examples/family/contracts/FC04-nft-mint-one-shot/cabol/ref.cabol",
            "named:mint_cabol_auth",
        )
    )
    progs.append(
        Program(
            "port-cardalog-fc05", "cardalog", "examples/family/contracts/FC05-vault-claim-cancel/cardalog/dispatch.clog",
            "named:vault_family_claim",
        )
    )
    # Lane 61r2: routes and datum widths the round-1 survey missed (it
    # would not have caught review-r1 B1-B3). The general-route programs
    # are the public fallback for every named purpose; the FC06 dispatch
    # is the second spending dispatch route; rec3/ben_only pin the
    # declared-width (width-3 valid) and subset-read (width-1 valid)
    # datum handling.
    for purpose in PURPOSES:
        progs.append(
            Program(
                f"adabasic-general-{purpose}", "adabasic",
                f"{ledge}/adabasic-general-{purpose}.abas",
                f"purpose:{purpose}",
            )
        )
    progs.append(
        Program(
            "port-cardalog-fc06", "cardalog", "examples/family/contracts/FC06-htlc-hashlock/cardalog/dispatch.clog",
            "named:htlc_family_claim",
        )
    )
    progs.append(
        Program(
            "pascard-rec3", "pascard", f"{ledge}/pascard-rec3.pascard",
            "named:vesting_claim_datum3",
        )
    )
    progs.append(
        Program(
            "karda-ben-only", "karda", f"{ledge}/karda-ben-only.karda",
            "named:vesting_claim_datum1",
        )
    )
    return progs


CONFIGS = (
    ("default", []),
    ("o1", ["-O", "1"]),
    ("default-unchecked", ["UNCHECKED"]),
    ("o1-unchecked", ["-O", "1", "UNCHECKED"]),
)


def compile_argv(lang: str, bindir: Path, source: Path, out: Path, extra: list[str]) -> list[str]:
    exe = bindir / lang
    args = [str(exe), "compile", str(source), "-o", str(out)]
    for token in extra:
        if token == "UNCHECKED":
            if lang == "cabol":
                args += ["--unchecked", "ledger-context"]
            else:
                args += ["--unchecked=ledger-context"]
        else:
            args.append(token)
    return args


def base_context(spec: str):
    if spec.startswith("purpose:"):
        return purpose_context(spec[len("purpose:"):])
    if spec.startswith("named:"):
        return named_context(spec[len("named:"):])
    raise ValueError(f"bad base spec {spec!r}")


def run_one(
    prog: Program, config: str, flags: list[str], root: Path, bindir: Path, work: Path, timeout: int
) -> dict:
    out = work / f"{prog.id}.{config}.uplc"
    argv = compile_argv(prog.lang, bindir, root / prog.source, out, flags)
    try:
        proc = subprocess.run(argv, capture_output=True, timeout=timeout, check=False, cwd=root)
    except subprocess.TimeoutExpired:
        return {"id": prog.id, "config": config, "compile": "timeout", "argv": argv}
    if proc.returncode != 0 or not out.exists():
        return {
            "id": prog.id, "config": config, "compile": "fail",
            "argv": argv,
            "stderr": proc.stderr.decode("utf-8", "replace")[-2000:],
        }
    record: dict = {"id": prog.id, "config": config, "compile": "ok", "argv": argv}
    try:
        sizes_proc = subprocess.run(
            [PLUC, "--echo", "--output-format", "flat", str(out)],
            capture_output=True, timeout=timeout, check=False,
        )
        record["flat_bytes"] = len(sizes_proc.stdout) if sizes_proc.returncode == 0 else None
    except subprocess.TimeoutExpired:
        record["flat_bytes"] = None
    record["text_bytes"] = out.stat().st_size
    base = base_context(prog.base)
    valid = evaluate_arg(out, render_arg(base), pluc=PLUC, timeout=timeout)
    record["valid"] = {
        "verdict": valid["verdict"], "kind": valid.get("reject_kind"),
        "cpu": valid.get("cpu"), "memory": valid.get("memory"),
    }
    rows = []
    for row in payload_rows(base) + envelope_rows(base):
        result = evaluate_arg(out, render_arg(row.context), pluc=PLUC, timeout=timeout)
        rows.append(
            {
                "name": row.name, "verdict": result["verdict"],
                "kind": result.get("reject_kind"), "cpu": result.get("cpu"),
                "memory": result.get("memory"),
            }
        )
    record["rows"] = rows
    return record


def parse_args(argv: list[str]) -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Ledger-shape conformance survey.")
    parser.add_argument("--bindir", type=Path, required=True)
    parser.add_argument("--main-bindir", type=Path, default=None)
    parser.add_argument("--work", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    parser.add_argument("--only", default=None, help="Substring filter on program id.")
    parser.add_argument("--configs", default=None, help="Comma-separated subset of default,o1,default-unchecked,o1-unchecked.")
    parser.add_argument("--timeout", type=int, default=120)
    parser.add_argument("--skip-main", action="store_true")
    return parser.parse_args(argv)


def main(argv: list[str]) -> int:
    args = parse_args(argv)
    root = Path(__file__).resolve().parents[3]
    args.work.mkdir(parents=True, exist_ok=True)
    wanted = CONFIGS
    if args.configs:
        keep = set(args.configs.split(","))
        wanted = [c for c in CONFIGS if c[0] in keep]
    result: dict = {"programs": []}
    failures = 0
    for prog in programs():
        if args.only and args.only not in prog.id:
            continue
        for config, flags in wanted:
            record = run_one(prog, config, flags, root, args.bindir, args.work, args.timeout)
            if args.main_bindir is not None and not args.skip_main and record.get("compile") == "ok":
                main_work = args.work / "main"
                main_work.mkdir(exist_ok=True)
                main_record = run_one(prog, config, flags, root, args.main_bindir, main_work, args.timeout)
                record["main"] = {
                    "compile": main_record.get("compile"),
                    "flat_bytes": main_record.get("flat_bytes"),
                    "text_bytes": main_record.get("text_bytes"),
                    "valid": main_record.get("valid"),
                    "rows": main_record.get("rows"),
                }
            if record.get("compile") != "ok":
                failures += 1
                print(f"COMPILE-FAIL {prog.id} {config}", flush=True)
            else:
                holes = [r["name"] for r in record["rows"] if r["verdict"] == "accept"]
                print(f"{prog.id} {config}: valid={record['valid']['verdict']} holes={len(holes)}", flush=True)
                for name in holes:
                    print(f"  HOLE {name}", flush=True)
            result["programs"].append(record)
    args.out.write_text(json.dumps(result, indent=1, sort_keys=True) + "\n")
    print(f"wrote {args.out} failures={failures}", flush=True)
    return 0 if failures == 0 else 1


if __name__ == "__main__":
    raise SystemExit(main(sys.argv[1:]))

