#!/usr/bin/env python3
"""Attribute a UPLC program's evaluation cost to regions.

Runs the cost tracer (``src/tools/cost_trace``, default-off
instrumentation over the reference evaluator), costs the trace with
the pinned Plutus V3 cost model, cross-checks the totals against the
fixed evaluator, and prints a region table plus JSON.

Usage:
    python3 scripts/cost/attribute.py --uplc PROG.uplc --arg '(con data ...)'
    python3 scripts/cost/attribute.py --uplc PROG.uplc --context NAME
    python3 scripts/cost/attribute.py --uplc PROG.uplc --arg ... --map PROG.uplc.map

``--context`` names an accepting context from ``scripts/cost/contexts.py``.
``--map`` attaches source spans where a ``.uplc.map`` exists. All
subprocesses are bounded; the cross-check uses the fixed evaluator
given by ``--pluc`` (default ``pluc`` on PATH).
"""

from __future__ import annotations

import argparse
import json
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from cost import regions  # noqa: E402
from cost.contexts import named_context, render_arg  # noqa: E402
from cost.costmodel import CostModel  # noqa: E402
from cost.evaluate import evaluate_arg  # noqa: E402

FIXED_PLUC = (
    "/nix/store/yybh1d81dw57bafqgiwdqsv3by2bfkka-pluc-0.1.0/bin/pluc"
)
TRACER = (
    Path(__file__).resolve().parents[2]
    / "_build/default/src/tools/cost_trace/cost_trace_main.exe"
)


def run_tracer(tracer: str, uplc: str, arg: str, timeout: int) -> dict:
    try:
        proc = subprocess.run(
            [tracer, uplc, "--arg", arg],
            capture_output=True,
            text=True,
            timeout=timeout,
        )
    except subprocess.TimeoutExpired:
        raise SystemExit(f"tracer timed out after {timeout}s")
    except FileNotFoundError:
        raise SystemExit(f"tracer not found: {tracer}")
    if proc.returncode != 0:
        raise SystemExit(f"tracer failed: {proc.stderr[:500]}")
    return json.loads(proc.stdout)


def short(scope: str) -> str:
    decoded = regions.decode_name(scope)
    return decoded if len(decoded) <= 44 else decoded[:43] + "~"


def render_table(attribution: dict, spans: dict) -> str:
    lines = []
    total_cpu, total_mem = attribution["total"]
    lines.append(
        "outcome=%s total cpu=%d mem=%d residual cpu=%d mem=%d"
        % (
            attribution["outcome"],
            total_cpu,
            total_mem,
            attribution["residual"][0],
            attribution["residual"][1],
        )
    )
    lines.append(
        "%-14s %10s %7s %10s %7s  top scope" % ("region", "cpu", "%", "mem", "%")
    )
    for region in regions.REGIONS:
        data = attribution["regions"][region]
        top = attribution["top_scopes"].get(region, [])
        first = short(top[0][1]) if top else "-"
        lines.append(
            "%-14s %10d %6.1f%% %10d %6.1f%%  %s"
            % (region, data["cpu"], data["cpu_pct"], data["mem"],
               data["mem_pct"], first)
        )
    lines.append("top builtins by total cpu (all calls aggregated):")
    for cpu, name, count in attribution["top_builtin_totals_cpu"][:6]:
        lines.append("  %10d %-22s x%d" % (cpu, name, count))
    lines.append("top builtins by total mem (all calls aggregated):")
    for mem, name, count in attribution["top_builtin_totals_mem"][:6]:
        lines.append("  %10d %-22s x%d" % (mem, name, count))
    lines.append("top individual builtin calls by cpu:")
    for cpu, name, scope in attribution["top_builtins_cpu"][:6]:
        lines.append("  %10d %-22s %s" % (cpu, name, short(scope)))
    if spans:
        lines.append(
            "spans: %d/%d scopes resolved via map"
            % (spans["resolved"], spans["total"])
        )
    return "\n".join(lines)


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--uplc", required=True)
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--arg", default=None, help="UPLC Data argument text.")
    group.add_argument("--context", default=None,
                       help="Named context from scripts/cost/contexts.py.")
    parser.add_argument("--map", default=None, dest="map_path",
                        help="Optional .uplc.map for source spans.")
    parser.add_argument("--pluc", default="pluc")
    parser.add_argument("--tracer", default=str(TRACER))
    parser.add_argument("--timeout", type=int, default=120)
    parser.add_argument("--json-out", default=None)
    args = parser.parse_args(argv)

    arg = args.arg
    if args.context is not None:
        arg = render_arg(named_context(args.context))
    trace = run_tracer(args.tracer, args.uplc, arg, args.timeout)
    model = CostModel()
    attribution = regions.attribute_trace(trace, model)
    spans = None
    if args.map_path is not None:
        attribution = regions.attach_spans(
            attribution, regions.load_uplc_map(args.map_path))
        spans = {
            "resolved": attribution["spans_resolved"],
            "total": attribution["spans_total"],
        }

    pluc = evaluate_arg(Path(args.uplc), arg, pluc=args.pluc,
                        timeout=args.timeout)
    cross = {
        "pluc": args.pluc,
        "verdict": pluc["verdict"],
        "cpu": pluc["cpu"],
        "memory": pluc["memory"],
        "cpu_residual": (pluc["cpu"] - attribution["total"][0]
                         if pluc["cpu"] is not None else None),
        "mem_residual": (pluc["memory"] - attribution["total"][1]
                         if pluc["memory"] is not None else None),
        "outcome_match": (pluc["verdict"] == "accept"
                          and trace.get("outcome") == "unit"),
    }
    output = {
        "uplc": args.uplc,
        "outcome": attribution["outcome"],
        "total": attribution["total"],
        "residual": attribution["residual"],
        "regions": attribution["regions"],
        "top_scopes": attribution["top_scopes"],
        "scope_deciders": attribution["scope_deciders"],
        "builtin_totals": attribution["builtin_totals"],
        "top_builtin_totals_cpu": attribution["top_builtin_totals_cpu"],
        "top_builtin_totals_mem": attribution["top_builtin_totals_mem"],
        "top_builtins_cpu": attribution["top_builtins_cpu"],
        "top_builtins_mem": attribution["top_builtins_mem"],
        "cross_check": cross,
    }
    if spans is not None:
        output["spans"] = spans
        output["scope_spans"] = attribution["scope_spans"]
        output["span_via"] = attribution["span_via"]
    print(render_table(attribution, spans))
    print("pluc cross-check: verdict=%s cpu=%s mem=%s d_cpu=%s d_mem=%s "
          "outcome_match=%s"
          % (cross["verdict"], cross["cpu"], cross["memory"],
             cross["cpu_residual"], cross["mem_residual"],
             cross["outcome_match"]))
    if args.json_out is not None:
        Path(args.json_out).write_text(json.dumps(output, indent=1) + "\n")
    if cross["cpu_residual"] not in (0, None) or cross["mem_residual"] not in (
        0,
        None,
    ):
        return 2
    return 0


if __name__ == "__main__":
    sys.exit(main())
