#!/usr/bin/env python3
"""Repeated list-walk and record-decode measurement from trace identities.

Reads a cost-trace carrying per-argument identities (see
``src/backend/eval_cost.ml``: object ``id``, structural ``hash``, and
list ``spine``/``tail`` numbers) and reconstructs:

- list walks: chains of ``tailList``/``headList``/``nullList``/
  ``chooseList`` calls linked by spine/tail identity, segmented into
  walks that advance down one tail chain;
- repeated walks: ``(spine, op-class)`` visits already reached by an
  earlier walk, costed exactly (the walk builtins plus the
  ``ifThenElse`` that immediately follows a repeated emptiness test in
  the same scope), plus the force/apply steps of scopes whose walk
  visits are all repeats;
- repeated decodes: ``unConstrData`` calls on the same Data object
  beyond the first, plus ``fstPair``/``sndPair`` re-projections of
  same-valued pairs beyond the first call per (builtin, pair-hash).

Op classes: ``empty`` (``nullList``/``chooseList``), ``head``
(``headList``), ``tail`` (``tailList``). A ``nullList`` followed by a
``tailList`` on one spine is one position visit (test, then advance),
not a repeat.

A call is a repeat visit only when its walk reached it over ground an
earlier walk already covered: every spine on the current walk's path
to (and including) this call's spine was already visited before this
walk started, AND the same ``(spine, op-class)`` was already computed
(either walk). A fresh chain's terminal emptiness test is therefore
first-visit work even though the shared empty spine was seen before:
no earlier walk traversed this walk's prefix. Conversely a lone
re-check or re-read on a fully explored chain is a repeat.

CEK steps aggregate per scope in the trace, so per-call step costs are
not exact: scopes whose walk visits are all repeats contribute their
force/apply steps exactly at scope granularity; every other scope's
steps are reported as context and stay out of the bound.

Distinct lists are head spines (spines no other spine points to as its
tail); the shared empty terminal never merges chains. Each walk counts
toward the head reached by climbing incoming links from its start
spine; a re-descent into an explored chain counts toward that chain's
head.

Usage:
    python3 scripts/cost/reuse.py --uplc PROG.uplc --context NAME
    python3 scripts/cost/reuse.py --uplc PROG.uplc --arg '(con data ...)'
    python3 scripts/cost/reuse.py --trace TRACE.json
    [--map PROG.uplc.map] [--json-out OUT.json]
"""

from __future__ import annotations

import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from cost import regions  # noqa: E402
from cost.contexts import named_context, render_arg  # noqa: E402
from cost.costmodel import (  # noqa: E402
    CostModel,
    builtin_sizes,
    step_cost,
)

WALK_BUILTINS = ("tailList", "headList", "nullList", "chooseList")

EMPTY_TESTS = ("nullList", "chooseList")

_OPT_SUFFIX = re.compile(r"_\d+$")


def op_class(name: str) -> str:
    if name in EMPTY_TESTS:
        return "empty"
    if name == "headList":
        return "head"
    if name == "tailList":
        return "tail"
    raise ValueError(f"not a walk builtin: {name}")


def call_cost(model, call: dict) -> tuple[int, int]:
    return model.builtin_cost(
        call["name"], *builtin_sizes(call["name"], call.get("sizes", []))
    )


def spine_of(call: dict):
    ident = call.get("ident", [])
    if not ident:
        return None
    spine = ident[0].get("spine")
    return spine


def resolve_span(scope: str, uplc_map: dict | None):
    """Mirror regions.attach_spans for one scope: (spans, via)."""
    if uplc_map is None:
        return ([], "none")
    names = uplc_map.get("names", {})
    hits = names.get(scope, [])
    if hits:
        return (hits, "exact")
    stem = _OPT_SUFFIX.sub("", scope)
    if stem != scope:
        hits = names.get(stem, [])
        return (hits, "stem" if hits else "none")
    return ([], "none")


