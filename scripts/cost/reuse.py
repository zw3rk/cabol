#!/usr/bin/env python3
"""Repeated list-walk and record-decode measurement from trace identities.

Reads a cost-trace carrying per-argument identities (see
``src/backend/eval_cost.ml``: object ``id``, structural ``hash``, and
list ``spine``/``tail`` numbers) and reconstructs:

- list walks: chains of ``tailList``/``headList``/``nullList``/
  ``chooseList`` calls linked by spine/tail identity, segmented into
  single descents that advance down one tail chain;
- repeated walks: repeated operations on identified chains, costed
  exactly (walk builtins only);
- repeated decodes: ``unConstrData`` calls on the same Data object
  beyond the first, plus ``fstPair``/``sndPair`` re-projections of
  same-valued pairs beyond the first call per (builtin, pair-hash);
- equal-value re-walks: a walk operation (same op classes) on a
  NONEMPTY spine whose (op class, list structural hash) already ran
  on a DIFFERENT spine earlier in the trace, and which is not
  already an exact identity repeat. Costed exactly with the same
  walk-builtin cost model, kept separate from the exact-repeat
  totals.

The equal-value category is value-level, not identity: independently
built equal lists match (an equal value re-read), and the terminal
empty list's one shared hash never counts (terminal operations are
excluded). It is an upper bound on what sharing one decode can
remove, since equal values reached through genuinely separate reads
need not share one decode.

Op classes: ``empty`` (``nullList``/``chooseList``), ``head``
(``headList``), ``tail`` (``tailList``). A ``nullList`` followed by a
``tailList`` on one spine is one position visit (test, then advance),
not a repeat.

Identity rules (round-1 review corrections):

- A nonempty spine id identifies physical list cells (``mkCons`` and
  ``unConstrData`` allocate fresh spines; separately built equal lists
  carry distinct spine ids). The same ``(spine, op-class)`` on a
  nonempty spine is the same operation again, no matter which prefix
  the current descent started from: repeated operations on a shared
  nonempty suffix reached through a new prefix count.
- The terminal empty spine is one global object shared by every empty
  list, so it establishes no identity by itself. A terminal emptiness
  test is an exact repeat only when the same wrapper (constant object
  id) was emptiness-tested before: a genuine re-check of one
  identified object. A terminal test over fresh descent ground with a
  fresh wrapper is a first visit (distinct empty lists stay distinct).
  A terminal test with a fresh wrapper reached by descending already
  explored chain ground cannot be resolved from this trace (fresh tail
  wrappers are allocated per descent, so a re-descent terminal and an
  unrelated fresh empty are indistinguishable): it is reported as an
  ``ambiguous`` terminal observation and stays out of exact costs.
- Branches and CEK scope steps carry no value-dependence information
  in the trace (an adjacent ``ifThenElse`` may consume an unrelated
  constant; a repeat-only scope may still run unrelated
  force/apply work), so they never enter exact costs. An
  ``ifThenElse`` immediately following an emptiness test in the same
  scope, and the force/apply steps of scopes containing repeat visits,
  are reported separately as labelled context/upper-bound observations.
- A walk is one descent: it continues only on the same spine (test
  then advance/read at one position, including the intended head read
  after an advance) or on the tail of its tip. A rewind to an earlier
  path spine, a restart from another chain, or a repeated tail
  operation at the same spine position opens a new descent:
  re-executing ``tailList`` on one spine descends the same prefix
  again instead of advancing down the chain.
- A walk's depth is the prefix depth reached, computed from its spine
  positions (one per position beyond the start), not from the executed
  tail-call count. A tail operation reaches its result position even
  when no later call reads there, so that result position counts.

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
    # (op-class, spine-id) computed on nonempty spines: spine identity
    # is object identity, so these operations are established repeats
    # wherever they reappear, including through a new prefix.
    seen_op: set[tuple[str, int]] = set()
    # Wrapper (constant object) ids emptiness-tested on the terminal
    # spine: the only exact terminal-identity signal in the trace.
    seen_empty_wrap: set[int] = set()
    # Nonempty spine ids visited by closed walks, for terminal
    # provenance (whether a fresh-wrapper terminal was reached over
    # already explored chain ground).
    seen_spines: set[int] = set()
    # (op-class, list structural hash) -> nonempty spine ids executed
    # so far, in trace order. A later walk operation with an already
    # seen (op class, hash) on a different spine re-walks an equal
    # value: value-level, not identity (independently built equal
    # lists share hashes with distinct spines). Terminal operations
    # never enter this map: the terminal empty list has one shared
    # hash across every empty list.
    seen_value: dict[tuple[str, str], set[int]] = {}
    # Nonempty walk-op indexes that re-walk an equal value on a
    # different spine without being an exact identity repeat.
    equal_value_indices: set[int] = set()

    def close_walk() -> None:
        nonlocal cur
        if cur is None:
            return
        seen_op.update(cur["local"])
        seen_empty_wrap.update(cur["local_empty_wrap"])
        seen_spines.update(
            sid for (_cls, sid) in cur["local"]
        )
        walks.append(cur)
        cur = None

    # Non-repeat terminal emptiness tests, labelled: "first-visit"
    # (distinct object over fresh ground) or "ambiguous" (fresh wrapper
    # reached over explored chain ground: the trace cannot establish
    # whether it re-checks the chain terminal or a distinct empty).
    terminal_context: list[dict] = []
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
        terminal = spine.get("tail") is None
        wid = (call.get("ident") or [{}])[0].get("id")
        # One descent: same spine (test then advance/read at one
        # position) or the tail of the tip. A rewind to an earlier
        # path spine, or a jump to another chain, opens a new descent.
        continues = (
            cur is not None
            and (
                sid == cur["tip"]
                or sid == tail_of.get(cur["tip"])
            )
        )
        # A repeated tail operation at the same spine position opens a
        # new descent even though the spine still equals the tip:
        # re-executing tailList does not advance down the chain, it
        # descends the same prefix again.
        if name == "tailList" and cur is not None and sid in cur["tail_at"]:
            close_walk()
            continues = False
        if not continues:
            close_walk()
            cur = {
                "scope": (call.get("scope") or ["<top>"])[0],
                "stack": list(call.get("scope") or ["<top>"]),
                "tip": sid,
                "start": sid,
                "base_seen_spines": set(seen_spines),
                "path": [],
                "local": set(),
                "local_empty_wrap": set(),
                "calls": [],
                "tails": 0,
                "tail_at": set(),
            }
        assert cur is not None
        if sid == tail_of.get(cur["tip"]):
            cur["tip"] = sid
        if name == "tailList":
            cur["tails"] += 1
            cur["tail_at"].add(sid)
        if sid not in cur["path"]:
            cur["path"].append(sid)
        if name == "tailList":
            # The descent reaches the tail result position whether or
            # not a later call reads there.
            result = spine.get("tail")
            if result is not None and result not in cur["path"]:
                cur["path"].append(result)
        cur["calls"].append(index)
        if terminal:
            if (
                wid is not None
                and (wid in cur["local_empty_wrap"]
                     or wid in seen_empty_wrap)
            ):
                indexed_repeat.add(index)
            else:
                prefix = [s for s in cur["path"] if s != sid]
                status = (
                    "ambiguous"
                    if any(s in cur["base_seen_spines"] for s in prefix)
                    else "first-visit"
                )
                cpu, mem = call_cost(model, call)
                terminal_context.append(
                    {
                        "index": index,
                        "name": name,
                        "scope": (call.get("scope") or ["<top>"])[0],
                        "spine": sid,
                        "wrapper": wid,
                        "status": status,
                        "cpu": cpu,
                        "mem": mem,
                    }
                )
            if wid is not None:
                cur["local_empty_wrap"].add(wid)
        else:
            hval = (call.get("ident") or [{}])[0].get("hash")
            if (cls, sid) in cur["local"] or (cls, sid) in seen_op:
                indexed_repeat.add(index)
            elif hval is not None and any(
                s != sid for s in seen_value.get((cls, hval), ())
            ):
                equal_value_indices.add(index)
            cur["local"].add((cls, sid))
            if hval is not None:
                seen_value.setdefault((cls, hval), set()).add(sid)
    close_walk()

    for walk in walks:
        walk["positions"] = list(walk["path"])
        # Depth is the prefix depth reached by this descent: one per
        # spine position beyond the start, including tail result
        # positions, not the executed tail-call count and not an
        # accumulation across descents.
        walk["depth"] = len(walk["positions"]) - 1
        walk["repeat"] = sorted(index for index in walk["calls"]
                                if index in indexed_repeat)
        del walk["path"]
        del walk["local"]
        del walk["local_empty_wrap"]
        del walk["tail_at"]
        del walk["base_seen_spines"]
        region, decider = regions.resolve_scope(walk["stack"])
        walk["region"] = region
        walk["decider"] = decider
        spans, via = resolve_span(walk["scope"], uplc_map)
        walk["spans"] = spans
        walk["span_via"] = via

    # Branch context only: an ifThenElse immediately following an
    # emptiness test in the same scope may or may not consume that
    # test's result (adjacency is not dependence), so it never enters
    # exact costs. It is reported with whether the preceding test was
    # an exact repeat, for upper-bound reading.
    branch_context: list[dict] = []
    for index, call in enumerate(calls):
        if call["name"] != "ifThenElse" or index == 0:
            continue
        prev = calls[index - 1]
        if (
            prev["name"] in EMPTY_TESTS
            and prev.get("scope") == call.get("scope")
        ):
            cpu, mem = call_cost(model, call)
            branch_context.append(
                {
                    "index": index,
                    "scope": (call.get("scope") or ["<top>"])[0],
                    "cpu": cpu,
                    "mem": mem,
                    "test_index": index - 1,
                    "test_repeat": (index - 1) in indexed_repeat,
                }
            )

    # Exact repeat cost: repeated walk builtins only.
    repeat_walk_cpu = 0
    repeat_walk_mem = 0
    repeat_calls: list[dict] = []
    for index in sorted(indexed_repeat):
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
                "kind": "walk-repeat",
                "spine": spine["id"] if spine else None,
                "cpu": cpu,
                "mem": mem,
            }
        )

    # Equal-value re-walk cost: walk builtins only, same cost model
    # as exact repeats. Disjoint from indexed_repeat by construction
    # (exact repeats take the first branch above and never enter
    # equal_value_indices), so exact totals are unchanged.
    equal_value_walk_cpu = 0
    equal_value_walk_mem = 0
    equal_value_calls: list[dict] = []
    for index in sorted(equal_value_indices):
        call = calls[index]
        cpu, mem = call_cost(model, call)
        equal_value_walk_cpu += cpu
        equal_value_walk_mem += mem
        spine = spine_of(call)
        equal_value_calls.append(
            {
                "index": index,
                "name": call["name"],
                "scope": (call.get("scope") or ["<top>"])[0],
                "kind": "equal-value-walk",
                "spine": spine["id"] if spine else None,
                "cpu": cpu,
                "mem": mem,
            }
        )

    # Scope-step context only: CEK steps aggregate per scope and a
    # scope with only repeated walk visits may still run unrelated
    # force/apply work, so no scope steps enter exact costs. Scopes
    # containing repeat visits report their force/apply steps as an
    # upper-bound observation.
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
        has_repeats = visits["repeats"] > 0
        context_cpu = 0
        context_mem = 0
        if has_repeats:
            for kind in ("force", "apply"):
                if kind in detail:
                    context_cpu += detail[kind]["cpu"]
                    context_mem += detail[kind]["mem"]
        scope_steps[scope] = {
            "steps": detail,
            "visits": visits["visits"],
            "repeats": visits["repeats"],
            "repeat_scope": False,
            "repeat_force_apply_cpu": 0,
            "repeat_force_apply_mem": 0,
            "context_force_apply_cpu": context_cpu,
            "context_force_apply_mem": context_mem,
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

    # Value-level reuse bound: exact repeated walks plus repeated
    # decodes and re-projections plus equal-value re-walks. An upper
    # bound on what sharing one decode can remove, not an identity
    # measurement.
    value_reuse_bound_cpu = (
        repeat_walk_cpu
        + decode_repeat_cpu
        + reproject_cpu
        + equal_value_walk_cpu
    )
    value_reuse_bound_mem = (
        repeat_walk_mem
        + decode_repeat_mem
        + reproject_mem
        + equal_value_walk_mem
    )

    return {
        "outcome": trace.get("outcome"),
        "n_walks": len(walks),
        "n_lists": len(lists),
        "walks": walks,
        "lists": lists,
        "repeat_walk_cpu": repeat_walk_cpu,
        "repeat_walk_mem": repeat_walk_mem,
        "equal_value_walk_cpu": equal_value_walk_cpu,
        "equal_value_walk_mem": equal_value_walk_mem,
        "equal_value_calls": equal_value_calls,
        "value_reuse_bound_cpu": value_reuse_bound_cpu,
        "value_reuse_bound_mem": value_reuse_bound_mem,
        "repeat_scope_step_cpu": repeat_scope_step_cpu,
        "repeat_scope_step_mem": repeat_scope_step_mem,
        "repeat_calls": repeat_calls,
        "terminal_context": terminal_context,
        "branch_context": branch_context,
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
        "(context: terminal=%d ambiguous=%d branch=%d scope-fa=%d) "
        "decode_repeat cpu=%d mem=%d reproject cpu=%d mem=%d "
        "equal_value cpu=%d mem=%d value_bound cpu=%d mem=%d"
        % (
            analysis["outcome"],
            analysis["n_walks"],
            analysis["n_lists"],
            analysis["repeat_walk_cpu"],
            analysis["repeat_walk_mem"],
            sum(t["cpu"] for t in analysis["terminal_context"]
                if t["status"] == "first-visit"),
            sum(t["cpu"] for t in analysis["terminal_context"]
                if t["status"] == "ambiguous"),
            sum(b["cpu"] for b in analysis["branch_context"]),
            sum(s["context_force_apply_cpu"]
                for s in analysis["scope_steps"].values()),
            analysis["decode_repeat_cpu"],
            analysis["decode_repeat_mem"],
            analysis["reproject_cpu"],
            analysis["reproject_mem"],
            analysis["equal_value_walk_cpu"],
            analysis["equal_value_walk_mem"],
            analysis["value_reuse_bound_cpu"],
            analysis["value_reuse_bound_mem"],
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
    lines.append(
        "value-level reuse bound (exact repeats + repeated decodes + "
        "equal-value re-walks): cpu=%d mem=%d"
        % (
            analysis["value_reuse_bound_cpu"],
            analysis["value_reuse_bound_mem"],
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