def analyze_trace(trace: dict, model, uplc_map: dict | None = None) -> dict:
    calls = trace.get("builtins", [])
    steps_by_scope = trace.get("steps_by_scope", {})

    # Spine -> tail-spine links from every list argument.
    tail_of: dict[int, int] = {}
    for call in calls:
        spine = spine_of(call)
        if spine and spine.get("tail") is not None:
            tail_of[spine["id"]] = spine["tail"]

    walks: list[dict] = []
    cur: dict | None = None
    visited: set[int] = set()
    touched: set[tuple[str, int]] = set()

    def close_walk() -> None:
        nonlocal cur
        if cur is None:
            return
        visited.update(cur["path"])
        touched.update(cur["local"])
        walks.append(cur)
        cur = None

    indexed_repeat: set[int] = set()
    for index, call in enumerate(calls):
        name = call["name"]
        if name not in WALK_BUILTINS:
            continue
        spine = spine_of(call)
        if spine is None:
            continue
        sid = spine["id"]
        cls = op_class(name)
        continues = (
            cur is not None
            and (
                sid == cur["tip"]
                or sid == tail_of.get(cur["tip"])
                or sid in cur["path"]
            )
        )
        if not continues:
            close_walk()
            cur = {
                "scope": (call.get("scope") or ["<top>"])[0],
                "stack": list(call.get("scope") or ["<top>"]),
                "tip": sid,
                "start": sid,
                "base_visited": set(visited),
                "base_touched": set(touched),
                "path": [],
                "local": set(),
                "calls": [],
                "tails": 0,
            }
        assert cur is not None
        if sid == tail_of.get(cur["tip"]):
            cur["tip"] = sid
        if name == "tailList":
            cur["tails"] += 1
        if sid not in cur["path"]:
            cur["path"].append(sid)
        on_old_ground = all(s in cur["base_visited"] for s in cur["path"])
        repeat = (cls, sid) in cur["local"] or (
            on_old_ground and (cls, sid) in cur["base_touched"]
        )
        cur["local"].add((cls, sid))
        cur["calls"].append(index)
        if repeat:
            indexed_repeat.add(index)
    close_walk()

    for walk in walks:
        walk["positions"] = list(walk["path"])
        walk["repeat"] = sorted(index for index in walk["calls"]
                                if index in indexed_repeat)
        del walk["path"]
        del walk["local"]
        del walk["base_visited"]
        del walk["base_touched"]
        region, decider = regions.resolve_scope(walk["stack"])
        walk["region"] = region
        walk["decider"] = decider
        spans, via = resolve_span(walk["scope"], uplc_map)
        walk["spans"] = spans
        walk["span_via"] = via

    # Paired branch: an ifThenElse immediately following a repeated
    # emptiness test in the same scope branches on a re-walked position.
    branch_repeat: set[int] = set()
    for index, call in enumerate(calls):
        if call["name"] != "ifThenElse" or index == 0:
            continue
        prev = calls[index - 1]
        if (
            prev["name"] in EMPTY_TESTS
            and prev.get("scope") == call.get("scope")
            and index - 1 in indexed_repeat
        ):
            branch_repeat.add(index)

    repeat_walk_cpu = 0
    repeat_walk_mem = 0
    repeat_calls: list[dict] = []
    for index in sorted(indexed_repeat | branch_repeat):
        call = calls[index]
        cpu, mem = call_cost(model, call)
        repeat_walk_cpu += cpu
        repeat_walk_mem += mem
        spine = spine_of(call)
        repeat_calls.append(
            {
                "index": index,
                "name": call["name"],
                "scope": (call.get("scope") or ["<top>"])[0],
                "kind": ("branch-repeat"
                         if index in branch_repeat and index not in indexed_repeat
                         else "walk-repeat"),
                "spine": spine["id"] if spine else None,
                "cpu": cpu,
                "mem": mem,
            }
        )

    # Scope-step context: visits per scope; force/apply steps of scopes
    # whose walk visits are all repeats belong to re-walks exactly at
    # scope granularity.
    scope_visits: dict[str, dict] = {}
    for index, call in enumerate(calls):
        if call["name"] not in WALK_BUILTINS or spine_of(call) is None:
            continue
        scope = (call.get("scope") or ["<top>"])[0]
        entry = scope_visits.setdefault(scope, {"visits": 0, "repeats": 0})
        entry["visits"] += 1
        if index in indexed_repeat:
            entry["repeats"] += 1
    repeat_scope_step_cpu = 0
    repeat_scope_step_mem = 0
    scope_steps: dict[str, dict] = {}
    for scope, kinds in steps_by_scope.items():
        detail = {}
        cpu_total = 0
        mem_total = 0
        for kind, count in kinds.items():
            cpu, mem = step_cost(model, kind)
            detail[kind] = {"count": count, "cpu": cpu * count,
                            "mem": mem * count}
            cpu_total += cpu * count
            mem_total += mem * count
        visits = scope_visits.get(scope, {"visits": 0, "repeats": 0})
        attributable = (
            visits["visits"] > 0 and visits["repeats"] == visits["visits"]
        )
        fa_cpu = 0
        fa_mem = 0
        if attributable:
            for kind in ("force", "apply"):
                if kind in detail:
                    fa_cpu += detail[kind]["cpu"]
                    fa_mem += detail[kind]["mem"]
            repeat_scope_step_cpu += fa_cpu
            repeat_scope_step_mem += fa_mem
        scope_steps[scope] = {
            "steps": detail,
            "visits": visits["visits"],
            "repeats": visits["repeats"],
            "repeat_scope": attributable,
            "repeat_force_apply_cpu": fa_cpu,
            "repeat_force_apply_mem": fa_mem,
        }

    # Record decodes: unConstrData grouped by scrutinee object id.
    decodes: list[dict] = []
    decode_repeat_cpu = 0
    decode_repeat_mem = 0
    by_oid: dict[int, list[int]] = {}
    for index, call in enumerate(calls):
        if call["name"] != "unConstrData":
            continue
        ident = (call.get("ident") or [{}])[0]
        if ident.get("id") is None:
            continue
        by_oid.setdefault(ident["id"], []).append(index)
    for oid, indexes in sorted(by_oid.items()):
        first = calls[indexes[0]]
        region, decider = regions.resolve_scope(first.get("scope") or [])
        spans, via = resolve_span(
            (first.get("scope") or ["<top>"])[0], uplc_map)
        rep_cpu = 0
        rep_mem = 0
        for index in indexes[1:]:
            cpu, mem = call_cost(model, calls[index])
            rep_cpu += cpu
            rep_mem += mem
        decode_repeat_cpu += rep_cpu
        decode_repeat_mem += rep_mem
        decodes.append(
            {
                "oid": oid,
                "hash": (first.get("ident") or [{}])[0].get("hash"),
                "n_decodes": len(indexes),
                "scopes": sorted(
                    set((c.get("scope") or ["<top>"])[0]
                        for c in (calls[i] for i in indexes))
                ),
                "region": region,
                "decider": decider,
                "spans": spans,
                "span_via": via,
                "repeat_cpu": rep_cpu,
                "repeat_mem": rep_mem,
            }
        )

    # Re-projections: fstPair/sndPair grouped by pair value hash; every
    # call beyond the first per (builtin, hash) re-projects.
    reprojections: list[dict] = []
    reproject_cpu = 0
    reproject_mem = 0
    by_pair: dict[tuple[str, str], list[int]] = {}
    for index, call in enumerate(calls):
        if call["name"] not in ("fstPair", "sndPair"):
            continue
        ident = (call.get("ident") or [{}])[0]
        if ident.get("hash") is None:
            continue
        by_pair.setdefault((call["name"], ident["hash"]), []).append(index)
    for (name, hash_value), indexes in sorted(by_pair.items()):
        if len(indexes) < 2:
            continue
        oids = sorted(
            set((calls[i].get("ident") or [{}])[0].get("id")
                for i in indexes)
        )
        rep_cpu = 0
        rep_mem = 0
        for index in indexes[1:]:
            cpu, mem = call_cost(model, calls[index])
            rep_cpu += cpu
            rep_mem += mem
        reproject_cpu += rep_cpu
        reproject_mem += rep_mem
        first = calls[indexes[0]]
        region, decider = regions.resolve_scope(first.get("scope") or [])
        reprojections.append(
            {
                "builtin": name,
                "hash": hash_value,
                "n_calls": len(indexes),
                "n_oids": len(oids),
                "scopes": sorted(
                    set((c.get("scope") or ["<top>"])[0]
                        for c in (calls[i] for i in indexes))
                ),
                "region": region,
                "decider": decider,
                "repeat_cpu": rep_cpu,
                "repeat_mem": rep_mem,
            }
        )

    # Distinct lists are head spines: spines no other spine points to
    # as its tail. Each walk counts toward the head reached by climbing
    # incoming links from its start spine; a climb that forks (a shared
    # tail with several parents) stays at the fork spine and is flagged.
    incoming: dict[int, list[int]] = {}
    for sid, tail in tail_of.items():
        incoming.setdefault(tail, []).append(sid)

    def head_of(start: int) -> tuple[int, bool]:
        cur = start
        seen = {start}
        while True:
            parents = incoming.get(cur, [])
            if len(parents) != 1 or parents[0] in seen:
                return (cur, len(parents) > 1)
            cur = parents[0]
            seen.add(cur)

    head_walks: dict[int, list[int]] = {}
    head_shared: dict[int, bool] = {}
    for ordinal, walk in enumerate(walks):
        head, shared = head_of(walk["start"])
        head_walks.setdefault(head, []).append(ordinal)
        head_shared[head] = head_shared.get(head, False) or shared
    lists = []
    for head, ordinals in sorted(head_walks.items()):
        members = sorted(
            set(sid for o in ordinals for sid in walks[o]["positions"])
        )
        first_walk = walks[ordinals[0]]
        lists.append(
            {
                "head_spine": head,
                "shared_tail": head_shared[head],
                "n_spines": len(members),
                "n_walks": len(ordinals),
                "n_repeat_walks": sum(
                    1 for o in ordinals if walks[o]["repeat"]
                ),
                "max_depth_tails": max(walks[o]["tails"] for o in ordinals),
                "walk_ordinals": ordinals,
                "scope": first_walk["scope"],
                "stack": first_walk["stack"],
                "region": first_walk["region"],
                "decider": first_walk["decider"],
                "spans": first_walk["spans"],
                "span_via": first_walk["span_via"],
            }
        )

    return {
        "outcome": trace.get("outcome"),
        "n_walks": len(walks),
        "n_lists": len(lists),
        "walks": walks,
        "lists": lists,
        "repeat_walk_cpu": repeat_walk_cpu,
        "repeat_walk_mem": repeat_walk_mem,
        "repeat_scope_step_cpu": repeat_scope_step_cpu,
        "repeat_scope_step_mem": repeat_scope_step_mem,
        "repeat_calls": repeat_calls,
        "n_repeated_decodes": sum(d["n_decodes"] - 1 for d in decodes),
        "decode_repeat_cpu": decode_repeat_cpu,
        "decode_repeat_mem": decode_repeat_mem,
        "decodes": decodes,
        "reproject_cpu": reproject_cpu,
        "reproject_mem": reproject_mem,
        "reprojections": reprojections,
        "scope_steps": scope_steps,
    }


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


def render_table(analysis: dict) -> str:
    lines = []
    lines.append(
        "outcome=%s walks=%d lists=%d repeat_walk cpu=%d mem=%d "
        "(+repeat-scope force/apply cpu=%d mem=%d) "
        "decode_repeat cpu=%d mem=%d reproject cpu=%d mem=%d"
        % (
            analysis["outcome"],
            analysis["n_walks"],
            analysis["n_lists"],
            analysis["repeat_walk_cpu"],
            analysis["repeat_walk_mem"],
            analysis["repeat_scope_step_cpu"],
            analysis["repeat_scope_step_mem"],
            analysis["decode_repeat_cpu"],
            analysis["decode_repeat_mem"],
            analysis["reproject_cpu"],
            analysis["reproject_mem"],
        )
    )
    lines.append("repeated lists (walks, max tail depth, scope, region):")
    for lst in analysis["lists"]:
        span = (
            ("%s:%d" % (lst["spans"][0][0].split("/")[-1],
                        lst["spans"][0][1])
             + " via-" + lst["span_via"])
            if lst["spans"] else "span-" + lst["span_via"]
        )
        lines.append(
            "  walks=%d depth=%d %-40s %-14s %s"
            % (
                lst["n_walks"],
                lst["max_depth_tails"],
                lst["scope"][:40],
                lst["region"],
                span,
            )
        )
    lines.append("repeated decodes (decodes, scope, region):")
    for dec in analysis["decodes"]:
        if dec["n_decodes"] < 2:
            continue
        lines.append(
            "  x%d cpu=%d %-40s %s"
            % (
                dec["n_decodes"],
                dec["repeat_cpu"],
                dec["scopes"][0][:40] if dec["scopes"] else "-",
                dec["region"],
            )
        )
    return "\n".join(lines)


def main(argv=None) -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--uplc", default=None)
    group = parser.add_mutually_exclusive_group()
    group.add_argument("--arg", default=None, help="UPLC Data argument text.")
    group.add_argument("--context", default=None,
                       help="Named context from scripts/cost/contexts.py.")
    parser.add_argument("--trace", default=None,
                        help="Saved cost-trace JSON (skips the tracer).")
    parser.add_argument("--map", default=None, dest="map_path")
    parser.add_argument("--tracer", default=str(
        Path(__file__).resolve().parents[2]
        / "_build/default/src/tools/cost_trace/cost_trace_main.exe"))
    parser.add_argument("--timeout", type=int, default=120)
    parser.add_argument("--json-out", default=None)
    args = parser.parse_args(argv)

    if args.trace is not None:
        trace = json.loads(Path(args.trace).read_text(encoding="utf-8"))
    else:
        if args.uplc is None or (args.arg is None and args.context is None):
            parser.error("--uplc with --arg/--context, or --trace")
        arg = args.arg
        if args.context is not None:
            arg = render_arg(named_context(args.context))
        trace = run_tracer(args.tracer, args.uplc, arg, args.timeout)
    uplc_map = None
    if args.map_path is not None:
        uplc_map = regions.load_uplc_map(args.map_path)
    model = CostModel()
    analysis = analyze_trace(trace, model, uplc_map)
    print(render_table(analysis))
    if args.json_out is not None:
        Path(args.json_out).write_text(
            json.dumps(analysis, indent=1) + "\n")
    return 0


if __name__ == "__main__":
    sys.exit(main())
